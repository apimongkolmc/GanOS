#!/usr/bin/env bash
# SPDX-License-Identifier: GPL-3.0-or-later
# Boots the built GanOS Live ISO in QEMU/KVM for quick testing (BIOS or UEFI)

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ISO_PATH="${1:-$(ls -1 "${REPO_ROOT}"/dist/ganos-*.iso 2>/dev/null | head -n 1 || true)}"
DISK_IMG="${REPO_ROOT}/dist/ganos-test-disk.qcow2"
RAM_MB="${RAM_MB:-4096}"
CPUS="${CPUS:-4}"

if [[ -z "${ISO_PATH}" || ! -f "${ISO_PATH}" ]]; then
    echo "Usage: $0 [path/to/ganos.iso]" >&2
    echo "No ISO found in dist/. Run ./build.sh first." >&2
    exit 1
fi

if [[ ! -f "${DISK_IMG}" ]]; then
    qemu-img create -f qcow2 "${DISK_IMG}" 25G
fi

KVM_ARGS=()
if [[ -e /dev/kvm && -w /dev/kvm ]]; then
    KVM_ARGS=(-enable-kvm -cpu host)
fi

UEFI_ARGS=()
for ovmf in /usr/share/OVMF/OVMF_CODE_4M.fd /usr/share/OVMF/OVMF_CODE.fd /usr/share/ovmf/OVMF.fd; do
    if [[ -f "${ovmf}" ]]; then
        UEFI_ARGS=(-bios "${ovmf}")
        break
    fi
done

exec qemu-system-x86_64 \
    "${KVM_ARGS[@]}" \
    "${UEFI_ARGS[@]}" \
    -m "${RAM_MB}" \
    -smp "${CPUS}" \
    -vga virtio \
    -display default,show-cursor=on \
    -cdrom "${ISO_PATH}" \
    -drive file="${DISK_IMG}",if=virtio,format=qcow2 \
    -boot d \
    -net nic,model=virtio \
    -net user
