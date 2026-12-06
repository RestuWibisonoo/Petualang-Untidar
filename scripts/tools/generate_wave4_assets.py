#!/usr/bin/env python3
"""
generate_wave4_assets.py
Generates crisp 16-bit pixel-art assets for Wave 4 (Shop, New Items, Gold Coin, Arcane Bolt Skill):
- assets/items/stamina_tonic.png (24x24)
- assets/items/bandana_petualang.png (24x24)
- assets/items/jimat_untidar.png (24x24)
- assets/ui/icon_coin.png (16x16)
- assets/effects/arcane_bolt.png (16x16)
- assets/ui/touch_btn_skill.png (48x48)
"""

from __future__ import annotations
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
ITEMS_DIR = os.path.join(ROOT, "assets", "items")
UI_DIR = os.path.join(ROOT, "assets", "ui")
FX_DIR = os.path.join(ROOT, "assets", "effects")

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


def build_stamina_tonic() -> Image.Image:
    im = Image.new("RGBA", (24, 24), T)
    # Cork
    rect(im, 9, 2, 14, 5, (176, 122, 68, 255), outline=(64, 38, 22, 255))
    # Bottle neck
    rect(im, 8, 5, 15, 8, (186, 224, 242, 255), outline=(36, 56, 78, 255))
    # Flask bulb
    oval(im, 4, 8, 19, 21, (148, 206, 232, 255), outline=(30, 48, 72, 255))
    # Vibrant emerald-cyan stamina elixir inside
    oval(im, 6, 11, 17, 19, (38, 214, 154, 255), outline=(22, 126, 94, 255))
    rect(im, 7, 11, 16, 14, (86, 244, 194, 255))
    # Tiny lightning highlight
    px(im, 12, 13, (242, 255, 224, 255))
    px(im, 11, 14, (242, 255, 224, 255))
    px(im, 12, 15, (242, 255, 224, 255))
    px(im, 11, 16, (242, 255, 224, 255))
    # Glass specular reflection
    rect(im, 7, 10, 8, 12, (245, 254, 255, 255))
    return im


def build_bandana() -> Image.Image:
    im = Image.new("RGBA", (24, 24), T)
    # Flowing crimson tails on right
    poly(im, [(15, 11), (22, 14), (20, 17), (14, 14)], (178, 36, 46, 255), outline=(64, 14, 22, 255))
    poly(im, [(14, 13), (21, 19), (18, 21), (13, 15)], (146, 28, 38, 255), outline=(64, 14, 22, 255))
    # Main anime headband wrap
    oval(im, 3, 6, 18, 16, (214, 48, 56, 255), outline=(66, 16, 24, 255))
    oval(im, 5, 9, 16, 15, (158, 32, 42, 255))
    # Gold brow crest plate
    rect(im, 7, 7, 14, 11, (238, 194, 68, 255), outline=(92, 58, 18, 255))
    rect(im, 8, 8, 13, 9, (255, 236, 148, 255))
    px(im, 10, 9, (58, 136, 226, 255))
    px(im, 11, 9, (58, 136, 226, 255))
    # Knot
    oval(im, 14, 10, 18, 14, (226, 62, 68, 255), outline=(66, 16, 24, 255))
    return im


def build_jimat_untidar() -> Image.Image:
    im = Image.new("RGBA", (24, 24), T)
    # Cord loop at top
    d = ImageDraw.Draw(im)
    d.arc([7, 2, 16, 12], start=180, end=360, fill=(214, 168, 64, 255), width=2)
    # Ornate golden octagon medallion
    poly(
        im,
        [(12, 6), (18, 9), (19, 16), (12, 21), (5, 16), (6, 9)],
        (234, 184, 58, 255),
        outline=(84, 52, 16, 255),
    )
    poly(
        im,
        [(12, 8), (16, 10), (17, 15), (12, 19), (7, 15), (8, 10)],
        (46, 94, 186, 255),
        outline=(252, 226, 134, 255),
    )
    # Glowing sapphire/cyan inner core gem
    poly(im, [(12, 10), (15, 13), (12, 17), (9, 13)], (98, 222, 255, 255))
    px(im, 12, 12, (246, 254, 255, 255))
    px(im, 11, 13, (246, 254, 255, 255))
    return im


def build_icon_coin() -> Image.Image:
    im = Image.new("RGBA", (16, 16), T)
    oval(im, 2, 2, 13, 13, (238, 186, 48, 255), outline=(92, 56, 16, 255))
    oval(im, 4, 4, 11, 11, (254, 222, 96, 255), outline=(176, 122, 24, 255))
    rect(im, 7, 5, 8, 10, (255, 248, 198, 255))
    px(im, 5, 5, (255, 252, 224, 255))
    return im


def build_arcane_bolt() -> Image.Image:
    """16x16 glowing cyan-violet anime energy slash/bolt pointing right (+X)."""
    im = Image.new("RGBA", (16, 16), T)
    # Outer violet aura
    oval(im, 2, 3, 14, 12, (132, 74, 244, 150))
    # Sleek directional energy dart pointing right
    poly(
        im,
        [(1, 8), (6, 4), (15, 8), (6, 11)],
        (78, 214, 255, 255),
        outline=(44, 86, 184, 255),
    )
    poly(im, [(5, 8), (8, 6), (13, 8), (8, 9)], (236, 252, 255, 255))
    # Trailing spark specks
    px(im, 2, 5, (192, 136, 255, 220))
    px(im, 2, 10, (192, 136, 255, 220))
    return im


def build_touch_btn_skill() -> Image.Image:
    """48x48 crisp pixel-art Arcane Bolt touch button."""
    im = Image.new("RGBA", (48, 48), T)
    oval(im, 2, 2, 45, 45, (48, 28, 86, 218), outline=(156, 118, 255, 245))
    oval(im, 5, 5, 42, 42, (64, 38, 116, 225), outline=(104, 206, 255, 220))
    # Radiant arcane bolt dart inside button
    poly(
        im,
        [(10, 24), (20, 14), (39, 24), (20, 34)],
        (96, 226, 255, 255),
        outline=(26, 42, 92, 255),
    )
    poly(im, [(17, 24), (23, 19), (34, 24), (23, 29)], (242, 252, 255, 255))
    # Corner mana sparkles
    for sx, sy in ((13, 15), (15, 34), (31, 14), (32, 33)):
        rect(im, sx, sy, sx + 1, sy + 1, (254, 232, 126, 255))
    return im


def build_touch_btn_aoe() -> Image.Image:
    """48x48 crisp pixel-art Whirlwind Slash 360° touch button."""
    im = Image.new("RGBA", (48, 48), T)
    oval(im, 2, 2, 45, 45, (18, 64, 86, 222), outline=(92, 234, 255, 248))
    oval(im, 5, 5, 42, 42, (24, 88, 114, 228), outline=(254, 220, 102, 230))
    # Outer swirling slash arcs (upper-right & lower-left whirlwind blades)
    d = ImageDraw.Draw(im)
    d.arc((10, 10, 37, 37), start=205, end=355, fill=(138, 246, 255, 255), width=3)
    d.arc((10, 10, 37, 37), start=25, end=175, fill=(255, 224, 106, 255), width=3)
    d.arc((14, 14, 33, 33), start=220, end=340, fill=(238, 252, 255, 255), width=2)
    d.arc((14, 14, 33, 33), start=40, end=160, fill=(255, 248, 200, 255), width=2)
    # Center wind-vortex core + twin blade tips
    oval(im, 20, 20, 27, 27, (238, 252, 255, 255), outline=(44, 168, 214, 255))
    poly(im, [(35, 16), (40, 24), (33, 23)], (238, 252, 255, 255))
    poly(im, [(12, 31), (7, 23), (14, 24)], (255, 234, 134, 255))
    return im


def main() -> None:
    os.makedirs(ITEMS_DIR, exist_ok=True)
    os.makedirs(UI_DIR, exist_ok=True)
    os.makedirs(FX_DIR, exist_ok=True)

    outputs = [
        (os.path.join(ITEMS_DIR, "stamina_tonic.png"), build_stamina_tonic()),
        (os.path.join(ITEMS_DIR, "bandana_petualang.png"), build_bandana()),
        (os.path.join(ITEMS_DIR, "jimat_untidar.png"), build_jimat_untidar()),
        (os.path.join(UI_DIR, "icon_coin.png"), build_icon_coin()),
        (os.path.join(FX_DIR, "arcane_bolt.png"), build_arcane_bolt()),
        (os.path.join(UI_DIR, "touch_btn_skill.png"), build_touch_btn_skill()),
        (os.path.join(UI_DIR, "touch_btn_aoe.png"), build_touch_btn_aoe()),
    ]
    for path, img in outputs:
        img.save(path)
        print(f"Saved {os.path.relpath(path, ROOT)} ({img.width}x{img.height})")


if __name__ == "__main__":
    main()
