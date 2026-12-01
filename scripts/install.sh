#!/usr/bin/env bash

# Script for installing NixOS on the pihole server from a LiveCD
# --------------------------------------------------------------
#
# @author: Eloy García Almadén
# @email: eloy.garcia.pca@gmail.com
# GitHub: https://github.com/egara/nixos-config-pihole
# --------------------------------------------------------------

set -euo pipefail

TARGET_PROFILE="${1:-pihole}"
TARGET_USER="${2:-egarcia}"
REPO_DIR="${REPO_DIR:-$HOME/Zero/nixos-config-pihole}"

if [ "$(id -u)" -eq 0 ]; then
  echo "ERROR! $(basename "$0") should be run as a regular user"
  exit 1
fi

if [ ! -d "$REPO_DIR/.git" ]; then
  mkdir -p "$(dirname "$REPO_DIR")"
  git clone https://github.com/egara/nixos-config-pihole.git "$REPO_DIR"
fi

pushd "$REPO_DIR" > /dev/null

sudo true

# Partition, format, and mount /dev/sda using disko
echo "Running disko on disko-config.nix..."
sudo nix run github:nix-community/disko \
  --extra-experimental-features "nix-command flakes" \
  --no-write-lock-file \
  -- \
  --mode zap_create_mount \
  "disko-config.nix"

# Create mount point for the top-level BTRFS volume
sudo mkdir -p /mnt/mnt/defvol

# Install NixOS from flake
echo "Installing NixOS profile #$TARGET_PROFILE..."
sudo nixos-install --no-root-password --flake ".#$TARGET_PROFILE"

# Rsync repository to the target install and set the remote origin to SSH
echo "Copying repository to /mnt/home/$TARGET_USER/Zero/nixos-config-pihole..."
sudo mkdir -p "/mnt/home/$TARGET_USER/Zero"
sudo rsync -a --delete "$REPO_DIR/" "/mnt/home/$TARGET_USER/Zero/nixos-config-pihole/"
sudo chown -R 1000:100 "/mnt/home/$TARGET_USER/Zero"
pushd "/mnt/home/$TARGET_USER/Zero/nixos-config-pihole" > /dev/null
sudo git config --global --add safe.directory "/mnt/home/$TARGET_USER/Zero/nixos-config-pihole" || true
git remote set-url origin git@github.com:egara/nixos-config-pihole.git
popd > /dev/null

popd > /dev/null

echo "Installation complete! You can now reboot into your new NixOS system."
