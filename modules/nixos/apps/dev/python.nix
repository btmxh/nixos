{
  lib,
  config,
  pkgs,
  ...
}:
let
  inherit (lib) mkEnableOption mkIf;
  cfg = config.mine.apps.dev.python;
in
{
  options.mine.apps.dev.python = {
    enable = mkEnableOption "Enable Python 3";
  };

  config = mkIf cfg.enable {
    environment.systemPackages = with pkgs; [
      python3
    ];
  };
}
