#!/usr/bin/env python3
"""
Wave 15 Pixel-Art Asset Generator — Gear-Driven Archetypes (Bow, Greatsword, 4 Armor Sets & 3 Accessories)
Generates crisp 16x16 item icons and 128x128 (4x4) modular equipment spritesheets
using pure fantasy RPG aesthetics (zero anti-aliasing, NEAREST pixel-crisp).
"""
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ITEM_DIR = os.path.join(ROOT, "assets", "items")
EQUIP_DIR = os.path.join(ROOT, "assets", "characters", "equipment")

T = (0, 0, 0, 0)
OUT = (20, 18, 30, 255)


def save_img(img: Image.Image, path: str) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path, "PNG")


# ==============================================================================
# 1. MODULAR 128x128 (4x4) EQUIPMENT SPRITESHEETS
# ==============================================================================
def gen_bow_sheet(wood: tuple, highlight: tuple, string_col: tuple, accent: tuple, is_longbow: bool = False) -> Image.Image:
    im = Image.new("RGBA", (128, 128), T)
    d = ImageDraw.Draw(im)
    down_y = [18, 18, 18, 16]
    up_y = [10, 8, 10, 10]
    right_x = [17, 19, 17, 15]
    left_x = [14, 12, 14, 16]
    span = 6 if is_longbow else 5

    for col in range(4):
        ox = col * 32
        # Row 0: DOWN (bow held on left side)
        hy = down_y[col]
        d.line([(ox + 6, hy - span), (ox + 4, hy), (ox + 6, hy + span)], fill=wood, width=2)
        d.point((ox + 5, hy - span), fill=accent)
        d.point((ox + 5, hy + span), fill=accent)
        d.point((ox + 4, hy), fill=highlight)
        d.line([(ox + 7, hy - span + 1), (ox + 7, hy + span - 1)], fill=string_col)

        # Row 1: UP (bow held on right side)
        hy1 = 32 + up_y[col] + 4
        d.line([(ox + 25, hy1 - span), (ox + 27, hy1), (ox + 25, hy1 + span)], fill=wood, width=2)
        d.point((ox + 25, hy1 - span), fill=accent)
        d.point((ox + 25, hy1 + span), fill=accent)
        d.point((ox + 27, hy1), fill=highlight)
        d.line([(ox + 24, hy1 - span + 1), (ox + 24, hy1 + span - 1)], fill=string_col)

        # Row 2: RIGHT
        hx2 = ox + right_x[col]
        oy2 = 64 + (17 if col % 2 == 0 else 16)
        d.line([(hx2 + 2, oy2 - span), (hx2 + 5, oy2), (hx2 + 2, oy2 + span)], fill=wood, width=2)
        d.point((hx2 + 2, oy2 - span), fill=accent)
        d.point((hx2 + 2, oy2 + span), fill=accent)
        d.point((hx2 + 5, oy2), fill=highlight)
        d.line([(hx2 + 1, oy2 - span + 1), (hx2 + 1, oy2 + span - 1)], fill=string_col)

        # Row 3: LEFT
        hx3 = ox + left_x[col]
        oy3 = 96 + (17 if col % 2 == 0 else 16)
        d.line([(hx3 - 2, oy3 - span), (hx3 - 5, oy3), (hx3 - 2, oy3 + span)], fill=wood, width=2)
        d.point((hx3 - 2, oy3 - span), fill=accent)
        d.point((hx3 - 2, oy3 + span), fill=accent)
        d.point((hx3 - 5, oy3), fill=highlight)
        d.line([(hx3 - 1, oy3 - span + 1), (hx3 - 1, oy3 + span - 1)], fill=string_col)
    return im


def gen_greatsword_sheet(blade: tuple, edge: tuple, hilt: tuple, gem: tuple, is_halberd: bool = False) -> Image.Image:
    im = Image.new("RGBA", (128, 128), T)
    d = ImageDraw.Draw(im)
    down_y = [17, 17, 17, 15]
    up_y = [8, 6, 8, 8]
    right_x = [15, 17, 15, 13]
    left_x = [16, 14, 16, 18]
    blen = 12 if is_halberd else 11
    bw = 4

    for col in range(4):
        ox = col * 32
        # Row 0: DOWN
        hy = down_y[col]
        if is_halberd:
            d.rectangle([ox + 7, hy - 2, ox + 8, hy + blen], fill=hilt, outline=OUT)
            d.polygon([(ox + 7, hy + blen - 5), (ox + 12, hy + blen - 3), (ox + 10, hy + blen + 1), (ox + 7, hy + blen)], fill=blade, outline=OUT)
            d.point((ox + 10, hy + blen - 3), fill=edge)
            d.point((ox + 8, hy + blen - 2), fill=gem)
        else:
            d.rectangle([ox + 6, hy + 1, ox + 6 + bw, hy + 1 + blen], fill=blade, outline=OUT)
            d.line([(ox + 8, hy + 2), (ox + 8, hy + blen)], fill=edge)
            d.rectangle([ox + 4, hy, ox + 12, hy + 1], fill=hilt, outline=OUT)
            d.point((ox + 8, hy), fill=gem)

        # Row 1: UP
        hy1 = 32 + up_y[col]
        if is_halberd:
            d.rectangle([ox + 23, hy1, ox + 24, hy1 + blen + 1], fill=hilt, outline=OUT)
            d.polygon([(ox + 24, hy1), (ox + 28, hy1 + 2), (ox + 26, hy1 + 6), (ox + 24, hy1 + 5)], fill=blade, outline=OUT)
            d.point((ox + 26, hy1 + 2), fill=edge)
            d.point((ox + 24, hy1 + 3), fill=gem)
        else:
            d.rectangle([ox + 21, hy1 - 1, ox + 21 + bw, hy1 + blen - 1], fill=blade, outline=OUT)
            d.line([(ox + 23, hy1), (ox + 23, hy1 + blen - 2)], fill=edge)
            d.rectangle([ox + 19, hy1 + blen - 2, ox + 27, hy1 + blen - 1], fill=hilt, outline=OUT)
            d.point((ox + 23, hy1 + blen - 2), fill=gem)

        # Row 2: RIGHT
        hx2 = ox + right_x[col]
        oy2 = 64 + (16 if col % 2 == 0 else 15)
        if is_halberd:
            d.rectangle([hx2, oy2 + 1, hx2 + blen + 2, oy2 + 2], fill=hilt, outline=OUT)
            d.polygon([(hx2 + blen - 2, oy2 - 2), (hx2 + blen + 3, oy2 + 1), (hx2 + blen + 1, oy2 + 5), (hx2 + blen - 3, oy2 + 3)], fill=blade, outline=OUT)
            d.point((hx2 + blen + 1, oy2 + 1), fill=edge)
            d.point((hx2 + blen - 1, oy2 + 2), fill=gem)
        else:
            d.rectangle([hx2 + 1, oy2, hx2 + 2 + blen, oy2 + bw], fill=blade, outline=OUT)
            d.line([(hx2 + 2, oy2 + 2), (hx2 + 1 + blen, oy2 + 2)], fill=edge)
            d.rectangle([hx2, oy2 - 1, hx2 + 2, oy2 + bw + 1], fill=hilt, outline=OUT)
            d.point((hx2 + 1, oy2 + 2), fill=gem)

        # Row 3: LEFT
        hx3 = ox + left_x[col]
        oy3 = 96 + (16 if col % 2 == 0 else 15)
        if is_halberd:
            d.rectangle([hx3 - blen - 2, oy3 + 1, hx3, oy3 + 2], fill=hilt, outline=OUT)
            d.polygon([(hx3 - blen + 2, oy3 - 2), (hx3 - blen - 3, oy3 + 1), (hx3 - blen - 1, oy3 + 5), (hx3 - blen + 3, oy3 + 3)], fill=blade, outline=OUT)
            d.point((hx3 - blen - 1, oy3 + 1), fill=edge)
            d.point((hx3 - blen + 1, oy3 + 2), fill=gem)
        else:
            d.rectangle([hx3 - 2 - blen, oy3, hx3 - 1, oy3 + bw], fill=blade, outline=OUT)
            d.line([(hx3 - 1 - blen, oy3 + 2), (hx3 - 2, oy3 + 2)], fill=edge)
            d.rectangle([hx3 - 2, oy3 - 1, hx3, oy3 + bw + 1], fill=hilt, outline=OUT)
            d.point((hx3 - 1, oy3 + 2), fill=gem)
    return im


def gen_armor_sheet(main_col: tuple, shade_col: tuple, trim_col: tuple, accent_col: tuple) -> Image.Image:
    im = Image.new("RGBA", (128, 128), T)
    d = ImageDraw.Draw(im)
    y_off = [0, -1, 0, -1]
    for col in range(4):
        ox = col * 32
        dy = y_off[col]
        # Row 0: DOWN
        d.rectangle([ox + 9, 15 + dy, ox + 22, 23 + dy], fill=main_col, outline=OUT)
        d.rectangle([ox + 10, 15 + dy, ox + 21, 17 + dy], fill=accent_col)
        d.line([(ox + 10, 22 + dy), (ox + 21, 22 + dy)], fill=trim_col)
        d.line([(ox + 15, 18 + dy), (ox + 15, 22 + dy)], fill=shade_col)
        d.point((ox + 16, 17 + dy), fill=trim_col)
        # Row 1: UP
        d.rectangle([ox + 9, 32 + 15 + dy, ox + 22, 32 + 23 + dy], fill=shade_col, outline=OUT)
        d.rectangle([ox + 10, 32 + 16 + dy, ox + 21, 32 + 22 + dy], fill=main_col)
        d.rectangle([ox + 10, 32 + 15 + dy, ox + 21, 32 + 17 + dy], fill=accent_col)
        d.line([(ox + 10, 32 + 22 + dy), (ox + 21, 32 + 22 + dy)], fill=trim_col)
        # Row 2: RIGHT
        d.rectangle([ox + 11, 64 + 15 + dy, ox + 20, 64 + 23 + dy], fill=main_col, outline=OUT)
        d.rectangle([ox + 11, 64 + 15 + dy, ox + 20, 64 + 17 + dy], fill=accent_col)
        d.line([(ox + 11, 64 + 22 + dy), (ox + 20, 64 + 22 + dy)], fill=trim_col)
        d.rectangle([ox + 10, 64 + 17 + dy, ox + 12, 64 + 22 + dy], fill=shade_col)
        # Row 3: LEFT
        d.rectangle([ox + 11, 96 + 15 + dy, ox + 20, 96 + 23 + dy], fill=main_col, outline=OUT)
        d.rectangle([ox + 11, 96 + 15 + dy, ox + 20, 96 + 17 + dy], fill=accent_col)
        d.line([(ox + 11, 96 + 22 + dy), (ox + 20, 96 + 22 + dy)], fill=trim_col)
        d.rectangle([ox + 19, 96 + 17 + dy, ox + 21, 96 + 22 + dy], fill=shade_col)
    return im


def gen_headgear_sheet(main_col: tuple, shade_col: tuple, trim_col: tuple, style: str) -> Image.Image:
    im = Image.new("RGBA", (128, 128), T)
    d = ImageDraw.Draw(im)
    y_off = [0, -1, 0, -1]
    for col in range(4):
        ox = col * 32
        dy = y_off[col]
        for row in range(4):
            oy = row * 32 + dy
            if style == "hood":
                d.rectangle([ox + 9, oy + 4, ox + 22, oy + 10], fill=main_col, outline=OUT)
                d.line([(ox + 10, oy + 5), (ox + 21, oy + 5)], fill=trim_col)
                d.line([(ox + 10, oy + 9), (ox + 21, oy + 9)], fill=shade_col)
                if row == 1:
                    d.rectangle([ox + 10, oy + 6, ox + 21, oy + 11], fill=main_col)
            elif style == "mask":
                d.rectangle([ox + 10, oy + 5, ox + 21, oy + 8], fill=main_col, outline=OUT)
                d.line([(ox + 11, oy + 6), (ox + 20, oy + 6)], fill=trim_col)
                if row == 0:
                    d.rectangle([ox + 10, oy + 11, ox + 21, oy + 13], fill=shade_col, outline=OUT)
                elif row == 2:
                    d.rectangle([ox + 14, oy + 11, ox + 21, oy + 13], fill=shade_col, outline=OUT)
                elif row == 3:
                    d.rectangle([ox + 10, oy + 11, ox + 17, oy + 13], fill=shade_col, outline=OUT)
            else:  # helm
                d.rectangle([ox + 9, oy + 4, ox + 22, oy + 10], fill=main_col, outline=OUT)
                d.rectangle([ox + 14, oy + 2, ox + 17, oy + 5], fill=trim_col, outline=OUT)
                d.line([(ox + 10, oy + 8), (ox + 21, oy + 8)], fill=shade_col)
                if row == 0:
                    d.point((ox + 15, oy + 6), fill=trim_col)
                    d.point((ox + 16, oy + 6), fill=trim_col)
    return im


# ==============================================================================
# 2. CRISP 16x16 ITEM ICONS
# ==============================================================================
def gen_bow_icon(wood: tuple, highlight: tuple, accent: tuple, arrow_tip: tuple) -> Image.Image:
    im = Image.new("RGBA", (16, 16), T)
    d = ImageDraw.Draw(im)
    d.arc([2, 1, 12, 14], start=250, end=110, fill=OUT, width=3)
    d.arc([3, 2, 11, 13], start=255, end=105, fill=wood, width=2)
    d.point((10, 7), fill=highlight)
    d.point((8, 3), fill=accent)
    d.point((8, 12), fill=accent)
    d.line([(6, 3), (6, 12)], fill=(235, 240, 250, 255))
    d.line([(3, 8), (13, 8)], fill=(224, 198, 132, 255))
    d.polygon([(12, 6), (15, 8), (12, 10)], fill=arrow_tip, outline=OUT)
    return im


def gen_greatsword_icon(blade: tuple, edge: tuple, hilt: tuple, gem: tuple, is_halberd: bool = False) -> Image.Image:
    im = Image.new("RGBA", (16, 16), T)
    d = ImageDraw.Draw(im)
    if is_halberd:
        d.line([(3, 13), (12, 4)], fill=OUT, width=3)
        d.line([(3, 13), (12, 4)], fill=hilt, width=1)
        d.polygon([(9, 2), (14, 2), (14, 8), (10, 9), (8, 5)], fill=blade, outline=OUT)
        d.line([(10, 3), (13, 3)], fill=edge)
        d.point((11, 5), fill=gem)
    else:
        d.polygon([(12, 1), (15, 1), (15, 4), (7, 12), (4, 9)], fill=blade, outline=OUT)
        d.line([(13, 2), (6, 9)], fill=edge)
        d.line([(2, 9), (7, 14)], fill=hilt, width=2)
        d.line([(2, 14), (5, 11)], fill=hilt, width=2)
        d.point((5, 11), fill=gem)
    return im


def gen_head_icon(main_col: tuple, shade_col: tuple, trim_col: tuple, style: str) -> Image.Image:
    im = Image.new("RGBA", (16, 16), T)
    d = ImageDraw.Draw(im)
    if style == "hood":
        d.polygon([(3, 12), (4, 4), (8, 2), (12, 4), (13, 12), (10, 14), (6, 14)], fill=main_col, outline=OUT)
        d.rectangle([5, 6, 10, 11], fill=shade_col)
        d.line([(5, 4), (10, 4)], fill=trim_col)
    elif style == "mask":
        d.rectangle([3, 4, 12, 12], fill=main_col, outline=OUT)
        d.rectangle([4, 6, 11, 8], fill=shade_col)
        d.point((6, 7), fill=trim_col)
        d.point((9, 7), fill=trim_col)
        d.line([(4, 10), (11, 10)], fill=trim_col)
    else:
        d.polygon([(3, 12), (3, 5), (8, 2), (13, 5), (13, 12), (10, 13), (6, 13)], fill=main_col, outline=OUT)
        d.rectangle([7, 1, 8, 4], fill=trim_col, outline=OUT)
        d.rectangle([5, 7, 10, 9], fill=shade_col)
        d.point((7, 8), fill=trim_col)
    return im


def gen_body_icon(main_col: tuple, shade_col: tuple, trim_col: tuple, accent_col: tuple) -> Image.Image:
    im = Image.new("RGBA", (16, 16), T)
    d = ImageDraw.Draw(im)
    d.polygon([(3, 3), (6, 2), (10, 2), (13, 3), (14, 7), (12, 8), (12, 14), (4, 14), (4, 8), (2, 7)], fill=main_col, outline=OUT)
    d.rectangle([5, 3, 10, 5], fill=accent_col)
    d.line([(8, 5), (8, 13)], fill=shade_col)
    d.line([(5, 13), (11, 13)], fill=trim_col)
    d.point((8, 7), fill=trim_col)
    return im


def gen_accessory_icon(kind: str) -> Image.Image:
    im = Image.new("RGBA", (16, 16), T)
    d = ImageDraw.Draw(im)
    if kind == "mana_crystal":
        d.polygon([(8, 1), (12, 6), (8, 14), (4, 6)], fill=(78, 166, 255, 255), outline=OUT)
        d.polygon([(8, 3), (10, 6), (8, 11), (6, 6)], fill=(176, 232, 255, 255))
        d.point((8, 5), fill=(255, 255, 255, 255))
    elif kind == "feather_boots":
        d.polygon([(4, 3), (9, 3), (9, 9), (13, 10), (13, 13), (4, 13)], fill=(86, 168, 92, 255), outline=OUT)
        d.line([(5, 12), (12, 12)], fill=(238, 206, 98, 255))
        d.polygon([(3, 6), (1, 3), (5, 4)], fill=(242, 250, 255, 255), outline=OUT)
        d.polygon([(10, 7), (14, 4), (11, 9)], fill=(242, 250, 255, 255), outline=OUT)
    else:  # berserker_fang_ring
        d.ellipse([3, 4, 12, 13], fill=(224, 168, 56, 255), outline=OUT)
        d.ellipse([5, 6, 10, 11], fill=T, outline=OUT)
        d.polygon([(6, 2), (10, 2), (8, 6)], fill=(232, 62, 62, 255), outline=OUT)
        d.point((8, 3), fill=(255, 212, 164, 255))
    return im


def main() -> None:
    # 4 Weapons (icons + 128x128 sheets)
    save_img(gen_bow_icon((164, 106, 54, 255), (224, 174, 108, 255), (104, 212, 128, 255), (226, 236, 248, 255)), f"{ITEM_DIR}/hunter_shortbow.png")
    save_img(gen_bow_sheet((164, 106, 54, 255), (224, 174, 108, 255), (235, 240, 250, 255), (104, 212, 128, 255), False), f"{EQUIP_DIR}/hunter_shortbow_sheet.png")

    save_img(gen_bow_icon((72, 176, 126, 255), (166, 252, 212, 255), (255, 224, 96, 255), (122, 248, 255, 255)), f"{ITEM_DIR}/windrunner_longbow.png")
    save_img(gen_bow_sheet((72, 176, 126, 255), (166, 252, 212, 255), (230, 250, 255, 255), (255, 224, 96, 255), True), f"{EQUIP_DIR}/windrunner_longbow_sheet.png")

    save_img(gen_greatsword_icon((178, 192, 214, 255), (238, 246, 255, 255), (196, 134, 52, 255), (236, 72, 62, 255), False), f"{ITEM_DIR}/titan_greatsword.png")
    save_img(gen_greatsword_sheet((178, 192, 214, 255), (238, 246, 255, 255), (196, 134, 52, 255), (236, 72, 62, 255), False), f"{EQUIP_DIR}/titan_greatsword_sheet.png")

    save_img(gen_greatsword_icon((232, 98, 66, 255), (255, 214, 132, 255), (144, 112, 76, 255), (255, 232, 84, 255), True), f"{ITEM_DIR}/dragonbone_halberd.png")
    save_img(gen_greatsword_sheet((232, 98, 66, 255), (255, 214, 132, 255), (144, 112, 76, 255), (255, 232, 84, 255), True), f"{EQUIP_DIR}/dragonbone_halberd_sheet.png")

    # 8 Armor Set Pieces (icons + 128x128 sheets)
    # 1. Arcane Set (Sapphire / Violet / Gold)
    save_img(gen_head_icon((72, 92, 186, 255), (44, 54, 122, 255), (246, 208, 86, 255), "hood"), f"{ITEM_DIR}/arcane_hood.png")
    save_img(gen_headgear_sheet((72, 92, 186, 255), (44, 54, 122, 255), (246, 208, 86, 255), "hood"), f"{EQUIP_DIR}/arcane_hood_sheet.png")
    save_img(gen_body_icon((72, 92, 186, 255), (44, 54, 122, 255), (246, 208, 86, 255), (126, 86, 212, 255)), f"{ITEM_DIR}/arcane_robe.png")
    save_img(gen_armor_sheet((72, 92, 186, 255), (44, 54, 122, 255), (246, 208, 86, 255), (126, 86, 212, 255)), f"{EQUIP_DIR}/arcane_robe_sheet.png")

    # 2. Ranger Set (Forest Emerald / Leather / Gold)
    save_img(gen_head_icon((58, 146, 86, 255), (36, 94, 54, 255), (232, 198, 92, 255), "hood"), f"{ITEM_DIR}/ranger_hood.png")
    save_img(gen_headgear_sheet((58, 146, 86, 255), (36, 94, 54, 255), (232, 198, 92, 255), "hood"), f"{EQUIP_DIR}/ranger_hood_sheet.png")
    save_img(gen_body_icon((58, 146, 86, 255), (36, 94, 54, 255), (232, 198, 92, 255), (142, 96, 54, 255)), f"{ITEM_DIR}/ranger_cloak.png")
    save_img(gen_armor_sheet((58, 146, 86, 255), (36, 94, 54, 255), (232, 198, 92, 255), (142, 96, 54, 255)), f"{EQUIP_DIR}/ranger_cloak_sheet.png")

    # 3. Shadow Set (Obsidian / Midnight Purple / Crimson)
    save_img(gen_head_icon((52, 46, 74, 255), (28, 24, 44, 255), (218, 76, 168, 255), "mask"), f"{ITEM_DIR}/shadow_mask.png")
    save_img(gen_headgear_sheet((52, 46, 74, 255), (28, 24, 44, 255), (218, 76, 168, 255), "mask"), f"{EQUIP_DIR}/shadow_mask_sheet.png")
    save_img(gen_body_icon((52, 46, 74, 255), (28, 24, 44, 255), (218, 76, 168, 255), (132, 54, 156, 255)), f"{ITEM_DIR}/shadow_garb.png")
    save_img(gen_armor_sheet((52, 46, 74, 255), (28, 24, 44, 255), (218, 76, 168, 255), (132, 54, 156, 255)), f"{EQUIP_DIR}/shadow_garb_sheet.png")

    # 4. Vanguard Set (Steel / Silver / Royal Gold)
    save_img(gen_head_icon((168, 184, 206, 255), (104, 118, 142, 255), (248, 198, 66, 255), "helm"), f"{ITEM_DIR}/vanguard_helm.png")
    save_img(gen_headgear_sheet((168, 184, 206, 255), (104, 118, 142, 255), (248, 198, 66, 255), "helm"), f"{EQUIP_DIR}/vanguard_helm_sheet.png")
    save_img(gen_body_icon((168, 184, 206, 255), (104, 118, 142, 255), (248, 198, 66, 255), (186, 56, 52, 255)), f"{ITEM_DIR}/vanguard_plate.png")
    save_img(gen_armor_sheet((168, 184, 206, 255), (104, 118, 142, 255), (248, 198, 66, 255), (186, 56, 52, 255)), f"{EQUIP_DIR}/vanguard_plate_sheet.png")

    # 3 Accessories (16x16 icons)
    save_img(gen_accessory_icon("mana_crystal"), f"{ITEM_DIR}/mana_crystal_charm.png")
    save_img(gen_accessory_icon("feather_boots"), f"{ITEM_DIR}/feather_boots_charm.png")
    save_img(gen_accessory_icon("berserker_fang"), f"{ITEM_DIR}/berserker_fang_ring.png")

    print("Wave 15 Gear Archetype assets generated: 15 icons + 12 modular 128x128 sheets.")


if __name__ == "__main__":
    main()
