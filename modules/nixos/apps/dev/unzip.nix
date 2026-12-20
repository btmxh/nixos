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
    ;
  inherit (config.mine) user;
  cfg = config.mine.apps.dev.zip;
in
{
  options.mine.apps.dev.zip = {
    enable = mkEnableOption "Enable zip/unzip";
  };

  config = mkIf cfg.enable {
    home-manager.users.${user.name} = {
      home.packages = [
        pkgs.zip
        pkgs.unzip
      ];
    };
  };
}
