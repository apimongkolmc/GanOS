#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
#
# GanOS 27.0.0 Obsidian (MCrganManOS) — Beta Unified 6-Edition Build Orchestrator
# Supported editions (--edition):
#   user-x64      (alias: user)   Debian 14 Forky, x86_64, KDE Plasma 6.7 + GanOS CONTROLLLSSS, Calamares + OOBE
#   user-arm64                    Debian 14 Forky, ARM64, KDE Plasma 6.7 + GanOS CONTROLLLSSS, Vesktop (no Spotify)
#   server-x64    (alias: server) Debian 14 Forky, x86_64, Headless default + Gan-Cinst
#   server-arm64                  Debian 14 Forky, ARM64, Headless default + Gan-Cinst
#   starter                       Debian 14 Forky, x86_64, Lightweight Xfce (zero bloat)
#   legacy                        Debian 12 Bookworm, older x86 (i386/amd64), no OOBE
#   raspberry-pi                  Debian 14 Forky, ARM64, raspi-firmware + gan-pi-inst (.img.zst)
#   all                           Build primary x86_64 editions cleanly
# (Note: GanOS NEXT was discontinued prior to GanOS 27.0.0 Beta.)
#
# Compresses all release images with Zstandard (.zst) and generates SHA-256 checksums.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${REPO_ROOT}"

GANOS_VERSION="${GANOS_VERSION:-27.0.0-beta1}"
GANOS_EDITION="${GANOS_EDITION:-user-x64}"
GANOS_LEGACY_ARCH="${GANOS_LEGACY_ARCH:-i386}"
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
        --legacy-arch) GANOS_LEGACY_ARCH="${2:?missing arch}"; shift 2 ;;
        --no-zst) COMPRESS_ZST=0; shift ;;
        --version) GANOS_VERSION="${2:?missing version}"; shift 2 ;;
        --version=*) GANOS_VERSION="${1#*=}"; shift ;;
        *) echo "Unknown option: $1" >&2; exit 2 ;;
    esac
done

# Normalize legacy aliases cleanly
case "${GANOS_EDITION}" in
    user) GANOS_EDITION="user-x64" ;;
    server) GANOS_EDITION="server-x64" ;;
    rpi) GANOS_EDITION="raspberry-pi" ;;
esac

if [[ "${GANOS_EDITION}" == "all" ]]; then
    for ed in user-x64 server-x64 starter legacy; do
        EXTRA_FLAGS=()
        [[ "${USE_DOCKER}" == "1" ]] && EXTRA_FLAGS+=(--docker)
        [[ "${COMPRESS_ZST}" == "0" ]] && EXTRA_FLAGS+=(--no-zst)
        GANOS_VERSION="${GANOS_VERSION}" OUT_DIR="${OUT_DIR}" \
            "${REPO_ROOT}/build.sh" --edition "${ed}" "${EXTRA_FLAGS[@]}"
    done
    exit 0
fi

# Discontinued edition guard
if [[ "${GANOS_EDITION}" == "next" ]]; then
    echo "[GanOS] Error: GanOS NEXT has been discontinued and is no longer built in GanOS 27.0.0 Beta." >&2
    echo "Supported editions: user-x64, user-arm64, server-x64, server-arm64, starter, legacy, raspberry-pi, all" >&2
    exit 2
fi

if [[ "${GANOS_EDITION}" == "raspberry-pi" ]]; then
    if [[ "${USE_DOCKER}" == "1" && "${IN_GANOS_ISO_CONTAINER:-0}" != "1" ]]; then
        docker build -t ganos-iso-builder -f "${REPO_ROOT}/Dockerfile.builder" "${REPO_ROOT}"
        exec docker run --rm --privileged \
            -e IN_GANOS_ISO_CONTAINER=1 \
            -e GANOS_VERSION="${GANOS_VERSION}" \
            -e OUT_DIR="/workspace/dist" \
            -v /dev:/dev \
            -v "${REPO_ROOT}:/workspace" \
            -w /workspace \
            ganos-iso-builder \
            bash /workspace/editions/raspberry-pi/build-rpi-image.sh
    fi
    exec env GANOS_VERSION="${GANOS_VERSION}" OUT_DIR="${OUT_DIR}" \
        bash "${REPO_ROOT}/editions/raspberry-pi/build-rpi-image.sh"
fi

# Determine Debian arch, container image & output filename
BUILDER_DOCKERFILE="${REPO_ROOT}/Dockerfile.builder"
BUILDER_TAG="ganos-iso-builder"
TARGET_DEB_ARCH="amd64"
ARCH_LABEL="x86_64"
BASE_OVERLAY="${GANOS_EDITION}"

case "${GANOS_EDITION}" in
    user-x64)
        BASE_OVERLAY="user"
        TARGET_DEB_ARCH="amd64"
        ARCH_LABEL="x86_64"
        ;;
    user-arm64)
        BASE_OVERLAY="user"
        TARGET_DEB_ARCH="arm64"
        ARCH_LABEL="arm64"
        ;;
    server-x64)
        BASE_OVERLAY="server"
        TARGET_DEB_ARCH="amd64"
        ARCH_LABEL="x86_64"
        ;;
    server-arm64)
        BASE_OVERLAY="server"
        TARGET_DEB_ARCH="arm64"
        ARCH_LABEL="arm64"
        ;;
    starter)
        BASE_OVERLAY="starter"
        TARGET_DEB_ARCH="amd64"
        ARCH_LABEL="x86_64"
        ;;
    legacy)
        BASE_OVERLAY="legacy"
        BUILDER_DOCKERFILE="${REPO_ROOT}/Dockerfile.builder.legacy"
        BUILDER_TAG="ganos-iso-builder-legacy"
        TARGET_DEB_ARCH="${GANOS_LEGACY_ARCH}"
        ARCH_LABEL="${GANOS_LEGACY_ARCH}"
        ;;
    *)
        echo "[GanOS] Error: invalid edition '${GANOS_EDITION}'." >&2
        echo "Valid editions: user-x64, user-arm64, server-x64, server-arm64, starter, legacy, raspberry-pi, all" >&2
        exit 2
        ;;
esac

ISO_BASENAME="${ISO_BASENAME_OVERRIDE:-ganos-${GANOS_VERSION}-${GANOS_EDITION}.iso}"
# Keep explicit arch suffix on starter & legacy for clarity
case "${GANOS_EDITION}" in
    starter|legacy)
        ISO_BASENAME="${ISO_BASENAME_OVERRIDE:-ganos-${GANOS_VERSION}-${GANOS_EDITION}-${ARCH_LABEL}.iso}"
        ;;
esac

if [[ "${USE_DOCKER}" == "0" && "${IN_GANOS_ISO_CONTAINER:-0}" != "1" ]]; then
    if [[ -f /etc/os-release ]]; then
        . /etc/os-release
        NEED_DIST="$( [[ "${GANOS_EDITION}" == "legacy" ]] && echo "bookworm" || echo "forky" )"
        if [[ "${ID:-}" != "debian" || "${VERSION_CODENAME:-}" != "${NEED_DIST}" ]]; then
            if command -v docker >/dev/null 2>&1; then
                USE_DOCKER=1
            fi
        fi
    fi
fi

# Step 1 (User x64 / User ARM64 only): Ensure KDE Plasma Setup OOBE .deb matches target architecture
if [[ "${GANOS_EDITION}" == "user-x64" || "${GANOS_EDITION}" == "user-arm64" ]]; then
    if ! compgen -G "${REPO_ROOT}/config/packages.chroot/plasma-setup_*_${TARGET_DEB_ARCH}.deb" >/dev/null; then
        echo "[GanOS] Step 1/4: Compiling KDE Plasma Setup OOBE .deb for ${TARGET_DEB_ARCH}..."
        "${REPO_ROOT}/scripts/build-plasma-setup-deb.sh"
    else
        echo "[GanOS] Step 1/4: Reusing prebuilt KDE Plasma Setup (${TARGET_DEB_ARCH}) .deb in config/packages.chroot/"
    fi
else
    echo "[GanOS] Step 1/4: ${GANOS_EDITION} does not use Plasma Setup OOBE — skipping compilation."
fi

# Step 2: Run inside reproducible Debian container when requested/needed
if [[ "${USE_DOCKER}" == "1" ]]; then
    echo "[GanOS] Step 2/4: Building GanOS ${GANOS_EDITION} inside privileged ${BUILDER_TAG} container..."
    docker build -t "${BUILDER_TAG}" -f "${BUILDER_DOCKERFILE}" "${REPO_ROOT}"
    docker run --rm --privileged \
        -e IN_GANOS_ISO_CONTAINER=1 \
        -e GANOS_VERSION="${GANOS_VERSION}" \
        -e GANOS_EDITION="${GANOS_EDITION}" \
        -e GANOS_LEGACY_ARCH="${GANOS_LEGACY_ARCH}" \
        -e ISO_BASENAME="${ISO_BASENAME}" \
        -e COMPRESS_ZST="${COMPRESS_ZST}" \
        -e ZST_LEVEL="${ZST_LEVEL}" \
        -v "${REPO_ROOT}:/workspace" \
        -w /workspace \
        "${BUILDER_TAG}" \
        bash /workspace/build.sh --native --edition "${GANOS_EDITION}" --legacy-arch "${GANOS_LEGACY_ARCH}"
    exit 0
fi

if [[ "$(id -u)" -ne 0 ]]; then
    echo "[GanOS] Error: live-build requires root privileges (run with sudo or --docker)." >&2
    exit 1
fi

# Step 3: Stage isolated per-edition live-build workspace (keeps git-tracked config/ spotless!)
WORK_DIR="${REPO_ROOT}/work/${GANOS_EDITION}"
echo "[GanOS] Step 2/4: Staging isolated workspace in ${WORK_DIR}..."
mkdir -p "${WORK_DIR}"
rm -rf "${WORK_DIR}/config" "${WORK_DIR}/auto"
mkdir -p "${WORK_DIR}/config" "${WORK_DIR}/auto"

cp -a "${REPO_ROOT}/auto/." "${WORK_DIR}/auto/"
cp -a "${REPO_ROOT}/config/." "${WORK_DIR}/config/"

# Keep only architecture-matching plasma-setup .deb on User editions; remove on all others
if [[ "${GANOS_EDITION}" == "user-x64" || "${GANOS_EDITION}" == "user-arm64" ]]; then
    find "${WORK_DIR}/config/packages.chroot" -maxdepth 1 -name 'plasma-setup_*.deb' ! -name "*_${TARGET_DEB_ARCH}.deb" -delete
else
    rm -f "${WORK_DIR}/config/packages.chroot/"plasma-setup_*.deb
fi

# Share Calamares GanOS Obsidian branding & Obsidian static wallpapers cleanly into starter & legacy
if [[ "${GANOS_EDITION}" == "starter" || "${GANOS_EDITION}" == "legacy" ]]; then
    mkdir -p "${WORK_DIR}/config/includes.chroot/etc/calamares" \
             "${WORK_DIR}/config/includes.chroot/usr/bin" \
             "${WORK_DIR}/config/includes.chroot/usr/share/applications" \
             "${WORK_DIR}/config/includes.chroot/etc/xdg/autostart" \
             "${WORK_DIR}/config/includes.chroot/usr/share/wallpapers"
    cp -a "${REPO_ROOT}/editions/user/includes.chroot/etc/calamares/branding" "${WORK_DIR}/config/includes.chroot/etc/calamares/"
    cp -a "${REPO_ROOT}/editions/user/includes.chroot/etc/calamares/modules" "${WORK_DIR}/config/includes.chroot/etc/calamares/"
    rm -f "${WORK_DIR}/config/includes.chroot/etc/calamares/modules/shellprocess-ganos-oobe.conf"
    cp -a "${REPO_ROOT}/editions/user/includes.chroot/usr/bin/add-ganos-desktop-icon" "${WORK_DIR}/config/includes.chroot/usr/bin/"
    cp -a "${REPO_ROOT}/editions/user/includes.chroot/usr/bin/calamares-install-ganos" "${WORK_DIR}/config/includes.chroot/usr/bin/"
    cp -a "${REPO_ROOT}/editions/user/includes.chroot/usr/share/applications/calamares-install-ganos.desktop" "${WORK_DIR}/config/includes.chroot/usr/share/applications/"
    cp -a "${REPO_ROOT}/editions/user/includes.chroot/etc/xdg/autostart/calamares-desktop-icon.desktop" "${WORK_DIR}/config/includes.chroot/etc/xdg/autostart/"
    cp -a "${REPO_ROOT}/editions/user/includes.chroot/usr/share/wallpapers/GanOS-Obsidian-Branded" "${WORK_DIR}/config/includes.chroot/usr/share/wallpapers/"
    cp -a "${REPO_ROOT}/editions/user/includes.chroot/usr/share/wallpapers/GanOS-Obsidian-NoBranding" "${WORK_DIR}/config/includes.chroot/usr/share/wallpapers/"
    if [[ "${GANOS_EDITION}" == "legacy" ]]; then
        cp -a "${REPO_ROOT}/editions/starter/includes.chroot/etc/xdg/xfce4" "${WORK_DIR}/config/includes.chroot/etc/xdg/"
        cp -a "${REPO_ROOT}/editions/starter/includes.chroot/etc/lightdm" "${WORK_DIR}/config/includes.chroot/etc/"
    fi
fi

# Overlay edition-specific archives, package-lists, includes.chroot, and hooks
EDITION_DIR="${REPO_ROOT}/editions/${BASE_OVERLAY}"
for sub in archives package-lists includes.chroot hooks; do
    if [[ -d "${EDITION_DIR}/${sub}" ]]; then
        mkdir -p "${WORK_DIR}/config/${sub}"
        cp -a "${EDITION_DIR}/${sub}/." "${WORK_DIR}/config/${sub}/"
    fi
done

# Stamp exact edition ID into /etc/ganos-edition (distinguishes user-x64 vs user-arm64 & server-x64 vs server-arm64)
mkdir -p "${WORK_DIR}/config/includes.chroot/etc"
printf '%s\n' "${GANOS_EDITION}" > "${WORK_DIR}/config/includes.chroot/etc/ganos-edition"

# Mozilla APT repo has no arm64 binary pool — remove mozilla.* on user-arm64 cleanly
if [[ "${GANOS_EDITION}" == "user-arm64" ]]; then
    rm -f "${WORK_DIR}/config/archives/mozilla."*
fi

cd "${WORK_DIR}"
chmod +x auto/config auto/build auto/clean
find config/hooks -type f -exec chmod +x {} + 2>/dev/null || true
find config/includes.chroot/usr/bin config/includes.chroot/usr/sbin config/includes.chroot/usr/libexec \
     config/includes.chroot/etc/grub.d config/includes.chroot/etc/initramfs-tools \
     -type f -exec chmod +x {} + 2>/dev/null || true

echo "[GanOS] Step 3/4: Running live-build for GanOS 27.0.0 Obsidian (${GANOS_EDITION})..."
export GANOS_EDITION GANOS_LEGACY_ARCH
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

echo "[GanOS] Build complete (${GANOS_EDITION})!"
echo "  ISO:        ${FINAL_ISO}"
echo "  ISO SHA256: ${FINAL_ISO}.sha256"
if [[ "${COMPRESS_ZST}" == "1" ]]; then
    echo "  ZST:        ${FINAL_ISO}.zst"
    echo "  ZST SHA256: ${FINAL_ISO}.zst.sha256"
fi
