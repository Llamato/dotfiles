{
  config,
  lib,
  pkgs,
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
        "nvme"
        "thunderbolt"
        "mptsas"
        "mpt3sas"
        "ahci"
        "usbhid"
        "usb_storage"
        "mmc_block"
      ];
      kernelModules = [
        "kvm-amd"
        "nct6775"
        "usbmon"
      ];
    };
    kernelModules = [
      "amdgpu"
    ];
    kernelParams = [
      "iommu=pt"
    ];
  };

  fileSystems."/" = lib.mkDefault {
    device = "/dev/disk/by-uuid/68c792be-a306-4116-9c75-d582ecfd32ae";
    fsType = "f2fs";
    options = [
      "defaults"
      "inline_data"
    ];
  };

  fileSystems."/boot" = lib.mkDefault {
    device = "/dev/disk/by-uuid/F797-4691";
    fsType = "vfat";
    options = [
      "fmask=0077"
      "dmask=0077"
    ];
  };

  networking.interfaces.eno1.useDHCP = lib.mkDefault true;

  nixpkgs = {
    hostPlatform = lib.mkDefault "x86_64-linux";
    config.rocmSupport = true;
    overlays = [
      (final: prev: {
        linux-firmware = prev.linux-firmware.overrideAttrs (old: rec {
          version = "20260916";
          src = prev.fetchzip {
            url = "https://cdn.kernel.org/pub/linux/kernel/firmware/linux-firmware-${version}.tar.xz";
            hash = "sha256-VbDTRN/i+a1BrKnDtdDFxanp3BQujBhe9CyWay9GTXY=";
          };
        });
      })
    ];
  };

  #Keychron keyboard things
  hardware.keyboard = {
    qmk = {
      enable = true;
      keychronSupport = true;
    };
  };

  #AMD Plafrom stuff
  hardware.cpu.amd.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;

  #CPU monitoring
  #hardware.cpu.amd.ryzen-smu.enable = true;

  #Hardware specific packages
  #programs.openlogi.enable = true;
  
  #programs.coolercontrol.enable = true;
  programs.corectrl.enable = true;
  environment.systemPackages = with pkgs; [
    lm_sensors
    liquidctl
    pciutils
    hwloc
    usbutils
    mesa
    mesa-demos
    vulkan-tools
    (btop.override { rocmSupport = true; })
    openrgb-with-all-plugins
    ryzen-monitor-ng
    numactl
  ];

  #Hardware specific services
  #services.cpupower-gui.enable = true;
  services.hardware.openrgb.enable = true;
  services.lact.enable = true;

  #GPU drivers
  services.xserver.videoDrivers = [ "amdgpu" ];
  hardware.amdgpu.opencl.enable = true;

  #Bluetooth drivers (Asus proarts have that on board)
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
    settings = {
      General = {
        # Enables multi-profile negotiation (Audio + Controls)
        Experimental = true;
      };
    };
  };
}
