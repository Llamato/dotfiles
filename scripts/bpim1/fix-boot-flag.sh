#!/bin/sh
ssh -t root@192.168.3.17 '
  set -e
  sfdisk --activate /dev/mmcblk0 1
  sfdisk -d /dev/mmcblk0 | grep -E "mmcblk0p[12]"
'
