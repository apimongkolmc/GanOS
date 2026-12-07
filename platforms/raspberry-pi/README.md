# GanOS 27.0.0 Obsidian — Raspberry Pi Edition (`ARM64` / `AArch64`)

> **Honest Pre-Release Status Notice:** The Alpha 3 Raspberry Pi disk image (`ganos-27.0.0-alpha3-raspberry-pi-arm64.img.zst`), firmware boot files (`config.txt`, `cmdline.txt`), and dedicated `gan-pi-inst` setup wizard are implemented and packaged cleanly, but **have NOT been tested on physical Raspberry Pi 4B / Pi 5 hardware**. Do not treat hardware support as verified until real-board testing is completed.

## What Is Included
- **Base:** Debian 14 Forky (`arm64` / `aarch64`), strictly server-oriented minimal base by default (`multi-user.target`).
- **Raspberry Pi Firmware:** `raspi-firmware`, `linux-image-arm64`, `firmware-brcm80211`, `/boot/firmware/config.txt`, `/boot/firmware/cmdline.txt`.
- **GanOS Identity & Terminal:** Official GanOS branding, exact GanOS legal disclaimer, Fastfetch + Neofetch original GanOS ASCII logo, Zsh + GanOS Terminal (`gterm`, Pokémon UI, GanOS Prompt), OpenSSH, `nano`, `vim`, Docker.
- **Dedicated Installer (`gan-pi-inst`):**
  - Default headless server setup (`--desktop none`)
  - Optional Desktop Environments (`--desktop xfce` or `--desktop kde`)
  - Optional Server Components (`--components samba,freeradius,ollama,nodejs,vite,react,adguard-home`)
  - Optional SD/NVMe root partition expansion (`--expand-rootfs`)

## Flashing & First Boot
```bash
sha256sum -c ganos-27.0.0-alpha3-raspberry-pi-arm64.img.zst.sha256
zstd -d ganos-27.0.0-alpha3-raspberry-pi-arm64.img.zst
sudo dd if=ganos-27.0.0-alpha3-raspberry-pi-arm64.img of=/dev/sdX bs=4M status=progress oflag=sync
```
Default SSH / console login: `ganos` / `ganos` (change immediately on first login), then run `sudo gan-pi-inst --list-options` or `sudo gan-pi-inst --expand-rootfs`.
