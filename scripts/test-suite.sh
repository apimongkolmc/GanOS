#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# GanOS 27.0.0 Obsidian (Beta) — Comprehensive Automated Verification Suite
# Validates all 6 active editions, official branding, launcher icons, Fastfetch/Neofetch ASCII,
# UEFI/BIOS Plymouth themes, Agnes Tachyon sound modes, exact disclaimer,
# gterm, Gan-Cinst, Gan-Pi-Inst, GanOS CONTROLLLSSS, OOBE x64/ARM64 rules & CI YAML.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${REPO_ROOT}"

PASS=0
ok()   { PASS=$((PASS + 1)); echo "[ OK ] $*"; }
fail() { echo "[FAIL] $*" >&2; exit 1; }

EXACT_DISCLAIMER="GanOS and Debian GNU/Linux comes with ABSOLUTELY NO WARRANTY, to the extent permitted by applicable law"

echo "=== 1. Shell & Python Syntax Verification ==="
for f in \
    auto/config \
    config/hooks/normal/*.hook.* \
    config/includes.chroot/etc/grub.d/09_ganos_menu \
    config/includes.chroot/etc/initramfs-tools/hooks/ganos-boot-mode \
    config/includes.chroot/etc/initramfs-tools/hooks/ganos-plymouth-firmware \
    config/includes.chroot/etc/initramfs-tools/scripts/init-top/00-ganos-cli-banner \
    config/includes.chroot/etc/initramfs-tools/scripts/init-top/10-ganos-plymouth-firmware \
    config/includes.chroot/etc/profile.d/90-ganos-terminal.sh \
    config/includes.chroot/usr/libexec/ganos-safemode-guard \
    editions/user/hooks/normal/*.hook.chroot \
    editions/user/includes.chroot/usr/bin/add-ganos-desktop-icon \
    editions/user/includes.chroot/usr/bin/calamares-install-ganos \
    editions/server/hooks/normal/*.hook.chroot \
    editions/server/includes.chroot/etc/profile.d/95-ganos-server-live.sh \
    editions/starter/hooks/normal/*.hook.chroot \
    editions/legacy/hooks/normal/*.hook.chroot; do
    sh -n "$f" || fail "POSIX sh syntax failed: $f"
done
ok "POSIX sh scripts pass syntax check"

for f in \
    build.sh \
    config/includes.chroot/usr/bin/ganos-boot-mode \
    config/includes.chroot/usr/libexec/ganos-neofetch \
    editions/user/includes.chroot/usr/libexec/ganos-oobe-app-installer \
    editions/user/includes.chroot/usr/libexec/ganos-wallpaper-audio-daemon \
    editions/raspberry-pi/build-rpi-image.sh \
    proot/start-ganos-proot.sh \
    scripts/build-proot-rootfs.sh \
    scripts/test-qemu.sh \
    scripts/test-suite.sh; do
    bash -n "$f" || fail "Bash syntax failed: $f"
done
ok "Bash scripts pass syntax check"

for f in \
    config/includes.chroot/usr/bin/gterm \
    config/includes.chroot/usr/bin/ganos-pack-update \
    config/includes.chroot/usr/lib/ganos/__init__.py \
    config/includes.chroot/usr/lib/ganos/theme.py \
    config/includes.chroot/usr/lib/ganos/ganupd.py \
    config/includes.chroot/usr/libexec/ganos-term-welcome \
    config/includes.chroot/usr/libexec/ganos-updater-helper \
    config/includes.chroot/usr/sbin/ganos-recovery \
    editions/server/includes.chroot/usr/sbin/gan-cinst \
    editions/raspberry-pi/usr/sbin/gan-pi-inst \
    editions/user/includes.chroot/usr/bin/ganos-wallpaper \
    editions/user/includes.chroot/usr/bin/ganos-updater \
    editions/user/includes.chroot/usr/bin/ganos-compatibility-center \
    editions/user/includes.chroot/usr/bin/ganos-migration-tool \
    editions/user/includes.chroot/usr/bin/ganos-system-inspector \
    editions/user/includes.chroot/usr/libexec/ganos-control-helper \
    scripts/generate-all-assets.py \
    scripts/generate-alpha3-assets.py; do
    python3 -m py_compile "$f" || fail "Python compile failed: $f"
done
ok "Python 3 scripts pass bytecode compilation"

echo ""
echo "=== 2. YAML, JSON & Icon/Plymouth Asset Validation ==="
PY_YAML="python3"
if ! python3 -c "import yaml" 2>/dev/null && /usr/bin/python3 -c "import yaml" 2>/dev/null; then
    PY_YAML="/usr/bin/python3"
fi
"${PY_YAML}" - <<'PY'
import json, pathlib, yaml

root = pathlib.Path(".")
yaml_files = (
    list(root.glob("editions/*/includes.chroot/etc/calamares/**/*.conf"))
    + list(root.glob("editions/user/includes.chroot/etc/calamares/branding/ganos/branding.desc"))
    + list(root.glob(".github/workflows/*.yml"))
)
assert len(yaml_files) >= 10, f"Expected >= 10 YAML files, found {len(yaml_files)}"
for yf in yaml_files:
    with yf.open("r", encoding="utf-8") as fh:
        yaml.safe_load(fh)
print(f"Validated {len(yaml_files)} YAML files")

json_files = (
    list(root.glob("editions/*/includes.chroot/usr/share/wallpapers/*/metadata.json"))
    + list(root.glob("editions/user/includes.chroot/usr/share/plasma/look-and-feel/*/metadata.json"))
    + list(root.glob("editions/user/includes.chroot/usr/share/plasma/plasmoids/*/metadata.json"))
    + [root / "plasma-setup-modules/ganosapps/metadata.json"]
)
for jf in json_files:
    with jf.open("r", encoding="utf-8") as fh:
        json.load(fh)
print(f"Validated {len(json_files)} JSON metadata files")
PY
ok "Calamares, Global Theme, Wallpaper, OOBE & CI YAML/JSON valid"

# Multi-resolution GanOS Application Launcher icons + GanOS-Obsidian icon theme + Alpha 3 Plymouth
for sz in 16 22 24 32 48 64 128 256 512; do
    [[ -f "config/includes.chroot/usr/share/icons/GanOS-Obsidian/${sz}x${sz}/places/start-here-ganos.png" ]] || fail "Missing launcher icon ${sz}x${sz}"
    [[ -f "config/includes.chroot/usr/share/icons/GanOS-Obsidian/${sz}x${sz}/places/start-here-kde-symbolic.png" ]] || fail "Missing KDE launcher override ${sz}x${sz}"
done
[[ -f "config/includes.chroot/usr/share/icons/GanOS-Obsidian/index.theme" ]] || fail "Missing GanOS-Obsidian index.theme"
[[ -f "editions/user/includes.chroot/usr/share/plasma/shells/org.kde.plasma.desktop/contents/updates/99-ganos-launcher-icon.js" ]] || fail "Missing Plasma launcher icon script"
[[ -f "config/includes.chroot/usr/share/plymouth/themes/ganos-uefi/ganos-uefi.plymouth" ]] || fail "Missing ganos-uefi Plymouth theme"
[[ -f "config/includes.chroot/usr/share/plymouth/themes/ganos-uefi/throbber-0048.png" ]] || fail "Missing Material 3 Expressive loading bar frames"
[[ -f "config/includes.chroot/usr/share/plymouth/themes/ganos-bios/ganos-bios.script" ]] || fail "Missing ganos-bios Plymouth theme"
grep -q 'UseFirmwareBackground=true' config/includes.chroot/usr/share/plymouth/themes/ganos-uefi/ganos-uefi.plymouth || fail "UEFI BGRT preservation flag missing"
ok "Multi-resolution launcher icons & Alpha 3 UEFI/BIOS Plymouth themes verified"

echo ""
echo "=== 3. Fastfetch, Neofetch & Exact GanOS Disclaimer Validation ==="
[[ -s "config/includes.chroot/usr/share/ganos/ascii/ganos-logo.txt" ]] || fail "Missing GanOS ASCII art"
grep -q '/usr/share/ganos/ascii/ganos-logo.txt' config/includes.chroot/etc/xdg/fastfetch/config.jsonc || fail "Fastfetch not using GanOS ASCII art"
grep -q '/usr/share/ganos/ascii/ganos-logo-neofetch.txt' config/includes.chroot/etc/neofetch/config.conf || fail "Neofetch not using GanOS ASCII art"
grep -Fq "${EXACT_DISCLAIMER}" config/includes.chroot/etc/ganos/disclaimer || fail "Exact disclaimer mismatch in /etc/ganos/disclaimer"
grep -Fq "${EXACT_DISCLAIMER}" config/hooks/normal/0100-ganos-branding.hook.chroot || fail "Exact disclaimer missing in branding hook"
grep -Fq "${EXACT_DISCLAIMER}" config/includes.chroot/usr/libexec/ganos-term-welcome || fail "Exact disclaimer missing in terminal welcome"
grep -Fq "${EXACT_DISCLAIMER}" editions/user/includes.chroot/etc/calamares/branding/ganos/show.qml || fail "Exact disclaimer missing in Calamares"
grep -Fq "${EXACT_DISCLAIMER}" editions/server/includes.chroot/usr/sbin/gan-cinst || fail "Exact disclaimer missing in Gan-Cinst"
ok "Original GanOS ASCII art (Fastfetch & Neofetch) and exact legal disclaimer verified"

echo ""
echo "=== 4. GanOS Terminal (gterm) Precedence & Independence Tests ==="
TMP_HOME="$(mktemp -d)"
trap 'rm -rf "${TMP_HOME}"' EXIT
GTERM="${REPO_ROOT}/config/includes.chroot/usr/bin/gterm"

[[ "$(XDG_CONFIG_HOME="${TMP_HOME}" python3 "${GTERM}" get pokemonui)" == "true" ]] || fail "default pokemonui"
[[ "$(XDG_CONFIG_HOME="${TMP_HOME}" python3 "${GTERM}" get bettertmnal)" == "true" ]] || fail "default bettertmnal"

XDG_CONFIG_HOME="${TMP_HOME}" python3 "${GTERM}" config --user pokemonui false >/dev/null
[[ "$(XDG_CONFIG_HOME="${TMP_HOME}" python3 "${GTERM}" get pokemonui)" == "false" ]] || fail "pokemonui override false"
[[ "$(XDG_CONFIG_HOME="${TMP_HOME}" python3 "${GTERM}" get bettertmnal)" == "true" ]] || fail "bettertmnal stayed true"

XDG_CONFIG_HOME="${TMP_HOME}" python3 "${GTERM}" config --user pokemonui true >/dev/null
XDG_CONFIG_HOME="${TMP_HOME}" python3 "${GTERM}" config --user bettertmnal false >/dev/null
[[ "$(XDG_CONFIG_HOME="${TMP_HOME}" python3 "${GTERM}" get pokemonui)" == "true" ]] || fail "pokemonui back to true"
[[ "$(XDG_CONFIG_HOME="${TMP_HOME}" python3 "${GTERM}" get bettertmnal)" == "false" ]] || fail "bettertmnal false"

OUT_PK="$(XDG_CONFIG_HOME="${TMP_HOME}" python3 "${REPO_ROOT}/config/includes.chroot/usr/libexec/ganos-term-welcome" --preview --pokemon Gengar)"
grep -q "Gengar" <<<"${OUT_PK}" || fail "Pokemon UI render"
grep -Fq "${EXACT_DISCLAIMER}" <<<"${OUT_PK}" || fail "Disclaimer in welcome render"
XDG_CONFIG_HOME="${TMP_HOME}" python3 "${GTERM}" config --user pokemonui false >/dev/null
OUT_NOPK="$(XDG_CONFIG_HOME="${TMP_HOME}" python3 "${REPO_ROOT}/config/includes.chroot/usr/libexec/ganos-term-welcome" --preview)"
grep -q "Welcome to GanOS 27.0.0 Obsidian" <<<"${OUT_NOPK}" || fail "Non-Pokemon banner render"
ok "gterm user overrides, independent pokemonui/bettertmnal flags, and welcome render verified"

echo ""
echo "=== 5. Active Editions Installers Validation (Gan-Cinst, Gan-Pi-Inst, Legacy, Starter) ==="
GANCINST="${REPO_ROOT}/editions/server/includes.chroot/usr/sbin/gan-cinst"
OUT_LIST="$(python3 "${GANCINST}" --list-components)"
grep -q "adguard-home" <<<"${OUT_LIST}" || fail "gan-cinst list components"
OUT_HEADLESS="$(python3 "${GANCINST}" --dry-run --yes --disk /dev/vda --hostname ganos-srv01 --username mcrganman)"
grep -q "Pure Headless Server" <<<"${OUT_HEADLESS}" || fail "gan-cinst headless dry-run"
OUT_DEPS="$(python3 "${GANCINST}" --dry-run --yes --disk /dev/vda --hostname ganos-srv02 --username mcrganman \
    --components samba,filezilla-server,xfce,freeradius,ollama,react,adguard-home)"
grep -q "nodejs, vite, react" <<<"${OUT_DEPS}" || fail "gan-cinst dependency resolution"

OUT_PI="$(python3 editions/raspberry-pi/usr/sbin/gan-pi-inst --dry-run --desktop none --components samba,react)"
grep -q "Headless Server Base" <<<"${OUT_PI}" || fail "gan-pi-inst headless default"
grep -q "nodejs" <<<"${OUT_PI}" || fail "gan-pi-inst react->nodejs dep"

# Verify GanOS NEXT is discontinued cleanly
[[ ! -d editions/next ]] || fail "editions/next should be removed (discontinued)"
if bash build.sh --edition next >/dev/null 2>&1; then
    fail "build.sh --edition next must fail with discontinuation message"
fi

# Legacy must NOT have plasma-setup OOBE and MUST configure users in Calamares
grep -q '^  - users$' editions/legacy/includes.chroot/etc/calamares/settings.conf || fail "Legacy users step missing"
! grep -q 'ganos-oobe' editions/legacy/includes.chroot/etc/calamares/settings.conf || fail "Legacy must have NO OOBE"
# Starter must have lean Xfce and NO OOBE
grep -q 'xfce4-session' editions/starter/package-lists/ganos-starter.list.chroot || fail "Starter Xfce missing"
! grep -q 'ganos-oobe' editions/starter/includes.chroot/etc/calamares/settings.conf || fail "Starter must not run Plasma OOBE"
ok "Server, Raspberry Pi, Legacy (Debian 12), Starter (Xfce) installers & NEXT discontinuation verified"

echo ""
echo "=== 6. GanOS Wallpaper, Animation Toggle & Agnes Tachyon Sound Modes ==="
WPCTL="${REPO_ROOT}/editions/user/includes.chroot/usr/bin/ganos-wallpaper"
# Verify sound is strictly OFF (no-sound) by default!
OUT_WP_DEF="$(XDG_CONFIG_HOME="${TMP_HOME}" python3 "${WPCTL}" status)"
grep -q "no-sound" <<<"${OUT_WP_DEF}" || fail "Agnes sound must be disabled by default"
XDG_CONFIG_HOME="${TMP_HOME}" python3 "${WPCTL}" set GanOS-AgnesTachyon-Dance >/dev/null
OUT_WPOFF="$(XDG_CONFIG_HOME="${TMP_HOME}" python3 "${WPCTL}" animations off)"
grep -q "static-fallback.png" <<<"${OUT_WPOFF}" || fail "Agnes static fallback"
OUT_WPON="$(XDG_CONFIG_HOME="${TMP_HOME}" python3 "${WPCTL}" animations on)"
grep -q "1280x720.gif" <<<"${OUT_WPON}" || fail "Agnes animated restore"
OUT_SNDON="$(XDG_CONFIG_HOME="${TMP_HOME}" python3 "${WPCTL}" sound on)"
grep -q "with-sound" <<<"${OUT_SNDON}" || fail "Agnes with-sound mode"
OUT_SNDOFF="$(XDG_CONFIG_HOME="${TMP_HOME}" python3 "${WPCTL}" sound off)"
grep -q "no-sound" <<<"${OUT_SNDOFF}" || fail "Agnes no-sound mode"
[[ -s "editions/user/includes.chroot/usr/share/wallpapers/GanOS-AgnesTachyon-Dance/contents/audio/dance-loop.wav" ]] || fail "Agnes optional audio loop missing"
ok "Agnes Tachyon no-sound default, with-sound toggle, animation toggle & static fallback verified"

echo ""
echo "=== 7. Plasma 6.7 OOBE App Catalogue (User x64 SSE4.1 & User ARM64 Rules) ==="
GANOS_TEST_ARCH=x86_64 GANOS_TEST_SSE41=1 bash editions/user/includes.chroot/usr/libexec/ganos-oobe-app-installer --dry-run \
    gimp audacity kdenlive thunderbird antigravity:gui antigravity:cli copilot:cli copilot:gh copilot:vscode vscode discord spotify >/dev/null
GANOS_TEST_ARCH=x86_64 GANOS_TEST_SSE41=0 bash editions/user/includes.chroot/usr/libexec/ganos-oobe-app-installer --dry-run \
    discord vesktop >/dev/null
OUT_ARM_DISC="$(GANOS_TEST_ARCH=arm64 bash editions/user/includes.chroot/usr/libexec/ganos-oobe-app-installer --dry-run discord)"
grep -q "Vesktop" <<<"${OUT_ARM_DISC}" || fail "User ARM64 must install Vesktop instead of Discord"
if GANOS_TEST_ARCH=arm64 bash editions/user/includes.chroot/usr/libexec/ganos-oobe-app-installer --dry-run spotify >/dev/null 2>&1; then
    fail "User ARM64 must NOT provide Spotify"
fi
ok "OOBE App Catalogue x64 (SSE4.1) & ARM64 (Vesktop only, no Spotify) rules verified"

echo ""
echo "=== 8. Key Brand & Calamares Specification Assertions ==="
grep -q 'Name=GanOS Local Installer' editions/user/includes.chroot/usr/share/applications/calamares-install-ganos.desktop || fail "Launcher name"
grep -q 'Name=Install GanOS' editions/user/includes.chroot/usr/bin/add-ganos-desktop-icon || fail "Desktop name"
grep -q 'Install GanOS to your internal or external drive properly' editions/user/includes.chroot/usr/share/applications/calamares-install-ganos.desktop || fail "Installer comment"
grep -q '2.0_gos27-00' editions/user/includes.chroot/etc/calamares/branding/ganos/branding.desc || fail "Installer version"
grep -q 'Made with' editions/user/includes.chroot/etc/calamares/branding/ganos/show.qml || fail "Installer credits"
grep -q '^  - users$' editions/user/includes.chroot/etc/calamares/settings.conf || fail "Default Calamares users step preserved"
grep -q 'Start GanOS - SAFE MODE' config/includes.chroot/etc/grub.d/09_ganos_menu || fail "GRUB Safe Mode entry"
grep -q 'Boot into GanOS Recovery' config/includes.chroot/etc/grub.d/09_ganos_menu || fail "GRUB Recovery entry"
ok "All GanOS 27.0.0 Obsidian Beta 2 specification assertions passed"

echo ""
echo "=== 9. GanOS CONTROLLLSSS Plasmoid, Control Helper, Starter Wallpaper & Beta 2 Stage ==="
PLASMOID_DIR="editions/user/includes.chroot/usr/share/plasma/plasmoids/org.ganos.controlllsss"
[[ -f "${PLASMOID_DIR}/metadata.json" ]] || fail "Missing org.ganos.controlllsss metadata.json"
for qml in main.qml QuickControlsGrid.qml QuickTile.qml PlaybackCard.qml EventsPanel.qml SettingsBar.qml; do
    [[ -s "${PLASMOID_DIR}/contents/ui/${qml}" ]] || fail "Missing CONTROLLLSSS QML file: ${qml}"
done
[[ -s "editions/user/includes.chroot/usr/share/plasma/shells/org.kde.plasma.desktop/contents/updates/99-ganos-controlllsss.js" ]] || fail "Missing 99-ganos-controlllsss.js panel layout update script"
[[ -s "config/includes.chroot/usr/share/icons/GanOS-Obsidian/scalable/apps/ganos-controlllsss.svg" ]] || fail "Missing ganos-controlllsss.svg"
grep -q 'scalable/apps' config/includes.chroot/usr/share/icons/GanOS-Obsidian/index.theme || fail "scalable/apps missing in GanOS-Obsidian index.theme"
grep -q 'qml6-module-org-kde-plasma-plasma5support' editions/user/package-lists/ganos-user-desktop.list.chroot || fail "qml6-module-org-kde-plasma-plasma5support missing in user package list"

# Validate ganos-control-helper live status JSON schema and graceful unavailable-hardware handling
CTRL_JSON="$(python3 editions/user/includes.chroot/usr/libexec/ganos-control-helper status)"
python3 - "${CTRL_JSON}" <<'PY'
import json, sys
data = json.loads(sys.argv[1])
required = ("wifi", "bluetooth", "volume", "brightness", "nightLight", "power", "appearance", "display")
for key in required:
    assert key in data, f"Missing key '{key}' in ganos-control-helper status"
    assert isinstance(data[key], dict), f"Key '{key}' must be a dict"
assert isinstance(data["wifi"].get("available"), bool)
assert isinstance(data["bluetooth"].get("available"), bool)
assert isinstance(data["volume"].get("available"), bool)
assert isinstance(data["brightness"].get("available"), bool)
assert isinstance(data["nightLight"].get("available"), bool)
assert isinstance(data["power"].get("hasBattery"), bool)
print("ganos-control-helper status JSON schema OK:", ", ".join(required))
PY

# Verify Starter Xfce dedicated wallpaper & Beta 2 release stage strings
[[ -s "editions/starter/includes.chroot/usr/share/wallpapers/GanOS-Starter-Xfce/contents/images/1920x1080.png" ]] || fail "Missing GanOS-Starter-Xfce wallpaper"
grep -q 'GanOS-Starter-Xfce' editions/starter/hooks/normal/0300-ganos-starter-setup.hook.chroot || fail "Starter hook not using GanOS-Starter-Xfce"
grep -q 'GanOS-Obsidian-NoBranding' editions/legacy/hooks/normal/0300-ganos-legacy-setup.hook.chroot || fail "Legacy hook should use GanOS-Obsidian-NoBranding"
grep -q 'GANOS_RELEASE_STAGE="Beta 2"' config/hooks/normal/0100-ganos-branding.hook.chroot || fail "Branding hook not set to Beta 2"
[[ -s "docs/GANOS_CONTROLLLSSS.md" ]] || fail "Missing docs/GANOS_CONTROLLLSSS.md"
ok "GanOS CONTROLLLSSS plasmoid, control helper, Starter Xfce wallpaper & Beta 2 stage verified"

echo ""
echo "=== 10. GanOS Beta 2 Suite (.ganupd, Recovery, Updater, Compatibility, Migration & Inspector) ==="
# Desktop launchers, SVG icons, Polkit & Ed25519 release public key
for app in ganos-updater ganos-compatibility-center ganos-migration-tool ganos-system-inspector; do
    [[ -s "editions/user/includes.chroot/usr/share/applications/${app}.desktop" ]] || fail "Missing launcher ${app}.desktop"
done
for ic in ganos-updater ganos-compatibility ganos-migration ganos-inspector; do
    [[ -s "config/includes.chroot/usr/share/icons/GanOS-Obsidian/scalable/apps/${ic}.svg" ]] || fail "Missing icon ${ic}.svg"
done
[[ -s "config/includes.chroot/etc/ganos/keys/ganos-release.pub" ]] || fail "Missing Ed25519 release public key"
[[ -s "editions/user/includes.chroot/usr/share/polkit-1/actions/org.ganos.updater.policy" ]] || fail "Missing Updater Polkit policy"
[[ -s "config/includes.chroot/usr/lib/systemd/system/ganos-recovery.target" ]] || fail "Missing ganos-recovery.target"
[[ -s "config/includes.chroot/usr/lib/systemd/system/ganos-recovery.service" ]] || fail "Missing ganos-recovery.service"

# Verify all 6 required Recovery sections
REC_OUT="$(python3 config/includes.chroot/usr/sbin/ganos-recovery --list-sections)"
for sec in "System Repair" "System Restore" "Boot Repair" "Update Recovery" "Utilities" "Terminals"; do
    grep -q "${sec}" <<<"${REC_OUT}" || fail "Missing Recovery section: ${sec}"
done

# End-to-end .ganupd naming, Ed25519 signing, tamper rejection, recovery apply & rollback test
python3 - <<'PY'
import os, pathlib, subprocess, sys, tempfile
sys.path.insert(0, "config/includes.chroot/usr/lib")
from ganos.ganupd import (
    parse_ganupd_filename, format_ganupd_filename, verify_package,
    stage_for_recovery, apply_in_recovery, restore_rollback, list_rollbacks, load_history
)

assert parse_ganupd_filename("ganos-27_1_0-x86_64-update.ganupd").version_str == "27.1.0"
assert parse_ganupd_filename("ganos-27_1_0-aarch64-update.ganupd").arch == "aarch64"
assert parse_ganupd_filename("ganos-27_1_0-i386-update.ganupd").arch == "i386"
assert parse_ganupd_filename("ganos-27.1.0-x86_64-update.ganupd") is None
assert parse_ganupd_filename("ganos-27_1_0-riscv64-update.ganupd") is None
assert format_ganupd_filename(27, 1, 0, "x86_64") == "ganos-27_1_0-x86_64-update.ganupd"

with tempfile.TemporaryDirectory(prefix="ganos-b2-test-") as td:
    tp = pathlib.Path(td)
    priv = tp / "test.key"
    pub = tp / "test.pub"
    subprocess.run(["openssl", "genpkey", "-algorithm", "ED25519", "-out", str(priv)], check=True)
    subprocess.run(["openssl", "pkey", "-in", str(priv), "-pubout", "-out", str(pub)], check=True)

    payload = tp / "payload"
    (payload / "etc").mkdir(parents=True)
    (payload / "etc" / "ganos-test-marker").write_text("UPDATED-27.1.0\n", encoding="utf-8")

    out_dir = tp / "out"
    subprocess.run([
        "python3", "config/includes.chroot/usr/bin/ganos-pack-update",
        "--version", "27.1.0", "--arch", "x86_64",
        "--payload-dir", str(payload), "--privkey", str(priv), "--out-dir", str(out_dir)
    ], check=True, stdout=subprocess.DEVNULL)

    pkg = out_dir / "ganos-27_1_0-x86_64-update.ganupd"
    vr = verify_package(pkg, pubkey_path=pub, target_arch="x86_64")
    assert vr.valid, f"Valid package failed verification: {vr.errors}"

    # Verify wrong-key / tampered package is strictly REJECTED
    wrong_vr = verify_package(pkg, pubkey_path=pathlib.Path("config/includes.chroot/etc/ganos/keys/ganos-release.pub"), target_arch="x86_64")
    assert not wrong_vr.valid, "Package signed with wrong key MUST be rejected!"

    # Test staging, recovery application into mock rootfs, and rollback
    mock_root = tp / "root"
    (mock_root / "etc").mkdir(parents=True)
    (mock_root / "etc" / "ganos-test-marker").write_text("ORIGINAL-27.0.0\n", encoding="utf-8")
    state_dir = tp / "state"
    grub_cfg = tp / "grub" / "ganos-recovery-cmd.cfg"
    grub_cfg.parent.mkdir(parents=True)

    ok_s, msg_s, staged_p = stage_for_recovery(pkg, pubkey_path=pub, state_dir=state_dir, grub_cfg_path=grub_cfg, set_grub_reboot=False)
    assert ok_s and staged_p.exists() and "--update-" in grub_cfg.read_text(encoding="utf-8")

    ok_a, msg_a = apply_in_recovery(staged_p, root_dir=mock_root, pubkey_path=pub, state_dir=state_dir, grub_cfg_path=grub_cfg)
    assert ok_a, msg_a
    assert (mock_root / "etc" / "ganos-test-marker").read_text(encoding="utf-8") == "UPDATED-27.1.0\n"
    assert not grub_cfg.exists(), "One-shot GRUB trigger must be cleared after apply"

    rbs = list_rollbacks(state_dir)
    assert len(rbs) == 1
    ok_r, msg_r = restore_rollback(rbs[0]["timestamp"], root_dir=mock_root, state_dir=state_dir)
    assert ok_r and (mock_root / "etc" / "ganos-test-marker").read_text(encoding="utf-8") == "ORIGINAL-27.0.0\n"
    assert len(load_history(state_dir)) >= 3
print(".ganupd naming, Ed25519 signature, rejection, recovery apply & rollback OK")
PY

# Test Compatibility Center CLI JSON
COMPAT_JSON="$(python3 editions/user/includes.chroot/usr/bin/ganos-compatibility-center --json)"
grep -q '"Compatible"' <<<"${COMPAT_JSON}" || fail "Compatibility Center JSON output"

# Test Migration Tool safe read-only migration & SSH permission preservation
python3 - <<'PY'
import os, pathlib, stat, subprocess, tempfile
with tempfile.TemporaryDirectory(prefix="ganos-mig-") as td:
    tp = pathlib.Path(td)
    src = tp / "old_home"
    dst = tp / "new_home"
    (src / "Documents").mkdir(parents=True)
    (src / ".ssh").mkdir(parents=True)
    (src / "Documents" / "notes.txt").write_text("hello ganos\n", encoding="utf-8")
    (src / ".ssh" / "id_ed25519").write_text("DUMMY_KEY\n", encoding="utf-8")
    os.chmod(src / ".ssh" / "id_ed25519", 0o600)
    dst.mkdir()
    subprocess.run([
        "python3", "editions/user/includes.chroot/usr/bin/ganos-migration-tool",
        "--migrate", str(src), str(dst), "--categories", "Documents,SSH Keys & Config"
    ], check=True, stdout=subprocess.DEVNULL)
    assert (dst / "Documents" / "notes.txt").read_text(encoding="utf-8") == "hello ganos\n"
    assert (src / "Documents" / "notes.txt").exists(), "Source file must NEVER be deleted!"
    assert stat.S_IMODE((dst / ".ssh").stat().st_mode) == 0o700
    assert stat.S_IMODE((dst / ".ssh" / "id_ed25519").stat().st_mode) == 0o600
print("Migration Tool safe copy & permission preservation OK")
PY

# Test System Inspector privacy redaction engine
python3 - <<'PY'
import importlib.machinery, importlib.util
loader = importlib.machinery.SourceFileLoader("gsi", "editions/user/includes.chroot/usr/bin/ganos-system-inspector")
spec = importlib.util.spec_from_loader(loader.name, loader)
mod = importlib.util.module_from_spec(spec)
loader.exec_module(mod)
sample = (
    "password=SuperSecret123\n"
    "Authorization: Bearer abcdef1234567890TOKEN\n"
    "token=ghp_1234567890abcdefghijklmnopqrstuv\n"
    "-----BEGIN OPENSSH PRIVATE KEY-----\nSECRETKEYDATA\n-----END OPENSSH PRIVATE KEY-----\n"
    "ip=192.168.1.42 mac=aa:bb:cc:dd:ee:ff\n"
)
redacted = mod.redact_text(sample, redact_network=True, redact_username=True)
for forbidden in ("SuperSecret123", "abcdef1234567890TOKEN", "ghp_1234567890", "SECRETKEYDATA", "192.168.1.42", "aa:bb:cc:dd:ee:ff"):
    assert forbidden not in redacted, f"Secret leaked in redacted output: {forbidden}"
print("System Inspector privacy redaction engine OK")
PY

ok "GanOS Beta 2 suite (.ganupd, Recovery, Updater, Compatibility, Migration & System Inspector) verified"

echo ""
echo "ALL ${PASS} AUTOMATED VERIFICATION SUITES PASSED!"
