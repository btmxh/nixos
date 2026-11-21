{ lib, config, ... }:
let
  inherit (lib) mkEnableOption mkIf;
  cfg = config.mine.system.bluetooth;
in
{
  options.mine.system.bluetooth = {
    enable = mkEnableOption "Enable Bluetooth";
    applet = mkEnableOption "Enable the blueman applet";
  };

  config = mkIf cfg.enable {
    hardware.bluetooth.enable = true;

    # DMS draws its own bluetooth panel, so the applet is off in
    # config.default.nix and the tray icon goes away with it. services.blueman
    # covers all three things blueman needs to run: the package, the
    # dbus-activatable service that spawns the tray icon on session login, and
    # the systemd units. Dropping it removes the icon outright rather than
    # leaving it registered with the StatusNotifierWatcher.
    services.blueman.enable = cfg.applet;
  };
}
