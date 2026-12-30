#!/usr/bin/env bash

# 1. Format disk
sudo nix --experimental-features "nix-command flakes" run github:nix-community/disko/latest -- --mode destroy,format,mount "$(dirname "$0")/btrfs-subvolumes.nix"


# 2. Nixos config setup
sudo nixos-generate-config --root /mnt
git clone https://github.com/thelolcoder2007/nixos /mnt/etc/nixos/nixos
sudo chmod 0755 /mnt/etc/nixos/nixos
sudo chown 1000:100 /mnt/etc/nixos/nixos

# 3. Set up SOPS
sudo mkdir -p /nix/persist/var/lib/sops-nix/
nix-shell -p age --command "age-keygen -pq > /nix/persist/var/lib/sops-nix/keys.txt"
sudo chmod 0400 /nix/persist/var/lib/sops-nix/key.txt
sudo cp /nix/persist /mnt/nix -r

echo "GUIDS:"
sudo blkid

# Now only three things are left to do:
# 1. Add the GUIDs of the partitions to flake.nix
# 2. Add the age publickey to .sops.yaml and re-encrypt the relevant secrets
# 3. git pull && nixos-install --flake ".#<hostname>"
# Reboot and you have a fully operational host!
# You might want to add or remove the relevant host from the makefile for targets such as build, update, iso and netboot
