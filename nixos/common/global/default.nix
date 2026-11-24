# This file (and the global directory) holds config that i use on all hosts
{
  pkgs,
  inputs,
  outputs,
  ...
}:
{
  imports = [

    inputs.chaotic.nixosModules.nyx-cache
    inputs.chaotic.nixosModules.nyx-overlay
    inputs.chaotic.nixosModules.nyx-registry

    outputs.nixosModules.piavpn

    ./home-manager.nix
    ./nix.nix
    ./pipewire.nix
    # ./gnome.nix
    # ./kde.nix
    ./nix.nix
    ./shells.nix
    ./firewall.nix
    ./fonts.nix
    # ./ibus.nix
    #./fcitx5.nix
    ./distrobox.nix
    ./locale.nix
    ./nix-index.nix
    ./programs.nix
    ./gst.nix
  ];

  nixpkgs = {
    # You can add overlays here
    overlays = [
      # Add overlays your own flake exports (from overlays and pkgs dir):
      outputs.overlays.additions
      outputs.overlays.modifications
      outputs.overlays.unstable-packages

      # You can also add overlays exported from other flakes:
      # neovim-nightly-overlay.overlays.default

      # Or define it inline, for example:
      # (final: prev: {
      #   hi = final.hello.overrideAttrs (oldAttrs: {
      #     patches = [ ./change-hello-to-hi.patch ];
      #   });
      # })
    ];
    # Configure our nixpkgs instance
    config = {
      # Disable if you don't want unfree packages
      allowUnfree = true;
    };
  };

  services.piavpn.enable = true;

  # # Logitech Side buttons over bluetooth
  services.evremap = {
    enable = true;
    settings = {
      device_name = "Logitech Signature M650";
      remap = [
        {
          input = [ "BTN_BACK" ];
          output = [ "BTN_SIDE" ];
        }
        {
          input = [ "BTN_FORWARD" ];
          output = [ "BTN_EXTRA" ];
        }
      ];
    };
  };

  # # Set your time zone.
  # time.timeZone = "Europe/Berlin";
  services.automatic-timezoned.enable = true;

  environment.systemPackages = with pkgs; [
    wget
    curl
    git
    git-lfs
    sbctl
    libimobiledevice
    ifuse # optional, to mount using 'ifuse'
  ];

  services.usbmuxd.enable = true;
  boot.binfmt.emulatedSystems = [ "aarch64-linux" ];
  boot.binfmt.preferStaticEmulators = true;

  # Enable Flatpak and Ratbagd
  services.flatpak.enable = true;

  # Be able to control wifi
  networking.wireless.userControlled = true;
  services.tailscale.enable = true;
  services.tailscale.useRoutingFeatures = "client";

  networking.networkmanager.plugins = with pkgs; [
    networkmanager-openvpn
    networkmanager-openconnect
  ];

  # For firmware updates
  services.fwupd.enable = true;

  zramSwap.enable = true;

  programs.nix-ld.enable = true;

  services.btrfs.autoScrub.enable = true;
  services.fstrim.enable = true;

  # FPGA UDev Rules
  services.udev.extraRules = ''
    # USB Blaster
    SUBSYSTEM=="usb", ATTR{idVendor}=="09fb", ATTR{idProduct}=="6001", MODE="0666"

    # FTDI Bridge
    SUBSYSTEM=="usb", ATTR{idVendor}=="0403", ATTR{idProduct}=="6015", MODE="0666"

    # Radiomaster TX15 as USB joystick
    SUBSYSTEM=="input", KERNEL=="event*", ENV{ID_INPUT_JOYSTICK}=="1", ENV{ID_BUS}=="usb", ATTRS{idVendor}=="1209", ATTRS{idProduct}=="4f54", MODE="0666", TAG+="uaccess"

    # STM32 Virtual COM Port (Normal mode)
    SUBSYSTEM=="usb", ATTRS{idVendor}=="0483", ATTRS{idProduct}=="5740", MODE="0666", GROUP="dialout"
    KERNEL=="ttyACM*", ATTRS{idVendor}=="0483", ATTRS{idProduct}=="5740", MODE="0666", GROUP="dialout"

    # STM32 DFU Bootloader (Flashing mode)
    SUBSYSTEM=="usb", ATTRS{idVendor}=="0483", ATTRS{idProduct}=="df11", MODE="0666", GROUP="dialout"
  '';

}
