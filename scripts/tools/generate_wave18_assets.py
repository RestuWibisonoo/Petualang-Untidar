#!/usr/bin/env python3
"""
Wave 18 Pixel-Art Asset Generator — Aether Valkyrie Wings 4x4 Modular Back-Accessory Sheet (128x128).
Pure crisp pixel art (TEXTURE_FILTER_NEAREST, zero anti-aliasing).
Layout matches ModularVisuals 4x4 (32x32 per frame):
  Row 0: Down  | Row 1: Up  | Row 2: Right  | Row 3: Left
"""
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
EQUIP_DIR = os.path.join(ROOT, "assets", "characters", "equipment")

T = (0, 0, 0, 0)
OUT = (38, 28, 52, 255)
GOLD_DK = (196, 144, 34, 255)
GOLD = (248, 206, 74, 255)
GOLD_HI = (255, 244, 174, 255)
FEATHER = (244, 248, 255, 255)
FEATHER_SH = (198, 214, 242, 255)
AETHER = (138, 224, 255, 255)


def draw_wing_left(d: ImageDraw.ImageDraw, ax: int, ay: int, flap: int, spread: int = 1) -> None:
    """Draws the left seraphic wing extending leftwards from anchor (ax, ay)."""
    fy = ay + flap
    # Upper golden wing bone arch
    pts_outer = [
        (ax, fy + 2),
        (ax - 3 * spread, fy - 2),
        (ax - 8 * spread, fy - 4),
        (ax - 11 * spread, fy - 1),
        (ax - 9 * spread, fy + 4),
        (ax - 10 * spread, fy + 7),
        (ax - 6 * spread, fy + 10),
        (ax - 3 * spread, fy + 9),
        (ax, fy + 6),
    ]
    d.polygon(pts_outer, fill=FEATHER, outline=OUT)
    # Shadowed lower feathers
    d.line([(ax - 2, fy + 7), (ax - 6, fy + 9)], fill=FEATHER_SH)
    d.line([(ax - 4, fy + 5), (ax - 9, fy + 6)], fill=FEATHER_SH)
    d.line([(ax - 3, fy + 3), (ax - 9, fy + 2)], fill=FEATHER_SH)
    # Golden crest along upper ridge
    d.line([(ax - 1, fy + 1), (ax - 4, fy - 2), (ax - 8, fy - 3), (ax - 10, fy - 1)], fill=GOLD)
    d.point((ax - 7, fy - 3), fill=GOLD_HI)
    d.point((ax - 9, fy - 2), fill=GOLD_HI)
    # Aether glow accents at feather tips
    d.point((ax - 10, fy + 1), fill=AETHER)
    d.point((ax - 9, fy + 6), fill=AETHER)
    d.point((ax - 6, fy + 9), fill=GOLD)


def draw_wing_right(d: ImageDraw.ImageDraw, ax: int, ay: int, flap: int, spread: int = 1) -> None:
    """Draws the right seraphic wing extending rightwards from anchor (ax, ay)."""
    fy = ay + flap
    pts_outer = [
        (ax, fy + 2),
        (ax + 3 * spread, fy - 2),
        (ax + 8 * spread, fy - 4),
        (ax + 11 * spread, fy - 1),
        (ax + 9 * spread, fy + 4),
        (ax + 10 * spread, fy + 7),
        (ax + 6 * spread, fy + 10),
        (ax + 3 * spread, fy + 9),
        (ax, fy + 6),
    ]
    d.polygon(pts_outer, fill=FEATHER, outline=OUT)
    d.line([(ax + 2, fy + 7), (ax + 6, fy + 9)], fill=FEATHER_SH)
    d.line([(ax + 4, fy + 5), (ax + 9, fy + 6)], fill=FEATHER_SH)
    d.line([(ax + 3, fy + 3), (ax + 9, fy + 2)], fill=FEATHER_SH)
    d.line([(ax + 1, fy + 1), (ax + 4, fy - 2), (ax + 8, fy - 3), (ax + 10, fy - 1)], fill=GOLD)
    d.point((ax + 7, fy - 3), fill=GOLD_HI)
    d.point((ax + 9, fy - 2), fill=GOLD_HI)
    d.point((ax + 10, fy + 1), fill=AETHER)
    d.point((ax + 9, fy + 6), fill=AETHER)
    d.point((ax + 6, fy + 9), fill=GOLD)


def draw_side_wings(d: ImageDraw.ImageDraw, ox: int, oy: int, facing_right: bool, flap: int) -> None:
    """Swept-back layered wings for side profile (Row 2 Right / Row 3 Left)."""
    fy = oy + 12 + flap
    if facing_right:
        # Back wing slightly higher/further
        back_pts = [(ox + 13, fy + 1), (ox + 8, fy - 4), (ox + 3, fy - 2), (ox + 5, fy + 5), (ox + 11, fy + 6)]
        front_pts = [(ox + 14, fy + 2), (ox + 9, fy - 1), (ox + 4, fy + 2), (ox + 5, fy + 9), (ox + 10, fy + 10), (ox + 14, fy + 6)]
        d.polygon(back_pts, fill=FEATHER_SH, outline=OUT)
        d.polygon(front_pts, fill=FEATHER, outline=OUT)
        d.line([(ox + 13, fy + 2), (ox + 9, fy - 1), (ox + 5, fy + 1)], fill=GOLD)
        d.point((ox + 8, fy - 1), fill=GOLD_HI)
        d.point((ox + 5, fy + 8), fill=AETHER)
        d.point((ox + 13, fy + 4), fill=GOLD_DK)
    else:
        back_pts = [(ox + 18, fy + 1), (ox + 23, fy - 4), (ox + 28, fy - 2), (ox + 26, fy + 5), (ox + 20, fy + 6)]
        front_pts = [(ox + 17, fy + 2), (ox + 22, fy - 1), (ox + 27, fy + 2), (ox + 26, fy + 9), (ox + 21, fy + 10), (ox + 17, fy + 6)]
        d.polygon(back_pts, fill=FEATHER_SH, outline=OUT)
        d.polygon(front_pts, fill=FEATHER, outline=OUT)
        d.line([(ox + 18, fy + 2), (ox + 22, fy - 1), (ox + 26, fy + 1)], fill=GOLD)
        d.point((ox + 23, fy - 1), fill=GOLD_HI)
        d.point((ox + 26, fy + 8), fill=AETHER)
        d.point((ox + 18, fy + 4), fill=GOLD_DK)


def gen_valkyrie_wings_sheet() -> Image.Image:
    im = Image.new("RGBA", (128, 128), T)
    d = ImageDraw.Draw(im)
    flap_cycle = [0, -1, 1, -1]

    for col in range(4):
        ox = col * 32
        fl = flap_cycle[col]

        # Row 0: Down (wings fanned behind character shoulders)
        draw_wing_left(d, ox + 12, 13, fl)
        draw_wing_right(d, ox + 19, 13, fl)

        # Row 1: Up (full back view with central golden clasp)
        draw_wing_left(d, ox + 13, 32 + 13, fl)
        draw_wing_right(d, ox + 18, 32 + 13, fl)
        d.rectangle([ox + 14, 32 + 15 + fl, ox + 17, 32 + 18 + fl], fill=GOLD, outline=OUT)
        d.point((ox + 15, 32 + 16 + fl), fill=AETHER)
        d.point((ox + 16, 32 + 16 + fl), fill=GOLD_HI)

        # Row 2: Right
        draw_side_wings(d, ox, 64, True, fl)

        # Row 3: Left
        draw_side_wings(d, ox, 96, False, fl)

    return im


def main() -> None:
    os.makedirs(EQUIP_DIR, exist_ok=True)
    out_path = os.path.join(EQUIP_DIR, "aether_valkyrie_wings_sheet.png")
    gen_valkyrie_wings_sheet().save(out_path, "PNG")
    print(f"Generated Wave 18 Valkyrie Wings modular sheet: {out_path} (128x128)")


if __name__ == "__main__":
    main()
