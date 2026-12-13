# GanOS 27.0.0 Obsidian — Beta 2 QEMU Screenshot Index

All screenshots below are **actual QEMU framebuffer captures** (`screendump` via QMP) taken directly from the running **GanOS 27.0.0 Obsidian Beta 2** (`ganos-27.0.0-beta2-user-x64.iso`, SHA-256: `ecc868bc217db6efa96df82f0ea89c71efbe21712651a67371b6bf631d3487d0`) virtual machine. No mockups, generated images, or host-rendered screenshots are used.

---

## Summary Table

| # | Screenshot | Resolution | Component / Feature | Verification Status |
|---|---|---|---|---|
| 1 | [`01_grub_boot_menu.png`](screenshots/01_grub_boot_menu.png) | `1920x1080` | GanOS GRUB Boot Menu (UEFI, all 6 official entries) | Captured & Verified |
| 2 | [`02_ganos_desktop.png`](screenshots/02_ganos_desktop.png) | `1280x800` | GanOS KDE Plasma 6.7 Desktop (Obsidian theme, panel, installer icon) | Captured & Verified |
| 3 | [`03_ganos_controlllsss.png`](screenshots/03_ganos_controlllsss.png) | `1280x800` | GanOS CONTROLLLSSS (top-edge hover control center, sliders, MPRIS, events) | Captured & Verified |
| 4 | [`04_ganos_updater.png`](screenshots/04_ganos_updater.png) | `1280x800` | GanOS Updater (version/arch detection, `.ganupd` verification, history) | Captured & Verified |
| 5 | [`05_ganos_recovery.png`](screenshots/05_ganos_recovery.png) | `1280x720` | GanOS Recovery (GRUB Entry #6, all 6 official sections) | Captured & Verified |
| 6 | [`06_ganos_compatibility_center.png`](screenshots/06_ganos_compatibility_center.png) | `1280x800` | GanOS Compatibility Center (live system/package/app compatibility scan) | Captured & Verified |
| 7 | [`07_ganos_migration_tool.png`](screenshots/07_ganos_migration_tool.png) | `1280x800` | GanOS Migration Tool (read-only Linux source selection & safety notes) | Captured & Verified |
| 8 | [`08_ganos_system_inspector.png`](screenshots/08_ganos_system_inspector.png) | `1280x800` | GanOS System Inspector (live diagnostics with Privacy Shield active) | Captured & Verified |
| 9 | [`09_application_launcher.png`](screenshots/09_application_launcher.png) | `1280x800` | KDE Plasma Application Launcher with official GanOS icon | Captured & Verified |
| 10 | [`10_cli_verification_live.png`](screenshots/10_cli_verification_live.png) | `1280x800` | Live QEMU CLI Verification (`.ganupd` verify, safe migration, redacted export) | Captured & Verified |
| 11 | [`11_recovery_ganupd_update.png`](screenshots/11_recovery_ganupd_update.png) | `1280x800` | GanOS Recovery Automated `.ganupd` Update (`--update-<file>` + rollback snapshot) | Captured & Verified |

---

## Detailed Captures

### 1. GanOS GRUB Boot Menu (UEFI)
Displays the GanOS Obsidian GRUB theme with logo on the left and all 6 official menu entries on the right, including **Boot into GanOS Recovery**.

![GanOS GRUB Boot Menu](screenshots/01_grub_boot_menu.png)

---

### 2. GanOS KDE Plasma 6.7 Desktop
Live KDE Plasma 6.7 desktop running in QEMU with the GanOS Obsidian wallpaper, `Install GanOS` desktop entry, and bottom panel with the official GanOS Application Launcher logo.

![GanOS Desktop](screenshots/02_ganos_desktop.png)

---

### 3. GanOS CONTROLLLSSS
Top-edge hover control center (`CONTROLLLSSS`) opened directly on the live Plasma desktop, showing Quick Controls (with graceful `Unavailable` handling for absent VM Wi-Fi/Bluetooth hardware), Audio & Brightness sliders, AC Power profile (`Balanced`), MPRIS Playback Customization, Events & Notifications, and KDE Settings shortcuts.

![GanOS CONTROLLLSSS](screenshots/03_ganos_controlllsss.png)

---

### 4. GanOS Updater
Live GanOS Updater detecting `GanOS 27.0.0 Obsidian (User x64 — Beta 2)`, architecture `x86_64`, and `.ganupd` package format, with GitHub release checks, local `.ganupd` signature/checksum verification, and update history.

![GanOS Updater](screenshots/04_ganos_updater.png)

---

### 5. GanOS Recovery
Booted directly from GRUB entry #6 (`Boot into GanOS Recovery`) into `ganos-recovery.target` on `tty1`, showing all 6 official sections (**1. System Repair**, **2. System Restore**, **3. Boot Repair**, **4. Update Recovery**, **5. Utilities**, **6. Terminals**) and the exact GanOS legal disclaimer.

![GanOS Recovery](screenshots/05_ganos_recovery.png)

---

### 6. GanOS Compatibility Center
Evidence-based compatibility audit running live inside QEMU, reporting `Compatible`, `Partially Compatible`, `Unsupported`, and `Unknown` statuses across system, hardware, packages, and applications.

![GanOS Compatibility Center](screenshots/06_ganos_compatibility_center.png)

---

### 7. GanOS Migration Tool
Read-only Linux migration assistant displaying target home directory (`/home/liveuser`), selectable personal data categories, explicit safety guarantees, and clear explanations of what can and cannot be migrated.

![GanOS Migration Tool](screenshots/07_ganos_migration_tool.png)

---

### 8. GanOS System Inspector
Live diagnostic collector showing hardware, OS, kernel, storage, package health, and log inspection with the **Privacy Shield** active (redacting secrets, keys, tokens, IPs, MACs, and username prior to export).

![GanOS System Inspector](screenshots/08_ganos_system_inspector.png)

---

### 9. KDE Plasma Application Launcher
KDE Kickoff Application Launcher triggered via the official GanOS logo icon on the bottom-left panel, styled in the GanOS Obsidian dark purple palette.

![GanOS Application Launcher](screenshots/09_application_launcher.png)

---

### 10. Live QEMU CLI Functional Verification
Terminal verification inside the live QEMU VM proving end-to-end execution of:
- `ganos-updater --verify` (`valid: true`, Ed25519 signature + SHA-256 checksum verified)
- `ganos-migration-tool --migrate` (read-only migration from a synthetic Ubuntu 24.04.2 LTS test volume: `copied: 4, errors: []`)
- `ganos-system-inspector --export` (Privacy Shield redaction verified: secrets/keys, IPs/MACs, and username redacted)

![Live QEMU CLI Verification](screenshots/10_cli_verification_live.png)

---

### 11. GanOS Recovery Automated `.ganupd` Update (`--update-<file>`)
Live execution of `ganos-recovery --no-reboot --update-/mnt/ganos-27_1_0-x86_64-update.ganupd` inside the disposable QEMU VM, demonstrating strict Ed25519 + SHA-256 verification, automatic rollback snapshot creation (`/var/lib/ganos/updates/rollback/20261213T085718Z`), and verified payload installation (`/etc/ganos/update-applied-27.1.0`).

![Recovery .ganupd Update](screenshots/11_recovery_ganupd_update.png)
