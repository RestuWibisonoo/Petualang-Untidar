#!/usr/bin/env python3
"""
generate_hud_icons.py
Generates 3 crisp 16x16 pixel-art HUD icons for the compact left Icon Hotbar:
  - assets/ui/icon_heavy_hud.png  (Golden-crimson sweeping greatsword cleave arc)
  - assets/ui/icon_guard_hud.png  (Sapphire-gold kite shield with specular sheen)
  - assets/ui/icon_bolt_hud.png   (Cyan-violet arcane star projectile bolt)
"""

import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = os.path.join(ROOT, "assets", "ui")


def make_heavy_icon() -> None:
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Sweeping amber-gold cleave arc
    d.arc([1, 2, 14, 14], start=200, end=20, fill=(255, 162, 46, 255), width=2)
    d.arc([2, 3, 13, 13], start=210, end=10, fill=(255, 232, 128, 255), width=1)
    # Diagonal heavy blade cutting through the arc
    for i in range(9):
        x = 12 - i
        y = 3 + i
        d.rectangle([x - 1, y - 1, x + 1, y + 1], fill=(34, 24, 32, 255))
    for i in range(8):
        x = 12 - i
        y = 3 + i
        d.point((x, y), fill=(246, 248, 255, 255))
        d.point((x + 1, y), fill=(255, 198, 72, 255))
    # Hilt
    d.line([3, 10, 6, 13], fill=(240, 178, 52, 255), width=1)
    d.rectangle([2, 12, 4, 14], fill=(142, 46, 48, 255))
    im.save(os.path.join(OUT, "icon_heavy_hud.png"))


def make_guard_icon() -> None:
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Kite shield outer gold border & dark outline
    pts_outer = [(3, 2), (12, 2), (12, 9), (8, 14), (7, 14), (3, 9)]
    d.polygon(pts_outer, fill=(242, 196, 68, 255), outline=(22, 28, 48, 255))
    # Royal sapphire shield face
    pts_inner = [(4, 3), (11, 3), (11, 8), (8, 12), (7, 12), (4, 8)]
    d.polygon(pts_inner, fill=(46, 118, 214, 255))
    # Bright cyan specular half + emblem cross
    d.polygon([(4, 3), (7, 3), (7, 12), (4, 8)], fill=(86, 178, 252, 255))
    d.line([7, 4, 7, 10], fill=(255, 232, 132, 255))
    d.line([8, 4, 8, 10], fill=(242, 196, 68, 255))
    d.line([5, 6, 10, 6], fill=(255, 232, 132, 255))
    im.save(os.path.join(OUT, "icon_guard_hud.png"))


def make_bolt_icon() -> None:
    im = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    # Violet outer arcane tail
    d.polygon([(2, 13), (6, 7), (13, 2), (9, 10)], fill=(154, 76, 246, 255), outline=(36, 16, 68, 255))
    # Bright cyan inner energy core
    d.polygon([(4, 11), (7, 7), (12, 3), (9, 8)], fill=(78, 224, 255, 255))
    # White-hot tip sparkle
    d.rectangle([10, 3, 12, 5], fill=(244, 252, 255, 255))
    d.point((13, 2), fill=(255, 255, 255, 255))
    d.point((5, 5), fill=(192, 132, 255, 255))
    d.point((11, 11), fill=(116, 232, 255, 255))
    im.save(os.path.join(OUT, "icon_bolt_hud.png"))


if __name__ == "__main__":
    make_heavy_icon()
    make_guard_icon()
    make_bolt_icon()
    print("[HudIcons] Generated icon_heavy_hud.png, icon_guard_hud.png, icon_bolt_hud.png")
