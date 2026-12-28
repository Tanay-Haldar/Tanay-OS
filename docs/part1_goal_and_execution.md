# Tanay-OS Implementation Plan — Part 1: Strategic Goal & Execution Roadmap

---

## 1. Executive Summary & Core Mission

**Tanay-OS** is an ultra-focused, single-purpose Live USB operating system engineered to turn any PC or laptop into a dedicated, high-speed web workstation. 

Unlike general-purpose distributions that run dozens of background daemons, cron jobs, indexing services, and bundled bloatware, **Tanay-OS allocates virtually 100% of the computer's CPU, GPU, and RAM to a single primary powerhouse: Brave Browser**.

```mermaid
flowchart TD
    subgraph SystemResources ["System Resources (CPU / RAM / GPU)"]
        RES["Hardware Pool"]
    end

    subgraph TheTrinity ["The Strict 3-Application Ecosystem"]
        direction TB
        BRAVE["🦁 Brave Browser\n(Primary Workstation: 90%+ RAM & CPU)"]
        FM["📁 File Manager (PCManFM)\n(Lightweight Local File Access)"]
        SET["⚙️ System Settings\n(Display, Sound, Wi-Fi Config)"]
    end

    subgraph ExecutionEngine ["Live OS Execution Architecture"]
        RAM["RAM / tmpfs Layer (Run-from-RAM)"]
        FREEZER["❄️ Tanay Window Freezer Daemon (SIGSTOP on Minimize)"]
    end

    RES --> RAM
    RAM --> BRAVE
    RAM --> FM
    RAM --> SET
    FREEZER -.->|Freezes background processes| FM
    FREEZER -.->|Freezes background processes| SET
```

---

## 2. The Architectural Paradigm

### A. The Strict 3-Application Trinity
In Tanay-OS, **nothing unnecessary is allowed to run**. The system is strictly stripped to three applications:
1. **Brave Browser (Primary App)**:
   - Optimized with GPU hardware video acceleration (`vaapi`), low-memory profile, and ad/tracker blocking.
   - Assigned the highest CPU scheduling priority (`nice -n -5`) and I/O priority.
2. **File Manager (`pcmanfm`)**:
   - Ultra-lightweight file management and desktop handler consuming less than 15 MB of RAM.
   - Used only when the user needs to manage downloads, USB storage files, or view directories.
3. **System Settings (`xfce4-settings-manager`)**:
   - Centralized control for screen resolution, audio levels, Wi-Fi connections, and mouse/touchpad sensitivity.
   - Closed or minimized when not actively configuring hardware.

### B. Minimized Window Freezing ("Zero-Waste" Execution)
The defining feature of Tanay-OS is **dynamic process suspension on window minimize**:
- In standard operating systems (Windows, macOS, Ubuntu), minimizing an application keeps its background threads running, continuously consuming CPU cycles, polling events, and thrashing cache lines.
- In **Tanay-OS**, when a window (such as the File Manager or Settings) is minimized or hidden:
  1. The window manager event listener detects the `_NET_WM_STATE_HIDDEN` state.
  2. The process is immediately paused using POSIX `SIGSTOP`.
  3. **Its CPU usage drops to exactly 0.0%**.
  4. When the user clicks the window on the taskbar to restore it, the daemon sends `SIGCONT`, instantaneously resuming execution where it left off with zero lag.

### C. Run-100%-from-RAM (Puppy Linux Core)
- System SquashFS image is copied to RAM on boot (`toram`).
- USB read/write latency is eliminated; web browsing, tab switching, and local operations run at RAM bus speeds.
- All live changes occur in RAM overlay; user persistence writes back to flash storage only on shutdown or manual synchronization via `save2flash`.

---

## 3. Step-by-Step Execution Plan (How We Are Going to Make That)

```mermaid
flowchart LR
    P1["Phase 1:\nMinimal Debian\nDebootstrap"] --> P2["Phase 2:\nPruned XFCE &\nBrave Ingestion"]
    P2 --> P3["Phase 3:\nProcess Freezer\nDaemon Setup"]
    P3 --> P4["Phase 4:\nRAM OverlayFS &\nPersistence"]
    P4 --> P5["Phase 5:\nISO Generation &\nGitHub CI"]
```

### Phase 1: Minimal Debian Base Assembly (`debootstrap`)
1. Bootstrap Debian 12 (Bookworm) using the `--variant=minbase` flag to avoid standard Debian desktop bloat.
2. Purge documentation (`/usr/share/doc`), manpages (`/usr/share/man`), and unnecessary language locales (`localepurge`).
3. Include only the bare kernel (`linux-image-amd64`), live boot hooks (`live-boot`), essential hardware firmware, and NetworkManager.

### Phase 2: Stripping XFCE & Injecting Brave Browser
1. Install only the essential core of XFCE:
   - Window Manager: `xfwm4`
   - Taskbar / Panel: `xfce4-panel` (configured with single bottom bar, window buttons, clock, volume, and NetworkManager tray)
   - Configuration Daemon: `xfconf`
   - Settings Manager: `xfce4-settings`
2. Add Brave's official APT signing key and repository (`https://brave-browser-apt-release.s3.brave.com/`).
3. Install `brave-browser` and configure default launch flags for hardware acceleration and aggressive memory management.
4. Remove all extraneous default utilities (no games, no image viewers, no text editors, no terminal shortcuts on the desktop, no media players).

### Phase 3: Building the Dynamic Process Freezing Daemon (`tanay-freezer`)
1. Create a lightweight background daemon `/usr/local/bin/tanay-freezer`.
2. The daemon hooks into the X11 server via `xprop` / `xdotool` / `_NET_CLIENT_LIST` and monitors window state transitions.
3. Whitelist rules:
   - Brave Browser can be configured to continue playing audio when minimized (or frozen if strictly desired).
   - Any auxiliary utility (PCManFM, Settings dialogs, terminal) is immediately suspended via `kill -STOP $PID` the moment it is minimized.
   - Upon focus restoration (`_NET_ACTIVE_WINDOW`), `kill -CONT $PID` awakens the process.

### Phase 4: Puppy-Style OverlayFS & Flash Persistence
1. Configure `initramfs` with `live-boot` and `toram` parameters.
2. Provide `/usr/local/bin/save2flash`: a wear-leveling persistence script that flushes RAM overlay changes back to an `ext4` partition labeled `persistence` on the USB pen drive.
3. Configure `getty@tty1` autologin directly into user `tanay`, launching X11 and Brave automatically without any heavy Display Manager (LightDM/GDM).

### Phase 5: Automated ISO Build & Cloud CI/CD
1. Script the entire generation pipeline (`00_install_deps.sh` through `05_build_iso.sh`).
2. Utilize `xorriso` to create a hybrid ISO compatible with 64-bit UEFI and legacy MBR BIOS.
3. Connect GitHub Actions CI (`.github/workflows/build-iso.yml`) to automatically build and release the ISO image on GitHub.
