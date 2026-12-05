#!/usr/bin/env python3
"""
generate_untidar_campus_art.py
Generates 12 monumental, multi-story 16-bit pixel-art buildings in authentic 3/4 top-down
RPG perspective with rich varied architectural proportions (wide horizontal wings like
Fakultas Ekonomi & Teknik 2/3, deep back-extending roofs like Gedung Teknik 1 & Perpus,
and towering 5-story landmarks like GKU Suparsono & Rektorat UNTIDAR).
"""

from __future__ import annotations
import os
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BLDG_DIR = os.path.join(ROOT, "assets", "buildings")
PREVIEW_PATH = "/Users/restuwibisono/.gemini/antigravity/brain/7c959325-c427-4366-a620-f280a514e145/scratch/untidar_buildings_preview.png"

os.makedirs(BLDG_DIR, exist_ok=True)

# Shared Untidar Architectural Palette
T = (0, 0, 0, 0)
OUT = (20, 24, 36, 255)
SHD = (14, 20, 32, 96)
EAVE_SHD = (18, 24, 38, 130)

# Walls & Stone
WHT_HI = (248, 250, 254, 255)
WHT_MD = (224, 230, 240, 255)
WHT_SD = (184, 194, 210, 255)

CRM_HI = (246, 238, 216, 255)
CRM_MD = (224, 212, 182, 255)
CRM_SD = (184, 170, 138, 255)

GRY_HI = (178, 188, 202, 255)
GRY_MD = (132, 142, 158, 255)
GRY_DK = (82, 92, 108, 255)

CANDI_HI = (96, 98, 106, 255)
CANDI_MD = (62, 64, 74, 255)
CANDI_DK = (38, 40, 48, 255)

# Untidar Signature Accents
GLD_HI = (255, 224, 96, 255)
GLD_MD = (234, 174, 38, 255)
GLD_DK = (172, 114, 18, 255)

ORG_MD = (228, 124, 34, 255)
RED_BATIK = (198, 52, 46, 255)

# Roofs (4-tone for authentic 4-slope 3/4 top-down lighting)
MRN_TOP = (156, 54, 50, 255)
MRN_HI  = (178, 66, 60, 255)
MRN_MD  = (128, 38, 36, 255)
MRN_DK  = (82, 22, 24, 255)

CHR_TOP = (74, 82, 98, 255)
CHR_HI  = (92, 102, 120, 255)
CHR_MD  = (54, 60, 76, 255)
CHR_DK  = (32, 36, 48, 255)

SLV_TOP = (208, 218, 232, 255)
SLV_HI  = (232, 240, 248, 255)
SLV_MD  = (172, 184, 202, 255)
SLV_DK  = (120, 132, 152, 255)

TER_TOP = (188, 92, 58, 255)
TER_HI  = (212, 110, 70, 255)
TER_MD  = (156, 68, 42, 255)
TER_DK  = (106, 44, 26, 255)

EMR_TOP = (58, 182, 134, 255)
EMR_HI  = (88, 216, 164, 255)
EMR_MD  = (32, 148, 106, 255)
EMR_DK  = (18, 96, 68, 255)

# Glass & Doors
GLS_HI = (178, 228, 252, 255)
GLS_MD = (96, 158, 206, 255)
GLS_DK = (48, 86, 126, 255)
DOOR_BG = (28, 38, 56, 255)


def rect(im: Image.Image, x0: int, y0: int, x1: int, y1: int, c: tuple, outline: tuple | None = None) -> None:
    ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=c, outline=outline)


def px(im: Image.Image, x: int, y: int, c: tuple) -> None:
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), c)


def alpha_rect(im: Image.Image, x0: int, y0: int, x1: int, y1: int, c: tuple) -> None:
    ov = Image.new("RGBA", im.size, T)
    ImageDraw.Draw(ov).rectangle([x0, y0, x1, y1], fill=c)
    im.alpha_composite(ov)


def draw_ground_shadow(im: Image.Image, x0: int, x1: int, y_base: int, wall_top: int) -> None:
    alpha_rect(im, x0 + 4, y_base - 6, x1 + 8, min(im.height - 1, y_base + 5), SHD)
    alpha_rect(im, x1 + 1, wall_top + 6, min(im.width - 1, x1 + 8), min(im.height - 1, y_base + 4), (14, 20, 32, 66))


def draw_eave_shadow(im: Image.Image, x0: int, x1: int, y_top: int, depth: int = 5) -> None:
    alpha_rect(im, x0 + 1, y_top, x1 - 1, y_top + depth, EAVE_SHD)


def draw_window(im: Image.Image, x: int, y: int, w: int, h: int, frame: tuple = GRY_DK) -> None:
    if w < 4 or h < 4:
        return
    rect(im, x, y, x + w - 1, y + h - 1, GLS_DK, outline=frame)
    rect(im, x + 1, y + 1, x + w - 2, y + h - 2, GLS_MD)
    if w >= 6 and h >= 6:
        rect(im, x + 2, y + 2, x + 4, y + 3, GLS_HI)
        px(im, x + 2, y + 4, GLS_HI)
    if w >= 12:
        rect(im, x + w // 2, y + 1, x + w // 2, y + h - 2, frame)
    if w >= 22:
        rect(im, x + w // 3, y + 1, x + w // 3, y + h - 2, frame)
        rect(im, x + (2 * w) // 3, y + 1, x + (2 * w) // 3, y + h - 2, frame)
    if h >= 11:
        rect(im, x + 1, y + h // 2, x + w - 2, y + h // 2, frame)
    rect(im, x, y + h, x + w - 1, y + h, WHT_HI)


def draw_batik_panel(im: Image.Image, x0: int, y0: int, x1: int, y1: int, bg: tuple, fg: tuple, dot: tuple) -> None:
    rect(im, x0, y0, x1, y1, bg, outline=GRY_DK)
    for y in range(y0 + 3, y1 - 2, 5):
        for x in range(x0 + 3, x1 - 2, 5):
            px(im, x, y, dot)
            px(im, x - 1, y - 1, fg); px(im, x + 1, y - 1, fg)
            px(im, x - 1, y + 1, fg); px(im, x + 1, y + 1, fg)
            px(im, x, y - 2, fg); px(im, x, y + 2, fg)
            px(im, x - 2, y, fg); px(im, x + 2, y, fg)


def draw_candi_plinth(im: Image.Image, x0: int, y0: int, x1: int, y1: int) -> None:
    rect(im, x0, y0, x1, y1, CANDI_MD, outline=OUT)
    for y in range(y0 + 2, y1, 4):
        for x in range(x0 + 2, x1 - 2, 6):
            off = 3 if ((y - y0) % 8 == 0) else 0
            px(im, x + off, y, CANDI_HI)
            px(im, x + off + 1, y, CANDI_HI)
            px(im, x + off + 1, y + 1, CANDI_DK)


def draw_grand_lobby(im: Image.Image, cx: int, y_top: int, y_bot: int, half_w: int = 24) -> None:
    rect(im, cx - half_w, y_top, cx + half_w, y_bot, DOOR_BG, outline=OUT)
    side_w = max(5, half_w // 3)
    rect(im, cx - half_w + 2, y_top + 2, cx - half_w + side_w, y_bot - 1, GLS_DK)
    rect(im, cx + half_w - side_w, y_top + 2, cx + half_w - 2, y_bot - 1, GLS_DK)
    rect(im, cx - half_w + side_w + 2, y_top + 2, cx - 2, y_bot - 1, GLS_MD)
    rect(im, cx + 2, y_top + 2, cx + half_w - side_w - 2, y_bot - 1, GLS_MD)
    rect(im, cx - 1, y_top + 2, cx + 1, y_bot - 1, WHT_HI)
    rect(im, cx - half_w + side_w + 4, y_top + 4, cx - half_w + side_w + 6, y_bot - 5, GLS_HI)
    rect(im, cx + 4, y_top + 4, cx + 6, y_bot - 5, GLS_HI)
    # 3-step grand granite entrance stairs anchored cleanly at bottom edge
    rect(im, cx - half_w - 2, y_bot + 1, cx + half_w + 2, y_bot + 3, WHT_HI, outline=OUT)
    rect(im, cx - half_w - 5, y_bot + 3, cx + half_w + 5, y_bot + 5, GRY_HI, outline=OUT)
    rect(im, cx - half_w - 8, y_bot + 5, cx + half_w + 8, y_bot + 7, WHT_SD, outline=OUT)


def draw_34_hip_roof(
    im: Image.Image,
    x0: int,
    y0: int,
    x1: int,
    y1: int,
    c_top: tuple,
    c_hi: tuple,
    c_md: tuple,
    c_dk: tuple,
    ridge_dx: int = 34,
    ridge_y_ratio: float = 0.40,
    tile_step: int = 6,
) -> None:
    d = ImageDraw.Draw(im)
    w = x1 - x0
    h = y1 - y0
    rx0 = x0 + min(ridge_dx, w // 3)
    rx1 = x1 - min(ridge_dx, w // 3)
    ry = y0 + int(h * ridge_y_ratio)
    eave_y = y1 - 4

    d.polygon([(x0 + 4, y0), (x1 - 4, y0), (rx1, ry), (rx0, ry)], fill=c_top, outline=OUT)
    d.polygon([(x0 + 4, y0), (rx0, ry), (x0, eave_y)], fill=c_hi, outline=OUT)
    d.polygon([(x1 - 4, y0), (x1, eave_y), (rx1, ry)], fill=c_dk, outline=OUT)
    d.polygon([(rx0, ry), (rx1, ry), (x1, eave_y), (x0, eave_y)], fill=c_md, outline=OUT)

    for ty in range(ry + tile_step, eave_y - 1, tile_step):
        t = (ty - ry) / max(1, eave_y - ry)
        lx = int(rx0 - (rx0 - x0) * t) + 2
        rx = int(rx1 + (x1 - rx1) * t) - 2
        d.line([(lx, ty), (rx, ty)], fill=c_dk)
        if ty - 1 > ry:
            d.line([(lx, ty - 1), (rx, ty - 1)], fill=c_hi)
    for ty in range(y0 + tile_step, ry - 1, tile_step):
        t = (ty - y0) / max(1, ry - y0)
        lx = int(x0 + 4 + (rx0 - (x0 + 4)) * t) + 2
        rx = int(x1 - 4 - ((x1 - 4) - rx1) * t) - 2
        d.line([(lx, ty), (rx, ty)], fill=c_md)

    d.line([(rx0, ry), (rx1, ry)], fill=c_hi, width=2)
    d.line([(rx0, ry - 1), (rx1, ry - 1)], fill=OUT)
    d.line([(x0 + 4, y0), (rx0, ry)], fill=OUT)
    d.line([(x1 - 4, y0), (rx1, ry)], fill=OUT)
    d.line([(x0, eave_y), (rx0, ry)], fill=OUT)
    d.line([(x1, eave_y), (rx1, ry)], fill=OUT)

    rect(im, x0, eave_y, x1, y1, c_dk, outline=OUT)
    d.line([(x0 + 1, eave_y), (x1 - 1, eave_y)], fill=c_hi)


def draw_deep_vertical_hip_roof(
    im: Image.Image,
    x0: int,
    y0: int,
    x1: int,
    y1: int,
    c_top: tuple,
    c_hi: tuple,
    c_md: tuple,
    c_dk: tuple,
    tile_step: int = 7,
) -> None:
    """Deep north-south ridge hipped roof for long back-extending buildings (like Teknik 1)."""
    d = ImageDraw.Draw(im)
    cx = (x0 + x1) // 2
    eave_y = y1 - 4
    ry0 = y0 + 26
    ry1 = eave_y - 34

    # Back slope (north)
    d.polygon([(x0 + 4, y0), (x1 - 4, y0), (cx, ry0)], fill=c_top, outline=OUT)
    # Left long slope (lit)
    d.polygon([(x0 + 4, y0), (cx, ry0), (cx, ry1), (x0, eave_y)], fill=c_hi, outline=OUT)
    # Right long slope (shaded)
    d.polygon([(x1 - 4, y0), (x1, eave_y), (cx, ry1), (cx, ry0)], fill=c_dk, outline=OUT)
    # Front slope (south)
    d.polygon([(cx, ry1), (x1, eave_y), (x0, eave_y)], fill=c_md, outline=OUT)

    # Tile ribs along the deep left & right roof slopes to emphasize back-to-front length!
    for ty in range(ry0 + tile_step, ry1, tile_step):
        d.line([(x0 + 5, ty), (cx - 2, ty)], fill=c_md)
        d.line([(cx + 2, ty), (x1 - 5, ty)], fill=OUT)
    for ty in range(ry1 + tile_step, eave_y - 1, tile_step):
        t = (ty - ry1) / max(1, eave_y - ry1)
        lx = int(cx - (cx - x0) * t) + 2
        rx = int(cx + (x1 - cx) * t) - 2
        d.line([(lx, ty), (rx, ty)], fill=c_dk)

    # Crisp central north-south ridge beam & corner hips
    d.line([(cx, ry0), (cx, ry1)], fill=c_top, width=3)
    d.line([(cx - 1, ry0), (cx - 1, ry1)], fill=OUT)
    d.line([(cx + 1, ry0), (cx + 1, ry1)], fill=OUT)
    d.line([(x0 + 4, y0), (cx, ry0)], fill=OUT)
    d.line([(x1 - 4, y0), (cx, ry0)], fill=OUT)
    d.line([(x0, eave_y), (cx, ry1)], fill=OUT)
    d.line([(x1, eave_y), (cx, ry1)], fill=OUT)

    rect(im, x0, eave_y, x1, y1, c_dk, outline=OUT)
    d.line([(x0 + 1, eave_y), (x1 - 1, eave_y)], fill=c_hi)


def draw_flat_parapet_roof(im: Image.Image, x0: int, y0: int, x1: int, y1: int, deck: tuple, hi: tuple, sd: tuple) -> None:
    rect(im, x0, y0, x1, y1, hi, outline=OUT)
    rect(im, x0 + 5, y0 + 5, x1 - 5, y1 - 5, deck, outline=sd)
    for sx in range(x0 + 24, x1 - 12, 24):
        ImageDraw.Draw(im).line([(sx, y0 + 6), (sx, y1 - 6)], fill=sd)


# =====================================================================
# 1. GKU dr. H. R. SUPARSONO (276x224) — Towering Monumental Joglo Auditorium!
# =====================================================================
def make_gku() -> Image.Image:
    im = Image.new("RGBA", (276, 224), T)
    d = ImageDraw.Draw(im)
    y_eave = 116
    y_base = 214
    draw_ground_shadow(im, 10, 265, y_base, y_eave)

    draw_34_hip_roof(im, 8, 26, 267, y_eave, MRN_TOP, MRN_HI, MRN_MD, MRN_DK, ridge_dx=52, ridge_y_ratio=0.40, tile_step=7)

    # Iconic tall 4-face Javanese Tajug crown peak
    cx, apex_y = 138, 4
    bl, br, bt, bb = 88, 188, 36, 88
    d.polygon([(cx, apex_y), (bl, bt), (br, bt)], fill=MRN_TOP, outline=OUT)
    d.polygon([(cx, apex_y), (bl, bb), (bl, bt)], fill=MRN_HI, outline=OUT)
    d.polygon([(cx, apex_y), (br, bt), (br, bb)], fill=MRN_DK, outline=OUT)
    d.polygon([(cx, apex_y), (br, bb), (bl, bb)], fill=MRN_MD, outline=OUT)
    d.line([(cx, apex_y + 2), (bl + 3, bb - 1)], fill=MRN_HI)
    rect(im, bl, bb, br, bb + 4, MRN_DK, outline=OUT)
    rect(im, cx - 1, 1, cx + 1, 5, GLD_HI)

    # Grand 3-level White Auditorium Facade (y=116..214)
    rect(im, 12, y_eave, 263, y_base, WHT_MD, outline=OUT)
    rect(im, 13, y_eave + 1, 262, y_eave + 12, WHT_HI)
    draw_eave_shadow(im, 12, 263, y_eave, 5)

    for wx in range(66, 210, 11):
        rect(im, wx, 123, wx + 6, 129, GRY_DK)

    for wx0 in (20, 214):
        draw_window(im, wx0, 132, 42, 38, GRY_HI)
        rect(im, wx0 - 5, 173, wx0 + 46, 177, GLD_MD, outline=OUT)
        rect(im, wx0 - 4, 174, wx0 + 45, 175, GLD_HI)
        draw_window(im, wx0, 178, 42, 32, GRY_MD)

    # 4 Grand Yellow-Red Kawung Batik Panels
    rect(im, 66, 131, 209, 172, GRY_MD, outline=OUT)
    for i in range(4):
        bx0 = 72 + i * 34
        draw_batik_panel(im, bx0, 135, bx0 + 29, 167, GLD_HI, RED_BATIK, OUT)

    draw_candi_plinth(im, 66, 172, 86, y_base)
    draw_candi_plinth(im, 189, 172, 209, y_base)
    rect(im, 84, 169, 191, 178, GRY_HI, outline=OUT)
    rect(im, 85, 176, 190, 178, GRY_DK)
    draw_grand_lobby(im, 138, 179, y_base, half_w=36)

    im.save(os.path.join(BLDG_DIR, "bldg_gku_suparsono.png"))
    return im


# =====================================================================
# 2. GEDUNG REKTORAT — RUANG GUILD (268x216) — Tall 5-Story Iconic Tower!
# =====================================================================
def make_rektorat() -> Image.Image:
    im = Image.new("RGBA", (268, 216), T)
    y_eave = 92
    y_base = 206
    draw_ground_shadow(im, 12, 255, y_base, y_eave)

    draw_flat_parapet_roof(im, 14, 38, 253, y_eave, GRY_MD, WHT_HI, GRY_DK)
    draw_34_hip_roof(im, 56, 4, 211, 64, CHR_TOP, CHR_HI, CHR_MD, CHR_DK, ridge_dx=34, ridge_y_ratio=0.42, tile_step=6)
    rect(im, 62, 64, 205, 80, CRM_MD, outline=OUT)
    for wx in range(70, 198, 12):
        rect(im, wx, 68, wx + 7, 75, GRY_DK)

    # Tall 5-Story Concrete Facade (y=92..206 — 114 px tall facade!)
    rect(im, 16, y_eave, 251, y_base, GRY_HI, outline=OUT)
    draw_eave_shadow(im, 16, 251, y_eave, 5)

    # 5 full horizontal balcony stories on left & right wings (Photo 2!)
    for fy in (100, 120, 140, 160, 180):
        rect(im, 16, fy, 72, fy + 4, WHT_HI)
        rect(im, 16, fy + 5, 72, fy + 7, GRY_DK)
        draw_window(im, 24, fy + 7, 40, 11, GRY_DK)
        rect(im, 195, fy, 251, fy + 4, WHT_HI)
        rect(im, 195, fy + 5, 251, fy + 7, GRY_DK)
        draw_window(im, 203, fy + 7, 40, 11, GRY_DK)

    # Tall Untidar vertical yellow architectural fins spanning all 5 floors!
    for fx in (72, 83, 94, 164, 175, 186):
        rect(im, fx, y_eave + 2, fx + 7, y_base - 8, GLD_MD, outline=GLD_DK)
        rect(im, fx + 1, y_eave + 3, fx + 3, y_base - 9, GLD_HI)

    # Towering sky-blue glass central atrium
    rect(im, 105, y_eave + 2, 161, 162, GLS_MD, outline=OUT)
    rect(im, 108, y_eave + 4, 124, 158, GLS_HI)
    rect(im, 142, y_eave + 4, 158, 158, GLS_HI)
    rect(im, 125, y_eave + 4, 141, 158, GLS_DK)
    for gy in range(106, 158, 13):
        rect(im, 106, gy, 160, gy, GRY_HI)

    # Grand 3/4 Projecting Porte-Cochère + Twin Pillars + Gold Sign
    rect(im, 92, 154, 175, 166, WHT_HI, outline=OUT)
    rect(im, 94, 163, 173, 166, GRY_MD)
    rect(im, 110, 158, 157, 162, GLD_MD)
    rect(im, 100, 166, 109, y_base, WHT_MD, outline=OUT)
    rect(im, 158, 166, 167, y_base, WHT_MD, outline=OUT)
    draw_grand_lobby(im, 134, 168, y_base, half_w=22)

    im.save(os.path.join(BLDG_DIR, "bldg_rektorat.png"))
    return im


# =====================================================================
# 3. GEDUNG FAKULTAS EKONOMI — GEDUNG A.01 (308x176) — Extra-Wide 4-Story Wing!
# =====================================================================
def make_ekonomi() -> Image.Image:
    im = Image.new("RGBA", (308, 176), T)
    y_eave = 80
    y_base = 166
    draw_ground_shadow(im, 8, 299, y_base, y_eave)

    draw_34_hip_roof(im, 6, 6, 301, y_eave, SLV_TOP, SLV_HI, SLV_MD, SLV_DK, ridge_dx=46, ridge_y_ratio=0.40, tile_step=6)

    rect(im, 10, y_eave, 297, y_base, WHT_MD, outline=OUT)
    draw_eave_shadow(im, 10, 297, y_eave, 5)
    draw_candi_plinth(im, 10, 136, 297, y_base)

    # 6 bold vertical ochre-gold pillars across the extra-wide facade (Photos 4, 8, 9!)
    for px0 in (14, 48, 82, 216, 250, 284):
        rect(im, px0, y_eave + 1, px0 + 9, 136, GLD_MD, outline=GLD_DK)
        rect(im, px0 + 2, y_eave + 2, px0 + 4, 135, GLD_HI)

    # Double bays of 3-story classroom windows on BOTH left & right wings!
    for fy in (87, 104, 121):
        draw_window(im, 26, fy, 19, 12, GRY_DK)
        draw_window(im, 60, fy, 19, 12, GRY_DK)
        draw_window(im, 228, fy, 19, 12, GRY_DK)
        draw_window(im, 262, fy, 19, 12, GRY_DK)

    # Iconic wide dark-grey framed white rooster/batik bays + huge central orange-gold batik screen
    rect(im, 96, 85, 128, 134, GRY_DK, outline=OUT)
    draw_batik_panel(im, 100, 89, 124, 130, WHT_HI, GRY_MD, GRY_DK)
    rect(im, 180, 85, 212, 134, GRY_DK, outline=OUT)
    draw_batik_panel(im, 184, 89, 208, 130, WHT_HI, GRY_MD, GRY_DK)

    rect(im, 132, 87, 176, 130, ORG_MD, outline=OUT)
    draw_batik_panel(im, 137, 92, 171, 125, WHT_HI, GLD_MD, GRY_MD)

    # Signature gold "FAKULTAS EKONOMI / GEDUNG A.01" lettering + stone arcade + grand lobby
    rect(im, 24, 143, 84, 148, GLD_HI)
    rect(im, 24, 151, 64, 154, GLD_MD)
    # Right ground arcade windows on batu candi plinth
    draw_window(im, 218, 142, 28, 20, CANDI_DK)
    draw_window(im, 256, 142, 28, 20, CANDI_DK)
    draw_grand_lobby(im, 154, 134, y_base, half_w=30)

    im.save(os.path.join(BLDG_DIR, "bldg_ekonomi.png"))
    return im


# =====================================================================
# 4. GEDUNG TEKNIK 3 (316x192) — Extra-Long 4-Story Engineering Complex!
# =====================================================================
def make_teknik_3() -> Image.Image:
    im = Image.new("RGBA", (316, 192), T)
    y_eave = 88
    y_base = 182
    draw_ground_shadow(im, 8, 307, y_base, y_eave)

    draw_34_hip_roof(im, 6, 6, 309, y_eave, SLV_TOP, WHT_HI, SLV_MD, SLV_DK, ridge_dx=50, ridge_y_ratio=0.40, tile_step=6)

    rect(im, 10, y_eave, 305, y_base, GRY_MD, outline=OUT)
    # Left 3-story warm khaki-olive wing (3 bays wide!)
    rect(im, 10, y_eave, 122, y_base, (186, 178, 134, 255), outline=OUT)
    for fy in (96, 122, 148):
        draw_window(im, 18, fy, 30, 19, WHT_HI)
        draw_window(im, 54, fy, 30, 19, WHT_HI)
        draw_window(im, 88, fy, 28, 19, WHT_HI)

    # Center modern glass atrium + cantilever canopy
    rect(im, 122, y_eave, 206, y_base, WHT_MD, outline=OUT)
    draw_window(im, 132, 96, 64, 42, WHT_HI)
    rect(im, 126, 142, 202, 150, GRY_DK, outline=OUT)
    draw_grand_lobby(im, 164, 150, y_base, half_w=30)

    # Right wing: monumental orange-gold geometric batik screen (Photo 10!)
    rect(im, 206, y_eave, 305, y_base, GRY_DK, outline=OUT)
    rect(im, 214, 96, 297, 160, ORG_MD, outline=OUT)
    draw_batik_panel(im, 220, 102, 291, 154, GLD_MD, ORG_MD, (112, 54, 16, 255))
    draw_candi_plinth(im, 206, 162, 305, y_base)
    draw_eave_shadow(im, 10, 305, y_eave, 5)

    im.save(os.path.join(BLDG_DIR, "bldg_teknik_3.png"))
    return im


# =====================================================================
# 5. GEDUNG TEKNIK 1 (204x244) — Extra-Deep Back-Extending Maroon-Yellow Tower!
# =====================================================================
def make_teknik_1() -> Image.Image:
    im = Image.new("RGBA", (204, 244), T)
    y_eave = 140  # Deep 134px north-south roof extending far back!
    y_base = 234
    draw_ground_shadow(im, 8, 195, y_base, y_eave)

    # Deep vertical-ridge 3/4 maroon roof emphasizing length extending back!
    draw_deep_vertical_hip_roof(im, 6, 6, 197, y_eave, MRN_TOP, MRN_HI, MRN_MD, MRN_DK, tile_step=7)

    # Tall 4-story vibrant Untidar yellow & white louver facade (y=140..234)
    rect(im, 10, y_eave, 193, y_base, GLD_HI, outline=OUT)
    rect(im, 10, y_eave, 193, y_eave + 8, WHT_HI, outline=OUT)
    draw_eave_shadow(im, 10, 193, y_eave + 8, 4)

    for lx in (16, 150):
        rect(im, lx, 154, lx + 37, 216, WHT_MD, outline=GRY_MD)
        for ly in range(158, 215, 5):
            rect(im, lx + 2, ly, lx + 35, ly + 1, GRY_HI)

    # Huge orange-gold batik centerpiece + canopy + grand lobby
    draw_batik_panel(im, 58, 153, 145, 202, GLD_HI, ORG_MD, RED_BATIK)
    rect(im, 66, 202, 137, 209, GRY_HI, outline=OUT)
    draw_grand_lobby(im, 102, 209, y_base, half_w=26)

    im.save(os.path.join(BLDG_DIR, "bldg_teknik_1.png"))
    return im


# =====================================================================
# 6. GEDUNG TEKNIK 2 (296x180) — Wide 3-Story Modern Engineering Lab Hall!
# =====================================================================
def make_teknik_2() -> Image.Image:
    im = Image.new("RGBA", (296, 180), T)
    y_eave = 82
    y_base = 170
    draw_ground_shadow(im, 8, 287, y_base, y_eave)

    draw_34_hip_roof(im, 6, 6, 289, y_eave, SLV_TOP, SLV_HI, SLV_MD, SLV_DK, ridge_dx=46, ridge_y_ratio=0.40, tile_step=6)

    rect(im, 10, y_eave, 285, y_base, WHT_MD, outline=OUT)
    rect(im, 11, y_eave + 1, 284, y_eave + 8, MRN_MD)
    draw_eave_shadow(im, 10, 285, y_eave, 4)
    draw_candi_plinth(im, 10, 144, 285, y_base)

    for cx in (16, 90, 196, 270):
        rect(im, cx, y_eave + 8, cx + 9, 144, GLD_MD, outline=GLD_DK)
        rect(im, cx + 2, y_eave + 9, cx + 4, 143, GLD_HI)

    for fy in (96, 118):
        draw_window(im, 32, fy, 50, 17, GRY_DK)
        draw_window(im, 212, fy, 50, 17, GRY_DK)
    draw_window(im, 108, 96, 78, 34, GRY_DK)

    rect(im, 104, 134, 190, 142, GRY_HI, outline=OUT)
    draw_grand_lobby(im, 148, 142, y_base, half_w=28)

    im.save(os.path.join(BLDG_DIR, "bldg_teknik_2.png"))
    return im


# =====================================================================
# 7. GEDUNG FKIP (252x172) — Wide 3-Story Triple Maroon Roof Academic Hall!
# =====================================================================
def make_fkip() -> Image.Image:
    im = Image.new("RGBA", (252, 172), T)
    y_eave = 84
    y_base = 162
    draw_ground_shadow(im, 8, 243, y_base, y_eave)

    draw_34_hip_roof(im, 8, 30, 78, y_eave, MRN_TOP, MRN_HI, MRN_MD, MRN_DK, ridge_dx=20, ridge_y_ratio=0.42, tile_step=6)
    draw_34_hip_roof(im, 173, 30, 243, y_eave, MRN_TOP, MRN_HI, MRN_MD, MRN_DK, ridge_dx=20, ridge_y_ratio=0.42, tile_step=6)
    draw_34_hip_roof(im, 60, 4, 191, 76, MRN_TOP, MRN_HI, MRN_MD, MRN_DK, ridge_dx=34, ridge_y_ratio=0.42, tile_step=6)

    rect(im, 10, y_eave, 241, y_base, WHT_HI, outline=OUT)
    rect(im, 66, 76, 185, y_base, WHT_MD, outline=OUT)
    draw_eave_shadow(im, 10, 241, y_eave, 5)

    for fy in (92, 114, 136):
        draw_window(im, 18, fy, 40, 15, GRY_MD)
        draw_window(im, 193, fy, 40, 15, GRY_MD)
    for wx in (80, 114, 148):
        draw_window(im, wx, 84, 24, 26, GRY_DK)

    rect(im, 76, 118, 175, 128, CHR_MD, outline=OUT)
    for sx in range(82, 170, 10):
        rect(im, sx, 120, sx + 6, 125, GLS_MD)
    rect(im, 82, 128, 89, y_base, WHT_HI, outline=OUT)
    rect(im, 162, 128, 169, y_base, WHT_HI, outline=OUT)
    draw_grand_lobby(im, 126, 128, y_base, half_w=26)

    im.save(os.path.join(BLDG_DIR, "bldg_fkip.png"))
    return im


# =====================================================================
# 8. PERPUSTAKAAN UNTIDAR (224x168) — Deep 3-Story Cream & Stone Library!
# =====================================================================
def make_perpus() -> Image.Image:
    im = Image.new("RGBA", (224, 168), T)
    y_eave = 80
    y_base = 158
    draw_ground_shadow(im, 8, 215, y_base, y_eave)

    draw_34_hip_roof(im, 6, 6, 217, y_eave, CHR_TOP, CHR_HI, CHR_MD, CHR_DK, ridge_dx=38, ridge_y_ratio=0.40, tile_step=6)

    rect(im, 10, y_eave, 213, y_base, CRM_HI, outline=OUT)
    draw_eave_shadow(im, 10, 213, y_eave, 5)

    draw_window(im, 18, 90, 38, 60, GRY_DK)
    draw_window(im, 168, 90, 38, 60, GRY_DK)
    draw_candi_plinth(im, 60, 86, 74, y_base)
    draw_candi_plinth(im, 150, 86, 164, y_base)

    rect(im, 74, 76, 150, y_base, CRM_MD, outline=OUT)
    d = ImageDraw.Draw(im)
    d.pieslice([86, 84, 138, 120], 180, 360, fill=GLS_MD, outline=OUT)
    rect(im, 86, 102, 138, 118, GLS_MD, outline=OUT)
    rect(im, 94, 94, 100, 99, GLS_HI)

    rect(im, 70, 120, 154, 128, CRM_HI, outline=OUT)
    draw_grand_lobby(im, 112, 128, y_base, half_w=22)

    im.save(os.path.join(BLDG_DIR, "bldg_perpus.png"))
    return im


# =====================================================================
# 9. KANTIN KAMPUS — SHOP (204x140) — Wide Bustling Javanese Food Court!
# =====================================================================
def make_kantin() -> Image.Image:
    im = Image.new("RGBA", (204, 140), T)
    y_eave = 70
    y_base = 130
    draw_ground_shadow(im, 8, 195, y_base, y_eave)

    draw_34_hip_roof(im, 6, 6, 197, y_eave, TER_TOP, TER_HI, TER_MD, TER_DK, ridge_dx=34, ridge_y_ratio=0.40, tile_step=6)

    rect(im, 10, y_eave, 193, y_base, CRM_HI, outline=OUT)
    draw_eave_shadow(im, 10, 193, y_eave, 4)

    for i, ax in enumerate(range(12, 192, 10)):
        col = ORG_MD if i % 2 == 0 else CRM_HI
        rect(im, ax, y_eave + 4, ax + 9, y_eave + 15, col, outline=OUT)

    draw_window(im, 18, 92, 50, 24, TER_DK)
    draw_window(im, 136, 92, 50, 24, TER_DK)
    rect(im, 18, 116, 68, 121, GLD_DK, outline=OUT)
    rect(im, 136, 116, 186, 121, GLD_DK, outline=OUT)
    draw_grand_lobby(im, 102, 92, y_base, half_w=22)

    im.save(os.path.join(BLDG_DIR, "bldg_kantin.png"))
    return im


# =====================================================================
# 10. BANK KAMPUS (144x136) — Tall Modern Navy-Gold Campus Bank!
# =====================================================================
def make_bank() -> Image.Image:
    im = Image.new("RGBA", (144, 136), T)
    y_eave = 64
    y_base = 126
    draw_ground_shadow(im, 8, 135, y_base, y_eave)

    draw_34_hip_roof(im, 6, 6, 137, y_eave, CHR_TOP, CHR_HI, CHR_MD, CHR_DK, ridge_dx=24, ridge_y_ratio=0.42, tile_step=5)

    rect(im, 10, y_eave, 133, y_base, WHT_MD, outline=OUT)
    rect(im, 10, y_eave, 133, y_eave + 16, (28, 48, 88, 255), outline=OUT)
    rect(im, 38, y_eave + 5, 105, y_eave + 11, GLD_HI)
    draw_candi_plinth(im, 10, 108, 133, y_base)

    draw_window(im, 18, 86, 30, 20, GRY_DK)
    draw_window(im, 96, 86, 30, 20, GRY_DK)
    draw_grand_lobby(im, 72, 88, y_base, half_w=16)

    im.save(os.path.join(BLDG_DIR, "bldg_bank.png"))
    return im


# =====================================================================
# 11. TEMPAT DOA / MASJID — RECOVER (212x172) — Grand Sanctuary Mosque!
# =====================================================================
def make_masjid() -> Image.Image:
    im = Image.new("RGBA", (212, 172), T)
    d = ImageDraw.Draw(im)
    y_eave = 90
    y_base = 162
    draw_ground_shadow(im, 10, 201, y_base, y_eave)

    draw_34_hip_roof(im, 10, 28, 201, y_eave, EMR_TOP, EMR_HI, EMR_MD, EMR_DK, ridge_dx=38, ridge_y_ratio=0.40, tile_step=6)

    for mx in (30, 182):
        d.ellipse([mx - 13, 20, mx + 13, 42], fill=EMR_MD, outline=OUT)
        d.ellipse([mx - 10, 22, mx + 6, 33], fill=EMR_HI)
        rect(im, mx, 13, mx, 20, GLD_HI)

    d.ellipse([64, 16, 148, 82], fill=EMR_MD, outline=OUT)
    d.ellipse([70, 21, 126, 62], fill=EMR_HI)
    d.ellipse([78, 26, 102, 42], fill=(160, 244, 206, 255))
    d.arc([64, 44, 148, 82], 15, 165, fill=GLD_HI, width=3)
    rect(im, 105, 4, 107, 16, GLD_HI)
    px(im, 103, 7, GLD_HI); px(im, 104, 8, GLD_HI); px(im, 108, 8, GLD_HI); px(im, 109, 7, GLD_HI)

    rect(im, 14, y_eave, 197, y_base, WHT_HI, outline=OUT)
    rect(im, 14, y_eave, 197, y_eave + 6, GLD_MD, outline=OUT)
    draw_eave_shadow(im, 14, 197, y_eave + 6, 4)

    for ax in (28, 156):
        d.pieslice([ax, 106, ax + 28, 128], 180, 360, fill=GLS_MD, outline=EMR_DK)
        rect(im, ax, 117, ax + 28, 144, GLS_MD, outline=EMR_DK)
        rect(im, ax + 6, 120, ax + 10, 127, GLS_HI)

    d.pieslice([78, 102, 134, 144], 180, 360, fill=EMR_DK, outline=GLD_MD)
    draw_grand_lobby(im, 106, 120, y_base, half_w=22)

    im.save(os.path.join(BLDG_DIR, "bldg_masjid.png"))
    return im


# =====================================================================
# 12. POS MASUK — SPAWN GATEHOUSE (132x106) — Wide Security Gate + Boom Barrier!
# =====================================================================
def make_pos_masuk() -> Image.Image:
    im = Image.new("RGBA", (132, 106), T)
    y_eave = 54
    y_base = 96
    draw_ground_shadow(im, 8, 123, y_base, y_eave)

    draw_34_hip_roof(im, 6, 6, 94, y_eave, MRN_TOP, MRN_HI, MRN_MD, MRN_DK, ridge_dx=20, ridge_y_ratio=0.42, tile_step=5)
    rect(im, 12, y_eave, 88, y_base, WHT_HI, outline=OUT)
    draw_eave_shadow(im, 12, 88, y_eave, 3)
    draw_candi_plinth(im, 12, 82, 88, y_base)
    draw_window(im, 18, 60, 32, 18, GRY_DK)
    draw_grand_lobby(im, 68, 64, y_base, half_w=12)

    rect(im, 98, 68, 108, y_base, GLD_MD, outline=OUT)
    for i, bx in enumerate(range(100, 130, 5)):
        col = RED_BATIK if i % 2 == 0 else WHT_HI
        rect(im, bx, 72, bx + 4, 76, col, outline=OUT)

    im.save(os.path.join(BLDG_DIR, "bldg_pos_masuk.png"))
    return im


def main() -> None:
    bldgs = [
        ("GKU Suparsono (15) 276x224", make_gku()),
        ("Rektorat / Guild (16) 268x216", make_rektorat()),
        ("Fakultas Ekonomi (7) 308x176", make_ekonomi()),
        ("Gedung Teknik 3 (13) 316x192", make_teknik_3()),
        ("Gedung Teknik 1 (11) 204x244", make_teknik_1()),
        ("Gedung Teknik 2 (12) 296x180", make_teknik_2()),
        ("Gedung FKIP (8-10) 252x172", make_fkip()),
        ("Perpustakaan (14) 224x168", make_perpus()),
        ("Kantin / Shop (17) 204x140", make_kantin()),
        ("Bank Kampus (18) 144x136", make_bank()),
        ("Tempat Doa / Masjid (21) 212x172", make_masjid()),
        ("Pos Masuk (6) 132x106", make_pos_masuk()),
    ]

    sheet = Image.new("RGBA", (1280, 900), (24, 32, 46, 255))
    ds = ImageDraw.Draw(sheet)

    x, y, row_h = 20, 20, 0
    for label, im in bldgs:
        if x + im.width > 1260:
            x = 20
            y += row_h + 28
            row_h = 0
        sheet.alpha_composite(im, (x, y))
        ds.text((x, y + im.height + 4), label, fill=(255, 232, 132, 255))
        x += im.width + 20
        row_h = max(row_h, im.height)

    sheet.save(PREVIEW_PATH)
    print(f"[OK] Generated 12 varied monumental Untidar buildings. Preview: {PREVIEW_PATH}")


if __name__ == "__main__":
    main()
