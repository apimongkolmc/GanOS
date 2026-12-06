#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
#
# GanOS 27.0.0 Obsidian (MCrganManOS) — Multi-Edition Live ISO Build Script
# Supports building:
#   --edition user    GanOS User Edition (KDE Plasma 6.7, Calamares, OOBE, Wallpapers, GanOS Terminal)
#   --edition server  GanOS Server Edition (Headless, SSH, Nano, Vim, Docker, Gan-Cinst, GanOS Terminal)
#   --edition all     Build both editions cleanly in isolated staging directories
#
# Compresses output ISOs with Zstandard (.iso.zst) and generates SHA-256 checksums.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${REPO_ROOT}"

GANOS_VERSION="${GANOS_VERSION:-27.0.0-alpha2}"
GANOS_EDITION="${GANOS_EDITION:-user}"
ARCH="${ARCH:-x86_64}"
OUT_DIR="${OUT_DIR:-${REPO_ROOT}/dist}"
COMPRESS_ZST="${COMPRESS_ZST:-1}"
ZST_LEVEL="${ZST_LEVEL:-9}"
USE_DOCKER=0
ISO_BASENAME_OVERRIDE="${ISO_BASENAME:-}"

while [[ $# -gt 0 ]]; do
    case "$1" in
        --docker) USE_DOCKER=1; shift ;;
        --native) USE_DOCKER=0; shift ;;
        --edition) GANOS_EDITION="${2:?missing edition}"; shift 2 ;;
        --edition=*) GANOS_EDITION="${1#*=}"; shift ;;
        --no-zst) COMPRESS_ZST=0; shift ;;
        --version) GANOS_VERSION="${2:?missing version}"; shift 2 ;;
        --version=*) GANOS_VERSION="${1#*=}"; shift ;;
        *) echo "Unknown option: $1" >&2; exit 2 ;;
    esac
done

if [[ "${GANOS_EDITION}" == "all" ]]; then
    for ed in user server; do
        EXTRA_FLAGS=()
        [[ "${USE_DOCKER}" == "1" ]] && EXTRA_FLAGS+=(--docker)
        [[ "${COMPRESS_ZST}" == "0" ]] && EXTRA_FLAGS+=(--no-zst)
        GANOS_VERSION="${GANOS_VERSION}" ARCH="${ARCH}" OUT_DIR="${OUT_DIR}" \
            "${REPO_ROOT}/build.sh" --edition "${ed}" "${EXTRA_FLAGS[@]}"
    done
    exit 0
fi

if [[ "${GANOS_EDITION}" != "user" && "${GANOS_EDITION}" != "server" ]]; then
    echo "[GanOS] Error: invalid edition '${GANOS_EDITION}'. Use 'user', 'server', or 'all'." >&2
    exit 2
fi

ISO_BASENAME="${ISO_BASENAME_OVERRIDE:-ganos-${GANOS_VERSION}-${GANOS_EDITION}-${ARCH}.iso}"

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

# Step 1 (User Edition only): Ensure KDE Plasma Setup OOBE .deb is compiled
if [[ "${GANOS_EDITION}" == "user" ]]; then
    if ! compgen -G "${REPO_ROOT}/config/packages.chroot/plasma-setup_*.deb" >/dev/null; then
        echo "[GanOS] Step 1/4: Compiling KDE Plasma Setup OOBE .deb package..."
        "${REPO_ROOT}/scripts/build-plasma-setup-deb.sh"
    else
        echo "[GanOS] Step 1/4: Reusing prebuilt KDE Plasma Setup .deb in config/packages.chroot/"
    fi
else
    echo "[GanOS] Step 1/4: Server Edition is strictly headless — skipping Plasma Setup compilation."
fi

# Step 2: Run inside reproducible debian:forky builder container when requested/needed
if [[ "${USE_DOCKER}" == "1" ]]; then
    echo "[GanOS] Step 2/4: Building GanOS ${GANOS_EDITION} Edition inside privileged debian:forky container..."
    docker build -t ganos-iso-builder -f "${REPO_ROOT}/Dockerfile.builder" "${REPO_ROOT}"
    docker run --rm --privileged \
        -e IN_GANOS_ISO_CONTAINER=1 \
        -e GANOS_VERSION="${GANOS_VERSION}" \
        -e GANOS_EDITION="${GANOS_EDITION}" \
        -e ARCH="${ARCH}" \
        -e ISO_BASENAME="${ISO_BASENAME}" \
        -e COMPRESS_ZST="${COMPRESS_ZST}" \
        -e ZST_LEVEL="${ZST_LEVEL}" \
        -v "${REPO_ROOT}:/workspace" \
        -w /workspace \
        ganos-iso-builder \
        bash /workspace/build.sh --native --edition "${GANOS_EDITION}"
    exit 0
fi

if [[ "$(id -u)" -ne 0 ]]; then
    echo "[GanOS] Error: live-build requires root privileges (run with sudo or --docker)." >&2
    exit 1
fi

# Step 3: Stage isolated per-edition live-build workspace (keeps git-tracked config/ clean!)
WORK_DIR="${REPO_ROOT}/work/${GANOS_EDITION}"
echo "[GanOS] Step 2/4: Staging isolated workspace in ${WORK_DIR}..."
mkdir -p "${WORK_DIR}"
rm -rf "${WORK_DIR}/config" "${WORK_DIR}/auto"
mkdir -p "${WORK_DIR}/config" "${WORK_DIR}/auto"

# Copy shared base config & auto scripts
cp -a "${REPO_ROOT}/auto/." "${WORK_DIR}/auto/"
cp -a "${REPO_ROOT}/config/." "${WORK_DIR}/config/"

# Remove User-only prebuilt plasma-setup .deb from Server staging
if [[ "${GANOS_EDITION}" == "server" ]]; then
    rm -f "${WORK_DIR}/config/packages.chroot/"plasma-setup_*.deb
fi

# Overlay edition-specific archives, package-lists, includes.chroot, and hooks
EDITION_DIR="${REPO_ROOT}/editions/${GANOS_EDITION}"
for sub in archives package-lists includes.chroot hooks; do
    if [[ -d "${EDITION_DIR}/${sub}" ]]; then
        mkdir -p "${WORK_DIR}/config/${sub}"
        cp -a "${EDITION_DIR}/${sub}/." "${WORK_DIR}/config/${sub}/"
    fi
done

cd "${WORK_DIR}"
chmod +x auto/config auto/build auto/clean
find config/hooks -type f -exec chmod +x {} + 2>/dev/null || true
find config/includes.chroot/usr/bin config/includes.chroot/usr/sbin config/includes.chroot/usr/libexec \
     config/includes.chroot/etc/grub.d config/includes.chroot/etc/initramfs-tools \
     -type f -exec chmod +x {} + 2>/dev/null || true

echo "[GanOS] Step 3/4: Running live-build for GanOS 27.0.0 Obsidian (${GANOS_EDITION} Edition)..."
export GANOS_EDITION
lb clean
lb config
lb build

ISO_CANDIDATE="$(ls -1 ganos-27-obsidian-*.hybrid.iso live-image-*.hybrid.iso *.iso 2>/dev/null | head -n 1 || true)"
if [[ -z "${ISO_CANDIDATE}" || ! -f "${ISO_CANDIDATE}" ]]; then
    echo "[GanOS] Error: live-build finished without producing an .iso artifact." >&2
    exit 1
fi

mkdir -p "${OUT_DIR}"
FINAL_ISO="${OUT_DIR}/${ISO_BASENAME}"
mv -f "${ISO_CANDIDATE}" "${FINAL_ISO}"

echo "[GanOS] Step 4/4: Generating SHA-256 checksums and Zstandard (.zst) distribution image..."
(
    cd "${OUT_DIR}"
    ISO_FILE="$(basename "${FINAL_ISO}")"
    sha256sum "${ISO_FILE}" > "${ISO_FILE}.sha256"
    if [[ "${COMPRESS_ZST}" == "1" ]]; then
        zstd -T0 "-${ZST_LEVEL}" -f "${ISO_FILE}" -o "${ISO_FILE}.zst"
        zstd -t "${ISO_FILE}.zst"
        sha256sum "${ISO_FILE}.zst" > "${ISO_FILE}.zst.sha256"
    fi
)

echo "[GanOS] Build complete (${GANOS_EDITION} Edition)!"
echo "  ISO:        ${FINAL_ISO}"
echo "  ISO SHA256: ${FINAL_ISO}.sha256"
if [[ "${COMPRESS_ZST}" == "1" ]]; then
    echo "  ZST:        ${FINAL_ISO}.zst"
    echo "  ZST SHA256: ${FINAL_ISO}.zst.sha256"
fi
