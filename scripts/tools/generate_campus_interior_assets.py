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


def main() -> None:
    os.makedirs(TILES_DIR, exist_ok=True)
    os.makedirs(INT_DIR, exist_ok=True)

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
    ]
    for path, img in outputs:
        img.save(path)
        print(f"Saved {os.path.relpath(path, ROOT)} ({img.width}x{img.height})")


if __name__ == "__main__":
    main()
