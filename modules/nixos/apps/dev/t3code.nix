{
  lib,
  config,
  pkgs,
  inputs,
  ...
}:
let
  inherit (lib) mkEnableOption mkIf;
  inherit (config.mine) user;
  cfg = config.mine.apps.dev.t3code;
  llmPkgs = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  t3code = llmPkgs.t3code.override {
    providerPackages = [
      llmPkgs.claude-code
      llmPkgs.codex
      llmPkgs.antigravity-cli
    ];
  };
in
{
  options.mine.apps.dev.t3code = {
    enable = mkEnableOption "Enable T3 Code";
    daemon.enable = mkEnableOption "Run T3 Code server as a background user daemon";
  };

  config = mkIf cfg.enable {
    home-manager.users.${user.name} = {
      home.packages = [
        t3code
        t3code.desktop
      ];
    };

    # Keep the user systemd manager running at boot so the daemon (and its
    # T3 Connect tunnel) stays reachable without an active login session.
    users.users.${user.name}.linger = mkIf cfg.daemon.enable true;

    # Declarative replacement for `t3 service install`, which downloads an
    # unpatched Node SEA binary into ~/.t3/runtime that fails outbound HTTPS
    # on NixOS. Running the Nix-wrapped binary fixes T3 Connect and keeps
    # provider CLIs on PATH.
    systemd.user.services.t3code = mkIf cfg.daemon.enable {
      description = "T3 Code server";
      wantedBy = [ "default.target" ];
      after = [ "network-online.target" ];
      environment = {
        T3CODE_HOME = "${user.homeDir}/.t3";
        T3CODE_LAN = "false";
        PATH = lib.mkForce "/run/wrappers/bin:/etc/profiles/per-user/${user.name}/bin:/run/current-system/sw/bin";
      };
      serviceConfig = {
        Type = "simple";
        WorkingDirectory = "%h";
        ExecStart = "${t3code}/bin/t3 serve --no-browser";
        KillMode = "mixed";
        OOMPolicy = "continue";
        Restart = "always";
        RestartSec = "5s";
        CPUWeight = 1000;
        IOWeight = 1000;
        MemoryLow = "1536M";
        OOMScoreAdjust = 100;
      };
    };
  };
}
