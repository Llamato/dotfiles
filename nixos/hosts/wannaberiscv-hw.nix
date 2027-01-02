{
  config,
  pkgs,
  lib,
  modulesPath,
  ...
}:
{
  imports = [ (modulesPath + "/installer/scan/not-detected.nix") ];
  boot = {
    kernelPackages = pkgs.linuxPackages_latest;
    initrd = {
      availableKernelModules = [
        "xhci_pci"
        "thunderbolt"
        "nvme"
        "usb_storage"
        "sd_mod"
      ];
      kernelModules = [ ];
    };
    loader = {
      systemd-boot.enable = true;
      efi.canTouchEfiVariables = true;
    };
    kernelModules = [ "kvm-intel" ];
    extraModulePackages = [ ];
  };

  fileSystems."/" = lib.mkDefault {
    device = "/dev/disk/by-uuid/ff07e809-a669-402f-9399-5967c20eb8b0";
    fsType = "f2fs";
  };

  fileSystems."/boot" = lib.mkDefault {
    device = "/dev/disk/by-uuid/06F4-E685";
    fsType = "vfat";
    options = [
      "fmask=0022"
      "dmask=0022"
    ];
  };

  swapDevices = [ ];

  nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
  hardware.graphics = {
    enable = true;
    extraPackages = with pkgs; [
      intel-media-driver        # VA-API für Hardware-Videoacceleration (iHD)
      vpl-gpu-rt                # OneVPL GPU Runtime (new standard)
      libva-vdpau-driver
      libvdpau-va-gl
      mesa
      mesa-gl-headers
    ];
  };
  hardware.cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;
}
