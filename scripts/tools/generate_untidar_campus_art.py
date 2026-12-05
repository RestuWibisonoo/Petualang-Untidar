#!/usr/bin/env python3
"""
generate_untidar_campus_art.py
Generates 12 monumental, multi-story 16-bit pixel-art buildings in authentic 3/4 top-down
RPG perspective (~48% deep 4-slope top-down roof + crisp eaves shadow + ~52% multi-story
grand facade & wide portico stairs) faithfully modeled after real Universitas Tidar (UNTIDAR)
campus buildings, sized grandly relative to the 32x32 player character.
"""

from __future__ import annotations
import os
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BLDG_DIR = os.path.join(ROOT, "assets", "buildings")
TILE_PATH = os.path.join(ROOT, "assets", "tilesets", "campus_tileset.png")
PREVIEW_PATH = "/Users/restuwibisono/.gemini/antigravity/brain/7c959325-c427-4366-a620-f280a514e145/scratch/untidar_buildings_preview.png"

os.makedirs(BLDG_DIR, exist_ok=True)
os.makedirs(os.path.dirname(TILE_PATH), exist_ok=True)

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
    alpha_rect(im, x0 + 4, y_base - 6, x1 + 8, y_base + 4, SHD)
    alpha_rect(im, x1 + 1, wall_top + 6, x1 + 7, y_base + 3, (14, 20, 32, 66))


def draw_eave_shadow(im: Image.Image, x0: int, x1: int, y_top: int, depth: int = 5) -> None:
    alpha_rect(im, x0 + 1, y_top, x1 - 1, y_top + depth, EAVE_SHD)


def draw_window(im: Image.Image, x: int, y: int, w: int, h: int, frame: tuple = GRY_DK) -> None:
    if w < 4 or h < 4:
        return
    rect(im, x, y, x + w - 1, y + h - 1, GLS_DK, outline=frame)
    rect(im, x + 1, y + 1, x + w - 2, y + h - 2, GLS_MD)
    # Diagonal specular glare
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
    # Sill highlight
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
    # Deep recessed modern glass entrance + multi-tier grand granite steps
    rect(im, cx - half_w, y_top, cx + half_w, y_bot, DOOR_BG, outline=OUT)
    # 3 glass bays (double sliding doors in center + side glass sidelights)
    side_w = max(5, half_w // 3)
    rect(im, cx - half_w + 2, y_top + 2, cx - half_w + side_w, y_bot - 1, GLS_DK)
    rect(im, cx + half_w - side_w, y_top + 2, cx + half_w - 2, y_bot - 1, GLS_DK)
    rect(im, cx - half_w + side_w + 2, y_top + 2, cx - 2, y_bot - 1, GLS_MD)
    rect(im, cx + 2, y_top + 2, cx + half_w - side_w - 2, y_bot - 1, GLS_MD)
    rect(im, cx - 1, y_top + 2, cx + 1, y_bot - 1, WHT_HI)
    # Specular streaks on glass doors
    rect(im, cx - half_w + side_w + 4, y_top + 4, cx - half_w + side_w + 6, y_bot - 5, GLS_HI)
    rect(im, cx + 4, y_top + 4, cx + 6, y_bot - 5, GLS_HI)
    # 3-step grand entrance staircase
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
    """True 3/4 top-down 4-slope hipped roof with deep overhead plane & eaves lip."""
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


def draw_flat_parapet_roof(im: Image.Image, x0: int, y0: int, x1: int, y1: int, deck: tuple, hi: tuple, sd: tuple) -> None:
    rect(im, x0, y0, x1, y1, hi, outline=OUT)
    rect(im, x0 + 5, y0 + 5, x1 - 5, y1 - 5, deck, outline=sd)
    for sx in range(x0 + 24, x1 - 12, 24):
        ImageDraw.Draw(im).line([(sx, y0 + 6), (sx, y1 - 6)], fill=sd)


# =====================================================================
# 1. GKU dr. H. R. SUPARSONO (256x208) — Monumental Grand Javanese Joglo Auditorium!
# =====================================================================
def make_gku() -> Image.Image:
    im = Image.new("RGBA", (256, 208), T)
    d = ImageDraw.Draw(im)
    y_eave = 110
    y_base = 198
    draw_ground_shadow(im, 10, 245, y_base, y_eave)

    # Broad 3/4 top-down maroon Joglo roof (y=24..110)
    draw_34_hip_roof(im, 8, 24, 247, y_eave, MRN_TOP, MRN_HI, MRN_MD, MRN_DK, ridge_dx=48, ridge_y_ratio=0.40, tile_step=7)

    # Iconic tall 4-face Javanese Tajug crown peak rising from center of roof!
    cx, apex_y = 128, 4
    bl, br, bt, bb = 82, 174, 34, 82
    d.polygon([(cx, apex_y), (bl, bt), (br, bt)], fill=MRN_TOP, outline=OUT)
    d.polygon([(cx, apex_y), (bl, bb), (bl, bt)], fill=MRN_HI, outline=OUT)
    d.polygon([(cx, apex_y), (br, bt), (br, bb)], fill=MRN_DK, outline=OUT)
    d.polygon([(cx, apex_y), (br, bb), (bl, bb)], fill=MRN_MD, outline=OUT)
    d.line([(cx, apex_y + 2), (bl + 3, bb - 1)], fill=MRN_HI)
    rect(im, bl, bb, br, bb + 4, MRN_DK, outline=OUT)
    rect(im, cx - 1, 1, cx + 1, 5, GLD_HI)

    # Monumental White Auditorium Facade (y=110..198)
    rect(im, 12, y_eave, 243, y_base, WHT_MD, outline=OUT)
    rect(im, 13, y_eave + 1, 242, y_eave + 10, WHT_HI)
    draw_eave_shadow(im, 12, 243, y_eave, 5)

    # Clerestory window ribbon beneath sign fascia (Photo 1!)
    for wx in range(62, 194, 11):
        rect(im, wx, 117, wx + 6, 122, GRY_DK)

    # Tall glass curtain wings + signature gold trim overhangs
    for wx0 in (20, 198):
        draw_window(im, wx0, 124, 38, 34, GRY_HI)
        rect(im, wx0 - 5, 161, wx0 + 42, 165, GLD_MD, outline=OUT)
        rect(im, wx0 - 4, 162, wx0 + 41, 163, GLD_HI)
        draw_window(im, wx0, 166, 38, 28, GRY_MD)

    # Iconic 4 Large Yellow-Red Kawung Batik Panels in dark concrete frame (x=62..193, y=123..160)
    rect(im, 62, 123, 193, 160, GRY_MD, outline=OUT)
    for i in range(4):
        bx0 = 67 + i * 31
        draw_batik_panel(im, bx0, 127, bx0 + 26, 155, GLD_HI, RED_BATIK, OUT)

    # Massive batu candi stone piers + sleek 3/4 entrance canopy + grand lobby
    draw_candi_plinth(im, 62, 160, 80, y_base)
    draw_candi_plinth(im, 175, 160, 193, y_base)
    rect(im, 78, 157, 177, 166, GRY_HI, outline=OUT)
    rect(im, 79, 164, 176, 166, GRY_DK)
    draw_grand_lobby(im, 128, 167, y_base, half_w=34)

    im.save(os.path.join(BLDG_DIR, "bldg_gku_suparsono.png"))
    return im


# =====================================================================
# 2. GEDUNG REKTORAT — RUANG GUILD (256x188) — Imposing 5-Story University Headquarters!
# =====================================================================
def make_rektorat() -> Image.Image:
    im = Image.new("RGBA", (256, 188), T)
    y_eave = 84
    y_base = 178
    draw_ground_shadow(im, 12, 243, y_base, y_eave)

    # Wide concrete roof terrace deck + elevated charcoal hip roof crown
    draw_flat_parapet_roof(im, 14, 34, 241, y_eave, GRY_MD, WHT_HI, GRY_DK)
    draw_34_hip_roof(im, 54, 4, 201, 58, CHR_TOP, CHR_HI, CHR_MD, CHR_DK, ridge_dx=32, ridge_y_ratio=0.42, tile_step=6)
    rect(im, 60, 58, 195, 72, CRM_MD, outline=OUT)
    for wx in range(68, 188, 12):
        rect(im, wx, 62, wx + 7, 68, GRY_DK)

    # Imposing 5-story light-grey concrete facade (y=84..178)
    rect(im, 16, y_eave, 239, y_base, GRY_HI, outline=OUT)
    draw_eave_shadow(im, 16, 239, y_eave, 5)

    # 4 tiers of sleek horizontal sun-shade balconies on left & right wings (Photo 2!)
    for fy in (92, 112, 132, 152):
        rect(im, 16, fy, 68, fy + 4, WHT_HI)
        rect(im, 16, fy + 5, 68, fy + 7, GRY_DK)
        draw_window(im, 24, fy + 7, 36, 11, GRY_DK)
        rect(im, 187, fy, 239, fy + 4, WHT_HI)
        rect(im, 187, fy + 5, 239, fy + 7, GRY_DK)
        draw_window(im, 195, fy + 7, 36, 11, GRY_DK)

    # Signature tall vertical Untidar yellow architectural fins!
    for fx in (68, 79, 90, 158, 169, 180):
        rect(im, fx, y_eave + 2, fx + 7, y_base - 8, GLD_MD, outline=GLD_DK)
        rect(im, fx + 1, y_eave + 3, fx + 3, y_base - 9, GLD_HI)

    # Gleaming tall sky-blue glass central atrium (x=100..155)
    rect(im, 100, y_eave + 2, 155, 142, GLS_MD, outline=OUT)
    rect(im, 103, y_eave + 4, 119, 138, GLS_HI)
    rect(im, 136, y_eave + 4, 152, 138, GLS_HI)
    rect(im, 120, y_eave + 4, 135, 138, GLS_DK)
    for gy in range(98, 138, 12):
        rect(im, 101, gy, 154, gy, GRY_HI)

    # Monumental 3/4 Projecting Grand Portico + Tall Twin Pillars + Gold Sign
    rect(im, 88, 130, 167, 142, WHT_HI, outline=OUT)
    rect(im, 90, 139, 165, 142, GRY_MD)
    rect(im, 106, 134, 149, 138, GLD_MD)
    rect(im, 96, 142, 105, y_base, WHT_MD, outline=OUT)
    rect(im, 150, 142, 159, y_base, WHT_MD, outline=OUT)
    draw_grand_lobby(im, 128, 144, y_base, half_w=20)

    im.save(os.path.join(BLDG_DIR, "bldg_rektorat.png"))
    return im


# =====================================================================
# 3. GEDUNG FAKULTAS EKONOMI — GEDUNG A.01 (240x164) — Grand 4-Story Hall!
# =====================================================================
def make_ekonomi() -> Image.Image:
    im = Image.new("RGBA", (240, 164), T)
    y_eave = 76
    y_base = 154
    draw_ground_shadow(im, 8, 231, y_base, y_eave)

    draw_34_hip_roof(im, 6, 6, 233, y_eave, SLV_TOP, SLV_HI, SLV_MD, SLV_DK, ridge_dx=38, ridge_y_ratio=0.40, tile_step=6)

    rect(im, 10, y_eave, 229, y_base, WHT_MD, outline=OUT)
    draw_eave_shadow(im, 10, 229, y_eave, 5)
    draw_candi_plinth(im, 10, 126, 229, y_base)

    # Bold vertical ochre-gold pillars (Photos 4, 8, 9!)
    for px0 in (13, 46, 184, 217):
        rect(im, px0, y_eave + 1, px0 + 9, 126, GLD_MD, outline=GLD_DK)
        rect(im, px0 + 2, y_eave + 2, px0 + 4, 125, GLD_HI)

    # 3-story side classroom windows
    for fy in (83, 98, 113):
        draw_window(im, 25, fy, 18, 11, GRY_DK)
        draw_window(im, 196, fy, 18, 11, GRY_DK)

    # Tall dark-grey framed white batik bays + huge central orange-gold framed white batik screen!
    rect(im, 60, 81, 90, 124, GRY_DK, outline=OUT)
    draw_batik_panel(im, 64, 85, 86, 120, WHT_HI, GRY_MD, GRY_DK)
    rect(im, 149, 81, 179, 124, GRY_DK, outline=OUT)
    draw_batik_panel(im, 153, 85, 175, 120, WHT_HI, GRY_MD, GRY_DK)

    rect(im, 94, 83, 145, 120, ORG_MD, outline=OUT)
    draw_batik_panel(im, 99, 88, 140, 115, WHT_HI, GLD_MD, GRY_MD)

    # Gold "FAKULTAS EKONOMI" lettering block on batu candi base + grand lobby
    rect(im, 22, 133, 66, 138, GLD_HI)
    rect(im, 22, 141, 52, 144, GLD_MD)
    draw_grand_lobby(im, 120, 124, y_base, half_w=26)

    im.save(os.path.join(BLDG_DIR, "bldg_ekonomi.png"))
    return im


# =====================================================================
# 4. GEDUNG TEKNIK 3 (288x176) — Monumental 4-Story Engineering Complex!
# =====================================================================
def make_teknik_3() -> Image.Image:
    im = Image.new("RGBA", (288, 176), T)
    y_eave = 82
    y_base = 166
    draw_ground_shadow(im, 8, 279, y_base, y_eave)

    draw_34_hip_roof(im, 6, 6, 281, y_eave, SLV_TOP, WHT_HI, SLV_MD, SLV_DK, ridge_dx=46, ridge_y_ratio=0.40, tile_step=6)

    rect(im, 10, y_eave, 277, y_base, GRY_MD, outline=OUT)
    # Left 3-story warm khaki-olive wing (Photo 3!)
    rect(im, 10, y_eave, 102, y_base, (186, 178, 134, 255), outline=OUT)
    for fy in (90, 114, 138):
        draw_window(im, 18, fy, 34, 18, WHT_HI)
        draw_window(im, 60, fy, 34, 18, WHT_HI)

    # Center modern glass atrium + sleek cantilever canopy
    rect(im, 102, y_eave, 184, y_base, WHT_MD, outline=OUT)
    draw_window(im, 112, 90, 62, 36, WHT_HI)
    rect(im, 106, 130, 180, 138, GRY_DK, outline=OUT)
    draw_grand_lobby(im, 143, 138, y_base, half_w=28)

    # Right wing: huge iconic orange-gold geometric batik screen (Photo 10!)
    rect(im, 184, y_eave, 277, y_base, GRY_DK, outline=OUT)
    rect(im, 190, 90, 271, 148, ORG_MD, outline=OUT)
    draw_batik_panel(im, 195, 95, 266, 143, GLD_MD, ORG_MD, (112, 54, 16, 255))
    draw_candi_plinth(im, 184, 150, 277, y_base)
    draw_eave_shadow(im, 10, 277, y_eave, 5)

    im.save(os.path.join(BLDG_DIR, "bldg_teknik_3.png"))
    return im


# =====================================================================
# 5. GEDUNG TEKNIK 1 (192x188) — Tall 4-Story Maroon-Yellow Batik Tower (Photo 6)!
# =====================================================================
def make_teknik_1() -> Image.Image:
    im = Image.new("RGBA", (192, 188), T)
    y_eave = 88
    y_base = 178
    draw_ground_shadow(im, 8, 183, y_base, y_eave)

    draw_34_hip_roof(im, 6, 6, 185, y_eave, MRN_TOP, MRN_HI, MRN_MD, MRN_DK, ridge_dx=34, ridge_y_ratio=0.42, tile_step=6)

    rect(im, 10, y_eave, 181, y_base, GLD_HI, outline=OUT)
    rect(im, 10, y_eave, 181, y_eave + 7, WHT_HI, outline=OUT)
    draw_eave_shadow(im, 10, 181, y_eave + 7, 4)

    # Crisp white horizontal sun-louver wings
    for lx in (16, 142):
        rect(im, lx, 101, lx + 34, 160, WHT_MD, outline=GRY_MD)
        for ly in range(105, 159, 5):
            rect(im, lx + 2, ly, lx + 32, ly + 1, GRY_HI)

    # Huge orange-gold batik centerpiece
    draw_batik_panel(im, 56, 100, 135, 146, GLD_HI, ORG_MD, RED_BATIK)
    rect(im, 64, 146, 127, 153, GRY_HI, outline=OUT)
    draw_grand_lobby(im, 96, 153, y_base, half_w=24)

    im.save(os.path.join(BLDG_DIR, "bldg_teknik_1.png"))
    return im


# =====================================================================
# 6. GEDUNG TEKNIK 2 (264x164) — Wide 3-Story Modern Engineering Lab Hall!
# =====================================================================
def make_teknik_2() -> Image.Image:
    im = Image.new("RGBA", (264, 164), T)
    y_eave = 76
    y_base = 154
    draw_ground_shadow(im, 8, 255, y_base, y_eave)

    draw_34_hip_roof(im, 6, 6, 257, y_eave, SLV_TOP, SLV_HI, SLV_MD, SLV_DK, ridge_dx=40, ridge_y_ratio=0.40, tile_step=6)

    rect(im, 10, y_eave, 253, y_base, WHT_MD, outline=OUT)
    rect(im, 11, y_eave + 1, 252, y_eave + 8, MRN_MD)
    draw_eave_shadow(im, 10, 253, y_eave, 4)
    draw_candi_plinth(im, 10, 132, 253, y_base)

    for cx in (16, 80, 174, 238):
        rect(im, cx, y_eave + 8, cx + 9, 132, GLD_MD, outline=GLD_DK)
        rect(im, cx + 2, y_eave + 9, cx + 4, 131, GLD_HI)

    for fy in (90, 112):
        draw_window(im, 32, fy, 40, 16, GRY_DK)
        draw_window(im, 190, fy, 40, 16, GRY_DK)
    draw_window(im, 98, 90, 68, 30, GRY_DK)

    rect(im, 94, 124, 170, 131, GRY_HI, outline=OUT)
    draw_grand_lobby(im, 132, 131, y_base, half_w=26)

    im.save(os.path.join(BLDG_DIR, "bldg_teknik_2.png"))
    return im


# =====================================================================
# 7. GEDUNG FKIP (236x156) — Majestic 3-Story Triple Maroon Roof Academic Hall (Photo 5)!
# =====================================================================
def make_fkip() -> Image.Image:
    im = Image.new("RGBA", (236, 156), T)
    y_eave = 76
    y_base = 146
    draw_ground_shadow(im, 8, 227, y_base, y_eave)

    draw_34_hip_roof(im, 8, 28, 72, y_eave, MRN_TOP, MRN_HI, MRN_MD, MRN_DK, ridge_dx=18, ridge_y_ratio=0.42, tile_step=6)
    draw_34_hip_roof(im, 163, 28, 227, y_eave, MRN_TOP, MRN_HI, MRN_MD, MRN_DK, ridge_dx=18, ridge_y_ratio=0.42, tile_step=6)
    draw_34_hip_roof(im, 58, 4, 177, 70, MRN_TOP, MRN_HI, MRN_MD, MRN_DK, ridge_dx=32, ridge_y_ratio=0.42, tile_step=6)

    rect(im, 10, y_eave, 225, y_base, WHT_HI, outline=OUT)
    rect(im, 64, 70, 171, y_base, WHT_MD, outline=OUT)
    draw_eave_shadow(im, 10, 225, y_eave, 5)

    for fy in (84, 104, 124):
        draw_window(im, 18, fy, 38, 14, GRY_MD)
        draw_window(im, 179, fy, 38, 14, GRY_MD)
    for wx in (78, 108, 138):
        draw_window(im, wx, 78, 20, 22, GRY_DK)

    # Grand dark-glass canopy portico (Photo 5!)
    rect(im, 72, 108, 163, 118, CHR_MD, outline=OUT)
    for sx in range(77, 158, 10):
        rect(im, sx, 110, sx + 6, 115, GLS_MD)
    rect(im, 78, 118, 85, y_base, WHT_HI, outline=OUT)
    rect(im, 150, 118, 157, y_base, WHT_HI, outline=OUT)
    draw_grand_lobby(im, 118, 118, y_base, half_w=24)

    im.save(os.path.join(BLDG_DIR, "bldg_fkip.png"))
    return im


# =====================================================================
# 8. PERPUSTAKAAN UNTIDAR (208x148) — Grand 3-Story Cream & Stone Library (Photo 7)!
# =====================================================================
def make_perpus() -> Image.Image:
    im = Image.new("RGBA", (208, 148), T)
    y_eave = 68
    y_base = 138
    draw_ground_shadow(im, 8, 199, y_base, y_eave)

    draw_34_hip_roof(im, 6, 6, 201, y_eave, CHR_TOP, CHR_HI, CHR_MD, CHR_DK, ridge_dx=34, ridge_y_ratio=0.40, tile_step=6)

    rect(im, 10, y_eave, 197, y_base, CRM_HI, outline=OUT)
    draw_eave_shadow(im, 10, 197, y_eave, 5)

    draw_window(im, 18, 78, 34, 52, GRY_DK)
    draw_window(im, 156, 78, 34, 52, GRY_DK)
    draw_candi_plinth(im, 56, 74, 70, y_base)
    draw_candi_plinth(im, 138, 74, 152, y_base)

    rect(im, 70, 66, 138, y_base, CRM_MD, outline=OUT)
    d = ImageDraw.Draw(im)
    d.pieslice([82, 72, 126, 106], 180, 360, fill=GLS_MD, outline=OUT)
    rect(im, 82, 88, 126, 104, GLS_MD, outline=OUT)
    rect(im, 90, 82, 95, 86, GLS_HI)

    rect(im, 66, 104, 142, 112, CRM_HI, outline=OUT)
    draw_grand_lobby(im, 104, 112, y_base, half_w=20)

    im.save(os.path.join(BLDG_DIR, "bldg_perpus.png"))
    return im


# =====================================================================
# 9. KANTIN KAMPUS — SHOP (176x128) — Cozy Busy Javanese Limasan Canteen!
# =====================================================================
def make_kantin() -> Image.Image:
    im = Image.new("RGBA", (176, 128), T)
    y_eave = 64
    y_base = 118
    draw_ground_shadow(im, 8, 167, y_base, y_eave)

    draw_34_hip_roof(im, 6, 6, 169, y_eave, TER_TOP, TER_HI, TER_MD, TER_DK, ridge_dx=30, ridge_y_ratio=0.40, tile_step=6)

    rect(im, 10, y_eave, 165, y_base, CRM_HI, outline=OUT)
    draw_eave_shadow(im, 10, 165, y_eave, 4)

    for i, ax in enumerate(range(12, 164, 10)):
        col = ORG_MD if i % 2 == 0 else CRM_HI
        rect(im, ax, y_eave + 4, ax + 9, y_eave + 14, col, outline=OUT)

    draw_window(im, 18, 84, 40, 22, TER_DK)
    draw_window(im, 118, 84, 40, 22, TER_DK)
    rect(im, 18, 106, 58, 110, GLD_DK, outline=OUT)
    rect(im, 118, 106, 158, 110, GLD_DK, outline=OUT)
    draw_grand_lobby(im, 88, 84, y_base, half_w=20)

    im.save(os.path.join(BLDG_DIR, "bldg_kantin.png"))
    return im


# =====================================================================
# 10. BANK KAMPUS (128x124) — Clean 2-Story Navy-Gold Campus Bank!
# =====================================================================
def make_bank() -> Image.Image:
    im = Image.new("RGBA", (128, 124), T)
    y_eave = 58
    y_base = 114
    draw_ground_shadow(im, 8, 119, y_base, y_eave)

    draw_34_hip_roof(im, 6, 6, 121, y_eave, CHR_TOP, CHR_HI, CHR_MD, CHR_DK, ridge_dx=22, ridge_y_ratio=0.42, tile_step=5)

    rect(im, 10, y_eave, 117, y_base, WHT_MD, outline=OUT)
    rect(im, 10, y_eave, 117, y_eave + 14, (28, 48, 88, 255), outline=OUT)
    rect(im, 34, y_eave + 4, 93, y_eave + 10, GLD_HI)
    draw_candi_plinth(im, 10, 98, 117, y_base)

    draw_window(im, 18, 78, 26, 18, GRY_DK)
    draw_window(im, 84, 78, 26, 18, GRY_DK)
    draw_grand_lobby(im, 64, 80, y_base, half_w=15)

    im.save(os.path.join(BLDG_DIR, "bldg_bank.png"))
    return im


# =====================================================================
# 11. TEMPAT DOA / MASJID — RECOVER (192x156) — Majestic Campus Mosque!
# =====================================================================
def make_masjid() -> Image.Image:
    im = Image.new("RGBA", (192, 156), T)
    d = ImageDraw.Draw(im)
    y_eave = 82
    y_base = 146
    draw_ground_shadow(im, 10, 181, y_base, y_eave)

    draw_34_hip_roof(im, 10, 24, 181, y_eave, EMR_TOP, EMR_HI, EMR_MD, EMR_DK, ridge_dx=34, ridge_y_ratio=0.40, tile_step=6)

    # Twin corner ornamental mini-domes
    for mx in (28, 164):
        d.ellipse([mx - 12, 18, mx + 12, 38], fill=EMR_MD, outline=OUT)
        d.ellipse([mx - 9, 20, mx + 5, 30], fill=EMR_HI)
        rect(im, mx, 12, mx, 18, GLD_HI)

    # Grand central bulbous 3/4 top-down Emerald Dome + Gold Ring & Crescent Spire
    d.ellipse([58, 16, 133, 74], fill=EMR_MD, outline=OUT)
    d.ellipse([64, 20, 114, 56], fill=EMR_HI)
    d.ellipse([72, 24, 94, 38], fill=(160, 244, 206, 255))
    d.arc([58, 40, 133, 74], 15, 165, fill=GLD_HI, width=3)
    rect(im, 95, 4, 96, 16, GLD_HI)
    px(im, 93, 7, GLD_HI); px(im, 94, 8, GLD_HI); px(im, 97, 8, GLD_HI); px(im, 98, 7, GLD_HI)

    # White Sanctuary Facade (y=82..146)
    rect(im, 14, y_eave, 177, y_base, WHT_HI, outline=OUT)
    rect(im, 14, y_eave, 177, y_eave + 6, GLD_MD, outline=OUT)
    draw_eave_shadow(im, 14, 177, y_eave + 6, 4)

    for ax in (28, 140):
        d.pieslice([ax, 96, ax + 24, 116], 180, 360, fill=GLS_MD, outline=EMR_DK)
        rect(im, ax, 106, ax + 24, 130, GLS_MD, outline=EMR_DK)
        rect(im, ax + 5, 108, ax + 8, 114, GLS_HI)

    d.pieslice([72, 92, 119, 132], 180, 360, fill=EMR_DK, outline=GLD_MD)
    draw_grand_lobby(im, 96, 108, y_base, half_w=20)

    im.save(os.path.join(BLDG_DIR, "bldg_masjid.png"))
    return im


# =====================================================================
# 12. POS MASUK — SPAWN GATEHOUSE (120x96) — Campus Security Gate + Boom Barrier!
# =====================================================================
def make_pos_masuk() -> Image.Image:
    im = Image.new("RGBA", (120, 96), T)
    y_eave = 48
    y_base = 86
    draw_ground_shadow(im, 8, 111, y_base, y_eave)

    draw_34_hip_roof(im, 6, 6, 86, y_eave, MRN_TOP, MRN_HI, MRN_MD, MRN_DK, ridge_dx=18, ridge_y_ratio=0.42, tile_step=5)
    rect(im, 12, y_eave, 80, y_base, WHT_HI, outline=OUT)
    draw_eave_shadow(im, 12, 80, y_eave, 3)
    draw_candi_plinth(im, 12, 74, 80, y_base)
    draw_window(im, 18, 54, 28, 16, GRY_DK)
    draw_grand_lobby(im, 62, 58, y_base, half_w=11)

    rect(im, 90, 62, 100, y_base, GLD_MD, outline=OUT)
    for i, bx in enumerate(range(92, 118, 5)):
        col = RED_BATIK if i % 2 == 0 else WHT_HI
        rect(im, bx, 66, bx + 4, 70, col, outline=OUT)

    im.save(os.path.join(BLDG_DIR, "bldg_pos_masuk.png"))
    return im


def main() -> None:
    bldgs = [
        ("GKU Suparsono (15) 256x208", make_gku()),
        ("Rektorat / Guild (16) 256x188", make_rektorat()),
        ("Fakultas Ekonomi (7) 240x164", make_ekonomi()),
        ("Gedung Teknik 3 (13) 288x176", make_teknik_3()),
        ("Gedung Teknik 1 (11) 192x188", make_teknik_1()),
        ("Gedung Teknik 2 (12) 264x164", make_teknik_2()),
        ("Gedung FKIP (8-10) 236x156", make_fkip()),
        ("Perpustakaan (14) 208x148", make_perpus()),
        ("Kantin / Shop (17) 176x128", make_kantin()),
        ("Bank Kampus (18) 128x124", make_bank()),
        ("Tempat Doa / Masjid (21) 192x156", make_masjid()),
        ("Pos Masuk (6) 120x96", make_pos_masuk()),
    ]

    # Compose 1x crisp preview sheet (already large monumental resolution!)
    sheet = Image.new("RGBA", (1120, 780), (24, 32, 46, 255))
    ds = ImageDraw.Draw(sheet)

    x, y, row_h = 20, 20, 0
    for label, im in bldgs:
        if x + im.width > 1100:
            x = 20
            y += row_h + 28
            row_h = 0
        sheet.alpha_composite(im, (x, y))
        ds.text((x, y + im.height + 4), label, fill=(255, 232, 132, 255))
        x += im.width + 20
        row_h = max(row_h, im.height)

    sheet.save(PREVIEW_PATH)
    print(f"[OK] Generated 12 monumental 3/4 POV Untidar buildings. Preview: {PREVIEW_PATH}")


if __name__ == "__main__":
    main()
