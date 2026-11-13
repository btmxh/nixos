{
  lib,
  config,
  pkgs,
  ...
}:
let
  inherit (lib) mkEnableOption mkIf;
  inherit (config.mine) user;
  cfg = config.mine.apps.graphics.kdenlive;
in
{
  options.mine.apps.graphics.kdenlive = {
    enable = mkEnableOption "Enable Kdenlive video editor";
  };

  config = mkIf cfg.enable {
    home-manager.users.${user.name} = {
      home.packages = with pkgs; [ kdePackages.kdenlive ];
    };
  };
}
