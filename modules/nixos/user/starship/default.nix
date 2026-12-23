{ lib, config, ... }:
let

  inherit (lib) mkIf;
  cfg = config.mine.user.shell.starship;

in
{
  config = mkIf cfg.enable {
    programs.starship = {
      enable = true;
      settings = import ./settings.nix;
    };
  };
}
