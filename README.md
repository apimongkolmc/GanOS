# GanOS

**GanOS** is a clean, modern desktop Linux distribution based on **Debian ("Forky")** featuring **KDE Plasma 6.7+**, **KDE's Default Breeze Theme**, **Essential KDE Applications**, **Mainline Mozilla Firefox**, **VLC Media Player**, **GRUB 2**, a **Live ISO with the Calamares Installer**, and the **Unified KDE Out-of-Box Experience (`plasma-setup` + `plasma-welcome`)** after installation.

Licensed under the **GNU General Public License v3.0 (`GPL-3.0-or-later`)** — see [LICENSE](LICENSE).

---

## Key Features

- **Debian Base (`forky`) + KDE Plasma 6.7+**: Built using official Debian `live-build` tooling with Wayland by default (and X11 session fallback), PipeWire audio, NetworkManager, Flatpak + Flathub pre-configured, and hardware firmware/microcode included.
- **Unified KDE Out-of-Box Experience (Post-Install OOBE)**:
  - Uses **KDE Plasma Setup (`plasma-setup`)** — the same native KDE first-boot setup wizard adopted by Fedora KDE's Unified OOBE — together with **KDE Welcome Center (`plasma-welcome`)**.
  - During installation, **Calamares** focuses cleanly on disk partitioning and OS installation without redundant account prompts.
  - On **first boot** of the installed system, `plasma-setup.service` launches automatically before SDDM to walk the new owner through **language**, **keyboard layout**, **Wi-Fi**, **time zone**, **Breeze Light/Dark theme**, and **creating their administrator (`sudo`) user account**, followed by **KDE Welcome Center** upon first desktop sign-in.
- **Clean KDE Default Boot Screen & Bootloader (Zero AI Slop)**:
  - **Boot Screen**: Plymouth configured out of the box with KDE's official **`breeze`** splash theme (`plymouth-theme-breeze`).
  - **Bootloader**: **GRUB 2** (`grub-pc` + `grub-efi` with Secure Boot support) styled with KDE's official **`breeze`** GRUB theme (`grub-theme-breeze`) on both the Live ISO and installed system.
  - **Login Manager**: SDDM configured with KDE's official **`breeze`** theme (`sddm-theme-breeze`).
- **Pre-installed Applications**:
  - **Web Browser**: Latest mainline **Mozilla Firefox** via Mozilla's official signed APT repository (`packages.mozilla.org`).
  - **Media Player**: **VLC Media Player** (`vlc`) + KDE **Elisa**.
  - **Essential KDE Apps**: **Dolphin** (File Manager), **Konsole** (Terminal), **Kate** & **KWrite** (Text/Code Editors), **Spectacle** (Screenshots & OCR), **Gwenview** (Image Viewer), **Okular** (PDF/Document Viewer), **Ark** (Archive Manager), **KCalc** (Calculator), **Filelight** (Disk Usage), **KDE Partition Manager**, **Plasma System Monitor**, and **KDE Discover** (with Flatpak/Flathub backend).
- **Live ISO + Calamares Graphical Installer**:
  - Hybrid UEFI + BIOS `.iso` bootable from USB flash drives or VMs, featuring a one-click **"Install GanOS"** launcher powered by **Calamares**.

---

## Repository Structure

```text
GanOS/
├── auto/                        # Debian live-build entrypoints (config, build, clean)
├── config/
│   ├── archives/                # Official Mozilla APT repo, PGP key & pinning for mainline Firefox
│   ├── hooks/normal/            # Chroot & binary hooks (OS branding, Breeze boot, OOBE, Live GRUB)
│   ├── includes.chroot/         # Overlay files (/etc/calamares, /etc/default/grub.d, /etc/xdg, etc.)
│   ├── package-lists/           # Modular APT package lists (core, kde, apps, installer)
│   └── packages.chroot/         # Staging directory for compiled local .deb packages (plasma-setup)
├── scripts/
│   ├── build-plasma-setup-deb.sh # Compiles upstream KDE Plasma Setup into a clean Debian .deb
│   └── test-qemu.sh             # Boots the generated ISO in QEMU/KVM (UEFI or BIOS)
├── Dockerfile.builder           # Reproducible Debian Forky live-build container image
├── Makefile                     # Build shortcuts (`make iso`, `make plasma-setup-deb`, `make test-qemu`)
├── build.sh                     # End-to-end automated ISO build script
└── LICENSE                      # GNU General Public License v3.0
```

---

## Building GanOS

### Option 1: Build Anywhere with Docker (Recommended)

Works on any Linux host (Ubuntu, Debian, Fedora, Arch, etc.) with Docker installed:

```bash
./build.sh --docker
```

This automatically:
1. Compiles upstream **KDE Plasma Setup (`v6.7.4`)** inside an isolated `debian:forky` build container into `config/packages.chroot/plasma-setup_6.7.4-1ganos1_amd64.deb` (keeping compiler `-dev` packages out of the Live ISO).
2. Builds the reproducible `ganos-iso-builder` container (`Dockerfile.builder`) and runs Debian `live-build`.
3. Outputs the bootable Hybrid ISO and checksum to:
   - `dist/ganos-1.0-amd64.iso`
   - `dist/ganos-1.0-amd64.iso.sha256`

### Option 2: Build Natively on Debian ("Forky")

```bash
sudo apt-get update
sudo apt-get install -y live-build debootstrap xorriso squashfs-tools grub-pc-bin grub-efi-amd64-bin mtools dosfstools
sudo ./build.sh --native
```

### Option 3: Build on GitHub Actions

Trigger the **Build GanOS Live ISO** workflow manually from the **Actions** tab (`workflow_dispatch`), or push a version tag (`git tag v1.0.0 && git push origin v1.0.0`) to automatically build and attach the ISO to a GitHub Release.

---

## Testing & Flashing

### Test in QEMU/KVM

```bash
make test-qemu
```

### Write to a USB Drive

Replace `/dev/sdX` with your target USB block device:

```bash
sudo dd if=dist/ganos-1.0-amd64.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

---

## License

GanOS build scripts, configurations, and branding are free software distributed under the terms of the **GNU General Public License v3.0** (or any later version) — see [LICENSE](LICENSE). Individual upstream packages included in compiled GanOS images remain covered by their respective free software licenses.
