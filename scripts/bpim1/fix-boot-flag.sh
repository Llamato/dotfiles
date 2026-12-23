#!/bin/sh
# U-Boot's distro boot only scans MBR-bootable partitions (`part list -bootable`).
# On bpim1 the FAT /boot partition (mmcblk0p1) must be bootable; the root
# partition (mmcblk0p2) must not be. If the root partition is bootable, U-Boot
# scans it, finds the stale /boot/extlinux/extlinux.conf on the root filesystem,
# and boots the old generation -- so every NixOS switch appears not to persist.
#
# Run this once, then reboot the board:
#   ./scripts/bpim1/fix-boot-flag.sh
ssh -t root@192.168.3.17 '
  set -e
  sfdisk --activate /dev/mmcblk0 1
  sfdisk -d /dev/mmcblk0 | grep -E "mmcblk0p[12]"
'
