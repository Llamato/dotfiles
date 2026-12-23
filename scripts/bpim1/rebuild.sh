#!/bin/sh
sudo nixos-rebuild -L --impure --flake .#bpim1 --target-host 192.168.3.17 --no-reexec switch
