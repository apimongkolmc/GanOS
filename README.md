# GanOS 27.0.0 — Obsidian (`MCrganManOS`)

**Version:** `27.0.0` (Alpha 3 — Pre-Release)  
**Codename:** Obsidian  
**Main Base:** Debian 14 (`forky`) | **Legacy:** Debian 12 (`bookworm`) | **NEXT:** Arch Linux  
**License:** GNU GPL v3.0  

> GanOS and Debian GNU/Linux comes with ABSOLUTELY NO WARRANTY, to the extent permitted by applicable law

---

## Seven Editions, One Cohesive GanOS Identity

| Edition | Base Distribution | Architecture | Desktop / Mode | Installer | Notes |
|---|---|---|---|---|---|
| **User x64** | Debian 14 Forky | `x86_64` (`amd64`) | KDE Plasma 6.7 | Calamares (`2.0_gos27-00`) + Plasma OOBE | Full desktop, GanOS Application Launcher logo, Firefox, LibreOffice, VLC, Flatpak, Timeshift, KDE Connect, SSE4.1 Discord/Vesktop & Spotify OOBE |
| **User ARM64** | Debian 14 Forky | `AArch64` (`arm64`) | KDE Plasma 6.7 | Calamares (`2.0_gos27-00`) + Plasma OOBE | Same GanOS Plasma 6.7 identity; **Vesktop** provided instead of Discord; **Spotify not provided** |
| **Server** | Debian 14 Forky | `x86_64` & `ARM64` | Headless (`multi-user.target`) | **Gan-Cinst** (`/usr/sbin/gan-cinst`) | Lightweight headless default with SSH, Nano, Vim, Docker, GanOS Terminal + 9 strictly opt-in components |
| **Starter** | Debian 14 Forky | `x86_64` (`amd64`) | Lightweight Xfce 4.20 | Calamares (GanOS branded) | Lean, bloat-free Xfce desktop with GanOS Obsidian wallpaper & GanOS Whisker Menu logo |
| **Legacy** | Debian 12 Bookworm | Older x86 (`i386` / `amd64`) | Lightweight Xfce 4.18 | Calamares (direct user setup) | Older x86 devices, GanOS wallpaper, native `neofetch`, **no OOBE** — username configured in installer |
| **Raspberry Pi** | Debian 14 Forky | `ARM64` (`aarch64`) | Server-oriented base + optional GUI | **Gan-Pi-Inst** (`/usr/sbin/gan-pi-inst`) | `raspi-firmware`, optional Xfce/KDE & server roles *(unverified on physical RPi hardware in Alpha 3)* |
| **NEXT** | Arch Linux | `x86_64` only | Hyprland + Caelestia Shell | **Gan-NEXT-Inst** (`/usr/sbin/gan-next-inst`) | Arch Linux rolling base, CLI installer with GPU/DRM validation *(compatible GPU drivers required)* |

*(Unprivileged **PRoot Userspace** tarballs are also built separately under [`proot/`](proot/README.md) — strictly userspace, not bare-metal boot.)*

---

## Key Alpha 3 Features

- **Official GanOS Branding & Launcher Icon:** Multi-resolution `GanOS-Obsidian` icon theme (`16px`–`512px`, inheriting `breeze-dark,breeze,hicolor`) + KDE Plasma 6.7 launcher script replaces default KDE Kickoff & Xfce Whisker Menu icons with the official GanOS circular emblem while preserving 100% of upstream launcher functionality.
- **Fastfetch & Neofetch:** Original circular orbital GanOS ASCII artwork (`/usr/share/ganos/ascii/ganos-logo.txt`) displaying `GanOS 27.0.0 — Obsidian`, Edition, Codename, accurate Base distribution, Desktop, Kernel, CPU, Memory, and Uptime.
- **Alpha 3 Boot Screens (Plymouth):**
  - **UEFI with manufacturer logo:** Preserves the firmware ACPI BGRT OEM logo at its exact firmware-defined coordinates with a **Material 3 Expressive** wavy Obsidian purple→cyan loading bar and GanOS logo + name at the bottom (`ganos-uefi`).
  - **UEFI without manufacturer logo:** Leaves the OEM area blank with the Material 3 Expressive loading bar and GanOS logo + name at the bottom.
  - **Legacy BIOS:** Centered GanOS logo + `GanOS` wordmark, Material 3 Expressive loading bar underneath, and `Alpha 3 | <Edition>` at the bottom (`ganos-bios`).
- **Desktop Customization & Agnes Tachyon Animated Wallpaper:**
  - `GanOSObsidian` KDE color scheme, `org.kde.ganos.obsidian` Global Theme, branded SDDM & LightDM login screens, Obsidian Branded & No-Branding static/animated wallpapers, KDE wallpapers, and the **Agnes Tachyon Dance** desktop wallpaper option (never a screensaver):
    - `ganos-wallpaper set GanOS-AgnesTachyon-Dance`
    - `ganos-wallpaper sound off|on` (**no-sound mode is strictly default**)
    - `ganos-wallpaper animations on|off` (instant static fallback)
- **GanOS Terminal (`gterm`):** Works identically across Desktop, Server TTY, and headless SSH with Obsidian purple/cyan styling, Zsh syntax highlighting & autosuggestions, `tmux` tabs/splits, independently configurable **Pokémon UI** (`gterm config pokemonui true|false`) and **GanOS Prompt** (`gterm config bettertmnal true|false`), with per-user overrides over `sudo` system defaults.
- **Custom Obsidian GRUB 2 Experience:** Split layout (GanOS emblem left, exact 6 menu entries right) across Modern UEFI and Legacy BIOS.

---

## Building Locally

```bash
# Run full automated verification suite across all 7 editions
./scripts/test-suite.sh

# Build individual editions (outputs Zstandard .zst + .sha256 in dist/)
./build.sh --docker --edition user-x64
./build.sh --docker --edition server-x64
./build.sh --docker --edition starter
./build.sh --docker --edition legacy
./build.sh --edition next
./build.sh --docker --edition raspberry-pi
```

## Verification & Extraction of Release Downloads

```bash
# Single-file .zst releases (Server, Starter, Legacy, NEXT, Raspberry Pi, PRoot)
sha256sum -c ganos-27.0.0-alpha3-<edition>.iso.zst.sha256
zstd -d ganos-27.0.0-alpha3-<edition>.iso.zst
sha256sum -c ganos-27.0.0-alpha3-<edition>.iso.sha256

# Multi-part lossless .7z releases (> 2 GiB GitHub cap, e.g. User x64 / User ARM64)
sha256sum -c ganos-27.0.0-alpha3-<edition>.iso.zst.7z.sha256
7z x ganos-27.0.0-alpha3-<edition>.iso.zst.7z.001
sha256sum -c ganos-27.0.0-alpha3-<edition>.iso.zst.sha256
zstd -d ganos-27.0.0-alpha3-<edition>.iso.zst
sha256sum -c ganos-27.0.0-alpha3-<edition>.iso.sha256
```

See [`docs/KNOWN_LIMITATIONS.md`](docs/KNOWN_LIMITATIONS.md) for transparent notes on platform requirements and honest limitations.

---

Made with ♥️ by MCrganMan.
