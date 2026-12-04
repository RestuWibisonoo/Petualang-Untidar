#!/usr/bin/env python3
"""
Petualang Untidar — Modular 32x32 Character Pixel Art Asset Generator
Conforms strictly to docs/art/character-asset-standard.md:
- 128x128 RGBA PNG (4 cols x 4 rows, 32x32 per frame)
- Row 0: Down (frames 0..3), Row 1: Up (4..7), Row 2: Right (8..11), Row 3: Left (12..15)
- Bottom-center pivot: (16, 28) on every 32x32 cell
- Zero anti-aliasing, transparent background (#00000000), crisp pixel outlines & 3-tone shading.
"""

import os
from PIL import Image

CELL = 32
COLS = 4
ROWS = 4
SHEET_SIZE = (CELL * COLS, CELL * ROWS)

# --- Color Palettes (RGBA) ---
T = (0, 0, 0, 0)
SHADOW_GND = (18, 22, 34, 90)

# Skin
SK_OUT = (46, 29, 31, 255)
SK_SHD = (210, 148, 110, 255)
SK_MID = (244, 194, 152, 255)
SK_HI  = (255, 224, 194, 255)
SK_BLH = (238, 146, 134, 255)
EYE_DK = (24, 26, 44, 255)
EYE_HI = (248, 252, 255, 255)

# Hair (Player: rich chestnut dark brown)
HR_OUT = (30, 18, 18, 255)
HR_SHD = (62, 37, 30, 255)
HR_MID = (98, 60, 44, 255)
HR_HI  = (142, 92, 66, 255)

# NPC Hair (Prof. Untidar: distinguished silver-grey)
NH_OUT = (40, 44, 58, 255)
NH_SHD = (128, 136, 154, 255)
NH_MID = (184, 192, 208, 255)
NH_HI  = (232, 238, 248, 255)

# Legwear & Boots
PN_OUT = (22, 27, 44, 255)
PN_SHD = (36, 48, 76, 255)
PN_MID = (52, 68, 104, 255)
PN_HI  = (74, 95, 138, 255)

BT_OUT = (42, 24, 18, 255)
BT_SHD = (78, 44, 28, 255)
BT_MID = (114, 68, 42, 255)
BT_HI  = (152, 96, 62, 255)

# Clothing (White-cream collared shirt + belt)
CL_OUT = (44, 50, 68, 255)
CL_SHD = (188, 196, 214, 255)
CL_MID = (232, 237, 246, 255)
CL_HI  = (252, 253, 255, 255)
BLT_DK = (58, 34, 22, 255)
GLD_MD = (240, 190, 48, 255)
GLD_HI = (255, 232, 128, 255)
GLD_SH = (182, 126, 20, 255)

# Untidar Alma Mater Adventure Jacket (Default Armor)
UN_OUT = (58, 38, 14, 255)
UN_SHD = (194, 132, 20, 255)
UN_MID = (236, 178, 38, 255)
UN_HI  = (255, 218, 96, 255)
NV_OUT = (18, 28, 52, 255)
NV_SHD = (28, 48, 88, 255)
NV_MID = (42, 72, 128, 255)
NV_HI  = (68, 108, 174, 255)

# Cloth Armor (Blue-Silver Tunic)
CA_OUT = (24, 38, 66, 255)
CA_SHD = (44, 78, 132, 255)
CA_MID = (74, 122, 188, 255)
CA_HI  = (124, 172, 228, 255)
SL_HI  = (224, 234, 248, 255)

# Leather Armor (Hardened Leather + Bronze Pauldrons)
LA_OUT = (44, 24, 16, 255)
LA_SHD = (96, 52, 30, 255)
LA_MID = (138, 78, 44, 255)
LA_HI  = (178, 112, 68, 255)

# Scarf / Accessory Front (Crimson Adventurer Scarf)
SC_OUT = (72, 16, 28, 255)
SC_SHD = (148, 28, 46, 255)
SC_MID = (206, 46, 62, 255)
SC_HI  = (240, 94, 102, 255)

# Backpack / Scroll (Accessory Back)
BP_OUT = (46, 26, 16, 255)
BP_SHD = (92, 54, 30, 255)
BP_MID = (132, 82, 46, 255)
BP_HI  = (172, 116, 70, 255)
PR_MID = (238, 224, 184, 255)
PR_SHD = (196, 178, 134, 255)

# Wooden Sword
WD_OUT = (52, 30, 16, 255)
WD_SHD = (132, 82, 42, 255)
WD_MID = (176, 118, 66, 255)
WD_HI  = (216, 162, 102, 255)

# Iron Sword
IR_OUT = (34, 42, 58, 255)
IR_SHD = (108, 126, 152, 255)
IR_MID = (172, 192, 214, 255)
IR_HI  = (236, 246, 255, 255)

# Effects (Slash & Sparkle)
FX_OUT = (255, 198, 66, 200)
FX_MID = (255, 236, 154, 220)
FX_HI  = (255, 255, 255, 240)
FX_DST = (218, 212, 196, 170)

# Glasses lens
GLS_CY = (158, 228, 255, 230)


def new_cell() -> Image.Image:
    return Image.new("RGBA", (CELL, CELL), T)


def px(img: Image.Image, x: int, y: int, col: tuple) -> None:
    if 0 <= x < CELL and 0 <= y < CELL and col[3] > 0:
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


def mirror_cell(img: Image.Image) -> Image.Image:
    return img.transpose(Image.FLIP_LEFT_RIGHT)


def bob_for_frame(f: int) -> int:
    return -1 if f in (1, 3) else 0


# =====================================================================
# 1. BODY LAYER (Shadow, Chibi Head, Face, Neck, Torso Skin, Arms, Legs)
# =====================================================================
def draw_body_cell(direction: str, frame: int) -> Image.Image:
    if direction == "left":
        return mirror_cell(draw_body_cell("right", frame))

    img = new_cell()
    dy = bob_for_frame(frame)

    # Subtle ground shadow at feet (y=27..29)
    hline(img, 12, 19, 27, SHADOW_GND)
    hline(img, 11, 20, 28, SHADOW_GND)
    hline(img, 12, 19, 29, SHADOW_GND)

    if direction in ("down", "up"):
        # --- Head (x=10..21, y=5..15 + dy) ---
        hline(img, 12, 19, 5 + dy, SK_OUT)
        hline(img, 11, 20, 6 + dy, SK_OUT)
        rect(img, 10, 7 + dy, 21, 13 + dy, SK_OUT)
        hline(img, 11, 20, 14 + dy, SK_OUT)
        hline(img, 12, 19, 15 + dy, SK_OUT)

        # Skin fill
        hline(img, 12, 19, 6 + dy, SK_HI)
        rect(img, 11, 7 + dy, 20, 13 + dy, SK_MID)
        hline(img, 12, 19, 14 + dy, SK_SHD)
        # Side highlights & shading
        vline(img, 11, 8 + dy, 12 + dy, SK_HI)
        vline(img, 20, 8 + dy, 12 + dy, SK_SHD)
        # Ears
        px(img, 9, 10 + dy, SK_OUT); px(img, 9, 11 + dy, SK_OUT); px(img, 10, 11 + dy, SK_SHD)
        px(img, 22, 10 + dy, SK_OUT); px(img, 22, 11 + dy, SK_OUT); px(img, 21, 11 + dy, SK_SHD)

        if direction == "down":
            # Eyes (left x=12..13, right x=18..19, y=10..12)
            rect(img, 12, 10 + dy, 13, 12 + dy, EYE_DK)
            px(img, 12, 10 + dy, EYE_HI)
            rect(img, 18, 10 + dy, 19, 12 + dy, EYE_DK)
            px(img, 18, 10 + dy, EYE_HI)
            # Soft blush
            px(img, 11, 12 + dy, SK_BLH)
            px(img, 20, 12 + dy, SK_BLH)
            # Subtle mouth
            hline(img, 15, 16, 13 + dy, SK_SHD)

        # Neck
        rect(img, 14, 15 + dy, 17, 16 + dy, SK_SHD)
        px(img, 15, 15 + dy, SK_MID); px(img, 16, 15 + dy, SK_MID)

        # Torso base (x=11..20, y=16..22 + dy)
        rect(img, 11, 16 + dy, 20, 22 + dy, SK_OUT)
        rect(img, 12, 17 + dy, 19, 21 + dy, SK_MID)

        # Arms swinging opposite feet
        l_arm_y = 17 + dy + (1 if frame == 1 else (-1 if frame == 3 else 0))
        r_arm_y = 17 + dy + (-1 if frame == 1 else (1 if frame == 3 else 0))
        # Left arm (x=9..10)
        rect(img, 9, l_arm_y, 10, l_arm_y + 4, SK_OUT)
        vline(img, 10, l_arm_y + 1, l_arm_y + 3, SK_MID)
        px(img, 10, l_arm_y + 4, SK_SHD)
        # Right arm (x=21..22)
        rect(img, 21, r_arm_y, 22, r_arm_y + 4, SK_OUT)
        vline(img, 21, r_arm_y + 1, r_arm_y + 3, SK_MID)
        px(img, 21, r_arm_y + 4, SK_SHD)

        # Bare legs base (y=23..27)
        l_leg_bot = 26 if frame == 1 else 27
        r_leg_bot = 26 if frame == 3 else 27
        rect(img, 12, 23 + dy, 14, l_leg_bot, SK_OUT)
        vline(img, 13, 23 + dy, l_leg_bot - 1, SK_MID)
        rect(img, 17, 23 + dy, 19, r_leg_bot, SK_OUT)
        vline(img, 18, 23 + dy, r_leg_bot - 1, SK_MID)

    elif direction == "right":
        # --- Side Profile Head (x=11..21, y=5..15 + dy) ---
        hline(img, 13, 19, 5 + dy, SK_OUT)
        hline(img, 12, 20, 6 + dy, SK_OUT)
        rect(img, 11, 7 + dy, 21, 13 + dy, SK_OUT)
        hline(img, 12, 20, 14 + dy, SK_OUT)
        hline(img, 13, 19, 15 + dy, SK_OUT)

        hline(img, 13, 19, 6 + dy, SK_HI)
        rect(img, 12, 7 + dy, 20, 13 + dy, SK_MID)
        hline(img, 13, 19, 14 + dy, SK_SHD)
        vline(img, 12, 8 + dy, 12 + dy, SK_SHD)
        # Forward nose bump
        px(img, 21, 11 + dy, SK_MID); px(img, 22, 11 + dy, SK_OUT)
        # Forward eye
        rect(img, 18, 10 + dy, 19, 12 + dy, EYE_DK)
        px(img, 18, 10 + dy, EYE_HI)
        px(img, 18, 13 + dy, SK_BLH)
        # Ear on left side of head
        px(img, 11, 10 + dy, SK_OUT); px(img, 12, 11 + dy, SK_SHD)

        # Neck & Torso
        rect(img, 14, 15 + dy, 17, 16 + dy, SK_SHD)
        rect(img, 12, 16 + dy, 19, 22 + dy, SK_OUT)
        rect(img, 13, 17 + dy, 18, 21 + dy, SK_MID)

        # Front arm swing
        arm_dx = 2 if frame == 1 else (-2 if frame == 3 else 0)
        rect(img, 15 + arm_dx, 18 + dy, 17 + arm_dx, 22 + dy, SK_OUT)
        px(img, 16 + arm_dx, 19 + dy, SK_HI)
        px(img, 16 + arm_dx, 20 + dy, SK_MID)
        px(img, 16 + arm_dx, 21 + dy, SK_SHD)

        # Side stride legs
        if frame in (0, 2):
            rect(img, 14, 23 + dy, 17, 27, SK_OUT)
            rect(img, 15, 23 + dy, 16, 26, SK_MID)
        elif frame == 1:
            rect(img, 16, 23 + dy, 19, 27, SK_OUT)
            vline(img, 17, 23 + dy, 26, SK_MID)
            rect(img, 12, 23 + dy, 14, 26, SK_OUT)
            vline(img, 13, 23 + dy, 25, SK_SHD)
        else:
            rect(img, 12, 23 + dy, 15, 27, SK_OUT)
            vline(img, 13, 23 + dy, 26, SK_MID)
            rect(img, 17, 23 + dy, 19, 26, SK_OUT)
            vline(img, 18, 23 + dy, 25, SK_SHD)

    return img


# =====================================================================
# 2. HAIR LAYER (Stylish Adventurer Hair — Player or NPC Silver)
# =====================================================================
def draw_hair_cell(direction: str, frame: int, palette=None) -> Image.Image:
    if direction == "left":
        return mirror_cell(draw_hair_cell("right", frame, palette))

    h_out, h_shd, h_mid, h_hi = palette if palette else (HR_OUT, HR_SHD, HR_MID, HR_HI)
    img = new_cell()
    dy = bob_for_frame(frame)

    if direction == "down":
        # Top spiky crown outline
        hline(img, 12, 19, 3 + dy, h_out)
        hline(img, 10, 21, 4 + dy, h_out)
        rect(img, 9, 5 + dy, 22, 9 + dy, h_out)
        # Inner hair crown
        hline(img, 12, 19, 4 + dy, h_mid)
        hline(img, 11, 20, 5 + dy, h_mid)
        rect(img, 10, 6 + dy, 21, 8 + dy, h_mid)
        # Crown highlight band
        hline(img, 12, 15, 5 + dy, h_hi)
        hline(img, 17, 19, 5 + dy, h_hi)
        hline(img, 11, 13, 6 + dy, h_hi)
        # Bangs over forehead (stylish uneven pixel fringe)
        px(img, 10, 9 + dy, h_shd); px(img, 11, 9 + dy, h_mid); px(img, 12, 9 + dy, h_shd)
        px(img, 14, 9 + dy, h_mid); px(img, 15, 9 + dy, h_shd); px(img, 16, 9 + dy, h_mid)
        px(img, 18, 9 + dy, h_shd); px(img, 20, 9 + dy, h_mid); px(img, 21, 9 + dy, h_shd)
        px(img, 15, 10 + dy, h_out)
        # Side locks framing face
        px(img, 9, 10 + dy, h_out); px(img, 10, 10 + dy, h_shd)
        px(img, 22, 10 + dy, h_out); px(img, 21, 10 + dy, h_shd)
        px(img, 10, 11 + dy, h_out); px(img, 21, 11 + dy, h_out)
        # Small top cowlick
        px(img, 15, 2 + dy, h_out); px(img, 16, 3 + dy, h_hi)

    elif direction == "up":
        # Full back of hair covering head cleanly
        hline(img, 12, 19, 3 + dy, h_out)
        hline(img, 10, 21, 4 + dy, h_out)
        rect(img, 9, 5 + dy, 22, 14 + dy, h_out)
        hline(img, 11, 20, 15 + dy, h_out)
        # Fill
        hline(img, 12, 19, 4 + dy, h_mid)
        rect(img, 10, 5 + dy, 21, 13 + dy, h_mid)
        hline(img, 11, 20, 14 + dy, h_shd)
        # Shading & shine
        hline(img, 12, 19, 6 + dy, h_hi)
        hline(img, 13, 18, 7 + dy, h_hi)
        hline(img, 10, 21, 12 + dy, h_shd)
        hline(img, 10, 21, 13 + dy, h_shd)
        # Textured hair tips
        px(img, 12, 15 + dy, h_shd); px(img, 15, 15 + dy, h_shd); px(img, 19, 15 + dy, h_shd)
        px(img, 15, 2 + dy, h_out)

    elif direction == "right":
        # Swept profile hair
        hline(img, 12, 19, 3 + dy, h_out)
        hline(img, 10, 21, 4 + dy, h_out)
        rect(img, 9, 5 + dy, 21, 9 + dy, h_out)
        rect(img, 9, 10 + dy, 14, 14 + dy, h_out)
        # Fill
        hline(img, 12, 19, 4 + dy, h_mid)
        rect(img, 10, 5 + dy, 20, 8 + dy, h_mid)
        rect(img, 10, 9 + dy, 13, 13 + dy, h_shd)
        vline(img, 11, 6 + dy, 12 + dy, h_mid)
        # Highlight
        hline(img, 13, 18, 5 + dy, h_hi)
        hline(img, 12, 15, 6 + dy, h_hi)
        # Front bangs
        px(img, 19, 9 + dy, h_mid); px(img, 20, 9 + dy, h_shd); px(img, 21, 9 + dy, h_out)
        px(img, 21, 8 + dy, h_mid); px(img, 22, 8 + dy, h_out)
        px(img, 14, 2 + dy, h_out)

    return img


# =====================================================================
# 3. LEGWEAR LAYER (Navy Adventure Trousers + Leather Boots)
# =====================================================================
def draw_legwear_cell(direction: str, frame: int) -> Image.Image:
    if direction == "left":
        return mirror_cell(draw_legwear_cell("right", frame))

    img = new_cell()
    dy = bob_for_frame(frame)

    if direction in ("down", "up"):
        # Waistband
        rect(img, 11, 22 + dy, 20, 23 + dy, PN_OUT)
        hline(img, 12, 19, 22 + dy, PN_SHD)
        hline(img, 12, 19, 23 + dy, PN_MID)

        # Left leg & boot
        l_off = -1 if frame == 1 else 0
        rect(img, 11, 23 + dy, 15, 26 + l_off, PN_OUT)
        rect(img, 12, 23 + dy, 14, 25 + l_off, PN_MID)
        px(img, 12, 24 + dy, PN_HI)
        # Left boot
        rect(img, 11, 26 + l_off, 15, 28 + l_off, BT_OUT)
        hline(img, 12, 14, 26 + l_off, BT_HI)
        hline(img, 12, 14, 27 + l_off, BT_MID)

        # Right leg & boot
        r_off = -1 if frame == 3 else 0
        rect(img, 16, 23 + dy, 20, 26 + r_off, PN_OUT)
        rect(img, 17, 23 + dy, 19, 25 + r_off, PN_MID)
        px(img, 17, 24 + dy, PN_HI)
        # Right boot
        rect(img, 16, 26 + r_off, 20, 28 + r_off, BT_OUT)
        hline(img, 17, 19, 26 + r_off, BT_HI)
        hline(img, 17, 19, 27 + r_off, BT_MID)

    elif direction == "right":
        rect(img, 12, 22 + dy, 19, 23 + dy, PN_OUT)
        hline(img, 13, 18, 22 + dy, PN_MID)

        if frame in (0, 2):
            rect(img, 13, 23 + dy, 18, 25, PN_OUT)
            rect(img, 14, 23 + dy, 17, 25, PN_MID)
            px(img, 16, 24 + dy, PN_HI)
            # Boot facing right
            rect(img, 13, 26, 19, 28, BT_OUT)
            hline(img, 14, 18, 26, BT_HI)
            hline(img, 14, 18, 27, BT_MID)
        elif frame == 1:
            # Back leg (darker)
            rect(img, 11, 23 + dy, 14, 25, PN_OUT)
            vline(img, 12, 23 + dy, 25, PN_SHD); vline(img, 13, 23 + dy, 25, PN_SHD)
            rect(img, 10, 25, 14, 27, BT_OUT)
            hline(img, 11, 13, 26, BT_SHD)
            # Front leg forward
            rect(img, 16, 23 + dy, 19, 25, PN_OUT)
            rect(img, 17, 23 + dy, 18, 25, PN_HI)
            rect(img, 16, 26, 21, 28, BT_OUT)
            hline(img, 17, 20, 26, BT_HI)
            hline(img, 17, 20, 27, BT_MID)
        else:
            # Back leg forward-behind opposite stride
            rect(img, 16, 23 + dy, 19, 25, PN_OUT)
            rect(img, 17, 23 + dy, 18, 25, PN_SHD)
            rect(img, 16, 25, 20, 27, BT_OUT)
            hline(img, 17, 19, 26, BT_SHD)
            # Front leg planted back
            rect(img, 12, 23 + dy, 15, 25, PN_OUT)
            rect(img, 13, 23 + dy, 14, 25, PN_MID)
            rect(img, 12, 26, 17, 28, BT_OUT)
            hline(img, 13, 16, 26, BT_HI)
            hline(img, 13, 16, 27, BT_MID)

    return img


# =====================================================================
# 4. CLOTHING LAYER (Crisp White Collared Shirt + Leather Belt)
# =====================================================================
def draw_clothing_cell(direction: str, frame: int) -> Image.Image:
    if direction == "left":
        return mirror_cell(draw_clothing_cell("right", frame))

    img = new_cell()
    dy = bob_for_frame(frame)

    if direction in ("down", "up"):
        rect(img, 11, 16 + dy, 20, 22 + dy, CL_OUT)
        rect(img, 12, 16 + dy, 19, 21 + dy, CL_MID)
        hline(img, 12, 19, 16 + dy, CL_HI)
        vline(img, 12, 17 + dy, 20 + dy, CL_HI)
        vline(img, 19, 17 + dy, 20 + dy, CL_SHD)
        # Belt & gold buckle
        hline(img, 11, 20, 21 + dy, BLT_DK)
        if direction == "down":
            hline(img, 15, 16, 21 + dy, GLD_MD)
            px(img, 15, 21 + dy, GLD_HI)
            # Collar V
            px(img, 14, 16 + dy, CL_SHD); px(img, 17, 16 + dy, CL_SHD)
            px(img, 15, 17 + dy, CL_SHD); px(img, 16, 17 + dy, CL_SHD)
        # Sleeves
        l_arm_y = 16 + dy + (1 if frame == 1 else 0)
        r_arm_y = 16 + dy + (1 if frame == 3 else 0)
        rect(img, 9, l_arm_y, 11, l_arm_y + 2, CL_OUT)
        px(img, 10, l_arm_y + 1, CL_MID)
        rect(img, 20, r_arm_y, 22, r_arm_y + 2, CL_OUT)
        px(img, 21, r_arm_y + 1, CL_MID)

    elif direction == "right":
        rect(img, 12, 16 + dy, 19, 22 + dy, CL_OUT)
        rect(img, 13, 16 + dy, 18, 21 + dy, CL_MID)
        vline(img, 18, 17 + dy, 20 + dy, CL_HI)
        vline(img, 13, 17 + dy, 20 + dy, CL_SHD)
        hline(img, 12, 19, 21 + dy, BLT_DK)
        px(img, 18, 21 + dy, GLD_MD)
        # Sleeve on swinging arm
        arm_dx = 1 if frame == 1 else (-1 if frame == 3 else 0)
        rect(img, 14 + arm_dx, 17 + dy, 17 + arm_dx, 19 + dy, CL_OUT)
        hline(img, 15 + arm_dx, 16 + arm_dx, 18 + dy, CL_HI)

    return img


# =====================================================================
# 5. ARMOR LAYER (Untidar Gold-Navy Jacket / Cloth Armor / Leather Armor)
# =====================================================================
def draw_armor_cell(direction: str, frame: int, style: str = "untidar") -> Image.Image:
    if direction == "left":
        return mirror_cell(draw_armor_cell("right", frame, style))

    if style == "untidar":
        a_out, a_shd, a_mid, a_hi = UN_OUT, UN_SHD, UN_MID, UN_HI
        trim_dk, trim_md = NV_SHD, NV_MID
    elif style == "cloth":
        a_out, a_shd, a_mid, a_hi = CA_OUT, CA_SHD, CA_MID, CA_HI
        trim_dk, trim_md = CL_SHD, SL_HI
    else:  # leather
        a_out, a_shd, a_mid, a_hi = LA_OUT, LA_SHD, LA_MID, LA_HI
        trim_dk, trim_md = GLD_SH, GLD_MD

    img = new_cell()
    dy = bob_for_frame(frame)

    if direction == "down":
        # Open-front jacket / chestplate
        rect(img, 10, 16 + dy, 21, 22 + dy, a_out)
        rect(img, 11, 16 + dy, 20, 21 + dy, a_mid)
        # Left/right shading
        vline(img, 11, 17 + dy, 21 + dy, a_hi)
        vline(img, 20, 17 + dy, 21 + dy, a_shd)
        hline(img, 11, 20, 21 + dy, a_shd)
        if style == "untidar":
            # Open white shirt center strip + navy lapels + Untidar gold badge
            vline(img, 15, 17 + dy, 20 + dy, T)
            vline(img, 16, 17 + dy, 20 + dy, T)
            vline(img, 14, 16 + dy, 20 + dy, trim_md)
            vline(img, 17, 16 + dy, 20 + dy, trim_md)
            hline(img, 12, 19, 16 + dy, trim_dk)
            px(img, 18, 18 + dy, NV_HI)  # Untidar crest emblem
            px(img, 19, 18 + dy, GLD_HI)
        elif style == "cloth":
            # Silver trim down center + short capelet shoulders
            vline(img, 15, 16 + dy, 21 + dy, trim_md)
            vline(img, 16, 16 + dy, 21 + dy, trim_dk)
            hline(img, 11, 20, 16 + dy, trim_md)
        else:
            # Leather cuirass with bronze pauldrons & diagonal strap
            rect(img, 9, 15 + dy, 12, 18 + dy, a_out)
            rect(img, 10, 16 + dy, 11, 17 + dy, trim_md)
            rect(img, 19, 15 + dy, 22, 18 + dy, a_out)
            rect(img, 20, 16 + dy, 21, 17 + dy, trim_md)
            # Diagonal chest strap
            for k in range(5):
                px(img, 13 + k, 16 + dy + k, BLT_DK)
            px(img, 15, 18 + dy, GLD_HI)

        # Sleeves
        l_arm_y = 16 + dy + (1 if frame == 1 else 0)
        r_arm_y = 16 + dy + (1 if frame == 3 else 0)
        rect(img, 9, l_arm_y, 10, l_arm_y + 3, a_out)
        vline(img, 10, l_arm_y + 1, l_arm_y + 2, a_mid)
        rect(img, 21, r_arm_y, 22, r_arm_y + 3, a_out)
        vline(img, 21, r_arm_y + 1, r_arm_y + 2, a_shd)

    elif direction == "up":
        rect(img, 10, 16 + dy, 21, 22 + dy, a_out)
        rect(img, 11, 16 + dy, 20, 21 + dy, a_mid)
        hline(img, 11, 20, 16 + dy, trim_md)
        hline(img, 11, 20, 21 + dy, a_shd)
        vline(img, 11, 17 + dy, 20 + dy, a_hi)
        vline(img, 20, 17 + dy, 20 + dy, a_shd)
        if style == "leather":
            rect(img, 9, 15 + dy, 12, 18 + dy, a_out)
            rect(img, 10, 16 + dy, 11, 17 + dy, trim_md)
            rect(img, 19, 15 + dy, 22, 18 + dy, a_out)
            rect(img, 20, 16 + dy, 21, 17 + dy, trim_md)
        # Sleeves
        l_arm_y = 16 + dy + (1 if frame == 1 else 0)
        r_arm_y = 16 + dy + (1 if frame == 3 else 0)
        rect(img, 9, l_arm_y, 10, l_arm_y + 3, a_out)
        vline(img, 10, l_arm_y + 1, l_arm_y + 2, a_mid)
        rect(img, 21, r_arm_y, 22, r_arm_y + 3, a_out)
        vline(img, 21, r_arm_y + 1, r_arm_y + 2, a_shd)

    elif direction == "right":
        rect(img, 11, 16 + dy, 20, 22 + dy, a_out)
        rect(img, 12, 16 + dy, 19, 21 + dy, a_mid)
        vline(img, 19, 17 + dy, 20 + dy, a_hi)
        vline(img, 12, 17 + dy, 20 + dy, a_shd)
        hline(img, 12, 19, 16 + dy, trim_md)
        if style == "leather":
            rect(img, 14, 15 + dy, 18, 18 + dy, a_out)
            rect(img, 15, 16 + dy, 17, 17 + dy, trim_md)
        # Side sleeve
        arm_dx = 1 if frame == 1 else (-1 if frame == 3 else 0)
        rect(img, 14 + arm_dx, 17 + dy, 17 + arm_dx, 20 + dy, a_out)
        rect(img, 15 + arm_dx, 18 + dy, 16 + arm_dx, 19 + dy, a_hi)

    return img


# =====================================================================
# 6. ACCESSORY BACK (Explorer Leather Backpack + Campus Map Scroll)
# =====================================================================
def draw_backpack_cell(direction: str, frame: int) -> Image.Image:
    if direction == "left":
        return mirror_cell(draw_backpack_cell("right", frame))

    img = new_cell()
    dy = bob_for_frame(frame)

    if direction == "up":
        # Full backpack visible on back!
        rect(img, 11, 15 + dy, 20, 22 + dy, BP_OUT)
        rect(img, 12, 16 + dy, 19, 21 + dy, BP_MID)
        hline(img, 12, 19, 16 + dy, BP_HI)
        hline(img, 12, 19, 21 + dy, BP_SHD)
        # Top flap & gold clasp
        hline(img, 12, 19, 18 + dy, BP_OUT)
        px(img, 15, 18 + dy, GLD_HI); px(img, 16, 18 + dy, GLD_MD)
        # Rolled campus parchment scroll on top
        rect(img, 12, 13 + dy, 19, 15 + dy, BP_OUT)
        hline(img, 13, 18, 14 + dy, PR_MID)
        px(img, 15, 14 + dy, SC_MID); px(img, 16, 14 + dy, SC_MID)
    elif direction == "down":
        # Subtle scroll ends & bag edges peeking behind shoulders
        px(img, 10, 15 + dy, BP_OUT); px(img, 10, 16 + dy, PR_MID)
        px(img, 21, 15 + dy, BP_OUT); px(img, 21, 16 + dy, PR_MID)
        vline(img, 10, 17 + dy, 20 + dy, BP_SHD)
        vline(img, 21, 17 + dy, 20 + dy, BP_SHD)
    elif direction == "right":
        # Backpack sticking neatly off the back-left side!
        rect(img, 8, 15 + dy, 12, 22 + dy, BP_OUT)
        rect(img, 9, 16 + dy, 11, 21 + dy, BP_MID)
        vline(img, 9, 16 + dy, 20 + dy, BP_HI)
        hline(img, 9, 11, 18 + dy, BP_SHD)
        px(img, 9, 18 + dy, GLD_HI)
        # Rolled scroll on top
        rect(img, 9, 13 + dy, 12, 15 + dy, BP_OUT)
        hline(img, 10, 11, 14 + dy, PR_MID)

    return img


# =====================================================================
# 7. ACCESSORY FRONT (Crimson-Gold Adventurer Scarf)
# =====================================================================
def draw_scarf_cell(direction: str, frame: int) -> Image.Image:
    if direction == "left":
        return mirror_cell(draw_scarf_cell("right", frame))

    img = new_cell()
    dy = bob_for_frame(frame)
    flutter = 1 if frame in (1, 3) else 0

    if direction == "down":
        rect(img, 12, 15 + dy, 19, 17 + dy, SC_OUT)
        hline(img, 13, 18, 16 + dy, SC_MID)
        hline(img, 13, 15, 16 + dy, SC_HI)
        px(img, 16, 16 + dy, GLD_HI)  # scarf pin
        # Hanging scarf tail
        rect(img, 16 + flutter, 17 + dy, 18 + flutter, 20 + dy, SC_OUT)
        vline(img, 17 + flutter, 17 + dy, 19 + dy, SC_MID)
        px(img, 17 + flutter, 19 + dy, GLD_MD)
    elif direction == "up":
        rect(img, 12, 15 + dy, 19, 17 + dy, SC_OUT)
        hline(img, 13, 18, 16 + dy, SC_SHD)
    elif direction == "right":
        rect(img, 13, 15 + dy, 19, 17 + dy, SC_OUT)
        hline(img, 14, 18, 16 + dy, SC_MID)
        px(img, 18, 16 + dy, SC_HI)
        # Trailing scarf flutter behind neck
        rect(img, 10 - flutter, 16 + dy, 13, 18 + dy, SC_OUT)
        hline(img, 11 - flutter, 12, 17 + dy, SC_MID)
        px(img, 11 - flutter, 17 + dy, GLD_MD)

    return img


# =====================================================================
# 8. HEADGEAR LAYER (Optional Adventurer Bandana/Cap — Default Transparent)
# =====================================================================
def draw_headgear_cell(direction: str, frame: int, empty: bool = True) -> Image.Image:
    if empty:
        return new_cell()
    if direction == "left":
        return mirror_cell(draw_headgear_cell("right", frame, False))

    img = new_cell()
    dy = bob_for_frame(frame)
    # Navy & Gold Campus Adventurer Headband
    if direction in ("down", "up"):
        rect(img, 10, 6 + dy, 21, 8 + dy, NV_OUT)
        hline(img, 11, 20, 7 + dy, NV_MID)
        if direction == "down":
            hline(img, 15, 16, 7 + dy, GLD_HI)
    elif direction == "right":
        rect(img, 10, 6 + dy, 21, 8 + dy, NV_OUT)
        hline(img, 11, 20, 7 + dy, NV_MID)
        px(img, 19, 7 + dy, GLD_HI)
    return img


# =====================================================================
# 9. WEAPON LAYER (Wooden Sword / Iron Sword / Starter Sword)
# =====================================================================
def draw_weapon_cell(direction: str, frame: int, style: str = "wooden") -> Image.Image:
    if direction == "left":
        return mirror_cell(draw_weapon_cell("right", frame, style))

    if style == "wooden":
        w_out, w_shd, w_mid, w_hi = WD_OUT, WD_SHD, WD_MID, WD_HI
        grd_col, hilt_col = BT_SHD, BT_OUT
    else:  # iron
        w_out, w_shd, w_mid, w_hi = IR_OUT, IR_SHD, IR_MID, IR_HI
        grd_col, hilt_col = GLD_MD, NV_SHD

    img = new_cell()
    dy = bob_for_frame(frame)

    if direction == "down":
        # Held in right hand (character's right = viewer's left, x=6..9)
        y_off = dy + (1 if frame == 1 else (-1 if frame == 3 else 0))
        # Pommel & hilt
        px(img, 8, 19 + y_off, hilt_col)
        px(img, 8, 20 + y_off, hilt_col)
        # Crossguard
        hline(img, 7, 9, 21 + y_off, w_out)
        hline(img, 7, 9, 21 + y_off, grd_col)
        # Blade pointing down-forward
        rect(img, 7, 22 + y_off, 9, 27 + y_off, w_out)
        vline(img, 8, 22 + y_off, 26 + y_off, w_mid)
        px(img, 8, 23 + y_off, w_hi)
        px(img, 8, 24 + y_off, w_hi)
        px(img, 8, 27 + y_off, w_shd)

    elif direction == "up":
        # Held on character's right (= viewer's right, x=22..24) pointing upward
        y_off = dy + (-1 if frame == 1 else (1 if frame == 3 else 0))
        rect(img, 22, 11 + y_off, 24, 17 + y_off, w_out)
        vline(img, 23, 12 + y_off, 16 + y_off, w_mid)
        px(img, 23, 13 + y_off, w_hi)
        hline(img, 22, 24, 17 + y_off, grd_col)
        px(img, 23, 18 + y_off, hilt_col)

    elif direction == "right":
        # Held horizontally/diagonally forward from right hand
        arm_dx = 2 if frame == 1 else (-1 if frame == 3 else 0)
        bx = 18 + arm_dx
        by = 20 + dy
        # Hilt & guard
        px(img, bx - 1, by, hilt_col)
        vline(img, bx, by - 1, by + 1, grd_col)
        # Diagonal blade upward-right
        for k in range(1, 7):
            px(img, bx + k, by - (k // 2) - 1, w_out)
            px(img, bx + k, by - (k // 2) + 1, w_out)
            px(img, bx + k, by - (k // 2), w_hi if k >= 4 else w_mid)
        px(img, bx + 7, by - 3, w_out)

    return img


# =====================================================================
# 10. EFFECTS LAYER (Subtle Motion/Slash Glints on Action Frames)
# =====================================================================
def draw_effects_cell(direction: str, frame: int) -> Image.Image:
    if direction == "left":
        return mirror_cell(draw_effects_cell("right", frame))

    img = new_cell()
    # Keep neutral frames (0, 2) completely clean so idle/walk looks crisp;
    # Add light footstep dust puff on frame 1 & 3 for lively feedback!
    if frame == 1:
        px(img, 11, 28, FX_DST); px(img, 10, 27, FX_DST)
    elif frame == 3:
        px(img, 20, 28, FX_DST); px(img, 21, 27, FX_DST)
    return img


# =====================================================================
# 11. NPC GUIDE SPRITESHEET (Prof. Untidar — Composite 128x128)
# =====================================================================
def draw_npc_guide_cell(direction: str, frame: int) -> Image.Image:
    if direction == "left":
        return mirror_cell(draw_npc_guide_cell("right", frame))

    img = draw_body_cell(direction, frame)
    dy = bob_for_frame(frame)

    # Layer 1: Navy Trousers + Dark Shoes
    legs = draw_legwear_cell(direction, frame)
    img = Image.alpha_composite(img, legs)

    # Layer 2: Distinguished Navy-Gold Professor Coat
    coat = new_cell()
    if direction == "down":
        rect(img, 10, 16 + dy, 21, 24 + dy, NV_OUT)
        rect(img, 11, 16 + dy, 20, 23 + dy, NV_MID)
        vline(img, 11, 17 + dy, 22 + dy, NV_HI)
        vline(img, 20, 17 + dy, 22 + dy, NV_SHD)
        # White shirt & crimson academic tie
        vline(img, 15, 16 + dy, 22 + dy, CL_HI)
        vline(img, 16, 16 + dy, 22 + dy, CL_MID)
        vline(img, 15, 17 + dy, 20 + dy, SC_MID)
        # Gold lapels & hem
        vline(img, 14, 16 + dy, 23 + dy, GLD_MD)
        vline(img, 17, 16 + dy, 23 + dy, GLD_MD)
        hline(img, 11, 20, 23 + dy, GLD_SH)
        # Sleeves
        rect(img, 9, 16 + dy, 10, 20 + dy, NV_OUT); vline(img, 10, 17 + dy, 19 + dy, NV_MID)
        rect(img, 21, 16 + dy, 22, 20 + dy, NV_OUT); vline(img, 21, 17 + dy, 19 + dy, NV_SHD)
        # Holding Campus Codex Book on right side (viewer's right)
        rect(img, 20, 19 + dy, 24, 23 + dy, BP_OUT)
        rect(img, 21, 20 + dy, 23, 22 + dy, BP_MID)
        px(img, 22, 21 + dy, GLD_HI)
    elif direction == "up":
        rect(img, 10, 16 + dy, 21, 24 + dy, NV_OUT)
        rect(img, 11, 16 + dy, 20, 23 + dy, NV_MID)
        hline(img, 11, 20, 16 + dy, GLD_MD)
        hline(img, 11, 20, 23 + dy, GLD_SH)
        rect(img, 9, 16 + dy, 10, 20 + dy, NV_OUT)
        rect(img, 21, 16 + dy, 22, 20 + dy, NV_OUT)
    elif direction == "right":
        rect(img, 11, 16 + dy, 20, 24 + dy, NV_OUT)
        rect(img, 12, 16 + dy, 19, 23 + dy, NV_MID)
        vline(img, 19, 17 + dy, 22 + dy, GLD_MD)
        hline(img, 12, 19, 23 + dy, GLD_SH)
        # Codex book held forward
        rect(img, 18, 19 + dy, 22, 23 + dy, BP_OUT)
        rect(img, 19, 20 + dy, 21, 22 + dy, BP_MID)
        px(img, 20, 21 + dy, GLD_HI)

    # Layer 3: Silver-grey professor hair
    hair = draw_hair_cell(direction, frame, (NH_OUT, NH_SHD, NH_MID, NH_HI))
    img = Image.alpha_composite(img, hair)

    # Layer 4: Gold-rim Round Spectacles + Neat Silver Mustache (Down & Right)
    if direction == "down":
        # Thin gold-rim glasses framing eyes cleanly without obscuring pupils
        hline(img, 11, 14, 9 + dy, GLD_SH); hline(img, 17, 20, 9 + dy, GLD_SH)
        px(img, 15, 11 + dy, GLD_MD); px(img, 16, 11 + dy, GLD_MD)
        px(img, 11, 11 + dy, GLD_SH); px(img, 14, 11 + dy, GLD_SH)
        px(img, 17, 11 + dy, GLD_SH); px(img, 20, 11 + dy, GLD_SH)
        px(img, 12, 10 + dy, GLS_CY); px(img, 18, 10 + dy, GLS_CY)
        # Wise silver mustache
        hline(img, 14, 17, 13 + dy, NH_HI)
        px(img, 13, 13 + dy, NH_MID); px(img, 18, 13 + dy, NH_MID)
    elif direction == "right":
        px(img, 17, 10 + dy, GLD_SH); px(img, 20, 10 + dy, GLD_SH)
        px(img, 18, 10 + dy, GLS_CY)
        hline(img, 18, 20, 13 + dy, NH_HI)

    return img


def build_sheet(draw_fn) -> Image.Image:
    sheet = Image.new("RGBA", SHEET_SIZE, T)
    dirs = ["down", "up", "right", "left"]
    for row, d in enumerate(dirs):
        for col in range(COLS):
            cell = draw_fn(d, col)
            sheet.paste(cell, (col * CELL, row * CELL))
    return sheet


def composite_sheets_directional(back, body, legs, cloth, armor, hair, front, weapon, fx) -> Image.Image:
    out = Image.new("RGBA", SHEET_SIZE, T)
    for row in range(ROWS):
        y0 = row * CELL
        box = (0, y0, SHEET_SIZE[0], y0 + CELL)
        if row == 1:  # Facing UP: backpack renders over armor, below hair!
            order = [body, legs, cloth, armor, back, hair, front, weapon, fx]
        else:
            order = [back, body, legs, cloth, armor, hair, front, weapon, fx]
        strip = Image.new("RGBA", (SHEET_SIZE[0], CELL), T)
        for s in order:
            strip = Image.alpha_composite(strip, s.crop(box))
        out.paste(strip, (0, y0))
    return out


def main() -> None:
    root = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
    player_dir = os.path.join(root, "assets", "characters", "player")
    equip_dir = os.path.join(root, "assets", "characters", "equipment")
    npc_dir = os.path.join(root, "assets", "characters", "npc")
    os.makedirs(player_dir, exist_ok=True)
    os.makedirs(equip_dir, exist_ok=True)
    os.makedirs(npc_dir, exist_ok=True)

    # 1. Generate all 10 Player Modular Layers
    s_back = build_sheet(draw_backpack_cell)
    s_body = build_sheet(draw_body_cell)
    s_legs = build_sheet(draw_legwear_cell)
    s_cloth = build_sheet(draw_clothing_cell)
    s_armor = build_sheet(lambda d, f: draw_armor_cell(d, f, "untidar"))
    s_head = build_sheet(lambda d, f: draw_headgear_cell(d, f, empty=True))
    s_hair = build_sheet(draw_hair_cell)
    s_front = build_sheet(draw_scarf_cell)
    s_weapon = build_sheet(lambda d, f: draw_weapon_cell(d, f, "wooden"))
    s_fx = build_sheet(draw_effects_cell)

    player_layers = {
        "accessory_back.png": s_back,
        "body.png": s_body,
        "legwear.png": s_legs,
        "clothing.png": s_cloth,
        "armor.png": s_armor,
        "headgear.png": s_head,
        "hair.png": s_hair,
        "accessory_front.png": s_front,
        "weapon.png": s_weapon,
        "effects.png": s_fx,
    }
    for fname, img in player_layers.items():
        img.save(os.path.join(player_dir, fname))

    # 2. Generate 4 Equipment Visual Spritesheets
    s_wood_sw = build_sheet(lambda d, f: draw_weapon_cell(d, f, "wooden"))
    s_iron_sw = build_sheet(lambda d, f: draw_weapon_cell(d, f, "iron"))
    s_cloth_ar = build_sheet(lambda d, f: draw_armor_cell(d, f, "cloth"))
    s_leath_ar = build_sheet(lambda d, f: draw_armor_cell(d, f, "leather"))

    s_wood_sw.save(os.path.join(equip_dir, "wooden_sword_sheet.png"))
    s_iron_sw.save(os.path.join(equip_dir, "iron_sword_sheet.png"))
    s_cloth_ar.save(os.path.join(equip_dir, "cloth_armor_sheet.png"))
    s_leath_ar.save(os.path.join(equip_dir, "leather_armor_sheet.png"))

    # 3. Generate Prof. Untidar NPC Spritesheet
    s_npc = build_sheet(draw_npc_guide_cell)
    s_npc.save(os.path.join(npc_dir, "npc_guide.png"))

    # 4. Render 4x-zoomed visual showcase preview to scratch for QA inspection
    preview_dir = "/Users/restuwibisono/.gemini/antigravity/brain/7c959325-c427-4366-a620-f280a514e145/scratch"
    os.makedirs(preview_dir, exist_ok=True)

    comp_default = composite_sheets_directional(s_back, s_body, s_legs, s_cloth, s_armor, s_hair, s_front, s_weapon, s_fx)
    comp_leather_iron = composite_sheets_directional(s_back, s_body, s_legs, s_cloth, s_leath_ar, s_hair, s_front, s_iron_sw, s_fx)
    comp_cloth = composite_sheets_directional(s_back, s_body, s_legs, s_cloth, s_cloth_ar, s_hair, s_front, s_iron_sw, s_fx)

    # Assemble 4-panel showcase side-by-side on dark neutral slate background
    gap = 12
    board_w = 128 * 4 + gap * 5
    board_h = 128 + gap * 2
    board = Image.new("RGBA", (board_w, board_h), (42, 48, 62, 255))
    for i, panel in enumerate([comp_default, comp_leather_iron, comp_cloth, s_npc]):
        board.alpha_composite(panel, (gap + i * (128 + gap), gap))

    board_zoomed = board.resize((board_w * 3, board_h * 3), Image.NEAREST)
    preview_path = os.path.join(preview_dir, "character_assets_preview.png")
    board_zoomed.save(preview_path)

    print(f"[OK] Generated 10 player layers, 4 equipment sheets, 1 NPC sheet.")
    print(f"[OK] Visual QA preview saved to: {preview_path}")


if __name__ == "__main__":
    main()
