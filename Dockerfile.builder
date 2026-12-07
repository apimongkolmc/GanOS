# SPDX-License-Identifier: GPL-3.0-or-later
# Reproducible Debian 14 "forky" Multi-Arch Live ISO Builder Image for GanOS (amd64 & arm64)

FROM debian:forky

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update -qq && \
    ARCH="$(dpkg --print-architecture)" && \
    ARCH_PKGS="" && \
    if [ "${ARCH}" = "amd64" ]; then \
        ARCH_PKGS="grub-efi-amd64-bin grub-efi-ia32-bin grub-pc-bin isolinux syslinux-common"; \
    elif [ "${ARCH}" = "arm64" ]; then \
        ARCH_PKGS="grub-efi-arm64-bin"; \
    fi && \
    apt-get install -y --no-install-recommends \
        ca-certificates \
        cpio \
        curl \
        debootstrap \
        dosfstools \
        dpkg-dev \
        e2fsprogs \
        fdisk \
        gdisk \
        git \
        gpg \
        grub-common \
        kmod \
        live-build \
        locales \
        mtools \
        parted \
        procps \
        python3 \
        rsync \
        squashfs-tools \
        udev \
        wget \
        xorriso \
        xz-utils \
        zstd \
        ${ARCH_PKGS} && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /workspace
