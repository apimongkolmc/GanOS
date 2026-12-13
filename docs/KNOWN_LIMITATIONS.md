# GanOS 27.0.0 Obsidian (Beta 2) — Known Technical Limitations & Honest Implementation Notes

In accordance with GanOS Implementation Rules, this document transparently reports every technical, packaging, or hardware verification limitation in **GanOS 27.0.0 Obsidian — Beta 2** alongside the compatible implementation provided.

---

## 1. GanOS Updater & `.ganupd` Packages on GitHub Releases
- **Current Availability:** Prior Alpha/Beta 1 GitHub releases contain full ISO images only and do not attach `.ganupd` delta packages. **GanOS Updater** transparently reports when a GitHub release is an ISO-only release and provides a local `.ganupd` package selector for offline/airgapped testing and verification.
- **Scope of `.ganupd` v1:** `.ganupd` v1 applies cryptographically verified (Ed25519 + SHA-256) rootfs overlay updates inside **GanOS Recovery** with automatic pre-update rollback snapshots. Major Debian distribution upgrades (e.g. Debian 14 → Debian 15) should still use full APT/ISO workflows.

## 2. GanOS Migration Tool Scope
- **Supported Sources:** Automatically detects mounted Linux root filesystems under `/mnt`, `/media`, and `/run/media`, and allows browsing any mounted home directory or backup folder. Unmounted encrypted (LUKS) partitions must be unlocked/mounted first (e.g. via Dolphin or `cryptsetup`) before migrating.
- **Unsupported Settings:** System package databases (APT/DNF/Pacman), `/etc` system configs, and non-Plasma desktop shell layouts (GNOME/Cinnamon/Hyprland) are intentionally not migrated to avoid breaking KDE Plasma 6.7.

## 3. GanOS CONTROLLLSSS Hardware & Environment Fallbacks
- **Zero Fake Controls:** `ganos-control-helper` queries real system interfaces (`nmcli`, `bluetoothctl`, `wpctl`/`pactl`, PowerDevil / `/sys/class/backlight`, KWin NightLight, `/sys/class/power_supply`, `powerprofilesctl`, `kscreen-doctor`).
- **Expected Fallbacks on Desktops & VMs:** External desktop monitors and VMs without `/sys/class/backlight/*` or batteries hide the brightness slider and display AC-only status gracefully.

## 4. GanOS NEXT (Discontinued)
- **Status:** **GanOS NEXT** (Arch Linux + Hyprland + Caelestia Shell) was officially **discontinued** prior to GanOS 27.0.0 Beta 1 and removed from the repository.

## 5. Raspberry Pi Edition (Physical Hardware Unverified)
- **Status:** Build pipeline (`editions/raspberry-pi/build-rpi-image.sh`) and `gan-pi-inst` are implemented, but no physical Raspberry Pi 4B / Pi 5 board was available for bare-metal verification. Treat as experimental until hardware-tested.

## 6. Neofetch on Debian 14 Forky vs Debian 12 Legacy
- Upstream `neofetch` was removed after Debian 12 Bookworm. Legacy uses native `neofetch`, while Forky editions ship native `fastfetch` plus `/usr/local/bin/neofetch` (`/usr/libexec/ganos-neofetch`).

## 7. User ARM64 Web Browser & Proprietary App Availability
- Mozilla's APT repo publishes `amd64`/`i386` only, so **User ARM64** ships Debian `firefox-esr`. Official Discord and Spotify lack native Linux ARM64 packages; **User ARM64** provides **Vesktop** in place of Discord and omits Spotify.

## 8. GRUB 2 (`2.14`) Controls & Mouse Input
- Upstream signed GRUB 2 (`shim-signed`) does not ship a `gfxmenu` mouse cursor driver. Stock signed GRUB 2 is preserved across UEFI and Legacy BIOS with instant numeric hotkeys (`1`–`6`) so UEFI Secure Boot remains intact.

## 9. FileZilla Server Optional Component (`gan-cinst`)
- `filezilla-server` is not packaged in Debian 14 Forky APT; `gan-cinst` supports explicit installation via `--filezilla-deb /path/to/FileZilla_Server.deb`.

## 10. ISO Distribution (> 2 GiB GitHub Releases Cap)
- Any `.iso.zst` exceeding GitHub's `2.0 GiB` asset limit is packaged into lossless store-mode (`-mx=0`) multi-volume `.7z.001`/`.7z.002` parts alongside `.sha256` verification files.
