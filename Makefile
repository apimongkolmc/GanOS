# SPDX-License-Identifier: GPL-3.0-or-later
# GanOS 27.0.0 Obsidian (MCrganManOS) — Alpha 3 Multi-Edition Makefile

.PHONY: all assets plasma-setup-deb user-x64 user-arm64 server-x64 server-arm64 starter legacy next raspberry-pi proot test test-qemu-uefi test-qemu-bios clean

all: user-x64 server-x64 starter legacy next

assets:
	python3 ./scripts/generate-all-assets.py
	python3 ./scripts/generate-alpha3-assets.py

plasma-setup-deb:
	./scripts/build-plasma-setup-deb.sh

user-x64:
	./build.sh --docker --edition user-x64

user-arm64:
	./build.sh --docker --edition user-arm64

server-x64:
	./build.sh --docker --edition server-x64

server-arm64:
	./build.sh --docker --edition server-arm64

starter:
	./build.sh --docker --edition starter

legacy:
	./build.sh --docker --edition legacy

next:
	./build.sh --edition next

raspberry-pi:
	./build.sh --docker --edition raspberry-pi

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
