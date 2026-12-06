#!/bin/sh
sudo nixos-rebuild -L --flake .#wannabenixnas --no-reexec --target-host 192.168.3.18 switch