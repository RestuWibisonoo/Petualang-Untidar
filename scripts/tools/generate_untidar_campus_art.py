#!/usr/bin/env python3
"""
generate_untidar_campus_art.py
Generates 12 iconic 16-bit pixel-art buildings in authentic 3/4 top-down RPG perspective
(~52% deep 4-slope top-down roof plane + crisp eaves cast shadow + ~48% foreshortened
front facade) modeled after real Universitas Tidar (UNTIDAR) Magelang campus architecture,
plus a cohesive 128x128 campus ground/road/parking/pedestrian tileset.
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
OUT = (22, 26, 38, 255)
SHD = (16, 22, 34, 92)
EAVE_SHD = (20, 26, 40, 125)

# Walls & Stone
WHT_HI = (246, 248, 252, 255)
WHT_MD = (222, 228, 238, 255)
WHT_SD = (182, 192, 208, 255)

CRM_HI = (246, 238, 216, 255)
CRM_MD = (224, 212, 182, 255)
CRM_SD = (184, 170, 138, 255)

GRY_HI = (176, 186, 200, 255)
GRY_MD = (130, 140, 156, 255)
GRY_DK = (82, 92, 108, 255)

CANDI_HI = (94, 96, 104, 255)
CANDI_MD = (62, 64, 72, 255)
CANDI_DK = (40, 42, 50, 255)

# Untidar Signature Accents
GLD_HI = (255, 224, 96, 255)
GLD_MD = (234, 174, 38, 255)
GLD_DK = (172, 114, 18, 255)

ORG_MD = (228, 124, 34, 255)
RED_BATIK = (198, 52, 46, 255)

# Roofs (4-tone for authentic 4-slope 3/4 top-down lighting: top-back, left-lit, right-shade, front-bright)
MRN_TOP = (156, 54, 50, 255)
MRN_HI  = (176, 64, 58, 255)
MRN_MD  = (128, 38, 36, 255)
MRN_DK  = (84, 22, 24, 255)

CHR_TOP = (74, 82, 98, 255)
CHR_HI  = (90, 100, 118, 255)
CHR_MD  = (54, 60, 76, 255)
CHR_DK  = (34, 38, 50, 255)

SLV_TOP = (206, 216, 230, 255)
SLV_HI  = (228, 236, 246, 255)
SLV_MD  = (172, 184, 202, 255)
SLV_DK  = (122, 134, 154, 255)

TER_TOP = (188, 92, 58, 255)
TER_HI  = (210, 108, 68, 255)
TER_MD  = (156, 68, 42, 255)
TER_DK  = (108, 44, 26, 255)

EMR_TOP = (58, 182, 134, 255)
EMR_HI  = (86, 214, 162, 255)
EMR_MD  = (32, 148, 106, 255)
EMR_DK  = (18, 96, 68, 255)

# Glass & Doors
GLS_HI = (176, 226, 250, 255)
GLS_MD = (96, 158, 206, 255)
GLS_DK = (48, 86, 126, 255)
DOOR_BG = (30, 40, 58, 255)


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
    # Cast shadow extending cleanly right (+5px) and below (+3px) for grounded 3/4 depth
    alpha_rect(im, x0 + 3, y_base - 5, x1 + 6, y_base + 3, SHD)
    alpha_rect(im, x1 + 1, wall_top + 6, x1 + 5, y_base + 2, (16, 22, 34, 62))


def draw_eave_shadow(im: Image.Image, x0: int, x1: int, y_top: int, depth: int = 4) -> None:
    alpha_rect(im, x0 + 1, y_top, x1 - 1, y_top + depth, EAVE_SHD)


def draw_window(im: Image.Image, x: int, y: int, w: int, h: int, frame: tuple = GRY_DK) -> None:
    if w < 3 or h < 3:
        return
    rect(im, x, y, x + w - 1, y + h - 1, GLS_DK, outline=frame)
    rect(im, x + 1, y + 1, x + w - 2, y + h - 2, GLS_MD)
    if w >= 5 and h >= 5:
        px(im, x + 2, y + 2, GLS_HI)
        px(im, x + 3, y + 2, GLS_HI)
        px(im, x + 2, y + 3, GLS_HI)
    if w >= 9:
        rect(im, x + w // 2, y + 1, x + w // 2, y + h - 2, frame)
    if h >= 9:
        rect(im, x + 1, y + h // 2, x + w - 2, y + h // 2, frame)


def draw_batik_panel(im: Image.Image, x0: int, y0: int, x1: int, y1: int, bg: tuple, fg: tuple, dot: tuple) -> None:
    rect(im, x0, y0, x1, y1, bg, outline=GRY_DK)
    for y in range(y0 + 2, y1 - 1, 4):
        for x in range(x0 + 2, x1 - 1, 4):
            px(im, x, y, fg)
            px(im, x + 1, y + 1, dot)
            px(im, x - 1, y + 1, fg)
            px(im, x + 1, y - 1, fg)


def draw_candi_plinth(im: Image.Image, x0: int, y0: int, x1: int, y1: int) -> None:
    rect(im, x0, y0, x1, y1, CANDI_MD, outline=OUT)
    for y in range(y0 + 2, y1, 3):
        for x in range(x0 + 2, x1 - 1, 5):
            off = 2 if (y % 6 == 0) else 0
            px(im, x + off, y, CANDI_HI)
            px(im, x + off + 1, y + 1, CANDI_DK)


def draw_glass_lobby(im: Image.Image, cx: int, y_top: int, y_bot: int, half_w: int = 16) -> None:
    rect(im, cx - half_w, y_top, cx + half_w, y_bot, DOOR_BG, outline=OUT)
    rect(im, cx - half_w + 2, y_top + 2, cx - 2, y_bot - 1, GLS_DK)
    rect(im, cx + 2, y_top + 2, cx + half_w - 2, y_bot - 1, GLS_DK)
    rect(im, cx - 1, y_top + 2, cx + 1, y_bot - 1, GRY_HI)
    for dx in (-half_w + 4, 4):
        rect(im, cx + dx, y_top + 3, cx + dx + 2, y_bot - 3, GLS_MD)
    # 3/4 Top-Down Entrance Steps
    rect(im, cx - half_w - 2, y_bot + 1, cx + half_w + 2, y_bot + 3, GRY_HI, outline=OUT)
    rect(im, cx - half_w - 4, y_bot + 3, cx + half_w + 4, y_bot + 5, WHT_SD, outline=OUT)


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
    ridge_dx: int = 24,
    ridge_y_ratio: float = 0.42,
    tile_step: int = 5,
) -> None:
    """
    Draws a true 3/4 top-down 4-slope hipped roof (like Stardew Valley / Pokemon / Zelda):
    - Back slope (visible from elevated camera!)
    - Left lit hip slope
    - Right shaded hip slope
    - Deep bright front slope descending to the eaves + fascia edge!
    """
    d = ImageDraw.Draw(im)
    w = x1 - x0
    h = y1 - y0
    rx0 = x0 + min(ridge_dx, w // 3)
    rx1 = x1 - min(ridge_dx, w // 3)
    ry = y0 + int(h * ridge_y_ratio)
    eave_y = y1 - 3

    # 1. Back-North Slope (medium-top tone, seen from elevated POV)
    d.polygon([(x0 + 3, y0), (x1 - 3, y0), (rx1, ry), (rx0, ry)], fill=c_top, outline=OUT)
    # 2. Left Hip Slope (warm sunlit)
    d.polygon([(x0 + 3, y0), (rx0, ry), (x0, eave_y)], fill=c_hi, outline=OUT)
    # 3. Right Hip Slope (cool shadow side)
    d.polygon([(x1 - 3, y0), (x1, eave_y), (rx1, ry)], fill=c_dk, outline=OUT)
    # 4. Front-South Main Slope (broad, clearly angled toward viewer!)
    d.polygon([(rx0, ry), (rx1, ry), (x1, eave_y), (x0, eave_y)], fill=c_md, outline=OUT)

    # Shingle / rib texture lines across front & back slopes
    for ty in range(ry + tile_step, eave_y - 1, tile_step):
        t = (ty - ry) / max(1, eave_y - ry)
        lx = int(rx0 - (rx0 - x0) * t) + 2
        rx = int(rx1 + (x1 - rx1) * t) - 2
        d.line([(lx, ty), (rx, ty)], fill=c_dk)
        if ty - 1 > ry:
            d.line([(lx, ty - 1), (rx, ty - 1)], fill=c_hi)
    for ty in range(y0 + tile_step, ry - 1, tile_step):
        t = (ty - y0) / max(1, ry - y0)
        lx = int(x0 + 3 + (rx0 - (x0 + 3)) * t) + 2
        rx = int(x1 - 3 - ((x1 - 3) - rx1) * t) - 2
        d.line([(lx, ty), (rx, ty)], fill=c_md)

    # Crisp ridge cap & diagonal hip seams
    d.line([(rx0, ry), (rx1, ry)], fill=c_hi, width=2)
    d.line([(rx0, ry - 1), (rx1, ry - 1)], fill=OUT)
    d.line([(x0 + 3, y0), (rx0, ry)], fill=OUT)
    d.line([(x1 - 3, y0), (rx1, ry)], fill=OUT)
    d.line([(x0, eave_y), (rx0, ry)], fill=OUT)
    d.line([(x1, eave_y), (rx1, ry)], fill=OUT)

    # Eaves fascia thickness band (gives crisp 3D roof lip overhang!)
    rect(im, x0, eave_y, x1, y1, c_dk, outline=OUT)
    d.line([(x0 + 1, eave_y), (x1 - 1, eave_y)], fill=c_hi)


def draw_flat_parapet_roof(
    im: Image.Image,
    x0: int,
    y0: int,
    x1: int,
    y1: int,
    deck_col: tuple,
    parapet_hi: tuple,
    parapet_sd: tuple,
) -> None:
    """Draws a 3/4 top-down flat concrete terrace roof with raised parapet rim."""
    rect(im, x0, y0, x1, y1, parapet_hi, outline=OUT)
    rect(im, x0 + 4, y0 + 4, x1 - 4, y1 - 4, deck_col, outline=parapet_sd)
    # Subtle rooftop concrete panel seams
    for sx in range(x0 + 20, x1 - 10, 20):
        ImageDraw.Draw(im).line([(sx, y0 + 5), (sx, y1 - 5)], fill=parapet_sd)


# =====================================================================
# 1. GKU dr. H. R. SUPARSONO (176x152) — True 3/4 Top-Down Joglo + 4 Batik Panels!
# =====================================================================
def make_gku() -> Image.Image:
    im = Image.new("RGBA", (176, 152), T)
    d = ImageDraw.Draw(im)
    y_eave = 84
    y_base = 144
    draw_ground_shadow(im, 8, 167, y_base, y_eave)

    # Broad 3/4 top-down lower maroon Joglo roof (y=18..84 -> ~56% roof plane!)
    draw_34_hip_roof(im, 6, 20, 169, y_eave, MRN_TOP, MRN_HI, MRN_MD, MRN_DK, ridge_dx=34, ridge_y_ratio=0.40, tile_step=6)

    # Iconic Javanese Tajug tiered center pyramid rising cleanly from the middle of the top-down roof!
    cx, apex_y = 88, 4
    base_l, base_r, base_t, base_b = 56, 120, 26, 62
    d.polygon([(cx, apex_y), (base_l, base_t), (base_r, base_t)], fill=MRN_TOP, outline=OUT)
    d.polygon([(cx, apex_y), (base_l, base_b), (base_l, base_t)], fill=MRN_HI, outline=OUT)
    d.polygon([(cx, apex_y), (base_r, base_t), (base_r, base_b)], fill=MRN_DK, outline=OUT)
    d.polygon([(cx, apex_y), (base_r, base_b), (base_l, base_b)], fill=MRN_MD, outline=OUT)
    # Subtle ridge highlights on Tajug peak + gold finial
    d.line([(cx, apex_y + 2), (base_l + 2, base_b - 1)], fill=MRN_HI)
    rect(im, base_l, base_b, base_r, base_b + 3, MRN_DK, outline=OUT)
    px(im, cx, apex_y - 1, GLD_HI); px(im, cx, apex_y, GLD_HI)

    # Foreshortened 3/4 White Front Facade (y=84..144)
    rect(im, 10, y_eave, 165, y_base, WHT_MD, outline=OUT)
    draw_eave_shadow(im, 10, 165, y_eave, 4)

    # Left & right glass wing windows + signature yellow trim overhang
    for wx0 in (15, 137):
        draw_window(im, wx0, 91, 24, 22, GRY_HI)
        rect(im, wx0 - 3, 115, wx0 + 26, 118, GLD_MD, outline=OUT)
        draw_window(im, wx0, 119, 24, 21, GRY_MD)

    # Iconic 4 Yellow-Red Kawung Batik Panels (y=90..115)
    rect(im, 42, 89, 133, 116, GRY_MD, outline=OUT)
    for i in range(4):
        bx0 = 46 + i * 21
        draw_batik_panel(im, bx0, 92, bx0 + 17, 113, GLD_HI, RED_BATIK, OUT)

    # Dark batu candi ground piers + projecting 3/4 concrete entrance canopy + glass lobby
    draw_candi_plinth(im, 42, 116, 54, y_base)
    draw_candi_plinth(im, 121, 116, 133, y_base)
    rect(im, 53, 114, 122, 121, GRY_HI, outline=OUT)
    rect(im, 54, 119, 121, 121, GRY_DK)
    draw_glass_lobby(im, 88, 122, y_base, half_w=24)

    im.save(os.path.join(BLDG_DIR, "bldg_gku_suparsono.png"))
    return im


# =====================================================================
# 2. GEDUNG REKTORAT — RUANG GUILD (176x136) — 3/4 Top-Down Terrace + Charcoal Hip + Gold Fins!
# =====================================================================
def make_rektorat() -> Image.Image:
    im = Image.new("RGBA", (176, 136), T)
    y_eave = 64
    y_base = 128
    draw_ground_shadow(im, 10, 165, y_base, y_eave)

    # Wide 3/4 top-down concrete roof terrace wings + central charcoal hip crown!
    draw_flat_parapet_roof(im, 12, 26, 163, y_eave, GRY_MD, WHT_HI, GRY_DK)
    draw_34_hip_roof(im, 38, 4, 137, 46, CHR_TOP, CHR_HI, CHR_MD, CHR_DK, ridge_dx=22, ridge_y_ratio=0.42, tile_step=5)
    # Upper cream penthouse band beneath charcoal roof
    rect(im, 42, 46, 133, 56, CRM_MD, outline=OUT)
    for wx in range(48, 128, 10):
        rect(im, wx, 49, wx + 5, 53, GRY_DK)

    # Foreshortened Front Facade (y=64..128)
    rect(im, 14, y_eave, 161, y_base, GRY_HI, outline=OUT)
    draw_eave_shadow(im, 14, 161, y_eave, 4)

    # Horizontal wing balconies
    for fy in (72, 88, 104):
        rect(im, 14, fy, 45, fy + 3, WHT_HI)
        rect(im, 14, fy + 4, 45, fy + 5, GRY_DK)
        draw_window(im, 20, fy + 5, 19, 8, GRY_DK)
        rect(im, 130, fy, 161, fy + 3, WHT_HI)
        rect(im, 130, fy + 4, 161, fy + 5, GRY_DK)
        draw_window(im, 136, fy + 5, 19, 8, GRY_DK)

    # Signature vertical yellow fins
    for fx in (46, 54, 62, 108, 116, 124):
        rect(im, fx, y_eave + 2, fx + 5, y_base - 6, GLD_MD, outline=GLD_DK)
        rect(im, fx + 1, y_eave + 3, fx + 2, y_base - 7, GLD_HI)

    # Sky-blue reflective glass atrium
    rect(im, 68, y_eave + 2, 107, 104, GLS_MD, outline=OUT)
    rect(im, 71, y_eave + 4, 82, 101, GLS_HI)
    rect(im, 93, y_eave + 4, 104, 101, GLS_HI)
    rect(im, 83, y_eave + 4, 92, 101, GLS_DK)
    for gy in (76, 86, 96):
        rect(im, 69, gy, 106, gy, GRY_HI)

    # 3/4 Projecting Grand Portico Canopy (top plane visible!) + Twin Pillars
    rect(im, 60, 94, 115, 103, WHT_HI, outline=OUT)
    rect(im, 62, 101, 113, 103, GRY_MD)
    rect(im, 74, 97, 101, 100, GLD_MD)  # Gold Rektorat fascia bar
    rect(im, 68, 103, 74, y_base, WHT_MD, outline=OUT)
    rect(im, 101, 103, 107, y_base, WHT_MD, outline=OUT)
    draw_glass_lobby(im, 88, 104, y_base, half_w=11)

    im.save(os.path.join(BLDG_DIR, "bldg_rektorat.png"))
    return im


# =====================================================================
# 3. GEDUNG FAKULTAS EKONOMI — GEDUNG A.01 (160x116) — Deep 3/4 Silver Hip Roof!
# =====================================================================
def make_ekonomi() -> Image.Image:
    im = Image.new("RGBA", (160, 116), T)
    y_eave = 56
    y_base = 109
    draw_ground_shadow(im, 8, 151, y_base, y_eave)

    # Deep 3/4 silver-grey hipped roof (~50% height!)
    draw_34_hip_roof(im, 6, 6, 153, y_eave, SLV_TOP, SLV_HI, SLV_MD, SLV_DK, ridge_dx=26, ridge_y_ratio=0.40, tile_step=6)

    # Foreshortened Facade (y=56..109)
    rect(im, 10, y_eave, 149, y_base, WHT_MD, outline=OUT)
    draw_eave_shadow(im, 10, 149, y_eave, 4)
    draw_candi_plinth(im, 10, 90, 149, y_base)

    # Signature bold vertical ochre-gold pillars
    for px0 in (12, 34, 120, 142):
        rect(im, px0, y_eave + 1, px0 + 6, 90, GLD_MD, outline=GLD_DK)
        rect(im, px0 + 1, y_eave + 2, px0 + 2, 89, GLD_HI)

    # Side windows
    for fy in (62, 76):
        draw_window(im, 20, fy, 12, 10, GRY_DK)
        draw_window(im, 128, fy, 12, 10, GRY_DK)

    # Dark-framed white batik bays + central orange-framed white batik screen
    rect(im, 42, 60, 62, 89, GRY_DK, outline=OUT)
    draw_batik_panel(im, 45, 63, 59, 86, WHT_HI, GRY_MD, GRY_DK)
    rect(im, 97, 60, 117, 89, GRY_DK, outline=OUT)
    draw_batik_panel(im, 100, 63, 114, 86, WHT_HI, GRY_MD, GRY_DK)
    rect(im, 64, 62, 95, 86, ORG_MD, outline=OUT)
    draw_batik_panel(im, 67, 65, 92, 83, WHT_HI, GLD_MD, GRY_MD)

    rect(im, 16, 95, 42, 99, GLD_HI)
    draw_glass_lobby(im, 80, 88, y_base, half_w=16)

    im.save(os.path.join(BLDG_DIR, "bldg_ekonomi.png"))
    return im


# =====================================================================
# 4. GEDUNG TEKNIK 3 (192x128) — Deep 3/4 Bright Silver Roof + Khaki & Batik Wings!
# =====================================================================
def make_teknik_3() -> Image.Image:
    im = Image.new("RGBA", (192, 128), T)
    y_eave = 62
    y_base = 120
    draw_ground_shadow(im, 8, 183, y_base, y_eave)

    draw_34_hip_roof(im, 6, 6, 185, y_eave, SLV_TOP, WHT_HI, SLV_MD, SLV_DK, ridge_dx=32, ridge_y_ratio=0.40, tile_step=6)

    # Foreshortened Facade (y=62..120)
    rect(im, 10, y_eave, 181, y_base, GRY_MD, outline=OUT)
    # Left warm olive-khaki wing (Photo 3)
    rect(im, 10, y_eave, 68, y_base, (186, 178, 134, 255), outline=OUT)
    for fy in (70, 90):
        draw_window(im, 16, fy, 20, 14, WHT_HI)
        draw_window(im, 42, fy, 20, 14, WHT_HI)

    # Center modern glass atrium + projecting grey canopy
    rect(im, 68, y_eave, 122, y_base, WHT_MD, outline=OUT)
    draw_window(im, 74, 68, 42, 24, WHT_HI)
    rect(im, 70, 94, 120, 100, GRY_DK, outline=OUT)
    draw_glass_lobby(im, 95, 100, y_base, half_w=18)

    # Right orange-gold batik screen wing (Photo 10)
    rect(im, 122, y_eave, 181, y_base, GRY_DK, outline=OUT)
    rect(im, 126, 68, 177, 108, ORG_MD, outline=OUT)
    draw_batik_panel(im, 130, 72, 173, 104, GLD_MD, ORG_MD, (112, 54, 16, 255))
    draw_candi_plinth(im, 122, 109, 181, y_base)
    draw_eave_shadow(im, 10, 181, y_eave, 4)

    im.save(os.path.join(BLDG_DIR, "bldg_teknik_3.png"))
    return im


# =====================================================================
# 5. GEDUNG TEKNIK 1 (128x136) — Deep 3/4 Maroon Hip Roof + Yellow-White Batik Facade!
# =====================================================================
def make_teknik_1() -> Image.Image:
    im = Image.new("RGBA", (128, 136), T)
    y_eave = 68
    y_base = 128
    draw_ground_shadow(im, 8, 119, y_base, y_eave)

    draw_34_hip_roof(im, 6, 6, 121, y_eave, MRN_TOP, MRN_HI, MRN_MD, MRN_DK, ridge_dx=24, ridge_y_ratio=0.42, tile_step=6)

    rect(im, 10, y_eave, 117, y_base, GLD_HI, outline=OUT)
    rect(im, 10, y_eave, 117, y_eave + 5, WHT_HI, outline=OUT)
    draw_eave_shadow(im, 10, 117, y_eave + 5, 3)

    for lx in (14, 92):
        rect(im, lx, 77, lx + 20, 114, WHT_MD, outline=GRY_MD)
        for ly in range(80, 113, 4):
            rect(im, lx + 1, ly, lx + 19, ly, GRY_HI)

    draw_batik_panel(im, 38, 76, 89, 104, GLD_HI, ORG_MD, RED_BATIK)
    rect(im, 44, 104, 83, 109, GRY_HI, outline=OUT)
    draw_glass_lobby(im, 64, 109, y_base, half_w=15)

    im.save(os.path.join(BLDG_DIR, "bldg_teknik_1.png"))
    return im


# =====================================================================
# 6. GEDUNG TEKNIK 2 (176x120) — Deep 3/4 Silver Roof + Maroon Fascia + Gold Columns!
# =====================================================================
def make_teknik_2() -> Image.Image:
    im = Image.new("RGBA", (176, 120), T)
    y_eave = 58
    y_base = 112
    draw_ground_shadow(im, 8, 167, y_base, y_eave)

    draw_34_hip_roof(im, 6, 6, 169, y_eave, SLV_TOP, SLV_HI, SLV_MD, SLV_DK, ridge_dx=28, ridge_y_ratio=0.40, tile_step=6)

    rect(im, 10, y_eave, 165, y_base, WHT_MD, outline=OUT)
    rect(im, 11, y_eave + 1, 164, y_eave + 6, MRN_MD)
    draw_eave_shadow(im, 10, 165, y_eave, 3)
    draw_candi_plinth(im, 10, 96, 165, y_base)

    for cx in (14, 54, 116, 156):
        rect(im, cx, y_eave + 6, cx + 6, 96, GLD_MD, outline=GLD_DK)

    draw_window(im, 24, 68, 24, 20, GRY_DK)
    draw_window(im, 126, 68, 24, 20, GRY_DK)
    draw_window(im, 66, 68, 44, 19, GRY_DK)

    rect(im, 64, 89, 111, 94, GRY_HI, outline=OUT)
    draw_glass_lobby(im, 88, 94, y_base, half_w=17)

    im.save(os.path.join(BLDG_DIR, "bldg_teknik_2.png"))
    return im


# =====================================================================
# 7. GEDUNG FKIP (160x112) — 3/4 Top-Down Symmetric Triple Maroon Roofs + Portico!
# =====================================================================
def make_fkip() -> Image.Image:
    im = Image.new("RGBA", (160, 112), T)
    y_eave = 58
    y_base = 104
    draw_ground_shadow(im, 8, 151, y_base, y_eave)

    # Deep 3/4 side wing hip roofs + raised central maroon pyramidal hip roof (Photo 5!)
    draw_34_hip_roof(im, 8, 22, 50, y_eave, MRN_TOP, MRN_HI, MRN_MD, MRN_DK, ridge_dx=12, ridge_y_ratio=0.42, tile_step=5)
    draw_34_hip_roof(im, 109, 22, 151, y_eave, MRN_TOP, MRN_HI, MRN_MD, MRN_DK, ridge_dx=12, ridge_y_ratio=0.42, tile_step=5)
    draw_34_hip_roof(im, 40, 4, 119, 54, MRN_TOP, MRN_HI, MRN_MD, MRN_DK, ridge_dx=22, ridge_y_ratio=0.42, tile_step=5)

    rect(im, 10, y_eave, 149, y_base, WHT_HI, outline=OUT)
    rect(im, 44, 54, 115, y_base, WHT_MD, outline=OUT)
    draw_eave_shadow(im, 10, 149, y_eave, 4)

    for fy in (64, 82):
        draw_window(im, 16, fy, 22, 12, GRY_MD)
        draw_window(im, 121, fy, 22, 12, GRY_MD)
    for wx in (54, 74, 94):
        draw_window(im, wx, 60, 12, 14, GRY_DK)

    # Iconic dark-glass canopy portico with top plane visible
    rect(im, 50, 78, 109, 86, CHR_MD, outline=OUT)
    for sx in range(54, 106, 8):
        rect(im, sx, 80, sx + 4, 83, GLS_MD)
    rect(im, 54, 86, 58, y_base, WHT_HI, outline=OUT)
    rect(im, 101, 86, 105, y_base, WHT_HI, outline=OUT)
    draw_glass_lobby(im, 80, 86, y_base, half_w=16)

    im.save(os.path.join(BLDG_DIR, "bldg_fkip.png"))
    return im


# =====================================================================
# 8. PERPUSTAKAAN UNTIDAR (144x104) — 3/4 Top-Down Roof + Cream & Arched Glass (Photo 7)!
# =====================================================================
def make_perpus() -> Image.Image:
    im = Image.new("RGBA", (144, 104), T)
    y_eave = 50
    y_base = 96
    draw_ground_shadow(im, 8, 135, y_base, y_eave)

    draw_34_hip_roof(im, 6, 6, 137, y_eave, CHR_TOP, CHR_HI, CHR_MD, CHR_DK, ridge_dx=22, ridge_y_ratio=0.40, tile_step=5)

    rect(im, 10, y_eave, 133, y_base, CRM_HI, outline=OUT)
    draw_eave_shadow(im, 10, 133, y_eave, 4)

    draw_window(im, 16, 56, 22, 34, GRY_DK)
    draw_window(im, 106, 56, 22, 34, GRY_DK)
    draw_candi_plinth(im, 40, 54, 49, y_base)
    draw_candi_plinth(im, 94, 54, 103, y_base)

    # Projecting cream center pavilion with iconic arched glass window
    rect(im, 49, 48, 94, y_base, CRM_MD, outline=OUT)
    d = ImageDraw.Draw(im)
    d.pieslice([58, 52, 85, 74], 180, 360, fill=GLS_MD, outline=OUT)
    rect(im, 58, 63, 85, 72, GLS_MD, outline=OUT)
    px(im, 64, 59, GLS_HI); px(im, 65, 59, GLS_HI)

    rect(im, 46, 72, 97, 78, CRM_HI, outline=OUT)
    draw_glass_lobby(im, 72, 78, y_base, half_w=13)

    im.save(os.path.join(BLDG_DIR, "bldg_perpus.png"))
    return im


# =====================================================================
# 9. KANTIN KAMPUS — SHOP (128x96) — Deep 3/4 Javanese Terracotta Roof + Striped Awning!
# =====================================================================
def make_kantin() -> Image.Image:
    im = Image.new("RGBA", (128, 96), T)
    y_eave = 50
    y_base = 88
    draw_ground_shadow(im, 8, 119, y_base, y_eave)

    draw_34_hip_roof(im, 6, 6, 121, y_eave, TER_TOP, TER_HI, TER_MD, TER_DK, ridge_dx=22, ridge_y_ratio=0.40, tile_step=5)

    rect(im, 10, y_eave, 117, y_base, CRM_HI, outline=OUT)
    draw_eave_shadow(im, 10, 117, y_eave, 3)

    # Sloped striped café awning projecting out from wall
    for i, ax in enumerate(range(12, 116, 8)):
        col = ORG_MD if i % 2 == 0 else CRM_HI
        rect(im, ax, y_eave + 3, ax + 7, y_eave + 11, col, outline=OUT)

    draw_window(im, 16, 65, 26, 14, TER_DK)
    draw_window(im, 86, 65, 26, 14, TER_DK)
    rect(im, 16, 79, 42, 82, GLD_DK, outline=OUT)
    rect(im, 86, 79, 112, 82, GLD_DK, outline=OUT)
    draw_glass_lobby(im, 64, 65, y_base, half_w=13)

    im.save(os.path.join(BLDG_DIR, "bldg_kantin.png"))
    return im


# =====================================================================
# 10. BANK KAMPUS (96x96) — Deep 3/4 Charcoal Roof + Navy-Gold Fascia!
# =====================================================================
def make_bank() -> Image.Image:
    im = Image.new("RGBA", (96, 96), T)
    y_eave = 46
    y_base = 88
    draw_ground_shadow(im, 8, 87, y_base, y_eave)

    draw_34_hip_roof(im, 6, 6, 89, y_eave, CHR_TOP, CHR_HI, CHR_MD, CHR_DK, ridge_dx=16, ridge_y_ratio=0.42, tile_step=5)

    rect(im, 10, y_eave, 85, y_base, WHT_MD, outline=OUT)
    rect(im, 10, y_eave, 85, y_eave + 10, (28, 48, 88, 255), outline=OUT)
    rect(im, 28, y_eave + 3, 67, y_eave + 7, GLD_HI)
    draw_candi_plinth(im, 10, 76, 85, y_base)

    draw_window(im, 16, 60, 18, 14, GRY_DK)
    draw_window(im, 62, 60, 18, 14, GRY_DK)
    draw_glass_lobby(im, 48, 62, y_base, half_w=10)

    im.save(os.path.join(BLDG_DIR, "bldg_bank.png"))
    return im


# =====================================================================
# 11. TEMPAT DOA / MASJID — RECOVER (128x112) — 3/4 Top-Down Terrace + Emerald Dome!
# =====================================================================
def make_masjid() -> Image.Image:
    im = Image.new("RGBA", (128, 112), T)
    d = ImageDraw.Draw(im)
    y_eave = 60
    y_base = 104
    draw_ground_shadow(im, 10, 117, y_base, y_eave)

    # Deep 3/4 top-down emerald terraced roof deck + corner mini-turrets!
    draw_34_hip_roof(im, 10, 18, 117, y_eave, EMR_TOP, EMR_HI, EMR_MD, EMR_DK, ridge_dx=22, ridge_y_ratio=0.40, tile_step=5)
    # 3/4 Top-down bulbous Emerald Dome sitting atop roof center (elliptical top-down base!)
    d.ellipse([38, 14, 89, 54], fill=EMR_MD, outline=OUT)
    d.ellipse([42, 16, 76, 42], fill=EMR_HI)
    d.ellipse([48, 20, 62, 30], fill=(154, 242, 202, 255))
    # Gold ring base & crescent spire
    d.arc([38, 30, 89, 54], 15, 165, fill=GLD_HI, width=2)
    rect(im, 63, 4, 64, 14, GLD_HI)
    px(im, 62, 6, GLD_HI); px(im, 65, 6, GLD_HI)

    # Foreshortened White Sanctuary Facade (y=60..104)
    rect(im, 14, y_eave, 113, y_base, WHT_HI, outline=OUT)
    rect(im, 14, y_eave, 113, y_eave + 4, GLD_MD, outline=OUT)
    draw_eave_shadow(im, 14, 113, y_eave + 4, 3)

    for ax in (24, 90):
        d.pieslice([ax, 70, ax + 14, 82], 180, 360, fill=GLS_MD, outline=EMR_DK)
        rect(im, ax, 76, ax + 14, 92, GLS_MD, outline=EMR_DK)
        px(im, ax + 4, 78, GLS_HI)

    d.pieslice([49, 68, 78, 92], 180, 360, fill=EMR_DK, outline=GLD_MD)
    draw_glass_lobby(im, 64, 78, y_base, half_w=13)

    im.save(os.path.join(BLDG_DIR, "bldg_masjid.png"))
    return im


# =====================================================================
# 12. POS MASUK — SPAWN GATEHOUSE (96x80) — 3/4 Top-Down Maroon Roof + Boom Gate!
# =====================================================================
def make_pos_masuk() -> Image.Image:
    im = Image.new("RGBA", (96, 80), T)
    y_eave = 42
    y_base = 72
    draw_ground_shadow(im, 8, 87, y_base, y_eave)

    draw_34_hip_roof(im, 6, 6, 70, y_eave, MRN_TOP, MRN_HI, MRN_MD, MRN_DK, ridge_dx=14, ridge_y_ratio=0.42, tile_step=5)
    rect(im, 12, y_eave, 64, y_base, WHT_HI, outline=OUT)
    draw_eave_shadow(im, 12, 64, y_eave, 3)
    draw_candi_plinth(im, 12, 62, 64, y_base)
    draw_window(im, 17, 48, 20, 12, GRY_DK)
    draw_glass_lobby(im, 50, 50, y_base, half_w=8)

    # Gate barrier box & striped boom arm
    rect(im, 72, 52, 80, y_base, GLD_MD, outline=OUT)
    for i, bx in enumerate(range(74, 94, 4)):
        col = RED_BATIK if i % 2 == 0 else WHT_HI
        rect(im, bx, 56, bx + 3, 59, col, outline=OUT)

    im.save(os.path.join(BLDG_DIR, "bldg_pos_masuk.png"))
    return im


# =====================================================================
# 13. CAMPUS GROUND, ASPHALT ROAD, PAVING & PEDESTRIAN TILESET (128x128, 16x16)
# =====================================================================
def make_campus_tileset() -> Image.Image:
    sheet = Image.new("RGBA", (128, 128), T)

    def put(cx: int, cy: int, tile: Image.Image) -> None:
        sheet.paste(tile, (cx * 16, cy * 16))

    t = Image.new("RGBA", (16, 16), (92, 166, 78, 255))
    for gx, gy in [(2, 3), (9, 5), (5, 11), (12, 12), (7, 2)]:
        px(t, gx, gy, (124, 196, 98, 255))
        px(t, gx, gy + 1, (68, 136, 60, 255))
    put(0, 0, t)

    t1 = t.copy()
    for fx, fy, fc in [(5, 5, GLD_HI), (11, 10, WHT_HI)]:
        px(t1, fx, fy, ORG_MD)
        px(t1, fx - 1, fy, fc); px(t1, fx + 1, fy, fc); px(t1, fx, fy - 1, fc); px(t1, fx, fy + 1, fc)
    put(1, 0, t1)

    asp = Image.new("RGBA", (16, 16), (48, 54, 68, 255))
    for sx, sy in [(2, 4), (10, 2), (6, 11), (13, 9), (4, 14)]:
        px(asp, sx, sy, (62, 68, 84, 255))
        px(asp, (sx + 3) % 16, (sy + 5) % 16, (38, 44, 56, 255))
    put(2, 0, asp)

    t = asp.copy(); rect(t, 2, 7, 11, 8, (238, 242, 248, 255)); put(3, 0, t)
    t = asp.copy(); rect(t, 7, 2, 8, 11, (238, 242, 248, 255)); put(4, 0, t)

    t = asp.copy()
    rect(t, 0, 0, 7, 2, WHT_HI); rect(t, 8, 0, 15, 2, (26, 30, 40, 255)); rect(t, 0, 3, 15, 3, (32, 36, 46, 255))
    put(5, 0, t)

    pav = Image.new("RGBA", (16, 16), (136, 140, 150, 255))
    for row in range(0, 16, 4):
        off = 4 if (row // 4) % 2 else 0
        for x in range(-4 + off, 16, 8):
            x0, x1 = max(0, x + 1), min(15, x + 7)
            rect(pav, x0, row + 1, x1, row + 3, (176, 180, 190, 255))
            rect(pav, x0, row + 1, x1, row + 1, (198, 202, 212, 255))
    put(6, 0, pav)

    t = pav.copy(); rect(t, 0, 7, 15, 8, (236, 240, 246, 255)); put(7, 0, t)

    t = Image.new("RGBA", (16, 16), (72, 162, 108, 255))
    for x0, y0, x1, y1 in [(1, 1, 6, 6), (8, 1, 14, 6), (1, 8, 7, 14), (9, 8, 14, 14)]:
        rect(t, x0, y0, x1, y1, (116, 206, 146, 255)); rect(t, x0, y0, x1, y0, (158, 232, 178, 255))
    put(0, 1, t)

    t = Image.new("RGBA", (16, 16), (76, 182, 104, 255))
    rect(t, 0, 0, 15, 7, (88, 196, 114, 255))
    px(t, 3, 3, (132, 224, 148, 255)); px(t, 12, 11, (132, 224, 148, 255))
    put(1, 1, t)

    t = Image.new("RGBA", (16, 16), (168, 138, 102, 255))
    for x0, y0, x1, y1 in [(1, 1, 7, 7), (9, 1, 14, 7), (1, 9, 7, 14), (9, 9, 14, 14)]:
        rect(t, x0, y0, x1, y1, (216, 188, 146, 255)); rect(t, x0, y0, x1, y0, (238, 214, 176, 255))
    put(2, 1, t)

    t = Image.new("RGBA", (16, 16), (92, 166, 78, 255))
    rect(t, 1, 2, 14, 13, (96, 64, 40, 255), outline=(146, 136, 122, 255))
    for fx, fy, fc in [(4, 5, GLD_HI), (10, 5, RED_BATIK), (7, 9, ORG_MD), (12, 10, GLD_HI), (3, 10, RED_BATIK)]:
        rect(t, fx - 1, fy - 1, fx + 1, fy, fc)
    put(3, 1, t)

    t = Image.new("RGBA", (16, 16), (26, 74, 42, 255))
    rect(t, 1, 1, 14, 13, (46, 126, 62, 255)); rect(t, 2, 2, 13, 8, (78, 170, 80, 255))
    for hx, hy in [(3, 3), (8, 2), (11, 5)]:
        rect(t, hx, hy, hx + 1, hy, (124, 212, 102, 255))
    put(4, 1, t)

    t = Image.new("RGBA", (16, 16), (82, 92, 110, 255))
    for x0, y0, x1, y1 in [(1, 1, 6, 6), (8, 1, 14, 6), (0, 8, 4, 14), (6, 8, 12, 14)]:
        rect(t, x0, y0, x1, y1, (112, 122, 142, 255)); rect(t, x0, y0, x1, y0, (140, 152, 174, 255))
    put(5, 1, t)

    t = Image.new("RGBA", (16, 16), (44, 50, 64, 255))
    rect(t, 0, 2, 15, 13, (88, 96, 114, 255)); rect(t, 0, 2, 15, 4, (148, 156, 174, 255)); rect(t, 0, 13, 15, 15, (32, 36, 48, 255))
    put(6, 1, t)

    t = Image.new("RGBA", (16, 16), (168, 158, 140, 255))
    rect(t, 1, 1, 14, 14, (212, 202, 182, 255)); rect(t, 2, 2, 13, 13, (212, 202, 182, 255), outline=GLD_MD)
    rect(t, 6, 6, 9, 9, (34, 56, 96, 255)); rect(t, 7, 7, 8, 8, GLD_HI)
    put(7, 1, t)

    sheet.save(TILE_PATH)
    return sheet


def main() -> None:
    bldgs = [
        ("GKU Suparsono (15)", make_gku()),
        ("Rektorat / Guild (16)", make_rektorat()),
        ("Fakultas Ekonomi (7)", make_ekonomi()),
        ("Gedung Teknik 3 (13)", make_teknik_3()),
        ("Gedung Teknik 1 (11)", make_teknik_1()),
        ("Gedung Teknik 2 (12)", make_teknik_2()),
        ("Gedung FKIP (8-10)", make_fkip()),
        ("Perpustakaan (14)", make_perpus()),
        ("Kantin / Shop (17)", make_kantin()),
        ("Bank Kampus (18)", make_bank()),
        ("Tempat Doa / Masjid (21)", make_masjid()),
        ("Pos Masuk (6)", make_pos_masuk()),
    ]
    tiles = make_campus_tileset()

    sheet = Image.new("RGBA", (1180, 1220), (24, 32, 46, 255))
    ds = ImageDraw.Draw(sheet)

    x, y, row_h = 20, 20, 0
    for label, im in bldgs:
        sc = im.resize((im.width * 2, im.height * 2), Image.NEAREST)
        if x + sc.width > 1160:
            x = 20
            y += row_h + 26
            row_h = 0
        sheet.alpha_composite(sc, (x, y))
        ds.text((x, y + sc.height + 4), label, fill=(255, 232, 132, 255))
        x += sc.width + 20
        row_h = max(row_h, sc.height)

    ts_sc = tiles.resize((256, 256), Image.NEAREST)
    sheet.alpha_composite(ts_sc, (820, 940))
    ds.text((820, 1198), "campus_tileset.png (128x128 @2x)", fill=(168, 224, 255, 255))

    sheet.save(PREVIEW_PATH)
    print(f"[OK] Regenerated 12 buildings in 3/4 top-down RPG POV. Preview: {PREVIEW_PATH}")


if __name__ == "__main__":
    main()
