#!/usr/bin/env python3
"""
generate_untidar_campus_art.py (v4 — Monumental Naturally-Expanded 16-Bit Proportions)
Generates all 14 handcrafted 16-bit pixel-art Untidar buildings in authentic 3/4 top-down
RPG perspective with naturally expanded architectural footprints (+18%..+28% wider/deeper
via extra window bays, structural pilasters, wider roofs & facade spans — ZERO raw pixel
stretching, while keeping all entrance doors strictly character-proportional!).
"""

from __future__ import annotations
import os
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BLDG_DIR = os.path.join(ROOT, "assets", "buildings")
PREVIEW_PATH = "/Users/restuwibisono/.gemini/antigravity/brain/7c959325-c427-4366-a620-f280a514e145/scratch/untidar_buildings_v4_preview.png"

os.makedirs(BLDG_DIR, exist_ok=True)

T = (0, 0, 0, 0)

# Hue-Shifted Architectural Outlines
OUT = (34, 38, 52, 255)
OUT_MRN = (52, 18, 22, 255)
OUT_TER = (62, 26, 18, 255)
OUT_EMR = (14, 48, 38, 255)
OUT_SLV = (50, 60, 78, 255)
OUT_CHR = (24, 28, 40, 255)
OUT_WOD = (54, 34, 20, 255)

SHD_DEEP = (14, 20, 32, 112)
SHD_MID = (16, 24, 34, 72)
SHD_SOFT = (18, 26, 36, 40)
EAVE_SHD = (20, 26, 42, 132)
GROUND_AO = (18, 22, 34, 88)

# Walls, Stone & Trim
WHT_BR = (254, 254, 255, 255)
WHT_HI = (246, 248, 252, 255)
WHT_MD = (224, 230, 238, 255)
WHT_SD = (186, 196, 210, 255)
WHT_DK = (148, 160, 178, 255)

CRM_BR = (254, 246, 228, 255)
CRM_HI = (244, 234, 210, 255)
CRM_MD = (220, 206, 176, 255)
CRM_SD = (182, 166, 134, 255)
CRM_DK = (142, 126, 98, 255)

GRY_HI = (182, 192, 206, 255)
GRY_MD = (134, 144, 160, 255)
GRY_DK = (82, 92, 110, 255)

CANDI_BR = (134, 136, 148, 255)
CANDI_HI = (104, 106, 118, 255)
CANDI_MD = (68, 70, 82, 255)
CANDI_DK = (42, 44, 54, 255)

# Timber / Wood Rafters & Teak
WOD_HI = (166, 114, 68, 255)
WOD_MD = (122, 78, 44, 255)
WOD_DK = (78, 48, 28, 255)

# Untidar Signature Gold & Crimson Accents
GLD_BR = (255, 242, 152, 255)
GLD_HI = (255, 222, 92, 255)
GLD_MD = (226, 166, 38, 255)
GLD_DK = (158, 102, 20, 255)

ORG_HI = (248, 150, 56, 255)
ORG_MD = (222, 116, 34, 255)
ORG_DK = (156, 72, 20, 255)

RED_HI = (228, 74, 62, 255)
RED_BATIK = (192, 48, 44, 255)
RED_DK = (130, 26, 28, 255)

# Warm Lantern & Interior Room Glow
WARM_BR = (255, 244, 188, 255)
WARM_HI = (255, 214, 118, 255)
WARM_MD = (232, 164, 66, 255)
WARM_DK = (154, 96, 40, 255)

# Foliage Palette (matches generate_campus_vegetation.py seamlessly!)
LEAF_BR = (132, 198, 78, 255)
LEAF_HI = (96, 164, 58, 255)
LEAF_MD = (62, 122, 44, 255)
LEAF_DK = (36, 78, 32, 255)
LEAF_OUT = (24, 50, 24, 255)
FLW_CORAL = (244, 98, 86, 255)
FLW_PINK = (248, 134, 168, 255)
FLW_WHT = (252, 248, 232, 255)

# Roof 5-Tone Sunlit Ramps
MRN_BR = (204, 88, 76, 255)
MRN_HI = (178, 68, 60, 255)
MRN_TOP = (154, 54, 50, 255)
MRN_MD = (128, 40, 38, 255)
MRN_DK = (82, 24, 26, 255)

CHR_BR = (116, 128, 150, 255)
CHR_HI = (94, 104, 124, 255)
CHR_TOP = (74, 82, 100, 255)
CHR_MD = (54, 60, 76, 255)
CHR_DK = (34, 38, 52, 255)

SLV_BR = (248, 252, 255, 255)
SLV_HI = (232, 238, 248, 255)
SLV_TOP = (206, 216, 232, 255)
SLV_MD = (170, 182, 200, 255)
SLV_DK = (118, 130, 150, 255)

TER_BR = (238, 136, 88, 255)
TER_HI = (214, 112, 70, 255)
TER_TOP = (188, 92, 56, 255)
TER_MD = (156, 68, 42, 255)
TER_DK = (104, 44, 26, 255)

EMR_BR = (132, 238, 192, 255)
EMR_HI = (86, 214, 162, 255)
EMR_TOP = (52, 180, 132, 255)
EMR_MD = (32, 144, 102, 255)
EMR_DK = (18, 92, 66, 255)

# Glass & Doors
GLS_HI = (198, 238, 255, 255)
GLS_MD = (98, 162, 212, 255)
GLS_DK = (50, 90, 134, 255)
GLS_IN = (32, 54, 86, 255)
DOOR_BG = (26, 36, 54, 255)


def h2d(x: int, y: int, seed: int = 0) -> int:
    n = (x * 374761393 + y * 668265263 + seed * 1442695041) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return n ^ (n >> 16)


def rect(im: Image.Image, x0: int, y0: int, x1: int, y1: int, c: tuple, outline: tuple | None = None) -> None:
    if x1 >= x0 and y1 >= y0:
        ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=c, outline=outline)


def px(im: Image.Image, x: int, y: int, c: tuple) -> None:
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), c)


def alpha_rect(im: Image.Image, x0: int, y0: int, x1: int, y1: int, c: tuple) -> None:
    if x1 >= x0 and y1 >= y0:
        ov = Image.new("RGBA", im.size, T)
        ImageDraw.Draw(ov).rectangle([x0, y0, x1, y1], fill=c)
        im.alpha_composite(ov)


def alpha_ellipse(im: Image.Image, x0: int, y0: int, x1: int, y1: int, c: tuple) -> None:
    if x1 >= x0 and y1 >= y0:
        ov = Image.new("RGBA", im.size, T)
        ImageDraw.Draw(ov).ellipse([x0, y0, x1, y1], fill=c)
        im.alpha_composite(ov)


# =====================================================================
# SHARED ARCHITECTURAL CRAFT PRIMITIVES
# =====================================================================
def draw_ground_shadow(im: Image.Image, x0: int, x1: int, y_base: int, wall_top: int) -> None:
    alpha_rect(im, x0 + 5, y_base, min(im.width - 1, x1 + 11), min(im.height - 1, y_base + 8), SHD_SOFT)
    alpha_rect(im, x0 + 2, y_base - 3, min(im.width - 1, x1 + 8), min(im.height - 1, y_base + 5), SHD_MID)
    alpha_rect(im, x0 - 1, y_base - 1, min(im.width - 1, x1 + 4), min(im.height - 1, y_base + 2), SHD_DEEP)
    alpha_rect(im, x1 + 1, wall_top + 4, min(im.width - 1, x1 + 8), min(im.height - 1, y_base + 4), SHD_MID)
    alpha_rect(im, x1 + 1, wall_top + 8, min(im.width - 1, x1 + 4), min(im.height - 1, y_base + 2), SHD_DEEP)


def draw_eave_shadow(im: Image.Image, x0: int, x1: int, y_top: int, depth: int = 7, rafters: bool = True) -> None:
    alpha_rect(im, x0 + 1, y_top, x1 - 1, y_top + max(2, depth - 2), EAVE_SHD)
    alpha_rect(im, x0 + 1, y_top + max(2, depth - 1), x1 - 1, y_top + depth, (20, 26, 42, 64))
    if rafters:
        for rx in range(x0 + 4, x1 - 3, 8):
            alpha_rect(im, rx, y_top + depth + 1, min(x1 - 2, rx + 2), y_top + depth + 1, (20, 26, 42, 48))


def draw_wall_texture(
    im: Image.Image,
    x0: int,
    y0: int,
    x1: int,
    y1: int,
    base: tuple,
    hi: tuple,
    sd: tuple,
    seed: int = 11,
    stone_courses: bool = False,
) -> None:
    rect(im, x0, y0, x1, y1, base, outline=OUT)
    rect(im, x0 + 1, y0 + 1, x0 + 3, y1 - 1, hi)
    rect(im, x1 - 4, y0 + 1, x1 - 1, y1 - 1, sd)
    alpha_rect(im, x1 - 6, y0 + 1, x1 - 4, y1 - 1, (24, 30, 48, 28))

    step_y = 8 if stone_courses else 12
    for y in range(y0 + step_y, y1 - 4, step_y):
        alpha_rect(im, x0 + 2, y, x1 - 2, y, (30, 36, 52, 22 if stone_courses else 14))
        if stone_courses:
            off = 6 if ((y - y0) // step_y) % 2 else 0
            for x in range(x0 + 6 + off, x1 - 5, 14):
                alpha_rect(im, x, y - step_y + 1, x, y - 1, (30, 36, 52, 20))

    for y in range(y0 + 3, y1 - 3, 3):
        for x in range(x0 + 5, x1 - 5, 5):
            r = h2d(x, y, seed) % 18
            if r == 0:
                px(im, x, y, hi)
            elif r == 1:
                px(im, x, y, sd)
            elif r == 2 and y > y1 - 12:
                alpha_rect(im, x, y, x + 1, y, (46, 62, 42, 44))

    alpha_rect(im, x0 + 1, y1 - 5, x1 - 1, y1 - 1, GROUND_AO)
    alpha_rect(im, x0 + 1, y1 - 2, x1 - 1, y1 - 1, (16, 20, 32, 74))


def draw_cornice_band(im: Image.Image, x0: int, y: int, x1: int, c_hi: tuple = WHT_BR, c_md: tuple = WHT_SD, h: int = 3) -> None:
    rect(im, x0, y, x1, y, c_hi)
    if h >= 2:
        rect(im, x0, y + 1, x1, y + h - 1, c_md)
    alpha_rect(im, x0 + 1, y + h, x1 - 1, y + h + 1, (20, 26, 42, 68))


def draw_pilaster(
    im: Image.Image,
    x0: int,
    y0: int,
    y1: int,
    w: int = 9,
    c_br: tuple = GLD_BR,
    c_hi: tuple = GLD_HI,
    c_md: tuple = GLD_MD,
    c_dk: tuple = GLD_DK,
    out_c: tuple = GLD_DK,
) -> None:
    x1 = x0 + w - 1
    alpha_rect(im, x1 + 1, y0 + 2, x1 + 3, y1, (20, 26, 42, 62))
    rect(im, x0, y0, x1, y1, c_md, outline=out_c)
    rect(im, x0 + 1, y0 + 2, x0 + 2, y1 - 2, c_hi)
    px(im, x0 + 1, y0 + 2, c_br)
    if w >= 7:
        rect(im, x0 + w // 2, y0 + 4, x0 + w // 2, y1 - 4, c_dk)
        rect(im, x0 + w // 2 + 1, y0 + 4, x0 + w // 2 + 1, y1 - 4, c_hi)
    rect(im, x1 - 1, y0 + 2, x1 - 1, y1 - 2, c_dk)
    rect(im, x0 - 1, y0, x1 + 1, y0 + 2, c_hi, outline=out_c)
    rect(im, x0, y0 + 1, x1 - 1, y0 + 1, c_br)
    rect(im, x0 - 1, y1 - 2, x1 + 1, y1, c_md, outline=out_c)
    rect(im, x0, y1 - 1, x1 - 1, y1 - 1, c_hi)


def draw_candi_plinth(im: Image.Image, x0: int, y0: int, x1: int, y1: int) -> None:
    rect(im, x0, y0, x1, y1, CANDI_MD, outline=OUT)
    rect(im, x0 - 1, y0, x1 + 1, y0 + 2, CANDI_HI, outline=OUT)
    rect(im, x0, y0 + 1, x1, y0 + 1, CANDI_BR)
    alpha_rect(im, x0 + 1, y0 + 3, x1 - 1, y0 + 4, (18, 22, 34, 82))

    row_h = 5
    row_i = 0
    for y in range(y0 + 4, y1 - 2, row_h):
        rect(im, x0 + 1, y, x1 - 1, y, CANDI_DK)
        off = 4 if (row_i % 2) else 0
        for x in range(x0 + 2 + off, x1 - 3, 9):
            bx1 = min(x1 - 2, x + 7)
            by1 = min(y1 - 2, y + row_h - 1)
            r = h2d(x, y, 71) % 4
            face_c = CANDI_HI if r == 0 else (CANDI_MD if r < 3 else (58, 60, 72, 255))
            rect(im, x, y + 1, bx1, by1, face_c)
            px(im, x, y + 1, CANDI_BR if r == 0 else CANDI_HI)
            if x + 8 < x1 - 1:
                rect(im, x + 8, y + 1, x + 8, by1, CANDI_DK)
        row_i += 1

    alpha_rect(im, x0 + 1, y1 - 4, x1 - 1, y1 - 1, GROUND_AO)
    for mx in range(x0 + 4, x1 - 4, 7):
        if h2d(mx, y1, 91) % 3 == 0:
            px(im, mx, y1 - 1, LEAF_DK)
            if h2d(mx, y1, 92) % 2 == 0:
                px(im, mx + 1, y1 - 2, LEAF_MD)


def draw_ac_unit(im: Image.Image, x: int, y: int) -> None:
    alpha_rect(im, x + 2, y + 2, x + 10, y + 8, (18, 24, 38, 66))
    rect(im, x + 1, y + 6, x + 2, y + 7, GRY_DK)
    rect(im, x + 7, y + 6, x + 8, y + 7, GRY_DK)
    px(im, x + 9, y + 4, (194, 118, 72, 255))
    px(im, x + 10, y + 4, (148, 86, 48, 255))
    px(im, x + 10, y + 3, GRY_DK)
    rect(im, x, y, x + 9, y + 5, WHT_MD, outline=OUT_SLV)
    rect(im, x + 1, y + 1, x + 8, y + 1, WHT_BR)
    rect(im, x + 2, y + 2, x + 5, y + 4, CHR_DK)
    px(im, x + 3, y + 3, GRY_MD); px(im, x + 4, y + 3, GRY_MD)
    px(im, x + 7, y + 2, GRY_DK); px(im, x + 7, y + 4, GRY_DK)


def draw_wall_lantern(im: Image.Image, cx: int, cy: int, warm_halo: bool = True) -> None:
    if warm_halo:
        alpha_ellipse(im, cx - 10, cy - 8, cx + 10, cy + 12, (255, 206, 102, 28))
        alpha_ellipse(im, cx - 6, cy - 5, cx + 6, cy + 8, (255, 224, 134, 48))
    rect(im, cx - 2, cy - 3, cx + 2, cy - 2, CHR_DK)
    px(im, cx, cy - 4, GLD_MD)
    rect(im, cx - 2, cy - 1, cx + 2, cy + 3, GLD_DK)
    rect(im, cx - 1, cy, cx + 1, cy + 2, WARM_HI)
    px(im, cx, cy + 1, WARM_BR)
    rect(im, cx - 1, cy + 4, cx + 1, cy + 4, CHR_DK)


def draw_climbing_ivy(im: Image.Image, x0: int, y0: int, w: int, h: int, seed: int = 33, flowers: bool = False) -> None:
    for dy in range(h):
        t = dy / max(1, h - 1)
        span = max(2, int(w * (0.45 + 0.55 * t)))
        for dx in range(span):
            r = h2d(x0 + dx, y0 + dy, seed) % 100
            if r < 46:
                px_x, px_y = x0 + dx, y0 + dy
                alpha_rect(im, px_x + 1, px_y + 1, px_x + 1, px_y + 1, (16, 26, 22, 64))
                c = LEAF_BR if r < 9 else (LEAF_HI if r < 24 else (LEAF_MD if r < 38 else LEAF_DK))
                px(im, px_x, px_y, c)
                if flowers and r in (3, 17, 29):
                    fc = FLW_PINK if (r == 3) else (FLW_CORAL if r == 17 else FLW_WHT)
                    px(im, px_x, px_y, fc)


def draw_potted_shrub(im: Image.Image, cx: int, y_base: int, style: str = "ficus") -> None:
    alpha_ellipse(im, cx - 8, y_base - 2, cx + 9, y_base + 2, SHD_MID)
    if style == "palm":
        rect(im, cx - 5, y_base - 8, cx + 5, y_base, CANDI_MD, outline=OUT)
        rect(im, cx - 6, y_base - 9, cx + 6, y_base - 7, CANDI_HI, outline=OUT)
        rect(im, cx - 4, y_base - 6, cx - 2, y_base - 1, CANDI_HI)
        for ox, oy, c in [
            (0, -10, LEAF_DK), (-1, -11, LEAF_MD), (1, -11, LEAF_MD),
            (-3, -13, LEAF_HI), (3, -13, LEAF_HI), (0, -14, LEAF_BR),
            (-5, -14, LEAF_HI), (5, -14, LEAF_MD), (-6, -12, LEAF_MD), (6, -12, LEAF_DK),
            (-2, -16, LEAF_BR), (2, -16, LEAF_HI), (0, -17, LEAF_BR),
            (-4, -16, LEAF_HI), (4, -15, LEAF_MD), (-7, -11, LEAF_DK), (7, -11, LEAF_DK),
        ]:
            px(im, cx + ox, y_base + oy, c)
            px(im, cx + ox, y_base + oy - 1, c)
    else:
        rect(im, cx - 5, y_base - 7, cx + 5, y_base, TER_MD, outline=OUT_TER)
        rect(im, cx - 6, y_base - 8, cx + 6, y_base - 6, TER_HI, outline=OUT_TER)
        rect(im, cx - 4, y_base - 5, cx - 2, y_base - 1, TER_HI)
        d = ImageDraw.Draw(im)
        d.ellipse([cx - 7, y_base - 17, cx + 7, y_base - 6], fill=LEAF_MD, outline=LEAF_OUT)
        d.ellipse([cx - 6, y_base - 16, cx + 4, y_base - 9], fill=LEAF_HI)
        d.ellipse([cx - 4, y_base - 15, cx + 1, y_base - 11], fill=LEAF_BR)
        if style == "flower":
            for fx, fy, fc in [(-3, -13, FLW_CORAL), (2, -12, FLW_WHT), (-1, -10, FLW_PINK), (4, -14, FLW_CORAL)]:
                px(im, cx + fx, y_base + fy, fc)


def draw_window(
    im: Image.Image,
    x: int,
    y: int,
    w: int,
    h: int,
    frame: tuple = GRY_DK,
    warm_glow: bool = False,
    bookshelves: bool = False,
    curtains: bool = False,
) -> None:
    if w < 4 or h < 4:
        return
    rect(im, x - 1, y - 2, x + w, y - 1, WHT_HI, outline=OUT_SLV)
    rect(im, x, y, x + w - 1, y + h - 1, GLS_IN, outline=frame)

    if warm_glow:
        rect(im, x + 1, y + 1, x + w - 2, y + h - 2, WARM_DK)
        rect(im, x + 2, y + 2, x + w - 3, y + h - 2, WARM_MD)
        rect(im, x + 3, y + max(2, h // 3), x + w - 4, y + h - 3, WARM_HI)
        if w >= 12 and h >= 9:
            rect(im, x + w // 2 - 2, y + h // 2, x + w // 2 + 2, y + h - 4, WARM_BR)
    else:
        rect(im, x + 1, y + 1, x + w - 2, y + h - 2, GLS_DK)
        mid_y = y + max(2, h // 2)
        rect(im, x + 1, y + 1, x + w - 2, mid_y, GLS_MD)
        for by in range(y + 2, mid_y, 3):
            rect(im, x + 2, by, x + w - 3, by, GLS_DK)

    if bookshelves and h >= 14:
        for sy in range(y + 4, y + h - 3, 6):
            rect(im, x + 2, sy, x + w - 3, sy, WOD_DK)
            for bx in range(x + 3, x + w - 4, 3):
                bc = RED_BATIK if (h2d(bx, sy, 41) % 3 == 0) else (GLD_MD if (h2d(bx, sy, 42) % 2 == 0) else EMR_DK)
                rect(im, bx, sy - 3, bx + 1, sy - 1, bc)

    if curtains and w >= 12:
        rect(im, x + 1, y + 1, x + 3, y + h - 2, CRM_SD)
        rect(im, x + w - 4, y + 1, x + w - 2, y + h - 2, CRM_SD)

    alpha_rect(im, x + 1, y + 1, x + w - 2, y + 2, (16, 22, 36, 92))

    if w >= 8 and h >= 7:
        for s in range(min(w - 5, h - 4, 8)):
            c_glare = WARM_BR if warm_glow else GLS_HI
            px(im, x + 2 + s, y + 2 + s // 2, c_glare)
            if not warm_glow:
                px(im, x + 3 + s, y + 2 + s // 2, GLS_HI)

    if w >= 12:
        rect(im, x + w // 2, y + 1, x + w // 2, y + h - 2, frame)
    if w >= 24:
        rect(im, x + w // 3, y + 1, x + w // 3, y + h - 2, frame)
        rect(im, x + (2 * w) // 3, y + 1, x + (2 * w) // 3, y + h - 2, frame)
    if h >= 12:
        rect(im, x + 1, y + h // 2, x + w - 2, y + h // 2, frame)

    rect(im, x - 2, y + h, x + w + 1, y + h + 1, WHT_HI, outline=OUT_SLV)
    rect(im, x - 1, y + h, x + w, y + h, WHT_BR)
    alpha_rect(im, x - 1, y + h + 2, x + w, y + h + 3, (22, 28, 44, 68))


def draw_batik_panel(im: Image.Image, x0: int, y0: int, x1: int, y1: int, bg: tuple, fg: tuple, dot: tuple, uplight: bool = False) -> None:
    rect(im, x0, y0, x1, y1, bg, outline=GRY_DK)
    rect(im, x0 + 1, y0 + 1, x1 - 1, y1 - 1, bg, outline=(120, 96, 62, 255))
    for y in range(y0 + 4, y1 - 2, 5):
        for x in range(x0 + 4, x1 - 2, 5):
            px(im, x, y, dot)
            px(im, x - 1, y - 1, fg); px(im, x + 1, y - 1, fg)
            px(im, x - 1, y + 1, fg); px(im, x + 1, y + 1, fg)
            px(im, x, y - 2, fg); px(im, x, y + 2, fg)
            px(im, x - 2, y, fg); px(im, x + 2, y, fg)
    alpha_rect(im, x0 + 1, y0 + 1, x1 - 1, y0 + 3, (20, 24, 38, 72))
    alpha_rect(im, x0 + 1, y0 + 1, x0 + 2, y1 - 1, (20, 24, 38, 46))
    if uplight:
        alpha_rect(im, x0 + 2, y1 - 7, x1 - 2, y1 - 2, (255, 224, 136, 44))


def draw_grand_lobby(
    im: Image.Image,
    cx: int,
    y_top: int,
    y_bot: int,
    half_w: int = 24,
    carpet: bool = False,
    wood_doors: bool = False,
    transom: bool = True,
) -> None:
    """Character-proportional grand entrance lobby (keeps door height ~28-36px matching player scale!)."""
    rect(im, cx - half_w, y_top, cx + half_w, y_bot, DOOR_BG, outline=OUT)
    door_top = y_top + 2

    if transom and (y_bot - y_top) >= 24:
        tr_bot = y_top + 6
        rect(im, cx - half_w + 2, y_top + 2, cx + half_w - 2, tr_bot, GLS_DK)
        rect(im, cx - half_w + 3, y_top + 3, cx + half_w - 3, tr_bot - 1, GLS_MD)
        alpha_rect(im, cx - half_w + 4, y_top + 3, cx + half_w - 4, tr_bot - 1, (255, 226, 150, 56))
        rect(im, cx - half_w + 1, tr_bot + 1, cx + half_w - 1, tr_bot + 2, WHT_HI)
        door_top = tr_bot + 3

    side_w = max(5, half_w // 3)
    if wood_doors:
        rect(im, cx - half_w + 2, door_top, cx - 2, y_bot - 1, WOD_MD, outline=OUT_WOD)
        rect(im, cx + 2, door_top, cx + half_w - 2, y_bot - 1, WOD_MD, outline=OUT_WOD)
        rect(im, cx - half_w + 5, door_top + 3, cx - 5, y_bot - 4, WOD_HI, outline=WOD_DK)
        rect(im, cx + 5, door_top + 3, cx + half_w - 5, y_bot - 4, WOD_HI, outline=WOD_DK)
        rect(im, cx - 4, (door_top + y_bot) // 2, cx - 3, (door_top + y_bot) // 2 + 3, GLD_HI)
        rect(im, cx + 3, (door_top + y_bot) // 2, cx + 4, (door_top + y_bot) // 2 + 3, GLD_HI)
    else:
        rect(im, cx - half_w + 2, door_top, cx - half_w + side_w, y_bot - 1, GLS_DK)
        rect(im, cx + half_w - side_w, door_top, cx + half_w - 2, y_bot - 1, GLS_DK)
        rect(im, cx - half_w + side_w + 2, door_top, cx - 2, y_bot - 1, GLS_MD)
        rect(im, cx + 2, door_top, cx + half_w - side_w - 2, y_bot - 1, GLS_MD)
        alpha_rect(im, cx - half_w + side_w + 3, y_bot - 12, cx + half_w - side_w - 3, y_bot - 1, (255, 224, 140, 74))
        alpha_rect(im, cx - half_w + side_w + 5, y_bot - 8, cx + half_w - side_w - 5, y_bot - 2, (255, 240, 184, 58))
        rect(im, cx - 1, door_top, cx + 1, y_bot - 1, WHT_HI)
        mid_y = (door_top + y_bot) // 2
        rect(im, cx - 3, mid_y - 2, cx - 3, mid_y + 3, GLD_HI)
        rect(im, cx + 3, mid_y - 2, cx + 3, mid_y + 3, GLD_HI)
        rect(im, cx - half_w + side_w + 4, door_top + 2, cx - half_w + side_w + 5, y_bot - 6, GLS_HI)
        rect(im, cx + 4, door_top + 2, cx + 5, y_bot - 6, GLS_HI)

    alpha_rect(im, cx - half_w - 9, y_bot + 2, cx + half_w + 11, min(im.height - 1, y_bot + 9), SHD_MID)
    rect(im, cx - half_w - 2, y_bot + 1, cx + half_w + 2, y_bot + 3, WHT_BR, outline=OUT_SLV)
    rect(im, cx - half_w - 5, y_bot + 3, cx + half_w + 5, y_bot + 5, GRY_HI, outline=OUT_SLV)
    rect(im, cx - half_w - 8, y_bot + 5, cx + half_w + 8, y_bot + 7, WHT_SD, outline=OUT_SLV)
    rect(im, cx - half_w - 8, y_bot + 1, cx - half_w - 4, y_bot + 6, CANDI_HI, outline=OUT)
    rect(im, cx + half_w + 4, y_bot + 1, cx + half_w + 8, y_bot + 6, CANDI_MD, outline=OUT)

    if carpet:
        cw = max(8, half_w // 2)
        rect(im, cx - cw, y_bot, cx + cw, y_bot + 7, RED_BATIK)
        rect(im, cx - cw + 1, y_bot, cx - cw + 1, y_bot + 7, GLD_HI)
        rect(im, cx + cw - 1, y_bot, cx + cw - 1, y_bot + 7, GLD_HI)
        for sy in (y_bot + 2, y_bot + 4, y_bot + 6):
            rect(im, cx - cw + 2, sy, cx + cw - 2, sy, RED_DK)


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
    out_c: tuple,
    ridge_dx: int = 34,
    ridge_y_ratio: float = 0.40,
    tile_step: int = 6,
    standing_seam: bool = False,
    finials: bool = True,
    rafters: bool = True,
    seed: int = 88,
) -> None:
    d = ImageDraw.Draw(im)
    w = x1 - x0
    h = y1 - y0
    rx0 = x0 + min(ridge_dx, w // 3)
    rx1 = x1 - min(ridge_dx, w // 3)
    ry = y0 + int(h * ridge_y_ratio)
    eave_y = y1 - 5

    d.polygon([(x0 + 4, y0), (x1 - 4, y0), (rx1, ry), (rx0, ry)], fill=c_top, outline=out_c)
    d.polygon([(x0 + 4, y0), (rx0, ry), (x0, eave_y)], fill=c_hi, outline=out_c)
    d.polygon([(x1 - 4, y0), (x1, eave_y), (rx1, ry)], fill=c_dk, outline=out_c)
    d.polygon([(rx0, ry), (rx1, ry), (x1, eave_y), (x0, eave_y)], fill=c_md, outline=out_c)

    if standing_seam:
        sheen_ov = Image.new("RGBA", im.size, T)
        sd_draw = ImageDraw.Draw(sheen_ov)
        sd_draw.polygon(
            [(rx0 + 4, ry + 1), (rx0 + w // 3, ry + 1), (x0 + w // 2, eave_y - 1), (x0 + w // 6, eave_y - 1)],
            fill=(255, 255, 255, 38),
        )
        im.alpha_composite(sheen_ov)
        for sx in range(rx0 + 6, rx1 - 4, 10):
            d.line([(sx, ry + 2), (sx, eave_y - 1)], fill=c_dk)
            d.line([(sx + 1, ry + 2), (sx + 1, eave_y - 1)], fill=c_hi)
            d.line([(sx, y0 + 2), (sx, ry - 2)], fill=c_md)
        for sy in range(y0 + 10, eave_y - 4, 10):
            t_l = (sy - y0) / max(1, eave_y - y0)
            lx_edge = int(x0 + 4 - 4 * t_l) + 2
            lx_hip = int(x0 + 4 + (rx0 - (x0 + 4)) * min(1.0, (sy - y0) / max(1, ry - y0))) - 1 if sy <= ry else int(rx0 - (rx0 - x0) * ((sy - ry) / max(1, eave_y - ry))) - 1
            if lx_hip > lx_edge + 3:
                d.line([(lx_edge, sy), (lx_hip, sy)], fill=c_md)
            rx_edge = int(x1 - 4 + 4 * t_l) - 2
            rx_hip = int(x1 - 4 - ((x1 - 4) - rx1) * min(1.0, (sy - y0) / max(1, ry - y0))) + 1 if sy <= ry else int(rx1 + (x1 - rx1) * ((sy - ry) / max(1, eave_y - ry))) + 1
            if rx_edge > rx_hip + 3:
                d.line([(rx_hip, sy), (rx_edge, sy)], fill=out_c)
        for sy in range(ry + 8, eave_y - 3, 10):
            t = (sy - ry) / max(1, eave_y - ry)
            lx = int(rx0 - (rx0 - x0) * t) + 3
            rx = int(rx1 + (x1 - rx1) * t) - 3
            d.line([(lx, sy), (rx, sy)], fill=c_dk)
            if sy - 1 > ry + 2:
                d.line([(lx, sy - 1), (rx, sy - 1)], fill=c_hi)
        rect(im, x0, eave_y, x1, y1, c_dk, outline=out_c)
        rect(im, x0 + 1, eave_y + 1, x1 - 1, eave_y + 1, c_hi)
        rect(im, x0 + 1, y1 - 1, x1 - 1, y1 - 1, out_c)
    else:
        row_idx = 0
        for ty in range(ry + tile_step, eave_y - 1, tile_step):
            t = (ty - ry) / max(1, eave_y - ry)
            lx = int(rx0 - (rx0 - x0) * t) + 2
            rx = int(rx1 + (x1 - rx1) * t) - 2
            d.line([(lx, ty), (rx, ty)], fill=c_dk)
            if ty - 1 > ry:
                d.line([(lx, ty - 1), (rx, ty - 1)], fill=c_hi)
            off = (row_idx % 2) * 4
            for tx in range(lx + 3 + off, rx - 3, 8):
                d.line([(tx, ty - tile_step + 2), (tx, ty - 1)], fill=c_dk)
                rv = h2d(tx, ty, seed) % 7
                if rv == 0:
                    rect(im, tx + 1, ty - tile_step + 2, min(rx - 1, tx + 4), ty - 2, c_hi)
                elif rv == 1:
                    rect(im, tx + 1, ty - tile_step + 2, min(rx - 1, tx + 3), ty - 2, c_top)
                elif rv == 2 and ty > eave_y - 14:
                    px(im, tx + 2, ty - 2, (74, 86, 52, 255))
            row_idx += 1

        for ty in range(y0 + tile_step, ry - 1, tile_step):
            t = (ty - y0) / max(1, ry - y0)
            lx = int(x0 + 4 + (rx0 - (x0 + 4)) * t) + 2
            rx = int(x1 - 4 - ((x1 - 4) - rx1) * t) - 2
            d.line([(lx, ty), (rx, ty)], fill=c_md)
            for tx in range(lx + 4, rx - 4, 10):
                px(im, tx, ty - 1, c_hi)

        for ty in range(y0 + tile_step, eave_y - 2, tile_step):
            t_left = (ty - y0) / max(1, eave_y - y0)
            xl = int(x0 + 4 - 4 * t_left) + 2
            xr_mid = int(x0 + 4 + (rx0 - (x0 + 4)) * min(1.0, (ty - y0) / max(1, ry - y0))) - 1 if ty <= ry else int(rx0 - (rx0 - x0) * ((ty - ry) / max(1, eave_y - ry))) - 1
            if xr_mid > xl + 2:
                d.line([(xl, ty), (xr_mid, ty)], fill=c_md)
            xr = int(x1 - 4 + 4 * t_left) - 2
            xl_mid = int(x1 - 4 - ((x1 - 4) - rx1) * min(1.0, (ty - y0) / max(1, ry - y0))) + 1 if ty <= ry else int(rx1 + (x1 - rx1) * ((ty - ry) / max(1, eave_y - ry))) + 1
            if xr > xl_mid + 2:
                d.line([(xl_mid, ty), (xr, ty)], fill=out_c)

        rect(im, x0, eave_y, x1, y1, WOD_DK if rafters else c_dk, outline=out_c)
        rect(im, x0 + 1, eave_y, x1 - 1, eave_y + 1, c_md)
        for sx in range(x0 + 2, x1 - 2, 6):
            rect(im, sx, eave_y - 1, min(x1 - 2, sx + 3), eave_y + 1, c_hi)
            px(im, sx + 4, eave_y + 1, out_c)
        if rafters:
            for rx in range(x0 + 4, x1 - 3, 8):
                rect(im, rx, y1 - 2, min(x1 - 2, rx + 2), y1, WOD_HI)
                px(im, rx, y1, out_c)

    d.line([(x0 + 4, y0), (rx0, ry)], fill=c_hi, width=2)
    d.line([(x0 + 4, y0), (rx0, ry)], fill=out_c)
    d.line([(x1 - 4, y0), (rx1, ry)], fill=out_c)
    d.line([(x0, eave_y), (rx0, ry)], fill=c_hi, width=2)
    d.line([(x0, eave_y), (rx0, ry)], fill=out_c)
    d.line([(x1, eave_y), (rx1, ry)], fill=out_c)

    rect(im, rx0, ry - 2, rx1, ry + 1, c_hi, outline=out_c)
    for rx in range(rx0 + 4, rx1 - 3, 6):
        px(im, rx, ry - 1, c_dk)
        px(im, rx + 1, ry - 1, c_hi)

    if finials and (rx1 - rx0) >= 14:
        for fx in (rx0, rx1):
            rect(im, fx - 1, ry - 5, fx + 1, ry - 1, GLD_MD if not standing_seam else SLV_HI, outline=out_c)
            px(im, fx, ry - 6, GLD_BR if not standing_seam else SLV_BR)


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
    out_c: tuple,
    tile_step: int = 7,
) -> None:
    d = ImageDraw.Draw(im)
    cx = (x0 + x1) // 2
    eave_y = y1 - 5
    ry0 = y0 + 28
    ry1 = eave_y - 38

    d.polygon([(x0 + 4, y0), (x1 - 4, y0), (cx, ry0)], fill=c_top, outline=out_c)
    d.polygon([(x0 + 4, y0), (cx, ry0), (cx, ry1), (x0, eave_y)], fill=c_hi, outline=out_c)
    d.polygon([(x1 - 4, y0), (x1, eave_y), (cx, ry1), (cx, ry0)], fill=c_dk, outline=out_c)
    d.polygon([(cx, ry1), (x1, eave_y), (x0, eave_y)], fill=c_md, outline=out_c)

    for idx, ty in enumerate(range(ry0 + tile_step, ry1, tile_step)):
        d.line([(x0 + 5, ty), (cx - 2, ty)], fill=c_md)
        d.line([(cx + 2, ty), (x1 - 5, ty)], fill=out_c)
        off = (idx % 2) * 6
        for tx in range(x0 + 8 + off, cx - 4, 10):
            d.line([(tx, ty - tile_step + 2), (tx, ty - 1)], fill=c_md)
            if h2d(tx, ty, 51) % 4 == 0:
                rect(im, tx + 1, ty - tile_step + 2, min(cx - 3, tx + 4), ty - 2, c_top)
        for tx in range(cx + 6 + off, x1 - 6, 10):
            d.line([(tx, ty - tile_step + 2), (tx, ty - 1)], fill=out_c)

    for idx, ty in enumerate(range(ry1 + tile_step, eave_y - 1, tile_step)):
        t = (ty - ry1) / max(1, eave_y - ry1)
        lx = int(cx - (cx - x0) * t) + 2
        rx = int(cx + (x1 - cx) * t) - 2
        d.line([(lx, ty), (rx, ty)], fill=c_dk)
        d.line([(lx, ty - 1), (rx, ty - 1)], fill=c_hi)
        off = (idx % 2) * 4
        for tx in range(lx + 4 + off, rx - 3, 8):
            d.line([(tx, ty - tile_step + 2), (tx, ty - 1)], fill=c_dk)

    rect(im, cx - 2, ry0, cx + 2, ry1, c_hi, outline=out_c)
    for sy in range(ry0 + 4, ry1 - 2, 6):
        rect(im, cx - 1, sy, cx + 1, sy, c_dk)
    d.line([(x0 + 4, y0), (cx, ry0)], fill=out_c)
    d.line([(x1 - 4, y0), (cx, ry0)], fill=out_c)
    d.line([(x0, eave_y), (cx, ry1)], fill=out_c)
    d.line([(x1, eave_y), (cx, ry1)], fill=out_c)

    rect(im, x0, eave_y, x1, y1, WOD_DK, outline=out_c)
    for sx in range(x0 + 2, x1 - 2, 6):
        rect(im, sx, eave_y - 1, min(x1 - 2, sx + 3), eave_y + 1, c_hi)
    for rx in range(x0 + 5, x1 - 4, 8):
        rect(im, rx, y1 - 2, min(x1 - 2, rx + 2), y1, WOD_HI)


def draw_flat_parapet_roof(im: Image.Image, x0: int, y0: int, x1: int, y1: int, deck: tuple, hi: tuple, sd: tuple) -> None:
    rect(im, x0, y0, x1, y1, hi, outline=OUT_SLV)
    rect(im, x0 + 5, y0 + 5, x1 - 5, y1 - 5, deck, outline=sd)
    alpha_rect(im, x0 + 6, y0 + 6, x1 - 6, y0 + 9, (20, 26, 40, 62))
    alpha_rect(im, x0 + 6, y0 + 6, x0 + 8, y1 - 6, (20, 26, 40, 44))
    for sx in range(x0 + 20, x1 - 12, 20):
        ImageDraw.Draw(im).line([(sx, y0 + 6), (sx, y1 - 6)], fill=sd)
    for hx in (x0 + 14, x1 - 34):
        alpha_rect(im, hx + 2, y0 + 27, hx + 21, y0 + 30, SHD_MID)
        rect(im, hx, y0 + 14, hx + 19, y0 + 27, SLV_MD, outline=OUT_SLV)
        rect(im, hx + 1, y0 + 15, hx + 18, y0 + 17, SLV_HI)
        ImageDraw.Draw(im).ellipse([hx + 2, y0 + 18, hx + 9, y0 + 25], fill=CHR_DK, outline=OUT_CHR)
        px(im, hx + 5, y0 + 21, GRY_HI); px(im, hx + 6, y0 + 22, GRY_HI)
        for ly in range(y0 + 19, y0 + 26, 2):
            rect(im, hx + 11, ly, hx + 17, ly, CHR_MD)
        rect(im, hx + 19, y0 + 20, hx + 22, y0 + 22, GRY_DK)


def draw_rooftop_turbine(im: Image.Image, cx: int, cy: int) -> None:
    alpha_ellipse(im, cx - 4, cy, cx + 6, cy + 4, SHD_MID)
    rect(im, cx - 3, cy - 2, cx + 3, cy + 2, SLV_MD, outline=OUT_SLV)
    ImageDraw.Draw(im).ellipse([cx - 4, cy - 6, cx + 4, cy], fill=SLV_HI, outline=OUT_SLV)
    px(im, cx - 1, cy - 4, SLV_BR); px(im, cx + 1, cy - 3, SLV_DK)


def draw_untidar_crest(im: Image.Image, cx: int, cy: int, r: int = 5) -> None:
    d = ImageDraw.Draw(im)
    d.ellipse([cx - r, cy - r, cx + r, cy + r], fill=GLD_MD, outline=OUT_CHR)
    d.ellipse([cx - r + 1, cy - r + 1, cx + r - 1, cy + r - 1], fill=(28, 48, 92, 255), outline=GLD_HI)
    px(im, cx, cy, GLD_BR); px(im, cx, cy - 1, GLD_HI); px(im, cx - 1, cy, GLD_HI); px(im, cx + 1, cy, GLD_HI)


def _draw_flower_box(im: Image.Image, x0: int, y0: int, w: int, seed: int = 77) -> None:
    alpha_rect(im, x0 + 1, y0 + 5, x0 + w, y0 + 7, (20, 26, 42, 66))
    rect(im, x0, y0, x0 + w - 1, y0 + 4, WOD_MD, outline=OUT_WOD)
    rect(im, x0 + 1, y0 + 1, x0 + w - 2, y0 + 1, WOD_HI)
    for fx in range(x0 + 1, x0 + w - 1, 2):
        r = h2d(fx, y0, seed) % 6
        px(im, fx, y0 - 1, LEAF_MD if r % 2 else LEAF_HI)
        px(im, fx + 1, y0 - 1, LEAF_DK if r < 2 else LEAF_HI)
        px(im, fx, y0 - 2, LEAF_BR if r < 2 else LEAF_HI)
        if r == 0:
            px(im, fx, y0 - 2, FLW_CORAL)
        elif r == 1:
            px(im, fx + 1, y0 - 2, FLW_PINK)
        elif r == 2:
            px(im, fx, y0 - 1, FLW_WHT)


# =====================================================================
# 1. GKU dr. H. R. SUPARSONO (340x300 — Monumental Deep Joglo Pavilion!)
#    Deep backward-extending clay roof + soaring Joglo crown + 5 Kawung panels
# =====================================================================
def make_gku() -> Image.Image:
    im = Image.new("RGBA", (340, 300), T)
    d = ImageDraw.Draw(im)
    y_eave, y_base = 182, 290
    cx = 170
    draw_ground_shadow(im, 10, 329, y_base, y_eave)

    # Monumental deeper maroon clay hip roof extending grandly northward (y=46..182)
    draw_34_hip_roof(
        im, 8, 46, 331, y_eave,
        MRN_TOP, MRN_HI, MRN_MD, MRN_DK, OUT_MRN,
        ridge_dx=66, ridge_y_ratio=0.40, tile_step=7, finials=True, rafters=True, seed=201
    )

    # Grand soaring upper Joglo double-tier pyramid crown!
    apex_y = 6
    bl, br, bt, bb = 98, 242, 54, 134
    alpha_rect(im, bl + 4, bb + 4, br + 6, bb + 13, SHD_MID)
    d.polygon([(cx, apex_y), (bl, bt), (br, bt)], fill=MRN_TOP, outline=OUT_MRN)
    d.polygon([(cx, apex_y), (bl, bb), (bl, bt)], fill=MRN_HI, outline=OUT_MRN)
    d.polygon([(cx, apex_y), (br, bt), (br, bb)], fill=MRN_DK, outline=OUT_MRN)
    d.polygon([(cx, apex_y), (br, bb), (bl, bb)], fill=MRN_MD, outline=OUT_MRN)
    for idx, ty in enumerate(range(22, bb - 2, 7)):
        t = (ty - apex_y) / float(bb - apex_y)
        lx = int(cx - 70 * t) + 2
        rx = int(cx + 70 * t) - 2
        d.line([(lx, ty), (rx, ty)], fill=MRN_DK)
        d.line([(lx, ty - 1), (rx, ty - 1)], fill=MRN_HI)
        off = (idx % 2) * 4
        for tx in range(lx + 4 + off, rx - 3, 8):
            d.line([(tx, ty - 5), (tx, ty - 1)], fill=MRN_DK)
    d.line([(cx, apex_y + 2), (bl + 2, bb - 1)], fill=MRN_BR)
    d.line([(cx, apex_y + 2), (br - 2, bb - 1)], fill=OUT_MRN)
    rect(im, bl, bb, br, bb + 6, WOD_DK, outline=OUT_MRN)
    for sx in range(bl + 2, br - 2, 6):
        rect(im, sx, bb - 1, min(br - 2, sx + 3), bb + 1, MRN_HI)
    for rx in range(bl + 4, br - 3, 8):
        rect(im, rx, bb + 3, min(br - 2, rx + 2), bb + 6, WOD_HI)
    # Ornate golden Javanese mustaka crown finial
    rect(im, cx - 4, apex_y + 1, cx + 4, apex_y + 5, GLD_MD, outline=OUT_MRN)
    rect(im, cx - 2, apex_y - 2, cx + 2, apex_y + 2, GLD_HI, outline=GLD_DK)
    rect(im, cx - 1, 0, cx + 1, apex_y, GLD_BR)

    # Wide concrete facade with upper clerestory louver gallery & corner pilasters
    draw_wall_texture(im, 12, y_eave, 327, y_base, WHT_MD, WHT_HI, WHT_SD, seed=101, stone_courses=True)
    rect(im, 13, y_eave + 1, 326, y_eave + 15, WHT_HI)
    draw_eave_shadow(im, 12, 327, y_eave, 7, rafters=True)
    draw_cornice_band(im, 12, y_eave + 15, 327, WHT_BR, WHT_SD, 2)

    for wx in range(78, 262, 10):
        rect(im, wx, y_eave + 6, wx + 6, y_eave + 13, CHR_DK, outline=GRY_MD)
        rect(im, wx + 1, y_eave + 8, wx + 5, y_eave + 8, GRY_DK)
        rect(im, wx + 1, y_eave + 11, wx + 5, y_eave + 11, GRY_DK)

    draw_pilaster(im, 12, y_eave + 15, y_base, w=7, c_br=WHT_BR, c_hi=WHT_HI, c_md=WHT_MD, c_dk=WHT_SD, out_c=OUT_SLV)
    draw_pilaster(im, 320, y_eave + 15, y_base, w=7, c_br=WHT_BR, c_hi=WHT_HI, c_md=WHT_MD, c_dk=WHT_SD, out_c=OUT_SLV)

    # Wide auditorium wing windows (52px split-bay windows per wing!)
    for idx_w, wx0 in enumerate((22, 264)):
        draw_window(im, wx0, y_eave + 20, 52, 38, GRY_DK, warm_glow=(idx_w == 0), curtains=True)
        rect(im, wx0 - 4, y_eave + 62, wx0 + 55, y_eave + 67, GLD_MD, outline=GLD_DK)
        rect(im, wx0 - 3, y_eave + 63, wx0 + 54, y_eave + 64, GLD_BR)
        alpha_rect(im, wx0 - 3, y_eave + 68, wx0 + 54, y_eave + 69, (20, 26, 42, 68))
        draw_window(im, wx0, y_eave + 71, 52, 31, GRY_DK, warm_glow=True)

    # Grand 5-panel carved Kawung batik central gallery!
    rect(im, 78, y_eave + 18, 261, y_eave + 61, CANDI_MD, outline=OUT_SLV)
    for i in range(5):
        bx0 = 84 + i * 35
        draw_batik_panel(im, bx0, y_eave + 22, bx0 + 30, y_eave + 57, GLD_HI, RED_BATIK, OUT_MRN, uplight=True)

    # Ground-floor batu candi piers flanking grand portico + flowering vines
    draw_candi_plinth(im, 78, y_eave + 62, 114, y_base)
    draw_candi_plinth(im, 225, y_eave + 62, 261, y_base)
    draw_climbing_ivy(im, 80, y_eave + 64, 9, 24, seed=211, flowers=True)
    draw_climbing_ivy(im, 250, y_eave + 64, 9, 24, seed=212, flowers=True)

    # Grand portico canopy + crest + character-proportional lobby + crimson carpet
    rect(im, 102, y_eave + 59, 237, y_eave + 70, WHT_HI, outline=OUT_SLV)
    rect(im, 103, y_eave + 60, 236, y_eave + 61, WHT_BR)
    rect(im, 106, y_eave + 63, 233, y_eave + 67, GLD_MD, outline=GLD_DK)
    rect(im, 107, y_eave + 64, 232, y_eave + 64, GLD_BR)
    alpha_rect(im, 104, y_eave + 71, 235, y_eave + 75, EAVE_SHD)
    draw_untidar_crest(im, cx, y_eave + 65, r=5)

    draw_grand_lobby(im, cx, y_eave + 72, y_base, half_w=34, carpet=True, transom=True)
    draw_wall_lantern(im, 122, y_eave + 84, warm_halo=True)
    draw_wall_lantern(im, 217, y_eave + 84, warm_halo=True)
    draw_potted_shrub(im, 94, y_base + 2, style="palm")
    draw_potted_shrub(im, 245, y_base + 2, style="palm")

    im.save(os.path.join(BLDG_DIR, "bldg_gku_suparsono.png"))
    return im


# =====================================================================
# 2. GEDUNG REKTORAT — RUANG GUILD (316x236 — Expanded from 268x216!)
#    8 towering fluted gold columns, wider 5-story brise-soleil wings, grand cupola
# =====================================================================
def make_rektorat() -> Image.Image:
    im = Image.new("RGBA", (316, 236), T)
    d = ImageDraw.Draw(im)
    y_eave, y_base = 104, 226
    cx = 158
    draw_ground_shadow(im, 12, 303, y_base, y_eave)

    draw_flat_parapet_roof(im, 14, 42, 301, y_eave, GRY_MD, WHT_HI, GRY_DK)
    draw_34_hip_roof(im, 64, 4, 251, 70, CHR_TOP, CHR_HI, CHR_MD, CHR_DK, OUT_CHR, ridge_dx=38, ridge_y_ratio=0.42, tile_step=6, finials=True, rafters=True, seed=202)
    draw_wall_texture(im, 72, 70, 243, 90, CRM_MD, CRM_HI, CRM_SD, seed=102)
    draw_eave_shadow(im, 72, 243, 70, 5, rafters=True)
    for wx in range(80, 234, 12):
        rect(im, wx, 75, wx + 7, 84, GLS_DK, outline=OUT_CHR)
        rect(im, wx + 1, 76, wx + 6, 79, WARM_MD if (wx % 24 == 8) else GLS_MD)
    alpha_rect(im, 72, 91, 243, 95, SHD_MID)

    # Main 5-story facade
    draw_wall_texture(im, 16, y_eave, 299, y_base, GRY_HI, WHT_MD, GRY_MD, seed=103, stone_courses=True)
    draw_cornice_band(im, 14, y_eave, 301, WHT_BR, GRY_MD, 3)
    draw_eave_shadow(im, 16, 299, y_eave + 3, 6, rafters=False)

    # Wider 5-story architectural sun-louvers with twin office bays per wing!
    for f_idx, fy in enumerate((112, 134, 156, 178, 200)):
        rect(im, 16, fy, 83, fy + 4, WHT_BR, outline=OUT_SLV)
        rect(im, 17, fy + 3, 82, fy + 4, GRY_MD)
        alpha_rect(im, 17, fy + 5, 82, fy + 7, (20, 26, 42, 74))
        draw_window(im, 22, fy + 6, 26, 12, GRY_DK, warm_glow=(f_idx in (1, 3)))
        draw_window(im, 52, fy + 6, 26, 12, GRY_DK, warm_glow=(f_idx in (2, 4)))

        rect(im, 232, fy, 299, fy + 4, WHT_BR, outline=OUT_SLV)
        rect(im, 233, fy + 3, 298, fy + 4, GRY_MD)
        alpha_rect(im, 233, fy + 5, 298, fy + 7, (20, 26, 42, 74))
        draw_window(im, 237, fy + 6, 26, 12, GRY_DK, warm_glow=(f_idx in (0, 2)))
        draw_window(im, 267, fy + 6, 26, 12, GRY_DK, warm_glow=(f_idx in (1, 3)))

    # 8 Towering fluted golden columns (4 per side!) framing central curtain-wall atrium!
    for fx in (84, 94, 104, 114, 194, 204, 214, 224):
        draw_pilaster(im, fx, y_eave + 3, y_base - 4, w=8, c_br=GLD_BR, c_hi=GLD_HI, c_md=GLD_MD, c_dk=GLD_DK, out_c=GLD_DK)

    # Grand central glass curtain-wall atrium with warm interior chandelier glow
    rect(im, 125, y_eave + 3, 191, 180, GLS_DK, outline=OUT_SLV)
    rect(im, 127, y_eave + 5, 146, 178, GLS_MD)
    rect(im, 170, y_eave + 5, 189, 178, GLS_MD)
    rect(im, 147, y_eave + 5, 169, 178, GLS_IN)
    alpha_ellipse(im, 140, 128, 176, 166, (255, 224, 138, 74))
    alpha_ellipse(im, 150, 138, 166, 156, (255, 244, 194, 88))
    d.line([(129, 112), (144, 144)], fill=GLS_HI, width=2)
    d.line([(172, 116), (187, 148)], fill=GLS_HI, width=2)
    for gy in range(118, 176, 14):
        rect(im, 126, gy, 190, gy + 1, GRY_HI)

    # Ornate institutional pediment canopy with central clock & navy-gold banner
    rect(im, 110, 172, 206, 186, WHT_HI, outline=OUT_SLV)
    rect(im, 111, 173, 205, 174, WHT_BR)
    rect(im, 112, 183, 204, 186, GRY_MD)
    rect(im, 124, 177, 192, 182, (26, 46, 86, 255), outline=GLD_DK)
    rect(im, 128, 179, 188, 180, GLD_HI)
    d.ellipse([cx - 7, 165, cx + 7, 179], fill=GLD_MD, outline=OUT_CHR)
    d.ellipse([cx - 5, 167, cx + 5, 177], fill=WHT_BR, outline=GLD_DK)
    px(im, cx, 172, OUT_CHR); px(im, cx, 169, OUT_CHR); px(im, cx + 2, 172, OUT_CHR)
    alpha_rect(im, 114, 187, 202, 191, EAVE_SHD)

    draw_pilaster(im, 118, 186, y_base, w=9, c_br=WHT_BR, c_hi=WHT_HI, c_md=WHT_MD, c_dk=GRY_MD, out_c=OUT_SLV)
    draw_pilaster(im, 189, 186, y_base, w=9, c_br=WHT_BR, c_hi=WHT_HI, c_md=WHT_MD, c_dk=GRY_MD, out_c=OUT_SLV)
    draw_grand_lobby(im, cx, 188, y_base, half_w=24, carpet=True, transom=True)
    draw_wall_lantern(im, 130, 202, warm_halo=True)
    draw_wall_lantern(im, 186, 202, warm_halo=True)
    draw_potted_shrub(im, 102, y_base + 2, style="ficus")
    draw_potted_shrub(im, 214, y_base + 2, style="ficus")

    im.save(os.path.join(BLDG_DIR, "bldg_rektorat.png"))
    return im


# =====================================================================
# 3. GEDUNG FAKULTAS EKONOMI — GEDUNG A.01 (364x196 — Expanded from 308x176!)
#    3 full window columns per wing, 8 fluted gold pilasters, monumental silver roof!
# =====================================================================
def make_ekonomi() -> Image.Image:
    im = Image.new("RGBA", (364, 196), T)
    y_eave, y_base = 94, 186
    cx = 182
    draw_ground_shadow(im, 8, 355, y_base, y_eave)

    # Monumental standing-seam silver roof with 3 rooftop turbines + lightning spire
    draw_34_hip_roof(im, 6, 6, 357, y_eave, SLV_TOP, SLV_HI, SLV_MD, SLV_DK, OUT_SLV, ridge_dx=54, ridge_y_ratio=0.40, tile_step=6, standing_seam=True, finials=True, seed=203)
    draw_rooftop_turbine(im, 104, 30)
    draw_rooftop_turbine(im, 182, 30)
    draw_rooftop_turbine(im, 260, 30)
    rect(im, cx, 1, cx, 18, SLV_HI); px(im, cx, 0, GLD_BR)

    # Textured warm-white facade + batu candi masonry plinth
    draw_wall_texture(im, 10, y_eave, 353, y_base, WHT_MD, WHT_HI, WHT_SD, seed=104, stone_courses=True)
    draw_eave_shadow(im, 10, 353, y_eave, 7, rafters=True)
    draw_cornice_band(im, 10, 152, 353, WHT_BR, GRY_MD, 2)
    draw_candi_plinth(im, 10, 154, 353, y_base)

    # 8 Signature fluted golden structural pilasters (4 left, 4 right)!
    for px0 in (14, 44, 74, 104, 250, 280, 310, 340):
        draw_pilaster(im, px0, y_eave + 1, 153, w=8, c_br=GLD_BR, c_hi=GLD_HI, c_md=GLD_MD, c_dk=GLD_DK, out_c=GLD_DK)

    # 3 full lecture-room window columns per wing (18 upper windows total!)
    for f_i, fy in enumerate((102, 119, 136)):
        for c_i, wx in enumerate((24, 54, 84)):
            draw_window(im, wx, fy, 18, 12, GRY_DK, warm_glow=((f_i + c_i) % 3 == 1))
        for c_i, wx in enumerate((260, 290, 320)):
            draw_window(im, wx, fy, 18, 12, GRY_DK, warm_glow=((f_i + c_i) % 3 == 2))

    # Detailed outdoor AC condensers mounted cleanly along wing bays
    draw_ac_unit(im, 29, 113); draw_ac_unit(im, 88, 130)
    draw_ac_unit(im, 264, 113); draw_ac_unit(im, 322, 130)

    # Grand central triple Kawung batik screen bay!
    rect(im, 118, 100, 152, 150, CANDI_MD, outline=OUT_SLV)
    draw_batik_panel(im, 122, 104, 148, 146, WHT_HI, GRY_MD, GRY_DK)
    rect(im, 211, 100, 245, 150, CANDI_MD, outline=OUT_SLV)
    draw_batik_panel(im, 215, 104, 241, 146, WHT_HI, GRY_MD, GRY_DK)

    rect(im, 157, 101, 206, 148, ORG_MD, outline=OUT_TER)
    rect(im, 158, 102, 205, 103, ORG_HI)
    draw_batik_panel(im, 162, 106, 201, 143, WHT_BR, GLD_MD, ORG_DK, uplight=True)

    # Ground floor: embossed UNTIDAR medallion + gold faculty signage + 3 ground office windows
    draw_untidar_crest(im, 30, 168, r=5)
    rect(im, 40, 162, 106, 166, GLD_HI, outline=GLD_DK)
    rect(im, 41, 163, 105, 163, GLD_BR)
    rect(im, 40, 169, 86, 172, GLD_MD, outline=GLD_DK)
    draw_window(im, 250, 161, 28, 19, CANDI_DK, warm_glow=True)
    draw_window(im, 284, 161, 28, 19, CANDI_DK, warm_glow=False)
    draw_window(im, 318, 161, 26, 19, CANDI_DK, warm_glow=True)

    # Entrance canopy + brass lanterns + character-proportional grand lobby + potted ficus + corner ivy
    rect(im, cx - 36, 150, cx + 36, 155, WHT_HI, outline=OUT_SLV)
    rect(im, cx - 35, 151, cx + 35, 151, WHT_BR)
    alpha_rect(im, cx - 34, 156, cx + 34, 159, EAVE_SHD)
    draw_grand_lobby(im, cx, 155, y_base, half_w=28, carpet=False, transom=True)
    draw_wall_lantern(im, cx - 36, 167, warm_halo=True)
    draw_wall_lantern(im, cx + 36, 167, warm_halo=True)
    draw_potted_shrub(im, 134, y_base + 2, style="ficus")
    draw_potted_shrub(im, 230, y_base + 2, style="ficus")
    draw_climbing_ivy(im, 12, 160, 10, 25, seed=213, flowers=False)

    im.save(os.path.join(BLDG_DIR, "bldg_ekonomi.png"))
    return im


# =====================================================================
# 4. POS MASUK — SECURITY GATEHOUSE (148x114 — Expanded from 132x106!)
# =====================================================================
def make_pos_masuk() -> Image.Image:
    im = Image.new("RGBA", (148, 114), T)
    y_eave, y_base = 60, 104
    draw_ground_shadow(im, 8, 139, y_base, y_eave)

    # Broader maroon scalloped roof with rafters & beacon
    draw_34_hip_roof(im, 6, 6, 106, y_eave, MRN_TOP, MRN_HI, MRN_MD, MRN_DK, OUT_MRN, ridge_dx=22, ridge_y_ratio=0.42, tile_step=5, finials=True, rafters=True, seed=212)

    # Blue-red security beacon dome on front right eave
    alpha_ellipse(im, 91, 46, 105, 58, (88, 178, 255, 58))
    rect(im, 95, 51, 101, 55, CHR_DK, outline=OUT_CHR)
    rect(im, 96, 49, 98, 52, (78, 186, 255, 255))
    rect(im, 99, 49, 100, 52, RED_HI)
    px(im, 97, 49, WHT_BR)

    draw_wall_texture(im, 12, y_eave, 100, y_base, WHT_HI, WHT_BR, WHT_SD, seed=117)
    draw_eave_shadow(im, 12, 100, y_eave, 5, rafters=True)
    draw_candi_plinth(im, 12, 90, 100, y_base)

    # Navy "POS KEAMANAN" plaque over wider twin-pane security window
    rect(im, 20, 62, 58, 66, (26, 46, 86, 255), outline=OUT_CHR)
    rect(im, 24, 64, 54, 64, GLD_HI)

    draw_window(im, 18, 68, 42, 18, GRY_DK, warm_glow=True)
    rect(im, 24, 78, 32, 83, (58, 148, 210, 255), outline=CHR_DK)
    px(im, 26, 80, GLS_HI)
    rect(im, 46, 79, 54, 83, (58, 148, 210, 255), outline=CHR_DK)

    draw_grand_lobby(im, 79, 72, y_base, half_w=13, transom=False)
    draw_wall_lantern(im, 63, 76, warm_halo=True)
    draw_potted_shrub(im, 16, y_base + 1, style="flower")

    # Heavy yellow-and-black security boom barrier pedestal + longer striped arm
    alpha_rect(im, 109, y_base - 1, 126, y_base + 3, SHD_MID)
    rect(im, 110, 72, 122, y_base, GLD_MD, outline=OUT_CHR)
    rect(im, 111, 73, 115, y_base - 1, GLD_HI)
    rect(im, 111, 73, 121, 75, GLD_BR)
    for sx in range(111, 121, 3):
        rect(im, sx, y_base - 4, sx + 1, y_base - 1, CHR_DK)
    rect(im, 113, 77, 119, 83, CHR_MD, outline=OUT_CHR)
    px(im, 116, 80, GLD_HI)
    alpha_rect(im, 117, 84, 146, 86, SHD_MID)
    for i, bx in enumerate(range(117, 146, 5)):
        col = RED_BATIK if i % 2 == 0 else WHT_BR
        rect(im, bx, 78, min(146, bx + 4), 82, col, outline=OUT_MRN)
        if i % 2 == 1:
            px(im, bx + 1, 79, WHT_BR)

    im.save(os.path.join(BLDG_DIR, "bldg_pos_masuk.png"))
    return im


# =====================================================================
# 5A/5B/5C. GEDUNG FKIP 1 (356x196), FKIP 2 (364x200), FKIP 3 (304x192)
#           Naturally expanded side wings + 4-window central pavilions!
# =====================================================================
def _draw_fkip_base(
    im: Image.Image,
    wall_c: tuple,
    wall_hi: tuple,
    wall_sd: tuple,
    roof_palette: tuple,
    seed: int,
    pav_half_w: int = 72,
) -> tuple[int, int, int, int]:
    W, H = im.size
    cx = W // 2
    y_base = H - 10
    y_eave = y_base - 86
    y_pav_eave = y_eave - 10
    pl = cx - pav_half_w
    pr = cx + pav_half_w
    r_top, r_hi, r_md, r_dk, r_out = roof_palette
    draw_ground_shadow(im, 8, W - 9, y_base, y_eave)

    draw_34_hip_roof(im, 8, 34, pl + 16, y_eave, r_top, r_hi, r_md, r_dk, r_out, ridge_dx=24, ridge_y_ratio=0.42, tile_step=6, finials=True, rafters=True, seed=seed)
    draw_34_hip_roof(im, pr - 16, 34, W - 9, y_eave, r_top, r_hi, r_md, r_dk, r_out, ridge_dx=24, ridge_y_ratio=0.42, tile_step=6, finials=True, rafters=True, seed=seed + 1)
    draw_34_hip_roof(im, pl - 8, 4, pr + 8, y_pav_eave, r_top, r_hi, r_md, r_dk, r_out, ridge_dx=38, ridge_y_ratio=0.42, tile_step=6, finials=True, rafters=True, seed=seed + 2)

    draw_wall_texture(im, 10, y_eave, W - 11, y_base, wall_c, wall_hi, wall_sd, seed=seed + 10, stone_courses=True)
    draw_wall_texture(im, pl, y_pav_eave, pr, y_base, wall_c, wall_hi, wall_sd, seed=seed + 11, stone_courses=True)
    draw_eave_shadow(im, 10, pl, y_eave, 6, rafters=True)
    draw_eave_shadow(im, pr, W - 11, y_eave, 6, rafters=True)
    draw_eave_shadow(im, pl, pr, y_pav_eave, 6, rafters=True)
    alpha_rect(im, pl - 3, y_eave, pl - 1, y_base, (18, 24, 38, 66))
    alpha_rect(im, pr + 1, y_eave, pr + 4, y_base, (18, 24, 38, 76))
    return y_eave, y_base, pl, pr


def make_fkip_1() -> Image.Image:
    im = Image.new("RGBA", (356, 196), T)
    y_eave, y_base, pl, pr = _draw_fkip_base(im, WHT_MD, WHT_BR, WHT_SD, (MRN_TOP, MRN_HI, MRN_MD, MRN_DK, OUT_MRN), seed=301, pav_half_w=74)
    W = im.width
    cx = W // 2

    # Wide rooftop glass ridge skylight strip
    rect(im, cx - 38, 48, cx + 38, 60, GLS_DK, outline=OUT_CHR)
    for sx in range(cx - 36, cx + 36, 9):
        rect(im, sx, 49, sx + 6, 58, GLS_MD)
        rect(im, sx + 1, 50, sx + 3, 53, GLS_HI)

    draw_pilaster(im, 10, y_eave, y_base, w=6, c_br=WHT_BR, c_hi=WHT_HI, c_md=WHT_MD, c_dk=WHT_SD, out_c=OUT_SLV)
    draw_pilaster(im, W - 16, y_eave, y_base, w=6, c_br=WHT_BR, c_hi=WHT_HI, c_md=WHT_MD, c_dk=WHT_SD, out_c=OUT_SLV)
    draw_cornice_band(im, 10, y_eave + 29, pl, WHT_BR, WHT_SD, 2)
    draw_cornice_band(im, pr, y_eave + 29, W - 11, WHT_BR, WHT_SD, 2)

    # 3 full classroom window columns per expanded side wing (18 side windows total!)
    for fi, fy in enumerate((y_eave + 9, y_eave + 34, y_eave + 59)):
        for ci, wx in enumerate((19, 47, 75)):
            draw_window(im, wx, fy, 23, 15, GRY_DK, warm_glow=((fi + ci) % 3 == 1))
        for ci, wx in enumerate((pr + 6, pr + 34, pr + 62)):
            draw_window(im, wx, fy, 23, 15, GRY_DK, warm_glow=((fi + ci) % 3 == 0))
    _draw_flower_box(im, 18, y_eave + 50, 82, seed=311)
    _draw_flower_box(im, pr + 5, y_eave + 50, 82, seed=312)

    # 4 tall windows across central pavilion
    for idx, wx in enumerate((pl + 12, pl + 44, pl + 76, pl + 108)):
        draw_window(im, wx, y_eave, 26, 28, GRY_DK, warm_glow=(idx in (1, 2)), curtains=(idx in (0, 3)))

    rect(im, pl + 10, y_eave + 36, pr - 10, y_eave + 48, CHR_MD, outline=OUT_CHR)
    rect(im, pl + 11, y_eave + 37, pr - 11, y_eave + 38, GRY_HI)
    for sx in range(pl + 16, pr - 15, 11):
        rect(im, sx, y_eave + 39, sx + 7, y_eave + 46, GLS_MD)
        px(im, sx + 1, y_eave + 40, GLS_HI)
    alpha_rect(im, pl + 12, y_eave + 49, pr - 12, y_eave + 53, EAVE_SHD)
    draw_pilaster(im, pl + 18, y_eave + 48, y_base, w=8, c_br=WHT_BR, c_hi=WHT_HI, c_md=WHT_MD, c_dk=WHT_SD, out_c=OUT_SLV)
    draw_pilaster(im, pr - 26, y_eave + 48, y_base, w=8, c_br=WHT_BR, c_hi=WHT_HI, c_md=WHT_MD, c_dk=WHT_SD, out_c=OUT_SLV)
    draw_grand_lobby(im, cx, y_eave + 50, y_base, half_w=27, transom=True)
    draw_wall_lantern(im, pl + 32, y_eave + 62, warm_halo=True)
    draw_wall_lantern(im, pr - 32, y_eave + 62, warm_halo=True)
    draw_potted_shrub(im, pl + 8, y_base + 2, style="ficus")
    draw_potted_shrub(im, pr - 8, y_base + 2, style="ficus")

    im.save(os.path.join(BLDG_DIR, "bldg_fkip_1.png"))
    im.save(os.path.join(BLDG_DIR, "bldg_fkip.png"))
    return im


def make_fkip_2() -> Image.Image:
    im = Image.new("RGBA", (364, 200), T)
    y_eave, y_base, pl, pr = _draw_fkip_base(im, CRM_MD, CRM_BR, CRM_SD, (TER_TOP, TER_HI, TER_MD, TER_DK, OUT_TER), seed=321, pav_half_w=74)
    W = im.width
    cx = W // 2

    draw_candi_plinth(im, 10, y_base - 16, pl, y_base)
    draw_candi_plinth(im, pr, y_base - 16, W - 11, y_base)

    # 3 warm terracotta classroom columns per expanded wing!
    for fi, fy in enumerate((y_eave + 9, y_eave + 34)):
        for ci, wx in enumerate((20, 49, 78)):
            draw_window(im, wx, fy, 24, 15, WOD_DK, warm_glow=((fi + ci) % 2 == 0), curtains=True)
        for ci, wx in enumerate((pr + 6, pr + 35, pr + 64)):
            draw_window(im, wx, fy, 24, 15, WOD_DK, warm_glow=((fi + ci) % 2 == 1), curtains=True)
    for idx, wx in enumerate((pl + 12, pl + 44, pl + 76, pl + 108)):
        draw_window(im, wx, y_eave, 26, 28, WOD_DK, warm_glow=(idx in (0, 3)))

    # Extended striped maroon-and-cream fabric window awnings over wider lower bays!
    for ax0 in (18, pr + 5):
        alpha_rect(im, ax0 + 1, y_eave + 62, ax0 + 84, y_eave + 65, EAVE_SHD)
        for i in range(12):
            sx = ax0 + i * 7
            col = MRN_HI if i % 2 == 0 else CRM_BR
            rect(im, sx, y_eave + 54, sx + 6, y_eave + 61, col, outline=OUT_MRN)
            rect(im, sx + 1, y_eave + 60, sx + 5, y_eave + 60, MRN_DK if i % 2 == 0 else CRM_SD)

    draw_window(im, 20, y_eave + 63, 80, 15, WOD_DK, warm_glow=True)
    # Extended campus poster & art exhibition showcase on right wing
    rect(im, pr + 8, y_eave + 63, pr + 86, y_eave + 79, WOD_MD, outline=OUT_WOD)
    rect(im, pr + 10, y_eave + 65, pr + 84, y_eave + 77, CRM_HI)
    for pi, pcol in enumerate((RED_BATIK, GLS_MD, GLD_MD, EMR_MD, ORG_MD)):
        px0 = pr + 13 + pi * 14
        rect(im, px0, y_eave + 67, px0 + 11, y_eave + 75, pcol)

    draw_climbing_ivy(im, 11, y_eave + 18, 13, 66, seed=325, flowers=True)
    draw_climbing_ivy(im, W - 24, y_eave + 24, 12, 54, seed=326, flowers=True)

    rect(im, pl + 10, y_eave + 36, pr - 10, y_eave + 48, MRN_MD, outline=OUT_MRN)
    rect(im, pl + 11, y_eave + 37, pr - 11, y_eave + 39, MRN_HI)
    rect(im, pl + 18, y_eave + 41, pr - 18, y_eave + 45, GLD_MD, outline=GLD_DK)
    alpha_rect(im, pl + 12, y_eave + 49, pr - 12, y_eave + 53, EAVE_SHD)
    draw_pilaster(im, pl + 18, y_eave + 48, y_base, w=8, c_br=CRM_BR, c_hi=CRM_HI, c_md=CRM_MD, c_dk=CRM_SD, out_c=OUT_WOD)
    draw_pilaster(im, pr - 26, y_eave + 48, y_base, w=8, c_br=CRM_BR, c_hi=CRM_HI, c_md=CRM_MD, c_dk=CRM_SD, out_c=OUT_WOD)
    draw_grand_lobby(im, cx, y_eave + 50, y_base, half_w=27, wood_doors=True, transom=True)
    draw_wall_lantern(im, pl + 32, y_eave + 62, warm_halo=True)
    draw_wall_lantern(im, pr - 32, y_eave + 62, warm_halo=True)
    draw_potted_shrub(im, pl + 8, y_base + 2, style="flower")
    draw_potted_shrub(im, pr - 8, y_base + 2, style="flower")

    im.save(os.path.join(BLDG_DIR, "bldg_fkip_2.png"))
    return im


def make_fkip_3() -> Image.Image:
    im = Image.new("RGBA", (304, 192), T)
    y_eave, y_base, pl, pr = _draw_fkip_base(im, WHT_HI, WHT_BR, WHT_SD, (MRN_TOP, MRN_HI, MRN_MD, MRN_DK, OUT_MRN), seed=331, pav_half_w=72)
    cx = 152

    draw_rooftop_turbine(im, 52, 54)
    draw_rooftop_turbine(im, 252, 54)

    rect(im, 80, 86, 223, 92, GLD_MD, outline=GLD_DK)
    rect(im, 81, 87, 222, 88, GLD_BR)

    # Left lab wing: twin classroom columns + AC units
    for fi, fy in enumerate((105, 130, 155)):
        draw_window(im, 18, fy, 26, 15, GRY_DK, warm_glow=(fi == 2))
        draw_window(im, 48, fy, 26, 15, GRY_DK, warm_glow=(fi == 1))
    draw_ac_unit(im, 21, 121); draw_ac_unit(im, 54, 146)

    # Right wing DISTINCTIVE tall 3-story vertical glass stairwell tower!
    rect(im, 232, 100, 286, y_base - 4, GLS_IN, outline=OUT_CHR)
    rect(im, 234, 102, 284, y_base - 6, GLS_DK)
    rect(im, 235, 103, 283, 138, GLS_MD)
    alpha_rect(im, 236, 132, 282, y_base - 8, (255, 220, 128, 56))
    d = ImageDraw.Draw(im)
    d.line([(236, 118), (280, 128)], fill=WHT_HI, width=2)
    d.line([(280, 138), (236, 148)], fill=WHT_HI, width=2)
    d.line([(236, 158), (280, 168)], fill=WHT_HI, width=2)
    for sy in (124, 150):
        rect(im, 233, sy, 285, sy + 1, CHR_MD)
    rect(im, 258, 101, 260, y_base - 5, CHR_MD)

    for idx, wx in enumerate((90, 122, 154, 186)):
        draw_window(im, wx, 97, 26, 27, GRY_DK, warm_glow=(idx in (0, 2)))

    rect(im, 90, 131, 213, 144, (30, 48, 86, 255), outline=OUT_CHR)
    rect(im, 91, 132, 212, 133, GLD_HI)
    rect(im, 114, 136, 190, 141, GLD_MD, outline=GLD_DK)
    draw_untidar_crest(im, cx, 138, r=4)
    alpha_rect(im, 92, 145, 211, 149, EAVE_SHD)

    draw_pilaster(im, 98, 144, y_base, w=8, c_br=GLD_BR, c_hi=GLD_HI, c_md=GLD_MD, c_dk=GLD_DK, out_c=GLD_DK)
    draw_pilaster(im, 197, 144, y_base, w=8, c_br=GLD_BR, c_hi=GLD_HI, c_md=GLD_MD, c_dk=GLD_DK, out_c=GLD_DK)
    draw_grand_lobby(im, cx, 146, y_base, half_w=27, transom=True)
    draw_wall_lantern(im, 112, 158, warm_halo=True)
    draw_wall_lantern(im, 191, 158, warm_halo=True)
    draw_potted_shrub(im, 88, y_base + 2, style="palm")
    draw_potted_shrub(im, 215, y_base + 2, style="palm")

    im.save(os.path.join(BLDG_DIR, "bldg_fkip_3.png"))
    return im


# =====================================================================
# 6. PERPUSTAKAAN UNTIDAR (276x192 — Expanded from 224x168!)
#    Twin tall bookshelf reading bays per wing + grander amber stained-glass arch!
# =====================================================================
def make_perpus() -> Image.Image:
    im = Image.new("RGBA", (276, 192), T)
    d = ImageDraw.Draw(im)
    y_eave, y_base = 92, 182
    cx = 138
    draw_ground_shadow(im, 8, 267, y_base, y_eave)

    draw_34_hip_roof(im, 6, 6, 269, y_eave, CHR_TOP, CHR_HI, CHR_MD, CHR_DK, OUT_CHR, ridge_dx=46, ridge_y_ratio=0.40, tile_step=6, finials=True, rafters=True, seed=341)
    # Wider central reading-hall skylight
    rect(im, 98, 52, 178, 70, GLS_DK, outline=OUT_CHR)
    for sx in range(100, 176, 10):
        rect(im, sx, 54, sx + 7, 68, GLS_MD)
        alpha_rect(im, sx + 1, 58, sx + 6, 67, (255, 214, 118, 66))
        px(im, sx + 1, 55, GLS_HI)

    draw_wall_texture(im, 10, y_eave, 265, y_base, CRM_HI, CRM_BR, CRM_SD, seed=112, stone_courses=True)
    draw_eave_shadow(im, 10, 265, y_eave, 7, rafters=True)

    # Twin tall reading-hall bookshelf windows on BOTH left & right wings!
    draw_window(im, 18, 104, 28, 66, WOD_DK, warm_glow=True, bookshelves=True)
    draw_window(im, 50, 104, 28, 66, WOD_DK, warm_glow=True, bookshelves=True)
    draw_window(im, 198, 104, 28, 66, WOD_DK, warm_glow=True, bookshelves=True)
    draw_window(im, 230, 104, 28, 66, WOD_DK, warm_glow=True, bookshelves=True)

    # Ivy-draped batu candi piers flanking grand reading pavilion
    draw_candi_plinth(im, 82, 96, 98, y_base)
    draw_candi_plinth(im, 178, 96, 194, y_base)
    draw_climbing_ivy(im, 82, 106, 12, 72, seed=344, flowers=False)
    draw_climbing_ivy(im, 182, 110, 12, 68, seed=345, flowers=False)

    # Central sandstone pavilion
    draw_wall_texture(im, 98, 86, 178, y_base, CRM_MD, CRM_HI, CRM_SD, seed=113, stone_courses=True)
    draw_eave_shadow(im, 98, 178, 86, 5, rafters=True)

    # Grand arched amber stained-glass lunette
    d.pieslice([106, 94, 170, 136], 180, 360, fill=WARM_MD, outline=OUT_WOD)
    d.pieslice([109, 97, 167, 134], 180, 360, fill=WARM_HI)
    d.pieslice([118, 104, 158, 132], 180, 360, fill=WARM_BR)
    rect(im, 106, 115, 170, 133, WARM_MD, outline=OUT_WOD)
    rect(im, 108, 116, 168, 131, WARM_HI)
    d.line([(cx, 95), (cx, 133)], fill=WOD_DK)
    d.line([(cx, 115), (118, 100)], fill=WOD_DK)
    d.line([(cx, 115), (158, 100)], fill=WOD_DK)
    rect(im, 107, 115, 169, 116, WOD_DK)

    # Portico frieze with golden Open-Book crest emblem
    rect(im, 90, 135, 186, 146, CRM_HI, outline=OUT_WOD)
    rect(im, 91, 136, 185, 137, CRM_BR)
    rect(im, cx - 8, 137, cx - 1, 144, GLD_HI, outline=WOD_DK)
    rect(im, cx + 1, 137, cx + 8, 144, GLD_HI, outline=WOD_DK)
    rect(im, cx, 138, cx, 144, GLD_DK)
    px(im, cx - 6, 139, WHT_BR); px(im, cx + 4, 139, WHT_BR)
    alpha_rect(im, 92, 147, 184, 150, EAVE_SHD)

    draw_grand_lobby(im, cx, 147, y_base, half_w=24, transom=True)
    draw_wall_lantern(im, 106, 160, warm_halo=True)
    draw_wall_lantern(im, 170, 160, warm_halo=True)
    draw_potted_shrub(im, 90, y_base + 2, style="flower")
    # Cute wooden Book-Return Drop Box beside right entrance pier
    alpha_rect(im, 179, y_base - 1, 193, y_base + 2, SHD_MID)
    rect(im, 180, y_base - 15, 192, y_base, WOD_MD, outline=OUT_WOD)
    rect(im, 179, y_base - 17, 193, y_base - 14, MRN_HI, outline=OUT_MRN)
    rect(im, 182, y_base - 12, 190, y_base - 10, CHR_DK)
    rect(im, 183, y_base - 8, 189, y_base - 5, GLD_HI)

    im.save(os.path.join(BLDG_DIR, "bldg_perpus.png"))
    return im


# =====================================================================
# 7. GEDUNG TEKNIK 1 (256x342 — Deep Back-Extending Engineering Workshop Hall!)
# =====================================================================
def make_teknik_1() -> Image.Image:
    im = Image.new("RGBA", (256, 342), T)
    y_eave, y_base = 228, 332
    cx = 128
    draw_ground_shadow(im, 8, 247, y_base, y_eave)

    draw_deep_vertical_hip_roof(im, 6, 6, 249, y_eave, MRN_TOP, MRN_HI, MRN_MD, MRN_DK, OUT_MRN, tile_step=7)
    # Elevated rooftop stainless cylindrical water tank + 4 turbines + long skylight strip!
    alpha_rect(im, 180, 66, 206, 76, SHD_MID)
    rect(im, 182, 60, 184, 70, CHR_DK); rect(im, 200, 60, 202, 70, CHR_DK)
    rect(im, 180, 42, 204, 62, SLV_MD, outline=OUT_SLV)
    rect(im, 182, 44, 190, 60, SLV_HI); rect(im, 184, 44, 186, 60, SLV_BR)
    ImageDraw.Draw(im).ellipse([180, 39, 204, 47], fill=SLV_HI, outline=OUT_SLV)
    # Rooftop ventilation skylight along deep eastern slope
    rect(im, 178, 108, 202, 178, GLS_DK, outline=OUT_CHR)
    for sy in range(111, 174, 13):
        rect(im, 180, sy, 200, sy + 9, GLS_MD)
        rect(im, 181, sy + 1, 188, sy + 4, GLS_HI)
    for ty in (48, 92, 136, 180):
        draw_rooftop_turbine(im, 66, ty)

    draw_wall_texture(im, 10, y_eave, 245, y_base, GLD_HI, GLD_BR, GLD_MD, seed=108, stone_courses=True)
    rect(im, 10, y_eave, 245, y_eave + 10, WHT_HI, outline=OUT_SLV)
    rect(im, 11, y_eave + 1, 244, y_eave + 2, WHT_BR)
    draw_eave_shadow(im, 10, 245, y_eave + 10, 6, rafters=False)

    # Wider recessed aluminum louver banks on left & right wings
    for lx in (18, 188):
        rect(im, lx, y_eave + 16, lx + 49, y_eave + 84, GRY_DK, outline=OUT_SLV)
        rect(im, lx + 1, y_eave + 17, lx + 48, y_eave + 83, WHT_MD)
        for ly in range(y_eave + 20, y_eave + 82, 5):
            rect(im, lx + 2, ly, lx + 47, ly + 1, WHT_BR)
            rect(im, lx + 2, ly + 2, lx + 47, ly + 2, GRY_MD)
        alpha_rect(im, lx + 1, y_eave + 17, lx + 48, y_eave + 20, (18, 24, 38, 72))
        draw_ac_unit(im, lx + 18, y_eave + 86)

    # Grand central Kawung orange-red lattice screen
    rect(im, 73, y_eave + 14, 182, y_eave + 68, ORG_DK, outline=OUT_TER)
    draw_batik_panel(im, 76, y_eave + 17, 179, y_eave + 65, GLD_HI, ORG_MD, RED_BATIK, uplight=True)

    # Steel entrance canopy + brass sconces + character-proportional workshop lobby + safety bollards
    rect(im, 84, y_eave + 67, 172, y_eave + 76, CHR_MD, outline=OUT_CHR)
    rect(im, 85, y_eave + 68, 171, y_eave + 70, SLV_HI)
    alpha_rect(im, 86, y_eave + 77, 170, y_eave + 80, EAVE_SHD)
    draw_grand_lobby(im, cx, y_eave + 76, y_base, half_w=27, transom=True)
    draw_wall_lantern(im, 90, y_eave + 86, warm_halo=True)
    draw_wall_lantern(im, 166, y_eave + 86, warm_halo=True)
    for bx in (74, 178):
        rect(im, bx, y_base - 8, bx + 3, y_base, GLD_HI, outline=OUT_CHR)
        rect(im, bx + 1, y_base - 6, bx + 2, y_base - 5, CHR_DK)
        rect(im, bx + 1, y_base - 3, bx + 2, y_base - 2, CHR_DK)
    draw_potted_shrub(im, 20, y_base + 1, style="ficus")
    draw_potted_shrub(im, 236, y_base + 1, style="ficus")

    im.save(os.path.join(BLDG_DIR, "bldg_teknik_1.png"))
    return im


# =====================================================================
# 8. GEDUNG TEKNIK 2 (528x216 — Monumental Full-Block Engineering Complex!)
#    8 fluted gold pilasters, 12 glowing laboratory bays, twin skylights & 4 turbines!
# =====================================================================
def make_teknik_2() -> Image.Image:
    im = Image.new("RGBA", (528, 216), T)
    y_eave, y_base = 104, 206
    cx = 264
    draw_ground_shadow(im, 8, 519, y_base, y_eave)

    draw_34_hip_roof(
        im, 6, 6, 521, y_eave,
        SLV_TOP, SLV_HI, SLV_MD, SLV_DK, OUT_SLV,
        ridge_dx=64, ridge_y_ratio=0.40, tile_step=6, standing_seam=True, finials=True, seed=351
    )
    for tx in (72, 152, 376, 456):
        draw_rooftop_turbine(im, tx, 32)
    # Twin long rooftop glass skylights flanking center
    for sx0, sx1 in ((184, 254), (274, 344)):
        rect(im, sx0, 30, sx1, 39, GLS_DK, outline=OUT_SLV)
        for sx in range(sx0 + 2, sx1 - 2, 11):
            rect(im, sx, 31, min(sx1 - 2, sx + 8), 37, GLS_MD)
            px(im, sx + 1, 32, GLS_HI)

    draw_wall_texture(im, 10, y_eave, 517, y_base, WHT_MD, WHT_HI, WHT_SD, seed=109, stone_courses=True)
    rect(im, 10, y_eave, 517, y_eave + 11, MRN_MD, outline=OUT_MRN)
    rect(im, 11, y_eave + 1, 516, y_eave + 3, MRN_HI)
    draw_eave_shadow(im, 10, 517, y_eave + 11, 5, rafters=False)
    draw_candi_plinth(im, 10, 176, 517, y_base)

    # 8 Towering Fluted 3D Golden Pilasters (4 on each wing!)
    for px0 in (16, 76, 136, 196, 323, 383, 443, 503):
        draw_pilaster(im, px0, y_eave + 11, 176, w=9)

    # 6 multi-bay laboratory window columns (3 left + 3 right x 2 stories = 12 lab bays!)
    for fi, fy in enumerate((122, 148)):
        for ci, wx in enumerate((30, 90, 150)):
            draw_window(im, wx, fy, 40, 18, GRY_DK, warm_glow=((fi + ci) % 2 == 0))
        for ci, wx in enumerate((337, 397, 457)):
            draw_window(im, wx, fy, 40, 18, GRY_DK, warm_glow=((fi + ci) % 2 == 1))
    draw_ac_unit(im, 36, 168); draw_ac_unit(im, 156, 168)
    draw_ac_unit(im, 344, 168); draw_ac_unit(im, 464, 168)

    # Grand central double-height lab glass atrium + wide steel spotlight canopy
    draw_window(im, 212, 121, 104, 40, GRY_DK, warm_glow=True)
    rect(im, 206, 165, 322, 175, CHR_MD, outline=OUT_CHR)
    rect(im, 207, 166, 321, 167, SLV_HI)
    for lx in range(216, 314, 18):
        rect(im, lx, 173, lx + 4, 174, WARM_BR)
    alpha_rect(im, 208, 176, 320, 179, EAVE_SHD)
    draw_grand_lobby(im, cx, 175, y_base, half_w=30, transom=True)
    draw_wall_lantern(im, 216, 186, warm_halo=True)
    draw_wall_lantern(im, 312, 186, warm_halo=True)

    # Safety & lab directory boards + electrical control cabinets on plinth
    rect(im, 44, 182, 82, 196, WHT_HI, outline=OUT_SLV)
    rect(im, 46, 184, 80, 194, (34, 62, 110, 255))
    rect(im, 48, 186, 64, 188, GLD_HI); rect(im, 48, 191, 74, 191, WHT_BR)
    rect(im, 446, 182, 482, 196, SLV_MD, outline=OUT_SLV)
    rect(im, 448, 184, 480, 194, CHR_MD)
    rect(im, 452, 187, 462, 191, GLD_MD); rect(im, 466, 187, 476, 191, RED_BATIK)

    draw_climbing_ivy(im, 12, 176, 12, 26, seed=355, flowers=False)
    draw_climbing_ivy(im, 504, 176, 12, 26, seed=356, flowers=False)
    draw_potted_shrub(im, 198, y_base + 2, style="palm")
    draw_potted_shrub(im, 330, y_base + 2, style="palm")

    im.save(os.path.join(BLDG_DIR, "bldg_teknik_2.png"))
    return im


# =====================================================================
# 9. GEDUNG TEKNIK 3 (444x228 — Wide 3-Zone Modern Engineering Complex!)
#    5-column sandstone wing + wide glass atrium + massive Kawung workshop wing!
# =====================================================================
def make_teknik_3() -> Image.Image:
    im = Image.new("RGBA", (444, 228), T)
    y_eave, y_base = 110, 218
    draw_ground_shadow(im, 8, 435, y_base, y_eave)

    draw_34_hip_roof(
        im, 6, 6, 437, y_eave,
        SLV_TOP, SLV_HI, SLV_MD, SLV_DK, OUT_SLV,
        ridge_dx=64, ridge_y_ratio=0.40, tile_step=6, standing_seam=True, finials=True, seed=361
    )
    draw_rooftop_turbine(im, 96, 36)
    draw_rooftop_turbine(im, 184, 36)
    draw_rooftop_turbine(im, 272, 36)
    alpha_rect(im, 334, 38, 364, 46, SHD_MID)
    rect(im, 332, 22, 360, 41, SLV_MD, outline=OUT_SLV)
    rect(im, 333, 23, 359, 25, SLV_BR)
    for ly in (28, 32, 36):
        rect(im, 336, ly, 356, ly, CHR_DK)
    rect(im, 222, 1, 222, 20, SLV_HI); px(im, 222, 0, GLD_BR)

    # Zone A (Left, x=10..186): Expanded 5-column sandstone classroom wing (15 windows!)
    draw_wall_texture(im, 10, y_eave, 186, y_base, (192, 182, 142, 255), (218, 208, 168, 255), (154, 144, 108, 255), seed=105, stone_courses=True)
    for fi, fy in enumerate((120, 148, 176)):
        draw_cornice_band(im, 10, fy - 4, 186, CRM_BR, (150, 140, 104, 255), 2)
        for ci, wx in enumerate((18, 51, 84, 117, 150)):
            draw_window(im, wx, fy, 27, 18, WHT_HI, warm_glow=((fi + ci) % 3 == 1))
    for ax in (24, 90, 123, 156):
        draw_ac_unit(im, ax, 202)

    # Zone B (Center, x=186..296): Gleaming white concrete & wide 2-story glass atrium
    draw_wall_texture(im, 186, y_eave, 296, y_base, WHT_MD, WHT_BR, WHT_SD, seed=106, stone_courses=True)
    draw_window(im, 198, 120, 86, 48, WHT_HI, warm_glow=True)
    rect(im, 190, 172, 292, 182, CHR_MD, outline=OUT_CHR)
    rect(im, 191, 173, 291, 174, SLV_HI)
    for lx in (200, 220, 240, 260, 280):
        rect(im, lx, 180, lx + 4, 181, WARM_BR)
    alpha_rect(im, 192, 183, 290, 186, EAVE_SHD)
    draw_grand_lobby(im, 241, 182, y_base, half_w=29, transom=True)
    draw_wall_lantern(im, 198, 194, warm_halo=True)
    draw_wall_lantern(im, 284, 194, warm_halo=True)

    # Zone C (Right, x=296..433): Expanded dark-charcoal engineering workshop wing + giant Kawung screen + 4 plinth vents
    draw_wall_texture(im, 296, y_eave, 433, y_base, CHR_MD, GRY_DK, CHR_DK, seed=107, stone_courses=True)
    rect(im, 305, 120, 424, 190, ORG_MD, outline=OUT_TER)
    rect(im, 306, 121, 423, 122, ORG_HI)
    draw_batik_panel(im, 312, 126, 417, 184, GLD_MD, ORG_MD, (112, 54, 16, 255), uplight=True)
    draw_candi_plinth(im, 296, 194, 433, y_base)
    for gx in (308, 340, 372, 404):
        rect(im, gx, 201, gx + 18, 211, CHR_DK, outline=CANDI_HI)
        for gy in (203, 205, 207):
            rect(im, gx + 2, gy, gx + 16, gy, GRY_MD)

    draw_eave_shadow(im, 10, 433, y_eave, 7, rafters=True)
    draw_potted_shrub(im, 186, y_base + 2, style="ficus")
    draw_potted_shrub(im, 296, y_base + 2, style="ficus")

    im.save(os.path.join(BLDG_DIR, "bldg_teknik_3.png"))
    return im


# =====================================================================
# 10. KANTIN KAMPUS — SHOP (244x158 — Expanded from 204x140!)
#     Broader scalloped awning, wider glowing serving counters, extra kitchen stall!
# =====================================================================
def make_kantin() -> Image.Image:
    im = Image.new("RGBA", (244, 158), T)
    y_eave, y_base = 82, 148
    cx = 122
    draw_ground_shadow(im, 8, 235, y_base, y_eave)

    draw_34_hip_roof(im, 6, 6, 237, y_eave, TER_TOP, TER_HI, TER_MD, TER_DK, OUT_TER, ridge_dx=40, ridge_y_ratio=0.40, tile_step=6, finials=True, rafters=True, seed=371)
    # Stainless steel kitchen exhaust chimney + cozy steam wisp
    alpha_rect(im, 48, 28, 66, 36, SHD_MID)
    rect(im, 46, 14, 62, 32, SLV_MD, outline=OUT_SLV)
    rect(im, 47, 15, 52, 31, SLV_HI)
    rect(im, 44, 11, 64, 15, SLV_HI, outline=OUT_SLV)
    alpha_ellipse(im, 50, 3, 59, 9, (255, 255, 255, 76))
    alpha_ellipse(im, 56, 0, 64, 6, (255, 255, 255, 48))

    draw_wall_texture(im, 10, y_eave, 233, y_base, CRM_HI, CRM_BR, CRM_SD, seed=114)
    draw_eave_shadow(im, 10, 233, y_eave, 5, rafters=True)

    # Full-width scalloped orange-and-cream fabric awning
    alpha_rect(im, 12, y_eave + 15, 231, y_eave + 20, EAVE_SHD)
    for i, ax in enumerate(range(12, 232, 10)):
        is_org = (i % 2 == 0)
        col = ORG_MD if is_org else CRM_BR
        rect(im, ax, y_eave + 3, min(231, ax + 9), y_eave + 14, col, outline=OUT_TER)
        rect(im, ax + 1, y_eave + 4, min(230, ax + 8), y_eave + 5, ORG_HI if is_org else WHT_BR)
        rect(im, ax + 1, y_eave + 14, min(230, ax + 8), y_eave + 16, ORG_DK if is_org else CRM_SD)
        px(im, min(230, ax + 4), y_eave + 16, OUT_TER)

    # Wider glowing serving stalls with hanging menu boards & lively outdoor ledges!
    for wx0 in (18, 160):
        draw_window(im, wx0, 106, 66, 25, WOD_DK, warm_glow=True)
        # Twin hanging dark-green menu chalkboards inside wider stall!
        rect(im, wx0 + 8, 109, wx0 + 26, 118, (26, 62, 46, 255), outline=WOD_HI)
        rect(im, wx0 + 10, 111, wx0 + 24, 111, WHT_BR); rect(im, wx0 + 10, 114, wx0 + 21, 114, GLD_HI)
        rect(im, wx0 + 38, 109, wx0 + 56, 118, (26, 62, 46, 255), outline=WOD_HI)
        rect(im, wx0 + 40, 111, wx0 + 54, 111, GLD_HI); rect(im, wx0 + 40, 114, wx0 + 52, 114, WHT_BR)
        # Wooden counter ledge + colorful bottles, plates & jars
        rect(im, wx0 - 1, 131, wx0 + 66, 137, WOD_MD, outline=OUT_WOD)
        rect(im, wx0, 132, wx0 + 65, 133, WOD_HI)
        alpha_rect(im, wx0, 138, wx0 + 65, 140, (20, 26, 42, 68))
        rect(im, wx0 + 7, 127, wx0 + 9, 130, RED_HI, outline=OUT_MRN)
        rect(im, wx0 + 13, 128, wx0 + 17, 130, WHT_BR, outline=OUT_SLV)
        rect(im, wx0 + 29, 127, wx0 + 32, 130, ORG_HI, outline=OUT_TER)
        rect(im, wx0 + 48, 127, wx0 + 50, 130, EMR_HI, outline=OUT_EMR)
        rect(im, wx0 + 54, 128, wx0 + 58, 130, GLD_HI, outline=GLD_DK)

    # Character-proportional kantin entrance + warm lanterns + A-frame chalkboard stand!
    draw_grand_lobby(im, cx, 108, y_base, half_w=22, transom=True)
    draw_wall_lantern(im, 93, 113, warm_halo=True)
    draw_wall_lantern(im, 151, 113, warm_halo=True)

    alpha_rect(im, 87, y_base - 1, 99, y_base + 2, SHD_MID)
    rect(im, 88, y_base - 14, 98, y_base, WOD_MD, outline=OUT_WOD)
    rect(im, 89, y_base - 12, 97, y_base - 3, (28, 48, 42, 255))
    rect(im, 90, y_base - 10, 96, y_base - 10, GLD_HI)
    rect(im, 90, y_base - 8, 95, y_base - 8, WHT_BR)
    rect(im, 90, y_base - 6, 94, y_base - 6, ORG_HI)

    draw_potted_shrub(im, 16, y_base + 1, style="flower")
    draw_potted_shrub(im, 228, y_base + 1, style="flower")

    im.save(os.path.join(BLDG_DIR, "bldg_kantin.png"))
    return im


# =====================================================================
# 11. BANK KAMPUS (172x152 — Expanded from 144x136!)
#     Wider corporate branch with larger teller bays, ATM panel & CCTV dome
# =====================================================================
def make_bank() -> Image.Image:
    im = Image.new("RGBA", (172, 152), T)
    y_eave, y_base = 74, 142
    cx = 86
    draw_ground_shadow(im, 8, 163, y_base, y_eave)

    draw_34_hip_roof(im, 6, 6, 165, y_eave, CHR_TOP, CHR_HI, CHR_MD, CHR_DK, OUT_CHR, ridge_dx=28, ridge_y_ratio=0.42, tile_step=5, finials=True, rafters=True, seed=381)
    rect(im, 150, y_eave - 2, 156, y_eave + 3, WHT_HI, outline=OUT_CHR)
    rect(im, 152, y_eave + 1, 154, y_eave + 3, CHR_DK)
    px(im, 153, y_eave + 2, RED_HI)

    draw_wall_texture(im, 10, y_eave, 161, y_base, WHT_MD, WHT_BR, WHT_SD, seed=115, stone_courses=True)
    rect(im, 10, y_eave, 161, y_eave + 18, (24, 44, 84, 255), outline=OUT_CHR)
    rect(im, 11, y_eave + 1, 160, y_eave + 2, (48, 76, 128, 255))
    draw_untidar_crest(im, 30, y_eave + 9, r=5)
    rect(im, 42, y_eave + 5, 144, y_eave + 10, GLD_HI, outline=GLD_DK)
    rect(im, 43, y_eave + 6, 143, y_eave + 6, GLD_BR)
    rect(im, 42, y_eave + 13, 108, y_eave + 14, WHT_HI)
    alpha_rect(im, 11, y_eave + 19, 160, y_eave + 22, EAVE_SHD)
    draw_candi_plinth(im, 10, 123, 161, y_base)

    for wx0 in (18, 114):
        draw_window(im, wx0, 99, 40, 21, GRY_DK, warm_glow=True)
        alpha_rect(im, wx0 + 1, 108, wx0 + 38, 112, (226, 238, 252, 165))
        rect(im, wx0 + 2, 110, wx0 + 37, 110, WHT_BR)

    # Embedded glowing blue ATM panel in left stone plinth
    rect(im, 24, 126, 40, 139, SLV_MD, outline=OUT_CHR)
    rect(im, 26, 128, 38, 134, (64, 186, 255, 255))
    px(im, 28, 129, WHT_BR)
    rect(im, 27, 136, 37, 137, CHR_DK)

    rect(im, cx - 22, 98, cx + 22, 102, SLV_HI, outline=OUT_SLV)
    rect(im, cx - 20, 99, cx + 20, 100, GLS_HI)
    alpha_rect(im, cx - 20, 103, cx + 20, 105, EAVE_SHD)
    draw_grand_lobby(im, cx, 102, y_base, half_w=17, transom=True)
    draw_wall_lantern(im, cx - 22, 111, warm_halo=True)
    draw_wall_lantern(im, cx + 22, 111, warm_halo=True)
    draw_potted_shrub(im, 148, y_base + 1, style="ficus")

    im.save(os.path.join(BLDG_DIR, "bldg_bank.png"))
    return im


# =====================================================================
# 12. MASJID KAMPUS / TEMPAT DOA (256x192 — Expanded from 212x172!)
#     Majestic wider emerald dome, twin pointed arch windows per side, serene terrace!
# =====================================================================
def make_masjid() -> Image.Image:
    im = Image.new("RGBA", (256, 192), T)
    d = ImageDraw.Draw(im)
    y_eave, y_base = 104, 182
    cx = 128
    draw_ground_shadow(im, 10, 245, y_base, y_eave)

    draw_34_hip_roof(im, 10, 32, 245, y_eave, EMR_TOP, EMR_HI, EMR_MD, EMR_DK, OUT_EMR, ridge_dx=46, ridge_y_ratio=0.40, tile_step=6, finials=False, rafters=True, seed=391)

    # Twin ribbed emerald mini-domes
    for mx in (36, 220):
        alpha_ellipse(im, mx - 15, 38, mx + 17, 50, SHD_MID)
        d.ellipse([mx - 15, 22, mx + 15, 47], fill=EMR_MD, outline=OUT_EMR)
        d.ellipse([mx - 12, 24, mx + 7, 37], fill=EMR_HI)
        d.ellipse([mx - 9, 26, mx - 1, 32], fill=EMR_BR)
        d.arc([mx - 9, 22, mx + 9, 47], 220, 320, fill=EMR_DK)
        rect(im, mx - 13, 41, mx + 13, 43, GLD_MD, outline=GLD_DK)
        rect(im, mx - 1, 12, mx + 1, 22, GLD_HI, outline=GLD_DK)
        px(im, mx, 11, GLD_BR)

    # Monumental ribbed emerald central dome + golden drum band + crescent moon!
    alpha_ellipse(im, 76, 70, 182, 98, SHD_DEEP)
    d.ellipse([74, 18, 182, 94], fill=EMR_MD, outline=OUT_EMR)
    d.ellipse([81, 22, 155, 74], fill=EMR_HI)
    d.ellipse([90, 28, 124, 50], fill=EMR_BR)
    for rx_off in (-30, -15, 0, 15, 30):
        d.arc([cx + rx_off - 16, 20, cx + rx_off + 16, 88], 260, 100, fill=EMR_DK)
    d.arc([74, 54, 182, 94], 12, 168, fill=GLD_MD, width=5)
    d.arc([76, 55, 180, 93], 14, 166, fill=GLD_HI, width=2)
    for gx in range(88, 170, 9):
        px(im, gx, 77, OUT_EMR)
    rect(im, cx - 1, 6, cx + 1, 19, GLD_MD, outline=GLD_DK)
    rect(im, cx, 7, cx, 18, GLD_BR)
    d.arc([cx - 6, 1, cx + 6, 10], 20, 160, fill=GLD_BR, width=2)
    px(im, cx - 5, 4, GLD_HI); px(im, cx + 5, 4, GLD_HI)

    # Crisp white walls + carved gold Islamic frieze cornice
    draw_wall_texture(im, 14, y_eave, 241, y_base, WHT_HI, WHT_BR, WHT_SD, seed=116, stone_courses=True)
    rect(im, 14, y_eave, 241, y_eave + 7, GLD_MD, outline=GLD_DK)
    rect(im, 15, y_eave + 1, 240, y_eave + 2, GLD_BR)
    for gx in range(20, 236, 8):
        rect(im, gx, y_eave + 3, gx + 3, y_eave + 5, EMR_DK)
    draw_eave_shadow(im, 14, 241, y_eave + 7, 5, rafters=False)

    # Twin pointed Islamic arch windows per side (4 warm glowing arabesque sanctuary windows!)
    for ax in (24, 56, 174, 206):
        d.pieslice([ax - 2, 120, ax + 26, 144], 180, 360, fill=EMR_DK, outline=GLD_DK)
        rect(im, ax - 2, 132, ax + 26, 166, EMR_DK, outline=GLD_DK)
        d.pieslice([ax + 1, 123, ax + 23, 143], 180, 360, fill=WARM_HI)
        rect(im, ax + 1, 132, ax + 23, 164, WARM_MD)
        rect(im, ax + 3, 134, ax + 21, 160, WARM_HI)
        for ly in range(134, 164, 6):
            rect(im, ax + 1, ly, ax + 23, ly, EMR_DK)
        for lx in (ax + 8, ax + 16):
            rect(im, lx, 125, lx, 164, EMR_DK)
        rect(im, ax - 3, 166, ax + 27, 168, WHT_BR, outline=OUT_SLV)

    # Grand calligraphic arch tympanum above carved teakwood double doors
    d.pieslice([94, 114, 162, 164], 180, 360, fill=EMR_DK, outline=GLD_HI)
    d.pieslice([100, 120, 156, 160], 180, 360, fill=EMR_MD, outline=GLD_MD)
    rect(im, 114, 129, 142, 131, GLD_BR)
    rect(im, 118, 126, 138, 127, GLD_HI)
    px(im, cx, 123, GLD_BR)

    draw_grand_lobby(im, cx, 139, y_base, half_w=23, carpet=False, wood_doors=True, transom=False)
    draw_wall_lantern(im, 97, 150, warm_halo=True)
    draw_wall_lantern(im, 159, 150, warm_halo=True)
    draw_climbing_ivy(im, 15, 148, 8, 32, seed=395, flowers=False)
    draw_climbing_ivy(im, 233, 148, 8, 32, seed=396, flowers=False)
    for jx in (88, 168):
        draw_potted_shrub(im, jx, y_base + 2, style="ficus")
        for ox, oy in [(-3, -13), (2, -14), (0, -11), (-2, -10), (3, -11)]:
            px(im, jx + ox, y_base + 2 + oy, FLW_WHT)

    im.save(os.path.join(BLDG_DIR, "bldg_masjid.png"))
    return im


def main() -> None:
    bldgs = [
        ("GKU Suparsono (324x244)", make_gku()),
        ("Rektorat (316x236)", make_rektorat()),
        ("Fakultas Ekonomi (364x196)", make_ekonomi()),
        ("Pos Masuk (148x114)", make_pos_masuk()),
        ("FKIP 1 (304x192)", make_fkip_1()),
        ("FKIP 2 (304x192)", make_fkip_2()),
        ("FKIP 3 (304x192)", make_fkip_3()),
        ("Perpustakaan (276x192)", make_perpus()),
        ("Gedung Teknik 1 (248x284)", make_teknik_1()),
        ("Gedung Teknik 2 (352x200)", make_teknik_2()),
        ("Gedung Teknik 3 (368x208)", make_teknik_3()),
        ("Kantin (244x158)", make_kantin()),
        ("Bank Kampus (172x152)", make_bank()),
        ("Masjid Kampus (256x192)", make_masjid()),
    ]

    sheet = Image.new("RGBA", (1640, 1280), (62, 104, 58, 255))
    ds = ImageDraw.Draw(sheet)
    x, y, row_h = 20, 20, 0
    for label, im in bldgs:
        if x + im.width > 1620:
            x = 20
            y += row_h + 28
            row_h = 0
        sheet.alpha_composite(im, (x, y))
        ds.text((x, y + im.height + 4), label, fill=(255, 240, 174, 255))
        x += im.width + 20
        row_h = max(row_h, im.height)

    sheet.save(PREVIEW_PATH)
    print(f"[OK] Generated ALL 14 naturally-expanded v4 Untidar buildings! Sheet: {PREVIEW_PATH}")


if __name__ == "__main__":
    main()
