#!/usr/bin/env python3
"""
Wave 16 Pixel-Art Asset Generator — Classic RO Pet Companions & Life Skills (Fishing + Ore Mining)
Generates:
- 5 Pet 128x32 (4-frame 32x32) pixel-crisp spritesheets in assets/pets/
- 13 crisp 16x16 item icons in assets/items/
- 3 crisp world sprites in assets/props/ro/ (fishing_ripples.png, mining_ore_rock.png, mining_ore_crystal.png)
"""
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PET_DIR = os.path.join(ROOT, "assets", "pets")
ITEM_DIR = os.path.join(ROOT, "assets", "items")
PROP_DIR = os.path.join(ROOT, "assets", "props", "ro")

T = (0, 0, 0, 0)
OUT = (20, 18, 30, 255)


def save_img(img: Image.Image, path: str) -> None:
    os.makedirs(os.path.dirname(path), exist_ok=True)
    img.save(path, "PNG")


# ==============================================================================
# 1. FIVE PET 128x32 (4x 32x32) SPRITESHEETS
# ==============================================================================
def gen_pet_poring() -> Image.Image:
    im = Image.new("RGBA", (128, 32), T)
    d = ImageDraw.Draw(im)
    pink = (255, 146, 192, 255)
    pink_sh = (224, 96, 152, 255)
    hi = (255, 224, 240, 255)
    squash = [(0, 0), (1, -2), (0, -3), (-1, 1)]
    for f in range(4):
        ox = f * 32
        sx, sy = squash[f]
        x0, y0, x1, y1 = ox + 8 - sx, 13 + sy, ox + 23 + sx, 26
        d.ellipse([x0, y0, x1, y1], fill=pink, outline=OUT)
        d.arc([x0 + 2, y0 + 5, x1 - 2, y1 - 1], start=15, end=165, fill=pink_sh, width=2)
        # Cute droplet tip on top
        d.polygon([(ox + 16, y0 - 4), (ox + 13, y0 + 1), (ox + 19, y0 + 1)], fill=pink, outline=OUT)
        # Gloss highlight
        d.rectangle([x0 + 3, y0 + 2, x0 + 5, y0 + 4], fill=hi)
        # Eyes + happy blush
        d.rectangle([ox + 12, y0 + 6, ox + 13, y0 + 8], fill=OUT)
        d.rectangle([ox + 18, y0 + 6, ox + 19, y0 + 8], fill=OUT)
        d.point((ox + 10, y0 + 9), fill=(255, 92, 128, 255))
        d.point((ox + 21, y0 + 9), fill=(255, 92, 128, 255))
        d.line([(ox + 14, y0 + 9), (ox + 17, y0 + 9)], fill=OUT)
    return im


def gen_pet_hopper() -> Image.Image:
    im = Image.new("RGBA", (128, 32), T)
    d = ImageDraw.Draw(im)
    fur = (238, 212, 168, 255)
    fur_sh = (192, 156, 108, 255)
    ear_in = (255, 166, 186, 255)
    bob = [0, -2, -3, -1]
    for f in range(4):
        ox = f * 32
        dy = bob[f]
        # Ears
        d.rectangle([ox + 11, 5 + dy, ox + 14, 13 + dy], fill=fur, outline=OUT)
        d.rectangle([ox + 17, 5 + dy, ox + 20, 13 + dy], fill=fur, outline=OUT)
        d.line([(ox + 12, 7 + dy), (ox + 12, 11 + dy)], fill=ear_in)
        d.line([(ox + 18, 7 + dy), (ox + 18, 11 + dy)], fill=ear_in)
        # Body & head
        d.ellipse([ox + 9, 14 + dy, ox + 22, 26 + dy], fill=fur, outline=OUT)
        d.ellipse([ox + 10, 10 + dy, ox + 21, 19 + dy], fill=fur, outline=OUT)
        # Cotton tail
        d.ellipse([ox + 7, 20 + dy, ox + 11, 24 + dy], fill=(255, 250, 244, 255), outline=OUT)
        # Paws
        d.rectangle([ox + 11, 24 + dy, ox + 14, 27 + dy], fill=fur_sh, outline=OUT)
        d.rectangle([ox + 17, 24 + dy, ox + 20, 27 + dy], fill=fur_sh, outline=OUT)
        # Eyes & pink nose
        d.rectangle([ox + 13, 13 + dy, ox + 14, 14 + dy], fill=OUT)
        d.rectangle([ox + 18, 13 + dy, ox + 19, 14 + dy], fill=OUT)
        d.point((ox + 16, 15 + dy), fill=ear_in)
    return im


def gen_pet_wolf_pup() -> Image.Image:
    im = Image.new("RGBA", (128, 32), T)
    d = ImageDraw.Draw(im)
    coat = (154, 174, 204, 255)
    dark = (96, 114, 146, 255)
    belly = (232, 240, 250, 255)
    eye = (255, 204, 72, 255)
    leg_off = [0, 1, 0, -1]
    for f in range(4):
        ox = f * 32
        lo = leg_off[f]
        # Fluffy tail
        d.polygon([(ox + 6, 17 - lo), (ox + 10, 15), (ox + 11, 21), (ox + 7, 21)], fill=dark, outline=OUT)
        # Body
        d.rectangle([ox + 10, 16, ox + 21, 23], fill=coat, outline=OUT)
        d.rectangle([ox + 12, 20, ox + 20, 22], fill=belly)
        # Legs
        d.rectangle([ox + 11, 23, ox + 13, 27 + lo], fill=dark, outline=OUT)
        d.rectangle([ox + 18, 23, ox + 20, 27 - lo], fill=dark, outline=OUT)
        # Head + pointy ears
        d.polygon([(ox + 14, 10), (ox + 16, 5), (ox + 18, 10)], fill=dark, outline=OUT)
        d.polygon([(ox + 19, 10), (ox + 22, 5), (ox + 23, 10)], fill=dark, outline=OUT)
        d.rectangle([ox + 14, 10, ox + 24, 18], fill=coat, outline=OUT)
        d.rectangle([ox + 21, 14, ox + 25, 17], fill=belly, outline=OUT)
        d.point((ox + 24, 14), fill=OUT)
        d.rectangle([ox + 19, 12, ox + 20, 13], fill=eye)
    return im


def gen_pet_fox_spirit() -> Image.Image:
    im = Image.new("RGBA", (128, 32), T)
    d = ImageDraw.Draw(im)
    white = (236, 246, 255, 255)
    cyan = (108, 214, 255, 255)
    blue = (72, 126, 224, 255)
    gold = (255, 228, 108, 255)
    bob = [0, -1, -2, -1]
    for f in range(4):
        ox = f * 32
        dy = bob[f]
        # Twin spirit tails
        d.polygon([(ox + 5, 14 + dy), (ox + 10, 12 + dy), (ox + 12, 21 + dy), (ox + 6, 20 + dy)], fill=cyan, outline=OUT)
        d.polygon([(ox + 7, 10 + dy), (ox + 12, 13 + dy), (ox + 10, 19 + dy)], fill=white, outline=OUT)
        # Body & head
        d.ellipse([ox + 11, 15 + dy, ox + 22, 24 + dy], fill=white, outline=OUT)
        d.polygon([(ox + 14, 10 + dy), (ox + 15, 4 + dy), (ox + 18, 10 + dy)], fill=blue, outline=OUT)
        d.polygon([(ox + 19, 10 + dy), (ox + 22, 4 + dy), (ox + 23, 10 + dy)], fill=blue, outline=OUT)
        d.ellipse([ox + 13, 9 + dy, ox + 24, 18 + dy], fill=white, outline=OUT)
        # Cyan eyes & floating spirit orb
        d.rectangle([ox + 17, 13 + dy, ox + 18, 14 + dy], fill=cyan)
        d.rectangle([ox + 21, 13 + dy, ox + 22, 14 + dy], fill=cyan)
        d.ellipse([ox + 24, 8 - dy, ox + 27, 11 - dy], fill=gold, outline=OUT)
    return im


def gen_pet_golden_scarab() -> Image.Image:
    im = Image.new("RGBA", (128, 32), T)
    d = ImageDraw.Draw(im)
    gold = (248, 202, 68, 255)
    gold_hi = (255, 244, 166, 255)
    bronze = (186, 128, 38, 255)
    gem = (72, 216, 255, 255)
    bob = [0, -1, 0, -2]
    for f in range(4):
        ox = f * 32
        dy = bob[f]
        # Legs
        for lx in [10, 14, 18]:
            d.line([(ox + lx, 22 + dy), (ox + lx - 2, 26)], fill=OUT, width=1)
            d.line([(ox + lx + 3, 22 + dy), (ox + lx + 5, 26)], fill=OUT, width=1)
        # Shell
        d.ellipse([ox + 9, 12 + dy, ox + 23, 24 + dy], fill=gold, outline=OUT)
        d.line([(ox + 16, 13 + dy), (ox + 16, 23 + dy)], fill=bronze)
        d.rectangle([ox + 14, 15 + dy, ox + 18, 19 + dy], fill=gem, outline=OUT)
        d.point((ox + 12, 15 + dy), fill=gold_hi)
        # Horned head
        d.rectangle([ox + 13, 9 + dy, ox + 19, 13 + dy], fill=bronze, outline=OUT)
        d.line([(ox + 13, 9 + dy), (ox + 11, 6 + dy)], fill=gold)
        d.line([(ox + 19, 9 + dy), (ox + 21, 6 + dy)], fill=gold)
    return im


# ==============================================================================
# 2. THIRTEEN CRISP 16x16 ITEM ICONS
# ==============================================================================
def gen_egg_icon(main_col: tuple, spot_col: tuple, hi_col: tuple) -> Image.Image:
    im = Image.new("RGBA", (16, 16), T)
    d = ImageDraw.Draw(im)
    d.ellipse([3, 2, 12, 14], fill=main_col, outline=OUT)
    d.ellipse([5, 5, 8, 8], fill=spot_col)
    d.ellipse([9, 9, 11, 11], fill=spot_col)
    d.rectangle([5, 3, 6, 5], fill=hi_col)
    return im


def gen_pet_food_icon() -> Image.Image:
    im = Image.new("RGBA", (16, 16), T)
    d = ImageDraw.Draw(im)
    d.polygon([(2, 9), (13, 9), (12, 14), (3, 14)], fill=(214, 72, 92, 255), outline=OUT)
    d.ellipse([3, 6, 12, 10], fill=(176, 118, 64, 255), outline=OUT)
    d.point((6, 7), fill=(238, 196, 118, 255))
    d.point((9, 8), fill=(238, 196, 118, 255))
    d.point((8, 11), fill=(255, 224, 112, 255))
    return im


def gen_taming_treat_icon() -> Image.Image:
    im = Image.new("RGBA", (16, 16), T)
    d = ImageDraw.Draw(im)
    d.ellipse([3, 4, 12, 14], fill=(232, 54, 66, 255), outline=OUT)
    d.rectangle([5, 6, 6, 8], fill=(255, 196, 196, 255))
    d.line([(8, 2), (8, 5)], fill=(122, 74, 38, 255), width=2)
    d.polygon([(9, 3), (13, 2), (11, 5)], fill=(84, 198, 92, 255), outline=OUT)
    # Tiny golden sparkle
    d.point((13, 7), fill=(255, 230, 92, 255))
    return im


def gen_fish_icon(body: tuple, fin: tuple, belly: tuple) -> Image.Image:
    im = Image.new("RGBA", (16, 16), T)
    d = ImageDraw.Draw(im)
    d.polygon([(1, 5), (4, 8), (1, 11)], fill=fin, outline=OUT)
    d.ellipse([3, 4, 14, 12], fill=body, outline=OUT)
    d.arc([5, 7, 13, 11], start=10, end=170, fill=belly, width=2)
    d.polygon([(7, 2), (10, 4), (6, 5)], fill=fin, outline=OUT)
    d.point((11, 7), fill=OUT)
    d.point((12, 6), fill=(255, 255, 255, 255))
    return im


def gen_sunken_pouch_icon() -> Image.Image:
    im = Image.new("RGBA", (16, 16), T)
    d = ImageDraw.Draw(im)
    d.ellipse([3, 5, 13, 14], fill=(168, 112, 58, 255), outline=OUT)
    d.polygon([(5, 2), (11, 2), (10, 6), (6, 6)], fill=(198, 144, 78, 255), outline=OUT)
    d.line([(5, 6), (11, 6)], fill=(255, 214, 72, 255), width=2)
    d.point((8, 10), fill=(255, 232, 108, 255))
    d.point((10, 9), fill=(96, 224, 255, 255))
    return im


def gen_old_boot_icon() -> Image.Image:
    im = Image.new("RGBA", (16, 16), T)
    d = ImageDraw.Draw(im)
    d.polygon([(4, 2), (9, 2), (9, 9), (14, 10), (14, 13), (4, 13)], fill=(116, 86, 62, 255), outline=OUT)
    d.line([(5, 12), (13, 12)], fill=(72, 52, 38, 255))
    d.point((10, 5), fill=(92, 188, 224, 255))
    return im


def gen_iron_ore_icon() -> Image.Image:
    im = Image.new("RGBA", (16, 16), T)
    d = ImageDraw.Draw(im)
    d.polygon([(3, 11), (4, 5), (9, 2), (13, 6), (12, 13), (6, 14)], fill=(118, 128, 144, 255), outline=OUT)
    d.polygon([(5, 6), (9, 4), (11, 7), (7, 9)], fill=(186, 198, 216, 255))
    d.point((8, 5), fill=(255, 255, 255, 255))
    d.point((6, 11), fill=(214, 146, 82, 255))
    return im


# ==============================================================================
# 3. WORLD PROP SPRITES (FISHING RIPPLES & MINING NODES)
# ==============================================================================
def gen_fishing_ripples() -> Image.Image:
    im = Image.new("RGBA", (64, 32), T)
    d = ImageDraw.Draw(im)
    c1 = (128, 224, 255, 220)
    c2 = (232, 250, 255, 235)
    # Frame 0
    d.ellipse([6, 10, 26, 22], outline=c1, width=1)
    d.ellipse([11, 13, 21, 19], outline=c2, width=1)
    d.point((16, 16), fill=c2)
    # Frame 1 (expanded ripple)
    d.ellipse([35, 8, 61, 24], outline=c1, width=1)
    d.ellipse([41, 12, 55, 20], outline=c2, width=1)
    d.point((48, 16), fill=(255, 242, 164, 240))
    return im


def gen_mining_rock(crystal: bool = False) -> Image.Image:
    im = Image.new("RGBA", (24, 24), T)
    d = ImageDraw.Draw(im)
    rock = (96, 102, 118, 255)
    rock_sh = (62, 68, 84, 255)
    rock_hi = (146, 154, 174, 255)
    d.polygon([(3, 19), (4, 11), (10, 6), (17, 7), (21, 13), (20, 20), (8, 21)], fill=rock, outline=OUT)
    d.polygon([(4, 15), (12, 14), (20, 16), (19, 20), (8, 21)], fill=rock_sh)
    d.line([(6, 11), (11, 8), (15, 9)], fill=rock_hi)
    if crystal:
        d.polygon([(8, 12), (10, 3), (13, 11)], fill=(96, 216, 255, 255), outline=OUT)
        d.polygon([(13, 13), (16, 5), (18, 13)], fill=(154, 236, 255, 255), outline=OUT)
        d.point((10, 6), fill=(255, 255, 255, 255))
        d.point((16, 7), fill=(255, 255, 255, 255))
    else:
        d.rectangle([8, 10, 11, 13], fill=(224, 184, 112, 255), outline=OUT)
        d.rectangle([14, 11, 17, 14], fill=(204, 216, 236, 255), outline=OUT)
        d.point((9, 11), fill=(255, 250, 224, 255))
    return im


def main() -> None:
    # 5 Pet sheets
    save_img(gen_pet_poring(), f"{PET_DIR}/pet_poring.png")
    save_img(gen_pet_hopper(), f"{PET_DIR}/pet_hopper.png")
    save_img(gen_pet_wolf_pup(), f"{PET_DIR}/pet_wolf_pup.png")
    save_img(gen_pet_fox_spirit(), f"{PET_DIR}/pet_fox_spirit.png")
    save_img(gen_pet_golden_scarab(), f"{PET_DIR}/pet_golden_scarab.png")

    # 5 Pet Eggs
    save_img(gen_egg_icon((255, 168, 204, 255), (232, 92, 150, 255), (255, 236, 246, 255)), f"{ITEM_DIR}/egg_poring.png")
    save_img(gen_egg_icon((242, 218, 174, 255), (188, 142, 92, 255), (255, 246, 226, 255)), f"{ITEM_DIR}/egg_hopper.png")
    save_img(gen_egg_icon((168, 188, 218, 255), (98, 118, 158, 255), (236, 246, 255, 255)), f"{ITEM_DIR}/egg_wolf_pup.png")
    save_img(gen_egg_icon((226, 244, 255, 255), (96, 194, 255, 255), (255, 255, 255, 255)), f"{ITEM_DIR}/egg_fox_spirit.png")
    save_img(gen_egg_icon((248, 206, 78, 255), (72, 204, 246, 255), (255, 248, 192, 255)), f"{ITEM_DIR}/egg_golden_scarab.png")

    # Pet items & Life Skill items
    save_img(gen_pet_food_icon(), f"{ITEM_DIR}/pet_food.png")
    save_img(gen_taming_treat_icon(), f"{ITEM_DIR}/taming_treat.png")
    save_img(gen_fish_icon((118, 168, 204, 255), (76, 118, 158, 255), (222, 236, 248, 255)), f"{ITEM_DIR}/river_carp.png")
    save_img(gen_fish_icon((92, 214, 248, 255), (144, 112, 242, 255), (234, 252, 255, 255)), f"{ITEM_DIR}/crystal_trout.png")
    save_img(gen_fish_icon((252, 192, 54, 255), (242, 98, 48, 255), (255, 244, 178, 255)), f"{ITEM_DIR}/golden_koi.png")
    save_img(gen_sunken_pouch_icon(), f"{ITEM_DIR}/sunken_pouch.png")
    save_img(gen_old_boot_icon(), f"{ITEM_DIR}/old_boot.png")
    save_img(gen_iron_ore_icon(), f"{ITEM_DIR}/iron_ore.png")

    # World props
    save_img(gen_fishing_ripples(), f"{PROP_DIR}/fishing_ripples.png")
    save_img(gen_mining_rock(False), f"{PROP_DIR}/mining_ore_rock.png")
    save_img(gen_mining_rock(True), f"{PROP_DIR}/mining_ore_crystal.png")

    print("Wave 16 assets generated: 5 pet sheets + 13 item icons + 3 world props.")


if __name__ == "__main__":
    main()
