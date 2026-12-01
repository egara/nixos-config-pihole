#!/usr/bin/env bash

# One-line installer for NixOS on the pihole server from a LiveCD
# ----------------------------------------------------------------
# Usage:
#   curl -sL https://raw.githubusercontent.com/egara/nixos-config-pihole/main/scripts/install.sh | bash
#
# @author: Eloy García Almadén
# @email: eloy.garcia.pca@gmail.com
# GitHub: https://github.com/egara/nixos-config-pihole
# ----------------------------------------------------------------

set -euo pipefail

TARGET_PROFILE="pihole"
TARGET_USER="egarcia"
REPO_DIR="$HOME/Zero/nixos-config-pihole"

if [ "$(id -u)" -eq 0 ]; then
  echo "ERROR! This script must be run as a regular user (not root)."
  exit 1
fi

if ! command -v git >/dev/null 2>&1; then
  echo "ERROR! 'git' is required. Run 'nix-shell -p git' first and re-run."
  exit 1
fi

if [ ! -d "$REPO_DIR/.git" ]; then
  mkdir -p "$(dirname "$REPO_DIR")"
  git clone https://github.com/egara/nixos-config-pihole.git "$REPO_DIR"
else
  git -C "$REPO_DIR" pull --ff-only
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

# Install NixOS from flake (enable flakes explicitly for fresh LiveCDs)
echo "Installing NixOS (#$TARGET_PROFILE)..."
sudo NIX_CONFIG="experimental-features = nix-command flakes" \
  nixos-install --no-root-password --flake ".#$TARGET_PROFILE"

# Copy repository to the target install and set the remote origin to SSH
echo "Copying repository to /mnt/home/$TARGET_USER/Zero/nixos-config-pihole..."
sudo mkdir -p "/mnt/home/$TARGET_USER/Zero"
sudo rm -rf "/mnt/home/$TARGET_USER/Zero/nixos-config-pihole"
sudo cp -a "$REPO_DIR" "/mnt/home/$TARGET_USER/Zero/nixos-config-pihole"
sudo chown -R 1000:100 "/mnt/home/$TARGET_USER/Zero"
git -C "/mnt/home/$TARGET_USER/Zero/nixos-config-pihole" remote set-url origin git@github.com:egara/nixos-config-pihole.git

popd > /dev/null

echo "Installation complete! You can now reboot into your new NixOS system."
