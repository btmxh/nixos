{
  lib,
  config,
  pkgs,
  inputs,
  ...
}:
let
  inherit (lib) mkEnableOption mkIf;
  inherit (config.mine) user;
  cfg = config.mine.apps.wm.waybar;
in
{
  options.mine.apps.wm.waybar = {
    enable = mkEnableOption "Enable waybar";
  };

  config = mkIf cfg.enable {
    environment.systemPackages = with pkgs; [
      lm_sensors
    ];
    home-manager.users.${user.name} = {
      programs.waybar = {
        enable = true;
        package =
          (pkgs.waybar.override {
            cavaSupport = false;
            runTests = false;
          }).overrideAttrs
            (old: {
              version = "master-${inputs."waybar-src".shortRev or "unknown"}";
              src = inputs."waybar-src";
              buildInputs = old.buildInputs ++ [ pkgs.modemmanager ];
              doInstallCheck = false;
            });
      };
      # One config serves every compositor. It lists both hyprland/* and
      # niri/* modules; each backend throws when its compositor is not
      # running, and waybar skips such a module with a warning, so whichever
      # session is up gets its bar and the other is silently dropped.
      xdg.configFile."waybar/config.jsonc".source = ./config.jsonc;
      xdg.configFile."waybar/style.css".source = ./style.css;
    };
  };

}
