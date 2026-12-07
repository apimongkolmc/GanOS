#!/usr/bin/env python3
# SPDX-License-Identifier: GPL-3.0-or-later
"""
GanOS 27.0.0 Obsidian — Alpha 3 Master Branding & Boot Splash Asset Generator
Generates:
  1. Multi-resolution official GanOS circular emblem icons (16..512px) across
     hicolor AND custom `GanOS-Obsidian` icon theme (replaces default KDE
     Application Launcher icon cleanly across User x64, User ARM64, Starter & Legacy).
  2. Original GanOS ASCII artwork for Fastfetch & Neofetch (based on the circular emblem).
  3. Alpha 3 Plymouth Boot Screens with Material 3 Expressive wavy loading bar:
       - `ganos-uefi` (two-step, UseFirmwareBackground=true): preserves UEFI ACPI BGRT
         manufacturer logo at its firmware-defined position (or blank if absent),
         displays Material 3 Expressive loading bar + GanOS logo & name at bottom.
       - `ganos-bios` (script): centered GanOS logo + GanOS wordmark + Material 3
         Expressive loading bar underneath + version & edition label at bottom.
  4. Original gentle looping synth audio track for Agnes Tachyon desktop wallpaper
     (used ONLY when user explicitly enables with-sound mode; disabled by default).
"""

from __future__ import annotations

import math
import os
import struct
import wave
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter, ImageFont

REPO_ROOT = Path(__file__).resolve().parent.parent
SHARED_CHROOT = REPO_ROOT / "config" / "includes.chroot"
USER_CHROOT = REPO_ROOT / "editions" / "user" / "includes.chroot"
PREVIEW_DIR = REPO_ROOT / "assets" / "previews"

HICOLOR_DIR = SHARED_CHROOT / "usr" / "share" / "icons" / "hicolor"
ICON_THEME_DIR = SHARED_CHROOT / "usr" / "share" / "icons" / "GanOS-Obsidian"
PIXMAPS_DIR = SHARED_CHROOT / "usr" / "share" / "pixmaps"
ASCII_DIR = SHARED_CHROOT / "usr" / "share" / "ganos" / "ascii"

PLYMOUTH_ROOT = SHARED_CHROOT / "usr" / "share" / "plymouth" / "themes"
PLYMOUTH_UEFI = PLYMOUTH_ROOT / "ganos-uefi"
PLYMOUTH_BIOS = PLYMOUTH_ROOT / "ganos-bios"
PLYMOUTH_GUI = PLYMOUTH_ROOT / "ganos-gui"

AGNES_AUDIO_DIR = USER_CHROOT / "usr" / "share" / "wallpapers" / "GanOS-AgnesTachyon-Dance" / "contents" / "audio"

ICON_SIZES = (16, 22, 24, 32, 48, 64, 128, 256, 512)


def load_font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    candidates = (
        [
            "/usr/share/fonts/truetype/inter/Inter-Bold.ttf",
            "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
            "/usr/share/fonts/truetype/liberation/LiberationSans-Bold.ttf",
        ]
        if bold
        else [
            "/usr/share/fonts/truetype/inter/Inter-Regular.ttf",
            "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf",
            "/usr/share/fonts/truetype/liberation/LiberationSans-Regular.ttf",
        ]
    )
    for path in candidates:
        if os.path.exists(path):
            try:
                return ImageFont.truetype(path, size)
            except OSError:
                continue
    return ImageFont.load_default()


def load_emblem() -> Image.Image:
    emblem_path = PREVIEW_DIR / "ganos_emblem_extracted.png"
    if not emblem_path.is_file():
        emblem_path = PIXMAPS_DIR / "ganos-logo.png"
    return Image.open(emblem_path).convert("RGBA")


def generate_icon_theme(emblem: Image.Image) -> None:
    """Install crisp multi-resolution GanOS emblems into hicolor & GanOS-Obsidian icon theme."""
    PIXMAPS_DIR.mkdir(parents=True, exist_ok=True)
    emblem.resize((256, 256), Image.Resampling.LANCZOS).save(PIXMAPS_DIR / "ganos-logo.png", optimize=True)

    place_names = (
        "start-here-ganos.png",
        "start-here-kde.png",
        "start-here-kde-symbolic.png",
        "start-here-branding.png",
        "start-here.png",
        "distributor-logo.png",
        "distributor-logo-debian.png",
    )
    app_names = (
        "ganos-logo.png",
        "start-here-ganos.png",
        "distributor-logo.png",
    )

    dirs_list: list[str] = []
    section_blocks: list[str] = []

    for sz in ICON_SIZES:
        resized = emblem.resize((sz, sz), Image.Resampling.LANCZOS)
        # Subtle sharpening for tiny taskbar sizes (16-32px) so the circular G stays razor-crisp
        if sz <= 32:
            resized = resized.filter(ImageFilter.UnsharpMask(radius=0.8, percent=90, threshold=2))

        # 1. hicolor (universal fallback across KDE, Xfce, Hyprland, Calamares)
        h_apps = HICOLOR_DIR / f"{sz}x{sz}" / "apps"
        h_places = HICOLOR_DIR / f"{sz}x{sz}" / "places"
        h_apps.mkdir(parents=True, exist_ok=True)
        h_places.mkdir(parents=True, exist_ok=True)
        resized.save(h_apps / "ganos-logo.png", optimize=True)
        resized.save(h_places / "start-here-ganos.png", optimize=True)

        # 2. GanOS-Obsidian icon theme (inherits breeze-dark, breeze, hicolor)
        t_apps = ICON_THEME_DIR / f"{sz}x{sz}" / "apps"
        t_places = ICON_THEME_DIR / f"{sz}x{sz}" / "places"
        t_apps.mkdir(parents=True, exist_ok=True)
        t_places.mkdir(parents=True, exist_ok=True)

        for name in app_names:
            resized.save(t_apps / name, optimize=True)
        for name in place_names:
            resized.save(t_places / name, optimize=True)

        for ctx_dir, ctx_name in ((f"{sz}x{sz}/apps", "Applications"), (f"{sz}x{sz}/places", "Places")):
            dirs_list.append(ctx_dir)
            section_blocks.append(
                f"[{ctx_dir}]\n"
                f"Context={ctx_name}\n"
                f"Size={sz}\n"
                f"MinSize={max(8, sz // 2)}\n"
                f"MaxSize={sz * 2}\n"
                f"Type=Scalable\n"
            )

    index_theme = (
        "[Icon Theme]\n"
        "Name=GanOS Obsidian\n"
        "Comment=Official GanOS 27.0.0 Obsidian icon theme preserving KDE Breeze Dark icons with official GanOS branding\n"
        "Inherits=breeze-dark,breeze,hicolor\n"
        "Example=start-here-ganos\n"
        "FollowsColorScheme=true\n"
        f"Directories={','.join(dirs_list)}\n\n"
        + "\n".join(section_blocks)
    )
    (ICON_THEME_DIR / "index.theme").write_text(index_theme, encoding="utf-8")


def generate_ascii_artwork() -> None:
    """Create original GanOS circular orbital G ASCII artwork for Fastfetch & Neofetch."""
    ASCII_DIR.mkdir(parents=True, exist_ok=True)

    # Fastfetch colorized ASCII ($1=cyan, $2=magenta/purple, $3=bright_cyan, $4=bright_magenta)
    fastfetch_ascii = (
        "        $3o$1──────────$3o\n"
        "     $1.─'  $3▄▄██████▄▄  $2'─.\n"
        "   $1.'   $3▄██▀▀    ▀▀██▄   $2'.\n"
        "  $1/   $3▄██▀          ▀██▄   $4o\n"
        " $3o   $1███    $3▄▄▄▄▄▄    $2▀█   $2\\\n"
        " $1|   $1███   $3██▀▀▀▀▀▀        $2|\n"
        " $1|   $1███   $3██  $4▄▄▄▄▄▄▄     $2|\n"
        " $1|   $1███   $3██  $4▀▀▀████     $2|\n"
        " $1|   $1███   $2▀██▄▄▄▄▄███     $2|\n"
        " $1\\   $2▀██▄    $2▀▀▀▀▀▀███    $4o\n"
        "  $3o   $2▀██▄        ▄██▀   $2/\n"
        "   $1'.   $2▀▀██▄▄▄▄██▀▀   $2.'\n"
        "     $2'─.   $4▀▀▀▀▀▀   $2.─'\n"
        "        $4o$2──────────$3o\n"
        "     $3G a n O S  $42 7 . 0\n"
        "       $2O B S I D I A N\n"
    )
    (ASCII_DIR / "ganos-logo.txt").write_text(fastfetch_ascii, encoding="utf-8")

    # Plain / Neofetch-ready version using ${c1}/${c2}/${c3}/${c4} variables
    neofetch_ascii = (
        fastfetch_ascii
        .replace("$1", "${c1}")
        .replace("$2", "${c2}")
        .replace("$3", "${c3}")
        .replace("$4", "${c4}")
    )
    (ASCII_DIR / "ganos-logo-neofetch.txt").write_text(neofetch_ascii, encoding="utf-8")

    plain_ascii = (
        fastfetch_ascii
        .replace("$1", "")
        .replace("$2", "")
        .replace("$3", "")
        .replace("$4", "")
    )
    (ASCII_DIR / "ganos-logo-plain.txt").write_text(plain_ascii, encoding="utf-8")


def render_m3_expressive_bar_frame(frame_idx: int, total_frames: int = 48, width: int = 360, height: int = 36) -> Image.Image:
    """
    Render a single frame of a Material 3 Expressive-inspired wavy loading bar:
      - Soft Obsidian pill background track with Material 3 stop-indicator dot on the right
      - Smooth sinusoidal expressive active wave sweeping smoothly across the bar
        with Obsidian purple (#7C3AED) -> violet (#A855F7) -> electric cyan (#22D3EE) gradient
    """
    # Supersample 2x for crisp anti-aliased curves
    s = 2
    W, H = width * s, height * s
    img = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    pad_x = 18 * s
    cy = H // 2
    track_h = 6 * s

    # Inactive track (right/full span) — dark Obsidian plum-slate
    d.rounded_rectangle(
        [pad_x, cy - track_h // 2, W - pad_x, cy + track_h // 2],
        radius=track_h // 2,
        fill=(48, 38, 74, 210),
    )

    # Material 3 Expressive end stop-indicator dot
    dot_r = 4 * s
    dot_x = W - pad_x - dot_r
    d.ellipse([dot_x - dot_r, cy - dot_r, dot_x + dot_r, cy + dot_r], fill=(167, 139, 250, 220))

    # Sweeping expressive active wave segment (seamless 48-frame loop)
    phase = (frame_idx / total_frames) * 2.0 * math.pi
    t_norm = frame_idx / total_frames
    # Smooth ping-pong + travel feel: active segment glides left-to-right seamlessly
    span_w = (W - 2 * pad_x)
    seg_len = span_w * (0.34 + 0.10 * math.sin(phase))
    seg_center = pad_x + ((t_norm * (span_w + seg_len)) - seg_len / 2.0)
    x_start = max(pad_x, int(seg_center - seg_len / 2.0))
    x_end = min(W - pad_x - 14 * s, int(seg_center + seg_len / 2.0))

    # Glow layer behind the wave
    glow = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    gd = ImageDraw.Draw(glow)

    if x_end > x_start + 8:
        wave_amp = 4.6 * s
        wave_freq = 0.055 / s
        pts: list[tuple[float, float]] = []
        for x in range(x_start, x_end + 1, 2):
            u = (x - x_start) / max(1, (x_end - x_start))
            # Taper amplitude softly at both caps for authentic Material 3 Expressive wavy bar
            env = math.sin(u * math.pi) ** 0.55
            y = cy + math.sin(x * wave_freq - phase * 3.0) * wave_amp * env
            pts.append((float(x), float(y)))

        stroke_w = int(6.5 * s)
        for i in range(len(pts) - 1):
            u = i / max(1, len(pts) - 1)
            # Obsidian purple (#7C3AED) -> bright violet (#C084FC) -> electric cyan (#22D3EE)
            if u < 0.55:
                f = u / 0.55
                col = (
                    int(124 + (192 - 124) * f),
                    int(58 + (132 - 58) * f),
                    int(237 + (252 - 237) * f),
                    255,
                )
            else:
                f = (u - 0.55) / 0.45
                col = (
                    int(192 + (34 - 192) * f),
                    int(132 + (211 - 132) * f),
                    int(252 + (238 - 252) * f),
                    255,
                )
            gd.line([pts[i], pts[i + 1]], fill=(col[0], col[1], col[2], 140), width=stroke_w + 8)
            d.line([pts[i], pts[i + 1]], fill=col, width=stroke_w)

        # Smooth round endcaps on the wave
        r_cap = stroke_w // 2
        p0, p1 = pts[0], pts[-1]
        d.ellipse([p0[0] - r_cap, p0[1] - r_cap, p0[0] + r_cap, p0[1] + r_cap], fill=(124, 58, 237, 255))
        d.ellipse([p1[0] - r_cap, p1[1] - r_cap, p1[0] + r_cap, p1[1] + r_cap], fill=(34, 211, 238, 255))

    glow = glow.filter(ImageFilter.GaussianBlur(radius=4 * s))
    out = Image.alpha_composite(glow, img)
    return out.resize((width, height), Image.Resampling.LANCZOS)


def render_uefi_watermark(emblem: Image.Image) -> Image.Image:
    """Compact horizontal GanOS Logo + Name lockup for bottom of UEFI boot splash."""
    w, h = 380, 68
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    logo_s = 50
    logo = emblem.resize((logo_s, logo_s), Image.Resampling.LANCZOS)
    img.paste(logo, (48, (h - logo_s) // 2), logo)

    f_title = load_font(30, bold=True)
    f_sub = load_font(12, bold=False)
    d.text((112, 11), "Gan", fill=(248, 250, 252, 255), font=f_title)
    gan_w = d.textbbox((112, 11), "Gan", font=f_title)[2]
    d.text((gan_w, 11), "OS", fill=(34, 211, 238, 255), font=f_title)
    d.text((113, 45), "27.0.0  •  OBSIDIAN", fill=(196, 181, 253, 215), font=f_sub)
    return img


def render_wordmark() -> Image.Image:
    w, h = 240, 56
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    f = load_font(40, bold=True)
    b1 = d.textbbox((0, 0), "Gan", font=f)
    b2 = d.textbbox((0, 0), "OS", font=f)
    total_w = (b1[2] - b1[0]) + (b2[2] - b2[0])
    x0 = (w - total_w) // 2
    d.text((x0, 4), "Gan", fill=(248, 250, 252, 255), font=f)
    d.text((x0 + (b1[2] - b1[0]), 4), "OS", fill=(34, 211, 238, 255), font=f)
    return img


def render_edition_footer(label: str) -> Image.Image:
    w, h = 640, 38
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    f = load_font(16, bold=False)
    d.text((w // 2, h // 2), label, fill=(216, 180, 254, 235), font=f, anchor="mm")
    return img


def render_dialog_primitives(dest_dir: Path) -> None:
    """Create crisp Obsidian-themed LUKS passphrase dialog sprites for Plymouth."""
    # Dialog box
    box = Image.new("RGBA", (460, 128), (0, 0, 0, 0))
    bd = ImageDraw.Draw(box)
    bd.rounded_rectangle([2, 2, 458, 126], radius=16, fill=(24, 18, 42, 240), outline=(124, 58, 237, 220), width=2)
    box.save(dest_dir / "box.png", optimize=True)

    # Password entry field
    entry = Image.new("RGBA", (352, 36), (0, 0, 0, 0))
    ed = ImageDraw.Draw(entry)
    ed.rounded_rectangle([1, 1, 350, 34], radius=10, fill=(14, 11, 24, 255), outline=(167, 139, 250, 180), width=1)
    entry.save(dest_dir / "entry.png", optimize=True)

    # Lock icon
    lock = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    ld = ImageDraw.Draw(lock)
    ld.arc([9, 4, 23, 18], start=180, end=0, fill=(34, 211, 238, 255), width=3)
    ld.rounded_rectangle([6, 13, 26, 28], radius=4, fill=(124, 58, 237, 255), outline=(224, 231, 255, 220), width=1)
    lock.save(dest_dir / "lock.png", optimize=True)

    # Bullet dot
    bul = Image.new("RGBA", (10, 10), (0, 0, 0, 0))
    ImageDraw.Draw(bul).ellipse([1, 1, 8, 8], fill=(34, 211, 238, 255))
    bul.save(dest_dir / "bullet.png", optimize=True)

    # Minimal optional two-step glyphs
    for name in ("capslock.png", "keyboard.png", "keymap-render.png"):
        tiny = Image.new("RGBA", (20, 20), (0, 0, 0, 0))
        ImageDraw.Draw(tiny).rounded_rectangle([2, 2, 17, 17], radius=4, outline=(196, 181, 253, 200), width=2)
        tiny.save(dest_dir / name, optimize=True)


def generate_alpha3_plymouth_themes(emblem: Image.Image) -> None:
    """Generate both `ganos-uefi` (BGRT + no-logo UEFI) and `ganos-bios` (Legacy BIOS) themes."""
    for d in (PLYMOUTH_UEFI, PLYMOUTH_BIOS, PLYMOUTH_GUI):
        d.mkdir(parents=True, exist_ok=True)

    total_frames = 48
    bar_frames = [render_m3_expressive_bar_frame(i, total_frames) for i in range(total_frames)]
    watermark = render_uefi_watermark(emblem)
    wordmark = render_wordmark()
    footer_default = render_edition_footer("Alpha 3  |  KDE Desktop Edition")
    logo_164 = emblem.resize((164, 164), Image.Resampling.LANCZOS)

    # --- 1. ganos-uefi (Plymouth two-step module: UEFI with BGRT & UEFI without BGRT) ---
    for i, fr in enumerate(bar_frames, 1):
        fr.save(PLYMOUTH_UEFI / f"throbber-{i:04d}.png", optimize=True)
    watermark.save(PLYMOUTH_UEFI / "watermark.png", optimize=True)
    render_dialog_primitives(PLYMOUTH_UEFI)

    (PLYMOUTH_UEFI / "ganos-uefi.plymouth").write_text(
        "[Plymouth Theme]\n"
        "Name=GanOS Alpha 3 UEFI\n"
        "Description=GanOS 27.0.0 Obsidian UEFI Boot Splash (Preserves OEM BGRT Logo + Material 3 Expressive Loading Bar)\n"
        "ModuleName=two-step\n\n"
        "[two-step]\n"
        "Font=Inter 12\n"
        "TitleFont=Inter 24\n"
        "ImageDir=/usr/share/plymouth/themes/ganos-uefi\n"
        "DialogHorizontalAlignment=.5\n"
        "DialogVerticalAlignment=.42\n"
        "TitleHorizontalAlignment=.5\n"
        "TitleVerticalAlignment=.42\n"
        "HorizontalAlignment=.5\n"
        "VerticalAlignment=.80\n"
        "WatermarkHorizontalAlignment=.5\n"
        "WatermarkVerticalAlignment=.92\n"
        "Transition=none\n"
        "TransitionDuration=0.0\n"
        "BackgroundStartColor=0x000000\n"
        "BackgroundEndColor=0x000000\n"
        "ProgressBarBackgroundColor=0x30264a\n"
        "ProgressBarForegroundColor=0x8b5cf6\n"
        "DialogClearsFirmwareBackground=true\n"
        "MessageBelowAnimation=true\n\n"
        "[boot-up]\n"
        "UseEndAnimation=false\n"
        "UseFirmwareBackground=true\n\n"
        "[shutdown]\n"
        "UseEndAnimation=false\n"
        "UseFirmwareBackground=true\n\n"
        "[reboot]\n"
        "UseEndAnimation=false\n"
        "UseFirmwareBackground=true\n\n"
        "[updates]\n"
        "SuppressMessages=true\n"
        "ProgressBarShowPercentComplete=true\n"
        "UseProgressBar=true\n"
        "Title=Installing GanOS Updates...\n"
        "SubTitle=Do not turn off your computer\n",
        encoding="utf-8",
    )

    # --- 2. ganos-bios (Plymouth script module: Legacy BIOS centered logo + M3 bar + bottom edition) ---
    logo_164.save(PLYMOUTH_BIOS / "logo.png", optimize=True)
    wordmark.save(PLYMOUTH_BIOS / "wordmark.png", optimize=True)
    footer_default.save(PLYMOUTH_BIOS / "edition-footer.png", optimize=True)
    for i, fr in enumerate(bar_frames):
        fr.save(PLYMOUTH_BIOS / f"m3bar-{i:02d}.png", optimize=True)
    render_dialog_primitives(PLYMOUTH_BIOS)

    (PLYMOUTH_BIOS / "ganos-bios.plymouth").write_text(
        "[Plymouth Theme]\n"
        "Name=GanOS Alpha 3 Legacy BIOS\n"
        "Description=GanOS 27.0.0 Obsidian Legacy BIOS Boot Splash (Centered Emblem + Material 3 Expressive Bar + Edition Footer)\n"
        "ModuleName=script\n\n"
        "[script]\n"
        "ImageDir=/usr/share/plymouth/themes/ganos-bios\n"
        "ScriptFile=/usr/share/plymouth/themes/ganos-bios/ganos-bios.script\n"
        "ConsoleLogBackgroundColor=0x00000000\n",
        encoding="utf-8",
    )

    (PLYMOUTH_BIOS / "ganos-bios.script").write_text(
        """# SPDX-License-Identifier: GPL-3.0-or-later
# GanOS 27.0.0 Obsidian — Alpha 3 Legacy BIOS Plymouth Script Theme
# Layout:
#   Center : GanOS Logo + GanOS Wordmark
#   Below  : Material 3 Expressive wavy loading bar
#   Bottom : Release version & Edition (e.g., Alpha 3 | KDE Desktop Edition)

Window.SetBackgroundTopColor(0.035, 0.027, 0.071);
Window.SetBackgroundBottomColor(0.075, 0.051, 0.141);

win_x = Window.GetX();
win_y = Window.GetY();
win_w = Window.GetWidth();
win_h = Window.GetHeight();

# 1. Centered GanOS Emblem
logo.image = Image("logo.png");
logo.sprite = Sprite(logo.image);
logo.x = win_x + win_w / 2 - logo.image.GetWidth() / 2;
logo.y = win_y + win_h * 0.35 - logo.image.GetHeight() / 2;
logo.sprite.SetPosition(logo.x, logo.y, 10);

# 2. Centered GanOS Name directly beneath logo
wordmark.image = Image("wordmark.png");
wordmark.sprite = Sprite(wordmark.image);
wordmark.x = win_x + win_w / 2 - wordmark.image.GetWidth() / 2;
wordmark.y = win_y + win_h * 0.51 - wordmark.image.GetHeight() / 2;
wordmark.sprite.SetPosition(wordmark.x, wordmark.y, 10);

# 3. 48-Frame Material 3 Expressive Wavy Loading Bar
bar.frame_count = 48;
for (i = 0; i < bar.frame_count; i++)
  {
    if (i < 10)
      bar.frames[i] = Image("m3bar-0" + i + ".png");
    else
      bar.frames[i] = Image("m3bar-" + i + ".png");
  }
bar.sprite = Sprite(bar.frames[0]);
bar.x = win_x + win_w / 2 - bar.frames[0].GetWidth() / 2;
bar.y = win_y + win_h * 0.63 - bar.frames[0].GetHeight() / 2;
bar.sprite.SetPosition(bar.x, bar.y, 10);
bar.tick = 0;

# 4. Version & Edition Footer at Bottom
footer.image = Image("edition-footer.png");
footer.sprite = Sprite(footer.image);
footer.x = win_x + win_w / 2 - footer.image.GetWidth() / 2;
footer.y = win_y + win_h * 0.90 - footer.image.GetHeight() / 2;
footer.sprite.SetPosition(footer.x, footer.y, 10);

status = "normal";

fun refresh_callback ()
  {
    bar.tick++;
    frame_idx = Math.Int(bar.tick / 2) % bar.frame_count;
    bar.sprite.SetImage(bar.frames[frame_idx]);

    if (status == "normal")
      bar.sprite.SetOpacity(1);
    else
      bar.sprite.SetOpacity(0);
  }

Plymouth.SetRefreshFunction(refresh_callback);

# LUKS Disk Encryption Passphrase Dialog
fun dialog_setup ()
  {
    local.box;
    local.lock;
    local.entry;
    local.prompt_sprite;

    box.image = Image("box.png");
    lock.image = Image("lock.png");
    entry.image = Image("entry.png");

    box.sprite = Sprite(box.image);
    box.x = win_x + win_w / 2 - box.image.GetWidth() / 2;
    box.y = win_y + win_h * 0.66 - box.image.GetHeight() / 2;
    box.z = 10000;
    box.sprite.SetPosition(box.x, box.y, box.z);

    lock.sprite = Sprite(lock.image);
    lock.x = box.x + 28;
    lock.y = box.y + box.image.GetHeight() - 52;
    lock.z = box.z + 1;
    lock.sprite.SetPosition(lock.x, lock.y, lock.z);

    entry.sprite = Sprite(entry.image);
    entry.x = lock.x + lock.image.GetWidth() + 14;
    entry.y = lock.y + lock.image.GetHeight() / 2 - entry.image.GetHeight() / 2;
    entry.z = box.z + 1;
    entry.sprite.SetPosition(entry.x, entry.y, entry.z);

    prompt_sprite = Sprite();
    prompt_sprite.SetPosition(box.x + 28, box.y + 18, box.z + 2);

    global.dialog.box = box;
    global.dialog.lock = lock;
    global.dialog.entry = entry;
    global.dialog.prompt_sprite = prompt_sprite;
    global.dialog.bullet_image = Image("bullet.png");
    dialog_opacity(1);
  }

fun dialog_opacity (opacity)
  {
    dialog.box.sprite.SetOpacity(opacity);
    dialog.lock.sprite.SetOpacity(opacity);
    dialog.entry.sprite.SetOpacity(opacity);
    dialog.prompt_sprite.SetOpacity(opacity);
    for (index = 0; dialog.bullet[index]; index++)
      dialog.bullet[index].sprite.SetOpacity(opacity);
  }

fun display_normal_callback ()
  {
    global.status = "normal";
    if (global.dialog)
      dialog_opacity(0);
  }

fun display_password_callback (prompt, bullets)
  {
    global.status = "password";
    if (!global.dialog)
      dialog_setup();
    else
      dialog_opacity(1);

    if (prompt)
      {
        prompt_img = Image.Text(prompt, 0.90, 0.88, 0.98);
        dialog.prompt_sprite.SetImage(prompt_img);
      }

    max_bullets = 20;
    shown_bullets = bullets;
    if (shown_bullets > max_bullets)
      shown_bullets = max_bullets;

    for (index = 0; dialog.bullet[index] || index < shown_bullets; index++)
      {
        if (!dialog.bullet[index])
          {
            dialog.bullet[index].sprite = Sprite(dialog.bullet_image);
            dialog.bullet[index].x = dialog.entry.x + 12 + index * 14;
            dialog.bullet[index].y = dialog.entry.y + dialog.entry.image.GetHeight() / 2 - dialog.bullet_image.GetHeight() / 2;
            dialog.bullet[index].z = dialog.entry.z + 2;
            dialog.bullet[index].sprite.SetPosition(dialog.bullet[index].x, dialog.bullet[index].y, dialog.bullet[index].z);
          }
        if (index < shown_bullets)
          dialog.bullet[index].sprite.SetOpacity(1);
        else
          dialog.bullet[index].sprite.SetOpacity(0);
      }
  }

Plymouth.SetDisplayNormalFunction(display_normal_callback);
Plymouth.SetDisplayPasswordFunction(display_password_callback);

message_sprite = Sprite();
message_sprite.SetPosition(win_x + 24, win_y + win_h - 32, 10000);

fun display_message_callback (text)
  {
    msg_img = Image.Text(text, 0.78, 0.72, 0.95);
    message_sprite.SetImage(msg_img);
    message_sprite.SetOpacity(1);
  }

fun hide_message_callback (text)
  {
    message_sprite.SetOpacity(0);
  }

Plymouth.SetDisplayMessageFunction(display_message_callback);
Plymouth.SetHideMessageFunction(hide_message_callback);

fun quit_callback ()
  {
    logo.sprite.SetOpacity(1);
    wordmark.sprite.SetOpacity(1);
    bar.sprite.SetOpacity(0);
  }

Plymouth.SetQuitFunction(quit_callback);
""",
        encoding="utf-8",
    )

    # Keep ganos-gui synced with Alpha 3 BIOS layout for explicit fallback compatibility
    logo_164.save(PLYMOUTH_GUI / "logo.png", optimize=True)
    wordmark.save(PLYMOUTH_GUI / "wordmark.png", optimize=True)
    footer_default.save(PLYMOUTH_GUI / "edition-footer.png", optimize=True)

    # --- 3. Generate Visual Preview Mockups of all 3 Boot Modes ---
    PREVIEW_DIR.mkdir(parents=True, exist_ok=True)
    sample_bar = bar_frames[18]

    # Preview A: UEFI with Manufacturer Logo (BGRT preserved at firmware top-center position)
    p_bgrt = Image.new("RGBA", (1280, 720), (0, 0, 0, 255))
    pd = ImageDraw.Draw(p_bgrt)
    pd.rounded_rectangle([540, 175, 740, 265], radius=14, outline=(120, 125, 138, 220), width=2)
    pd.text((640, 220), "OEM / UEFI LOGO", fill=(210, 215, 225, 240), font=load_font(18, bold=True), anchor="mm")
    p_bgrt.paste(sample_bar, (640 - sample_bar.width // 2, int(720 * 0.80) - sample_bar.height // 2), sample_bar)
    p_bgrt.paste(watermark, (640 - watermark.width // 2, int(720 * 0.92) - watermark.height // 2), watermark)
    p_bgrt.convert("RGB").save(PREVIEW_DIR / "boot_alpha3_uefi_bgrt.png", optimize=True)

    # Preview B: UEFI without Manufacturer Logo (top area blank)
    p_nologo = Image.new("RGBA", (1280, 720), (0, 0, 0, 255))
    p_nologo.paste(sample_bar, (640 - sample_bar.width // 2, int(720 * 0.80) - sample_bar.height // 2), sample_bar)
    p_nologo.paste(watermark, (640 - watermark.width // 2, int(720 * 0.92) - watermark.height // 2), watermark)
    p_nologo.convert("RGB").save(PREVIEW_DIR / "boot_alpha3_uefi_nologo.png", optimize=True)

    # Preview C: Legacy BIOS (centered GanOS logo + name + M3 Expressive bar + bottom edition)
    p_bios = Image.new("RGBA", (1280, 720), (9, 7, 18, 255))
    # Vertical gradient matching ganos-bios.script
    bpx = p_bios.load()
    for y in range(720):
        t = y / 719.0
        r = int(9 + (19 - 9) * t)
        g = int(7 + (13 - 7) * t)
        b = int(18 + (36 - 18) * t)
        for x in range(1280):
            bpx[x, y] = (r, g, b, 255)
    p_bios.paste(logo_164, (640 - logo_164.width // 2, int(720 * 0.35) - logo_164.height // 2), logo_164)
    p_bios.paste(wordmark, (640 - wordmark.width // 2, int(720 * 0.51) - wordmark.height // 2), wordmark)
    p_bios.paste(sample_bar, (640 - sample_bar.width // 2, int(720 * 0.63) - sample_bar.height // 2), sample_bar)
    p_bios.paste(footer_default, (640 - footer_default.width // 2, int(720 * 0.90) - footer_default.height // 2), footer_default)
    p_bios.convert("RGB").save(PREVIEW_DIR / "boot_alpha3_legacy_bios.png", optimize=True)


def generate_agnes_tachyon_audio_loop() -> None:
    """
    Synthesize a clean, pleasant, original 4-second seamless chiptune-synth dance loop
    (128 BPM) for Agnes Tachyon Desktop Wallpaper with-sound mode (disabled by default).
    """
    AGNES_AUDIO_DIR.mkdir(parents=True, exist_ok=True)
    out_wav = AGNES_AUDIO_DIR / "dance-loop.wav"

    sample_rate = 22050
    bpm = 128.0
    step_sec = 60.0 / bpm / 2.0  # eighth notes
    # Upbeat 16-step synth melody (Hz) — original cheerful progression (C5/G4/A4/F4)
    melody = [
        523.25, 659.25, 783.99, 659.25,
        587.33, 698.46, 880.00, 698.46,
        523.25, 659.25, 783.99, 1046.50,
        880.00, 783.99, 659.25, 587.33,
    ]
    bass = [
        130.81, 130.81, 196.00, 196.00,
        146.83, 146.83, 220.00, 220.00,
        130.81, 130.81, 196.00, 196.00,
        174.61, 174.61, 196.00, 196.00,
    ]

    frames = bytearray()
    total_steps = len(melody)
    for idx in range(total_steps):
        n_samples = int(round(sample_rate * step_sec))
        f_m = melody[idx]
        f_b = bass[idx]
        for s in range(n_samples):
            t = s / sample_rate
            # Gentle pluck envelope
            env = min(1.0, t / 0.015) * math.exp(-t * 4.5)
            lead = (math.sin(2 * math.pi * f_m * t) * 0.65 + math.sin(4 * math.pi * f_m * t) * 0.20) * env
            low = math.sin(2 * math.pi * f_b * t) * 0.35 * min(1.0, t / 0.01) * math.exp(-t * 3.0)
            val = (lead + low) * 0.22  # gentle volume
            sample = max(-32767, min(32767, int(val * 32767)))
            frames.extend(struct.pack("<h", sample))

    with wave.open(str(out_wav), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sample_rate)
        wf.writeframes(bytes(frames))


def main() -> None:
    emblem = load_emblem()
    print("[GanOS Alpha 3] Generating multi-resolution hicolor & GanOS-Obsidian icon theme...")
    generate_icon_theme(emblem)
    print("[GanOS Alpha 3] Generating original GanOS ASCII artwork (Fastfetch & Neofetch)...")
    generate_ascii_artwork()
    print("[GanOS Alpha 3] Generating UEFI BGRT & Legacy BIOS Material 3 Expressive Plymouth themes...")
    generate_alpha3_plymouth_themes(emblem)
    print("[GanOS Alpha 3] Generating Agnes Tachyon optional synth audio loop (disabled by default)...")
    generate_agnes_tachyon_audio_loop()
    print("[GanOS Alpha 3] Asset generation complete!")


if __name__ == "__main__":
    main()
