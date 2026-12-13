# SPDX-License-Identifier: GPL-3.0-or-later
"""GanOS 27.0.0 Obsidian — Shared PyQt6 Design System & OS Identity Helpers.

Provides consistent GanOS Obsidian purple/navy styling, dark/light theme
awareness (matching KDE Plasma color schemes), typography (Inter), cards,
status badges, and window helpers across all GanOS Beta 2 desktop apps.
"""

from __future__ import annotations

import os
import platform
import subprocess
from pathlib import Path
from typing import Dict

from PyQt6.QtCore import Qt
from PyQt6.QtGui import QFont, QIcon
from PyQt6.QtWidgets import (
    QApplication,
    QFrame,
    QHBoxLayout,
    QLabel,
    QVBoxLayout,
    QWidget,
)

GANOS_DISCLAIMER = (
    "GanOS and Debian GNU/Linux comes with ABSOLUTELY NO WARRANTY, "
    "to the extent permitted by applicable law"
)


def read_os_release() -> Dict[str, str]:
    """Parse /etc/os-release (or /usr/lib/os-release) into a key-value dict."""
    info: Dict[str, str] = {}
    for candidate in ("/etc/os-release", "/usr/lib/os-release"):
        p = Path(candidate)
        if not p.exists():
            continue
        try:
            for line in p.read_text(encoding="utf-8", errors="replace").splitlines():
                line = line.strip()
                if not line or line.startswith("#") or "=" not in line:
                    continue
                k, v = line.split("=", 1)
                info[k.strip()] = v.strip().strip('"').strip("'")
            break
        except OSError:
            continue
    return info


def get_ganos_identity() -> Dict[str, str]:
    """Return normalized GanOS version, codename, edition, stage, and arch."""
    osr = read_os_release()
    raw_arch = platform.machine().lower()
    arch_map = {
        "x86_64": "x86_64",
        "amd64": "x86_64",
        "aarch64": "aarch64",
        "arm64": "aarch64",
        "i386": "i386",
        "i686": "i386",
    }
    arch = arch_map.get(raw_arch, raw_arch)
    edition_file = Path("/etc/ganos-edition")
    edition_id = osr.get("VARIANT_ID", "")
    if not edition_id and edition_file.exists():
        try:
            edition_id = edition_file.read_text(encoding="utf-8").strip()
        except OSError:
            edition_id = ""
    return {
        "name": osr.get("NAME", "GanOS"),
        "full_name": osr.get("GANOS_FULL_NAME", "MCrganManOS"),
        "version": osr.get("VERSION_ID", "27.0.0"),
        "codename": osr.get("VERSION_CODENAME", "obsidian").title(),
        "stage": osr.get("GANOS_RELEASE_STAGE", "Beta 2"),
        "edition": osr.get("VARIANT", edition_id or "User x64"),
        "edition_id": edition_id or "user-x64",
        "base": osr.get("GANOS_BASE", "Debian 14 Forky"),
        "pretty_name": osr.get("PRETTY_NAME", "GanOS 27.0.0 Obsidian (Beta 2)"),
        "arch": arch,
    }


def detect_dark_mode() -> bool:
    """Detect whether the current KDE Plasma session prefers dark mode."""
    kdeglobals = Path.home() / ".config" / "kdeglobals"
    if kdeglobals.exists():
        try:
            text = kdeglobals.read_text(encoding="utf-8", errors="replace")
            for line in text.splitlines():
                if line.strip().startswith("ColorScheme="):
                    scheme = line.split("=", 1)[1].strip().lower()
                    if "light" in scheme and "dark" not in scheme and "obsidian" not in scheme:
                        return False
                    return True
        except OSError:
            pass
    try:
        out = subprocess.check_output(
            ["kreadconfig6", "--group", "General", "--key", "ColorScheme"],
            text=True,
            timeout=2,
            stderr=subprocess.DEVNULL,
        ).strip().lower()
        if out and "light" in out and "dark" not in out and "obsidian" not in out:
            return False
    except Exception:
        pass
    return True


def build_stylesheet(dark: bool = True) -> str:
    """Return the unified GanOS Obsidian QSS stylesheet."""
    if dark:
        bg = "#0D1021"
        surface = "#15122B"
        surface_alt = "#1C1838"
        border = "#2E2659"
        text = "#F3F0FF"
        muted = "#A59EC8"
        accent = "#7C3AED"
        accent_hover = "#8B5CF6"
        cyan = "#22D3EE"
        input_bg = "#100E24"
    else:
        bg = "#F5F3FF"
        surface = "#FFFFFF"
        surface_alt = "#EDE9FE"
        border = "#C4B5FD"
        text = "#1E1338"
        muted = "#5B4B8A"
        accent = "#6D28D9"
        accent_hover = "#7C3AED"
        cyan = "#0891B2"
        input_bg = "#FAF8FF"

    return f"""
    QMainWindow, QWidget#GanOSRoot {{
        background-color: {bg};
        color: {text};
        font-family: "Inter", "Noto Sans", "DejaVu Sans", sans-serif;
        font-size: 13px;
    }}
    QWidget {{
        color: {text};
        font-family: "Inter", "Noto Sans", "DejaVu Sans", sans-serif;
    }}
    QFrame#GanOSCard {{
        background-color: {surface};
        border: 1px solid {border};
        border-radius: 12px;
    }}
    QFrame#GanOSHeader {{
        background-color: {surface};
        border-bottom: 1px solid {border};
    }}
    QLabel#GanOSTitle {{
        font-size: 20px;
        font-weight: 700;
        color: {text};
    }}
    QLabel#GanOSSubtitle {{
        font-size: 12px;
        color: {muted};
    }}
    QLabel#GanOSSectionTitle {{
        font-size: 15px;
        font-weight: 700;
        color: {cyan};
    }}
    QLabel#GanOSMuted {{
        color: {muted};
        font-size: 12px;
    }}
    QPushButton {{
        background-color: {surface_alt};
        color: {text};
        border: 1px solid {border};
        border-radius: 8px;
        padding: 7px 14px;
        font-weight: 600;
    }}
    QPushButton:hover {{
        border-color: {cyan};
        background-color: {surface};
    }}
    QPushButton:disabled {{
        color: {muted};
        border-color: {border};
    }}
    QPushButton#PrimaryButton {{
        background-color: {accent};
        color: #FFFFFF;
        border: 1px solid {accent_hover};
    }}
    QPushButton#PrimaryButton:hover {{
        background-color: {accent_hover};
        border-color: {cyan};
    }}
    QPushButton#DangerButton {{
        background-color: #991B1B;
        color: #FFFFFF;
        border: 1px solid #DC2626;
    }}
    QPushButton#DangerButton:hover {{
        background-color: #B91C1C;
    }}
    QLineEdit, QTextEdit, QPlainTextEdit, QComboBox, QListWidget, QTreeWidget, QTableWidget {{
        background-color: {input_bg};
        color: {text};
        border: 1px solid {border};
        border-radius: 8px;
        padding: 6px;
        selection-background-color: {accent};
        selection-color: #FFFFFF;
    }}
    QHeaderView::section {{
        background-color: {surface_alt};
        color: {text};
        border: none;
        border-bottom: 1px solid {border};
        padding: 6px 8px;
        font-weight: 600;
    }}
    QTabWidget::pane {{
        border: 1px solid {border};
        border-radius: 10px;
        background-color: {surface};
        top: -1px;
    }}
    QTabBar::tab {{
        background-color: {surface_alt};
        color: {muted};
        border: 1px solid {border};
        border-bottom: none;
        border-top-left-radius: 8px;
        border-top-right-radius: 8px;
        padding: 8px 16px;
        margin-right: 4px;
        font-weight: 600;
    }}
    QTabBar::tab:selected {{
        background-color: {accent};
        color: #FFFFFF;
        border-color: {accent_hover};
    }}
    QProgressBar {{
        background-color: {input_bg};
        border: 1px solid {border};
        border-radius: 7px;
        text-align: center;
        color: {text};
        min-height: 18px;
    }}
    QProgressBar::chunk {{
        background-color: qlineargradient(x1:0, y1:0, x2:1, y2:0, stop:0 {accent}, stop:1 {cyan});
        border-radius: 6px;
    }}
    QCheckBox {{
        spacing: 8px;
        color: {text};
    }}
    QScrollArea {{
        border: none;
        background: transparent;
    }}
    QStatusBar {{
        background-color: {surface};
        color: {muted};
        border-top: 1px solid {border};
    }}
    """


def apply_ganos_theme(app: QApplication, icon_name: str = "start-here-ganos") -> bool:
    """Apply the GanOS Obsidian stylesheet, Inter font, and app icon."""
    dark = detect_dark_mode()
    app.setFont(QFont("Inter", 10))
    app.setStyleSheet(build_stylesheet(dark=dark))
    icon = load_ganos_icon(icon_name)
    if not icon.isNull():
        app.setWindowIcon(icon)
    return dark


def load_ganos_icon(icon_name: str) -> QIcon:
    """Load an icon from GanOS-Obsidian theme or fallback file paths."""
    icon = QIcon.fromTheme(icon_name)
    if not icon.isNull():
        return icon
    for candidate in (
        f"/usr/share/icons/GanOS-Obsidian/scalable/apps/{icon_name}.svg",
        f"/usr/share/icons/GanOS-Obsidian/64x64/places/{icon_name}.png",
        "/usr/share/pixmaps/ganos-logo.png",
    ):
        if os.path.exists(candidate):
            return QIcon(candidate)
    return QIcon()


def make_header(title: str, subtitle: str, icon_name: str, badge_text: str = "GanOS 27.0.0 Obsidian · Beta 2") -> QFrame:
    """Create a consistent GanOS Obsidian top header bar."""
    header = QFrame()
    header.setObjectName("GanOSHeader")
    layout = QHBoxLayout(header)
    layout.setContentsMargins(18, 12, 18, 12)
    layout.setSpacing(14)

    icon_lbl = QLabel()
    ic = load_ganos_icon(icon_name)
    if not ic.isNull():
        icon_lbl.setPixmap(ic.pixmap(40, 40))
    icon_lbl.setFixedSize(42, 42)
    layout.addWidget(icon_lbl)

    text_col = QVBoxLayout()
    text_col.setSpacing(2)
    title_lbl = QLabel(title)
    title_lbl.setObjectName("GanOSTitle")
    sub_lbl = QLabel(subtitle)
    sub_lbl.setObjectName("GanOSSubtitle")
    text_col.addWidget(title_lbl)
    text_col.addWidget(sub_lbl)
    layout.addLayout(text_col, 1)

    badge = QLabel(badge_text)
    badge.setStyleSheet(
        "background-color: #2D1B4E; color: #22D3EE; border: 1px solid #7C3AED; "
        "border-radius: 10px; padding: 4px 10px; font-size: 11px; font-weight: 700;"
    )
    badge.setAlignment(Qt.AlignmentFlag.AlignCenter)
    layout.addWidget(badge)
    return header


def make_card(title: str = "") -> tuple[QFrame, QVBoxLayout]:
    """Create a styled GanOS Obsidian rounded card container."""
    card = QFrame()
    card.setObjectName("GanOSCard")
    vbox = QVBoxLayout(card)
    vbox.setContentsMargins(16, 14, 16, 14)
    vbox.setSpacing(10)
    if title:
        lbl = QLabel(title)
        lbl.setObjectName("GanOSSectionTitle")
        vbox.addWidget(lbl)
    return card, vbox


def status_badge(status: str) -> QLabel:
    """Return a color-coded status pill label."""
    colors = {
        "Compatible": ("#064E3B", "#34D399", "#059669"),
        "Partially Compatible": ("#78350F", "#FBBF24", "#D97706"),
        "Unsupported": ("#7F1D1D", "#F87171", "#DC2626"),
        "Unknown": ("#1E293B", "#94A3B8", "#475569"),
        "Verified": ("#064E3B", "#34D399", "#059669"),
        "Failed": ("#7F1D1D", "#F87171", "#DC2626"),
        "Installed": ("#2D1B4E", "#22D3EE", "#7C3AED"),
    }
    bg, fg, brd = colors.get(status, ("#1E293B", "#E2E8F0", "#475569"))
    lbl = QLabel(status)
    lbl.setAlignment(Qt.AlignmentFlag.AlignCenter)
    lbl.setStyleSheet(
        f"background-color: {bg}; color: {fg}; border: 1px solid {brd}; "
        "border-radius: 9px; padding: 3px 10px; font-size: 11px; font-weight: 700;"
    )
    return lbl
