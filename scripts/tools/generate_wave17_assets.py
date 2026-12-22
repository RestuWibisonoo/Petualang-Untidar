#!/usr/bin/env python3
"""
Wave 17 Pixel-Art Asset Generator — Endless Spire, Valkyrie Sovereign MVP, 3 AI Mercenaries & Legendary Gear
Pure fantasy RPG pixel-art (TEXTURE_FILTER_NEAREST crisp, zero anti-aliasing).
"""
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TILES_DIR = os.path.join(ROOT, "assets", "tilesets")
ENEMY_DIR = os.path.join(ROOT, "assets", "enemies", "ro")
MERC_DIR = os.path.join(ROOT, "assets", "mercenaries")
ITEM_DIR = os.path.join(ROOT, "assets", "items")
EQUIP_DIR = os.path.join(ROOT, "assets", "characters", "equipment")

T = (0, 0, 0, 0)
OUT = (20, 18, 30, 255)


def save_img(img: Image.Image, path: str) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path, "PNG")


# ==============================================================================
# 1. ENDLESS SPIRE TILESET (128x32 = 8x2 16x16 tiles, Row 0 walkable, Row 1 solid)
# ==============================================================================
def gen_endless_tower_tileset() -> Image.Image:
    im = Image.new("RGBA", (128, 32), T)
    d = ImageDraw.Draw(im)

    # Row 0: Walkable celestial marble, rune floor, carpets & crystal bridge
    marble = (208, 214, 232, 255)
    marble_sh = (176, 184, 208, 255)
    marble_hi = (234, 238, 248, 255)
    gold = (242, 198, 72, 255)
    royal = (68, 92, 168, 255)
    royal_hi = (106, 140, 224, 255)
    crys = (118, 212, 248, 255)

    for col in range(8):
        ox = col * 16
        if col == 0:  # Sky marble
            d.rectangle([ox, 0, ox + 15, 15], fill=marble)
            d.rectangle([ox, 0, ox + 15, 15], outline=marble_sh)
            d.line([(ox + 1, 1), (ox + 14, 1)], fill=marble_hi)
            d.point((ox + 5, 7), fill=marble_sh)
            d.point((ox + 11, 11), fill=marble_sh)
        elif col == 1:  # Gold rune marble
            d.rectangle([ox, 0, ox + 15, 15], fill=marble, outline=marble_sh)
            d.rectangle([ox + 3, 3, ox + 12, 12], outline=gold)
            d.point((ox + 7, 7), fill=gold)
            d.point((ox + 8, 8), fill=gold)
        elif col == 2:  # Royal blue carpet
            d.rectangle([ox, 0, ox + 15, 15], fill=royal)
            d.line([(ox, 1), (ox + 15, 1)], fill=gold)
            d.line([(ox, 14), (ox + 15, 14)], fill=gold)
            d.rectangle([ox + 5, 5, ox + 10, 10], outline=royal_hi)
        elif col == 3:  # Crystal bridge
            d.rectangle([ox, 0, ox + 15, 15], fill=(82, 168, 224, 255))
            d.rectangle([ox + 1, 1, ox + 14, 14], outline=crys)
            d.line([(ox + 3, 3), (ox + 12, 12)], fill=(214, 246, 255, 255))
        elif col == 4:  # Slate marble alt
            d.rectangle([ox, 0, ox + 15, 15], fill=(184, 192, 214, 255), outline=(146, 156, 182, 255))
            d.line([(ox + 2, 8), (ox + 13, 8)], fill=marble)
        elif col == 5:  # Starry floor
            d.rectangle([ox, 0, ox + 15, 15], fill=(166, 176, 206, 255), outline=marble_sh)
            d.point((ox + 4, 4), fill=gold)
            d.point((ox + 11, 10), fill=(255, 244, 182, 255))
        elif col == 6:  # Gold arena trim
            d.rectangle([ox, 0, ox + 15, 15], fill=marble_sh)
            d.rectangle([ox + 1, 1, ox + 14, 14], fill=marble, outline=gold)
        else:  # Sanctum mosaic
            d.rectangle([ox, 0, ox + 15, 15], fill=marble_hi, outline=gold)
            d.polygon([(ox + 8, 2), (ox + 13, 8), (ox + 8, 13), (ox + 2, 8)], fill=royal_hi, outline=gold)

    # Row 1: Solid outer walls, pillars, sky void chasm
    wall_top = (76, 86, 122, 255)
    wall_face = (46, 54, 84, 255)
    wall_hi = (128, 142, 184, 255)
    void_bg = (16, 20, 42, 255)

    for col in range(8):
        ox = col * 16
        oy = 16
        if col == 0:  # Celestial night void
            d.rectangle([ox, oy, ox + 15, oy + 15], fill=void_bg)
            d.point((ox + 3, oy + 4), fill=(186, 214, 255, 255))
            d.point((ox + 11, oy + 10), fill=(255, 232, 132, 255))
            d.point((ox + 8, oy + 3), fill=(134, 162, 236, 255))
        elif col == 1:  # Solid spire wall
            d.rectangle([ox, oy, ox + 15, oy + 15], fill=wall_face, outline=OUT)
            d.rectangle([ox + 1, oy + 1, ox + 14, oy + 7], fill=wall_top)
            d.line([(ox + 1, oy + 1), (ox + 14, oy + 1)], fill=wall_hi)
            d.line([(ox + 1, oy + 8), (ox + 14, oy + 8)], fill=gold)
        elif col == 2:  # Ancient marble pillar block
            d.rectangle([ox, oy, ox + 15, oy + 15], fill=wall_face, outline=OUT)
            d.rectangle([ox + 2, oy + 1, ox + 13, oy + 14], fill=marble_sh, outline=OUT)
            d.rectangle([ox + 4, oy + 2, ox + 11, oy + 13], fill=marble)
            d.line([(ox + 2, oy + 3), (ox + 13, oy + 3)], fill=gold)
            d.line([(ox + 2, oy + 12), (ox + 13, oy + 12)], fill=gold)
        elif col == 3:  # Gold ornate wall
            d.rectangle([ox, oy, ox + 15, oy + 15], fill=wall_face, outline=OUT)
            d.rectangle([ox + 2, oy + 2, ox + 13, oy + 13], fill=royal, outline=gold)
            d.point((ox + 8, oy + 8), fill=gold)
        else:  # Solid crystal/rune battlement
            d.rectangle([ox, oy, ox + 15, oy + 15], fill=wall_top, outline=OUT)
            d.rectangle([ox + 3, oy + 3, ox + 12, oy + 12], fill=(64, 128, 186, 255), outline=crys)
    return im


# ==============================================================================
# 2. VALKYRIE SOVEREIGN [MVP] (192x48 = 4x 48x48 pixel-crisp!)
# ==============================================================================
def gen_valkyrie_lord_mvp() -> Image.Image:
    im = Image.new("RGBA", (192, 48), T)
    d = ImageDraw.Draw(im)
    gold = (248, 206, 72, 255)
    gold_hi = (255, 246, 178, 255)
    wing = (242, 248, 255, 255)
    wing_sh = (164, 198, 242, 255)
    armor = (214, 224, 242, 255)
    royal = (76, 108, 204, 255)
    skin = (255, 224, 196, 255)
    cyan = (96, 232, 255, 255)
    bob = [0, -2, -3, -1]
    wing_flap = [0, -3, -5, -2]

    for f in range(4):
        ox = f * 48
        dy = bob[f]
        wf = wing_flap[f]

        # Radiant twin feathered wings
        d.polygon([(ox + 18, 22 + dy), (ox + 3, 10 + dy + wf), (ox + 5, 22 + dy), (ox + 9, 30 + dy)], fill=wing, outline=OUT)
        d.polygon([(ox + 30, 22 + dy), (ox + 45, 10 + dy + wf), (ox + 43, 22 + dy), (ox + 39, 30 + dy)], fill=wing, outline=OUT)
        d.line([(ox + 7, 16 + dy + wf), (ox + 16, 23 + dy)], fill=wing_sh, width=2)
        d.line([(ox + 41, 16 + dy + wf), (ox + 32, 23 + dy)], fill=wing_sh, width=2)

        # Halo ring
        d.ellipse([ox + 18, 3 + dy, ox + 30, 8 + dy], outline=gold_hi, width=1)

        # Cape & armored dress
        d.polygon([(ox + 17, 20 + dy), (ox + 31, 20 + dy), (ox + 35, 42 + dy), (ox + 13, 42 + dy)], fill=royal, outline=OUT)
        d.rectangle([ox + 18, 19 + dy, ox + 30, 31 + dy], fill=armor, outline=OUT)
        d.line([(ox + 24, 20 + dy), (ox + 24, 41 + dy)], fill=gold, width=2)
        d.line([(ox + 14, 40 + dy), (ox + 34, 40 + dy)], fill=gold, width=2)

        # Head + winged Valkyrie helm
        d.ellipse([ox + 19, 10 + dy, ox + 29, 19 + dy], fill=skin, outline=OUT)
        d.rectangle([ox + 18, 8 + dy, ox + 30, 12 + dy], fill=gold, outline=OUT)
        d.polygon([(ox + 18, 10 + dy), (ox + 13, 5 + dy), (ox + 16, 12 + dy)], fill=wing, outline=OUT)
        d.polygon([(ox + 30, 10 + dy), (ox + 35, 5 + dy), (ox + 32, 12 + dy)], fill=wing, outline=OUT)
        d.point((ox + 22, 14 + dy), fill=cyan)
        d.point((ox + 26, 14 + dy), fill=cyan)

        # Radiant Celestial Spear in right hand
        d.line([(ox + 36, 7 + dy), (ox + 36, 43 + dy)], fill=gold, width=2)
        d.polygon([(ox + 36, 2 + dy), (ox + 33, 9 + dy), (ox + 39, 9 + dy)], fill=cyan, outline=OUT)
        d.point((ox + 36, 5 + dy), fill=(255, 255, 255, 255))
    return im


# ==============================================================================
# 3. THREE AI MERCENARY 128x32 (4x 32x32) SPRITESHEETS
# ==============================================================================
def gen_merc_sheet(role: str) -> Image.Image:
    im = Image.new("RGBA", (128, 32), T)
    d = ImageDraw.Draw(im)
    skin = (252, 218, 186, 255)
    step = [0, -1, 0, -1]
    leg = [0, 1, 0, -1]

    for f in range(4):
        ox = f * 32
        dy = step[f]
        lo = leg[f]
        if role == "vanguard":
            body, trim, hair = (156, 174, 202, 255), (242, 198, 72, 255), (72, 86, 118, 255)
            # Legs
            d.rectangle([ox + 12, 23, ox + 14, 27 + lo], fill=hair, outline=OUT)
            d.rectangle([ox + 17, 23, ox + 19, 27 - lo], fill=hair, outline=OUT)
            # Plate armor
            d.rectangle([ox + 10, 14 + dy, ox + 21, 23 + dy], fill=body, outline=OUT)
            d.line([(ox + 11, 22 + dy), (ox + 20, 22 + dy)], fill=trim)
            # Helmet head
            d.rectangle([ox + 11, 6 + dy, ox + 20, 14 + dy], fill=body, outline=OUT)
            d.rectangle([ox + 13, 10 + dy, ox + 18, 12 + dy], fill=skin)
            d.rectangle([ox + 14, 4 + dy, ox + 17, 6 + dy], fill=(214, 56, 56, 255), outline=OUT)
            # Kite shield (left) & sword (right)
            d.polygon([(ox + 6, 14 + dy), (ox + 11, 14 + dy), (ox + 11, 21 + dy), (ox + 8, 24 + dy), (ox + 6, 21 + dy)], fill=(64, 112, 198, 255), outline=OUT)
            d.point((ox + 8, 18 + dy), fill=trim)
            d.line([(ox + 23, 10 + dy), (ox + 23, 21 + dy)], fill=(234, 242, 255, 255), width=2)
            d.line([(ox + 21, 18 + dy), (ox + 25, 18 + dy)], fill=trim)
        elif role == "archer":
            body, trim, hair = (62, 152, 92, 255), (236, 202, 94, 255), (238, 198, 92, 255)
            d.rectangle([ox + 12, 23, ox + 14, 27 + lo], fill=(96, 68, 44, 255), outline=OUT)
            d.rectangle([ox + 17, 23, ox + 19, 27 - lo], fill=(96, 68, 44, 255), outline=OUT)
            d.rectangle([ox + 10, 14 + dy, ox + 21, 23 + dy], fill=body, outline=OUT)
            d.line([(ox + 11, 22 + dy), (ox + 20, 22 + dy)], fill=trim)
            # Hood + face
            d.ellipse([ox + 11, 6 + dy, ox + 20, 14 + dy], fill=skin, outline=OUT)
            d.rectangle([ox + 10, 5 + dy, ox + 21, 9 + dy], fill=body, outline=OUT)
            d.point((ox + 13, 11 + dy), fill=OUT)
            d.point((ox + 18, 11 + dy), fill=OUT)
            d.point((ox + 11, 11 + dy), fill=hair)
            d.point((ox + 20, 11 + dy), fill=hair)
            # Wind bow held right
            d.arc([ox + 20, 11 + dy, ox + 27, 23 + dy], start=260, end=100, fill=(176, 122, 62, 255), width=2)
            d.line([(ox + 22, 12 + dy), (ox + 22, 22 + dy)], fill=(230, 246, 255, 255))
        else:  # cleric
            body, trim, hair = (238, 242, 252, 255), (248, 204, 76, 255), (122, 168, 244, 255)
            d.rectangle([ox + 11, 14 + dy, ox + 20, 26 + dy], fill=body, outline=OUT)
            d.line([(ox + 15, 15 + dy), (ox + 15, 25 + dy)], fill=(86, 134, 224, 255), width=2)
            d.line([(ox + 12, 25 + dy), (ox + 19, 25 + dy)], fill=trim)
            d.ellipse([ox + 11, 6 + dy, ox + 20, 14 + dy], fill=skin, outline=OUT)
            d.rectangle([ox + 11, 5 + dy, ox + 20, 8 + dy], fill=hair, outline=OUT)
            d.line([(ox + 12, 6 + dy), (ox + 19, 6 + dy)], fill=trim)
            d.point((ox + 13, 11 + dy), fill=OUT)
            d.point((ox + 18, 11 + dy), fill=OUT)
            # Holy staff
            d.line([(ox + 23, 8 + dy), (ox + 23, 25 + dy)], fill=(186, 138, 66, 255), width=2)
            d.ellipse([ox + 21, 5 + dy, ox + 25, 9 + dy], fill=(255, 238, 126, 255), outline=OUT)
    return im


# ==============================================================================
# 4. ICONS & LEGENDARY AETHERBLADE 128x128 SHEET
# ==============================================================================
def gen_contract_icon(seal_col: tuple) -> Image.Image:
    im = Image.new("RGBA", (16, 16), T)
    d = ImageDraw.Draw(im)
    d.rectangle([3, 2, 12, 13], fill=(242, 224, 178, 255), outline=OUT)
    d.rectangle([2, 2, 13, 4], fill=(214, 186, 126, 255), outline=OUT)
    d.rectangle([2, 12, 13, 14], fill=(214, 186, 126, 255), outline=OUT)
    d.line([(5, 6), (10, 6)], fill=(124, 96, 64, 255))
    d.line([(5, 8), (9, 8)], fill=(124, 96, 64, 255))
    d.ellipse([8, 8, 13, 13], fill=seal_col, outline=OUT)
    d.point((10, 10), fill=(255, 248, 210, 255))
    return im


def gen_valkyrie_card_icon() -> Image.Image:
    im = Image.new("RGBA", (16, 16), T)
    d = ImageDraw.Draw(im)
    d.rectangle([2, 1, 13, 14], fill=(248, 206, 72, 255), outline=OUT)
    d.rectangle([4, 3, 11, 12], fill=(64, 88, 178, 255), outline=(255, 244, 178, 255))
    d.polygon([(8, 4), (5, 8), (8, 11), (11, 8)], fill=(242, 250, 255, 255))
    d.point((8, 7), fill=(96, 232, 255, 255))
    return im


def gen_valkyrie_wings_icon() -> Image.Image:
    im = Image.new("RGBA", (16, 16), T)
    d = ImageDraw.Draw(im)
    d.polygon([(7, 9), (1, 3), (2, 10), (5, 13)], fill=(244, 250, 255, 255), outline=OUT)
    d.polygon([(8, 9), (14, 3), (13, 10), (10, 13)], fill=(244, 250, 255, 255), outline=OUT)
    d.ellipse([6, 6, 9, 10], fill=(248, 206, 72, 255), outline=OUT)
    d.point((7, 8), fill=(96, 232, 255, 255))
    return im


def gen_aetherblade_icon() -> Image.Image:
    im = Image.new("RGBA", (16, 16), T)
    d = ImageDraw.Draw(im)
    d.polygon([(12, 1), (15, 1), (15, 4), (7, 12), (4, 9)], fill=(96, 214, 255, 255), outline=OUT)
    d.line([(13, 2), (6, 9)], fill=(238, 252, 255, 255))
    d.line([(2, 9), (7, 14)], fill=(248, 206, 72, 255), width=2)
    d.line([(2, 14), (5, 11)], fill=(248, 206, 72, 255), width=2)
    d.point((5, 11), fill=(255, 248, 196, 255))
    return im


def gen_aetherblade_sheet() -> Image.Image:
    im = Image.new("RGBA", (128, 128), T)
    d = ImageDraw.Draw(im)
    blade = (96, 214, 255, 255)
    edge = (238, 252, 255, 255)
    hilt = (248, 206, 72, 255)
    gem = (255, 244, 170, 255)
    down_y = [18, 18, 18, 16]
    up_y = [9, 7, 9, 9]
    right_x = [16, 18, 16, 14]
    left_x = [14, 12, 14, 16]
    for col in range(4):
        ox = col * 32
        hy = down_y[col]
        d.rectangle([ox + 7, hy + 1, ox + 10, hy + 11], fill=blade, outline=OUT)
        d.line([(ox + 8, hy + 2), (ox + 8, hy + 10)], fill=edge)
        d.rectangle([ox + 5, hy, ox + 11, hy + 1], fill=hilt, outline=OUT)
        d.point((ox + 8, hy), fill=gem)

        hy1 = 32 + up_y[col]
        d.rectangle([ox + 22, hy1 - 1, ox + 25, hy1 + 9], fill=blade, outline=OUT)
        d.line([(ox + 23, hy1), (ox + 23, hy1 + 8)], fill=edge)
        d.rectangle([ox + 20, hy1 + 8, ox + 26, hy1 + 9], fill=hilt, outline=OUT)
        d.point((ox + 23, hy1 + 8), fill=gem)

        hx2 = ox + right_x[col]
        oy2 = 64 + (16 if col % 2 == 0 else 15)
        d.rectangle([hx2 + 1, oy2 + 1, hx2 + 12, oy2 + 4], fill=blade, outline=OUT)
        d.line([(hx2 + 2, oy2 + 2), (hx2 + 11, oy2 + 2)], fill=edge)
        d.rectangle([hx2, oy2, hx2 + 2, oy2 + 4], fill=hilt, outline=OUT)
        d.point((hx2 + 1, oy2 + 2), fill=gem)

        hx3 = ox + left_x[col]
        oy3 = 96 + (16 if col % 2 == 0 else 15)
        d.rectangle([hx3 - 12, oy3 + 1, hx3 - 1, oy3 + 4], fill=blade, outline=OUT)
        d.line([(hx3 - 11, oy3 + 2), (hx3 - 2, oy3 + 2)], fill=edge)
        d.rectangle([hx3 - 2, oy3, hx3, oy3 + 4], fill=hilt, outline=OUT)
        d.point((hx3 - 1, oy3 + 2), fill=gem)
    return im


def main() -> None:
    save_img(gen_endless_tower_tileset(), f"{TILES_DIR}/endless_tower_tileset.png")
    save_img(gen_valkyrie_lord_mvp(), f"{ENEMY_DIR}/valkyrie_lord_mvp.png")
    save_img(gen_merc_sheet("vanguard"), f"{MERC_DIR}/merc_vanguard.png")
    save_img(gen_merc_sheet("archer"), f"{MERC_DIR}/merc_archer.png")
    save_img(gen_merc_sheet("cleric"), f"{MERC_DIR}/merc_cleric.png")

    save_img(gen_contract_icon((72, 134, 224, 255)), f"{ITEM_DIR}/contract_vanguard.png")
    save_img(gen_contract_icon((68, 198, 108, 255)), f"{ITEM_DIR}/contract_archer.png")
    save_img(gen_contract_icon((248, 206, 72, 255)), f"{ITEM_DIR}/contract_cleric.png")
    save_img(gen_valkyrie_card_icon(), f"{ITEM_DIR}/card_valkyrie_lord_mvp.png")
    save_img(gen_valkyrie_wings_icon(), f"{ITEM_DIR}/aether_valkyrie_wings.png")
    save_img(gen_aetherblade_icon(), f"{ITEM_DIR}/aetherblade.png")
    save_img(gen_aetherblade_sheet(), f"{EQUIP_DIR}/aetherblade_sheet.png")
    print("Wave 17 assets generated: tower tileset + Valkyrie MVP + 3 mercenaries + 6 icons + Aetherblade sheet.")


if __name__ == "__main__":
    main()
