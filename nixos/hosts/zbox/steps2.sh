#!/bin/sh


# build the new configuration
nix build .#nixosConfigurations.zbox.config.system.build.toplevel

# activate the new configuration
sudo nixos-rebuild switch --flake .#zbox

sudo nixos-rebuild list-generations
systemctl --failed
