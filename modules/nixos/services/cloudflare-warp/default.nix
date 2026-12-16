{
  lib,
  config,
  pkgs,
  ...
}:
let
  inherit (lib) mkEnableOption mkIf;
  cfg = config.mine.services.cloudflare-warp;
in
{
  options.mine.services.cloudflare-warp = {
    enable = mkEnableOption "Cloudflare WARP client (1.1.1.1 with WARP) via the warp-svc daemon";
  };

  config = mkIf cfg.enable {
    services.cloudflare-warp.enable = true;

    # Without a resolver daemon, WARP rewrites /etc/resolv.conf itself and
    # Tailscale's `resolvconf -a` then fails with "signature mismatch", so
    # MagicDNS names stop resolving. With systemd-resolved both register
    # per-link DNS through resolvectl and coexist.
    services.resolved.enable = true;

    # The module starts warp-svc; warp-cli talks to it and needs the package
    # on PATH. Register once with `warp-cli registration new`, then
    # `warp-cli connect`.
    environment.systemPackages = [ pkgs.cloudflare-warp ];
  };
}
