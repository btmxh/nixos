{
  config,
  pkgs,
  lib,
  ...
}:
let
  inherit (lib) mkEnableOption mkIf;
  inherit (config.mine) user;
  cfg = config.mine.system.theme.dark;
in
{
  options.mine.system.theme.dark = {
    enable = mkEnableOption "Enable dark theme";
  };

  config = mkIf cfg.enable {
    home-manager.users.${user.name} = {
      dconf.settings = {
        "org/gnome/desktop/interface" = {
          color-scheme = "prefer-dark";
        };
      };

      gtk = {
        enable = true;
        theme = {
          name = "Adwaita-dark";
          package = pkgs.gnome-themes-extra;
        };
        gtk4.theme = null;
      };

      systemd.user.sessionVariables = config.home-manager.users.${user.name}.home.sessionVariables;
    };

    qt = {
      enable = true;
      platformTheme = "gnome";
      style = "adwaita-dark";
    };

    # The gnome platform theme hands Qt's colour and file dialogs to GTK3,
    # which aborts the whole app if its own GSettings schemas are missing.
    # Qt apps are not wrapped with them, so put them in the session instead.
    environment.sessionVariables.XDG_DATA_DIRS = [
      "${pkgs.gtk3}/share/gsettings-schemas/${pkgs.gtk3.name}"
    ];
  };
}
