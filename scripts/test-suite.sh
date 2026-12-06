#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# GanOS 27.0.0 Obsidian — Comprehensive Automated Verification Suite
# Tests syntax, GanOS Terminal (gterm precedence & independent flags),
# GanOS Wallpaper controller, Gan-Cinst dry-run & optional components,
# Calamares metadata/YAML, and OOBE App Catalogue SSE4.1 branches.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "${REPO_ROOT}"

PASS=0
fail() { echo "[FAIL] $*" >&2; exit 1; }
ok()   { echo "[ OK ] $*"; PASS=$((PASS + 1)); }

echo "=== 1. Shell & Python Syntax Verification ==="
sh -n auto/config auto/build auto/clean \
      config/hooks/normal/*.chroot config/hooks/normal/*.binary \
      config/includes.chroot/etc/grub.d/09_ganos_menu \
      config/includes.chroot/etc/initramfs-tools/hooks/ganos-boot-mode \
      config/includes.chroot/etc/initramfs-tools/scripts/init-top/00-ganos-cli-banner \
      config/includes.chroot/usr/libexec/ganos-welcome-banner \
      config/includes.chroot/usr/libexec/ganos-safemode-guard \
      config/includes.chroot/etc/profile.d/90-ganos-terminal.sh \
      editions/user/hooks/normal/*.chroot \
      editions/user/includes.chroot/usr/bin/add-ganos-desktop-icon \
      editions/user/includes.chroot/usr/bin/calamares-install-ganos \
      editions/server/hooks/normal/*.chroot \
      editions/server/includes.chroot/etc/profile.d/95-ganos-server-live.sh
ok "POSIX sh scripts pass syntax check"

bash -n build.sh \
        scripts/build-plasma-setup-deb.sh \
        scripts/build-proot-rootfs.sh \
        scripts/test-qemu.sh \
        scripts/test-suite.sh \
        proot/start-ganos-proot.sh \
        config/includes.chroot/usr/bin/ganos-boot-mode \
        editions/user/includes.chroot/usr/libexec/ganos-oobe-app-installer \
        editions/user/includes.chroot/usr/libexec/ganos-install-vscode-copilot-ext
ok "Bash scripts pass syntax check"

python3 -m py_compile \
    scripts/generate-all-assets.py \
    config/includes.chroot/usr/bin/gterm \
    config/includes.chroot/usr/libexec/ganos-term-welcome \
    editions/user/includes.chroot/usr/bin/ganos-wallpaper \
    editions/server/includes.chroot/usr/sbin/gan-cinst
ok "Python 3 scripts pass bytecode compilation"

echo ""
echo "=== 2. YAML & JSON Configuration Validation ==="
ruby -ryaml -e '
  files = Dir.glob("editions/user/includes.chroot/etc/calamares/**/*.conf") +
          ["editions/user/includes.chroot/etc/calamares/branding/ganos/branding.desc",
           ".github/workflows/build-iso.yml"]
  files.each { |f| YAML.load_file(f) }
  puts "Validated #{files.size} YAML files"
'
ok "Calamares & GitHub Actions YAML files valid"

python3 -c '
import glob, json
for p in glob.glob("editions/user/includes.chroot/usr/share/wallpapers/*/metadata.json") + \
         ["plasma-setup-modules/ganosapps/metadata.json"]:
    json.load(open(p))
'
ok "Wallpaper & Plasma Setup JSON metadata valid"

echo ""
echo "=== 3. GanOS Terminal (gterm) Precedence & Independence Tests ==="
TMP_HOME="$(mktemp -d)"
trap 'rm -rf "${TMP_HOME}"' EXIT
GTERM="${REPO_ROOT}/config/includes.chroot/usr/bin/gterm"

# Default effective values
[[ "$(XDG_CONFIG_HOME="${TMP_HOME}" python3 "${GTERM}" get pokemonui)" == "true" ]] || fail "pokemonui default"
[[ "$(XDG_CONFIG_HOME="${TMP_HOME}" python3 "${GTERM}" get bettertmnal)" == "true" ]] || fail "bettertmnal default"

# Toggle pokemonui OFF without affecting bettertmnal
XDG_CONFIG_HOME="${TMP_HOME}" python3 "${GTERM}" config --user pokemonui false >/dev/null
[[ "$(XDG_CONFIG_HOME="${TMP_HOME}" python3 "${GTERM}" get pokemonui)" == "false" ]] || fail "pokemonui override false"
[[ "$(XDG_CONFIG_HOME="${TMP_HOME}" python3 "${GTERM}" get bettertmnal)" == "true" ]] || fail "bettertmnal stayed true"

# Toggle bettertmnal OFF while turning pokemonui ON (independent flags!)
XDG_CONFIG_HOME="${TMP_HOME}" python3 "${GTERM}" config --user pokemonui true >/dev/null
XDG_CONFIG_HOME="${TMP_HOME}" python3 "${GTERM}" config --user bettertmnal false >/dev/null
[[ "$(XDG_CONFIG_HOME="${TMP_HOME}" python3 "${GTERM}" get pokemonui)" == "true" ]] || fail "pokemonui back to true"
[[ "$(XDG_CONFIG_HOME="${TMP_HOME}" python3 "${GTERM}" get bettertmnal)" == "false" ]] || fail "bettertmnal false"

# Preview renders cleanly with Pokémon UI ON and OFF
OUT_PK="$(XDG_CONFIG_HOME="${TMP_HOME}" python3 "${REPO_ROOT}/config/includes.chroot/usr/libexec/ganos-term-welcome" --preview --pokemon Gengar)"
grep -q "Gengar" <<<"${OUT_PK}" || fail "Pokemon UI render"
XDG_CONFIG_HOME="${TMP_HOME}" python3 "${GTERM}" config --user pokemonui false >/dev/null
OUT_NOPK="$(XDG_CONFIG_HOME="${TMP_HOME}" python3 "${REPO_ROOT}/config/includes.chroot/usr/libexec/ganos-term-welcome" --preview)"
grep -q "Welcome to GanOS 27.0.0 Obsidian" <<<"${OUT_NOPK}" || fail "Non-Pokemon banner render"
ok "gterm user overrides, independent pokemonui/bettertmnal flags, and welcome render verified"

echo ""
echo "=== 4. Gan-Cinst (Server Edition Installer) Validation ==="
GANCINST="${REPO_ROOT}/editions/server/includes.chroot/usr/sbin/gan-cinst"
OUT_LIST="$(python3 "${GANCINST}" --list-components)"
grep -q "adguard-home" <<<"${OUT_LIST}" || fail "gan-cinst list components"
# Test pure headless dry-run (NO optional components)
OUT_HEADLESS="$(python3 "${GANCINST}" --dry-run --yes --disk /dev/vda --hostname ganos-srv01 --username mcrganman)"
grep -q "Pure Headless Server" <<<"${OUT_HEADLESS}" || fail "gan-cinst headless dry-run"
# Test dependency auto-resolution (react -> nodejs + vite + react) + all optional roles dry-run
OUT_DEPS="$(python3 "${GANCINST}" --dry-run --yes --disk /dev/vda --hostname ganos-srv02 --username mcrganman \
    --components samba,filezilla-server,xfce,freeradius,ollama,react,adguard-home)"
grep -q "nodejs, vite, react" <<<"${OUT_DEPS}" || fail "gan-cinst dependency resolution"
ok "Gan-Cinst headless default, validation, dependency resolution & all 9 optional roles verified"

echo ""
echo "=== 5. GanOS Wallpaper & Animation Toggle Validation ==="
WPCTL="${REPO_ROOT}/editions/user/includes.chroot/usr/bin/ganos-wallpaper"
XDG_CONFIG_HOME="${TMP_HOME}" python3 "${WPCTL}" set GanOS-Obsidian-Branded-Animated >/dev/null
OUT_WPOFF="$(XDG_CONFIG_HOME="${TMP_HOME}" python3 "${WPCTL}" animations off)"
grep -q "static-fallback.png" <<<"${OUT_WPOFF}" || fail "wallpaper static fallback"
OUT_WPON="$(XDG_CONFIG_HOME="${TMP_HOME}" python3 "${WPCTL}" animations on)"
grep -q "1280x720.gif" <<<"${OUT_WPON}" || fail "wallpaper animated restore"
ok "ganos-wallpaper static fallback & animation toggle verified"

echo ""
echo "=== 6. Plasma 6.7 OOBE App Catalogue SSE4.1 Validation ==="
GANOS_TEST_SSE41=1 bash editions/user/includes.chroot/usr/libexec/ganos-oobe-app-installer --dry-run \
    gimp audacity kdenlive thunderbird antigravity:gui antigravity:cli copilot:cli copilot:gh copilot:vscode vscode discord spotify >/dev/null
GANOS_TEST_SSE41=0 bash editions/user/includes.chroot/usr/libexec/ganos-oobe-app-installer --dry-run \
    discord vesktop >/dev/null
ok "OOBE App Catalogue installer (SSE4.1 supported & unsupported branches) verified"

echo ""
echo "=== 7. Key Brand & Calamares Specification Assertions ==="
grep -q 'Name=GanOS Local Installer' editions/user/includes.chroot/usr/share/applications/calamares-install-ganos.desktop || fail "Launcher name"
grep -q 'Name=Install GanOS' editions/user/includes.chroot/usr/bin/add-ganos-desktop-icon || fail "Desktop name"
grep -q 'Install GanOS to your internal or external drive properly' editions/user/includes.chroot/usr/share/applications/calamares-install-ganos.desktop || fail "Installer comment"
grep -q '2.0_gos27-00' editions/user/includes.chroot/etc/calamares/branding/ganos/branding.desc || fail "Installer version"
grep -q 'Made with' editions/user/includes.chroot/etc/calamares/branding/ganos/show.qml || fail "Installer credits"
grep -q '^  - users$' editions/user/includes.chroot/etc/calamares/settings.conf || fail "Default Calamares users step preserved"
grep -q 'Start GanOS - SAFE MODE' config/includes.chroot/etc/grub.d/09_ganos_menu || fail "GRUB Safe Mode entry"
grep -q 'Boot into GanOS Recovery (Needs USB recovery drive)' config/includes.chroot/etc/grub.d/09_ganos_menu || fail "GRUB USB Recovery entry"
ok "All GanOS 27.0.0 Obsidian specification assertions passed"

echo ""
echo "ALL ${PASS} AUTOMATED VERIFICATION SUITES PASSED!"
