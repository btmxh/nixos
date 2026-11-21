# DankMaterialShell: a Quickshell desktop shell that draws the bar, the
# wallpaper, the lock screen, the notification centre and the launcher, and
# ships the polkit agent. It replaces waybar, hyprpaper, hyprlock, mako and
# rofi, which is why their toggles sit next to this one in config.default.nix.
#
# DMS is not a compositor. niri and hyprland both stay, and each one owns its
# own DMS keybinds in its own module, next to the rest of that keymap.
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
  cfg = config.mine.apps.wm.dankMaterialShell;
  jsonFormat = pkgs.formats.json { };

  # ExecStartPost is not a shell, so a leading ~/ would reach the dms binary
  # unexpanded and the wallpaper would silently not be found. systemd does
  # expand ${HOME} in a command line, so the tilde is turned into that here.
  wallpaperPath =
    if cfg.wallpaper == null then
      null
    else
      lib.escapeShellArg (
        if lib.hasPrefix "~/" cfg.wallpaper then
          "\${HOME}/${lib.removePrefix "~/" cfg.wallpaper}"
        else
          cfg.wallpaper
      );
in
{
  options.mine.apps.wm.dankMaterialShell = {
    enable = mkEnableOption "Enable the DankMaterialShell desktop shell";

    wallpaper = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "~/Pictures/wallpaper.png";
      description = ''
        Wallpaper to set on every shell start, absolute or ~/relative. Dynamic
        theming reads the wallpaper, so until one is set matugen has nothing
        to work from. It is a machine-specific path, so this belongs in
        config.user.nix.

        Left null the wallpaper is whatever was last chosen in the control
        center, which DMS remembers on its own.
      '';
    };

    settings = mkOption {
      inherit (jsonFormat) type;
      default = { };
      example = lib.literalExpression ''
        {
          theme = "dark";
          dynamicTheming = true;
        }
      '';
      description = ''
        Contents of ~/.config/DankMaterialShell/settings.json.

        Left empty DMS writes its own defaults there and the control center
        owns the file. Setting anything here makes it read-only, so read the
        values out of `dms ipc call settings dump` rather than guessing them.
      '';
    };

    clipboardSettings = mkOption {
      inherit (jsonFormat) type;
      default = { };
      description = ''
        Contents of ~/.config/DankMaterialShell/clsettings.json, the clipboard
        manager's own settings.
      '';
    };
  };

  config = mkIf cfg.enable {
    programs.dank-material-shell = {
      enable = true;

      # WantedBy graphical-session.target, which both niri.service and
      # hyprland-session.target pull in, so this one unit covers both sessions
      # and nothing has to spawn dms from a compositor config.
      systemd.enable = true;

      # Every one of these buys back a piece of the bar this shell replaces:
      # dgop for the graphs, libnm for the VPN widget, matugen for the
      # wallpaper-derived palette and cava for the audio waveform.
      enableSystemMonitoring = true;
      enableVPN = true;
      enableDynamicTheming = true;
      enableAudioWavelength = true;

      # khal, and nothing here keeps a calendar, so the widget would only ever
      # be empty. Install a backend first if that changes.
      enableCalendarEvents = false;
    };

    # niri-flake installs polkit-kde-authentication-agent-1 into niri sessions.
    # DMS has a polkit agent of its own and two of them race for the same
    # request, so niri-flake's is the one that goes. Only touched while niri is
    # enabled, since the service is niri-flake's to define.
    #
    # enable = false is the documented way to drop one of these: NixOS replaces
    # the unit file with a symlink to /dev/null, which is why this works even
    # though niri-flake never sets enable itself.
    systemd.user.services.niri-flake-polkit.enable = lib.mkIf config.mine.apps.wm.niri.enable false;

    # ExecStartPost rather than a line in either compositor's startup: the
    # service is Type=notify, so DMS is up and answering IPC by then and the
    # wallpaper cannot race it. It also re-applies on the restarts that
    # restartIfChanged causes after every rebuild.
    systemd.user.services.dms = lib.mkIf (cfg.wallpaper != null) {
      serviceConfig.ExecStartPost = "dms ipc call wallpaper set ${wallpaperPath}";
    };

    home-manager.users.${user.name}.xdg.configFile = {
      "DankMaterialShell/settings.json" = lib.mkIf (cfg.settings != { }) {
        source = jsonFormat.generate "settings.json" cfg.settings;
      };
      "DankMaterialShell/clsettings.json" = lib.mkIf (cfg.clipboardSettings != { }) {
        source = jsonFormat.generate "clsettings.json" cfg.clipboardSettings;
      };
    };

    # libnotify rode in with the mako module, and notify-send is still the
    # shortest way to find out whether a script's notification works. mpv and
    # sox went with mako: DMS plays its own sounds.
    environment.systemPackages = [ pkgs.libnotify ];
  };
}
