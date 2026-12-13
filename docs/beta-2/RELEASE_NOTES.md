# GanOS 27.0.0 Beta 2

> **Status:** Pre-Release (Beta 2)  
> **Codename:** Obsidian  
> **Base:** Debian 14 Forky • **Desktop:** KDE Plasma 6.7 • **Tag:** `2027-00-beta2`
>
> *GanOS and Debian GNU/Linux comes with ABSOLUTELY NO WARRANTY, to the extent permitted by applicable law*

---

## Release Overview

**GanOS 27.0.0 Beta 2** is a major platform milestone for **GanOS Obsidian**. Building on Beta 1's flagship **GanOS CONTROLLLSSS** top-edge control center, Beta 2 introduces a complete, cryptographically verified operating-system update and recovery architecture (**GanOS Updater**, the official **`.ganupd`** package format, and **GanOS Recovery**), alongside three brand-new native desktop utilities (**GanOS Compatibility Center**, **GanOS Migration Tool**, and **GanOS System Inspector**).

Every Beta 2 feature has been integrated into the live `user-x64` ISO, validated by 13 automated test suites, and tested inside QEMU with real framebuffer screenshots.

---

## New Features

### 1. GanOS Updater & Official `.ganupd` Update Engine
- Checks the official `apimongkolmc/GanOS` GitHub repository for compatible releases.
- Detects installed GanOS version, edition, and architecture (`x86_64`, `aarch64`, `i386`).
- Enforces the official `.ganupd` naming specification:
  `ganos-[mainver]_[minor]_[minor2]-[arch]-update.ganupd`
- Requires valid **Ed25519 signature** (`/etc/ganos/keys/ganos-release.pub`) and **SHA-256 checksum** before any update can be staged or applied — unverified packages are strictly rejected.
- Stages verified updates for **GanOS Recovery** via `--update-<file>`, creates automatic rollback snapshots, and records persistent update history.

### 2. GanOS Recovery
- Official **GRUB Entry #6 (`Boot into GanOS Recovery`)** now boots directly into a dedicated recovery environment (`ganos-recovery.target` on `tty1`) without requiring external recovery media.
- Implements all **six official recovery sections**:
  1. **System Repair**
  2. **System Restore**
  3. **Boot Repair**
  4. **Update Recovery**
  5. **Utilities**
  6. **Terminals**
- Automatically processes staged `.ganupd` packages when launched by GanOS Updater (`--update-<file>`), creating a rollback snapshot prior to installation.

### 3. GanOS Compatibility Center
- Evidence-based audit of the installed GanOS edition, CPU architecture, hardware capabilities, packages, and applications.
- Reports clear, honest compatibility statuses: **Compatible**, **Partially Compatible**, **Unsupported**, and **Unknown**, with actionable explanations and recommendations.

### 4. GanOS Migration Tool
- Read-only Linux-to-GanOS personal data migration assistant.
- Detects mounted Linux installations, previews selectable personal files/configs, preserves file permissions, reports progress and a final summary, and **never formats disks or deletes source files**.

### 5. GanOS System Inspector
- Collects GanOS version/edition, CPU/RAM/storage/PCI hardware details, package/dependency health, and recent system errors.
- Includes a built-in **Privacy Shield** that automatically redacts passwords, API/Bearer tokens, private keys, IP/MAC addresses, and usernames, allowing full review before exporting `.txt` or `.json` reports.

---

## Improvements

- **Unified GanOS Obsidian PyQt6 Design System (`usr/lib/ganos/theme.py`):** Consistent dark/light Obsidian surfaces, purple/cyan accents, Inter typography, custom SVG icons, and native KDE Plasma launcher entries across all Beta 2 apps.
- **Preserved Beta 1 Flagship Experience:** Full **GanOS CONTROLLLSSS** top-edge hover panel, KDE Plasma 6.7 desktop, official GanOS Application Launcher icon, `gterm` (with Pokémon UI and custom prompt), Calamares (`GanOS Local Installer`), and Agnes Tachyon animated desktop wallpaper remain intact.
- **Expanded Verification:** Automated test suite expanded to **13 suites** (`./scripts/test-suite.sh`), all passing.

---

## Bug Fixes

- Fixed an installed-path `IndexError` (`parents[4]`) discovered during QEMU live ISO testing across all four Beta 2 PyQt6 applications.
- Fixed a heredoc quoting issue in `etc/grub.d/09_ganos_menu` so GRUB Entry #6 expands `${REL_LINUX}` cleanly.
- Fixed `sys.path` resolution in `ganos-recovery` and `ganos-pack-update`.
- Fixed redaction rule ordering in `ganos-system-inspector` so `Bearer` tokens and `Authorization:` headers are fully redacted before generic patterns.

---

## Important Technical Changes

- Added `python3-rich`, `openssl`, and `pciutils` to core packages (`ganos-core.list.chroot`) and `python3-pyqt6` to desktop packages (`ganos-user-desktop.list.chroot`).
- Added Polkit action policy `org.ganos.updater.policy` and privileged helper `/usr/libexec/ganos-updater-helper` for safe recovery staging.
- Updated `09_ganos_menu` and `0500-ganos-live-grub.hook.binary` to read `/boot/grub/ganos-recovery-cmd.cfg` for automated recovery updates.

---

## Known Issues

- **QEMU TCG Software Rendering:** Under non-KVM QEMU TCG software emulation without GPU acceleration, `kwin_wayland` fails EGL DRI2 initialization and Calamares QML requires hardware GL or KVM. Real hardware and KVM-accelerated VMs are unaffected; software-rendered X11 (`QT_QUICK_BACKEND=software`) works cleanly.
- **Future-Dated VM Clocks:** Live GitHub API HTTPS requests fail TLS date validation if the system clock is misconfigured; GanOS Updater reports this cleanly without crashing.
- **Multi-Edition Beta 2 Testing:** Beta 2 QEMU verification covered the flagship `user-x64` desktop ISO. Server, Starter, Legacy, User ARM64, and Raspberry Pi editions are pending dedicated Beta 2 QEMU runs.

---

## Supported Architectures

| Architecture Identifier | Target Editions | Status in Beta 2 |
|---|---|---|
| `x86_64` | User x64, Server x64, Starter | **Built & QEMU-Tested (`user-x64`)** |
| `aarch64` | User ARM64, Server ARM64, Raspberry Pi | `.ganupd` schema supported; ISO build pending Beta 2 QEMU run |
| `i386` | Legacy (Debian 12) | `.ganupd` schema supported; ISO build pending Beta 2 QEMU run |

---

## Download, Extraction & Verification Instructions

Because GitHub Releases enforces a 2 GiB per-asset upload limit, the Zstandard-compressed `user-x64` ISO (`3.10 GiB`) is distributed as two verified parts alongside `SHA256SUMS-beta2.txt`:

- `ganos-27.0.0-beta2-user-x64.iso.zst.part00` (`1.8 GiB`) — SHA-256: `6c38664893b8ddbbdfe5c1e5a07839af916e97d3a5965d967d51ddfad5fbab27`
- `ganos-27.0.0-beta2-user-x64.iso.zst.part01` (`1.4 GiB`) — SHA-256: `4d5a1cb883fdf7ad837cccb67e9df6c2f6621f3b8af00e22b136afe381fa991b`
- Reassembled `ganos-27.0.0-beta2-user-x64.iso.zst` (`3.10 GiB`) — SHA-256: `91993707a1236ba21b7dcb3f96046c9799fa3d5563dcddeeaefe3a80c21dbe36`
- Extracted `ganos-27.0.0-beta2-user-x64.iso` (`3.15 GiB`) — SHA-256: `ecc868bc217db6efa96df82f0ea89c71efbe21712651a67371b6bf631d3487d0`

### Reassembling, Extracting & Verifying
```bash
# 1. Verify downloaded parts
sha256sum --ignore-missing -c SHA256SUMS-beta2.txt

# 2. Reassemble the Zstandard archive
cat ganos-27.0.0-beta2-user-x64.iso.zst.part00 ganos-27.0.0-beta2-user-x64.iso.zst.part01 > ganos-27.0.0-beta2-user-x64.iso.zst

# 3. Extract the ISO
zstd -d ganos-27.0.0-beta2-user-x64.iso.zst

# 4. Verify the final ISO checksum
sha256sum --ignore-missing -c SHA256SUMS-beta2.txt
```

### Installing or Upgrading
- **Fresh Installation:** Flash the verified ISO to a USB drive (e.g., `dd`, Ventoy, or BalenaEtcher), boot in UEFI or Legacy BIOS mode, select **Start GanOS**, and launch **Install GanOS** (Calamares).
- **Upgrading with `.ganupd`:** Open **GanOS Updater** (or run `ganos-updater --verify <file.ganupd>`), verify signature and checksum, and stage the update for **GanOS Recovery**.

---

## Testing & Visual Evidence

- Full QEMU Test Report: [`docs/beta-2/QEMU_TEST_REPORT.md`](QEMU_TEST_REPORT.md)
- Verified QEMU Screenshots (11 captures): [`docs/beta-2/SCREENSHOTS.md`](SCREENSHOTS.md)
- Full Changelog: [`CHANGELOG.md`](../../CHANGELOG.md)

Made with ♥️ by MCrganMan.
