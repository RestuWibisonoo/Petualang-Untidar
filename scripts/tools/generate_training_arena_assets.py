#!/usr/bin/env python3
"""
Generates crisp pixel-art assets for the Petualang Untidar Combat Training Arena:
- assets/characters/enemy/training_dummy.png (32x36)
- assets/characters/enemy/sparring_bot.png (32x36)
- assets/objects/training_pedestal.png (24x28)
- assets/objects/training_pillar.png (28x48)
- assets/objects/dojo_portal_gate.png (52x56)
- assets/tilesets/training_arena_tileset.png (128x64, 8x4 tiles of 16x16)
"""

import os
from PIL import Image, ImageDraw

ROOT = "/Users/restuwibisono/Documents/Project/petualang-untidar"
ENEMY_DIR = os.path.join(ROOT, "assets", "characters", "enemy")
OBJ_DIR = os.path.join(ROOT, "assets", "objects")
TILE_DIR = os.path.join(ROOT, "assets", "tilesets")
for d in (ENEMY_DIR, OBJ_DIR, TILE_DIR):
    os.makedirs(d, exist_ok=True)

T = (0, 0, 0, 0)
SHD_OUTER = (14, 18, 32, 62)
SHD_CORE  = (12, 16, 28, 130)

# Studio hue-shifted palette
WOD_OUT = (46, 24, 16, 255)
WOD_DK  = (92, 52, 30, 255)
WOD_MD  = (142, 86, 48, 255)
WOD_HI  = (188, 126, 74, 255)

STR_OUT = (68, 44, 18, 255)
STR_DK  = (166, 124, 52, 255)
STR_MD  = (216, 174, 84, 255)
STR_HI  = (248, 218, 132, 255)

RED_OUT = (72, 16, 24, 255)
RED_DK  = (144, 28, 40, 255)
RED_MD  = (208, 48, 56, 255)
RED_HI  = (248, 98, 98, 255)

GLD_DK  = (176, 118, 18, 255)
GLD_MD  = (238, 186, 44, 255)
GLD_HI  = (255, 238, 138, 255)

NV_OUT  = (18, 24, 46, 255)
NV_DK   = (34, 48, 86, 255)
NV_MD   = (54, 78, 132, 255)
NV_HI   = (92, 126, 188, 255)

STL_OUT = (30, 36, 52, 255)
STL_DK  = (92, 104, 128, 255)
STL_MD  = (148, 164, 188, 255)
STL_HI  = (214, 228, 244, 255)

CYN_MD  = (56, 198, 244, 255)
CYN_HI  = (186, 244, 255, 255)

STN_OUT = (32, 36, 48, 255)
STN_DK  = (72, 78, 94, 255)
STN_MD  = (114, 122, 140, 255)
STN_HI  = (162, 170, 188, 255)


def rect(im: Image.Image, x0: int, y0: int, x1: int, y1: int, col: tuple, outline=None) -> None:
    d = ImageDraw.Draw(im)
    d.rectangle([x0, y0, x1, y1], fill=col, outline=outline)


def hline(im: Image.Image, x0: int, x1: int, y: int, col: tuple) -> None:
    for x in range(x0, x1 + 1):
        if 0 <= x < im.width and 0 <= y < im.height:
            im.putpixel((x, y), col)


def px(im: Image.Image, x: int, y: int, col: tuple) -> None:
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), col)


def make_training_dummy() -> Image.Image:
    """Crisp wooden & straw martial-arts training dummy (32x36)."""
    im = Image.new("RGBA", (32, 36), T)
    # 2-layer grounded oval shadow
    hline(im, 9, 22, 31, SHD_OUTER); hline(im, 7, 24, 32, SHD_OUTER)
    hline(im, 7, 24, 33, SHD_OUTER); hline(im, 9, 22, 34, SHD_OUTER)
    hline(im, 10, 21, 32, SHD_CORE); hline(im, 9, 22, 33, SHD_CORE)

    # Sturdy timber X-stand base & vertical post
    rect(im, 9, 28, 22, 32, WOD_MD, outline=WOD_OUT)
    hline(im, 10, 21, 29, WOD_HI); hline(im, 10, 21, 31, WOD_DK)
    rect(im, 14, 21, 17, 30, WOD_MD, outline=WOD_OUT)
    px(im, 15, 22, WOD_HI); px(im, 15, 25, WOD_HI); px(im, 16, 26, WOD_DK)

    # Horizontal timber sparring cross-arms
    rect(im, 3, 14, 28, 17, WOD_MD, outline=WOD_OUT)
    hline(im, 4, 27, 15, WOD_HI); hline(im, 4, 27, 16, WOD_DK)
    # Rope wraps at arm tips
    rect(im, 4, 14, 6, 17, RED_MD, outline=RED_OUT)
    rect(im, 25, 14, 27, 17, RED_MD, outline=RED_OUT)

    # Straw torso sack bound with crimson sash
    rect(im, 10, 12, 21, 24, STR_MD, outline=STR_OUT)
    rect(im, 11, 13, 14, 23, STR_HI)
    rect(im, 19, 13, 20, 23, STR_DK)
    # Crimson waist rope
    rect(im, 10, 21, 21, 23, RED_MD, outline=RED_OUT)
    hline(im, 11, 16, 22, RED_HI)
    # Crisp painted bullseye target on chest!
    rect(im, 13, 14, 18, 19, RED_MD, outline=RED_OUT)
    rect(im, 14, 15, 17, 18, GLD_HI)
    rect(im, 15, 16, 16, 17, RED_MD)

    # Straw-stuffed burlap head with painted X-eyes & headband!
    rect(im, 11, 4, 20, 12, STR_MD, outline=STR_OUT)
    rect(im, 12, 5, 15, 11, STR_HI)
    rect(im, 18, 5, 19, 11, STR_DK)
    # Crimson martial-arts headband with knot
    rect(im, 10, 6, 21, 7, RED_MD, outline=RED_OUT)
    hline(im, 11, 16, 6, RED_HI)
    px(im, 22, 7, RED_MD); px(im, 23, 8, RED_DK)
    # Stitched cute target face
    px(im, 13, 9, WOD_OUT); px(im, 18, 9, WOD_OUT)
    hline(im, 14, 17, 10, STR_DK)
    # Straw tuft at top
    px(im, 15, 2, STR_OUT); px(im, 16, 2, STR_OUT)
    px(im, 15, 3, STR_HI); px(im, 16, 3, STR_MD)

    im.save(os.path.join(ENEMY_DIR, "training_dummy.png"))
    return im


def make_sparring_bot() -> Image.Image:
    """Armored UNTIDAR Dojo Sparring Construct / Knight Bot (32x36)."""
    im = Image.new("RGBA", (32, 36), T)
    # 2-layer grounded oval shadow
    hline(im, 9, 22, 31, SHD_OUTER); hline(im, 7, 24, 32, SHD_OUTER)
    hline(im, 7, 24, 33, SHD_OUTER); hline(im, 9, 22, 34, SHD_OUTER)
    hline(im, 10, 21, 32, SHD_CORE); hline(im, 9, 22, 33, SHD_CORE)

    # Armored greaves & boots
    rect(im, 10, 25, 14, 31, NV_MD, outline=NV_OUT)
    hline(im, 11, 13, 26, NV_HI); hline(im, 11, 13, 30, STL_MD)
    rect(im, 17, 25, 21, 31, NV_MD, outline=NV_OUT)
    hline(im, 18, 20, 26, NV_HI); hline(im, 18, 20, 30, STL_MD)

    # Bronze-trimmed armored torso + Untidar training crest
    rect(im, 9, 15, 22, 25, STL_MD, outline=STL_OUT)
    rect(im, 10, 16, 13, 24, STL_HI)
    rect(im, 19, 16, 21, 24, STL_DK)
    # Navy tabard & gold belt
    rect(im, 13, 16, 18, 25, NV_MD, outline=NV_OUT)
    hline(im, 14, 17, 17, NV_HI)
    rect(im, 10, 22, 21, 24, GLD_MD, outline=WOD_OUT)
    px(im, 15, 23, GLD_HI); px(im, 16, 23, GLD_HI)
    # Rounded shoulder pauldrons
    rect(im, 6, 14, 10, 19, STL_MD, outline=STL_OUT)
    hline(im, 7, 9, 15, STL_HI); hline(im, 7, 9, 18, GLD_MD)
    rect(im, 21, 14, 25, 19, STL_MD, outline=STL_OUT)
    hline(im, 22, 24, 15, STL_HI); hline(im, 22, 24, 18, GLD_MD)

    # Sparring shield on left (viewer right) & practice blade on right (viewer left)!
    rect(im, 22, 18, 27, 26, NV_MD, outline=NV_OUT)
    rect(im, 23, 19, 26, 25, GLD_MD)
    rect(im, 24, 20, 25, 24, NV_HI)
    # Practice wooden-steel sparring sword
    rect(im, 5, 19, 8, 21, GLD_MD, outline=WOD_OUT)
    rect(im, 5, 22, 7, 29, STL_HI, outline=STL_OUT)
    px(im, 6, 23, (255, 255, 255, 255))

    # Knight Visor Helmet with glowing cyan optical visor & red crest plume!
    rect(im, 10, 5, 21, 15, STL_MD, outline=STL_OUT)
    rect(im, 11, 6, 15, 14, STL_HI)
    rect(im, 19, 6, 20, 14, STL_DK)
    hline(im, 11, 20, 5, STL_HI)
    # Dark visor slit with glowing cyan eyes
    rect(im, 11, 9, 20, 12, NV_OUT)
    rect(im, 12, 10, 14, 11, CYN_MD); px(im, 12, 10, CYN_HI)
    rect(im, 17, 10, 19, 11, CYN_MD); px(im, 17, 10, CYN_HI)
    # Red helmet crest plume
    rect(im, 14, 1, 17, 5, RED_MD, outline=RED_OUT)
    hline(im, 15, 16, 2, RED_HI)

    im.save(os.path.join(ENEMY_DIR, "sparring_bot.png"))
    return im


def make_training_pedestal() -> Image.Image:
    """Ornate Dojo Control Switch Pedestal (24x28)."""
    im = Image.new("RGBA", (24, 28), T)
    hline(im, 4, 19, 25, SHD_OUTER); hline(im, 3, 20, 26, SHD_CORE); hline(im, 5, 18, 27, SHD_OUTER)
    rect(im, 4, 20, 19, 25, STN_MD, outline=STN_OUT)
    hline(im, 5, 18, 21, STN_HI); hline(im, 5, 18, 24, STN_DK)
    rect(im, 6, 11, 17, 21, STN_MD, outline=STN_OUT)
    rect(im, 7, 12, 10, 20, STN_HI); rect(im, 15, 12, 16, 20, STN_DK)
    # Top glowing crystal orb on brass tray
    rect(im, 5, 9, 18, 12, GLD_MD, outline=WOD_OUT)
    hline(im, 6, 17, 10, GLD_HI)
    rect(im, 8, 3, 15, 9, (220, 242, 255, 255), outline=NV_OUT)
    rect(im, 9, 4, 14, 8, (255, 255, 255, 255))
    im.save(os.path.join(OBJ_DIR, "training_pedestal.png"))
    return im


def make_training_pillar() -> Image.Image:
    """Batu-Candi + Gold-Banded Dojo Pillar (28x48)."""
    im = Image.new("RGBA", (28, 48), T)
    hline(im, 3, 24, 44, SHD_OUTER); hline(im, 2, 25, 45, SHD_CORE); hline(im, 4, 23, 46, SHD_OUTER)
    # Stepped stone plinth
    rect(im, 3, 36, 24, 44, STN_DK, outline=STN_OUT)
    hline(im, 4, 23, 37, STN_HI); hline(im, 4, 23, 43, STN_OUT)
    # Pillar shaft with vertical flutes & gold Untidar bands
    rect(im, 6, 10, 21, 36, STN_MD, outline=STN_OUT)
    rect(im, 7, 11, 11, 35, STN_HI); rect(im, 18, 11, 20, 35, STN_DK)
    rect(im, 6, 14, 21, 16, GLD_MD, outline=WOD_OUT); hline(im, 7, 20, 15, GLD_HI)
    rect(im, 6, 31, 21, 33, GLD_MD, outline=WOD_OUT); hline(im, 7, 20, 32, GLD_HI)
    # Ornate capital crown with warm glowing lantern top
    rect(im, 4, 5, 23, 10, STN_HI, outline=STN_OUT)
    hline(im, 5, 22, 6, (212, 220, 236, 255))
    rect(im, 10, 1, 17, 5, GLD_HI, outline=WOD_OUT)
    rect(im, 11, 2, 16, 4, (255, 246, 186, 255))
    im.save(os.path.join(OBJ_DIR, "training_pillar.png"))
    return im


def make_dojo_portal_gate() -> Image.Image:
    """Inviting UNTIDAR Combat Training Dojo Torii/Pendopo Gate (52x56)."""
    im = Image.new("RGBA", (52, 56), T)
    # Ground shadows under twin pillars
    hline(im, 4, 16, 52, SHD_CORE); hline(im, 35, 47, 52, SHD_CORE)
    # Twin crimson-wood pillars on batu-candi pedestals
    for px0 in (6, 37):
        rect(im, px0 - 1, 45, px0 + 9, 52, STN_MD, outline=STN_OUT)
        hline(im, px0, px0 + 8, 46, STN_HI)
        rect(im, px0 + 1, 16, px0 + 7, 45, RED_MD, outline=RED_OUT)
        rect(im, px0 + 2, 17, px0 + 4, 44, RED_HI)
        rect(im, px0 + 6, 17, px0 + 6, 44, RED_DK)
    # Warm golden glowing energy shimmer inside doorway arch
    d = ImageDraw.Draw(im)
    d.rectangle([15, 22, 36, 49], fill=(82, 212, 255, 58))
    d.rectangle([18, 25, 33, 47], fill=(255, 232, 134, 72))
    # Crossbeam & Untidar Dojo gold-framed crest plaque
    rect(im, 3, 15, 48, 21, WOD_MD, outline=WOD_OUT)
    hline(im, 4, 47, 16, WOD_HI)
    rect(im, 16, 13, 35, 22, NV_MD, outline=GLD_MD)
    rect(im, 18, 15, 33, 20, NV_DK)
    # Crossed mini sword emblem on plaque!
    d.line([(21, 16), (30, 19)], fill=GLD_HI, width=1)
    d.line([(30, 16), (21, 19)], fill=GLD_HI, width=1)
    # Swept maroon tile dojo eaves roof
    rect(im, 1, 6, 50, 14, RED_DK, outline=RED_OUT)
    hline(im, 2, 49, 7, RED_MD); hline(im, 4, 47, 5, RED_HI)
    rect(im, 6, 2, 45, 6, RED_MD, outline=RED_OUT)
    hline(im, 8, 43, 3, GLD_HI)
    # Hanging dojo lanterns
    for lx in (13, 36):
        rect(im, lx, 22, lx + 2, 26, GLD_HI, outline=WOD_OUT)
        px(im, lx + 1, 24, (255, 252, 214, 255))
    im.save(os.path.join(OBJ_DIR, "dojo_portal_gate.png"))
    return im


def make_training_tileset() -> Image.Image:
    """Clean 128x64 (8x4 of 16x16) Dojo & Courtyard Training Arena Tileset."""
    im = Image.new("RGBA", (128, 64), T)

    def tile(col: int, row: int):
        return col * 16, row * 16

    # (0,0) Warm sandstone dojo floor tile A
    x0, y0 = tile(0, 0)
    rect(im, x0, y0, x0 + 15, y0 + 15, (206, 184, 146, 255))
    hline(im, x0, x0 + 15, y0, (226, 206, 170, 255))
    hline(im, x0, x0 + 15, y0 + 15, (172, 150, 114, 255))
    for y in range(16):
        px(im, x0, y0 + y, (220, 200, 164, 255))
        px(im, x0 + 15, y0 + y, (176, 154, 118, 255))

    # (1,0) Warm sandstone dojo floor tile B (subtle grain variation)
    x0, y0 = tile(1, 0)
    rect(im, x0, y0, x0 + 15, y0 + 15, (198, 176, 138, 255))
    hline(im, x0, x0 + 15, y0, (218, 198, 162, 255))
    hline(im, x0, x0 + 15, y0 + 15, (166, 144, 108, 255))
    px(im, x0 + 5, y0 + 6, (180, 158, 122, 255)); px(im, x0 + 11, y0 + 11, (216, 196, 160, 255))

    # (2,0) Subtle spacing-grid intersection tile (crisp tiny gold-slate cross for range reading!)
    x0, y0 = tile(2, 0)
    rect(im, x0, y0, x0 + 15, y0 + 15, (202, 180, 142, 255))
    hline(im, x0, x0 + 15, y0, (222, 202, 166, 255))
    hline(im, x0, x0 + 15, y0 + 15, (170, 148, 112, 255))
    rect(im, x0 + 6, y0 + 7, x0 + 9, y0 + 8, (152, 128, 92, 255))
    rect(im, x0 + 7, y0 + 6, x0 + 8, y0 + 9, (152, 128, 92, 255))
    px(im, x0 + 7, y0 + 7, (238, 200, 104, 255))

    # (3,0) Inner Sparring Ring Floor (slightly warmer polished timber-tatami mat!)
    x0, y0 = tile(3, 0)
    rect(im, x0, y0, x0 + 15, y0 + 15, (186, 144, 96, 255))
    for y in range(0, 16, 4):
        hline(im, x0, x0 + 15, y0 + y, (204, 162, 112, 255))
        hline(im, x0, x0 + 15, y0 + y + 3, (158, 118, 74, 255))

    # (4,0) Sparring Ring Red-Gold Border Tile
    x0, y0 = tile(4, 0)
    rect(im, x0, y0, x0 + 15, y0 + 15, RED_MD)
    rect(im, x0 + 2, y0 + 2, x0 + 13, y0 + 13, GLD_MD, outline=RED_OUT)
    rect(im, x0 + 4, y0 + 4, x0 + 11, y0 + 11, (194, 152, 102, 255))

    # (5,0) Arena Center Emblem Tile
    x0, y0 = tile(5, 0)
    rect(im, x0, y0, x0 + 15, y0 + 15, NV_MD, outline=GLD_MD)
    rect(im, x0 + 3, y0 + 3, x0 + 12, y0 + 12, GLD_HI, outline=NV_OUT)
    rect(im, x0 + 6, y0 + 6, x0 + 9, y0 + 9, RED_MD)

    # (6,0) Solid Batu-Candi Wall Top/Mid
    x0, y0 = tile(6, 0)
    rect(im, x0, y0, x0 + 15, y0 + 15, STN_DK, outline=STN_OUT)
    rect(im, x0 + 1, y0 + 1, x0 + 14, y0 + 5, STN_HI)
    rect(im, x0 + 1, y0 + 6, x0 + 7, y0 + 14, STN_MD)
    rect(im, x0 + 9, y0 + 6, x0 + 14, y0 + 14, STN_MD)
    hline(im, x0 + 1, x0 + 14, y0 + 14, STN_OUT)

    # (7,0) Solid Maroon-Gold Dojo Wall Header
    x0, y0 = tile(7, 0)
    rect(im, x0, y0, x0 + 15, y0 + 15, RED_DK, outline=RED_OUT)
    hline(im, x0 + 1, x0 + 14, y0 + 2, RED_HI)
    rect(im, x0 + 1, y0 + 11, x0 + 14, y0 + 14, GLD_MD)
    hline(im, x0 + 1, x0 + 14, y0 + 11, GLD_HI)

    im.save(os.path.join(TILE_DIR, "training_arena_tileset.png"))
    return im


def main() -> None:
    make_training_dummy()
    make_sparring_bot()
    make_training_pedestal()
    make_training_pillar()
    make_dojo_portal_gate()
    make_training_tileset()
    print("[OK] Generated all Training Arena pixel-art assets!")


if __name__ == "__main__":
    main()
