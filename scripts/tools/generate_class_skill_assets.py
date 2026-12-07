#!/usr/bin/env python3
"""
generate_class_skill_assets.py
Generates crisp 16x16 pixel-art icons and 128x128 (4x4) equipped weapon sheets for:
- 4 Class badges (Novice, Swordsman, Assassin, Mage)
- 3 Class Emblem items (emblem_swordsman, emblem_assassin, emblem_mage)
- 4 Class Weapons (twin_daggers, shadow_fang, apprentice_staff, astral_grimoire) + 4x4 weapon sheets
- 10 Collectible Skill Book (Grimoire Tome) items
- 22 Skill icons (13 Active skills + 9 Passive skills)
"""

from __future__ import annotations
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
T = (0, 0, 0, 0)


def save(im: Image.Image, rel: str) -> None:
    path = os.path.join(ROOT, rel)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    im.save(path)


def new16() -> tuple[Image.Image, ImageDraw.ImageDraw]:
    im = Image.new("RGBA", (16, 16), T)
    return im, ImageDraw.Draw(im)


def make_medallion(fill: tuple, rim: tuple, core: tuple, emblem_kind: str) -> Image.Image:
    im, d = new16()
    # Outer metallic rim + dark outline
    d.ellipse([1, 1, 14, 14], fill=rim, outline=(22, 24, 38, 255))
    d.ellipse([3, 3, 12, 12], fill=fill, outline=(36, 30, 48, 255))
    if emblem_kind == "novice":
        # 4-point compass star
        d.polygon([(8, 3), (9, 7), (13, 8), (9, 9), (8, 13), (7, 9), (3, 8), (7, 7)], fill=core)
    elif emblem_kind == "swordsman":
        # Diagonal glowing broadsword + crossguard
        d.line([(4, 11), (11, 4)], fill=core, width=2)
        d.line([(5, 8), (8, 11)], fill=rim, width=2)
        d.point((11, 4), fill=(255, 255, 255, 255))
    elif emblem_kind == "assassin":
        # Twin crossed daggers
        d.line([(4, 4), (11, 11)], fill=core, width=2)
        d.line([(11, 4), (4, 11)], fill=core, width=2)
        d.point((8, 8), fill=(255, 244, 146, 255))
    elif emblem_kind == "mage":
        # Arcane diamond star + cyan orb
        d.polygon([(8, 3), (12, 8), (8, 13), (4, 8)], fill=core, outline=(34, 52, 112, 255))
        d.rectangle([7, 7, 8, 8], fill=(246, 252, 255, 255))
    return im


def make_grimoire_book(cover: tuple, trim: tuple, gem: tuple) -> Image.Image:
    im, d = new16()
    # Spine + front leather cover
    d.rectangle([2, 2, 13, 14], fill=cover, outline=(24, 18, 28, 255))
    # Spine shadow & gold page edge
    d.rectangle([3, 3, 4, 13], fill=(max(0, cover[0] - 42), max(0, cover[1] - 42), max(0, cover[2] - 42), 255))
    d.rectangle([12, 3, 13, 13], fill=(242, 232, 198, 255))
    # Gold corner trim + clasp
    d.rectangle([5, 3, 11, 4], fill=trim)
    d.rectangle([5, 12, 11, 13], fill=trim)
    d.rectangle([11, 7, 13, 9], fill=trim)
    # Glowing elemental crest gem on center cover
    d.polygon([(8, 5), (10, 8), (8, 11), (6, 8)], fill=gem, outline=(28, 24, 36, 255))
    d.point((8, 7), fill=(255, 255, 255, 255))
    return im


def make_twin_daggers_icon(blade: tuple, hilts: tuple, aura: tuple | None = None) -> Image.Image:
    im, d = new16()
    if aura:
        d.ellipse([2, 2, 13, 13], fill=aura)
    # Left dagger
    d.line([(2, 13), (9, 3)], fill=(26, 26, 40, 255), width=3)
    d.line([(3, 12), (9, 3)], fill=blade, width=2)
    d.line([(2, 10), (5, 13)], fill=hilts, width=2)
    # Right dagger
    d.line([(6, 13), (13, 3)], fill=(26, 26, 40, 255), width=3)
    d.line([(7, 12), (13, 3)], fill=blade, width=2)
    d.line([(6, 10), (9, 13)], fill=hilts, width=2)
    d.point((9, 3), fill=(255, 255, 255, 255))
    d.point((13, 3), fill=(255, 255, 255, 255))
    return im


def make_staff_icon(shaft: tuple, orb: tuple, glow: tuple) -> Image.Image:
    im, d = new16()
    # Soft arcane glow behind staff head
    d.ellipse([7, 1, 15, 9], fill=glow)
    # Diagonal wooden/arcane staff shaft
    d.line([(2, 14), (10, 6)], fill=(34, 22, 16, 255), width=3)
    d.line([(2, 14), (10, 6)], fill=shaft, width=1)
    # Gold prongs + glowing orb
    d.ellipse([8, 2, 14, 8], fill=orb, outline=(28, 36, 68, 255))
    d.rectangle([10, 4, 11, 5], fill=(246, 252, 255, 255))
    return im


def make_weapon_sheet(style: str, primary: tuple, accent: tuple, glow: tuple) -> Image.Image:
    """Builds a 128x128 (4x4 32px) weapon layer spritesheet aligned to player hand anchors."""
    im = Image.new("RGBA", (128, 128), T)
    d = ImageDraw.Draw(im)
    # Hand anchor offsets matching iron_sword_sheet.png across 4 walk frames per row
    down_y = [18, 18, 18, 16]
    up_y = [10, 8, 10, 10]
    right_x = [16, 18, 16, 14]
    left_x = [14, 12, 14, 16]

    for col in range(4):
        ox = col * 32
        # Row 0: DOWN (held on left-front hand x~8)
        oy0 = 0
        hy = oy0 + down_y[col]
        if style == "dagger":
            # Main dagger + offhand glint
            d.rectangle([ox + 7, hy + 1, ox + 9, hy + 7], fill=primary, outline=(24, 24, 38, 255))
            d.rectangle([ox + 6, hy, ox + 10, hy + 1], fill=accent)
            d.rectangle([ox + 22, hy + 1, ox + 24, hy + 6], fill=primary, outline=(24, 24, 38, 255))
            d.point((ox + 8, hy + 6), fill=glow)
        else:  # staff
            d.rectangle([ox + 7, hy - 5, ox + 9, hy + 8], fill=primary, outline=(28, 20, 18, 255))
            d.ellipse([ox + 5, hy - 9, ox + 11, hy - 3], fill=glow, outline=accent)
            d.point((ox + 8, hy - 6), fill=(255, 255, 255, 255))

        # Row 1: UP (held on right-back hand x~23)
        oy1 = 32
        hy1 = oy1 + up_y[col]
        if style == "dagger":
            d.rectangle([ox + 22, hy1, ox + 24, hy1 + 6], fill=primary, outline=(24, 24, 38, 255))
            d.rectangle([ox + 21, hy1 + 6, ox + 25, hy1 + 7], fill=accent)
            d.point((ox + 23, hy1 + 1), fill=glow)
        else:
            d.rectangle([ox + 22, hy1 - 3, ox + 24, hy1 + 9], fill=primary, outline=(28, 20, 18, 255))
            d.ellipse([ox + 20, hy1 - 7, ox + 26, hy1 - 1], fill=glow, outline=accent)
            d.point((ox + 23, hy1 - 4), fill=(255, 255, 255, 255))

        # Row 2: RIGHT
        oy2 = 64
        hx2 = ox + right_x[col]
        if style == "dagger":
            d.rectangle([hx2 + 1, oy2 + 17, hx2 + 8, oy2 + 19], fill=primary, outline=(24, 24, 38, 255))
            d.rectangle([hx2, oy2 + 16, hx2 + 1, oy2 + 20], fill=accent)
            d.point((hx2 + 7, oy2 + 18), fill=glow)
        else:
            d.rectangle([hx2, oy2 + 17, hx2 + 11, oy2 + 19], fill=primary, outline=(28, 20, 18, 255))
            d.ellipse([hx2 + 9, oy2 + 15, hx2 + 15, oy2 + 21], fill=glow, outline=accent)
            d.point((hx2 + 12, oy2 + 18), fill=(255, 255, 255, 255))

        # Row 3: LEFT
        oy3 = 96
        hx3 = ox + left_x[col]
        if style == "dagger":
            d.rectangle([hx3 - 8, oy3 + 17, hx3 - 1, oy3 + 19], fill=primary, outline=(24, 24, 38, 255))
            d.rectangle([hx3 - 1, oy3 + 16, hx3, oy3 + 20], fill=accent)
            d.point((hx3 - 7, oy3 + 18), fill=glow)
        else:
            d.rectangle([hx3 - 11, oy3 + 17, hx3, oy3 + 19], fill=primary, outline=(28, 20, 18, 255))
            d.ellipse([hx3 - 15, oy3 + 15, hx3 - 9, oy3 + 21], fill=glow, outline=accent)
            d.point((hx3 - 12, oy3 + 18), fill=(255, 255, 255, 255))

    return im


def make_skill_icon(kind: str) -> Image.Image:
    im, d = new16()
    # Dark square backing badge for sharp readability inside 22x22 HUD & Skill Tree nodes
    if kind == "arcane_bolt":
        d.ellipse([3, 3, 13, 13], fill=(92, 136, 255, 110))
        d.polygon([(14, 2), (9, 11), (6, 9), (2, 14), (5, 7), (7, 5)], fill=(122, 224, 255, 255), outline=(28, 36, 86, 255))
        d.point((11, 5), fill=(255, 255, 255, 255))
    elif kind == "whirlwind_slash":
        d.arc([2, 2, 13, 13], 20, 220, fill=(76, 228, 255, 255), width=3)
        d.arc([2, 2, 13, 13], 200, 40, fill=(255, 212, 74, 255), width=3)
        d.ellipse([6, 6, 9, 9], fill=(248, 252, 255, 255))
    elif kind == "sword_wave":
        d.arc([1, 1, 13, 14], 295, 65, fill=(255, 198, 66, 255), width=3)
        d.arc([4, 2, 14, 13], 295, 65, fill=(255, 246, 178, 255), width=2)
        d.line([(2, 11), (7, 6)], fill=(224, 86, 68, 255), width=2)
    elif kind == "shadow_step":
        d.polygon([(2, 12), (7, 3), (11, 7), (14, 4), (11, 13), (6, 9)], fill=(166, 92, 255, 255), outline=(32, 18, 56, 255))
        d.line([(4, 11), (12, 4)], fill=(232, 214, 255, 255), width=1)
    elif kind == "phantom_flurry":
        for y0, c in ((3, (176, 102, 255, 255)), (7, (96, 236, 196, 255)), (11, (226, 162, 255, 255))):
            d.line([(2, y0 + 2), (13, y0 - 1)], fill=c, width=2)
    elif kind == "arcane_nova":
        d.ellipse([1, 1, 14, 14], outline=(98, 204, 255, 255), width=2)
        d.ellipse([4, 4, 11, 11], fill=(154, 108, 255, 255), outline=(238, 248, 255, 255))
        d.rectangle([7, 7, 8, 8], fill=(255, 255, 255, 255))
    elif kind == "flame_cleave":
        d.arc([1, 1, 14, 14], 280, 80, fill=(255, 86, 36, 255), width=4)
        d.arc([3, 2, 13, 13], 290, 70, fill=(255, 214, 72, 255), width=2)
        d.polygon([(4, 12), (7, 5), (10, 9)], fill=(255, 136, 44, 255))
    elif kind == "aegis_shockwave":
        d.polygon([(8, 2), (13, 4), (12, 10), (8, 14), (4, 10), (3, 4)], fill=(238, 186, 56, 255), outline=(54, 34, 16, 255))
        d.polygon([(8, 4), (11, 5), (10, 9), (8, 12), (6, 9), (5, 5)], fill=(255, 238, 142, 255))
        d.ellipse([1, 1, 14, 14], outline=(255, 224, 112, 180), width=1)
    elif kind == "venom_kunai":
        for dy in (-3, 0, 3):
            d.line([(2, 8 + dy), (13, 8 + dy // 2)], fill=(68, 218, 92, 255), width=2)
            d.point((13, 8 + dy // 2), fill=(214, 255, 198, 255))
    elif kind == "mirage_strike":
        d.line([(2, 2), (13, 13)], fill=(194, 108, 255, 255), width=3)
        d.line([(13, 2), (2, 13)], fill=(96, 232, 255, 255), width=3)
        d.rectangle([6, 6, 9, 9], fill=(255, 255, 255, 255))
    elif kind == "meteor_flare":
        d.line([(2, 2), (8, 8)], fill=(255, 124, 42, 255), width=3)
        d.ellipse([5, 5, 14, 14], fill=(232, 68, 34, 255), outline=(68, 22, 16, 255))
        d.ellipse([7, 7, 12, 12], fill=(255, 198, 66, 255))
        d.rectangle([9, 9, 10, 10], fill=(255, 252, 224, 255))
    elif kind == "frost_lance":
        d.line([(2, 13), (13, 2)], fill=(58, 164, 236, 255), width=4)
        d.line([(3, 12), (13, 2)], fill=(192, 244, 255, 255), width=2)
        d.point((13, 2), fill=(255, 255, 255, 255))
        d.point((6, 4), fill=(156, 234, 255, 255))
        d.point((11, 9), fill=(156, 234, 255, 255))
    elif kind == "second_wind":
        d.ellipse([2, 2, 13, 13], fill=(56, 206, 132, 110), outline=(126, 255, 178, 255))
        d.rectangle([7, 4, 8, 11], fill=(244, 255, 244, 255))
        d.rectangle([4, 7, 11, 8], fill=(244, 255, 244, 255))
    elif kind == "vampiric_edge":
        d.line([(3, 13), (13, 3)], fill=(198, 36, 56, 255), width=3)
        d.polygon([(6, 6), (8, 2), (10, 6), (8, 9)], fill=(246, 64, 86, 255), outline=(58, 14, 24, 255))
    elif kind == "overcharge_mastery":
        d.polygon([(9, 1), (4, 9), (8, 9), (6, 14), (12, 6), (8, 6)], fill=(116, 218, 255, 255), outline=(34, 44, 112, 255))
    elif kind == "fortune_seeker":
        d.ellipse([2, 2, 13, 13], fill=(248, 204, 58, 255), outline=(92, 58, 16, 255))
        d.ellipse([4, 4, 11, 11], fill=(255, 234, 116, 255))
        d.rectangle([7, 5, 8, 10], fill=(168, 108, 24, 255))
    elif kind == "passive_guard":
        d.polygon([(8, 2), (13, 4), (12, 11), (8, 14), (4, 11), (3, 4)], fill=(112, 152, 212, 255), outline=(28, 38, 66, 255))
        d.rectangle([7, 5, 8, 10], fill=(238, 244, 255, 255))
    elif kind == "passive_blade":
        d.line([(3, 12), (12, 3)], fill=(242, 118, 72, 255), width=3)
        d.line([(4, 11), (12, 3)], fill=(255, 232, 178, 255), width=1)
        d.line([(3, 9), (6, 12)], fill=(238, 192, 62, 255), width=2)
    elif kind == "passive_crit":
        d.ellipse([3, 3, 12, 12], outline=(255, 86, 98, 255), width=2)
        d.line([(8, 1), (8, 14)], fill=(255, 214, 86, 255))
        d.line([(1, 8), (14, 8)], fill=(255, 214, 86, 255))
    elif kind == "passive_speed":
        d.polygon([(2, 11), (7, 4), (14, 4), (9, 11)], fill=(86, 232, 192, 255), outline=(22, 58, 56, 255))
        d.line([(3, 8), (11, 8)], fill=(234, 255, 248, 255))
    elif kind == "passive_arcane":
        d.polygon([(8, 2), (13, 8), (8, 14), (3, 8)], fill=(138, 108, 255, 255), outline=(34, 28, 78, 255))
        d.polygon([(8, 4), (11, 8), (8, 12), (5, 8)], fill=(146, 232, 255, 255))
    elif kind == "brave_aura":
        d.ellipse([1, 1, 14, 14], outline=(255, 198, 56, 255), width=2)
        d.polygon([(8, 2), (12, 8), (10, 8), (10, 13), (6, 13), (6, 8), (4, 8)], fill=(255, 224, 96, 255), outline=(112, 54, 16, 255))
    elif kind == "swift_aura":
        d.arc([1, 2, 14, 13], 180, 360, fill=(84, 236, 255, 255), width=2)
        d.arc([2, 5, 13, 14], 0, 180, fill=(132, 255, 226, 255), width=2)
        d.polygon([(4, 10), (11, 4), (13, 7), (7, 12)], fill=(224, 252, 255, 255))
    elif kind == "barrier_aura":
        d.ellipse([1, 1, 14, 14], fill=(66, 148, 236, 110), outline=(146, 224, 255, 255), width=2)
        d.polygon([(8, 3), (12, 5), (11, 10), (8, 13), (5, 10), (4, 5)], fill=(198, 238, 255, 255), outline=(38, 78, 138, 255))
    elif kind == "lucky_strike":
        d.polygon([(8, 1), (10, 6), (15, 8), (10, 10), (8, 15), (6, 10), (1, 8), (6, 6)], fill=(255, 214, 54, 255), outline=(118, 66, 12, 255))
        d.rectangle([7, 7, 8, 8], fill=(255, 255, 232, 255))
    elif kind == "execution_slash":
        d.arc([1, 1, 14, 14], 210, 45, fill=(236, 36, 56, 255), width=4)
        d.line([(2, 13), (13, 2)], fill=(255, 226, 148, 255), width=2)
        d.point((12, 4), fill=(255, 86, 98, 255))
    else:  # passive_vitality
        d.polygon([(8, 13), (3, 7), (4, 4), (7, 4), (8, 6), (9, 4), (12, 4), (13, 7)], fill=(232, 68, 86, 255), outline=(66, 18, 26, 255))
        d.point((6, 6), fill=(255, 196, 206, 255))
    return im


def make_tree_icon(kind: str) -> Image.Image:
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    palettes = {
        "tree_attack": ((186, 52, 52, 255), (255, 204, 72, 255), "passive_blade"),
        "tree_magic": ((52, 76, 188, 255), (124, 232, 255, 255), "passive_arcane"),
        "tree_defense": ((48, 114, 166, 255), (218, 238, 255, 255), "passive_guard"),
        "tree_agility": ((44, 138, 112, 255), (174, 255, 226, 255), "passive_speed"),
        "tree_vitality": ((46, 148, 82, 255), (255, 134, 146, 255), "passive_vitality"),
        "tree_battle": ((176, 44, 74, 255), (255, 214, 78, 255), "passive_crit"),
        "tree_support": ((58, 126, 192, 255), (255, 228, 118, 255), "brave_aura"),
        "tree_luck": ((184, 134, 32, 255), (255, 242, 132, 255), "fortune_seeker"),
        "tome_pyromancer": ((196, 56, 32, 255), (255, 206, 66, 255), "flame_cleave"),
        "tome_cryomancer": ((42, 126, 198, 255), (206, 248, 255, 255), "frost_lance"),
        "tome_nightblade": ((96, 42, 152, 255), (96, 244, 186, 255), "mirage_strike"),
        "tome_vanguard": ((166, 108, 36, 255), (255, 232, 122, 255), "aegis_shockwave"),
    }
    bg, rim, glyph = palettes[kind]
    d.rounded_rectangle([1, 1, 14, 14], radius=3, fill=bg, outline=(18, 22, 34, 255))
    d.rounded_rectangle([2, 2, 13, 13], radius=2, outline=rim)
    inner = make_skill_icon(glyph).resize((10, 10), Image.NEAREST)
    im.alpha_composite(inner, (3, 3))
    return im


def main() -> None:
    # 1. 4 Class Badge Icons
    save(make_medallion((64, 78, 116, 255), (218, 224, 238, 255), (255, 224, 102, 255), "novice"), "assets/ui/class_novice.png")
    save(make_medallion((176, 46, 52, 255), (242, 196, 68, 255), (244, 248, 255, 255), "swordsman"), "assets/ui/class_swordsman.png")
    save(make_medallion((78, 42, 128, 255), (92, 226, 178, 255), (236, 248, 255, 255), "assassin"), "assets/ui/class_assassin.png")
    save(make_medallion((42, 86, 186, 255), (242, 198, 72, 255), (122, 236, 255, 255), "mage"), "assets/ui/class_mage.png")

    # 2. 3 Class Emblem Item Icons
    save(make_medallion((188, 52, 54, 255), (248, 206, 72, 255), (255, 248, 212, 255), "swordsman"), "assets/items/emblem_swordsman.png")
    save(make_medallion((86, 44, 142, 255), (86, 236, 176, 255), (242, 252, 255, 255), "assassin"), "assets/items/emblem_assassin.png")
    save(make_medallion((44, 96, 202, 255), (248, 206, 74, 255), (138, 242, 255, 255), "mage"), "assets/items/emblem_mage.png")

    # 3. 4 New Class Weapons (16x16 icons + 128x128 4x4 equipped weapon sheets)
    save(make_twin_daggers_icon((206, 218, 234, 255), (192, 148, 58, 255)), "assets/items/twin_daggers.png")
    save(make_twin_daggers_icon((174, 126, 246, 255), (76, 224, 174, 255), (126, 62, 212, 70)), "assets/items/shadow_fang.png")
    save(make_staff_icon((154, 102, 54, 255), (86, 206, 255, 255), (96, 212, 255, 76)), "assets/items/apprentice_staff.png")
    save(make_staff_icon((72, 58, 146, 255), (196, 118, 255, 255), (162, 106, 255, 92)), "assets/items/astral_grimoire.png")

    save(make_weapon_sheet("dagger", (206, 218, 234, 255), (192, 148, 58, 255), (248, 252, 255, 255)), "assets/characters/equipment/twin_daggers_sheet.png")
    save(make_weapon_sheet("dagger", (166, 112, 242, 255), (74, 226, 172, 255), (112, 255, 212, 255)), "assets/characters/equipment/shadow_fang_sheet.png")
    save(make_weapon_sheet("staff", (152, 98, 52, 255), (232, 188, 66, 255), (92, 214, 255, 255)), "assets/characters/equipment/apprentice_staff_sheet.png")
    save(make_weapon_sheet("staff", (68, 56, 146, 255), (246, 206, 74, 255), (198, 124, 255, 255)), "assets/characters/equipment/astral_grimoire_sheet.png")

    # 4. 10 Collectible Skill Book (Grimoire Tome) Item Icons
    books = [
        ("book_flame_cleave", (184, 52, 36, 255), (246, 198, 68, 255), (255, 164, 48, 255)),
        ("book_aegis_slam", (146, 98, 38, 255), (248, 214, 86, 255), (255, 242, 152, 255)),
        ("book_venom_kunai", (44, 124, 62, 255), (192, 232, 96, 255), (86, 246, 112, 255)),
        ("book_mirage_strike", (94, 46, 148, 255), (122, 226, 255, 255), (206, 128, 255, 255)),
        ("book_meteor_flare", (162, 38, 44, 255), (255, 186, 62, 255), (255, 96, 44, 255)),
        ("book_frost_lance", (44, 112, 178, 255), (196, 242, 255, 255), (112, 228, 255, 255)),
        ("book_second_wind", (44, 146, 108, 255), (244, 212, 94, 255), (132, 255, 192, 255)),
        ("book_vampiric_edge", (134, 26, 46, 255), (232, 168, 178, 255), (255, 62, 88, 255)),
        ("book_overcharge", (54, 68, 164, 255), (118, 228, 255, 255), (156, 244, 255, 255)),
        ("book_fortune_seeker", (174, 128, 36, 255), (255, 234, 112, 255), (255, 214, 68, 255)),
        ("book_brave_aura", (184, 106, 28, 255), (255, 228, 96, 255), (255, 186, 56, 255)),
        ("book_swift_aura", (36, 132, 166, 255), (178, 252, 255, 255), (92, 242, 255, 255)),
        ("book_barrier_aura", (44, 96, 174, 255), (206, 238, 255, 255), (134, 216, 255, 255)),
        ("book_lucky_strike", (186, 146, 32, 255), (255, 246, 138, 255), (255, 226, 68, 255)),
        ("book_execution_slash", (152, 24, 44, 255), (255, 192, 76, 255), (255, 58, 76, 255)),
        ("tome_cryomancer", (36, 106, 184, 255), (192, 244, 255, 255), (118, 236, 255, 255)),
    ]
    for bname, cov, trim, gem in books:
        save(make_grimoire_book(cov, trim, gem), f"assets/items/{bname}.png")

    # 5. 27 Skill Icons (18 Active + 9 Passive)
    skill_kinds = [
        "arcane_bolt", "whirlwind_slash", "sword_wave", "shadow_step", "phantom_flurry",
        "arcane_nova", "flame_cleave", "aegis_shockwave", "venom_kunai", "mirage_strike",
        "meteor_flare", "frost_lance", "second_wind", "brave_aura", "swift_aura",
        "barrier_aura", "lucky_strike", "execution_slash", "vampiric_edge", "overcharge_mastery",
        "fortune_seeker", "passive_guard", "passive_blade", "passive_crit", "passive_speed",
        "passive_arcane", "passive_vitality",
    ]
    for sk in skill_kinds:
        save(make_skill_icon(sk), f"assets/skills/skill_{sk}.png")

    # 6. 8 Base Tree Domain Icons + 4 Alternate Secret Tree Tome Icons
    tree_icons = [
        "tree_attack", "tree_magic", "tree_defense", "tree_agility",
        "tree_vitality", "tree_battle", "tree_support", "tree_luck",
        "tome_pyromancer", "tome_cryomancer", "tome_nightblade", "tome_vanguard",
    ]
    for ti in tree_icons:
        save(make_tree_icon(ti), f"assets/ui/{ti}.png")

    print(f"[ClassSkillArt] Generated badges, emblems, 4 weapons (+sheets), {len(books)} books/tomes, {len(skill_kinds)} skill icons & {len(tree_icons)} tree icons!")


if __name__ == "__main__":
    main()
