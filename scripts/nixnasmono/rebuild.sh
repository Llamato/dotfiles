#!/bin/sh
sudo nixos-rebuild --impure --no-reexec --flake .#nixnasmono --target-host 192.168.3.20 switch
