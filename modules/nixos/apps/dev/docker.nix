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
  cfg = config.mine.apps.dev.docker;
  rootless = config.virtualisation.docker.rootless;

  # Same file the upstream module generates, so the wrapper below can pass it
  # without hardcoding a store path that a rebuild invalidates.
  rootlessSettingsFile = (pkgs.formats.json { }).generate "daemon.json" rootless.daemon.settings;

  # Passes the host's non-loopback nameservers to the rootless daemon as
  # --dns flags, read from /etc/resolv.conf each time the service starts.
  dockerdRootlessWithHostDns = pkgs.writeShellApplication {
    name = "dockerd-rootless-with-host-dns";
    runtimeInputs = [ pkgs.gawk ];
    text = ''
      dns_args=()
      while read -r nameserver; do
        case "$nameserver" in
          "" | 127.* | 0.0.0.0 | ::1) continue ;;
        esac
        dns_args+=("--dns=$nameserver")
      done < <(awk '$1 == "nameserver" { print $2 }' /etc/resolv.conf)

      exec ${rootless.package}/bin/dockerd-rootless "$@" "''${dns_args[@]}"
    '';
  };
in
{
  options.mine.apps.dev.docker = {
    enable = mkEnableOption "Enable Docker";
    customPath = {
      enable = mkEnableOption "Enable custom Docker storage path";
      path = mkOption {
        type = types.str;
        description = "Custom Docker storage path";
        default = "/var/lib/docker/";
      };
    };
    hostDns.enable = mkEnableOption "Pass the host's nameservers to rootless Docker";
  };

  config = mkIf cfg.enable {
    virtualisation.docker = {
      enable = true;
      rootless = {
        enable = true;
        setSocketVariable = true;
        daemon.settings = mkIf cfg.customPath.enable {
          data-root = cfg.customPath.path;
        };
      };
    };

    systemd.user.services.docker.serviceConfig.ExecStart = mkIf cfg.hostDns.enable (
      lib.mkForce "${dockerdRootlessWithHostDns}/bin/dockerd-rootless-with-host-dns --config-file=${rootlessSettingsFile}"
    );

    # basically root, beware!
    users.users.${user.name}.extraGroups = [ "docker" ];

    # Enable nvidia-container-toolkit only if NVIDIA graphics drivers are enabled
    hardware.nvidia-container-toolkit.enable = mkIf (config.mine.system.graphics.nvidia.enable or false
    ) true;

    environment.systemPackages = with pkgs; [
      docker-compose
    ];
  };
}
