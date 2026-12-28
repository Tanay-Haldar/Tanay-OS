#!/bin/bash
# ==============================================================================
# Tanay-OS Build Pipeline: 02_configure_rootfs.sh
# Configures core rootfs, installs base packages, kernel, and sets up live user
# ==============================================================================

set -euo pipefail

CHROOT_DIR="${1:-${CHROOT_DIR:-work/chroot}}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "==> [02] Configuring base system in $CHROOT_DIR..."

# Mount virtual filesystems
sudo mount --bind /dev "$CHROOT_DIR/dev"
sudo mount --bind /dev/pts "$CHROOT_DIR/dev/pts"
sudo mount -t proc proc "$CHROOT_DIR/proc"
sudo mount -t sysfs sysfs "$CHROOT_DIR/sys"

cleanup() {
    echo "    Cleaning up mounts..."
    sudo umount -lf "$CHROOT_DIR/dev/pts" 2>/dev/null || true
    sudo umount -lf "$CHROOT_DIR/dev" 2>/dev/null || true
    sudo umount -lf "$CHROOT_DIR/proc" 2>/dev/null || true
    sudo umount -lf "$CHROOT_DIR/sys" 2>/dev/null || true
}
trap cleanup EXIT

# Configure hostname
echo "tanay-os" | sudo tee "$CHROOT_DIR/etc/hostname" > /dev/null
sudo tee "$CHROOT_DIR/etc/hosts" > /dev/null << 'EOF'
127.0.0.1   localhost
127.0.1.1   tanay-os
::1         localhost ip6-localhost ip6-loopback
EOF

# Prevent daemon auto-starting during package installation
sudo tee "$CHROOT_DIR/usr/sbin/policy-rc.d" > /dev/null << 'EOF'
#!/bin/sh
exit 101
EOF
sudo chmod +x "$CHROOT_DIR/usr/sbin/policy-rc.d"

# Configure APT sources
sudo tee "$CHROOT_DIR/etc/apt/sources.list" > /dev/null << 'EOF'
deb http://deb.debian.org/debian/ bookworm main contrib non-free non-free-firmware
deb http://deb.debian.org/debian/ bookworm-updates main contrib non-free non-free-firmware
deb http://security.debian.org/debian-security bookworm-security main contrib non-free non-free-firmware
EOF

# Copy base package list
sudo cp "$REPO_ROOT/config/packages.base" "$CHROOT_DIR/tmp/packages.base"

# Execute in-chroot base configuration
sudo chroot "$CHROOT_DIR" /bin/bash -c "
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y --no-install-recommends \$(grep -v '^\s*#' /tmp/packages.base | tr '\n' ' ')

# Create default live user 'tanay'
if ! id tanay >/dev/null 2>&1; then
    useradd -m -s /bin/bash -G sudo,audio,video,plugdev,netdev tanay
    echo 'tanay:live' | chpasswd
fi

# Enable NetworkManager
systemctl enable NetworkManager || true
"

echo "==> [02] Base system configuration complete."
