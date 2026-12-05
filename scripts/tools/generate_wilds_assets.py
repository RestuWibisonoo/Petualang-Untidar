#!/usr/bin/env python3
"""
generate_wilds_assets.py
Generates crisp 16-bit pixel art for Untidar Wilds Open-World map (Wave 7 Tahap 2):
  - assets/tilesets/untidar_wilds_tileset.png (128x32 = 8x2 tiles of 16x16)
  - assets/enemies/wild_charger.png (32x32 Agile Wild Boar charger enemy)
  - assets/characters/npc/npc_nomad_merchant.png (16x24 Explorer Ranger NPC)
"""

import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def save_img(img: Image.Image, rel_path: str) -> None:
    full = os.path.join(ROOT, rel_path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    img.save(full)
    print(f"[WildsArt] Saved {rel_path} ({img.width}x{img.height})")


def make_wilds_tileset() -> None:
    im = Image.new("RGBA", (128, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)

    def box(tx: int, ty: int) -> tuple[int, int]:
        return tx * 16, ty * 16

    # --- ROW 0: WALKABLE OPEN-WORLD TERRAIN ---
    # (0,0) Meadow Grass A & (1,0) Meadow Grass B
    for v in (0, 1):
        ox, oy = box(v, 0)
        base = (82, 158, 72, 255) if v == 0 else (76, 152, 68, 255)
        d.rectangle([ox, oy, ox + 15, oy + 15], fill=base)
        blades = [(2, 3), (7, 5), (12, 2), (4, 11), (10, 13), (14, 9)] if v == 0 else [(3, 2), (9, 4), (13, 7), (2, 12), (8, 10), (12, 14)]
        for bx, by in blades:
            d.point((ox + bx, oy + by), fill=(112, 186, 88, 255))
            d.point((ox + bx, oy + min(15, by + 1)), fill=(58, 124, 52, 255))

    # (2,0) Wildflower Meadow
    ox, oy = box(2, 0)
    d.rectangle([ox, oy, ox + 15, oy + 15], fill=(82, 158, 72, 255))
    for fx, fy, fcol in [
        (3, 4, (255, 224, 82, 255)), (11, 3, (255, 248, 232, 255)),
        (6, 11, (118, 206, 255, 255)), (13, 12, (255, 142, 172, 255)),
    ]:
        d.point((ox + fx, oy + fy + 1), fill=(48, 112, 46, 255))
        d.rectangle([ox + fx - 1, oy + fy - 1, ox + fx, oy + fy], fill=fcol)

    # (3,0) & (4,0) Warm Dirt Trail A/B
    for v, tx in enumerate((3, 4)):
        ox, oy = box(tx, 0)
        d.rectangle([ox, oy, ox + 15, oy + 15], fill=(178, 142, 96, 255))
        d.line([ox, oy, ox + 15, oy], fill=(192, 158, 112, 255))
        pebbles = [(3, 4), (11, 3), (7, 11), (13, 12)] if v == 0 else [(2, 9), (8, 5), (12, 8), (5, 13)]
        for px, py in pebbles:
            d.rectangle([ox + px, oy + py, ox + px + 1, oy + py], fill=(142, 108, 72, 255))
            d.point((ox + px, oy + max(0, py - 1)), fill=(208, 176, 130, 255))

    # (5,0) Wooden River Bridge Planks (Walkable over river!)
    ox, oy = box(5, 0)
    d.rectangle([ox, oy, ox + 15, oy + 15], fill=(138, 92, 52, 255))
    for x in (0, 4, 8, 12):
        d.rectangle([ox + x, oy + 1, ox + x + 2, oy + 14], fill=(164, 114, 66, 255))
        d.line([ox + x + 3, oy, ox + x + 3, oy + 15], fill=(78, 48, 26, 255))
    # Top & bottom timber rails
    d.rectangle([ox, oy, ox + 15, oy + 1], fill=(192, 144, 86, 255))
    d.rectangle([ox, oy + 14, ox + 15, oy + 15], fill=(96, 62, 34, 255))

    # (6,0) Ancient Mossy Ruin Flagstone (East Ruins!)
    ox, oy = box(6, 0)
    d.rectangle([ox, oy, ox + 15, oy + 15], fill=(122, 128, 136, 255))
    d.line([ox, oy, ox + 15, oy], fill=(154, 162, 170, 255))
    d.line([ox, oy + 15, ox + 15, oy + 15], fill=(78, 84, 94, 255))
    d.line([ox + 8, oy, ox + 8, oy + 8], fill=(82, 88, 98, 255))
    d.line([ox + 4, oy + 8, ox + 4, oy + 15], fill=(82, 88, 98, 255))
    # Moss patches
    for mx, my in [(1, 1), (2, 1), (1, 2), (13, 13), (14, 13)]:
        d.point((ox + mx, oy + my), fill=(68, 144, 72, 255))

    # (7,0) Campfire Packed Clearing Earth
    ox, oy = box(7, 0)
    d.rectangle([ox, oy, ox + 15, oy + 15], fill=(162, 134, 94, 255))
    for cx, cy in [(3, 3), (10, 6), (5, 12), (12, 13)]:
        d.point((ox + cx, oy + cy), fill=(132, 106, 72, 255))
        d.point((ox + cx + 1, oy + cy), fill=(184, 156, 114, 255))

    # --- ROW 1: SOLID OBSTACLE TILES (physics_layer_0 = solid 16x16) ---
    # (0,1) & (1,1) Sparkling Clear River Water A/B
    for v in (0, 1):
        ox, oy = box(v, 1)
        d.rectangle([ox, oy, ox + 15, oy + 15], fill=(42, 138, 198, 255))
        d.rectangle([ox + 2, oy + 2, ox + 13, oy + 13], fill=(54, 156, 214, 255))
        ripples = [(3, 4, 8), (6, 11, 12)] if v == 0 else [(2, 8, 7), (8, 3, 13)]
        for rx0, ry, rx1 in ripples:
            d.line([ox + rx0, oy + ry, ox + rx1, oy + ry], fill=(168, 232, 255, 255))
            d.line([ox + rx0 + 1, oy + ry + 1, ox + rx1 - 1, oy + ry + 1], fill=(32, 112, 168, 255))

    # (2,1) Riverbank Stone Edge / Cliff Top
    ox, oy = box(2, 1)
    d.rectangle([ox, oy, ox + 15, oy + 15], fill=(92, 96, 108, 255))
    d.rectangle([ox, oy, ox + 15, oy + 4], fill=(64, 128, 60, 255))
    d.line([ox, oy + 5, ox + 15, oy + 5], fill=(54, 58, 70, 255))
    d.line([ox, oy + 14, ox + 15, oy + 14], fill=(42, 46, 58, 255))

    # (3,1) Highland Cliff Rock Face
    ox, oy = box(3, 1)
    d.rectangle([ox, oy, ox + 15, oy + 15], fill=(104, 86, 72, 255))
    d.rectangle([ox, oy, ox + 15, oy + 3], fill=(138, 118, 98, 255))
    d.line([ox, oy + 4, ox + 15, oy + 4], fill=(64, 50, 42, 255))
    d.line([ox + 7, oy + 4, ox + 7, oy + 15], fill=(68, 52, 44, 255))
    d.line([ox, oy + 10, ox + 15, oy + 10], fill=(74, 58, 48, 255))

    # (4,1) Dense Forest Thicket Hedge (perimeter natural boundary)
    ox, oy = box(4, 1)
    d.rectangle([ox, oy, ox + 15, oy + 15], fill=(32, 82, 42, 255))
    d.ellipse([ox + 1, oy + 1, ox + 14, oy + 13], fill=(44, 112, 54, 255))
    d.ellipse([ox + 3, oy + 2, ox + 11, oy + 9], fill=(66, 144, 68, 255))
    d.point((ox + 5, oy + 4), fill=(116, 184, 92, 255))
    d.point((ox + 10, oy + 6), fill=(255, 212, 82, 255))

    # (5,1) Mossy Ancient Boulder
    ox, oy = box(5, 1)
    d.rectangle([ox, oy, ox + 15, oy + 15], fill=(82, 158, 72, 255))
    d.ellipse([ox + 1, oy + 3, ox + 14, oy + 14], fill=(104, 108, 120, 255), outline=(44, 46, 56, 255))
    d.ellipse([ox + 3, oy + 4, ox + 10, oy + 9], fill=(142, 148, 160, 255))
    d.rectangle([ox + 4, oy + 4, ox + 8, oy + 6], fill=(66, 144, 72, 255))

    # (6,1) Ruined Stone Column Base
    ox, oy = box(6, 1)
    d.rectangle([ox, oy, ox + 15, oy + 15], fill=(122, 128, 136, 255))
    d.rectangle([ox + 2, oy + 2, ox + 13, oy + 13], fill=(162, 168, 178, 255), outline=(56, 60, 72, 255))
    d.rectangle([ox + 4, oy + 4, ox + 11, oy + 11], fill=(126, 134, 146, 255))

    # (7,1) Deep Pine Forest Border Canopy
    ox, oy = box(7, 1)
    d.rectangle([ox, oy, ox + 15, oy + 15], fill=(24, 64, 38, 255))
    d.polygon([(ox + 8, oy + 1), (ox + 15, oy + 11), (ox + 1, oy + 11)], fill=(38, 96, 54, 255))
    d.polygon([(ox + 8, oy + 4), (ox + 14, oy + 14), (ox + 2, oy + 14)], fill=(48, 118, 64, 255))

    save_img(im, "assets/tilesets/untidar_wilds_tileset.png")


def make_wild_charger() -> None:
    # Crisp 32x32 Anime Pixel-Art Wild Boar Charger (Babi Hutan Tidar)
    im = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)

    # Ground shadow
    d.ellipse([5, 24, 27, 30], fill=(16, 12, 20, 155))

    # Sturdy hooves
    for hx in (9, 13, 19, 23):
        d.rectangle([hx - 1, 22, hx + 1, 27], fill=(58, 38, 28, 255), outline=(24, 16, 14, 255))
        d.point((hx, 26), fill=(36, 26, 24, 255))

    # Powerful russet-brown boar torso
    d.ellipse([6, 11, 26, 24], fill=(128, 72, 46, 255), outline=(36, 20, 16, 255))
    d.ellipse([9, 12, 23, 19], fill=(156, 94, 58, 255))

    # Spiky dark dorsal ridge mane
    for sx, sy in [(11, 9), (14, 8), (17, 8), (20, 9), (23, 11)]:
        d.polygon([(sx, sy), (sx - 2, sy + 4), (sx + 2, sy + 4)], fill=(68, 38, 28, 255))

    # Tail flick on left
    d.line([5, 16, 3, 13], fill=(64, 36, 26, 255), width=2)

    # Heavy charging head & snout on right
    d.ellipse([18, 12, 29, 22], fill=(142, 82, 52, 255), outline=(36, 20, 16, 255))
    # Pinkish-tan boar snout
    d.ellipse([25, 16, 30, 21], fill=(208, 146, 126, 255), outline=(64, 34, 28, 255))
    d.point((27, 18), fill=(52, 26, 22, 255))
    d.point((29, 18), fill=(52, 26, 22, 255))

    # Fierce amber-crimson eye + angry brow!
    d.rectangle([22, 14, 24, 16], fill=(255, 198, 48, 255))
    d.point((23, 15), fill=(214, 32, 32, 255))
    d.line([21, 13, 25, 14], fill=(38, 20, 16, 255))

    # Sharp curving ivory charging tusks!
    d.polygon([(25, 20), (31, 15), (29, 21)], fill=(250, 244, 224, 255), outline=(72, 54, 42, 255))
    d.polygon([(21, 21), (26, 17), (24, 22)], fill=(234, 226, 204, 255), outline=(72, 54, 42, 255))

    save_img(im, "assets/enemies/wild_charger.png")


def make_nomad_merchant() -> None:
    """Generate a crisp 128x128 (4x4, 32x32/cell) chibi NPC spritesheet for Bima (Pemburu Lembah)."""
    im = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)

    OL = (28, 22, 24, 255)
    SKIN = (246, 206, 168, 255)
    SKIN_SH = (224, 174, 134, 255)
    HAIR = (72, 46, 32, 255)
    HAT_DARK = (30, 88, 52, 255)
    HAT_MID = (48, 126, 72, 255)
    HAT_HI = (84, 170, 102, 255)
    GOLD = (248, 204, 62, 255)
    SCARF = (228, 132, 42, 255)
    SCARF_HI = (248, 168, 72, 255)
    TUNIC = (42, 114, 66, 255)
    TUNIC_HI = (68, 152, 92, 255)
    BELT = (138, 82, 40, 255)
    BOOT = (82, 50, 30, 255)
    BOOT_HI = (118, 76, 46, 255)
    EYE = (24, 28, 44, 255)

    for row in range(4):  # 0=Down, 1=Up, 2=Right, 3=Left
        for col in range(4):
            ox = col * 32
            oy = row * 32
            bob = -1 if col in (1, 3) else 0
            step_l = -1 if col == 1 else (1 if col == 3 else 0)
            step_r = -step_l

            # Ground shadow
            d.ellipse([ox + 8, oy + 26, ox + 23, oy + 30], fill=(16, 18, 24, 110))

            if row in (0, 1):
                # Boots
                d.rectangle([ox + 10, oy + 23 + step_l, ox + 14, oy + 28 + step_l], fill=BOOT, outline=OL)
                d.rectangle([ox + 17, oy + 23 + step_r, ox + 21, oy + 28 + step_r], fill=BOOT, outline=OL)
                d.point((ox + 11, oy + 24 + step_l), fill=BOOT_HI)
                d.point((ox + 18, oy + 24 + step_r), fill=BOOT_HI)

                # Ranger tunic + cloak shoulders
                d.rectangle([ox + 9, oy + 15 + bob, ox + 22, oy + 24 + bob], fill=TUNIC, outline=OL)
                d.rectangle([ox + 11, oy + 16 + bob, ox + 20, oy + 22 + bob], fill=TUNIC_HI)
                # Arms
                d.rectangle([ox + 7, oy + 16 + bob, ox + 9, oy + 21 + bob], fill=TUNIC, outline=OL)
                d.rectangle([ox + 22, oy + 16 + bob, ox + 24, oy + 21 + bob], fill=TUNIC, outline=OL)
                d.point((ox + 8, oy + 21 + bob), fill=SKIN)
                d.point((ox + 23, oy + 21 + bob), fill=SKIN)
                # Leather belt + gold buckle
                d.rectangle([ox + 10, oy + 20 + bob, ox + 21, oy + 22 + bob], fill=BELT)
                d.rectangle([ox + 15, oy + 20 + bob, ox + 16, oy + 22 + bob], fill=GOLD)
                # Explorer orange scarf
                d.rectangle([ox + 10, oy + 14 + bob, ox + 21, oy + 16 + bob], fill=SCARF, outline=OL)
                d.line([ox + 11, oy + 15 + bob, ox + 20, oy + 15 + bob], fill=SCARF_HI)

                # Head
                d.rectangle([ox + 9, oy + 6 + bob, ox + 22, oy + 15 + bob], fill=SKIN if row == 0 else HAIR, outline=OL)
                if row == 0:
                    d.rectangle([ox + 10, oy + 7 + bob, ox + 21, oy + 9 + bob], fill=HAIR)
                    d.line([ox + 10, oy + 14 + bob, ox + 21, oy + 14 + bob], fill=SKIN_SH)
                    # Eyes + crisp white highlights
                    d.rectangle([ox + 11, oy + 10 + bob, ox + 13, oy + 12 + bob], fill=EYE)
                    d.rectangle([ox + 18, oy + 10 + bob, ox + 20, oy + 12 + bob], fill=EYE)
                    d.point((ox + 11, oy + 10 + bob), fill=(255, 255, 255, 255))
                    d.point((ox + 18, oy + 10 + bob), fill=(255, 255, 255, 255))
                else:
                    # Back quiver strap on Up row
                    d.line([ox + 11, oy + 16 + bob, ox + 20, oy + 22 + bob], fill=BELT)
                    d.rectangle([ox + 19, oy + 12 + bob, ox + 22, oy + 16 + bob], fill=GOLD, outline=OL)

                # Forest Ranger Hat with golden feather/emblem
                d.rectangle([ox + 7, oy + 3 + bob, ox + 24, oy + 8 + bob], fill=HAT_MID, outline=OL)
                d.line([ox + 8, oy + 4 + bob, ox + 23, oy + 4 + bob], fill=HAT_HI)
                d.line([ox + 8, oy + 7 + bob, ox + 23, oy + 7 + bob], fill=HAT_DARK)
                d.rectangle([ox + 20, oy + 4 + bob, ox + 22, oy + 6 + bob], fill=GOLD)
            else:
                # Side profile (2=Right, 3=Left)
                flip = (row == 3)
                def sx(x: int) -> int:
                    return ox + (31 - x) if flip else ox + x

                def srect(x0: int, y0: int, x1: int, y1: int, fill, outline=None) -> None:
                    a, b = sx(x0), sx(x1)
                    d.rectangle([min(a, b), oy + y0, max(a, b), oy + y1], fill=fill, outline=outline)

                srect(12 + step_l, 23, 18 + step_l, 28, BOOT, OL)
                srect(11, 15 + bob, 20, 24 + bob, TUNIC, OL)
                srect(13, 16 + bob, 19, 22 + bob, TUNIC_HI)
                srect(12, 20 + bob, 19, 22 + bob, BELT)
                srect(11, 14 + bob, 20, 16 + bob, SCARF, OL)
                srect(10, 6 + bob, 21, 15 + bob, SKIN, OL)
                srect(10, 7 + bob, 15, 13 + bob, HAIR)
                srect(17, 10 + bob, 19, 12 + bob, EYE)
                d.point((sx(18), oy + 10 + bob), fill=(255, 255, 255, 255))
                srect(8, 3 + bob, 23, 8 + bob, HAT_MID, OL)
                srect(9, 4 + bob, 22, 4 + bob, HAT_HI)
                srect(19, 4 + bob, 21, 6 + bob, GOLD)

    save_img(im, "assets/characters/npc/npc_nomad_merchant.png")


if __name__ == "__main__":
    make_wilds_tileset()
    make_wild_charger()
    make_nomad_merchant()
    print("[WildsArt] All Untidar Wilds assets generated successfully!")
