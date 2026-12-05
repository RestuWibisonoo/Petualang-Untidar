#!/usr/bin/env python3
"""
generate_forge_assets.py
Generates pixel-crisp 16x16 item/equipment icons, 38x28 blacksmith anvil prop,
and 128x128 (4x4) NPC spritesheet for Mas Bima (Bengkel Fakultas Teknik UNTIDAR).
"""

import os
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))


def save_img(im: Image.Image, rel_path: str) -> None:
    out = os.path.join(ROOT, rel_path)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    im.save(out)
    print(f"[ForgeArt] Saved {rel_path} ({im.width}x{im.height})")


def make_wild_fang() -> None:
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Curved sharp ivory boar fang with crimson root band
    pts = [(3, 13), (5, 7), (9, 3), (13, 2), (11, 7), (8, 12), (5, 14)]
    d.polygon(pts, fill=(246, 238, 214, 255), outline=(44, 28, 22, 255))
    d.line([(6, 11), (9, 6), (12, 3)], fill=(255, 252, 240, 255))
    d.line([(4, 12), (6, 13)], fill=(198, 72, 54, 255), width=2)
    save_img(im, "assets/items/wild_fang.png")


def make_crystal_core() -> None:
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Outer violet-cyan energy aura
    d.ellipse([2, 2, 13, 13], fill=(92, 184, 255, 72))
    # Faceted glowing arcane crystal diamond
    d.polygon([(8, 1), (13, 6), (11, 13), (8, 15), (5, 13), (3, 6)],
              fill=(72, 206, 255, 255), outline=(24, 34, 72, 255))
    d.polygon([(8, 2), (11, 6), (8, 12), (5, 6)], fill=(156, 238, 255, 255))
    d.polygon([(8, 4), (10, 6), (8, 9), (6, 6)], fill=(240, 252, 255, 255))
    d.point((11, 10), fill=(166, 102, 255, 255))
    save_img(im, "assets/items/crystal_core.png")


def make_crystal_tidar_blade() -> None:
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Gleaming diagonal azure-crystal greatsword with golden UNTIDAR crossguard
    d.line([(14, 1), (5, 10)], fill=(26, 38, 78, 255), width=5)
    d.line([(14, 1), (6, 9)], fill=(78, 212, 255, 255), width=3)
    d.line([(13, 2), (7, 8)], fill=(214, 248, 255, 255), width=1)
    # Golden ornate crossguard
    d.line([(3, 7), (8, 12)], fill=(58, 36, 14, 255), width=3)
    d.line([(4, 8), (7, 11)], fill=(248, 202, 54, 255), width=2)
    # Grip + sapphire pommel
    d.line([(5, 10), (2, 13)], fill=(96, 56, 32, 255), width=2)
    d.rectangle([1, 13, 3, 15], fill=(248, 202, 54, 255), outline=(44, 28, 16, 255))
    d.point((2, 14), fill=(96, 226, 255, 255))
    save_img(im, "assets/items/crystal_tidar_blade.png")


def make_hunter_ring() -> None:
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Gold explorer ring band
    d.ellipse([3, 4, 12, 13], outline=(56, 34, 14, 255), width=3)
    d.ellipse([4, 5, 11, 12], outline=(244, 194, 52, 255), width=2)
    # Glowing emerald hunter gem bezel on top
    d.rectangle([6, 2, 9, 6], fill=(42, 212, 122, 255), outline=(22, 56, 36, 255))
    d.point((7, 3), fill=(192, 255, 214, 255))
    save_img(im, "assets/items/hunter_ring.png")


def make_prop_anvil() -> None:
    """38x28 crisp blacksmith anvil + glowing ember forge brazier + hammer rack for Fakultas Teknik."""
    im = Image.new("RGBA", (38, 28), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Ground shadow
    d.ellipse([2, 21, 35, 27], fill=(14, 16, 24, 120))

    # Left: Compact glowing stone-iron ember brazier (x: 3..15)
    d.rectangle([3, 12, 15, 23], fill=(74, 78, 90, 255), outline=(26, 28, 36, 255))
    d.line([4, 13, 14, 13], fill=(116, 122, 138, 255))
    d.rectangle([5, 16, 13, 21], fill=(48, 52, 62, 255))
    # Glowing coals + orange-gold forge flame!
    d.rectangle([5, 9, 13, 13], fill=(224, 72, 26, 255), outline=(58, 22, 16, 255))
    d.polygon([(6, 11), (9, 5), (12, 11)], fill=(255, 154, 34, 255))
    d.polygon([(8, 11), (9, 7), (11, 11)], fill=(255, 236, 122, 255))

    # Right: Heavy steel blacksmith anvil on oak stump (x: 18..35)
    # Oak stump base
    d.rectangle([21, 17, 31, 24], fill=(112, 68, 38, 255), outline=(36, 20, 14, 255))
    d.line([23, 18, 23, 23], fill=(146, 94, 54, 255))
    d.line([28, 18, 28, 23], fill=(82, 48, 26, 255))
    # Steel anvil waist & horn
    d.rectangle([22, 13, 30, 17], fill=(78, 84, 98, 255), outline=(24, 26, 34, 255))
    d.polygon([(17, 10), (22, 9), (33, 9), (35, 11), (32, 14), (21, 14)],
              fill=(102, 110, 128, 255), outline=(24, 26, 34, 255))
    d.line([20, 10, 32, 10], fill=(172, 182, 204, 255))
    # Forging hammer resting on top of anvil!
    d.line([(24, 9), (30, 6)], fill=(148, 92, 48, 255), width=2)
    d.rectangle([29, 4, 33, 8], fill=(154, 164, 184, 255), outline=(30, 34, 44, 255))

    save_img(im, "assets/objects/campus/prop_anvil.png")


def make_blacksmith_npc() -> None:
    """128x128 (4x4, 32x32/cell) chibi NPC spritesheet for Mas Bima (Bengkel FT)."""
    im = Image.new("RGBA", (128, 128), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)

    OL = (26, 22, 24, 255)
    SKIN = (232, 182, 140, 255)
    SKIN_SH = (204, 152, 112, 255)
    HAIR = (38, 32, 34, 255)
    BAND = (224, 86, 36, 255)  # FT workshop orange-red headband!
    BAND_HI = (255, 168, 72, 255)
    SHIRT = (44, 78, 136, 255)  # Teknik navy-blue work shirt
    APRON = (104, 62, 36, 255)  # Heavy leather blacksmith apron
    APRON_HI = (142, 88, 52, 255)
    GOLD = (244, 196, 56, 255)
    BOOT = (54, 42, 36, 255)
    STEEL = (176, 186, 204, 255)
    EYE = (24, 26, 40, 255)

    for row in range(4):
        for col in range(4):
            ox = col * 32
            oy = row * 32
            bob = -1 if col in (1, 3) else 0
            step_l = -1 if col == 1 else (1 if col == 3 else 0)
            step_r = -step_l

            d.ellipse([ox + 8, oy + 26, ox + 23, oy + 30], fill=(16, 18, 24, 110))

            if row in (0, 1):
                d.rectangle([ox + 10, oy + 23 + step_l, ox + 14, oy + 28 + step_l], fill=BOOT, outline=OL)
                d.rectangle([ox + 17, oy + 23 + step_r, ox + 21, oy + 28 + step_r], fill=BOOT, outline=OL)
                # Shirt + leather apron
                d.rectangle([ox + 9, oy + 15 + bob, ox + 22, oy + 24 + bob], fill=SHIRT, outline=OL)
                if row == 0:
                    d.rectangle([ox + 11, oy + 16 + bob, ox + 20, oy + 24 + bob], fill=APRON, outline=OL)
                    d.rectangle([ox + 12, oy + 17 + bob, ox + 19, oy + 21 + bob], fill=APRON_HI)
                    d.rectangle([ox + 14, oy + 19 + bob, ox + 17, oy + 21 + bob], fill=GOLD)
                # Arms + forging hammer in right hand!
                d.rectangle([ox + 7, oy + 16 + bob, ox + 9, oy + 21 + bob], fill=SHIRT, outline=OL)
                d.rectangle([ox + 22, oy + 16 + bob, ox + 24, oy + 21 + bob], fill=SHIRT, outline=OL)
                d.point((ox + 8, oy + 21 + bob), fill=SKIN)
                d.point((ox + 23, oy + 21 + bob), fill=SKIN)
                if row == 0:
                    d.line([ox + 24, oy + 21 + bob, ox + 26, oy + 16 + bob], fill=APRON, width=2)
                    d.rectangle([ox + 24, oy + 14 + bob, ox + 28, oy + 17 + bob], fill=STEEL, outline=OL)
                # Head + hair + workshop headband
                d.rectangle([ox + 9, oy + 5 + bob, ox + 22, oy + 15 + bob], fill=SKIN if row == 0 else HAIR, outline=OL)
                d.rectangle([ox + 9, oy + 4 + bob, ox + 22, oy + 8 + bob], fill=HAIR, outline=OL)
                d.rectangle([ox + 9, oy + 7 + bob, ox + 22, oy + 9 + bob], fill=BAND, outline=OL)
                d.line([ox + 10, oy + 8 + bob, ox + 21, oy + 8 + bob], fill=BAND_HI)
                if row == 0:
                    d.line([ox + 10, oy + 14 + bob, ox + 21, oy + 14 + bob], fill=SKIN_SH)
                    d.rectangle([ox + 11, oy + 10 + bob, ox + 13, oy + 12 + bob], fill=EYE)
                    d.rectangle([ox + 18, oy + 10 + bob, ox + 20, oy + 12 + bob], fill=EYE)
                    d.point((ox + 11, oy + 10 + bob), fill=(255, 255, 255, 255))
                    d.point((ox + 18, oy + 10 + bob), fill=(255, 255, 255, 255))
            else:
                flip = (row == 3)
                def sx(x: int) -> int:
                    return ox + (31 - x) if flip else ox + x
                def srect(x0: int, y0: int, x1: int, y1: int, fill, outline=None) -> None:
                    a, b = sx(x0), sx(x1)
                    d.rectangle([min(a, b), oy + y0, max(a, b), oy + y1], fill=fill, outline=outline)

                srect(12 + step_l, 23, 18 + step_l, 28, BOOT, OL)
                srect(11, 15 + bob, 20, 24 + bob, SHIRT, OL)
                srect(14, 16 + bob, 20, 24 + bob, APRON, OL)
                srect(10, 5 + bob, 21, 15 + bob, SKIN, OL)
                srect(10, 4 + bob, 21, 8 + bob, HAIR, OL)
                srect(10, 7 + bob, 14, 13 + bob, HAIR)
                srect(10, 7 + bob, 21, 9 + bob, BAND, OL)
                srect(17, 10 + bob, 19, 12 + bob, EYE)
                d.point((sx(18), oy + 10 + bob), fill=(255, 255, 255, 255))

    save_img(im, "assets/characters/npc/npc_blacksmith_ft.png")


if __name__ == "__main__":
    make_wild_fang()
    make_crystal_core()
    make_crystal_tidar_blade()
    make_hunter_ring()
    make_prop_anvil()
    make_blacksmith_npc()
    print("[ForgeArt] All Forge & Fakultas Teknik assets generated successfully!")
