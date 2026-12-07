#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# GanOS 27.0.0 Obsidian — NEXT Edition (Arch Linux x86_64, Hyprland + Caelestia Shell) Live ISO Builder
# Builds a genuine Arch Linux Live ISO via official `mkarchiso` inside `archlinux:latest` Docker container,
# overlays GanOS NEXT branding, GanOS Terminal, Fastfetch/Neofetch, Obsidian wallpapers, Hyprland,
# Caelestia Shell setup script, and `gan-next-inst` CLI installer, then compresses to `.iso.zst` + `.sha256`.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
GANOS_VERSION="${GANOS_VERSION:-27.0.0-alpha3}"
OUT_DIR="${OUT_DIR:-${REPO_ROOT}/dist}"
ISO_BASENAME="ganos-${GANOS_VERSION}-next-x86_64.iso"

if [[ "${IN_GANOS_NEXT_CONTAINER:-0}" != "1" ]]; then
    echo "[GanOS NEXT] Launching official archlinux:latest container for mkarchiso build..."
    docker run --rm --privileged \
        -e IN_GANOS_NEXT_CONTAINER=1 \
        -e GANOS_VERSION="${GANOS_VERSION}" \
        -e OUT_DIR="/workspace/dist" \
        -v "${REPO_ROOT}:/workspace" \
        -w /workspace \
        archlinux:latest \
        bash /workspace/editions/next/build-next-iso.sh
    exit 0
fi

echo "[GanOS NEXT] Installing archiso & zstd in Arch build container..."
pacman -Sy --noconfirm --needed archiso zstd

WORK="$(mktemp -d /tmp/ganos-next-XXXXXX)"
PROFILE="${WORK}/profile"
BUILD_WORK="${WORK}/work"
BUILD_OUT="${WORK}/out"
trap 'rm -rf "${WORK}"' EXIT

cp -r /usr/share/archiso/configs/releng "${PROFILE}"

# Customize ArchISO profile identity for GanOS 27.0.0 Obsidian NEXT
sed -i 's|^iso_name=.*|iso_name="ganos-next"|' "${PROFILE}/profiledef.sh"
sed -i 's|^iso_label=.*|iso_label="GANOS_27_NEXT"|' "${PROFILE}/profiledef.sh"
sed -i 's|^iso_publisher=.*|iso_publisher="GanOS Project (MCrganManOS)"|' "${PROFILE}/profiledef.sh"
sed -i 's|^iso_application=.*|iso_application="GanOS 27.0.0 Obsidian NEXT (Arch Linux — Hyprland + Caelestia Shell)"|' "${PROFILE}/profiledef.sh"
sed -i "s|^iso_version=.*|iso_version=\"${GANOS_VERSION}\"|" "${PROFILE}/profiledef.sh"

# Replace grml-zsh-config with GanOS Terminal (Zsh + syntax-highlighting + autosuggestions + gterm)
sed -i '/^grml-zsh-config$/d' "${PROFILE}/packages.x86_64"

# Append Hyprland, GPU drivers, GanOS Terminal, Fastfetch & CLI installer packages
cat >> "${PROFILE}/packages.x86_64" <<'EOF'
hyprland
xdg-desktop-portal-hyprland
kitty
fish
zsh
zsh-syntax-highlighting
zsh-autosuggestions
tmux
fzf
fastfetch
git
python
pipewire
pipewire-pulse
wireplumber
networkmanager
mesa
vulkan-intel
vulkan-radeon
grub
efibootmgr
EOF

# Stage GanOS NEXT branding, ASCII art, Fastfetch, Neofetch, GanOS Terminal, Wallpapers & gan-next-inst
AI="${PROFILE}/airootfs"
mkdir -p \
    "${AI}/etc" \
    "${AI}/etc/ganos" \
    "${AI}/etc/xdg/fastfetch" \
    "${AI}/etc/neofetch" \
    "${AI}/etc/zsh/zshrc.d" \
    "${AI}/etc/profile.d" \
    "${AI}/etc/skel/.config/hypr" \
    "${AI}/root" \
    "${AI}/usr/bin" \
    "${AI}/usr/libexec" \
    "${AI}/usr/local/bin" \
    "${AI}/usr/share/ganos/ascii" \
    "${AI}/usr/share/pixmaps" \
    "${AI}/usr/share/wallpapers/GanOS-Obsidian-Branded/contents/images" \
    "${AI}/usr/share/grub/themes"

cp -a "${REPO_ROOT}/config/includes.chroot/etc/ganos/." "${AI}/etc/ganos/"
cp -a "${REPO_ROOT}/config/includes.chroot/etc/xdg/fastfetch/config.jsonc" "${AI}/etc/xdg/fastfetch/"
cp -a "${REPO_ROOT}/config/includes.chroot/etc/neofetch/config.conf" "${AI}/etc/neofetch/"
cp -a "${REPO_ROOT}/config/includes.chroot/etc/zsh/zshrc.d/90-ganos-terminal.zsh" "${AI}/etc/zsh/zshrc.d/"
cp -a "${REPO_ROOT}/config/includes.chroot/etc/profile.d/90-ganos-terminal.sh" "${AI}/etc/profile.d/"
cp -a "${REPO_ROOT}/config/includes.chroot/etc/skel/.zshrc" "${AI}/etc/ganos/skel.zshrc"
cp -a "${REPO_ROOT}/config/includes.chroot/etc/tmux.conf" "${AI}/etc/tmux.conf"
cp -a "${REPO_ROOT}/config/includes.chroot/usr/bin/gterm" "${AI}/usr/bin/gterm"
cp -a "${REPO_ROOT}/config/includes.chroot/usr/libexec/ganos-term-welcome" "${AI}/usr/libexec/ganos-term-welcome"
cp -a "${REPO_ROOT}/config/includes.chroot/usr/libexec/ganos-neofetch" "${AI}/usr/libexec/ganos-neofetch"
ln -sf /usr/libexec/ganos-neofetch "${AI}/usr/local/bin/neofetch"
cp -a "${REPO_ROOT}/config/includes.chroot/usr/share/ganos/ascii/." "${AI}/usr/share/ganos/ascii/"
cp -a "${REPO_ROOT}/config/includes.chroot/usr/share/pixmaps/ganos-logo.png" "${AI}/usr/share/pixmaps/ganos-logo.png"
cp -a "${REPO_ROOT}/config/includes.chroot/usr/share/grub/themes/ganos-obsidian" "${AI}/usr/share/grub/themes/"
cp -a "${REPO_ROOT}/editions/user/includes.chroot/usr/share/wallpapers/GanOS-Obsidian-Branded/contents/images/1920x1080.png" \
      "${AI}/usr/share/wallpapers/GanOS-Obsidian-Branded/contents/images/1920x1080.png"
cp -a "${REPO_ROOT}/editions/next/hypr/hyprland.conf" "${AI}/etc/skel/.config/hypr/hyprland.conf"
cp -a "${REPO_ROOT}/editions/next/usr/sbin/gan-next-inst" "${AI}/usr/bin/gan-next-inst"
chmod 0755 "${AI}/usr/bin/gan-next-inst" "${AI}/usr/bin/gterm" "${AI}/usr/libexec/ganos-term-welcome" "${AI}/usr/libexec/ganos-neofetch"

cat > "${AI}/etc/motd" <<'EOF'
GanOS 27.0.0 Obsidian — NEXT Edition (Arch Linux • Hyprland + Caelestia Shell)
GanOS and Debian GNU/Linux comes with ABSOLUTELY NO WARRANTY, to the extent permitted by applicable law

Run `gan-next-inst` to install GanOS NEXT to disk (compatible hardware GPU & DRM drivers required).
EOF

# Post-pacstrap customization (avoids file conflicts with Arch `filesystem` package on /usr/lib/os-release)
cat > "${AI}/root/customize_airootfs.sh" <<'EOF'
#!/usr/bin/env bash
set -euo pipefail

cat > /usr/lib/os-release <<'OSREL'
PRETTY_NAME="GanOS 27.0.0 Obsidian (NEXT — Arch Linux / Hyprland + Caelestia Shell)"
NAME="GanOS"
GANOS_FULL_NAME="MCrganManOS"
VERSION_ID="27.0.0"
VERSION="27.0.0 (Obsidian)"
VERSION_CODENAME=obsidian
GANOS_RELEASE_STAGE="Alpha 3"
GANOS_STATUS="Pre-Release"
GANOS_BASE="Arch Linux"
VARIANT="NEXT (Arch Linux / Hyprland + Caelestia Shell)"
VARIANT_ID=next
ID=ganos
ID_LIKE=arch
HOME_URL="https://github.com/apimongkolmc/GanOS"
LOGO=ganos-logo
OSREL
ln -sf /usr/lib/os-release /etc/os-release

# Install GanOS Terminal Zsh & Bash hooks post-pacstrap
if [[ -f /etc/ganos/skel.zshrc ]]; then
    cp -f /etc/ganos/skel.zshrc /etc/skel/.zshrc
    cp -f /etc/ganos/skel.zshrc /root/.zshrc
fi
mkdir -p /etc/zsh
if [[ ! -f /etc/zsh/zshrc ]] || ! grep -q "90-ganos-terminal.zsh" /etc/zsh/zshrc; then
    cat >> /etc/zsh/zshrc <<'ZSHRC'

# GanOS 27.0.0 Obsidian — Load modular GanOS Terminal hooks
if [ -d /etc/zsh/zshrc.d ]; then
    for _gz in /etc/zsh/zshrc.d/*.zsh; do
        [ -r "$_gz" ] && . "$_gz"
    done
    unset _gz
fi
ZSHRC
fi
if [[ -f /etc/bash.bashrc ]] && ! grep -q "90-ganos-terminal.sh" /etc/bash.bashrc; then
    printf '\n[ -r /etc/profile.d/90-ganos-terminal.sh ] && . /etc/profile.d/90-ganos-terminal.sh\n' >> /etc/bash.bashrc
fi
mkdir -p /etc/skel/.config/neofetch /root/.config/neofetch
if [[ -f /etc/neofetch/config.conf ]]; then
    cp -f /etc/neofetch/config.conf /etc/skel/.config/neofetch/config.conf
    cp -f /etc/neofetch/config.conf /root/.config/neofetch/config.conf
fi
EOF
chmod 0755 "${AI}/root/customize_airootfs.sh"

# Register executable file permissions inside archiso profiledef.sh
sed -i '/file_permissions=(/a \  ["/usr/bin/gan-next-inst"]="0:0:755"\n  ["/usr/bin/gterm"]="0:0:755"\n  ["/usr/libexec/ganos-term-welcome"]="0:0:755"\n  ["/usr/libexec/ganos-neofetch"]="0:0:755"' "${PROFILE}/profiledef.sh"

echo "[GanOS NEXT] Running mkarchiso..."
mkarchiso -v -w "${BUILD_WORK}" -o "${BUILD_OUT}" "${PROFILE}"

ISO_FOUND="$(ls -1 "${BUILD_OUT}"/*.iso | head -n 1)"
mkdir -p "${OUT_DIR}"
mv -f "${ISO_FOUND}" "${OUT_DIR}/${ISO_BASENAME}"
(
    cd "${OUT_DIR}"
    sha256sum "${ISO_BASENAME}" > "${ISO_BASENAME}.sha256"
    zstd -T0 -9 -f "${ISO_BASENAME}" -o "${ISO_BASENAME}.zst"
    zstd -t "${ISO_BASENAME}.zst"
    sha256sum "${ISO_BASENAME}.zst" > "${ISO_BASENAME}.zst.sha256"
)
echo "[GanOS NEXT] Built verified Arch ISO: ${OUT_DIR}/${ISO_BASENAME}.zst"
