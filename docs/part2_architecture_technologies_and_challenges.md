# Tanay-OS Implementation Plan — Part 2: Architecture, Technologies & Engineering Challenges

---

## 1. Deep Structural Architecture

The architecture of Tanay-OS is designed around a single guiding principle: **radical efficiency through single-task prioritization**.

```mermaid
flowchart TD
    subgraph Hardware ["Hardware Layer"]
        CPU["CPU Cores (Prioritized for Brave)"]
        GPU["GPU (Hardware VAAPI Video Decoding)"]
        RAM["Physical RAM (Split: OS Cache + ZRAM + Active Apps)"]
        USB["USB Pen Drive (Read-mostly, low wear)"]
    end

    subgraph KernelAndInit ["Kernel & Initramfs Layer"]
        KER["Linux LTS Kernel (amd64)"]
        ZRAM["ZRAM (zstd compressed in-RAM swap)"]
        OVL["OverlayFS (lower: SquashFS / upper: tmpfs)"]
    end

    subgraph WindowSystem ["Display & Process Freezing Subsystem"]
        XORG["X.org Display Server"]
        XFWM["xfwm4 Window Manager"]
        FREEZER["tanay-freezer (Process Suspension Engine)"]
    end

    subgraph Applications ["Application Layer"]
        BRAVE["🦁 Brave Browser (Active Foreground: 100% CPU Available)"]
        FM["📁 PCManFM (Background / Minimized: 0% CPU - SIGSTOP)"]
        SET["⚙️ Settings (Background / Minimized: 0% CPU - SIGSTOP)"]
    end

    Hardware --> KernelAndInit
    KernelAndInit --> WindowSystem
    WindowSystem --> Applications
    FREEZER -.->|Watches _NET_WM_STATE_HIDDEN| Applications
```

### 1.1 The Process Freezing Subsystem (`tanay-freezer`)
How Tanay-OS enforces that **"if something is minimized, then it is not running"**:

1. **State Interception**:
   X11 Extended Window Manager Hints (EWMH) standardizes window states. When a user clicks the minimize button in `xfwm4`, the window manager assigns the atom:
   $$\text{Window Atom} = \text{\_NET\_WM\_STATE\_HIDDEN}$$
2. **Process Identification**:
   The daemon queries `_NET_WM_PID` from the window handle to acquire the exact process ID ($PID$) and its process tree ($PPID \rightarrow PID \rightarrow \text{children}$).
3. **Freezing Cycle (Signal Dispatch)**:
   - When window state transitions to **HIDDEN**:
     $$\text{Action} \longrightarrow \text{kill} -s \text{SIGSTOP } \$PID$$
     The Linux kernel deschedules the thread tasks immediately. The process consumes **0.0% CPU**, ceases execution, but preserves its memory pages in RAM.
   - When window state transitions to **ACTIVE** (unminimized or clicked on taskbar):
     $$\text{Action} \longrightarrow \text{kill} -s \text{SIGCONT } \$PID$$
     The kernel immediately schedules the process back into the runqueue without reloading from disk.

---

## 2. Core Technologies Used & Why

| Technology Component | Selection | Architectural Justification |
| :--- | :--- | :--- |
| **Base Foundation** | Debian 12 (Bookworm) `minbase` | Provides an ultra-clean foundation with zero pre-installed desktop services, while giving access to Debian's vast, stable package repository and security updates. |
| **Window Manager** | `xfwm4` + `xfce4-panel` | Extremely fast and lightweight (~30MB RAM combined), rock-solid EWMH compliance for window state tracking, and highly customizable single-taskbar interface. |
| **File Manager** | `pcmanfm` | Chosen over XFCE's default `thunar` because PCManFM is lighter, faster, does not spawn heavy thumbnailing daemons (`tumbler`), and handles desktop shortcuts natively. |
| **Primary Browser** | `brave-browser` (official release) | Built-in ad-blocking, tracker suppression, memory-saver features, and native Chromium hardware video acceleration (`vaapi`). |
| **Process Control** | POSIX Signals (`SIGSTOP` / `SIGCONT`) via `xprop` | Extremely low latency, zero kernel patching required, native Linux process control supported across all standard binaries. |
| **RAM Compression** | `zram-tools` (Zstandard algorithm) | Creates a compressed swap space in RAM with a ~3:1 compression ratio, effectively turning 4GB of physical RAM into ~7GB of usable workspace. |
| **Filesystem Layer** | OverlayFS + SquashFS (`zstd -19`) | Puppy Linux's layered architecture: rapid decompression at boot, flash-safe persistence, and read-only system immutability. |
| **Bootloader** | GRUB2 Hybrid (UEFI + MBR) | Universal booting across all modern 64-bit UEFI PCs as well as legacy BIOS motherboards. |

---

## 3. Engineering Challenges, Technical Problems & Solutions

### Problem 1: X11 Event Socket Queue Blocking on Frozen Windows
- **The Problem**: In the X11 architecture, clients maintain an open Unix domain socket connection to the X server. If a client is suspended with `SIGSTOP`, and the X server continues sending events to it (such as screen redraws, keyboard focus notifications, or cursor movements), the socket buffer can saturate. If the X server blocks waiting on the client's socket, the entire graphical interface could freeze.
- **The Solution**:
  1. We only freeze the child processes or isolate client redraws by ensuring `xfwm4` does not route input focus to hidden windows.
  2. The `tanay-freezer` daemon monitors `_NET_CLIENT_LIST` and filters windows: background service daemons (like `dbus`, `xfce4-panel`, `xsettingsd`) are strictly protected on an **immune whitelist**.
  3. We apply a 1-second debounce: the application is granted a grace period of 1000ms after minimizing to flush any pending X11 flush requests before receiving `SIGSTOP`.

### Problem 2: Brave Browser Tab Audio & Media Suspension
- **The Problem**: A user may minimize Brave Browser while listening to music (e.g. YouTube, Spotify Web, or podcasts). If Brave is unconditionally frozen via `SIGSTOP`, audio will immediately cut off.
- **The Solution**:
  - We introduce a **smart media policy**:
    - Auxiliary applications (File Manager, Settings dialogs) are **always frozen immediately** when minimized.
    - Brave Browser can either:
      - Option A: Respect an audio playback check (if PulseAudio/PipeWire reports active audio playback from Brave, delay freeze or keep audio thread running).
      - Option B: Strict Kiosk Mode: Brave is always foregrounded or unminimized when working; minimizing freezes everything according to the user's strict requirement.

### Problem 3: Preventing Debian & XFCE "Desktop Creep"
- **The Problem**: Standard `apt-get install xfce4` pulls in `recommends` and `suggests`, which installs `tumbler`, `tracker-miner`, `gnome-keyring`, `evolution-data-server`, `samba`, and multiple Python daemons. This bloats the ISO by 600MB+ and consumes 200MB+ of background RAM.
- **The Solution**:
  - Strictly enforce `--no-install-recommends` on every package installation in `03_install_desktop.sh`.
  - Install *only* atomic packages: `xfwm4`, `xfce4-panel`, `xfconf`, and `xfce4-settings`.
  - Mask non-essential systemd services (`systemctl mask bluetooth cups avahi-daemon`).

### Problem 4: Flash Drive Longevity & NAND Wear (Puppy PUPMODE Solution)
- **The Problem**: Chromium-based browsers like Brave perform thousands of small, randomized SQLite database writes per minute (history, cookies, session storage, indexdb). On cheap USB pen drives, this random write load causes severe system stutter and rapidly burns out flash memory cells.
- **The Solution**:
  - Implement Puppy Linux's **PUPMODE 13** model: the browser profile directory (`/home/tanay/.config/BraveSoftware`) and all root modifications exist exclusively in high-speed RAM (`tmpfs`).
  - Zero disk I/O touches the USB drive during normal operation.
  - The [`save2flash`](file:///home/antigravity/Tanay-Haldar/Tanay-OS/overlay/usr/local/bin/save2flash) utility synchronizes the RAM changes to the USB drive in a sequential, wear-leveled pass when requested or upon system shutdown.

### Problem 5: OOM (Out of Memory) Under Heavy Multi-Tab Browsing
- **The Problem**: Since the OS squashfs resides in RAM (`toram` consumes ~450MB), on a device with limited memory (e.g., 4GB RAM), opening numerous heavy web pages could trigger the Linux OOM killer.
- **The Solution**:
  1. Configure **ZRAM** with `zstd` compression: dynamically compresses inactive RAM pages with ultra-low latency.
  2. Launch Brave with Chromium memory-saver flags:
     ```bash
     brave-browser --enable-features=HighEfficiencyModeAvailable,VaapiVideoDecoder \
                   --disable-background-networking \
                   --memory-pressure-off
     ```
  3. Brave's native Memory Saver automatically discards inactive background tabs, freeing up RAM for the active viewport.
