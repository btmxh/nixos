{
  lib,
  config,
  pkgs,
  ...
}:
let
  inherit (lib)
    mkEnableOption
    mkIf
    mkOption
    types
    ;
  inherit (config.mine) user;
  cfg = config.mine.apps.wm.niri;

  # Programs the binds launch. Same set the Hyprland config used.
  term = "ghostty";
  fm = "dolphin";

  # DankMaterialShell, which took the bar, the wallpaper, the lock screen, the
  # notification centre and the launcher off waybar, hyprpaper, hyprlock, mako
  # and rofi. Every entry below is `dms ipc call <target> <action>`, the same
  # shape as the presets in the DMS repo, kept to one bind per target.
  #
  # These are hand-written rather than switched on with the DMS module's own
  # `niri.enableKeybinds`, because that preset claims Super+Space, Super+P,
  # Super+M and every XF86 media key, all of which this keymap already uses
  # for floating, pinning, quitting and wpctl. Enabling it would mean moving
  # five binds this config has always had for no gain.
  dmsIpc = target: action: {
    action.spawn = [
      "dms"
      "ipc"
      "call"
      target
      action
    ];
  };

  dmsBinds = {
    "Super+D" = dmsIpc "spotlight" "toggle";
    "Super+V" = dmsIpc "clipboard" "toggle";
    "Super+N" = dmsIpc "notepad" "toggle";
    "Super+Ctrl+N" = dmsIpc "notifications" "toggle";
    "Super+Comma" = dmsIpc "settings" "toggle";
    "Super+X" = dmsIpc "powermenu" "toggle";
    "Super+A" = dmsIpc "control-center" "toggle";
    "Super+Alt+L" = dmsIpc "lock" "lock";
    "Super+Alt+N" = dmsIpc "night" "toggle";
    "Super+Ctrl+M" = dmsIpc "processlist" "toggle";
  };

  # There are deliberately no fixed numbered workspaces. Niri creates
  # workspaces dynamically in the order they are first used, so creation order
  # is the order you asked for and the id/name mismatch that used to break
  # focus-workspace-down cannot happen. The old static "1".."10" list was a
  # port of Hyprland's `workspace_rule` blocks and needed `open-on-output`,
  # which only takes effect when an output connects, so it could not describe
  # a running session anyway.
  #
  # If numbered workspaces are ever added back, mind two traps: Nix sorts
  # attrset keys as strings, so keys "1".."10" emit as "1", "10", "2" and niri
  # opens them in file order; pad the keys to a fixed width and keep the real
  # number in the `name` option. And `open-on-output` pins to a connector that
  # has to exist, so a list of names quietly turns into a no-op for every
  # monitor that is not plugged in.
  #
  # Only the workspaces something needs by name are declared, because a named
  # workspace never disappears once empty. Declaration order is the order
  # niri creates them in, so this reads as: Discord, then the browser
  # workspace that Super+1 targets, then whatever gets created on demand.
  #
  # The attrset key only decides the order; `name` is the workspace's real name
  # and the only thing niri ever sees. "0-discord" sorts ahead of "browser"
  # because Nix orders keys as strings and "0" (0x30) precedes every letter,
  # which is what puts Discord first without renaming it to something like
  # "-1" that means nothing to niri and cannot be targeted from `niri msg`.
  workspacesConfig = {
    "0-discord" = {
      name = "discord";
    };
    browser = { };
  };

  # Monitors, ported from the Hyprland `monitor` blocks. Niri matches the
  # refresh rate exactly, so check `niri msg outputs` for the three-decimal
  # value; a mode that does not exist is not fatal, niri just picks one.
  #
  # Unlike Hyprland there is no catch-all entry: outputs without a block are
  # turned on automatically with their preferred mode and auto-placed.
  monitors = mkOption {
    type = types.attrsOf (
      types.submodule {
        options = {
          width = mkOption {
            type = types.int;
            example = 1920;
          };
          height = mkOption {
            type = types.int;
            example = 1080;
          };
          refresh = mkOption {
            type = types.nullOr types.float;
            default = null;
            example = 165.014;
            description = "Exact refresh rate. Left null, niri picks the highest available.";
          };
          scale = mkOption {
            type = types.nullOr (types.either types.int types.float);
            default = null;
            example = 1;
            description = "Output scale. Left unset, niri guesses from EDID.";
          };
          position = mkOption {
            type = types.nullOr (
              types.submodule {
                options = {
                  x = mkOption {
                    type = types.int;
                    default = 0;
                  };
                  y = mkOption {
                    type = types.int;
                    default = 0;
                  };
                };
              }
            );
            default = null;
            description = "Position in the global coordinate space.";
          };
        };
      }
    );
    default = {
      "eDP-1" = {
        width = 1920;
        height = 1080;
        refresh = 165.0;
        scale = 1;
        position = {
          x = 0;
          y = 0;
        };
      };
      "HDMI-A-1" = {
        width = 1920;
        height = 1080;
        refresh = 75.0;
        scale = 1;
        position = {
          x = -1920;
          y = 0;
        };
      };
      "DP-6" = {
        width = 2560;
        height = 1440;
        refresh = 120.0;
        scale = 1;
        position = {
          x = 0;
          y = -1440;
        };
      };
      "DP-5" = {
        width = 2560;
        height = 1440;
        refresh = 120.0;
        scale = 1;
        position = {
          x = -2560;
          y = -1440;
        };
      };
    };
    description = "Monitor layout. Belongs in config.user.nix once it settles.";
  };

  outputsConfig = lib.mapAttrs (_: m: {
    mode = {
      inherit (m) width height refresh;
    };
    inherit (m) scale position;
  }) cfg.monitors;

  # `screenshot` puts the capture on the clipboard, so the annotation binds are
  # just "open satty on whatever is in the clipboard".
  annotate = "wl-paste --type image/png | ${lib.getExe pkgs.satty} --filename - --copy-command ${lib.getExe' pkgs.wl-clipboard "wl-copy"}";

  # SUPER + [0-9] focused workspace N, SUPER + SHIFT + [0-9] moved the column
  # there. Names, not indices, because these are named workspaces.
  #
  # Index 0 is the browser workspace and carries a real name, so it is declared
  # in workspacesConfig and survives going empty; hitting Super+1 again lands
  # back on the same workspace instead of creating a fresh one. The rest still
  # resolve to on-demand numeric names, which niri creates on first use.
  workspaceKeys = lib.imap0 (i: _: {
    combo = if i == 9 then "0" else toString (i + 1);
    ws = if i == 0 then "browser" else toString (i + 1);
  }) (lib.range 0 9);

  workspaceBinds = lib.listToAttrs (
    lib.concatMap (k: [
      {
        name = "Super+${k.combo}";
        value.action.focus-workspace = k.ws;
      }
      {
        name = "Super+Shift+${k.combo}";
        value.action.move-column-to-workspace = k.ws;
      }
    ]) workspaceKeys
  );

  # Hyprland's SUPER + mouse_down / mouse_up scrolled workspaces.
  scrollBinds = {
    "Super+WheelScrollDown" = {
      cooldown-ms = 150;
      action.focus-workspace-down = [ ];
    };
    "Super+WheelScrollUp" = {
      cooldown-ms = 150;
      action.focus-workspace-up = [ ];
    };

    # SUPER + a plain wheel is the workspace axis already, so the horizontal
    # walk over the columns goes on SUPER + SHIFT. That is the combination
    # niri's own default config uses for horizontal scrolling, and it means the
    # binding works on a wheel that never emits horizontal axis events, unlike
    # WheelScrollLeft/Right, which only a tilt wheel or a trackpad swipe sends.
    #
    # Down walks right and up walks left, matching that default. Only the
    # touchpad has natural-scroll enabled in `settings.input`, so on a mouse the
    # directions are the plain ones.
    "Super+Shift+WheelScrollDown" = {
      cooldown-ms = 150;
      action.focus-column-right = [ ];
    };
    "Super+Shift+WheelScrollUp" = {
      cooldown-ms = 150;
      action.focus-column-left = [ ];
    };
  };

  # Hyprland's SUPER + mouse:272 (left) dragged the window around. Niri has an
  # interactive move, but no interactive resize bind (the equivalent action
  # only exists over `niri msg`), so only the move is bound here.
  mouseBinds = {
    "Super+MouseLeft".action.move-window-to-floating = [ ];
  };

  # The Print combinations from the Hyprland config, translated: niri's
  # `screenshot` opens its own selection UI, the screen/window variants are
  # one-shot, and the Shift variants annotate the clipboard with satty.
  screenshotBinds = {
    "Print".action.screenshot = [ ];
    "Shift+Print".action.spawn-sh = annotate;
    "Ctrl+Print".action.screenshot-screen = [ ];
    "Ctrl+Shift+Print".action.spawn-sh = annotate;
    "Alt+Print".action.screenshot-window = [ ];
    "Alt+Shift+Print".action.spawn-sh = annotate;
    "Super+Print".action.screenshot-window.write-to-disk = false;
    "Super+Shift+Print".action.spawn-sh = annotate;
  };

  # Volume, microphone, brightness and media keys: same commands as Hyprland.
  mediaBinds = {
    "XF86AudioRaiseVolume" = {
      allow-when-locked = true;
      action.spawn-sh = "wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+";
    };
    "XF86AudioLowerVolume" = {
      allow-when-locked = true;
      action.spawn-sh = "wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-";
    };
    "XF86AudioMute" = {
      allow-when-locked = true;
      action.spawn-sh = "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle";
    };
    "XF86AudioMicMute" = {
      allow-when-locked = true;
      action.spawn-sh = "wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle";
    };
    "XF86MonBrightnessUp" = {
      allow-when-locked = true;
      action.spawn-sh = "brightnessctl -e4 -n2 set 5%+";
    };
    "XF86MonBrightnessDown" = {
      allow-when-locked = true;
      action.spawn-sh = "brightnessctl -e4 -n2 set 5%-";
    };
    "XF86AudioNext" = {
      allow-when-locked = true;
      action.spawn-sh = "playerctl next";
    };
    "XF86AudioPrev" = {
      allow-when-locked = true;
      action.spawn-sh = "playerctl previous";
    };
    "XF86AudioPlay" = {
      allow-when-locked = true;
      action.spawn-sh = "playerctl play-pause";
    };
    "XF86AudioPause" = {
      allow-when-locked = true;
      action.spawn-sh = "playerctl play-pause";
    };
  };

  # Everything with no Hyprland counterpart, which the scrolling layout needs.
  niriOnlyBinds = {
    "Super+O".action.toggle-overview = [ ];
    "Super+R".action.switch-preset-column-width = [ ];
    "Super+Shift+R".action.switch-preset-column-width-back = [ ];
    "Super+Minus".action.set-column-width = "-10%";
    "Super+Equal".action.set-column-width = "+10%";
    "Super+Shift+Minus".action.set-window-height = "-10%";
    "Super+Shift+Equal".action.set-window-height = "+10%";
    "Super+Ctrl+R".action.reset-window-height = [ ];
    "Super+C".action.center-column = [ ];
    "Super+Home".action.focus-column-first = [ ];
    "Super+End".action.focus-column-last = [ ];
    "Super+Shift+Ctrl+H".action.move-column-to-monitor-left = [ ];
    "Super+Shift+Ctrl+L".action.move-column-to-monitor-right = [ ];
    "Super+Escape" = {
      allow-inhibiting = false;
      action.toggle-keyboard-shortcuts-inhibit = [ ];
    };
    "Ctrl+Alt+Delete".action.quit = [ ];
  };

  # The Hyprland keybinds, one for one, with one exception: Hyprland tiled
  # top-down, so up/down moved inside a window there. Niri tiles sideways,
  # which frees up up/down for the workspace stack that niri already arranges
  # vertically.
  hyprlandBinds = {
    # Launchers and window basics
    "Super+Return".action.spawn = [ term ];
    "Super+T".action.spawn = [ fm ];
    "Super+Q".action.close-window = [ ];
    "Super+F".action.fullscreen-window = [ ];
    "Super+M".action.quit = [ ];

    # Pin: niri has no pin. Floating windows already sit above the tiling
    # layout, and each workspace has its own floating layer.
    "Super+P".action.toggle-window-floating = [ ];
    "Super+Space".action.toggle-window-floating = [ ];

    # togglesplit: no exact equivalent, this pulls the neighbour into the
    # column or pushes it back out.
    "Super+E".action.consume-or-expel-window-right = [ ];

    # Hyprland groups: a tabbed column is the closest thing niri has, and
    # Super+Ctrl+J/K cycles inside it.
    "Super+G".action.toggle-column-tabbed-display = [ ];
    "Super+Shift+G".action.expel-window-from-column = [ ];
    "Super+Ctrl+J".action.focus-window-down = [ ];
    "Super+Ctrl+K".action.focus-window-up = [ ];

    # Vim-style focus and movement. Niri stacks workspaces vertically and
    # columns horizontally, so Super+J/K walk the workspace stack and
    # Super+Ctrl+J/K stay on the windows inside the focused column.
    "Super+H".action.focus-column-left = [ ];
    "Super+L".action.focus-column-right = [ ];
    "Super+K".action.focus-workspace-up = [ ];
    "Super+J".action.focus-workspace-down = [ ];
    "Super+Shift+H".action.move-column-left = [ ];
    "Super+Shift+L".action.move-column-right = [ ];
    "Super+Shift+K".action.move-window-up = [ ];
    "Super+Shift+J".action.move-window-down = [ ];

    # Same walk, but taking the column or the window with you, which beats
    # naming a number once the stack is what you navigate.
    "Super+Alt+J".action.move-column-to-workspace-down = [ ];
    "Super+Alt+K".action.move-column-to-workspace-up = [ ];
    "Super+Alt+Shift+J".action.move-window-to-workspace-down = [ ];
    "Super+Alt+Shift+K".action.move-window-to-workspace-up = [ ];

    # Focus the monitor to the side, and move the column across to it
    "Super+Shift+Ctrl+J".action.focus-monitor-down = [ ];
    "Super+Shift+Ctrl+K".action.focus-monitor-up = [ ];

    # Previous workspace
    "Super+Tab".action.focus-workspace-previous = [ ];
  };

  binds =
    hyprlandBinds
    // workspaceBinds
    // screenshotBinds
    // scrollBinds
    // mouseBinds
    // mediaBinds
    // dmsBinds
    // niriOnlyBinds;

  # Hyprland ran with LIBVA_DRIVER_NAME / __GLX_VENDOR_LIBRARY_NAME pointing at
  # nvidia; niri reads the same names from its `environment` setting.
  environmentConfig = lib.optionalAttrs (config.mine.system.graphics.nvidia.enable or false) {
    LIBVA_DRIVER_NAME = "nvidia";
    __GLX_VENDOR_LIBRARY_NAME = "nvidia";
  };

  settings = {
    input = {
      keyboard.numlock = true;
      touchpad = {
        tap = true;
        natural-scroll = true;
      };

      # Hyprland's `input.follow_mouse = 1`: the window under the cursor takes
      # focus. The max is what makes it tolerable: a window still scrolling in
      # from the side stays unfocusable, so sweeping the cursor across the
      # screen while scrolling does not hijack the keyboard.
      focus-follows-mouse = {
        enable = true;
        max-scroll-amount = "0%";
      };
    };

    outputs = outputsConfig;

    spawn-at-startup = [
      # Nothing else is spawned here: dms.service is WantedBy
      # graphical-session.target, which niri.service pulls in, and hyprpaper
      # went with DMS. Discord is the one thing still worth starting by hand.
      {
        argv = [ "discord" ];
      }
    ];

    # niri will not create the directory itself, so the tmpfiles rule in the
    # home-manager block below has to, or every screenshot fails silently.
    screenshot-path = "~/Pictures/Screenshots/Screenshot from %Y-%m-%d %H-%M-%S.png";

    # Hyprland's `misc.disable_hyprland_logo`.
    hotkey-overlay.skip-at-startup = true;

    cursor.size = 12;

    layout = {
      # Hyprland gaps_in = gaps_out = 2.
      gaps = 2;

      # Without this niri's own workspace background paints over the wallpaper
      # surface underneath it, which is what DMS draws.
      background-color = "transparent";

      # What Super+R cycles through. Niri's stock presets are 1/3, 1/2 and
      # 2/3, which never reach full width, so shift the run up to half,
      # three quarters and full instead. `proportion` is a fraction of the
      # output with gaps already subtracted, so 1.0 fits the screen exactly
      # whatever `gaps` is set to.
      preset-column-widths = [
        {
          proportion = 0.5;
        }
        {
          proportion = 0.75;
        }
        {
          proportion = 1.0;
        }
      ];

      # Left to its own devices this module emits an empty
      # `default-column-width`, which tells clients to pick their own width.
      # Niri's own default is a half-width column, so spell that out or every
      # new window changes how it opens.
      default-column-width.proportion = 0.5;

      # Hyprland's default: a border around the active window, none around the
      # inactive ones.
      focus-ring.enable = false;

      border = {
        enable = true;
        width = 2;
        active.color = "#ffffff";
        inactive.color = "#00000000";
        urgent.color = "#f38ba8";
      };

      tab-indicator = {
        enable = true;
        hide-when-single-tab = true;
        place-within-column = true;
        position = "right";
        active.color = "#cdd6f4";
        inactive.color = "#313244";
        urgent.color = "#f38ba8";
      };
    };

    prefer-no-csd = true;

    window-rules = [
      # Closest thing to Hyprland `decoration.dim_inactive` with
      # `dim_strength = 0.1`. Not the same effect: dim_inactive darkened the
      # window's own background, opacity fades the whole window, so the
      # background shows through inactive ones.
      {
        matches = [
          {
            is-active = false;
          }
        ];
        opacity = 0.9;
      }

      # Hyprland `decoration.rounding = 2`.
      {
        geometry-corner-radius = {
          top-left = 2.0;
          top-right = 2.0;
          bottom-right = 2.0;
          bottom-left = 2.0;
        };
        clip-to-geometry = true;
      }

      # Hyprland `window_rule`: Discord got a workspace to itself and it gets the
      # whole output because half a Discord window is not worth looking at. A
      # per-window rule because `layout.default-column-width` has no way to
      # say "except these".
      #
      # "discord" is the name of the workspace declared first in workspacesConfig.
      # It has to be declared there, because open-on-workspace silently falls
      # back to the focused workspace when the name does not resolve, and
      # without a declaration Discord would follow whatever workspace you
      # happened to be on.
      {
        matches = [
          {
            app-id = "(?i)discord";
          }
        ];
        open-on-workspace = "discord";
        default-column-width.proportion = 1.0;
      }
    ];

    # Niri draws background-layer surfaces on every workspace, so the wallpaper
    # slides along with the view on Super+J/K and zooms out in the overview.
    # The backdrop is the one place that stays still behind all workspaces.
    # DMS leaves its wallpaper surface on Quickshell's default namespace; its
    # dms:desktop-input sibling stays out of the backdrop, because niri skips
    # backdrop surfaces when it hit-tests the desktop right-click menu.
    layer-rules = [
      {
        matches = [ { namespace = "^quickshell$"; } ];
        place-within-backdrop = true;
      }
    ];

    environment = environmentConfig;

    # Hyprland ran one bezier animation at speed 4. Same curve, roughly the same
    # duration.
    animations = {
      window-open.kind.easing = {
        duration-ms = 175;
        curve = "cubic-bezier";
        curve-args = [
          0.05
          0.9
          0.1
          1.05
        ];
      };

      window-close.kind.easing = {
        duration-ms = 175;
        curve = "cubic-bezier";
        curve-args = [
          0.05
          0.9
          0.1
          1.05
        ];
      };
    };

    # Only the workspaces something needs by name; see workspacesConfig above for
    # why there are no numbered ones.
    workspaces = workspacesConfig;

    inherit binds;
  };
in
{
  options.mine.apps.wm.niri = {
    enable = mkEnableOption "Enable niri WM + related utilities";
    inherit monitors;
  };

  config = mkIf cfg.enable {
    programs = {
      # niri-flake's module, not nixpkgs': it provides programs.niri.enable and
      # disables the nixpkgs module of the same name.
      niri = {
        enable = true;

        # niri-flake's own niri-stable does not build here: it pins
        # libdisplay-info 0.2, which nixpkgs unstable has since removed.
        # pkgs.niri is the same 26.04 release from nixpkgs, and the flake
        # validates the config against whichever package this points at, so
        # build-time validation is unaffected. For niri-unstable, add
        # `nixpkgs.overlays = [ inputs.niri.overlays.niri ];` in flake.nix and
        # point this at pkgs.niri-unstable instead.
        package = pkgs.niri;
      };

      # Discord and Steam still speak X11. Niri drives xwayland-satellite itself
      # once the binary is on $PATH; programs.xwayland is the fallback for
      # anything that expects $XWAYLAND.
      xwayland.enable = true;

      # No hyprlock: DMS locks on Super+Alt+L, from dmsBinds above.
    };

    # programs.niri turns on gnome-keyring for the Secret portal, and
    # gcr-ssh-agent follows gnome-keyring's enable flag. The OpenSSH module
    # already asks for programs.ssh.startAgent, so keep the gnome agent out.
    services.gnome.gcr-ssh-agent.enable = lib.mkForce false;

    # niri's own niri-portals.conf sends everything to the gnome portal first,
    # and xdg-desktop-portal-gnome 50 no longer draws a file chooser: it hands
    # the call to Nautilus, which is not installed, so every open/save dialog
    # died with "The name is not activatable". Route FileChooser to gtk.
    # This file shadows the shipped one wholesale, so it restates its lines.
    xdg.portal = {
      extraPortals = [ pkgs.xdg-desktop-portal-gtk ];
      config.niri = {
        default = [
          "gnome"
          "gtk"
        ];
        "org.freedesktop.impl.portal.Access" = [ "gtk" ];
        "org.freedesktop.impl.portal.FileChooser" = [ "gtk" ];
        "org.freedesktop.impl.portal.Notification" = [ "gtk" ];
        "org.freedesktop.impl.portal.Secret" = [ "gnome-keyring" ];
      };
    };

    home-manager.users.${user.name} = {
      # The flake writes ~/.config/niri/config.kdl from these settings and
      # validates it against the installed niri at build time, so a wrong
      # action name or colour breaks the build instead of silently doing
      # nothing on reload.
      programs.niri.settings = settings;

      # niri will not create the screenshot directory itself and the path
      # above is the only thing naming it, so a bare Print fails silently.
      # home.file has no mkdir, and tmpfiles creates the parent chain.
      systemd.user.tmpfiles.rules = [
        "d %h/Pictures/Screenshots 0755 - - -"
      ];

      # The icon theme and NIXOS_OZONE_WL are not compositor-specific, so they
      # live in the Hyprland module. Repeating them here would conflict the
      # moment both compositors were enabled together.
    };

    environment.systemPackages = [ pkgs.xwayland-satellite ];
  };
}
