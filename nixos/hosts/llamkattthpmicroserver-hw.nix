{
  config,
  lib,
  modulesPath,
  ...
}:

{
  imports = [ (modulesPath + "/installer/scan/not-detected.nix") ];

  # Use the GRUB 2 boot loader.

  boot = {
    loader = {
      grub = {
        enable = true;
        efiSupport = false;
        efiInstallAsRemovable = false;
        device = "/dev/disk/by-id/ata-Hitachi_HTS545025B9SA02_100823PBL200CSJSLARN";
      };
      efi = {
        efiSysMountPoint = "/boot";
        canTouchEfiVariables = false;
      };
    };
    initrd = {
      availableKernelModules = [
        "ehci_pci"
        "ahci"
        "uhci_hcd"
        "xhci_pci_renesas"
        "hpsa"
        "sd_mod"
      ];
      kernelModules = [ ];
    };
    kernelModules = [
      "kvm-intel"
      "sg"
      "hpvsa"
    ];
    extraModulePackages = [ ];
    kernel.sysctl."net.ipv4.ip_forward" = 1;
  };

  fileSystems."/" = {
    device = "/dev/disk/by-uuid/ac59cbf2-1334-44be-8911-cc77fffa9ec1";
    fsType = "ext4";
  };

  fileSystems."/mnt/raid" = {
    device = "/dev/disk/by-uuid/4e9a3222-6a39-4002-8cd1-6839eaba5b7e";
    fsType = "ext4";
  };

  networking.useDHCP = lib.mkDefault true;

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware = {
    cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
    raid.HPSmartArray.enable = true;
  };

  system.stateVersion = "25.05"; # Did you read the comment?
}
