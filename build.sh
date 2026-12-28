#!/bin/bash
# ==============================================================================
# Tanay-OS: Master Build Orchestrator
# Builds a complete lightweight, RAM-booting, persistence-ready Live OS ISO
# ==============================================================================

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
WORK_DIR="$SCRIPT_DIR/work"
CHROOT_DIR="$WORK_DIR/chroot"
ISO_DIR="$WORK_DIR/iso"
OUTPUT_ISO="$SCRIPT_DIR/tanay-os-amd64.iso"

echo "=========================================================="
echo "          Starting Tanay-OS Build Pipeline                "
echo "=========================================================="

# Check if running with root/sudo privileges available
if ! sudo -v; then
    echo "ERROR: Sudo access is required to build Tanay-OS chroot & loop devices."
    exit 1
fi

mkdir -p "$WORK_DIR"

# Stage 00: Host dependencies
"$SCRIPT_DIR/scripts/00_install_deps.sh"

# Stage 01: Debootstrap base system
"$SCRIPT_DIR/scripts/01_bootstrap.sh" "$CHROOT_DIR"

# Stage 02: Configure base rootfs & kernel
"$SCRIPT_DIR/scripts/02_configure_rootfs.sh" "$CHROOT_DIR"

# Stage 03: Install pruned XFCE desktop & apply overlay
"$SCRIPT_DIR/scripts/03_install_desktop.sh" "$CHROOT_DIR"

# Stage 04: Build SquashFS root image
"$SCRIPT_DIR/scripts/04_build_sfs.sh" "$CHROOT_DIR" "$ISO_DIR"

# Stage 05: Build hybrid UEFI + BIOS ISO
"$SCRIPT_DIR/scripts/05_build_iso.sh" "$ISO_DIR" "$OUTPUT_ISO"

echo ""
echo "Build finished! You can flash the ISO to a USB flash drive with:"
echo "  sudo dd if=$OUTPUT_ISO of=/dev/sdX bs=4M status=progress conv=fsync"
echo "=========================================================="
