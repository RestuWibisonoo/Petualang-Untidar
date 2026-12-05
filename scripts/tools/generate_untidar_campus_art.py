#!/usr/bin/env python3
"""
generate_untidar_campus_art.py
Generates 12 iconic 16-bit pixel-art front-facing (South) building sprites faithfully modeled
after real Universitas Tidar (UNTIDAR) Magelang campus architecture, plus a cohesive 128x128
campus ground/road/parking/pedestrian tileset (assets/tilesets/campus_tileset.png).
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

# Shared Untidar Architectural Palette (drawn directly from the 10 campus reference photos)
T = (0, 0, 0, 0)
OUT = (22, 26, 38, 255)
SHD = (16, 22, 34, 88)

# Walls & Stone
WHT_HI = (246, 248, 252, 255)
WHT_MD = (224, 230, 240, 255)
WHT_SD = (188, 198, 214, 255)

CRM_HI = (246, 238, 216, 255)
CRM_MD = (226, 214, 184, 255)
CRM_SD = (188, 174, 142, 255)

GRY_HI = (176, 186, 200, 255)
GRY_MD = (132, 142, 158, 255)
GRY_DK = (84, 94, 110, 255)

CANDI_HI = (94, 96, 104, 255)   # Batu Candi dark volcanic stone base (FE & GKU)
CANDI_MD = (64, 66, 74, 255)
CANDI_DK = (42, 44, 52, 255)

# Untidar Signature Accents (Gold/Yellow, Batik Orange, Crimson)
GLD_HI = (255, 224, 96, 255)
GLD_MD = (234, 174, 38, 255)
GLD_DK = (176, 118, 20, 255)

ORG_MD = (228, 124, 34, 255)
RED_BATIK = (198, 52, 46, 255)

# Roofs
MRN_HI = (168, 58, 54, 255)     # Javanese Maroon Joglo/Limasan (GKU, FKIP, Teknik 1)
MRN_MD = (132, 40, 38, 255)
MRN_DK = (88, 24, 26, 255)

CHR_HI = (78, 86, 102, 255)     # Dark Charcoal Hip Roof (Rektorat)
CHR_MD = (52, 58, 72, 255)
CHR_DK = (34, 38, 50, 255)

SLV_HI = (218, 226, 238, 255)   # Silver-Grey Modern Hip Roof (Ekonomi, Teknik 3)
SLV_MD = (174, 184, 202, 255)
SLV_DK = (124, 134, 154, 255)

TER_HI = (196, 98, 62, 255)     # Warm Terracotta Tile Roof (Kantin, Pos Masuk)
TER_MD = (158, 70, 44, 255)
TER_DK = (112, 46, 28, 255)

EMR_HI = (72, 202, 152, 255)    # Emerald Mosque Dome (Tempat Doa)
EMR_MD = (34, 156, 112, 255)
EMR_DK = (18, 104, 74, 255)

# Glass & Doors
GLS_HI = (174, 224, 248, 255)
GLS_MD = (96, 158, 204, 255)
GLS_DK = (48, 86, 126, 255)
DOOR_BG = (32, 42, 60, 255)


def rect(im: Image.Image, x0: int, y0: int, x1: int, y1: int, c: tuple, outline: tuple | None = None) -> None:
    d = ImageDraw.Draw(im)
    d.rectangle([x0, y0, x1, y1], fill=c, outline=outline)


def px(im: Image.Image, x: int, y: int, c: tuple) -> None:
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), c)


def draw_window(im: Image.Image, x: int, y: int, w: int, h: int, frame: tuple = GRY_DK) -> None:
    rect(im, x, y, x + w - 1, y + h - 1, GLS_DK, outline=frame)
    rect(im, x + 1, y + 1, x + w - 2, y + h - 2, GLS_MD)
    # Specular glass reflection streak
    if w >= 5 and h >= 5:
        px(im, x + 2, y + 2, GLS_HI)
        px(im, x + 3, y + 2, GLS_HI)
        px(im, x + 2, y + 3, GLS_HI)
    # Mullion cross if tall/wide
    if w >= 8:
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


def draw_hip_roof(im: Image.Image, x0: int, y0: int, x1: int, y1: int, hi: tuple, md: tuple, dk: tuple, ridge_inset: int = 18) -> None:
    d = ImageDraw.Draw(im)
    w = x1 - x0
    ri = min(ridge_inset, w // 3)
    ym = (y0 + y1) // 2
    # Main roof silhouette
    d.polygon([(x0 + ri, y0), (x1 - ri, y0), (x1, y1), (x0, y1)], fill=md, outline=OUT)
    # Upper slope highlight
    d.polygon([(x0 + ri + 1, y0 + 1), (x1 - ri - 1, y0 + 1), (x1 - 4, ym), (x0 + 4, ym)], fill=hi)
    # Bottom eaves shadow
    rect(im, x0 + 1, y1 - 4, x1 - 1, y1 - 1, dk)
    # Subtle horizontal tile lines
    for ry in range(y0 + 5, y1 - 4, 5):
        t = (ry - y0) / max(1, y1 - y0)
        lx = int(x0 + ri * (1.0 - t)) + 2
        rx = int(x1 - ri * (1.0 - t)) - 2
        d.line([(lx, ry), (rx, ry)], fill=dk)
    # Ridge highlight
    d.line([(x0 + ri, y0 + 1), (x1 - ri, y0 + 1)], fill=WHT_HI if hi == SLV_HI else hi)


def draw_ground_shadow(im: Image.Image, x0: int, x1: int, y_base: int) -> None:
    rect(im, x0 - 3, y_base - 4, x1 + 3, y_base + 2, SHD)


def draw_candi_plinth(im: Image.Image, x0: int, y0: int, x1: int, y1: int) -> None:
    rect(im, x0, y0, x1, y1, CANDI_MD, outline=OUT)
    for y in range(y0 + 2, y1, 3):
        for x in range(x0 + 2, x1 - 1, 5):
            off = 2 if (y % 6 == 0) else 0
            px(im, x + off, y, CANDI_HI)
            px(im, x + off + 1, y + 1, CANDI_DK)


def draw_glass_lobby(im: Image.Image, cx: int, y_top: int, y_bot: int, half_w: int = 18) -> None:
    # Wide modern glass entrance + canopy + steps
    rect(im, cx - half_w, y_top, cx + half_w, y_bot, DOOR_BG, outline=OUT)
    rect(im, cx - half_w + 2, y_top + 2, cx - 2, y_bot - 1, GLS_DK)
    rect(im, cx + 2, y_top + 2, cx + half_w - 2, y_bot - 1, GLS_DK)
    rect(im, cx - 1, y_top + 2, cx + 1, y_bot - 1, GRY_HI)
    # Specular strips
    for dx in (-half_w + 4, 4):
        rect(im, cx + dx, y_top + 3, cx + dx + 2, y_bot - 4, GLS_MD)
    # Steps below door
    rect(im, cx - half_w - 2, y_bot + 1, cx + half_w + 2, y_bot + 3, GRY_HI, outline=OUT)
    rect(im, cx - half_w - 4, y_bot + 3, cx + half_w + 4, y_bot + 5, WHT_SD, outline=OUT)


# =====================================================================
# 1. GKU dr. H. R. SUPARSONO (176x152) — Photo 1 & Photo 10
# Iconic maroon Joglo tajug peak roof + 4 yellow-red batik panels + stone plinth!
# =====================================================================
def make_gku() -> Image.Image:
    im = Image.new("RGBA", (176, 152), T)
    d = ImageDraw.Draw(im)
    draw_ground_shadow(im, 8, 167, 146)

    # Lower maroon Joglo tiered eaves
    d.polygon([(22, 34), (153, 34), (168, 60), (7, 60)], fill=MRN_MD, outline=OUT)
    d.polygon([(26, 36), (149, 36), (160, 48), (15, 48)], fill=MRN_HI)
    rect(im, 9, 55, 166, 59, MRN_DK)
    # Iconic sharp central Javanese Tajug peak!
    d.polygon([(88, 4), (120, 42), (56, 42)], fill=MRN_MD, outline=OUT)
    d.polygon([(88, 6), (88, 40), (60, 40)], fill=MRN_HI)
    d.polygon([(88, 6), (116, 40), (88, 40)], fill=MRN_DK)
    px(im, 88, 3, GLD_HI)

    # Main white architectural facade (y=60..142)
    rect(im, 10, 60, 165, 142, WHT_MD, outline=OUT)
    rect(im, 11, 61, 164, 66, WHT_HI)

    # Clerestory small windows under roof sign band
    for wx in range(44, 132, 8):
        rect(im, wx, 67, wx + 4, 71, GRY_DK)

    # Left & right glass curtain wings + gold awnings (matching Photo 1!)
    for wx0 in (16, 136):
        draw_window(im, wx0, 74, 24, 34, GRY_HI)
        # Yellow trim overhang above ground windows
        rect(im, wx0 - 4, 112, wx0 + 26, 115, GLD_MD, outline=OUT)
        draw_window(im, wx0, 116, 24, 22, GRY_MD)

    # Iconic 4 Yellow-Red Kawung Batik Panels framed in grey concrete (x=42..133, y=73..108)
    rect(im, 42, 73, 133, 108, GRY_MD, outline=OUT)
    for i in range(4):
        bx0 = 46 + i * 21
        draw_batik_panel(im, bx0, 77, bx0 + 17, 103, GLD_HI, RED_BATIK, OUT)

    # Dark batu candi flanking ground piers
    draw_candi_plinth(im, 42, 108, 54, 142)
    draw_candi_plinth(im, 121, 108, 133, 142)

    # Sleek grey entrance canopy + wide glass lobby
    rect(im, 54, 106, 121, 113, GRY_HI, outline=OUT)
    rect(im, 56, 111, 119, 113, GRY_DK)
    draw_glass_lobby(im, 88, 114, 142, half_w=24)

    im.save(os.path.join(BLDG_DIR, "bldg_gku_suparsono.png"))
    return im


# =====================================================================
# 2. GEDUNG REKTORAT — RUANG GUILD (176x136) — Photo 2
# Dark charcoal hip roof + light grey floors + bright yellow vertical fins + blue glass atrium + portico!
# =====================================================================
def make_rektorat() -> Image.Image:
    im = Image.new("RGBA", (176, 136), T)
    draw_ground_shadow(im, 10, 165, 130)

    # Dark charcoal pyramidal hip roof
    draw_hip_roof(im, 34, 6, 141, 34, CHR_HI, CHR_MD, CHR_DK, ridge_inset=22)
    # Upper cream attic band
    rect(im, 34, 34, 141, 44, CRM_MD, outline=OUT)
    for wx in range(40, 134, 10):
        rect(im, wx, 37, wx + 5, 41, GRY_DK)

    # Grand light-grey concrete main body (y=44..126)
    rect(im, 14, 44, 161, 126, GRY_HI, outline=OUT)
    # Horizontal concrete sun-shades / balconies on left & right wings (Photo 2!)
    for fy in range(52, 116, 14):
        rect(im, 14, fy, 46, fy + 3, WHT_HI)
        rect(im, 14, fy + 4, 46, fy + 6, GRY_DK)
        rect(im, 129, fy, 161, fy + 3, WHT_HI)
        rect(im, 129, fy + 4, 161, fy + 6, GRY_DK)
        draw_window(im, 20, fy + 6, 20, 7, GRY_DK)
        draw_window(im, 135, fy + 6, 20, 7, GRY_DK)

    # Signature vertical yellow fins on left & right of center atrium!
    for fx in (46, 54, 62, 108, 116, 124):
        rect(im, fx, 46, fx + 5, 116, GLD_MD, outline=GLD_DK)
        rect(im, fx + 1, 47, fx + 2, 115, GLD_HI)

    # Tall reflective sky-blue glass central atrium (x=68..107, y=46..102)
    rect(im, 68, 46, 107, 102, GLS_MD, outline=OUT)
    rect(im, 71, 48, 82, 98, GLS_HI)
    rect(im, 93, 48, 104, 98, GLS_HI)
    rect(im, 83, 48, 92, 98, GLS_DK)
    for gy in range(56, 98, 10):
        rect(im, 69, gy, 106, gy, GRY_HI)

    # Grand Front Portico + twin tall pillars + steps
    rect(im, 62, 86, 113, 94, WHT_HI, outline=OUT)
    rect(im, 64, 92, 111, 94, GRY_MD)
    rect(im, 69, 94, 75, 126, WHT_MD, outline=OUT)
    rect(im, 100, 94, 106, 126, WHT_MD, outline=OUT)
    draw_glass_lobby(im, 88, 96, 126, half_w=11)

    # Gold "REKTORAT" plaque accent on canopy
    rect(im, 74, 88, 101, 91, GLD_MD)

    im.save(os.path.join(BLDG_DIR, "bldg_rektorat.png"))
    return im


# =====================================================================
# 3. GEDUNG FAKULTAS EKONOMI — GEDUNG A.01 (160x116) — Photo 4, 8, 9, 10
# Silver-grey hip roof + dark slate/white facade + bold gold pillars + white batik screens + batu candi!
# =====================================================================
def make_ekonomi() -> Image.Image:
    im = Image.new("RGBA", (160, 116), T)
    draw_ground_shadow(im, 8, 151, 110)

    # Silver-grey modern hip roof
    draw_hip_roof(im, 8, 6, 151, 34, SLV_HI, SLV_MD, SLV_DK, ridge_inset=22)

    # Main white & slate-grey body
    rect(im, 10, 34, 149, 108, WHT_MD, outline=OUT)
    # Dark volcanic stone ground floor (batu candi)
    draw_candi_plinth(im, 10, 86, 149, 108)

    # Bold vertical ochre-gold pillars (signature FE look from Photos 4 & 9!)
    for px0 in (12, 34, 120, 142):
        rect(im, px0, 35, px0 + 6, 86, GLD_MD, outline=GLD_DK)
        rect(im, px0 + 1, 36, px0 + 2, 85, GLD_HI)

    # Side windows (grey bays between gold pillars)
    for fy in (40, 56, 72):
        draw_window(im, 20, fy, 12, 10, GRY_DK)
        draw_window(im, 128, fy, 12, 10, GRY_DK)

    # Signature dark-grey framed white batik bays (left & right of center)
    rect(im, 42, 38, 62, 84, GRY_DK, outline=OUT)
    draw_batik_panel(im, 45, 42, 59, 80, WHT_HI, GRY_MD, GRY_DK)
    rect(im, 97, 38, 117, 84, GRY_DK, outline=OUT)
    draw_batik_panel(im, 100, 42, 114, 80, WHT_HI, GRY_MD, GRY_DK)

    # Huge central orange-gold framed white batik screen (Photos 4 & 9!)
    rect(im, 64, 42, 95, 78, ORG_MD, outline=OUT)
    draw_batik_panel(im, 68, 46, 91, 74, WHT_HI, GLD_MD, GRY_MD)

    # Gold "FE" nameplate on stone plinth + entrance lobby
    rect(im, 18, 91, 44, 95, GLD_HI)
    draw_glass_lobby(im, 80, 84, 108, half_w=16)

    im.save(os.path.join(BLDG_DIR, "bldg_ekonomi.png"))
    return im


# =====================================================================
# 4. GEDUNG TEKNIK 3 (192x128) — Photo 3 & Photo 10 (center-right)
# Bright silver-white roof + slate-grey & olive-cream modern wings + orange-gold batik screen!
# =====================================================================
def make_teknik_3() -> Image.Image:
    im = Image.new("RGBA", (192, 128), T)
    draw_ground_shadow(im, 8, 183, 122)

    draw_hip_roof(im, 8, 6, 183, 36, WHT_HI, SLV_MD, SLV_DK, ridge_inset=26)

    # Main modern facade (left olive-khaki wing + center slate + right orange-gold lattice wing)
    rect(im, 10, 36, 181, 118, GRY_MD, outline=OUT)
    # Left warm khaki/olive concrete block (Photo 3!)
    rect(im, 10, 36, 68, 118, (186, 178, 134, 255), outline=OUT)
    for fy in (44, 64, 84):
        draw_window(im, 16, fy, 20, 14, WHT_HI)
        draw_window(im, 42, fy, 20, 14, WHT_HI)

    # Center modern glass atrium + sleek grey canopy
    rect(im, 68, 36, 122, 118, WHT_MD, outline=OUT)
    draw_window(im, 74, 42, 42, 42, WHT_HI)
    rect(im, 70, 86, 120, 92, GRY_DK, outline=OUT)
    draw_glass_lobby(im, 95, 92, 118, half_w=18)

    # Right wing: iconic orange-gold geometric lattice screen (Photo 10 center-right!)
    rect(im, 122, 36, 181, 118, GRY_DK, outline=OUT)
    rect(im, 126, 44, 177, 104, ORG_MD, outline=OUT)
    draw_batik_panel(im, 130, 48, 173, 100, GLD_MD, ORG_MD, (112, 54, 16, 255))
    draw_candi_plinth(im, 122, 106, 181, 118)

    im.save(os.path.join(BLDG_DIR, "bldg_teknik_3.png"))
    return im


# =====================================================================
# 5. GEDUNG TEKNIK 1 (128x136) — Photo 6
# Maroon hip roof + bright Untidar yellow walls + white louvers + golden batik center!
# =====================================================================
def make_teknik_1() -> Image.Image:
    im = Image.new("RGBA", (128, 136), T)
    draw_ground_shadow(im, 8, 119, 130)

    draw_hip_roof(im, 8, 6, 119, 38, MRN_HI, MRN_MD, MRN_DK, ridge_inset=20)
    rect(im, 10, 38, 117, 128, GLD_HI, outline=OUT)
    rect(im, 10, 38, 117, 44, WHT_HI, outline=OUT)  # White cornice band

    # White horizontal louver wings (Photo 6!)
    for lx in (14, 92):
        rect(im, lx, 48, lx + 20, 108, WHT_MD, outline=GRY_MD)
        for ly in range(51, 106, 4):
            rect(im, lx + 1, ly, lx + 19, ly, GRY_HI)

    # Central orange-yellow batik screen + dark lobby portal
    draw_batik_panel(im, 38, 46, 89, 98, GLD_HI, ORG_MD, RED_BATIK)
    rect(im, 44, 98, 83, 104, GRY_HI, outline=OUT)
    draw_glass_lobby(im, 64, 104, 128, half_w=16)

    im.save(os.path.join(BLDG_DIR, "bldg_teknik_1.png"))
    return im


# =====================================================================
# 6. GEDUNG TEKNIK 2 (176x120) — Modern Engineering Hall (Photos 3 & 6 hybrid)
# Slate-silver roof + crisp white/grey labs + Untidar gold pillars + workshop glass lobby
# =====================================================================
def make_teknik_2() -> Image.Image:
    im = Image.new("RGBA", (176, 120), T)
    draw_ground_shadow(im, 8, 167, 114)

    draw_hip_roof(im, 8, 6, 167, 34, SLV_HI, SLV_MD, SLV_DK, ridge_inset=22)
    rect(im, 10, 34, 165, 110, WHT_MD, outline=OUT)
    draw_candi_plinth(im, 10, 92, 165, 110)

    # Maroon-red horizontal lab stripe + gold columns
    rect(im, 11, 35, 164, 41, MRN_MD)
    for cx in (14, 54, 116, 156):
        rect(im, cx, 41, cx + 6, 92, GLD_MD, outline=GLD_DK)

    for fy in (46, 66):
        draw_window(im, 24, fy, 24, 14, GRY_DK)
        draw_window(im, 126, fy, 24, 14, GRY_DK)
    draw_window(im, 66, 46, 44, 34, GRY_DK)

    rect(im, 64, 84, 111, 90, GRY_HI, outline=OUT)
    draw_glass_lobby(im, 88, 90, 110, half_w=18)

    im.save(os.path.join(BLDG_DIR, "bldg_teknik_2.png"))
    return im


# =====================================================================
# 7. GEDUNG FKIP (160x112) — Photo 5
# Grand maroon pyramidal center roof + symmetric white multi-story wings + dark glass canopy portico!
# =====================================================================
def make_fkip() -> Image.Image:
    im = Image.new("RGBA", (160, 112), T)
    draw_ground_shadow(im, 8, 151, 106)

    # Symmetric side roofs + tall central maroon pyramidal hip roof (Photo 5!)
    draw_hip_roof(im, 10, 22, 48, 42, MRN_HI, MRN_MD, MRN_DK, ridge_inset=8)
    draw_hip_roof(im, 111, 22, 149, 42, MRN_HI, MRN_MD, MRN_DK, ridge_inset=8)
    draw_hip_roof(im, 42, 4, 117, 38, MRN_HI, MRN_MD, MRN_DK, ridge_inset=18)

    # Crisp white wings + central facade
    rect(im, 10, 42, 149, 104, WHT_HI, outline=OUT)
    rect(im, 44, 38, 115, 104, WHT_MD, outline=OUT)

    # Wing horizontal louvered balconies
    for fy in (50, 70):
        draw_window(im, 16, fy, 24, 12, GRY_MD)
        draw_window(im, 119, fy, 24, 12, GRY_MD)
    # Center upper windows
    for wx in (54, 74, 94):
        draw_window(im, wx, 46, 12, 14, GRY_DK)

    # Iconic dark-glass modern canopy portico (Photo 5!)
    rect(im, 50, 74, 109, 82, CHR_MD, outline=OUT)
    for sx in range(54, 106, 8):
        rect(im, sx, 76, sx + 4, 79, GLS_MD)
    rect(im, 54, 82, 58, 104, WHT_HI, outline=OUT)
    rect(im, 101, 82, 105, 104, WHT_HI, outline=OUT)
    draw_glass_lobby(im, 80, 82, 104, half_w=16)

    im.save(os.path.join(BLDG_DIR, "bldg_fkip.png"))
    return im


# =====================================================================
# 8. PERPUSTAKAAN UNTIDAR (144x104) — Photo 7
# Warm cream stucco + natural grey slate stone columns + iconic arched glass window & canopy!
# =====================================================================
def make_perpus() -> Image.Image:
    im = Image.new("RGBA", (144, 104), T)
    draw_ground_shadow(im, 8, 135, 98)

    draw_hip_roof(im, 8, 6, 135, 30, CHR_HI, CHR_MD, CHR_DK, ridge_inset=18)
    rect(im, 10, 30, 133, 96, CRM_HI, outline=OUT)

    # Tall glass curtain on left & right + natural slate stone pillars (Photo 7!)
    draw_window(im, 16, 38, 22, 50, GRY_DK)
    draw_window(im, 106, 38, 22, 50, GRY_DK)
    draw_candi_plinth(im, 40, 38, 49, 96)
    draw_candi_plinth(im, 94, 38, 103, 96)

    # Center projecting cream gable with iconic arched glass window (Photo 7!)
    rect(im, 49, 32, 94, 96, CRM_MD, outline=OUT)
    d = ImageDraw.Draw(im)
    d.pieslice([57, 38, 86, 68], 180, 360, fill=GLS_MD, outline=OUT)
    rect(im, 57, 52, 86, 66, GLS_MD, outline=OUT)
    px(im, 64, 48, GLS_HI); px(im, 65, 48, GLS_HI)

    # Modern wide concrete canopy + steps
    rect(im, 46, 66, 97, 72, CRM_HI, outline=OUT)
    draw_glass_lobby(im, 72, 72, 96, half_w=14)

    im.save(os.path.join(BLDG_DIR, "bldg_perpus.png"))
    return im


# =====================================================================
# 9. KANTIN KAMPUS — SHOP (128x96) — Photo 10 foreground limasan style
# Warm terracotta Javanese tiled roof + cozy food-stall awning + wooden counters!
# =====================================================================
def make_kantin() -> Image.Image:
    im = Image.new("RGBA", (128, 96), T)
    draw_ground_shadow(im, 8, 119, 90)

    draw_hip_roof(im, 6, 8, 121, 42, TER_HI, TER_MD, TER_DK, ridge_inset=22)
    rect(im, 10, 42, 117, 88, CRM_HI, outline=OUT)

    # Striped warm shop awning (orange & cream)
    for i, ax in enumerate(range(12, 116, 8)):
        col = ORG_MD if i % 2 == 0 else CRM_HI
        rect(im, ax, 44, ax + 7, 52, col, outline=OUT)

    # Cozy warm lit cafe windows & wooden serving counter
    draw_window(im, 16, 58, 28, 18, TER_DK)
    draw_window(im, 84, 58, 28, 18, TER_DK)
    rect(im, 16, 76, 44, 80, GLD_DK, outline=OUT)
    rect(im, 84, 76, 112, 80, GLD_DK, outline=OUT)
    draw_glass_lobby(im, 64, 58, 88, half_w=14)

    im.save(os.path.join(BLDG_DIR, "bldg_kantin.png"))
    return im


# =====================================================================
# 10. BANK KAMPUS (96x96) — Modern navy-gold & stone bank facade
# =====================================================================
def make_bank() -> Image.Image:
    im = Image.new("RGBA", (96, 96), T)
    draw_ground_shadow(im, 8, 87, 90)

    draw_hip_roof(im, 8, 8, 87, 30, CHR_HI, CHR_MD, CHR_DK, ridge_inset=14)
    rect(im, 10, 30, 85, 88, WHT_MD, outline=OUT)
    # Navy & gold bank fascia banner
    rect(im, 10, 30, 85, 42, (28, 48, 88, 255), outline=OUT)
    rect(im, 28, 34, 67, 38, GLD_HI)
    draw_candi_plinth(im, 10, 74, 85, 88)

    # ATM & bank teller windows
    draw_window(im, 16, 48, 18, 20, GRY_DK)
    draw_window(im, 62, 48, 18, 20, GRY_DK)
    draw_glass_lobby(im, 48, 52, 88, half_w=10)

    im.save(os.path.join(BLDG_DIR, "bldg_bank.png"))
    return im


# =====================================================================
# 11. TEMPAT DOA / MASJID — RECOVER (128x112)
# Iconic emerald-and-gold dome over crisp white prayer hall with Islamic arched windows!
# =====================================================================
def make_masjid() -> Image.Image:
    im = Image.new("RGBA", (128, 112), T)
    d = ImageDraw.Draw(im)
    draw_ground_shadow(im, 10, 117, 106)

    # Lower emerald-trimmed flat/pyramidal base roof
    draw_hip_roof(im, 12, 34, 115, 52, EMR_HI, EMR_MD, EMR_DK, ridge_inset=16)
    # Central Emerald Dome + Golden Crescent Spire
    d.pieslice([40, 10, 87, 56], 180, 360, fill=EMR_MD, outline=OUT)
    d.pieslice([44, 14, 72, 48], 195, 290, fill=EMR_HI)
    rect(im, 63, 2, 64, 10, GLD_HI)
    px(im, 62, 4, GLD_HI); px(im, 65, 4, GLD_HI)

    # Crisp white prayer hall facade
    rect(im, 14, 52, 113, 104, WHT_HI, outline=OUT)
    rect(im, 14, 52, 113, 56, GLD_MD, outline=OUT)

    # Arched Islamic windows on left & right
    for ax in (24, 90):
        d.pieslice([ax, 62, ax + 14, 76], 180, 360, fill=GLS_MD, outline=EMR_DK)
        rect(im, ax, 69, ax + 14, 88, GLS_MD, outline=EMR_DK)
        px(im, ax + 4, 72, GLS_HI)

    # Arched main sanctuary portal
    d.pieslice([49, 62, 78, 90], 180, 360, fill=EMR_DK, outline=GLD_MD)
    draw_glass_lobby(im, 64, 74, 104, half_w=13)

    im.save(os.path.join(BLDG_DIR, "bldg_masjid.png"))
    return im


# =====================================================================
# 12. POS MASUK — SPAWN GATEHOUSE (96x80)
# Maroon Javanese guardhouse roof + crisp white walls + red-white portal barrier!
# =====================================================================
def make_pos_masuk() -> Image.Image:
    im = Image.new("RGBA", (96, 80), T)
    draw_ground_shadow(im, 8, 87, 74)

    draw_hip_roof(im, 8, 8, 68, 32, MRN_HI, MRN_MD, MRN_DK, ridge_inset=14)
    rect(im, 12, 32, 64, 72, WHT_HI, outline=OUT)
    draw_candi_plinth(im, 12, 60, 64, 72)
    draw_window(im, 18, 38, 22, 16, GRY_DK)
    draw_glass_lobby(im, 50, 44, 72, half_w=8)

    # Gate barrier post & striped boom arm on right side!
    rect(im, 72, 50, 80, 72, GLD_MD, outline=OUT)
    for i, bx in enumerate(range(74, 94, 4)):
        col = RED_BATIK if i % 2 == 0 else WHT_HI
        rect(im, bx, 54, bx + 3, 57, col, outline=OUT)

    im.save(os.path.join(BLDG_DIR, "bldg_pos_masuk.png"))
    return im


# =====================================================================
# 13. CAMPUS GROUND, ASPHALT ROAD, PAVING & PEDESTRIAN TILESET (128x128, 16x16)
# =====================================================================
def make_campus_tileset() -> Image.Image:
    sheet = Image.new("RGBA", (128, 128), T)

    def put(cx: int, cy: int, tile: Image.Image) -> None:
        sheet.paste(tile, (cx * 16, cy * 16))

    # (0,0) Lush Campus Grass
    t = Image.new("RGBA", (16, 16), (92, 166, 78, 255))
    for gx, gy in [(2, 3), (9, 5), (5, 11), (12, 12), (7, 2)]:
        px(t, gx, gy, (124, 196, 98, 255))
        px(t, gx, gy + 1, (68, 136, 60, 255))
    put(0, 0, t)

    # (1,0) Wildflower Campus Grass
    t1 = t.copy()
    for fx, fy, fc in [(5, 5, GLD_HI), (11, 10, WHT_HI)]:
        px(t1, fx, fy, ORG_MD)
        px(t1, fx - 1, fy, fc); px(t1, fx + 1, fy, fc); px(t1, fx, fy - 1, fc); px(t1, fx, fy + 1, fc)
    put(1, 0, t1)

    # (2,0) Dark Asphalt Road (plain)
    asp = Image.new("RGBA", (16, 16), (48, 54, 68, 255))
    for sx, sy in [(2, 4), (10, 2), (6, 11), (13, 9), (4, 14)]:
        px(asp, sx, sy, (62, 68, 84, 255))
        px(asp, (sx + 3) % 16, (sy + 5) % 16, (38, 44, 56, 255))
    put(2, 0, asp)

    # (3,0) Asphalt Road Horizontal Center Dash
    t = asp.copy()
    rect(t, 2, 7, 11, 8, (238, 242, 248, 255))
    put(3, 0, t)

    # (4,0) Asphalt Road Vertical Center Dash
    t = asp.copy()
    rect(t, 7, 2, 8, 11, (238, 242, 248, 255))
    put(4, 0, t)

    # (5,0) Iconic Untidar Black-and-White Curb (Kanstin Hitam-Putih — Photos 5, 8, 9!)
    t = asp.copy()
    rect(t, 0, 0, 7, 2, WHT_HI)
    rect(t, 8, 0, 15, 2, (26, 30, 40, 255))
    rect(t, 0, 3, 15, 3, (32, 36, 46, 255))
    put(5, 0, t)

    # (6,0) Grey Paving-Block Courtyard (Parkiran / Halaman — Photo 8!)
    pav = Image.new("RGBA", (16, 16), (136, 140, 150, 255))
    for row in range(0, 16, 4):
        off = 4 if (row // 4) % 2 else 0
        for x in range(-4 + off, 16, 8):
            x0, x1 = max(0, x + 1), min(15, x + 7)
            rect(pav, x0, row + 1, x1, row + 3, (176, 180, 190, 255))
            rect(pav, x0, row + 1, x1, row + 1, (198, 202, 212, 255))
    put(6, 0, pav)

    # (7,0) Paving-Block with White Parking Stall Stripe
    t = pav.copy()
    rect(t, 0, 7, 15, 8, (236, 240, 246, 255))
    put(7, 0, t)

    # (0,1) Green Stone-Edged Pedestrian Path (Jalur Hijau Pedestrian!)
    t = Image.new("RGBA", (16, 16), (72, 162, 108, 255))
    for x0, y0, x1, y1 in [(1, 1, 6, 6), (8, 1, 14, 6), (1, 8, 7, 14), (9, 8, 14, 14)]:
        rect(t, x0, y0, x1, y1, (116, 206, 146, 255))
        rect(t, x0, y0, x1, y0, (158, 232, 178, 255))
    put(0, 1, t)

    # (1,1) Manicured Park Turf (Taman Utara & Taman Tengah)
    t = Image.new("RGBA", (16, 16), (76, 182, 104, 255))
    rect(t, 0, 0, 15, 7, (88, 196, 114, 255))
    px(t, 3, 3, (132, 224, 148, 255)); px(t, 12, 11, (132, 224, 148, 255))
    put(1, 1, t)

    # (2,1) Warm Plaza Paving (Rektorat / Parkiran Utama 19 / Halaman Selatan 20)
    t = Image.new("RGBA", (16, 16), (168, 138, 102, 255))
    for x0, y0, x1, y1 in [(1, 1, 7, 7), (9, 1, 14, 7), (1, 9, 7, 14), (9, 9, 14, 14)]:
        rect(t, x0, y0, x1, y1, (216, 188, 146, 255))
        rect(t, x0, y0, x1, y0, (238, 214, 176, 255))
    put(2, 1, t)

    # (3,1) Campus Flowerbed (Marigolds & Tulips — solid/decorative border)
    t = Image.new("RGBA", (16, 16), (92, 166, 78, 255))
    rect(t, 1, 2, 14, 13, (96, 64, 40, 255), outline=(146, 136, 122, 255))
    for fx, fy, fc in [(4, 5, GLD_HI), (10, 5, RED_BATIK), (7, 9, ORG_MD), (12, 10, GLD_HI), (3, 10, RED_BATIK)]:
        rect(t, fx - 1, fy - 1, fx + 1, fy, fc)
    put(3, 1, t)

    # (4,1) Trimmed Campus Hedge (Solid)
    t = Image.new("RGBA", (16, 16), (26, 74, 42, 255))
    rect(t, 1, 1, 14, 13, (46, 126, 62, 255))
    rect(t, 2, 2, 13, 8, (78, 170, 80, 255))
    for hx, hy in [(3, 3), (8, 2), (11, 5)]:
        rect(t, hx, hy, hx + 1, hy, (124, 212, 102, 255))
    put(4, 1, t)

    # (5,1) Roundabout Grey Cobble Drive (Taman Utara Loop)
    t = Image.new("RGBA", (16, 16), (82, 92, 110, 255))
    for x0, y0, x1, y1 in [(1, 1, 6, 6), (8, 1, 14, 6), (0, 8, 4, 14), (6, 8, 12, 14)]:
        rect(t, x0, y0, x1, y1, (112, 122, 142, 255))
        rect(t, x0, y0, x1, y0, (140, 152, 174, 255))
    put(5, 1, t)

    # (6,1) Campus Perimeter Fence / Wall (Solid)
    t = Image.new("RGBA", (16, 16), (44, 50, 64, 255))
    rect(t, 0, 2, 15, 13, (88, 96, 114, 255))
    rect(t, 0, 2, 15, 4, (148, 156, 174, 255))
    rect(t, 0, 13, 15, 15, (32, 36, 48, 255))
    put(6, 1, t)

    # (7,1) Campus Gold-Inlaid Center Emblem Stone
    t = Image.new("RGBA", (16, 16), (168, 158, 140, 255))
    rect(t, 1, 1, 14, 14, (212, 202, 182, 255))
    rect(t, 2, 2, 13, 13, (212, 202, 182, 255), outline=GLD_MD)
    rect(t, 6, 6, 9, 9, (34, 56, 96, 255))
    rect(t, 7, 7, 8, 8, GLD_HI)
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

    # Compose 2x preview contact sheet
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

    # Paste campus tileset at 2x at bottom-right
    ts_sc = tiles.resize((256, 256), Image.NEAREST)
    sheet.alpha_composite(ts_sc, (820, 940))
    ds.text((820, 1198), "campus_tileset.png (128x128 @2x)", fill=(168, 224, 255, 255))

    sheet.save(PREVIEW_PATH)
    print(f"[OK] Generated 12 Untidar pixel-art buildings + campus_tileset.png. Preview: {PREVIEW_PATH}")


if __name__ == "__main__":
    main()
