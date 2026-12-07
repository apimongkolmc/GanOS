# GanOS 27.0.0 Obsidian (Alpha 3) — Known Technical Limitations & Honest Implementation Notes

In accordance with GanOS Implementation Rules (#8–#10), this document transparently reports every technical, packaging, or hardware verification limitation in **GanOS 27.0.0 Obsidian — Alpha 3** alongside the compatible implementation provided.

---

## 1. Raspberry Pi Edition (Physical Hardware Unverified)
- **Status:** Complete build pipeline (`editions/raspberry-pi/build-rpi-image.sh`), firmware boot files (`config.txt`, `cmdline.txt`), server-oriented Debian 14 Forky ARM64 base, and Raspberry Pi installer (`gan-pi-inst` supporting optional desktop & server components) are implemented and packaged as `ganos-27.0.0-alpha3-raspberry-pi-arm64.img.zst`.
- **Honest Limitation:** No physical Raspberry Pi 4B / Pi 5 board was available during Alpha 3 for bare-metal HDMI/KMS, onboard Wi-Fi/Bluetooth, or SD/NVMe boot verification. Treat the Alpha 3 Raspberry Pi image as an experimental pre-release until tested on real hardware.

## 2. GanOS NEXT (Arch Linux — Hyprland + Caelestia Shell)
- **Hardware Requirement:** Hyprland + Caelestia Shell requires a compatible hardware GPU (Intel, AMD, or NVIDIA with DRM/KMS and Vulkan/OpenGL acceleration). Virtualized or legacy GPUs without hardware acceleration may fail to launch Hyprland or exhibit degraded animation performance.
- **Caelestia Shell Build Step:** Upstream Caelestia Shell (`caelestia-shell` / `quickshell`) is distributed via AUR and upstream GitHub (`github.com/caelestia-dots/caelestia`), not Arch's official binary `[extra]` repository. The live GanOS NEXT ISO ships Arch Linux + Hyprland + GanOS Obsidian branding + `gan-next-inst`, and `gan-next-inst` pulls and installs Caelestia Shell during installation (requires an active internet connection unless `--skip-caelestia-online` is passed).

## 3. Neofetch on Debian 14 Forky vs Debian 12 Legacy
- **Technical Limitation:** Upstream `neofetch` was archived in April 2024 and removed from Debian repositories after Debian 12 Bookworm (it is not available in Debian 14 Forky APT).
- **Compatible Implementation:**
  - **Debian 12 Legacy** installs native `neofetch` from Debian Bookworm APT configured via `/etc/neofetch/config.conf` using GanOS's original circular orbital ASCII logo (`/usr/share/ganos/ascii/ganos-logo-neofetch.txt`).
  - **Debian 14 Forky editions (`User x64`, `User ARM64`, `Server`, `Starter`, `Raspberry Pi`) & Arch (`NEXT`)** ship native `fastfetch` configured with `/usr/share/ganos/ascii/ganos-logo.txt` PLUS `/usr/local/bin/neofetch` (`/usr/libexec/ganos-neofetch`) and `/etc/neofetch/config.conf` so both `fastfetch` and `neofetch` render the exact original GanOS ASCII logo and Alpha 3 system fields cleanly.

## 4. User ARM64 Web Browser & Proprietary App Availability
- **Firefox:** Mozilla's upstream APT repository (`packages.mozilla.org`) currently publishes `amd64`/`i386` packages only (HTTP 404 on `binary-arm64`). Therefore **User x64** installs mainline Mozilla `firefox` while **User ARM64** installs Debian 14 Forky's native `firefox-esr`.
- **Discord & Spotify on ARM64:** Official Discord and Spotify do not publish native Linux ARM64 packages. Per GanOS Alpha 3 specifications, **User ARM64** provides **Vesktop** in place of Discord and omits Spotify cleanly inside the Plasma 6.7 OOBE App Catalogue.

## 5. GRUB 2 (`2.14`) Controls & Mouse Input
- **Technical Limitation:** Upstream GNU GRUB 2 (`grub-common 2.14`) does not ship a `gfxmenu` mouse cursor driver and binds `ENTER`, arrow keys, `E`, and `C`. Forking GRUB breaks UEFI Secure Boot (`shim-signed`).
- **Compatible Implementation:** Stock signed GRUB 2 (`shim-signed`) is preserved across UEFI and Legacy BIOS with the custom GanOS Obsidian split theme (GanOS logo left, exact 6 entries right) and instant numeric hotkeys (`1`–`6`).

## 6. FileZilla Server Optional Component (`gan-cinst`)
- **Technical Limitation:** `filezilla-server` is not packaged in Debian 14 Forky APT (only the desktop client `filezilla` is packaged).
- **Compatible Implementation:** `gan-cinst` preserves FileZilla Server as an explicit optional component via `--filezilla-deb /path/to/FileZilla_Server.deb` without silently replacing it with another FTP daemon.

## 7. Agnes Tachyon Dance Desktop Wallpaper Assets
- **Asset & Sound Policy:** Ships an original pixel-art chibi scientist-racer dance desktop wallpaper (`1280×720` animated GIF + `1920×1080` static fallback) paired with an original synthesized looping upbeat synth track (`dance-loop.wav`). **Sound is strictly disabled by default (`sound=false`)** and can be toggled via `ganos-wallpaper sound on|off`. Users can drop in custom files at any time via `ganos-wallpaper set-agnes <file.gif>` and `ganos-wallpaper set-agnes-audio <file>`.

## 8. ISO Distribution (> 2 GiB GitHub Releases Cap)
- GitHub Releases enforces a strict `2.0 GiB` per-asset cap. All editions are compressed with Zstandard (`.zst`) and verified with `zstd -t` + `sha256sum`. Any `.iso.zst` exceeding `1.9 GiB` (such as full KDE Plasma `User x64` / `User ARM64`) is packaged into lossless store-mode (`-mx=0`) multi-volume `.7z.001`/`.7z.002` parts alongside `.sha256` verification files.
