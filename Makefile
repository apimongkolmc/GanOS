# SPDX-License-Identifier: GPL-3.0-or-later
# GanOS Build Makefile

.PHONY: all iso docker-iso boot-assets plasma-setup-deb test-qemu clean

all: iso

boot-assets:
	python3 ./scripts/generate-boot-assets.py

plasma-setup-deb:
	./scripts/build-plasma-setup-deb.sh

iso:
	./build.sh

docker-iso:
	./build.sh --docker

test-qemu:
	./scripts/test-qemu.sh

clean:
	@if command -v lb >/dev/null 2>&1 && [ "$$(id -u)" -eq 0 ]; then \
		./auto/clean; \
	elif command -v docker >/dev/null 2>&1; then \
		docker run --rm --privileged -v "$$(pwd):/workspace" -w /workspace debian:forky rm -rf .build binary chroot cache config/binary config/bootstrap config/chroot config/common config/source build.log; \
	fi
	rm -rf dist config/packages.chroot/*.deb
