# GanOS 27.0.0 Obsidian — PRoot Userspace Environment

> **Scope Clarification:** PRoot is a **userspace execution environment** that runs GanOS binaries on top of an existing Linux or Android (Termux) host kernel using `ptrace` path translation. It is **not** bare-metal boot support and does not run GRUB, systemd PID 1, or kernel hardware drivers.

## What Is Included
- Debian 14 Forky base userspace branded as **GanOS 27.0.0 Obsidian (PRoot Userspace — Pre-Release)**
- **GanOS Terminal (`gterm`)** preconfigured with:
  - **Pokémon UI** (`gterm config pokemonui true|false`)
  - **GanOS Prompt** (`gterm config bettertmnal true|false`)
  - **Zsh** with `zsh-syntax-highlighting`, `zsh-autosuggestions`, `tmux`, `fzf`, `fastfetch`, `nano`, `vim`, `curl`, `git`

## Quick Start (Termux / Linux)
```bash
# 1. Verify SHA-256 checksum
sha256sum -c ganos-27.0.0-alpha2-proot-x86_64.tar.zst.sha256

# 2. Extract rootfs
mkdir -p ~/ganos-proot-rootfs
tar --zstd -xf ganos-27.0.0-alpha2-proot-x86_64.tar.zst -C ~/ganos-proot-rootfs

# 3. Launch GanOS Terminal in PRoot userspace
./proot/start-ganos-proot.sh ~/ganos-proot-rootfs
```

## Building a PRoot Rootfs Locally
```bash
# x86_64 (default)
./scripts/build-proot-rootfs.sh --arch amd64

# ARM64 (for Termux on Android devices; requires qemu-user-static on x86_64 hosts)
./scripts/build-proot-rootfs.sh --arch arm64
```
