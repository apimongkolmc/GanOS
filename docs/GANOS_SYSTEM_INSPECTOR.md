# GanOS System Inspector

**Introduced In:** GanOS 27.0.0 Obsidian — Beta 2  
**Binary:** `/usr/bin/ganos-system-inspector` (GUI + CLI)  
**Launcher:** `ganos-system-inspector.desktop` (`Icon=ganos-inspector`)  

---

## Purpose

**GanOS System Inspector** collects structured diagnostic data for troubleshooting GanOS and exports clean, readable `.txt` or `.json` reports after automatic privacy redaction and user review.

---

## Collected Diagnostics

1. **Operating System Identity:** GanOS version, edition, release stage, Debian base, kernel release, architecture, desktop environment, and Wayland/X11 session type.
2. **Hardware:** CPU model & core count, memory/swap (`free -h`), PCI display/audio/network adapters (`lspci`), block storage (`lsblk`), and filesystem usage (`df -h`).
3. **Package & Dependency Health:** `dpkg --audit` and simulated `apt-get -s check`.
4. **System Errors & Logs:** Failed systemd units (`systemctl --failed`), last 40 priority-3 journal errors (`journalctl -p 3 -n 40`), and recent kernel warnings/errors (`dmesg --level=err,warn`).

---

## Privacy & Redaction Guarantees

- **Always Redacted Automatically:**
  - Private key blocks (`-----BEGIN ... PRIVATE KEY-----`)
  - `Authorization:` headers and `Bearer` tokens
  - `password=`, `passwd=`, `secret=`, `token=`, `api_key=`, `psk=`, `wpa_passphrase=` values
  - GitHub / API tokens (`ghp_*`, `gho_*`, `github_pat_*`, `sk-*`, `AKIA*`)
- **Configurable Redaction (Enabled by Default):**
  - IPv4 and MAC addresses (`[REDACTED_IP]`, `[REDACTED_MAC]`)
  - Local username in `/home/<user>` paths (`/home/[REDACTED_USER]`)
- **Mandatory Review:** The complete redacted report is shown in a read-only preview window before saving/exporting.

### CLI Usage
```bash
ganos-system-inspector --export /tmp/ganos-report.txt
ganos-system-inspector --json
```
