# GanOS 27.0.0 Obsidian — Known Technical Limitations & Honest Implementation Notes

In accordance with GanOS Development Rules, this document transparently explains every platform or upstream limitation encountered in **GanOS 27.0.0 Obsidian (Alpha 2)** and the compatible solution implemented.

---

## 1. GRUB 2 (`2.14`) Mouse Support, `SPACE`, and `TAB` Key Bindings
- **Technical Limitation:** Upstream GNU GRUB 2 (`grub-common 2.14` in Debian 14 Forky) does **not** ship a mouse cursor/pointer input driver for `gfxmenu` on either UEFI or Legacy BIOS. Additionally, GRUB 2's built-in menu loop binds `ENTER` to boot/select, `UP`/`DOWN` to move, `E` to edit entry configs, and `C` to open the GRUB command line — remapping `SPACE` or `TAB` requires compiling and maintaining a forked GRUB binary, which breaks UEFI Secure Boot (`shim-signed`) and violates Debian package maintainability.
- **Compatible Implementation:**
  - Stock Debian signed GRUB 2 (`shim-signed` + `grub-efi-amd64-signed` + `grub-pc-bin`) is preserved for full UEFI Secure Boot and Legacy BIOS compatibility.
  - The custom **GanOS Obsidian GRUB 2 theme** (`/usr/share/grub/themes/ganos-obsidian/`) provides the exact split layout (**GanOS logo on the left, boot menu on the right**) and all **6 exact menu entries** with instant numeric hotkeys (`1`–`6`), arrow navigation, `ENTER` selection, and `E` config editing.
  - **Future Path for Mouse Support:** An optional UEFI-only rEFInd chainload target can be explored in a later release for systems whose UEFI firmware provides a native EFI Simple Pointer protocol.

## 2. FileZilla Server Optional Component on Debian 14 Forky
- **Technical Limitation:** `filezilla-server` is **not** available in Debian 14 Forky APT repositories (only the desktop client `filezilla` is packaged in Debian). The FileZilla Project distributes Linux `x86_64` `.deb` installers through dynamic download tokens on `filezilla-project.org` targeting Debian 11/12.
- **Compatible Implementation:** `gan-cinst` keeps **FileZilla Server** as a dedicated optional server component without silently replacing it with another FTP daemon. Users can supply the official downloaded `.deb` directly via `sudo gan-cinst --components-only --components filezilla-server --filezilla-deb /path/to/FileZilla_Server.deb` for validated installation and dependency checks.

## 3. Uploaded Wallpaper Animation & Agnes Tachyon Dance Option
- **Uploaded GIF Format Note:** The attached preview file `1796563791237.gif` arrived as a single-frame `640×360` PNG image. To deliver genuine smooth animated wallpapers, `scripts/generate-all-assets.py` synthesizes seamless 24-frame `1280×720` looping animated `.gif` versions of both the **Obsidian Branded** and **Obsidian No-Branding** wallpapers (paired with `1920×1080` static PNG fallbacks and `ganos-wallpaper animations off`).
- **Agnes Tachyon Dance Wallpaper:** Because no third-party sprite/GIF source file was attached and copyrighted anime sprites cannot be redistributed without source rights, GanOS ships an original pixel-art chibi scientist-racer dance loop as the **`GanOS-AgnesTachyon-Dance`** desktop wallpaper option (strictly desktop wallpaper only — never a screensaver or installer welcome screen), plus a 1-command drop-in tool (`ganos-wallpaper set-agnes /path/to/custom.gif`) to substitute any custom GIF seamlessly.

## 4. ISO Distribution (> 2 GiB GitHub Releases Limit & Google Drive)
- **Technical Limitation:** GitHub Releases enforces a strict **2.0 GiB** per-asset file size cap. While **GanOS Server Edition** (`ganos-27.0.0-alpha2-server-x86_64.iso.zst`) fits cleanly as a single `.iso.zst` asset, **GanOS User Edition** (with KDE Plasma 6.7, LibreOffice, Firefox, VLC, firmware, and wallpapers) exceeds 2.0 GiB even after Zstandard compression.
- **Compatible Implementation:**
  - Both editions are compressed with **Zstandard (`.iso.zst`)** and verified with `zstd -t` + `sha256sum`.
  - Any `.iso.zst` exceeding `1.9 GiB` is packaged into lossless store-mode (`-mx=0`) multi-volume `.7z` parts for GitHub Releases alongside `.sha256` verification files, with single-file Google Drive mirror upload instructions documented for maintainers (Google Drive credentials are not mounted in automated CI).

## 5. Platform Scope: PRoot & Raspberry Pi
- **PRoot:** Implemented strictly as an unprivileged **userspace environment** (`proot/start-ganos-proot.sh` + `scripts/build-proot-rootfs.sh`), not bare-metal boot support.
- **Raspberry Pi (`arm64`):** Kept strictly separated in [`platforms/raspberry-pi/`](../platforms/raspberry-pi/README.md) and **not** claimed complete because no physical Raspberry Pi hardware was available for real hardware verification.
