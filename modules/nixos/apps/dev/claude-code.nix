{
  lib,
  config,
  pkgs,
  inputs,
  ...
}:
let
  inherit (lib)
    mkEnableOption
    mkIf
    optionals
    ;
  inherit (config.mine) user;
  cfg = config.mine.apps.dev.claude-code;
in
{
  options.mine.apps.dev.claude-code = {
    enable = mkEnableOption "Enable Claude Code";

    # Voice mode records from the mic, and sox's `rec` is the recorder. Kept
    # behind its own toggle because mako took the only other reason this system
    # installed sox and mako is off, so without this nothing pulls it in.
    voice = {
      enable = mkEnableOption "Install sox, for Claude Code voice mode";
    };
  };

  config = mkIf cfg.enable {
    home-manager.users.${user.name}.home.packages = [
      inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.claude-code
    ]
    ++ optionals cfg.voice.enable [ pkgs.sox ];
  };
}
