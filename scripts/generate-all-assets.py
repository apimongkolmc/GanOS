#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""
GanOS 27.0.0 Obsidian — Master Visual Asset Generator
Generates deterministic, high-contrast brand assets directly from the official
GanOS Obsidian source artwork and official KDE Konqi mascot:
  1. Official transparent GanOS circular emblem (extracted from obsidian-branded.jpg)
  2. Custom GRUB 2 Obsidian Theme (GanOS logo on LEFT, boot menu on RIGHT)
  3. Custom Calamares Welcome banner (GanOS logo LEFT + Konqi RIGHT) & custom SVG icons
  4. Desktop Wallpapers:
       - GanOS Obsidian Branded (Static 1920x1080 + Animated GIF + static fallback)
       - GanOS Obsidian No-Branding (Static 1920x1080 + Animated GIF + static fallback)
       - Agnes Tachyon Dance (Desktop Wallpaper Option ONLY + static fallback)
  5. Updated Plymouth `ganos-gui` emblem & Obsidian purple/cyan orbital spinner
"""

from __future__ import annotations

import json
import math
import os
from pathlib import Path
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageFont

REPO_ROOT = Path(__file__).resolve().parent.parent
SRC_DIR = REPO_ROOT / "assets" / "source"

SHARED_CHROOT = REPO_ROOT / "config" / "includes.chroot"
USER_CHROOT = REPO_ROOT / "editions" / "user" / "includes.chroot"

GRUB_THEME_DIR = SHARED_CHROOT / "usr" / "share" / "grub" / "themes" / "ganos-obsidian"
PLYMOUTH_GUI_DIR = SHARED_CHROOT / "usr" / "share" / "plymouth" / "themes" / "ganos-gui"
PIXMAPS_DIR = SHARED_CHROOT / "usr" / "share" / "pixmaps"

CALAMARES_BRAND_DIR = USER_CHROOT / "etc" / "calamares" / "branding" / "ganos"
CALAMARES_ICONS_DIR = CALAMARES_BRAND_DIR / "icons"
WALLPAPERS_DIR = USER_CHROOT / "usr" / "share" / "wallpapers"

PREVIEW_DIR = REPO_ROOT / "assets" / "previews"


def load_font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    candidates = (
        [
            "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
            "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf",
            "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc",
        ]
        if bold
        else [
            "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
            "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf",
            "/usr/share/fonts/opentype/noto/NotoSansCJK-Regular.ttc",
        ]
    )
    for path in candidates:
        if os.path.exists(path):
            try:
                return ImageFont.truetype(path, size)
            except OSError:
                continue
    return ImageFont.load_default()


def fit_16_9(img: Image.Image, width: int = 1920, height: int = 1080) -> Image.Image:
    """Scale and center-crop cleanly to exact 16:9 without distortion."""
    src_w, src_h = img.size
    target_ratio = width / height
    src_ratio = src_w / src_h
    if src_ratio > target_ratio:
        new_w = int(round(src_h * target_ratio))
        left = (src_w - new_w) // 2
        img = img.crop((left, 0, left + new_w, src_h))
    else:
        new_h = int(round(src_w / target_ratio))
        top = (src_h - new_h) // 2
        img = img.crop((0, top, src_w, top + new_h))
    upscaled = img.resize((width, height), Image.Resampling.LANCZOS)
    return upscaled.filter(ImageFilter.UnsharpMask(radius=1.1, percent=65, threshold=3))


def extract_official_emblem() -> Image.Image:
    """
    Extract the official circular GanOS emblem from obsidian-branded.jpg using
    exact difference-matting against obsidian-nobranding.jpg so edges stay smooth
    and transparent against any dark or light-purple UI background.
    """
    branded = Image.open(SRC_DIR / "obsidian-branded.jpg").convert("RGB")
    nobrand = Image.open(SRC_DIR / "obsidian-nobranding.jpg").convert("RGB")

    # Known exact emblem bounds from difference scan: (307, 221, 429, 350)
    pad = 14
    box = (307 - pad, 221 - pad, 429 + pad, 350 + pad)
    crop_b = branded.crop(box)
    crop_n = nobrand.crop(box)

    diff = ImageChops.difference(crop_b, crop_n).convert("L")
    # Boost alpha cleanly while suppressing minor JPEG compression noise
    w, h = crop_b.size
    cx, cy = w / 2.0, h / 2.0
    max_r = min(w, h) * 0.48

    alpha = Image.new("L", (w, h), 0)
    b_px = crop_b.load()
    d_px = diff.load()
    a_px = alpha.load()

    for y in range(h):
        for x in range(w):
            dist = math.hypot(x - cx, y - cy)
            if dist > max_r:
                a_px[x, y] = 0
                continue
            r, g, b = b_px[x, y]
            # Preserve dark inner core of the circular emblem as solid obsidian
            d = d_px[x, y]
            if dist <= max_r * 0.74:
                # Inside circular emblem body: keep crisp obsidian fill + glowing rings
                val = 255
            else:
                # Outer glowing nodes & halo: use smooth difference matte
                val = int(max(0, min(255, (d - 10) * 5.2)))
                if dist > max_r * 0.90:
                    falloff = max(0.0, 1.0 - (dist - max_r * 0.90) / (max_r * 0.10))
                    val = int(val * falloff)
            a_px[x, y] = val

    # Smooth feather slightly to avoid aliasing
    alpha = alpha.filter(ImageFilter.GaussianBlur(radius=0.6))

    emblem_rgba = crop_b.convert("RGBA")
    emblem_rgba.putalpha(alpha)

    # Trim and place neatly on a square 512x512 transparent canvas
    bbox = alpha.point(lambda p: 255 if p > 12 else 0).getbbox()
    if bbox:
        emblem_rgba = emblem_rgba.crop(bbox)

    side = max(emblem_rgba.width, emblem_rgba.height) + 12
    sq = Image.new("RGBA", (side, side), (0, 0, 0, 0))
    sq.paste(emblem_rgba, ((side - emblem_rgba.width) // 2, (side - emblem_rgba.height) // 2), emblem_rgba)
    final = sq.resize((512, 512), Image.Resampling.LANCZOS)
    return final


def write_nine_slice(
    out_dir: Path,
    prefix: str,
    fill_rgba: tuple[int, int, int, int],
    border_rgba: tuple[int, int, int, int] | None = None,
    accent_left_rgba: tuple[int, int, int, int] | None = None,
    size: int = 12,
) -> None:
    """Write a complete GRUB 2 9-slice pixmap set (<prefix>_*.png)."""
    out_dir.mkdir(parents=True, exist_ok=True)
    # Center
    Image.new("RGBA", (size, size), fill_rgba).save(out_dir / f"{prefix}_c.png")
    # Edges
    for edge in ("n", "s", "e", "w"):
        img = Image.new("RGBA", (size, size), fill_rgba)
        draw = ImageDraw.Draw(img)
        if border_rgba:
            if edge == "n":
                draw.line([(0, 0), (size - 1, 0)], fill=border_rgba, width=1)
            elif edge == "s":
                draw.line([(0, size - 1), (size - 1, size - 1)], fill=border_rgba, width=1)
            elif edge == "e":
                draw.line([(size - 1, 0), (size - 1, size - 1)], fill=border_rgba, width=1)
            elif edge == "w":
                draw.line([(0, 0), (0, size - 1)], fill=border_rgba, width=1)
        if accent_left_rgba and edge == "w":
            draw.rectangle([0, 0, 3, size - 1], fill=accent_left_rgba)
        img.save(out_dir / f"{prefix}_{edge}.png")

    # Corners
    for corner in ("nw", "ne", "sw", "se"):
        img = Image.new("RGBA", (size, size), (0, 0, 0, 0))
        draw = ImageDraw.Draw(img)
        draw.rectangle([0, 0, size - 1, size - 1], fill=fill_rgba)
        if border_rgba:
            if "n" in corner:
                draw.line([(0, 0), (size - 1, 0)], fill=border_rgba, width=1)
            if "s" in corner:
                draw.line([(0, size - 1), (size - 1, size - 1)], fill=border_rgba, width=1)
            if "w" in corner:
                draw.line([(0, 0), (0, size - 1)], fill=border_rgba, width=1)
            if "e" in corner:
                draw.line([(size - 1, 0), (size - 1, size - 1)], fill=border_rgba, width=1)
        if accent_left_rgba and "w" in corner:
            draw.rectangle([0, 0, 3, size - 1], fill=accent_left_rgba)
        img.save(out_dir / f"{prefix}_{corner}.png")


def generate_grub_theme(emblem: Image.Image) -> None:
    """
    Generate the custom GanOS Obsidian GRUB 2 theme:
      - GanOS official logo on the LEFT
      - Boot menu on the RIGHT
      - Dark obsidian background with subtle purple/cyan framing
    """
    GRUB_THEME_DIR.mkdir(parents=True, exist_ok=True)
    PREVIEW_DIR.mkdir(parents=True, exist_ok=True)

    # 1. Background image (1920x1080) derived from official no-branding obsidian art
    base_bg = fit_16_9(Image.open(SRC_DIR / "obsidian-nobranding.jpg").convert("RGB"), 1920, 1080)
    dark_overlay = Image.new("RGBA", (1920, 1080), (9, 6, 18, 175))
    bg = Image.alpha_composite(base_bg.convert("RGBA"), dark_overlay)

    # Subtle vertical obsidian glass divider between Left Logo Panel and Right Boot Menu
    draw = ImageDraw.Draw(bg)
    draw.rectangle([760, 180, 761, 880], fill=(139, 92, 246, 95))
    draw.rectangle([760, 320, 761, 740], fill=(34, 211, 238, 130))

    # Subtle rounded obsidian accent halo behind left emblem
    halo = Image.new("RGBA", (1920, 1080), (0, 0, 0, 0))
    hd = ImageDraw.Draw(halo)
    hd.ellipse([240, 260, 560, 580], fill=(124, 58, 237, 55))
    hd.ellipse([280, 300, 520, 540], fill=(34, 211, 238, 35))
    halo = halo.filter(ImageFilter.GaussianBlur(radius=42))
    bg = Image.alpha_composite(bg, halo)
    bg.convert("RGB").save(GRUB_THEME_DIR / "background.png", optimize=True)

    # 2. Left-panel emblem image (260x260)
    grub_emblem = emblem.resize((260, 260), Image.Resampling.LANCZOS)
    grub_emblem.save(GRUB_THEME_DIR / "ganos-emblem.png")

    # 3. Right-panel boot menu 9-slice box & selection bar
    write_nine_slice(
        GRUB_THEME_DIR,
        "menu",
        fill_rgba=(18, 12, 34, 215),
        border_rgba=(139, 92, 246, 150),
        size=12,
    )
    write_nine_slice(
        GRUB_THEME_DIR,
        "select",
        fill_rgba=(109, 40, 217, 235),
        border_rgba=(192, 132, 252, 220),
        accent_left_rgba=(34, 211, 238, 255),
        size=10,
    )
    write_nine_slice(
        GRUB_THEME_DIR,
        "progress",
        fill_rgba=(28, 19, 52, 220),
        border_rgba=(91, 33, 182, 170),
        size=8,
    )
    write_nine_slice(
        GRUB_THEME_DIR,
        "progress_hl",
        fill_rgba=(139, 92, 246, 255),
        border_rgba=(34, 211, 238, 255),
        size=8,
    )

    # 4. theme.txt — GanOS logo on the LEFT, Boot Menu on the RIGHT
    theme_txt = """# SPDX-License-Identifier: GPL-3.0-or-later
# GanOS 27.0.0 Obsidian (MCrganManOS) — Custom GRUB 2 Theme
# Layout: Official GanOS emblem on the LEFT, Boot Menu on the RIGHT.

title-text: ""
desktop-image: "background.png"
desktop-color: "#090612"
terminal-font: "Unifont Regular 16"
terminal-left: "4%"
terminal-top: "6%"
terminal-width: "92%"
terminal-height: "84%"
terminal-border: "0"

# --- LEFT COLUMN: Official GanOS Logo & Identity ---
+ image {
    left = 13%
    top = 27%
    width = 260
    height = 260
    file = "ganos-emblem.png"
}

+ label {
    left = 4%
    top = 56%
    width = 34%
    align = "center"
    text = "GanOS 27.0.0"
    font = "Unifont Bold 16"
    color = "#F8FAFC"
}

+ label {
    left = 4%
    top = 61%
    width = 34%
    align = "center"
    text = "OBSIDIAN  •  PRE-RELEASE"
    font = "Unifont Regular 16"
    color = "#C084FC"
}

+ label {
    left = 4%
    top = 66%
    width = 34%
    align = "center"
    text = "MCrganManOS"
    font = "Unifont Regular 14"
    color = "#22D3EE"
}

# --- RIGHT COLUMN: Boot Menu ---
+ label {
    left = 43%
    top = 18%
    width = 52%
    align = "left"
    text = "Boot Menu"
    font = "Unifont Bold 16"
    color = "#E9D5FF"
}

+ boot_menu {
    left = 43%
    top = 23%
    width = 52%
    height = 50%
    menu_pixmap_style = "menu_*.png"
    selected_item_pixmap_style = "select_*.png"
    icon_width = 0
    icon_height = 0
    item_icon_space = 10
    item_height = 46
    item_padding = 14
    item_spacing = 8
    item_font = "Unifont Regular 16"
    item_color = "#CBD5E1"
    selected_item_font = "Unifont Bold 16"
    selected_item_color = "#FFFFFF"
    scrollbar = false
}

# --- TIMEOUT COUNTDOWN BAR ---
+ progress_bar {
    id = "__timeout__"
    left = 43%
    top = 77%
    width = 52%
    height = 24
    show_text = true
    font = "Unifont Regular 14"
    text_color = "#E2E8F0"
    align = "center"
    text = "Starting selected option in %d s..."
    bar_style = "progress_*.png"
    highlight_style = "progress_hl_*.png"
}

# --- BOTTOM KEYBOARD CONTROLS LEGEND ---
+ label {
    left = 4%
    top = 89%
    width = 92%
    align = "center"
    font = "Unifont Regular 14"
    color = "#94A3B8"
    text = "[UP / DOWN] Move   |   [ENTER] Open / Select   |   [E] Edit Configs   |   [C] GRUB Console   |   [1-6] Quick Select"
}
"""
    (GRUB_THEME_DIR / "theme.txt").write_text(theme_txt, encoding="utf-8")

    # 5. Render realistic visual preview PNG for review/docs
    prev = bg.convert("RGBA").resize((1280, 720), Image.Resampling.LANCZOS)
    pd = ImageDraw.Draw(prev)
    p_emblem = emblem.resize((174, 174), Image.Resampling.LANCZOS)
    prev.paste(p_emblem, (166, 194), p_emblem)

    f_title = load_font(26, bold=True)
    f_sub = load_font(15, bold=True)
    f_small = load_font(13, bold=False)
    f_menu = load_font(16, bold=False)
    f_menu_b = load_font(16, bold=True)

    pd.text((253, 396), "GanOS 27.0.0", fill=(248, 250, 252), font=f_title, anchor="mm")
    pd.text((253, 428), "OBSIDIAN  •  PRE-RELEASE", fill=(192, 132, 252), font=f_sub, anchor="mm")
    pd.text((253, 454), "MCrganManOS", fill=(34, 211, 238), font=f_small, anchor="mm")

    pd.text((550, 138), "Boot Menu", fill=(233, 213, 255), font=load_font(20, bold=True))
    pd.rounded_rectangle([548, 170, 1215, 530], radius=12, fill=(18, 12, 34, 215), outline=(139, 92, 246, 170), width=1)

    entries = [
        "1. Start GanOS",
        "2. Start GanOS - SAFE MODE (No external apps)",
        "3. Device Firmware Settings",
        "4. Reboot your Device",
        "5. Power off your Device",
        "6. Boot into GanOS Recovery (Needs USB recovery drive)",
    ]
    for i, label in enumerate(entries):
        y0 = 190 + i * 52
        if i == 0:
            pd.rounded_rectangle([566, y0, 1197, y0 + 42], radius=8, fill=(109, 40, 217, 235), outline=(192, 132, 252, 220), width=1)
            pd.rectangle([566, y0 + 4, 571, y0 + 38], fill=(34, 211, 238, 255))
            pd.text((586, y0 + 21), label, fill=(255, 255, 255), font=f_menu_b, anchor="lm")
        else:
            pd.text((586, y0 + 21), label, fill=(203, 213, 225), font=f_menu, anchor="lm")

    pd.rounded_rectangle([548, 554, 1215, 578], radius=8, fill=(28, 19, 52, 220), outline=(91, 33, 182, 170))
    pd.rounded_rectangle([548, 554, 920, 578], radius=8, fill=(139, 92, 246, 235))
    pd.text((882, 566), "Starting selected option in 5 s...", fill=(248, 250, 252), font=f_small, anchor="mm")
    pd.text(
        (640, 650),
        "[UP / DOWN] Move   |   [ENTER] Open / Select   |   [E] Edit Configs   |   [C] GRUB Console   |   [1-6] Quick Select",
        fill=(148, 163, 184),
        font=f_small,
        anchor="mm",
    )
    prev.convert("RGB").save(PREVIEW_DIR / "grub_obsidian_preview.png")


def generate_calamares_assets(emblem: Image.Image) -> None:
    """
    Generate Calamares branding assets:
      - Custom GanOS logo (128x128) for Purple Sidebar
      - Welcome graphic with GanOS logo on the LEFT and KDE Konqi on the RIGHT
      - Custom purple/cyan SVG icons for installer navigation & buttons
    """
    CALAMARES_BRAND_DIR.mkdir(parents=True, exist_ok=True)
    CALAMARES_ICONS_DIR.mkdir(parents=True, exist_ok=True)

    # Sidebar logo (128x128)
    emblem.resize((128, 128), Image.Resampling.LANCZOS).save(CALAMARES_BRAND_DIR / "ganos-logo.png")

    # Welcome screen artwork: GanOS logo on the LEFT, official Konqi on the RIGHT
    w, h = 760, 230
    card = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    draw = ImageDraw.Draw(card)

    # Soft light-purple welcome card matching the light purple content area (#F3EEFF)
    draw.rounded_rectangle(
        [4, 4, w - 5, h - 5],
        radius=18,
        fill=(237, 229, 255, 255),
        outline=(167, 139, 250, 220),
        width=2,
    )
    # Subtle top gradient accent bar (purple -> cyan)
    for x in range(22, w - 22):
        t = (x - 22) / max(1, (w - 44))
        r = int(124 * (1 - t) + 6 * t)
        g = int(58 * (1 - t) + 182 * t)
        b = int(237 * (1 - t) + 212 * t)
        draw.line([(x, 12), (x, 16)], fill=(r, g, b, 230))

    # Left: GanOS official circular emblem inside a crisp obsidian badge
    draw.ellipse([26, 40, 178, 192], fill=(24, 15, 48, 255), outline=(124, 58, 237, 255), width=3)
    left_logo = emblem.resize((136, 136), Image.Resampling.LANCZOS)
    card.paste(left_logo, (34, 48), left_logo)

    # Right: Official KDE Konqi mascot
    konqi = Image.open(SRC_DIR / "konqi.png").convert("RGBA")
    konqi.thumbnail((166, 166), Image.Resampling.LANCZOS)
    kx = w - 26 - konqi.width
    ky = (h - konqi.height) // 2 + 4
    card.paste(konqi, (kx, ky), konqi)

    # Center: Clean GanOS Obsidian installer identity & credits
    cx = w // 2 - 4
    draw.text((cx, 62), "GanOS 27.0.0 — Obsidian", fill=(30, 19, 56), font=load_font(26, bold=True), anchor="mm")
    draw.text((cx, 96), "MCrganManOS  •  Pre-Release", fill=(109, 40, 217), font=load_font(15, bold=True), anchor="mm")

    # Version pill badge
    draw.rounded_rectangle([cx - 110, 114, cx + 110, 142], radius=14, fill=(45, 27, 78, 255))
    draw.text((cx, 128), "Installer  2.0_gos27-00", fill=(34, 211, 238), font=load_font(13, bold=True), anchor="mm")

    draw.text((cx, 166), "Install GanOS to your internal or external drive properly", fill=(76, 55, 118), font=load_font(12, bold=False), anchor="mm")
    draw.text((cx, 194), "Made with ♥ by MCrganMan, Installer from KDE", fill=(109, 40, 217), font=load_font(12, bold=True), anchor="mm")

    card.save(CALAMARES_BRAND_DIR / "welcome.png")
    card.save(PREVIEW_DIR / "calamares_welcome_preview.png")

    # Custom purple/cyan SVG icons for Calamares buttons & links
    svg_icons = {
        "next.svg": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#FFFFFF" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="M5 12h14"/><path d="m13 6 6 6-6 6"/></svg>',
        "back.svg": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#4C1D95" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="M19 12H5"/><path d="m11 18-6-6 6-6"/></svg>',
        "cancel.svg": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#7C3AED" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><path d="M18 6 6 18"/><path d="m6 6 12 12"/></svg>',
        "release.svg": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#6D28D9" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="8" y1="13" x2="16" y2="13"/><line x1="8" y1="17" x2="13" y2="17"/></svg>',
        "support.svg": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#0891B2" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><path d="M9.1 9a3 3 0 0 1 5.8 1c0 2-3 3-3 3"/><line x1="12" y1="17" x2="12.01" y2="17"/></svg>',
        "issues.svg": '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 24 24" fill="none" stroke="#7C3AED" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="10"/><line x1="12" y1="8" x2="12" y2="12"/><line x1="12" y1="16" x2="12.01" y2="16"/></svg>',
    }
    for name, svg in svg_icons.items():
        (CALAMARES_ICONS_DIR / name).write_text(svg + "\n", encoding="utf-8")


def write_wallpaper_kpackage(wp_id: str, wp_name: str, author: str, license_str: str = "GPL-3.0-or-later") -> Path:
    wp_dir = WALLPAPERS_DIR / wp_id
    (wp_dir / "contents" / "images").mkdir(parents=True, exist_ok=True)
    metadata = {
        "KPlugin": {
            "Authors": [{"Name": author}],
            "Id": wp_id,
            "License": license_str,
            "Name": wp_name,
        }
    }
    (wp_dir / "metadata.json").write_text(json.dumps(metadata, indent=4) + "\n", encoding="utf-8")
    return wp_dir


def generate_obsidian_animated_gif(base_img_rgb: Image.Image, out_gif: Path, branded: bool) -> None:
    """
    Create a genuinely smooth, looping obsidian ambient animation (24 frames, 1280x720)
    with gentle breathing purple/cyan glow and drifting luminous obsidian stardust nodes.
    """
    w, h = 1280, 720
    base = fit_16_9(base_img_rgb, w, h).convert("RGBA")

    # Deterministic floating ambient nodes along diagonal ribbon paths
    nodes = [
        (160, 140, 26, (34, 211, 238), 0.0),
        (290, 240, 18, (168, 85, 247), 1.1),
        (1060, 520, 28, (192, 132, 252), 2.3),
        (940, 610, 20, (34, 211, 238), 3.7),
        (1120, 190, 22, (139, 92, 246), 4.6),
        (210, 590, 24, (168, 85, 247), 5.4),
    ]

    n_frames = 24
    frames: list[Image.Image] = []
    for idx in range(n_frames):
        phase = (2.0 * math.pi * idx) / n_frames
        pulse = 0.5 + 0.5 * math.sin(phase)

        layer = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)

        # Center breathing aurora glow (highlights GanOS logo if branded, soft core if unbranded)
        if branded:
            rx, ry = int(280 + 30 * pulse), int(120 + 18 * pulse)
            cx, cy = int(w * 0.48), int(h * 0.50)
            d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=(34, 211, 238, int(18 + 26 * pulse)))
            d.ellipse([cx - rx // 2, cy - ry, cx + rx // 2, cy + ry], fill=(168, 85, 247, int(14 + 22 * (1 - pulse))))
        else:
            rx, ry = int(320 + 40 * pulse), int(170 + 25 * pulse)
            cx, cy = w // 2, h // 2
            d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=(124, 58, 237, int(14 + 24 * pulse)))
            d.ellipse([cx - rx // 2, cy - ry // 2, cx + rx // 2, cy + ry // 2], fill=(34, 211, 238, int(10 + 18 * (1 - pulse))))

        # Drifting constellation nodes along orbital trajectories
        for bx, by, rad, col, offset in nodes:
            nx = int(bx + 26 * math.cos(phase + offset))
            ny = int(by + 18 * math.sin(phase + offset))
            a_glow = int(35 + 45 * (0.5 + 0.5 * math.sin(phase + offset * 1.3)))
            d.ellipse([nx - rad, ny - rad, nx + rad, ny + rad], fill=(col[0], col[1], col[2], a_glow))
            d.ellipse([nx - 3, ny - 3, nx + 3, ny + 3], fill=(248, 250, 252, min(255, a_glow + 110)))

        layer = layer.filter(ImageFilter.GaussianBlur(radius=10))
        composed = Image.alpha_composite(base, layer).convert("RGB")
        # Gentle vibrancy breath
        composed = ImageEnhance.Brightness(composed).enhance(0.98 + 0.04 * pulse)
        frames.append(composed.quantize(colors=256, method=Image.Quantize.MEDIANCUT))

    frames[0].save(
        out_gif,
        save_all=True,
        append_images=frames[1:],
        duration=95,
        loop=0,
        optimize=True,
    )


def generate_agnes_tachyon_dance_wallpaper(base_nobrand_rgb: Image.Image) -> None:
    """
    Generate the Agnes Tachyon Dance desktop wallpaper option (DESKTOP WALLPAPER ONLY —
    never used as screensaver or installer welcome!).
    Features a looping 24-frame stylized anime chibi scientist-racer dance over the
    GanOS Obsidian stage, plus a static 1920x1080 fallback frame and user GIF drop-in support.
    """
    wp_dir = write_wallpaper_kpackage(
        "GanOS-AgnesTachyon-Dance",
        "Agnes Tachyon Dance (GanOS Desktop Option)",
        "GanOS Project / MCrganMan",
    )

    w, h = 1280, 720
    stage_base = fit_16_9(base_nobrand_rgb, w, h).convert("RGBA")
    stage_base = Image.alpha_composite(stage_base, Image.new("RGBA", (w, h), (10, 6, 22, 115)))

    n_frames = 24
    frames: list[Image.Image] = []
    static_frame: Image.Image | None = None

    for idx in range(n_frames):
        t = (2.0 * math.pi * idx) / n_frames
        bounce = math.sin(2.0 * t)  # 2 dance beats per loop
        sway = math.sin(t)          # left-right dance sway
        arm_wave = math.cos(2.0 * t)

        frame = stage_base.copy()
        glow = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        gd = ImageDraw.Draw(glow)

        # Glowing obsidian dance floor rings
        cx, floor_y = w // 2, int(h * 0.77)
        ring_r = int(175 + 16 * abs(bounce))
        gd.ellipse([cx - ring_r, floor_y - 36, cx + ring_r, floor_y + 36], fill=(124, 58, 237, 90))
        gd.ellipse([cx - 115, floor_y - 22, cx + 115, floor_y + 22], fill=(34, 211, 238, 110))

        # Beat equalizer bars flanking the stage
        for i in range(12):
            bar_h = int(28 + 56 * abs(math.sin(2.0 * t + i * 0.55)))
            bx_l = 170 + i * 22
            bx_r = w - 170 - i * 22 - 12
            col = (34, 211, 238, 175) if i % 2 == 0 else (168, 85, 247, 175)
            gd.rounded_rectangle([bx_l, floor_y - bar_h, bx_l + 12, floor_y], radius=4, fill=col)
            gd.rounded_rectangle([bx_r, floor_y - bar_h, bx_r + 12, floor_y], radius=4, fill=col)

        glow = glow.filter(ImageFilter.GaussianBlur(radius=4))
        frame = Image.alpha_composite(frame, glow)
        d = ImageDraw.Draw(frame)

        # Draw crisp 16x22 pixel-art chibi scientist-racer dancer (nearest-neighbor scaled x11)
        # Palette tokens: . transparent, H hair, E inner ear, C cyan clip, S skin, R crimson eye,
        # W lab coat white, G coat shade, D dark vest, T red tie, P dark pants, B cyan shoes
        sprite_a = [
            "....H......H....",
            "...HEH....HEH...",
            "...HEH...CHCH...",
            "...HHHHHHHHHH...",
            "..HHHHHHHHHHHH..",
            "..HHSSSSSSSSHH..",
            "..HSSSRSSSRSSH..",
            "..HSSSRSSSRSSH..",
            "..HSSSSSSSSSSH..",
            "...HSSSRRSSSH...",
            "..WW.WDDDDW.WW..",
            ".WWWWWDTTDWWWWW.",
            "WWWWWWDDTDWWWWWW",
            "WW.WWWDTTDWWW.WW",
            "...WWWDDDDWWW...",
            "...WWWWWWWWWW...",
            "...GGGGGGGGGG...",
            "....PPP..PPP....",
            "....PPP..PPP....",
            "...BBBB...PPP...",
            "...BBBB..BBBB...",
            ".........BBBB...",
        ]
        sprite_b = [
            ".....H....H.....",
            "....HEH..HEH....",
            "....HEH.CHCH....",
            "...HHHHHHHHHH...",
            "..HHHHHHHHHHHH..",
            "..HHSSSSSSSSHH..",
            "..HSSSRSSSRSSH..",
            "..HSSSRSSSRSSH..",
            "..HSSSSSSSSSSH..",
            "...HSSSRRSSSH...",
            "WW...WDDDDW...WW",
            "WWWW.WDTTDW.WWWW",
            ".WWWWWDDTDWWWWW.",
            "..WWWWDDDDWWWW..",
            "...WWWWWWWWWW...",
            "...GGGGGGGGGG...",
            "....PPP..PPP....",
            "...PPP....PPP...",
            "...PPP...BBBB...",
            "..BBBB...BBBB...",
            "..BBBB..........",
            "................",
        ]
        pal = {
            "H": (122, 72, 54, 255),
            "E": (244, 194, 178, 255),
            "C": (34, 211, 238, 255),
            "S": (255, 232, 216, 255),
            "R": (205, 36, 46, 255),
            "W": (248, 250, 252, 255),
            "G": (203, 213, 225, 255),
            "D": (30, 41, 59, 255),
            "T": (239, 68, 68, 255),
            "P": (45, 32, 66, 255),
            "B": (34, 211, 238, 255),
        }
        grid = sprite_a if (idx // 3) % 2 == 0 else sprite_b
        flip = (idx // 6) % 2 == 1
        sp = Image.new("RGBA", (16, 22), (0, 0, 0, 0))
        sp_px = sp.load()
        for ry, row in enumerate(grid):
            for rx, ch in enumerate(row):
                if ch in pal:
                    sp_px[15 - rx if flip else rx, ry] = pal[ch]
        sp_big = sp.resize((16 * 11, 22 * 11), Image.Resampling.NEAREST)

        px = int(cx + 18 * sway)
        py = int(floor_y - 242 - 16 * abs(bounce))
        sh_w = int(66 - 10 * abs(bounce))
        d.ellipse([px - sh_w, floor_y - 12, px + sh_w, floor_y + 12], fill=(10, 5, 24, 165))
        frame.paste(sp_big, (px - sp_big.width // 2, py), sp_big)

        # Floating glowing cyan/purple pixel sparkles around dancer
        for s in range(6):
            ang = t + s * (math.pi / 3.0)
            sx = int(px + 135 * math.cos(ang))
            sy = int(py + 90 + 52 * math.sin(ang * 2.0) * 0.5)
            scol = (34, 211, 238) if s % 2 == 0 else (192, 132, 252)
            d.rectangle([sx - 6, sy - 2, sx + 6, sy + 2], fill=scol)
            d.rectangle([sx - 2, sy - 6, sx + 2, sy + 6], fill=scol)

        # Subtle bottom-right wallpaper label
        d.text((w - 28, h - 24), "GanOS 27.0.0 Obsidian  •  Agnes Tachyon Dance (Desktop Option)", fill=(192, 132, 252, 180), font=load_font(13), anchor="rm")

        rgb = frame.convert("RGB")
        if idx == 3:
            static_frame = rgb
        frames.append(rgb.quantize(colors=256, method=Image.Quantize.MEDIANCUT))

    frames[0].save(
        wp_dir / "contents" / "images" / "1280x720.gif",
        save_all=True,
        append_images=frames[1:],
        duration=85,
        loop=0,
        optimize=True,
    )
    assert static_frame is not None
    static_1080 = static_frame.resize((1920, 1080), Image.Resampling.LANCZOS)
    static_1080.save(wp_dir / "contents" / "images" / "static-fallback.png", optimize=True)
    static_frame.resize((400, 225), Image.Resampling.LANCZOS).save(wp_dir / "contents" / "screenshot.png")
    static_frame.save(PREVIEW_DIR / "agnes_tachyon_desktop_preview.png")


def generate_wallpapers() -> None:
    """Generate all GanOS Obsidian static & animated wallpapers + Agnes Tachyon desktop option."""
    branded_src = Image.open(SRC_DIR / "obsidian-branded.jpg").convert("RGB")
    nobrand_src = Image.open(SRC_DIR / "obsidian-nobranding.jpg").convert("RGB")

    # 1. Static Branded (Default Desktop Wallpaper)
    wp1 = write_wallpaper_kpackage("GanOS-Obsidian-Branded", "GanOS Obsidian (Branded)", "MCrganMan / GanOS Project")
    img1 = fit_16_9(branded_src, 1920, 1080)
    img1.save(wp1 / "contents" / "images" / "1920x1080.png", optimize=True)
    img1.resize((400, 225), Image.Resampling.LANCZOS).save(wp1 / "contents" / "screenshot.png")

    # 2. Static No-Branding
    wp2 = write_wallpaper_kpackage("GanOS-Obsidian-NoBranding", "GanOS Obsidian (No Branding)", "MCrganMan / GanOS Project")
    img2 = fit_16_9(nobrand_src, 1920, 1080)
    img2.save(wp2 / "contents" / "images" / "1920x1080.png", optimize=True)
    img2.resize((400, 225), Image.Resampling.LANCZOS).save(wp2 / "contents" / "screenshot.png")

    # 3. Animated Branded (+ static fallback)
    wp3 = write_wallpaper_kpackage("GanOS-Obsidian-Branded-Animated", "GanOS Obsidian Animated (Branded)", "MCrganMan / GanOS Project")
    generate_obsidian_animated_gif(branded_src, wp3 / "contents" / "images" / "1280x720.gif", branded=True)
    img1.save(wp3 / "contents" / "images" / "static-fallback.png", optimize=True)
    img1.resize((400, 225), Image.Resampling.LANCZOS).save(wp3 / "contents" / "screenshot.png")

    # 4. Animated No-Branding (+ static fallback)
    wp4 = write_wallpaper_kpackage("GanOS-Obsidian-NoBranding-Animated", "GanOS Obsidian Animated (No Branding)", "MCrganMan / GanOS Project")
    generate_obsidian_animated_gif(nobrand_src, wp4 / "contents" / "images" / "1280x720.gif", branded=False)
    img2.save(wp4 / "contents" / "images" / "static-fallback.png", optimize=True)
    img2.resize((400, 225), Image.Resampling.LANCZOS).save(wp4 / "contents" / "screenshot.png")

    # 5. Agnes Tachyon Dance (Desktop Wallpaper Option ONLY)
    generate_agnes_tachyon_dance_wallpaper(nobrand_src)


def update_plymouth_and_pixmaps(emblem: Image.Image) -> None:
    """Sync the official extracted GanOS emblem across pixmaps and Plymouth `ganos-gui`."""
    PIXMAPS_DIR.mkdir(parents=True, exist_ok=True)
    emblem.resize((256, 256), Image.Resampling.LANCZOS).save(PIXMAPS_DIR / "ganos-logo.png")

    if PLYMOUTH_GUI_DIR.exists():
        emblem.resize((160, 160), Image.Resampling.LANCZOS).save(PLYMOUTH_GUI_DIR / "logo.png")


def main() -> None:
    print("[GanOS] Extracting official GanOS circular emblem...")
    emblem = extract_official_emblem()
    PREVIEW_DIR.mkdir(parents=True, exist_ok=True)
    emblem.save(PREVIEW_DIR / "ganos_emblem_extracted.png")

    print("[GanOS] Updating system pixmaps & Plymouth ganos-gui emblem...")
    update_plymouth_and_pixmaps(emblem)

    print("[GanOS] Generating custom GanOS Obsidian GRUB 2 theme...")
    generate_grub_theme(emblem)

    print("[GanOS] Generating Calamares branding (GanOS left + Konqi right) & custom icons...")
    generate_calamares_assets(emblem)

    print("[GanOS] Generating GanOS Obsidian static, animated, and Agnes Tachyon desktop wallpapers...")
    generate_wallpapers()

    print("[GanOS] All visual assets generated successfully!")


if __name__ == "__main__":
    main()
