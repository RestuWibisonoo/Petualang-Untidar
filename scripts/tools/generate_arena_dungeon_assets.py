#!/usr/bin/env python3
"""
generate_arena_dungeon_assets.py
Generates Minish-Cap / Chrono-Trigger quality 16-bit pixel art for CombatArena & DungeonRoom:
- assets/tilesets/arena_dungeon_tileset.png (128x48 = 8x3 grid of 16x16 tiles)
- assets/objects/arena_brazier.png (24x36)
- assets/objects/dungeon_brazier.png (24x36)
- assets/objects/arena_banner.png (20x34)
- assets/objects/dungeon_pillar.png (24x44)
- assets/objects/weapon_rack.png (32x32)
- assets/enemies/spitter_slime.png (24x24)
- assets/effects/slime_orb.png (12x12)
"""

from __future__ import annotations
import math
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TILES_DIR = os.path.join(ROOT, "assets", "tilesets")
OBJ_DIR = os.path.join(ROOT, "assets", "objects")
ENEMY_DIR = os.path.join(ROOT, "assets", "enemies")
FX_DIR = os.path.join(ROOT, "assets", "effects")

T = (0, 0, 0, 0)


def px(im: Image.Image, x: int, y: int, c: tuple) -> None:
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), c)


def rect(im: Image.Image, x0: int, y0: int, x1: int, y1: int, fill: tuple, outline: tuple | None = None) -> None:
    d = ImageDraw.Draw(im)
    d.rectangle([x0, y0, x1, y1], fill=fill, outline=outline)


def oval(im: Image.Image, x0: int, y0: int, x1: int, y1: int, fill: tuple, outline: tuple | None = None) -> None:
    d = ImageDraw.Draw(im)
    d.ellipse([x0, y0, x1, y1], fill=fill, outline=outline)


def build_tileset() -> Image.Image:
    im = Image.new("RGBA", (128, 48), T)

    def tile_box(tx: int, ty: int) -> tuple[int, int]:
        return tx * 16, ty * 16

    # --- ROW 0: COMBAT ARENA (Warm Javanese Sandstone Colosseum + Slate Fighting Ring) ---
    # (0,0) & (1,0) Carved Warm Sandstone Flagstone A/B
    for variant in (0, 1):
        ox, oy = tile_box(variant, 0)
        rect(im, ox, oy, ox + 15, oy + 15, (186, 166, 134, 255))
        # Masonry joints
        for x in range(16):
            px(im, ox + x, oy, (214, 196, 164, 255))
            px(im, ox + x, oy + 15, (132, 114, 88, 255))
            px(im, ox + x, oy + 7, (140, 122, 94, 255))
            px(im, ox + x, oy + 8, (206, 188, 156, 255))
        split_top = 8 if variant == 0 else 5
        split_bot = 3 if variant == 0 else 11
        for y in range(0, 7):
            px(im, ox + split_top, oy + y, (138, 120, 92, 255))
            if split_top + 1 < 16:
                px(im, ox + split_top + 1, oy + y, (210, 192, 160, 255))
        for y in range(8, 15):
            px(im, ox + split_bot, oy + y, (138, 120, 92, 255))
            if split_bot + 1 < 16:
                px(im, ox + split_bot + 1, oy + y, (210, 192, 160, 255))
        # Subtle stone texture flecks
        for fx, fy in ((3, 3), (12, 4), (9, 11), (14, 12)) if variant == 0 else ((2, 4), (10, 2), (6, 12), (13, 10)):
            px(im, ox + fx, oy + fy, (162, 142, 112, 255))

    # (2,0) & (3,0) Inner Arena Cut-Slate Ring Stone A/B
    for idx, tx in enumerate((2, 3)):
        ox, oy = tile_box(tx, 0)
        rect(im, ox, oy, ox + 15, oy + 15, (64, 72, 90, 255))
        for x in range(16):
            px(im, ox + x, oy, (82, 92, 112, 255))
            px(im, ox + x, oy + 15, (42, 48, 62, 255))
        for y in range(16):
            px(im, ox, oy + y, (78, 86, 106, 255))
            px(im, ox + 15, oy + y, (42, 48, 62, 255))
        # Bevel corner highlight + diagonal chiseling
        px(im, ox + 1, oy + 1, (96, 108, 130, 255))
        if idx == 1:
            # Fine moss crack
            for cx, cy in ((4, 5), (5, 6), (6, 6), (7, 7), (10, 11), (11, 12)):
                px(im, ox + cx, oy + cy, (40, 44, 56, 255))
            px(im, ox + 5, oy + 5, (72, 126, 84, 255))
            px(im, ox + 11, oy + 11, (64, 116, 78, 255))

    # (4,0) Gold-Inlaid Arena Ring Border
    ox, oy = tile_box(4, 0)
    rect(im, ox, oy, ox + 15, oy + 15, (148, 52, 44, 255))
    rect(im, ox + 1, oy + 1, ox + 14, oy + 14, (176, 68, 52, 255), outline=(92, 30, 28, 255))
    rect(im, ox + 3, oy + 3, ox + 12, oy + 12, (226, 184, 74, 255), outline=(140, 96, 28, 255))
    rect(im, ox + 5, oy + 5, ox + 10, oy + 10, (186, 134, 42, 255))
    px(im, ox + 4, oy + 4, (254, 232, 148, 255))

    # (5,0) Glowing Amber Arena Rune Tile
    ox, oy = tile_box(5, 0)
    im.paste(im.crop((32, 0, 48, 16)), (ox, oy))
    oval(im, ox + 2, oy + 2, ox + 13, oy + 13, (56, 62, 82, 255), outline=(232, 178, 66, 255))
    oval(im, ox + 5, oy + 5, ox + 10, oy + 10, (96, 174, 224, 255), outline=(254, 226, 122, 255))
    px(im, ox + 7, oy + 7, (255, 250, 210, 255))
    px(im, ox + 8, oy + 8, (255, 250, 210, 255))

    # (6,0) & (7,0) Arena Battlement Wall & Wall-Mounted Torch
    for idx, tx in enumerate((6, 7)):
        ox, oy = tile_box(tx, 0)
        rect(im, ox, oy, ox + 15, oy + 15, (92, 98, 116, 255))
        rect(im, ox, oy, ox + 15, oy + 3, (144, 152, 172, 255))
        rect(im, ox, oy + 4, ox + 15, oy + 4, (52, 56, 72, 255))
        rect(im, ox, oy + 14, ox + 15, oy + 15, (42, 46, 60, 255))
        for x in range(16):
            px(im, ox + x, oy + 9, (58, 62, 78, 255))
        for y in range(5, 9):
            px(im, ox + 7, oy + y, (58, 62, 78, 255))
        for y in range(10, 14):
            px(im, ox + 3, oy + y, (58, 62, 78, 255))
            px(im, ox + 12, oy + y, (58, 62, 78, 255))
        if idx == 1:
            # Mounted wrought-iron torch with warm flame
            rect(im, ox + 6, oy + 8, ox + 9, oy + 13, (44, 42, 52, 255))
            rect(im, ox + 7, oy + 9, ox + 8, oy + 12, (98, 88, 76, 255))
            oval(im, ox + 5, oy + 3, ox + 10, oy + 9, (242, 126, 34, 255))
            oval(im, ox + 6, oy + 4, ox + 9, oy + 8, (255, 224, 96, 255))
            px(im, ox + 7, oy + 5, (255, 252, 224, 255))

    # --- ROW 1: UNDERGROUND LABYRINTH / DUNGEON SANCTUM ---
    # (0,1), (1,1), (2,1) Obsidian Crypt Flagstones (plain, cracked, mossy)
    for idx in range(3):
        ox, oy = tile_box(idx, 1)
        base = (44, 40, 58, 255) if idx != 2 else (40, 44, 56, 255)
        rect(im, ox, oy, ox + 15, oy + 15, base)
        for x in range(16):
            px(im, ox + x, oy, (62, 56, 80, 255))
            px(im, ox + x, oy + 15, (26, 22, 36, 255))
        for y in range(16):
            px(im, ox, oy + y, (56, 50, 74, 255))
            px(im, ox + 15, oy + y, (26, 22, 36, 255))
        if idx == 1:
            for cx, cy in ((3, 4), (4, 5), (5, 5), (6, 6), (11, 10), (12, 11)):
                px(im, ox + cx, oy + cy, (22, 18, 30, 255))
        elif idx == 2:
            for mx, my, mc in (
                (2, 2, (46, 118, 86, 255)), (3, 2, (66, 148, 102, 255)), (2, 3, (34, 88, 68, 255)),
                (12, 12, (46, 118, 86, 255)), (13, 12, (66, 148, 102, 255)), (12, 13, (34, 88, 68, 255)),
            ):
                px(im, ox + mx, oy + my, mc)

    # (3,1) Royal Violet-Gold Boss Sanctum Floor Tile
    ox, oy = tile_box(3, 1)
    rect(im, ox, oy, ox + 15, oy + 15, (64, 42, 86, 255))
    rect(im, ox + 1, oy + 1, ox + 14, oy + 14, (78, 52, 104, 255), outline=(40, 24, 56, 255))
    px(im, ox + 3, oy + 3, (222, 178, 82, 255))
    px(im, ox + 12, oy + 3, (222, 178, 82, 255))
    px(im, ox + 3, oy + 12, (222, 178, 82, 255))
    px(im, ox + 12, oy + 12, (222, 178, 82, 255))

    # (4,1) Glowing Violet Arcane Boss Seal
    ox, oy = tile_box(4, 1)
    im.paste(im.crop((0, 16, 16, 32)), (ox, oy))
    oval(im, ox + 2, oy + 2, ox + 13, oy + 13, (56, 34, 84, 255), outline=(196, 104, 248, 255))
    oval(im, ox + 5, oy + 5, ox + 10, oy + 10, (132, 62, 212, 255), outline=(244, 198, 108, 255))
    px(im, ox + 7, oy + 7, (255, 232, 255, 255))
    px(im, ox + 8, oy + 8, (255, 232, 255, 255))

    # (5,1) Carved Dungeon Stone Steps
    ox, oy = tile_box(5, 1)
    for row in range(4):
        ry = oy + row * 4
        rect(im, ox, ry, ox + 15, ry, (118, 114, 138, 255))
        rect(im, ox, ry + 1, ox + 15, ry + 2, (82, 78, 100, 255))
        rect(im, ox, ry + 3, ox + 15, ry + 3, (40, 36, 54, 255))

    # (6,1) & (7,1) Obsidian Crypt Wall & Arcane Brazier Sconce Wall
    for idx, tx in enumerate((6, 7)):
        ox, oy = tile_box(tx, 1)
        rect(im, ox, oy, ox + 15, oy + 15, (52, 46, 72, 255))
        rect(im, ox, oy, ox + 15, oy + 3, (86, 78, 112, 255))
        rect(im, ox, oy + 4, ox + 15, oy + 4, (28, 24, 42, 255))
        rect(im, ox, oy + 14, ox + 15, oy + 15, (22, 18, 32, 255))
        for x in range(16):
            px(im, ox + x, oy + 9, (30, 26, 44, 255))
        for y in range(5, 9):
            px(im, ox + 8, oy + y, (30, 26, 44, 255))
        for y in range(10, 14):
            px(im, ox + 4, oy + y, (30, 26, 44, 255))
            px(im, ox + 12, oy + y, (30, 26, 44, 255))
        if idx == 1:
            # Arcane violet-cyan sconce flame
            rect(im, ox + 6, oy + 8, ox + 9, oy + 13, (34, 30, 48, 255))
            oval(im, ox + 5, oy + 3, ox + 10, oy + 9, (148, 72, 242, 255))
            oval(im, ox + 6, oy + 4, ox + 9, oy + 8, (112, 234, 255, 255))
            px(im, ox + 7, oy + 5, (236, 252, 255, 255))

    # --- ROW 2: SHARED ACCENTS & SOUTH WALL CAPS ---
    # (0,2) Floor Grate
    ox, oy = tile_box(0, 2)
    rect(im, ox, oy, ox + 15, oy + 15, (32, 30, 42, 255))
    rect(im, ox + 1, oy + 1, ox + 14, oy + 14, (18, 16, 26, 255), outline=(72, 70, 88, 255))
    for gx in (4, 7, 10, 13):
        rect(im, ox + gx, oy + 2, ox + gx, oy + 13, (66, 64, 80, 255))
    # (1,2) Rubble on Obsidian
    ox, oy = tile_box(1, 2)
    im.paste(im.crop((0, 16, 16, 32)), (ox, oy))
    rect(im, ox + 3, oy + 9, ox + 6, oy + 11, (92, 86, 108, 255), outline=(28, 24, 38, 255))
    rect(im, ox + 9, oy + 6, ox + 11, oy + 8, (78, 74, 96, 255), outline=(28, 24, 38, 255))
    # (2,2) South Wall Cap (Arena)
    ox, oy = tile_box(2, 2)
    rect(im, ox, oy, ox + 15, oy + 15, (72, 78, 96, 255))
    rect(im, ox, oy, ox + 15, oy + 2, (132, 140, 160, 255))
    rect(im, ox, oy + 13, ox + 15, oy + 15, (38, 42, 56, 255))
    for x in (0, 8):
        for y in range(3, 13):
            px(im, ox + x, oy + y, (46, 50, 66, 255))
    # (3,2) South Wall Cap (Dungeon)
    ox, oy = tile_box(3, 2)
    rect(im, ox, oy, ox + 15, oy + 15, (40, 36, 58, 255))
    rect(im, ox, oy, ox + 15, oy + 2, (76, 68, 104, 255))
    rect(im, ox, oy + 13, ox + 15, oy + 15, (20, 16, 30, 255))
    for x in (0, 8):
        for y in range(3, 13):
            px(im, ox + x, oy + y, (24, 20, 36, 255))

    out = os.path.join(TILES_DIR, "arena_dungeon_tileset.png")
    im.save(out)
    print(f"[Assets] Saved {out} ({im.width}x{im.height})")
    return im


def build_brazier(filename: str, is_arcane: bool) -> Image.Image:
    im = Image.new("RGBA", (24, 36), T)
    oval(im, 3, 28, 21, 35, (14, 14, 22, 110))
    # Stone plinth & iron pedestal
    base_hi = (104, 96, 132, 255) if is_arcane else (154, 144, 128, 255)
    base_md = (68, 62, 92, 255) if is_arcane else (112, 104, 94, 255)
    base_dk = (36, 32, 52, 255) if is_arcane else (66, 60, 56, 255)
    rect(im, 5, 25, 18, 32, base_md, outline=(22, 20, 30, 255))
    rect(im, 6, 26, 17, 27, base_hi)
    rect(im, 8, 18, 15, 26, base_dk, outline=(22, 20, 30, 255))
    rect(im, 9, 19, 13, 25, base_md)
    # Iron brazier bowl
    rect(im, 4, 12, 19, 19, (54, 52, 66, 255), outline=(20, 18, 28, 255))
    rect(im, 5, 13, 18, 15, (88, 84, 104, 255))
    # Flame plumes!
    if is_arcane:
        oval(im, 5, 4, 18, 14, (134, 62, 232, 255))
        oval(im, 7, 2, 16, 13, (94, 214, 255, 255))
        oval(im, 9, 6, 14, 12, (232, 250, 255, 255))
    else:
        oval(im, 5, 4, 18, 14, (224, 86, 28, 255))
        oval(im, 7, 2, 16, 13, (254, 184, 48, 255))
        oval(im, 9, 6, 14, 12, (255, 248, 188, 255))
    out = os.path.join(OBJ_DIR, filename)
    im.save(out)
    return im


def build_arena_banner() -> Image.Image:
    im = Image.new("RGBA", (20, 34), T)
    rect(im, 2, 2, 17, 5, (186, 140, 52, 255), outline=(32, 22, 16, 255))
    rect(im, 4, 5, 15, 28, (164, 38, 42, 255), outline=(34, 14, 18, 255))
    rect(im, 5, 6, 14, 26, (192, 48, 52, 255))
    # Gold border & UNTIDAR emblem diamond
    rect(im, 6, 7, 13, 25, (192, 48, 52, 255), outline=(238, 196, 72, 255))
    oval(im, 7, 11, 12, 17, (248, 214, 96, 255), outline=(128, 78, 22, 255))
    # Swallowtail bottom cutout
    for x in range(7, 13):
        px(im, x, 28, T)
    for x in range(8, 12):
        px(im, x, 27, T)
    out = os.path.join(OBJ_DIR, "arena_banner.png")
    im.save(out)
    return im


def build_dungeon_pillar() -> Image.Image:
    im = Image.new("RGBA", (24, 44), T)
    oval(im, 3, 36, 21, 43, (10, 8, 18, 130))
    rect(im, 4, 34, 19, 40, (66, 60, 88, 255), outline=(20, 16, 30, 255))
    rect(im, 5, 35, 18, 36, (98, 90, 124, 255))
    rect(im, 6, 8, 17, 35, (74, 68, 98, 255), outline=(20, 16, 30, 255))
    rect(im, 7, 9, 10, 34, (104, 96, 132, 255))
    rect(im, 14, 9, 16, 34, (48, 44, 68, 255))
    # Carved top capital & glowing rune band
    rect(im, 3, 3, 20, 9, (84, 76, 112, 255), outline=(20, 16, 30, 255))
    rect(im, 4, 4, 19, 6, (118, 110, 148, 255))
    rect(im, 7, 16, 16, 18, (158, 92, 236, 255))
    # Emerald moss creepers
    for mx, my in ((6, 24), (7, 25), (8, 26), (7, 27), (15, 29), (16, 30), (15, 31)):
        px(im, mx, my, (56, 146, 98, 255))
    out = os.path.join(OBJ_DIR, "dungeon_pillar.png")
    im.save(out)
    return im


def build_weapon_rack() -> Image.Image:
    im = Image.new("RGBA", (32, 32), T)
    oval(im, 3, 25, 29, 31, (14, 14, 22, 105))
    # Wooden stand
    rect(im, 5, 8, 8, 28, (132, 82, 44, 255), outline=(38, 22, 14, 255))
    rect(im, 23, 8, 26, 28, (132, 82, 44, 255), outline=(38, 22, 14, 255))
    rect(im, 4, 12, 27, 15, (162, 104, 56, 255), outline=(38, 22, 14, 255))
    rect(im, 4, 22, 27, 25, (146, 92, 48, 255), outline=(38, 22, 14, 255))
    # 3 Standing sparring swords
    for sx in (11, 16, 21):
        rect(im, sx, 4, sx + 1, 22, (206, 218, 234, 255), outline=(36, 40, 54, 255))
        rect(im, sx - 1, 18, sx + 2, 19, (226, 182, 62, 255))
    out = os.path.join(OBJ_DIR, "weapon_rack.png")
    im.save(out)
    return im


def build_spitter_slime() -> Image.Image:
    """Distinct Toxic-Violet & Acid-Lime Ranged Spitter Slime (24x24)!"""
    im = Image.new("RGBA", (24, 24), T)
    oval(im, 3, 17, 21, 22, (14, 10, 22, 115))
    # Slime dome body (violet-purple with glowing acid-lime crest & spots)
    oval(im, 3, 6, 20, 20, (124, 52, 172, 255), outline=(28, 12, 42, 255))
    oval(im, 5, 7, 18, 16, (164, 78, 214, 255))
    oval(im, 6, 8, 12, 11, (214, 156, 250, 255))  # specular highlight
    # Acid-lime dorsal spines / crown
    rect(im, 9, 3, 14, 6, (142, 234, 68, 255), outline=(32, 74, 22, 255))
    px(im, 11, 4, (226, 255, 164, 255))
    # Fierce glowing amber eyes & acid cheek sacs
    rect(im, 7, 12, 9, 14, (28, 12, 34, 255))
    px(im, 8, 12, (255, 226, 72, 255))
    rect(im, 14, 12, 16, 14, (28, 12, 34, 255))
    px(im, 15, 12, (255, 226, 72, 255))
    # Spitting mouth & acid cheek glow
    oval(im, 10, 14, 13, 17, (118, 232, 66, 255), outline=(36, 82, 26, 255))
    px(im, 5, 15, (142, 234, 68, 255))
    px(im, 18, 15, (142, 234, 68, 255))
    out = os.path.join(ENEMY_DIR, "spitter_slime.png")
    im.save(out)
    return im


def build_slime_orb() -> Image.Image:
    im = Image.new("RGBA", (12, 12), T)
    oval(im, 1, 1, 10, 10, (144, 58, 206, 240), outline=(34, 14, 48, 255))
    oval(im, 3, 3, 8, 8, (148, 242, 72, 255))
    rect(im, 4, 4, 6, 6, (236, 255, 190, 255))
    out = os.path.join(FX_DIR, "slime_orb.png")
    im.save(out)
    return im


def main() -> None:
    os.makedirs(TILES_DIR, exist_ok=True)
    os.makedirs(OBJ_DIR, exist_ok=True)
    os.makedirs(ENEMY_DIR, exist_ok=True)
    os.makedirs(FX_DIR, exist_ok=True)

    build_tileset()
    build_brazier("arena_brazier.png", False)
    build_brazier("dungeon_brazier.png", True)
    build_arena_banner()
    build_dungeon_pillar()
    build_weapon_rack()
    build_spitter_slime()
    build_slime_orb()
    print("[ArenaDungeonAssets] All upgraded Arena/Dungeon tiles, props, & Spitter Slime sprites generated!")


if __name__ == "__main__":
    main()
