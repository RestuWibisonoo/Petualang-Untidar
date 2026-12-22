#!/usr/bin/env python3
"""
generate_ro_dungeon_assets.py
Deterministic pixel-art asset generator for Wave 14 (Ragnarok Online Classic Part 2):
- 4 Modular Equipment 128x128 (4x4) Spritesheets (assets/characters/equipment/):
    sunblade_saber_sheet.png, desert_mantle_sheet.png,
    oridecon_claymore_sheet.png, valkyrie_circlet_sheet.png
- 2 RO Field Dungeon Tilesets (128x32 = 8x2 of 16x16, Row 0 walkable, Row 1 solid):
    ro_crypt_tileset.png (Moonshade Crypt), ro_pyramid_tileset.png (Sunscorch Pyramid)
- 6 Dungeon Props (assets/props/ro/):
    crypt_spirit_lantern.png, crypt_stupa.png, crypt_urn.png,
    pyramid_torch.png, pyramid_anubis_statue.png, pyramid_sarcophagus.png
- 10 Animated 4-Frame Monster & Dungeon MVP Spritesheets (assets/enemies/ro/):
    crypt_zombie, bone_archer, phantom_wisp, ember_ninetail, empress_kitsune_mvp,
    tomb_hound, gilded_serpent, obsidian_minotaur, jackal_warden, sovereign_osiris_mvp
- 15 Item & Monster Card 16x16 Icons (assets/items/):
    converter_fire, converter_frost, converter_holy, oridecon_shard, elunium_shard,
    oridecon_claymore, valkyrie_circlet,
    card_crypt_zombie, card_bone_archer, card_phantom_wisp, card_ember_ninetail,
    card_empress_kitsune_mvp, card_tomb_hound, card_obsidian_minotaur, card_sovereign_osiris_mvp
"""

import math
import os
import random
from PIL import Image, ImageDraw

EQUIP_DIR = "assets/characters/equipment"
TILESET_DIR = "assets/tilesets"
PROP_DIR = "assets/props/ro"
ENEMY_DIR = "assets/enemies/ro"
ITEM_DIR = "assets/items"
T = (0, 0, 0, 0)
OUT = (20, 18, 28, 255)


def ensure_dirs() -> None:
    for d in [EQUIP_DIR, TILESET_DIR, PROP_DIR, ENEMY_DIR, ITEM_DIR]:
        os.makedirs(d, exist_ok=True)


def save_img(im: Image.Image, path: str) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path)


# ==============================================================================
# 1. FOUR MODULAR 128x128 (4x4) EQUIPMENT SPRITESHEETS
# ==============================================================================
def gen_sword_sheet(blade_main: tuple, blade_edge: tuple, hilt: tuple, gem: tuple, is_claymore: bool = False) -> Image.Image:
    im = Image.new("RGBA", (128, 128), T)
    d = ImageDraw.Draw(im)
    down_y = [18, 18, 18, 16]
    up_y = [10, 8, 10, 10]
    right_x = [16, 18, 16, 14]
    left_x = [14, 12, 14, 16]
    blen = 10 if is_claymore else 8
    bw = 3 if is_claymore else 2

    for col in range(4):
        ox = col * 32
        # Row 0: DOWN
        hy = down_y[col]
        d.rectangle([ox + 7, hy + 1, ox + 7 + bw, hy + 1 + blen], fill=blade_main, outline=OUT)
        d.line([(ox + 8, hy + 2), (ox + 8, hy + blen)], fill=blade_edge)
        d.rectangle([ox + 5, hy, ox + 10 + (1 if is_claymore else 0), hy + 1], fill=hilt, outline=OUT)
        d.point((ox + 8, hy), fill=gem)

        # Row 1: UP
        hy1 = 32 + up_y[col]
        d.rectangle([ox + 22, hy1 - (2 if is_claymore else 0), ox + 22 + bw, hy1 + blen - 1], fill=blade_main, outline=OUT)
        d.line([(ox + 23, hy1), (ox + 23, hy1 + blen - 2)], fill=blade_edge)
        d.rectangle([ox + 20, hy1 + blen - 2, ox + 25 + (1 if is_claymore else 0), hy1 + blen - 1], fill=hilt, outline=OUT)
        d.point((ox + 23, hy1 + blen - 2), fill=gem)

        # Row 2: RIGHT
        hx2 = ox + right_x[col]
        oy2 = 64 + (16 if col % 2 == 0 else 15)
        d.rectangle([hx2 + 1, oy2 + 1, hx2 + 2 + blen, oy2 + 1 + bw], fill=blade_main, outline=OUT)
        d.line([(hx2 + 2, oy2 + 2), (hx2 + 1 + blen, oy2 + 2)], fill=blade_edge)
        d.rectangle([hx2, oy2, hx2 + 2, oy2 + 3 + bw - 2], fill=hilt, outline=OUT)
        d.point((hx2 + 1, oy2 + 2), fill=gem)

        # Row 3: LEFT
        hx3 = ox + left_x[col]
        oy3 = 96 + (16 if col % 2 == 0 else 15)
        d.rectangle([hx3 - 2 - blen, oy3 + 1, hx3 - 1, oy3 + 1 + bw], fill=blade_main, outline=OUT)
        d.line([(hx3 - 1 - blen, oy3 + 2), (hx3 - 2, oy3 + 2)], fill=blade_edge)
        d.rectangle([hx3 - 2, oy3, hx3, oy3 + 3 + bw - 2], fill=hilt, outline=OUT)
        d.point((hx3 - 1, oy3 + 2), fill=gem)
    return im


def gen_desert_mantle_sheet() -> Image.Image:
    """128x128 (4x4) Desert Mantle body armor aligned to leather_armor_sheet.png."""
    im = Image.new("RGBA", (128, 128), T)
    d = ImageDraw.Draw(im)
    sand_cloth = (212, 174, 108, 255)
    sand_shade = (162, 120, 66, 255)
    gold_trim = (246, 204, 78, 255)
    scarf_red = (188, 56, 48, 255)
    y_off = [0, -1, 0, -1]

    for col in range(4):
        ox = col * 32
        dy = y_off[col]
        # Row 0: DOWN
        d.rectangle([ox + 9, 15 + dy, ox + 22, 23 + dy], fill=sand_cloth, outline=OUT)
        d.rectangle([ox + 10, 15 + dy, ox + 21, 17 + dy], fill=scarf_red)
        d.line([(ox + 10, 22 + dy), (ox + 21, 22 + dy)], fill=gold_trim)
        d.line([(ox + 15, 18 + dy), (ox + 15, 22 + dy)], fill=sand_shade)
        d.point((ox + 16, 17 + dy), fill=gold_trim)

        # Row 1: UP
        d.rectangle([ox + 9, 32 + 15 + dy, ox + 22, 32 + 23 + dy], fill=sand_shade, outline=OUT)
        d.rectangle([ox + 10, 32 + 16 + dy, ox + 21, 32 + 22 + dy], fill=sand_cloth)
        d.rectangle([ox + 10, 32 + 15 + dy, ox + 21, 32 + 17 + dy], fill=scarf_red)
        d.line([(ox + 10, 32 + 22 + dy), (ox + 21, 32 + 22 + dy)], fill=gold_trim)

        # Row 2: RIGHT
        d.rectangle([ox + 11, 64 + 15 + dy, ox + 20, 64 + 23 + dy], fill=sand_cloth, outline=OUT)
        d.rectangle([ox + 11, 64 + 15 + dy, ox + 20, 64 + 17 + dy], fill=scarf_red)
        d.line([(ox + 11, 64 + 22 + dy), (ox + 20, 64 + 22 + dy)], fill=gold_trim)
        d.rectangle([ox + 10, 64 + 17 + dy, ox + 12, 64 + 22 + dy], fill=sand_shade)

        # Row 3: LEFT
        d.rectangle([ox + 11, 96 + 15 + dy, ox + 20, 96 + 23 + dy], fill=sand_cloth, outline=OUT)
        d.rectangle([ox + 11, 96 + 15 + dy, ox + 20, 96 + 17 + dy], fill=scarf_red)
        d.line([(ox + 11, 96 + 22 + dy), (ox + 20, 96 + 22 + dy)], fill=gold_trim)
        d.rectangle([ox + 19, 96 + 17 + dy, ox + 21, 96 + 22 + dy], fill=sand_shade)
    return im


def gen_valkyrie_circlet_sheet() -> Image.Image:
    """128x128 (4x4) Valkyrie Circlet headgear (gold band + white-cyan angel wings)."""
    im = Image.new("RGBA", (128, 128), T)
    d = ImageDraw.Draw(im)
    gold = (248, 206, 78, 255)
    gold_hi = (255, 242, 166, 255)
    wing = (234, 246, 255, 255)
    wing_sh = (156, 198, 238, 255)
    gem = (88, 224, 255, 255)
    y_off = [0, -1, 0, -1]

    for col in range(4):
        ox = col * 32
        dy = y_off[col]
        # Row 0: DOWN
        d.rectangle([ox + 10, 6 + dy, ox + 21, 8 + dy], fill=gold, outline=OUT)
        d.rectangle([ox + 15, 5 + dy, ox + 16, 7 + dy], fill=gem)
        # Left & right feathered Valkyrie wings
        d.polygon([(ox + 10, 7 + dy), (ox + 6, 3 + dy), (ox + 8, 8 + dy)], fill=wing, outline=OUT)
        d.polygon([(ox + 21, 7 + dy), (ox + 25, 3 + dy), (ox + 23, 8 + dy)], fill=wing, outline=OUT)
        d.point((ox + 8, 6 + dy), fill=wing_sh)
        d.point((ox + 23, 6 + dy), fill=wing_sh)

        # Row 1: UP
        d.rectangle([ox + 10, 32 + 6 + dy, ox + 21, 32 + 8 + dy], fill=gold, outline=OUT)
        d.line([(ox + 11, 32 + 7 + dy), (ox + 20, 32 + 7 + dy)], fill=gold_hi)
        d.polygon([(ox + 10, 32 + 7 + dy), (ox + 6, 32 + 3 + dy), (ox + 8, 32 + 8 + dy)], fill=wing, outline=OUT)
        d.polygon([(ox + 21, 32 + 7 + dy), (ox + 25, 32 + 3 + dy), (ox + 23, 32 + 8 + dy)], fill=wing, outline=OUT)

        # Row 2: RIGHT
        d.rectangle([ox + 11, 64 + 6 + dy, ox + 21, 64 + 8 + dy], fill=gold, outline=OUT)
        d.point((ox + 20, 64 + 6 + dy), fill=gem)
        d.polygon([(ox + 13, 64 + 7 + dy), (ox + 7, 64 + 3 + dy), (ox + 10, 64 + 8 + dy)], fill=wing, outline=OUT)

        # Row 3: LEFT
        d.rectangle([ox + 10, 96 + 6 + dy, ox + 20, 96 + 8 + dy], fill=gold, outline=OUT)
        d.point((ox + 11, 96 + 6 + dy), fill=gem)
        d.polygon([(ox + 18, 96 + 7 + dy), (ox + 24, 96 + 3 + dy), (ox + 21, 96 + 8 + dy)], fill=wing, outline=OUT)
    return im


# ==============================================================================
# 2. TWO 128x32 RO DUNGEON TILESETS (Row 0 = Walkable, Row 1 = Solid)
# ==============================================================================
def _fill_speckled(d: ImageDraw.ImageDraw, ox: int, oy: int, base: tuple, accents: list, seed: int, count: int = 24):
    rng = random.Random(seed)
    d.rectangle([ox, oy, ox + 15, oy + 15], fill=base)
    for _ in range(count):
        d.point((ox + rng.randint(0, 15), oy + rng.randint(0, 15)), fill=rng.choice(accents))


def _draw_bridge(d: ImageDraw.ImageDraw, ox: int, oy: int, wood_a: tuple, wood_b: tuple, rail: tuple):
    d.rectangle([ox, oy, ox + 15, oy + 15], fill=wood_a)
    for x in range(0, 16, 4):
        d.rectangle([ox + x, oy, ox + x + 2, oy + 15], fill=wood_b if (x // 4) % 2 == 0 else wood_a)
        d.line([(ox + x + 3, oy), (ox + x + 3, oy + 15)], fill=rail)
    d.rectangle([ox, oy, ox + 15, oy + 1], fill=rail)
    d.rectangle([ox, oy + 14, ox + 15, oy + 15], fill=rail)


def gen_ro_crypt_tileset() -> Image.Image:
    """Moonshade Crypt (Payon Cave inspired blue-slate stone, old shrine timber, spirit water)."""
    im = Image.new("RGBA", (128, 32), T)
    d = ImageDraw.Draw(im)
    # Row 0 Walkable (0..7)
    _fill_speckled(d, 0, 0, (66, 74, 94, 255), [(54, 60, 78, 255), (82, 92, 114, 255)], 401)
    _fill_speckled(d, 16, 0, (62, 70, 90, 255), [(48, 56, 74, 255), (78, 88, 108, 255)], 402)
    # Tile 2: cracked shrine slab + subtle spirit moss
    _fill_speckled(d, 32, 0, (68, 78, 98, 255), [(88, 102, 124, 255), (62, 128, 118, 255)], 403)
    d.rectangle([33, 1, 46, 14], outline=(46, 52, 68, 255))
    d.line([(36, 4), (41, 9), (44, 8)], fill=(42, 46, 62, 255))
    # Tile 3-4: worn stone corridor path
    _fill_speckled(d, 48, 0, (86, 84, 104, 255), [(70, 68, 86, 255), (104, 102, 124, 255)], 404)
    _fill_speckled(d, 64, 0, (82, 80, 100, 255), [(66, 64, 82, 255), (98, 98, 118, 255)], 405)
    # Tile 5: old timber crypt bridge
    _draw_bridge(d, 80, 0, (112, 82, 56, 255), (92, 66, 44, 255), (56, 38, 26, 255))
    # Tile 6: faded teal shrine carpet
    _fill_speckled(d, 96, 0, (54, 98, 112, 255), [(42, 78, 92, 255), (76, 134, 146, 255)], 406)
    d.rectangle([97, 1, 110, 14], outline=(168, 144, 86, 255))
    # Tile 7: ritual altar floor
    _fill_speckled(d, 112, 0, (78, 72, 106, 255), [(116, 98, 152, 255), (58, 52, 82, 255)], 407)
    d.rectangle([114, 2, 125, 13], outline=(132, 166, 212, 255))

    # Row 1 Solid (0..7)
    # 0-1: dark underground water
    for ph, ox in [(0, 0), (1, 16)]:
        d.rectangle([ox, 16, ox + 15, 31], fill=(24, 42, 68, 255))
        for y in [19, 24, 29]:
            sx = (ph * 5 + y) % 9
            d.rectangle([ox + sx, y, ox + sx + 4, y], fill=(48, 88, 126, 255))
            d.point((ox + sx + 1, y), fill=(116, 188, 214, 255))
    # 2: cave wall top
    _fill_speckled(d, 32, 16, (30, 34, 48, 255), [(22, 26, 38, 255), (44, 50, 68, 255)], 410)
    d.rectangle([32, 28, 47, 31], fill=(46, 52, 72, 255))
    # 3: cave wall front masonry
    d.rectangle([48, 16, 63, 31], fill=(44, 50, 70, 255))
    for rx in [48, 56]:
        d.rectangle([rx, 17, rx + 7, 23], fill=(54, 62, 84, 255), outline=(26, 30, 44, 255))
    for rx in [51, 59]:
        d.rectangle([rx, 24, min(63, rx + 7), 30], fill=(48, 54, 74, 255), outline=(26, 30, 44, 255))
    # 4-5: dense rock walls
    _fill_speckled(d, 64, 16, (36, 40, 56, 255), [(24, 28, 40, 255), (56, 64, 86, 255)], 411)
    d.rectangle([64, 16, 79, 31], outline=(20, 22, 34, 255))
    _fill_speckled(d, 80, 16, (32, 36, 52, 255), [(20, 24, 36, 255), (50, 58, 78, 255)], 412)
    d.rectangle([82, 18, 93, 29], fill=(48, 56, 76, 255), outline=(20, 22, 34, 255))
    # 6: shrine wood pillar
    d.rectangle([96, 16, 111, 31], fill=(42, 46, 64, 255))
    d.rectangle([99, 17, 108, 30], fill=(122, 48, 44, 255), outline=(28, 18, 22, 255))
    d.rectangle([100, 18, 107, 20], fill=(214, 176, 82, 255))
    # 7: stone grave rail
    d.rectangle([112, 16, 127, 31], fill=(40, 46, 62, 255))
    d.rectangle([114, 19, 125, 29], fill=(86, 94, 112, 255), outline=(28, 32, 44, 255))
    d.line([(116, 22), (123, 22)], fill=(132, 146, 168, 255))
    return im


def gen_ro_pyramid_tileset() -> Image.Image:
    """Sunscorch Pyramid (Morocc Pyramid inspired sandstone hieroglyphs, crimson-gold carpet)."""
    im = Image.new("RGBA", (128, 32), T)
    d = ImageDraw.Draw(im)
    # Row 0 Walkable (0..7)
    _fill_speckled(d, 0, 0, (176, 142, 92, 255), [(154, 120, 74, 255), (198, 164, 112, 255)], 501)
    d.rectangle([0, 0, 15, 15], outline=(136, 104, 62, 255))
    _fill_speckled(d, 16, 0, (168, 134, 86, 255), [(148, 114, 70, 255), (190, 158, 106, 255)], 502)
    d.rectangle([16, 0, 31, 15], outline=(132, 100, 58, 255))
    # Tile 2: indoor drifted desert sand
    _fill_speckled(d, 32, 0, (214, 178, 112, 255), [(194, 156, 92, 255), (232, 200, 136, 255)], 503)
    # Tile 3-4: ancient marble hieroglyph tiles
    _fill_speckled(d, 48, 0, (192, 162, 114, 255), [(168, 138, 92, 255), (216, 188, 138, 255)], 504)
    d.rectangle([50, 2, 61, 13], outline=(146, 114, 70, 255))
    d.point((55, 7), fill=(138, 104, 60, 255))
    _fill_speckled(d, 64, 0, (186, 156, 108, 255), [(162, 132, 86, 255), (210, 180, 130, 255)], 505)
    # Tile 5: gilded stone bridge over dark chasm
    _draw_bridge(d, 80, 0, (164, 132, 82, 255), (186, 152, 98, 255), (226, 184, 72, 255))
    # Tile 6: royal pharaoh crimson-gold carpet
    _fill_speckled(d, 96, 0, (148, 38, 46, 255), [(124, 28, 36, 255), (172, 52, 56, 255)], 506)
    d.rectangle([97, 1, 110, 14], outline=(236, 192, 72, 255))
    # Tile 7: throne sanctum inlaid sandstone
    _fill_speckled(d, 112, 0, (166, 128, 84, 255), [(224, 184, 76, 255), (134, 98, 60, 255)], 507)
    d.polygon([(120, 2), (125, 7), (120, 13), (114, 7)], outline=(236, 192, 72, 255))

    # Row 1 Solid (0..7)
    # 0-1: dark abyssal pit with subtle gold ember specks
    for ph, ox in [(0, 0), (1, 16)]:
        _fill_speckled(d, ox, 16, (26, 20, 30, 255), [(38, 28, 42, 255), (178, 116, 42, 255)], 510 + ph, 10)
    # 2: pyramid wall top
    _fill_speckled(d, 32, 16, (94, 66, 38, 255), [(74, 50, 28, 255), (118, 86, 52, 255)], 512)
    d.rectangle([32, 28, 47, 31], fill=(142, 104, 58, 255))
    # 3: pyramid wall front hieroglyph blocks
    d.rectangle([48, 16, 63, 31], fill=(122, 88, 48, 255))
    d.rectangle([49, 17, 55, 23], fill=(146, 108, 62, 255), outline=(72, 48, 26, 255))
    d.rectangle([56, 17, 62, 23], fill=(138, 100, 56, 255), outline=(72, 48, 26, 255))
    d.rectangle([49, 24, 62, 30], fill=(134, 96, 54, 255), outline=(72, 48, 26, 255))
    d.line([(52, 27), (59, 27)], fill=(224, 184, 76, 255))
    # 4-5: heavy sandstone wall blocks
    _fill_speckled(d, 64, 16, (108, 76, 44, 255), [(84, 58, 32, 255), (132, 98, 58, 255)], 513)
    d.rectangle([64, 16, 79, 31], outline=(62, 42, 22, 255))
    _fill_speckled(d, 80, 16, (98, 68, 38, 255), [(76, 52, 28, 255), (124, 90, 52, 255)], 514)
    d.rectangle([82, 18, 93, 29], fill=(126, 92, 52, 255), outline=(58, 38, 20, 255))
    # 6: pharaoh pillar
    d.rectangle([96, 16, 111, 31], fill=(92, 64, 36, 255))
    d.rectangle([99, 17, 108, 30], fill=(186, 148, 88, 255), outline=(56, 38, 20, 255))
    d.rectangle([100, 18, 107, 20], fill=(236, 192, 68, 255))
    d.rectangle([100, 27, 107, 29], fill=(168, 42, 46, 255))
    # 7: jackal relief block
    d.rectangle([112, 16, 127, 31], fill=(86, 58, 34, 255))
    d.rectangle([114, 18, 125, 29], fill=(56, 50, 68, 255), outline=(232, 190, 72, 255))
    d.polygon([(117, 20), (120, 25), (123, 20)], fill=(232, 190, 72, 255))
    return im


# ==============================================================================
# 3. SIX DUNGEON PROPS (CRISP Y-SORT ALIGNED)
# ==============================================================================
def gen_dungeon_props() -> None:
    # 1. Crypt Spirit Lantern (24x36)
    im = Image.new("RGBA", (24, 36), T)
    d = ImageDraw.Draw(im)
    d.ellipse([5, 30, 19, 35], fill=(16, 18, 28, 110))
    d.rectangle([9, 26, 14, 32], fill=(82, 92, 112, 255), outline=OUT)
    d.rectangle([10, 16, 13, 27], fill=(96, 106, 126, 255), outline=OUT)
    d.rectangle([7, 8, 16, 17], fill=(64, 72, 92, 255), outline=OUT)
    d.rectangle([9, 10, 14, 15], fill=(96, 224, 255, 255))
    d.rectangle([10, 11, 13, 14], fill=(214, 250, 255, 255))
    d.polygon([(5, 9), (12, 3), (19, 9)], fill=(58, 66, 86, 255), outline=OUT)
    save_img(im, f"{PROP_DIR}/crypt_spirit_lantern.png")

    # 2. Crypt Wooden Stupa (28x42)
    im = Image.new("RGBA", (28, 42), T)
    d = ImageDraw.Draw(im)
    d.ellipse([4, 35, 24, 41], fill=(14, 16, 26, 120))
    d.rectangle([6, 30, 21, 37], fill=(84, 92, 108, 255), outline=OUT)
    d.rectangle([9, 18, 18, 31], fill=(128, 62, 52, 255), outline=OUT)
    d.rectangle([11, 20, 16, 29], fill=(224, 206, 152, 255))
    d.line([(13, 21), (13, 28)], fill=(42, 34, 38, 255))
    d.polygon([(5, 19), (14, 10), (23, 19)], fill=(66, 74, 92, 255), outline=OUT)
    d.polygon([(8, 12), (14, 5), (20, 12)], fill=(78, 88, 108, 255), outline=OUT)
    save_img(im, f"{PROP_DIR}/crypt_stupa.png")

    # 3. Crypt Antique Urn (20x24)
    im = Image.new("RGBA", (20, 24), T)
    d = ImageDraw.Draw(im)
    d.ellipse([4, 18, 16, 23], fill=(14, 16, 26, 110))
    d.ellipse([4, 8, 15, 20], fill=(72, 114, 126, 255), outline=OUT)
    d.rectangle([7, 4, 12, 9], fill=(86, 134, 146, 255), outline=OUT)
    d.line([(6, 13), (13, 13)], fill=(214, 186, 98, 255))
    save_img(im, f"{PROP_DIR}/crypt_urn.png")

    # 4. Pyramid Torch Brazier (24x36)
    im = Image.new("RGBA", (24, 36), T)
    d = ImageDraw.Draw(im)
    d.ellipse([5, 30, 19, 35], fill=(20, 14, 10, 115))
    d.rectangle([8, 27, 15, 32], fill=(166, 128, 70, 255), outline=OUT)
    d.rectangle([10, 15, 13, 28], fill=(184, 144, 78, 255), outline=OUT)
    d.polygon([(6, 13), (17, 13), (15, 18), (8, 18)], fill=(224, 178, 68, 255), outline=OUT)
    d.polygon([(8, 13), (12, 4), (16, 13)], fill=(255, 116, 36, 255))
    d.polygon([(10, 13), (12, 7), (14, 13)], fill=(255, 224, 92, 255))
    save_img(im, f"{PROP_DIR}/pyramid_torch.png")

    # 5. Pyramid Golden Anubis Statue (32x48)
    im = Image.new("RGBA", (32, 48), T)
    d = ImageDraw.Draw(im)
    d.ellipse([4, 41, 28, 47], fill=(18, 14, 10, 120))
    d.rectangle([6, 34, 25, 43], fill=(166, 126, 72, 255), outline=OUT)
    d.rectangle([9, 18, 22, 35], fill=(46, 44, 58, 255), outline=OUT)
    d.rectangle([10, 20, 21, 24], fill=(236, 192, 68, 255))
    d.rectangle([13, 25, 18, 34], fill=(226, 182, 64, 255))
    # Jackal head & tall pointed ears
    d.rectangle([11, 10, 20, 19], fill=(42, 40, 54, 255), outline=OUT)
    d.polygon([(11, 11), (12, 3), (14, 10)], fill=(42, 40, 54, 255), outline=OUT)
    d.polygon([(17, 10), (19, 3), (20, 11)], fill=(42, 40, 54, 255), outline=OUT)
    d.point((13, 14), fill=(255, 208, 64, 255))
    d.point((18, 14), fill=(255, 208, 64, 255))
    save_img(im, f"{PROP_DIR}/pyramid_anubis_statue.png")

    # 6. Pyramid Stone Sarcophagus (34x28)
    im = Image.new("RGBA", (34, 28), T)
    d = ImageDraw.Draw(im)
    d.ellipse([3, 21, 31, 27], fill=(18, 14, 10, 120))
    d.rectangle([4, 8, 29, 23], fill=(168, 134, 82, 255), outline=OUT)
    d.rectangle([6, 10, 27, 20], fill=(198, 162, 98, 255), outline=(92, 66, 34, 255))
    d.rectangle([8, 12, 25, 18], fill=(232, 188, 68, 255), outline=(112, 78, 34, 255))
    d.line([(12, 15), (21, 15)], fill=(158, 38, 44, 255), width=2)
    save_img(im, f"{PROP_DIR}/pyramid_sarcophagus.png")


# ==============================================================================
# 4. TEN ANIMATED 4-FRAME MONSTERS & DUNGEON MVPs (assets/enemies/ro/)
# ==============================================================================
def _make_sheet(fw: int, fh: int, draw_frame) -> Image.Image:
    im = Image.new("RGBA", (fw * 4, fh), T)
    d = ImageDraw.Draw(im)
    for f in range(4):
        draw_frame(d, f * fw, f, fw, fh)
    return im


def gen_dungeon_monsters() -> None:
    # 1. Crypt Zombie (32x32 x4)
    def draw_zombie(d, ox, f, fw, fh):
        bob = [0, -1, 0, 1][f]
        d.ellipse([ox + 8, 25, ox + 24, 30], fill=(16, 18, 28, 110))
        # Tattered dark-blue robe
        d.rectangle([ox + 10, 14 + bob, ox + 21, 26 + bob], fill=(64, 78, 102, 255), outline=OUT)
        d.rectangle([ox + 12, 16 + bob, ox + 19, 24 + bob], fill=(48, 58, 78, 255))
        # Outstretched pale-green arms
        ax = [0, 1, 0, -1][f]
        d.rectangle([ox + 6 + ax, 15 + bob, ox + 10 + ax, 18 + bob], fill=(138, 176, 142, 255), outline=OUT)
        d.rectangle([ox + 21 + ax, 15 + bob, ox + 25 + ax, 18 + bob], fill=(138, 176, 142, 255), outline=OUT)
        # Head + spirit talisman tag on forehead!
        d.ellipse([ox + 10, 5 + bob, ox + 21, 15 + bob], fill=(144, 184, 146, 255), outline=OUT)
        d.rectangle([ox + 14, 7 + bob, ox + 17, 13 + bob], fill=(244, 218, 92, 255), outline=(146, 48, 38, 255))
        d.point((ox + 12, 10 + bob), fill=(255, 76, 68, 255))
        d.point((ox + 19, 10 + bob), fill=(255, 76, 68, 255))
    save_img(_make_sheet(32, 32, draw_zombie), f"{ENEMY_DIR}/crypt_zombie.png")

    # 2. Bone Archer (32x32 x4)
    def draw_archer(d, ox, f, fw, fh):
        bob = [0, -1, 0, 1][f]
        d.ellipse([ox + 8, 25, ox + 24, 30], fill=(16, 18, 28, 110))
        # Ribcage + crimson scarf
        d.rectangle([ox + 11, 14 + bob, ox + 20, 26 + bob], fill=(224, 220, 206, 255), outline=OUT)
        d.line([(ox + 12, 17 + bob), (ox + 19, 17 + bob)], fill=(62, 58, 70, 255))
        d.line([(ox + 12, 20 + bob), (ox + 19, 20 + bob)], fill=(62, 58, 70, 255))
        d.rectangle([ox + 10, 13 + bob, ox + 21, 15 + bob], fill=(168, 44, 54, 255))
        # Skull
        d.ellipse([ox + 10, 4 + bob, ox + 21, 14 + bob], fill=(238, 234, 222, 255), outline=OUT)
        d.rectangle([ox + 12, 8 + bob, ox + 14, 10 + bob], fill=(38, 24, 46, 255))
        d.rectangle([ox + 17, 8 + bob, ox + 19, 10 + bob], fill=(38, 24, 46, 255))
        d.point((ox + 13, 9 + bob), fill=(116, 232, 255, 255))
        d.point((ox + 18, 9 + bob), fill=(116, 232, 255, 255))
        # Drawn bow on side
        bx = 22 + (1 if f in (1, 2) else 0)
        d.arc([ox + bx - 3, 10 + bob, ox + bx + 4, 24 + bob], 270, 90, fill=(154, 102, 54, 255), width=2)
        d.line([(ox + bx, 11 + bob), (ox + bx, 23 + bob)], fill=(214, 214, 224, 255))
    save_img(_make_sheet(32, 32, draw_archer), f"{ENEMY_DIR}/bone_archer.png")

    # 3. Phantom Wisp (32x32 x4)
    def draw_wisp(d, ox, f, fw, fh):
        fl = [0, -2, -1, 1][f]
        d.ellipse([ox + 10, 26, ox + 22, 30], fill=(46, 30, 82, 90))
        d.polygon([(ox + 9, 22 + fl), (ox + 10, 8 + fl), (ox + 21, 8 + fl), (ox + 22, 22 + fl), (ox + 18, 25 + fl), (ox + 15, 22 + fl), (ox + 12, 25 + fl)], fill=(208, 196, 246, 235), outline=(72, 46, 124, 255))
        d.ellipse([ox + 11, 6 + fl, ox + 20, 15 + fl], fill=(232, 224, 255, 245))
        d.rectangle([ox + 13, 10 + fl, ox + 14, 12 + fl], fill=(102, 242, 255, 255))
        d.rectangle([ox + 17, 10 + fl, ox + 18, 12 + fl], fill=(102, 242, 255, 255))
        # Floating spirit orbs
        ang = f * math.pi * 0.5
        px = int(ox + 16 + math.cos(ang) * 9)
        py = int(14 + fl + math.sin(ang) * 4)
        d.ellipse([px - 2, py - 2, px + 2, py + 2], fill=(124, 232, 255, 220))
    save_img(_make_sheet(32, 32, draw_wisp), f"{ENEMY_DIR}/phantom_wisp.png")

    # 4. Ember Nine-Tail (34x34 x4)
    def draw_ninetail(d, ox, f, fw, fh):
        bob = [0, -1, 0, 1][f]
        d.ellipse([ox + 7, 27, ox + 27, 32], fill=(24, 14, 16, 110))
        # Fiery fanned tails behind
        for ti, tx in enumerate([7, 13, 20, 25]):
            tw = [0, -2, 0, 2][(f + ti) % 4]
            d.polygon([(ox + 17, 20 + bob), (ox + tx, 7 + tw + bob), (ox + tx + 3, 14 + bob)], fill=(244, 102, 42, 255), outline=OUT)
            d.point((ox + tx + 1, 9 + tw + bob), fill=(255, 226, 98, 255))
        # Fox body & head
        d.ellipse([ox + 10, 15 + bob, ox + 24, 27 + bob], fill=(244, 156, 72, 255), outline=OUT)
        d.ellipse([ox + 12, 9 + bob, ox + 22, 18 + bob], fill=(252, 178, 92, 255), outline=OUT)
        d.polygon([(ox + 12, 11 + bob), (ox + 11, 5 + bob), (ox + 15, 9 + bob)], fill=(244, 144, 62, 255), outline=OUT)
        d.polygon([(ox + 19, 9 + bob), (ox + 23, 5 + bob), (ox + 22, 11 + bob)], fill=(244, 144, 62, 255), outline=OUT)
        d.point((ox + 14, 13 + bob), fill=(255, 244, 112, 255))
        d.point((ox + 19, 13 + bob), fill=(255, 244, 112, 255))
    save_img(_make_sheet(34, 34, draw_ninetail), f"{ENEMY_DIR}/ember_ninetail.png")

    # 5. Empress Kitsune [MVP] (44x44 x4 — royal crimson-blue flame tails + golden crown!)
    def draw_empress(d, ox, f, fw, fh):
        bob = [0, -2, 0, 1][f]
        d.ellipse([ox + 7, 36, ox + 37, 42], fill=(32, 14, 42, 130))
        # 5 royal blue-gold spirit tails
        for ti, tx in enumerate([5, 12, 20, 28, 35]):
            tw = [0, -2, 0, 2][(f + ti) % 4]
            tcol = (94, 198, 255, 255) if ti % 2 == 0 else (255, 118, 52, 255)
            d.polygon([(ox + 22, 26 + bob), (ox + tx, 7 + tw + bob), (ox + tx + 4, 18 + bob)], fill=tcol, outline=OUT)
            d.point((ox + tx + 2, 10 + tw + bob), fill=(255, 246, 172, 255))
        # Royal crimson-white fox body
        d.ellipse([ox + 11, 18 + bob, ox + 33, 36 + bob], fill=(248, 242, 248, 255), outline=OUT)
        d.rectangle([ox + 14, 24 + bob, ox + 30, 32 + bob], fill=(178, 38, 62, 255))
        d.ellipse([ox + 14, 11 + bob, ox + 30, 23 + bob], fill=(255, 248, 252, 255), outline=OUT)
        d.polygon([(ox + 14, 14 + bob), (ox + 12, 6 + bob), (ox + 18, 12 + bob)], fill=(246, 232, 244, 255), outline=OUT)
        d.polygon([(ox + 26, 12 + bob), (ox + 32, 6 + bob), (ox + 30, 14 + bob)], fill=(246, 232, 244, 255), outline=OUT)
        # Golden MVP crown
        d.polygon([(ox + 17, 11 + bob), (ox + 18, 6 + bob), (ox + 21, 9 + bob), (ox + 22, 5 + bob), (ox + 23, 9 + bob), (ox + 26, 6 + bob), (ox + 27, 11 + bob)], fill=(255, 212, 66, 255), outline=OUT)
        d.rectangle([ox + 18, 16 + bob, ox + 20, 17 + bob], fill=(82, 224, 255, 255))
        d.rectangle([ox + 24, 16 + bob, ox + 26, 17 + bob], fill=(82, 224, 255, 255))
    save_img(_make_sheet(44, 44, draw_empress), f"{ENEMY_DIR}/empress_kitsune_mvp.png")

    # 6. Tomb Hound (32x32 x4 — bandaged mummified jackal hound)
    def draw_hound(d, ox, f, fw, fh):
        bob = [0, -1, 0, 1][f]
        leg = [0, 2, 0, -2][f]
        d.ellipse([ox + 6, 25, ox + 26, 30], fill=(22, 16, 14, 110))
        d.rectangle([ox + 8, 15 + bob, ox + 23, 23 + bob], fill=(212, 198, 166, 255), outline=OUT)
        d.line([(ox + 11, 16 + bob), (ox + 11, 22 + bob)], fill=(142, 126, 98, 255))
        d.line([(ox + 16, 16 + bob), (ox + 16, 22 + bob)], fill=(142, 126, 98, 255))
        d.rectangle([ox + 9 + leg, 22 + bob, ox + 12 + leg, 27], fill=(184, 168, 138, 255), outline=OUT)
        d.rectangle([ox + 19 - leg, 22 + bob, ox + 22 - leg, 27], fill=(184, 168, 138, 255), outline=OUT)
        # Jackal head
        d.rectangle([ox + 18, 9 + bob, ox + 27, 17 + bob], fill=(224, 210, 178, 255), outline=OUT)
        d.polygon([(ox + 19, 10 + bob), (ox + 19, 4 + bob), (ox + 22, 9 + bob)], fill=(64, 52, 74, 255), outline=OUT)
        d.point((ox + 23, 12 + bob), fill=(255, 72, 62, 255))
    save_img(_make_sheet(32, 32, draw_hound), f"{ENEMY_DIR}/tomb_hound.png")

    # 7. Gilded Serpent (34x34 x4 — coiled emerald-gold temple cobra)
    def draw_serpent(d, ox, f, fw, fh):
        sway = [0, 2, 0, -2][f]
        d.ellipse([ox + 7, 26, ox + 27, 32], fill=(20, 16, 12, 110))
        d.ellipse([ox + 8, 20, ox + 26, 29], fill=(56, 148, 86, 255), outline=OUT)
        d.ellipse([ox + 11, 17, ox + 23, 25], fill=(224, 184, 68, 255), outline=OUT)
        # Hood + head swaying
        d.ellipse([ox + 11 + sway, 7, ox + 23 + sway, 18], fill=(64, 164, 92, 255), outline=OUT)
        d.rectangle([ox + 14 + sway, 9, ox + 20 + sway, 16], fill=(242, 202, 82, 255))
        d.point((ox + 15 + sway, 11), fill=(255, 62, 54, 255))
        d.point((ox + 19 + sway, 11), fill=(255, 62, 54, 255))
    save_img(_make_sheet(34, 34, draw_serpent), f"{ENEMY_DIR}/gilded_serpent.png")

    # 8. Obsidian Minotaur (38x38 x4 — heavy horned fiery minotaur with battleaxe!)
    def draw_mino(d, ox, f, fw, fh):
        bob = [0, -1, 0, 1][f]
        d.ellipse([ox + 7, 31, ox + 31, 36], fill=(22, 14, 14, 120))
        # Hulking body
        d.rectangle([ox + 10, 15 + bob, ox + 28, 31 + bob], fill=(82, 46, 48, 255), outline=OUT)
        d.rectangle([ox + 13, 18 + bob, ox + 25, 26 + bob], fill=(116, 62, 54, 255))
        d.rectangle([ox + 11, 26 + bob, ox + 27, 29 + bob], fill=(226, 176, 64, 255))
        # Bull head + curved obsidian/bone horns
        d.rectangle([ox + 13, 7 + bob, ox + 25, 16 + bob], fill=(96, 52, 48, 255), outline=OUT)
        d.polygon([(ox + 13, 9 + bob), (ox + 6, 4 + bob), (ox + 10, 11 + bob)], fill=(238, 228, 202, 255), outline=OUT)
        d.polygon([(ox + 25, 9 + bob), (ox + 32, 4 + bob), (ox + 28, 11 + bob)], fill=(238, 228, 202, 255), outline=OUT)
        d.point((ox + 16, 11 + bob), fill=(255, 146, 44, 255))
        d.point((ox + 22, 11 + bob), fill=(255, 146, 44, 255))
        # Axe on right side
        ay = [0, -2, 0, 1][f]
        d.line([(ox + 31, 10 + ay), (ox + 31, 28 + ay)], fill=(122, 78, 44, 255), width=2)
        d.polygon([(ox + 29, 10 + ay), (ox + 36, 13 + ay), (ox + 35, 19 + ay), (ox + 29, 17 + ay)], fill=(236, 102, 44, 255), outline=OUT)
    save_img(_make_sheet(38, 38, draw_mino), f"{ENEMY_DIR}/obsidian_minotaur.png")

    # 9. Jackal Warden (36x36 x4 — tall Anubis temple guardian with golden spear)
    def draw_warden(d, ox, f, fw, fh):
        bob = [0, -1, 0, 1][f]
        d.ellipse([ox + 8, 29, ox + 28, 34], fill=(18, 14, 26, 115))
        d.rectangle([ox + 12, 14 + bob, ox + 24, 30 + bob], fill=(48, 46, 68, 255), outline=OUT)
        d.rectangle([ox + 13, 15 + bob, ox + 23, 20 + bob], fill=(236, 192, 68, 255))
        d.rectangle([ox + 15, 21 + bob, ox + 21, 29 + bob], fill=(156, 38, 52, 255))
        d.rectangle([ox + 13, 6 + bob, ox + 23, 15 + bob], fill=(42, 40, 58, 255), outline=OUT)
        d.polygon([(ox + 13, 8 + bob), (ox + 13, 1 + bob), (ox + 16, 7 + bob)], fill=(42, 40, 58, 255), outline=OUT)
        d.polygon([(ox + 20, 7 + bob), (ox + 23, 1 + bob), (ox + 23, 8 + bob)], fill=(42, 40, 58, 255), outline=OUT)
        d.point((ox + 15, 10 + bob), fill=(196, 112, 255, 255))
        d.point((ox + 20, 10 + bob), fill=(196, 112, 255, 255))
        # Spear
        d.line([(ox + 28, 5 + bob), (ox + 28, 29 + bob)], fill=(224, 184, 68, 255), width=2)
        d.polygon([(ox + 26, 7 + bob), (ox + 28, 2 + bob), (ox + 30, 7 + bob)], fill=(196, 116, 255, 255))
    save_img(_make_sheet(36, 36, draw_warden), f"{ENEMY_DIR}/jackal_warden.png")

    # 10. Sovereign Osiris [MVP] (48x48 x4 — Endgame Floating Undead Pharaoh Emperor!)
    def draw_osiris(d, ox, f, fw, fh):
        fl = [0, -2, -1, 1][f]
        d.ellipse([ox + 8, 40, ox + 40, 46], fill=(46, 18, 68, 130))
        # Dark-purple & gold royal cape + floating aura
        d.polygon([(ox + 9, 36 + fl), (ox + 14, 16 + fl), (ox + 34, 16 + fl), (ox + 39, 36 + fl)], fill=(86, 34, 118, 255), outline=OUT)
        d.rectangle([ox + 16, 17 + fl, ox + 32, 37 + fl], fill=(222, 206, 172, 255), outline=OUT)
        for by in [21, 25, 29, 33]:
            d.line([(ox + 17, by + fl), (ox + 31, by + fl)], fill=(154, 134, 102, 255))
        # Golden Pharaoh collar & royal nemes headdress
        d.rectangle([ox + 14, 16 + fl, ox + 34, 21 + fl], fill=(246, 202, 68, 255), outline=OUT)
        d.polygon([(ox + 12, 16 + fl), (ox + 16, 5 + fl), (ox + 32, 5 + fl), (ox + 36, 16 + fl)], fill=(48, 62, 126, 255), outline=OUT)
        d.line([(ox + 15, 9 + fl), (ox + 33, 9 + fl)], fill=(246, 204, 72, 255), width=2)
        d.rectangle([ox + 18, 9 + fl, ox + 30, 17 + fl], fill=(182, 198, 174, 255), outline=OUT)
        # Tall Golden Osiris Crown
        d.polygon([(ox + 20, 7 + fl), (ox + 24, 1 + fl), (ox + 28, 7 + fl)], fill=(255, 216, 72, 255), outline=OUT)
        # Glowing violet eyes
        d.rectangle([ox + 20, 12 + fl, ox + 22, 13 + fl], fill=(224, 108, 255, 255))
        d.rectangle([ox + 26, 12 + fl, ox + 28, 13 + fl], fill=(224, 108, 255, 255))
        # Orbiting curse runes
        ang = f * math.pi * 0.5
        for side in (-1, 1):
            rx = int(ox + 24 + side * 16 + math.cos(ang) * 2)
            ry = int(22 + fl + math.sin(ang) * 4 * side)
            d.ellipse([rx - 2, ry - 2, rx + 2, ry + 2], fill=(214, 96, 255, 235), outline=(255, 224, 98, 255))
    save_img(_make_sheet(48, 48, draw_osiris), f"{ENEMY_DIR}/sovereign_osiris_mvp.png")


# ==============================================================================
# 5. FIFTEEN 16x16 ITEM, ORE, GEAR & MONSTER CARD ICONS (assets/items/)
# ==============================================================================
def _make_converter_icon(bg: tuple, rune: tuple, hi: tuple) -> Image.Image:
    im = Image.new("RGBA", (16, 16), T)
    d = ImageDraw.Draw(im)
    # Rolled parchment scroll with elemental seal
    d.rectangle([3, 2, 12, 13], fill=(238, 222, 184, 255), outline=OUT)
    d.rectangle([2, 2, 13, 4], fill=(186, 146, 86, 255), outline=OUT)
    d.rectangle([2, 12, 13, 14], fill=(186, 146, 86, 255), outline=OUT)
    d.ellipse([5, 5, 10, 10], fill=bg, outline=rune)
    d.point((7, 7), fill=hi)
    d.point((8, 7), fill=hi)
    return im


def _make_ore_icon(main: tuple, mid: tuple, hi: tuple) -> Image.Image:
    im = Image.new("RGBA", (16, 16), T)
    d = ImageDraw.Draw(im)
    d.polygon([(8, 1), (13, 5), (12, 12), (8, 14), (4, 12), (3, 5)], fill=main, outline=OUT)
    d.polygon([(8, 2), (11, 6), (8, 12), (5, 6)], fill=mid)
    d.line([(6, 5), (8, 3), (9, 5)], fill=hi)
    return im


def _make_card_icon(border: tuple, bg: tuple, motif: tuple, is_mvp: bool = False) -> Image.Image:
    im = Image.new("RGBA", (16, 16), T)
    d = ImageDraw.Draw(im)
    d.rectangle([2, 1, 13, 14], fill=border, outline=OUT)
    d.rectangle([4, 3, 11, 12], fill=bg)
    d.polygon([(8, 4), (10, 8), (8, 11), (6, 8)], fill=motif)
    if is_mvp:
        d.rectangle([3, 1, 12, 2], fill=(255, 226, 82, 255))
        d.point((8, 2), fill=(255, 86, 118, 255))
        d.point((8, 7), fill=(255, 255, 255, 255))
    return im


def gen_item_icons() -> None:
    save_img(_make_converter_icon((244, 88, 38, 255), (168, 32, 18, 255), (255, 224, 96, 255)), f"{ITEM_DIR}/converter_fire.png")
    save_img(_make_converter_icon((68, 188, 255, 255), (34, 96, 178, 255), (232, 250, 255, 255)), f"{ITEM_DIR}/converter_frost.png")
    save_img(_make_converter_icon((255, 214, 78, 255), (192, 132, 28, 255), (255, 255, 232, 255)), f"{ITEM_DIR}/converter_holy.png")

    # Oridecon Shard (crimson-gold metallic crystal) & Elunium Shard (sapphire-silver crystal)
    save_img(_make_ore_icon((206, 76, 48, 255), (244, 154, 74, 255), (255, 234, 148, 255)), f"{ITEM_DIR}/oridecon_shard.png")
    save_img(_make_ore_icon((66, 128, 218, 255), (124, 198, 255, 255), (232, 248, 255, 255)), f"{ITEM_DIR}/elunium_shard.png")

    # Oridecon Claymore icon
    im = Image.new("RGBA", (16, 16), T)
    d = ImageDraw.Draw(im)
    d.line([(2, 13), (13, 2)], fill=OUT, width=4)
    d.line([(3, 12), (13, 2)], fill=(236, 116, 62, 255), width=2)
    d.line([(5, 10), (13, 2)], fill=(255, 224, 132, 255), width=1)
    d.line([(2, 9), (6, 13)], fill=(246, 196, 66, 255), width=2)
    save_img(im, f"{ITEM_DIR}/oridecon_claymore.png")

    # Valkyrie Circlet icon
    im = Image.new("RGBA", (16, 16), T)
    d = ImageDraw.Draw(im)
    d.polygon([(5, 9), (1, 3), (4, 11)], fill=(232, 246, 255, 255), outline=OUT)
    d.polygon([(10, 9), (14, 3), (11, 11)], fill=(232, 246, 255, 255), outline=OUT)
    d.rectangle([4, 8, 11, 11], fill=(246, 202, 72, 255), outline=OUT)
    d.rectangle([7, 7, 8, 9], fill=(82, 224, 255, 255))
    save_img(im, f"{ITEM_DIR}/valkyrie_circlet.png")

    # 8 New Monster Cards (2 MVP cards!)
    cards = [
        ("card_crypt_zombie", (134, 168, 146, 255), (42, 54, 68, 255), (168, 222, 162, 255), False),
        ("card_bone_archer", (196, 188, 166, 255), (52, 42, 62, 255), (242, 236, 222, 255), False),
        ("card_phantom_wisp", (156, 134, 236, 255), (38, 32, 72, 255), (124, 236, 255, 255), False),
        ("card_ember_ninetail", (242, 132, 56, 255), (68, 28, 24, 255), (255, 214, 78, 255), False),
        ("card_empress_kitsune_mvp", (255, 198, 64, 255), (96, 26, 56, 255), (108, 228, 255, 255), True),
        ("card_tomb_hound", (206, 178, 128, 255), (58, 44, 34, 255), (246, 102, 78, 255), False),
        ("card_obsidian_minotaur", (218, 92, 54, 255), (48, 28, 28, 255), (255, 178, 68, 255), False),
        ("card_sovereign_osiris_mvp", (255, 206, 62, 255), (66, 22, 92, 255), (226, 118, 255, 255), True),
    ]
    for cname, brd, bg, mot, is_mvp in cards:
        save_img(_make_card_icon(brd, bg, mot, is_mvp), f"{ITEM_DIR}/{cname}.png")


def main() -> None:
    ensure_dirs()
    # 1. Modular 128x128 Equipment Sheets (Tahap 1 fixes + Wave 14 Epic Craft gear!)
    save_img(gen_sword_sheet((246, 196, 64, 255), (255, 246, 184, 255), (186, 114, 38, 255), (255, 112, 52, 255), False), f"{EQUIP_DIR}/sunblade_saber_sheet.png")
    save_img(gen_desert_mantle_sheet(), f"{EQUIP_DIR}/desert_mantle_sheet.png")
    save_img(gen_sword_sheet((218, 92, 52, 255), (255, 218, 122, 255), (246, 198, 68, 255), (255, 248, 212, 255), True), f"{EQUIP_DIR}/oridecon_claymore_sheet.png")
    save_img(gen_valkyrie_circlet_sheet(), f"{EQUIP_DIR}/valkyrie_circlet_sheet.png")

    # 2. Dungeon Tilesets
    save_img(gen_ro_crypt_tileset(), f"{TILESET_DIR}/ro_crypt_tileset.png")
    save_img(gen_ro_pyramid_tileset(), f"{TILESET_DIR}/ro_pyramid_tileset.png")

    # 3. Props, Monsters, Item & Card Icons
    gen_dungeon_props()
    gen_dungeon_monsters()
    gen_item_icons()
    print("[RODungeonAssets] Generated all 37 Wave 14 pixel-art assets cleanly!")


if __name__ == "__main__":
    main()
