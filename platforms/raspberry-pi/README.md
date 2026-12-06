# GanOS 27.0.0 Obsidian — Raspberry Pi Platform (`arm64` — Planned / Untested)

> **Honest Status Notice:** Raspberry Pi bare-metal images are **NOT released or claimed complete** in GanOS 27.0.0 Alpha 2. No physical Raspberry Pi hardware was available during this release cycle to verify firmware boot, Device Tree overlays, GPU acceleration, or Wi-Fi/Bluetooth bring-up.

## Architectural Separation
Per GanOS Platform Support rules:
- `x86_64` (`amd64`) UEFI + Legacy BIOS ISO builds live in the top-level `build.sh` + `editions/{user,server}` pipeline.
- `PRoot` userspace rootfs tarballs live separately in [`proot/`](../../proot/README.md) and are strictly userspace environments.
- Future Raspberry Pi (`arm64` SD/NVMe image) build recipes, boot firmware configs (`config.txt`, `cmdline.txt`, U-Boot/UEFI EDK2), and `raspi-firmware` hooks will live exclusively inside `platforms/raspberry-pi/` so `x86_64` and `arm64` builds remain cleanly isolated.

## Requirements Before Marking Complete
1. Verified `arm64` kernel & `raspi-firmware` boot on real Raspberry Pi 4B / Pi 5 hardware.
2. Verified display output (HDMI/KMS) and networking (Ethernet + onboard Wi-Fi).
3. Verified `gan-cinst` (Server Edition) and KDE Plasma 6.7 Wayland performance (User Edition) on physical hardware.
