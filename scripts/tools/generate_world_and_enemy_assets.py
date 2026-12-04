#!/usr/bin/env python3
"""
Petualang Untidar — World Tileset, Objects, Enemies, Boss & Item Icons Generator
Cohesive 16-bit top-down RPG pixel art palette matching the 32x32 modular characters.
Preserves all exact asset dimensions and TileSet atlas coordinates for 100% drop-in compatibility.
"""

import math
import os
from PIL import Image

T = (0, 0, 0, 0)
SHD_GND = (18, 22, 34, 95)


def px(img: Image.Image, x: int, y: int, col: tuple) -> None:
    if 0 <= x < img.width and 0 <= y < img.height and col[3] > 0:
        img.putpixel((x, y), col)


def rect(img: Image.Image, x0: int, y0: int, x1: int, y1: int, col: tuple) -> None:
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            px(img, x, y, col)


def hline(img: Image.Image, x0: int, x1: int, y: int, col: tuple) -> None:
    for x in range(x0, x1 + 1):
        px(img, x, y, col)


def vline(img: Image.Image, x: int, y0: int, y1: int, col: tuple) -> None:
    for y in range(y0, y1 + 1):
        px(img, x, y, col)


def ellipse(img: Image.Image, cx: float, cy: float, rx: float, ry: float, col: tuple) -> None:
    for y in range(int(cy - ry - 1), int(cy + ry + 2)):
        for x in range(int(cx - rx - 1), int(cx + rx + 2)):
            dx = (x - cx) / max(0.5, rx)
            dy = (y - cy) / max(0.5, ry)
            if dx * dx + dy * dy <= 1.0:
                px(img, x, y, col)


# =====================================================================
# 1. CAMPUS WORLD TILESET (128x128, 16x16 grid)
# Atlas cells: (0,0) Grass, (1,0) Flower Grass, (2,0) Cobble Path,
#              (3,0) Solid Stone Wall, (0,1) Indoor/Dungeon Stone Floor
# =====================================================================
def generate_tileset() -> Image.Image:
    sheet = Image.new("RGBA", (128, 128), T)

    # Colors
    GR_BASE = (74, 152, 72, 255)
    GR_SHD  = (56, 124, 58, 255)
    GR_HI   = (102, 184, 86, 255)
    GR_LT   = (132, 206, 102, 255)
    FL_YLW  = (252, 222, 92, 255)
    FL_WHT  = (248, 246, 234, 255)
    FL_CTR  = (224, 134, 48, 255)

    # (0,0) Lush Campus Grass
    t0 = Image.new("RGBA", (16, 16), GR_BASE)
    blades = [(2, 3), (3, 2), (9, 5), (10, 4), (4, 11), (5, 10), (12, 12), (13, 11), (7, 14)]
    for bx, by in blades:
        px(t0, bx, by, GR_HI)
        px(t0, bx, by + 1, GR_SHD)
    for sx, sy in [(1, 8), (6, 2), (14, 7), (11, 14)]:
        px(t0, sx, sy, GR_SHD)
    sheet.paste(t0, (0, 0))

    # (1,0) Wildflower / Clover Campus Grass
    t1 = t0.copy()
    # Yellow wildflower at (5,5)
    px(t1, 5, 4, FL_YLW); px(t1, 5, 6, FL_YLW); px(t1, 4, 5, FL_YLW); px(t1, 6, 5, FL_YLW); px(t1, 5, 5, FL_CTR)
    px(t1, 5, 7, GR_SHD)
    # Small white blossom at (11,10)
    px(t1, 11, 9, FL_WHT); px(t1, 10, 10, FL_WHT); px(t1, 12, 10, FL_WHT); px(t1, 11, 10, FL_YLW)
    px(t1, 11, 11, GR_SHD)
    # Clover highlight
    px(t1, 2, 12, GR_LT); px(t1, 3, 13, GR_LT)
    sheet.paste(t1, (16, 0))

    # (2,0) Campus Cobblestone Pathway
    P_MRT = (138, 116, 86, 255)
    P_SHD = (168, 144, 108, 255)
    P_MID = (198, 174, 136, 255)
    P_HI  = (224, 206, 172, 255)
    t2 = Image.new("RGBA", (16, 16), P_MRT)
    # Staggered warm stone pavers
    stones = [
        (1, 1, 6, 6), (8, 1, 14, 6),
        (0, 8, 3, 14), (5, 8, 11, 14), (13, 8, 15, 14)
    ]
    for x0, y0, x1, y1 in stones:
        rect(t2, x0, y0, x1, y1, P_MID)
        hline(t2, x0, x1, y0, P_HI)
        vline(t2, x0, y0, y1, P_HI)
        hline(t2, x0, x1, y1, P_SHD)
    px(t2, 3, 4, P_SHD); px(t2, 11, 3, P_HI); px(t2, 8, 11, P_SHD)
    sheet.paste(t2, (32, 0))

    # (3,0) Solid Campus Stone/Brick Wall
    W_OUT = (36, 44, 64, 255)
    W_SHD = (58, 70, 96, 255)
    W_MID = (86, 100, 128, 255)
    W_HI  = (124, 140, 168, 255)
    W_CAP = (154, 170, 196, 255)
    t3 = Image.new("RGBA", (16, 16), W_OUT)
    # Top stone coping cap (y=0..6)
    rect(t3, 1, 1, 14, 5, W_HI)
    hline(t3, 1, 14, 1, W_CAP)
    hline(t3, 0, 15, 6, W_OUT)
    # Shaded masonry wall face (y=7..15)
    rect(t3, 1, 7, 6, 10, W_MID); hline(t3, 1, 6, 7, W_HI)
    rect(t3, 8, 7, 14, 10, W_MID); hline(t3, 8, 14, 7, W_HI)
    rect(t3, 0, 12, 3, 14, W_SHD)
    rect(t3, 5, 12, 11, 14, W_SHD); hline(t3, 5, 11, 12, W_MID)
    rect(t3, 13, 12, 15, 14, W_SHD)
    hline(t3, 0, 15, 15, W_OUT)
    sheet.paste(t3, (48, 0))

    # (0,1) Indoor / Dungeon Polished Stone Floor Tile
    F_OUT = (118, 126, 144, 255)
    F_SHD = (152, 160, 178, 255)
    F_MID = (176, 184, 200, 255)
    F_HI  = (204, 212, 226, 255)
    t4 = Image.new("RGBA", (16, 16), F_OUT)
    rect(t4, 1, 1, 14, 14, F_MID)
    hline(t4, 1, 14, 1, F_HI)
    vline(t4, 1, 1, 14, F_HI)
    hline(t4, 1, 14, 14, F_SHD)
    vline(t4, 14, 1, 14, F_SHD)
    # Subtle inner quad seam
    hline(t4, 2, 13, 8, F_SHD)
    vline(t4, 8, 2, 13, F_SHD)
    px(t4, 4, 4, F_HI); px(t4, 11, 11, F_HI)
    sheet.paste(t4, (0, 16))

    return sheet


# =====================================================================
# 2. CAMPUS SHADE TREE (48x64 RGBA — trunk base aligns with Y-Sort)
# =====================================================================
def generate_tree() -> Image.Image:
    img = Image.new("RGBA", (48, 64), T)
    TR_OUT = (46, 28, 18, 255)
    TR_SHD = (86, 52, 32, 255)
    TR_MID = (122, 78, 46, 255)
    TR_HI  = (156, 104, 64, 255)

    LF_OUT = (22, 54, 34, 255)
    LF_DP  = (34, 88, 46, 255)
    LF_SHD = (48, 122, 56, 255)
    LF_MID = (74, 162, 70, 255)
    LF_HI  = (114, 202, 88, 255)
    LF_TOP = (162, 230, 116, 255)

    # Ground shadow under tree
    ellipse(img, 24, 57, 16, 5, SHD_GND)

    # Trunk with flared roots (x=19..28, y=38..58)
    rect(img, 19, 38, 28, 56, TR_OUT)
    rect(img, 20, 38, 27, 55, TR_MID)
    vline(img, 21, 39, 54, TR_HI)
    vline(img, 22, 41, 52, TR_HI)
    vline(img, 26, 39, 55, TR_SHD)
    vline(img, 27, 39, 55, TR_SHD)
    # Root flares
    rect(img, 16, 54, 20, 58, TR_OUT); rect(img, 17, 55, 20, 57, TR_MID)
    rect(img, 27, 54, 31, 58, TR_OUT); rect(img, 27, 55, 30, 57, TR_SHD)
    hline(img, 18, 29, 58, TR_OUT)

    # Multi-cluster leafy canopy silhouette (dark outline first)
    clusters = [
        (24, 22, 18, 16),
        (13, 28, 11, 11),
        (35, 28, 11, 11),
        (24, 12, 13, 10),
        (17, 34, 10, 8),
        (31, 34, 10, 8),
    ]
    for cx, cy, rx, ry in clusters:
        ellipse(img, cx, cy, rx + 1.5, ry + 1.5, LF_OUT)
    for cx, cy, rx, ry in clusters:
        ellipse(img, cx, cy, rx, ry, LF_DP)

    # Shaded mid canopy puffs
    mid_puffs = [
        (24, 21, 16, 13),
        (13, 27, 9, 9),
        (35, 27, 9, 9),
        (24, 12, 11, 8),
        (18, 32, 8, 6),
        (30, 32, 8, 6),
    ]
    for cx, cy, rx, ry in mid_puffs:
        ellipse(img, cx, cy, rx, ry, LF_SHD)

    # Sunlit foliage volume
    lit_puffs = [
        (23, 18, 13, 10),
        (13, 24, 7, 6),
        (34, 24, 7, 6),
        (23, 11, 9, 6),
    ]
    for cx, cy, rx, ry in lit_puffs:
        ellipse(img, cx, cy, rx, ry, LF_MID)

    # Bright crown leaf clusters
    hi_puffs = [
        (22, 14, 9, 6),
        (14, 21, 5, 4),
        (32, 21, 5, 4),
        (23, 9, 6, 3.5),
    ]
    for cx, cy, rx, ry in hi_puffs:
        ellipse(img, cx, cy, rx, ry, LF_HI)

    # Crisp pixel leaf-tip glints
    for gx, gy in [(19, 8), (22, 7), (25, 8), (15, 13), (21, 12), (27, 13), (12, 20), (31, 19), (24, 16)]:
        px(img, gx, gy, LF_TOP)
        px(img, gx + 1, gy, LF_TOP)

    return img


# =====================================================================
# 3. TREASURE CHEST (64x32 RGBA, hframes=2: Closed / Opened)
# =====================================================================
def generate_chest() -> Image.Image:
    img = Image.new("RGBA", (64, 32), T)
    WD_OUT = (46, 26, 14, 255)
    WD_SHD = (106, 62, 30, 255)
    WD_MID = (154, 96, 48, 255)
    WD_HI  = (194, 132, 72, 255)
    GD_OUT = (86, 56, 12, 255)
    GD_SHD = (188, 134, 24, 255)
    GD_MID = (238, 188, 48, 255)
    GD_HI  = (255, 236, 132, 255)
    IN_DK  = (42, 24, 18, 255)

    for frame in (0, 1):
        ox = frame * 32
        # Ground shadow
        ellipse(img, ox + 16, 27, 12, 3.5, SHD_GND)

        if frame == 0:
            # Closed ornate RPG chest
            rect(img, ox + 5, 8, ox + 26, 25, WD_OUT)
            # Rounded lid top
            rect(img, ox + 6, 9, ox + 25, 15, WD_MID)
            hline(img, ox + 7, ox + 24, 9, WD_HI)
            hline(img, ox + 6, ox + 25, 10, WD_HI)
            hline(img, ox + 6, ox + 25, 15, WD_SHD)
            # Lower chest box
            rect(img, ox + 6, 17, ox + 25, 24, WD_MID)
            hline(img, ox + 6, ox + 25, 23, WD_SHD)
            hline(img, ox + 6, ox + 25, 24, WD_SHD)
            # Gold vertical bands & lid rim
            for bx in (ox + 7, ox + 8, ox + 23, ox + 24):
                vline(img, bx, 9, 24, GD_MID)
            vline(img, ox + 7, 9, 24, GD_HI)
            vline(img, ox + 24, 9, 24, GD_SHD)
            hline(img, ox + 5, ox + 26, 16, GD_OUT)
            hline(img, ox + 6, ox + 25, 16, GD_MID)
            # Center gold lock clasp
            rect(img, ox + 14, 14, ox + 17, 19, GD_OUT)
            rect(img, ox + 15, 15, ox + 16, 18, GD_HI)
            px(img, ox + 15, 17, WD_OUT)
        else:
            # Opened chest (lid tilted back + treasure shimmer inside!)
            # Open lid behind
            rect(img, ox + 5, 4, ox + 26, 11, WD_OUT)
            rect(img, ox + 6, 5, ox + 25, 10, WD_SHD)
            hline(img, ox + 6, ox + 25, 5, GD_MID)
            vline(img, ox + 7, 5, 10, GD_MID); vline(img, ox + 24, 5, 10, GD_MID)
            # Dark interior + golden treasure gleam
            rect(img, ox + 5, 12, ox + 26, 25, WD_OUT)
            rect(img, ox + 6, 12, ox + 25, 16, IN_DK)
            # Sparkling gold coins inside
            hline(img, ox + 8, ox + 23, 15, GD_SHD)
            hline(img, ox + 9, ox + 22, 14, GD_MID)
            for gx in (10, 14, 17, 20):
                px(img, ox + gx, 13, GD_HI)
            # Front box wall
            rect(img, ox + 6, 17, ox + 25, 24, WD_MID)
            hline(img, ox + 6, ox + 25, 17, GD_MID)
            hline(img, ox + 6, ox + 25, 24, WD_SHD)
            for bx in (ox + 7, ox + 8, ox + 23, ox + 24):
                vline(img, bx, 17, 24, GD_MID)
            rect(img, ox + 14, 17, ox + 17, 20, GD_OUT)
            rect(img, ox + 15, 18, ox + 16, 19, GD_HI)

    return img


# =====================================================================
# 4. INFORMATION BOARD (32x32 RGBA — Papan Pengumuman Kampus Untidar)
# =====================================================================
def generate_board() -> Image.Image:
    img = Image.new("RGBA", (32, 32), T)
    WD_OUT = (46, 28, 16, 255)
    WD_SHD = (96, 60, 34, 255)
    WD_MID = (138, 88, 48, 255)
    WD_HI  = (176, 120, 68, 255)
    CR_MID = (196, 154, 102, 255)
    CR_SHD = (164, 124, 78, 255)
    PP_WHT = (246, 242, 232, 255)
    PP_YLW = (252, 224, 118, 255)
    PP_BLU = (158, 204, 248, 255)
    PIN_RD = (224, 58, 58, 255)
    NV_TOP = (38, 64, 114, 255)
    NV_HI  = (62, 98, 162, 255)

    # Ground shadow
    ellipse(img, 16, 28, 12, 3, SHD_GND)

    # Dual wooden posts
    rect(img, 7, 20, 10, 28, WD_OUT); vline(img, 8, 20, 27, WD_MID); vline(img, 9, 20, 27, WD_SHD)
    rect(img, 21, 20, 24, 28, WD_OUT); vline(img, 22, 20, 27, WD_MID); vline(img, 23, 20, 27, WD_SHD)

    # Main framed corkboard (x=3..28, y=7..21)
    rect(img, 3, 7, 28, 21, WD_OUT)
    rect(img, 4, 8, 27, 20, WD_MID)
    hline(img, 4, 27, 8, WD_HI)
    rect(img, 6, 10, 25, 18, CR_MID)
    hline(img, 6, 25, 10, CR_SHD)

    # Pitched Untidar navy roof cap on top
    rect(img, 2, 4, 29, 7, WD_OUT)
    rect(img, 3, 5, 28, 6, NV_TOP)
    hline(img, 4, 27, 5, NV_HI)

    # Colorful campus notice flyers pinned to corkboard
    rect(img, 7, 11, 12, 16, PP_WHT); px(img, 9, 11, PIN_RD); hline(img, 8, 11, 13, CR_SHD); hline(img, 8, 10, 15, CR_SHD)
    rect(img, 14, 12, 19, 17, PP_YLW); px(img, 16, 12, PIN_RD); hline(img, 15, 18, 14, WD_SHD)
    rect(img, 20, 11, 24, 15, PP_BLU); px(img, 22, 11, PIN_RD); hline(img, 21, 23, 13, NV_TOP)

    return img


# =====================================================================
# 5. CAMPUS DOOR (32x48 RGBA — Pintu Gedung Kuliah Untidar)
# =====================================================================
def generate_door() -> Image.Image:
    img = Image.new("RGBA", (32, 48), T)
    ST_OUT = (38, 44, 58, 255)
    ST_SHD = (102, 112, 134, 255)
    ST_MID = (146, 156, 178, 255)
    ST_HI  = (188, 198, 218, 255)
    WD_OUT = (46, 26, 14, 255)
    WD_SHD = (96, 58, 32, 255)
    WD_MID = (138, 86, 48, 255)
    WD_HI  = (172, 114, 66, 255)
    GL_CY  = (146, 210, 248, 255)
    GL_HI  = (214, 244, 255, 255)
    GD_HI  = (248, 208, 76, 255)

    # Outer stone doorway frame (x=2..29, y=4..45)
    rect(img, 2, 4, 29, 45, ST_OUT)
    rect(img, 3, 5, 28, 44, ST_MID)
    hline(img, 3, 28, 5, ST_HI)
    vline(img, 3, 5, 44, ST_HI)
    vline(img, 28, 5, 44, ST_SHD)
    # Stone threshold step
    rect(img, 1, 43, 30, 46, ST_OUT)
    rect(img, 2, 44, 29, 45, ST_HI)

    # Transom glass window at top (y=9..15)
    rect(img, 7, 9, 24, 15, WD_OUT)
    rect(img, 8, 10, 23, 14, GL_CY)
    hline(img, 9, 13, 11, GL_HI); px(img, 10, 12, GL_HI)
    vline(img, 15, 10, 14, WD_OUT); vline(img, 16, 10, 14, WD_OUT)

    # Double wooden doors (y=17..43)
    rect(img, 7, 17, 24, 43, WD_OUT)
    rect(img, 8, 18, 15, 42, WD_MID)
    rect(img, 16, 18, 23, 42, WD_MID)
    vline(img, 15, 18, 42, WD_OUT)
    # Recessed door panels
    rect(img, 9, 20, 13, 28, WD_SHD); hline(img, 9, 13, 20, WD_HI)
    rect(img, 18, 20, 22, 28, WD_SHD); hline(img, 18, 22, 20, WD_HI)
    rect(img, 9, 31, 13, 40, WD_SHD); hline(img, 9, 13, 31, WD_HI)
    rect(img, 18, 31, 22, 40, WD_SHD); hline(img, 18, 22, 31, WD_HI)
    # Brass door handles
    px(img, 14, 30, GD_HI); px(img, 17, 30, GD_HI)

    return img


# =====================================================================
# 6. DUNGEON DOOR (64x48 RGBA, hframes=2: Locked / Unlocked Labyrinth Gate)
# =====================================================================
def generate_dungeon_door() -> Image.Image:
    img = Image.new("RGBA", (64, 48), T)
    OB_OUT = (20, 14, 30, 255)
    OB_SHD = (44, 32, 64, 255)
    OB_MID = (72, 54, 102, 255)
    OB_HI  = (108, 86, 144, 255)
    RN_GLW = (176, 98, 255, 255)
    GD_OUT = (86, 54, 12, 255)
    GD_MID = (238, 186, 48, 255)
    GD_HI  = (255, 236, 136, 255)
    ABYSS  = (12, 8, 20, 255)
    STAIR  = (38, 28, 56, 255)

    for frame in (0, 1):
        ox = frame * 32
        # Heavy carved obsidian arch frame
        rect(img, ox + 2, 4, ox + 29, 45, OB_OUT)
        rect(img, ox + 3, 5, ox + 28, 44, OB_MID)
        hline(img, ox + 4, ox + 27, 5, OB_HI)
        vline(img, ox + 3, 5, 44, OB_HI)
        vline(img, ox + 28, 5, 44, OB_SHD)
        # Carved glowing purple runes on side pillars
        for ry in (12, 20, 28, 36):
            px(img, ox + 5, ry, RN_GLW); px(img, ox + 26, ry, RN_GLW)
        # Keystone gem at top center
        rect(img, ox + 14, 6, ox + 17, 9, OB_OUT)
        rect(img, ox + 15, 7, ox + 16, 8, RN_GLW)

        if frame == 0:
            # Sealed heavy iron-stone dungeon doors + Golden Padlock
            rect(img, ox + 7, 12, ox + 24, 43, OB_OUT)
            rect(img, ox + 8, 13, ox + 23, 42, OB_SHD)
            vline(img, ox + 15, 13, 42, OB_OUT)
            vline(img, ox + 16, 13, 42, OB_OUT)
            # Horizontal lock chains
            hline(img, ox + 8, ox + 23, 27, OB_HI)
            hline(img, ox + 8, ox + 23, 28, OB_OUT)
            # Large Golden Labyrinth Padlock
            rect(img, ox + 12, 23, ox + 19, 32, GD_OUT)
            rect(img, ox + 13, 26, ox + 18, 31, GD_MID)
            hline(img, ox + 13, ox + 18, 26, GD_HI)
            # Padlock shackle
            hline(img, ox + 14, ox + 17, 23, GD_HI)
            px(img, ox + 13, 24, GD_MID); px(img, ox + 18, 24, GD_MID)
            # Keyhole
            px(img, ox + 15, 28, OB_OUT); px(img, ox + 16, 28, OB_OUT); px(img, ox + 15, 29, OB_OUT)
        else:
            # Open dungeon archway showing descending labyrinth stairs!
            rect(img, ox + 7, 12, ox + 24, 43, OB_OUT)
            rect(img, ox + 8, 13, ox + 23, 42, ABYSS)
            for idx, sy in enumerate((26, 30, 34, 38, 41)):
                inset = 2 - min(2, idx // 2)
                hline(img, ox + 9 + inset, ox + 22 - inset, sy, STAIR)
                hline(img, ox + 9 + inset, ox + 22 - inset, sy + 1, OB_SHD)
            # Mystical purple torchlight glints
            px(img, ox + 11, 18, RN_GLW); px(img, ox + 20, 18, RN_GLW)

    return img


# =====================================================================
# 7. ENEMIES: DUMMY SLIME (32x32) & BOSS GORGON (32x32)
# =====================================================================
def generate_slime() -> Image.Image:
    img = Image.new("RGBA", (32, 32), T)
    SL_OUT = (20, 66, 36, 255)
    SL_DP  = (38, 128, 62, 255)
    SL_MID = (64, 192, 88, 255)
    SL_HI  = (124, 232, 126, 255)
    SL_SP  = (226, 255, 224, 255)
    EYE_DK = (20, 26, 36, 255)
    BLUSH  = (244, 134, 146, 255)

    # Contact shadow
    ellipse(img, 16, 26.5, 11, 3.2, SHD_GND)
    # Glossy teardrop-dome slime body
    ellipse(img, 16, 19.5, 10.5, 8.2, SL_OUT)
    ellipse(img, 16, 20.0, 9.2, 6.8, SL_DP)
    ellipse(img, 15.8, 18.8, 8.2, 5.8, SL_MID)
    ellipse(img, 14.5, 16.2, 5.2, 3.2, SL_HI)
    # Specular liquid glints
    rect(img, 11, 14, 13, 15, SL_SP)
    px(img, 10, 16, SL_SP)
    px(img, 20, 15, SL_HI)
    # Cute/mischievous eyes & rosy cheeks
    rect(img, 11, 18, 12, 20, EYE_DK); px(img, 11, 18, SL_SP)
    rect(img, 19, 18, 20, 20, EYE_DK); px(img, 19, 18, SL_SP)
    px(img, 9, 21, BLUSH); px(img, 22, 21, BLUSH)
    # Little smirk
    hline(img, 15, 16, 21, SL_OUT)

    return img


def generate_boss_gorgon() -> Image.Image:
    img = Image.new("RGBA", (32, 32), T)
    BG_OUT = (22, 12, 32, 255)
    BG_DP  = (54, 26, 74, 255)
    BG_MID = (92, 46, 122, 255)
    BG_HI  = (138, 76, 174, 255)
    HR_OUT = (62, 42, 16, 255)
    HR_MID = (214, 172, 86, 255)
    HR_HI  = (252, 226, 148, 255)
    EY_GLW = (255, 42, 48, 255)
    EY_HI  = (255, 212, 164, 255)
    GD_SHD = (176, 118, 20, 255)
    GD_MID = (242, 190, 52, 255)
    GD_HI  = (255, 236, 142, 255)
    WHT    = (248, 246, 255, 255)

    # Menacing wide ground shadow
    ellipse(img, 16, 28.5, 13.5, 3.5, (28, 10, 38, 130))

    # Sweeping golden-ivory bull/gorgon horns on left & right crown
    for sign in (-1, 1):
        cx = 16
        # Horn base curving upward-outward
        pts = [(6, 10), (7, 8), (8, 6), (9, 4), (10, 3), (11, 4), (9, 7), (8, 9)]
        for dx, y in pts:
            x = cx + sign * dx
            rect(img, x - 1, y - 1, x + 1, y + 1, HR_OUT)
        for dx, y in pts:
            x = cx + sign * dx
            px(img, x, y, HR_HI if y <= 6 else HR_MID)

    # Armored boss body & broad shoulders (y=17..28)
    ellipse(img, 16, 22, 11.5, 7.2, BG_OUT)
    ellipse(img, 16, 22, 10.2, 6.0, BG_DP)
    ellipse(img, 16, 21, 8.5, 4.8, BG_MID)
    # Golden ceremonial collar & chest emblem
    hline(img, 10, 21, 19, GD_SHD)
    hline(img, 11, 20, 20, GD_MID)
    rect(img, 14, 20, 17, 23, GD_SHD)
    rect(img, 15, 21, 16, 22, EY_GLW)  # glowing ruby core!
    # Spiked golden pauldrons
    rect(img, 4, 17, 8, 21, BG_OUT); rect(img, 5, 18, 7, 20, GD_MID); px(img, 6, 18, GD_HI)
    rect(img, 23, 17, 27, 21, BG_OUT); rect(img, 24, 18, 26, 20, GD_MID); px(img, 25, 18, GD_HI)

    # Fierce Gorgon Head (y=6..18)
    ellipse(img, 16, 12.5, 8.5, 6.8, BG_OUT)
    ellipse(img, 16, 12.5, 7.2, 5.5, BG_MID)
    ellipse(img, 15.5, 10.5, 5.5, 3.2, BG_HI)
    # Crown crest gem
    px(img, 15, 7, GD_HI); px(img, 16, 7, GD_HI); px(img, 15, 8, EY_GLW); px(img, 16, 8, EY_GLW)
    # Glowing crimson eyes with furrowed brows
    hline(img, 10, 13, 10, BG_OUT); hline(img, 18, 21, 10, BG_OUT)
    rect(img, 10, 11, 13, 13, BG_OUT); rect(img, 11, 11, 13, 12, EY_GLW); px(img, 12, 11, EY_HI)
    rect(img, 18, 11, 21, 13, BG_OUT); rect(img, 18, 11, 20, 12, EY_GLW); px(img, 19, 11, EY_HI)
    # Snarling fanged jaw
    hline(img, 12, 19, 15, BG_OUT)
    hline(img, 13, 18, 16, BG_OUT)
    px(img, 12, 15, WHT); px(img, 19, 15, WHT)  # fangs
    px(img, 15, 16, WHT); px(img, 16, 16, WHT)

    # Clawed feet planted firmly
    rect(img, 9, 26, 13, 29, BG_OUT); hline(img, 10, 12, 28, HR_MID)
    rect(img, 18, 26, 22, 29, BG_OUT); hline(img, 19, 21, 28, HR_MID)

    return img


# =====================================================================
# 8. CRISP 16x16 RPG ITEM ICONS (7 icons)
# =====================================================================
def generate_items() -> dict:
    items = {}

    # 1. Health Potion (Ruby Glass Flask)
    p = Image.new("RGBA", (16, 16), T)
    OUT = (46, 18, 26, 255)
    RD_DP = (146, 22, 38, 255); RD_MD = (218, 42, 58, 255); RD_HI = (255, 126, 134, 255)
    GL_HI = (242, 250, 255, 255); CRK = (176, 118, 66, 255); CRK_D = (118, 72, 34, 255)
    rect(p, 6, 1, 9, 3, OUT); hline(p, 7, 8, 2, CRK); px(p, 8, 3, CRK_D)
    rect(p, 5, 4, 10, 5, OUT); hline(p, 6, 9, 4, GL_HI)
    ellipse(p, 7.5, 10.5, 5.2, 4.6, OUT)
    ellipse(p, 7.5, 10.8, 4.0, 3.4, RD_DP)
    ellipse(p, 7.2, 10.2, 3.2, 2.6, RD_MD)
    px(p, 5, 9, RD_HI); px(p, 5, 10, GL_HI); px(p, 6, 8, GL_HI)
    items["health_potion.png"] = p

    # 2. Dungeon Key (Ornate Golden Key with Violet Gem)
    k = Image.new("RGBA", (16, 16), T)
    KO = (74, 46, 12, 255); KS = (182, 126, 22, 255); KM = (242, 192, 48, 255); KH = (255, 240, 148, 255)
    GM = (176, 86, 255, 255)
    # Key bow (head) top-right
    ellipse(k, 10.5, 5.0, 3.8, 3.6, KO)
    ellipse(k, 10.5, 5.0, 2.6, 2.4, KM)
    px(k, 9, 4, KH); px(k, 10, 3, KH); px(k, 10, 5, GM); px(k, 11, 5, GM)
    # Diagonal shaft down-left
    for i in range(7):
        x, y = 8 - i, 7 + i
        rect(k, x - 1, y - 1, x + 1, y + 1, KO)
    for i in range(7):
        x, y = 8 - i, 7 + i
        px(k, x, y, KH if i % 2 == 0 else KM)
    # Key teeth
    rect(k, 3, 12, 6, 15, KO); px(k, 4, 13, KM); px(k, 5, 14, KS)
    items["dungeon_key.png"] = k

    # 3. Slime Jelly (Glossy Emerald Drop)
    j = Image.new("RGBA", (16, 16), T)
    JO = (22, 72, 38, 255); JD = (44, 146, 70, 255); JM = (78, 208, 98, 255); JH = (182, 252, 176, 255)
    ellipse(j, 7.5, 9.5, 5.5, 4.5, JO)
    ellipse(j, 7.5, 9.8, 4.3, 3.3, JD)
    ellipse(j, 7.2, 9.0, 3.4, 2.5, JM)
    px(j, 5, 8, JH); px(j, 6, 7, JH); px(j, 11, 5, JH)
    items["slime_jelly.png"] = j

    # 4. Wooden Sword & 5. Iron Sword (Diagonal 16x16 Blades)
    for name, (bo, bs, bm, bh, go, gm, hilt) in [
        ("wooden_sword.png", ((52, 30, 16, 255), (128, 78, 38, 255), (178, 120, 66, 255), (218, 166, 106, 255), (52, 30, 16, 255), (110, 68, 36, 255), (86, 48, 26, 255))),
        ("iron_sword.png",   ((30, 38, 56, 255), (104, 122, 150, 255), (172, 194, 218, 255), (242, 250, 255, 255), (86, 56, 14, 255), (242, 192, 52, 255), (42, 62, 108, 255)))
    ]:
        sw = Image.new("RGBA", (16, 16), T)
        for i in range(8):
            x, y = 6 + i, 9 - i
            rect(sw, x - 1, y - 1, x + 1, y + 1, bo)
        for i in range(8):
            x, y = 6 + i, 9 - i
            px(sw, x, y, bh)
            px(sw, x + 1, y, bm)
            px(sw, x, y + 1, bs)
        # Crossguard
        for d in (-2, -1, 0, 1, 2):
            px(sw, 5 + d, 10 + d, go)
            px(sw, 5 + d, 9 + d, gm)
        # Hilt & pommel
        rect(sw, 1, 12, 4, 15, go)
        px(sw, 3, 12, hilt); px(sw, 2, 13, hilt); px(sw, 2, 14, gm)
        items[name] = sw

    # 6. Cloth Armor & 7. Leather Armor (16x16 Cuirass/Tunic Icons)
    for name, (ao, asd, am, ah, trim) in [
        ("cloth_armor.png",   ((24, 38, 66, 255), (44, 78, 132, 255), (76, 126, 192, 255), (132, 182, 236, 255), (228, 236, 248, 255))),
        ("leather_armor.png", ((44, 24, 16, 255), (96, 52, 30, 255),  (142, 82, 46, 255),  (186, 122, 74, 255),  (240, 190, 52, 255)))
    ]:
        ar = Image.new("RGBA", (16, 16), T)
        # Shoulders & torso silhouette
        rect(ar, 2, 3, 13, 7, ao)
        rect(ar, 4, 6, 11, 14, ao)
        rect(ar, 3, 4, 12, 6, am)
        rect(ar, 5, 5, 10, 13, am)
        vline(ar, 5, 5, 13, ah); vline(ar, 10, 5, 13, asd)
        hline(ar, 4, 11, 13, asd)
        # Neck opening
        rect(ar, 6, 3, 9, 4, T); hline(ar, 6, 9, 5, trim)
        # Center trim & belt
        vline(ar, 7, 5, 12, trim); vline(ar, 8, 5, 12, trim)
        hline(ar, 5, 10, 10, ao); px(ar, 7, 10, trim); px(ar, 8, 10, trim)
        items[name] = ar

    return items


def main() -> None:
    root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))

    tileset = generate_tileset()
    tileset.save(os.path.join(root, "assets", "tilesets", "prototype_tileset.png"))

    tree = generate_tree()
    tree.save(os.path.join(root, "assets", "objects", "tree.png"))

    chest = generate_chest()
    chest.save(os.path.join(root, "assets", "objects", "chest.png"))

    board = generate_board()
    board.save(os.path.join(root, "assets", "objects", "board.png"))

    door = generate_door()
    door.save(os.path.join(root, "assets", "objects", "door.png"))

    d_door = generate_dungeon_door()
    d_door.save(os.path.join(root, "assets", "objects", "dungeon_door.png"))

    slime = generate_slime()
    slime.save(os.path.join(root, "assets", "enemies", "dummy_slime.png"))

    gorgon = generate_boss_gorgon()
    gorgon.save(os.path.join(root, "assets", "enemies", "boss_gorgon.png"))

    items = generate_items()
    for fname, icon in items.items():
        icon.save(os.path.join(root, "assets", "items", fname))

    # Build a 3x zoomed QA showcase board in scratch
    preview_dir = "/Users/restuwibisono/.gemini/antigravity/brain/7c959325-c427-4366-a620-f280a514e145/scratch"
    os.makedirs(preview_dir, exist_ok=True)
    board_img = Image.new("RGBA", (320, 150), (38, 44, 58, 255))

    # Row 1: Tileset tiles (x2 scale for clarity) + Tree + Doors
    for idx, (tx, ty) in enumerate([(0, 0), (16, 0), (32, 0), (48, 0), (0, 16)]):
        tile = tileset.crop((tx, ty, tx + 16, ty + 16))
        board_img.alpha_composite(tile, (10 + idx * 20, 12))

    board_img.alpha_composite(tree, (10, 38))
    board_img.alpha_composite(chest, (68, 66))
    board_img.alpha_composite(board, (140, 66))
    board_img.alpha_composite(door, (180, 50))
    board_img.alpha_composite(d_door, (220, 50))

    # Row 2: Enemies & Boss + all 7 Item Icons
    board_img.alpha_composite(slime, (124, 10))
    board_img.alpha_composite(gorgon, (164, 10))
    for i, fname in enumerate(sorted(items.keys())):
        board_img.alpha_composite(items[fname], (10 + i * 24, 114))

    preview_path = os.path.join(preview_dir, "world_and_enemy_assets_preview.png")
    board_img.resize((board_img.width * 3, board_img.height * 3), Image.NEAREST).save(preview_path)
    print(f"[OK] Generated upgraded tileset, 5 objects, 2 enemies/boss, and 7 item icons.")
    print(f"[OK] Visual QA preview saved to: {preview_path}")


if __name__ == "__main__":
    main()
