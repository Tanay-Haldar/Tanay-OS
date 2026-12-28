#!/bin/bash
# ==============================================================================
# Tanay-OS Build Pipeline: 00_install_deps.sh
# Installs required host dependencies to build the Live OS ISO
# ==============================================================================

set -euo pipefail

echo "==> [00] Installing Host Build Dependencies..."

sudo apt-get update -y
sudo apt-get install -y --no-install-recommends \
    debootstrap \
    squashfs-tools \
    xorriso \
    grub-pc-bin \
    grub-efi-amd64-bin \
    mtools \
    dosfstools \
    rsync \
    curl \
    wget \
    zstd

echo "==> [00] Host dependencies installed successfully."
