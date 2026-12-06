# SPDX-License-Identifier: GPL-3.0-or-later
# Reproducible Debian "forky" Live ISO Builder Image for GanOS

FROM debian:forky

ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update -qq && \
    apt-get install -y --no-install-recommends \
        ca-certificates \
        cpio \
        curl \
        debootstrap \
        dosfstools \
         dpkg-dev \
        fdisk \
        gdisk \
        git \
        gpg \
        grub-common \
        grub-efi-amd64-bin \
        grub-pc-bin \
        isolinux \
        kmod \
        live-build \
        locales \
        mtools \
        parted \
        procps \
        python3 \
        rsync \
        squashfs-tools \
        syslinux-common \
        udev \
        wget \
        xorriso \
        xz-utils \
        zstd && \
    rm -rf /var/lib/apt/lists/*

WORKDIR /workspace
