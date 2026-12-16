{
  lib,
  config,
  pkgs,
  ...
}:
let
  inherit (lib)
    getExe
    mkEnableOption
    mkIf
    mkOption
    types
    ;
  cfg = config.mine.apps.viewer.spotify;
  inherit (cfg) soloist;
in
{
  options.mine.apps.viewer.spotify = {
    enable = mkEnableOption "Enable Spotify";

    soloist = {
      enable = mkEnableOption "Spotify Soloist, a headless Spotify Connect client, as a user service";

      deviceName = mkOption {
        type = types.nonEmptyStr;
        default = "${config.networking.hostName}-soloist";
        defaultText = lib.literalExpression ''"''${config.networking.hostName}-soloist"'';
        description = "Name shown in Spotify's device picker.";
      };

      # A string, not a path: a path would copy the key into the Nix store.
      apiKeyFile = mkOption {
        type = types.str;
        default = "%h/.config/soloist/api-key";
        description = ''
          File holding the Soloist API key (from
          https://developer.spotify.com/dashboard/soloist, made by a Premium
          account). systemd specifiers such as `%h` work. The service does
          not start while the file is missing.
        '';
      };

      websocketAddress = mkOption {
        type = types.str;
        default = "127.0.0.1:9090";
        description = "ADDR:PORT for the local WebSocket API that `soloist ctl` uses.";
      };
    };
  };

  config = mkIf cfg.enable {
    environment.systemPackages = [
      pkgs.spotify
      # Headless Spotify Connect client. Each build stops working 90 days
      # after its build date (exit code 10): update nixpkgs to keep it alive.
      pkgs.soloist
    ];

    # A user service rather than nixpkgs' services.soloist, which needs
    # system-wide PipeWire: this one plays through the session's PipeWire.
    # The data dir is the default ~/.local/share/soloist, so `soloist ctl`
    # finds the daemon (ws.addr/ws.port) without flags. Pair it once by
    # picking the device in a Spotify app.
    systemd.user.services.soloist = mkIf soloist.enable {
      description = "Spotify Soloist headless Spotify Connect client";
      documentation = [ "https://developer.spotify.com/documentation/soloist" ];
      wantedBy = [ "default.target" ];
      wants = [ "pipewire.service" ];
      after = [
        "pipewire.service"
        "pipewire-pulse.service"
      ];
      unitConfig.ConditionPathExists = soloist.apiKeyFile;
      environment.SOLOIST_API_KEY_FILE = soloist.apiKeyFile;
      # Soloist only takes the key as an argument.
      script = ''
        exec ${getExe pkgs.soloist} \
          --api-key "$(cat "$SOLOIST_API_KEY_FILE")" \
          --device-name ${lib.escapeShellArg soloist.deviceName} \
          --ws ${lib.escapeShellArg soloist.websocketAddress}
      '';
      serviceConfig = {
        Restart = "on-failure";
        RestartSec = "5s";
        # 10 = expired build: restarting cannot help.
        RestartPreventExitStatus = [ 10 ];
      };
    };

    # mDNS: Spotify apps find Connect devices through it, and pairing a
    # Soloist (here, or the edge VPS, which is paired from this LAN) needs it.
    # Open whether or not the service runs on this machine.
    networking.firewall.allowedUDPPorts = [ 5353 ];
  };
}
