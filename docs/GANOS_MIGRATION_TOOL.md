# GanOS Migration Tool

**Introduced In:** GanOS 27.0.0 Obsidian — Beta 2  
**Binary:** `/usr/bin/ganos-migration-tool` (GUI + CLI)  
**Launcher:** `ganos-migration-tool.desktop` (`Icon=ganos-migration`)  

---

## Purpose

**GanOS Migration Tool** helps users safely migrate personal files and portable user settings from another Linux installation (or mounted backup/home directory) into their GanOS user account.

---

## Safety Guarantees

- **Strictly Read-Only Source:** Never formats partitions, never modifies another OS, and never deletes source files.
- **Atomic File Writes:** Copies files via temporary `.ganmig.tmp` files and atomic rename, keeping interrupted or cancelled migrations safe.
- **Conflict Safety:** Defaults to **Skip existing files** (with an optional **Keep both (`*.migrated`)** mode) so existing GanOS files are not silently overwritten.
- **Permission Preservation:** Preserves file permissions and timestamps, and strictly enforces `0700` on `~/.ssh` and `0600` on private SSH keys.

---

## What Can and Cannot Be Migrated

| Supported (Portable User Data) | Not Migrated Automatically (Safety & Stability) |
|---|---|
| Documents, Pictures, Music, Videos, Downloads, Desktop | System packages & package databases (APT / DNF / Pacman) |
| Firefox Profile (`.mozilla/firefox`) | Root system configs (`/etc`, `/usr`, systemd units, kernel drivers) |
| SSH Keys & Config (`.ssh` with `0700`/`0600` permissions) | Incompatible desktop shell configs (GNOME/Cinnamon/Hyprland into KDE Plasma 6.7) |
| Git & Shell Config (`.gitconfig`, `.bash_aliases`) | |
| User Fonts (`.local/share/fonts`, `.fonts`) | |

### CLI Usage
```bash
ganos-migration-tool --detect
ganos-migration-tool --preview /mnt/other-linux/home/alex
ganos-migration-tool --migrate /mnt/other-linux/home/alex "$HOME" --categories "Documents,Pictures,SSH Keys & Config"
```
