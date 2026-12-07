#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
#
# Builds KDE Plasma Setup (upstream Fedora/KDE post-install OOBE wizard)
# into a clean Debian binary package (.deb) for GanOS (Debian "forky" / Plasma 6.7).

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"

PLASMA_SETUP_TAG="${PLASMA_SETUP_TAG:-v6.7.4}"
PLASMA_SETUP_VER="${PLASMA_SETUP_TAG#v}"
PKG_REVISION="${PKG_REVISION:-27ganos3}"
OUT_DIR="${OUT_DIR:-${REPO_ROOT}/config/packages.chroot}"
USE_DOCKER=0

if [[ "${1:-}" == "--docker" ]]; then
    USE_DOCKER=1
elif [[ -f /etc/os-release ]]; then
    # Auto-delegate to debian:forky container if host is not Debian forky/sid
    . /etc/os-release
    if [[ "${ID:-}" != "debian" ]] || [[ "${VERSION_CODENAME:-}" != "forky" && "${VERSION_CODENAME:-}" != "sid" ]]; then
        if command -v docker >/dev/null 2>&1 && [[ "${IN_GANOS_CONTAINER:-0}" != "1" ]]; then
            USE_DOCKER=1
        fi
    fi
fi

mkdir -p "${OUT_DIR}"

if [[ "${USE_DOCKER}" == "1" ]]; then
    echo "[GanOS] Building plasma-setup (${PLASMA_SETUP_TAG}) inside debian:forky container..."
    docker run --rm \
        -e IN_GANOS_CONTAINER=1 \
        -e PLASMA_SETUP_TAG="${PLASMA_SETUP_TAG}" \
        -e PKG_REVISION="${PKG_REVISION}" \
        -e OUT_DIR="/workspace/config/packages.chroot" \
        -v "${REPO_ROOT}:/workspace" \
        -w /workspace \
        debian:forky \
        bash /workspace/scripts/build-plasma-setup-deb.sh
    exit 0
fi

echo "[GanOS] Installing build dependencies for KDE Plasma Setup (${PLASMA_SETUP_TAG})..."
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y --no-install-recommends \
    ca-certificates \
    git \
    cmake \
    ninja-build \
    build-essential \
    pkg-config \
    gettext \
    dpkg-dev \
    extra-cmake-modules \
    qt6-base-dev \
    qt6-declarative-dev \
    qt6-svg-dev \
    libkf6auth-dev \
    libkf6coreaddons-dev \
    libkf6i18n-dev \
    libkf6package-dev \
    libkf6config-dev \
    libkscreen-dev \
    plasma-workspace-dev \
    plasma-desktop

WORKDIR="$(mktemp -d)"
trap 'rm -rf "${WORKDIR}"' EXIT

echo "[GanOS] Cloning upstream KDE Plasma Setup (${PLASMA_SETUP_TAG})..."
git clone --depth 1 --branch "${PLASMA_SETUP_TAG}" \
    https://invent.kde.org/plasma/plasma-setup.git "${WORKDIR}/src"

echo "[GanOS] Integrating GanOS 27 Obsidian App Catalogue OOBE module (org.kde.plasmasetup.ganosapps)..."
cp -a "${REPO_ROOT}/plasma-setup-modules/ganosapps" "${WORKDIR}/src/modules/ganosapps"
cp -a "${REPO_ROOT}/plasma-setup-modules/ganosappsutil" "${WORKDIR}/src/modules/ganosappsutil"
cat >> "${WORKDIR}/src/modules/CMakeLists.txt" <<'EOF'

# GanOS 27 Obsidian — Post-Install Optional App Catalogue OOBE Module
add_subdirectory(ganosapps)
kpackage_install_package(ganosapps org.kde.plasmasetup.ganosapps packages plasma)
add_subdirectory(ganosappsutil)
EOF

echo "[GanOS] Configuring and compiling KDE Plasma Setup + GanOS App Catalogue..."
cmake -B "${WORKDIR}/build" -S "${WORKDIR}/src" -G Ninja \
    -DCMAKE_BUILD_TYPE=Release \
    -DCMAKE_INSTALL_PREFIX=/usr \
    -DKDE_INSTALL_SYSCONFDIR=/etc \
    -DKDE_INSTALL_USE_QT_SYS_PATHS=ON \
    -DBUILD_TESTING=OFF

cmake --build "${WORKDIR}/build" --parallel

STAGE="${WORKDIR}/pkg"
DESTDIR="${STAGE}" cmake --install "${WORKDIR}/build"

# Remove upstream /etc/xdg/plasmasetuprc from the .deb so GanOS's Debian-tailored
# /etc/xdg/plasmasetuprc (using `sudo` group instead of Fedora's `wheel`) never conflicts,
# and strip build-only static archive artifacts.
rm -f "${STAGE}/etc/xdg/plasmasetuprc" "${STAGE}"/usr/lib/*/libcomponentspluginplugin.a
rmdir --ignore-fail-on-non-empty -p "${STAGE}/etc/xdg" 2>/dev/null || true

rm -f "${OUT_DIR}"/plasma-setup_*.deb

ARCH="$(dpkg --print-architecture)"
mkdir -p "${STAGE}/DEBIAN"

cat > "${STAGE}/DEBIAN/control" <<EOF
Package: plasma-setup
Version: ${PLASMA_SETUP_VER}-${PKG_REVISION}
Section: kde
Priority: optional
Architecture: ${ARCH}
Maintainer: GanOS Project <maintainers@ganos.org>
Depends: libc6, libstdc++6, plasma-desktop, plasma-workspace, plasma-nm, accountsservice, polkitd, systemd, qml6-module-org-kde-kirigami, qml6-module-org-kde-kirigamiaddons-components, qml6-module-org-kde-kirigamiaddons-formcard, qml6-module-org-kde-kitemmodels, qml6-module-qtcore, qml6-module-qtquick, qml6-module-qtquick-controls, qml6-module-qtquick-layouts, qml6-module-qtquick-window
Homepage: https://invent.kde.org/plasma/plasma-setup
Description: KDE Plasma Out-of-Box Experience (First-Boot Setup Wizard)
 Guides the user on first boot after OS installation through language,
 keyboard layout, Wi-Fi network, time zone, theme selection, and initial
 user account creation (the unified KDE OOBE introduced alongside Fedora KDE).
EOF

cat > "${STAGE}/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e

if [ "$1" = "configure" ]; then
    if command -v systemd-sysusers >/dev/null 2>&1; then
        systemd-sysusers plasma-setup-sysuser.conf >/dev/null 2>&1 || systemd-sysusers >/dev/null 2>&1 || true
    fi
    if [ -d /run/systemd/system ]; then
        systemctl daemon-reload >/dev/null 2>&1 || true
    fi
    systemctl enable plasma-setup.service >/dev/null 2>&1 || true
fi

exit 0
EOF
chmod 0755 "${STAGE}/DEBIAN/postinst"

DEB_PATH="${OUT_DIR}/plasma-setup_${PLASMA_SETUP_VER}-${PKG_REVISION}_${ARCH}.deb"
dpkg-deb --root-owner-group --build "${STAGE}" "${DEB_PATH}"

echo "[GanOS] Built package: ${DEB_PATH}"
dpkg-deb --info "${DEB_PATH}"
