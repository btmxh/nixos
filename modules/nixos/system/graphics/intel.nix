{
  lib,
  config,
  pkgs,
  ...
}:
let
  inherit (lib) mkEnableOption mkIf;
  cfg = config.mine.system.graphics.intel;
in
{
  options.mine.system.graphics.intel = {
    enable = mkEnableOption "Enable Intel graphics VA-API driver";
  };

  config = mkIf cfg.enable {
    hardware.graphics = {
      enable = true;
      # iHD: VA-API for Broadwell and newer iGPUs
      extraPackages = [ pkgs.intel-media-driver ];
    };
  };
}
