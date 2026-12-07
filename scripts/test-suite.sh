#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# GanOS 27.0.0 Obsidian (Alpha 3) — Comprehensive Automated Verification Suite
# Validates all 7 editions, official branding, launcher icons, Fastfetch/Neofetch ASCII,
# Alpha 3 UEFI/BIOS Plymouth themes, Agnes Tachyon sound modes, exact disclaimer,
# gterm, Gan-Cinst, Gan-Pi-Inst, Gan-NEXT-Inst, OOBE x64/ARM64 rules & CI YAML.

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
    editions/next/build-next-iso.sh \
    proot/start-ganos-proot.sh \
    scripts/build-proot-rootfs.sh \
    scripts/test-qemu.sh \
    scripts/test-suite.sh; do
    bash -n "$f" || fail "Bash syntax failed: $f"
done
ok "Bash scripts pass syntax check"

for f in \
    config/includes.chroot/usr/bin/gterm \
    config/includes.chroot/usr/libexec/ganos-term-welcome \
    editions/server/includes.chroot/usr/sbin/gan-cinst \
    editions/raspberry-pi/usr/sbin/gan-pi-inst \
    editions/next/usr/sbin/gan-next-inst \
    editions/user/includes.chroot/usr/bin/ganos-wallpaper \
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
    list(root.glob("editions/user/includes.chroot/usr/share/wallpapers/*/metadata.json"))
    + list(root.glob("editions/user/includes.chroot/usr/share/plasma/look-and-feel/*/metadata.json"))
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
echo "=== 5. All 7 Editions Installers Validation (Gan-Cinst, Gan-Pi-Inst, Gan-NEXT-Inst, Legacy, Starter) ==="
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

OUT_NEXT="$(python3 editions/next/usr/sbin/gan-next-inst --dry-run --yes --disk /dev/vda --hostname ganos-next --username mcrganman --gpu amd)"
grep -q "Hyprland + Caelestia Shell" <<<"${OUT_NEXT}" || fail "gan-next-inst dry-run"
grep -q "vulkan-radeon" <<<"${OUT_NEXT}" || fail "gan-next-inst GPU driver selection"

# Legacy must NOT have plasma-setup OOBE and MUST configure users in Calamares
grep -q '^  - users$' editions/legacy/includes.chroot/etc/calamares/settings.conf || fail "Legacy users step missing"
! grep -q 'ganos-oobe' editions/legacy/includes.chroot/etc/calamares/settings.conf || fail "Legacy must have NO OOBE"
# Starter must have lean Xfce and NO OOBE
grep -q 'xfce4-session' editions/starter/package-lists/ganos-starter.list.chroot || fail "Starter Xfce missing"
! grep -q 'ganos-oobe' editions/starter/includes.chroot/etc/calamares/settings.conf || fail "Starter must not run Plasma OOBE"
ok "Server, Raspberry Pi, NEXT (Arch), Legacy (Debian 12), and Starter (Xfce) installers verified"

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
grep -q 'Boot into GanOS Recovery (Needs USB recovery drive)' config/includes.chroot/etc/grub.d/09_ganos_menu || fail "GRUB USB Recovery entry"
ok "All GanOS 27.0.0 Obsidian Alpha 3 specification assertions passed"

echo ""
echo "ALL ${PASS} AUTOMATED VERIFICATION SUITES PASSED!"
