# GanOS 27.0.0 Obsidian (Beta) — Known Technical Limitations & Honest Implementation Notes

In accordance with GanOS Implementation Rules (#8–#10), this document transparently reports every technical, packaging, or hardware verification limitation in **GanOS 27.0.0 Obsidian — Beta** alongside the compatible implementation provided.

---

## 1. GanOS NEXT (Discontinued)
- **Status:** **GanOS NEXT** (Arch Linux + Hyprland + Caelestia Shell) was officially **discontinued** prior to GanOS 27.0.0 Beta.
- **Impact:** `editions/next/` has been removed from the repository and CI build matrix. The top-edge hover control center concept inspired by Caelestia is now delivered natively on KDE Plasma 6.7 via **GanOS CONTROLLLSSS** (`org.ganos.controlllsss`) in **User x64** and **User ARM64**.

## 2. GanOS CONTROLLLSSS Hardware & Environment Fallbacks
- **Zero Fake Controls:** `ganos-control-helper` queries real system interfaces (`nmcli`, `bluetoothctl`, `wpctl`/`pactl`, PowerDevil / `/sys/class/backlight`, KWin NightLight, `/sys/class/power_supply`, `powerprofilesctl`, `kscreen-doctor`).
- **Expected Fallbacks on Desktops & VMs:**
  - **Screen Brightness:** External desktop monitors and virtual machines without a kernel backlight interface (`/sys/class/backlight/*`) or DDC/CI PowerDevil support report `available: false`; the brightness slider is cleanly hidden rather than faked.
  - **Battery & Power:** Desktops and VMs without a battery report AC-only status gracefully.
  - **Wi-Fi / Bluetooth:** Systems without wireless radios or Bluetooth adapters report unavailable state cleanly without crashing or faking toggles.

## 3. Raspberry Pi Edition (Physical Hardware Unverified)
- **Status:** Complete build pipeline (`editions/raspberry-pi/build-rpi-image.sh`), firmware boot files (`config.txt`, `cmdline.txt`), server-oriented Debian 14 Forky ARM64 base, and Raspberry Pi installer (`gan-pi-inst` supporting optional desktop & server components) are implemented and packaged as `ganos-27.0.0-beta1-raspberry-pi-arm64.img.zst`.
- **Honest Limitation:** No physical Raspberry Pi 4B / Pi 5 board was available during Beta for bare-metal HDMI/KMS, onboard Wi-Fi/Bluetooth, or SD/NVMe boot verification. Treat the Beta Raspberry Pi image as experimental until tested on real hardware.

## 4. Neofetch on Debian 14 Forky vs Debian 12 Legacy
- **Technical Limitation:** Upstream `neofetch` was archived in April 2024 and removed from Debian repositories after Debian 12 Bookworm (it is not available in Debian 14 Forky APT).
- **Compatible Implementation:**
  - **Debian 12 Legacy** installs native `neofetch` from Debian Bookworm APT configured via `/etc/neofetch/config.conf` using GanOS's original circular orbital ASCII logo (`/usr/share/ganos/ascii/ganos-logo-neofetch.txt`).
  - **Debian 14 Forky editions (`User x64`, `User ARM64`, `Server`, `Starter`, `Raspberry Pi`)** ship native `fastfetch` configured with `/usr/share/ganos/ascii/ganos-logo.txt` PLUS `/usr/local/bin/neofetch` (`/usr/libexec/ganos-neofetch`) and `/etc/neofetch/config.conf` so both `fastfetch` and `neofetch` render the exact original GanOS ASCII logo and system fields cleanly.

## 5. User ARM64 Web Browser & Proprietary App Availability
- **Firefox:** Mozilla's upstream APT repository (`packages.mozilla.org`) currently publishes `amd64`/`i386` packages only (HTTP 404 on `binary-arm64`). Therefore **User x64** installs mainline Mozilla `firefox` while **User ARM64** installs Debian 14 Forky's native `firefox-esr`.
- **Discord & Spotify on ARM64:** Official Discord and Spotify do not publish native Linux ARM64 packages. Per GanOS specifications, **User ARM64** provides **Vesktop** in place of Discord and omits Spotify cleanly inside the Plasma 6.7 OOBE App Catalogue.

## 6. GRUB 2 (`2.14`) Controls & Mouse Input
- **Technical Limitation:** Upstream GNU GRUB 2 (`grub-common 2.14`) does not ship a `gfxmenu` mouse cursor driver and binds `ENTER`, arrow keys, `E`, and `C`. Forking GRUB breaks UEFI Secure Boot (`shim-signed`).
- **Compatible Implementation:** Stock signed GRUB 2 (`shim-signed`) is preserved across UEFI and Legacy BIOS with the custom GanOS Obsidian split theme (GanOS logo left, exact 6 entries right) and instant numeric hotkeys (`1`–`6`).

## 7. FileZilla Server Optional Component (`gan-cinst`)
- **Technical Limitation:** `filezilla-server` is not packaged in Debian 14 Forky APT (only the desktop client `filezilla` is packaged).
- **Compatible Implementation:** `gan-cinst` preserves FileZilla Server as an explicit optional component via `--filezilla-deb /path/to/FileZilla_Server.deb` without silently replacing it with another FTP daemon.

## 8. Agnes Tachyon Dance Desktop Wallpaper Assets
- **Asset & Sound Policy:** Ships an original pixel-art chibi scientist-racer dance desktop wallpaper (`1280×720` animated GIF + `1920×1080` static fallback) paired with an original synthesized looping upbeat synth track (`dance-loop.wav`). **Sound is strictly disabled by default (`sound=false`)** and can be toggled via `ganos-wallpaper sound on|off`. Users can drop in custom files at any time via `ganos-wallpaper set-agnes <file.gif>` and `ganos-wallpaper set-agnes-audio <file>`.

## 9. ISO Distribution (> 2 GiB GitHub Releases Cap)
- GitHub Releases enforces a strict `2.0 GiB` per-asset cap. All editions are compressed with Zstandard (`.zst`) and verified with `zstd -t` + `sha256sum`. Any `.iso.zst` exceeding `1.9 GiB` (such as full KDE Plasma `User x64` / `User ARM64`) is packaged into lossless store-mode (`-mx=0`) multi-volume `.7z.001`/`.7z.002` parts alongside `.sha256` verification files.
