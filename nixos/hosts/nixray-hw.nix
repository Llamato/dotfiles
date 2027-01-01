{ ... }: {
    boot = {
      loader.grub = {
      enable = true;
      device = "/dev/sda";
    };
    kernelModules = [
      "sg"
    ];
    initrd.availableKernelModules = [ 
      "ahci" 
      "xhci_pci" 
      "virtio_pci" 
      "usb_storage" 
      "sd_mod" 
      "sr_mod"
      "virtio_blk" 
    ];
  };
  fileSystems."/" = {
    device = "/dev/sda2";
    fsType = "ext4";
  };
  swapDevices = [
    {
      device = "/dev/sda1";
      randomEncryption.enable = true;
    }
  ];
}