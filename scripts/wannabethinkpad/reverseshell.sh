#!/bin/sh
sudo nixos-firewall-tool open tcp 22
sudo systemd start sshd
ssh -N -R 2222:127.0.0.1:22 homelab.llamato.dev