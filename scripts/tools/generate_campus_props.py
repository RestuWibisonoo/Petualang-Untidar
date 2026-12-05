#!/usr/bin/env python3
"""
generate_campus_props.py
Generates 21 handcrafted 16-bit pixel-art campus props, iconic Gerbang Utama UNTIDAR,
animated Fountain & Flagpole spritesheets, upgraded Street Lamp / Bench / Monument,
RPG Wayfinder Signpost, and authentic 3/4 top-down campus vehicles (scooters, 3 car
colors, and UNTIDAR Campus Bus) with hue-shifted outlines, material texture, and
consistent top-left sunlight + soft directional contact shadows.
"""

from __future__ import annotations
import math
import os
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OBJ_DIR = os.path.join(ROOT, "assets", "objects")
PROP_DIR = os.path.join(OBJ_DIR, "campus")
NPC_DIR = os.path.join(ROOT, "assets", "characters", "npc")
PREVIEW_PATH = "/Users/restuwibisono/.gemini/antigravity/brain/7c959325-c427-4366-a620-f280a514e145/scratch/campus_props_v2_preview.png"

os.makedirs(PROP_DIR, exist_ok=True)
os.makedirs(NPC_DIR, exist_ok=True)

T = (0, 0, 0, 0)
SHD = (16, 24, 34, 86)
SHD_LT = (16, 24, 34, 52)

# Hue-Shifted Architectural & Prop Palette (Minish Cap / CrossCode harmony!)
OUT_STONE = (38, 36, 46, 255)
OUT_WOOD  = (44, 26, 20, 255)
OUT_METAL = (24, 30, 44, 255)
OUT_GREEN = (20, 44, 34, 255)

WHT_HI = (248, 250, 254, 255)
WHT_MD = (224, 230, 240, 255)
WHT_SD = (182, 192, 208, 255)

GRY_HI = (176, 186, 202, 255)
GRY_MD = (124, 134, 152, 255)
GRY_DK = (68, 76, 94, 255)
TIRE   = (34, 38, 48, 255)

CANDI_HI = (108, 110, 120, 255)
CANDI_MD = (74, 76, 86, 255)
CANDI_DK = (46, 48, 58, 255)

SAND_HI = (232, 212, 178, 255)
SAND_MD = (202, 176, 138, 255)
SAND_SD = (158, 132, 98, 255)

WOOD_HI = (188, 132, 82, 255)
WOOD_MD = (142, 92, 52, 255)
WOOD_DK = (92, 54, 30, 255)

GLD_HI = (255, 228, 108, 255)
GLD_MD = (232, 172, 42, 255)
GLD_DK = (162, 108, 22, 255)

MRN_HI = (178, 66, 60, 255)
MRN_MD = (138, 44, 42, 255)
MRN_DK = (88, 26, 28, 255)

RED_HI = (238, 86, 78, 255)
RED_MD = (196, 48, 46, 255)
RED_DK = (132, 26, 30, 255)

ORG_HI = (248, 158, 64, 255)
ORG_MD = (218, 112, 38, 255)
ORG_DK = (154, 68, 24, 255)

BLU_HI = (164, 222, 254, 255)
BLU_MD = (74, 144, 214, 255)
BLU_DK = (36, 78, 136, 255)
NAVY   = (28, 44, 84, 255)

WAT_HI = (198, 244, 255, 255)
WAT_MD = (98, 186, 238, 255)
WAT_DK = (46, 122, 182, 255)

GRN_HI = (134, 204, 88, 255)
GRN_MD = (72, 146, 66, 255)
GRN_DK = (38, 92, 48, 255)


def rect(im: Image.Image, x0: int, y0: int, x1: int, y1: int, c: tuple, outline: tuple | None = None) -> None:
    if x1 >= x0 and y1 >= y0:
        ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=c, outline=outline)


def oval(im: Image.Image, x0: int, y0: int, x1: int, y1: int, c: tuple, outline: tuple | None = None) -> None:
    ImageDraw.Draw(im).ellipse([x0, y0, x1, y1], fill=c, outline=outline)


def px(im: Image.Image, x: int, y: int, c: tuple) -> None:
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), c)


def alpha_oval(im: Image.Image, x0: int, y0: int, x1: int, y1: int, c: tuple = SHD) -> None:
    ov = Image.new("RGBA", im.size, T)
    ImageDraw.Draw(ov).ellipse([x0, y0, x1, y1], fill=c)
    im.alpha_composite(ov)


def alpha_rect(im: Image.Image, x0: int, y0: int, x1: int, y1: int, c: tuple = SHD) -> None:
    ov = Image.new("RGBA", im.size, T)
    ImageDraw.Draw(ov).rectangle([x0, y0, x1, y1], fill=c)
    im.alpha_composite(ov)


def draw_candi_tex(im: Image.Image, x0: int, y0: int, x1: int, y1: int) -> None:
    rect(im, x0, y0, x1, y1, CANDI_MD, outline=OUT_STONE)
    for y in range(y0 + 2, y1 - 1, 4):
        for x in range(x0 + 2, x1 - 2, 5):
            off = 2 if ((y - y0) % 8 == 0) else 0
            px(im, x + off, y, CANDI_HI)
            px(im, x + off + 1, y + 1, CANDI_DK)


# =====================================================================
# 1 & 2. ICONIC GERBANG UTAMA UNTIDAR (Pillar + Overhead Arch Lintel!)
# =====================================================================
def make_gerbang_pillar() -> Image.Image:
    """Monumental Batu-Candi & Gold-Trimmed Gate Pillar flanking campus main entrance."""
    im = Image.new("RGBA", (36, 72), T)
    alpha_rect(im, 4, 60, 34, 70, SHD)
    # Stepped granite plinth
    rect(im, 4, 58, 31, 67, SAND_MD, outline=OUT_STONE)
    rect(im, 5, 59, 30, 61, SAND_HI)
    # Batu candi shaft with fluted sandstone pilaster strip
    draw_candi_tex(im, 7, 18, 28, 59)
    rect(im, 13, 20, 22, 57, SAND_MD, outline=CANDI_DK)
    rect(im, 14, 21, 17, 56, SAND_HI)
    # Gold Untidar emblem medallion mounted on pillar face!
    rect(im, 13, 30, 22, 39, NAVY, outline=GLD_DK)
    rect(im, 15, 32, 20, 37, GLD_MD)
    rect(im, 16, 33, 18, 35, GLD_HI)
    # Javanese tiered maroon-and-gold cap crown!
    rect(im, 4, 14, 31, 19, SAND_HI, outline=OUT_STONE)
    rect(im, 5, 17, 30, 18, SAND_SD)
    d = ImageDraw.Draw(im)
    d.polygon([(18, 3), (3, 14), (32, 14)], fill=MRN_MD, outline=OUT_WOOD)
    d.polygon([(18, 3), (3, 14), (18, 12)], fill=MRN_HI, outline=OUT_WOOD)
    d.polygon([(18, 3), (32, 14), (18, 12)], fill=MRN_DK, outline=OUT_WOOD)
    rect(im, 16, 1, 19, 4, GLD_HI, outline=GLD_DK)
    im.save(os.path.join(PROP_DIR, "prop_gerbang_pillar.png"))
    return im


def make_gerbang_arch() -> Image.Image:
    """Overhead Campus Entrance Arch Banner ('UNTIDAR') rendered on OverheadLayer z_index=5!"""
    im = Image.new("RGBA", (32, 92), T)
    # Vertical arch spanning across West road entrance (y=16..18 = 48px road + margins)
    alpha_rect(im, 10, 4, 28, 88, SHD_LT)
    # Maroon tiled overhead canopy beam running north-south over entrance road
    rect(im, 5, 2, 26, 89, MRN_MD, outline=OUT_WOOD)
    rect(im, 6, 3, 14, 88, MRN_HI)
    rect(im, 19, 3, 25, 88, MRN_DK)
    for ty in range(8, 86, 6):
        rect(im, 6, ty, 25, ty, MRN_DK)
        rect(im, 6, ty + 1, 14, ty + 1, MRN_HI)
    # Central Navy & Gold UNTIDAR Welcome Crest Signboard!
    rect(im, 3, 24, 28, 68, GLD_MD, outline=OUT_STONE)
    rect(im, 5, 26, 26, 66, NAVY, outline=GLD_DK)
    rect(im, 6, 27, 25, 29, GLD_HI)
    rect(im, 6, 63, 25, 65, GLD_HI)
    # Stylized golden crest + lettering bars
    rect(im, 11, 33, 20, 41, GLD_MD, outline=GLD_DK)
    rect(im, 13, 35, 18, 39, GLD_HI)
    for ly in (45, 50, 55, 59):
        rect(im, 9, ly, 22, ly + 2, GLD_HI if ly in (45, 55) else WHT_HI)
    im.save(os.path.join(PROP_DIR, "prop_gerbang_arch.png"))
    return im


# =====================================================================
# 3. JAVANESE PENDOPO GAZEBO (84x78) — Tiered Tiles, Wood Lattice & Warm Lantern!
# =====================================================================
def make_gazebo() -> Image.Image:
    im = Image.new("RGBA", (84, 78), T)
    d = ImageDraw.Draw(im)
    alpha_rect(im, 6, 60, 79, 75, SHD)

    # Raised 2-step batu candi & sandstone pendopo platform
    draw_candi_tex(im, 8, 56, 75, 71)
    rect(im, 10, 51, 73, 62, SAND_MD, outline=OUT_STONE)
    rect(im, 12, 52, 71, 55, SAND_HI)
    # Front stone step
    rect(im, 30, 66, 53, 73, SAND_HI, outline=OUT_STONE)
    rect(im, 31, 70, 52, 72, SAND_SD)

    # Shaded interior floor + back wooden railing + cozy bench
    alpha_rect(im, 13, 45, 70, 58, (24, 20, 26, 72))
    rect(im, 16, 44, 67, 50, WOOD_DK, outline=OUT_WOOD)
    for rx in range(20, 65, 6):
        rect(im, rx, 45, rx + 2, 52, WOOD_MD)
    # Carved wooden seating bench inside
    rect(im, 22, 52, 61, 57, WOOD_HI, outline=OUT_WOOD)
    rect(im, 23, 55, 60, 57, WOOD_MD)
    rect(im, 25, 57, 28, 61, WOOD_DK)
    rect(im, 55, 57, 58, 61, WOOD_DK)

    # 4 Carved Teak Pillars (back 2 shaded, front 2 sunlit)
    for px0, c1, c2 in ((14, WOOD_MD, WOOD_HI), (65, WOOD_DK, WOOD_MD)):
        rect(im, px0, 35, px0 + 4, 65, c1, outline=OUT_WOOD)
        rect(im, px0 + 1, 36, px0 + 2, 64, c2)
        rect(im, px0 - 1, 63, px0 + 5, 66, SAND_HI, outline=OUT_STONE)
    # Decorative eaves corbel brackets & warm glowing hanging brass lantern!
    rect(im, 14, 35, 69, 38, WOOD_DK, outline=OUT_WOOD)
    rect(im, 41, 38, 42, 42, OUT_METAL)
    oval(im, 38, 41, 45, 48, GLD_HI, outline=GLD_DK)
    px(im, 41, 44, WHT_HI); px(im, 42, 44, WHT_HI)

    # 2-Tier 3/4 Javanese Joglo Maroon Clay Tile Roof!
    # Lower skirt roof
    d.polygon([(42, 12), (4, 37), (80, 37)], fill=MRN_MD, outline=OUT_WOOD)
    d.polygon([(42, 12), (4, 37), (42, 31)], fill=MRN_HI, outline=OUT_WOOD)
    d.polygon([(42, 12), (80, 37), (42, 31)], fill=MRN_DK, outline=OUT_WOOD)
    # Crisp horizontal tile rows across skirt
    for ty in (24, 29, 34):
        t = (ty - 12) / 25.0
        lx = int(42 - 36 * t)
        rx = int(42 + 36 * t)
        d.line([(lx, ty), (rx, ty)], fill=MRN_DK)
    rect(im, 4, 35, 80, 38, MRN_DK, outline=OUT_WOOD)
    # Upper crowning Tajug pyramid cap + golden mustaka finial!
    d.polygon([(42, 3), (24, 22), (60, 22)], fill=MRN_MD, outline=OUT_WOOD)
    d.polygon([(42, 3), (24, 22), (42, 19)], fill=MRN_HI, outline=OUT_WOOD)
    d.polygon([(42, 3), (60, 22), (42, 19)], fill=MRN_DK, outline=OUT_WOOD)
    rect(im, 24, 21, 60, 23, MRN_DK, outline=OUT_WOOD)
    rect(im, 40, 1, 43, 4, GLD_HI, outline=GLD_DK)

    im.save(os.path.join(PROP_DIR, "prop_gazebo.png"))
    return im


# =====================================================================
# 4. ANIMATED CAMPUS FOUNTAIN (4-frame sheet 256x56 + static 64x56!)
# =====================================================================
def _draw_fountain_frame(frame: int) -> Image.Image:
    im = Image.new("RGBA", (64, 56), T)
    d = ImageDraw.Draw(im)
    alpha_oval(im, 3, 32, 61, 53, SHD)

    # Tiered carved granite octagonal/oval basin with masonry joints!
    d.ellipse([4, 17, 60, 50], fill=GRY_MD, outline=OUT_STONE)
    d.ellipse([4, 14, 60, 46], fill=WHT_MD, outline=OUT_STONE)
    d.ellipse([6, 15, 58, 44], fill=WHT_HI)
    # Basin rim stone joints
    for jx, jy in ((32, 14), (32, 46), (8, 30), (56, 30), (16, 18), (48, 18), (16, 42), (48, 42)):
        px(im, jx, jy, GRY_DK)

    # Shimmering multi-tone fountain water pool!
    d.ellipse([9, 18, 55, 42], fill=WAT_DK, outline=OUT_STONE)
    d.ellipse([11, 19, 53, 40], fill=WAT_MD)
    # Animated concentric water ripples expanding outward across 4 frames!
    r_pad = frame * 2
    d.ellipse([15 - r_pad // 2, 22 - r_pad // 3, 49 + r_pad // 2, 38 + r_pad // 3], outline=WAT_HI)
    d.ellipse([21 + (r_pad % 4), 25, 43 - (r_pad % 4), 35], outline=WHT_HI)

    # Central carved stone pedestal & lotus bowl
    d.ellipse([23, 24, 41, 36], fill=WHT_SD, outline=OUT_STONE)
    rect(im, 28, 13, 35, 29, WHT_MD, outline=OUT_STONE)
    rect(im, 29, 14, 31, 28, WHT_HI)
    d.ellipse([21, 13, 43, 22], fill=WHT_HI, outline=OUT_STONE)
    d.ellipse([24, 15, 40, 20], fill=WAT_MD)
    # Golden UNTIDAR spire jet at top!
    rect(im, 30, 7, 33, 16, GLD_MD, outline=GLD_DK)
    rect(im, 31, 6, 32, 13, GLD_HI)

    # Animated sparkling water arcs spraying from top spire & spilling from lotus bowl!
    arc_off = frame % 2
    for side in (-1, 1):
        # Upper jet arcs
        for s in range(1, 9):
            t = s / 8.0
            wx = int(32 + side * (s * 1.1))
            wy = int(5 - math.sin(t * math.pi) * 4 + t * t * 11 + (arc_off if s % 2 == 0 else 0))
            px(im, wx, wy, WHT_HI if (s + frame) % 2 == 0 else WAT_HI)
        # Lower bowl waterfalls splashing into main pool!
        bx = 32 + side * 11
        for wy in range(19, 30):
            if (wy + frame) % 2 == 0:
                px(im, bx, wy, WAT_HI)
            else:
                px(im, bx, wy, WHT_HI)
        # Splash foam ring at impact point
        px(im, bx - 1, 30 + arc_off, WHT_HI)
        px(im, bx + 1, 30 + (1 - arc_off), WAT_HI)
    return im


def make_fountain() -> Image.Image:
    sheet = Image.new("RGBA", (64 * 4, 56), T)
    f0 = None
    for i in range(4):
        fi = _draw_fountain_frame(i)
        if i == 0:
            f0 = fi
        sheet.alpha_composite(fi, (i * 64, 0))
    sheet.save(os.path.join(PROP_DIR, "prop_fountain_sheet.png"))
    f0.save(os.path.join(PROP_DIR, "prop_fountain.png"))
    return f0


# =====================================================================
# 5. ANIMATED FLAGPOLE — WAVING BENDERA MERAH PUTIH (4-frame 144x76!)
# =====================================================================
def _draw_flagpole_frame(frame: int) -> Image.Image:
    im = Image.new("RGBA", (36, 76), T)
    alpha_oval(im, 4, 64, 24, 74, SHD)

    # Stepped granite & batu-candi monument plinth + gold plaque
    draw_candi_tex(im, 5, 62, 21, 70)
    rect(im, 7, 56, 19, 63, WHT_MD, outline=OUT_STONE)
    rect(im, 8, 57, 18, 59, WHT_HI)
    rect(im, 10, 64, 16, 67, GLD_MD, outline=GLD_DK)

    # Gleaming brushed-steel pole + rope + gold ball finial
    rect(im, 12, 7, 14, 57, WHT_SD, outline=OUT_METAL)
    rect(im, 12, 8, 13, 56, WHT_HI)
    rect(im, 11, 24, 11, 54, GRY_HI) # pulley cord
    oval(im, 11, 3, 15, 7, GLD_HI, outline=GLD_DK)

    # Smooth 4-frame waving Bendera Merah Putih with cloth highlight & shadow folds!
    phase = frame * (math.pi * 0.5)
    flag_w = 18
    for dx in range(flag_w):
        t = dx / float(flag_w)
        wave = math.sin(t * math.pi * 2.0 - phase) * (1.8 * t + 0.4)
        slope = math.cos(t * math.pi * 2.0 - phase)
        wy = int(round(10 + wave))
        fx = 15 + dx
        # Top half: Red (Merah) with sunlit/shaded fold contrast
        rc = RED_HI if slope > 0.2 else (RED_DK if slope < -0.35 else RED_MD)
        # Bottom half: White (Putih) with cloth shadow fold
        wc = WHT_HI if slope > 0.1 else (WHT_SD if slope < -0.25 else WHT_MD)
        px(im, fx, wy - 1, OUT_WOOD)
        for dy in range(0, 6):
            px(im, fx, wy + dy, rc)
        for dy in range(6, 12):
            px(im, fx, wy + dy, wc)
        px(im, fx, wy + 12, OUT_STONE)
    # Flag right tip outline
    end_y = int(round(10 + math.sin(math.pi * 2.0 - phase) * 2.2))
    for dy in range(0, 12):
        px(im, 15 + flag_w, end_y + dy, OUT_STONE)
    return im


def make_flagpole() -> Image.Image:
    sheet = Image.new("RGBA", (36 * 4, 76), T)
    f0 = None
    for i in range(4):
        fi = _draw_flagpole_frame(i)
        if i == 0:
            f0 = fi
        sheet.alpha_composite(fi, (i * 36, 0))
    sheet.save(os.path.join(PROP_DIR, "prop_flagpole_sheet.png"))
    f0.save(os.path.join(PROP_DIR, "prop_flagpole.png"))
    return f0


# =====================================================================
# 6. LIVELY KANTIN UMBRELLA TABLE (48x44) — Octagonal Ribs, Plates & Cups!
# =====================================================================
def make_kantin_table() -> Image.Image:
    im = Image.new("RGBA", (48, 44), T)
    d = ImageDraw.Draw(im)
    alpha_oval(im, 5, 29, 43, 42, SHD)

    # 3 Wooden café stools around table
    for sx, sy in ((5, 27), (35, 27), (20, 34)):
        rect(im, sx, sy, sx + 7, sy + 4, WOOD_HI, outline=OUT_WOOD)
        rect(im, sx + 1, sy + 4, sx + 2, sy + 8, WOOD_DK)
        rect(im, sx + 5, sy + 4, sx + 6, sy + 8, WOOD_DK)

    # Round shaded teak tabletop + center pole
    rect(im, 22, 22, 25, 36, WOOD_DK, outline=OUT_WOOD)
    oval(im, 11, 22, 37, 34, WOOD_MD, outline=OUT_WOOD)
    oval(im, 13, 23, 35, 32, WOOD_HI)
    # Miniature food plates & iced-tea cups on table (storytelling!)
    rect(im, 15, 26, 19, 29, WHT_HI, outline=GRY_MD)
    px(im, 17, 27, ORG_MD) # nasi goreng / lauk!
    rect(im, 29, 25, 31, 29, BLU_HI, outline=OUT_METAL) # es teh cup
    px(im, 30, 26, ORG_HI)

    # 8-Panel Octagonal Sun Parasol Umbrella (Terracotta Orange + Warm Cream ribs!)
    oval(im, 4, 5, 44, 24, ORG_DK, outline=OUT_WOOD)
    oval(im, 5, 4, 43, 21, ORG_MD)
    # Cream alternating wedges
    d.polygon([(24, 11), (10, 7), (20, 4)], fill=SAND_HI)
    d.polygon([(24, 11), (38, 7), (28, 4)], fill=SAND_HI)
    d.polygon([(24, 11), (6, 15), (12, 20)], fill=SAND_MD)
    d.polygon([(24, 11), (42, 15), (36, 20)], fill=SAND_MD)
    # Crisp rib lines & wooden finial button
    for rx, ry in ((10, 7), (38, 7), (6, 15), (42, 15), (24, 4), (24, 21)):
        d.line([(24, 11), (rx, ry)], fill=ORG_DK)
    oval(im, 21, 8, 27, 13, GLD_HI, outline=OUT_WOOD)

    im.save(os.path.join(PROP_DIR, "prop_kantin_table.png"))
    return im


# =====================================================================
# 7. ARCHITECTURAL STONE PLANTER BOX (44x26)
# =====================================================================
def make_planter_box() -> Image.Image:
    im = Image.new("RGBA", (44, 26), T)
    alpha_rect(im, 4, 18, 41, 24, SHD)
    # Batu candi & sandstone masonry planter trough
    draw_candi_tex(im, 4, 13, 39, 22)
    rect(im, 3, 11, 40, 14, SAND_HI, outline=OUT_STONE)
    rect(im, 4, 13, 39, 14, SAND_SD)
    # Organic layered ornamental foliage + bright tropical flowers!
    for fx, fy, rx, ry, c in (
        (11, 10, 7, 5, GRN_DK), (22, 10, 9, 5, GRN_DK), (33, 10, 7, 5, GRN_DK),
        (11, 8,  6, 5, GRN_MD), (22, 7,  8, 5, GRN_MD), (33, 8,  6, 5, GRN_MD),
        (10, 6,  4, 3, GRN_HI), (21, 5,  6, 3, GRN_HI), (32, 6,  4, 3, GRN_HI),
    ):
        oval(im, fx - rx, fy - ry, fx + rx, fy + ry, c, outline=OUT_GREEN if c == GRN_DK else None)
    for bx, by, bc in ((9, 7, RED_HI), (16, 5, GLD_HI), (23, 8, RED_HI), (29, 5, (242, 118, 174, 255)), (34, 8, GLD_HI)):
        rect(im, bx, by, bx + 1, by + 1, bc)
        px(im, bx, by, WHT_HI)
    im.save(os.path.join(PROP_DIR, "prop_planter_box.png"))
    return im


# =====================================================================
# 8. 3-BIN STEEL-FRAME CAMPUS RECYCLING STATION (36x24)
# =====================================================================
def make_trash_bins() -> Image.Image:
    im = Image.new("RGBA", (36, 24), T)
    alpha_rect(im, 3, 18, 33, 22, SHD)
    # Dark steel pipe stand frame
    rect(im, 3, 5, 4, 20, OUT_METAL)
    rect(im, 31, 5, 32, 20, OUT_METAL)
    rect(im, 3, 14, 32, 15, GRY_DK)
    rect(im, 2, 2, 33, 5, GRY_HI, outline=OUT_METAL) # rain canopy bar
    # 3 Shaded curved-hood recycling bins (Organic / Anorganic / B3)
    specs = [(6, GRN_HI, GRN_MD, GRN_DK), (15, GLD_HI, GLD_MD, GLD_DK), (24, RED_HI, RED_MD, RED_DK)]
    for bx, c_hi, c_md, c_dk in specs:
        rect(im, bx, 7, bx + 6, 18, c_md, outline=OUT_METAL)
        rect(im, bx + 1, 8, bx + 2, 17, c_hi)
        rect(im, bx + 5, 8, bx + 5, 17, c_dk)
        # Slotted curved lid opening + crisp miniature icon dot
        rect(im, bx + 1, 6, bx + 5, 8, WHT_MD, outline=OUT_METAL)
        rect(im, bx + 2, 11, bx + 4, 13, WHT_HI)
    im.save(os.path.join(PROP_DIR, "prop_trash_bins.png"))
    return im


# =====================================================================
# 9. MODERN HALTE KAMPUS / BUS SHELTER (76x52)
# =====================================================================
def make_bus_shelter() -> Image.Image:
    im = Image.new("RGBA", (76, 52), T)
    alpha_rect(im, 4, 41, 73, 50, SHD)
    # Concrete raised transit platform
    rect(im, 4, 38, 71, 46, WHT_SD, outline=OUT_STONE)
    rect(im, 5, 39, 70, 41, WHT_HI)
    # Back glass panels + colorful campus route map board!
    rect(im, 8, 17, 67, 40, BLU_HI, outline=OUT_METAL)
    for gx in (28, 48):
        rect(im, gx, 17, gx + 1, 40, GRY_DK)
    rect(im, 11, 20, 25, 32, WHT_HI, outline=OUT_METAL)
    rect(im, 13, 22, 23, 24, NAVY)
    rect(im, 13, 26, 20, 29, GRN_MD)
    rect(im, 21, 26, 23, 30, GLD_MD)
    # Slatted teak waiting bench inside
    rect(im, 31, 31, 64, 38, WOOD_MD, outline=OUT_WOOD)
    rect(im, 32, 32, 63, 34, WOOD_HI)
    rect(im, 34, 38, 36, 42, OUT_METAL); rect(im, 59, 38, 61, 42, OUT_METAL)
    # Brushed steel columns & sloped modern curved glass-and-navy canopy
    rect(im, 6, 15, 9, 43, GRY_DK, outline=OUT_METAL)
    rect(im, 66, 15, 69, 43, GRY_DK, outline=OUT_METAL)
    rect(im, 3, 5, 72, 17, BLU_MD, outline=OUT_METAL)
    rect(im, 4, 6, 71, 10, BLU_HI)
    rect(im, 4, 14, 71, 16, NAVY)
    # Gold "HALTE UNTIDAR" sign strip
    rect(im, 20, 8, 55, 13, GLD_MD, outline=OUT_METAL)
    rect(im, 22, 9, 53, 11, GLD_HI)
    im.save(os.path.join(PROP_DIR, "prop_bus_shelter.png"))
    return im


# =====================================================================
# 10. MODERN ATM CENTER BOOTH (40x48)
# =====================================================================
def make_atm_booth() -> Image.Image:
    im = Image.new("RGBA", (40, 48), T)
    alpha_rect(im, 4, 39, 37, 46, SHD)
    # Granite threshold step
    rect(im, 5, 41, 34, 44, WHT_MD, outline=OUT_STONE)
    # Sloped navy & gold pavilion roof
    rect(im, 3, 4, 36, 14, NAVY, outline=OUT_METAL)
    rect(im, 4, 5, 35, 8, BLU_MD)
    rect(im, 8, 9, 31, 12, GLD_HI)
    # Brushed steel frame + glass booth showing glowing cyan ATM console inside!
    rect(im, 5, 14, 34, 41, BLU_DK, outline=OUT_METAL)
    rect(im, 8, 16, 31, 40, BLU_HI, outline=OUT_METAL)
    # ATM kiosk machine inside
    rect(im, 13, 19, 26, 39, GRY_DK, outline=OUT_METAL)
    rect(im, 15, 21, 24, 28, (98, 232, 255, 255), outline=NAVY) # glowing screen!
    rect(im, 16, 22, 21, 24, WHT_HI)
    rect(im, 15, 30, 24, 33, GRY_HI, outline=OUT_METAL) # keypad
    rect(im, 22, 28, 24, 29, GRN_HI) # card slot LED!
    im.save(os.path.join(PROP_DIR, "prop_atm_booth.png"))
    return im


# =====================================================================
# 11. CRISP PARKING SIGN (22x38) & 12. RPG CAMPUS WAYFINDER SIGNPOST (34x42)
# =====================================================================
def make_parking_sign() -> Image.Image:
    im = Image.new("RGBA", (22, 38), T)
    alpha_oval(im, 6, 31, 16, 36, SHD)
    rect(im, 8, 30, 13, 34, GRY_MD, outline=OUT_STONE)
    rect(im, 10, 15, 11, 31, WHT_SD, outline=OUT_METAL)
    rect(im, 3, 3, 18, 18, BLU_MD, outline=OUT_METAL)
    rect(im, 4, 4, 17, 17, BLU_MD, outline=WHT_HI)
    rect(im, 7, 6, 9, 15, WHT_HI)
    rect(im, 9, 6, 13, 8, WHT_HI)
    rect(im, 12, 7, 13, 11, WHT_HI)
    rect(im, 9, 10, 12, 11, WHT_HI)
    im.save(os.path.join(PROP_DIR, "prop_parking_sign.png"))
    return im


def make_signpost_rpg() -> Image.Image:
    """Charming Zelda/CrossCode wooden & gold directional campus wayfinder signpost!"""
    im = Image.new("RGBA", (34, 42), T)
    d = ImageDraw.Draw(im)
    alpha_oval(im, 8, 34, 26, 40, SHD)
    # Stone base collar + sturdy wooden post
    rect(im, 12, 33, 21, 37, CANDI_MD, outline=OUT_STONE)
    rect(im, 15, 8, 18, 34, WOOD_MD, outline=OUT_WOOD)
    rect(im, 16, 9, 16, 33, WOOD_HI)
    rect(im, 14, 6, 19, 9, GLD_MD, outline=OUT_WOOD) # brass finial cap!
    # Right-pointing top arrow board (Guild / Rektorat!)
    d.polygon([(9, 11), (28, 11), (32, 14), (28, 17), (9, 17)], fill=WOOD_HI, outline=OUT_WOOD)
    rect(im, 11, 13, 26, 15, WOOD_MD)
    rect(im, 13, 13, 23, 14, GLD_HI)
    # Left-pointing lower arrow board (GKU / Kantin!)
    d.polygon([(25, 20), (6, 20), (2, 23), (6, 26), (25, 26)], fill=WOOD_HI, outline=OUT_WOOD)
    rect(im, 8, 22, 23, 24, WOOD_MD)
    rect(im, 10, 22, 20, 23, WHT_HI)
    im.save(os.path.join(PROP_DIR, "prop_signpost_rpg.png"))
    return im


# =====================================================================
# 13-15. UPGRADED SHARED CAMPUS OBJECTS (Monument, Street Lamp, Park Bench!)
# =====================================================================
def make_untidar_monument() -> Image.Image:
    """Grand Granite & Gold 'UNIVERSITAS TIDAR' Landmark Monument (replaces crude gate sign)."""
    im = Image.new("RGBA", (74, 44), T)
    alpha_rect(im, 4, 34, 71, 42, SHD)
    # 2-Step granite plinth
    rect(im, 4, 34, 69, 40, CANDI_MD, outline=OUT_STONE)
    rect(im, 6, 31, 67, 35, SAND_MD, outline=OUT_STONE)
    rect(im, 7, 32, 66, 33, SAND_HI)
    # Flanking batu-candi pillars with golden capitals
    for px0 in (7, 57):
        draw_candi_tex(im, px0, 10, px0 + 9, 32)
        rect(im, px0 - 1, 7, px0 + 10, 11, GLD_MD, outline=OUT_STONE)
        rect(im, px0, 8, px0 + 9, 9, GLD_HI)
    # Ornate center navy-granite inscription tablet + carved gold UNTIDAR emblem!
    rect(im, 17, 12, 56, 31, GLD_MD, outline=OUT_STONE)
    rect(im, 19, 14, 54, 29, NAVY, outline=GLD_DK)
    # Gold crest emblem at top center + readable pixel inscription bars
    oval(im, 33, 15, 40, 21, GLD_MD, outline=GLD_DK)
    rect(im, 35, 16, 38, 19, GLD_HI)
    for lx in range(22, 51, 4):
        rect(im, lx, 23, lx + 2, 25, GLD_HI)
    rect(im, 25, 27, 48, 28, WHT_HI)
    # Decorative corner shrubs hugging base
    for bx in (7, 62):
        oval(im, bx - 3, 29, bx + 5, 36, GRN_MD, outline=OUT_GREEN)
        px(im, bx, 31, GRN_HI); px(im, bx + 2, 32, RED_HI)
    im.save(os.path.join(OBJ_DIR, "campus_gate_sign.png"))
    return im


def make_lamp_post() -> Image.Image:
    """Ornate Cast-Iron Colonial Campus Street Lamp with Warm Golden Glass Lantern!"""
    im = Image.new("RGBA", (22, 48), T)
    alpha_oval(im, 5, 41, 17, 47, SHD)
    # Fluted cast-iron base & tapered pole
    rect(im, 7, 39, 14, 44, CANDI_DK, outline=OUT_METAL)
    rect(im, 8, 36, 13, 40, GRY_DK, outline=OUT_METAL)
    rect(im, 10, 16, 11, 37, GRY_DK, outline=OUT_METAL)
    rect(im, 10, 17, 10, 36, GRY_HI)
    # Decorative scroll collar beneath lantern
    rect(im, 8, 15, 13, 17, OUT_METAL)
    # Soft warm ambient glow halo around glass lantern!
    alpha_oval(im, 1, 2, 20, 20, (255, 224, 120, 56))
    # Hexagonal glass lantern cage + cap + gold finial
    rect(im, 6, 6, 15, 15, GLD_MD, outline=OUT_METAL)
    rect(im, 7, 7, 14, 14, GLD_HI)
    rect(im, 9, 8, 12, 12, WHT_HI)
    rect(im, 5, 4, 16, 6, OUT_METAL)
    rect(im, 7, 2, 14, 4, GRY_DK, outline=OUT_METAL)
    rect(im, 10, 1, 11, 2, GLD_HI)
    im.save(os.path.join(OBJ_DIR, "lamp_post.png"))
    return im


def make_campus_bench() -> Image.Image:
    """Detailed Teakwood & Cast-Iron Park Bench with Armrests & Ground Shadow!"""
    im = Image.new("RGBA", (36, 24), T)
    alpha_rect(im, 3, 17, 33, 22, SHD)
    # Cast-iron side legs & curved armrests
    for lx in (4, 30):
        rect(im, lx, 6, lx + 1, 19, OUT_METAL)
        rect(im, lx - 1, 10, lx + 2, 12, GRY_DK)
    # 2 Shaded teak backrest slats
    for by in (5, 9):
        rect(im, 5, by, 30, by + 2, WOOD_MD, outline=OUT_WOOD)
        rect(im, 6, by, 29, by, WOOD_HI)
    # Seat bench plank with wood-grain highlight & front lip shadow
    rect(im, 4, 13, 31, 17, WOOD_HI, outline=OUT_WOOD)
    rect(im, 5, 16, 30, 16, WOOD_DK)
    px(im, 12, 14, WOOD_MD); px(im, 23, 15, WOOD_MD)
    im.save(os.path.join(OBJ_DIR, "campus_bench.png"))
    return im


# =====================================================================
# 16-21. AUTHENTIC 3/4 TOP-DOWN CAMPUS VEHICLES (Scooters, 3 Cars, Bus!)
# =====================================================================
def _make_motor_row_h_variant(filename: str, palettes: list) -> Image.Image:
    """4 Detailed 3/4 Top-Down Indonesian Student Scooters parked in a neat row!"""
    im = Image.new("RGBA", (76, 34), T)
    for i, (hi, md, dk) in enumerate(palettes):
        ox = 3 + i * 18
        alpha_oval(im, ox + 1, 24, ox + 14, 32, SHD)
        # Rear & front dark tires + alloy hub
        rect(im, ox + 5, 22, ox + 9, 29, TIRE, outline=OUT_METAL)
        px(im, ox + 7, 26, GRY_HI)
        # Scooter body fairing + floorboard + quilted black leather seat
        rect(im, ox + 3, 10, ox + 11, 24, md, outline=OUT_METAL)
        rect(im, ox + 4, 11, ox + 6, 22, hi)
        rect(im, ox + 9, 12, ox + 10, 23, dk)
        rect(im, ox + 4, 15, ox + 10, 22, TIRE, outline=GRY_DK) # leather seat
        rect(im, ox + 5, 16, ox + 8, 17, GRY_MD)
        # Handlebars, chrome mirrors, glowing headlamp & white plate!
        rect(im, ox + 1, 7, ox + 13, 10, GRY_DK, outline=OUT_METAL)
        px(im, ox + 1, 5, GRY_HI); px(im, ox + 13, 5, GRY_HI) # side mirrors!
        rect(im, ox + 5, 5, ox + 9, 9, hi, outline=OUT_METAL)
        rect(im, ox + 6, 6, ox + 8, 7, GLD_HI) # headlight
        rect(im, ox + 5, 25, ox + 9, 26, WHT_HI) # rear license plate!
    im.save(os.path.join(PROP_DIR, filename))
    return im


def make_motor_row_h() -> Image.Image:
    return _make_motor_row_h_variant("veh_motor_row_h.png", [
        (RED_HI, RED_MD, RED_DK),
        (BLU_HI, BLU_MD, BLU_DK),
        (WHT_HI, WHT_MD, WHT_SD),
        (GRY_HI, GRY_MD, GRY_DK),
    ])


def make_motor_row_h_alt() -> Image.Image:
    return _make_motor_row_h_variant("veh_motor_row_h_alt.png", [
        ((72, 176, 134, 255), (42, 132, 96, 255), (24, 84, 62, 255)),     # emerald scooter
        ((246, 226, 176, 255), (214, 186, 124, 255), (156, 128, 76, 255)),# retro cream vespa
        ((82, 90, 110, 255), (46, 52, 68, 255), (26, 30, 42, 255)),       # matte black
        ((232, 142, 72, 255), (192, 98, 42, 255), (132, 60, 24, 255)),    # sporty orange
    ])


def make_motor_row_h_warm() -> Image.Image:
    return _make_motor_row_h_variant("veh_motor_row_h_warm.png", [
        (GLD_HI, GLD_MD, GLD_DK),                                         # mustard yellow
        ((88, 184, 206, 255), (52, 138, 166, 255), (28, 88, 112, 255)),   # sky teal
        (MRN_HI, MRN_MD, MRN_DK),                                         # campus maroon
        (WHT_HI, GRY_HI, GRY_MD),                                         # glossy silver
    ])


def make_motor_pair_h() -> Image.Image:
    """2 Organic Staggered Student Scooters for tight end-caps & corners (40x34)!"""
    im = Image.new("RGBA", (40, 34), T)
    palettes = [
        ((88, 184, 206, 255), (52, 138, 166, 255), (28, 88, 112, 255)),
        ((232, 142, 72, 255), (192, 98, 42, 255), (132, 60, 24, 255)),
    ]
    for i, (hi, md, dk) in enumerate(palettes):
        ox = 3 + i * 19
        dy = 0 if i == 0 else 1
        alpha_oval(im, ox + 1, 24 + dy, ox + 14, 32 + dy, SHD)
        rect(im, ox + 5, 22 + dy, ox + 9, 29 + dy, TIRE, outline=OUT_METAL)
        px(im, ox + 7, 26 + dy, GRY_HI)
        rect(im, ox + 3, 10 + dy, ox + 11, 24 + dy, md, outline=OUT_METAL)
        rect(im, ox + 4, 11 + dy, ox + 6, 22 + dy, hi)
        rect(im, ox + 9, 12 + dy, ox + 10, 23 + dy, dk)
        rect(im, ox + 4, 15 + dy, ox + 10, 22 + dy, TIRE, outline=GRY_DK)
        rect(im, ox + 5, 16 + dy, ox + 8, 17 + dy, GRY_MD)
        rect(im, ox + 1, 7 + dy, ox + 13, 10 + dy, GRY_DK, outline=OUT_METAL)
        px(im, ox + 1, 5 + dy, GRY_HI); px(im, ox + 13, 5 + dy, GRY_HI)
        rect(im, ox + 5, 5 + dy, ox + 9, 9 + dy, hi, outline=OUT_METAL)
        rect(im, ox + 6, 6 + dy, ox + 8, 7 + dy, GLD_HI)
        rect(im, ox + 5, 25 + dy, ox + 9, 26 + dy, WHT_HI)
    im.save(os.path.join(PROP_DIR, "veh_motor_pair_h.png"))
    return im


def make_motor_single_v() -> Image.Image:
    """Single Organic Parked Student Scooter facing right (38x24)!"""
    im = Image.new("RGBA", (38, 24), T)
    hi, md, dk = (MRN_HI, MRN_MD, MRN_DK)
    oy = 3
    alpha_oval(im, 4, oy + 12, 34, oy + 19, SHD)
    oval(im, 4, oy + 8, 12, oy + 16, TIRE, outline=OUT_METAL)
    px(im, 8, oy + 12, GRY_HI)
    oval(im, 25, oy + 8, 33, oy + 16, TIRE, outline=OUT_METAL)
    px(im, 29, oy + 12, GRY_HI)
    rect(im, 5, oy + 11, 13, oy + 13, GRY_MD, outline=OUT_METAL)
    rect(im, 6, oy + 5, 29, oy + 13, md, outline=OUT_METAL)
    rect(im, 7, oy + 6, 24, oy + 8, hi)
    rect(im, 8, oy + 11, 27, oy + 12, dk)
    rect(im, 9, oy + 3, 20, oy + 7, TIRE, outline=OUT_METAL)
    rect(im, 10, oy + 4, 17, oy + 5, GRY_MD)
    rect(im, 23, oy + 1, 29, oy + 11, md, outline=OUT_METAL)
    rect(im, 24, oy + 2, 27, oy + 5, hi)
    px(im, 24, oy, GRY_HI)
    rect(im, 29, oy + 4, 31, oy + 7, GLD_HI, outline=OUT_METAL)
    rect(im, 5, oy + 6, 6, oy + 8, RED_HI)
    im.save(os.path.join(PROP_DIR, "veh_motor_single_v.png"))
    return im


def _make_motor_row_v_variant(filename: str, palettes: list, flip_left: bool = False) -> Image.Image:
    """3 Detailed 3/4 Top-Down Student Scooters parked horizontally (side-angle bays)!"""
    im = Image.new("RGBA", (38, 64), T)
    for i, (hi, md, dk) in enumerate(palettes):
        oy = 3 + i * 20
        alpha_oval(im, 4, oy + 12, 34, oy + 19, SHD)
        # Front & rear wheels with alloy rim glint
        oval(im, 4, oy + 8, 12, oy + 16, TIRE, outline=OUT_METAL)
        px(im, 8, oy + 12, GRY_HI)
        oval(im, 25, oy + 8, 33, oy + 16, TIRE, outline=OUT_METAL)
        px(im, 29, oy + 12, GRY_HI)
        # Exhaust muffler & rear body fairing
        rect(im, 5, oy + 11, 13, oy + 13, GRY_MD, outline=OUT_METAL)
        rect(im, 6, oy + 5, 29, oy + 13, md, outline=OUT_METAL)
        rect(im, 7, oy + 6, 24, oy + 8, hi)
        rect(im, 8, oy + 11, 27, oy + 12, dk)
        # Leather seat + front leg shield + handlebars + mirror + headlight!
        rect(im, 9, oy + 3, 20, oy + 7, TIRE, outline=OUT_METAL)
        rect(im, 10, oy + 4, 17, oy + 5, GRY_MD)
        rect(im, 23, oy + 1, 29, oy + 11, md, outline=OUT_METAL)
        rect(im, 24, oy + 2, 27, oy + 5, hi)
        px(im, 24, oy, GRY_HI) # mirror!
        rect(im, 29, oy + 4, 31, oy + 7, GLD_HI, outline=OUT_METAL) # headlight
        rect(im, 5, oy + 6, 6, oy + 8, RED_HI) # taillight
    if flip_left:
        im = im.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    im.save(os.path.join(PROP_DIR, filename))
    return im


def make_motor_row_v() -> Image.Image:
    return _make_motor_row_v_variant("veh_motor_row_v.png", [
        (BLU_HI, BLU_MD, BLU_DK),
        (RED_HI, RED_MD, RED_DK),
        (GLD_HI, GLD_MD, GLD_DK),
    ])


def make_motor_row_v_alt() -> Image.Image:
    return _make_motor_row_v_variant("veh_motor_row_v_alt.png", [
        (WHT_HI, WHT_MD, WHT_SD),
        ((72, 176, 134, 255), (42, 132, 96, 255), (24, 84, 62, 255)),
        ((82, 90, 110, 255), (46, 52, 68, 255), (26, 30, 42, 255)),
    ])


def make_motor_row_v_left() -> Image.Image:
    return _make_motor_row_v_variant("veh_motor_row_v_left.png", [
        ((232, 142, 72, 255), (192, 98, 42, 255), (132, 60, 24, 255)),
        (WHT_HI, WHT_MD, WHT_SD),
        (BLU_HI, BLU_MD, BLU_DK),
    ], flip_left=True)


def make_motor_row_v_left_alt() -> Image.Image:
    return _make_motor_row_v_variant("veh_motor_row_v_left_alt.png", [
        ((72, 176, 134, 255), (42, 132, 96, 255), (24, 84, 62, 255)),
        (MRN_HI, MRN_MD, MRN_DK),
        ((246, 226, 176, 255), (214, 186, 124, 255), (156, 128, 76, 255)),
    ], flip_left=True)


def _make_car_34(filename: str, hi: tuple, md: tuple, dk: tuple) -> Image.Image:
    """Authentic 3/4 Top-Down Campus Sedan / MPV (56x34) with Roof, Glass Reflections & Rims!"""
    im = Image.new("RGBA", (56, 34), T)
    alpha_rect(im, 4, 24, 53, 32, SHD)

    # Tires + alloy hubcaps
    for wx in (9, 38):
        oval(im, wx, 22, wx + 9, 30, TIRE, outline=OUT_METAL)
        oval(im, wx + 2, 24, wx + 7, 28, GRY_HI)
        px(im, wx + 4, 26, GRY_DK)

    # Lower car body chassis + chrome door trim + wheel arches
    rect(im, 4, 13, 51, 26, md, outline=OUT_METAL)
    rect(im, 5, 14, 50, 17, hi)  # hood & trunk sunlit ridge
    rect(im, 5, 22, 50, 25, dk)  # lower rocker panel shade
    rect(im, 6, 19, 49, 20, dk)  # side belt line
    # Door seam & handles
    rect(im, 27, 14, 27, 24, dk)
    rect(im, 22, 17, 24, 18, GRY_HI); rect(im, 32, 17, 34, 18, GRY_HI)

    # 3/4 Top-Down Cabin Greenhouse & Sunlit Roof Deck!
    rect(im, 13, 3, 41, 15, hi, outline=OUT_METAL)
    rect(im, 15, 5, 38, 9, hi) # roof specular plane
    # Front & side tinted windshields with crisp diagonal sky glare
    rect(im, 35, 6, 42, 14, BLU_DK, outline=OUT_METAL)
    rect(im, 36, 7, 40, 11, BLU_MD)
    px(im, 37, 8, BLU_HI); px(im, 38, 9, BLU_HI)
    # Side cabin windows (2 bays)
    rect(im, 15, 9, 25, 14, BLU_DK, outline=OUT_METAL)
    rect(im, 16, 10, 21, 12, BLU_MD); px(im, 17, 10, BLU_HI)
    rect(im, 27, 9, 34, 14, BLU_DK, outline=OUT_METAL)
    rect(im, 28, 10, 32, 12, BLU_MD); px(im, 29, 10, BLU_HI)

    # Side mirror, headlights, front bumper grille, taillights!
    rect(im, 35, 13, 37, 15, hi, outline=OUT_METAL)
    rect(im, 49, 15, 52, 19, GLD_HI, outline=OUT_METAL) # headlight
    rect(im, 50, 21, 52, 24, GRY_DK) # front grille
    rect(im, 3, 15, 6, 19, RED_HI, outline=OUT_METAL) # taillight

    im.save(os.path.join(PROP_DIR, filename))
    return im


def make_campus_bus() -> Image.Image:
    """Iconic 3/4 Top-Down UNTIDAR Campus Bus (104x46) — Roof AC Pods, Panorama Glass & Livery!"""
    im = Image.new("RGBA", (104, 46), T)
    alpha_rect(im, 5, 35, 100, 44, SHD)

    # Twin heavy bus wheels with bright alloy rims
    for wx in (17, 74):
        oval(im, wx, 32, wx + 12, 43, TIRE, outline=OUT_METAL)
        oval(im, wx + 3, 35, wx + 9, 40, GRY_HI)
        px(im, wx + 6, 37, GRY_DK)

    # Main 3/4 Bus Body (Top sunlit roof deck y=5..13 + Side profile y=13..37!)
    rect(im, 5, 12, 97, 37, WHT_MD, outline=OUT_METAL)
    # Visible 3/4 Roof Deck + Twin Roof AC Pods!
    rect(im, 8, 5, 94, 13, WHT_HI, outline=OUT_METAL)
    rect(im, 24, 3, 46, 10, GRY_HI, outline=OUT_METAL)
    rect(im, 26, 5, 44, 8, WHT_HI)
    rect(im, 56, 3, 76, 10, GRY_HI, outline=OUT_METAL)
    rect(im, 58, 5, 74, 8, WHT_HI)

    # Signature UNTIDAR Gold + Maroon Sweeping Livery Stripes!
    rect(im, 6, 26, 96, 30, GLD_MD)
    rect(im, 6, 26, 96, 27, GLD_HI)
    rect(im, 6, 30, 96, 35, MRN_MD)
    rect(im, 6, 34, 96, 36, MRN_DK)

    # 5 Panoramic Tinted Side Windows with Diagonal Sky Reflections + Entry Door!
    for wx in range(10, 72, 13):
        rect(im, wx, 14, wx + 10, 25, BLU_DK, outline=OUT_METAL)
        rect(im, wx + 1, 15, wx + 9, 21, BLU_MD)
        rect(im, wx + 2, 15, wx + 4, 18, BLU_HI)
    # Passenger automatic folding glass door near front
    rect(im, 76, 15, 84, 35, BLU_DK, outline=OUT_METAL)
    rect(im, 77, 16, 80, 26, BLU_HI); rect(im, 81, 16, 83, 26, BLU_MD)
    # Wide curved front windshield + wipers + side mirror!
    rect(im, 87, 13, 97, 26, BLU_DK, outline=OUT_METAL)
    rect(im, 89, 14, 96, 23, BLU_MD)
    rect(im, 91, 15, 95, 19, BLU_HI)
    rect(im, 97, 16, 100, 20, GRY_DK, outline=OUT_METAL) # bus mirror arm!
    # Headlights, front bumper & taillights
    rect(im, 94, 29, 98, 33, GLD_HI, outline=OUT_METAL)
    rect(im, 4, 27, 6, 33, RED_HI, outline=OUT_METAL)

    im.save(os.path.join(PROP_DIR, "veh_campus_bus.png"))
    return im


def main() -> None:
    items = [
        ("Gerbang Pillar", make_gerbang_pillar()),
        ("Gerbang Arch", make_gerbang_arch()),
        ("Gazebo Pendopo", make_gazebo()),
        ("Fountain (4f)", make_fountain()),
        ("Flagpole (4f)", make_flagpole()),
        ("Kantin Table", make_kantin_table()),
        ("Planter Box", make_planter_box()),
        ("Trash 3-Bin", make_trash_bins()),
        ("Bus Shelter", make_bus_shelter()),
        ("ATM Booth", make_atm_booth()),
        ("Park Sign", make_parking_sign()),
        ("RPG Signpost", make_signpost_rpg()),
        ("Monument", make_untidar_monument()),
        ("Lamp Post", make_lamp_post()),
        ("Park Bench", make_campus_bench()),
        ("Motor Row H", make_motor_row_h()),
        ("Motor Row H Alt", make_motor_row_h_alt()),
        ("Motor Row H Warm", make_motor_row_h_warm()),
        ("Motor Pair H", make_motor_pair_h()),
        ("Motor Single V", make_motor_single_v()),
        ("Motor Row V", make_motor_row_v()),
        ("Motor Row V Alt", make_motor_row_v_alt()),
        ("Motor Row V Left", make_motor_row_v_left()),
        ("Motor Row V Left Alt", make_motor_row_v_left_alt()),
        ("Car Silver", _make_car_34("veh_car_silver.png", WHT_HI, GRY_HI, GRY_MD)),
        ("Car Navy", _make_car_34("veh_car_navy.png", BLU_MD, NAVY, (18, 28, 56, 255))),
        ("Car Maroon", _make_car_34("veh_car_red.png", RED_HI, RED_MD, RED_DK)),
        ("Campus Bus", make_campus_bus()),
    ]

    # 2x Crisp Zoomed Preview Sheet on warm courtyard backdrop!
    sheet = Image.new("RGBA", (1120, 620), (54, 72, 66, 255))
    ds = ImageDraw.Draw(sheet)
    x, y, row_h = 20, 20, 0
    for label, im in items:
        im2 = im.resize((im.width * 2, im.height * 2), Image.Resampling.NEAREST)
        if x + im2.width > 1100:
            x = 20
            y += row_h + 30
            row_h = 0
        sheet.alpha_composite(im2, (x, y))
        ds.text((x, y + im2.height + 4), label, fill=(255, 240, 174, 255))
        x += max(im2.width, 84) + 20
        row_h = max(row_h, im2.height)

    sheet.save(PREVIEW_PATH)
    print(f"[OK] Generated 21 detailed 16-bit campus props, gate, & 3/4 vehicles. Preview: {PREVIEW_PATH}")


if __name__ == "__main__":
    main()
