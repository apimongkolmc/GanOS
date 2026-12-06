#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# GanOS 27.0.0 Obsidian — PRoot Userspace Launcher (Termux / Android / Linux)
#
# IMPORTANT: PRoot provides a userspace container environment using the host kernel.
# It is NOT bare-metal boot support, does not boot GRUB or systemd, and does not
# require root privileges.

set -euo pipefail

ROOTFS_DIR="${1:-${HOME}/ganos-proot-rootfs}"

if ! command -v proot >/dev/null 2>&1; then
    echo "[GanOS PRoot] Error: 'proot' binary not found." >&2
    echo "  On Termux: pkg install proot" >&2
    echo "  On Debian/Ubuntu: sudo apt install proot" >&2
    exit 1
fi

if [[ ! -d "${ROOTFS_DIR}/bin" && ! -d "${ROOTFS_DIR}/usr/bin" ]]; then
    echo "[GanOS PRoot] Error: GanOS PRoot rootfs not found in '${ROOTFS_DIR}'." >&2
    echo "Extract ganos-27.0.0-alpha2-proot-<arch>.tar.zst first:" >&2
    echo "  mkdir -p '${ROOTFS_DIR}' && tar --zstd -xf ganos-27.0.0-alpha2-proot-x86_64.tar.zst -C '${ROOTFS_DIR}'" >&2
    exit 1
fi

unset LD_PRELOAD

exec proot \
    --link2symlink \
    -0 \
    -r "${ROOTFS_DIR}" \
    -b /dev \
    -b /proc \
    -b /sys \
    -b /tmp \
    -w /root \
    /usr/bin/env -i \
        HOME=/root \
        USER=root \
        TERM="${TERM:-xterm-256color}" \
        COLORTERM="${COLORTERM:-truecolor}" \
        PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
        LANG=C.UTF-8 \
        /usr/bin/zsh -l
