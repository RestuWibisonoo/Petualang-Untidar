#!/usr/bin/env python3
"""
generate_ui_and_vfx_assets.py
Generates cohesive 16-bit pixel-art UI kit, character portraits, main menu backdrop & logo,
touchscreen joystick/buttons, and combat/quest VFX sprites for Petualang Untidar.
Theme: Untidar Royal Navy & Antique Gold.
"""

import math
import os
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
UI_DIR = os.path.join(ROOT, "assets", "ui")
FX_DIR = os.path.join(ROOT, "assets", "effects")
PREVIEW_PATH = "/Users/restuwibisono/.gemini/antigravity/brain/7c959325-c427-4366-a620-f280a514e145/scratch/ui_and_vfx_preview.png"

os.makedirs(UI_DIR, exist_ok=True)
os.makedirs(FX_DIR, exist_ok=True)

# Palette — Untidar Royal Navy & Antique Gold
OUTLINE = (12, 16, 26, 255)
NAVY_DARK = (16, 23, 40, 242)
NAVY_MID = (26, 39, 68, 255)
NAVY_LIGHT = (44, 67, 112, 255)
NAVY_BRIGHT = (68, 102, 158, 255)

GOLD_BRIGHT = (255, 226, 118, 255)
GOLD_MAIN = (232, 178, 56, 255)
GOLD_MID = (184, 128, 34, 255)
GOLD_DARK = (116, 74, 20, 255)

SLATE_BRIGHT = (146, 182, 224, 255)
SLATE_MAIN = (86, 122, 166, 255)
SLATE_DARK = (42, 62, 92, 255)

CRIMSON_BRIGHT = (242, 104, 104, 255)
CRIMSON_MAIN = (196, 54, 58, 255)
CRIMSON_DARK = (112, 24, 30, 255)
CRIMSON_BG = (34, 12, 16, 245)


def px(img: Image.Image, x: int, y: int, c: tuple) -> None:
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), c)


def rect(img: Image.Image, x0: int, y0: int, x1: int, y1: int, c: tuple) -> None:
    d = ImageDraw.Draw(img)
    d.rectangle([x0, y0, x1, y1], fill=c)


def draw_9slice_panel(
    w: int,
    h: int,
    bg: tuple,
    outer_hi: tuple,
    outer_mid: tuple,
    outer_lo: tuple,
    rivet: tuple,
    cut_corners: bool = True,
) -> Image.Image:
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    # Fill interior
    rect(img, 2, 2, w - 3, h - 3, bg)
    # Subtle inner vignette line
    inner_line = (min(255, bg[0] + 14), min(255, bg[1] + 18), min(255, bg[2] + 28), bg[3])
    for x in range(5, w - 5):
        px(img, x, 5, inner_line)
        px(img, x, h - 6, (max(0, bg[0] - 8), max(0, bg[1] - 8), max(0, bg[2] - 8), bg[3]))
    for y in range(5, h - 5):
        px(img, 5, y, inner_line)
        px(img, w - 6, y, (max(0, bg[0] - 8), max(0, bg[1] - 8), max(0, bg[2] - 8), bg[3]))

    # Outer dark border
    for x in range(1, w - 1):
        px(img, x, 0, OUTLINE)
        px(img, x, h - 1, OUTLINE)
    for y in range(1, h - 1):
        px(img, 0, y, OUTLINE)
        px(img, w - 1, y, OUTLINE)

    # Metallic frame bands (3px thick)
    # Top & Left highlight
    for x in range(2, w - 2):
        px(img, x, 1, outer_hi)
        px(img, x, 2, outer_mid)
        px(img, x, 3, outer_lo)
        px(img, x, 4, OUTLINE)
    for y in range(2, h - 2):
        px(img, 1, y, outer_hi)
        px(img, 2, y, outer_mid)
        px(img, 3, y, outer_lo)
        px(img, 4, y, OUTLINE)
    # Bottom & Right shadow bevel
    for x in range(2, w - 2):
        px(img, x, h - 2, outer_lo)
        px(img, x, h - 3, outer_mid)
        px(img, x, h - 4, outer_lo)
        px(img, x, h - 5, OUTLINE)
    for y in range(2, h - 2):
        px(img, w - 2, y, outer_lo)
        px(img, w - 3, y, outer_mid)
        px(img, w - 4, y, outer_lo)
        px(img, w - 5, y, OUTLINE)

    # Ornate corner medallions (6x6 corners)
    corners = [(1, 1), (w - 6, 1), (1, h - 6), (w - 6, h - 6)]
    for cx, cy in corners:
        rect(img, cx, cy, cx + 4, cy + 4, outer_mid)
        px(img, cx + 1, cy + 1, outer_hi)
        px(img, cx + 2, cy + 2, rivet)
        px(img, cx + 3, cy + 3, outer_lo)
        px(img, cx + 4, cy + 4, OUTLINE)
        if cx == 1:
            px(img, cx, cy + 4, OUTLINE)
        if cy == 1:
            px(img, cx + 4, cy, OUTLINE)

    if cut_corners:
        for cx, cy in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1)]:
            px(img, cx, cy, (0, 0, 0, 0))
            px(img, 1 if cx == 0 else w - 2, 1 if cy == 0 else h - 2, OUTLINE)

    return img


def draw_button(w: int, h: int, top_c: tuple, mid_c: tuple, bot_c: tuple, border_hi: tuple, border_lo: tuple) -> Image.Image:
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    # Fill gradient
    for y in range(2, h - 2):
        t = (y - 2) / max(1, h - 5)
        if t < 0.35:
            c = top_c
        elif t < 0.78:
            c = mid_c
        else:
            c = bot_c
        for x in range(2, w - 2):
            px(img, x, y, c)
    # Outline
    for x in range(2, w - 2):
        px(img, x, 0, OUTLINE)
        px(img, x, h - 1, OUTLINE)
    for y in range(2, h - 2):
        px(img, 0, y, OUTLINE)
        px(img, w - 1, y, OUTLINE)
    # Corner pixels
    for cx, cy in [(1, 1), (w - 2, 1), (1, h - 2), (w - 2, h - 2)]:
        px(img, cx, cy, OUTLINE)
    # Inner bevel
    for x in range(2, w - 2):
        px(img, x, 1, border_hi)
        px(img, x, h - 2, border_lo)
    for y in range(2, h - 2):
        px(img, 1, y, border_hi)
        px(img, w - 2, y, border_lo)
    # Corner highlight dots
    px(img, 2, 2, GOLD_BRIGHT if border_hi == GOLD_MAIN else border_hi)
    px(img, w - 3, 2, border_hi)
    return img


def draw_slot(selected: bool) -> Image.Image:
    w = h = 32
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    bg = (22, 30, 48, 235) if not selected else (38, 48, 72, 245)
    rect(img, 2, 2, w - 3, h - 3, bg)
    # Inner shadow
    for x in range(3, w - 3):
        px(img, x, 3, (12, 17, 29, 255))
        px(img, x, h - 4, (36, 48, 74, 255))
    for y in range(3, h - 3):
        px(img, 3, y, (12, 17, 29, 255))
        px(img, w - 4, y, (36, 48, 74, 255))

    b_hi = GOLD_BRIGHT if selected else SLATE_MAIN
    b_lo = GOLD_MID if selected else SLATE_DARK
    for x in range(1, w - 1):
        px(img, x, 0, OUTLINE)
        px(img, x, h - 1, OUTLINE)
        px(img, x, 1, b_hi)
        px(img, x, h - 2, b_lo)
    for y in range(1, h - 1):
        px(img, 0, y, OUTLINE)
        px(img, w - 1, y, OUTLINE)
        px(img, 1, y, b_hi)
        px(img, w - 2, y, b_lo)
    if selected:
        # Gold inner bracket accents
        for dx, dy in [(2, 2), (3, 2), (2, 3), (w - 3, 2), (w - 4, 2), (w - 3, 3),
                       (2, h - 3), (3, h - 3), (2, h - 4), (w - 3, h - 3), (w - 4, h - 3), (w - 3, h - 4)]:
            px(img, dx, dy, GOLD_BRIGHT)
    return img


def draw_bar_frame() -> Image.Image:
    w, h = 32, 12
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    rect(img, 2, 2, w - 3, h - 3, (14, 18, 28, 245))
    for x in range(2, w - 2):
        px(img, x, 2, (8, 11, 18, 255))
    for x in range(1, w - 1):
        px(img, x, 0, OUTLINE)
        px(img, x, h - 1, OUTLINE)
        px(img, x, 1, SLATE_MAIN)
        px(img, x, h - 2, SLATE_DARK)
    for y in range(1, h - 1):
        px(img, 0, y, OUTLINE)
        px(img, w - 1, y, OUTLINE)
        px(img, 1, y, SLATE_MAIN)
        px(img, w - 2, y, SLATE_DARK)
    return img


def draw_bar_fill(c_hi: tuple, c_mid: tuple, c_lo: tuple) -> Image.Image:
    w, h = 16, 8
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for x in range(w):
        px(img, x, 0, c_hi)
        px(img, x, 1, c_hi if x % 4 != 0 else (min(255, c_hi[0] + 25), min(255, c_hi[1] + 25), min(255, c_hi[2] + 25), 255))
        for y in range(2, 6):
            px(img, x, y, c_mid)
        px(img, x, 6, c_lo)
        px(img, x, 7, c_lo)
    return img


def draw_16_icon(pattern: list[str], cmap: dict[str, tuple]) -> Image.Image:
    img = Image.new("RGBA", (16, 16), (0, 0, 0, 0))
    for y, row in enumerate(pattern):
        for x, ch in enumerate(row):
            if ch in cmap:
                px(img, x, y, cmap[ch])
    return img


def generate_icons() -> dict[str, Image.Image]:
    icons = {}
    icons["icon_heart.png"] = draw_16_icon([
        "................",
        "................",
        "..ooo....ooo....",
        ".oHHHo..oRRRo...",
        "oHWWWRooRRRRRo..",
        "oHWRRRRRRRRRRo..",
        "oRRRRRRRRRRRRo..",
        "oRRRRRRRRRRDDo..",
        ".oRRRRRRRRDDo...",
        "..oRRRRRRDDo....",
        "...oRRRRDDo.....",
        "....oRRDDo......",
        ".....oDDo.......",
        "......oo........",
        "................",
        "................",
    ], {
        "o": OUTLINE,
        "W": (255, 224, 224, 255),
        "H": (255, 118, 124, 255),
        "R": (224, 48, 62, 255),
        "D": (148, 22, 34, 255),
    })

    icons["icon_stamina.png"] = draw_16_icon([
        "................",
        ".......oooo.....",
        "......oYYGo.....",
        ".....oYYGGo.....",
        "....oYYGGo......",
        "...oYYGGoooo....",
        "..oYYGGGGGGGo...",
        "..ooGGGGGGGo....",
        ".....ooGGGo.....",
        "......oGGo......",
        ".....oGDo.......",
        "....oGDo........",
        "...oDDo.........",
        "...ooo..........",
        "................",
        "................",
    ], {
        "o": OUTLINE,
        "Y": (215, 255, 150, 255),
        "G": (68, 214, 116, 255),
        "D": (28, 134, 68, 255),
    })

    icons["icon_exp.png"] = draw_16_icon([
        "................",
        ".......oo.......",
        "......oWWo......",
        "......oYYo......",
        ".....oYYYYo.....",
        ".ooooYYYYYYoooo.",
        "oWWYYYYYYYYYYGGo",
        ".ooYYYYYYYYGGoo.",
        "...oYYYYYYGGo...",
        "...oYYYYGGGo....",
        "..oYYYooGGGGo...",
        "..oYoo..ooGGo...",
        "..oo......oo....",
        "................",
        "................",
        "................",
    ], {
        "o": OUTLINE,
        "W": (255, 250, 210, 255),
        "Y": GOLD_BRIGHT,
        "G": GOLD_MAIN,
    })

    icons["icon_pause.png"] = draw_16_icon([
        "................",
        "................",
        "...oooo..oooo...",
        "..oYYYYooYYYYo..",
        "..oYGGYoYGGYo...",
        "..oYGGYoYGGYo...",
        "..oYGGYoYGGYo...",
        "..oYGGYoYGGYo...",
        "..oYGGYoYGGYo...",
        "..oYGGYoYGGYo...",
        "..oYGGYoYGGYo...",
        "..oYDDYoYDDYo...",
        "...oooo..oooo...",
        "................",
        "................",
        "................",
    ], {"o": OUTLINE, "Y": GOLD_BRIGHT, "G": GOLD_MAIN, "D": GOLD_DARK})

    icons["icon_quest.png"] = draw_16_icon([
        "................",
        "...oooooooooo...",
        "..oPPPPPPPPPPo..",
        ".oPWPPPPPPPPPPo.",
        "..ooPPPPPPPPoo..",
        "...oPPttttPPo...",
        "...oPPPPPPPPo...",
        "...oPPttttPPo...",
        "...oPPPPPPPPo...",
        "...oPPttRPPPo...",
        "...oPPPRRRPPo...",
        "..ooPPPPPPPPoo..",
        ".oDDDDDDDDDDDDo.",
        "..oooooooooooo..",
        "................",
        "................",
    ], {
        "o": OUTLINE,
        "W": (255, 248, 226, 255),
        "P": (236, 214, 168, 255),
        "D": (182, 148, 96, 255),
        "t": (118, 86, 52, 255),
        "R": (204, 48, 56, 255),
    })

    icons["icon_bag.png"] = draw_16_icon([
        "................",
        ".....oooooo.....",
        "....oBBLLBBo....",
        ".....ooGGoo.....",
        "...oooBBBBooo...",
        "..oBBLBBBBBBBo..",
        ".oBBLBBBBBBBBBo.",
        ".oBBBBBGGGBBBBo.",
        ".oBBBBBGGBBBBBo.",
        ".oBBBBBBBBBBBBo.",
        ".oBBDDDDDDDDDBo.",
        ".oBDDDDDDDDDDBo.",
        "..oDDDDDDDDDDo..",
        "...oooooooooo...",
        "................",
        "................",
    ], {
        "o": OUTLINE,
        "L": (202, 138, 76, 255),
        "B": (152, 92, 44, 255),
        "D": (98, 56, 26, 255),
        "G": GOLD_BRIGHT,
    })

    icons["icon_sword_hud.png"] = draw_16_icon([
        "................",
        "...........ooo..",
        "..........oWWSo.",
        ".........oWSSo..",
        "........oWSSo...",
        ".......oWSSo....",
        "......oWSSo.....",
        ".....oWSSo......",
        "...ooWSSo.......",
        "..oGGGSGo.......",
        "...oBGGGo.......",
        "..oBBoo.........",
        ".oGGo...........",
        "..oo............",
        "................",
        "................",
    ], {
        "o": OUTLINE,
        "W": (244, 250, 255, 255),
        "S": (166, 188, 214, 255),
        "G": GOLD_MAIN,
        "B": (124, 72, 34, 255),
    })

    icons["icon_dodge_hud.png"] = draw_16_icon([
        "................",
        "................",
        ".....oooooo.....",
        "...ooCCCCCCoo...",
        "..oCCWWWWWWCCo..",
        ".oo..ooooooCCo..",
        "..oooo....oCCo..",
        ".oCCCCooooCCo...",
        "..ooooCCCCCCo...",
        ".....oCCWWCCo...",
        "...ooCCCCCCo....",
        "..oCCCCCCoo.....",
        "...oooooo.......",
        "................",
        "................",
        "................",
    ], {
        "o": OUTLINE,
        "W": (224, 255, 255, 255),
        "C": (82, 224, 198, 255),
    })

    icons["icon_interact_hud.png"] = draw_16_icon([
        "................",
        "...oooooooooo...",
        "..oWWWWWWWWWWo..",
        ".oWWYYYYYYYYWWo.",
        ".oWYYYYooYYYYWo.",
        ".oWYYYYooYYYYWo.",
        ".oWYYYYooYYYYWo.",
        ".oWYYYYYYYYYYWo.",
        ".oWYYYYooYYYYWo.",
        ".oWWYYYYYYYYWWo.",
        "..oooWWWWWWooo..",
        "....oWWooo......",
        "...oWWo.........",
        "...ooo..........",
        "................",
        "................",
    ], {
        "o": OUTLINE,
        "W": (255, 250, 232, 255),
        "Y": GOLD_BRIGHT,
    })

    for fname, im in icons.items():
        im.save(os.path.join(UI_DIR, fname))
    return icons


def draw_portrait_frame(bg_top: tuple, bg_bot: tuple) -> Image.Image:
    w = h = 48
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    for y in range(3, h - 3):
        t = (y - 3) / (h - 7)
        c = tuple(int(bg_top[i] * (1 - t) + bg_bot[i] * t) for i in range(3)) + (255,)
        for x in range(3, w - 3):
            px(img, x, y, c)
    return img


def finish_portrait_border(img: Image.Image, hi: tuple, mid: tuple, lo: tuple) -> Image.Image:
    w, h = img.size
    for x in range(1, w - 1):
        px(img, x, 0, OUTLINE)
        px(img, x, h - 1, OUTLINE)
        px(img, x, 1, hi)
        px(img, x, 2, mid)
        px(img, x, h - 2, lo)
        px(img, x, h - 3, mid)
    for y in range(1, h - 1):
        px(img, 0, y, OUTLINE)
        px(img, w - 1, y, OUTLINE)
        px(img, 1, y, hi)
        px(img, 2, y, mid)
        px(img, w - 2, y, lo)
        px(img, w - 3, y, mid)
    for cx, cy in [(1, 1), (w - 3, 1), (1, h - 3), (w - 3, h - 3)]:
        rect(img, cx, cy, cx + 1, cy + 1, GOLD_BRIGHT)
    return img


def generate_portraits() -> dict[str, Image.Image]:
    out = {}

    # 1. Player Portrait (Petualang Untidar)
    p = draw_portrait_frame((28, 52, 92), (16, 26, 48))
    d = ImageDraw.Draw(p)
    # Alma mater gold-navy shoulders
    d.rounded_rectangle([8, 32, 39, 45], radius=6, fill=(26, 46, 86, 255), outline=OUTLINE)
    # Gold lapels & Untidar trim
    d.polygon([(14, 33), (20, 44), (11, 44)], fill=GOLD_MAIN)
    d.polygon([(33, 33), (27, 44), (36, 44)], fill=GOLD_MAIN)
    # White inner shirt
    d.polygon([(20, 34), (27, 34), (24, 44)], fill=(238, 242, 250, 255))
    # Crimson-gold scarf
    d.rounded_rectangle([14, 30, 33, 37], radius=3, fill=(196, 42, 52, 255), outline=OUTLINE)
    d.rectangle([16, 33, 31, 34], fill=GOLD_BRIGHT)
    d.rectangle([28, 35, 32, 43], fill=(176, 34, 44, 255), outline=OUTLINE)
    # Neck
    d.rectangle([21, 27, 26, 31], fill=(232, 186, 150, 255))
    # Face
    d.rounded_rectangle([14, 11, 33, 29], radius=6, fill=(246, 206, 172, 255), outline=OUTLINE)
    # Cheek blush & chin shade
    d.rectangle([16, 23, 18, 24], fill=(236, 166, 152, 255))
    d.rectangle([29, 23, 31, 24], fill=(236, 166, 152, 255))
    d.rectangle([18, 27, 29, 28], fill=(218, 170, 136, 255))
    # Eyes
    d.rectangle([17, 19, 20, 22], fill=(24, 32, 48, 255))
    d.rectangle([27, 19, 30, 22], fill=(24, 32, 48, 255))
    px(p, 18, 19, (255, 255, 255, 255))
    px(p, 28, 19, (255, 255, 255, 255))
    # Confident smile
    d.line([(21, 25), (26, 25)], fill=(154, 88, 66, 255))
    # Hair (rich dark brown with warm specular)
    d.rounded_rectangle([12, 6, 35, 18], radius=6, fill=(68, 42, 28, 255), outline=OUTLINE)
    d.rectangle([12, 13, 15, 22], fill=(56, 34, 22, 255))
    d.rectangle([32, 13, 35, 22], fill=(56, 34, 22, 255))
    # Bangs
    d.polygon([(14, 12), (20, 16), (24, 12), (29, 16), (34, 12), (34, 10), (14, 10)], fill=(76, 48, 32, 255))
    d.line([(17, 9), (28, 9)], fill=(122, 82, 54, 255))
    # Gold headband / pin accent
    d.rectangle([14, 11, 33, 12], fill=GOLD_MAIN)
    finish_portrait_border(p, GOLD_BRIGHT, GOLD_MAIN, GOLD_DARK)
    p.save(os.path.join(UI_DIR, "portrait_player.png"))
    out["portrait_player.png"] = p

    # 2. Prof. Untidar NPC Portrait
    n = draw_portrait_frame((30, 64, 72), (16, 30, 42))
    d = ImageDraw.Draw(n)
    # Academic navy robe & gold stole
    d.rounded_rectangle([8, 32, 39, 45], radius=6, fill=(24, 36, 62, 255), outline=OUTLINE)
    d.rectangle([15, 32, 19, 44], fill=GOLD_MAIN)
    d.rectangle([28, 32, 32, 44], fill=GOLD_MAIN)
    d.rectangle([20, 33, 27, 44], fill=(230, 234, 244, 255))
    d.line([(23, 34), (23, 43)], fill=(176, 38, 48, 255), width=2)
    # Face
    d.rounded_rectangle([15, 11, 32, 29], radius=6, fill=(242, 202, 168, 255), outline=OUTLINE)
    # Silver hair & beard
    d.rounded_rectangle([13, 6, 34, 16], radius=5, fill=(198, 208, 224, 255), outline=OUTLINE)
    d.rectangle([13, 14, 16, 22], fill=(176, 188, 206, 255))
    d.rectangle([31, 14, 34, 22], fill=(176, 188, 206, 255))
    d.line([(17, 8), (30, 8)], fill=(236, 242, 252, 255))
    # Neat goatee & mustache
    d.rectangle([19, 24, 28, 26], fill=(192, 202, 218, 255))
    d.polygon([(20, 27), (27, 27), (24, 31)], fill=(182, 192, 210, 255))
    # Gold-rimmed glasses + cyan lens reflection + clear eyes
    d.rectangle([16, 18, 22, 22], fill=(168, 232, 246, 255), outline=GOLD_MAIN)
    d.rectangle([25, 18, 31, 22], fill=(168, 232, 246, 255), outline=GOLD_MAIN)
    px(n, 23, 20, GOLD_MAIN)
    px(n, 24, 20, GOLD_MAIN)
    d.rectangle([18, 19, 19, 21], fill=(24, 32, 48, 255))
    d.rectangle([27, 19, 28, 21], fill=(24, 32, 48, 255))
    px(n, 17, 19, (255, 255, 255, 255))
    px(n, 26, 19, (255, 255, 255, 255))
    finish_portrait_border(n, GOLD_BRIGHT, GOLD_MAIN, GOLD_DARK)
    n.save(os.path.join(UI_DIR, "portrait_npc_guide.png"))
    out["portrait_npc_guide.png"] = n

    # 3. Boss Gorgon Portrait
    b = draw_portrait_frame((72, 18, 28), (22, 8, 16))
    d = ImageDraw.Draw(b)
    # Armored obsidian shoulders
    d.rounded_rectangle([7, 32, 40, 45], radius=6, fill=(42, 34, 54, 255), outline=OUTLINE)
    d.polygon([(12, 33), (24, 42), (35, 33)], fill=GOLD_MID)
    # Horns
    d.polygon([(13, 18), (6, 7), (17, 12)], fill=(72, 58, 86, 255), outline=OUTLINE)
    d.polygon([(34, 18), (41, 7), (30, 12)], fill=(72, 58, 86, 255), outline=OUTLINE)
    # Head
    d.rounded_rectangle([14, 12, 33, 32], radius=5, fill=(64, 52, 78, 255), outline=OUTLINE)
    # Golden crown
    d.polygon([(15, 13), (17, 7), (21, 11), (24, 6), (27, 11), (31, 7), (32, 13)], fill=GOLD_MAIN, outline=OUTLINE)
    px(b, 24, 9, CRIMSON_BRIGHT)
    # Glowing fierce eyes
    d.rectangle([17, 20, 21, 22], fill=(255, 72, 48, 255))
    d.rectangle([26, 20, 30, 22], fill=(255, 72, 48, 255))
    px(b, 19, 21, (255, 240, 140, 255))
    px(b, 28, 21, (255, 240, 140, 255))
    # Fang grimace
    d.rectangle([19, 26, 28, 28], fill=(28, 12, 20, 255))
    px(b, 20, 27, (240, 236, 226, 255))
    px(b, 27, 27, (240, 236, 226, 255))
    finish_portrait_border(b, CRIMSON_BRIGHT, CRIMSON_MAIN, CRIMSON_DARK)
    b.save(os.path.join(UI_DIR, "portrait_boss_gorgon.png"))
    out["portrait_boss_gorgon.png"] = b

    return out


def generate_title_and_bg() -> tuple[Image.Image, Image.Image]:
    # 1. Main Menu Background (320x180 pixel-art Untidar twilight campus landscape)
    w, h = 320, 180
    bg = Image.new("RGBA", (w, h), (14, 20, 38, 255))
    d = ImageDraw.Draw(bg)

    # Sky gradient (deep twilight navy -> indigo -> warm Magelang golden dusk)
    sky_stops = [
        (0, (12, 18, 42)),
        (55, (24, 38, 76)),
        (95, (74, 58, 98)),
        (118, (186, 108, 72)),
        (132, (242, 186, 94)),
    ]
    for y in range(134):
        for i in range(len(sky_stops) - 1):
            y0, c0 = sky_stops[i]
            y1, c1 = sky_stops[i + 1]
            if y0 <= y <= y1:
                t = (y - y0) / max(1, y1 - y0)
                c = tuple(int(c0[k] * (1 - t) + c1[k] * t) for k in range(3)) + (255,)
                d.line([(0, y), (w - 1, y)], fill=c)
                break

    # Twinkling stars in upper sky
    stars = [
        (24, 14), (58, 26), (92, 11), (138, 22), (176, 15), (214, 29),
        (256, 12), (294, 24), (42, 44), (112, 38), (234, 42), (282, 36),
    ]
    for sx, sy in stars:
        px(bg, sx, sy, (255, 246, 204, 255))
        if sx % 2 == 0:
            px(bg, sx - 1, sy, (186, 204, 242, 180))
            px(bg, sx + 1, sy, (186, 204, 242, 180))

    # Setting golden sun glow
    d.ellipse([136, 98, 184, 146], fill=(255, 224, 128, 255))
    d.ellipse([144, 106, 176, 138], fill=(255, 246, 198, 255))

    # Distant Mount Tidar / hills silhouette
    hill_pts = [(0, 134), (0, 112), (38, 98), (78, 110), (122, 92), (160, 104),
                (206, 88), (252, 106), (294, 94), (320, 108), (320, 134)]
    d.polygon(hill_pts, fill=(36, 38, 66, 255))

    # Midground Untidar Campus Building (GKB & Clocktower) silhouette
    d.rectangle([58, 102, 262, 136], fill=(22, 30, 52, 255))
    # Roof & pediment
    d.polygon([(50, 104), (160, 86), (270, 104)], fill=(30, 40, 68, 255))
    d.rectangle([144, 72, 176, 104], fill=(26, 34, 58, 255))
    d.polygon([(140, 74), (160, 58), (180, 74)], fill=GOLD_DARK)
    # Warm glowing campus windows
    for wx in range(72, 248, 16):
        if 140 <= wx <= 176:
            continue
        d.rectangle([wx, 110, wx + 7, 119], fill=(255, 208, 102, 255))
        d.rectangle([wx, 123, wx + 7, 131], fill=(238, 176, 76, 255))
    # Central tower clock/emblem glow
    d.ellipse([154, 79, 166, 91], fill=GOLD_BRIGHT)

    # Foreground campus lawn & cobblestone pathway
    d.rectangle([0, 134, w, h], fill=(28, 56, 42, 255))
    for y in range(134, h, 4):
        d.line([(0, y), (w, y)], fill=(22, 46, 36, 255))
    # Perspective cobblestone avenue leading toward campus
    d.polygon([(136, 134), (184, 134), (242, 180), (78, 180)], fill=(86, 84, 92, 255))
    d.polygon([(144, 134), (176, 134), (222, 180), (98, 180)], fill=(108, 104, 112, 255))
    for y in range(138, 178, 6):
        d.line([(120 - (y - 134), y), (200 + (y - 134), y)], fill=(72, 70, 78, 255))

    # Flanking pixel trees & warm campus lanterns
    for tx in [18, 44, 274, 300]:
        d.rectangle([tx - 3, 126, tx + 3, 146], fill=(64, 40, 26, 255))
        d.ellipse([tx - 16, 100, tx + 16, 132], fill=(20, 44, 36, 255))
        d.ellipse([tx - 12, 96, tx + 10, 120], fill=(32, 68, 48, 255))
    for lx in [92, 228]:
        d.rectangle([lx - 1, 122, lx + 1, 148], fill=(32, 38, 52, 255))
        d.ellipse([lx - 7, 113, lx + 7, 127], fill=(255, 212, 108, 70))
        d.rectangle([lx - 2, 118, lx + 2, 123], fill=GOLD_BRIGHT)

    bg.save(os.path.join(UI_DIR, "main_menu_bg.png"))

    # 2. Title Logo Emblem Crest (220x52) — Ornate shield + crossed swords + gold banner ribbon
    lw, lh = 220, 52
    logo = Image.new("RGBA", (lw, lh), (0, 0, 0, 0))
    dl = ImageDraw.Draw(logo)

    # Crossed golden-hilted blades behind crest
    cx, cy = lw // 2, 18
    for sign in (-1, 1):
        for step in range(28):
            bx = cx + sign * (step - 10)
            by = cy + int(step * 0.48) - 8
            px(logo, bx, by - 1, OUTLINE)
            px(logo, bx, by, (236, 244, 255, 255))
            px(logo, bx, by + 1, (164, 184, 212, 255))
            px(logo, bx, by + 2, OUTLINE)
        # Golden pommel at outer top tip
        px(logo, cx + sign * (-11), cy - 9, GOLD_BRIGHT)
        px(logo, cx + sign * (-12), cy - 9, GOLD_MAIN)

    # Heraldic ribbon wings
    dl.polygon([(16, 18), (lw - 16, 18), (lw - 8, 30), (lw - 16, 42), (16, 42), (24, 30)],
               fill=NAVY_MID, outline=OUTLINE)
    dl.rectangle([24, 20, lw - 24, 40], fill=NAVY_DARK, outline=GOLD_MAIN)
    dl.line([(26, 21), (lw - 26, 21)], fill=GOLD_BRIGHT)
    dl.line([(26, 39), (lw - 26, 39)], fill=GOLD_DARK)

    # Decorative ribbon tails
    dl.polygon([(4, 24), (24, 22), (24, 38), (4, 36), (12, 30)], fill=CRIMSON_MAIN, outline=OUTLINE)
    dl.polygon([(lw - 4, 24), (lw - 24, 22), (lw - 24, 38), (lw - 4, 36), (lw - 12, 30)], fill=CRIMSON_MAIN, outline=OUTLINE)

    # Central golden Untidar crest medallion at top center
    shield = [(cx - 14, 5), (cx + 14, 5), (cx + 14, 18), (cx, 28), (cx - 14, 18)]
    dl.polygon(shield, fill=GOLD_MAIN, outline=OUTLINE)
    inner_shield = [(cx - 10, 8), (cx + 10, 8), (cx + 10, 17), (cx, 24), (cx - 10, 17)]
    dl.polygon(inner_shield, fill=NAVY_MID, outline=GOLD_BRIGHT)
    # 5-point star / compass spark inside shield
    dl.rectangle([cx - 1, 10, cx + 1, 20], fill=GOLD_BRIGHT)
    dl.rectangle([cx - 5, 14, cx + 5, 16], fill=GOLD_BRIGHT)
    px(logo, cx, 15, (255, 255, 230, 255))

    # Corner gold studs on banner
    for bx in [28, lw - 29]:
        for by in [23, 36]:
            px(logo, bx, by, GOLD_BRIGHT)

    logo.save(os.path.join(UI_DIR, "title_logo.png"))
    return bg, logo


def generate_touch_controls() -> dict[str, Image.Image]:
    out = {}

    # Joystick base (64x64)
    jb = Image.new("RGBA", (64, 64), (0, 0, 0, 0))
    dj = ImageDraw.Draw(jb)
    dj.ellipse([2, 2, 61, 61], fill=(16, 24, 42, 150), outline=OUTLINE)
    dj.ellipse([4, 4, 59, 59], outline=SLATE_MAIN, width=2)
    dj.ellipse([8, 8, 55, 55], outline=(38, 56, 86, 180), width=1)
    # 4 cardinal chevron arrows
    dj.polygon([(32, 9), (27, 15), (37, 15)], fill=GOLD_MAIN)
    dj.polygon([(32, 54), (27, 48), (37, 48)], fill=GOLD_MAIN)
    dj.polygon([(9, 32), (15, 27), (15, 37)], fill=GOLD_MAIN)
    dj.polygon([(54, 32), (48, 27), (48, 37)], fill=GOLD_MAIN)
    jb.save(os.path.join(UI_DIR, "joystick_base.png"))
    out["joystick_base.png"] = jb

    # Joystick knob (28x28)
    jk = Image.new("RGBA", (28, 28), (0, 0, 0, 0))
    dk = ImageDraw.Draw(jk)
    dk.ellipse([1, 1, 26, 26], fill=NAVY_LIGHT, outline=OUTLINE)
    dk.ellipse([3, 3, 24, 24], fill=NAVY_BRIGHT, outline=GOLD_MAIN)
    dk.ellipse([7, 6, 16, 13], fill=(158, 198, 244, 220))
    jk.save(os.path.join(UI_DIR, "joystick_knob.png"))
    out["joystick_knob.png"] = jk

    # Circular action buttons (48x48)
    specs = [
        ("touch_btn_attack.png", (164, 38, 46, 225), (218, 68, 72, 235), GOLD_MAIN, "icon_sword_hud.png"),
        ("touch_btn_interact.png", (156, 114, 28, 225), (214, 164, 48, 235), GOLD_BRIGHT, "icon_interact_hud.png"),
        ("touch_btn_dodge.png", (28, 118, 96, 225), (56, 174, 142, 235), SLATE_BRIGHT, "icon_dodge_hud.png"),
    ]
    for fname, c_fill, c_hi, c_rim, icon_name in specs:
        btn = Image.new("RGBA", (48, 48), (0, 0, 0, 0))
        db = ImageDraw.Draw(btn)
        db.ellipse([1, 1, 46, 46], fill=c_fill, outline=OUTLINE)
        db.ellipse([3, 3, 44, 44], outline=c_rim, width=2)
        db.arc([5, 5, 42, 42], 200, 340, fill=c_hi, width=2)
        icon_im = Image.open(os.path.join(UI_DIR, icon_name)).convert("RGBA")
        icon_big = icon_im.resize((24, 24), Image.NEAREST)
        btn.alpha_composite(icon_big, (12, 12))
        btn.save(os.path.join(UI_DIR, fname))
        out[fname] = btn

    return out


def generate_vfx() -> dict[str, Image.Image]:
    out = {}

    # 1. Sword Slash Arc (128x32 = 4 frames of 32x32)
    slash = Image.new("RGBA", (128, 32), (0, 0, 0, 0))
    for f in range(4):
        ox = f * 32
        ds = ImageDraw.Draw(slash)
        if f == 0:
            ds.arc([ox + 4, 4, ox + 28, 28], -80, 15, fill=GOLD_MAIN, width=3)
            ds.arc([ox + 6, 6, ox + 26, 26], -70, 5, fill=(255, 252, 232, 255), width=2)
        elif f == 1:
            ds.arc([ox + 2, 2, ox + 30, 30], -100, 75, fill=GOLD_BRIGHT, width=5)
            ds.arc([ox + 5, 5, ox + 27, 27], -90, 65, fill=(255, 255, 255, 255), width=3)
        elif f == 2:
            ds.arc([ox + 2, 2, ox + 30, 30], -50, 110, fill=GOLD_MAIN, width=4)
            ds.arc([ox + 5, 5, ox + 27, 27], -30, 95, fill=(255, 244, 198, 220), width=2)
        else:
            ds.arc([ox + 4, 4, ox + 28, 28], 10, 120, fill=(232, 178, 56, 140), width=2)
            px(slash, ox + 22, 24, GOLD_BRIGHT)
            px(slash, ox + 16, 27, (255, 255, 255, 200))
    slash.save(os.path.join(FX_DIR, "slash_arc.png"))
    out["slash_arc.png"] = slash

    # 2. Hit Spark (64x16 = 4 frames of 16x16)
    hit = Image.new("RGBA", (64, 16), (0, 0, 0, 0))
    for f in range(4):
        ox = f * 16
        dh = ImageDraw.Draw(hit)
        cx, cy = ox + 8, 8
        r = 2 + f * 2
        if f < 3:
            dh.line([(cx - r, cy), (cx + r, cy)], fill=GOLD_BRIGHT)
            dh.line([(cx, cy - r), (cx, cy + r)], fill=GOLD_BRIGHT)
            dh.line([(cx - r + 1, cy - r + 1), (cx + r - 1, cy + r - 1)], fill=(255, 132, 64, 255))
            dh.line([(cx + r - 1, cy - r + 1), (cx - r + 1, cy + r - 1)], fill=(255, 132, 64, 255))
            dh.rectangle([cx - 1, cy - 1, cx + 1, cy + 1], fill=(255, 255, 255, 255))
        else:
            for dx, dy in [(-5, -4), (5, -5), (-4, 5), (5, 4)]:
                px(hit, cx + dx, cy + dy, (255, 180, 76, 180))
    hit.save(os.path.join(FX_DIR, "hit_spark.png"))
    out["hit_spark.png"] = hit

    # 3. Level-Up Sparkle (64x16 = 4 frames of 16x16)
    lvl = Image.new("RGBA", (64, 16), (0, 0, 0, 0))
    for f in range(4):
        ox = f * 16
        dl = ImageDraw.Draw(lvl)
        pts = [(4, 12 - f * 2), (11, 10 - f * 2), (8, 14 - f * 3)]
        for sx, sy in pts:
            if 1 <= sy <= 14:
                px(lvl, ox + sx, sy, (255, 255, 255, 255))
                px(lvl, ox + sx - 1, sy, GOLD_BRIGHT)
                px(lvl, ox + sx + 1, sy, GOLD_BRIGHT)
                px(lvl, ox + sx, sy - 1, GOLD_MAIN)
                px(lvl, ox + sx, sy + 1, GOLD_MAIN)
    lvl.save(os.path.join(FX_DIR, "level_up_sparkle.png"))
    out["level_up_sparkle.png"] = lvl

    # 4. Quest Markers (16x16)
    q_avail = draw_16_icon([
        "................",
        "......oooo......",
        ".....oWYYYo.....",
        ".....oWYYGo.....",
        ".....oWYYGo.....",
        ".....oYYGGo.....",
        "......oYGo......",
        "......oYGo......",
        "......oGGo......",
        ".......oo.......",
        "......oooo......",
        ".....oWYYGo.....",
        ".....oYGGGo.....",
        "......oooo......",
        "................",
        "................",
    ], {"o": OUTLINE, "W": (255, 252, 224, 255), "Y": GOLD_BRIGHT, "G": GOLD_MAIN})
    q_avail.save(os.path.join(FX_DIR, "quest_marker_available.png"))
    out["quest_marker_available.png"] = q_avail

    q_turnin = draw_16_icon([
        "................",
        "....ooooooo.....",
        "...oWWYYYYYo....",
        "..oWWYo..oYGo...",
        "..oYYo....oYGo..",
        "...oo....oYGo...",
        "........oYGo....",
        ".......oYGo.....",
        "......oYGo......",
        "......oooo......",
        "................",
        "......oooo......",
        ".....oWYYGo.....",
        ".....oYGGGo.....",
        "......oooo......",
        "................",
    ], {"o": OUTLINE, "W": (255, 252, 224, 255), "Y": GOLD_BRIGHT, "G": GOLD_MAIN})
    q_turnin.save(os.path.join(FX_DIR, "quest_marker_turnin.png"))
    out["quest_marker_turnin.png"] = q_turnin

    return out


def main() -> None:
    # 9-slice panels
    p_gold = draw_9slice_panel(48, 48, NAVY_DARK, GOLD_BRIGHT, GOLD_MAIN, GOLD_DARK, GOLD_BRIGHT)
    p_gold.save(os.path.join(UI_DIR, "panel_frame_gold.png"))

    p_slate = draw_9slice_panel(48, 48, (12, 18, 32, 228), SLATE_BRIGHT, SLATE_MAIN, SLATE_DARK, GOLD_MAIN)
    p_slate.save(os.path.join(UI_DIR, "panel_frame_slate.png"))

    p_crimson = draw_9slice_panel(48, 48, CRIMSON_BG, CRIMSON_BRIGHT, CRIMSON_MAIN, CRIMSON_DARK, GOLD_BRIGHT)
    p_crimson.save(os.path.join(UI_DIR, "panel_frame_crimson.png"))

    p_header = draw_9slice_panel(48, 24, NAVY_MID, GOLD_MAIN, GOLD_MID, GOLD_DARK, GOLD_BRIGHT, cut_corners=False)
    p_header.save(os.path.join(UI_DIR, "panel_header_bar.png"))

    # Slots
    s_norm = draw_slot(False)
    s_norm.save(os.path.join(UI_DIR, "slot_frame.png"))
    s_sel = draw_slot(True)
    s_sel.save(os.path.join(UI_DIR, "slot_frame_selected.png"))

    # Buttons
    b_norm = draw_button(48, 24, NAVY_LIGHT, NAVY_MID, (18, 28, 50, 255), GOLD_MAIN, GOLD_DARK)
    b_norm.save(os.path.join(UI_DIR, "button_normal.png"))
    b_hov = draw_button(48, 24, (74, 112, 174, 255), (48, 78, 132, 255), (30, 50, 88, 255), GOLD_BRIGHT, GOLD_MAIN)
    b_hov.save(os.path.join(UI_DIR, "button_hover.png"))
    b_prs = draw_button(48, 24, (18, 26, 46, 255), (24, 36, 62, 255), (34, 52, 86, 255), GOLD_DARK, GOLD_MAIN)
    b_prs.save(os.path.join(UI_DIR, "button_pressed.png"))
    b_dis = draw_button(48, 24, (54, 60, 72, 210), (42, 46, 56, 210), (32, 36, 44, 210), (84, 92, 108, 210), (46, 52, 64, 210))
    b_dis.save(os.path.join(UI_DIR, "button_disabled.png"))

    # Bars
    bar_f = draw_bar_frame()
    bar_f.save(os.path.join(UI_DIR, "bar_frame.png"))
    bar_hp = draw_bar_fill((252, 108, 116, 255), (218, 46, 58, 255), (144, 22, 34, 255))
    bar_hp.save(os.path.join(UI_DIR, "bar_fill_hp.png"))
    bar_sta = draw_bar_fill((128, 242, 152, 255), (52, 196, 102, 255), (26, 126, 62, 255))
    bar_sta.save(os.path.join(UI_DIR, "bar_fill_stamina.png"))
    bar_exp = draw_bar_fill((126, 214, 255, 255), (54, 156, 236, 255), (28, 92, 168, 255))
    bar_exp.save(os.path.join(UI_DIR, "bar_fill_exp.png"))

    icons = generate_icons()
    portraits = generate_portraits()
    menu_bg, logo = generate_title_and_bg()
    touch = generate_touch_controls()
    vfx = generate_vfx()

    # Compose crisp 2x preview contact sheet
    sheet = Image.new("RGBA", (960, 620), (18, 22, 32, 255))
    ds = ImageDraw.Draw(sheet)

    def paste2x(im: Image.Image, x: int, y: int, label: str = "") -> None:
        scaled = im.resize((im.width * 2, im.height * 2), Image.NEAREST)
        sheet.alpha_composite(scaled, (x, y))
        if label:
            ds.text((x, y + scaled.height + 4), label, fill=(210, 220, 240, 255))

    # Row 1: Panels, Slots, Buttons, Bars
    paste2x(p_gold, 16, 16, "panel_gold")
    paste2x(p_slate, 128, 16, "panel_slate")
    paste2x(p_crimson, 240, 16, "panel_crimson")
    paste2x(s_norm, 352, 16, "slot")
    paste2x(s_sel, 430, 16, "slot_sel")
    paste2x(b_norm, 512, 16, "btn_norm")
    paste2x(b_hov, 620, 16, "btn_hov")
    paste2x(b_prs, 728, 16, "btn_prs")
    paste2x(b_dis, 836, 16, "btn_dis")

    # Row 2: Portraits + Icons
    paste2x(portraits["portrait_player.png"], 16, 140, "player_portrait")
    paste2x(portraits["portrait_npc_guide.png"], 130, 140, "prof_untidar")
    paste2x(portraits["portrait_boss_gorgon.png"], 244, 140, "boss_gorgon")
    ix = 368
    for name, im in icons.items():
        paste2x(im, ix, 156, name.replace("icon_", "").replace(".png", "")[:6])
        ix += 62

    # Row 3: Menu BG + Logo
    sheet.alpha_composite(menu_bg.resize((320, 180), Image.NEAREST), (16, 270))
    ds.text((16, 454), "main_menu_bg (320x180)", fill=(210, 220, 240, 255))
    paste2x(logo, 360, 270, "title_logo (220x52)")

    # Touch controls
    paste2x(touch["joystick_base.png"], 360, 400, "joy_base")
    paste2x(touch["joystick_knob.png"], 500, 420, "joy_knob")
    paste2x(touch["touch_btn_attack.png"], 580, 410, "atk_btn")
    paste2x(touch["touch_btn_interact.png"], 690, 410, "int_btn")
    paste2x(touch["touch_btn_dodge.png"], 800, 410, "ddg_btn")

    # Row 4: VFX
    paste2x(vfx["slash_arc.png"], 16, 510, "slash_arc (4f)")
    paste2x(vfx["hit_spark.png"], 300, 526, "hit_spark (4f)")
    paste2x(vfx["level_up_sparkle.png"], 460, 526, "lvl_sparkle (4f)")
    paste2x(vfx["quest_marker_available.png"], 620, 526, "quest_!")
    paste2x(vfx["quest_marker_turnin.png"], 680, 526, "quest_?")

    os.makedirs(os.path.dirname(PREVIEW_PATH), exist_ok=True)
    sheet.save(PREVIEW_PATH)
    print(f"[OK] Generated 38 UI & VFX pixel-art assets. Preview: {PREVIEW_PATH}")


if __name__ == "__main__":
    main()
