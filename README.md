# Tanay-OS 🚀

[![Build Tanay-OS ISO](https://github.com/Tanay-Haldar/Tanay-OS/actions/workflows/build-iso.yml/badge.svg)](https://github.com/Tanay-Haldar/Tanay-OS/actions/workflows/build-iso.yml)

**Tanay-OS** is an ultra-lightweight, high-performance Live USB (pen drive) operating system. Inspired by the speed and flash-wear architecture of **Puppy Linux**, Tanay-OS is built from the ground up using a clean **Debian 12 (Bookworm) `debootstrap` base** and a **pruned XFCE desktop environment**.

---

## ⚡ Core Features

- **🏎️ Runs 100% in RAM (`toram`)**: On boot, the compressed system squashfs is loaded entirely into system memory (`tmpfs`). Once booted, disk read/write access drops to virtually zero and apps open instantaneously.
- **💾 Puppy-Style Flash Persistence (`save2flash`)**: Unlike standard live distros that wear down flash drives with continuous writes, Tanay-OS writes changes to RAM and syncs them back to the USB drive only when requested or upon shutdown.
- **🪶 Ultra-Low Footprint**:
  - Target ISO size: **~350 MB – 500 MB**
  - Idle RAM usage: **~200 MB – 250 MB**
- **🖥️ Pruned XFCE Desktop**: Fast, familiar, and modern interface powered by `xfwm4`, `xfce4-panel`, and `pcmanfm` without heavy background daemons.
- **🔌 Universal Dual Boot**: Boots out-of-the-box on modern **64-bit UEFI** and legacy **BIOS** machines via a hybrid GRUB2 image.
- **🤖 Automated Cloud Builds**: GitHub Actions builds the bootable ISO in the cloud on every push.

---

## 🏗️ Architecture

```
+--------------------------------------------------------------------------+
|                              BOOT MEDIUM (USB)                           |
|  [GRUB2 UEFI/BIOS]  ->  [Kernel: vmlinuz]  ->  [Initramfs: initrd.img]   |
+--------------------------------------------------------------------------+
                                     │
                 Loads into RAM via OverlayFS (PUPMODE 13)
                                     ▼
+--------------------------------------------------------------------------+
|                             SYSTEM RAM (tmpfs)                           |
|  +-----------------------------+      +-------------------------------+  |
|  | Lower Layer (Read-Only SFS) |      | Upper Layer (Read-Write RAM)  |  |
|  |  tanay-rootfs.sfs (zstd)    |      |  All changes, browser caches  |  |
|  +-----------------------------+      +-------------------------------+  |
|                                 │     ▲                                  |
|                                 ▼     │ (save2flash flushes back to USB) |
|                     [Unified Root Filesystem: /]                         |
+--------------------------------------------------------------------------+
```

---

## 📂 Repository Structure

```
.
├── .github/workflows/
│   └── build-iso.yml          # GitHub Actions automated ISO build workflow
├── config/
│   ├── packages.base          # Kernel, live-boot, wireless, system utilities
│   ├── packages.xfce          # Pruned XFCE, pcmanfm, lightweight media tools
│   └── grub.cfg               # UEFI & BIOS hybrid bootloader configuration
├── overlay/                   # Custom files overlaid into the rootfs
│   ├── etc/
│   │   ├── issue              # Terminal banner
│   │   ├── skel/              # Default user configs (.profile, .xinitrc, desktop)
│   │   ├── sudoers.d/tanay    # Passwordless sudo for user 'tanay'
│   │   └── systemd/system/    # Automatic login on tty1
│   └── usr/local/bin/
│       ├── save2flash         # USB persistence synchronization script
│       └── tanay-welcome      # Welcome dialog & system summary
├── scripts/
│   ├── 00_install_deps.sh     # Installs debootstrap, squashfs-tools, xorriso
│   ├── 01_bootstrap.sh        # Bootstraps Debian 12 minimal base
│   ├── 02_configure_rootfs.sh # Configures user, network, kernel, APT
│   ├── 03_install_desktop.sh  # Installs pruned XFCE and applies overlay
│   ├── 04_build_sfs.sh        # High-ratio Zstandard squashfs compression
│   └── 05_build_iso.sh        # Generates hybrid UEFI + BIOS bootable ISO
├── build.sh                   # Master orchestrator script
└── README.md
```

---

## 🛠️ Building the ISO

### Method 1: Local Linux Build (Ubuntu / Debian)

Clone the repository and run the master build script with sudo:

```bash
git clone https://github.com/Tanay-Haldar/Tanay-OS.git
cd Tanay-OS
sudo ./build.sh
```

Upon completion, you will find `tanay-os-amd64.iso` in the project root.

### Method 2: GitHub Actions (Cloud Build)

1. Fork or push to this repository on GitHub.
2. Navigate to the **Actions** tab in GitHub.
3. Select the **Build Tanay-OS ISO** workflow and click **Run workflow**.
4. Download the freshly built ISO artifact directly from the workflow run!

---

## 💾 Creating a Bootable Pen Drive

### Using `dd` (Linux / macOS):
```bash
sudo dd if=tanay-os-amd64.iso of=/dev/sdX bs=4M status=progress conv=fsync
```
*(Replace `/dev/sdX` with your USB drive identifier, e.g., `/dev/sdb`).*

### Using GUI Tools:
- **Rufus (Windows)**: Select `tanay-os-amd64.iso` and choose **DD mode** if prompted.
- **BalenaEtcher (Windows/macOS/Linux)**: Flash directly to your USB drive.
- **Ventoy**: Simply copy `tanay-os-amd64.iso` into your Ventoy USB drive!

---

## 🔄 Setting Up Persistence

To keep your files, software installations, and customizations between reboots:

1. Create a second partition on the USB drive formatted with **ext4**.
2. Label the partition `persistence`:
   ```bash
   sudo e2label /dev/sdX2 persistence
   ```
3. Create a `persistence.conf` file on that partition:
   ```bash
   sudo mount /dev/sdX2 /mnt
   echo "/ union" | sudo tee /mnt/persistence.conf
   sudo umount /mnt
   ```
4. Boot into **Tanay-OS (Run from RAM + Persistence)** from the GRUB menu.
5. Whenever you want to commit your changes to the flash drive, click **Save Session to USB** on the desktop or run `sudo save2flash` in a terminal!

---

## 👤 Default Credentials

- **Live User**: `tanay`
- **Password**: `live` (or passwordless `sudo`)
