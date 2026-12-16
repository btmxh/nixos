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

    # The module starts warp-svc; warp-cli talks to it and needs the package
    # on PATH. Register once with `warp-cli registration new`, then
    # `warp-cli connect`.
    environment.systemPackages = [ pkgs.cloudflare-warp ];
  };
}
