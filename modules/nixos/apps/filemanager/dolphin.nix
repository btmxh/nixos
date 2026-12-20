{
  lib,
  config,
  pkgs,
  ...
}:
let
  inherit (lib)
    mkEnableOption
    mkIf
    mkOption
    types
    ;
  inherit (config.mine) user;
  cfg = config.mine.apps.filemanager.dolphin;
in
{
  options.mine.apps.filemanager.dolphin = {
    enable = mkEnableOption "Enable Dolphin file browser";
    udisk2 = mkEnableOption "Enable udisk2 daemon";
    # Ghostty would otherwise hand the window to its running instance over
    # D-Bus, or decide it was launched from the desktop, and open in $HOME
    # instead of the folder Dolphin is showing.
    terminal = mkOption {
      type = types.str;
      default = "ghostty --working-directory=inherit --gtk-single-instance=false";
      description = "Command Dolphin's Open Terminal (Shift+F4) runs in the current folder.";
    };
  };

  config = mkIf cfg.enable {
    environment = {
      systemPackages = with pkgs; [
        kdePackages.dolphin
        kdePackages.qtsvg
        kdePackages.ark
      ];
      # Fix Dolphin file associations on non-Plasma desktop environments
      # https://github.com/NixOS/nixpkgs/issues/409986
      etc."xdg/menus/applications.menu".source =
        "${pkgs.kdePackages.plasma-workspace}/etc/xdg/menus/plasma-applications.menu";
      # KIO falls back to konsole when kdeglobals names no terminal. Set it in
      # the system-wide copy so ~/.config/kdeglobals stays writable for KDE.
      etc."xdg/kdeglobals".text = lib.generators.toINI { } {
        General.TerminalApplication = cfg.terminal;
      };
    };
    services.udisks2.enable = mkIf cfg.udisk2 true;
  };
}
