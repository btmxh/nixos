# Options that our shared modules or nixpkgs' tailscale module mention, but that
# system-manager does not have. They only make evaluation succeed: setting them
# does nothing on this host.
{ lib, ... }:
let
  inherit (lib) mkOption types;
  ignored = mkOption {
    type = types.raw;
    default = { };
  };
in
{
  options = {
    systemd.user.settings = ignored;
    systemd.network.networks = ignored;
    networking = {
      dhcpcd.denyInterfaces = ignored;
      useNetworkd = mkOption {
        type = types.bool;
        default = false;
      };
      networkmanager.enable = mkOption {
        type = types.bool;
        default = true;
      };
      resolvconf.enable = mkOption {
        type = types.bool;
        default = false;
      };
    };
    # No agent account here, see modules/nixos/user/agent.nix.
    mine.agentUser = mkOption {
      type = types.raw;
      default.enable = false;
    };
  };
}
