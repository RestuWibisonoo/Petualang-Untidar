#!/usr/bin/env python3
"""
generate_campus_tileset.py
Generates a rich 64-tile (16x4 grid, 256x64 px, 16x16 per tile) 16-bit pixel-art
tileset for Kampus Tuguran UNTIDAR with Minish Cap / CrossCode craftsmanship:
  - 6 harmonious organic grass variants + shaded grass + fallen Flamboyan petals + stepping stones
  - Dual-sided Untidar black-white kanstin curbs (N/S/E/W + corners), zebra crossings, drain grates
  - Weathered interlock conblock parking + full 8-way concrete border/corner transition tiles
  - Warm sandstone plaza + full 8-way beveled border/corner transition tiles + Untidar emblem
  - Manicured park lawn with 8-way stone border trims & 2 vibrant tropical flowerbeds
  - Authentic Indonesian campus perimeter fence (batu candi plinth + iron railings + pillars)
Also writes resources/tilesets/campus_tileset.tres with all 64 tiles & solid collision shapes.
"""

from __future__ import annotations
import os
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_PNG = os.path.join(ROOT, "assets", "tilesets", "campus_tileset.png")
OUT_TRES = os.path.join(ROOT, "resources", "tilesets", "campus_tileset.tres")
PREVIEW_PATH = "/Users/restuwibisono/.gemini/antigravity/brain/7c959325-c427-4366-a620-f280a514e145/scratch/tileset_v2_preview.png"

COLS = 16
ROWS = 4
TS = 16

T = (0, 0, 0, 0)
OUT = (26, 30, 42, 255)

# Harmonious Tropical Sunlight Grass Palette (Minish Cap warm-olive balance, not neon!)
G_BASE = (94, 158, 76, 255)
G_HI   = (114, 178, 86, 255)
G_HI2  = (134, 194, 96, 255)
G_MD   = (82, 144, 68, 255)
G_DK   = (66, 122, 58, 255)
G_SHD  = (54, 102, 52, 255)

# Park Manicured Turf (slightly richer emerald)
P_BASE = (74, 152, 82, 255)
P_HI   = (92, 172, 94, 255)
P_MD   = (62, 134, 72, 255)
P_DK   = (46, 106, 56, 255)

# Weathered Asphalt Palette (cool blue-slate with aggregate micro-grain)
A_BASE = (50, 56, 68, 255)
A_HI   = (64, 71, 86, 255)
A_DK   = (38, 43, 54, 255)
A_DDK  = (26, 30, 38, 255)
WHT    = (240, 244, 250, 255)
WHT_SD = (196, 204, 218, 255)

# Interlock Conblock Paving Palette
C_HI   = (184, 190, 200, 255)
C_MD   = (156, 163, 174, 255)
C_SD   = (126, 134, 148, 255)
C_GRT  = (96, 104, 118, 255)
C_CRB_HI = (212, 216, 224, 255)
C_CRB_MD = (168, 174, 184, 255)
C_CRB_DK = (104, 112, 126, 255)

# Warm Sandstone Plaza Palette (cozy golden-cream Javanese stone)
S_HI   = (224, 202, 166, 255)
S_MD   = (204, 178, 140, 255)
S_SD   = (178, 150, 114, 255)
S_GRT  = (142, 116, 86, 255)
S_DK   = (110, 88, 66, 255)
TER_AC = (182, 108, 76, 255)

# Stone / Batu Candi / Gold Accents
CANDI_HI = (102, 104, 114, 255)
CANDI_MD = (72, 74, 84, 255)
CANDI_DK = (44, 46, 56, 255)
GLD_HI   = (252, 218, 92, 255)
GLD_MD   = (224, 164, 38, 255)
GLD_DK   = (158, 106, 22, 255)
NAVY     = (32, 50, 92, 255)

# Flowers & Petals
FL_YEL = (252, 224, 98, 255)
FL_ORG = (240, 138, 52, 255)
FL_RED = (218, 66, 62, 255)
FL_PNK = (232, 112, 168, 255)
FL_BLU = (132, 198, 246, 255)
SOIL_MD = (96, 66, 46, 255)
SOIL_DK = (68, 44, 30, 255)


def h2d(x: int, y: int, seed: int = 0) -> int:
    n = (x * 374761393 + y * 668265263 + seed * 1442695041) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return n ^ (n >> 16)


def new_tile(bg: tuple = T) -> Image.Image:
    return Image.new("RGBA", (TS, TS), bg)


def px(im: Image.Image, x: int, y: int, c: tuple) -> None:
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), c)


def rect(im: Image.Image, x0: int, y0: int, x1: int, y1: int, c: tuple, outline: tuple | None = None) -> None:
    ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=c, outline=outline)


def blend(c1: tuple, c2: tuple, a: float) -> tuple:
    return (
        int(c1[0] * (1 - a) + c2[0] * a),
        int(c1[1] * (1 - a) + c2[1] * a),
        int(c1[2] * (1 - a) + c2[2] * a),
        255,
    )


# ---------------------------------------------------------------------
# GRASS GENERATORS (Organic multi-blade weave, zero grid seams!)
# ---------------------------------------------------------------------
def make_grass(seed: int, shade: bool = False, extra_tufts: bool = False) -> Image.Image:
    im = new_tile(G_SHD if shade else G_BASE)
    b = G_DK if shade else G_BASE
    hi = G_MD if shade else G_HI
    hi2 = G_BASE if shade else G_HI2
    md = G_SHD if shade else G_MD
    dk = (44, 86, 44, 255) if shade else G_DK

    for y in range(TS):
        for x in range(TS):
            r = h2d(x, y, seed) % 100
            if r < 14:
                px(im, x, y, md)
            elif r < 24:
                px(im, x, y, hi)
            else:
                px(im, x, y, b)

    # Organic pixel grass blade pairs (2px curved tufts)
    tuft_count = 10 if extra_tufts else 5
    for i in range(tuft_count):
        tx = (h2d(i, 1, seed + 7) % 13) + 1
        ty = (h2d(i, 2, seed + 19) % 12) + 2
        px(im, tx, ty, dk)
        px(im, tx + 1, ty, dk)
        px(im, tx, ty - 1, hi)
        px(im, tx + 2, ty - 1, hi2 if (i % 2 == 0) else hi)
        if extra_tufts and i % 2 == 0:
            px(im, tx + 1, ty - 2, hi2)
            px(im, tx - 1, ty - 1, md)
    return im


def make_grass_flower(seed: int, cols: list[tuple]) -> Image.Image:
    im = make_grass(seed)
    positions = [(3, 4), (11, 10), (7, 13)] if seed % 2 == 0 else [(4, 11), (11, 4), (9, 9)]
    for i, (fx, fy) in enumerate(positions):
        c = cols[i % len(cols)]
        px(im, fx, fy + 1, G_DK)
        px(im, fx - 1, fy, c)
        px(im, fx + 1, fy, c)
        px(im, fx, fy - 1, c)
        px(im, fx, fy, WHT if c != FL_YEL else FL_ORG)
    return im


def make_petal_grass(seed: int, dense: bool = False) -> Image.Image:
    im = make_grass(seed)
    pts = [(2, 3), (7, 6), (12, 4), (4, 11), (10, 12), (13, 9)]
    if dense:
        pts += [(5, 2), (1, 8), (8, 14), (14, 13), (6, 9)]
    for i, (x, y) in enumerate(pts):
        c = FL_YEL if i % 3 == 0 else (FL_ORG if i % 3 == 1 else (255, 178, 72, 255))
        px(im, x, y, c)
        if i % 2 == 0:
            px(im, x + 1, y, FL_ORG)
            px(im, x, y + 1, G_DK)
    return im


def make_stepping_stone() -> Image.Image:
    im = make_grass(404)
    # 2 warm worn organic sandstone flagstones nestled into lush grass
    # Stone 1 (top-left)
    rect(im, 2, 2, 8, 6, S_MD, outline=S_DK)
    rect(im, 3, 3, 7, 5, S_HI)
    px(im, 2, 2, G_DK); px(im, 8, 2, G_DK); px(im, 8, 6, G_DK)
    rect(im, 3, 7, 8, 7, G_SHD)
    # Stone 2 (bottom-right)
    rect(im, 7, 9, 13, 13, S_MD, outline=S_DK)
    rect(im, 8, 10, 12, 12, S_HI)
    px(im, 7, 9, G_DK); px(im, 13, 9, G_DK); px(im, 13, 13, G_DK)
    rect(im, 8, 14, 13, 14, G_SHD)
    # Little grass blade overlapping stone edge
    px(im, 7, 13, G_HI); px(im, 2, 6, G_HI)
    return im


# ---------------------------------------------------------------------
# ROAD & ASPHALT GENERATORS
# ---------------------------------------------------------------------
def make_asphalt(seed: int = 10, crack: bool = False) -> Image.Image:
    im = new_tile(A_BASE)
    for y in range(TS):
        for x in range(TS):
            r = h2d(x, y, seed) % 100
            if r < 14:
                px(im, x, y, A_DK)
            elif r < 24:
                px(im, x, y, A_HI)
    if crack:
        for (cx, cy) in [(3, 4), (4, 5), (5, 5), (6, 6), (7, 7), (7, 8), (8, 9), (9, 9), (10, 10)]:
            px(im, cx, cy, A_DDK)
            px(im, cx + 1, cy, A_HI)
    return im


def make_road_dash_h() -> Image.Image:
    im = make_asphalt(11)
    rect(im, 3, 7, 12, 8, WHT)
    rect(im, 3, 9, 12, 9, A_DK)
    px(im, 3, 7, WHT_SD); px(im, 12, 8, WHT_SD)
    return im


def make_road_dash_v() -> Image.Image:
    im = make_asphalt(12)
    rect(im, 7, 3, 8, 12, WHT)
    rect(im, 9, 3, 9, 12, A_DK)
    px(im, 7, 3, WHT_SD); px(im, 8, 12, WHT_SD)
    return im


def make_curb_n() -> Image.Image:
    """North edge of horizontal road: Untidar painted black-white kanstin curb + gutter."""
    im = make_asphalt(13)
    # Top 1px subtle bevel/grass contact, then 4px crisp black-white kanstin curb
    rect(im, 0, 0, 7, 3, WHT)
    rect(im, 0, 3, 7, 3, WHT_SD)
    rect(im, 8, 0, 15, 3, A_DDK)
    rect(im, 8, 0, 15, 0, A_HI)
    # Gutter shadow line under curb
    rect(im, 0, 4, 15, 5, A_DK)
    return im


def make_curb_s() -> Image.Image:
    """South edge of horizontal road: Untidar kanstin curb + shadow cast onto bottom edge."""
    im = make_asphalt(14)
    # Gutter line
    rect(im, 0, 9, 15, 10, A_DK)
    # Kanstin black-white painted curb (y=11..14)
    rect(im, 0, 11, 7, 13, WHT)
    rect(im, 0, 14, 7, 14, WHT_SD)
    rect(im, 8, 11, 15, 14, A_DDK)
    rect(im, 8, 11, 15, 11, A_HI)
    # Soft dark contact line at y=15
    rect(im, 0, 15, 15, 15, G_SHD)
    return im


def make_curb_w() -> Image.Image:
    im = make_asphalt(15)
    rect(im, 0, 0, 2, 7, WHT)
    rect(im, 3, 0, 3, 7, WHT_SD)
    rect(im, 0, 8, 3, 15, A_DDK)
    rect(im, 0, 8, 0, 15, A_HI)
    rect(im, 4, 0, 4, 15, A_DK)
    return im


def make_curb_e() -> Image.Image:
    im = make_asphalt(16)
    rect(im, 11, 0, 11, 15, A_DK)
    rect(im, 12, 0, 14, 7, WHT)
    rect(im, 14, 0, 14, 7, WHT_SD)
    rect(im, 12, 8, 14, 15, A_DDK)
    rect(im, 12, 8, 12, 15, A_HI)
    rect(im, 15, 0, 15, 15, G_SHD)
    return im


def make_curb_corner_se() -> Image.Image:
    im = make_asphalt(17)
    rect(im, 0, 11, 14, 14, WHT)
    rect(im, 12, 0, 14, 14, WHT)
    rect(im, 0, 14, 14, 14, WHT_SD)
    rect(im, 14, 0, 14, 14, WHT_SD)
    rect(im, 0, 15, 15, 15, G_SHD)
    rect(im, 15, 0, 15, 15, G_SHD)
    return im


def make_zebra_h() -> Image.Image:
    """Pedestrian zebra crossing stripes across horizontal road (vertical white bars)."""
    im = make_asphalt(18)
    for bx in (1, 6, 11):
        rect(im, bx, 2, bx + 3, 13, WHT)
        rect(im, bx, 13, bx + 3, 13, WHT_SD)
        px(im, bx, 5, WHT_SD); px(im, bx + 2, 10, WHT_SD)
    return im


def make_zebra_v() -> Image.Image:
    """Pedestrian zebra crossing stripes across vertical road (horizontal white bars)."""
    im = make_asphalt(19)
    for by in (1, 6, 11):
        rect(im, 2, by, 13, by + 3, WHT)
        rect(im, 2, by + 3, 13, by + 3, WHT_SD)
        px(im, 5, by, WHT_SD); px(im, 10, by + 2, WHT_SD)
    return im


def make_drain_h() -> Image.Image:
    im = make_curb_n()
    rect(im, 3, 5, 12, 10, A_DDK, outline=C_CRB_DK)
    for gx in range(5, 12, 2):
        rect(im, gx, 6, gx, 9, C_CRB_MD)
    return im


def make_drain_v() -> Image.Image:
    im = make_curb_w()
    rect(im, 5, 3, 10, 12, A_DDK, outline=C_CRB_DK)
    for gy in range(5, 12, 2):
        rect(im, 6, gy, 9, gy, C_CRB_MD)
    return im


# ---------------------------------------------------------------------
# INTERLOCK CONBLOCK PAVING + 8-WAY CONCRETE CURB TRANSITIONS
# ---------------------------------------------------------------------
def make_paving(seed: int = 20, stripe: bool = False, alt_sprig: bool = False) -> Image.Image:
    im = new_tile(C_GRT)
    # 4 rows of staggered interlock conblock bricks with rich subtle hue variation
    for row in range(4):
        y0 = row * 4
        off = 4 if (row % 2 == 1) else 0
        for col in range(-1, 3):
            x0 = col * 8 + off
            tone = [C_MD, C_HI, C_MD, C_SD][(h2d(col + 3, row, seed)) % 4]
            for yy in range(y0, y0 + 3):
                for xx in range(max(0, x0), min(TS, x0 + 7)):
                    c = C_HI if (yy == y0 and tone != C_SD) else (C_SD if yy == y0 + 2 else tone)
                    px(im, xx, yy, c)
    if alt_sprig:
        px(im, 7, 7, G_DK); px(im, 8, 7, G_HI); px(im, 8, 6, G_HI2)
        px(im, 3, 11, G_MD)
    if stripe:
        rect(im, 0, 7, 15, 8, WHT)
        rect(im, 0, 9, 15, 9, C_GRT)
    return im


def make_paving_edge(edges: str) -> Image.Image:
    """Conblock paving framed cleanly with beveled concrete border curb + shadow onto grass."""
    im = make_paving(25)
    g = make_grass(91)
    x0 = 2 if "W" in edges else 0
    x1 = 13 if "E" in edges else 15
    y0 = 2 if "N" in edges else 0
    y1 = 12 if "S" in edges else 15

    # Draw concrete curbs strictly inside the framed [x0..x1, y0..y1] box (zero protruding stubs!)
    if "N" in edges:
        rect(im, x0, y0, x1, y0 + 1, C_CRB_HI)
        rect(im, x0, y0 + 2, x1, y0 + 2, C_CRB_DK)
    if "S" in edges:
        rect(im, x0, y1 - 2, x1, y1 - 1, C_CRB_HI)
        rect(im, x0, y1, x1, y1, C_CRB_DK)
    if "W" in edges:
        rect(im, x0, y0, x0 + 1, y1, C_CRB_HI)
        rect(im, x0 + 2, y0 + (2 if "N" in edges else 0), x0 + 2, y1 - (2 if "S" in edges else 0), C_CRB_DK)
    if "E" in edges:
        rect(im, x1 - 1, y0, x1, y1, C_CRB_MD)
        rect(im, x1, y0, x1, y1, C_CRB_DK)

    # Restore lush grass cleanly outside the framed box + soft cast shadow along S & E edges!
    for y in range(TS):
        for x in range(TS):
            outside = (x < x0 or x > x1 or y < y0 or y > y1)
            # Round outer 1px corner cleanly when 2 edges meet
            if not outside:
                if ("N" in edges and "W" in edges and x == x0 and y == y0) or \
                   ("N" in edges and "E" in edges and x == x1 and y == y0) or \
                   ("S" in edges and "W" in edges and x == x0 and y == y1) or \
                   ("S" in edges and "E" in edges and x == x1 and y == y1):
                    outside = True
            if outside:
                bg = g.getpixel((x, y))
                in_s_shd = ("S" in edges and y == y1 + 1 and x >= x0 + 1 and x <= x1 + 1)
                in_e_shd = ("E" in edges and x == x1 + 1 and y >= y0 + 1 and y <= y1 + 1)
                px(im, x, y, blend(bg, (20, 32, 24, 255), 0.34) if (in_s_shd or in_e_shd) else bg)
    return im


# ---------------------------------------------------------------------
# WARM SANDSTONE PLAZA + 8-WAY BEVELED STONE TRIM TRANSITIONS
# ---------------------------------------------------------------------
def make_plaza(seed: int = 30, alt_inlay: bool = False) -> Image.Image:
    im = new_tile(S_GRT)
    # 2x2 warm carved flagstones with crisp top-left highlight & bottom-right bevel
    quads = [(0, 0), (8, 0), (0, 8), (8, 8)]
    for i, (qx, qy) in enumerate(quads):
        base = S_MD if (h2d(qx, qy, seed) % 3 != 0) else S_HI
        rect(im, qx + 1, qy + 1, qx + 7, qy + 7, base)
        rect(im, qx + 1, qy + 1, qx + 6, qy + 1, S_HI)
        rect(im, qx + 1, qy + 1, qx + 1, qy + 6, S_HI)
        rect(im, qx + 1, qy + 7, qx + 7, qy + 7, S_SD)
        rect(im, qx + 7, qy + 1, qx + 7, qy + 7, S_SD)
    if alt_inlay:
        # Subtle warm terracotta diamond accent at center intersection!
        rect(im, 6, 6, 9, 9, TER_AC, outline=S_DK)
        rect(im, 7, 7, 8, 8, GLD_MD)
    return im


def make_plaza_edge(edges: str) -> Image.Image:
    im = make_plaza(35)
    g = make_grass(97)
    x0 = 2 if "W" in edges else 0
    x1 = 13 if "E" in edges else 15
    y0 = 2 if "N" in edges else 0
    y1 = 12 if "S" in edges else 15

    if "N" in edges:
        rect(im, x0, y0, x1, y0 + 1, S_HI)
        rect(im, x0, y0 + 2, x1, y0 + 2, S_DK)
    if "S" in edges:
        rect(im, x0, y1 - 2, x1, y1 - 1, S_HI)
        rect(im, x0, y1, x1, y1, S_DK)
    if "W" in edges:
        rect(im, x0, y0, x0 + 1, y1, S_HI)
        rect(im, x0 + 2, y0 + (2 if "N" in edges else 0), x0 + 2, y1 - (2 if "S" in edges else 0), S_DK)
    if "E" in edges:
        rect(im, x1 - 1, y0, x1, y1, S_SD)
        rect(im, x1, y0, x1, y1, S_DK)

    for y in range(TS):
        for x in range(TS):
            outside = (x < x0 or x > x1 or y < y0 or y > y1)
            if not outside:
                if ("N" in edges and "W" in edges and x == x0 and y == y0) or \
                   ("N" in edges and "E" in edges and x == x1 and y == y0) or \
                   ("S" in edges and "W" in edges and x == x0 and y == y1) or \
                   ("S" in edges and "E" in edges and x == x1 and y == y1):
                    outside = True
            if outside:
                bg = g.getpixel((x, y))
                in_s_shd = ("S" in edges and y == y1 + 1 and x >= x0 + 1 and x <= x1 + 1)
                in_e_shd = ("E" in edges and x == x1 + 1 and y >= y0 + 1 and y <= y1 + 1)
                px(im, x, y, blend(bg, (24, 30, 20, 255), 0.34) if (in_s_shd or in_e_shd) else bg)
    return im


def make_emblem() -> Image.Image:
    im = make_plaza(39)
    # Grand inlaid gold & navy UNTIDAR compass medallion
    rect(im, 1, 1, 14, 14, GLD_MD, outline=S_DK)
    rect(im, 2, 2, 13, 13, S_HI)
    rect(im, 3, 3, 12, 12, NAVY, outline=GLD_DK)
    rect(im, 5, 5, 10, 10, GLD_MD)
    rect(im, 6, 6, 9, 9, GLD_HI)
    px(im, 7, 7, WHT); px(im, 8, 8, NAVY)
    return im


def make_roundabout() -> Image.Image:
    im = new_tile(C_GRT)
    # Decorative fan/cobble granite drive stones for Taman Utara roundabout!
    for y in range(0, 16, 4):
        off = 2 if ((y // 4) % 2 == 1) else 0
        for x in range(-2, 16, 4):
            rx0, rx1 = max(0, x + off), min(15, x + off + 2)
            if rx0 <= rx1:
                tone = [C_MD, (142, 148, 162, 255), C_HI, C_SD][(h2d(x + 4, y, 55)) % 4]
                rect(im, rx0, y, rx1, y + 2, tone)
                px(im, rx0, y, C_HI)
    return im


# ---------------------------------------------------------------------
# PARK TURF + STONE BORDERS + FLOWERBEDS + HEDGE & CAMPUS FENCE
# ---------------------------------------------------------------------
def make_park_turf() -> Image.Image:
    im = new_tile(P_BASE)
    for y in range(TS):
        for x in range(TS):
            # Subtle diagonal manicured lawn stripes!
            stripe = ((x + y) // 4) % 2 == 0
            c = P_HI if stripe else P_BASE
            if h2d(x, y, 61) % 9 == 0:
                c = P_MD
            px(im, x, y, c)
    # Tiny crisp grass sparkle
    px(im, 3, 4, (132, 206, 118, 255))
    px(im, 11, 11, (132, 206, 118, 255))
    return im


def make_park_edge(edges: str) -> Image.Image:
    im = make_park_turf()
    g = make_grass(83)
    x0 = 1 if "W" in edges else 0
    x1 = 14 if "E" in edges else 15
    y0 = 1 if "N" in edges else 0
    y1 = 14 if "S" in edges else 15

    if "N" in edges:
        rect(im, x0, y0, x1, y0 + 1, C_CRB_HI)
        rect(im, x0, y0 + 2, x1, y0 + 2, P_DK)
    if "S" in edges:
        rect(im, x0, y1 - 2, x1, y1 - 1, C_CRB_HI)
        rect(im, x0, y1, x1, y1, C_CRB_DK)
    if "W" in edges:
        rect(im, x0, y0, x0 + 1, y1, C_CRB_HI)
        rect(im, x0 + 2, y0 + (2 if "N" in edges else 0), x0 + 2, y1 - (2 if "S" in edges else 0), P_DK)
    if "E" in edges:
        rect(im, x1 - 1, y0, x1, y1, C_CRB_MD)
        rect(im, x1, y0, x1, y1, C_CRB_DK)

    for y in range(TS):
        for x in range(TS):
            if x < x0 or x > x1 or y < y0 or y > y1:
                bg = g.getpixel((x, y))
                shd = ("S" in edges and y == y1 + 1) or ("E" in edges and x == x1 + 1)
                px(im, x, y, blend(bg, (20, 34, 22, 255), 0.32) if shd else bg)
    return im


def make_flowerbed(variant: int = 1) -> Image.Image:
    im = new_tile(T)
    # Ground shadow + carved sandstone border + rich dark soil + lush flowers!
    rect(im, 1, 14, 15, 15, (20, 32, 24, 90))
    rect(im, 1, 1, 14, 14, S_MD, outline=S_DK)
    rect(im, 2, 2, 13, 2, S_HI)
    rect(im, 3, 3, 12, 12, SOIL_MD, outline=SOIL_DK)
    # Lush leaves
    for (lx, ly) in [(4, 5), (7, 4), (10, 6), (5, 9), (9, 10), (11, 8), (4, 10)]:
        rect(im, lx, ly, lx + 1, ly + 1, P_DK)
        px(im, lx, ly, G_HI)
    # Vibrant tropical blossoms
    if variant == 1:
        blossoms = [(4, 4, FL_RED), (9, 5, FL_YEL), (6, 8, FL_ORG), (10, 9, FL_RED), (5, 10, FL_YEL)]
    else:
        blossoms = [(4, 5, FL_PNK), (9, 4, WHT), (7, 8, FL_PNK), (10, 10, FL_BLU), (4, 10, WHT)]
    for bx, by, bc in blossoms:
        rect(im, bx, by, bx + 1, by + 1, bc)
        px(im, bx, by, WHT if bc in (FL_PNK, FL_BLU) else FL_YEL)
    return im


def make_hedge() -> Image.Image:
    """Rich organic sculpted multi-tone campus hedge (replaces flat green brick wall!)."""
    im = make_grass(70)
    # Deep ground contact shadow
    rect(im, 0, 13, 15, 15, (22, 42, 26, 255))
    # Shaded lower leafy body
    rect(im, 0, 3, 15, 13, P_DK)
    rect(im, 0, 2, 15, 10, P_MD)
    # Rounded organic top leaf clusters
    for cx in (2, 6, 10, 14):
        rect(im, max(0, cx - 2), 1, min(15, cx + 1), 6, G_BASE)
        rect(im, max(0, cx - 1), 1, min(15, cx), 4, G_HI)
    # Sunlit top rim highlights + tiny decorative yellow/red buds
    for (hx, hy) in [(2, 2), (6, 1), (10, 2), (13, 1), (4, 6), (9, 7), (13, 6)]:
        px(im, hx, hy, G_HI2)
    px(im, 4, 4, FL_YEL); px(im, 11, 5, FL_RED)
    # Crisp bottom outline
    rect(im, 0, 13, 15, 13, (28, 56, 34, 255))
    return im


def make_campus_fence_h() -> Image.Image:
    """Authentic UNTIDAR horizontal perimeter fence: batu candi wall + black wrought-iron bars."""
    im = make_grass(71)
    # Soft drop shadow behind & below wall
    rect(im, 0, 14, 15, 15, (24, 38, 28, 255))
    # Iron railing top & vertical spears (y=2..9)
    rect(im, 0, 3, 15, 4, OUT)
    rect(im, 0, 3, 15, 3, CANDI_HI)
    for bx in (2, 6, 10, 14):
        rect(im, bx, 1, bx + 1, 9, OUT)
        px(im, bx, 1, GLD_MD) # gold spear tip!
        px(im, bx, 5, CANDI_HI)
    # Batu candi stone masonry base wall (y=9..14)
    rect(im, 0, 9, 15, 14, CANDI_MD, outline=OUT)
    rect(im, 0, 9, 15, 10, C_CRB_HI) # Concrete coping cap
    for sx in (2, 8, 13):
        px(im, sx, 11, CANDI_HI); px(im, sx + 1, 12, CANDI_DK)
    return im


def make_campus_fence_v() -> Image.Image:
    """Vertical campus perimeter fence (left/right campus borders) with batu candi & iron rail."""
    im = make_grass(72)
    rect(im, 4, 0, 12, 15, CANDI_MD, outline=OUT)
    rect(im, 5, 0, 6, 15, C_CRB_HI)
    rect(im, 10, 0, 11, 15, CANDI_DK)
    # Iron rail running atop wall center
    rect(im, 7, 0, 9, 15, OUT)
    for py in (2, 6, 10, 14):
        px(im, 8, py, GLD_MD)
    # Subtle grass shadow cast east
    for y in range(TS):
        px(im, 13, y, blend(im.getpixel((13, y)), (20, 32, 24, 255), 0.35))
    return im


def make_campus_pillar() -> Image.Image:
    """Grand batu candi + cream concrete + gold-capped campus perimeter fence pillar."""
    im = make_grass(73)
    rect(im, 2, 14, 14, 15, (20, 32, 24, 255))
    rect(im, 2, 2, 13, 14, CANDI_MD, outline=OUT)
    rect(im, 3, 3, 12, 6, S_HI, outline=OUT)
    rect(im, 4, 1, 11, 3, GLD_MD, outline=OUT)
    rect(im, 5, 1, 9, 2, GLD_HI)
    # Stone texture blocks
    rect(im, 4, 8, 7, 10, CANDI_HI)
    rect(im, 8, 10, 11, 12, CANDI_DK)
    return im


def make_soft_shadow() -> Image.Image:
    im = new_tile(T)
    rect(im, 0, 0, 15, 15, (18, 28, 36, 44))
    return im


def build_tileset_png() -> Image.Image:
    atlas = Image.new("RGBA", (COLS * TS, ROWS * TS), T)

    tiles: dict[tuple[int, int], Image.Image] = {
        # Row 0: Core Grass Variants & Road/Paving
        (0, 0): make_grass(101),
        (1, 0): make_grass_flower(102, [FL_YEL, WHT, FL_ORG]),
        (2, 0): make_asphalt(10),
        (3, 0): make_road_dash_h(),
        (4, 0): make_road_dash_v(),
        (5, 0): make_curb_n(),
        (6, 0): make_paving(20),
        (7, 0): make_paving(21, stripe=True),
        (8, 0): make_grass(103),
        (9, 0): make_grass(104),
        (10, 0): make_grass(105),
        (11, 0): make_grass_flower(106, [FL_BLU, WHT, FL_PNK]),
        (12, 0): make_grass(107, shade=True),
        (13, 0): make_grass(108, extra_tufts=True),
        (14, 0): make_asphalt(114, crack=True),
        (15, 0): make_drain_h(),

        # Row 1: Plazas, Park, Curbs, Zebra Crossings, Fences
        (0, 1): make_plaza(31),
        (1, 1): make_park_turf(),
        (2, 1): make_plaza(30),
        (3, 1): make_flowerbed(1),
        (4, 1): make_hedge(),
        (5, 1): make_roundabout(),
        (6, 1): make_campus_fence_h(),
        (7, 1): make_emblem(),
        (8, 1): make_curb_s(),
        (9, 1): make_curb_w(),
        (10, 1): make_curb_e(),
        (11, 1): make_zebra_h(),
        (12, 1): make_zebra_v(),
        (13, 1): make_flowerbed(2),
        (14, 1): make_campus_fence_v(),
        (15, 1): make_campus_pillar(),

        # Row 2: Seamless 8-Way Borders for Conblock Parking & Warm Plaza
        (0, 2): make_paving_edge("N"),
        (1, 2): make_paving_edge("S"),
        (2, 2): make_paving_edge("W"),
        (3, 2): make_paving_edge("E"),
        (4, 2): make_paving_edge("NW"),
        (5, 2): make_paving_edge("NE"),
        (6, 2): make_paving_edge("SW"),
        (7, 2): make_paving_edge("SE"),
        (8, 2): make_plaza_edge("N"),
        (9, 2): make_plaza_edge("S"),
        (10, 2): make_plaza_edge("W"),
        (11, 2): make_plaza_edge("E"),
        (12, 2): make_plaza_edge("NW"),
        (13, 2): make_plaza_edge("NE"),
        (14, 2): make_plaza_edge("SW"),
        (15, 2): make_plaza_edge("SE"),

        # Row 3: Park Stone Borders, Stepping Stones, Petals, Drains & Accents
        (0, 3): make_park_edge("N"),
        (1, 3): make_park_edge("S"),
        (2, 3): make_park_edge("W"),
        (3, 3): make_park_edge("E"),
        (4, 3): make_park_edge("NW"),
        (5, 3): make_park_edge("NE"),
        (6, 3): make_park_edge("SW"),
        (7, 3): make_park_edge("SE"),
        (8, 3): make_stepping_stone(),
        (9, 3): make_plaza(32, alt_inlay=True),
        (10, 3): make_paving(22, alt_sprig=True),
        (11, 3): make_petal_grass(120, dense=False),
        (12, 3): make_petal_grass(121, dense=True),
        (13, 3): make_soft_shadow(),
        (14, 3): make_drain_v(),
        (15, 3): make_curb_corner_se(),
    }

    for (cx, cy), tile_im in tiles.items():
        atlas.alpha_composite(tile_im, (cx * TS, cy * TS))

    atlas.save(OUT_PNG)

    # Save 4x nearest zoomed preview for crisp visual inspection!
    prev = atlas.resize((atlas.width * 4, atlas.height * 4), Image.Resampling.NEAREST)
    sheet = Image.new("RGBA", (prev.width + 32, prev.height + 32), (24, 30, 42, 255))
    sheet.alpha_composite(prev, (16, 16))
    sheet.save(PREVIEW_PATH)
    print(f"[OK] Saved 64-tile campus tileset to {OUT_PNG} ({atlas.size}) & preview {PREVIEW_PATH}")
    return atlas


def write_tileset_tres() -> None:
    solid_coords = {(4, 1), (6, 1), (14, 1), (15, 1)}
    lines = [
        '[gd_resource type="TileSet" format=3]',
        '',
        '[ext_resource type="Texture2D" path="res://assets/tilesets/campus_tileset.png" id="1_campus"]',
        '',
        '[sub_resource type="TileSetAtlasSource" id="TileSetAtlasSource_campus"]',
        'texture = ExtResource("1_campus")',
    ]
    for y in range(ROWS):
        for x in range(COLS):
            lines.append(f"{x}:{y}/0 = 0")
            if (x, y) in solid_coords:
                lines.append(f"{x}:{y}/0/physics_layer_0/polygon_0/points = PackedVector2Array(-8, -8, 8, -8, 8, 8, -8, 8)")
    lines += [
        '',
        '[resource]',
        'physics_layer_0/collision_layer = 1',
        'physics_layer_0/collision_mask = 0',
        'sources/0 = SubResource("TileSetAtlasSource_campus")',
        '',
    ]
    with open(OUT_TRES, "w", encoding="utf-8") as f:
        f.write("\n".join(lines))
    print(f"[OK] Updated {OUT_TRES} with all {COLS * ROWS} tiles & 4 solid collision tiles.")


if __name__ == "__main__":
    build_tileset_png()
    write_tileset_tres()
