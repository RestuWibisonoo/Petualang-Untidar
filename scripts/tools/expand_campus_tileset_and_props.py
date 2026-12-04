#!/usr/bin/env python3
"""
expand_campus_tileset_and_props.py
Expands assets/tilesets/prototype_tileset.png (128x128, 16x16 grid) while preserving
the 5 existing atlas tiles at (0,0), (1,0), (2,0), (3,0), (0,1) intact.
Also creates campus props (lamp_post, campus_bench, campus_gate_sign) in assets/objects/.
"""

import os
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
TILESET_PATH = os.path.join(ROOT, "assets", "tilesets", "prototype_tileset.png")
OBJ_DIR = os.path.join(ROOT, "assets", "objects")
PREVIEW_PATH = "/Users/restuwibisono/.gemini/antigravity/brain/7c959325-c427-4366-a620-f280a514e145/scratch/tileset_and_props_preview.png"

OUT = (16, 20, 32, 255)
GOLD_HI = (255, 224, 114, 255)
GOLD = (226, 174, 52, 255)
GOLD_DK = (146, 98, 24, 255)
SHD = (16, 20, 32, 95)


def px(im: Image.Image, x: int, y: int, c: tuple) -> None:
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), c)


def rect(im: Image.Image, x0: int, y0: int, x1: int, y1: int, c: tuple) -> None:
    ImageDraw.Draw(im).rectangle([x0, y0, x1, y1], fill=c)


def expand_tileset() -> Image.Image:
    sheet = Image.open(TILESET_PATH).convert("RGBA")

    def put_tile(cx: int, cy: int, tile: Image.Image) -> None:
        sheet.paste(tile, (cx * 16, cy * 16))

    # (4,0) Campus Navy-Slate Roof Shingles
    t = Image.new("RGBA", (16, 16), (34, 48, 78, 255))
    for row in range(0, 16, 4):
        rect(t, 0, row, 15, row, (56, 78, 122, 255))
        rect(t, 0, row + 3, 15, row + 3, (22, 32, 54, 255))
        off = 4 if (row // 4) % 2 else 0
        for x in range(off, 16, 8):
            rect(t, x, row, x, row + 3, (22, 32, 54, 255))
    put_tile(4, 0, t)

    # (5,0) Campus Gold-Trimmed Roof Ridge
    t = Image.new("RGBA", (16, 16), (34, 48, 78, 255))
    rect(t, 0, 0, 15, 2, (22, 32, 54, 255))
    rect(t, 0, 3, 15, 4, GOLD_HI)
    rect(t, 0, 5, 15, 7, GOLD)
    rect(t, 0, 8, 15, 9, GOLD_DK)
    rect(t, 0, 10, 15, 12, (56, 78, 122, 255))
    rect(t, 0, 13, 15, 15, (28, 40, 66, 255))
    for x in range(2, 16, 4):
        px(t, x, 6, GOLD_HI)
    put_tile(5, 0, t)

    # (6,0) Campus Wall with Warm Illuminated Window
    t = sheet.crop((48, 0, 64, 16)).copy()
    rect(t, 3, 4, 12, 13, OUT)
    rect(t, 4, 5, 11, 12, (248, 206, 98, 255))
    rect(t, 5, 6, 7, 8, (255, 244, 186, 255))
    rect(t, 7, 5, 8, 12, (62, 74, 102, 255))
    rect(t, 4, 8, 11, 9, (62, 74, 102, 255))
    rect(t, 2, 13, 13, 14, (148, 164, 192, 255))
    put_tile(6, 0, t)

    # (7,0) Campus Trimmed Hedge Bush (Solid)
    t = Image.new("RGBA", (16, 16), (26, 68, 38, 255))
    rect(t, 1, 1, 14, 13, (44, 118, 56, 255))
    rect(t, 2, 2, 13, 8, (72, 158, 72, 255))
    for hx, hy in [(3, 3), (7, 2), (11, 4), (5, 7), (10, 7)]:
        rect(t, hx, hy, hx + 1, hy, (118, 202, 92, 255))
    for sx, sy in [(2, 12), (6, 11), (11, 12), (14, 10)]:
        rect(t, sx, sy, sx + 1, sy + 1, (22, 54, 32, 255))
    rect(t, 0, 14, 15, 15, (18, 42, 26, 255))
    put_tile(7, 0, t)

    # (1,1) Dark Dungeon Flagstone Floor
    t = Image.new("RGBA", (16, 16), (34, 34, 46, 255))
    for x0, y0, x1, y1 in [(1, 1, 7, 7), (9, 1, 14, 7), (1, 9, 5, 14), (7, 9, 14, 14)]:
        rect(t, x0, y0, x1, y1, (54, 54, 72, 255))
        rect(t, x0, y0, x1, y0, (72, 74, 96, 255))
        rect(t, x0, y1, x1, y1, (42, 42, 58, 255))
    put_tile(1, 1, t)

    # (2,1) Mossy Cracked Dungeon Floor
    t = sheet.crop((16, 16, 32, 32)).copy()
    for mx, my in [(2, 2), (3, 2), (2, 3), (11, 10), (12, 10), (12, 11), (6, 13)]:
        px(t, mx, my, (56, 118, 66, 255))
    px(t, 3, 3, (88, 158, 86, 255))
    px(t, 10, 4, (24, 24, 34, 255))
    px(t, 11, 5, (24, 24, 34, 255))
    put_tile(2, 1, t)

    # (3,1) Dungeon Obsidian Wall (Solid)
    t = Image.new("RGBA", (16, 16), (18, 16, 28, 255))
    rect(t, 1, 1, 14, 5, (58, 50, 78, 255))
    rect(t, 1, 1, 14, 2, (84, 72, 108, 255))
    rect(t, 0, 6, 15, 6, (18, 16, 28, 255))
    rect(t, 1, 7, 6, 10, (42, 36, 58, 255))
    rect(t, 8, 7, 14, 10, (42, 36, 58, 255))
    rect(t, 0, 12, 4, 14, (32, 28, 46, 255))
    rect(t, 6, 12, 12, 14, (32, 28, 46, 255))
    px(t, 3, 8, (72, 62, 94, 255))
    px(t, 10, 8, (72, 62, 94, 255))
    put_tile(3, 1, t)

    # (4,1) Warm Wooden Deck / Porch Floor
    t = Image.new("RGBA", (16, 16), (118, 76, 44, 255))
    for y in range(0, 16, 4):
        rect(t, 0, y, 15, y, (156, 108, 66, 255))
        rect(t, 0, y + 3, 15, y + 3, (84, 52, 28, 255))
    px(t, 7, 1, (84, 52, 28, 255)); px(t, 7, 2, (84, 52, 28, 255))
    px(t, 12, 9, (84, 52, 28, 255)); px(t, 12, 10, (84, 52, 28, 255))
    put_tile(4, 1, t)

    # (5,1) Sparkling Campus Pond / Fountain Water (Solid)
    t = Image.new("RGBA", (16, 16), (42, 124, 186, 255))
    rect(t, 0, 0, 15, 1, (32, 98, 154, 255))
    rect(t, 2, 4, 6, 4, (132, 206, 248, 255))
    rect(t, 9, 9, 13, 9, (132, 206, 248, 255))
    rect(t, 4, 13, 7, 13, (94, 174, 226, 255))
    px(t, 3, 4, (226, 248, 255, 255))
    px(t, 11, 9, (226, 248, 255, 255))
    put_tile(5, 1, t)

    # (6,1) Royal Crimson-Gold Carpet Runner (Indoor)
    t = Image.new("RGBA", (16, 16), (156, 36, 46, 255))
    rect(t, 0, 0, 1, 15, (112, 22, 30, 255))
    rect(t, 14, 0, 15, 15, (112, 22, 30, 255))
    rect(t, 2, 0, 2, 15, GOLD)
    rect(t, 13, 0, 13, 15, GOLD)
    rect(t, 6, 3, 9, 4, (186, 52, 62, 255))
    rect(t, 6, 11, 9, 12, (186, 52, 62, 255))
    px(t, 7, 7, GOLD_HI); px(t, 8, 8, GOLD_HI)
    put_tile(6, 1, t)

    # (7,1) Stone Entrance Steps
    t = Image.new("RGBA", (16, 16), (176, 182, 196, 255))
    for y in [0, 5, 10]:
        rect(t, 0, y, 15, y, (222, 228, 240, 255))
        rect(t, 0, y + 4, 15, y + 4, (108, 116, 134, 255))
    rect(t, 0, 15, 15, 15, (86, 94, 112, 255))
    put_tile(7, 1, t)

    # (0,2) Campus Flowerbed (Marigold & Tulips on Rich Soil)
    t = Image.new("RGBA", (16, 16), (74, 152, 72, 255))
    rect(t, 1, 2, 14, 13, (96, 62, 38, 255))
    rect(t, 1, 1, 14, 2, (148, 132, 108, 255))
    rect(t, 1, 13, 14, 14, (116, 100, 78, 255))
    for fx, fy, fc in [(4, 5, (255, 214, 68, 255)), (10, 5, (238, 72, 86, 255)),
                       (7, 9, (255, 214, 68, 255)), (12, 10, (255, 148, 66, 255)), (3, 10, (238, 72, 86, 255))]:
        px(t, fx, fy + 1, (48, 136, 58, 255))
        rect(t, fx - 1, fy - 1, fx + 1, fy, fc)
        px(t, fx, fy - 1, (255, 248, 214, 255))
    put_tile(0, 2, t)

    # (1,2) Campus Plaza Gold-Inlaid Stone Tile
    t = Image.new("RGBA", (16, 16), (176, 162, 138, 255))
    rect(t, 1, 1, 14, 14, (206, 192, 166, 255))
    rect(t, 2, 2, 13, 2, GOLD)
    rect(t, 2, 13, 13, 13, GOLD)
    rect(t, 2, 2, 2, 13, GOLD)
    rect(t, 13, 2, 13, 13, GOLD)
    rect(t, 6, 6, 9, 9, (52, 78, 124, 255))
    rect(t, 7, 7, 8, 8, GOLD_HI)
    put_tile(1, 2, t)

    # (2,2) White-Gold Campus Pillar Top
    t = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    rect(t, 2, 1, 13, 5, (226, 232, 242, 255))
    rect(t, 2, 1, 13, 2, (250, 252, 255, 255))
    rect(t, 3, 5, 12, 6, GOLD)
    rect(t, 4, 7, 11, 15, (206, 214, 228, 255))
    rect(t, 5, 7, 6, 15, (238, 242, 250, 255))
    rect(t, 10, 7, 11, 15, (152, 162, 182, 255))
    put_tile(2, 2, t)

    # (3,2) White-Gold Campus Pillar Base (Solid)
    t = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    rect(t, 4, 0, 11, 10, (206, 214, 228, 255))
    rect(t, 5, 0, 6, 10, (238, 242, 250, 255))
    rect(t, 10, 0, 11, 10, (152, 162, 182, 255))
    rect(t, 2, 11, 13, 14, (176, 184, 200, 255))
    rect(t, 3, 10, 12, 11, GOLD)
    rect(t, 2, 15, 13, 15, OUT)
    put_tile(3, 2, t)

    # (4,2) Academic Bookshelf (Indoor Solid)
    t = Image.new("RGBA", (16, 16), (92, 56, 30, 255))
    rect(t, 1, 1, 14, 14, (132, 82, 44, 255))
    for shelf_y in [2, 8]:
        rect(t, 2, shelf_y, 13, shelf_y + 4, (42, 28, 20, 255))
        colors = [(196, 54, 58, 255), (54, 112, 188, 255), (226, 174, 52, 255), (62, 158, 86, 255), (146, 78, 176, 255)]
        for i in range(5):
            bx = 2 + i * 2 + (1 if i > 2 else 0)
            rect(t, bx, shelf_y + (i % 2), bx + 1, shelf_y + 4, colors[(i + shelf_y) % len(colors)])
    put_tile(4, 2, t)

    # (5,2) Classroom Study Desk (Indoor Solid)
    t = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    rect(t, 1, 3, 14, 11, (76, 46, 24, 255))
    rect(t, 2, 4, 13, 9, (178, 126, 74, 255))
    rect(t, 2, 4, 13, 5, (206, 154, 96, 255))
    # Open notebook on desk
    rect(t, 5, 5, 10, 8, (242, 244, 248, 255))
    rect(t, 7, 5, 8, 8, (186, 196, 212, 255))
    # Desk legs
    rect(t, 2, 11, 3, 14, (64, 38, 20, 255))
    rect(t, 12, 11, 13, 14, (64, 38, 20, 255))
    put_tile(5, 2, t)

    # (6,2) Dungeon Torch Wall (Solid)
    t = sheet.crop((48, 16, 64, 32)).copy()
    rect(t, 7, 8, 8, 13, (96, 64, 38, 255))
    rect(t, 6, 7, 9, 8, GOLD_DK)
    rect(t, 6, 4, 9, 7, (246, 118, 36, 255))
    rect(t, 7, 3, 8, 6, (255, 224, 92, 255))
    px(t, 7, 5, (255, 252, 228, 255))
    put_tile(6, 2, t)

    # (7,2) Glowing Arcane Arena / Boss Floor Rune (Walkable)
    t = sheet.crop((16, 16, 32, 32)).copy()
    d = ImageDraw.Draw(t)
    d.ellipse([2, 2, 13, 13], outline=(232, 178, 56, 255))
    d.ellipse([5, 5, 10, 10], outline=(108, 204, 255, 255))
    px(t, 7, 7, (226, 248, 255, 255))
    px(t, 8, 8, (226, 248, 255, 255))
    put_tile(7, 2, t)

    sheet.save(TILESET_PATH)
    return sheet


def generate_props() -> dict[str, Image.Image]:
    out = {}

    # 1. Campus Lamp Post (16x40)
    lp = Image.new("RGBA", (16, 40), (0, 0, 0, 0))
    d = ImageDraw.Draw(lp)
    d.ellipse([3, 34, 12, 39], fill=SHD)
    # Warm glow halo
    d.ellipse([1, 2, 14, 15], fill=(255, 214, 102, 55))
    # Iron base & pole
    rect(lp, 5, 34, 10, 37, OUT)
    rect(lp, 6, 35, 9, 36, (66, 76, 98, 255))
    rect(lp, 7, 14, 8, 35, (48, 56, 76, 255))
    rect(lp, 7, 14, 7, 34, (86, 98, 124, 255))
    # Lantern housing
    rect(lp, 4, 4, 11, 13, OUT)
    rect(lp, 5, 5, 10, 12, (255, 212, 92, 255))
    rect(lp, 6, 6, 9, 10, (255, 248, 208, 255))
    # Lantern cap
    d.polygon([(3, 4), (8, 0), (12, 4)], fill=(48, 56, 76, 255), outline=OUT)
    px(lp, 8, 1, GOLD_HI)
    lp.save(os.path.join(OBJ_DIR, "lamp_post.png"))
    out["lamp_post.png"] = lp

    # 2. Campus Wooden Park Bench (32x20)
    bn = Image.new("RGBA", (32, 20), (0, 0, 0, 0))
    d = ImageDraw.Draw(bn)
    d.ellipse([2, 14, 29, 19], fill=SHD)
    # Iron frame legs
    rect(bn, 4, 6, 5, 16, OUT)
    rect(bn, 26, 6, 27, 16, OUT)
    # Backrest wooden slats
    rect(bn, 2, 2, 29, 8, OUT)
    rect(bn, 3, 3, 28, 4, (194, 136, 76, 255))
    rect(bn, 3, 6, 28, 7, (162, 106, 54, 255))
    # Seat wooden planks
    rect(bn, 2, 10, 29, 14, OUT)
    rect(bn, 3, 11, 28, 12, (206, 148, 86, 255))
    rect(bn, 3, 13, 28, 13, (132, 82, 42, 255))
    # Armrest gold rivets
    px(bn, 4, 11, GOLD_HI)
    px(bn, 27, 11, GOLD_HI)
    bn.save(os.path.join(OBJ_DIR, "campus_bench.png"))
    out["campus_bench.png"] = bn

    # 3. Untidar Campus Welcome Monument / Landmark Sign (64x36)
    sg = Image.new("RGBA", (64, 36), (0, 0, 0, 0))
    d = ImageDraw.Draw(sg)
    d.ellipse([4, 28, 59, 35], fill=SHD)
    # Stone pedestal
    rect(sg, 4, 25, 59, 32, OUT)
    rect(sg, 5, 26, 58, 31, (146, 156, 176, 255))
    rect(sg, 5, 26, 58, 27, (196, 204, 222, 255))
    # Twin pillars
    rect(sg, 6, 6, 13, 26, OUT)
    rect(sg, 7, 7, 12, 25, (198, 206, 222, 255))
    rect(sg, 50, 6, 57, 26, OUT)
    rect(sg, 51, 7, 56, 25, (198, 206, 222, 255))
    # Gold pillar caps
    rect(sg, 5, 4, 14, 7, GOLD)
    rect(sg, 49, 4, 58, 7, GOLD)
    # Central Navy-Gold Plaque
    rect(sg, 13, 8, 50, 25, OUT)
    rect(sg, 14, 9, 49, 24, GOLD)
    rect(sg, 16, 11, 47, 22, (22, 34, 62, 255))
    # Tiny golden "UNTIDAR" pixel bar + crest inside plaque
    rect(sg, 29, 12, 34, 15, GOLD_HI)
    for lx in range(19, 45, 4):
        rect(sg, lx, 17, lx + 2, 20, GOLD_HI)
    sg.save(os.path.join(OBJ_DIR, "campus_gate_sign.png"))
    out["campus_gate_sign.png"] = sg

    return out


def main() -> None:
    sheet = expand_tileset()
    props = generate_props()

    # Compose 3x preview
    prev = Image.new("RGBA", (620, 420), (20, 24, 34, 255))
    dp = ImageDraw.Draw(prev)
    prev.alpha_composite(sheet.resize((384, 384), Image.NEAREST), (16, 16))
    dp.text((16, 404), "Expanded prototype_tileset.png (128x128 @ 3x)", fill=(220, 230, 245, 255))

    y = 24
    for name, im in props.items():
        sc = im.resize((im.width * 3, im.height * 3), Image.NEAREST)
        prev.alpha_composite(sc, (420, y))
        dp.text((420, y + sc.height + 4), name, fill=(220, 230, 245, 255))
        y += sc.height + 24

    prev.save(PREVIEW_PATH)
    print(f"[OK] Expanded tileset & generated 3 campus props. Preview: {PREVIEW_PATH}")


if __name__ == "__main__":
    main()
