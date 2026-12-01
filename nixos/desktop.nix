# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).
{
  inputs,
  outputs,
  config,
  pkgs,
  lib,
  secrets,
  ...
}: {
  nixpkgs = {
    # You can add overlays here
    overlays = [
      # Add overlays your own flake exports (from overlays and pkgs dir):
      outputs.overlays.additions
      outputs.overlays.modifications
      outputs.overlays.unstable-packages
      inputs.nur.overlays.default

      # You can also add overlays exported from other flakes:
      # neovim-nightly-overlay.overlays.default

      # Or define it inline, for example:
      # (final: prev: {
      #   hi = final.hello.overrideAttrs (oldAttrs: {
      #     patches = [ ./change-hello-to-hi.patch ];
      #   });
      # })
    ];
    # Configure your nixpkgs instance
    config = {
      # Disable if you don't want unfree packages
      allowUnfree = true;
    };
  };

  nix = let
    flakeInputs = lib.filterAttrs (_: lib.isType "flake") inputs;
  in {
    settings = {
      # Enable flakes and new 'nix' command
      experimental-features = "nix-command flakes";
      # Opinionated: disable global registry
      flake-registry = "";
      # Workaround for https://github.com/NixOS/nix/issues/9574
      nix-path = config.nix.nixPath;
      auto-optimise-store = true;
    };
    # Opinionated: disable channels
    channel.enable = false;

    # enable store garbage collect
    gc = {
      automatic = true;
      dates = "weekly";
      options = "--delete-older-than 7d";
    };

    # Opinionated: make flake registry and nix path match flake inputs
    registry = lib.mapAttrs (_: flake: {inherit flake;}) flakeInputs;
    nixPath = lib.mapAttrsToList (n: _: "${n}=flake:${n}") flakeInputs;
  };

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Enable Memtest86+ as a boot option
  boot.loader.systemd-boot.extraFiles."efi/memtest86/memtest.efi" =
    pkgs.memtest86plus.efi;

  boot.loader.systemd-boot.extraEntries."memtest86.conf" = ''
    title MemTest86+
    efi /efi/memtest86/memtest.efi
  '';

  # Weekly trim.
  services.fstrim.enable = true;

  # copy.fail and dirty Frag mitigation, until we're on a kernel that has it patched
  boot.extraModprobeConfig = ''
    install algif_aead ${pkgs.coreutils}/bin/false
    install esp4 ${pkgs.coreutils}/bin/false
    install esp6 ${pkgs.coreutils}/bin/false
    install rxrpc ${pkgs.coreutils}/bin/false
  '';
  boot.blacklistedKernelModules = [
    "algif_aead"
    "esp4"
    "esp6"
    "rxrpc"
  ];
  services.resolved = {
    enable = true;
    dnssec = "false";
  };

  # Enable networking
  networking.networkmanager.enable = true;

  # Set your time zone.
  time.timeZone = "America/Vancouver";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_CA.UTF-8";

  # Enable the X11 windowing system.
  services.xserver.enable = true;

  # Enable the KDE Plasma Desktop Environment.
  services.displayManager.sddm.enable = true;
  #services.xserver.desktopManager.plasma5.enable = true;
  services.desktopManager.plasma6.enable = true;

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  # Enable CUPS to print documents.
  services.printing.enable = true;
  services.avahi.enable = true;
  services.avahi.nssmdns4 = true;

  # keybase Encrypted file sync
  #workaround for an incorrect default.
  #systemd.user.services.kbfs.serviceConfig.PrivateTmp = lib.mkForce false;
  #systemd.user.services.keybase.serviceConfig.PrivateTmp = lib.mkForce false;
  #services.keybase.enable = true;
  #services.kbfs.enable = true;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # If you want to use JACK applications, uncomment this
    #jack.enable = true;

    # use the example session manager (no others are packaged yet so this is enabled by default,
    # no need to redefine it in your config for now)
    #media-session.enable = true;
  };

  # Enable system auto upgrade
  #system.autoUpgrade = {
  #  enable = true;
  #};

  # Enable tailscale
  services.tailscale.enable = true;
  systemd.services.tailscaled.after = lib.mkForce ["network-pre.target"];
  systemd.services.tailscaled.wants = lib.mkForce ["network-pre.target"];

  # Enable docker
  virtualisation = {
    containers.enable = true;
    oci-containers.backend = "podman";
    podman = {
      enable = true;
      dockerCompat = true;
    };
  };

  # Export X11 host to docker
  environment.shellInit = ''
    [ -n "$DISPLAY" ] && xhost +si:localuser:$USER || true
  '';

  # For rocksmith flake:
  nixpkgs.config.microsoftVisualStudioLicenseAccepted = true;
  home-manager.useGlobalPkgs = true;
  home-manager.useUserPackages = true;

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    arduino-ide
    distrobox
    docker
    #pkgs.wineasio # Rocksmith
    #pkgs.pkgsi686Linux.wineasio #Rocksmith
    crosspipe
    git-crypt
    kdePackages.bluedevil
    keybase
    keybase-gui
    godot
    heroic
    libusb1
    jq
    micronucleus # For digispark
    nmap
    outils
    orca-slicer
    pkgs.cifs-utils
    pkgs.itd
    freecad
    pkgs.unstable.rclone
    runc
    usbutils
    vim
    xorg.xhost
    #zoom-us
    virt-viewer
    pkgs.android-studio
  ];

  # Enable weylus for remote desktop access
  programs.weylus = {
    enable = true;
    openFirewall = true;
    users = ["afairbrother" "adam"];
  };

  #zsh settings
  environment.shells = with pkgs; [zsh];
  environment.pathsToLink = ["/share/zsh"];
  programs.zsh.enable = true;

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  services.openssh.enable = true;
  services.openssh.settings.X11Forwarding = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  #  networking.firewall.enable = false;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "23.05"; # Did you read the comment?

  #home-manager.users.afairbrother = { pkgs, ... }: {

  #};
}
