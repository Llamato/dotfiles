#!/bin/sh
# Stage the bpim1 configuration and reboot into it.
#
# Use this instead of rebuild.sh when the D-Bus implementation changes
# (dbus <-> dbus-broker). dbus-switch-guard.nix makes `switch` abort in that
# case because an in-place D-Bus migration cannot safely reload the bus and
# leaves two message buses running.
sudo nixos-rebuild -L --impure --flake .#bpim1 --target-host 192.168.3.17 --no-reexec boot
