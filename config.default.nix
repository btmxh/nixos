# Portable configuration: the app toggles and settings that do not depend on
# who owns the machine or what hardware is inside it.
#
# Machine-specific values (identity, disks, GPU, file paths) live in
# config.user.nix, which is not tracked by git. CI substitutes config.ci.nix
# for it, so the toggles below are what CI actually builds.
{
  config,
  lib,
  pkgs,
  ...
}:
{
  config = {
    nixpkgs.config.allowUnfree = true;

    mine = {
      system = {
        # DMS draws the network and bluetooth panels itself, so the applet tray
        # icons would be a second copy of the same job in the same session.
        # Left as toggles rather than dropped from the modules, since a panel
        # and an applet stop being the same thing if the shell ever stops
        # covering one of them.
        bluetooth = {
          enable = true;
          applet = false;
        };
        boot.systemd.enable = true;
        timezone.enable = true;
        # DMS's battery widget and its control centre battery panel are both
        # driven from UPower over D-Bus, and neither falls back to sysfs. With
        # this off the bar silently drops the widget instead of showing a
        # placeholder, so it is on for every machine, battery or not.
        upower.enable = true;
        networking.networkmanager = {
          enable = true;
          applet = false;
        };
        theme.dark.enable = true;
        udev.stlink.enable = true;
        tablet.otd.enable = true;
      };

      services = {
        audio.pipewire.enable = true;
        remap.interception-tools.enable = true;
        openssh.enable = true;
        mosh.enable = true;
        angrr.enable = true;
        cloudflare-warp.enable = true;
        # Remote desktop from the iPad, through the Moonlight app.
        sunshine.enable = true;
        # `extmon` overrides it by hand.
        external-monitor.enable = true;
      };

      # Toggle board. Paths and identities for individual apps are set in
      # config.user.nix.
      apps = {
        # Both compositors stay installed so either session is one login
        # away. They never run at the same time, so nothing conflicts.
        #
        # DankMaterialShell draws the bar, the wallpaper, the lock screen, the
        # notification centre and the launcher for both of them, so waybar,
        # hyprpaper, hyprlock, mako and rofi are off. Re-enabling any of them
        # means two of those doing the same job in the same session.
        wm = {
          hyprland.enable = true;
          niri.enable = true;
          dankMaterialShell.enable = true;
          hyprpaper.enable = false;
          waybar.enable = false;
        };
        terminal.ghostty.enable = true;
        launcher.rofi.enable = false;
        screenshot = {
          grimblast.enable = true;
          obs.enable = true;
        };
        cli = {
          brightness.enable = true;
          jq.enable = true;
          media.enable = true;
          yt-dlp.enable = true;
        };
        notification.mako = {
          enable = false;
          # Kept for the record: mako's sound setting only means anything if
          # mako itself is on, and DMS plays its own notification sounds.
          sound.enable = true;
        };
        clipboard.wl-clipboard.enable = true;
        graphics = {
          inkscape.enable = true;
          kdenlive.enable = true;
        };
        browser = {
          firefox.enable = true;
          google-chrome.enable = true;
          zen = {
            enable = true;
            default = true;
          };
        };

        chat.discord.enable = true;
        games = {
          prism.enable = true;
          osu_lazer.enable = true;
        };
        study.anki.enable = true;
        editor.nvim = {
          enable = true;
          default = true;
          lsp.skipInstallServers = true;
        };
        editor.helix.enable = true;
        filemanager.dolphin = {
          enable = true;
          udisk2 = true;
        };
        dev = {
          antigravity.enable = true;
          claude-code = {
            enable = true;
            voice.enable = true;
          };
          codex.enable = true;
          opencode.enable = true;
          t3code = {
            enable = true;
            daemon.enable = true;
          };
          python.enable = true;
          git = {
            enable = true;
            defaultBranch = "master";
          };
          docker = {
            enable = true;
            customPath.enable = true;
            hostDns.enable = true;
          };
        };
        download.qbittorrent.enable = true;
        cli.zoxide.enable = true;
        cli.comma.enable = true;
        i18n.fcitx5.enable = true;
        shell = {
          direnv.enable = true;
          bash.rebuild.enable = true;
        };
        wiki.personal_mediawiki.enable = true;
        viewer = {
          foliate.enable = true;

          mpv = {
            enable = true;
            default = true;
            bluray.enableAACS = true;
          };

          spotify = {
            enable = true;
            # The Soloist runs on the edge VPS (musiclib-rs docs/radio.md);
            # `soloist ctl` here talks to it through SOLOIST_WS.
            soloist.enable = false;
          };

          imv = {
            enable = true;
            default = true;
          };

          sioyek = {
            enable = true;
            default = true;
          };
        };
      };
    };

    programs.steam = {
      enable = true;
      remotePlay.openFirewall = true; # Open ports in the firewall for Steam Remote Play
      dedicatedServer.openFirewall = true; # Open ports in the firewall for Source Dedicated Server
      localNetworkGameTransfers.openFirewall = true; # Open ports in the firewall for Steam Local Network Game Transfers
    };

    services = {
      mediamtx = {
        enable = true;

        settings = {
          # RTMP ingest
          rtmp = true;
          rtmpAddress = ":1935";

          # WebRTC playback
          webrtc = true;
          webrtcAddress = ":8889";
          webrtcAdditionalHosts = [ "192.168.0.104" ];

          # Optional HLS
          hls = false;

          paths = {
            all = {
              source = "publisher";
            };
          };
        };
      };

      # Tailscale: private access to local services from phone etc.
      tailscale = {
        enable = true;
        # Exit node: the phone can route all its traffic through this laptop.
        # "server" turns on IPv4/IPv6 forwarding.
        useRoutingFeatures = "server";
        extraSetFlags = [
          "--operator=${config.mine.user.name}"
          "--advertise-exit-node"
        ];
      };

      # Keep the exit node up with the lid closed while plugged in. On battery
      # the lid still suspends.
      logind.settings.Login.HandleLidSwitchExternalPower = "ignore";
    };
    networking = {
      firewall = {
        interfaces.tailscale0.allowedTCPPorts = [
          4173 # wtm
        ];
        allowedTCPPorts = [
          1935 # RTMP
          2305 # Steam Remote Play
          5173 # Vite
          5174 # Vite
          8889 # WebRTC
        ];
        allowedUDPPorts = [
          8189 # WebRTC ICE/UDP
        ];
      };
    };

    # WARP's tunnel MTU is 1300, and tailscaled's outer WireGuard packets to
    # peers go through it. The default 1280 inner MTU plus ~80B overhead gets
    # dropped, stalling TLS handshakes. 1200 fits.
    systemd.services.tailscaled.environment.TS_DEBUG_MTU = "1200";

    nix = {
      settings = {
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        # Hardlink identical store files: as paths are added, plus a periodic
        # pass to catch anything added before auto-optimise was on.
        auto-optimise-store = true;
      };
      optimise.automatic = true;
    };

    # This value determines the NixOS release from which the default
    # settings for stateful data, like file locations and database versions
    # on your system were taken. It‘s perfectly fine and recommended to leave
    # this value at the release version of the first install of this system.
    # Before changing this value read the documentation for this option
    # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
    system.stateVersion = "26.05"; # Did you read the comment?
  };
}
