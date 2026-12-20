#!/bin/sh

mkdir -p /mnt/etc/nixos
cd /mnt/etc/nixos

cp disko.nix /mnt/etc/nixos/

nix run github:nix-community/disko -- \
  --mode destroy,format,mount \
  ./disko.nix


# verify results

lsblk -f

findmnt /mnt
findmnt /mnt/boot

# generate nixos configuration

nixos-generate-config --root /mnt

# edit configuration
# TODO: steps

cp flake.nix /mnt/etc/nixos/

cd /mnt/etc/nixos
nix --extra-experimental-features nix-command --extra-experimental-features flakes flake lock


nixos-install --flake /mnt/etc/nixos#zbox

# now it prompt for root password

# Installation finished

poweroff

# remove install medium

# install worked, just needed 'passwd alex'

