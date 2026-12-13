# GanOS CONTROLLLSSS

**Full Name:** GanOS Quick Control, Settings, Playback Customization, and Events Panel  
**Introduced In:** GanOS 27.0.0 Obsidian — Beta  
**Editions:** User x64 & User ARM64 (KDE Plasma 6.7)  

---

## Overview

**GanOS CONTROLLLSSS** is a native KDE Plasma 6.7 desktop experience built directly on top of `plasmashell` (not a separate standalone application and not a desktop-shell replacement). Inspired by top-edge hover control centers while designed from the ground up with original GanOS Obsidian visuals, it preserves the standard bottom taskbar, GanOS Kickoff Application Launcher, and all KDE Plasma widgets.

### Visual Identity
- **Surfaces:** Deep dark navy (`#0D1021`) and Obsidian purple (`#15122B` / `#181533`) with translucent blur support via Plasma 6.7.
- **Accents:** Cyan (`#22D3EE`) and Obsidian purple (`#7C3AED` / `#8B5CF6`).
- **Typography & Iconography:** `Inter` font family, rounded cards, smooth animations, and the original `ganos-controlllsss.svg` vector icon in `GanOS-Obsidian`.

---

## Interaction & Behavior

| Interaction | Behavior |
|---|---|
| **Default State** | Hidden at the top-center edge inside a compact `autohide` floating Plasma panel (`height: 28`, `lengthMode: "fit"`) so maximized windows are never obstructed. |
| **Mouse Hover Open** | Moving the pointer to the top-center edge reveals the Obsidian pill and expands the panel after a `160 ms` hover-intent delay. |
| **Mouse Leave / Outside Click** | Automatically dismisses cleanly after a `480 ms` grace period when the pointer leaves, or immediately when clicking outside (`hideOnWindowDeactivate: true`). |
| **Keyboard Navigation** | Toggle anytime with **`Meta+C`**; navigate tiles and buttons with **`Tab` / `Shift+Tab`**; activate with **`Space` / `Return`**; dismiss with **`Escape`**. |
| **Multi-Monitor & Resolution Scaling** | Provisioned per screen by `99-ganos-controlllsss.js`; automatically adapts height with an internal `Flickable` scroll viewport on smaller screens (`1280×720`, `1366×768`, etc.). |

---

## Functional Modules (Zero Fake Controls)

All controls talk directly to real KDE Plasma 6.7 services and Linux subsystems via `/usr/libexec/ganos-control-helper` (invoked on-demand only while the panel is open — zero idle background daemon) and native Plasma 6 QML modules. Any hardware that is unavailable (e.g., no Wi-Fi radio, no Bluetooth adapter, no backlight device on a desktop monitor, or no battery on a desktop/VM) is detected honestly and reported clearly in the UI.

1. **Quick Controls (`QuickControlsGrid.qml` + `QuickTile.qml`):**
   - **Wi-Fi:** `nmcli radio wifi` + active SSID status.
   - **Bluetooth:** `bluetoothctl show` / `power on|off` + connected device count.
   - **Audio Volume:** PipeWire `wpctl` (with `pactl` fallback) — real-time slider + mute toggle.
   - **Screen Brightness:** KDE PowerDevil D-Bus (`org.kde.Solid.PowerManagement`) with `/sys/class/backlight/*` fallback. Automatically hidden/disabled gracefully on external desktop monitors or VMs without backlight control.
   - **Night Light:** KWin Night Light D-Bus (`org.kde.KWin.NightLight`) + `kwinrc` toggle.
   - **Do Not Disturb:** Native KDE `NotificationManager.Settings` (`notificationsInhibitedUntil`).
   - **Battery & Power:** `/sys/class/power_supply/*` (percentage, charging status) + `powerprofilesctl` (`power-saver` / `balanced` / `performance` cycle). Shows AC-only status gracefully on desktops/VMs.
   - **Dark / Light Appearance:** `plasma-apply-colorscheme` (`GanOSObsidian` ↔ `BreezeLight`).
   - **Display Configuration:** Live output summary via `kscreen-doctor` + direct shortcut to `kcm_kscreen`.

2. **Settings Shortcuts (`SettingsBar.qml`):**
   - Direct launches to KDE System Settings (`systemsettings`) and key KCM modules (`kcm_networkmanagement`, `kcm_bluetooth`, `kcm_pulseaudio`, `kcm_kscreen`, `kcm_lookandfeel`, `kcm_nightlight`).

3. **Playback Customization (`PlaybackCard.qml`):**
   - Native `org.kde.plasma.private.mpris` (`Mpris2Model`): displays active player name, album artwork, track title, artist, play/pause, previous/next track, seekable progress slider, and player volume slider.

4. **Events Panel (`EventsPanel.qml`):**
   - Native `org.kde.notificationmanager` (`Notifications`): displays live desktop notifications and system events with relative timestamps, expandable details, per-item dismissal, and Clear All.

---

## Dependencies & File Layout

### New / Verified Debian 14 Forky Packages
- `qml6-module-org-kde-plasma-plasma5support` *(added to `editions/user/package-lists/ganos-user-desktop.list.chroot`)*
- Existing KDE Plasma 6.7 packages: `plasma-workspace`, `plasma-nm`, `bluedevil`, `plasma-pa`, `powerdevil`, `power-profiles-daemon`, `kscreen`, `qml6-module-org-kde-kirigami`.

### Installed Paths
- Plasmoid: `/usr/share/plasma/plasmoids/org.ganos.controlllsss/`
- Plasma 6.7 panel layout update script: `/usr/share/plasma/shells/org.kde.plasma.desktop/contents/updates/99-ganos-controlllsss.js`
- On-demand hardware/KDE backend helper: `/usr/libexec/ganos-control-helper`
- Original vector icon: `/usr/share/icons/GanOS-Obsidian/scalable/apps/ganos-controlllsss.svg`

### Testing the Backend Helper Manually
```bash
/usr/libexec/ganos-control-helper status
```
Returns a single JSON object containing live hardware availability and state for Wi-Fi, Bluetooth, audio, brightness, Night Light, battery, power profile, appearance, and displays.
