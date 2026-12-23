{
  lib,
  config,
  pkgs,
  inputs,
  nixosModulesPath,
  ...
}:
let
  inherit (config.mine) user;
in
{
  imports = [
    ./compat.nix
    (nixosModulesPath + "/services/networking/tailscale.nix")
  ];

  nixpkgs.hostPlatform = "aarch64-linux";

  mine = {
    user = {
      enable = true;
      home-manager.enable = true;
    };
    apps = {
      cli = {
        comma.enable = true;
        jq.enable = true;
        zoxide.enable = true;
      };
      dev = {
        git.enable = true;
        zip.enable = true;
      };
      editor.nvim = {
        enable = true;
        default = true;
        minimal = true;
      };
    };
  };

  environment = {
    systemPackages = [
      inputs.system-manager.packages.aarch64-linux.default
    ]
    ++ (with pkgs; [
      btop
      fastfetch-unwrapped
      # Headless PulseAudio null sink (parec) + Opus encoder for streaming
      # Spotify audio from Soloist through musiclib-edge.
      pulseaudio
      ffmpeg-headless
    ]);

    etc = {
      hostname = {
        text = "fraude\n";
        mode = "0644";
        replaceExisting = true;
      };
      # Debian's sshd reads this before its own sshd_config, first value wins.
      "ssh/sshd_config.d/00-hardening.conf" = {
        text = ''
          PermitRootLogin no
          PubkeyAuthentication yes
          PasswordAuthentication no
          KbdInteractiveAuthentication no
          PermitEmptyPasswords no
        '';
        mode = "0644";
        replaceExisting = true;
      };
    };
  };

  # The login itself is state, it stays in /var/lib/tailscale.
  services.tailscale = {
    enable = true;
    extraSetFlags = [
      "--hostname=fraude"
      "--operator=${user.name}"
    ];
  };

  home-manager.users.${user.name}.programs = {
    # No Wayland here. Without a register, "+y still reaches the clipboard of the
    # machine we came from over SSH (OSC 52).
    nixvim = {
      enableMan = false;
      clipboard = {
        providers.wl-copy.enable = lib.mkForce false;
        register = lib.mkForce null;
      };
    };
    starship = {
      enable = true;
      settings = import ../../modules/nixos/user/starship/settings.nix;
    };
    bash = {
      shellAliases = {
        ls = "ls --color=auto";
        ll = "ls -l";
        la = "ls -A";
        l = "ls -CF";
      };
      # The shared one runs `zoxide init` in every shell. Over `ssh fraude cmd`
      # zoxide is not in PATH yet, and programs.zoxide already hooks bash.
      bashrcExtra = lib.mkForce "";
    };
  };

  # Debian keeps owning /etc/passwd, /etc/shadow and /etc/group. A mistake there
  # can lock us out over SSH.
  services.userborn.enable = false;
  # No Nix-made setuid binaries, Debian's sudo and mount are used.
  security.enableWrappers = false;

  nix = {
    enable = true;
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
      # A trusted user is root without a password. sudo asks for one here.
      trusted-users = lib.mkForce [ "root" ];
      extra-substituters = [ "https://cache.numtide.com" ];
      extra-trusted-public-keys = [
        "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
        # Local signing key on ep44 for cross-compiled musiclib-edge pushes.
        "musiclib-edge-ep44:0QUMW5xYXSVYB1R0J/wJqQ8rG40XAj0JZZBHgEnkn/4="
      ];
      auto-optimise-store = true;
      # 2 GB RAM, 4 slow cores
      max-jobs = 1;
      cores = 3;
    };
  };

  # nix.gc does not exist in system-manager, and the eMMC is only 14 GB.
  systemd.services.nix-gc = {
    description = "Nix garbage collection";
    serviceConfig.Type = "oneshot";
    script = "exec ${pkgs.nix}/bin/nix-collect-garbage --delete-older-than 14d";
  };
  systemd.timers.nix-gc = {
    description = "Weekly Nix garbage collection";
    wantedBy = [ "timers.target" ];
    timerConfig = {
      OnCalendar = "weekly";
      Persistent = true;
      RandomizedDelaySec = "1h";
    };
  };
}
