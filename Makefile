# SPDX-License-Identifier: GPL-3.0-or-later
# GanOS 27.0.0 Obsidian (MCrganManOS) — Build Makefile

.PHONY: all user-iso server-iso all-isos assets plasma-setup-deb proot test test-qemu-uefi test-qemu-bios clean

all: all-isos

assets:
	python3 ./scripts/generate-all-assets.py

plasma-setup-deb:
	./scripts/build-plasma-setup-deb.sh

user-iso:
	./build.sh --docker --edition user

server-iso:
	./build.sh --docker --edition server

all-isos:
	./build.sh --docker --edition all

proot:
	./scripts/build-proot-rootfs.sh

test:
	./scripts/test-suite.sh

test-qemu-uefi:
	./scripts/test-qemu.sh --uefi

test-qemu-bios:
	./scripts/test-qemu.sh --bios

clean:
	rm -rf work dist config/packages.chroot/*.deb
