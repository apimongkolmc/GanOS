# GanOS Recovery

**Introduced In:** GanOS 27.0.0 Obsidian — Beta 2  
**Binary:** `/usr/sbin/ganos-recovery`  
**Systemd Target:** `ganos-recovery.target` (`ganos-recovery.service` on `tty1`)  
**GRUB Entry:** Entry #6 — `Boot into GanOS Recovery` (`hotkey=6`, `ganos-recovery`)  

---

## Overview

**GanOS Recovery** is a dedicated, lightweight recovery environment accessible directly from the official GRUB 2 boot menu on both installed GanOS systems and the Live ISO. It runs without a desktop environment directly on `tty1` so it remains reliable even if KDE Plasma, GPU drivers, or desktop packages are damaged.

---

## Six Official Recovery Sections

1. **System Repair**
   - Reconfigure interrupted dpkg operations (`dpkg --configure -a`)
   - Repair broken APT dependencies (`apt-get install -f`)
   - Verify core GanOS files (`/etc/os-release`, `/etc/ganos/disclaimer`, `/etc/ganos/keys/ganos-release.pub`, `/usr/sbin/ganos-recovery`)
   - Read-only filesystem & block device inspection (`lsblk -f`)
2. **System Restore**
   - List and restore `.ganupd` rollback snapshots from `/var/lib/ganos/updates/rollback/`
   - List Timeshift snapshots (when Timeshift is installed)
   - Clear pending one-shot GRUB recovery update triggers
3. **Boot Repair**
   - Inspect UEFI boot entries (`efibootmgr -v`)
   - Regenerate GRUB 2 menu (`update-grub`)
   - Rebuild initramfs (`update-initramfs -u`)
   - Verify `/etc/grub.d/09_ganos_menu` permissions
4. **Update Recovery**
   - Automatically processes `--update-<file>` when launched by **GanOS Updater**
   - Manually verify (dry check) or apply staged `.ganupd` packages with full rollback protection
   - View persistent update history
5. **Utilities**
   - Block device & disk usage overview (`lsblk`, `df -h`)
   - Network interface summary (`ip -brief addr`)
   - Kernel & memory overview (`uname -a`, `free -h`)
   - Export a privacy-redacted GanOS System Inspector report (`/tmp/ganos-recovery-report.txt`)
6. **Terminals**
   - Open an interactive Root Recovery Shell (`zsh` / `bash`)
   - Inspect current boot systemd logs (`journalctl -b -n 60`)
   - Inspect kernel warnings and errors (`dmesg --level=err,warn`)

All destructive or system-modifying operations require explicit `YES` confirmation.
