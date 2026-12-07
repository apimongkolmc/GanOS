#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# GanOS 27.0.0 Obsidian — Raspberry Pi ARM64 Raw Disk Image Builder (.img.zst)
# Builds a clean, server-oriented Debian 14 Forky ARM64 image with raspi-firmware,
# config.txt, cmdline.txt, GanOS Terminal, Fastfetch/Neofetch, and `gan-pi-inst`.
#
# NOTE: Marked Pre-Release / Unverified on physical Raspberry Pi hardware until tested on real RPi 4/5.

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
GANOS_VERSION="${GANOS_VERSION:-27.0.0-alpha3}"
OUT_DIR="${OUT_DIR:-${REPO_ROOT}/dist}"
IMG_SIZE_MB="${IMG_SIZE_MB:-3072}"
IMG_NAME="ganos-${GANOS_VERSION}-raspberry-pi-arm64.img"

if [[ "$(id -u)" -ne 0 ]]; then
    echo "[GanOS RPi] Error: root privileges required (run inside privileged builder container)." >&2
    exit 1
fi

WORK="$(mktemp -d)"
MNT="${WORK}/mnt"
LOOPDEV=""
cleanup() {
    set +e
    for p in "${MNT}/dev/pts" "${MNT}/dev" "${MNT}/proc" "${MNT}/sys" "${MNT}/boot/firmware" "${MNT}"; do
        mountpoint -q "${p}" 2>/dev/null && umount -lf "${p}"
    done
    [[ -n "${LOOPDEV}" ]] && losetup -d "${LOOPDEV}" 2>/dev/null
    rm -rf "${WORK}"
}
trap cleanup EXIT

RAW_IMG="${WORK}/${IMG_NAME}"
echo "[GanOS RPi] Creating ${IMG_SIZE_MB} MiB raw SD/NVMe image..."
truncate -s "${IMG_SIZE_MB}M" "${RAW_IMG}"
parted -s "${RAW_IMG}" mklabel msdos
parted -s "${RAW_IMG}" mkpart primary fat32 4MiB 516MiB
parted -s "${RAW_IMG}" set 1 boot on
parted -s "${RAW_IMG}" mkpart primary ext4 516MiB 100%

LOOPDEV="$(losetup --find --show --partscan "${RAW_IMG}")"
sleep 1
mkfs.fat -F32 -n GANOS_RPI "${LOOPDEV}p1"
mkfs.ext4 -F -L GANOS_RPI_ROOT "${LOOPDEV}p2"

mkdir -p "${MNT}"
mount "${LOOPDEV}p2" "${MNT}"
mkdir -p "${MNT}/boot/firmware"
mount "${LOOPDEV}p1" "${MNT}/boot/firmware"

echo "[GanOS RPi] Bootstrapping Debian 14 Forky (arm64) server-oriented base..."
debootstrap --arch=arm64 \
    --include=ca-certificates,systemd-sysv,dbus,sudo,locales \
    forky "${MNT}" http://deb.debian.org/debian/

cat > "${MNT}/etc/apt/sources.list" <<'EOF'
deb http://deb.debian.org/debian forky main contrib non-free non-free-firmware
deb http://security.debian.org/debian-security forky-security main contrib non-free non-free-firmware
EOF

cat > "${MNT}/etc/fstab" <<'EOF'
LABEL=GANOS_RPI_ROOT  /               ext4  defaults,noatime  0  1
LABEL=GANOS_RPI       /boot/firmware  vfat  defaults          0  2
EOF

mkdir -p "${MNT}/etc/default"
cat > "${MNT}/etc/default/raspi-firmware" <<'EOF'
ROOTPART=LABEL=GANOS_RPI_ROOT
CONSOLES=auto
EOF

mount --bind /dev "${MNT}/dev"
mount --bind /dev/pts "${MNT}/dev/pts"
mount --bind /proc "${MNT}/proc"
mount --bind /sys "${MNT}/sys"

chroot "${MNT}" apt-get update -qq
chroot "${MNT}" env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" \
    openssh-server network-manager nano vim zsh zsh-syntax-highlighting zsh-autosuggestions \
    tmux fzf fastfetch curl wget python3 parted cloud-guest-utils dosfstools e2fsprogs ufw \
    linux-image-arm64 raspi-firmware firmware-brcm80211
chroot "${MNT}" env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
    -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" \
    docker.io || true

# Overlay shared GanOS Branding, ASCII Art, Fastfetch/Neofetch, GanOS Terminal & gan-pi-inst
mkdir -p "${MNT}/etc/ganos" "${MNT}/etc/zsh/zshrc.d" "${MNT}/etc/profile.d" "${MNT}/etc/skel" \
         "${MNT}/etc/xdg/fastfetch" "${MNT}/etc/neofetch" "${MNT}/usr/bin" "${MNT}/usr/sbin" \
         "${MNT}/usr/libexec" "${MNT}/usr/share/ganos/ascii"
echo "raspberry-pi" > "${MNT}/etc/ganos-edition"
echo "cli" > "${MNT}/etc/ganos/boot-mode"
cp -a "${REPO_ROOT}/config/includes.chroot/etc/ganos/." "${MNT}/etc/ganos/"
cp -a "${REPO_ROOT}/config/includes.chroot/usr/bin/gterm" "${MNT}/usr/bin/"
cp -a "${REPO_ROOT}/config/includes.chroot/usr/libexec/ganos-term-welcome" "${MNT}/usr/libexec/"
cp -a "${REPO_ROOT}/config/includes.chroot/usr/libexec/ganos-neofetch" "${MNT}/usr/libexec/"
cp -a "${REPO_ROOT}/config/includes.chroot/usr/share/ganos/ascii/." "${MNT}/usr/share/ganos/ascii/"
cp -a "${REPO_ROOT}/config/includes.chroot/etc/xdg/fastfetch/config.jsonc" "${MNT}/etc/xdg/fastfetch/"
cp -a "${REPO_ROOT}/config/includes.chroot/etc/neofetch/config.conf" "${MNT}/etc/neofetch/"
cp -a "${REPO_ROOT}/config/includes.chroot/etc/zsh/zshrc.d/90-ganos-terminal.zsh" "${MNT}/etc/zsh/zshrc.d/"
cp -a "${REPO_ROOT}/config/includes.chroot/etc/profile.d/90-ganos-terminal.sh" "${MNT}/etc/profile.d/"
cp -a "${REPO_ROOT}/config/includes.chroot/etc/skel/.zshrc" "${MNT}/etc/skel/.zshrc"
cp -a "${REPO_ROOT}/config/includes.chroot/etc/tmux.conf" "${MNT}/etc/"
cp -a "${REPO_ROOT}/editions/raspberry-pi/usr/sbin/gan-pi-inst" "${MNT}/usr/sbin/gan-pi-inst"
chmod 0755 "${MNT}/usr/sbin/gan-pi-inst" "${MNT}/usr/bin/gterm" "${MNT}/usr/libexec/ganos-term-welcome" "${MNT}/usr/libexec/ganos-neofetch"

# Install Raspberry Pi boot firmware configs (after raspi-firmware postinst so GanOS defaults take effect)
cp -f "${REPO_ROOT}/editions/raspberry-pi/boot/config.txt" "${MNT}/boot/firmware/config.txt"
cp -f "${REPO_ROOT}/editions/raspberry-pi/boot/cmdline.txt" "${MNT}/boot/firmware/cmdline.txt"

# Execute shared GanOS branding & terminal chroot hooks
cp -f "${REPO_ROOT}/config/hooks/normal/0100-ganos-branding.hook.chroot" "${MNT}/tmp/0100.sh"
cp -f "${REPO_ROOT}/config/hooks/normal/0150-ganos-terminal.hook.chroot" "${MNT}/tmp/0150.sh"
chroot "${MNT}" sh /tmp/0100.sh
chroot "${MNT}" sh /tmp/0150.sh
rm -f "${MNT}/tmp/0100.sh" "${MNT}/tmp/0150.sh"

# Default Raspberry Pi headless user (`ganos` / `ganos`, sudo + docker + ssh enabled)
chroot "${MNT}" bash -c '
id -u ganos >/dev/null 2>&1 || useradd -m -s /usr/bin/zsh -G sudo,adm,netdev,video,audio ganos
echo "ganos:ganos" | chpasswd
echo "ganos-rpi" > /etc/hostname
systemctl set-default multi-user.target
systemctl enable ssh.service NetworkManager.service || true
'

rm -rf "${MNT}/var/cache/apt/archives/"*.deb "${MNT}/var/lib/apt/lists/"*

# Unmount before compressing image
for p in "${MNT}/dev/pts" "${MNT}/dev" "${MNT}/proc" "${MNT}/sys" "${MNT}/boot/firmware" "${MNT}"; do
    mountpoint -q "${p}" && umount "${p}"
done
losetup -d "${LOOPDEV}"
LOOPDEV=""

mkdir -p "${OUT_DIR}"
zstd -T0 -9 -f "${RAW_IMG}" -o "${OUT_DIR}/${IMG_NAME}.zst"
zstd -t "${OUT_DIR}/${IMG_NAME}.zst"
(
    cd "${OUT_DIR}"
    sha256sum "${IMG_NAME}.zst" > "${IMG_NAME}.zst.sha256"
)
echo "[GanOS RPi] Built verified image: ${OUT_DIR}/${IMG_NAME}.zst"
