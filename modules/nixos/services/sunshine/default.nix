{
  lib,
  config,
  ...
}:
let
  inherit (lib)
    mkEnableOption
    mkIf
    mkOption
    types
    ;
  cfg = config.mine.services.sunshine;
  inherit (config.services.sunshine.settings) port;
in
{
  options.mine.services.sunshine = {
    enable = mkEnableOption "Sunshine remote desktop host for Moonlight clients, reachable over Tailscale";
    renderNode = mkOption {
      type = types.nullOr types.str;
      default = null;
      example = "/dev/dri/by-path/pci-0000:00:02.0-render";
      description = ''
        Render node of the GPU the compositor renders on. On a hybrid laptop
        Sunshine may otherwise allocate capture buffers on the other GPU, which
        the compositor cannot import, and the stream stays black.
      '';
    };
  };

  config = mkIf cfg.enable {
    services = {
      sunshine = {
        enable = true;
        # Any settings here make the web UI's configuration page read-only.
        # Pairing and the web UI login are state and still work.
        settings = {
          # wlr-screencopy, which niri and Hyprland both implement. Unlike KMS
          # capture it does not need CAP_SYS_ADMIN.
          capture = "wlr";
          # VA-API works on the Intel iGPU but only at constant quality, which
          # ignores the bitrate limit and floods a relayed Tailscale connection.
          # x264 respects it.
          encoder = "software";
          sw_preset = "superfast";
          # Kbps. Only a ceiling, Moonlight picks the actual bitrate.
          max_bitrate = 6000;
          # Keeps video packets under tailscale0's 1200 MTU, unfragmented.
          packetsize = 1024;
        }
        // lib.optionalAttrs (cfg.renderNode != null) {
          adapter_name = cfg.renderNode;
        };
      };

      # The Sunshine module turns this on to announce the host on the LAN, where
      # the firewall blocks it anyway. Add the host in Moonlight by its
      # Tailscale address instead.
      avahi.enable = false;
    };

    # Tailnet only. The web UI (port + 1) stays closed, so pairing is approved
    # from this machine at https://localhost:47990.
    networking.firewall.interfaces.tailscale0 = {
      allowedTCPPorts = [
        (port - 5) # HTTPS
        port # HTTP
        (port + 21) # RTSP
      ];
      allowedUDPPorts = [
        (port + 9) # video
        (port + 10) # control
        (port + 11) # audio
        (port + 13) # microphone
      ];
    };
  };
}
