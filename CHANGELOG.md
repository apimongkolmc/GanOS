# Changelog

All notable changes to **GanOS (MCrganManOS)** are documented in this file.

---

## [27.0.0 Beta 2 (`27.0.0-beta2`)] — 2026-12-13

### Added
- **GanOS Updater (`ganos-updater`) & Official `.ganupd` Engine (`usr/lib/ganos/ganupd.py`, `ganos-pack-update`, `ganos-updater-helper`):**
  - Full PyQt6 + CLI operating-system updater checking `apimongkolmc/GanOS` GitHub releases.
  - Installed GanOS version and architecture detection (`x86_64`, `aarch64`, `i386`).
  - Official `.ganupd` package format and strict naming validation: `ganos-[mainver]_[minor]_[minor2]-[arch]-update.ganupd`.
  - Mandatory Ed25519 signature (`/etc/ganos/keys/ganos-release.pub`) and SHA-256 checksum verification — unverified packages are never executed.
  - Safe download progress/cancellation, persistent update history (`/var/lib/ganos/updates/history.json`), Polkit privilege elevation (`org.ganos.updater.policy`), and recovery staging (`--update-<file>`).
  - Automatic rollback snapshots under `/var/lib/ganos/updates/rollback/<timestamp>/`.
- **GanOS Recovery (`ganos-recovery`, `ganos-recovery.target`, `ganos-recovery.service`):**
  - Dedicated Rich TUI recovery environment booted directly from official GRUB entry #6 (`Boot into GanOS Recovery`) on `tty1`.
  - Exact 6 official sections: **1. System Repair**, **2. System Restore**, **3. Boot Repair**, **4. Update Recovery**, **5. Utilities**, **6. Terminals**.
  - Automated `.ganupd` update processor via `--update-<file>` kernel/GRUB argument (`/boot/grub/ganos-recovery-cmd.cfg`).
- **GanOS Compatibility Center (`ganos-compatibility-center`):**
  - Evidence-based compatibility checker for current GanOS edition, CPU architecture, hardware, packages, and applications.
  - Clear status classification (`Compatible`, `Partially Compatible`, `Unsupported`, `Unknown`) with explanations and recommendations.
- **GanOS Migration Tool (`ganos-migration-tool`):**
  - Safe, strictly read-only Linux-to-GanOS user data migration assistant.
  - Detects mounted Linux installations, provides a migration preview, preserves file permissions, reports progress and final summary, and never formats disks or deletes source files without explicit confirmation.
- **GanOS System Inspector (`ganos-system-inspector`):**
  - Diagnostic report generator covering GanOS identity, CPU/RAM/storage/PCI hardware, package/dependency health, and recent system errors.
  - Built-in **Privacy Shield** automatically redacting passwords, Bearer/API tokens, private keys, IP/MAC addresses, and usernames, with full review before `.txt`/`.json` export.
- **Shared GanOS Obsidian PyQt6 Design System (`usr/lib/ganos/theme.py`):**
  - Unified dark/light Obsidian palette, typography, icons (`ganos-updater.svg`, `ganos-compatibility.svg`, `ganos-migration.svg`, `ganos-inspector.svg`), and desktop launcher entries across all Beta 2 applications.
- **Beta 2 Documentation, QEMU Test Report & Verified Screenshots:**
  - Feature docs: `docs/GANOS_UPDATER_AND_GANUPD.md`, `docs/GANOS_RECOVERY.md`, `docs/GANOS_COMPATIBILITY_CENTER.md`, `docs/GANOS_MIGRATION_TOOL.md`, `docs/GANOS_SYSTEM_INSPECTOR.md`.
  - QEMU testing evidence: `docs/beta-2/QEMU_TEST_REPORT.md`, `docs/beta-2/SCREENSHOTS.md`, `docs/beta-2/screenshots/` (11 real QEMU framebuffer captures), and `docs/beta-2/RELEASE_NOTES.md`.
- **Expanded Automated Test Suite (`scripts/test-suite.sh`):**
  - Expanded to 13 automated test suites covering `.ganupd` signing/verification/tamper rejection/rollback, Recovery sections, Compatibility Center, Migration Tool safety, and System Inspector privacy redaction.

### Changed
- Updated GanOS version metadata, Calamares branding (`2.0_gos27-00`), live hooks, build scripts (`build.sh`, `auto/config`), and CI workflow (`.github/workflows/build-iso.yml`) to **27.0.0 Obsidian — Beta 2 (`27.0.0-beta2`)**.
- Updated GRUB menu generation (`09_ganos_menu` and `0500-ganos-live-grub.hook.binary`) so entry #6 boots built-in `ganos-recovery.target` directly and honors staged `/boot/grub/ganos-recovery-cmd.cfg` update commands.
- Added `python3-rich`, `openssl`, and `pciutils` to `ganos-core.list.chroot` and `python3-pyqt6` to `ganos-user-desktop.list.chroot`.
- Preserved GanOS CONTROLLLSSS, KDE Plasma 6.7 desktop layout, `gterm`, Calamares, Agnes Tachyon animated wallpaper, and the exact GanOS legal disclaimer.

### Fixed
- Fixed `IndexError: 4` when launching installed `/usr/bin/ganos-*` PyQt6 applications outside a source tree (discovered and verified fixed in QEMU).
- Fixed single-quoted heredoc expansion bug in `etc/grub.d/09_ganos_menu` that prevented `${REL_LINUX}` from expanding in the Recovery GRUB entry.
- Fixed `sys.path` parent resolution in `ganos-recovery` and `ganos-pack-update`.
- Fixed regex ordering in `ganos-system-inspector` so `Bearer <token>` and `Authorization:` headers are completely redacted before generic header matching.

### Removed
- None in Beta 2 (GanOS NEXT was discontinued in Beta 1).

### Known Issues
- **QEMU TCG Software Rendering:** Under non-KVM QEMU TCG software emulation, `kwin_wayland` fails EGL DRI2 initialization (`virtio-vga`) and Calamares QML requires hardware GL or KVM; X11 + `QT_QUICK_BACKEND=software` works reliably.
- **Guest Clock & Live GitHub HTTPS:** In isolated QEMU environments with future-dated clocks, live GitHub API HTTPS calls fail TLS certificate date verification; the Updater handles this gracefully without crashing.
- **Hardware-Dependent Controls:** Wi-Fi, Bluetooth, and battery controls in GanOS CONTROLLLSSS show `Unavailable` / `Desktop Mode` on virtual machines lacking those devices.
- **Other Editions:** Beta 2 QEMU verification covered `user-x64`; `server`, `starter`, `legacy`, `user-arm64`, and `raspberry-pi` ISOs have not yet undergone Beta 2 QEMU runs.

### Testing Results
- **Automated Suite (`./scripts/test-suite.sh`):** **13 / 13 Passed**
- **Bootable ISO Build (`dist/ganos-27.0.0-beta2-user-x64.iso`):** **Built & Checksummed** (`3.2 GiB`, SHA-256 `ecc868bc217db6efa96df82f0ea89c71efbe21712651a67371b6bf631d3487d0`)
- **QEMU Testing (`docs/beta-2/QEMU_TEST_REPORT.md`):** **12 Passed**, **0 Failed**, **3 Blocked** (TCG non-KVM Calamares/Wayland, isolated future-clock GitHub TLS), **1 Not Tested** (non-`user-x64` editions).

---

## [27.0.0 Beta 1 (`2027-00-beta1`)] — 2026-12-12

### Added
- **GanOS CONTROLLLSSS** (`org.ganos.controlllsss`) — Native KDE Plasma 6.7 top-edge hover Quick Control, Settings, Playback Customization (MPRIS), and Events Panel.
- Starter Edition (Xfce) GanOS Obsidian wallpaper and panel theming.

### Removed
- Discontinued **GanOS NEXT** (Arch Linux / Hyprland / Caelestia Shell edition).

---

## [27.0.0 Alpha 3 (`2027-00-alpha3`)] — 2026-12-07

### Added
- Full GanOS branding across desktop, Application Launcher, Fastfetch/Neofetch, login screen, and Calamares.
- Dual UEFI (BGRT manufacturer logo preserved) and Legacy BIOS Plymouth boot splashes.
- Agnes Tachyon animated desktop wallpaper option (muted by default, with static fallback).
- Multi-edition build support (`user-x64`, `user-arm64`, `server`, `starter`, `legacy`, `raspberry-pi`).
