# Tanay-OS 🚀

[![Build Tanay-OS ISO](https://github.com/Tanay-Haldar/Tanay-OS/actions/workflows/build-iso.yml/badge.svg)](https://github.com/Tanay-Haldar/Tanay-OS/actions/workflows/build-iso.yml)

**Tanay-OS** is an ultra-focused, single-purpose Live USB operating system engineered to turn any computer into a high-speed, dedicated web workstation. 

Built using a clean **Debian 12 (Bookworm) `debootstrap` minbase** and a **pruned XFCE graphical environment**, Tanay-OS channels virtually all system CPU, GPU, and RAM into **Brave Browser**, eliminating background service overhead and freezing inactive applications.

---

## 📖 Implementation Plan (Two-Part Architecture)

The full technical implementation blueprint is split into two comprehensive documents:
- **[Part 1: Strategic Goal & Execution Roadmap](docs/part1_goal_and_execution.md)**: Defines the single-application workstation mission, the strict 3-application ecosystem, zero-waste window freezing, and the end-to-end build roadmap.
- **[Part 2: Structural Architecture, Technologies & Engineering Challenges](docs/part2_architecture_technologies_and_challenges.md)**: Details the low-level system structure, process freezing mechanics (`SIGSTOP`/`SIGCONT`), core technologies used, and solutions to technical hurdles (X11 event blocking, flash drive wear, RAM optimization).

---

## ⚡ Core Features

- **🦁 Single-Application Powerhouse (Brave Browser)**: Virtually 100% of host resources are dedicated to Brave Browser, configured with hardware acceleration (`vaapi`) and memory-saver capabilities.
- **❄️ Zero-Waste Window Freezing (`tanay-freezer`)**: Any window that is minimized (like Settings or File Manager) is immediately suspended using POSIX `SIGSTOP`, dropping its CPU and GPU cycles to **0.0%**. Restoring the window sends `SIGCONT` to resume instantaneously.
- **🎯 Strict 3-Application Ecosystem**: Nothing extra is installed:
  1. **Brave Browser**: The primary workstation application.
  2. **File Manager (`pcmanfm`)**: Ultra-light local and removable drive browser.
  3. **System Settings (`xfce4-settings-manager`)**: Display, sound, and network management.
- **🏎️ Runs 100% from RAM (`toram`)**: Based on Puppy Linux's memory model, the compressed OS SquashFS is loaded entirely into RAM on boot. Disk access drops to zero; web pages and tabs open at RAM speeds.
- **💾 Flash-Wear Persistence (`save2flash`)**: Continuous disk writes to USB flash memory are prevented. Changes live in RAM overlay and are only written to the pen drive upon request or at shutdown.
- **🔌 Universal Dual Boot**: Boots out-of-the-box on modern **64-bit UEFI** and legacy **BIOS** machines via a hybrid GRUB2 image.
- **🤖 Cloud CI/CD Pipeline**: GitHub Actions automatically builds and releases the bootable `.iso` on every push.

---

## 🏗️ Architecture Overview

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
|  |  tanay-rootfs.sfs (zstd)    |      |  Active browser state & cache |  |
|  +-----------------------------+      +-------------------------------+  |
|                                 │     ▲                                  |
|                                 ▼     │ (save2flash flushes back to USB) |
|                     [Unified Root Filesystem: /]                         |
+--------------------------------------------------------------------------+
                                     │
                                     ▼
+--------------------------------------------------------------------------+
|                     APPLICATION & EXECUTION LAYER                        |
|                                                                          |
|  Active Foreground:  [🦁 Brave Browser]       ---> 100% CPU Available    |
|  Minimized Window:   [📁 File Manager]        ---> 0.0% CPU (SIGSTOP)    |
|  Minimized Window:   [⚙️ System Settings]     ---> 0.0% CPU (SIGSTOP)    |
+--------------------------------------------------------------------------+
```

---

## 📂 Repository Structure

```
.
├── .github/workflows/
│   └── build-iso.yml          # GitHub Actions automated ISO build workflow
├── config/
│   ├── packages.base          # Minimal kernel, live-boot, wireless, system utilities
│   ├── packages.xfce          # Pruned XFCE core, Brave Browser, PCManFM, ZRAM
│   └── grub.cfg               # UEFI & BIOS hybrid bootloader configuration
├── docs/
│   ├── part1_goal_and_execution.md
│   └── part2_architecture_technologies_and_challenges.md
├── overlay/                   # Custom rootfs overlays
│   ├── etc/
│   │   ├── issue              # Terminal banner
│   │   ├── skel/              # User autostart, Brave launcher, desktop configs
│   │   ├── sudoers.d/tanay    # Passwordless sudo for user 'tanay'
│   │   └── systemd/system/    # Automatic login on tty1
│   └── usr/local/bin/
│       ├── save2flash         # Flash persistence synchronizer
│       ├── tanay-freezer      # Process suspension daemon (SIGSTOP on minimize)
│       └── tanay-welcome      # Welcome dialog & system summary
├── scripts/
│   ├── 00_install_deps.sh     # Host build dependencies
│   ├── 01_bootstrap.sh        # Debian 12 minimal base debootstrap
│   ├── 02_configure_rootfs.sh # Base rootfs configuration
│   ├── 03_install_desktop.sh  # Brave installation, pruned XFCE, overlay injection
│   ├── 04_build_sfs.sh        # Zstandard SquashFS compression
│   └── 05_build_iso.sh        # Hybrid UEFI + BIOS ISO generation
├── build.sh                   # Master build orchestrator
└── README.md
```

---

## 🛠️ Building the ISO

### Method 1: Local Linux Build (Ubuntu / Debian)

```bash
git clone https://github.com/Tanay-Haldar/Tanay-OS.git
cd Tanay-OS
sudo ./build.sh
```

Upon completion, `tanay-os-amd64.iso` will be generated in the root directory.

### Method 2: GitHub Actions (Cloud Build)

1. Push or fork this repository on GitHub.
2. Go to the **Actions** tab in GitHub.
3. Select **Build Tanay-OS ISO** and click **Run workflow**.
4. Download the freshly built ISO artifact directly from the workflow run!

---

## 💾 Flashing to USB

```bash
sudo dd if=tanay-os-amd64.iso of=/dev/sdX bs=4M status=progress conv=fsync
```
*(Replace `/dev/sdX` with your USB drive identifier).* Or use GUI tools such as **Ventoy**, **BalenaEtcher**, or **Rufus**.

---

## 🔄 Persistence Setup

To preserve bookmarks, history, and system settings across reboots without burning out flash memory:

1. Create a second partition on the USB drive formatted as **ext4**.
2. Label the partition `persistence`:
   ```bash
   sudo e2label /dev/sdX2 persistence
   ```
3. Place `persistence.conf` inside:
   ```bash
   sudo mount /dev/sdX2 /mnt
   echo "/ union" | sudo tee /mnt/persistence.conf
   sudo umount /mnt
   ```
4. Boot into **Tanay-OS (Run from RAM + Persistence)**.
5. Whenever you wish to flush your RAM changes back to the USB drive, double-click **Save Session to USB** on the desktop or run `sudo save2flash` in a terminal!
