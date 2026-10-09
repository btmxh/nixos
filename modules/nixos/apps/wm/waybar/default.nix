{
  lib,
  config,
  pkgs,
  inputs,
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
  cfg = config.mine.apps.wm.waybar;
in
{
  options.mine.apps.wm.waybar = {
    enable = mkEnableOption "Enable waybar";
    compositor = mkOption {
      type = types.enum [
        "hyprland"
        "niri"
      ];
      default = "hyprland";
      description = ''
        Which compositor the bar talks to. Waybar's workspaces and window
        modules are compositor-specific, so the bar needs one config per
        compositor.
      '';
    };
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
      xdg.configFile."waybar/config.jsonc".source = ./config.${cfg.compositor}.jsonc;
      xdg.configFile."waybar/style.css".source = ./style.css;
    };
  };

}
