#!/usr/bin/env python3
"""
generate_campus_interior_assets.py
Generates warm, crisp 16-bit pixel-art interior tileset & furniture props for Petualang Untidar:
- assets/tilesets/campus_interior_tileset.png (128x48 = 8x3 16px tiles)
- assets/objects/interior/prop_podium.png (32x32)
- assets/objects/interior/prop_lecture_desk.png (36x24)
- assets/objects/interior/prop_guild_counter.png (80x34)
- assets/objects/interior/prop_guild_board.png (44x38)
- assets/objects/interior/prop_bookshelf_tall.png (36x46)
- assets/objects/interior/prop_study_table.png (44x30)
- assets/objects/interior/prop_bestiary_lectern.png (28x34)
- assets/objects/interior/prop_trophy_pedestal.png (24x34)
- assets/objects/interior/prop_indoor_plant.png (20x30)
"""

from __future__ import annotations
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TILES_DIR = os.path.join(ROOT, "assets", "tilesets")
INT_DIR = os.path.join(ROOT, "assets", "objects", "interior")
T = (0, 0, 0, 0)


def px(im: Image.Image, x: int, y: int, c: tuple) -> None:
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), c)


def rect(im: Image.Image, x0: int, y0: int, x1: int, y1: int, fill: tuple, outline: tuple | None = None) -> None:
    ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=fill, outline=outline)


def oval(im: Image.Image, x0: int, y0: int, x1: int, y1: int, fill: tuple, outline: tuple | None = None) -> None:
    ImageDraw.Draw(im).ellipse([x0, y0, x1, y1], fill=fill, outline=outline)


def poly(im: Image.Image, pts: list[tuple[int, int]], fill: tuple, outline: tuple | None = None) -> None:
    ImageDraw.Draw(im).polygon(pts, fill=fill, outline=outline)


def build_interior_tileset() -> Image.Image:
    im = Image.new("RGBA", (128, 48), T)

    def tb(tx: int, ty: int) -> tuple[int, int]:
        return tx * 16, ty * 16

    # --- ROW 0: WALKABLE FLOORS ---
    # (0,0) & (1,0): Warm ivory-cream ceramic marble tiles A/B
    for v in (0, 1):
        ox, oy = tb(v, 0)
        base = (224, 216, 198, 255) if v == 0 else (218, 210, 192, 255)
        rect(im, ox, oy, ox + 15, oy + 15, base)
        for i in range(16):
            px(im, ox + i, oy, (238, 232, 218, 255))
            px(im, ox + i, oy + 15, (186, 176, 158, 255))
            px(im, ox, oy + i, (234, 228, 214, 255))
            px(im, ox + 15, oy + i, (186, 176, 158, 255))
        # Subtle diagonal marble vein
        if v == 1:
            for mx, my in ((4, 5), (5, 6), (6, 6), (10, 10), (11, 11)):
                px(im, ox + mx, oy + my, (202, 194, 176, 255))

    # (2,0) & (3,0): Warm honey-oak hardwood planks A/B (Perpustakaan)
    for v in (0, 1):
        ox, oy = tb(2 + v, 0)
        rect(im, ox, oy, ox + 15, oy + 15, (168, 118, 72, 255))
        for row in range(4):
            ry = oy + row * 4
            shade = (176, 126, 78, 255) if (row + v) % 2 == 0 else (158, 110, 66, 255)
            rect(im, ox, ry, ox + 15, ry + 2, shade)
            rect(im, ox, ry + 3, ox + 15, ry + 3, (118, 76, 44, 255))
            joint = ((row * 5 + v * 7 + 3) % 14) + 1
            for y in range(ry, ry + 3):
                px(im, ox + joint, y, (118, 76, 44, 255))

    # (4,0): Royal UNTIDAR Navy-Blue & Gold ceremonial carpet (Rektorat Guild Hall)
    ox, oy = tb(4, 0)
    rect(im, ox, oy, ox + 15, oy + 15, (38, 66, 128, 255))
    rect(im, ox + 1, oy + 1, ox + 14, oy + 14, (48, 82, 152, 255), outline=(228, 186, 72, 255))
    px(im, ox + 7, oy + 7, (242, 204, 96, 255))
    px(im, ox + 8, oy + 8, (242, 204, 96, 255))

    # (5,0): Crimson-Gold Aula runner carpet (GKU)
    ox, oy = tb(5, 0)
    rect(im, ox, oy, ox + 15, oy + 15, (148, 38, 46, 255))
    rect(im, ox + 1, oy + 1, ox + 14, oy + 14, (172, 48, 56, 255), outline=(232, 190, 74, 255))
    px(im, ox + 7, oy + 4, (246, 212, 108, 255))
    px(im, ox + 8, oy + 11, (246, 212, 108, 255))

    # (6,0): Decorative UNTIDAR Gold Emblem Floor Medallion
    ox, oy = tb(6, 0)
    im.paste(im.crop((0, 0, 16, 16)), (ox, oy))
    oval(im, ox + 1, oy + 1, ox + 14, oy + 14, (42, 72, 136, 255), outline=(234, 190, 68, 255))
    poly(im, [(ox + 8, oy + 3), (ox + 12, oy + 8), (ox + 8, oy + 12), (ox + 4, oy + 8)], (246, 214, 104, 255))
    px(im, ox + 8, oy + 8, (96, 214, 255, 255))

    # (7,0): Interior welcome mat
    ox, oy = tb(7, 0)
    rect(im, ox, oy, ox + 15, oy + 15, (132, 86, 48, 255))
    rect(im, ox + 2, oy + 2, ox + 13, oy + 13, (164, 114, 68, 255), outline=(88, 54, 28, 255))

    # --- ROW 1: SOLID ARCHITECTURAL WALLS (Physics Layer 0) ---
    # (0,1): Cream plaster upper wall + warm oak wainscoting
    ox, oy = tb(0, 1)
    rect(im, ox, oy, ox + 15, oy + 1, (54, 48, 62, 255))
    rect(im, ox, oy + 2, ox + 15, oy + 9, (226, 218, 198, 255))
    rect(im, ox, oy + 10, ox + 15, oy + 10, (136, 92, 52, 255))
    rect(im, ox, oy + 11, ox + 15, oy + 14, (108, 70, 38, 255))
    rect(im, ox, oy + 15, ox + 15, oy + 15, (58, 36, 20, 255))
    for vx in (3, 7, 11, 15):
        for y in range(11, 15):
            px(im, ox + vx, oy + y, (84, 52, 28, 255))

    # (1,1): Sunlit tall campus window wall
    ox, oy = tb(1, 1)
    im.paste(im.crop((0, 16, 16, 32)), (ox, oy))
    rect(im, ox + 2, oy + 2, ox + 13, oy + 11, (142, 214, 252, 255), outline=(66, 54, 46, 255))
    rect(im, ox + 3, oy + 3, ox + 12, oy + 6, (214, 244, 255, 255))
    rect(im, ox + 7, oy + 2, ox + 8, oy + 11, (82, 66, 54, 255))
    rect(im, ox + 2, oy + 6, ox + 13, oy + 7, (82, 66, 54, 255))
    rect(im, ox + 1, oy + 11, ox + 14, oy + 12, (164, 120, 74, 255))

    # (2,1): UNTIDAR Framed Crest & Royal Wall Banner
    ox, oy = tb(2, 1)
    im.paste(im.crop((0, 16, 16, 32)), (ox, oy))
    rect(im, ox + 4, oy + 2, ox + 11, oy + 12, (38, 66, 134, 255), outline=(232, 188, 68, 255))
    rect(im, ox + 6, oy + 5, ox + 9, oy + 8, (246, 212, 92, 255))
    px(im, ox + 7, oy + 6, (94, 214, 255, 255))

    # (3,1): Rich dark oak library/guild wall
    ox, oy = tb(3, 1)
    rect(im, ox, oy, ox + 15, oy + 1, (44, 30, 22, 255))
    rect(im, ox, oy + 2, ox + 15, oy + 14, (116, 74, 42, 255))
    rect(im, ox + 2, oy + 4, ox + 13, oy + 12, (134, 88, 52, 255), outline=(74, 46, 26, 255))
    rect(im, ox, oy + 15, ox + 15, oy + 15, (48, 28, 16, 255))

    # (4,1): Wall-mounted packed library bookshelf
    ox, oy = tb(4, 1)
    rect(im, ox, oy, ox + 15, oy + 15, (84, 52, 28, 255), outline=(42, 24, 14, 255))
    book_cols = [(186, 52, 56, 255), (52, 108, 182, 255), (58, 146, 84, 255), (218, 174, 56, 255), (144, 72, 168, 255)]
    for shelf_y in (2, 8):
        rect(im, ox + 1, oy + shelf_y + 4, ox + 14, oy + shelf_y + 5, (118, 76, 44, 255))
        for bi in range(6):
            bx = ox + 2 + bi * 2
            c = book_cols[(bi + shelf_y) % len(book_cols)]
            rect(im, bx, oy + shelf_y, bx + 1, oy + shelf_y + 3, c)

    # (5,1): Warm brass wall sconce lamp
    ox, oy = tb(5, 1)
    im.paste(im.crop((0, 16, 16, 32)), (ox, oy))
    rect(im, ox + 6, oy + 4, ox + 9, oy + 9, (254, 222, 108, 255), outline=(112, 74, 28, 255))
    rect(im, ox + 7, oy + 5, ox + 8, oy + 7, (255, 252, 224, 255))

    # (6,1): Side structural wall pillar
    ox, oy = tb(6, 1)
    rect(im, ox, oy, ox + 15, oy + 15, (72, 76, 94, 255), outline=(36, 38, 52, 255))
    rect(im, ox + 2, oy + 2, ox + 13, oy + 13, (96, 100, 122, 255))
    rect(im, ox + 3, oy + 2, ox + 12, oy + 4, (132, 136, 158, 255))

    # (7,1): Interior south wall top cap (frames bottom edge + recessed exit!)
    ox, oy = tb(7, 1)
    rect(im, ox, oy, ox + 15, oy + 15, (62, 64, 82, 255))
    rect(im, ox, oy, ox + 15, oy + 3, (112, 114, 136, 255))
    rect(im, ox, oy + 4, ox + 15, oy + 5, (42, 44, 58, 255))
    rect(im, ox, oy + 14, ox + 15, oy + 15, (28, 30, 42, 255))

    # --- ROW 2: SUNLIGHT REFLECTIONS, LIBRARY RUG & DAIS ---
    # (0,2): Sunlit marble floor reflection
    ox, oy = tb(0, 2)
    im.paste(im.crop((0, 0, 16, 16)), (ox, oy))
    poly(im, [(ox + 2, oy + 0), (ox + 13, oy + 0), (ox + 15, oy + 15), (ox + 0, oy + 15)], (255, 248, 212, 92))
    # Composite manually by tinting
    base0 = im.crop((0, 0, 16, 16)).copy()
    hl = Image.new("RGBA", (16, 16), T)
    ImageDraw.Draw(hl).polygon([(2, 0), (13, 0), (15, 14), (0, 14)], fill=(255, 248, 198, 95))
    im.paste(Image.alpha_composite(base0, hl), (ox, oy))

    # (1,2): Sunlit hardwood floor reflection
    ox, oy = tb(1, 2)
    base1 = im.crop((32, 0, 48, 16)).copy()
    im.paste(Image.alpha_composite(base1, hl), (ox, oy))

    # (2,2): Emerald-gold library study rug
    ox, oy = tb(2, 2)
    rect(im, ox, oy, ox + 15, oy + 15, (38, 108, 86, 255))
    rect(im, ox + 1, oy + 1, ox + 14, oy + 14, (48, 132, 104, 255), outline=(228, 188, 76, 255))
    px(im, ox + 7, oy + 7, (242, 212, 114, 255))

    # (3,2): Raised polished teak stage / dais wood
    ox, oy = tb(3, 2)
    rect(im, ox, oy, ox + 15, oy + 15, (146, 94, 52, 255))
    for i in range(0, 16, 4):
        rect(im, ox, oy + i, ox + 15, oy + i, (176, 118, 68, 255))
        rect(im, ox, oy + i + 3, ox + 15, oy + i + 3, (104, 64, 34, 255))

    # (4,2) & (5,2): Warm café/kantin cream-terracotta ceramic checkerboard tiles A/B
    for v in (0, 1):
        ox, oy = tb(4 + v, 2)
        base = (232, 214, 184, 255) if v == 0 else (206, 164, 126, 255)
        hi = (244, 230, 206, 255) if v == 0 else (222, 182, 144, 255)
        lo = (188, 168, 140, 255) if v == 0 else (164, 124, 90, 255)
        rect(im, ox, oy, ox + 15, oy + 15, base)
        for i in range(16):
            px(im, ox + i, oy, hi)
            px(im, ox, oy + i, hi)
            px(im, ox + i, oy + 15, lo)
            px(im, ox + 15, oy + i, lo)
        if v == 1:
            px(im, ox + 7, oy + 7, (226, 190, 152, 255))
            px(im, ox + 8, oy + 8, (186, 142, 106, 255))

    # (6,2): Sleek blue-slate & gold Bank Kampus marble tile
    ox, oy = tb(6, 2)
    rect(im, ox, oy, ox + 15, oy + 15, (192, 204, 218, 255))
    for i in range(16):
        px(im, ox + i, oy, (216, 226, 238, 255))
        px(im, ox, oy + i, (212, 222, 234, 255))
        px(im, ox + i, oy + 15, (148, 164, 184, 255))
        px(im, ox + 15, oy + i, (148, 164, 184, 255))
    px(im, ox + 4, oy + 4, (224, 192, 92, 255))
    px(im, ox + 11, oy + 11, (166, 182, 202, 255))

    # (7,2): Lush emerald-teal Masjid prayer carpet with crisp gold saf row line
    ox, oy = tb(7, 2)
    rect(im, ox, oy, ox + 15, oy + 15, (28, 122, 92, 255))
    rect(im, ox, oy, ox + 15, oy + 1, (228, 190, 74, 255))
    rect(im, ox + 2, oy + 3, ox + 13, oy + 13, (36, 140, 106, 255), outline=(22, 94, 70, 255))
    # Subtle woven arch motif inside saf
    poly(im, [(ox + 7, oy + 4), (ox + 11, oy + 8), (ox + 7, oy + 12), (ox + 4, oy + 8)], (44, 156, 118, 255))
    px(im, ox + 7, oy + 8, (238, 204, 96, 255))

    return im


def build_podium() -> Image.Image:
    im = Image.new("RGBA", (32, 32), T)
    oval(im, 4, 25, 27, 30, (18, 16, 26, 110))
    rect(im, 6, 10, 25, 27, (124, 78, 42, 255), outline=(48, 28, 16, 255))
    rect(im, 4, 6, 27, 11, (158, 104, 58, 255), outline=(48, 28, 16, 255))
    rect(im, 10, 14, 21, 22, (38, 66, 132, 255), outline=(232, 188, 68, 255))
    rect(im, 14, 17, 17, 19, (246, 214, 98, 255))
    # Tiny mic on podium
    rect(im, 20, 3, 21, 7, (56, 62, 76, 255))
    rect(im, 19, 2, 22, 4, (92, 102, 122, 255))
    return im


def build_lecture_desk() -> Image.Image:
    im = Image.new("RGBA", (36, 24), T)
    oval(im, 2, 19, 33, 23, (18, 16, 26, 100))
    # Legs
    rect(im, 4, 14, 6, 21, (82, 50, 28, 255))
    rect(im, 29, 14, 31, 21, (82, 50, 28, 255))
    # Desk front modesty panel
    rect(im, 5, 11, 30, 18, (132, 86, 48, 255), outline=(52, 30, 18, 255))
    # Tabletop
    rect(im, 2, 5, 33, 12, (176, 124, 74, 255), outline=(56, 34, 18, 255))
    rect(im, 3, 6, 32, 8, (198, 146, 92, 255))
    # Open notebook on desk
    rect(im, 10, 7, 17, 10, (242, 238, 224, 255), outline=(124, 116, 102, 255))
    px(im, 13, 8, (64, 96, 168, 255))
    return im


def build_guild_counter() -> Image.Image:
    im = Image.new("RGBA", (80, 34), T)
    oval(im, 2, 27, 77, 33, (18, 16, 26, 120))
    # Carved dark oak counter body
    rect(im, 3, 12, 76, 29, (112, 68, 38, 255), outline=(42, 24, 14, 255))
    # Gold trimmed panels + center UNTIDAR Guild crest
    rect(im, 7, 15, 28, 26, (134, 84, 48, 255), outline=(218, 174, 64, 255))
    rect(im, 51, 15, 72, 26, (134, 84, 48, 255), outline=(218, 174, 64, 255))
    rect(im, 32, 14, 47, 27, (38, 66, 134, 255), outline=(238, 194, 72, 255))
    poly(im, [(40, 16), (44, 20), (40, 24), (36, 20)], (246, 214, 98, 255))
    # Polished counter top
    rect(im, 1, 6, 78, 13, (174, 120, 68, 255), outline=(48, 28, 16, 255))
    rect(im, 2, 7, 77, 9, (204, 152, 96, 255))
    # Guild ledger book, scroll, & bell on top
    rect(im, 12, 7, 22, 11, (244, 236, 212, 255), outline=(112, 86, 56, 255))
    rect(im, 58, 7, 68, 10, (238, 224, 186, 255), outline=(124, 92, 52, 255))
    oval(im, 37, 6, 42, 10, (244, 202, 74, 255), outline=(112, 76, 22, 255))
    return im


def build_guild_board() -> Image.Image:
    im = Image.new("RGBA", (44, 38), T)
    oval(im, 4, 32, 39, 37, (16, 14, 24, 110))
    # Wooden stand legs
    rect(im, 6, 26, 9, 35, (92, 56, 30, 255), outline=(42, 24, 14, 255))
    rect(im, 34, 26, 37, 35, (92, 56, 30, 255), outline=(42, 24, 14, 255))
    # Framed corkboard
    rect(im, 2, 4, 41, 28, (124, 76, 40, 255), outline=(42, 24, 14, 255))
    rect(im, 5, 7, 38, 25, (168, 122, 74, 255), outline=(78, 48, 26, 255))
    # Gold crown header
    rect(im, 11, 2, 32, 6, (232, 186, 66, 255), outline=(88, 56, 18, 255))
    # Pinned E / D / C / B quest posters!
    posters = [
        (7, 9, 14, 16, (238, 232, 214, 255), (218, 64, 68, 255)),
        (17, 9, 25, 17, (244, 232, 198, 255), (56, 184, 104, 255)),
        (28, 9, 36, 16, (226, 242, 255, 255), (58, 148, 232, 255)),
        (12, 18, 21, 24, (242, 226, 255, 255), (176, 86, 236, 255)),
        (24, 18, 33, 24, (254, 240, 194, 255), (236, 182, 54, 255)),
    ]
    for x0, y0, x1, y1, bg, pin in posters:
        rect(im, x0, y0, x1, y1, bg, outline=(96, 74, 52, 255))
        rect(im, (x0 + x1) // 2, y0 + 1, (x0 + x1) // 2 + 1, y0 + 2, pin)
    return im


def build_bookshelf_tall() -> Image.Image:
    im = Image.new("RGBA", (36, 46), T)
    oval(im, 2, 40, 33, 45, (16, 14, 24, 120))
    rect(im, 2, 3, 33, 42, (108, 66, 36, 255), outline=(42, 24, 14, 255))
    rect(im, 1, 2, 34, 6, (142, 92, 52, 255), outline=(42, 24, 14, 255))
    book_cols = [
        (194, 54, 58, 255), (54, 112, 190, 255), (58, 154, 88, 255),
        (228, 182, 62, 255), (148, 76, 176, 255), (214, 118, 52, 255),
    ]
    for si, sy in enumerate((8, 16, 24, 32)):
        rect(im, 4, sy, 31, sy + 6, (56, 34, 20, 255))
        rect(im, 4, sy + 6, 31, sy + 7, (136, 88, 50, 255))
        for bi in range(9):
            bx = 5 + bi * 3
            c = book_cols[(bi + si * 2) % len(book_cols)]
            bh = 5 if (bi + si) % 3 != 0 else 4
            rect(im, bx, sy + (6 - bh), bx + 1, sy + 5, c)
    return im


def build_study_table() -> Image.Image:
    im = Image.new("RGBA", (44, 30), T)
    oval(im, 2, 23, 41, 29, (16, 14, 24, 110))
    # Table legs
    rect(im, 5, 19, 8, 26, (88, 54, 30, 255))
    rect(im, 35, 19, 38, 26, (88, 54, 30, 255))
    # Tabletop
    rect(im, 3, 7, 40, 20, (168, 116, 68, 255), outline=(52, 30, 16, 255))
    rect(im, 4, 8, 39, 17, (192, 138, 84, 255))
    # Green library reading lamp
    rect(im, 19, 9, 24, 14, (46, 152, 92, 255), outline=(22, 68, 42, 255))
    rect(im, 20, 13, 23, 15, (254, 234, 136, 255))
    # Open books on left & right
    rect(im, 7, 11, 15, 16, (242, 236, 218, 255), outline=(92, 74, 52, 255))
    rect(im, 28, 12, 36, 16, (242, 236, 218, 255), outline=(92, 74, 52, 255))
    return im


def build_bestiary_lectern() -> Image.Image:
    im = Image.new("RGBA", (28, 34), T)
    oval(im, 4, 27, 23, 32, (16, 14, 26, 120))
    # Pedestal stand
    rect(im, 10, 14, 17, 28, (96, 60, 34, 255), outline=(42, 24, 14, 255))
    rect(im, 7, 26, 20, 30, (124, 78, 44, 255), outline=(42, 24, 14, 255))
    # Sloped book cradle
    rect(im, 4, 6, 23, 16, (44, 68, 132, 255), outline=(232, 188, 68, 255))
    # Open glowing archive tome
    rect(im, 6, 7, 13, 14, (242, 246, 255, 255), outline=(72, 92, 146, 255))
    rect(im, 14, 7, 21, 14, (242, 246, 255, 255), outline=(72, 92, 146, 255))
    rect(im, 8, 9, 11, 12, (86, 204, 255, 255))
    rect(im, 16, 9, 19, 10, (156, 102, 236, 255))
    return im


def build_trophy_pedestal() -> Image.Image:
    im = Image.new("RGBA", (24, 34), T)
    oval(im, 4, 27, 19, 32, (16, 14, 24, 110))
    rect(im, 5, 16, 18, 29, (74, 78, 98, 255), outline=(30, 32, 46, 255))
    rect(im, 7, 18, 16, 27, (44, 66, 126, 255), outline=(228, 186, 68, 255))
    # Golden trophy cup on top
    rect(im, 9, 13, 14, 16, (216, 168, 48, 255), outline=(88, 56, 16, 255))
    poly(im, [(7, 5), (16, 5), (14, 13), (9, 13)], (246, 206, 74, 255), outline=(92, 58, 18, 255))
    px(im, 10, 7, (255, 250, 208, 255))
    return im


def build_indoor_plant() -> Image.Image:
    im = Image.new("RGBA", (20, 30), T)
    oval(im, 4, 24, 15, 28, (16, 14, 24, 100))
    poly(im, [(5, 18), (14, 18), (13, 26), (6, 26)], (182, 96, 62, 255), outline=(74, 36, 22, 255))
    rect(im, 4, 16, 15, 19, (206, 114, 74, 255), outline=(74, 36, 22, 255))
    oval(im, 3, 5, 16, 17, (46, 136, 72, 255), outline=(20, 62, 34, 255))
    oval(im, 5, 3, 14, 12, (74, 174, 92, 255))
    px(im, 8, 5, (124, 212, 128, 255))
    return im


# --- KANTIN KAMPUS (TAVERN) PROPS ---
def build_kantin_glass_case() -> Image.Image:
    """56x34 warm glass food showcase filled with Kupat Tahu, gorengan, & lauk trays."""
    im = Image.new("RGBA", (56, 34), T)
    oval(im, 2, 28, 53, 33, (18, 14, 22, 110))
    # Warm teak wood lower base
    rect(im, 3, 18, 52, 30, (142, 86, 44, 255), outline=(52, 30, 16, 255))
    rect(im, 6, 20, 26, 28, (166, 104, 56, 255), outline=(88, 52, 26, 255))
    rect(im, 29, 20, 49, 28, (166, 104, 56, 255), outline=(88, 52, 26, 255))
    # Glass display upper showcase
    rect(im, 2, 4, 53, 18, (198, 232, 246, 220), outline=(62, 46, 34, 255))
    rect(im, 4, 11, 51, 12, (162, 136, 106, 255))  # Mid shelf
    # Upper shelf trays: golden tofu, mendoan, kerupuk
    rect(im, 6, 7, 17, 10, (238, 192, 68, 255), outline=(112, 74, 28, 255))
    rect(im, 20, 7, 33, 10, (214, 132, 54, 255), outline=(104, 58, 24, 255))
    rect(im, 36, 6, 49, 10, (242, 224, 152, 255), outline=(124, 96, 46, 255))
    # Lower shelf trays: rames, greens, sambal
    rect(im, 6, 13, 18, 16, (246, 244, 234, 255), outline=(124, 112, 92, 255))
    rect(im, 21, 13, 33, 16, (76, 166, 82, 255), outline=(36, 84, 42, 255))
    rect(im, 36, 13, 49, 16, (206, 64, 48, 255), outline=(104, 30, 24, 255))
    # Diagonal glass sheen
    for k in range(8):
        px(im, 8 + k, 5 + k, (255, 255, 255, 190))
        px(im, 32 + k, 5 + k, (255, 255, 255, 170))
    # Top frame rail
    rect(im, 2, 3, 53, 5, (192, 136, 76, 255), outline=(56, 34, 18, 255))
    return im


def build_kantin_kitchen_counter() -> Image.Image:
    """64x34 stove & serving counter with steaming brass dandang pot and condiment bottles."""
    im = Image.new("RGBA", (64, 34), T)
    oval(im, 2, 28, 61, 33, (18, 14, 22, 115))
    rect(im, 3, 13, 60, 30, (124, 74, 40, 255), outline=(48, 28, 16, 255))
    rect(im, 6, 16, 29, 27, (148, 92, 52, 255), outline=(78, 46, 24, 255))
    rect(im, 33, 16, 57, 27, (148, 92, 52, 255), outline=(78, 46, 24, 255))
    # Stainless/tiled counter top
    rect(im, 1, 7, 62, 14, (204, 212, 220, 255), outline=(56, 60, 72, 255))
    rect(im, 2, 8, 61, 10, (230, 236, 244, 255))
    # Steaming brass dandang pot on left
    rect(im, 8, 2, 22, 11, (206, 164, 68, 255), outline=(76, 52, 20, 255))
    rect(im, 10, 3, 20, 5, (242, 210, 108, 255))
    # Gentle white steam wisps
    px(im, 12, 0, (255, 255, 255, 190))
    px(im, 13, 1, (255, 255, 255, 210))
    px(im, 17, 0, (255, 255, 255, 170))
    # Coffee urn & sauce bottles on right
    rect(im, 34, 3, 44, 11, (162, 168, 180, 255), outline=(54, 58, 70, 255))
    rect(im, 36, 4, 42, 6, (218, 224, 234, 255))
    rect(im, 48, 5, 51, 11, (196, 54, 44, 255), outline=(64, 22, 18, 255))  # Kecap/sambal
    rect(im, 53, 5, 56, 11, (68, 44, 28, 255), outline=(34, 20, 12, 255))  # Sweet soy
    return im


def build_kantin_drink_rack() -> Image.Image:
    """32x42 chilled drink cabinet & iced coffee dispenser."""
    im = Image.new("RGBA", (32, 42), T)
    oval(im, 3, 36, 28, 41, (16, 14, 24, 115))
    rect(im, 3, 3, 28, 38, (64, 136, 178, 255), outline=(28, 52, 76, 255))
    rect(im, 5, 5, 26, 29, (186, 232, 250, 255), outline=(38, 74, 102, 255))
    # 3 shelves of colorful drinks (es kopi, teh, jeruk, soda)
    colors = [
        [(136, 84, 46, 255), (164, 108, 64, 255), (218, 174, 118, 255)],
        [(238, 168, 48, 255), (68, 182, 92, 255), (222, 74, 68, 255)],
        [(74, 174, 232, 255), (242, 208, 72, 255), (156, 94, 52, 255)],
    ]
    for si, sy in enumerate((8, 15, 22)):
        rect(im, 6, sy + 4, 25, sy + 5, (112, 142, 164, 255))
        for bi in range(5):
            bx = 7 + bi * 4
            c = colors[si][bi % 3]
            rect(im, bx, sy, bx + 2, sy + 3, c, outline=(36, 44, 56, 255))
    # Bottom vent & handle
    rect(im, 6, 31, 25, 36, (48, 96, 132, 255), outline=(28, 52, 76, 255))
    rect(im, 23, 12, 24, 22, (238, 242, 248, 255))
    return im


def build_kantin_menu_board() -> Image.Image:
    """44x32 warm café chalkboard menu sign on wooden legs."""
    im = Image.new("RGBA", (44, 32), T)
    oval(im, 4, 26, 39, 31, (16, 14, 24, 105))
    rect(im, 7, 22, 10, 29, (98, 60, 32, 255), outline=(44, 24, 14, 255))
    rect(im, 33, 22, 36, 29, (98, 60, 32, 255), outline=(44, 24, 14, 255))
    rect(im, 2, 3, 41, 24, (148, 92, 48, 255), outline=(52, 30, 16, 255))
    rect(im, 5, 6, 38, 21, (32, 52, 44, 255), outline=(78, 48, 24, 255))
    # Yellow chalk header + menu item lines
    rect(im, 9, 8, 34, 9, (248, 214, 92, 255))
    rect(im, 8, 12, 24, 13, (236, 240, 232, 255))
    rect(im, 29, 12, 35, 13, (244, 188, 72, 255))
    rect(im, 8, 15, 22, 16, (236, 240, 232, 255))
    rect(im, 29, 15, 35, 16, (244, 188, 72, 255))
    rect(im, 8, 18, 26, 19, (186, 236, 198, 255))
    return im


def build_kantin_long_table() -> Image.Image:
    """56x30 warm wooden dining table set with Kupat Tahu bowls, iced coffee, and kerupuk jar."""
    im = Image.new("RGBA", (56, 30), T)
    oval(im, 2, 23, 53, 29, (18, 14, 22, 110))
    # Wooden legs
    rect(im, 5, 18, 8, 26, (94, 56, 30, 255), outline=(44, 24, 14, 255))
    rect(im, 47, 18, 50, 26, (94, 56, 30, 255), outline=(44, 24, 14, 255))
    # Table top
    rect(im, 2, 6, 53, 20, (176, 118, 66, 255), outline=(54, 30, 16, 255))
    rect(im, 4, 7, 51, 17, (202, 144, 86, 255))
    # Checkered runner strip
    rect(im, 23, 7, 32, 18, (204, 68, 58, 255))
    for cy in range(8, 18, 3):
        rect(im, 25, cy, 30, cy + 1, (246, 234, 212, 255))
    # Plates with food on left & right + iced coffee cups
    oval(im, 8, 10, 16, 16, (246, 244, 236, 255), outline=(124, 116, 104, 255))
    oval(im, 10, 11, 14, 14, (226, 172, 62, 255))
    oval(im, 39, 10, 47, 16, (246, 244, 236, 255), outline=(124, 116, 104, 255))
    oval(im, 41, 11, 45, 14, (192, 92, 54, 255))
    # Iced coffee glasses + kerupuk jar in center
    rect(im, 18, 8, 20, 13, (164, 112, 66, 255), outline=(58, 38, 22, 255))
    rect(im, 35, 8, 37, 13, (164, 112, 66, 255), outline=(58, 38, 22, 255))
    rect(im, 26, 8, 29, 14, (238, 224, 168, 255), outline=(92, 72, 38, 255))
    rect(im, 26, 7, 29, 8, (206, 56, 48, 255))
    return im


def build_kantin_stool() -> Image.Image:
    """16x18 compact wooden canteen stool."""
    im = Image.new("RGBA", (16, 18), T)
    oval(im, 2, 13, 13, 17, (16, 14, 22, 95))
    rect(im, 3, 9, 5, 15, (92, 56, 30, 255))
    rect(im, 10, 9, 12, 15, (92, 56, 30, 255))
    rect(im, 2, 4, 13, 10, (176, 118, 66, 255), outline=(52, 30, 16, 255))
    rect(im, 3, 5, 12, 7, (204, 146, 88, 255))
    return im


# --- BANK KAMPUS PROPS ---
def build_bank_teller_counter() -> Image.Image:
    """80x36 sleek UNTIDAR Bank teller counter with glass partition & computer monitor."""
    im = Image.new("RGBA", (80, 36), T)
    oval(im, 2, 29, 77, 35, (16, 18, 28, 120))
    # Deep navy bank counter body with gold trim
    rect(im, 3, 14, 76, 31, (34, 62, 116, 255), outline=(18, 30, 58, 255))
    rect(im, 6, 17, 30, 28, (46, 82, 146, 255), outline=(228, 186, 68, 255))
    rect(im, 49, 17, 73, 28, (46, 82, 146, 255), outline=(228, 186, 68, 255))
    # Gold emblem medallion center
    oval(im, 34, 17, 45, 28, (238, 194, 70, 255), outline=(92, 62, 18, 255))
    rect(im, 38, 20, 41, 25, (34, 62, 116, 255))
    # Marble counter top
    rect(im, 1, 9, 78, 15, (220, 226, 236, 255), outline=(52, 60, 78, 255))
    rect(im, 2, 10, 77, 12, (242, 246, 252, 255))
    # Security glass upper screen
    rect(im, 4, 2, 75, 10, (176, 224, 248, 165), outline=(88, 114, 146, 255))
    rect(im, 34, 6, 45, 10, (220, 226, 236, 255), outline=(52, 60, 78, 255))  # Pass-through tray
    # Monitor silhouette on left & ledger on right
    rect(im, 12, 4, 22, 10, (44, 52, 68, 255), outline=(20, 24, 34, 255))
    rect(im, 14, 5, 20, 8, (86, 204, 246, 255))
    rect(im, 58, 9, 68, 12, (244, 236, 206, 255), outline=(104, 84, 52, 255))
    return im


def build_bank_vault_door() -> Image.Image:
    """44x46 heavy armored steel & brass circular-wheel bank vault safe."""
    im = Image.new("RGBA", (44, 46), T)
    oval(im, 3, 39, 40, 45, (14, 16, 24, 130))
    # Heavy armored outer frame
    rect(im, 3, 3, 40, 42, (84, 96, 118, 255), outline=(26, 30, 42, 255))
    rect(im, 5, 5, 38, 40, (112, 126, 148, 255), outline=(46, 52, 68, 255))
    # Rivet bolts
    for rx in (7, 36):
        for ry in (7, 17, 27, 37):
            px(im, rx, ry, (186, 198, 218, 255))
    # Heavy circular steel vault door
    oval(im, 9, 10, 34, 35, (64, 74, 96, 255), outline=(26, 30, 42, 255))
    oval(im, 12, 13, 31, 32, (132, 146, 170, 255), outline=(44, 50, 66, 255))
    # Golden locking wheel & spokes
    oval(im, 16, 17, 27, 28, (238, 192, 68, 255), outline=(92, 62, 18, 255))
    oval(im, 19, 20, 24, 25, (124, 138, 162, 255), outline=(92, 62, 18, 255))
    rect(im, 21, 15, 22, 30, (248, 214, 98, 255))
    rect(im, 14, 22, 29, 23, (248, 214, 98, 255))
    # Gold nameplate on top
    rect(im, 12, 5, 31, 8, (238, 194, 70, 255), outline=(78, 52, 18, 255))
    return im


def build_bank_atm_indoor() -> Image.Image:
    """28x40 sleek indoor UNTIDAR ATM kiosk."""
    im = Image.new("RGBA", (28, 40), T)
    oval(im, 3, 34, 24, 39, (14, 16, 26, 110))
    rect(im, 4, 3, 23, 36, (38, 72, 136, 255), outline=(18, 32, 64, 255))
    rect(im, 5, 4, 22, 8, (238, 194, 70, 255), outline=(62, 42, 14, 255))
    # Glowing cyan ATM screen
    rect(im, 7, 10, 20, 19, (112, 224, 255, 255), outline=(24, 48, 86, 255))
    rect(im, 9, 12, 18, 14, (226, 248, 255, 255))
    # Keypad & cash slot
    rect(im, 7, 21, 16, 26, (186, 196, 212, 255), outline=(44, 52, 68, 255))
    rect(im, 18, 22, 21, 25, (62, 198, 118, 255))
    rect(im, 7, 29, 20, 32, (28, 34, 48, 255))
    return im


def build_bank_queue_post() -> Image.Image:
    """14x26 brass bank stanchion post."""
    im = Image.new("RGBA", (14, 26), T)
    oval(im, 2, 20, 11, 25, (16, 16, 24, 100))
    oval(im, 3, 19, 10, 23, (222, 178, 62, 255), outline=(76, 52, 16, 255))
    rect(im, 6, 6, 7, 20, (238, 196, 76, 255), outline=(76, 52, 16, 255))
    oval(im, 4, 3, 9, 8, (248, 216, 98, 255), outline=(76, 52, 16, 255))
    return im


# --- MASJID KAMPUS (SANCTUARY) PROPS ---
def build_masjid_mihrab() -> Image.Image:
    """56x50 ornate emerald & gold Islamic Mihrab niche with glowing hanging sanctuary lamp."""
    im = Image.new("RGBA", (56, 50), T)
    oval(im, 4, 43, 51, 49, (14, 22, 18, 110))
    # Outer white-ivory marble frame
    rect(im, 4, 3, 51, 45, (236, 232, 216, 255), outline=(64, 62, 54, 255))
    # Emerald decorative spandrel border with gold trim
    rect(im, 7, 6, 48, 44, (28, 116, 86, 255), outline=(228, 188, 72, 255))
    # Pointed Islamic arch niche interior
    poly(im, [(28, 10), (41, 20), (41, 44), (15, 44), (15, 20)], (20, 74, 58, 255), outline=(242, 204, 86, 255))
    poly(im, [(28, 14), (37, 22), (37, 44), (19, 44), (19, 22)], (30, 96, 76, 255))
    # Warm glowing hanging sanctuary lantern inside arch
    rect(im, 27, 13, 28, 21, (228, 188, 72, 255))
    oval(im, 23, 20, 32, 30, (255, 226, 116, 255), outline=(142, 92, 24, 255))
    oval(im, 25, 22, 30, 28, (255, 250, 214, 255))
    # Decorative gold calligraphy medallion above arch
    rect(im, 20, 4, 35, 8, (238, 196, 74, 255), outline=(78, 54, 18, 255))
    return im


def build_masjid_book_rack() -> Image.Image:
    """34x40 wooden Al-Qur'an, folded sajadah, & mukena rack."""
    im = Image.new("RGBA", (34, 40), T)
    oval(im, 2, 34, 31, 39, (14, 18, 16, 110))
    rect(im, 3, 3, 30, 36, (124, 78, 42, 255), outline=(46, 28, 16, 255))
    rect(im, 2, 2, 31, 5, (158, 106, 58, 255), outline=(46, 28, 16, 255))
    # Top shelf: green & gold-bound books
    for sy in (7, 15, 24):
        rect(im, 5, sy, 28, sy + 6, (62, 38, 22, 255))
        rect(im, 5, sy + 6, 28, sy + 7, (148, 96, 54, 255))
    for bi in range(7):
        bx = 6 + bi * 3
        c = (38, 136, 92, 255) if bi % 2 == 0 else (218, 178, 66, 255)
        rect(im, bx, 8, bx + 1, 12, c)
    # Mid shelf: folded white mukena & emerald sajadah stacks
    rect(im, 7, 17, 16, 20, (242, 244, 246, 255), outline=(146, 154, 164, 255))
    rect(im, 18, 17, 27, 20, (44, 146, 108, 255), outline=(22, 76, 56, 255))
    # Bottom shelf: rolled prayer mats
    rect(im, 7, 26, 16, 29, (46, 132, 168, 255), outline=(24, 68, 88, 255))
    rect(im, 18, 26, 27, 29, (226, 186, 72, 255), outline=(96, 68, 22, 255))
    return im


def build_masjid_lantern() -> Image.Image:
    """20x34 warm brass Islamic sanctuary floor lantern."""
    im = Image.new("RGBA", (20, 34), T)
    oval(im, 4, 28, 15, 33, (14, 18, 16, 105))
    rect(im, 5, 27, 14, 30, (186, 142, 46, 255), outline=(68, 46, 16, 255))
    rect(im, 8, 17, 11, 27, (218, 172, 58, 255), outline=(68, 46, 16, 255))
    # Glowing lantern chamber
    rect(im, 5, 7, 14, 17, (255, 226, 112, 255), outline=(116, 76, 20, 255))
    rect(im, 7, 9, 12, 15, (255, 250, 214, 255))
    poly(im, [(10, 2), (15, 7), (4, 7)], (228, 184, 64, 255), outline=(68, 46, 16, 255))
    return im


def build_masjid_shrine_mat() -> Image.Image:
    """36x24 ornate emerald & gold Sajadah sanctuary mat."""
    im = Image.new("RGBA", (36, 24), T)
    rect(im, 2, 2, 33, 21, (22, 106, 78, 255), outline=(232, 192, 72, 255))
    rect(im, 5, 4, 30, 19, (36, 144, 106, 255), outline=(244, 212, 102, 255))
    poly(im, [(18, 6), (25, 11), (25, 17), (11, 17), (11, 11)], (26, 116, 86, 255), outline=(248, 218, 108, 255))
    oval(im, 15, 10, 20, 15, (255, 232, 126, 255))
    return im


# --- MAGELANG FOOD & DRINK ITEM ICONS (16x16) ---
def build_icon_kupat_tahu() -> Image.Image:
    """16x16 Kupat Tahu Magelang bowl: golden tofu, ketupat diamonds, peanut sauce & kerupuk."""
    im = Image.new("RGBA", (16, 16), T)
    # Ceramic bowl
    poly(im, [(2, 9), (13, 9), (11, 14), (4, 14)], (228, 236, 242, 255), outline=(44, 56, 74, 255))
    rect(im, 2, 8, 13, 9, (64, 142, 166, 255))
    # Rich peanut sauce base
    oval(im, 3, 5, 12, 10, (166, 98, 42, 255), outline=(68, 36, 16, 255))
    # White ketupat cubes + golden fried tofu pieces
    rect(im, 4, 6, 6, 8, (248, 246, 232, 255))
    rect(im, 7, 5, 10, 8, (242, 186, 64, 255))
    # Crispy kerupuk & fresh green celery garnish
    oval(im, 9, 2, 14, 6, (248, 232, 174, 255), outline=(124, 92, 42, 255))
    px(im, 6, 4, (74, 198, 86, 255))
    px(im, 8, 4, (74, 198, 86, 255))
    return im


def build_icon_es_kopi_susu() -> Image.Image:
    """16x16 Es Kopi Susu Kampus: iced cup with espresso-milk swirl, ice cubes & green straw."""
    im = Image.new("RGBA", (16, 16), T)
    # Green straw poking out top-right
    rect(im, 9, 1, 10, 5, (58, 198, 112, 255), outline=(22, 68, 40, 255))
    # Cup body
    poly(im, [(4, 5), (11, 5), (10, 14), (5, 14)], (218, 178, 132, 255), outline=(52, 34, 20, 255))
    # Rich espresso bottom + creamy milk swirl top
    poly(im, [(5, 9), (10, 9), (10, 13), (5, 13)], (118, 68, 36, 255))
    rect(im, 5, 6, 10, 8, (246, 236, 214, 255))
    # Ice cubes highlight + dome lid rim
    px(im, 6, 7, (192, 234, 252, 255))
    px(im, 9, 7, (192, 234, 252, 255))
    rect(im, 3, 4, 12, 5, (236, 242, 248, 255), outline=(56, 64, 78, 255))
    return im


def build_icon_nasi_rames() -> Image.Image:
    """16x16 Nasi Rames Komplit: white rice mound, rendang, egg, veggies & red sambal on plate."""
    im = Image.new("RGBA", (16, 16), T)
    # Plate
    oval(im, 1, 4, 14, 14, (236, 238, 242, 255), outline=(56, 62, 78, 255))
    oval(im, 3, 6, 12, 12, (214, 218, 226, 255))
    # Fluffy white rice mound (left-center)
    oval(im, 3, 5, 9, 11, (254, 252, 244, 255), outline=(146, 142, 132, 255))
    # Savory rendang / braised meat (top-right)
    oval(im, 8, 5, 13, 9, (132, 62, 32, 255), outline=(54, 24, 14, 255))
    # Sautéed greens (bottom-right)
    rect(im, 8, 9, 12, 11, (64, 174, 78, 255))
    # Spicy red sambal dollop + golden egg yolk
    rect(im, 6, 10, 8, 12, (226, 54, 42, 255))
    px(im, 10, 6, (248, 206, 64, 255))
    return im


def main() -> None:
    os.makedirs(TILES_DIR, exist_ok=True)
    os.makedirs(INT_DIR, exist_ok=True)
    items_dir = os.path.join(ROOT, "assets", "items")
    os.makedirs(items_dir, exist_ok=True)

    outputs = [
        (os.path.join(TILES_DIR, "campus_interior_tileset.png"), build_interior_tileset()),
        (os.path.join(INT_DIR, "prop_podium.png"), build_podium()),
        (os.path.join(INT_DIR, "prop_lecture_desk.png"), build_lecture_desk()),
        (os.path.join(INT_DIR, "prop_guild_counter.png"), build_guild_counter()),
        (os.path.join(INT_DIR, "prop_guild_board.png"), build_guild_board()),
        (os.path.join(INT_DIR, "prop_bookshelf_tall.png"), build_bookshelf_tall()),
        (os.path.join(INT_DIR, "prop_study_table.png"), build_study_table()),
        (os.path.join(INT_DIR, "prop_bestiary_lectern.png"), build_bestiary_lectern()),
        (os.path.join(INT_DIR, "prop_trophy_pedestal.png"), build_trophy_pedestal()),
        (os.path.join(INT_DIR, "prop_indoor_plant.png"), build_indoor_plant()),
        # Kantin Kampus (Tavern) props
        (os.path.join(INT_DIR, "prop_kantin_glass_case.png"), build_kantin_glass_case()),
        (os.path.join(INT_DIR, "prop_kantin_kitchen_counter.png"), build_kantin_kitchen_counter()),
        (os.path.join(INT_DIR, "prop_kantin_drink_rack.png"), build_kantin_drink_rack()),
        (os.path.join(INT_DIR, "prop_kantin_menu_board.png"), build_kantin_menu_board()),
        (os.path.join(INT_DIR, "prop_kantin_long_table.png"), build_kantin_long_table()),
        (os.path.join(INT_DIR, "prop_kantin_stool.png"), build_kantin_stool()),
        # Bank Kampus props
        (os.path.join(INT_DIR, "prop_bank_teller_counter.png"), build_bank_teller_counter()),
        (os.path.join(INT_DIR, "prop_bank_vault_door.png"), build_bank_vault_door()),
        (os.path.join(INT_DIR, "prop_bank_atm_indoor.png"), build_bank_atm_indoor()),
        (os.path.join(INT_DIR, "prop_bank_queue_post.png"), build_bank_queue_post()),
        # Masjid Kampus props
        (os.path.join(INT_DIR, "prop_masjid_mihrab.png"), build_masjid_mihrab()),
        (os.path.join(INT_DIR, "prop_masjid_book_rack.png"), build_masjid_book_rack()),
        (os.path.join(INT_DIR, "prop_masjid_lantern.png"), build_masjid_lantern()),
        (os.path.join(INT_DIR, "prop_masjid_shrine_mat.png"), build_masjid_shrine_mat()),
        # Magelang food & drink icons
        (os.path.join(items_dir, "kupat_tahu.png"), build_icon_kupat_tahu()),
        (os.path.join(items_dir, "es_kopi_susu.png"), build_icon_es_kopi_susu()),
        (os.path.join(items_dir, "nasi_rames_untidar.png"), build_icon_nasi_rames()),
    ]
    for path, img in outputs:
        img.save(path)
        print(f"Saved {os.path.relpath(path, ROOT)} ({img.width}x{img.height})")


if __name__ == "__main__":
    main()
