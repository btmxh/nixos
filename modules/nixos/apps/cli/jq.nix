{
  lib,
  config,
  pkgs,
  ...
}:
let
  inherit (lib) mkEnableOption mkIf;
  cfg = config.mine.apps.cli.jq;
in
{
  options.mine.apps.cli.jq = {
    enable = mkEnableOption "Enable jq";
  };

  config = mkIf cfg.enable {
    environment.systemPackages = with pkgs; [
      jq
    ];
  };
}
