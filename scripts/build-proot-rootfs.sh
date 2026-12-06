#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Builds a clean, lightweight GanOS 27.0.0 Obsidian PRoot userspace rootfs (.tar.zst).
# NOTE: PRoot is a userspace environment, NOT bare-metal boot support.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GANOS_VERSION="${GANOS_VERSION:-27.0.0-alpha2}"
DEB_ARCH="amd64"
OUT_DIR="${OUT_DIR:-${REPO_ROOT}/dist}"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --arch) DEB_ARCH="${2:?missing arch}"; shift 2 ;;
        --arch=*) DEB_ARCH="${1#*=}"; shift ;;
        *) echo "Unknown arg: $1" >&2; exit 2 ;;
    esac
done

case "${DEB_ARCH}" in
    amd64) ARCH_LABEL="x86_64" ;;
    arm64) ARCH_LABEL="aarch64" ;;
    *) echo "Unsupported Debian arch '${DEB_ARCH}' (use amd64 or arm64)." >&2; exit 2 ;;
esac

if [[ "${IN_GANOS_PROOT_CONTAINER:-0}" != "1" ]]; then
    docker build -t ganos-iso-builder -f "${REPO_ROOT}/Dockerfile.builder" "${REPO_ROOT}"
    docker run --rm --privileged \
        -e IN_GANOS_PROOT_CONTAINER=1 \
        -e GANOS_VERSION="${GANOS_VERSION}" \
        -v "${REPO_ROOT}:/workspace" \
        -w /workspace \
        ganos-iso-builder \
        bash /workspace/scripts/build-proot-rootfs.sh --arch "${DEB_ARCH}"
    exit 0
fi

WORK="$(mktemp -d)"
trap 'rm -rf "${WORK}"' EXIT
ROOTFS="${WORK}/rootfs"

echo "[GanOS PRoot] Bootstrapping Debian 14 Forky (${DEB_ARCH}) userspace rootfs..."
debootstrap --arch="${DEB_ARCH}" --variant=minbase \
    --include=ca-certificates,zsh,zsh-syntax-highlighting,zsh-autosuggestions,tmux,fzf,fastfetch,nano,vim,curl,wget,git,python3,sudo,locales \
    forky "${ROOTFS}" http://deb.debian.org/debian/

# Overlay GanOS Terminal & Branding
mkdir -p "${ROOTFS}/etc/ganos" "${ROOTFS}/etc/zsh/zshrc.d" "${ROOTFS}/etc/profile.d" "${ROOTFS}/usr/bin" "${ROOTFS}/usr/libexec" "${ROOTFS}/etc/xdg/fastfetch"
cp -a "${REPO_ROOT}/config/includes.chroot/etc/ganos/gterm.conf" "${ROOTFS}/etc/ganos/"
cp -a "${REPO_ROOT}/config/includes.chroot/usr/bin/gterm" "${ROOTFS}/usr/bin/"
cp -a "${REPO_ROOT}/config/includes.chroot/usr/libexec/ganos-term-welcome" "${ROOTFS}/usr/libexec/"
cp -a "${REPO_ROOT}/config/includes.chroot/etc/zsh/zshrc.d/90-ganos-terminal.zsh" "${ROOTFS}/etc/zsh/zshrc.d/"
cp -a "${REPO_ROOT}/config/includes.chroot/etc/profile.d/90-ganos-terminal.sh" "${ROOTFS}/etc/profile.d/"
cp -a "${REPO_ROOT}/config/includes.chroot/etc/tmux.conf" "${ROOTFS}/etc/"
cp -a "${REPO_ROOT}/config/includes.chroot/etc/xdg/fastfetch/config.jsonc" "${ROOTFS}/etc/xdg/fastfetch/"
mkdir -p "${ROOTFS}/etc/skel" "${ROOTFS}/root"
cp -a "${REPO_ROOT}/config/includes.chroot/etc/skel/.zshrc" "${ROOTFS}/etc/skel/.zshrc"
cp -a "${REPO_ROOT}/config/includes.chroot/etc/skel/.zshrc" "${ROOTFS}/root/.zshrc"
chmod 0755 "${ROOTFS}/usr/bin/gterm" "${ROOTFS}/usr/libexec/ganos-term-welcome"

cat > "${ROOTFS}/usr/lib/os-release" <<EOF
PRETTY_NAME="GanOS 27.0.0 Obsidian (PRoot Userspace — Pre-Release)"
NAME="GanOS"
GANOS_FULL_NAME="MCrganManOS"
VERSION_ID="27.0.0"
VERSION="27.0.0 (Obsidian)"
VERSION_CODENAME=obsidian
DEBIAN_CODENAME=forky
GANOS_STATUS="Pre-Release"
VARIANT="PRoot Userspace"
VARIANT_ID=proot
ID=ganos
ID_LIKE=debian
HOME_URL="https://github.com/apimongkolmc/GanOS"
EOF
ln -sf /usr/lib/os-release "${ROOTFS}/etc/os-release"

if [[ -f "${ROOTFS}/etc/zsh/zshrc" ]]; then
    cat >> "${ROOTFS}/etc/zsh/zshrc" <<'EOF'

# GanOS 27.0.0 Obsidian — Load modular GanOS Terminal hooks
if [ -d /etc/zsh/zshrc.d ]; then
    for _gz in /etc/zsh/zshrc.d/*.zsh; do
        [ -r "$_gz" ] && . "$_gz"
    done
    unset _gz
fi
EOF
fi

rm -rf "${ROOTFS}/var/cache/apt/archives/"*.deb "${ROOTFS}/var/lib/apt/lists/"*

mkdir -p "${OUT_DIR}"
TAR_OUT="${OUT_DIR}/ganos-${GANOS_VERSION}-proot-${ARCH_LABEL}.tar.zst"
tar -C "${ROOTFS}" -cf - . | zstd -T0 -9 -o "${TAR_OUT}"
zstd -t "${TAR_OUT}"
(
    cd "${OUT_DIR}"
    sha256sum "$(basename "${TAR_OUT}")" > "$(basename "${TAR_OUT}").sha256"
)

echo "[GanOS PRoot] Built PRoot userspace archive: ${TAR_OUT}"
