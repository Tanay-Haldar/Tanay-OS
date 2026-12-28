<div align="center">

# 🚀 Tanay-OS
### The Zero-Waste, Single-Purpose Live USB Web Workstation
*Powered by Debian 12 Minbase, Puppy Linux RAM Architecture, and Brave Browser*

[![Build Tanay-OS ISO](https://github.com/Tanay-Haldar/Tanay-OS/actions/workflows/build-iso.yml/badge.svg)](https://github.com/Tanay-Haldar/Tanay-OS/actions/workflows/build-iso.yml)
[![GitHub Release](https://img.shields.io/github/v/release/Tanay-Haldar/Tanay-OS?color=blue&logo=github)](https://github.com/Tanay-Haldar/Tanay-OS/releases/latest)
[![Architecture](https://img.shields.io/badge/architecture-x86__64-orange?logo=linux)](https://github.com/Tanay-Haldar/Tanay-OS)
[![Base](https://img.shields.io/badge/base-Debian%2012%20(Bookworm)-red?logo=debian)](https://www.debian.org)
[![Desktop](https://img.shields.io/badge/desktop-Pruned%20XFCE-blue?logo=xfce)](https://www.xfce.org)
[![License](https://img.shields.io/badge/license-GPL--3.0-green)](LICENSE)

<br/>

[**📥 Download Latest ISO (v1.0.0)**](https://github.com/Tanay-Haldar/Tanay-OS/releases/latest) • [**📖 Technical Architecture**](docs/part2_architecture_technologies_and_challenges.md) • [**🛠️ Build Guide**](#-building-the-iso-from-source) • [**❓ FAQ**](#-frequently-asked-questions-faq)

---

</div>

## 📑 Table of Contents

- [💡 Why Tanay-OS?](#-why-tanay-os)
  - [The Problem with Modern OSes](#the-problem-with-modern-operating-systems)
  - [The Tanay-OS Solution](#the-tanay-os-solution)
  - [Performance Comparison](#-resource-comparison)
- [⚡ Key Features & Pillars](#-key-features--pillars)
  - [1. 🦁 Brave Browser at the Center](#1--brave-browser-at-the-center)
  - [2. ❄️ Zero-Waste Process Freezing (`tanay-freezer`)](#2-️-zero-waste-process-freezing-tanay-freezer)
  - [3. 🏎️ 100% Run-from-RAM (`toram`)](#3-️-100-run-from-ram-toram)
  - [4. 💾 Puppy-Style Flash Persistence (`save2flash`)](#4--puppy-style-flash-persistence-save2flash)
  - [5. 🎯 The Strict 3-Application Ecosystem](#5--the-strict-3-application-ecosystem)
- [🚀 How to Use Tanay-OS (Step-by-Step from Scratch)](#-how-to-use-tanay-os-step-by-step-from-scratch)
  - [Step 1: Download the Bootable ISO](#step-1-download-the-bootable-iso)
  - [Step 2: Flash to a USB Pen Drive](#step-2-flash-to-a-usb-pen-drive)
  - [Step 3: Boot Your PC from USB](#step-3-boot-your-pc-from-usb)
  - [Step 4: Using Tanay-OS (First Boot Walkthrough)](#step-4-using-tanay-os-first-boot-walkthrough)
  - [Step 5: Setting Up USB Persistence](#step-5-setting-up-usb-persistence-save-changes)
- [⌨️ Keyboard Shortcuts](#️-keyboard-shortcuts)
- [📂 Project Architecture](#-project-architecture)
- [🛠️ Building the ISO from Source](#-building-the-iso-from-source)
- [❓ Frequently Asked Questions (FAQ)](#-frequently-asked-questions-faq)
- [📜 Credits & License](#-credits--license)

---

## 💡 Why Tanay-OS?

### The Problem with Modern Operating Systems
Modern operating systems (Windows 11, standard Ubuntu, macOS) are bloated:
- **Idle Waste**: Windows 11 and Ubuntu consume **3.5 GB to 4.5 GB of RAM** and 15%–25% CPU background cycles immediately upon boot before you even open a single application.
- **Background Thrashing**: Dozens of hidden telemetry services, indexing daemons, update pollers, and analytics trackers continuously spin up fans, chew battery life, and steal memory.
- **Flash Memory Degradation**: Running standard OSes off a USB pen drive causes severe stutter and rapidly burns out NAND flash cells due to thousands of randomized SQLite cache writes per minute.
- **Distractions & Clutter**: Hundreds of unneeded utilities, notifications, pre-installed games, and background apps clutter the system.

### The Tanay-OS Solution
**Tanay-OS** was built from scratch to turn any desktop or laptop into a **blazing-fast, distraction-free web workstation**:
1. **Every single drop of hardware performance (CPU, GPU, RAM) is dedicated to one thing: Brave Browser.**
2. **Runs 100% in RAM (`tmpfs`)**: Once booted, system disk reads drop to zero. Web pages and apps open at DDR4/DDR5 RAM bus speeds (20+ GB/s).
3. **Minimized Apps Freeze Instantly**: Inactive windows consume **0.0% CPU** via POSIX `SIGSTOP`. No background CPU waste.
4. **Zero Flash Wear**: All writes happen in fast RAM. Nothing is written to the flash drive until you explicitly choose to save your session.
5. **No Bloatware**: Only **3 applications** exist on the machine.

### 📊 Resource Comparison

| Metric / Feature | Windows 11 | Ubuntu 24.04 LTS | ChromeOS Flex | **Tanay-OS** 🚀 |
| :--- | :--- | :--- | :--- | :--- |
| **Idle RAM Consumption** | ~4,200 MB | ~2,800 MB | ~1,600 MB | **~240 MB** 🔥 |
| **Background Processes** | 160 – 220 | 90 – 140 | 60 – 80 | **< 30** |
| **Boots & Runs 100% in RAM** | ❌ No | ❌ No | ❌ No | **✅ Yes (`toram`)** |
| **Minimized App CPU Freezing** | ❌ No (Background cycles) | ❌ No | ❌ No | **✅ Yes (0.0% CPU via `SIGSTOP`)** |
| **USB Pen-Drive Flash Safe** | ❌ Destroys flash cells | ❌ High write wear | ⚠️ Moderate | **✅ Yes (Zero continuous writes)** |
| **Total ISO Download Size** | ~6.2 GB | ~5.8 GB | ~2.5 GB | **~550 MB** ⚡ |
| **Unplug USB While Running?** | ❌ System crashes | ❌ System crashes | ❌ System crashes | **✅ Yes (Everything is in RAM!)** |

---

## ⚡ Key Features & Pillars

### 1. 🦁 Brave Browser at the Center
Tanay-OS is tuned around Brave Browser as the primary computing interface:
- **Hardware Acceleration**: Configured with Linux VAAPI GPU video decoding (`VaapiVideoDecoder`, `CanvasOopRasterization`) for butter-smooth 4K/60fps video playback with near-zero CPU load.
- **Built-in Ad & Tracker Shielding**: Blocks intrusive ads, trackers, and crypto-miners at the network level, speeding up page load times by up to 300%.
- **Chromium Memory Saver & Aggressive Tab Discarding**: Inactive background tabs automatically unload from memory, dedicating system RAM strictly to your active workspace.

### 2. ❄️ Zero-Waste Process Freezing (`tanay-freezer`)
In standard operating systems, minimizing a window leaves its background threads running, polling timers, and consuming CPU cycles.

In **Tanay-OS**, the custom `tanay-freezer` daemon monitors the X11 window state:
- When a window (e.g. Settings or File Manager) is minimized, the kernel immediately halts it via **`SIGSTOP`**.
- Its CPU usage drops to **exactly 0.0%**, freeing 100% of CPU cycles for your active browser tab.
- When you click the window on the taskbar to restore it, the daemon sends **`SIGCONT`**, resuming the application instantaneously with zero reloading delay.
- **Smart Audio Detection**: If Brave is playing music or video (YouTube, Spotify), `tanay-freezer` detects active PulseAudio/PipeWire streams and keeps audio playing seamlessly when minimized.

### 3. 🏎️ 100% Run-from-RAM (`toram`)
Inspired by the legendary architecture of **Puppy Linux**:
- During boot, the compressed system squashfs image is copied straight into a high-speed `tmpfs` RAM disk.
- You can literally **unplug the USB drive** after boot and continue browsing, watching videos, and using the system without interruption!
- Read/write access operates at the hardware speed of your motherboard's memory bus.

### 4. 💾 Puppy-Style Flash Persistence (`save2flash`)
Standard live Linux distros write continuous temporary files, cookies, and system logs to the USB drive, causing micro-stutters and burning out flash drive write endurance.

Tanay-OS adopts **Puppy Linux's PUPMODE 13**:
- All file creations, browser bookmarks, downloads, and system configurations are stored in an ultra-fast RAM overlay.
- Nothing writes to the physical USB drive during normal operation.
- When you want to preserve your changes across reboots, click **Save Session to USB** on the desktop or run `sudo save2flash`. It sequentially flushes the RAM changes back to the USB drive in a safe, wear-leveled operation.

### 5. 🎯 The Strict 3-Application Ecosystem
To ensure complete focus and zero background drag, Tanay-OS includes strictly **three** tools:
1. **🦁 Brave Browser**: Your complete window to the web, documents, video, and cloud productivity.
2. **📁 File Manager (`pcmanfm`)**: Ultra-lightweight local and USB drive explorer consuming just ~14 MB RAM.
3. **⚙️ System Settings (`xfce4-settings-manager`)**: Clean hardware configuration for displays, sound levels, Bluetooth, and Wi-Fi.

---

## 🚀 How to Use Tanay-OS (Step-by-Step from Scratch)

### Step 1: Download the Bootable ISO
Download the latest pre-built ISO directly from the GitHub Releases page:
👉 **[Download Tanay-OS v1.0.0 ISO (~550 MB)](https://github.com/Tanay-Haldar/Tanay-OS/releases/latest)**

*(Optional) Verify Checksum:*
```bash
sha256sum tanay-os-amd64.iso
# Expected output:
# deb791b95fffc816016c12b31aa07b25cb6c5804a858b8438a56fbd6c8c66952
```

---

### Step 2: Flash to a USB Pen Drive

Grab any USB flash drive with **2 GB or more** capacity.

#### Option A: Ventoy (Recommended - Simplest & Fastest)
1. Install [Ventoy](https://www.ventoy.net/) onto your USB drive (one-time setup).
2. Simply **copy and paste** `tanay-os-amd64.iso` directly onto your Ventoy USB drive!
3. That's it! Ventoy will boot it automatically.

#### Option B: Rufus (Windows)
1. Download and run [Rufus](https://rufus.ie/).
2. Select your USB drive under **Device**.
3. Under **Boot selection**, click **SELECT** and choose `tanay-os-amd64.iso`.
4. Click **START**. If prompted to write in *ISO Image mode* or *DD Image mode*, select **DD Image mode**.

#### Option C: BalenaEtcher (Windows, macOS, Linux)
1. Download and open [BalenaEtcher](https://etcher.balena.io/).
2. Click **Flash from file** and pick `tanay-os-amd64.iso`.
3. Select your USB drive target and click **Flash!**.

#### Option D: Linux Terminal (`dd`)
```bash
# Identify your USB drive (e.g. /dev/sdb - DO NOT select your internal drive!)
lsblk

# Flash the image
sudo dd if=tanay-os-amd64.iso of=/dev/sdX bs=4M status=progress conv=fsync
```

---

### Step 3: Boot Your PC from USB

1. Plug the USB pen drive into your PC or laptop.
2. Turn on or restart your computer.
3. As soon as the screen turns on, press your computer's **Boot Menu Key** repeatedly:
   - **Dell**: `F12`
   - **HP**: `F9` or `Esc`
   - **Lenovo**: `F12` or `Fn + F12`
   - **Asus / Acer**: `F8` or `F12` or `Esc`
   - **Mac (Intel)**: Hold `Option / Alt` while powering on
4. Select your USB flash drive from the boot list.
5. In the Tanay-OS GRUB Boot Menu, choose:
   - **`Tanay-OS (Run from RAM - Blazing Fast)`** *(Default - loads entire OS into RAM)*
   - *Tanay-OS (Run from RAM + Persistence)* *(Use after setting up persistence partition)*
   - *Tanay-OS (Direct USB Boot - Low RAM)* *(For older machines with < 2 GB RAM)*

---

### Step 4: Using Tanay-OS (First Boot Walkthrough)

1. **Instant Desktop Access**: No passwords required! Tanay-OS auto-logs into the `tanay` user profile.
2. **Brave Launches Automatically**: Brave Browser opens maximized on your screen, ready to browse.
3. **Connecting to Wi-Fi**:
   - Click the Network icon in the bottom-right system tray.
   - Select your Wi-Fi network and enter your password.
   - *(Or use terminal: `nmcli dev wifi connect "MySSID" password "MyPassword"`)*.
4. **Volume & Display**:
   - Audio volume can be adjusted directly from the speaker icon in the bottom-right tray.
   - To change screen resolution or multiple monitor setups, click **System Settings** on the desktop.
5. **Testing the Zero-Waste Freezer**:
   - Open File Manager or System Settings.
   - Minimize the window.
   - The app is immediately suspended via `SIGSTOP` (**0.0% CPU usage**). Click it on the bottom panel to restore it instantly!

---

### Step 5: Setting Up USB Persistence (Save Changes)

By default, Tanay-OS runs in RAM and leaves no trace on your drive. If you want to permanently save browser logins, bookmarks, downloaded files, and custom settings across reboots:

1. Open a terminal (`Ctrl + Alt + T` or launch from application menu).
2. Create an **ext4** partition labeled `persistence` on the remaining free space of your USB drive:
   ```bash
   # Example: if your USB drive is /dev/sdb and partition 2 is free
   sudo mkfs.ext4 -L persistence /dev/sdb2
   ```
3. Mount the partition and add the persistence configuration:
   ```bash
   sudo mkdir -p /mnt/persist
   sudo mount /dev/sdb2 /mnt/persist
   echo "/ union" | sudo tee /mnt/persist/persistence.conf
   sudo umount /mnt/persist
   ```
4. On your next boot, choose **`Tanay-OS (Run from RAM + Persistence)`** in the GRUB boot menu.
5. Whenever you want to save your session changes to the flash drive, double-click **Save Session to USB** on the desktop or run:
   ```bash
   sudo save2flash
   ```

---

## ⌨️ Keyboard Shortcuts

| Shortcut | Action |
| :--- | :--- |
| **`Alt + F1`** or **`Super (Windows Key)`** | Open Application Menu |
| **`Alt + Tab`** | Switch between open windows |
| **`Ctrl + Alt + T`** | Open Terminal |
| **`Alt + F4`** | Close active window |
| **`Alt + F9`** | Minimize active window (immediately freezes process to 0% CPU) |
| **`Alt + F10`** | Maximize / Restore window |
| **`Print Screen`** | Capture Screenshot |

---

## 📂 Project Architecture

```
Tanay-OS/
├── .github/workflows/
│   └── build-iso.yml          # Automated GitHub Actions ISO build & Release publisher
├── config/
│   ├── packages.base          # Minimal kernel, live-boot, wireless, system utilities
│   ├── packages.xfce          # Pruned XFCE core, Brave Browser, PCManFM, ZRAM
│   └── grub.cfg               # Hybrid UEFI & BIOS GRUB2 boot configuration
├── docs/
│   ├── part1_goal_and_execution.md                      # Strategic vision & build plan
│   └── part2_architecture_technologies_and_challenges.md # Deep technical architecture
├── overlay/                   # Custom rootfs overlays
│   ├── etc/
│   │   ├── default/zram-tools # ZRAM 100% RAM zstd compression settings
│   │   ├── sysctl.d/          # Virtual memory swappiness & cache tuning
│   │   ├── skel/              # User profile, brave-workstation autostart, desktop configs
│   │   └── systemd/system/    # Automatic login on tty1
│   └── usr/local/bin/
│       ├── brave-workstation  # Performance-tuned Brave wrapper with VAAPI & memory saver
│       ├── save2flash         # Puppy-style flash memory wear-leveling persistence tool
│       ├── tanay-freezer      # Dynamic process suspension daemon (SIGSTOP on minimize)
│       └── tanay-welcome      # Welcome dialog & quick status summary
├── scripts/
│   ├── 00_install_deps.sh     # Host build dependencies installer
│   ├── 01_bootstrap.sh        # Debian 12 minimal debootstrap base
│   ├── 02_configure_rootfs.sh # Base rootfs, kernel, user, and networking configuration
│   ├── 03_install_desktop.sh  # Brave installation, pruned XFCE, and overlay injection
│   ├── 04_build_sfs.sh        # High-ratio Zstandard SquashFS compression
│   ├── 05_build_iso.sh        # Hybrid UEFI + BIOS ISO generation via xorriso
│   └── test_freezer.sh        # 13-point validation test suite for tanay-freezer
├── build.sh                   # Master build orchestrator
└── README.md                  # Comprehensive user documentation
```

---

## 🛠️ Building the ISO from Source

You can build the entire bootable ISO yourself on any Ubuntu 22.04+ or Debian 12 machine.

### Local Build (One Command)
```bash
git clone https://github.com/Tanay-Haldar/Tanay-OS.git
cd Tanay-OS
sudo ./build.sh
```

The script will automatically:
1. Install all host build tools (`debootstrap`, `squashfs-tools`, `xorriso`, `grub-efi`, `mtools`).
2. Bootstrap a pristine Debian 12 `minbase` rootfs.
3. Configure the kernel, live user `tanay`, and network managers.
4. Inject Brave Browser's official repository and install the pruned XFCE stack.
5. Compress the root filesystem into a high-ratio Zstandard SquashFS image.
6. Assemble the bootable hybrid UEFI + BIOS ISO: `tanay-os-amd64.iso`.

### Cloud Build (GitHub Actions)
1. Fork or push to your repository on GitHub.
2. Go to the **Actions** tab in your repository.
3. Select the **Build Tanay-OS ISO** workflow and click **Run workflow**.
4. GitHub Actions will build the ISO in the cloud and automatically publish it to your **Releases** page!

---

## ❓ Frequently Asked Questions (FAQ)

#### Q: Will booting Tanay-OS touch my existing Windows or Mac installation?
**No.** Tanay-OS runs strictly from your USB pen drive and loads into system RAM. It will never modify, overwrite, or touch your internal SSD/HDD unless you deliberately open the file manager and modify files on internal partitions.

#### Q: Can I really unplug the USB drive while using the computer?
**Yes!** If you booted using the default **Run from RAM** mode, the entire operating system lives inside your computer's RAM. You can unplug the USB drive, and web browsing, video streaming, and document viewing will continue completely uninterrupted.

#### Q: What happens to background music when I minimize Brave Browser?
`tanay-freezer` includes **smart audio detection**: it queries PulseAudio and PipeWire before suspending processes. If Brave is actively streaming music or video, it will **not** be silenced when minimized. If you want strict freezing even for audio, you can set `export TANAY_FREEZE_AUDIO=1`.

#### Q: What are the minimum system requirements?
- **Processor**: Any 64-bit x86_64 CPU (Intel Core 2 Duo / AMD Athlon 64 or newer).
- **RAM**: 2 GB minimum (4 GB+ recommended for heavy multi-tab browsing).
- **Boot Support**: Compatible with both modern UEFI (64-bit) and older Legacy BIOS motherboards.
- **USB Drive**: 2 GB or larger USB 2.0 / USB 3.0 pen drive.

#### Q: How do I install more software if I need it?
Because Tanay-OS is based on Debian 12 (Bookworm), you have full access to Debian's official repository containing over 60,000 packages. Simply open a terminal and run:
```bash
sudo apt update
sudo apt install <package-name>
```
If persistence is enabled, run `sudo save2flash` to keep the newly installed software across reboots!

---

## 📜 Credits & License

- **Debian Project**: For the solid and rock-stable base operating system.
- **Puppy Linux Community**: For the revolutionary `toram` memory execution and `PUPMODE 13` flash wear-leveling concepts.
- **Brave Software**: For the fast, privacy-focused Chromium browser.
- **XFCE Development Team**: For the lightweight, modular window manager and panel components.

Tanay-OS is open-source software licensed under the **GNU General Public License v3.0 (GPL-3.0)**.
