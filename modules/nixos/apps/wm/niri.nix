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
  launcher = "rofi";
  locker = "hyprlock";

  # Static workspaces "1".."N", a direct port of the `workspace_rule` blocks
  # from the Hyprland config. Niri's named workspaces always exist (dynamic
  # ones vanish when they empty) and accept `open-on-output`, which is how you
  # pin a workspace to a monitor here.
  workspaceOutputs = [
    "DP-5"
    "DP-5"
    "DP-5"
    "DP-5"
    "DP-6"
    "eDP-1"
    "eDP-1"
    "DP-6"
    "HDMI-A-1"
    "eDP-1"
  ];

  # Monitors, ported from the Hyprland `monitor` blocks. Niri matches the
  # refresh rate exactly, so check `niri msg outputs` for the three-decimal
  # value; a mode that does not exist is not fatal, niri just picks one.
  #
  # Unlike Hyprland there is no catch-all entry: outputs without a block are
  # turned on automatically with their preferred mode and auto-placed.
  monitors = mkOption {
    type = types.listOf (
      types.submodule {
        options = {
          name = mkOption {
            type = types.str;
            example = "eDP-1";
            description = "Connector name, or \"make model serial\".";
          };
          mode = mkOption {
            type = types.nullOr types.str;
            default = null;
            example = "1920x1080@165.003";
            description = "Resolution, optionally with an exact refresh rate.";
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
    default = [
      {
        name = "eDP-1";
        mode = "1920x1080@165";
        scale = 1;
        position = {
          x = 0;
          y = 0;
        };
      }
      {
        name = "HDMI-A-1";
        mode = "1920x1080@75";
        scale = 1;
        position = {
          x = -1920;
          y = 0;
        };
      }
      {
        name = "DP-6";
        mode = "2560x1440@120";
        scale = 1;
        position = {
          x = 0;
          y = -1440;
        };
      }
      {
        name = "DP-5";
        mode = "2560x1440@120";
        scale = 1;
        position = {
          x = -2560;
          y = -1440;
        };
      }
    ];
    description = "Monitor layout. Belongs in config.user.nix once it settles.";
  };

  # `screenshot` puts the capture on the clipboard, so the annotation binds are
  # just "open satty on whatever is in the clipboard".
  annotate = "wl-paste --type image/png | ${lib.getExe pkgs.satty} --filename - --copy-command ${lib.getExe' pkgs.wl-clipboard "wl-copy"}";

  # Niri binds are one line each: "<hotkey> { <action>; }".
  bind = key: action: "${key} { ${action}; }";

  # Hyprland's SUPER + mouse_down / mouse_up scrolled workspaces.
  scrollBinds = [
    (bind "Super+WheelScrollDown cooldown-ms=150" "focus-workspace-down")
    (bind "Super+WheelScrollUp cooldown-ms=150" "focus-workspace-up")
  ];

  # Hyprland's SUPER + mouse:272 (left) dragged the window around. Niri has an
  # interactive move, but no interactive resize bind (the equivalent action
  # only exists over `niri msg`), so only the move is bound here.
  mouseBinds = [
    (bind "Super+MouseLeft" "move-window-to-floating")
  ];

  # The Print combinations from the Hyprland config, translated: niri's
  # `screenshot` opens its own selection UI, the screen/window variants are
  # one-shot, and the Shift variants annotate the clipboard with satty.
  screenshotBinds = [
    (bind "Print" "screenshot")
    (bind "Shift+Print" "spawn-sh \"${annotate}\"")
    (bind "Ctrl+Print" "screenshot-screen")
    (bind "Ctrl+Shift+Print" "spawn-sh \"${annotate}\"")
    (bind "Alt+Print" "screenshot-window")
    (bind "Alt+Shift+Print" "spawn-sh \"${annotate}\"")
    (bind "Super+Print" "screenshot-window write-to-disk=false")
    (bind "Super+Shift+Print" "spawn-sh \"${annotate}\"")
  ];

  # Volume, microphone, brightness and media keys: same commands as Hyprland.
  mediaBinds = [
    (bind "XF86AudioRaiseVolume allow-when-locked=true" "spawn-sh \"wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+\"")
    (bind "XF86AudioLowerVolume allow-when-locked=true" "spawn-sh \"wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-\"")
    (bind "XF86AudioMute allow-when-locked=true" "spawn-sh \"wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle\"")
    (bind "XF86AudioMicMute allow-when-locked=true" "spawn-sh \"wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle\"")
    (bind "XF86MonBrightnessUp allow-when-locked=true" "spawn-sh \"brightnessctl -e4 -n2 set 5%+\"")
    (bind "XF86MonBrightnessDown allow-when-locked=true" "spawn-sh \"brightnessctl -e4 -n2 set 5%-\"")
    (bind "XF86AudioNext allow-when-locked=true" "spawn-sh \"playerctl next\"")
    (bind "XF86AudioPrev allow-when-locked=true" "spawn-sh \"playerctl previous\"")
    (bind "XF86AudioPlay allow-when-locked=true" "spawn-sh \"playerctl play-pause\"")
    (bind "XF86AudioPause allow-when-locked=true" "spawn-sh \"playerctl play-pause\"")
  ];

  # Everything with no Hyprland counterpart, which the scrolling layout needs.
  niriOnlyBinds = [
    (bind "Super+O" "toggle-overview")
    (bind "Super+R" "switch-preset-column-width")
    (bind "Super+Shift+R" "switch-preset-column-width-back")
    (bind "Super+Minus" "set-column-width \"-10%\"")
    (bind "Super+Equal" "set-column-width \"+10%\"")
    (bind "Super+Shift+Minus" "set-window-height \"-10%\"")
    (bind "Super+Shift+Equal" "set-window-height \"+10%\"")
    (bind "Super+Ctrl+R" "reset-window-height")
    (bind "Super+C" "center-column")
    (bind "Super+Home" "focus-column-first")
    (bind "Super+End" "focus-column-last")
    (bind "Super+Shift+Ctrl+H" "move-column-to-monitor-left")
    (bind "Super+Shift+Ctrl+L" "move-column-to-monitor-right")
    (bind "Mod+Escape allow-inhibiting=false" "toggle-keyboard-shortcuts-inhibit")
    (bind "Ctrl+Alt+Delete" "quit")
  ];

  # The Hyprland keybinds, one for one, with one exception: Hyprland tiled
  # top-down, so up/down moved inside a window there. Niri tiles sideways,
  # which frees up up/down for the workspace stack that niri already arranges
  # vertically.
  hyprlandBinds = [
    # Launchers and window basics
    (bind "Super+Return" ''spawn "${term}"'')
    (bind "Super+D" ''spawn "${launcher}" "-show" "drun"'')
    (bind "Super+T" ''spawn "${fm}"'')
    (bind "Super+Q" "close-window")
    (bind "Super+F" "fullscreen-window")
    (bind "Super+M" "quit")
    (bind "Super+Shift+F" ''spawn "${locker}"'')

    # Pin: niri has no pin. Floating windows already sit above the tiling
    # layout, and each workspace has its own floating layer.
    (bind "Super+P" "toggle-window-floating")
    (bind "Super+Space" "toggle-window-floating")

    # togglesplit: no exact equivalent, this pulls the neighbour into the
    # column or pushes it back out.
    (bind "Super+E" "consume-or-expel-window-right")

    # Hyprland groups: a tabbed column is the closest thing niri has, and
    # Super+Ctrl+J/K cycles inside it.
    (bind "Super+G" "toggle-column-tabbed-display")
    (bind "Super+Shift+G" "expel-window-from-column")
    (bind "Super+Ctrl+J" "focus-window-down")
    (bind "Super+Ctrl+K" "focus-window-up")

    # Vim-style focus and movement. Niri stacks workspaces vertically and
    # columns horizontally, so Super+J/K walk the workspace stack and
    # Super+Ctrl+J/K stay on the windows inside the focused column.
    (bind "Super+H" "focus-column-left")
    (bind "Super+L" "focus-column-right")
    (bind "Super+K" "focus-workspace-up")
    (bind "Super+J" "focus-workspace-down")
    (bind "Super+Shift+H" "move-column-left")
    (bind "Super+Shift+L" "move-column-right")
    (bind "Super+Shift+K" "move-window-up")
    (bind "Super+Shift+J" "move-window-down")

    # Same walk, but taking the column or the window with you, which beats
    # naming a number once the stack is what you navigate.
    (bind "Super+Alt+J" "move-column-to-workspace-down")
    (bind "Super+Alt+K" "move-column-to-workspace-up")
    (bind "Super+Alt+Shift+J" "move-window-to-workspace-down")
    (bind "Super+Alt+Shift+K" "move-window-to-workspace-up")

    # Focus the monitor to the side, and move the column across to it
    (bind "Super+Shift+Ctrl+J" "focus-monitor-down")
    (bind "Super+Shift+Ctrl+K" "focus-monitor-up")

    # Previous workspace
    (bind "Super+Tab" "focus-workspace-previous")
  ]
  # SUPER + [0-9] focused workspace N, SUPER + SHIFT + [0-9] moved the
  # window there. Names, not indices, because these are named workspaces.
  ++ lib.concatMap (
    i:
    let
      ws = toString (i + 1);
      key = if i == 9 then "0" else ws;
    in
    [
      (bind "Super+${key}" ''focus-workspace "${ws}"'')
      (bind "Super+Shift+${key}" ''move-column-to-workspace "${ws}"'')
    ]
  ) (lib.range 0 ((builtins.length workspaceOutputs) - 1))
  ++ screenshotBinds
  ++ scrollBinds
  ++ mouseBinds
  ++ mediaBinds
  ++ niriOnlyBinds;

  bindsText = lib.concatStringsSep "\n" (map (b: "    ${b}") hyprlandBinds);

  monitorsText = lib.concatMapStringsSep "\n\n" (
    {
      name,
      mode,
      scale,
      position,
    }:
    lib.concatStringsSep "\n" (
      [
        ''output "${name}" {''
      ]
      ++ map (line: "    ${line}") (
        lib.filter (line: line != "") [
          (lib.optionalString (mode != null) ''mode "${mode}"'')
          (lib.optionalString (scale != null) "scale ${lib.toString scale}")
          (lib.optionalString (position != null) "position x=${toString position.x} y=${toString position.y}")
        ]
      )
      ++ [ "}" ]
    )
  ) cfg.monitors;

  workspacesText = lib.concatStringsSep "\n" (
    lib.flatten (
      # imap0 passes the index before the element.
      lib.imap0 (i: output: [
        ''workspace "${toString (i + 1)}" {''
        "    open-on-output \"${output}\""
        "}"
      ]) workspaceOutputs
    )
  );

  # Hyprland ran with LIBVA_DRIVER_NAME / __GLX_VENDOR_LIBRARY_NAME pointing at
  # nvidia; niri reads the same names from its `environment` block.
  nvidiaEnv = lib.optionalString (config.mine.system.graphics.nvidia.enable or false) ''
    environment {
        LIBVA_DRIVER_NAME "nvidia"
        __GLX_VENDOR_LIBRARY_NAME "nvidia"
    }'';

  # The template is flush left on purpose. Nix only applies a template's
  # indentation to the first line of an interpolated value, so any leading
  # whitespace here would be stripped from the generated config.
  configKdl = ''
    // Niri configuration, generated from modules/nixos/apps/wm/niri.nix.
    // Edit the Nix module, not this file. It is a port of the previous Hyprland
    // setup: same hotkeys, same monitor layout, same workspace mapping.

    // -- Input -------------------------------------------------------------------
    input {
        keyboard {
            numlock
        }

        touchpad {
            tap
            natural-scroll
        }
    }

    // -- Monitors ----------------------------------------------------------------
    // A refresh rate that does not exist is not fatal: niri picks a mode itself.
    ${monitorsText}

    // -- Bar and Discord ---------------------------------------------------------
    // hyprpaper is not spawned here: its systemd unit is WantedBy
    // graphical-session.target, which niri.service pulls in.
    spawn-at-startup "waybar"
    spawn-at-startup "discord"

    screenshot-path "~/Pictures/Screenshots/Screenshot from %Y-%m-%d %H-%M-%S.png"

    // Hyprland's `misc.disable_hyprland_logo`.
    hotkey-overlay {
        skip-at-startup
    }

    cursor {
        xcursor-size 12
    }

    // -- Layout ------------------------------------------------------------------
    layout {
        // Hyprland gaps_in = gaps_out = 2.
        gaps 2

        // Without this the wallpaper layer rule below has nothing to show
        // through: the workspace background would paint over the backdrop.
        background-color "transparent"

        // Hyprland's default: a border around the active window, none around the
        // inactive ones.
        focus-ring {
            off
        }

        border {
            width 2
            active-color "#ffffff"
            inactive-color "#00000000"
            urgent-color "#f38ba8"
        }

        tab-indicator {
            on
            hide-when-single-tab
            place-within-column
            position "right"
            active-color "#cdd6f4"
            inactive-color "#313244"
            urgent-color "#f38ba8"
        }
    }

    prefer-no-csd

    // Closest thing to Hyprland `decoration.dim_inactive` with
    // `dim_strength = 0.1`. Not the same effect: dim_inactive darkened the
    // window's own background, opacity fades the whole window, so the
    // background shows through inactive ones.
    window-rule {
        match is-active=false
        opacity 0.9
    }

    // Hyprland `decoration.rounding = 2`.
    window-rule {
        geometry-corner-radius 2
        clip-to-geometry true
    }

    // Hyprland `window_rule`: Discord opened on workspace 10.
    window-rule {
        match app-id=r#"(?i)discord"#
        open-on-workspace "10"
    }

    ${nvidiaEnv}

    // Hyprland ran one bezier animation at speed 4. Same curve, roughly the same
    // duration.
    animations {
        window-open {
            duration-ms 175
            curve "cubic-bezier" 0.05 0.9 0.1 1.05
        }

        window-close {
            duration-ms 175
            curve "cubic-bezier" 0.05 0.9 0.1 1.05
        }
    }

    // Niri drags the background layer along with the view while the camera
    // travels between workspaces, so hyprpaper's wallpaper slides and zooms
    // on Super+J/K before springing back into place. Moving the surface into
    // the overview backdrop pins it to the output instead, which keeps the
    // workspace-switch spring intact. Requires a transparent workspace
    // background, hence the `background-color` in the layout block above.
    layer-rule {
        match namespace="hyprpaper"
        place-within-backdrop true
    }

    // -- Workspaces --------------------------------------------------------------
    // Named, so they never disappear and Super+1..0 always means the same
    // workspace. `open-on-output` is the port of Hyprland's `workspace_rule`.
    ${workspacesText}

    // -- Binds -------------------------------------------------------------------
    binds {
    ${bindsText}
    }
  '';
in
{
  options.mine.apps.wm.niri = {
    enable = mkEnableOption "Enable niri WM + related utilities";
    inherit monitors;
  };

  config = mkIf cfg.enable {
    programs = {
      niri = {
        enable = true;

        # xdg-desktop-portal-gnome needs a file chooser. Dolphin is the file
        # manager here, so use the GTK portal instead of pulling in Nautilus.
        useNautilus = false;
      };

      # Discord and Steam still speak X11. Niri drives xwayland-satellite
      # itself once the binary is on $PATH; programs.xwayland is the fallback
      # for anything that expects $XWAYLAND.
      xwayland.enable = true;

      hyprlock.enable = true;
    };

    # programs.niri turns on gnome-keyring for the Secret portal, and
    # gcr-ssh-agent follows gnome-keyring's enable flag. The OpenSSH module
    # already asks for programs.ssh.startAgent, so keep the gnome agent out.
    services.gnome.gcr-ssh-agent.enable = lib.mkForce false;

    home-manager.users.${user.name} = {
      xdg.configFile."niri/config.kdl".text = configKdl;

      # niri will not create the screenshot directory itself and the path
      # above is the only thing naming it, so a bare Print fails silently.
      # home.file has no mkdir, and tmpfiles creates the parent chain.
      systemd.user.tmpfiles.rules = [
        "d %h/Pictures/Screenshots 0755 - - -"
      ];

      # The icon theme, NIXOS_OZONE_WL and hyprpaper are not
      # compositor-specific, so they live in the Hyprland module and in
      # modules/nixos/apps/wm/hyprpaper.nix respectively. Repeating them here
      # would conflict the moment both compositors were enabled together.
    };

    environment.systemPackages = with pkgs; [
      xdg-desktop-portal-gtk
      xwayland-satellite
    ];
  };
}
