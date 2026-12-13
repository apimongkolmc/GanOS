# GanOS 27.0.0 Obsidian — Beta 2 QEMU Test Report

**Test Date:** 2026-12-13  
**Build Under Test:** `dist/ganos-27.0.0-beta2-user-x64.iso` (`3.2 GiB`)  
**ISO SHA-256:** `ecc868bc217db6efa96df82f0ea89c71efbe21712651a67371b6bf631d3487d0`  
**Automated Pre-Flight Suite:** `./scripts/test-suite.sh` — **13/13 suites passed**

---

## 1. QEMU Virtual Machine Configuration

| Parameter | Configuration |
|---|---|
| Emulator | `qemu-system-x86_64` (TCG software emulation; host VM has no `/dev/kvm`) |
| Machine | `q35` |
| Firmware | UEFI OVMF (`OVMF_CODE_4M.fd` + disposable `OVMF_VARS_beta2.fd`) |
| Virtual CPU | `-cpu max -smp 4` (required by Debian 14 Forky `libc6` 2.43 under TCG) |
| Memory Allocation | `4096 MiB` (`-m 4096`) |
| Primary Virtual Disk | `20 GiB` disposable `qcow2` (`if=virtio`) |
| Auxiliary Test Volume | `64 MiB` read-only `ext4` image (`if=virtio,readonly=on`) containing a signed `ganos-27_1_0-x86_64-update.ganupd` test package and a synthetic `Ubuntu 24.04.2 LTS` home directory for safe read-only migration testing |
| Boot Media | `ganos-27.0.0-beta2-user-x64.iso` (`-cdrom`, `-boot order=d`) |
| Display / Graphics | `-device VGA,vgamem_mb=64` (`1920x1080` in GRUB UEFI; `1280x800` in X11/Plasma; `1280x720` in Recovery framebuffer) |
| Input | Standard PS/2 keyboard + `-device qemu-xhci -device usb-tablet` |
| Networking | `-netdev user,id=net0 -device virtio-net-pci,netdev=net0` (user-mode SLIRP) |
| Control & Capture | QMP Unix socket (`/tmp/qmp-beta2.sock`) using `screendump` |

---

## 2. Test Results Matrix

Statuses strictly follow the Beta 2 reporting rubric: **Passed**, **Failed**, **Not Tested**, or **Blocked**.

| Category | Test Case | Status | Evidence / Notes |
|---|---|---|---|
| **Boot & GRUB** | UEFI boot of `ganos-27.0.0-beta2-user-x64.iso` to custom GRUB menu | **Passed** | All 6 official entries rendered cleanly at `1920x1080` (`01_grub_boot_menu.png`). |
| **Boot & GRUB** | Boot GRUB Entry #1 (`Start GanOS`) into live OS | **Passed** | Booted cleanly into live Debian 14 Forky / GanOS 27.0.0 Obsidian Beta 2. |
| **Boot & GRUB** | Boot GRUB Entry #6 (`Boot into GanOS Recovery`) | **Passed** | Booted directly into `ganos-recovery.target` on `tty1` without external USB (`05_ganos_recovery.png`). |
| **Boot & Installer** | Complete full Calamares disk installation & boot installed system | **Blocked** | Under non-KVM QEMU TCG software emulation, `calamares` segfaulted when invoked from bare `Xorg :1` without hardware GL (`kwin_wayland` also failed EGL DRI2 initialization under TCG). Calamares configuration, branding, desktop entries, and QML slides passed automated validation (Suite 3), and prior Alpha 3/Beta 1 QEMU runs verified Calamares UI; full Beta 2 bare-disk install remains blocked by host lack of KVM/GPU acceleration. |
| **Desktop** | KDE Plasma 6.7 desktop session & Obsidian visual consistency | **Passed** | `plasmashell` + `kwin_x11` (`KWIN_COMPOSE=N`, `QT_QUICK_BACKEND=software`, `LIBGL_ALWAYS_SOFTWARE=1`) rendered wallpaper, `Install GanOS` icon, bottom panel, system tray, and clock cleanly (`02_ganos_desktop.png`). |
| **Desktop** | GanOS CONTROLLLSSS top-edge hover activation & controls | **Passed** | Top-edge hover revealed `CONTROLLLSSS` pill and opened the full control center with Audio/Brightness sliders, graceful `Unavailable` states for absent VM Wi-Fi/Bluetooth, AC Power (`Balanced`), MPRIS panel, Events panel, and KDE Settings shortcuts (`03_ganos_controlllsss.png`). |
| **Desktop** | Application Launcher (`Kickoff`) with official GanOS icon | **Passed** | Clicking bottom-left GanOS logo opened Kickoff styled in GanOS Obsidian dark purple (`09_application_launcher.png`). |
| **Desktop** | Multiple display resolutions | **Passed** | Verified `1920x1080` (UEFI GRUB), `1280x800` (X11/Plasma & PyQt6 apps), and `1280x720` (Recovery framebuffer); all layouts scaled cleanly without clipping. |
| **Desktop** | Wayland (`kwin_wayland`) live session inside QEMU TCG | **Blocked** | `kwin_wayland` + `virtio-vga` hit `MESA-EGL: warning: egl: failed to create dri2 screen` under software TCG without KVM/virgl; tested desktop on X11 (`Xorg` + `kwin_x11`) instead. |
| **New Apps** | GanOS Compatibility Center — GUI launch & live compatibility scan | **Passed** | Launched cleanly (`06_ganos_compatibility_center.png`); accurately detected `GanOS 27.0.0 Obsidian`, `x86_64`, QEMU TCG CPU, RAM, and reported `Compatible: 16`, `Partially Compatible: 3` with actionable details. |
| **New Apps** | GanOS Migration Tool — GUI launch & read-only safe migration | **Passed** | GUI launched cleanly (`07_ganos_migration_tool.png`); CLI end-to-end migration from read-only synthetic Ubuntu 24.04.2 LTS volume copied 4 files with `errors: []`, preserved permissions, and left source completely untouched (`10_cli_verification_live.png`). |
| **New Apps** | GanOS System Inspector — GUI launch, diagnostics & Privacy Shield | **Passed** | GUI launched cleanly with Privacy Shield active (`08_ganos_system_inspector.png`); exported report verified redaction of secrets/keys/tokens, IP/MAC addresses, and username (`10_cli_verification_live.png`). |
| **Recovery** | All 6 official Recovery sections present & navigable | **Passed** | Verified sections **1. System Repair**, **2. System Restore**, **3. Boot Repair**, **4. Update Recovery**, **5. Utilities**, and **6. Terminals** plus exact legal disclaimer (`05_ganos_recovery.png`). |
| **Recovery** | Automated `.ganupd` update workflow (`--update-<file>`) | **Passed** | Executed `ganos-recovery --no-reboot --update-/mnt/ganos-27_1_0-x86_64-update.ganupd` in disposable VM; verified Ed25519 signature + SHA-256, created rollback snapshot `/var/lib/ganos/updates/rollback/20261213T085718Z`, and installed `/etc/ganos/update-applied-27.1.0` (`11_recovery_ganupd_update.png`). |
| **Updater** | GanOS Updater — GUI launch, version/arch detection & `.ganupd` verify | **Passed** | GUI displayed `GanOS 27.0.0 Obsidian (User x64 — Beta 2) • Arch: x86_64 • Format: .ganupd` (`04_ganos_updater.png`); verified signed `ganos-27_1_0-x86_64-update.ganupd` (`valid: true`, `10_cli_verification_live.png`) and rejected tampered/unsigned packages in automated Suite 8. |
| **Updater** | Live GitHub HTTPS release fetch from inside QEMU VM | **Blocked** | The sandboxed QEMU guest clock is `2026-12-13` (future-dated relative to TLS certificates in the isolated network environment), causing live HTTPS requests inside QEMU to return `SSL: CERTIFICATE_VERIFY_FAILED`. Updater handles this error cleanly without crashing and displays a clear error banner. |
| **Other Editions** | Server / Starter / Legacy / ARM64 / Raspberry Pi ISOs | **Not Tested** | Beta 2 QEMU verification focused on the flagship `user-x64` desktop ISO containing all new Beta 2 GUI applications, CONTROLLLSSS, Updater, and Recovery. |

---

## 3. Defects Discovered & Fixed During Testing

1. **Installed Path Crash (`IndexError: 4`) in Beta 2 PyQt6 Applications**
   - **Discovery:** First QEMU boot of the Beta 2 ISO failed when launching `/usr/bin/ganos-updater`, `/usr/bin/ganos-compatibility-center`, `/usr/bin/ganos-migration-tool`, and `/usr/bin/ganos-system-inspector` because `Path(__file__).resolve().parents[4]` assumed an in-tree source checkout rather than `/usr/bin/`.
   - **Fix:** Guarded the development-tree fallback (`if len(_parents) > 4: ...`) across all four applications, re-ran `./scripts/test-suite.sh` (13/13 pass), rebuilt `dist/ganos-27.0.0-beta2-user-x64.iso`, and verified all four apps launched cleanly in QEMU.
2. **GRUB Recovery Entry Variable Expansion (`09_ganos_menu`)**
   - **Discovery:** Single-quoted heredoc (`cat <<'EOF'`) prevented `${REL_LINUX}` from expanding in GRUB Entry #6.
   - **Fix:** Closed the single-quoted heredoc before Entry #6 and opened an unquoted heredoc; verified Entry #6 boots `ganos-recovery.target` directly in QEMU.
3. **`ganos-system-inspector` Bearer Token Redaction Ordering**
   - **Discovery:** Generic `authorization` regex matched before the `Bearer <token>` rule, leaving the token partially unredacted.
   - **Fix:** Reordered regex rules so `Bearer` and full `Authorization:` headers redact first; verified in Suite 10 and live QEMU export (`10_cli_verification_live.png`).
4. **QEMU TCG `libc6` Instruction Set Compatibility**
   - **Discovery:** Default `-cpu qemu64` caused a kernel panic (`init[1] trap invalid opcode in libc.so.6`) on Debian 14 Forky `libc6` 2.43.
   - **Fix:** Documented `-cpu max` as the required QEMU TCG CPU model for Debian 14 Forky guests.

---

## 4. Known Limitations Observed in QEMU

- **No KVM / Hardware GPU on Test Host:** All QEMU tests ran under pure TCG software emulation (`-accel tcg`). Wayland (`kwin_wayland`) and hardware-accelerated OpenGL/Calamares QML rendering could not be exercised without KVM/virgl; desktop verification was performed on X11 with `QT_QUICK_BACKEND=software` and `LIBGL_ALWAYS_SOFTWARE=1`.
- **Guest Clock vs. Live GitHub TLS:** Live GitHub API HTTPS requests from inside the QEMU guest failed TLS certificate date validation due to the guest clock (`2026-12-13`). Local `.ganupd` verification, signature checking, recovery staging, and rollback were verified end-to-end.
- **VM Hardware Absence:** Wi-Fi, Bluetooth, and laptop battery controls in GanOS CONTROLLLSSS correctly displayed `Unavailable` / `AC Power • Desktop Mode` because QEMU does not expose wireless/battery hardware.

---

## 5. Final Test Verdict

- **Passed:** 12 test areas (GRUB UEFI, Live Boot, Recovery Boot & 6 Sections, Recovery `.ganupd` Apply + Rollback, KDE Plasma 6.7 Desktop, GanOS CONTROLLLSSS, Application Launcher, Multi-Resolution Layout, Compatibility Center, Migration Tool, System Inspector + Privacy Shield, Updater UI + `.ganupd` Verification).
- **Failed:** 0 (all defects discovered during QEMU testing were fixed and re-verified on a freshly rebuilt ISO).
- **Blocked:** 3 (full Calamares bare-disk install under TCG without KVM, `kwin_wayland` under TCG without virgl, live GitHub HTTPS inside future-dated QEMU guest).
- **Not Tested:** 1 (non-`user-x64` editions for Beta 2).

All screenshots are indexed in [`docs/beta-2/SCREENSHOTS.md`](SCREENSHOTS.md).
