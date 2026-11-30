{
  lib,
  config,
  ...
}:
let
  inherit (lib) mkEnableOption mkIf;
  inherit (config.mine) user;
  cfg = config.mine.apps.chat.discord;
in
{
  options.mine.apps.chat.discord = {
    enable = mkEnableOption "Enable Discord";
  };

  config = mkIf cfg.enable {
    home-manager.users.${user.name} = {
      programs.discord = {
        enable = true;

        # home-manager links settings.json into the read-only nix store, and
        # Discord's settings.save() is a plain writeFile that follows the
        # symlink: it fails with EROFS and the toggle reverts on every restart.
        # Anything set here is therefore the only thing that sticks.
        settings = {
          enableHardwareAcceleration = false;
          # The Nixpkgs launcher otherwise adds this by replacing the
          # Home Manager symlink with a regular file, breaking activation.
          SKIP_MODULE_UPDATE = true;
        };
      };
    };
  };
}
