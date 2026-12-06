# GanOS 27.0.0 — Obsidian (`MCrganManOS`)

**Pre-Release (Alpha 2)** • Built on **Debian 14 ("Forky")** • **GNU GPL v3.0 (`GPL-3.0-or-later`)**

GanOS (`MCrganManOS`) is a branded, maintainable Linux distribution available in **two distinct editions** sharing one cohesive **Obsidian** identity:

| Edition | Target | Default Environment | Installer | Bootloader |
| :--- | :--- | :--- | :--- | :--- |
| **GanOS User Edition** | Desktops & Laptops (`x86_64`) | **KDE Plasma 6.7** + Plasma Welcome + Plasma Setup OOBE | **Calamares** (`2.0_gos27-00`, Obsidian Purple theme + Konqi welcome) | Custom **GRUB 2** (UEFI + Legacy BIOS) |
| **GanOS Server Edition** | Servers, Homelabs & IoT (`x86_64`) | **Strictly Headless** (`SSH`, `Nano`, `Vim`, `Docker`, `GanOS Terminal`) | **Gan-Cinst** (Dedicated Server TUI/CLI Installer) | Custom **GRUB 2** (UEFI + Legacy BIOS) |
| **PRoot Userspace** | Termux / Unprivileged Linux | Userspace Rootfs + **GanOS Terminal (`gterm`)** | Extract & run `proot/start-ganos-proot.sh` | Userspace only (not bare-metal boot) |

---

## Highlights Introduced in 27.0.0 Alpha 2

### 1. Custom GRUB 2 Obsidian Experience (UEFI & Legacy BIOS)
- Bespoke split layout: **Official GanOS emblem on the left**, **Boot Menu on the right**.
- Exact 6 boot menu entries on both Live ISO and installed systems:
  1. `Start GanOS`
  2. `Start GanOS - SAFE MODE (No external apps)` — runtime `ganos-safemode.service` suspends external apps & third-party services
  3. `Device Firmware Settings`
  4. `Reboot your Device`
  5. `Power off your Device`
  6. `Boot into GanOS Recovery (Needs USB recovery drive)` — detects `GANOS_RECOVERY` USB drives

### 2. GanOS User Edition — KDE Plasma 6.7 & Custom Calamares
- **Desktop Installer (`Calamares 2.0_gos27-00`)**:
  - Desktop shortcut: **`Install GanOS`** • Application Launcher: **`GanOS Local Installer`**
  - Purple sidebar (`#2D1B4E`), light purple content area (`#F3EEFF`), **Inter** typography, custom SVG icons, polished rounded buttons, high-contrast window controls, and **GanOS Logo (left) + KDE Konqi (right)** Welcome banner.
  - Preserves **all default Calamares installation steps** (`welcome`, `locale`, `keyboard`, `partition`, `users`, `summary`, `finished`).
  - Credits: *Made with ♥️ by MCrganMan, Installer from KDE*.
- **KDE Plasma Welcome (`plasma-welcome`)** + **Plasma 6.7 OOBE App Catalogue (`org.kde.plasmasetup.ganosapps`)** for optional apps (GIMP, Audacity, Kdenlive, Thunderbird, Antigravity GUI/CLI, GitHub Copilot, VS Code, Discord/Vesktop with SSE4.1 check, Spotify with SSE4.1 check).
- **Preinstalled Apps**: Mozilla Firefox (official Mozilla APT repo), LibreOffice (`kf6`), VLC Media Player, Flatpak (Flathub), Timeshift, `fastfetch`, KDE Connect, and Essential KDE Apps.
- **Obsidian Wallpapers**: Static & animated branded/no-branding wallpapers, **Agnes Tachyon Dance** (desktop wallpaper option only), KDE wallpapers, plus `ganos-wallpaper animations off` for instant static fallbacks.

### 3. GanOS Server Edition & Gan-Cinst
- Lightweight, strictly headless by default (`multi-user.target`): **OpenSSH Server**, **Nano**, **Vim**, **Docker**, **GanOS Terminal**, and **Gan-Cinst** (`/usr/sbin/gan-cinst`).
- **Optional Server Components** inside `gan-cinst` (all OFF by default, installed only when selected):
  - `Samba`, `FileZilla Server`, `Xfce Desktop`, `FreeRADIUS`, `Ollama`, `Node.js`, `Vite`, `React`, `AdGuard Home`.

### 4. GanOS Terminal (`gterm`) — Desktop, Server & SSH
- FluxLinux-inspired Obsidian terminal (purple `#A855F7` & cyan `#22D3EE`) with **Zsh syntax highlighting**, **inline autosuggestions**, **FZF autocomplete**, **tmux tabs & split panes**, and Konsole Obsidian profile.
- **Pokémon UI** (10 original colorful ANSI Pokémon sprites + random welcome messages):
  ```bash
  gterm config pokemonui true        # Current user
  gterm config pokemonui false
  sudo gterm config pokemonui true   # System-wide default
  sudo gterm config pokemonui false
  ```
- **GanOS Prompt** (`[GanOS] user@hostname` / `$ ` or `# ` for root):
  ```bash
  gterm config bettertmnal true      # Current user
  gterm config bettertmnal false
  sudo gterm config bettertmnal true # System-wide default
  sudo gterm config bettertmnal false
  ```
- User overrides (`~/.config/ganos/gterm.conf`) always take precedence over `/etc/ganos/gterm.conf`, and `pokemonui` & `bettertmnal` are independently configurable.

---

## Building & Testing Locally

```bash
# Run automated verification suite (syntax, gterm, gan-cinst, wallpaper, OOBE)
./scripts/test-suite.sh

# Regenerate visual assets (GRUB theme, Calamares Konqi banner, wallpapers)
python3 ./scripts/generate-all-assets.py

# Build GanOS Server Edition (.iso + .iso.zst + SHA-256)
./build.sh --docker --edition server

# Build GanOS User Edition (.iso + .iso.zst + SHA-256)
./build.sh --docker --edition user

# Build both editions
./build.sh --docker --edition all

# Build PRoot userspace rootfs (.tar.zst)
./scripts/build-proot-rootfs.sh --arch amd64

# Boot-test ISO in QEMU (UEFI or Legacy BIOS)
./scripts/test-qemu.sh --uefi dist/ganos-27.0.0-alpha2-server-x86_64.iso
./scripts/test-qemu.sh --bios dist/ganos-27.0.0-alpha2-server-x86_64.iso
```

## Extracting `.iso.zst` Releases & Verifying Checksums

```bash
# Verify compressed download
sha256sum -c ganos-27.0.0-alpha2-server-x86_64.iso.zst.sha256

# Decompress with Zstandard
zstd -d ganos-27.0.0-alpha2-server-x86_64.iso.zst

# Verify extracted ISO
sha256sum -c ganos-27.0.0-alpha2-server-x86_64.iso.sha256
```

See [docs/KNOWN_LIMITATIONS.md](docs/KNOWN_LIMITATIONS.md) for honest documentation of platform scope, GRUB 2 upstream constraints, FileZilla Server Debian 14 notes, and Raspberry Pi status.

## License
Licensed under the **GNU General Public License v3.0 or later (`GPL-3.0-or-later`)** — see [LICENSE](LICENSE).
