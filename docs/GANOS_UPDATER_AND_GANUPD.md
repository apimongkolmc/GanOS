# GanOS Updater & Official `.ganupd` Package Format

**Introduced In:** GanOS 27.0.0 Obsidian — Beta 2  
**Binary:** `/usr/bin/ganos-updater` (GUI + CLI)  
**Engine Library:** `/usr/lib/ganos/ganupd.py`  
**Packager CLI:** `/usr/bin/ganos-pack-update`  
**Privileged Helper:** `/usr/libexec/ganos-updater-helper` (via Polkit `org.ganos.updater.stage`)  

---

## Overview

**GanOS Updater** is the official operating-system updater for GanOS 27 Obsidian. It checks the official GitHub repository (`apimongkolmc/GanOS`) for new releases, detects the installed GanOS version and CPU architecture, downloads compatible `.ganupd` update packages, verifies their cryptographic Ed25519 signatures and SHA-256 checksums, stages verified updates for **GanOS Recovery**, and maintains persistent update history in `/var/lib/ganos/updates/history.json`.

---

## Official `.ganupd` Naming Convention

Every official update package MUST strictly match:

```text
ganos-[mainver]_[minor]_[minor2]-[arch]-update.ganupd
```

Examples:
- `ganos-27_1_0-x86_64-update.ganupd`
- `ganos-27_1_0-aarch64-update.ganupd`
- `ganos-27_1_0-i386-update.ganupd`

Supported architecture identifiers: `x86_64`, `aarch64`, `i386`. Any filename or architecture mismatch is rejected automatically.

---

## Package Container Structure & Verification

A `.ganupd` archive (`.tar.gz` / `.tar.zst`) contains:
1. `manifest.json` — format version (`ganupd-v1`), target GanOS version, architecture, release date, changelog, and a complete SHA-256 map of every file in `payload/`.
2. `manifest.sig` — detached OpenSSL Ed25519 signature over `manifest.json`, verified against `/etc/ganos/keys/ganos-release.pub`.
3. `payload/` — target rootfs overlay files.

### Security Policy
- **Never executes an unverified package.** If the filename, architecture, SHA-256 checksum, Ed25519 signature, or any individual payload file hash fails validation (or if path traversal `..` is present), both **GanOS Updater** and **GanOS Recovery** refuse to stage or apply the package.
- **Interrupted downloads:** Downloads stream to `*.part` files and atomically rename only upon completion; cancelled or failed downloads clean up `.part` files without touching system files.

---

## End-to-End Update Workflow

1. **Check GitHub:** Queries `https://api.github.com/repos/apimongkolmc/GanOS/releases` and lists available releases with changelogs (also supports selecting a local `.ganupd` file for offline verification).
2. **Download:** Streams the compatible `.ganupd` package (and optional `.sha256` sidecar) with progress and cancel support.
3. **Verify:** Checks filename convention, host architecture match, SHA-256 digest, Ed25519 signature against `/etc/ganos/keys/ganos-release.pub`, and all payload file digests.
4. **Stage for Recovery:** Copies the verified `.ganupd` into `/var/lib/ganos/updates/staged/`, writes `/boot/grub/ganos-recovery-cmd.cfg` with:
   ```sh
   set ganos_recovery_update_arg="--update-/var/lib/ganos/updates/staged/<file>.ganupd"
   ```
   and schedules a one-shot `grub-reboot ganos-recovery`.
5. **Apply in GanOS Recovery:** On reboot, **GanOS Recovery** detects `--update-<file>`, re-verifies the package, creates a pre-update rollback backup in `/var/lib/ganos/updates/rollback/<timestamp>/`, atomically writes and re-verifies every file, clears the one-shot GRUB trigger, records history, and reboots into updated GanOS.
6. **Automatic Rollback:** If any error occurs during application or post-write verification, all modified files are automatically restored and newly created files are removed so the system never becomes unbootable.

---

## CLI Usage

```bash
# Check GitHub releases (JSON)
ganos-updater --check

# Verify a local .ganupd package
ganos-updater --verify /path/to/ganos-27_1_0-x86_64-update.ganupd

# View update history
ganos-updater --history
```
