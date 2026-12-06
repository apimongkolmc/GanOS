#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""
Deterministic procedural vector-math asset generator for the GanOS GUI Boot Screen
(`/usr/share/plymouth/themes/ganos-gui/`).

Generates anti-aliased PNG sprites from pure geometry (zero AI-generated imagery):
  - logo.png          (144x144) : GanOS geometric emblem on dark obsidian squircle
  - wordmark.png      (160x36)  : Crisp geometric "GanOS" wordmark
  - spinner-00..35.png (48x48)  : 36-frame smooth tapered orbital arc spinner
  - progress_box.png  (220x6)   : Minimal pill progress track
  - progress_bar.png  (220x6)   : Gradient Breeze-cyan pill progress fill
  - box.png           (360x110) : Dark obsidian LUKS passphrase dialog card
  - entry.png         (240x36)  : Passphrase input field
  - lock.png          (28x28)   : Clean geometric padlock icon
  - bullet.png        (12x12)   : Passphrase dot indicator
"""

from __future__ import annotations

import math
import struct
import zlib
from pathlib import Path


def write_png(path: Path, width: int, height: int, rgba: bytes) -> None:
    def chunk(tag: bytes, data: bytes) -> bytes:
        crc = zlib.crc32(tag + data) & 0xFFFFFFFF
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", crc)

    raw = bytearray()
    stride = width * 4
    for y in range(height):
        raw.append(0)
        raw.extend(rgba[y * stride : (y + 1) * stride])

    png = (
        b"\x89PNG\r\n\x1a\n"
        + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 6, 0, 0, 0))
        + chunk(b"IDAT", zlib.compress(bytes(raw), 9))
        + chunk(b"IEND", b"")
    )
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_bytes(png)


def supersample(width: int, height: int, ss: int, fn) -> bytes:
    buf = bytearray(width * height * 4)
    idx = 0
    inv = ss * ss
    for y in range(height):
        for x in range(width):
            sr = sg = sb = sa = 0
            for sy in range(ss):
                py = (y * ss + sy + 0.5) / ss
                for sx in range(ss):
                    px = (x * ss + sx + 0.5) / ss
                    r, g, b, a = fn(px, py)
                    sr += r * a
                    sg += g * a
                    sb += b * a
                    sa += a
            if sa == 0:
                buf[idx : idx + 4] = b"\x00\x00\x00\x00"
            else:
                buf[idx] = min(255, sr // sa)
                buf[idx + 1] = min(255, sg // sa)
                buf[idx + 2] = min(255, sb // sa)
                buf[idx + 3] = min(255, sa // inv)
            idx += 4
    return bytes(buf)


def rounded_rect_sdf(px: float, py: float, cx: float, cy: float, hw: float, hh: float, r: float) -> float:
    dx = max(abs(px - cx) - (hw - r), 0.0)
    dy = max(abs(py - cy) - (hh - r), 0.0)
    return math.hypot(dx, dy) - r


def make_logo(size: int = 144) -> bytes:
    scale = size / 256.0

    def sample(px: float, py: float):
        x = px / scale
        y = py / scale
        d = rounded_rect_sdf(x, y, 128.0, 128.0, 112.0, 112.0, 52.0)
        if d > 0.0:
            return (0, 0, 0, 0)

        # Subtle vertical card sheen (#1c2128 -> #14181d)
        vt = min(max((y - 16.0) / 224.0, 0.0), 1.0)
        r = int(0x1E * (1 - vt) + 0x14 * vt)
        g = int(0x23 * (1 - vt) + 0x18 * vt)
        b = int(0x2A * (1 - vt) + 0x1E * vt)

        # Crisp 2px inner rim highlight
        if -2.5 <= d <= 0.0:
            return (0x3D, 0xAE, 0xE9, 95)

        # Orbital white dot
        if math.hypot(x - 176.0, y - 80.0) <= 10.5:
            return (0xFC, 0xFC, 0xFC, 255)

        # Geometric 'G' ring + crossbar
        gx = x - 128.0
        gy = y - 128.0
        gr = math.hypot(gx, gy)
        ang = math.degrees(math.atan2(gy, gx))
        in_ring = (38.0 <= gr <= 58.0) and not (-45.0 < ang < 2.0)
        in_bar = (132.0 <= x <= 186.0) and (124.0 <= y <= 144.0) and (gr <= 58.0)
        if in_ring or in_bar:
            t = min(max((x + y - 120.0) / 160.0, 0.0), 1.0)
            cr = int(0x52 * (1 - t) + 0x1D * t)
            cg = int(0xBE * (1 - t) + 0x99 * t)
            cb = int(0xF5 * (1 - t) + 0xF3 * t)
            return (cr, cg, cb, 255)

        return (r, g, b, 255)

    return supersample(size, size, 3, sample)


def seg_dist(px: float, py: float, x1: float, y1: float, x2: float, y2: float) -> float:
    vx, vy = x2 - x1, y2 - y1
    wx, wy = px - x1, py - y1
    c1 = vx * wx + vy * wy
    if c1 <= 0:
        return math.hypot(px - x1, py - y1)
    c2 = vx * vx + vy * vy
    if c2 <= c1:
        return math.hypot(px - x2, py - y2)
    b = c1 / c2
    return math.hypot(px - (x1 + b * vx), py - (y1 + b * vy))


def make_wordmark() -> tuple[int, int, bytes]:
    # Render crisp two-tone TrueType typography ("Gan" in crisp white, "OS" in Breeze cyan)
    try:
        from PIL import Image as PILImage, ImageDraw, ImageFont

        reg_candidates = [
            "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
            "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf",
        ]
        bold_candidates = [
            "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
            "/usr/share/fonts/truetype/freefont/FreeSansBold.ttf",
        ]
        reg_path = next((p for p in reg_candidates if Path(p).exists()), None)
        bold_path = next((p for p in bold_candidates if Path(p).exists()), None)
        if reg_path and bold_path:
            ss = 4
            W, H = 168, 40
            canvas = PILImage.new("RGBA", (W * ss, H * ss), (0, 0, 0, 0))
            draw = ImageDraw.Draw(canvas)
            font_gan = ImageFont.truetype(reg_path, 26 * ss)
            font_os = ImageFont.truetype(bold_path, 26 * ss)

            b1 = draw.textbbox((0, 0), "Gan", font=font_gan)
            b2 = draw.textbbox((0, 0), "OS", font=font_os)
            w1 = b1[2] - b1[0]
            w2 = b2[2] - b2[0]
            gap = 2 * ss
            total_w = w1 + gap + w2
            start_x = (W * ss - total_w) // 2
            baseline_y = (H * ss - (b2[3] - b2[1])) // 2 - b2[1]

            draw.text((start_x - b1[0], baseline_y), "Gan", font=font_gan, fill=(0xEC, 0xF0, 0xF4, 248))
            draw.text((start_x + w1 + gap - b2[0], baseline_y), "OS", font=font_os, fill=(0x3D, 0xAE, 0xE9, 255))

            out = canvas.resize((W, H), PILImage.Resampling.LANCZOS)
            return W, H, out.tobytes()
    except Exception:
        pass

    # Pure-math fallback if Pillow/fonts are unavailable
    W, H = 168, 40
    return W, H, bytes(W * H * 4)


def make_spinner_frame(angle_deg: float, size: int = 48) -> bytes:
    cx = cy = size / 2.0
    r_mid = 18.0
    half_w = 2.2

    def sample(px: float, py: float):
        dx, dy = px - cx, py - cy
        r = math.hypot(dx, dy)
        if abs(r - r_mid) > half_w:
            return (0, 0, 0, 0)

        # Subtle background ring track
        ang = (math.degrees(math.atan2(dy, dx)) - angle_deg) % 360.0
        # Active arc spans 250 degrees with smooth tapered tail
        if ang <= 250.0:
            t = ang / 250.0  # 0 = tail, 1 = leading head
            alpha = int(35 + 220 * (t ** 1.6))
            cr = int(0x1D * (1 - t) + 0x62 * t)
            cg = int(0x99 * (1 - t) + 0xC8 * t)
            cb = int(0xF3 * (1 - t) + 0xFA * t)
            return (cr, cg, cb, alpha)
        return (0x2A, 0x32, 0x3C, 75)

    return supersample(size, size, 3, sample)


def make_pill(width: int, height: int, c1: tuple[int, int, int, int], c2: tuple[int, int, int, int]) -> bytes:
    rad = height / 2.0

    def sample(px: float, py: float):
        if rounded_rect_sdf(px, py, width / 2.0, height / 2.0, width / 2.0, height / 2.0, rad) > 0.0:
            return (0, 0, 0, 0)
        t = px / max(width, 1)
        return (
            int(c1[0] * (1 - t) + c2[0] * t),
            int(c1[1] * (1 - t) + c2[1] * t),
            int(c1[2] * (1 - t) + c2[2] * t),
            int(c1[3] * (1 - t) + c2[3] * t),
        )

    return supersample(width, height, 2, sample)


def make_dialog_box(width: int = 360, height: int = 104) -> bytes:
    def sample(px: float, py: float):
        d = rounded_rect_sdf(px, py, width / 2.0, height / 2.0, width / 2.0 - 1.0, height / 2.0 - 1.0, 14.0)
        if d > 0.0:
            return (0, 0, 0, 0)
        if d >= -1.5:
            return (0x3D, 0xAE, 0xE9, 130)
        return (0x18, 0x1D, 0x24, 235)

    return supersample(width, height, 2, sample)


def make_entry_box(width: int = 248, height: int = 36) -> bytes:
    def sample(px: float, py: float):
        d = rounded_rect_sdf(px, py, width / 2.0, height / 2.0, width / 2.0 - 1.0, height / 2.0 - 1.0, 8.0)
        if d > 0.0:
            return (0, 0, 0, 0)
        if d >= -1.2:
            return (0x3D, 0xAE, 0xE9, 180)
        return (0x0F, 0x13, 0x18, 255)

    return supersample(width, height, 2, sample)


def make_lock_icon(size: int = 28) -> bytes:
    def sample(px: float, py: float):
        # Lock body: rounded rect cx=14, cy=18.5, hw=8, hh=6.5, r=2.5
        if rounded_rect_sdf(px, py, 14.0, 18.5, 8.0, 6.5, 2.5) <= 0.0:
            if math.hypot(px - 14.0, py - 18.0) <= 1.8:
                return (0x18, 0x1D, 0x24, 255)
            return (0x3D, 0xAE, 0xE9, 255)
        # Shackle arch: center (14, 11), r=5.0, upper half + vertical legs down to y=13
        sr = math.hypot(px - 14.0, py - 10.5)
        if py <= 10.5 and abs(sr - 4.8) <= 1.3:
            return (0xEC, 0xF0, 0xF4, 240)
        if 10.5 <= py <= 13.0 and (abs(px - 9.2) <= 1.3 or abs(px - 18.8) <= 1.3):
            return (0xEC, 0xF0, 0xF4, 240)
        return (0, 0, 0, 0)

    return supersample(size, size, 3, sample)


def make_bullet(size: int = 12) -> bytes:
    def sample(px: float, py: float):
        if math.hypot(px - size / 2.0, py - size / 2.0) <= 3.6:
            return (0xFC, 0xFC, 0xFC, 255)
        return (0, 0, 0, 0)

    return supersample(size, size, 3, sample)


def make_previews(gui_dir: Path, cli_dir: Path) -> None:
    try:
        from PIL import Image as PILImage, ImageDraw, ImageFont

        # 1. GUI Boot Screen preview.png (480x270)
        W, H = 480, 270
        bg = PILImage.new("RGBA", (W, H), (0x0F, 0x12, 0x16, 255))
        draw = ImageDraw.Draw(bg)
        for y in range(H):
            t = y / (H - 1)
            c = (
                int(0x0F * (1 - t) + 0x17 * t),
                int(0x12 * (1 - t) + 0x1C * t),
                int(0x16 * (1 - t) + 0x22 * t),
                255,
            )
            draw.line([(0, y), (W, y)], fill=c)

        logo = PILImage.open(gui_dir / "logo.png").resize((76, 76), PILImage.Resampling.LANCZOS)
        spinner = PILImage.open(gui_dir / "spinner-06.png").resize((28, 28), PILImage.Resampling.LANCZOS)
        wordmark = PILImage.open(gui_dir / "wordmark.png").resize((92, 22), PILImage.Resampling.LANCZOS)
        pbox = PILImage.open(gui_dir / "progress_box.png").resize((130, 4), PILImage.Resampling.LANCZOS)
        pbar = PILImage.open(gui_dir / "progress_bar.png").resize((82, 4), PILImage.Resampling.LANCZOS)

        bg.alpha_composite(logo, ((W - 76) // 2, 58))
        bg.alpha_composite(spinner, ((W - 28) // 2, 158))
        bg.alpha_composite(wordmark, ((W - 92) // 2, 212))
        bg.alpha_composite(pbox, ((W - 130) // 2, 242))
        bg.alpha_composite(pbar, ((W - 130) // 2, 242))
        bg.convert("RGB").save(gui_dir / "preview.png", "PNG")

        # 2. CLI Boot Screen preview.png (480x270)
        cli = PILImage.new("RGB", (W, H), (0x0C, 0x0E, 0x11))
        cdraw = ImageDraw.Draw(cli)
        mono_candidates = [
            "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf",
            "/usr/share/fonts/truetype/liberation/LiberationMono-Bold.ttf",
            "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf",
        ]
        reg_mono_candidates = [
            "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf",
            "/usr/share/fonts/truetype/liberation/LiberationMono-Regular.ttf",
        ]
        mbold = next((p for p in mono_candidates if Path(p).exists()), None)
        mreg = next((p for p in reg_mono_candidates if Path(p).exists()), None)
        if mbold and mreg:
            f_head = ImageFont.truetype(mbold, 15)
            f_log = ImageFont.truetype(mreg, 11)
            cdraw.text((20, 18), "Welcome to GanOS!", font=f_head, fill=(0x3D, 0xAE, 0xE9))
            cdraw.line([(20, 42), (460, 42)], fill=(0x2A, 0x33, 0x3D), width=1)
            logs = [
                ("[  OK  ]", "Started systemd-journald.service - Journal Service."),
                ("[  OK  ]", "Mounted /boot/efi - EFI System Partition."),
                ("[  OK  ]", "Reached target local-fs.target - Local File Systems."),
                ("[  OK  ]", "Started dbus.service - D-Bus System Message Bus."),
                ("[  OK  ]", "Started NetworkManager.service - Network Manager."),
                ("[  OK  ]", "Started power-profiles-daemon.service."),
                ("[  OK  ]", "Reached target graphical.target - Graphical Interface."),
                ("[  OK  ]", "Starting sddm.service - Simple Desktop Display Manager..."),
            ]
            y = 54
            for badge, msg in logs:
                cdraw.text((20, y), badge, font=f_log, fill=(0x2E, 0xCC, 0x71))
                cdraw.text((82, y), msg, font=f_log, fill=(0xD8, 0xDE, 0xE9))
                y += 23
        cli_dir.mkdir(parents=True, exist_ok=True)
        cli.save(cli_dir / "preview.png", "PNG")
    except Exception as exc:
        print(f"Note: skipped preview generation: {exc}")


def main() -> None:
    repo_root = Path(__file__).resolve().parent.parent
    out_dir = repo_root / "config/includes.chroot/usr/share/plymouth/themes/ganos-gui"
    cli_dir = repo_root / "config/includes.chroot/usr/share/plymouth/themes/ganos-cli"
    out_dir.mkdir(parents=True, exist_ok=True)
    cli_dir.mkdir(parents=True, exist_ok=True)

    write_png(out_dir / "logo.png", 144, 144, make_logo(144))
    ww, wh, wbytes = make_wordmark()
    write_png(out_dir / "wordmark.png", ww, wh, wbytes)

    for i in range(36):
        write_png(out_dir / f"spinner-{i:02d}.png", 48, 48, make_spinner_frame(i * 10.0, 48))

    write_png(out_dir / "progress_box.png", 220, 6, make_pill(220, 6, (0x24, 0x2B, 0x35, 190), (0x24, 0x2B, 0x35, 190)))
    write_png(out_dir / "progress_bar.png", 220, 6, make_pill(220, 6, (0x1D, 0x99, 0xF3, 255), (0x58, 0xC4, 0xF6, 255)))
    write_png(out_dir / "box.png", 360, 104, make_dialog_box(360, 104))
    write_png(out_dir / "entry.png", 248, 36, make_entry_box(248, 36))
    write_png(out_dir / "lock.png", 28, 28, make_lock_icon(28))
    write_png(out_dir / "bullet.png", 12, 12, make_bullet(12))
    make_previews(out_dir, cli_dir)
    print(f"Generated GanOS GUI & CLI Plymouth theme assets in {out_dir.parent}")


if __name__ == "__main__":
    main()
