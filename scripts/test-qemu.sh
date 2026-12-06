#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# GanOS 27.0.0 Obsidian — QEMU UEFI & Legacy BIOS Boot Test Utility
# Usage:
#   ./scripts/test-qemu.sh --uefi [path/to/ganos.iso]
#   ./scripts/test-qemu.sh --bios [path/to/ganos.iso]
#   ./scripts/test-qemu.sh --uefi --smoke-test path/to/ganos.iso out_screenshot.ppm

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MODE="uefi"
SMOKE=0
RAM_MB="${RAM_MB:-2048}"
CPUS="${CPUS:-2}"
WAIT_SECS="${WAIT_SECS:-12}"

POSITIONAL=()
while [[ $# -gt 0 ]]; do
    case "$1" in
        --uefi) MODE="uefi"; shift ;;
        --bios|--legacy) MODE="bios"; shift ;;
        --smoke-test) SMOKE=1; shift ;;
        *) POSITIONAL+=("$1"); shift ;;
    esac
done

ISO_PATH="${POSITIONAL[0]:-$(ls -1 "${REPO_ROOT}"/dist/ganos-*.iso 2>/dev/null | head -n 1 || true)}"
SCREENSHOT_OUT="${POSITIONAL[1]:-${REPO_ROOT}/dist/qemu-${MODE}-grub.ppm}"

if [[ -z "${ISO_PATH}" || ! -f "${ISO_PATH}" ]]; then
    echo "Usage: $0 [--uefi|--bios] [--smoke-test] [path/to/ganos.iso] [screenshot.ppm]" >&2
    exit 1
fi

KVM_ARGS=()
if [[ -e /dev/kvm && -w /dev/kvm ]]; then
    KVM_ARGS=(-enable-kvm -cpu host)
fi

FW_ARGS=()
OVMF_VARS_TMP=""
if [[ "${MODE}" == "uefi" ]]; then
    if [[ -f /usr/share/ovmf/OVMF.fd ]]; then
        FW_ARGS=(-bios /usr/share/ovmf/OVMF.fd)
    elif [[ -f /usr/share/OVMF/OVMF_CODE_4M.fd && -f /usr/share/OVMF/OVMF_VARS_4M.fd ]]; then
        OVMF_VARS_TMP="$(mktemp /tmp/ganos-ovmf-vars-XXXXXX.fd)"
        cp /usr/share/OVMF/OVMF_VARS_4M.fd "${OVMF_VARS_TMP}"
        FW_ARGS=(
            -drive "if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd"
            -drive "if=pflash,format=raw,file=${OVMF_VARS_TMP}"
        )
    else
        echo "Error: OVMF UEFI firmware not found. Install 'ovmf'." >&2
        exit 1
    fi
fi

if [[ "${SMOKE}" == "1" ]]; then
    MON_SOCK="$(mktemp -u /tmp/ganos-qemu-mon-XXXXXX.sock)"
    trap 'rm -f "${MON_SOCK}"' EXIT
    echo "[QEMU Smoke Test] Booting $(basename "${ISO_PATH}") in ${MODE^^} mode..."
    qemu-system-x86_64 \
        "${KVM_ARGS[@]}" \
        "${FW_ARGS[@]}" \
        -m "${RAM_MB}" \
        -smp "${CPUS}" \
        -vga std \
        -display none \
        -cdrom "${ISO_PATH}" \
        -boot d \
        -monitor unix:"${MON_SOCK}",server,nowait \
        -no-reboot &
    QPID=$!
    sleep "${WAIT_SECS}"
    if kill -0 "${QPID}" 2>/dev/null; then
        python3 -c '
import socket, time, sys
s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
s.connect(sys.argv[1])
time.sleep(0.3)
s.sendall(f"screendump {sys.argv[2]}\n".encode())
time.sleep(1.0)
s.sendall(b"quit\n")
s.close()
' "${MON_SOCK}" "${SCREENSHOT_OUT}" || true
        wait "${QPID}" 2>/dev/null || true
    fi
    if [[ -s "${SCREENSHOT_OUT}" ]]; then
        echo "[QEMU Smoke Test] Captured ${MODE^^} boot screenshot: ${SCREENSHOT_OUT}"
        exit 0
    else
        echo "[QEMU Smoke Test] Failed to capture ${MODE^^} screenshot." >&2
        exit 1
    fi
fi

DISK_IMG="${REPO_ROOT}/dist/ganos-test-disk.qcow2"
if [[ ! -f "${DISK_IMG}" ]]; then
    qemu-img create -f qcow2 "${DISK_IMG}" 25G
fi

exec qemu-system-x86_64 \
    "${KVM_ARGS[@]}" \
    "${FW_ARGS[@]}" \
    -m "${RAM_MB}" \
    -smp "${CPUS}" \
    -vga virtio \
    -display default,show-cursor=on \
    -cdrom "${ISO_PATH}" \
    -drive file="${DISK_IMG}",if=virtio,format=qcow2 \
    -boot d \
    -net nic,model=virtio \
    -net user
