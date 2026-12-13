# GanOS 27.0.0 — Obsidian (`MCrganManOS`)

**Version:** `27.0.0` (Beta 2)  
**Codename:** Obsidian  
**Main Base:** Debian 14 (`forky`) | **Legacy:** Debian 12 (`bookworm`)  
**License:** GNU GPL v3.0  

> GanOS and Debian GNU/Linux comes with ABSOLUTELY NO WARRANTY, to the extent permitted by applicable law

---

## Six Active Editions, One Cohesive GanOS Identity

| Edition | Base Distribution | Architecture | Desktop / Mode | Installer | Notes |
|---|---|---|---|---|---|
| **User x64** | Debian 14 Forky | `x86_64` (`amd64`) | KDE Plasma 6.7 + **GanOS CONTROLLLSSS** | Calamares (`2.0_gos27-00`) + Plasma OOBE | Full desktop, top-edge **GanOS CONTROLLLSSS**, **GanOS Updater**, **GanOS Recovery**, **Compatibility Center**, **Migration Tool**, **System Inspector**, Firefox, LibreOffice, VLC, Flatpak, Timeshift, KDE Connect |
| **User ARM64** | Debian 14 Forky | `AArch64` (`arm64`) | KDE Plasma 6.7 + **GanOS CONTROLLLSSS** | Calamares (`2.0_gos27-00`) + Plasma OOBE | Same GanOS Plasma 6.7 + Beta 2 application suite; **Vesktop** provided instead of Discord; **Spotify not provided** |
| **Server** | Debian 14 Forky | `x86_64` & `ARM64` | Headless (`multi-user.target`) | **Gan-Cinst** (`/usr/sbin/gan-cinst`) | Lightweight headless default with SSH, Nano, Vim, Docker, GanOS Terminal, GanOS Recovery + 9 strictly opt-in components |
| **Starter** | Debian 14 Forky | `x86_64` (`amd64`) | Lightweight Xfce 4.20 | Calamares (GanOS branded) | Lean, bloat-free Xfce desktop with dedicated **GanOS Starter Edition · Xfce** wallpaper & GanOS Whisker Menu logo |
| **Legacy** | Debian 12 Bookworm | Older x86 (`i386` / `amd64`) | Lightweight Xfce 4.18 | Calamares (direct user setup) | Older x86 devices, GanOS Obsidian No-Branding wallpaper, native `neofetch`, **no OOBE** — username configured in installer |
| **Raspberry Pi** | Debian 14 Forky | `ARM64` (`aarch64`) | Server-oriented base + optional GUI | **Gan-Pi-Inst** (`/usr/sbin/gan-pi-inst`) | `raspi-firmware`, optional Xfce/KDE & server roles *(unverified on physical RPi hardware in Beta 2)* |

*(Unprivileged **PRoot Userspace** tarballs are also built separately under [`proot/`](proot/README.md) — strictly userspace, not bare-metal boot. **GanOS NEXT** (Arch Linux) was discontinued prior to Beta 1.)*

---

## Key Beta 2 Features & Applications

- **GanOS Updater & Official `.ganupd` Engine** ([`docs/GANOS_UPDATER_AND_GANUPD.md`](docs/GANOS_UPDATER_AND_GANUPD.md)):
  - Checks official GitHub releases (`apimongkolmc/GanOS`), validates official `ganos-[mainver]_[minor]_[minor2]-[arch]-update.ganupd` naming (`x86_64`, `aarch64`, `i386`), verifies Ed25519 signatures + SHA-256 checksums (never executes unverified packages), stages updates for **GanOS Recovery** (`--update-<file>`), and maintains persistent update history with automatic rollback.
- **GanOS Recovery** ([`docs/GANOS_RECOVERY.md`](docs/GANOS_RECOVERY.md)):
  - Dedicated GRUB 2 boot entry (`Boot into GanOS Recovery`, hotkey `6`) booting `ganos-recovery.target` with all **six sections**: **1. System Repair**, **2. System Restore**, **3. Boot Repair**, **4. Update Recovery** (`.ganupd` `--update-<file>` handler), **5. Utilities**, and **6. Terminals**.
- **GanOS Compatibility Center** ([`docs/GANOS_COMPATIBILITY_CENTER.md`](docs/GANOS_COMPATIBILITY_CENTER.md)):
  - Evidence-based compatibility checker (`Compatible` / `Partially Compatible` / `Unsupported` / `Unknown`) across current GanOS edition, CPU architecture/flags, hardware subsystems, applications, and live Debian APT packages.
- **GanOS Migration Tool** ([`docs/GANOS_MIGRATION_TOOL.md`](docs/GANOS_MIGRATION_TOOL.md)):
  - Safe, strictly read-only Linux user data migration assistant with preview, permission preservation (`~/.ssh` `0700`/`0600`), safe conflict handling, live progress, cancellation, and summary.
- **GanOS System Inspector** ([`docs/GANOS_SYSTEM_INSPECTOR.md`](docs/GANOS_SYSTEM_INSPECTOR.md)):
  - Troubleshooting diagnostic collector (OS identity, CPU/RAM/GPU/storage, package health, systemd/kernel errors) with automatic secret/key/IP/MAC/username privacy redaction and mandatory preview before `.txt`/`.json` export.
- **GanOS CONTROLLLSSS** ([`docs/GANOS_CONTROLLLSSS.md`](docs/GANOS_CONTROLLLSSS.md)):
  - Native KDE Plasma 6.7 top-edge hover quick control, settings, MPRIS2 playback, and KDE notifications panel (`Meta+C`).
- **Official GanOS Branding, Dual Boot Screens, Agnes Tachyon Wallpaper & GanOS Terminal (`gterm`):**
  - Preserved cleanly from Beta 1 / Alpha 3 across all editions.

---

## Beta 2 Verification & Release Documentation

- **Changelog:** [`CHANGELOG.md`](CHANGELOG.md)
- **QEMU Test Report:** [`docs/beta-2/QEMU_TEST_REPORT.md`](docs/beta-2/QEMU_TEST_REPORT.md)
- **QEMU Screenshot Index:** [`docs/beta-2/SCREENSHOTS.md`](docs/beta-2/SCREENSHOTS.md)
- **Prepared GitHub Release Description:** [`docs/beta-2/RELEASE_NOTES.md`](docs/beta-2/RELEASE_NOTES.md)
- **Known Limitations:** [`docs/KNOWN_LIMITATIONS.md`](docs/KNOWN_LIMITATIONS.md)

---

## Building Locally

```bash
# Run full automated verification suite (13 suites)
./scripts/test-suite.sh

# Build individual editions (outputs Zstandard .zst + .sha256 in dist/)
./build.sh --docker --edition user-x64
./build.sh --docker --edition user-arm64
./build.sh --docker --edition server-x64
./build.sh --docker --edition server-arm64
./build.sh --docker --edition starter
./build.sh --docker --edition legacy
./build.sh --docker --edition raspberry-pi
```

---

Made with ♥️ by MCrganMan.
