{
  lib,
  config,
  ...
}:
let
  inherit (lib) mkEnableOption mkIf;
  cfg = config.mine.services.mosh;
in
{
  options.mine.services.mosh = {
    enable = mkEnableOption "Enable Mosh (mobile shell) server and client";
  };

  config = mkIf cfg.enable {
    programs.mosh = {
      enable = true;
      openFirewall = true;
    };
  };
}
