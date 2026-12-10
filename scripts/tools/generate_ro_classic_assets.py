#!/usr/bin/env python3
"""
generate_ro_classic_assets.py
Deterministic pixel-art asset generator for Wave 13: Ragnarok Online Classic Expansion.
Produces sharp, zero-antialiasing pixel art (TEXTURE_FILTER_NEAREST):
- 3 Field Tilesets (128x32 = 8x2 of 16x16: Row 0 walkable, Row 1 solid physics)
- 10 Field Props & Kafra Attendant NPC sprite (assets/props/ro/)
- 15 Animated 4-Frame Monster & Field MVP Spritesheets (assets/enemies/ro/)
- 19 Item Icons: Fly/Butterfly Wing, 3 materials, 2 gear icons, 12 RO Monster Cards (assets/items/)
"""

import math
import os
import random
from PIL import Image, ImageDraw

TILESET_DIR = "assets/tilesets"
PROP_DIR = "assets/props/ro"
ENEMY_DIR = "assets/enemies/ro"
ITEM_DIR = "assets/items"


def ensure_dirs() -> None:
    for d in [TILESET_DIR, PROP_DIR, ENEMY_DIR, ITEM_DIR]:
        os.makedirs(d, exist_ok=True)


# ==============================================================================
# 1. THREE 128x32 RO FIELD TILESETS (Row 0 = Walkable, Row 1 = Solid)
# ==============================================================================
def _fill_speckled(d: ImageDraw.ImageDraw, ox: int, oy: int, base: tuple, accents: list, seed: int, count: int = 24):
    rng = random.Random(seed)
    d.rectangle([ox, oy, ox + 15, oy + 15], fill=base)
    for _ in range(count):
        px = ox + rng.randint(0, 15)
        py = oy + rng.randint(0, 15)
        d.point((px, py), fill=rng.choice(accents))


def _draw_bridge(d: ImageDraw.ImageDraw, ox: int, oy: int, wood_a: tuple, wood_b: tuple, rail: tuple):
    d.rectangle([ox, oy, ox + 15, oy + 15], fill=wood_a)
    for x in range(0, 16, 4):
        d.rectangle([ox + x, oy, ox + x + 2, oy + 15], fill=wood_b if (x // 4) % 2 == 0 else wood_a)
        d.line([(ox + x + 3, oy), (ox + x + 3, oy + 15)], fill=rail)
    d.rectangle([ox, oy, ox + 15, oy + 1], fill=rail)
    d.rectangle([ox, oy + 14, ox + 15, oy + 15], fill=rail)


def _draw_water(d: ImageDraw.ImageDraw, ox: int, oy: int, deep: tuple, mid: tuple, foam: tuple, phase: int):
    d.rectangle([ox, oy, ox + 15, oy + 15], fill=deep)
    for y in [3, 8, 13]:
        sx = (phase * 4 + y) % 10
        d.rectangle([ox + sx, oy + y, ox + min(14, sx + 4), oy + y], fill=mid)
        d.point((ox + min(14, sx + 1), oy + y), fill=foam)


def _draw_cliff(d: ImageDraw.ImageDraw, ox: int, oy: int, top_col: tuple, face_a: tuple, face_b: tuple, is_face: bool):
    if not is_face:
        d.rectangle([ox, oy, ox + 15, oy + 15], fill=top_col)
        d.rectangle([ox, oy + 12, ox + 15, oy + 15], fill=face_a)
        d.line([(ox, oy + 12), (ox + 15, oy + 12)], fill=face_b)
    else:
        d.rectangle([ox, oy, ox + 15, oy + 15], fill=face_a)
        for sx in [2, 7, 12]:
            d.rectangle([ox + sx, oy + 2, ox + sx + 2, oy + 13], fill=face_b)
        d.line([(ox, oy), (ox + 15, oy)], fill=top_col)


def gen_ro_plains_tileset() -> Image.Image:
    """Greenwind Plains (Prontera Field inspired bright sunlit meadow)."""
    img = Image.new("RGBA", (128, 32), (0, 0, 0, 255))
    d = ImageDraw.Draw(img)
    # Row 0 (Walkable)
    _fill_speckled(d, 0, 0, (108, 178, 78, 255), [(92, 160, 66, 255), (126, 194, 90, 255)], 11, 28)
    _fill_speckled(d, 16, 0, (98, 168, 72, 255), [(84, 152, 62, 255), (118, 186, 84, 255)], 12, 28)
    # Wildflowers (2,0)
    _fill_speckled(d, 32, 0, (108, 178, 78, 255), [(92, 160, 66, 255)], 13, 18)
    for fx, fy, fc in [(35, 4, (255, 224, 96, 255)), (42, 6, (255, 134, 176, 255)), (37, 11, (252, 250, 244, 255)), (44, 12, (255, 214, 78, 255))]:
        d.rectangle([fx, fy, fx + 1, fy + 1], fill=fc)
    # Warm sunlit dirt road (3,0 & 4,0)
    _fill_speckled(d, 48, 0, (196, 162, 114, 255), [(178, 142, 96, 255), (212, 180, 130, 255)], 14, 26)
    _fill_speckled(d, 64, 0, (186, 152, 106, 255), [(168, 134, 90, 255), (204, 172, 124, 255)], 15, 24)
    # Bridge (5,0)
    _draw_bridge(d, 80, 0, (148, 102, 62, 255), (168, 118, 74, 255), (76, 48, 30, 255))
    # Cobblestone square (6,0)
    d.rectangle([96, 0, 111, 15], fill=(162, 158, 150, 255))
    for sy in [0, 8]:
        for sx in [0, 8]:
            d.rectangle([96 + sx + 1, sy + 1, 96 + sx + 6, sy + 6], fill=(184, 180, 172, 255), outline=(122, 118, 114, 255))
    # Kafra Outpost plaza (7,0)
    _fill_speckled(d, 112, 0, (194, 186, 168, 255), [(174, 164, 148, 255), (214, 206, 188, 255)], 16, 20)

    # Row 1 (Solid)
    _draw_water(d, 0, 16, (44, 122, 188, 255), (76, 162, 224, 255), (210, 242, 255, 255), 0)
    _draw_water(d, 16, 16, (40, 114, 180, 255), (70, 154, 218, 255), (210, 242, 255, 255), 1)
    _draw_cliff(d, 32, 16, (82, 146, 62, 255), (122, 92, 64, 255), (88, 64, 44, 255), False)
    _draw_cliff(d, 48, 16, (82, 146, 62, 255), (118, 88, 60, 255), (82, 58, 40, 255), True)
    # Dense green bush hedge (4,1)
    d.rectangle([64, 16, 79, 31], fill=(38, 92, 46, 255))
    d.ellipse([65, 17, 78, 30], fill=(56, 128, 56, 255), outline=(22, 54, 30, 255))
    d.ellipse([67, 18, 75, 25], fill=(86, 162, 74, 255))
    # Boulder (5,1)
    d.rectangle([80, 16, 95, 31], fill=(98, 168, 72, 255))
    d.ellipse([82, 19, 94, 30], fill=(124, 126, 134, 255), outline=(44, 46, 54, 255))
    d.ellipse([84, 20, 90, 25], fill=(156, 160, 168, 255))
    # Fence post block (6,1)
    d.rectangle([96, 16, 111, 31], fill=(98, 168, 72, 255))
    d.rectangle([96, 20, 111, 24], fill=(158, 112, 66, 255), outline=(54, 36, 22, 255))
    d.rectangle([98, 18, 102, 29], fill=(138, 94, 54, 255), outline=(46, 30, 18, 255))
    d.rectangle([106, 18, 110, 29], fill=(138, 94, 54, 255), outline=(46, 30, 18, 255))
    # Deep forest border edge (7,1)
    _fill_speckled(d, 112, 16, (26, 68, 38, 255), [(18, 48, 28, 255), (42, 98, 52, 255)], 17, 36)
    return img


def gen_ro_forest_tileset() -> Image.Image:
    """Moonshade Forest (Payon Forest inspired misty emerald-teal woodland)."""
    img = Image.new("RGBA", (128, 32), (0, 0, 0, 255))
    d = ImageDraw.Draw(img)
    # Row 0 (Walkable)
    _fill_speckled(d, 0, 0, (54, 106, 72, 255), [(42, 88, 60, 255), (68, 124, 82, 255)], 21, 28)
    _fill_speckled(d, 16, 0, (48, 96, 66, 255), [(38, 80, 56, 255), (64, 114, 78, 255)], 22, 28)
    # Fallen autumn leaves & glowing tiny mushrooms (2,0)
    _fill_speckled(d, 32, 0, (52, 102, 70, 255), [(158, 92, 52, 255), (186, 124, 58, 255)], 23, 18)
    d.rectangle([36, 6, 38, 8], fill=(96, 236, 214, 255))
    d.rectangle([42, 11, 44, 13], fill=(224, 78, 84, 255))
    # Woodland dirt trail (3,0 & 4,0)
    _fill_speckled(d, 48, 0, (124, 98, 72, 255), [(106, 82, 60, 255), (142, 114, 86, 255)], 24, 26)
    _fill_speckled(d, 64, 0, (114, 88, 66, 255), [(96, 74, 54, 255), (132, 106, 80, 255)], 25, 24)
    # Bamboo plank bridge (5,0)
    _draw_bridge(d, 80, 0, (112, 124, 72, 255), (134, 146, 84, 255), (56, 64, 38, 255))
    # Mossy temple stone path (6,0)
    d.rectangle([96, 0, 111, 15], fill=(98, 112, 108, 255))
    for sy in [0, 8]:
        for sx in [0, 8]:
            d.rectangle([96 + sx + 1, sy + 1, 96 + sx + 6, sy + 6], fill=(122, 136, 132, 255), outline=(66, 82, 78, 255))
    d.rectangle([98, 2, 100, 4], fill=(64, 132, 78, 255))
    # Shrine courtyard earth (7,0)
    _fill_speckled(d, 112, 0, (132, 126, 112, 255), [(110, 104, 92, 255), (150, 144, 128, 255)], 26, 22)

    # Row 1 (Solid)
    _draw_water(d, 0, 16, (28, 78, 102, 255), (54, 124, 146, 255), (168, 234, 242, 255), 0)
    _draw_water(d, 16, 16, (24, 72, 94, 255), (48, 116, 138, 255), (168, 234, 242, 255), 1)
    _draw_cliff(d, 32, 16, (44, 92, 58, 255), (76, 74, 78, 255), (52, 50, 56, 255), False)
    _draw_cliff(d, 48, 16, (44, 92, 58, 255), (72, 70, 74, 255), (48, 46, 52, 255), True)
    # Dense bamboo thicket (4,1)
    d.rectangle([64, 16, 79, 31], fill=(24, 56, 42, 255))
    for bx in [66, 71, 76]:
        d.rectangle([bx, 16, bx + 2, 31], fill=(74, 132, 66, 255))
        d.line([(bx, 22), (bx + 2, 22)], fill=(38, 78, 42, 255))
    # Mossy boulder (5,1)
    d.rectangle([80, 16, 95, 31], fill=(48, 96, 66, 255))
    d.ellipse([82, 19, 94, 30], fill=(92, 102, 106, 255), outline=(34, 40, 44, 255))
    d.rectangle([84, 20, 90, 23], fill=(64, 136, 78, 255))
    # Temple stone wall block (6,1)
    d.rectangle([96, 16, 111, 31], fill=(86, 94, 104, 255), outline=(34, 38, 48, 255))
    d.rectangle([98, 18, 109, 24], fill=(112, 122, 134, 255))
    # Deep pine edge (7,1)
    _fill_speckled(d, 112, 16, (18, 44, 36, 255), [(12, 30, 26, 255), (32, 72, 52, 255)], 27, 36)
    return img


def gen_ro_desert_tileset() -> Image.Image:
    """Sunscorch Ruins (Morocc Desert & Sandstone Temple inspired)."""
    img = Image.new("RGBA", (128, 32), (0, 0, 0, 255))
    d = ImageDraw.Draw(img)
    # Row 0 (Walkable)
    _fill_speckled(d, 0, 0, (226, 192, 126, 255), [(210, 174, 110, 255), (240, 208, 146, 255)], 31, 28)
    _fill_speckled(d, 16, 0, (218, 182, 118, 255), [(202, 166, 104, 255), (234, 200, 138, 255)], 32, 28)
    # Wind-rippled sand dune (2,0)
    d.rectangle([32, 0, 47, 15], fill=(224, 188, 122, 255))
    for ry in [3, 8, 13]:
        d.line([(33, ry), (46, ry)], fill=(202, 162, 98, 255))
        d.line([(34, ry - 1), (45, ry - 1)], fill=(242, 214, 154, 255))
    # Ancient stone desert road (3,0 & 4,0)
    _fill_speckled(d, 48, 0, (194, 158, 112, 255), [(174, 138, 94, 255), (214, 180, 132, 255)], 34, 24)
    _fill_speckled(d, 64, 0, (184, 148, 104, 255), [(164, 128, 86, 255), (204, 170, 124, 255)], 35, 24)
    # Sandstone oasis bridge (5,0)
    _draw_bridge(d, 80, 0, (176, 136, 86, 255), (198, 156, 102, 255), (96, 68, 42, 255))
    # Temple carved ruin floor (6,0)
    d.rectangle([96, 0, 111, 15], fill=(198, 168, 118, 255))
    d.rectangle([97, 1, 110, 14], fill=(214, 186, 136, 255), outline=(146, 116, 76, 255))
    d.rectangle([101, 5, 106, 10], outline=(168, 134, 82, 255))
    # Oasis verdant grass border (7,0)
    _fill_speckled(d, 112, 0, (124, 166, 84, 255), [(102, 146, 68, 255), (186, 176, 110, 255)], 36, 24)

    # Row 1 (Solid)
    _draw_water(d, 0, 16, (32, 136, 166, 255), (68, 182, 204, 255), (208, 250, 255, 255), 0)
    _draw_water(d, 16, 16, (28, 128, 158, 255), (62, 174, 198, 255), (208, 250, 255, 255), 1)
    _draw_cliff(d, 32, 16, (194, 142, 82, 255), (148, 98, 54, 255), (112, 72, 38, 255), False)
    _draw_cliff(d, 48, 16, (194, 142, 82, 255), (142, 92, 50, 255), (104, 66, 36, 255), True)
    # Desert cactus cluster (4,1)
    d.rectangle([64, 16, 79, 31], fill=(218, 182, 118, 255))
    d.rectangle([70, 18, 74, 30], fill=(64, 138, 66, 255), outline=(28, 64, 34, 255))
    d.rectangle([66, 22, 70, 25], fill=(64, 138, 66, 255), outline=(28, 64, 34, 255))
    d.rectangle([74, 21, 78, 24], fill=(64, 138, 66, 255), outline=(28, 64, 34, 255))
    # Sandstone boulder (5,1)
    d.rectangle([80, 16, 95, 31], fill=(218, 182, 118, 255))
    d.ellipse([82, 19, 94, 30], fill=(168, 122, 76, 255), outline=(78, 52, 32, 255))
    # Ruined sandstone block (6,1)
    d.rectangle([96, 16, 111, 31], fill=(176, 138, 92, 255), outline=(82, 58, 36, 255))
    d.rectangle([98, 18, 109, 24], fill=(208, 174, 122, 255))
    # Deep canyon sandstone wall (7,1)
    _fill_speckled(d, 112, 16, (124, 78, 44, 255), [(96, 58, 32, 255), (152, 102, 58, 255)], 37, 34)
    return img


# ==============================================================================
# 2. FIELD PROPS & KAFRA ATTENDANT NPC
# ==============================================================================
def gen_kafra_tent() -> Image.Image:
    im = Image.new("RGBA", (64, 56), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Shadow
    d.ellipse([6, 46, 58, 54], fill=(18, 16, 26, 110))
    # Wooden support poles & counter
    d.rectangle([10, 24, 14, 50], fill=(124, 82, 48, 255), outline=(30, 18, 16, 255))
    d.rectangle([50, 24, 54, 50], fill=(124, 82, 48, 255), outline=(30, 18, 16, 255))
    d.rectangle([14, 36, 50, 48], fill=(158, 112, 68, 255), outline=(30, 18, 16, 255))
    d.rectangle([16, 38, 48, 41], fill=(214, 178, 120, 255))
    # Royal blue & gold striped Kafra tent canopy!
    d.polygon([(32, 4), (60, 24), (4, 24)], fill=(42, 92, 184, 255), outline=(18, 28, 58, 255))
    for sx in range(8, 56, 12):
        d.polygon([(32, 5), (sx + 6, 24), (sx, 24)], fill=(238, 242, 252, 255))
    d.rectangle([4, 23, 60, 28], fill=(42, 92, 184, 255), outline=(18, 28, 58, 255))
    d.rectangle([6, 24, 58, 26], fill=(246, 206, 72, 255))
    # Tiny golden "K" crest badge on canopy front
    d.ellipse([27, 13, 37, 23], fill=(246, 204, 68, 255), outline=(28, 32, 64, 255))
    d.rectangle([30, 15, 32, 21], fill=(32, 58, 136, 255))
    d.point((33, 18), fill=(32, 58, 136, 255))
    d.point((34, 16), fill=(32, 58, 136, 255))
    d.point((34, 20), fill=(32, 58, 136, 255))
    return im


def gen_plains_windmill() -> Image.Image:
    im = Image.new("RGBA", (48, 64), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([10, 54, 38, 62], fill=(20, 22, 28, 110))
    d.polygon([(16, 22), (32, 22), (36, 58), (12, 58)], fill=(224, 212, 188, 255), outline=(44, 34, 32, 255))
    d.polygon([(24, 10), (35, 23), (13, 23)], fill=(176, 68, 54, 255), outline=(44, 24, 24, 255))
    d.rectangle([20, 44, 28, 58], fill=(112, 74, 46, 255), outline=(34, 22, 18, 255))
    # Cross windmill blades!
    for dx, dy in [(-18, -14), (18, 14), (-16, 16), (16, -16)]:
        d.line([(24, 22), (24 + dx, 22 + dy)], fill=(112, 74, 44, 255), width=3)
        d.line([(24, 22), (24 + dx, 22 + dy)], fill=(242, 232, 204, 255), width=1)
    d.ellipse([21, 19, 27, 25], fill=(238, 196, 68, 255), outline=(38, 26, 22, 255))
    return im


def gen_plains_fence() -> Image.Image:
    im = Image.new("RGBA", (32, 20), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.rectangle([2, 6, 30, 10], fill=(168, 122, 72, 255), outline=(54, 36, 22, 255))
    d.rectangle([2, 12, 30, 15], fill=(152, 108, 62, 255), outline=(54, 36, 22, 255))
    for px in [4, 14, 24]:
        d.rectangle([px, 3, px + 4, 18], fill=(142, 98, 54, 255), outline=(44, 28, 18, 255))
    return im


def gen_forest_shrine_lantern() -> Image.Image:
    im = Image.new("RGBA", (24, 40), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([5, 33, 19, 39], fill=(14, 18, 22, 110))
    d.rectangle([9, 18, 15, 36], fill=(122, 128, 134, 255), outline=(32, 36, 44, 255))
    d.rectangle([6, 32, 18, 37], fill=(104, 110, 116, 255), outline=(32, 36, 44, 255))
    d.rectangle([7, 10, 17, 19], fill=(255, 224, 112, 255), outline=(38, 34, 40, 255))
    d.rectangle([9, 12, 15, 17], fill=(255, 248, 192, 255))
    d.polygon([(12, 3), (21, 11), (3, 11)], fill=(96, 106, 112, 255), outline=(28, 34, 40, 255))
    return im


def gen_forest_bamboo() -> Image.Image:
    im = Image.new("RGBA", (32, 52), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([4, 44, 28, 51], fill=(14, 24, 20, 110))
    for bx, h_top in [(8, 8), (15, 4), (22, 10)]:
        d.rectangle([bx, h_top, bx + 4, 48], fill=(82, 148, 72, 255), outline=(26, 54, 32, 255))
        for ny in range(h_top + 6, 46, 8):
            d.line([(bx, ny), (bx + 4, ny)], fill=(44, 92, 46, 255))
    for lx, ly in [(5, 14), (20, 12), (10, 6), (24, 18), (4, 24)]:
        d.ellipse([lx, ly, lx + 7, ly + 4], fill=(112, 182, 86, 255), outline=(28, 62, 36, 255))
    return im


def gen_forest_giant_shroom() -> Image.Image:
    im = Image.new("RGBA", (36, 38), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([8, 30, 28, 37], fill=(14, 18, 26, 115))
    d.rectangle([13, 18, 23, 34], fill=(228, 222, 204, 255), outline=(42, 36, 48, 255))
    d.ellipse([3, 6, 33, 24], fill=(196, 56, 74, 255), outline=(44, 20, 30, 255))
    for sx, sy in [(10, 12), (20, 10), (26, 16), (14, 17)]:
        d.ellipse([sx, sy, sx + 4, sy + 3], fill=(252, 244, 218, 255))
    return im


def gen_desert_obelisk() -> Image.Image:
    im = Image.new("RGBA", (32, 56), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([5, 47, 27, 55], fill=(64, 42, 24, 115))
    d.polygon([(16, 4), (22, 14), (24, 51), (8, 51), (10, 14)], fill=(208, 172, 114, 255), outline=(66, 44, 28, 255))
    d.polygon([(16, 4), (22, 14), (24, 51), (16, 51)], fill=(178, 142, 88, 255))
    # Glowing turquoise hieroglyph runes
    for ry in [18, 26, 34, 42]:
        d.rectangle([14, ry, 18, ry + 3], fill=(64, 224, 236, 255))
    return im


def gen_desert_palm() -> Image.Image:
    im = Image.new("RGBA", (48, 58), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([14, 49, 34, 57], fill=(64, 44, 24, 110))
    # Slightly curved palm trunk
    for i in range(9):
        ty = 52 - i * 4
        tx = 22 + int(math.sin(i * 0.35) * 3)
        d.rectangle([tx, ty - 4, tx + 5, ty], fill=(144, 102, 62, 255), outline=(54, 36, 22, 255))
    # Lush arched palm fronds
    for dx, dy in [(-18, -2), (-14, -10), (16, -2), (14, -10), (-4, -14), (6, -14)]:
        d.line([(25, 18), (25 + dx, 18 + dy)], fill=(48, 128, 54, 255), width=5)
        d.line([(25, 18), (25 + dx, 18 + dy)], fill=(96, 174, 72, 255), width=2)
    return im


def gen_desert_pillar() -> Image.Image:
    im = Image.new("RGBA", (28, 44), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([5, 36, 23, 43], fill=(64, 44, 26, 110))
    d.rectangle([6, 34, 22, 40], fill=(192, 156, 104, 255), outline=(66, 46, 28, 255))
    d.polygon([(8, 12), (14, 8), (20, 14), (20, 35), (8, 35)], fill=(214, 180, 124, 255), outline=(66, 46, 28, 255))
    d.line([(12, 14), (12, 33)], fill=(166, 132, 86, 255))
    d.line([(16, 14), (16, 33)], fill=(166, 132, 86, 255))
    return im


def gen_kafra_npc() -> Image.Image:
    """Iconic RO Kafra Service Attendant (32x32 crisp pixel sprite)."""
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    d.ellipse([9, 25, 23, 30], fill=(16, 18, 28, 110))
    # Classic navy-blue Kafra uniform dress + white frilly apron
    d.polygon([(10, 16), (22, 16), (24, 27), (8, 27)], fill=(42, 76, 168, 255), outline=(18, 22, 46, 255))
    d.rectangle([13, 18, 19, 26], fill=(246, 248, 255, 255))
    d.rectangle([14, 16, 18, 18], fill=(246, 204, 68, 255))
    # Head + anime eyes + bright blue/teal Kafra hair + white maid headband!
    d.ellipse([10, 6, 22, 17], fill=(246, 206, 176, 255), outline=(24, 18, 28, 255))
    d.polygon([(9, 13), (10, 4), (22, 4), (23, 13), (21, 9), (11, 9)], fill=(58, 118, 212, 255), outline=(20, 30, 64, 255))
    d.rectangle([11, 4, 21, 7], fill=(248, 250, 255, 255), outline=(36, 56, 108, 255))
    d.rectangle([13, 11, 14, 13], fill=(26, 34, 68, 255))
    d.rectangle([18, 11, 19, 13], fill=(26, 34, 68, 255))
    return im


# ==============================================================================
# 3. 15 ANIMATED 4-FRAME RO MONSTERS & 3 FIELD MVPs
# ==============================================================================
def _make_4frame(fw: int, fh: int, draw_fn) -> Image.Image:
    sheet = Image.new("RGBA", (fw * 4, fh), (0, 0, 0, 0))
    for fi in range(4):
        fr = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        draw_fn(ImageDraw.Draw(fr), fr, fi, fw, fh)
        sheet.paste(fr, (fi * fw, 0))
    return sheet


def _draw_poring(d, _im, fi, fw, fh, body_col, hi_col, out_col, is_king=False):
    cx = fw // 2
    sq = [0, 2, -2, 1][fi]
    hop = [0, 0, 3, 1][fi]
    rx = (16 if is_king else 9) + sq
    ry = (13 if is_king else 7) - sq // 2
    cy = fh - (16 if is_king else 9) - hop
    d.ellipse([cx - rx, fh - 6, cx + rx, fh - 1], fill=(20, 16, 28, 110))
    d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=body_col, outline=out_col)
    d.ellipse([cx - rx // 2 - 2, cy - ry + 2, cx - 1, cy - ry // 3 + 2], fill=hi_col)
    # Cute dot eyes & smile
    eo = 5 if is_king else 3
    d.rectangle([cx - eo, cy - 1, cx - eo + 1, cy + 1], fill=(28, 18, 28, 255))
    d.rectangle([cx + eo - 1, cy - 1, cx + eo, cy + 1], fill=(28, 18, 28, 255))
    if is_king:
        # Royal jewelled golden MVP crown!
        ct = cy - ry - 9
        d.polygon([(cx - 10, ct + 10), (cx - 12, ct), (cx - 4, ct + 5), (cx, ct - 2), (cx + 4, ct + 5), (cx + 12, ct), (cx + 10, ct + 10)], fill=(252, 208, 54, 255), outline=(66, 36, 16, 255))
        d.rectangle([cx - 1, ct + 5, cx + 1, ct + 7], fill=(238, 48, 76, 255))
        d.point((cx - 6, ct + 6), fill=(68, 214, 255, 255))
        d.point((cx + 6, ct + 6), fill=(68, 214, 255, 255))


def _draw_hopper(d, _im, fi, fw, fh):
    hop = [0, 3, 5, 2][fi]
    cy = 15 - hop
    d.ellipse([6, 19, 18, 23], fill=(20, 22, 28, 100))
    d.ellipse([6, cy - 4, 18, cy + 5], fill=(242, 238, 226, 255), outline=(44, 38, 44, 255))
    # Tall bunny ears
    d.ellipse([8, cy - 11, 11, cy - 2], fill=(242, 238, 226, 255), outline=(44, 38, 44, 255))
    d.ellipse([13, cy - 11, 16, cy - 2], fill=(242, 238, 226, 255), outline=(44, 38, 44, 255))
    d.point((9, cy - 7), fill=(242, 164, 182, 255))
    d.point((14, cy - 7), fill=(242, 164, 182, 255))
    d.point((10, cy), fill=(26, 22, 28, 255))
    d.point((15, cy), fill=(26, 22, 28, 255))


def _draw_larva(d, _im, fi, fw, fh):
    w = [0, 2, 0, -2][fi]
    d.ellipse([4, 18, 20, 22], fill=(18, 24, 20, 100))
    for i, sx in enumerate([6, 11, 16]):
        sy = 15 + (w if i == 1 else 0)
        d.ellipse([sx - 4, sy - 4, sx + 4, sy + 4], fill=(138, 204, 72, 255), outline=(34, 62, 26, 255))
    d.point((17, 14), fill=(24, 20, 24, 255))
    d.point((19, 14), fill=(24, 20, 24, 255))


def _draw_cricket(d, _im, fi, fw, fh):
    hop = [0, 2, 0, 1][fi]
    cy = 16 - hop
    d.ellipse([6, 22, 22, 26], fill=(18, 26, 20, 105))
    d.ellipse([8, cy - 5, 20, cy + 5], fill=(72, 168, 68, 255), outline=(22, 54, 26, 255))
    # Antennae & leaf blade
    d.line([(10, cy - 5), (6, cy - 10)], fill=(44, 118, 46, 255))
    d.line([(18, cy - 5), (22, cy - 10)], fill=(44, 118, 46, 255))
    d.line([(20, cy + 1), (26, cy - 4 + (fi % 2) * 3)], fill=(198, 238, 128, 255), width=2)
    d.rectangle([11, cy - 2, 12, cy], fill=(252, 232, 74, 255))
    d.rectangle([16, cy - 2, 17, cy], fill=(252, 232, 74, 255))


def _draw_shroom(d, _im, fi, fw, fh):
    hop = [0, 2, 4, 1][fi]
    cy = 15 - hop
    d.ellipse([6, 19, 18, 23], fill=(18, 18, 24, 105))
    d.rectangle([9, cy, 15, cy + 6], fill=(236, 226, 204, 255), outline=(38, 30, 36, 255))
    d.ellipse([4, cy - 7, 20, cy + 2], fill=(214, 52, 62, 255), outline=(44, 18, 24, 255))
    d.rectangle([8, cy - 5, 10, cy - 3], fill=(255, 248, 226, 255))
    d.rectangle([14, cy - 4, 16, cy - 2], fill=(255, 248, 226, 255))
    d.point((10, cy + 2), fill=(28, 20, 26, 255))
    d.point((14, cy + 2), fill=(28, 20, 26, 255))


def _draw_wolf(d, _im, fi, fw, fh):
    step = [-2, 0, 2, 0][fi]
    d.ellipse([6, 22, 26, 26], fill=(18, 20, 28, 110))
    # Body & legs
    d.ellipse([7, 11, 24, 20], fill=(128, 136, 150, 255), outline=(32, 36, 48, 255))
    d.rectangle([9 + step, 18, 12 + step, 24], fill=(96, 104, 118, 255))
    d.rectangle([19 - step, 18, 22 - step, 24], fill=(96, 104, 118, 255))
    # Wolf head & pointed ears + amber fierce eyes
    d.ellipse([18, 7, 29, 16], fill=(148, 156, 168, 255), outline=(32, 36, 48, 255))
    d.polygon([(20, 8), (21, 3), (24, 7)], fill=(112, 120, 134, 255))
    d.polygon([(24, 8), (26, 3), (28, 8)], fill=(112, 120, 134, 255))
    d.point((24, 10), fill=(255, 198, 52, 255))
    d.point((27, 10), fill=(255, 198, 52, 255))
    # Bushy tail
    d.polygon([(7, 14), (2, 10 + (fi % 2) * 2), (5, 17)], fill=(108, 116, 132, 255))


def _draw_treant(d, _im, fi, fw, fh):
    sway = [-1, 0, 1, 0][fi]
    d.ellipse([6, 29, 26, 34], fill=(16, 22, 18, 115))
    d.rectangle([10 + sway, 14, 22 + sway, 32], fill=(104, 72, 46, 255), outline=(34, 22, 18, 255))
    d.ellipse([4 + sway, 4, 28 + sway, 19], fill=(52, 118, 56, 255), outline=(22, 48, 26, 255))
    d.ellipse([8 + sway, 6, 22 + sway, 14], fill=(82, 152, 72, 255))
    # Glowing amber spirit eyes in bark
    d.rectangle([12 + sway, 19, 14 + sway, 21], fill=(255, 194, 52, 255))
    d.rectangle([18 + sway, 19, 20 + sway, 21], fill=(255, 194, 52, 255))


def _draw_grizzly(d, _im, fi, fw, fh):
    bob = [0, 1, 0, 2][fi]
    d.ellipse([6, 29, 30, 35], fill=(20, 16, 18, 115))
    d.ellipse([6, 10 + bob, 30, 31 + bob], fill=(116, 72, 46, 255), outline=(38, 22, 16, 255))
    d.ellipse([10, 4 + bob, 26, 17 + bob], fill=(134, 86, 54, 255), outline=(38, 22, 16, 255))
    d.ellipse([9, 3 + bob, 14, 8 + bob], fill=(116, 72, 46, 255), outline=(38, 22, 16, 255))
    d.ellipse([22, 3 + bob, 27, 8 + bob], fill=(116, 72, 46, 255), outline=(38, 22, 16, 255))
    d.ellipse([14, 11 + bob, 22, 16 + bob], fill=(186, 144, 104, 255))
    d.point((14, 9 + bob), fill=(24, 16, 18, 255))
    d.point((21, 9 + bob), fill=(24, 16, 18, 255))


def _draw_kitsune_mvp(d, _im, fi, fw, fh):
    flt = [0, -2, -4, -2][fi]
    d.ellipse([10, 40, 38, 46], fill=(24, 14, 42, 120))
    # Radiant fanning nine tails behind!
    for ti in range(-3, 4):
        ang = math.radians(-90 + ti * 22 + (fi - 1.5) * 4)
        tx = 24 + int(math.cos(ang) * 20)
        ty = 28 + flt + int(math.sin(ang) * 18)
        d.line([(24, 28 + flt), (tx, ty)], fill=(196, 112, 255, 255), width=4)
        d.line([(24, 28 + flt), (tx, ty)], fill=(255, 228, 128, 255), width=2)
    # Regal fox body & head
    d.ellipse([14, 20 + flt, 34, 36 + flt], fill=(244, 236, 252, 255), outline=(66, 28, 92, 255))
    d.ellipse([15, 10 + flt, 33, 25 + flt], fill=(252, 246, 255, 255), outline=(66, 28, 92, 255))
    d.polygon([(15, 13 + flt), (13, 3 + flt), (21, 10 + flt)], fill=(248, 206, 92, 255), outline=(66, 28, 92, 255))
    d.polygon([(33, 13 + flt), (35, 3 + flt), (27, 10 + flt)], fill=(248, 206, 92, 255), outline=(66, 28, 92, 255))
    # Golden glowing mystic foxfire eyes + orbiting flame orb!
    d.rectangle([19, 16 + flt, 21, 18 + flt], fill=(255, 108, 62, 255))
    d.rectangle([27, 16 + flt, 29, 18 + flt], fill=(255, 108, 62, 255))
    ox = 24 + int(math.cos(fi * 1.57) * 16)
    oy = 22 + int(math.sin(fi * 1.57) * 8)
    d.ellipse([ox - 3, oy - 3, ox + 3, oy + 3], fill=(255, 148, 48, 255))


def _draw_sand_strider(d, _im, fi, fw, fh):
    step = [-3, 0, 3, 0][fi]
    d.ellipse([6, 22, 26, 26], fill=(56, 38, 24, 105))
    d.ellipse([8, 10, 22, 19], fill=(218, 114, 54, 255), outline=(68, 30, 18, 255))
    d.ellipse([18, 5, 28, 13], fill=(238, 152, 62, 255), outline=(68, 30, 18, 255))
    d.polygon([(27, 8), (31, 10), (27, 12)], fill=(252, 218, 92, 255))
    d.line([(13, 19), (11 + step, 25)], fill=(186, 92, 42, 255), width=2)
    d.line([(17, 19), (19 - step, 25)], fill=(186, 92, 42, 255), width=2)
    d.point((24, 8), fill=(26, 18, 18, 255))


def _draw_scorpion(d, _im, fi, fw, fh):
    tail_off = [0, -2, 0, 2][fi]
    d.ellipse([5, 21, 27, 26], fill=(56, 34, 22, 110))
    d.ellipse([9, 13, 25, 22], fill=(198, 56, 44, 255), outline=(56, 18, 18, 255))
    # Arched glowing fire stinger tail!
    d.line([(10, 16), (5, 10), (11, 5 + tail_off), (16, 7 + tail_off)], fill=(224, 86, 46, 255), width=3)
    d.ellipse([14, 5 + tail_off, 18, 9 + tail_off], fill=(255, 224, 68, 255))
    # Pincers
    d.ellipse([23, 11, 29, 16], fill=(218, 72, 48, 255), outline=(56, 18, 18, 255))
    d.ellipse([23, 18, 29, 23], fill=(218, 72, 48, 255), outline=(56, 18, 18, 255))


def _draw_mummy(d, _im, fi, fw, fh):
    sw = [-1, 0, 1, 0][fi]
    d.ellipse([7, 26, 21, 30], fill=(42, 34, 28, 110))
    d.rectangle([9 + sw, 12, 19 + sw, 28], fill=(216, 206, 178, 255), outline=(62, 54, 44, 255))
    d.ellipse([8 + sw, 4, 20 + sw, 14], fill=(226, 218, 192, 255), outline=(62, 54, 44, 255))
    for by in [8, 15, 19, 23]:
        d.line([(9 + sw, by), (19 + sw, by)], fill=(154, 142, 118, 255))
    # Eerie glowing undead cyan eyes
    d.rectangle([11 + sw, 8, 13 + sw, 10], fill=(74, 242, 224, 255))
    d.rectangle([15 + sw, 8, 17 + sw, 10], fill=(74, 242, 224, 255))


def _draw_golem(d, _im, fi, fw, fh):
    bob = [0, 1, 0, 2][fi]
    d.ellipse([6, 29, 30, 35], fill=(56, 40, 26, 120))
    d.rectangle([7, 9 + bob, 29, 30 + bob], fill=(176, 138, 92, 255), outline=(64, 44, 26, 255))
    d.rectangle([11, 4 + bob, 25, 12 + bob], fill=(198, 160, 110, 255), outline=(64, 44, 26, 255))
    # Glowing golden core & eyes
    d.ellipse([15, 16 + bob, 21, 22 + bob], fill=(255, 206, 62, 255))
    d.rectangle([14, 7 + bob, 16, 9 + bob], fill=(255, 186, 48, 255))
    d.rectangle([20, 7 + bob, 22, 9 + bob], fill=(255, 186, 48, 255))


def _draw_pharaoh_mvp(d, _im, fi, fw, fh):
    flt = [0, -2, -4, -2][fi]
    d.ellipse([11, 41, 37, 46], fill=(42, 26, 22, 125))
    # Floating golden arcane aura ring
    d.ellipse([6, 30 + flt, 42, 42 + flt], outline=(255, 208, 66, 210), width=2)
    # Royal Pharaoh robes (deep lapis blue & gold trim)
    d.polygon([(14, 18 + flt), (34, 18 + flt), (38, 38 + flt), (10, 38 + flt)], fill=(38, 64, 142, 255), outline=(24, 20, 44, 255))
    d.rectangle([21, 19 + flt, 27, 37 + flt], fill=(248, 202, 58, 255))
    # Iconic Nemes striped gold-and-blue Pharaoh headdress & golden mask!
    d.polygon([(11, 19 + flt), (15, 5 + flt), (33, 5 + flt), (37, 19 + flt)], fill=(248, 202, 58, 255), outline=(54, 34, 16, 255))
    for sy in [8, 12, 16]:
        d.line([(13, sy + flt), (35, sy + flt)], fill=(34, 62, 146, 255))
    d.ellipse([17, 9 + flt, 31, 21 + flt], fill=(255, 220, 82, 255), outline=(62, 38, 16, 255))
    # Piercing cyan-gold eyes & floating staff orb
    d.rectangle([20, 14 + flt, 22, 16 + flt], fill=(72, 244, 255, 255))
    d.rectangle([26, 14 + flt, 28, 16 + flt], fill=(72, 244, 255, 255))
    d.line([(39, 10 + flt), (39, 36 + flt)], fill=(238, 192, 56, 255), width=2)
    d.ellipse([36, 7 + flt, 42, 13 + flt], fill=(92, 244, 255, 255))


# ==============================================================================
# 4. 16x16 ITEM ICONS & 12 CLASSIC RO MONSTER CARDS
# ==============================================================================
def gen_wing_icon(col_a: tuple, col_b: tuple, is_butterfly: bool) -> Image.Image:
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    if not is_butterfly:
        # Fly Wing: crisp white-cyan translucent double wing!
        d.polygon([(3, 12), (2, 4), (9, 2), (11, 8)], fill=col_a, outline=(36, 56, 86, 255))
        d.polygon([(6, 13), (8, 5), (14, 4), (13, 12)], fill=col_b, outline=(36, 56, 86, 255))
        d.line([(5, 11), (11, 6)], fill=(255, 255, 255, 255))
    else:
        # Butterfly Wing: ornate royal blue-cyan butterfly wings!
        d.ellipse([1, 2, 8, 9], fill=col_a, outline=(20, 34, 74, 255))
        d.ellipse([8, 2, 15, 9], fill=col_a, outline=(20, 34, 74, 255))
        d.ellipse([2, 8, 8, 14], fill=col_b, outline=(20, 34, 74, 255))
        d.ellipse([8, 8, 14, 14], fill=col_b, outline=(20, 34, 74, 255))
        d.rectangle([7, 4, 9, 13], fill=(248, 212, 76, 255))
        d.point((4, 5), fill=(224, 248, 255, 255))
        d.point((11, 5), fill=(224, 248, 255, 255))
    return im


def gen_material_icon(kind: str) -> Image.Image:
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    if kind == "clover":
        for lx, ly in [(5, 5), (10, 5), (5, 10), (10, 10)]:
            d.ellipse([lx - 3, ly - 3, lx + 3, ly + 3], fill=(78, 198, 82, 255), outline=(24, 72, 30, 255))
        d.line([(8, 11), (8, 15)], fill=(46, 128, 48, 255))
    elif kind == "spore":
        d.rectangle([6, 9, 10, 14], fill=(236, 224, 198, 255), outline=(44, 34, 40, 255))
        d.ellipse([2, 3, 14, 10], fill=(208, 52, 64, 255), outline=(48, 18, 26, 255))
        d.point((6, 6), fill=(255, 248, 224, 255))
        d.point((10, 5), fill=(255, 248, 224, 255))
    else: # bandage
        d.rectangle([3, 4, 13, 12], fill=(228, 216, 186, 255), outline=(76, 64, 46, 255))
        d.line([(3, 7), (13, 7)], fill=(176, 160, 130, 255))
        d.line([(3, 10), (13, 10)], fill=(176, 160, 130, 255))
    return im


def gen_gear_icon(kind: str) -> Image.Image:
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    if kind == "sunblade":
        d.line([(3, 13), (13, 3)], fill=(255, 212, 68, 255), width=3)
        d.line([(4, 12), (13, 3)], fill=(255, 248, 186, 255), width=1)
        d.line([(3, 9), (7, 13)], fill=(204, 88, 36, 255), width=2)
    else: # desert_mantle
        d.polygon([(4, 3), (12, 3), (14, 14), (2, 14)], fill=(196, 144, 72, 255), outline=(58, 36, 20, 255))
        d.rectangle([5, 3, 11, 6], fill=(56, 106, 184, 255))
        d.rectangle([6, 7, 10, 13], fill=(246, 206, 74, 255))
    return im


def gen_ro_card_icon(accent: tuple, emblem: tuple, is_mvp: bool) -> Image.Image:
    """Iconic 16x16 Ragnarok Online Monster Card sprite (pink-parchment or gold-violet MVP!)."""
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    border = (255, 212, 54, 255) if is_mvp else (238, 178, 92, 255)
    bg = (58, 26, 86, 255) if is_mvp else (244, 232, 206, 255)
    d.rectangle([2, 1, 13, 14], fill=bg, outline=(32, 20, 36, 255))
    d.rectangle([3, 2, 12, 13], outline=border)
    # Portrait art window
    d.rectangle([4, 3, 11, 10], fill=accent)
    d.ellipse([5, 4, 10, 9], fill=emblem)
    # Card bottom bar / MVP star
    if is_mvp:
        d.rectangle([4, 11, 11, 12], fill=(255, 214, 58, 255))
        d.point((7, 11), fill=(255, 255, 255, 255))
    else:
        d.line([(4, 11), (11, 11)], fill=(162, 132, 92, 255))
    return im


def main() -> None:
    ensure_dirs()
    # 1. Tilesets
    for fn, img in [
        ("ro_plains_tileset.png", gen_ro_plains_tileset()),
        ("ro_forest_tileset.png", gen_ro_forest_tileset()),
        ("ro_desert_tileset.png", gen_ro_desert_tileset()),
    ]:
        p = os.path.join(TILESET_DIR, fn)
        img.save(p)
        print(f"[ROAssets] Tileset {p} ({img.width}x{img.height})")

    # 2. Field Props & Kafra NPC
    for fn, img in [
        ("kafra_tent.png", gen_kafra_tent()),
        ("plains_windmill.png", gen_plains_windmill()),
        ("plains_fence.png", gen_plains_fence()),
        ("forest_shrine_lantern.png", gen_forest_shrine_lantern()),
        ("forest_bamboo.png", gen_forest_bamboo()),
        ("forest_giant_shroom.png", gen_forest_giant_shroom()),
        ("desert_obelisk.png", gen_desert_obelisk()),
        ("desert_palm.png", gen_desert_palm()),
        ("desert_pillar.png", gen_desert_pillar()),
        ("kafra_npc_sheet.png", gen_kafra_npc()),
    ]:
        p = os.path.join(PROP_DIR, fn)
        img.save(p)

    # 3. 15 Animated 4-Frame RO Monsters & 3 Field MVPs
    mobs = [
        ("meadow_poring.png", _make_4frame(24, 24, lambda d, im, fi, fw, fh: _draw_poring(d, im, fi, fw, fh, (248, 136, 168, 255), (255, 212, 228, 255), (108, 36, 62, 255), False))),
        ("fluffy_hopper.png", _make_4frame(24, 24, _draw_hopper)),
        ("silk_larva.png", _make_4frame(24, 24, _draw_larva)),
        ("bard_cricket.png", _make_4frame(28, 28, _draw_cricket)),
        ("king_poring_mvp.png", _make_4frame(44, 44, lambda d, im, fi, fw, fh: _draw_poring(d, im, fi, fw, fh, (252, 122, 166, 255), (255, 228, 240, 255), (112, 28, 62, 255), True))),
        ("forest_shroom.png", _make_4frame(24, 24, _draw_shroom)),
        ("timber_wolf.png", _make_4frame(32, 28, _draw_wolf)),
        ("moss_treant.png", _make_4frame(32, 36, _draw_treant)),
        ("forest_grizzly.png", _make_4frame(36, 36, _draw_grizzly)),
        ("kitsune_mvp.png", _make_4frame(48, 48, _draw_kitsune_mvp)),
        ("sand_strider.png", _make_4frame(32, 28, _draw_sand_strider)),
        ("ember_scorpion.png", _make_4frame(32, 28, _draw_scorpion)),
        ("ruin_mummy.png", _make_4frame(28, 32, _draw_mummy)),
        ("sand_golem.png", _make_4frame(36, 36, _draw_golem)),
        ("pharaoh_mvp.png", _make_4frame(48, 48, _draw_pharaoh_mvp)),
    ]
    for fn, img in mobs:
        img.save(os.path.join(ENEMY_DIR, fn))

    # 4. 19 New Item & Monster Card Icons
    items = [
        ("fly_wing.png", gen_wing_icon((236, 248, 255, 255), (172, 224, 252, 255), False)),
        ("butterfly_wing.png", gen_wing_icon((68, 146, 246, 255), (116, 212, 255, 255), True)),
        ("clover_leaf.png", gen_material_icon("clover")),
        ("spore_cap.png", gen_material_icon("spore")),
        ("ancient_bandage.png", gen_material_icon("bandage")),
        ("sunblade_saber.png", gen_gear_icon("sunblade")),
        ("desert_mantle.png", gen_gear_icon("mantle")),
        # 12 Monster Cards
        ("card_meadow_poring.png", gen_ro_card_icon((112, 198, 128, 255), (248, 136, 168, 255), False)),
        ("card_fluffy_hopper.png", gen_ro_card_icon((136, 206, 126, 255), (248, 244, 232, 255), False)),
        ("card_silk_larva.png", gen_ro_card_icon((88, 148, 72, 255), (156, 222, 82, 255), False)),
        ("card_bard_cricket.png", gen_ro_card_icon((68, 146, 84, 255), (192, 242, 118, 255), False)),
        ("card_king_poring_mvp.png", gen_ro_card_icon((222, 84, 142, 255), (255, 218, 72, 255), True)),
        ("card_forest_shroom.png", gen_ro_card_icon((52, 104, 82, 255), (226, 62, 72, 255), False)),
        ("card_timber_wolf.png", gen_ro_card_icon((58, 78, 98, 255), (186, 196, 212, 255), False)),
        ("card_moss_treant.png", gen_ro_card_icon((44, 92, 54, 255), (146, 102, 62, 255), False)),
        ("card_kitsune_mvp.png", gen_ro_card_icon((128, 48, 178, 255), (255, 192, 72, 255), True)),
        ("card_ember_scorpion.png", gen_ro_card_icon((168, 56, 36, 255), (255, 188, 54, 255), False)),
        ("card_ruin_mummy.png", gen_ro_card_icon((96, 78, 58, 255), (76, 238, 222, 255), False)),
        ("card_pharaoh_mvp.png", gen_ro_card_icon((44, 72, 158, 255), (255, 218, 66, 255), True)),
    ]
    for fn, img in items:
        img.save(os.path.join(ITEM_DIR, fn))

    print(f"[ROAssets] Done! Generated 3 tilesets, 10 props/NPC, {len(mobs)} animated monsters/MVPs, and {len(items)} item/card icons.")


if __name__ == "__main__":
    main()
