{
  description = "Initial nix-darwin system flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    # Terraform pinned to 1.17.2 (SpoilerSafe pins it exactly; 2026-12-12)
    nixpkgs-terraform.url = "github:NixOS/nixpkgs/478c8314389ef60a6286b825d8ab363ab62f73bd";
    # betterleaks pinned to 1.10.1 (SpoilerSafe CI pins it exactly; 2026-12-12)
    nixpkgs-betterleaks.url = "github:NixOS/nixpkgs/aa994752b26810444f71141fd14eb427c0748824";
    nix-darwin.url = "github:LnL7/nix-darwin";
    pwndbg.url = "github:pwndbg/pwndbg";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Homebrew itself — pinned to a release tag; bump this when homebrew-core outruns it
    brew-src = {
      url = "github:Homebrew/brew/7.0.16";
      flake = false;
    };
    nix-homebrew = {
      url = "github:zhaofengli/nix-homebrew";
      inputs.brew-src.follows = "brew-src";
    };

    # Optional: Declarative tap management
    homebrew-core = {
      url = "github:homebrew/homebrew-core";
      flake = false;
    };
    homebrew-cask = {
      url = "github:homebrew/homebrew-cask";
      flake = false;
    };
  };
  outputs = inputs@{ self, nix-darwin, nixpkgs, nix-homebrew, homebrew-core, homebrew-cask, home-manager, pwndbg, ... }:
  let
    configuration = { pkgs, config, ... }:
    let
      # Mac App Store apps — declared here for self-documentation, installed
      # via the per-user LaunchAgent below so mas runs in your App Store
      # session instead of as root during activation.
      masApps = {
        "Final Cut Pro"        = 424389933;
        "Kindle"               = 302584613;
        "Obsidian Web Clipper" = 6720708363;
        "Remarkable"           = 1276493162;
        "Things 3"             = 904280696;
        "Xcode"                = 497799835;
        "Yubico Authenticator" = 1497506650;
      };
      masBin = "/opt/homebrew/bin/mas";  # brew's mas 6.x; or "${pkgs.mas}/bin/mas"
      masInstallScript = pkgs.writeShellScript "mas-install-apps" ''
        set -u
        MAS=${masBin}
        if [ ! -x "$MAS" ]; then
          echo "mas not found at $MAS (is the 'mas' brew installed?)" >&2
          exit 0
        fi
        installed="$("$MAS" list 2>/dev/null | awk '{print $1}')"
        ensure() {
          if printf '%s\n' "$installed" | grep -qx "$1"; then
            echo "ok: $2 ($1)"
          else
            echo "installing: $2 ($1)"
            "$MAS" install "$1" || "$MAS" get "$1" || echo "FAILED: $2 ($1)" >&2
          fi
        }
        ${pkgs.lib.concatStringsSep "\n        " (pkgs.lib.mapAttrsToList
          (name: id: "ensure ${toString id} ${pkgs.lib.escapeShellArg name}") masApps)}
      '';
    in {

        #nix.settings = {
        #    trusted-users = [ "root" "bear" ];
        #};
      nixpkgs.config.allowUnfree = true; # allow installation of unfree/paid apps

      # List packages installed in system profile. To search by name, run:
      # $ nix-env -qaP | grep wget
      environment.systemPackages =
	[ inputs.pwndbg.packages.${pkgs.stdenv.hostPlatform.system}.pwndbg-lldb
          pkgs.alacritty
          pkgs.atuin
          (import inputs.nixpkgs-betterleaks { system = pkgs.stdenv.hostPlatform.system; }).betterleaks
	  pkgs.colorls
	  pkgs.curl
          pkgs.discord
	  pkgs.git
          pkgs.gitleaks
	  pkgs.gh
          #pkgs.ghostty
	  pkgs.gnupg
	# pkgs.google-chrome # moved to brew
	  pkgs.jq
          pkgs.libfido2
          pkgs.mkalias # have nix make aliases instead of symlinks for installed apps
	  pkgs.nodejs_22
	  (pkgs.pnpm_10.override { nodejs = pkgs.nodejs_22; })
          pkgs.oh-my-zsh
          pkgs.openssh
	  pkgs.neovim
	  pkgs.raycast
          pkgs.rsync
        # pkgs.signal-desktop # moved to brew for better upgrade supportability
          pkgs.ssm-session-manager-plugin
	  pkgs.slack
          (import inputs.nixpkgs-terraform { system = pkgs.stdenv.hostPlatform.system; config.allowUnfree = true; }).terraform
          pkgs.tmux
        #  pkgs.virtualbox
	  pkgs.wget
          pkgs.xcodes
          pkgs.yubikey-manager
          pkgs.zsh-autosuggestions
          pkgs.zsh-powerlevel10k
          pkgs.zsh-syntax-highlighting
          # For NSA codebreaker challenge:
          pkgs.volatility3
          pkgs.p7zip
          pkgs.binutils
          pkgs.yara
          pkgs.upx
        ];

      homebrew = {
        enable = true;
          # taps = [
          #   "pwndbg/tap"
          #   "anomalyco/tap"
          # ];
	brews = [
          "act"
          "awscli"
          "bear"
          "boost"
          "cmake"
          "cmake-docs"
          "copilot"
          "coreutils"
          "dotnet"
          "fastlane"
          "ffmpeg"
          "gcc"
          # "pwndbg/tap/pwndbg-lldb" # couldn't get this to work right
          "get_iplayer"
          "git-lfs"
          "ghidra"
          "googletest"
          "graphviz"
          "grip"
          "lima"
          "lima-additional-guestagents"
          "markdownlint-cli"
	  "mas" # note: requires xcode-select, which I could not figure out how to install via nix
          "minio-mc"
          "nmap"
          "ollama"
          "picocom"
          "pyenv"
          "pyenv-virtualenv"
          "qemu"
          "rclone"
          "rust"
          "sevenzip"
          "sqlite"
          "swiftlint"
          "telnet"
          "tlrc"
          "tree-sitter-cli"
          "virtualenv"
          "watch"
          "wireshark"
          "yt-dlp"
	];
	casks = [
          "1password"
          "1password-cli"
          "actual"
          "adobe-acrobat-pro"
          "anki"
          #"antigravity"
          #"antigravity-ide"
          "microsoft-azure-storage-explorer"
          "balenaetcher"
          "carbon-copy-cloner"
          "claude"
          "claude-code"
          "claude-duet"
          "cursor"
          "cyberduck"
          "daisydisk"
          "dropbox"
          "firefox"
          "ghostty"
          "gimp"
          "gitkraken"
          "gitkraken-cli"
          "google-chrome"
          "granola"
          "hey-desktop"
          "home-assistant"
          "jupyterlab-app"
          "karabiner-elements"
          "microsoft-office"
          "microsoft-teams"
          "mullvad-vpn"
          "obsidian"
	  "orbstack"
	  "orion"
          "pycharm"
          "raspberry-pi-imager"
          "rustrover"
          "signal"
          "superduper"
          "tailscale-app"
          "telegram"
          "tigervnc"
          "timemachineeditor"
          "tor-browser"
          "tower"
          "utm"
          "visual-studio-code@insiders"
          "whatsapp"
          "wireshark-app"
          "xquartz"
          "zed"
          "zoom"
	];
	onActivation.cleanup = "zap";
	onActivation.autoUpdate = true;
	onActivation.upgrade = true;
      };

      fonts.packages = [
        pkgs.meslo-lgs-nf
        pkgs.nerd-fonts.jetbrains-mono
        ];

      # Enable powerlevel10k for zsh
      programs.zsh.promptInit = "source ${pkgs.zsh-powerlevel10k}/share/zsh-powerlevel10k/powerlevel10k.zsh-theme";
      # script from https://gist.github.com/elliottminns/211ef645ebd484eb9a5228570bb60ec3#file-nix-darwin-activation-nix to set up aliases instead of symlinks
      system.activationScripts.applications.text = let
        env = pkgs.buildEnv {
          name = "system-applications";
          paths = config.environment.systemPackages;
          pathsToLink = [ "/Applications" ];
        };
      in
        pkgs.lib.mkForce ''
          # Set up applications.
          echo "setting up /Applications..." >&2
          rm -rf /Applications/Nix\ Apps
          mkdir -p /Applications/Nix\ Apps
          find ${env}/Applications -maxdepth 1 -type l -exec readlink '{}' + |
          while read -r src; do
            app_name=$(basename "$src")
            echo "copying $src" >&2
            ${pkgs.mkalias}/bin/mkalias "$src" "/Applications/Nix Apps/$app_name"
            done
          '';

      # Auto upgrade nix package and the daemon service.
      # services.nix-daemon.enable = true; # removed because no longer used per error message
      # nix.package = pkgs.nix;

      # Necessary for using flakes on this system.
      nix.settings.experimental-features = "nix-command flakes";

      # Keep the Nix store from growing without limit.
      # Every Sunday at 03:00, delete system generations older than 14 days
      # and everything in the store that nothing refers to any more.
      nix.gc.automatic = true;
      nix.gc.interval = { Weekday = 0; Hour = 3; Minute = 0; };
      nix.gc.options = "--delete-older-than 14d";

      # Replace identical files in the store with links to one copy.
      nix.optimise.automatic = true;

      # Safety net during builds: if free disk space falls below 20 GB,
      # collect garbage until 60 GB is free.
      nix.settings.min-free = 21474836480;
      nix.settings.max-free = 64424509440;

      # Enable alternative shell support in nix-darwin.
      # programs.fish.enable = true;
      programs.zsh.enable = true;

      # Add Nix OpenSSH to the PATH
      environment = {
        shellInit = ''
          export PATH="/run/current-system/sw/bin:$PATH"
          export CC=/opt/homebrew/bin/gcc-14
          export CXX=/opt/homebrew/bin/g++-14
        '';
      };

      # Enable tailscale
        #services.tailscale.enable = true;
      # Enable oh-my-zsh
      #oh-my-zsh = {
      #  enable = true;
      #  plugins = [ ];
      #  theme = "agnoster";
      #};

      # Enable sudo with touch id
      security.pam.services.sudo_local.touchIdAuth = true;

      # Configure home-manager
      users.users.bear.home = "/Users/bear";
      home-manager.backupFileExtension = "backup";
      # nix.configureBuildUsers = true; # removed because no longer used per error message
      # nix.useDaemon = true; # removed because no longer used per error message

      # MacOS System Defaults
      system.defaults = {
        dock.autohide = true;
	dock.autohide-delay = 0.0;
	dock.autohide-time-modifier = 0.0;
        dock.mineffect = "scale";
        dock.minimize-to-application = false;
	dock.orientation = "left";
	dock.persistent-apps = [
        # "${pkgs.alacritty}/Applications/Alacritty.app"
        # "/Applications/Ghostty.app/"
	  "/System/Applications/Calendar.app"
          "/System/Applications/System Settings.app"
          "/Applications/1Password.app/"
          "/Applications/Orion.app/"
          "/Applications/Safari.app/"
          "/System/Applications/Messages.app/"
          # Apps in Nix Apps folder don't play well in dock
          #"/Applications/Nix Apps/Google Chrome.app"
          #"/Applications/Nix Apps/Slack.app"
          #"/Applications/Nix Apps/Signal.app"
	];
        # Commented out because didn't work well
          #dock.persistent-others = [
          #  "~/Documents"
          #  "~/Downloads"
          #];
        #dock.mru-spaces = false; # commented due to not working right
        finder.AppleShowAllExtensions = true;
        finder.FXEnableExtensionChangeWarning = false;
        finder.FXPreferredViewStyle = "clmv";
        finder.ShowPathbar = true;
        finder.ShowStatusBar = true;
        finder._FXShowPosixPathInTitle = true;
        finder._FXSortFoldersFirst = true;
	loginwindow.GuestEnabled = false;
        loginwindow.LoginwindowText = "Bear's MacBook Pro";
        magicmouse.MouseButtonMode = "TwoButton";
        NSGlobalDomain = {
        "com.apple.trackpad.trackpadCornerClickBehavior" = 1;
        "com.apple.trackpad.enableSecondaryClick" = true;
	AppleICUForce24HourTime = true;
	AppleInterfaceStyle = "Dark";
        InitialKeyRepeat = 15; # commented due to not working right
        KeyRepeat = 2; # commented due to not working right
        NSAutomaticCapitalizationEnabled = false;
        NSAutomaticInlinePredictionEnabled = false;
        NSAutomaticPeriodSubstitutionEnabled = false;
        NSAutomaticSpellingCorrectionEnabled = false;
        };
        screencapture.location = "~/Pictures/screenshots";
        screensaver.askForPasswordDelay = 5;
        trackpad.TrackpadRightClick = true;
      };

      system.keyboard.enableKeyMapping = true;

      system.keyboard.remapCapsLockToEscape = true;

      # Allow building and running binaries for x86_64 and aarch64 (enabled by Rosetta 2)
      nix.extraOptions = ''
        extra-platforms = x86_64-darwin aarch64-darwin
      '';

      # Linux builder provided by NixOS VM that works on Apple Silicon & Intel Macs
      nix.linux-builder.enable = true;

      # Set Git commit hash for darwin-version.
      system.configurationRevision = self.rev or self.dirtyRev or null;

      # Used for backwards compatibility, please read the changelog before changing.
      # $ darwin-rebuild changelog
      system.stateVersion = 5;
      documentation.doc.enable = false;

      # Install declared Mac App Store apps on EVERY switch, in the logged-in
      # user's App Store session. Activation runs as root, which mas can't use,
      # so we hop into the user's GUI session with `launchctl asuser` + `sudo -u`.
      system.activationScripts.postActivation.text = ''
        masUser="bear"   # or: ${config.system.primaryUser}
        consoleUser="$(/usr/bin/stat -f '%Su' /dev/console 2>/dev/null || true)"
        if [ "$consoleUser" = "$masUser" ]; then
          uid="$(/usr/bin/id -u "$masUser")"
          echo "Installing declared Mac App Store apps as $masUser..." >&2
          /bin/launchctl asuser "$uid" /usr/bin/sudo -u "$masUser" ${masInstallScript} || true
        else
          echo "Skipping mas install: '$masUser' is not the console user (logged in: '$consoleUser')." >&2
        fi
      '';

      # The platform the configuration will be used on.
      nixpkgs.hostPlatform = "aarch64-darwin";
    };
  in
  {
    # Build darwin flake using:
    # $ darwin-rebuild build --flake .#macbookpro-2024
    darwinConfigurations."macbookpro-2024" = nix-darwin.lib.darwinSystem {
      modules = [ 
        ({ config, ... }: {
          homebrew.taps = builtins.attrNames config.nix-homebrew.taps;
        })
        configuration
        nix-homebrew.darwinModules.nix-homebrew
        {
          nix-homebrew = {
            # Install Homebrew under the default prefix
            enable = true;

            # Apple Silicon Only: Also install Homebrew under the default Intel prefix for Rosetta 2
            enableRosetta = true;

            # User owning the Homebrew prefix
            user = "bear";

            # Optional: Declarative tap management
            taps = {
              "homebrew/homebrew-core" = homebrew-core;
              "homebrew/homebrew-cask" = homebrew-cask;
            };

            # Optional: Enable fully-declarative tap management
            #
            # With mutableTaps disabled, taps can no longer be added imperatively with `brew tap`.
            mutableTaps = false;
          };
        }
        {
          environment.systemPath = [ "/opt/homebrew/bin" "/opt/homebrew/sbin" ];
        }
	home-manager.darwinModules.home-manager {
          home-manager.useGlobalPkgs = true;
	  home-manager.useUserPackages = true;
	  home-manager.users.bear = import ./home.nix;
	}
        {
          system.primaryUser = "bear";
        }
#        # Add overlay for libgit2
#        ({ pkgs, ... }: {
#          nixpkgs.overlays = [
#            (self: super: {
#              libgit2 = super.libgit2.overrideAttrs (oldAttrs: rec {
#                buildInputs = (oldAttrs.buildInputs or []) ++ [ super.zlib super.libssh2 super.pcre2 ];
#                cmakeFlags = (oldAttrs.cmakeFlags or []) ++ [
#                  "-DUSE_BUNDLED_ZLIB=OFF"
#                  "-DUSE_HTTP_PARSER=system"
#                  "-DUSE_SSH=ON"
#                  "-DREGEX_BACKEND=pcre2"
#                ];
#                CFLAGS = "${oldAttrs.CFLAGS or ""} -Wno-error=deprecated-non-prototype -Wno-error=macro-redefined";
#                CXXFLAGS = "${oldAttrs.CXXFLAGS or ""} -Wno-error=deprecated-non-prototype -Wno-error=macro-redefined";
#              });
#            })
#          ];
#        })
      ];
    };

    # Expose the package set, including overlays, for convenience.
    darwinPackages = self.darwinConfigurations."macbookpro-2024".pkgs;
  };
}
