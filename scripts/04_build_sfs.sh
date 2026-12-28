#!/bin/bash
# ==============================================================================
# Tanay-OS Build Pipeline: 04_build_sfs.sh
# Extracts kernel/initrd and compresses the rootfs into high-ratio SquashFS
# ==============================================================================

set -euo pipefail

CHROOT_DIR="${1:-${CHROOT_DIR:-work/chroot}}"
ISO_DIR="${2:-${ISO_DIR:-work/iso}}"

echo "==> [04] Extracting live boot kernel & compressing SquashFS..."

mkdir -p "$ISO_DIR/live"

# Extract latest vmlinuz and initrd
VMLINUZ=$(ls -1t "$CHROOT_DIR/boot/vmlinuz-"* 2>/dev/null | head -n1 || true)
INITRD=$(ls -1t "$CHROOT_DIR/boot/initrd.img-"* 2>/dev/null | head -n1 || true)

if [ -z "$VMLINUZ" ] || [ -z "$INITRD" ]; then
    echo "ERROR: Kernel or initrd not found in $CHROOT_DIR/boot/"
    exit 1
fi

echo "    Copying kernel: $VMLINUZ"
sudo cp "$VMLINUZ" "$ISO_DIR/live/vmlinuz"
echo "    Copying initrd: $INITRD"
sudo cp "$INITRD" "$ISO_DIR/live/initrd.img"

# Remove existing squashfs if present
sudo rm -f "$ISO_DIR/live/filesystem.squashfs"

echo "    Compressing rootfs with high-efficiency Zstandard compression..."
if mksquashfs -version | grep -q "zstd"; then
    sudo mksquashfs "$CHROOT_DIR" "$ISO_DIR/live/filesystem.squashfs" \
        -comp zstd -Xcompression-level 19 -b 1048576 \
        -e "boot/*" "dev/*" "proc/*" "sys/*" "tmp/*"
else
    echo "    (zstd not found in mksquashfs, falling back to xz)"
    sudo mksquashfs "$CHROOT_DIR" "$ISO_DIR/live/filesystem.squashfs" \
        -comp xz -b 1048576 \
        -e "boot/*" "dev/*" "proc/*" "sys/*" "tmp/*"
fi

SFS_SIZE=$(du -h "$ISO_DIR/live/filesystem.squashfs" | cut -f1)
echo "==> [04] SquashFS generated: $SFS_SIZE"
