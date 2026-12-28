#!/bin/bash
# ==============================================================================
# Tanay-OS Build Pipeline: 01_bootstrap.sh
# Bootstraps a minimal Debian 12 (Bookworm) base rootfs using debootstrap minbase
# ==============================================================================

set -euo pipefail

CHROOT_DIR="${1:-${CHROOT_DIR:-work/chroot}}"
DEBIAN_RELEASE="${DEBIAN_RELEASE:-bookworm}"
DEBIAN_MIRROR="${DEBIAN_MIRROR:-http://deb.debian.org/debian/}"

echo "==> [01] Bootstrapping Debian ($DEBIAN_RELEASE minbase) into $CHROOT_DIR..."

if [ -d "$CHROOT_DIR/etc" ]; then
    echo "    Chroot rootfs already exists at $CHROOT_DIR. Skipping debootstrap."
    exit 0
fi

mkdir -p "$CHROOT_DIR"
sudo debootstrap --arch=amd64 --variant=minbase "$DEBIAN_RELEASE" "$CHROOT_DIR" "$DEBIAN_MIRROR"

echo "==> [01] Debootstrap complete."
