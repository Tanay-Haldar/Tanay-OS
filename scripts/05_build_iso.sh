#!/bin/bash
# ==============================================================================
# Tanay-OS Build Pipeline: 05_build_iso.sh
# Generates bootable hybrid UEFI + BIOS ISO image
# ==============================================================================

set -euo pipefail

ISO_DIR="${1:-${ISO_DIR:-work/iso}}"
OUTPUT_ISO="${2:-${OUTPUT_ISO:-tanay-os-amd64.iso}}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "==> [05] Assembling bootable hybrid ISO image: $OUTPUT_ISO..."

mkdir -p "$ISO_DIR/boot/grub"
mkdir -p "$ISO_DIR/EFI/BOOT"

# Copy GRUB configuration
cp "$REPO_ROOT/config/grub.cfg" "$ISO_DIR/boot/grub/grub.cfg"

# Create early grub configuration embedded into the standalone image
EARLY_GRUB="$ISO_DIR/boot/grub/early-grub.cfg"
cat > "$EARLY_GRUB" << 'EOF'
search --file --set=root /live/vmlinuz
set prefix=($root)/boot/grub
configfile $prefix/grub.cfg
EOF

# 1. Build UEFI Boot Image (bootx64.efi)
echo "    Generating UEFI GRUB image..."
grub-mkstandalone \
    --format=x86_64-efi \
    --output="$ISO_DIR/EFI/BOOT/bootx64.efi" \
    --locales="" \
    --fonts="" \
    "boot/grub/grub.cfg=$EARLY_GRUB"

# 2. Build EFI System Partition Image (efi.img)
echo "    Creating FAT EFI partition image..."
EFI_IMG="$ISO_DIR/boot/grub/efi.img"
dd if=/dev/zero of="$EFI_IMG" bs=1M count=10 status=none
mkfs.vfat -F 12 -n "EFI" "$EFI_IMG" > /dev/null
mmd -i "$EFI_IMG" ::/EFI
mmd -i "$EFI_IMG" ::/EFI/BOOT
mcopy -vi "$EFI_IMG" "$ISO_DIR/EFI/BOOT/bootx64.efi" ::/EFI/BOOT/

# 3. Build BIOS Boot Image (core.img / bios.img)
echo "    Generating BIOS GRUB image..."
grub-mkstandalone \
    --format=i386-pc \
    --output="$ISO_DIR/boot/grub/bios.img" \
    --install-modules="linux normal iso9660 biosdisk search search_fs_file" \
    --modules="linux normal iso9660 biosdisk search search_fs_file" \
    --locales="" \
    --fonts="" \
    "boot/grub/grub.cfg=$EARLY_GRUB"

cat /usr/lib/grub/i386-pc/cdboot.img "$ISO_DIR/boot/grub/bios.img" > "$ISO_DIR/boot/grub/eltorito.img"

rm -f "$EARLY_GRUB" "$ISO_DIR/boot/grub/bios.img"

# 4. Invoke xorriso to create the hybrid bootable ISO
echo "    Assembling hybrid ISO with xorriso..."
xorriso -as mkisofs \
    -iso-level 3 \
    -full-iso9660-filenames \
    -volid "TANAYOS" \
    -eltorito-boot boot/grub/eltorito.img \
    -no-emul-boot \
    -boot-load-size 4 \
    -boot-info-table \
    --eltorito-catalog boot/grub/boot.cat \
    --grub2-boot-info \
    -eltorito-alt-boot \
    -e boot/grub/efi.img \
    -no-emul-boot \
    -isohybrid-gpt-basdat \
    -output "$OUTPUT_ISO" \
    "$ISO_DIR"

ISO_SIZE=$(du -h "$OUTPUT_ISO" | cut -f1)
echo "=========================================================="
echo " ==> Tanay-OS ISO generated successfully!"
echo " Output File : $OUTPUT_ISO ($ISO_SIZE)"
echo " Hybrid Boot : UEFI (x86_64) + Legacy BIOS (i386-pc)"
echo "=========================================================="
