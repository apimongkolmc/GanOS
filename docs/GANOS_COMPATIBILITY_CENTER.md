# GanOS Compatibility Center

**Introduced In:** GanOS 27.0.0 Obsidian — Beta 2  
**Binary:** `/usr/bin/ganos-compatibility-center` (GUI + CLI)  
**Launcher:** `ganos-compatibility-center.desktop` (`Icon=ganos-compatibility`)  

---

## Purpose

**GanOS Compatibility Center** provides a centralized, evidence-based interface to check compatibility between the current GanOS installation and applications, Debian APT packages, CPU architecture/instruction sets, and hardware subsystems.

---

## Compatibility Statuses

- **`Compatible`** — Verified supported on the detected architecture, edition, and hardware.
- **`Partially Compatible`** — Works with documented caveats (e.g., Firefox ESR instead of Mozilla APT on ARM64; Steam requiring `i386` multiarch; external monitor without `/sys/class/backlight`).
- **`Unsupported`** — Not supported on the detected architecture, CPU flags, or edition (e.g., official Discord on non-SSE4.1 or ARM64 CPUs; Spotify on ARM64; missing APT packages). Always paired with an actionable recommendation where possible (such as Vesktop on ARM64).
- **`Unknown`** — Insufficient metadata or virtual package without an installable candidate.

GanOS Compatibility Center never claims a component is compatible without verified local evidence.

---

## Capabilities

1. **System Profile Banner:** Displays current GanOS edition, CPU model/core count, architecture (`x86_64`/`aarch64`/`i386`), Debian base, and system RAM.
2. **Applications Tab:** Evaluates Firefox, Discord, Vesktop, Spotify, LibreOffice, VLC, Creative Suite (GIMP/Audacity/Kdenlive), VS Code, Docker, Flatpak/Flathub, Steam/Proton, and GanOS CONTROLLLSSS against real local CPU flags (`sse4_1`), architecture, and desktop environment.
3. **Hardware & System Tab:** Inspects RAM thresholds, UEFI vs Legacy BIOS firmware, DRM/KMS graphics devices (`/dev/dri/card*`), PipeWire audio tools, `/sys/class/backlight`, battery/AC status, and KVM virtualization flags (`vmx`/`svm`).
4. **Package Checker (APT) Tab:** Live query against `apt-cache policy` for any Debian package name.

### CLI Usage
```bash
ganos-compatibility-center --json
ganos-compatibility-center --check-pkg docker.io
```
