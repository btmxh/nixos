{
  description = "Nixos config flake";

  nixConfig = {
    extra-substituters = [ "https://cache.numtide.com" ];
    extra-trusted-public-keys = [ "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g=" ];
  };

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nixvim = {
      url = "github:nix-community/nixvim/main";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    # Typed programs.niri.settings plus build-time config validation. It also
    # replaces the nixpkgs programs.niri module outright, so the two cannot
    # both be active.
    niri = {
      url = "github:sodiboo/niri-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.nixpkgs-stable.follows = "nixpkgs";
    };

    # The Quickshell desktop shell that replaced waybar, hyprpaper, hyprlock,
    # mako and rofi. Pinned to /stable rather than master: master is where the
    # QML is developed and the docs themselves warn it may not build cleanly,
    # while stable tracks the 1.6 series that the nixpkgs package also carries.
    dms = {
      url = "github:AvengeMedia/DankMaterialShell/stable";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    waybar-src = {
      url = "github:Alexays/Waybar/master";
      flake = false;
    };

    # Intentionally does not follow our nixpkgs so packages hit cache.numtide.com
    # instead of rebuilding from scratch (e.g. t3code's pnpm/Rust deps).
    llm-agents.url = "git+https://github.com/numtide/llm-agents.nix";

    # Prebuilt package index for comma.
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Drives fraude, the Armbian TV box. Does not follow our nixpkgs on purpose:
    # with its own pin the aarch64 build is always in cache.numtide.com, and the
    # box never has to compile Rust. home-manager and nixvim have to match that
    # nixpkgs, hence the second copies.
    system-manager.url = "github:numtide/system-manager/release-26.11";
    home-manager-fraude = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "system-manager/nixpkgs";
    };
    nixvim-fraude = {
      url = "github:nix-community/nixvim/nixos-26.11";
      inputs.nixpkgs.follows = "system-manager/nixpkgs";
    };

    # Machine-specific config, kept out of git by living in a separate
    # directory. Defaults to the tracked throwing stub so a forgotten
    # --override-input fails loudly instead of building the wrong system.
    #   local:  --override-input personal path:/home/ayaneso/nix-personal
    #   CI:     --override-input personal path:./personal-ci
    personal = {
      url = "path:./personal";
      flake = false;
    };
  };

  outputs =
    {
      self,
      systems,
      nixpkgs,
      ...
    }@inputs:
    let
      forEachSystem = nixpkgs.lib.genAttrs (import systems);
    in
    {
      nixosConfigurations.mine = nixpkgs.lib.nixosSystem {
        specialArgs = { inherit inputs; };
        # pkgs = import nixpkgs { inherit system; config.allowUnfree = true;};
        modules = [
          ./hardware-configuration.nix
          ./config.default.nix
          (inputs.personal + "/config.user.nix")
          inputs.home-manager.nixosModules.default
          # Disables the nixpkgs programs.niri module in favour of its own.
          inputs.niri.nixosModules.niri
          # NixOS side of DMS: the packages, the systemd user service and the
          # polkit agent. The keybinds stay in the compositor modules.
          inputs.dms.nixosModules.dank-material-shell
          ./modules/nixos/system/boot/systemd.nix
          ./modules/nixos/system/locale/default.nix
          ./modules/nixos/system/networking/networkmanager.nix

          ./modules/nixos/system/theme/dark.nix
          ./modules/nixos/system/graphics/intel.nix
          ./modules/nixos/system/graphics/nvidia.nix
          ./modules/nixos/system/udev/stlink.nix
          ./modules/nixos/system/upower.nix
          ./modules/nixos/system/tablet/otd.nix
          ./modules/nixos/system/security/default.nix

          ./modules/nixos/system/bluetooth/default.nix
          ./modules/nixos/fonts/default.nix

          ./modules/nixos/services/audio/pipewire.nix
          ./modules/nixos/services/remap/interception-tools.nix
          ./modules/nixos/services/openssh/default.nix
          ./modules/nixos/services/mosh/default.nix
          ./modules/nixos/services/cloudflare-warp/default.nix
          ./modules/nixos/services/angrr/default.nix
          ./modules/nixos/services/external-monitor/default.nix
          ./modules/nixos/services/sunshine/default.nix

          ./modules/nixos/user/default.nix
          ./modules/nixos/user/agent.nix
          ./modules/nixos/user/home-manager/default.nix
          ./modules/nixos/user/starship/default.nix

          ./modules/nixos/apps/shell/bash.nix
          ./modules/nixos/apps/shell/direnv.nix
          ./modules/nixos/apps/cli/zoxide.nix
          ./modules/nixos/apps/cli/comma.nix

          ./modules/nixos/apps/i18n/fcitx5.nix

          ./modules/nixos/apps/browser/chromium.nix
          ./modules/nixos/apps/browser/firefox.nix
          ./modules/nixos/apps/browser/google-chrome.nix
          ./modules/nixos/apps/browser/zen.nix

          ./modules/nixos/apps/chat/discord.nix

          ./modules/nixos/apps/games/prism.nix
          ./modules/nixos/apps/games/osu_lazer.nix
          ./modules/nixos/apps/study/anki.nix

          ./modules/nixos/apps/dev/antigravity.nix
          ./modules/nixos/apps/dev/claude-code.nix
          ./modules/nixos/apps/dev/codex.nix
          ./modules/nixos/apps/dev/git.nix
          ./modules/nixos/apps/dev/llama-cpp.nix
          ./modules/nixos/apps/dev/opencode.nix
          ./modules/nixos/apps/dev/python.nix
          ./modules/nixos/apps/dev/rust.nix
          ./modules/nixos/apps/dev/docker.nix
          ./modules/nixos/apps/dev/t3code.nix
          ./modules/nixos/apps/dev/unzip.nix
          # ./modules/nixos/apps/dev/podman.nix

          ./modules/nixos/apps/download/qbittorrent.nix

          ./modules/nixos/apps/editor/nvim/default.nix
          ./modules/nixos/apps/editor/helix.nix

          ./modules/nixos/apps/filemanager/dolphin.nix
          ./modules/nixos/apps/graphics/inkscape.nix
          ./modules/nixos/apps/graphics/kdenlive.nix

          ./modules/nixos/apps/terminal/ghostty.nix
          ./modules/nixos/apps/launcher/rofi.nix
          ./modules/nixos/apps/screenshot/grimblast.nix
          ./modules/nixos/apps/screenshot/obs.nix
          ./modules/nixos/apps/cli/brightness.nix
          ./modules/nixos/apps/cli/jq.nix
          ./modules/nixos/apps/cli/media.nix
          ./modules/nixos/apps/cli/yt-dlp.nix
          ./modules/nixos/apps/notification/mako.nix
          ./modules/nixos/apps/clipboard/wl-clipboard.nix

          ./modules/nixos/apps/viewer/foliate.nix
          ./modules/nixos/apps/viewer/imv.nix
          ./modules/nixos/apps/viewer/mpv.nix
          ./modules/nixos/apps/viewer/sioyek.nix
          ./modules/nixos/apps/viewer/spotify.nix

          ./modules/nixos/apps/xdg/default.nix

          ./modules/nixos/apps/wm/dank-material-shell.nix
          ./modules/nixos/apps/wm/hyprland.nix
          ./modules/nixos/apps/wm/hyprpaper.nix
          ./modules/nixos/apps/wm/niri.nix
          ./modules/nixos/apps/wm/waybar/default.nix

          ./modules/nixos/apps/wiki/personal_mediawiki.nix
        ];
      };

      # Not NixOS: Armbian with system-manager on top. See hosts/fraude/README.md.
      systemConfigs.fraude = inputs.system-manager.lib.makeSystemConfig {
        specialArgs.inputs = inputs // {
          inherit (inputs.system-manager.inputs) nixpkgs;
          home-manager = inputs.home-manager-fraude;
          nixvim = inputs.nixvim-fraude;
        };
        modules = [
          ./hosts/fraude
          (inputs.personal + "/fraude.nix")

          ./modules/nixos/user/default.nix
          ./modules/nixos/user/home-manager/default.nix
          ./modules/nixos/apps/shell/bash.nix
          ./modules/nixos/apps/cli/comma.nix
          ./modules/nixos/apps/cli/jq.nix
          ./modules/nixos/apps/cli/zoxide.nix
          ./modules/nixos/apps/dev/git.nix
          ./modules/nixos/apps/dev/unzip.nix
          ./modules/nixos/apps/editor/nvim/default.nix
        ];
      };

      # Run the hooks with `nix fmt`.
      formatter = forEachSystem (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          inherit (self.checks.${system}.pre-commit-check) config;
          inherit (config) package configFile;
          script = ''
            ${pkgs.lib.getExe package} run --all-files --config ${configFile}
          '';
        in
        pkgs.writeShellScriptBin "pre-commit-run" script
      );

      # Run the hooks in a sandbox with `nix flake check`.
      # Read-only filesystem and no internet access.
      checks = forEachSystem (system: {
        pre-commit-check = inputs.git-hooks.lib.${system}.run {
          src = ./.;
          hooks = {
            nixfmt.enable = true;
            statix.enable = true;
            check-yaml.enable = true;
            end-of-file-fixer.enable = true;
            trim-trailing-whitespace.enable = true;
          };
        };
      });

      devShells = forEachSystem (system: {
        default =
          let
            pkgs = nixpkgs.legacyPackages.${system};
            inherit (self.checks.${system}.pre-commit-check) shellHook enabledPackages;
          in
          pkgs.mkShell {
            inherit shellHook;
            packages = with pkgs; [
              nixfmt
              nixd
            ];
            buildInputs = enabledPackages;
          };
      });
    };
}
