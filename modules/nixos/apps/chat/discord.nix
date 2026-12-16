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
    home-manager.users.${user.name} =
      { pkgs, ... }:
      let
        inherit (pkgs) discord;

        # Backport Nixpkgs 6199c76f81d2 until our pin includes the updater fix.
        unwrappedDiscord =
          (discord.unwrappedDiscord.override { disableUpdates = false; }).overrideAttrs
            (old: {
              nativeBuildInputs = old.nativeBuildInputs ++ [ pkgs.jq ];
              installPhase = lib.concatLines (
                lib.filter (
                  line: !(lib.hasInfix "-discord-stage-modules " line || lib.hasInfix "exec > /dev/null 2>&1" line)
                ) (lib.splitString "\n" old.installPhase)
              );
              postInstall = old.postInstall + ''
                buildInfo="$out/opt/Discord/resources/build_info.json"
                jq --arg root "$out/opt/Discord/modules" \
                  '. + { disableUpdater: true, localModulesRoot: $root }' \
                  "$buildInfo" > build_info.json
                install -m444 build_info.json "$buildInfo"
              '';
            });
      in
      {
        programs.discord = {
          enable = true;
          package = discord.override { inherit unwrappedDiscord; };

          # Home Manager links settings.json into the read-only Nix store.
          # Discord cannot persist settings there on its own.
          settings = {
            enableHardwareAcceleration = false;
            SKIP_MODULE_UPDATE = true;
          };
        };
      };
  };
}
