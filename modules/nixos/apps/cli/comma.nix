{
  lib,
  config,
  inputs,
  pkgs,
  ...
}:
let
  inherit (lib) mkEnableOption mkIf;
  inherit (config.mine) user;
  cfg = config.mine.apps.cli.comma;
  nix-index-database = import inputs.nix-index-database { inherit pkgs; };
in
{
  options.mine.apps.cli.comma = {
    enable = mkEnableOption "Enable comma";
  };

  config = mkIf cfg.enable {
    # Comma looks commands up in a nix-index database. This one comes prebuilt
    # with the flake input, so updating flake.lock also updates the index.
    home-manager.users.${user.name} = {
      imports = [ inputs.nix-index-database.homeModules.default ];
      programs.nix-index-database.comma.enable = true;
      # Suggests a package when a command is not found. Runs on the small index,
      # which only knows commands, like comma does. The default is the full one,
      # about 90 MB, also linked into ~/.cache.
      programs.nix-index = {
        enable = true;
        package = nix-index-database.nix-index-with-small-db;
        symlinkToCacheHome = false;
      };
    };
  };
}
