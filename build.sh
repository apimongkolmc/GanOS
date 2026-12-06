#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
#
# GanOS End-to-End Live ISO Build Script
# 1. Compiles KDE Plasma Setup (Fedora-style Post-Install OOBE) into config/packages.chroot/*.deb
# 2. Runs Debian live-build (natively on Debian Forky or inside a privileged debian:forky container)
# 3. Collects the bootable Hybrid UEFI/BIOS ISO + SHA-256 checksum into dist/

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${REPO_ROOT}"

GANOS_VERSION="${GANOS_VERSION:-27-obsidian}"
ARCH="${ARCH:-x86_64}"
ISO_BASENAME="${ISO_BASENAME:-ganos-${GANOS_VERSION}-${ARCH}.iso}"
OUT_DIR="${OUT_DIR:-${REPO_ROOT}/dist}"
USE_DOCKER=0

for arg in "$@"; do
    case "${arg}" in
        --docker) USE_DOCKER=1 ;;
        --native) USE_DOCKER=0 ;;
    esac
done

if [[ "${USE_DOCKER}" == "0" && "${IN_GANOS_ISO_CONTAINER:-0}" != "1" ]]; then
    if [[ -f /etc/os-release ]]; then
        . /etc/os-release
        if [[ "${ID:-}" != "debian" ]] || [[ "${VERSION_CODENAME:-}" != "forky" && "${VERSION_CODENAME:-}" != "sid" ]]; then
            if command -v docker >/dev/null 2>&1; then
                USE_DOCKER=1
            fi
        fi
    fi
fi

# Step 1: Ensure KDE Plasma Setup OOBE .deb is staged in config/packages.chroot/
if ! compgen -G "${REPO_ROOT}/config/packages.chroot/plasma-setup_*.deb" >/dev/null; then
    echo "[GanOS] Step 1/3: Compiling KDE Plasma Setup OOBE .deb package..."
    "${REPO_ROOT}/scripts/build-plasma-setup-deb.sh"
else
    echo "[GanOS] Step 1/3: Found prebuilt KDE Plasma Setup .deb in config/packages.chroot/"
fi

# Step 2: Run live-build inside reproducible debian:forky builder container if needed
if [[ "${USE_DOCKER}" == "1" ]]; then
    echo "[GanOS] Step 2/3: Building GanOS Live ISO inside privileged debian:forky container..."
    docker build -t ganos-iso-builder -f "${REPO_ROOT}/Dockerfile.builder" "${REPO_ROOT}"
    docker run --rm --privileged \
        -e IN_GANOS_ISO_CONTAINER=1 \
        -e GANOS_VERSION="${GANOS_VERSION}" \
        -e ARCH="${ARCH}" \
        -e ISO_BASENAME="${ISO_BASENAME}" \
        -v "${REPO_ROOT}:/workspace" \
        -w /workspace \
        ganos-iso-builder \
        bash /workspace/build.sh --native
    exit 0
fi

if [[ "$(id -u)" -ne 0 ]]; then
    echo "[GanOS] Error: live-build requires root privileges (run with sudo or --docker)." >&2
    exit 1
fi

echo "[GanOS] Step 2/3: Configuring and building Debian Live ISO via live-build..."
chmod +x auto/config auto/build auto/clean \
         config/hooks/normal/* \
         config/includes.chroot/usr/bin/* \
         config/includes.chroot/usr/libexec/* \
         config/includes.chroot/etc/grub.d/* \
         config/includes.chroot/etc/initramfs-tools/hooks/* \
         config/includes.chroot/etc/initramfs-tools/scripts/init-top/*

lb clean
lb config
lb build

ISO_CANDIDATE="$(ls -1 ganos-27-obsidian-*.hybrid.iso ganos-live-*.hybrid.iso live-image-*.hybrid.iso *.iso 2>/dev/null | head -n 1 || true)"
if [[ -z "${ISO_CANDIDATE}" || ! -f "${ISO_CANDIDATE}" ]]; then
    echo "[GanOS] Error: ISO build finished without producing an .iso artifact." >&2
    exit 1
fi

mkdir -p "${OUT_DIR}"
FINAL_ISO="${OUT_DIR}/${ISO_BASENAME}"
mv -f "${ISO_CANDIDATE}" "${FINAL_ISO}"
(
    cd "${OUT_DIR}"
    sha256sum "$(basename "${FINAL_ISO}")" > "$(basename "${FINAL_ISO}").sha256"
)

echo "[GanOS] Step 3/3: Success! Bootable Live ISO ready:"
echo "  ISO:    ${FINAL_ISO}"
echo "  SHA256: ${FINAL_ISO}.sha256"
