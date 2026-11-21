{
  lib,
  config,
  pkgs,
  ...
}:
let

  inherit (lib)
    mkEnableOption
    mkOption
    mkIf
    types
    ;
  inherit (config.mine) user;
  cfg = config.mine.system.networking.networkmanager;

in
{
  options.mine.system.networking.networkmanager = {
    enable = mkEnableOption "Enable NetworkManager";
    hostname = mkOption {
      type = types.str;
      default = "nixos";
      description = "Network hostname";
    };
    applet = mkEnableOption "Enable desktop applet";
  };

  config = mkIf cfg.enable {
    networking = {
      hostName = "${cfg.hostname}";
      networkmanager.enable = true;
      networkmanager.plugins = with pkgs; [
        networkmanager-openvpn
      ];
    };

    users.users.${user.name}.extraGroups = [ "networkmanager" ];
    systemd.services.NetworkManager-wait-online.enable = lib.mkForce false;

    home-manager.users.${user.name} = mkIf cfg.applet {
      services.network-manager-applet.enable = true;

      # The applet is a GTK app, so a session that reaches
      # graphical-session.target before the compositor has created its socket
      # kills it with "cannot open display: :0". Home Manager enables the unit
      # WantedBy that target, and the target says nothing about a display being
      # ready, so the applet loses the race on some logins. The unit is
      # Type=simple with no Restart, so losing it once is permanent for the
      # session. After niri.service covers the niri session, the restart
      # covers Hyprland, which has no unit of its own to order against.
      systemd.user.services.network-manager-applet = {
        Unit.After = [ "niri.service" ];
        Service.Restart = "on-failure";
        Service.RestartSec = "2s";
      };
    };
  };
}
