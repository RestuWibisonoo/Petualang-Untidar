#!/usr/bin/env python3
"""
generate_anime_dungeon_assets.py
Generates crisp 16-bit anime fantasy pixel art for Petualang Untidar's Dungeon Expansion:
- assets/tilesets/dungeon_frontier_tileset.png (128x32 = 8x2 16px tiles)
- assets/objects/east_dungeon_arch.png (32x92 overhead road arch)
- assets/objects/dungeon_rift_gate.png (128x72 = 2 frames of 64x72 monumental anime rift gate)
- assets/objects/guild_tent.png (64x56 expedition guild tent)
- assets/objects/campfire_prop.png (56x28 = 2 frames of 28x28 flickering campfire)
- assets/objects/breakable_crate.png (20x22)
- assets/objects/breakable_barrel.png (18x22)
- assets/objects/breakable_crystal.png (18x24)
- assets/objects/dungeon_switch.png (44x24 = 2 frames of 22x24 off/on crystal switch)
- assets/objects/dungeon_iron_gate.png (96x36 = 2 frames of 48x36 closed/open iron portcullis)
- assets/ui/touch_btn_guard.png (48x48 crisp shield button)
"""

from __future__ import annotations
import math
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TILES_DIR = os.path.join(ROOT, "assets", "tilesets")
OBJ_DIR = os.path.join(ROOT, "assets", "objects")
UI_DIR = os.path.join(ROOT, "assets", "ui")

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


def poly(im: Image.Image, pts: list[tuple[int, int]], fill: tuple, outline: tuple | None = None) -> None:
    d = ImageDraw.Draw(im)
    d.polygon(pts, fill=fill, outline=outline)


def build_frontier_tileset() -> Image.Image:
    im = Image.new("RGBA", (128, 32), T)

    def tb(tx: int, ty: int) -> tuple[int, int]:
        return tx * 16, ty * 16

    # (0,0) & (1,0): Lush anime highland grass & wildflower moss
    for variant in (0, 1):
        ox, oy = tb(variant, 0)
        rect(im, ox, oy, ox + 15, oy + 15, (56, 114, 68, 255))
        tufts = ((2, 3), (9, 5), (13, 11), (5, 13)) if variant == 0 else ((3, 2), (11, 4), (4, 10), (12, 13))
        for bx, by in tufts:
            px(im, ox + bx, oy + by, (74, 144, 82, 255))
            px(im, ox + bx + 1, oy + by - 1, (92, 166, 94, 255))
            px(im, ox + bx, oy + by + 1, (40, 88, 54, 255))
        if variant == 1:
            # Tiny anime glowing blue & gold highland wildflowers
            px(im, ox + 6, oy + 7, (124, 224, 255, 255))
            px(im, ox + 12, oy + 8, (254, 224, 114, 255))
            px(im, ox + 3, oy + 12, (186, 148, 255, 255))

    # (2,0) & (3,0): Expedition cobble/dirt frontier road A/B
    for variant in (0, 1):
        ox, oy = tb(2 + variant, 0)
        rect(im, ox, oy, ox + 15, oy + 15, (168, 138, 98, 255))
        stones = (
            [(1, 1, 6, 6), (8, 2, 14, 7), (2, 9, 8, 14), (10, 9, 14, 14)]
            if variant == 0
            else [(2, 2, 7, 7), (9, 1, 14, 6), (1, 9, 6, 14), (8, 8, 14, 13)]
        )
        for sx0, sy0, sx1, sy1 in stones:
            rect(im, ox + sx0, oy + sy0, ox + sx1, oy + sy1, (186, 158, 116, 255), outline=(128, 102, 72, 255))
            px(im, ox + sx0 + 1, oy + sy0 + 1, (212, 188, 144, 255))

    # (4,0) & (5,0): Ancient carved ruin plaza flagstones A/B
    for variant in (0, 1):
        ox, oy = tb(4 + variant, 0)
        rect(im, ox, oy, ox + 15, oy + 15, (112, 110, 138, 255))
        for x in range(16):
            px(im, ox + x, oy, (144, 142, 174, 255))
            px(im, ox + x, oy + 15, (72, 70, 96, 255))
            px(im, ox + x, oy + 7, (78, 76, 102, 255))
        for y in range(16):
            px(im, ox, oy + y, (134, 132, 164, 255))
            px(im, ox + 15, oy + y, (72, 70, 96, 255))
        split = 8 if variant == 0 else 5
        for y in range(0, 8):
            px(im, ox + split, oy + y, (78, 76, 102, 255))
        if variant == 1:
            # Tiny moss creeping into ruin cracks
            px(im, ox + 4, oy + 7, (68, 142, 86, 255))
            px(im, ox + 5, oy + 7, (88, 168, 98, 255))
            px(im, ox + 11, oy + 14, (68, 142, 86, 255))

    # (6,0) & (7,0): Highland Cliff Wall Face & Moss-Capped Cliff Rim (SOLID)
    for variant in (0, 1):
        ox, oy = tb(6 + variant, 0)
        rect(im, ox, oy, ox + 15, oy + 15, (68, 64, 88, 255))
        rect(im, ox, oy, ox + 15, oy + 4, (58, 116, 74, 255) if variant == 1 else (98, 94, 124, 255))
        rect(im, ox, oy + 4, ox + 15, oy + 5, (42, 38, 58, 255))
        rect(im, ox, oy + 14, ox + 15, oy + 15, (34, 30, 48, 255))
        for cx in (4, 11):
            for y in range(6, 14):
                px(im, ox + cx, oy + y, (46, 42, 62, 255))
                if cx + 1 < 16:
                    px(im, ox + cx + 1, oy + y, (88, 84, 112, 255))

    # (0,1) & (1,1): Boundary Boulder Wall & Ancient Ruin Pillar Border (SOLID)
    ox, oy = tb(0, 1)
    rect(im, ox, oy, ox + 15, oy + 15, (52, 54, 74, 255))
    oval(im, ox + 1, oy + 2, ox + 14, oy + 14, (92, 92, 116, 255), outline=(36, 36, 52, 255))
    oval(im, ox + 3, oy + 3, ox + 11, oy + 9, (124, 124, 152, 255))
    px(im, ox + 5, oy + 4, (158, 160, 188, 255))
    # Moss cap on rock
    rect(im, ox + 3, oy + 2, ox + 10, oy + 4, (66, 134, 82, 255))

    ox, oy = tb(1, 1)
    rect(im, ox, oy, ox + 15, oy + 15, (64, 58, 86, 255))
    rect(im, ox + 1, oy + 1, ox + 14, oy + 14, (86, 78, 114, 255), outline=(38, 34, 54, 255))
    rect(im, ox + 4, oy + 4, ox + 11, oy + 11, (54, 46, 82, 255), outline=(124, 184, 244, 255))
    px(im, ox + 7, oy + 7, (176, 240, 255, 255))
    px(im, ox + 8, oy + 8, (176, 240, 255, 255))

    # (2,1) & (3,1): Mystic Rift Dais & Glowing Anime Mana Circle Rune
    ox, oy = tb(2, 1)
    rect(im, ox, oy, ox + 15, oy + 15, (72, 52, 108, 255))
    rect(im, ox + 1, oy + 1, ox + 14, oy + 14, (92, 68, 136, 255), outline=(46, 32, 74, 255))
    px(im, ox + 2, oy + 2, (164, 132, 232, 255))
    px(im, ox + 13, oy + 2, (164, 132, 232, 255))
    px(im, ox + 2, oy + 13, (164, 132, 232, 255))
    px(im, ox + 13, oy + 13, (164, 132, 232, 255))

    ox, oy = tb(3, 1)
    im.paste(im.crop((32, 16, 48, 32)), (ox, oy))
    oval(im, ox + 2, oy + 2, ox + 13, oy + 13, (56, 38, 96, 255), outline=(104, 224, 255, 255))
    oval(im, ox + 5, oy + 5, ox + 10, oy + 10, (148, 86, 246, 255), outline=(238, 212, 128, 255))
    px(im, ox + 7, oy + 7, (240, 252, 255, 255))
    px(im, ox + 8, oy + 8, (240, 252, 255, 255))

    # (4,1) & (5,1): Crystal Mountain Spring Water A/B (SOLID)
    for variant in (0, 1):
        ox, oy = tb(4 + variant, 1)
        rect(im, ox, oy, ox + 15, oy + 15, (42, 148, 206, 255))
        shimmers = ((2, 4, 6), (9, 10, 13)) if variant == 0 else ((4, 3, 8), (7, 11, 12))
        for x0, y0, x1 in shimmers:
            for x in range(x0, x1):
                px(im, ox + x, oy + y0, (124, 226, 255, 255))
            px(im, ox + x0, oy + y0 + 1, (30, 112, 168, 255))

    # (6,1) & (7,1): Carved Ruin Steps & Lantern Stone Marker
    ox, oy = tb(6, 1)
    for r in range(4):
        ry = oy + r * 4
        rect(im, ox, ry, ox + 15, ry, (154, 152, 184, 255))
        rect(im, ox, ry + 1, ox + 15, ry + 2, (112, 110, 140, 255))
        rect(im, ox, ry + 3, ox + 15, ry + 3, (64, 62, 86, 255))

    ox, oy = tb(7, 1)
    im.paste(im.crop((64, 0, 80, 16)), (ox, oy))
    rect(im, ox + 5, oy + 5, ox + 10, oy + 10, (226, 188, 86, 255), outline=(124, 88, 32, 255))
    rect(im, ox + 7, oy + 7, ox + 8, oy + 8, (116, 232, 255, 255))

    return im


def build_east_dungeon_arch() -> Image.Image:
    """32x92 overhead road arch bridging the east-north campus exit toward Zona Dungeon."""
    im = Image.new("RGBA", (32, 92), T)
    # Side stone corbel sockets at top/bottom connecting to Gerbang pillars
    rect(im, 6, 0, 25, 10, (74, 72, 98, 255), outline=(30, 28, 44, 255))
    rect(im, 6, 81, 25, 91, (74, 72, 98, 255), outline=(30, 28, 44, 255))
    # Main dark iron & obsidian-navy span beam with gold trim
    rect(im, 8, 6, 23, 85, (38, 44, 74, 255), outline=(18, 20, 34, 255))
    rect(im, 10, 8, 21, 83, (52, 60, 102, 255))
    # Gold border rails
    for y in range(8, 84):
        px(im, 10, y, (228, 186, 76, 255))
        px(im, 21, y, (228, 186, 76, 255))
    # Center glowing violet-cyan frontier crest
    rect(im, 7, 34, 24, 57, (44, 34, 78, 255), outline=(238, 198, 86, 255))
    oval(im, 11, 40, 20, 51, (96, 62, 188, 255), outline=(122, 232, 255, 255))
    oval(im, 13, 43, 18, 48, (164, 244, 255, 255))
    # Glowing lantern pips along arch
    for ly in (18, 26, 65, 73):
        rect(im, 14, ly, 17, ly + 3, (124, 228, 255, 255), outline=(38, 64, 96, 255))
        px(im, 15, ly + 1, (242, 252, 255, 255))
    return im


def build_dungeon_rift_gate() -> Image.Image:
    """128x72 (2 frames of 64x72): Anime fantasy monumental stone archway & dimensional mana rift!"""
    im = Image.new("RGBA", (128, 72), T)
    for frame in (0, 1):
        ox = frame * 64
        # Base ground shadow
        oval(im, ox + 4, 60, ox + 59, 70, (14, 12, 26, 150))
        # Stepped stone plinth
        rect(im, ox + 6, 58, ox + 57, 67, (76, 72, 102, 255), outline=(28, 24, 42, 255))
        rect(im, ox + 10, 54, ox + 53, 60, (104, 100, 134, 255), outline=(34, 30, 50, 255))

        # Swirling dimensional portal interior (x: 17..46, y: 18..57)
        if frame == 0:
            # Sealed Crimson-Violet Arcane Barrier
            rect(im, ox + 17, 20, ox + 46, 57, (46, 22, 58, 255))
            oval(im, ox + 19, 22, ox + 44, 54, (78, 28, 74, 255), outline=(196, 62, 104, 255))
            # Diagonal crimson rune seal bars
            d = ImageDraw.Draw(im)
            d.line([(ox + 19, 25), (ox + 44, 53)], fill=(238, 86, 114, 255), width=2)
            d.line([(ox + 44, 25), (ox + 19, 53)], fill=(238, 86, 114, 255), width=2)
            oval(im, ox + 27, 34, ox + 36, 43, (232, 186, 74, 255), outline=(92, 26, 38, 255))
            rect(im, ox + 30, 37, ox + 33, 40, (62, 18, 28, 255))
        else:
            # Awakened Swirling Anime Cyan-Violet Rift Vortex!
            rect(im, ox + 17, 20, ox + 46, 57, (28, 34, 96, 255))
            oval(im, ox + 18, 21, ox + 45, 55, (64, 54, 174, 255), outline=(104, 224, 255, 255))
            oval(im, ox + 22, 25, ox + 41, 51, (106, 86, 232, 255), outline=(164, 244, 255, 255))
            oval(im, ox + 26, 30, ox + 37, 46, (132, 238, 255, 255))
            oval(im, ox + 29, 34, ox + 34, 42, (242, 254, 255, 255))
            for sx, sy in ((21, 28), (42, 30), (23, 48), (40, 46)):
                px(im, ox + sx, sy, (244, 234, 154, 255))

        # Left & Right Carved Stone Pillars with Glowing Runes
        for px0 in (8, 46):
            rect(im, ox + px0, 18, ox + px0 + 9, 58, (88, 84, 116, 255), outline=(28, 24, 42, 255))
            rect(im, ox + px0 + 1, 19, ox + px0 + 3, 57, (124, 120, 158, 255))
            rect(im, ox + px0 - 1, 16, ox + px0 + 10, 20, (118, 114, 148, 255), outline=(28, 24, 42, 255))
            rect(im, ox + px0 - 1, 55, ox + px0 + 10, 59, (118, 114, 148, 255), outline=(28, 24, 42, 255))
            rune_c = (242, 92, 118, 255) if frame == 0 else (112, 236, 255, 255)
            for ry in (26, 35, 44):
                rect(im, ox + px0 + 4, ry, ox + px0 + 6, ry + 4, rune_c)

        # Monumental Pointed Anime Archway Crown
        poly(
            im,
            [(ox + 6, 18), (ox + 16, 6), (ox + 47, 6), (ox + 57, 18), (ox + 48, 22), (ox + 15, 22)],
            (94, 90, 126, 255),
            outline=(28, 24, 42, 255),
        )
        poly(
            im,
            [(ox + 12, 16), (ox + 19, 9), (ox + 44, 9), (ox + 51, 16), (ox + 46, 19), (ox + 17, 19)],
            (126, 122, 162, 255),
        )
        # Crown Arcane Keystone Gem
        gem_outer = (232, 74, 108, 255) if frame == 0 else (96, 226, 255, 255)
        gem_inner = (255, 194, 198, 255) if frame == 0 else (244, 254, 255, 255)
        poly(im, [(ox + 31, 2), (ox + 37, 11), (ox + 31, 18), (ox + 25, 11)], gem_outer, outline=(36, 24, 52, 255))
        poly(im, [(ox + 31, 5), (ox + 34, 11), (ox + 31, 14), (ox + 28, 11)], gem_inner)

        # Gold ornamental horn tips
        rect(im, ox + 13, 5, ox + 16, 9, (226, 184, 74, 255), outline=(66, 44, 20, 255))
        rect(im, ox + 47, 5, ox + 50, 9, (226, 184, 74, 255), outline=(66, 44, 20, 255))

    return im


def build_guild_tent() -> Image.Image:
    """64x56 anime Adventurer Guild expedition tent with UNTIDAR blue-gold pennant."""
    im = Image.new("RGBA", (64, 56), T)
    # Shadow
    oval(im, 4, 44, 59, 54, (14, 18, 24, 130))
    # Rear canvas & side walls
    poly(im, [(8, 48), (12, 22), (51, 22), (55, 48)], (214, 198, 164, 255), outline=(56, 44, 34, 255))
    # Canvas shading stripes
    for sx in (16, 24, 39, 47):
        for y in range(24, 47):
            px(im, sx, y, (186, 168, 134, 255))
    # Dark interior doorway flap
    poly(im, [(25, 48), (31, 28), (38, 48)], (34, 28, 42, 255), outline=(64, 48, 36, 255))
    # Rolled door flaps
    poly(im, [(21, 46), (29, 28), (26, 48)], (236, 224, 194, 255), outline=(74, 58, 44, 255))
    poly(im, [(42, 46), (34, 28), (37, 48)], (236, 224, 194, 255), outline=(74, 58, 44, 255))
    # Royal UNTIDAR navy-cobalt sloped roof canopy with gold trim!
    poly(im, [(6, 25), (31, 10), (57, 25), (52, 27), (31, 15), (11, 27)], (42, 74, 146, 255), outline=(22, 34, 68, 255))
    poly(im, [(10, 24), (31, 12), (53, 24)], (58, 96, 178, 255))
    # Gold scalloped valance trim
    for gx in range(8, 55, 4):
        rect(im, gx, 24, gx + 2, 26, (236, 194, 72, 255))
    # Pole + fluttering guild pennant on top
    rect(im, 31, 2, 32, 12, (112, 78, 46, 255))
    poly(im, [(33, 2), (46, 5), (33, 9)], (234, 184, 56, 255), outline=(92, 58, 20, 255))
    # Warm lantern hanging beside tent entrance
    rect(im, 43, 30, 47, 36, (255, 222, 108, 255), outline=(88, 54, 24, 255))
    px(im, 45, 32, (255, 252, 224, 255))
    return im


def build_campfire() -> Image.Image:
    """56x28 (2 frames of 28x28) flickering warm adventurer campfire."""
    im = Image.new("RGBA", (56, 28), T)
    for f in (0, 1):
        ox = f * 28
        oval(im, ox + 3, 14, ox + 24, 25, (28, 22, 20, 150))
        # Stone ring
        stones = [(5, 17), (10, 21), (17, 21), (21, 17), (19, 13), (7, 13)]
        for sx, sy in stones:
            oval(im, ox + sx - 2, sy - 2, ox + sx + 2, sy + 2, (124, 122, 138, 255), outline=(44, 42, 56, 255))
            px(im, ox + sx - 1, sy - 1, (164, 162, 178, 255))
        # Crossed logs
        rect(im, ox + 8, 16, ox + 19, 19, (112, 68, 38, 255), outline=(56, 32, 18, 255))
        rect(im, ox + 11, 14, ox + 16, 20, (134, 82, 46, 255), outline=(56, 32, 18, 255))
        # Animated flame
        dy = 0 if f == 0 else -1
        dx = 0 if f == 0 else 1
        poly(
            im,
            [(ox + 9, 17), (ox + 11, 10 + dy), (ox + 14 + dx, 4 + dy), (ox + 17, 10), (ox + 19, 17)],
            (238, 104, 34, 255),
            outline=(142, 42, 18, 255),
        )
        poly(
            im,
            [(ox + 11, 16), (ox + 14 + dx, 8 + dy), (ox + 17, 16)],
            (255, 214, 74, 255),
        )
        rect(im, ox + 13, 13, ox + 15, 15, (255, 250, 214, 255))
        # Tiny rising ember spark
        px(im, ox + (10 if f == 0 else 18), 3 if f == 0 else 5, (255, 218, 104, 255))
    return im


def build_breakable_crate() -> Image.Image:
    im = Image.new("RGBA", (20, 22), T)
    oval(im, 2, 17, 17, 21, (14, 12, 20, 120))
    rect(im, 2, 3, 17, 19, (148, 96, 52, 255), outline=(52, 30, 16, 255))
    rect(im, 3, 4, 16, 7, (176, 120, 68, 255))
    # Plank seams
    for y in (8, 13):
        rect(im, 3, y, 16, y, (86, 52, 28, 255))
    # Diagonal reinforcement slat
    d = ImageDraw.Draw(im)
    d.line([(4, 17), (15, 6)], fill=(122, 76, 40, 255), width=2)
    # Corner iron nails/brackets
    for cx, cy in ((3, 4), (15, 4), (3, 17), (15, 17)):
        rect(im, cx, cy, cx + 1, cy + 1, (92, 98, 114, 255))
    return im


def build_breakable_barrel() -> Image.Image:
    im = Image.new("RGBA", (18, 22), T)
    oval(im, 2, 17, 15, 21, (14, 12, 20, 120))
    oval(im, 2, 3, 15, 19, (142, 86, 46, 255), outline=(52, 28, 16, 255))
    oval(im, 3, 3, 14, 8, (174, 116, 66, 255), outline=(66, 38, 22, 255))
    # Vertical wood staves
    for sx in (6, 9, 12):
        for y in range(8, 18):
            px(im, sx, y, (108, 62, 32, 255))
    # Twin iron hoops
    rect(im, 2, 9, 15, 10, (78, 84, 102, 255))
    rect(im, 2, 14, 15, 15, (78, 84, 102, 255))
    px(im, 5, 9, (134, 142, 164, 255))
    px(im, 5, 14, (134, 142, 164, 255))
    return im


def build_breakable_crystal() -> Image.Image:
    im = Image.new("RGBA", (18, 24), T)
    oval(im, 3, 18, 15, 22, (20, 12, 36, 130))
    # Main tall crystal spire
    poly(im, [(9, 2), (13, 8), (12, 19), (6, 19), (5, 8)], (136, 74, 232, 255), outline=(44, 20, 82, 255))
    poly(im, [(9, 3), (11, 8), (10, 18), (7, 18), (7, 8)], (186, 134, 255, 255))
    # Side shards
    poly(im, [(4, 9), (6, 12), (6, 19), (3, 18)], (104, 194, 248, 255), outline=(34, 48, 86, 255))
    poly(im, [(14, 10), (15, 18), (12, 19), (12, 12)], (104, 194, 248, 255), outline=(34, 48, 86, 255))
    px(im, 9, 5, (248, 246, 255, 255))
    return im


def build_dungeon_switch() -> Image.Image:
    """44x24 (2 frames of 22x24): Frame 0 = dim violet crystal switch, Frame 1 = glowing cyan-gold lit switch."""
    im = Image.new("RGBA", (44, 24), T)
    for f in (0, 1):
        ox = f * 22
        oval(im, ox + 3, 17, ox + 18, 22, (12, 10, 22, 130))
        # Carved stone pedestal
        rect(im, ox + 4, 13, ox + 17, 20, (82, 80, 108, 255), outline=(28, 26, 42, 255))
        rect(im, ox + 5, 14, ox + 16, 15, (118, 116, 148, 255))
        if f == 0:
            # Inactive dark purple crystal
            poly(im, [(ox + 11, 3), (ox + 15, 9), (ox + 13, 15), (ox + 9, 15), (ox + 7, 9)], (94, 58, 134, 255), outline=(36, 22, 54, 255))
            poly(im, [(ox + 11, 5), (ox + 13, 9), (ox + 11, 13), (ox + 9, 9)], (138, 92, 188, 255))
            rect(im, ox + 9, 17, ox + 12, 18, (186, 62, 78, 255))
        else:
            # Activated bright cyan-gold crystal!
            oval(im, ox + 4, 1, ox + 17, 16, (96, 224, 255, 72))
            poly(im, [(ox + 11, 2), (ox + 15, 9), (ox + 13, 15), (ox + 9, 15), (ox + 7, 9)], (86, 228, 255, 255), outline=(28, 72, 102, 255))
            poly(im, [(ox + 11, 4), (ox + 13, 9), (ox + 11, 13), (ox + 9, 9)], (242, 254, 255, 255))
            rect(im, ox + 9, 17, ox + 12, 18, (248, 212, 78, 255))
    return im


def build_dungeon_iron_gate() -> Image.Image:
    """96x36 (2 frames of 48x36): Frame 0 = locked iron portcullis, Frame 1 = raised open archway."""
    im = Image.new("RGBA", (96, 36), T)
    for f in (0, 1):
        ox = f * 48
        # Stone arch side pillars & lintel
        rect(im, ox + 0, 2, ox + 8, 34, (78, 76, 104, 255), outline=(26, 24, 38, 255))
        rect(im, ox + 39, 2, ox + 47, 34, (78, 76, 104, 255), outline=(26, 24, 38, 255))
        rect(im, ox + 0, 0, ox + 47, 9, (98, 96, 128, 255), outline=(26, 24, 38, 255))
        rect(im, ox + 2, 2, ox + 45, 4, (132, 130, 164, 255))
        # Pillar indicator rune
        rune_c = (232, 64, 82, 255) if f == 0 else (96, 234, 255, 255)
        rect(im, ox + 3, 14, ox + 5, 20, rune_c)
        rect(im, ox + 42, 14, ox + 44, 20, rune_c)
        if f == 0:
            # Lowered dark wrought-iron portcullis bars + crossbeams
            rect(im, ox + 9, 10, ox + 38, 34, (18, 16, 28, 110))
            for bx in (12, 17, 22, 27, 32, 36):
                rect(im, ox + bx, 10, ox + bx + 1, 34, (72, 78, 96, 255))
                px(im, ox + bx, 12, (124, 132, 156, 255))
            rect(im, ox + 9, 16, ox + 38, 18, (64, 70, 88, 255), outline=(28, 30, 42, 255))
            rect(im, ox + 9, 27, ox + 38, 29, (64, 70, 88, 255), outline=(28, 30, 42, 255))
            # Crimson lock emblem
            oval(im, ox + 20, 19, ox + 27, 26, (216, 54, 76, 255), outline=(66, 18, 28, 255))
            px(im, ox + 23, 22, (255, 212, 176, 255))
        else:
            # Raised spikes tucked cleanly under top arch lintel!
            for bx in (12, 17, 22, 27, 32, 36):
                rect(im, ox + bx, 10, ox + bx + 1, 13, (96, 104, 124, 255))
            # Soft cyan floor light strip showing open passage
            rect(im, ox + 10, 31, ox + 37, 34, (96, 224, 255, 84))
    return im


def build_touch_btn_guard() -> Image.Image:
    """48x48 crisp pixel-art Shield / Guard touch button."""
    im = Image.new("RGBA", (48, 48), T)
    oval(im, 2, 2, 45, 45, (28, 46, 84, 218), outline=(128, 208, 255, 245))
    oval(im, 5, 5, 42, 42, (38, 64, 114, 225), outline=(74, 132, 204, 220))
    # Heraldic RPG pixel shield silhouette
    poly(
        im,
        [(24, 10), (35, 14), (34, 26), (24, 37), (14, 26), (13, 14)],
        (118, 210, 255, 255),
        outline=(18, 30, 56, 255),
    )
    poly(
        im,
        [(24, 13), (32, 16), (31, 25), (24, 33), (17, 25), (16, 16)],
        (216, 244, 255, 255),
    )
    # Golden center emblem cross
    rect(im, 22, 16, 25, 30, (238, 192, 68, 255))
    rect(im, 18, 20, 29, 23, (238, 192, 68, 255))
    return im


def main() -> None:
    os.makedirs(TILES_DIR, exist_ok=True)
    os.makedirs(OBJ_DIR, exist_ok=True)
    os.makedirs(UI_DIR, exist_ok=True)

    outputs = [
        (os.path.join(TILES_DIR, "dungeon_frontier_tileset.png"), build_frontier_tileset()),
        (os.path.join(OBJ_DIR, "east_dungeon_arch.png"), build_east_dungeon_arch()),
        (os.path.join(OBJ_DIR, "dungeon_rift_gate.png"), build_dungeon_rift_gate()),
        (os.path.join(OBJ_DIR, "guild_tent.png"), build_guild_tent()),
        (os.path.join(OBJ_DIR, "campfire_prop.png"), build_campfire()),
        (os.path.join(OBJ_DIR, "breakable_crate.png"), build_breakable_crate()),
        (os.path.join(OBJ_DIR, "breakable_barrel.png"), build_breakable_barrel()),
        (os.path.join(OBJ_DIR, "breakable_crystal.png"), build_breakable_crystal()),
        (os.path.join(OBJ_DIR, "dungeon_switch.png"), build_dungeon_switch()),
        (os.path.join(OBJ_DIR, "dungeon_iron_gate.png"), build_dungeon_iron_gate()),
        (os.path.join(UI_DIR, "touch_btn_guard.png"), build_touch_btn_guard()),
    ]
    for path, img in outputs:
        img.save(path)
        print(f"Saved {os.path.relpath(path, ROOT)} ({img.width}x{img.height})")


if __name__ == "__main__":
    main()
