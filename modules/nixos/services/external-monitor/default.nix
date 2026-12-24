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
  cfg = config.mine.services.external-monitor;

  extmon = pkgs.writeShellApplication {
    name = "extmon";
    runtimeInputs = [
      config.programs.niri.package
      pkgs.coreutils
      pkgs.gnugrep
      pkgs.gnused
      pkgs.iproute2
      pkgs.iputils
      pkgs.jq
    ];
    text = ''
      OUTPUT=${lib.escapeShellArg cfg.output}
      AWAY_MINUTES=${toString cfg.awayMinutes}
    ''
    + builtins.readFile ./extmon.sh;
  };
in
{
  options.mine.services.external-monitor = {
    enable = mkEnableOption "switching the external monitor's output off while the phone is not on the home network (niri only)";
    output = mkOption {
      type = types.str;
      default = "HDMI-A-1";
      description = "Connector to switch, as printed by `niri msg outputs`.";
    };
    awayMinutes = mkOption {
      type = types.ints.positive;
      default = 10;
      description = "How long the phone has to be gone first. Phones drop off Wi-Fi briefly all the time.";
    };
  };

  config = mkIf cfg.enable {
    # The phone's MAC address is state, set with `extmon phone`, so it stays
    # out of this repo.
    environment.systemPackages = [ extmon ];

    systemd.user.services.extmon = {
      description = "Switch the external monitor off while the phone is away";
      wantedBy = [ "graphical-session.target" ];
      partOf = [ "graphical-session.target" ];
      after = [ "graphical-session.target" ];
      serviceConfig = {
        ExecStart = "${getExe extmon} watch";
        Restart = "on-failure";
      };
    };
  };
}
