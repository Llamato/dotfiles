{ lib, ... }: {
  boot = {
    loader = {
      grub.enable = false;
      # U-Boot's distro boot only scans MBR-bootable partitions
      # (`part list -bootable`). The FAT /boot partition must carry the boot
      # flag; the root partition must not. Otherwise U-Boot boots the stale
      # /boot/extlinux/extlinux.conf on the root filesystem and every NixOS
      # switch appears not to persist across a reboot.
      generic-extlinux-compatible.enable = true;
    };
    initrd = {
      includeDefaultModules = true;
      availableKernelModules = [ "mmc_block" ];
    };
    kernel.sysctl."kernel.unprivileged_bpf_disabled" = 1;
    kernelParams = [
      # Does this do anything?
      "systemd.unified_cgroup_hierarchy=0"
      "SYSTEMD_CGROUP_ENABLE_LEGACY_FORCE=1"
    ];
    # xfsprogs 7.2.1 does not build on 32-bit armv7l (int64_t/long conflict).
    supportedFilesystems = lib.mkForce [
      "btrfs"
      "cifs"
      "f2fs"
      "jfs"
      "ntfs"
      "reiserfs"
      "vfat"
    ];
    kernelModules = [
      "i2c-dev"
      "sunxi-ephy"
      "gpio-sunxi"
      "spi-sun4i"
      "spidev"
    ];
  };

  fileSystems."/" = {
    device = "/dev/mmcblk0p2";
    fsType = "ext4";
  };

  fileSystems."/boot" = {
    device = "/dev/mmcblk0p1";
    fsType = "vfat";
  };
}
