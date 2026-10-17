{
  lib,
  config,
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
  cfg = config.mine.apps.wm.hyprpaper;
in
{
  options.mine.apps.wm.hyprpaper = {
    enable = mkEnableOption "Enable hyprpaper wallpaper daemon";

    path = mkOption {
      type = types.str;
      default = "";
      example = "~/Pictures/wallpaper.png";
      description = ''
        Path to the wallpaper image for the built-in laptop panel. This is a
        machine-specific path, so it belongs in config.user.nix.
      '';
    };

    secondPath = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "~/Pictures/wallpaper-hdmi.png";
      description = ''
        Path to the wallpaper image for the external monitor. Falls back to
        {option}`path` when null.
      '';
    };
  };

  # Hyprpaper is compositor-agnostic: it is a plain layer-shell client, so one
  # daemon serves a Hyprland session and a niri session alike. It therefore
  # lives in its own module rather than inside either WM module, which also
  # means the two compositors can be enabled at the same time without
  # concatenating the wallpaper lists.
  config = mkIf cfg.enable {
    home-manager.users.${user.name}.services.hyprpaper = {
      enable = true;
      settings = {
        splash = false;
        wallpaper = [
          {
            monitor = "eDP-1";
            inherit (cfg) path;
          }
          {
            monitor = "HDMI-A-1";
            path = cfg.secondPath or cfg.path;
          }
        ];
      };
    };
  };
}
