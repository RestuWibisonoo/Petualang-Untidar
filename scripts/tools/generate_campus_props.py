#!/usr/bin/env python3
"""
generate_campus_props.py
Generates 18 rich 16-bit pixel-art campus environment props, varied trees, and parked vehicles
plus 3 distinct friendly campus NPC spritesheets (Mahasiswa Almamater Kuning, Mahasiswa Kasual,
and Satpam UNTIDAR) so Kampus Tuguran feels vibrant, varied, and alive!
"""

from __future__ import annotations
import os
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
PROP_DIR = os.path.join(ROOT, "assets", "objects", "campus")
NPC_DIR = os.path.join(ROOT, "assets", "characters", "npc")
PREVIEW_PATH = "/Users/restuwibisono/.gemini/antigravity/brain/7c959325-c427-4366-a620-f280a514e145/scratch/campus_props_preview.png"

os.makedirs(PROP_DIR, exist_ok=True)
os.makedirs(NPC_DIR, exist_ok=True)

T = (0, 0, 0, 0)
OUT = (20, 24, 36, 255)
SHD = (14, 20, 32, 92)

# Palette
WHT = (246, 248, 252, 255)
WHT_SD = (202, 210, 224, 255)
GRY_HI = (178, 188, 202, 255)
GRY_MD = (126, 136, 152, 255)
GRY_DK = (68, 76, 92, 255)
BLK = (32, 36, 48, 255)

GLD_HI = (255, 224, 96, 255)
GLD_MD = (234, 174, 38, 255)
GLD_DK = (168, 112, 20, 255)
ORG = (232, 126, 38, 255)
RED = (212, 54, 52, 255)
RED_DK = (146, 32, 34, 255)
MRN = (138, 42, 40, 255)
MRN_HI = (172, 62, 58, 255)
MRN_DK = (88, 24, 26, 255)

BLU_HI = (142, 208, 250, 255)
BLU_MD = (64, 134, 204, 255)
BLU_DK = (32, 68, 122, 255)
NAVY = (28, 44, 82, 255)

GRN_HI = (138, 214, 96, 255)
GRN_MD = (78, 166, 68, 255)
GRN_DK = (42, 108, 46, 255)
PINE_HI = (84, 158, 92, 255)
PINE_MD = (48, 114, 66, 255)
PINE_DK = (26, 72, 44, 255)

FLW_HI = (255, 204, 88, 255)
FLW_MD = (242, 136, 52, 255)
FLW_DK = (188, 76, 38, 255)

BRN_HI = (166, 114, 72, 255)
BRN_MD = (122, 78, 46, 255)
BRN_DK = (76, 46, 28, 255)


def rect(im: Image.Image, x0: int, y0: int, x1: int, y1: int, c: tuple, outline: tuple | None = None) -> None:
    ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=c, outline=outline)


def oval(im: Image.Image, x0: int, y0: int, x1: int, y1: int, c: tuple, outline: tuple | None = None) -> None:
    ImageDraw.Draw(im).ellipse([x0, y0, x1, y1], fill=c, outline=outline)


def alpha_oval(im: Image.Image, x0: int, y0: int, x1: int, y1: int, c: tuple = SHD) -> None:
    ov = Image.new("RGBA", im.size, T)
    ImageDraw.Draw(ov).ellipse([x0, y0, x1, y1], fill=c)
    im.alpha_composite(ov)


def alpha_rect(im: Image.Image, x0: int, y0: int, x1: int, y1: int, c: tuple = SHD) -> None:
    ov = Image.new("RGBA", im.size, T)
    ImageDraw.Draw(ov).rectangle([x0, y0, x1, y1], fill=c)
    im.alpha_composite(ov)


# =====================================================================
# 1-4. VARIED CAMPUS TREES
# =====================================================================
def make_tree_banyan() -> Image.Image:
    im = Image.new("RGBA", (64, 64), T)
    alpha_oval(im, 8, 50, 56, 62)
    # Thick banyan trunk + aerial roots
    rect(im, 25, 36, 38, 56, BRN_MD, outline=OUT)
    rect(im, 27, 38, 31, 55, BRN_HI)
    rect(im, 22, 50, 26, 57, BRN_DK, outline=OUT)
    rect(im, 37, 50, 41, 57, BRN_DK, outline=OUT)
    # Wide lush layered canopy
    oval(im, 4, 14, 60, 46, GRN_DK, outline=OUT)
    oval(im, 8, 8, 56, 40, GRN_MD, outline=OUT)
    oval(im, 14, 4, 48, 28, GRN_HI)
    oval(im, 6, 18, 26, 36, GRN_MD)
    oval(im, 38, 16, 58, 36, GRN_MD)
    oval(im, 18, 8, 34, 18, (172, 234, 120, 255))
    im.save(os.path.join(PROP_DIR, "tree_banyan.png"))
    return im


def make_tree_palm() -> Image.Image:
    im = Image.new("RGBA", (36, 64), T)
    d = ImageDraw.Draw(im)
    alpha_oval(im, 9, 54, 27, 62)
    # Ringed slender royal palm trunk
    rect(im, 15, 22, 20, 58, (164, 152, 134, 255), outline=OUT)
    for ry in range(26, 56, 4):
        d.line([(16, ry), (19, ry)], fill=(116, 106, 92, 255))
    # Green crownshaft
    rect(im, 15, 16, 20, 24, GRN_MD, outline=OUT)
    # Arching tropical palm fronds
    fronds = [
        [(18, 16), (6, 8), (2, 14), (14, 19)],
        [(18, 16), (30, 8), (34, 14), (22, 19)],
        [(18, 16), (4, 20), (3, 27), (15, 21)],
        [(18, 16), (32, 20), (33, 27), (21, 21)],
        [(18, 16), (11, 4), (18, 2), (25, 4)],
        [(18, 17), (10, 28), (18, 30), (26, 28)],
    ]
    for idx, poly in enumerate(fronds):
        col = GRN_HI if idx in (0, 1, 4) else GRN_MD
        d.polygon(poly, fill=col, outline=OUT)
    im.save(os.path.join(PROP_DIR, "tree_palm.png"))
    return im


def make_tree_flamboyan() -> Image.Image:
    im = Image.new("RGBA", (52, 56), T)
    alpha_oval(im, 8, 44, 44, 54)
    rect(im, 22, 32, 29, 49, BRN_MD, outline=OUT)
    rect(im, 23, 33, 25, 48, BRN_HI)
    # Blooming golden-orange Tabebuya/Flamboyan crown!
    oval(im, 4, 12, 48, 38, FLW_DK, outline=OUT)
    oval(im, 7, 6, 45, 33, FLW_MD, outline=OUT)
    oval(im, 12, 5, 36, 22, FLW_HI)
    oval(im, 8, 16, 22, 28, FLW_HI)
    oval(im, 30, 14, 44, 26, FLW_HI)
    # Tiny green leaf peeks underneath
    oval(im, 14, 30, 24, 36, GRN_DK)
    oval(im, 28, 30, 38, 36, GRN_DK)
    im.save(os.path.join(PROP_DIR, "tree_flamboyan.png"))
    return im


def make_tree_pine() -> Image.Image:
    im = Image.new("RGBA", (32, 56), T)
    d = ImageDraw.Draw(im)
    alpha_oval(im, 6, 46, 26, 54)
    rect(im, 13, 40, 18, 50, BRN_DK, outline=OUT)
    # 4 tiered Cemara pine cones
    tiers = [
        (16, 24, 3, 44, PINE_DK),
        (16, 16, 5, 36, PINE_MD),
        (16, 9, 7, 27, PINE_MD),
        (16, 2, 10, 17, PINE_HI),
    ]
    for cx, y0, x_pad, y1, col in tiers:
        d.polygon([(cx, y0), (x_pad, y1), (32 - x_pad, y1)], fill=col, outline=OUT)
    im.save(os.path.join(PROP_DIR, "tree_pine.png"))
    return im


# =====================================================================
# 5-9. PARKED CAMPUS VEHICLES
# =====================================================================
def make_motor_row_h() -> Image.Image:
    im = Image.new("RGBA", (64, 28), T)
    alpha_rect(im, 3, 21, 61, 26)
    colors = [RED, BLU_MD, BLK, WHT]
    for i, col in enumerate(colors):
        mx = 4 + i * 15
        # Rear wheel & tire
        rect(im, mx + 4, 18, mx + 8, 24, BLK, outline=OUT)
        # Scooter body & seat
        rect(im, mx + 2, 9, mx + 10, 20, col, outline=OUT)
        rect(im, mx + 3, 12, mx + 9, 18, GRY_DK)
        # Handlebars & headlight/mirrors
        rect(im, mx, 6, mx + 12, 9, GRY_HI, outline=OUT)
        rect(im, mx + 4, 4, mx + 8, 7, GLD_HI, outline=OUT)
    im.save(os.path.join(PROP_DIR, "veh_motor_row_h.png"))
    return im


def make_motor_row_v() -> Image.Image:
    im = Image.new("RGBA", (32, 56), T)
    colors = [BLU_MD, RED, GLD_MD]
    for i, col in enumerate(colors):
        my = 3 + i * 17
        alpha_rect(im, 4, my + 11, 28, my + 15)
        # Wheels
        oval(im, 3, my + 7, 10, my + 14, BLK, outline=OUT)
        oval(im, 21, my + 7, 28, my + 14, BLK, outline=OUT)
        # Side scooter fairing & seat
        rect(im, 6, my + 4, 24, my + 11, col, outline=OUT)
        rect(im, 8, my + 3, 17, my + 6, GRY_DK, outline=OUT)
        # Handlebar & headlight
        rect(im, 21, my + 1, 26, my + 7, GRY_HI, outline=OUT)
        rect(im, 25, my + 3, 28, my + 6, GLD_HI, outline=OUT)
    im.save(os.path.join(PROP_DIR, "veh_motor_row_v.png"))
    return im


def _draw_car(path: str, body_hi: tuple, body_md: tuple, body_dk: tuple) -> Image.Image:
    im = Image.new("RGBA", (44, 28), T)
    alpha_rect(im, 3, 21, 41, 26)
    # Wheels
    rect(im, 7, 20, 14, 25, BLK, outline=OUT)
    rect(im, 30, 20, 37, 25, BLK, outline=OUT)
    # Lower body
    rect(im, 3, 12, 40, 22, body_md, outline=OUT)
    rect(im, 4, 18, 39, 21, body_dk)
    # Cabin & windshield (3/4 top-down)
    rect(im, 10, 4, 34, 14, body_hi, outline=OUT)
    rect(im, 12, 6, 32, 12, BLU_MD, outline=OUT)
    rect(im, 14, 7, 19, 10, BLU_HI)
    # Headlights & taillights
    rect(im, 38, 13, 40, 17, GLD_HI)
    rect(im, 3, 13, 5, 17, RED)
    im.save(path)
    return im


def make_car_silver() -> Image.Image:
    return _draw_car(os.path.join(PROP_DIR, "veh_car_silver.png"), WHT, GRY_HI, GRY_MD)


def make_car_navy() -> Image.Image:
    return _draw_car(os.path.join(PROP_DIR, "veh_car_navy.png"), BLU_MD, NAVY, BLK)


def make_campus_bus() -> Image.Image:
    im = Image.new("RGBA", (84, 36), T)
    alpha_rect(im, 4, 28, 81, 34)
    # Wheels
    oval(im, 14, 25, 24, 34, BLK, outline=OUT)
    oval(im, 60, 25, 70, 34, BLK, outline=OUT)
    # Main bus chassis (UNTIDAR white + yellow + maroon livery!)
    rect(im, 4, 6, 79, 29, WHT, outline=OUT)
    rect(im, 5, 6, 78, 10, WHT_SD)
    rect(im, 5, 21, 78, 25, GLD_MD)
    rect(im, 5, 25, 78, 28, MRN)
    # Tinted panoramic windows
    for wx in range(8, 66, 12):
        rect(im, wx, 11, wx + 9, 20, BLU_DK, outline=OUT)
        rect(im, wx + 1, 12, wx + 4, 15, BLU_HI)
    # Front windshield & headlights
    rect(im, 69, 11, 78, 21, BLU_MD, outline=OUT)
    rect(im, 76, 23, 79, 27, GLD_HI)
    # Roof AC unit
    rect(im, 28, 2, 56, 7, GRY_HI, outline=OUT)
    im.save(os.path.join(PROP_DIR, "veh_campus_bus.png"))
    return im


# =====================================================================
# 10-18. CAMPUS LIFE & COURTYARD PROPS
# =====================================================================
def make_gazebo() -> Image.Image:
    im = Image.new("RGBA", (68, 64), T)
    d = ImageDraw.Draw(im)
    alpha_rect(im, 6, 52, 62, 62)
    # Raised stone deck
    rect(im, 8, 44, 59, 57, WHT_SD, outline=OUT)
    rect(im, 10, 46, 57, 55, (218, 204, 178, 255))
    # Wooden pillars & interior bench
    rect(im, 12, 28, 16, 54, BRN_MD, outline=OUT)
    rect(im, 51, 28, 55, 54, BRN_MD, outline=OUT)
    rect(im, 20, 42, 47, 48, BRN_HI, outline=OUT)
    rect(im, 22, 48, 45, 51, BRN_DK)
    # 3/4 Javanese Pendopo pyramid maroon roof
    d.polygon([(34, 4), (4, 30), (64, 30)], fill=MRN, outline=OUT)
    d.polygon([(34, 4), (4, 30), (34, 24)], fill=MRN_HI, outline=OUT)
    d.polygon([(34, 4), (64, 30), (34, 24)], fill=MRN_DK, outline=OUT)
    rect(im, 4, 29, 64, 33, MRN_DK, outline=OUT)
    rect(im, 33, 1, 35, 5, GLD_HI)
    im.save(os.path.join(PROP_DIR, "prop_gazebo.png"))
    return im


def make_flagpole() -> Image.Image:
    im = Image.new("RGBA", (28, 68), T)
    alpha_oval(im, 6, 58, 20, 66)
    # Stepped white monument plinth
    rect(im, 6, 56, 18, 63, GRY_HI, outline=OUT)
    rect(im, 8, 52, 16, 57, WHT, outline=OUT)
    # Tall pole + gold finial
    rect(im, 11, 6, 13, 53, WHT, outline=OUT)
    rect(im, 11, 3, 13, 6, GLD_HI, outline=OUT)
    # Waving Bendera Merah Putih!
    rect(im, 13, 8, 26, 13, RED, outline=OUT)
    rect(im, 13, 13, 26, 18, WHT, outline=OUT)
    im.save(os.path.join(PROP_DIR, "prop_flagpole.png"))
    return im


def make_fountain() -> Image.Image:
    im = Image.new("RGBA", (56, 48), T)
    alpha_oval(im, 4, 32, 52, 46)
    # Outer granite basin
    oval(im, 4, 14, 52, 44, WHT_SD, outline=OUT)
    oval(im, 8, 17, 48, 40, BLU_MD, outline=OUT)
    oval(im, 12, 20, 44, 37, BLU_HI)
    # Center tiered pedestal + shimmering water arcs
    oval(im, 20, 18, 36, 32, WHT, outline=OUT)
    rect(im, 25, 9, 31, 24, WHT_SD, outline=OUT)
    oval(im, 22, 6, 34, 13, GLD_MD, outline=OUT)
    # Water splash highlights
    rect(im, 27, 2, 29, 7, BLU_HI)
    rect(im, 19, 13, 22, 16, WHT)
    rect(im, 34, 13, 37, 16, WHT)
    im.save(os.path.join(PROP_DIR, "prop_fountain.png"))
    return im


def make_kantin_table() -> Image.Image:
    im = Image.new("RGBA", (40, 38), T)
    alpha_oval(im, 6, 26, 34, 36)
    # Stools & wooden table
    rect(im, 6, 25, 11, 31, BRN_MD, outline=OUT)
    rect(im, 29, 25, 34, 31, BRN_MD, outline=OUT)
    rect(im, 12, 22, 28, 30, BRN_HI, outline=OUT)
    rect(im, 19, 14, 21, 30, GRY_DK)
    # Colorful yellow-orange parasol umbrella!
    oval(im, 4, 3, 36, 22, ORG, outline=OUT)
    oval(im, 9, 5, 31, 18, GLD_HI)
    rect(im, 18, 4, 22, 20, ORG)
    oval(im, 18, 8, 22, 12, WHT, outline=OUT)
    im.save(os.path.join(PROP_DIR, "prop_kantin_table.png"))
    return im


def make_planter_box() -> Image.Image:
    im = Image.new("RGBA", (36, 22), T)
    alpha_rect(im, 3, 16, 33, 20)
    # Concrete box
    rect(im, 3, 10, 32, 18, WHT_SD, outline=OUT)
    rect(im, 4, 10, 31, 12, WHT)
    # Trimmed ornamental bush + flowers
    oval(im, 5, 2, 18, 13, GRN_MD, outline=OUT)
    oval(im, 17, 2, 30, 13, GRN_MD, outline=OUT)
    oval(im, 11, 1, 24, 12, GRN_HI, outline=OUT)
    rect(im, 10, 5, 12, 7, RED)
    rect(im, 17, 4, 19, 6, GLD_HI)
    rect(im, 24, 6, 26, 8, RED)
    im.save(os.path.join(PROP_DIR, "prop_planter_box.png"))
    return im


def make_trash_bins() -> Image.Image:
    im = Image.new("RGBA", (30, 18), T)
    alpha_rect(im, 2, 13, 28, 17)
    # 3 sorted campus bins: Organic (green), Anorganic (yellow), B3 (red)
    for i, col in enumerate([GRN_MD, GLD_MD, RED]):
        bx = 2 + i * 9
        rect(im, bx, 4, bx + 7, 15, col, outline=OUT)
        rect(im, bx + 1, 2, bx + 6, 5, WHT, outline=OUT)
    im.save(os.path.join(PROP_DIR, "prop_trash_bins.png"))
    return im


def make_bus_shelter() -> Image.Image:
    im = Image.new("RGBA", (64, 44), T)
    alpha_rect(im, 4, 34, 60, 42)
    # Back glass panel + route map
    rect(im, 8, 16, 55, 36, BLU_HI, outline=OUT)
    rect(im, 12, 20, 26, 30, WHT, outline=GRY_DK)
    rect(im, 14, 22, 24, 24, BLU_MD)
    # Waiting bench
    rect(im, 10, 30, 53, 37, BRN_HI, outline=OUT)
    # Steel posts & modern curved blue canopy
    rect(im, 6, 14, 9, 38, GRY_DK, outline=OUT)
    rect(im, 54, 14, 57, 38, GRY_DK, outline=OUT)
    rect(im, 3, 5, 60, 16, BLU_MD, outline=OUT)
    rect(im, 4, 6, 59, 10, BLU_HI)
    rect(im, 18, 8, 45, 12, GLD_HI)
    im.save(os.path.join(PROP_DIR, "prop_bus_shelter.png"))
    return im


def make_parking_sign() -> Image.Image:
    im = Image.new("RGBA", (18, 32), T)
    alpha_oval(im, 5, 26, 13, 31)
    rect(im, 8, 14, 10, 29, GRY_HI, outline=OUT)
    rect(im, 2, 2, 16, 16, BLU_MD, outline=OUT)
    rect(im, 3, 3, 15, 15, BLU_MD, outline=WHT)
    # Letter 'P'
    rect(im, 6, 5, 8, 13, WHT)
    rect(im, 8, 5, 12, 7, WHT)
    rect(im, 11, 6, 12, 9, WHT)
    rect(im, 8, 9, 11, 10, WHT)
    im.save(os.path.join(PROP_DIR, "prop_parking_sign.png"))
    return im


def make_atm_booth() -> Image.Image:
    im = Image.new("RGBA", (32, 42), T)
    alpha_rect(im, 3, 34, 29, 40)
    rect(im, 4, 4, 27, 37, BLU_DK, outline=OUT)
    rect(im, 5, 5, 26, 11, GLD_MD)
    rect(im, 8, 13, 23, 35, BLU_HI, outline=OUT)
    rect(im, 11, 16, 20, 24, NAVY, outline=OUT)
    rect(im, 12, 17, 19, 22, (112, 226, 255, 255))
    rect(im, 11, 26, 20, 29, GRY_HI, outline=OUT)
    im.save(os.path.join(PROP_DIR, "prop_atm_booth.png"))
    return im


# =====================================================================
# 3 FRIENDLY CAMPUS NPC 4x4 SPRITESHEETS (128x128, 32x32 per frame)
# =====================================================================
def make_npc_sheet(filename: str, hair: tuple, shirt: tuple, accent: tuple, pants: tuple, hat: tuple | None = None) -> Image.Image:
    sheet = Image.new("RGBA", (128, 128), T)
    skin = (242, 204, 168, 255)
    skin_sd = (212, 166, 132, 255)
    # Rows: 0=down, 1=up, 2=right, 3=left; 4 walk frames per row
    for row in range(4):
        for col in range(4):
            ox, oy = col * 32, row * 32
            bob = -1 if col in (1, 3) else 0
            # Shadow
            alpha_oval(sheet, ox + 9, oy + 25, ox + 22, oy + 30)
            # Legs
            l_off = -1 if col == 1 else (1 if col == 3 else 0)
            r_off = -l_off
            rect(sheet, ox + 11, oy + 21 + l_off, ox + 15, oy + 27 + l_off, pants, outline=OUT)
            rect(sheet, ox + 16, oy + 21 + r_off, ox + 20, oy + 27 + r_off, pants, outline=OUT)
            # Torso / Almamater or Uniform
            rect(sheet, ox + 10, oy + 14 + bob, ox + 21, oy + 22 + bob, shirt, outline=OUT)
            if row == 0:
                rect(sheet, ox + 14, oy + 15 + bob, ox + 17, oy + 21 + bob, accent)
            elif row in (2, 3):
                rect(sheet, ox + 14, oy + 15 + bob, ox + 17, oy + 20 + bob, accent)
            # Arms
            rect(sheet, ox + 8, oy + 15 + bob, ox + 10, oy + 21 + bob, shirt, outline=OUT)
            rect(sheet, ox + 21, oy + 15 + bob, ox + 23, oy + 21 + bob, shirt, outline=OUT)
            # Head
            rect(sheet, ox + 10, oy + 5 + bob, ox + 21, oy + 14 + bob, skin, outline=OUT)
            rect(sheet, ox + 10, oy + 12 + bob, ox + 21, oy + 14 + bob, skin_sd)
            # Hair / Hat
            rect(sheet, ox + 9, oy + 4 + bob, ox + 22, oy + 8 + bob, hair, outline=OUT)
            if row == 1:
                rect(sheet, ox + 10, oy + 5 + bob, ox + 21, oy + 13 + bob, hair, outline=OUT)
            elif row == 0:
                rect(sheet, ox + 12, oy + 10 + bob, ox + 13, oy + 11 + bob, OUT)
                rect(sheet, ox + 18, oy + 10 + bob, ox + 19, oy + 11 + bob, OUT)
            elif row == 2:
                rect(sheet, ox + 18, oy + 10 + bob, ox + 19, oy + 11 + bob, OUT)
            elif row == 3:
                rect(sheet, ox + 12, oy + 10 + bob, ox + 13, oy + 11 + bob, OUT)
            if hat:
                rect(sheet, ox + 9, oy + 2 + bob, ox + 22, oy + 6 + bob, hat, outline=OUT)
                rect(sheet, ox + 14, oy + 3 + bob, ox + 17, oy + 5 + bob, GLD_HI)
    sheet.save(os.path.join(NPC_DIR, filename))
    return sheet


def main() -> None:
    items = [
        ("Banyan", make_tree_banyan()),
        ("Palm", make_tree_palm()),
        ("Flamboyan", make_tree_flamboyan()),
        ("Pine", make_tree_pine()),
        ("Motor H", make_motor_row_h()),
        ("Motor V", make_motor_row_v()),
        ("Car Silver", make_car_silver()),
        ("Car Navy", make_car_navy()),
        ("Campus Bus", make_campus_bus()),
        ("Gazebo", make_gazebo()),
        ("Flagpole", make_flagpole()),
        ("Fountain", make_fountain()),
        ("Kantin Tbl", make_kantin_table()),
        ("Planter", make_planter_box()),
        ("Trash 3x", make_trash_bins()),
        ("Bus Shelter", make_bus_shelter()),
        ("Park Sign", make_parking_sign()),
        ("ATM Booth", make_atm_booth()),
    ]

    # 3 Distinct Campus NPCs!
    npc_y = make_npc_sheet("npc_student_yellow.png", (42, 30, 24, 255), GLD_MD, WHT, NAVY)
    npc_c = make_npc_sheet("npc_student_casual.png", (76, 46, 32, 255), BLU_MD, WHT, GRY_DK)
    npc_s = make_npc_sheet("npc_satpam.png", (28, 28, 34, 255), WHT, NAVY, NAVY, hat=NAVY)
    items.append(("NPC Almamater", npc_y.crop((0, 0, 32, 32))))
    items.append(("NPC Mahasiswa", npc_c.crop((0, 0, 32, 32))))
    items.append(("NPC Satpam", npc_s.crop((0, 0, 32, 32))))

    sheet = Image.new("RGBA", (780, 440), (30, 40, 56, 255))
    ds = ImageDraw.Draw(sheet)
    x, y, row_h = 16, 16, 0
    for label, im in items:
        if x + im.width > 760:
            x = 16
            y += row_h + 28
            row_h = 0
        sheet.alpha_composite(im, (x, y))
        ds.text((x, y + im.height + 4), label, fill=(255, 232, 132, 255))
        x += max(im.width, 54) + 18
        row_h = max(row_h, im.height)

    sheet.save(PREVIEW_PATH)
    print(f"[OK] Generated 18 campus props + 3 NPC spritesheets. Preview: {PREVIEW_PATH}")


if __name__ == "__main__":
    main()
