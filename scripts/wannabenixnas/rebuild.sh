#!/bin/sh
sudo nixos-rebuild --impure --no-reexec --flake .#wannabenixnas --target-host 192.168.3.18 switch
