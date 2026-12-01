#!/usr/bin/env bash

sudo nix --experimental-features "nix-command flakes" run github:nix-community/disko/latest -- --mode destroy,format,mount "$(dirname "$0")/btrfs-subvolumes.nix"
sudo mkdir -p /nix/persist/var/lib/sops-nix/
sudo cp /etc/ssh/ssh_host_ed25519_key /nix/persist/var/lib/sops-nix/key.txt
sudo touch /nix/persist/var/lib/sops-nix/keys.txt # For Post-Quantum, would I ever want that
sudo chmod 0400 /nix/persist/var/lib/sops-nix/key.txt
sudo cp /nix/persist /mnt/nix -r
sudo nixos-generate-config --root /mnt
git clone https://github.com/thelolcoder2007/nixos /mnt/etc/nixos/nixos
sudo chmod 0755 /mnt/etc/nixos/nixos
sudo chown thomas:users /mnt/etc/nixos/nixos
echo "AGE pubkey:"
nix-shell -p ssh-to-age age --command "ssh-to-age -private-key -i /nix/persist/var/lib/sops-nix/key.txt | age-keygen -y"
echo "GUIDS:"
sudo blkid
