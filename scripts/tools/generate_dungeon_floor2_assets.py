#!/usr/bin/env python3
"""
generate_dungeon_floor2_assets.py
Generates crisp pixel-art sprites for Dungeon Floor 2 (Wave 5 Tahap 3):
  - assets/objects/floor_spike_trap.png (48x16, 3 frames: Safe / Warning / Extended)
  - assets/objects/chasm_barrier.png (16x16 abyssal chasm floor hazard for Arcane Bolt puzzle)
  - assets/enemies/dungeon_sentinel.png (32x32 Mini-Boss Armored Labyrinth Knight)
  - assets/items/steel_blade.png (24x24 Rank B Forged Steel Blade icon)
  - assets/items/knight_vest.png (24x24 Rank B Sentinel Breastplate icon)
"""

import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def save_img(img: Image.Image, rel_path: str) -> None:
    full = os.path.join(ROOT, rel_path)
    os.makedirs(os.path.dirname(full), exist_ok=True)
    img.save(full)
    print(f"[Floor2Art] Saved {rel_path} ({img.width}x{img.height})")


def make_floor_spike_trap() -> None:
    img = Image.new("RGBA", (48, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    hole_centers = [(4, 4), (11, 4), (4, 11), (11, 11)]

    for frame in range(3):
        ox = frame * 16
        # Recessed iron floor plate
        border = (54, 48, 72, 255) if frame == 0 else ((218, 120, 42, 255) if frame == 1 else (164, 54, 72, 255))
        plate = (38, 35, 52, 255) if frame == 0 else ((56, 38, 46, 255) if frame == 1 else (44, 34, 48, 255))
        inner_hi = (72, 66, 94, 255) if frame == 0 else ((248, 186, 68, 255) if frame == 1 else (120, 62, 82, 255))

        d.rectangle([ox + 1, 1, ox + 14, 14], fill=plate, outline=border)
        d.line([ox + 2, 2, ox + 13, 2], fill=inner_hi)
        d.line([ox + 2, 2, ox + 2, 13], fill=inner_hi)

        for cx, cy in hole_centers:
            hx = ox + cx
            # Dark socket hole
            d.rectangle([hx - 1, cy - 1, hx + 1, cy + 1], fill=(16, 14, 24, 255))
            if frame == 1:
                # Peeking metallic tips + amber-red warning glint!
                d.point((hx, cy), fill=(255, 198, 74, 255))
                d.point((hx, cy - 1), fill=(255, 92, 64, 255))
                d.point((hx + 1, cy), fill=(190, 196, 214, 255))
            elif frame == 2:
                # Razor-sharp extended silver-crimson spikes!
                # Base shadow
                d.rectangle([hx - 1, cy, hx + 2, cy + 2], fill=(14, 10, 20, 220))
                # Wide blade base
                d.rectangle([hx - 1, cy - 2, hx + 1, cy + 1], fill=(154, 166, 190, 255))
                # Bright specular left edge
                d.line([hx - 1, cy - 2, hx - 1, cy + 1], fill=(238, 244, 255, 255))
                # Sharp spear tip (crimson-stained glint!)
                d.point((hx, cy - 3), fill=(255, 255, 255, 255))
                d.point((hx, cy - 4), fill=(255, 86, 96, 255))
                d.point((hx + 1, cy - 1), fill=(96, 104, 128, 255))

    save_img(img, "assets/objects/floor_spike_trap.png")


def make_chasm_barrier() -> None:
    img = Image.new("RGBA", (16, 16), (10, 8, 18, 255))
    d = ImageDraw.Draw(img)
    # Deep abyssal void gradient + subtle floating violet wisps
    d.rectangle([0, 0, 15, 15], fill=(11, 8, 20, 255))
    d.rectangle([1, 1, 14, 14], fill=(7, 5, 14, 255))
    # Subtle stone lip rim on top/bottom
    d.line([0, 0, 15, 0], fill=(72, 58, 102, 255))
    d.line([0, 1, 15, 1], fill=(38, 28, 60, 255))
    d.line([0, 15, 15, 15], fill=(54, 42, 82, 255))
    # Mystic violet abyssal shimmer motes
    for px, py, col in [
        (3, 6, (94, 62, 164, 180)),
        (4, 6, (132, 92, 214, 210)),
        (11, 10, (86, 54, 152, 180)),
        (12, 10, (148, 108, 232, 220)),
        (7, 12, (64, 42, 118, 160)),
    ]:
        d.point((px, py), fill=col)
    save_img(img, "assets/objects/chasm_barrier.png")


def make_dungeon_sentinel() -> None:
    img = Image.new("RGBA", (32, 32), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # Ground shadow
    d.ellipse([6, 26, 26, 31], fill=(12, 8, 22, 165))

    # Royal violet cape billowing behind
    d.polygon([(8, 12), (24, 12), (27, 26), (5, 26)], fill=(76, 32, 126, 255), outline=(28, 14, 48, 255))
    d.line([9, 14, 7, 24], fill=(118, 58, 186, 255))
    d.line([23, 14, 25, 24], fill=(52, 20, 92, 255))

    # Heavy greaves / armored boots
    d.rectangle([10, 23, 14, 28], fill=(64, 72, 92, 255), outline=(22, 24, 34, 255))
    d.rectangle([18, 23, 22, 28], fill=(64, 72, 92, 255), outline=(22, 24, 34, 255))
    d.point((11, 24), fill=(168, 184, 214, 255))
    d.point((19, 24), fill=(168, 184, 214, 255))

    # Heavy breastplate torso (dark obsidian steel + royal gold trim!)
    d.rectangle([9, 12, 23, 23], fill=(78, 86, 112, 255), outline=(22, 24, 36, 255))
    d.rectangle([11, 14, 21, 20], fill=(104, 114, 144, 255))
    # Gold chevron emblem on chest
    d.line([13, 15, 16, 18], fill=(246, 202, 74, 255))
    d.line([19, 15, 16, 18], fill=(246, 202, 74, 255))
    d.rectangle([10, 21, 22, 22], fill=(214, 164, 48, 255))  # Gold belt

    # Broad spiked pauldrons (anime knight silhouette!)
    d.rectangle([6, 11, 11, 16], fill=(122, 134, 168, 255), outline=(24, 26, 40, 255))
    d.rectangle([21, 11, 26, 16], fill=(122, 134, 168, 255), outline=(24, 26, 40, 255))
    d.line([7, 12, 10, 12], fill=(218, 228, 248, 255))
    d.line([22, 12, 25, 12], fill=(218, 228, 248, 255))

    # Crested Knight Helm with crimson visor glow!
    d.rectangle([11, 4, 21, 12], fill=(116, 128, 162, 255), outline=(22, 24, 36, 255))
    d.line([12, 5, 20, 5], fill=(216, 228, 248, 255))
    # Golden helm plume / crest
    d.rectangle([15, 1, 17, 5], fill=(246, 198, 68, 255), outline=(92, 54, 18, 255))
    d.point((16, 0), fill=(255, 86, 86, 255))
    # Dark visor slit + glowing crimson anime eyes!
    d.rectangle([12, 8, 20, 10], fill=(22, 16, 30, 255))
    d.rectangle([13, 9, 14, 9], fill=(255, 62, 78, 255))
    d.rectangle([18, 9, 19, 9], fill=(255, 62, 78, 255))

    # Left hand: Tower Shield (royal navy & gold border!)
    d.rectangle([4, 15, 10, 24], fill=(42, 54, 114, 255), outline=(238, 192, 68, 255))
    d.line([7, 17, 7, 22], fill=(238, 192, 68, 255))
    d.line([5, 19, 9, 19], fill=(238, 192, 68, 255))

    # Right hand: Radiant Crimson-Steel Charger Lance pointing forward/up-right!
    d.line([25, 25, 29, 5], fill=(168, 182, 212, 255), width=2)
    d.line([26, 21, 29, 6], fill=(244, 248, 255, 255), width=1)
    # Lance crimson aura tip
    d.polygon([(29, 2), (27, 8), (31, 8)], fill=(255, 92, 106, 255), outline=(140, 28, 48, 255))
    d.rectangle([23, 18, 28, 20], fill=(240, 192, 64, 255))  # Lance handguard

    save_img(img, "assets/enemies/dungeon_sentinel.png")


def make_steel_blade_icon() -> None:
    img = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Diagonal forged azure-steel blade (top-right to bottom-left)
    for i in range(13):
        x = 19 - i
        y = 4 + i
        d.rectangle([x - 1, y - 1, x + 1, y + 1], fill=(32, 42, 66, 255))
    for i in range(12):
        x = 19 - i
        y = 4 + i
        d.point((x, y), fill=(196, 224, 255, 255))
        d.point((x - 1, y), fill=(242, 250, 255, 255))
        d.point((x, y + 1), fill=(116, 152, 212, 255))
    # Tip gleam
    d.point((20, 3), fill=(255, 255, 255, 255))
    d.point((21, 2), fill=(138, 224, 255, 255))
    # Golden ornate crossguard
    d.line([5, 13, 11, 19], fill=(248, 198, 66, 255), width=2)
    d.point((8, 16), fill=(72, 226, 255, 255))  # Arcane jewel in guard
    # Wrapped navy hilt + gold pommel
    d.line([4, 20, 7, 17], fill=(64, 42, 92, 255), width=2)
    d.rectangle([2, 19, 4, 21], fill=(248, 198, 66, 255))
    save_img(img, "assets/items/steel_blade.png")


def make_knight_vest_icon() -> None:
    img = Image.new("RGBA", (24, 24), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    # Enchanted Sentinel Breastplate silhouette
    d.rectangle([5, 5, 18, 19], fill=(74, 86, 118, 255), outline=(24, 26, 40, 255))
    # Shoulder pauldrons
    d.rectangle([3, 5, 7, 10], fill=(116, 130, 168, 255), outline=(24, 26, 40, 255))
    d.rectangle([16, 5, 20, 10], fill=(116, 130, 168, 255), outline=(24, 26, 40, 255))
    d.line([4, 6, 6, 6], fill=(214, 226, 248, 255))
    d.line([17, 6, 19, 6], fill=(214, 226, 248, 255))
    # Neck cutout
    d.rectangle([9, 5, 14, 7], fill=(0, 0, 0, 0))
    d.line([9, 8, 14, 8], fill=(246, 200, 68, 255))
    # Polished chest plate highlight + royal UNTIDAR gold crest
    d.rectangle([7, 9, 16, 15], fill=(102, 118, 156, 255))
    d.polygon([(12, 10), (14, 12), (12, 14), (10, 12)], fill=(250, 206, 74, 255))
    d.point((12, 12), fill=(86, 218, 255, 255))
    # Belt & waist tassets
    d.rectangle([6, 16, 17, 18], fill=(224, 174, 52, 255))
    d.rectangle([6, 19, 10, 21], fill=(56, 66, 98, 255), outline=(24, 26, 40, 255))
    d.rectangle([13, 19, 17, 21], fill=(56, 66, 98, 255), outline=(24, 26, 40, 255))
    save_img(img, "assets/items/knight_vest.png")


if __name__ == "__main__":
    make_floor_spike_trap()
    make_chasm_barrier()
    make_dungeon_sentinel()
    make_steel_blade_icon()
    make_knight_vest_icon()
    print("[Floor2Art] All Dungeon Floor 2 assets generated successfully!")
