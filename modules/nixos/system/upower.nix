{
  config,
  lib,
  ...
}:
let
  inherit (lib) mkEnableOption mkIf;
  cfg = config.mine.system.upower;
in
{
  options.mine.system.upower = {
    enable = mkEnableOption "Enable UPower battery/power reporting";
  };

  config = mkIf cfg.enable {
    # UPower is the only battery source DMS has. Its BatteryService reads
    # UPower.devices over D-Bus and never looks at /sys/class/power_supply, so
    # with the daemon off the list comes back empty, batteryAvailable is false
    # and the bar widget hides itself. WirePlumber's battery indicator wants it
    # for the same reason.
    #
    # This option also registers the D-Bus service file on the system bus,
    # which is what Quickshell needs: without it org.freedesktop.UPower is
    # "not activatable" and DMS logs "Could not start UPower" at every login.
    #
    # The mouse's HID battery (hidpp_battery_*) shows up as a second device.
    # DMS filters to laptop batteries, so it is left as its own entry rather
    # than merged in; DMS_PREFERRED_BATTERY pins which one the bar shows if the
    # laptop ever reports more than one pack.
    #
    # services.upower, not hardware.upower: nixpkgs moved the module out of
    # hardware/ and into services/hardware/upower.nix, so the old name no
    # longer exists on unstable.
    services.upower.enable = true;
  };
}
