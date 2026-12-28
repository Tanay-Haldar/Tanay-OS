#!/bin/bash
# ==============================================================================
# Tanay-OS Build Pipeline: 03_install_desktop.sh
# Installs pruned XFCE desktop environment, applies overlay and optimizations
# ==============================================================================

set -euo pipefail

CHROOT_DIR="${1:-${CHROOT_DIR:-work/chroot}}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "==> [03] Installing pruned XFCE desktop in $CHROOT_DIR..."

sudo mount --bind /dev "$CHROOT_DIR/dev"
sudo mount --bind /dev/pts "$CHROOT_DIR/dev/pts"
sudo mount -t proc proc "$CHROOT_DIR/proc"
sudo mount -t sysfs sysfs "$CHROOT_DIR/sys"

cleanup() {
    sudo umount -lf "$CHROOT_DIR/dev/pts" 2>/dev/null || true
    sudo umount -lf "$CHROOT_DIR/dev" 2>/dev/null || true
    sudo umount -lf "$CHROOT_DIR/proc" 2>/dev/null || true
    sudo umount -lf "$CHROOT_DIR/sys" 2>/dev/null || true
}
trap cleanup EXIT

# Copy desktop package list
sudo cp "$REPO_ROOT/config/packages.xfce" "$CHROOT_DIR/tmp/packages.xfce"

# Install pruned XFCE packages
sudo chroot "$CHROOT_DIR" /bin/bash -c "
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y --no-install-recommends \$(grep -v '^\s*#' /tmp/packages.xfce | tr '\n' ' ')
"

# Copy overlay files into chroot
echo "    Applying Tanay-OS custom overlay..."
sudo cp -r "$REPO_ROOT/overlay/"* "$CHROOT_DIR/"

# Ensure proper permissions
sudo chmod +x "$CHROOT_DIR/usr/local/bin/"* || true
sudo chmod 0440 "$CHROOT_DIR/etc/sudoers.d/tanay" || true

# Populate user home directory with skel files
sudo chroot "$CHROOT_DIR" /bin/bash -c "
cp -r /etc/skel/. /home/tanay/
chown -R tanay:tanay /home/tanay
chmod -R 755 /home/tanay/Desktop || true

# Clean up apt caches, doc files, and unneeded manpages to minimize size
apt-get clean
rm -rf /var/lib/apt/lists/* /tmp/* /var/tmp/*
rm -rf /usr/share/doc/* /usr/share/man/* /usr/share/info/*
rm -f /usr/sbin/policy-rc.d
"

echo "==> [03] Pruned XFCE desktop installed and optimized."
