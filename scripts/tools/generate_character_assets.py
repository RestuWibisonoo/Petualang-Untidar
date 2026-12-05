#!/usr/bin/env python3
"""
Petualang Untidar — High-Craft Modular 32x32 Character & Campus NPC Pixel Art Generator (v2)
Conforms strictly to docs/art/character-asset-standard.md:
- 128x128 RGBA PNG (4 cols x 4 rows, 32x32 per frame)
- Row 0: Down (frames 0..3), Row 1: Up (4..7), Row 2: Right (8..11), Row 3: Left (12..15)
- Bottom-center pivot: (16, 28) on every 32x32 cell
- Zero anti-aliasing, transparent background (#00000000), hue-shifted outlines,
  4-tone organic shading, expressive shaded eyes, dynamic secondary motion,
  and 2-layer grounded contact shadows.
"""

import os
from PIL import Image

CELL = 32
COLS = 4
ROWS = 4
SHEET_SIZE = (CELL * COLS, CELL * ROWS)

# =====================================================================
# STUDIO HUE-SHIFTED PIXEL ART PALETTE (Sunlit Minish Cap / CrossCode)
# =====================================================================
T = (0, 0, 0, 0)

# 2-Layer Grounded Oval Shadow
SH_OUTER = (14, 18, 32, 64)
SH_CORE  = (12, 15, 28, 132)

# Skin (Warm sunlit peach with plum-umber outlines)
SK_OUT = (52, 28, 34, 255)
SK_SH2 = (182, 118, 92, 255)
SK_SHD = (214, 152, 114, 255)
SK_MID = (246, 198, 158, 255)
SK_HI  = (255, 228, 200, 255)
SK_BLH = (242, 144, 136, 255)
SK_MTH = (186, 110, 92, 255)

# Expressive Eyes
EYE_DK   = (24, 22, 42, 255)
EYE_IRIS = (44, 74, 136, 255)   # Deep lively sapphire-indigo iris
EYE_LOW  = (96, 148, 212, 255)  # Subtle lower catchglow
EYE_BRN  = (82, 48, 36, 255)    # Warm dark brown iris (for NPC variety)
EYE_BRN2 = (132, 82, 54, 255)
EYE_HI   = (252, 254, 255, 255)

# Player Hair (Rich chestnut-mahogany with sunlit amber sheen)
HR_OUT  = (34, 18, 22, 255)
HR_SHD  = (66, 36, 32, 255)
HR_MID  = (108, 62, 44, 255)
HR_HI   = (152, 96, 66, 255)
HR_SPEC = (196, 136, 92, 255)

# Silver-White Academic Hair (Prof. Untidar)
NH_OUT  = (42, 46, 66, 255)
NH_SHD  = (146, 156, 178, 255)
NH_MID  = (190, 200, 218, 255)
NH_HI   = (230, 238, 250, 255)
NH_SPEC = (250, 252, 255, 255)

# Dark Charcoal / Ink Hair (Pak Budi, Raka)
BK_OUT  = (20, 22, 34, 255)
BK_SHD  = (38, 42, 60, 255)
BK_MID  = (60, 66, 90, 255)
BK_HI   = (92, 102, 132, 255)
BK_SPEC = (128, 140, 174, 255)

# Warm Espresso Hair (Dimas)
ES_OUT  = (32, 20, 18, 255)
ES_SHD  = (58, 38, 28, 255)
ES_MID  = (90, 58, 40, 255)
ES_HI   = (128, 86, 58, 255)
ES_SPEC = (164, 116, 80, 255)

# Legwear & Trousers
PN_OUT = (20, 24, 44, 255)
PN_SHD = (34, 46, 78, 255)
PN_MID = (52, 70, 112, 255)
PN_HI  = (78, 102, 152, 255)

# Slate / Charcoal Chinos (NPC variety)
CH_OUT = (24, 26, 36, 255)
CH_SHD = (44, 48, 62, 255)
CH_MID = (66, 72, 90, 255)
CH_HI  = (94, 102, 124, 255)

# Leather Boots
BT_OUT  = (40, 22, 18, 255)
BT_SHD  = (76, 42, 26, 255)
BT_MID  = (118, 68, 40, 255)
BT_HI   = (164, 104, 64, 255)
BT_TRIM = (196, 142, 92, 255)

# Campus Sneakers (White/Navy)
SN_OUT = (30, 36, 54, 255)
SN_SHD = (156, 166, 188, 255)
SN_MID = (218, 224, 236, 255)
SN_HI  = (248, 250, 255, 255)

# Crisp White Shirt / Blouse
CL_OUT = (44, 48, 70, 255)
CL_SHD = (182, 192, 214, 255)
CL_MID = (232, 238, 248, 255)
CL_HI  = (252, 254, 255, 255)

# Leather Belt & Gold Brass
BLT_DK = (54, 30, 20, 255)
BLT_MD = (96, 54, 34, 255)
GLD_SH = (176, 116, 18, 255)
GLD_MD = (238, 184, 42, 255)
GLD_HI = (255, 236, 134, 255)

# Untidar Signature Alma Mater Jacket (Rich Golden Amber + Deep Royal Navy)
UN_OUT = (62, 34, 14, 255)
UN_SHD = (188, 122, 18, 255)
UN_MID = (238, 178, 36, 255)
UN_HI  = (255, 218, 86, 255)
UN_SP  = (255, 242, 154, 255)

NV_OUT = (16, 24, 48, 255)
NV_SHD = (26, 44, 84, 255)
NV_MID = (42, 70, 128, 255)
NV_HI  = (72, 112, 180, 255)

# Cloth Armor (Azure Scholar Tunic)
CA_OUT = (22, 34, 66, 255)
CA_SHD = (42, 76, 136, 255)
CA_MID = (70, 124, 196, 255)
CA_HI  = (124, 178, 236, 255)
SL_SH  = (164, 178, 202, 255)
SL_HI  = (232, 242, 254, 255)

# Leather Armor (Ranger Burnished Cuirass)
LA_OUT = (42, 22, 16, 255)
LA_SHD = (92, 48, 28, 255)
LA_MID = (138, 76, 42, 255)
LA_HI  = (184, 114, 68, 255)
BRZ_SH = (140, 88, 34, 255)
BRZ_MD = (196, 138, 56, 255)
BRZ_HI = (242, 196, 106, 255)

# Teal-Blue Varsity / Engineering Overshirt (Dimas FT)
TL_OUT = (18, 44, 58, 255)
TL_SHD = (32, 88, 114, 255)
TL_MID = (52, 136, 168, 255)
TL_HI  = (98, 186, 212, 255)

# Soft Cream-Blue Hijab (Nadia FKIP)
HJ_OUT = (38, 48, 74, 255)
HJ_SHD = (158, 176, 204, 255)
HJ_MID = (204, 218, 236, 255)
HJ_HI  = (238, 246, 255, 255)

# Warm Terracotta & Sage Apron (Mbak Sari Kantin)
TR_OUT = (68, 26, 24, 255)
TR_SHD = (146, 56, 46, 255)
TR_MID = (196, 86, 68, 255)
TR_HI  = (232, 132, 108, 255)
SG_OUT = (22, 54, 42, 255)
SG_SHD = (44, 102, 78, 255)
SG_MID = (72, 146, 112, 255)
SG_HI  = (118, 192, 152, 255)

# Crimson Adventurer Scarf
SC_OUT = (68, 16, 28, 255)
SC_SHD = (144, 26, 46, 255)
SC_MID = (208, 44, 60, 255)
SC_HI  = (246, 98, 104, 255)

# Backpack & Rolled Campus Map Scroll
BP_OUT = (46, 24, 16, 255)
BP_SHD = (88, 50, 28, 255)
BP_MID = (132, 78, 44, 255)
BP_HI  = (176, 116, 68, 255)
PR_SHD = (192, 172, 128, 255)
PR_MID = (238, 224, 184, 255)
PR_HI  = (252, 244, 218, 255)

# Weapons (Oak Training Sword & Tempered Steel Sword)
WD_OUT = (48, 26, 14, 255)
WD_SHD = (128, 78, 38, 255)
WD_MID = (176, 116, 62, 255)
WD_HI  = (224, 172, 110, 255)

IR_OUT = (28, 36, 54, 255)
IR_SHD = (104, 124, 152, 255)
IR_MID = (172, 194, 218, 255)
IR_HI  = (240, 248, 255, 255)

# Effects & Glasses
FX_DST1 = (226, 218, 198, 155)
FX_DST2 = (246, 240, 222, 95)
GLS_CY  = (156, 232, 255, 235)
GLS_HI  = (236, 250, 255, 245)


# =====================================================================
# PIXEL DRAWING PRIMITIVES
# =====================================================================
def new_cell() -> Image.Image:
    return Image.new("RGBA", (CELL, CELL), T)


def px(img: Image.Image, x: int, y: int, col: tuple) -> None:
    if 0 <= x < img.width and 0 <= y < img.height and col[3] > 0:
        img.putpixel((x, y), col)


def clear_px(img: Image.Image, x: int, y: int) -> None:
    if 0 <= x < img.width and 0 <= y < img.height:
        img.putpixel((x, y), T)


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
    # Subtle 1px rhythmic walk lift on stride frames 1 & 3
    return -1 if f in (1, 3) else 0


def draw_ground_shadow(img: Image.Image, direction: str, frame: int) -> None:
    """Rich 2-layer grounded contact oval shadow anchored at pivot (16, 28)."""
    sx = 0
    if direction == "right":
        sx = 1 if frame == 1 else (-1 if frame == 3 else 0)
    # Soft outer ambient rim (y=26..29)
    hline(img, 12 + sx, 19 + sx, 26, SH_OUTER)
    hline(img, 10 + sx, 21 + sx, 27, SH_OUTER)
    hline(img, 10 + sx, 21 + sx, 28, SH_OUTER)
    hline(img, 12 + sx, 19 + sx, 29, SH_OUTER)
    # Deeper grounded contact core right under the boots
    hline(img, 12 + sx, 19 + sx, 27, SH_CORE)
    hline(img, 11 + sx, 20 + sx, 28, SH_CORE)
    hline(img, 13 + sx, 18 + sx, 29, SH_OUTER)


# =====================================================================
# 1. BODY LAYER (Shadow, Sculpted Chibi Head, Expressive Face, Limbs)
# =====================================================================
def draw_body_cell(
    direction: str,
    frame: int,
    eye_iris=EYE_IRIS,
    eye_low=EYE_LOW,
    warm_blush: bool = True,
) -> Image.Image:
    if direction == "left":
        return mirror_cell(draw_body_cell("right", frame, eye_iris, eye_low, warm_blush))

    img = new_cell()
    dy = bob_for_frame(frame)
    draw_ground_shadow(img, direction, frame)

    if direction in ("down", "up"):
        # --- Rounded Tapered Chibi Head (x=10..21, y=5..14 + dy) ---
        hline(img, 12, 19, 5 + dy, SK_OUT)
        hline(img, 11, 20, 6 + dy, SK_OUT)
        rect(img, 10, 7 + dy, 21, 12 + dy, SK_OUT)
        hline(img, 11, 20, 13 + dy, SK_OUT)
        hline(img, 13, 18, 14 + dy, SK_OUT)  # Soft tapered chin!

        # Inner skin volume & lighting (sunlit top-left -> shaded bottom-right)
        hline(img, 12, 19, 6 + dy, SK_HI)
        rect(img, 11, 7 + dy, 20, 12 + dy, SK_MID)
        hline(img, 12, 19, 13 + dy, SK_MID)
        # Left sunlit cheek & forehead
        vline(img, 11, 7 + dy, 11 + dy, SK_HI)
        hline(img, 12, 16, 7 + dy, SK_HI)
        # Right cheek & jawline contour shade
        vline(img, 20, 8 + dy, 12 + dy, SK_SHD)
        hline(img, 13, 18, 13 + dy, SK_SHD)
        px(img, 12, 13 + dy, SK_SHD)
        px(img, 19, 13 + dy, SK_SH2)

        # Delicate ears (with inner shade)
        px(img, 9, 10 + dy, SK_OUT); px(img, 9, 11 + dy, SK_OUT)
        px(img, 10, 10 + dy, SK_MID); px(img, 10, 11 + dy, SK_SHD)
        px(img, 22, 10 + dy, SK_OUT); px(img, 22, 11 + dy, SK_OUT)
        px(img, 21, 10 + dy, SK_SHD); px(img, 21, 11 + dy, SK_SH2)

        if direction == "down":
            # Expressive Shaded Anime-Chibi Eyes (2x3 with upper lash, iris, catchlight)
            # Left eye (x=12..13, y=9..11)
            hline(img, 12, 13, 9 + dy, EYE_DK)
            px(img, 12, 10 + dy, EYE_HI); px(img, 13, 10 + dy, EYE_DK)
            px(img, 12, 11 + dy, eye_low); px(img, 13, 11 + dy, eye_iris)
            # Right eye (x=18..19, y=9..11)
            hline(img, 18, 19, 9 + dy, EYE_DK)
            px(img, 18, 10 + dy, EYE_HI); px(img, 19, 10 + dy, EYE_DK)
            px(img, 18, 11 + dy, eye_low); px(img, 19, 11 + dy, eye_iris)
            # Soft warm blush & gentle smile
            if warm_blush:
                px(img, 11, 12 + dy, SK_BLH)
                px(img, 20, 12 + dy, SK_BLH)
            px(img, 15, 12 + dy, SK_MTH)
            px(img, 16, 12 + dy, SK_MTH)

        # Neck with chin cast-shadow
        rect(img, 14, 14 + dy, 17, 15 + dy, SK_OUT)
        px(img, 15, 14 + dy, SK_SH2); px(img, 16, 14 + dy, SK_SH2)
        px(img, 15, 15 + dy, SK_SHD); px(img, 16, 15 + dy, SK_SHD)

        # Tapered torso core (x=11..20, y=15..22 + dy)
        rect(img, 11, 16 + dy, 20, 22 + dy, SK_OUT)
        rect(img, 12, 16 + dy, 19, 21 + dy, SK_MID)
        vline(img, 12, 17 + dy, 20 + dy, SK_HI)
        vline(img, 19, 17 + dy, 20 + dy, SK_SHD)

        # Expressive swinging arms + visible hands
        l_arm_y = 16 + dy + (1 if frame == 1 else (-1 if frame == 3 else 0))
        r_arm_y = 16 + dy + (-1 if frame == 1 else (1 if frame == 3 else 0))
        # Left arm (viewer left)
        rect(img, 9, l_arm_y, 11, l_arm_y + 4, SK_OUT)
        vline(img, 10, l_arm_y + 1, l_arm_y + 3, SK_MID)
        px(img, 10, l_arm_y + 1, SK_HI)
        px(img, 10, l_arm_y + 4, SK_SHD)
        # Right arm (viewer right)
        rect(img, 20, r_arm_y, 22, r_arm_y + 4, SK_OUT)
        vline(img, 21, r_arm_y + 1, r_arm_y + 3, SK_MID)
        px(img, 21, r_arm_y + 4, SK_SHD)

        # Bare leg core (covered cleanly by legwear)
        l_bot = 26 if frame == 1 else 27
        r_bot = 26 if frame == 3 else 27
        rect(img, 12, 22 + dy, 14, l_bot, SK_OUT)
        vline(img, 13, 23 + dy, l_bot - 1, SK_MID)
        rect(img, 17, 22 + dy, 19, r_bot, SK_OUT)
        vline(img, 18, 23 + dy, r_bot - 1, SK_MID)

    elif direction == "right":
        # --- Sculpted Side Profile Head (x=11..21, y=5..14 + dy) ---
        hline(img, 13, 19, 5 + dy, SK_OUT)
        hline(img, 12, 20, 6 + dy, SK_OUT)
        rect(img, 11, 7 + dy, 21, 12 + dy, SK_OUT)
        hline(img, 12, 20, 13 + dy, SK_OUT)
        hline(img, 14, 19, 14 + dy, SK_OUT)

        # Inner skin fill & soft directional lighting
        hline(img, 13, 19, 6 + dy, SK_HI)
        rect(img, 12, 7 + dy, 20, 12 + dy, SK_MID)
        hline(img, 14, 19, 13 + dy, SK_SHD)
        vline(img, 12, 8 + dy, 12 + dy, SK_SHD)
        vline(img, 20, 8 + dy, 10 + dy, SK_HI)
        # Delicate profile nose & chin
        px(img, 21, 10 + dy, SK_HI); px(img, 21, 11 + dy, SK_MID)
        px(img, 22, 10 + dy, SK_OUT); px(img, 22, 11 + dy, SK_OUT)
        px(img, 20, 12 + dy, SK_MTH)
        # Side expressive eye (x=18..19, y=9..11)
        hline(img, 18, 19, 9 + dy, EYE_DK)
        px(img, 18, 10 + dy, EYE_HI); px(img, 19, 10 + dy, EYE_DK)
        px(img, 18, 11 + dy, eye_low); px(img, 19, 11 + dy, eye_iris)
        if warm_blush:
            px(img, 17, 12 + dy, SK_BLH)
        # Ear tuck
        px(img, 11, 10 + dy, SK_OUT); px(img, 12, 10 + dy, SK_MID); px(img, 12, 11 + dy, SK_SHD)

        # Neck & Torso
        rect(img, 14, 14 + dy, 17, 15 + dy, SK_OUT)
        px(img, 15, 14 + dy, SK_SH2); px(img, 16, 14 + dy, SK_SHD)
        rect(img, 12, 16 + dy, 19, 22 + dy, SK_OUT)
        rect(img, 13, 16 + dy, 18, 21 + dy, SK_MID)

        # Subtle far-side hand peeking forward on opposite stride
        if frame == 3:
            rect(img, 19, 19 + dy, 21, 21 + dy, SK_OUT)
            px(img, 20, 20 + dy, SK_SHD)

        # Near-side swinging arm & hand
        arm_dx = 2 if frame == 1 else (-2 if frame == 3 else 0)
        rect(img, 14 + arm_dx, 17 + dy, 17 + arm_dx, 22 + dy, SK_OUT)
        vline(img, 15 + arm_dx, 18 + dy, 20 + dy, SK_MID)
        px(img, 16 + arm_dx, 18 + dy, SK_HI)
        px(img, 16 + arm_dx, 21 + dy, SK_MID)
        px(img, 15 + arm_dx, 21 + dy, SK_SHD)

        # Side stride legs core
        if frame in (0, 2):
            rect(img, 14, 22 + dy, 17, 27, SK_OUT)
            rect(img, 15, 23 + dy, 16, 26, SK_MID)
        elif frame == 1:
            rect(img, 16, 22 + dy, 19, 27, SK_OUT)
            vline(img, 17, 23 + dy, 26, SK_MID)
            rect(img, 12, 22 + dy, 14, 26, SK_OUT)
            vline(img, 13, 23 + dy, 25, SK_SHD)
        else:
            rect(img, 12, 22 + dy, 15, 27, SK_OUT)
            vline(img, 13, 23 + dy, 26, SK_MID)
            rect(img, 17, 22 + dy, 19, 26, SK_OUT)
            vline(img, 18, 23 + dy, 25, SK_SHD)

    return img


# =====================================================================
# 2. HAIR LAYER (Sculpted Multi-Layered Adventurer / NPC Hairstyles)
# =====================================================================
def draw_hair_cell(
    direction: str,
    frame: int,
    palette=None,
    style: str = "adventurer",
) -> Image.Image:
    if direction == "left":
        return mirror_cell(draw_hair_cell("right", frame, palette, style))

    if palette:
        h_out, h_shd, h_mid, h_hi, h_spec = palette
    else:
        h_out, h_shd, h_mid, h_hi, h_spec = HR_OUT, HR_SHD, HR_MID, HR_HI, HR_SPEC

    img = new_cell()
    dy = bob_for_frame(frame)
    tuft_dx = 1 if frame == 1 else (-1 if frame == 3 else 0)

    if direction == "down":
        # Rounded organic domed crown (y=2..9)
        hline(img, 13, 18, 2 + dy, h_out)
        hline(img, 11, 20, 3 + dy, h_out)
        hline(img, 10, 21, 4 + dy, h_out)
        rect(img, 9, 5 + dy, 22, 9 + dy, h_out)

        # Layered crown interior fill
        hline(img, 13, 18, 3 + dy, h_mid)
        hline(img, 11, 20, 4 + dy, h_mid)
        rect(img, 10, 5 + dy, 21, 8 + dy, h_mid)

        # Curved sunlit hair sheen band (halo shine like Minish Cap!)
        hline(img, 12, 15, 4 + dy, h_hi)
        hline(img, 17, 19, 4 + dy, h_hi)
        hline(img, 11, 14, 5 + dy, h_hi)
        px(img, 12, 4 + dy, h_spec); px(img, 13, 4 + dy, h_spec)
        px(img, 18, 4 + dy, h_spec)
        # Right & lower crown volume shade
        vline(img, 21, 6 + dy, 8 + dy, h_shd)
        px(img, 10, 7 + dy, h_shd); px(img, 16, 6 + dy, h_shd)

        if style == "professor":
            # Distinguished parted professor waves (clean center-left part)
            px(img, 14, 5 + dy, h_shd); px(img, 14, 6 + dy, h_shd)
            hline(img, 10, 13, 7 + dy, h_hi); hline(img, 15, 20, 7 + dy, h_mid)
            px(img, 10, 8 + dy, h_shd); px(img, 11, 8 + dy, h_mid); px(img, 12, 8 + dy, h_shd)
            px(img, 15, 8 + dy, h_mid); px(img, 17, 8 + dy, h_mid); px(img, 19, 8 + dy, h_shd); px(img, 21, 8 + dy, h_shd)
            # Soft temple sideburns
            px(img, 9, 9 + dy, h_out); px(img, 10, 9 + dy, h_hi); px(img, 10, 10 + dy, h_shd)
            px(img, 22, 9 + dy, h_out); px(img, 21, 9 + dy, h_mid); px(img, 21, 10 + dy, h_shd)
        elif style == "neat":
            # Clean campus parted haircut (Raka / Dimas)
            hline(img, 11, 20, 7 + dy, h_mid)
            px(img, 10, 8 + dy, h_shd); px(img, 11, 8 + dy, h_hi); px(img, 12, 8 + dy, h_mid)
            px(img, 14, 8 + dy, h_shd); px(img, 15, 8 + dy, h_mid); px(img, 16, 8 + dy, h_hi)
            px(img, 18, 8 + dy, h_mid); px(img, 20, 8 + dy, h_shd); px(img, 21, 8 + dy, h_shd)
            px(img, 15, 9 + dy, h_out); px(img, 17, 9 + dy, h_shd)
            # Clean side locks framing temples
            px(img, 9, 9 + dy, h_out); px(img, 10, 9 + dy, h_shd); px(img, 10, 10 + dy, h_out)
            px(img, 22, 9 + dy, h_out); px(img, 21, 9 + dy, h_shd); px(img, 21, 10 + dy, h_out)
        else:
            # Iconic Adventurer Swept Fringe + Playful Ahoge Tuft!
            # Natural arched bangs framing expressive eyes cleanly
            clear_px(img, 13, 9 + dy); clear_px(img, 18, 9 + dy)
            px(img, 10, 8 + dy, h_shd); px(img, 11, 8 + dy, h_mid); px(img, 12, 8 + dy, h_hi); px(img, 13, 8 + dy, h_shd)
            px(img, 14, 8 + dy, h_mid); px(img, 15, 8 + dy, h_hi); px(img, 16, 8 + dy, h_mid); px(img, 17, 8 + dy, h_shd)
            px(img, 18, 8 + dy, h_mid); px(img, 19, 8 + dy, h_hi); px(img, 20, 8 + dy, h_mid); px(img, 21, 8 + dy, h_shd)
            # Organic arched fringe tips (lifted over eyes, sweeping down at center & temples!)
            px(img, 10, 9 + dy, h_out); px(img, 11, 9 + dy, h_shd)
            px(img, 15, 9 + dy, h_mid); px(img, 16, 9 + dy, h_shd); px(img, 15, 10 + dy, h_out)
            px(img, 20, 9 + dy, h_shd); px(img, 21, 9 + dy, h_out)
            # Tapered cheek-framing side locks (organic silhouette!)
            px(img, 9, 10 + dy, h_out); px(img, 10, 10 + dy, h_shd)
            px(img, 9, 11 + dy, h_out); px(img, 10, 11 + dy, h_out)
            px(img, 22, 10 + dy, h_out); px(img, 21, 10 + dy, h_shd)
            px(img, 22, 11 + dy, h_out); px(img, 21, 11 + dy, h_out)
            # Dynamic bouncing top cowlick / ahoge tuft
            px(img, 15 + tuft_dx, 1 + dy, h_out)
            px(img, 16 + tuft_dx, 1 + dy, h_out)
            px(img, 15, 2 + dy, h_hi); px(img, 16, 2 + dy, h_spec)

    elif direction == "up":
        # Sculpted rounded back-of-head hair (NO flat square brick!)
        hline(img, 13, 18, 2 + dy, h_out)
        hline(img, 11, 20, 3 + dy, h_out)
        hline(img, 10, 21, 4 + dy, h_out)
        rect(img, 9, 5 + dy, 22, 12 + dy, h_out)
        hline(img, 10, 21, 13 + dy, h_out)
        hline(img, 11, 20, 14 + dy, h_out)
        # Feathered nape wisps
        px(img, 12, 15 + dy, h_out); px(img, 15, 15 + dy, h_out); px(img, 16, 15 + dy, h_out); px(img, 19, 15 + dy, h_out)

        # Rounded interior volume
        hline(img, 13, 18, 3 + dy, h_mid)
        hline(img, 11, 20, 4 + dy, h_mid)
        rect(img, 10, 5 + dy, 21, 12 + dy, h_mid)
        hline(img, 11, 20, 13 + dy, h_shd)
        hline(img, 12, 19, 14 + dy, h_shd)

        # Curved glossy crown arc (distinctive 16-bit JRPG hair sheen!)
        hline(img, 12, 19, 5 + dy, h_hi)
        hline(img, 11, 14, 6 + dy, h_hi)
        hline(img, 17, 20, 6 + dy, h_hi)
        hline(img, 13, 15, 5 + dy, h_spec)
        px(img, 18, 5 + dy, h_spec)

        # Subtle vertical lock grooves & lower volume shading
        vline(img, 13, 9 + dy, 13 + dy, h_shd)
        vline(img, 16, 10 + dy, 14 + dy, h_shd)
        vline(img, 19, 9 + dy, 13 + dy, h_shd)
        hline(img, 10, 21, 12 + dy, h_shd)
        vline(img, 21, 6 + dy, 11 + dy, h_shd)
        # Highlighted hair strand tips above nape
        px(img, 12, 14 + dy, h_mid); px(img, 15, 14 + dy, h_mid); px(img, 18, 14 + dy, h_mid)

        if style == "adventurer":
            px(img, 15 + tuft_dx, 1 + dy, h_out)
            px(img, 16 + tuft_dx, 1 + dy, h_out)
            px(img, 15, 2 + dy, h_hi)

    elif direction == "right":
        # Sculpted rounded profile hair with swept back tufts (NO boxy helmet!)
        hline(img, 13, 18, 2 + dy, h_out)
        hline(img, 11, 20, 3 + dy, h_out)
        hline(img, 10, 21, 4 + dy, h_out)
        rect(img, 9, 5 + dy, 21, 8 + dy, h_out)
        # Curved back contour tapering inward at nape
        rect(img, 8, 6 + dy, 14, 11 + dy, h_out)
        rect(img, 9, 11 + dy, 13, 13 + dy, h_out)
        hline(img, 10, 13, 14 + dy, h_out)

        # Interior volume
        hline(img, 13, 18, 3 + dy, h_mid)
        hline(img, 11, 20, 4 + dy, h_mid)
        rect(img, 10, 5 + dy, 20, 7 + dy, h_mid)
        rect(img, 9, 6 + dy, 13, 10 + dy, h_mid)
        rect(img, 10, 11 + dy, 12, 13 + dy, h_shd)
        vline(img, 9, 8 + dy, 10 + dy, h_shd)

        # Curved crown sheen
        hline(img, 13, 18, 4 + dy, h_hi)
        hline(img, 11, 16, 5 + dy, h_hi)
        px(img, 14, 4 + dy, h_spec); px(img, 15, 4 + dy, h_spec)

        # Tapered ear-tuck & swept sideburn
        px(img, 13, 8 + dy, h_mid); px(img, 14, 8 + dy, h_shd)
        px(img, 13, 9 + dy, h_shd); px(img, 14, 9 + dy, h_out)
        px(img, 12, 11 + dy, h_out)  # reveals ear cleanly!

        # Dynamic front bangs sweeping over brow
        px(img, 19, 8 + dy, h_hi); px(img, 20, 8 + dy, h_mid); px(img, 21, 8 + dy, h_shd); px(img, 22, 8 + dy, h_out)
        px(img, 20, 9 + dy, h_out); px(img, 21, 9 + dy, h_out)
        # Back hair wispy tail
        px(img, 8, 12 + dy, h_out); px(img, 9, 12 + dy, h_shd)

        if style == "adventurer":
            px(img, 14 + tuft_dx, 1 + dy, h_out)
            px(img, 15 + tuft_dx, 1 + dy, h_out)
            px(img, 15, 2 + dy, h_hi)

    return img


# =====================================================================
# 3. LEGWEAR LAYER (Tailored Trousers + Stitched Adventurer Boots)
# =====================================================================
def draw_legwear_cell(
    direction: str,
    frame: int,
    pants_pal=None,
    boots_pal=None,
) -> Image.Image:
    if direction == "left":
        return mirror_cell(draw_legwear_cell("right", frame, pants_pal, boots_pal))

    p_out, p_shd, p_mid, p_hi = pants_pal if pants_pal else (PN_OUT, PN_SHD, PN_MID, PN_HI)
    b_out, b_shd, b_mid, b_hi, b_trm = boots_pal if boots_pal else (BT_OUT, BT_SHD, BT_MID, BT_HI, BT_TRIM)

    img = new_cell()
    dy = bob_for_frame(frame)

    if direction in ("down", "up"):
        # Waist & hip tailoring
        rect(img, 11, 22 + dy, 20, 23 + dy, p_out)
        hline(img, 12, 19, 22 + dy, p_shd)
        hline(img, 12, 19, 23 + dy, p_mid)

        # Left leg & boot
        l_lift = -1 if frame == 1 else 0
        rect(img, 11, 23 + dy, 15, 25 + l_lift, p_out)
        rect(img, 12, 23 + dy, 14, 25 + l_lift, p_mid if frame != 1 else p_shd)
        if frame != 1:
            px(img, 12, 24 + dy, p_hi)
        # Left boot with cuff trim + sunlit toe highlight
        rect(img, 11, 25 + l_lift, 15, 28 + l_lift, b_out)
        hline(img, 12, 14, 25 + l_lift, b_trm if frame != 1 else b_mid)
        hline(img, 12, 14, 26 + l_lift, b_hi if frame != 1 else b_mid)
        hline(img, 12, 14, 27 + l_lift, b_mid if frame != 1 else b_shd)

        # Right leg & boot
        r_lift = -1 if frame == 3 else 0
        rect(img, 16, 23 + dy, 20, 25 + r_lift, p_out)
        rect(img, 17, 23 + dy, 19, 25 + r_lift, p_mid if frame != 3 else p_shd)
        if frame != 3:
            px(img, 17, 24 + dy, p_hi)
        # Right boot
        rect(img, 16, 25 + r_lift, 20, 28 + r_lift, b_out)
        hline(img, 17, 19, 25 + r_lift, b_trm if frame != 3 else b_mid)
        hline(img, 17, 19, 26 + r_lift, b_hi if frame != 3 else b_mid)
        hline(img, 17, 19, 27 + r_lift, b_mid if frame != 3 else b_shd)

    elif direction == "right":
        rect(img, 12, 22 + dy, 19, 23 + dy, p_out)
        hline(img, 13, 18, 22 + dy, p_mid)
        px(img, 17, 22 + dy, p_hi)

        if frame in (0, 2):
            rect(img, 13, 23 + dy, 18, 25, p_out)
            rect(img, 14, 23 + dy, 17, 25, p_mid)
            vline(img, 17, 23 + dy, 24, p_hi)
            vline(img, 14, 23 + dy, 25, p_shd)
            # Detailed right-facing boot
            rect(img, 13, 25, 19, 28, b_out)
            hline(img, 14, 17, 25, b_trm)
            hline(img, 14, 18, 26, b_hi)
            hline(img, 14, 18, 27, b_mid)
            px(img, 19, 27, b_out)
        elif frame == 1:
            # Back trailing leg (deeply shaded for crisp stride depth!)
            rect(img, 10, 23 + dy, 14, 25, p_out)
            rect(img, 11, 23 + dy, 13, 24, p_shd)
            rect(img, 9, 25, 14, 27, b_out)
            hline(img, 10, 13, 26, b_shd)
            # Front striding leg forward
            rect(img, 16, 23 + dy, 19, 25, p_out)
            rect(img, 17, 23 + dy, 18, 25, p_hi)
            rect(img, 16, 25, 21, 28, b_out)
            hline(img, 17, 19, 25, b_trm)
            hline(img, 17, 20, 26, b_hi)
            hline(img, 17, 20, 27, b_mid)
        else:
            # Back leg swinging forward behind
            rect(img, 16, 23 + dy, 19, 25, p_out)
            rect(img, 17, 23 + dy, 18, 25, p_shd)
            rect(img, 16, 25, 20, 27, b_out)
            hline(img, 17, 19, 26, b_shd)
            # Near leg planted behind
            rect(img, 12, 23 + dy, 15, 25, p_out)
            rect(img, 13, 23 + dy, 14, 25, p_mid)
            px(img, 14, 23 + dy, p_hi)
            rect(img, 12, 25, 17, 28, b_out)
            hline(img, 13, 15, 25, b_trm)
            hline(img, 13, 16, 26, b_hi)
            hline(img, 13, 16, 27, b_mid)

    return img


# =====================================================================
# 4. CLOTHING LAYER (Crisp Collared Campus Shirt + Brass-Buckled Belt)
# =====================================================================
def draw_clothing_cell(direction: str, frame: int) -> Image.Image:
    if direction == "left":
        return mirror_cell(draw_clothing_cell("right", frame))

    img = new_cell()
    dy = bob_for_frame(frame)

    if direction in ("down", "up"):
        rect(img, 11, 15 + dy, 20, 22 + dy, CL_OUT)
        rect(img, 12, 16 + dy, 19, 21 + dy, CL_MID)
        hline(img, 12, 19, 16 + dy, CL_HI)
        vline(img, 12, 17 + dy, 20 + dy, CL_HI)
        vline(img, 19, 17 + dy, 20 + dy, CL_SHD)
        # Leather belt + brass buckle
        hline(img, 11, 20, 21 + dy, BLT_DK)
        hline(img, 12, 19, 21 + dy, BLT_MD)
        if direction == "down":
            px(img, 15, 21 + dy, GLD_HI); px(img, 16, 21 + dy, GLD_MD)
            # Crisp folded collar V + center placket
            px(img, 14, 16 + dy, CL_SHD); px(img, 17, 16 + dy, CL_SHD)
            px(img, 15, 17 + dy, CL_SHD); px(img, 16, 17 + dy, CL_HI)
            px(img, 15, 19 + dy, CL_SHD)
        # Fitted sleeves
        l_arm_y = 16 + dy + (1 if frame == 1 else (-1 if frame == 3 else 0))
        r_arm_y = 16 + dy + (-1 if frame == 1 else (1 if frame == 3 else 0))
        rect(img, 9, l_arm_y, 11, l_arm_y + 2, CL_OUT)
        px(img, 10, l_arm_y + 1, CL_HI)
        rect(img, 20, r_arm_y, 22, r_arm_y + 2, CL_OUT)
        px(img, 21, r_arm_y + 1, CL_MID)

    elif direction == "right":
        rect(img, 12, 15 + dy, 19, 22 + dy, CL_OUT)
        rect(img, 13, 16 + dy, 18, 21 + dy, CL_MID)
        vline(img, 18, 16 + dy, 20 + dy, CL_HI)
        vline(img, 13, 17 + dy, 20 + dy, CL_SHD)
        hline(img, 12, 19, 21 + dy, BLT_DK)
        px(img, 18, 21 + dy, GLD_HI)
        arm_dx = 1 if frame == 1 else (-1 if frame == 3 else 0)
        rect(img, 14 + arm_dx, 17 + dy, 17 + arm_dx, 19 + dy, CL_OUT)
        hline(img, 15 + arm_dx, 16 + arm_dx, 18 + dy, CL_HI)

    return img


# =====================================================================
# 5. ARMOR LAYER (Tailored Untidar Alma Mater Jacket / Cloth / Leather)
# =====================================================================
def draw_armor_cell(direction: str, frame: int, style: str = "untidar") -> Image.Image:
    if direction == "left":
        return mirror_cell(draw_armor_cell("right", frame, style))

    if style == "untidar":
        a_out, a_shd, a_mid, a_hi = UN_OUT, UN_SHD, UN_MID, UN_HI
        trim_dk, trim_md, trim_hi = NV_SHD, NV_MID, NV_HI
    elif style == "cloth":
        a_out, a_shd, a_mid, a_hi = CA_OUT, CA_SHD, CA_MID, CA_HI
        trim_dk, trim_md, trim_hi = SL_SH, SL_HI, CL_HI
    else:  # leather
        a_out, a_shd, a_mid, a_hi = LA_OUT, LA_SHD, LA_MID, LA_HI
        trim_dk, trim_md, trim_hi = BRZ_SH, BRZ_MD, BRZ_HI

    img = new_cell()
    dy = bob_for_frame(frame)
    hem_sway = 1 if frame == 1 else (-1 if frame == 3 else 0)

    if direction == "down":
        # Tailored silhouette (slightly broader shoulders, crisp flared jacket hem)
        rect(img, 10, 15 + dy, 21, 22 + dy, a_out)
        rect(img, 11, 16 + dy, 20, 21 + dy, a_mid)
        # Left sunlit shoulder/chest highlight & right fold shading
        vline(img, 11, 16 + dy, 20 + dy, a_hi)
        px(img, 12, 16 + dy, UN_SP if style == "untidar" else a_hi)
        vline(img, 20, 16 + dy, 21 + dy, a_shd)
        hline(img, 11, 20, 21 + dy, a_shd)

        if style == "untidar":
            # Open tailored jacket showing white shirt center + navy lapels + gold badge + pocket!
            vline(img, 15, 16 + dy, 20 + dy, T)
            vline(img, 16, 16 + dy, 20 + dy, T)
            clear_px(img, 15, 15 + dy); clear_px(img, 16, 15 + dy)
            clear_px(img, 15, 21 + dy); clear_px(img, 16, 21 + dy)
            clear_px(img, 15, 22 + dy); clear_px(img, 16, 22 + dy)
            # Crisp navy shawl lapels framing the V-front
            vline(img, 14, 16 + dy, 20 + dy, trim_md)
            vline(img, 17, 16 + dy, 20 + dy, trim_dk)
            px(img, 14, 16 + dy, trim_hi)
            px(img, 17, 16 + dy, trim_md)
            # Navy trim bottom cuff/hem
            hline(img, 11, 14, 21 + dy, trim_dk)
            hline(img, 17, 20, 21 + dy, trim_dk)
            # Miniature embroidered UNTIDAR crest patch on left chest (viewer right)
            px(img, 18, 18 + dy, trim_hi)
            px(img, 19, 18 + dy, UN_SP)
            # Pocket accent on viewer left
            px(img, 12, 19 + dy, a_shd); px(img, 13, 19 + dy, a_shd)
            # Subtle hem flare pixels
            px(img, 10, 22 + dy, a_out); px(img, 21, 22 + dy, a_out)
        elif style == "cloth":
            # Azure scholar mantle + gleaming silver trim & royal clasp
            hline(img, 11, 20, 16 + dy, trim_md)
            vline(img, 15, 16 + dy, 21 + dy, trim_hi)
            vline(img, 16, 16 + dy, 21 + dy, trim_dk)
            px(img, 15, 17 + dy, GLD_HI); px(img, 16, 17 + dy, GLD_MD)
            hline(img, 11, 20, 21 + dy, trim_md)
            # Short flared tunic tail
            hline(img, 12, 19, 22 + dy, a_shd)
        else:
            # Hardened leather cuirass with riveted bronze pauldrons + diagonal bandolier
            rect(img, 9, 15 + dy, 12, 18 + dy, a_out)
            rect(img, 10, 16 + dy, 11, 17 + dy, trim_md)
            px(img, 10, 16 + dy, trim_hi)
            rect(img, 19, 15 + dy, 22, 18 + dy, a_out)
            rect(img, 20, 16 + dy, 21, 17 + dy, trim_md)
            px(img, 20, 16 + dy, trim_hi)
            # Diagonal strap & brass buckle
            for k in range(5):
                px(img, 13 + k, 16 + dy + k, BLT_DK)
            px(img, 15, 18 + dy, GLD_HI); px(img, 16, 19 + dy, GLD_MD)

        # Articulated sleeves with navy/trim cuffs leaving hands cleanly visible!
        l_arm_y = 16 + dy + (1 if frame == 1 else (-1 if frame == 3 else 0))
        r_arm_y = 16 + dy + (-1 if frame == 1 else (1 if frame == 3 else 0))
        rect(img, 9, l_arm_y, 11, l_arm_y + 3, a_out)
        vline(img, 10, l_arm_y + 1, l_arm_y + 2, a_hi)
        px(img, 10, l_arm_y + 2, trim_md if style == "untidar" else a_mid)
        rect(img, 20, r_arm_y, 22, r_arm_y + 3, a_out)
        vline(img, 21, r_arm_y + 1, r_arm_y + 2, a_mid)
        px(img, 21, r_arm_y + 2, trim_dk if style == "untidar" else a_shd)

    elif direction == "up":
        rect(img, 10, 15 + dy, 21, 22 + dy, a_out)
        rect(img, 11, 16 + dy, 20, 21 + dy, a_mid)
        # Shoulder yoke seam & hem trim
        hline(img, 11, 20, 16 + dy, trim_md)
        hline(img, 11, 20, 21 + dy, trim_dk if style == "untidar" else a_shd)
        vline(img, 11, 17 + dy, 20 + dy, a_hi)
        vline(img, 20, 17 + dy, 20 + dy, a_shd)
        # Subtle center back seam
        vline(img, 15, 17 + dy, 20 + dy, a_shd)
        if style == "leather":
            rect(img, 9, 15 + dy, 12, 18 + dy, a_out)
            rect(img, 10, 16 + dy, 11, 17 + dy, trim_md)
            rect(img, 19, 15 + dy, 22, 18 + dy, a_out)
            rect(img, 20, 16 + dy, 21, 17 + dy, trim_md)
        l_arm_y = 16 + dy + (1 if frame == 1 else (-1 if frame == 3 else 0))
        r_arm_y = 16 + dy + (-1 if frame == 1 else (1 if frame == 3 else 0))
        rect(img, 9, l_arm_y, 11, l_arm_y + 3, a_out)
        vline(img, 10, l_arm_y + 1, l_arm_y + 2, a_mid)
        rect(img, 20, r_arm_y, 22, r_arm_y + 3, a_out)
        vline(img, 21, r_arm_y + 1, r_arm_y + 2, a_shd)

    elif direction == "right":
        rect(img, 11, 15 + dy, 20, 22 + dy, a_out)
        rect(img, 12, 16 + dy, 19, 21 + dy, a_mid)
        vline(img, 19, 16 + dy, 20 + dy, a_hi)
        vline(img, 12, 17 + dy, 20 + dy, a_shd)
        hline(img, 12, 19, 16 + dy, trim_md)
        hline(img, 12, 19, 21 + dy, trim_dk if style == "untidar" else a_shd)
        if style == "untidar":
            # Front lapel edge
            vline(img, 19, 16 + dy, 20 + dy, trim_md)
            px(img, 18, 17 + dy, UN_SP)
        elif style == "leather":
            rect(img, 14, 15 + dy, 18, 18 + dy, a_out)
            rect(img, 15, 16 + dy, 17, 17 + dy, trim_md)
            px(img, 16, 16 + dy, trim_hi)
        # Dynamic swinging side sleeve with cuff!
        arm_dx = 2 if frame == 1 else (-2 if frame == 3 else 0)
        rect(img, 14 + arm_dx, 16 + dy, 17 + arm_dx, 20 + dy, a_out)
        rect(img, 15 + arm_dx, 17 + dy, 16 + arm_dx, 19 + dy, a_hi)
        hline(img, 15 + arm_dx, 16 + arm_dx, 19 + dy, trim_md if style == "untidar" else a_shd)
        # Subtle back coat-tail motion
        if hem_sway != 0:
            px(img, 11 - (1 if hem_sway > 0 else 0), 21 + dy, a_out)

    return img


# =====================================================================
# 6. ACCESSORY BACK (Detailed Leather Explorer Pack + Rolled Map Scroll)
# =====================================================================
def draw_backpack_cell(direction: str, frame: int) -> Image.Image:
    if direction == "left":
        return mirror_cell(draw_backpack_cell("right", frame))

    img = new_cell()
    dy = bob_for_frame(frame)

    if direction == "up":
        # Rounded contoured explorer leather pack on back (sits cleanly beneath nape & scarf!)
        hline(img, 12, 19, 16 + dy, BP_OUT)
        rect(img, 11, 17 + dy, 20, 23 + dy, BP_OUT)
        rect(img, 12, 17 + dy, 19, 22 + dy, BP_MID)
        # Top leather flap + warm sunlit edge + shadow crease
        hline(img, 12, 19, 17 + dy, BP_HI)
        hline(img, 12, 19, 19 + dy, BP_OUT)
        hline(img, 12, 19, 20 + dy, BP_SHD)
        hline(img, 12, 19, 22 + dy, BP_SHD)
        # Twin leather strap clasps with gleaming brass buckles!
        vline(img, 13, 17 + dy, 22 + dy, BP_SHD)
        vline(img, 18, 17 + dy, 22 + dy, BP_SHD)
        px(img, 13, 19 + dy, GLD_HI); px(img, 18, 19 + dy, GLD_HI)
        px(img, 13, 20 + dy, GLD_MD); px(img, 18, 20 + dy, GLD_MD)
        # Rolled campus parchment scroll tied with crimson cord cleanly visible across top of pack!
        rect(img, 11, 15 + dy, 20, 17 + dy, BP_OUT)
        hline(img, 12, 19, 16 + dy, PR_MID)
        hline(img, 12, 16, 16 + dy, PR_HI)
        px(img, 15, 16 + dy, SC_MID); px(img, 16, 16 + dy, SC_HI)
        px(img, 11, 16 + dy, PR_SHD); px(img, 20, 16 + dy, PR_SHD)

    elif direction == "down":
        # Subtle peeking scroll ends & pack outline behind shoulders
        px(img, 10, 14 + dy, BP_OUT); px(img, 10, 15 + dy, PR_MID)
        px(img, 21, 14 + dy, BP_OUT); px(img, 21, 15 + dy, PR_MID)
        vline(img, 10, 16 + dy, 19 + dy, BP_SHD)
        vline(img, 21, 16 + dy, 19 + dy, BP_SHD)

    elif direction == "right":
        # Contoured side backpack with top flap, side pouch & rolled scroll
        hline(img, 9, 11, 15 + dy, BP_OUT)
        rect(img, 8, 16 + dy, 12, 22 + dy, BP_OUT)
        rect(img, 9, 16 + dy, 11, 21 + dy, BP_MID)
        vline(img, 9, 16 + dy, 19 + dy, BP_HI)
        hline(img, 9, 11, 18 + dy, BP_OUT)
        px(img, 9, 18 + dy, GLD_HI); px(img, 10, 19 + dy, BP_SHD)
        hline(img, 9, 11, 21 + dy, BP_SHD)
        # Rolled scroll end on top
        rect(img, 9, 13 + dy, 12, 15 + dy, BP_OUT)
        px(img, 10, 14 + dy, PR_HI); px(img, 11, 14 + dy, PR_MID)

    return img


# =====================================================================
# 7. ACCESSORY FRONT (Flowing Crimson-Gold Adventurer Scarf)
# =====================================================================
def draw_scarf_cell(direction: str, frame: int) -> Image.Image:
    if direction == "left":
        return mirror_cell(draw_scarf_cell("right", frame))

    img = new_cell()
    dy = bob_for_frame(frame)
    # Organic wind flutter across all 4 frames!
    flutter = 1 if frame == 1 else (-1 if frame == 3 else 0)

    if direction == "down":
        # Soft draped neck wrap
        hline(img, 13, 18, 14 + dy, SC_OUT)
        rect(img, 12, 15 + dy, 19, 16 + dy, SC_OUT)
        hline(img, 13, 18, 15 + dy, SC_MID)
        hline(img, 13, 15, 15 + dy, SC_HI)
        px(img, 18, 15 + dy, SC_SHD)
        px(img, 16, 15 + dy, GLD_HI)  # Gold scarf clasp pin!
        # Flowing chest scarf tail with gold fringe tip
        tx = 16 + (1 if frame == 1 else 0)
        rect(img, tx, 16 + dy, tx + 2, 19 + dy, SC_OUT)
        vline(img, tx + 1, 16 + dy, 18 + dy, SC_MID)
        px(img, tx + 1, 16 + dy, SC_HI)
        px(img, tx + 1, 19 + dy, GLD_MD)
        px(img, tx + 1 + (1 if flutter > 0 else 0), 20 + dy, SC_OUT)

    elif direction == "up":
        # Draped scarf wrap around collar + subtle tail peeking over left shoulder
        rect(img, 12, 14 + dy, 19, 16 + dy, SC_OUT)
        hline(img, 13, 18, 15 + dy, SC_SHD)
        hline(img, 14, 17, 15 + dy, SC_MID)
        # Small fluttering ribbon tip on right-back shoulder
        tx = 18 + (1 if frame == 1 else 0)
        px(img, tx, 16 + dy, SC_OUT); px(img, tx + 1, 16 + dy, SC_OUT)
        px(img, tx, 17 + dy, SC_MID); px(img, tx, 18 + dy, GLD_MD)

    elif direction == "right":
        # Neck wrap
        rect(img, 13, 14 + dy, 19, 16 + dy, SC_OUT)
        hline(img, 14, 18, 15 + dy, SC_MID)
        px(img, 18, 15 + dy, SC_HI)
        px(img, 17, 15 + dy, GLD_HI)
        # Billowing scarf tail trailing behind neck!
        trail_ext = 1 if frame in (1, 3) else 0
        lift = -1 if frame == 1 else 0
        rect(img, 9 - trail_ext, 15 + dy + lift, 13, 17 + dy + lift, SC_OUT)
        hline(img, 10 - trail_ext, 12, 16 + dy + lift, SC_MID)
        px(img, 12, 16 + dy + lift, SC_HI)
        px(img, 10 - trail_ext, 16 + dy + lift, GLD_HI)

    return img


# =====================================================================
# 8. HEADGEAR LAYER (Transparent by default so sculpted hair shines)
# =====================================================================
def draw_headgear_cell(direction: str, frame: int, empty: bool = True) -> Image.Image:
    if empty:
        return new_cell()
    if direction == "left":
        return mirror_cell(draw_headgear_cell("right", frame, False))

    img = new_cell()
    dy = bob_for_frame(frame)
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
# 9. WEAPON LAYER (Carved Oak Training Sword / Tempered Steel Sword)
# =====================================================================
def draw_weapon_cell(direction: str, frame: int, style: str = "wooden") -> Image.Image:
    if direction == "left":
        return mirror_cell(draw_weapon_cell("right", frame, style))

    if style == "wooden":
        w_out, w_shd, w_mid, w_hi = WD_OUT, WD_SHD, WD_MID, WD_HI
        grd_col, grd_hi, hilt_col, pom_col = BT_SHD, GLD_MD, BT_OUT, WD_SHD
    else:  # iron
        w_out, w_shd, w_mid, w_hi = IR_OUT, IR_SHD, IR_MID, IR_HI
        grd_col, grd_hi, hilt_col, pom_col = GLD_MD, GLD_HI, NV_SHD, GLD_HI

    img = new_cell()
    dy = bob_for_frame(frame)

    if direction == "down":
        # Held in character's right hand (viewer left, x=6..10)
        y_off = dy + (1 if frame == 1 else (-1 if frame == 3 else 0))
        # Pommel & wrapped hilt
        px(img, 8, 18 + y_off, pom_col)
        px(img, 8, 19 + y_off, hilt_col)
        # Sculpted crossguard
        hline(img, 6, 10, 20 + y_off, w_out)
        hline(img, 7, 9, 20 + y_off, grd_col)
        px(img, 8, 20 + y_off, grd_hi)
        # Beveled blade pointing down-forward
        rect(img, 7, 21 + y_off, 9, 26 + y_off, w_out)
        px(img, 8, 27 + y_off, w_out)
        vline(img, 8, 21 + y_off, 26 + y_off, w_mid)
        px(img, 8, 22 + y_off, w_hi)
        px(img, 8, 23 + y_off, w_hi)
        px(img, 8, 25 + y_off, w_shd)

    elif direction == "up":
        # Held on character's right (viewer right, x=22..25) pointing upward
        y_off = dy + (-1 if frame == 1 else (1 if frame == 3 else 0))
        px(img, 23, 10 + y_off, w_out)
        rect(img, 22, 11 + y_off, 24, 16 + y_off, w_out)
        vline(img, 23, 11 + y_off, 16 + y_off, w_mid)
        px(img, 23, 12 + y_off, w_hi)
        px(img, 23, 13 + y_off, w_hi)
        hline(img, 21, 25, 17 + y_off, w_out)
        hline(img, 22, 24, 17 + y_off, grd_col)
        px(img, 23, 17 + y_off, grd_hi)
        px(img, 23, 18 + y_off, hilt_col)
        px(img, 23, 19 + y_off, pom_col)

    elif direction == "right":
        # Held briskly at heroic diagonal ready-stance
        arm_dx = 2 if frame == 1 else (-2 if frame == 3 else 0)
        bx = 18 + arm_dx
        by = 20 + dy
        # Pommel, grip & crossguard
        px(img, bx - 2, by + 1, pom_col)
        px(img, bx - 1, by, hilt_col)
        vline(img, bx, by - 2, by + 1, w_out)
        vline(img, bx, by - 1, by + 1, grd_col)
        px(img, bx, by - 1, grd_hi)
        # Gleaming diagonal blade upward-right
        for k in range(1, 8):
            yb = by - (k // 2)
            px(img, bx + k, yb - 1, w_out)
            px(img, bx + k, yb + 1, w_out)
            px(img, bx + k, yb, w_hi if k >= 4 else (w_mid if k >= 2 else w_shd))
        px(img, bx + 8, by - 3, w_out)

    return img


# =====================================================================
# 10. EFFECTS LAYER (Subtle Stride Dust Puffs on Walk Frames 1 & 3)
# =====================================================================
def draw_effects_cell(direction: str, frame: int) -> Image.Image:
    if direction == "left":
        return mirror_cell(draw_effects_cell("right", frame))

    img = new_cell()
    if direction in ("down", "up"):
        if frame == 1:
            px(img, 11, 28, FX_DST1); px(img, 10, 27, FX_DST2)
        elif frame == 3:
            px(img, 20, 28, FX_DST1); px(img, 21, 27, FX_DST2)
    elif direction == "right":
        if frame == 1:
            px(img, 9, 28, FX_DST1); px(img, 8, 27, FX_DST2)
        elif frame == 3:
            px(img, 10, 28, FX_DST1); px(img, 9, 28, FX_DST2)
    return img


# =====================================================================
# 11. CAMPUS NPC ROSTER (6 Distinct Handcrafted 128x128 Chibi NPCs!)
# =====================================================================

def draw_npc_guide_cell(direction: str, frame: int) -> Image.Image:
    """Prof. Untidar — Wise Academic Mentor with spectacles, navy-gold coat & Campus Codex."""
    if direction == "left":
        return mirror_cell(draw_npc_guide_cell("right", frame))

    img = draw_body_cell(direction, frame, eye_iris=EYE_BRN, eye_low=EYE_BRN2, warm_blush=False)
    dy = bob_for_frame(frame)

    # Layer 1: Pressed Charcoal-Navy Trousers + Polished Dark Leather Shoes
    legs = draw_legwear_cell(direction, frame, pants_pal=(CH_OUT, CH_SHD, CH_MID, CH_HI))
    img = Image.alpha_composite(img, legs)

    # Layer 2: Tailored Long Navy Academic Coat + Gold Lapels + Crimson Tie
    if direction == "down":
        rect(img, 10, 15 + dy, 21, 24 + dy, NV_OUT)
        rect(img, 11, 16 + dy, 20, 23 + dy, NV_MID)
        vline(img, 11, 16 + dy, 22 + dy, NV_HI)
        vline(img, 20, 16 + dy, 22 + dy, NV_SHD)
        # White shirt & crimson academic tie
        rect(img, 15, 15 + dy, 16, 22 + dy, CL_HI)
        vline(img, 16, 16 + dy, 22 + dy, CL_MID)
        vline(img, 15, 16 + dy, 20 + dy, SC_MID)
        px(img, 15, 16 + dy, SC_HI)
        # Gold professor lapels & coat hem piping
        vline(img, 14, 16 + dy, 23 + dy, GLD_MD)
        vline(img, 17, 16 + dy, 23 + dy, GLD_MD)
        px(img, 14, 16 + dy, GLD_HI)
        hline(img, 11, 20, 23 + dy, GLD_SH)
        # Gold Untidar lapel pin
        px(img, 18, 18 + dy, GLD_HI)
        # Sleeves
        rect(img, 9, 16 + dy, 11, 20 + dy, NV_OUT); vline(img, 10, 17 + dy, 19 + dy, NV_HI)
        rect(img, 20, 16 + dy, 22, 20 + dy, NV_OUT); vline(img, 21, 17 + dy, 19 + dy, NV_SHD)
        # Holding Leather Campus Codex Book with golden bookmark!
        rect(img, 20, 18 + dy, 24, 23 + dy, BP_OUT)
        rect(img, 21, 19 + dy, 23, 22 + dy, BP_MID)
        px(img, 21, 19 + dy, BP_HI)
        px(img, 22, 20 + dy, GLD_HI)
        px(img, 22, 23 + dy, SC_MID)  # Crimson bookmark ribbon
    elif direction == "up":
        rect(img, 10, 15 + dy, 21, 24 + dy, NV_OUT)
        rect(img, 11, 16 + dy, 20, 23 + dy, NV_MID)
        vline(img, 11, 16 + dy, 22 + dy, NV_HI)
        vline(img, 20, 16 + dy, 22 + dy, NV_SHD)
        hline(img, 11, 20, 16 + dy, GLD_MD)
        hline(img, 11, 20, 23 + dy, GLD_SH)
        vline(img, 15, 19 + dy, 23 + dy, NV_SHD)  # Coat back vent
        rect(img, 9, 16 + dy, 11, 20 + dy, NV_OUT); vline(img, 10, 17 + dy, 19 + dy, NV_MID)
        rect(img, 20, 16 + dy, 22, 20 + dy, NV_OUT); vline(img, 21, 17 + dy, 19 + dy, NV_SHD)
    elif direction == "right":
        rect(img, 11, 15 + dy, 20, 24 + dy, NV_OUT)
        rect(img, 12, 16 + dy, 19, 23 + dy, NV_MID)
        vline(img, 19, 16 + dy, 22 + dy, GLD_MD)
        vline(img, 12, 16 + dy, 22 + dy, NV_SHD)
        hline(img, 12, 19, 23 + dy, GLD_SH)
        # Side sleeve & Codex book tucked under arm
        rect(img, 14, 17 + dy, 18, 20 + dy, NV_OUT); rect(img, 15, 18 + dy, 17, 19 + dy, NV_HI)
        rect(img, 18, 19 + dy, 22, 23 + dy, BP_OUT)
        rect(img, 19, 20 + dy, 21, 22 + dy, BP_MID)
        px(img, 20, 21 + dy, GLD_HI)

    # Layer 3: Sculpted Silver-White Academic Hair
    hair = draw_hair_cell(direction, frame, (NH_OUT, NH_SHD, NH_MID, NH_HI, NH_SPEC), style="professor")
    img = Image.alpha_composite(img, hair)

    # Layer 4: Delicate Round Gold-Rim Spectacles + Neat Silver Mustache & Goatee
    if direction == "down":
        # Subtle brass outer corners & bridge framing dark friendly eyes with sky-cyan glint!
        px(img, 11, 9 + dy, GLD_SH); px(img, 14, 9 + dy, GLD_SH)
        px(img, 17, 9 + dy, GLD_SH); px(img, 20, 9 + dy, GLD_SH)
        px(img, 15, 10 + dy, GLD_MD); px(img, 16, 10 + dy, GLD_MD)
        px(img, 11, 10 + dy, GLD_MD); px(img, 14, 10 + dy, GLD_SH)
        px(img, 17, 10 + dy, GLD_SH); px(img, 20, 10 + dy, GLD_MD)
        hline(img, 12, 13, 11 + dy, GLS_CY); hline(img, 18, 19, 11 + dy, GLS_CY)
        px(img, 12, 10 + dy, GLS_HI); px(img, 18, 10 + dy, GLS_HI)
        # Keep warm dark pupils crystal clear inside lenses
        px(img, 13, 10 + dy, EYE_DK); px(img, 19, 10 + dy, EYE_DK)
        # Distinguished mustache & small neat beard
        hline(img, 14, 17, 12 + dy, NH_HI)
        px(img, 13, 12 + dy, NH_MID); px(img, 18, 12 + dy, NH_MID)
        px(img, 15, 13 + dy, NH_MID); px(img, 16, 13 + dy, NH_HI)
    elif direction == "right":
        px(img, 17, 10 + dy, GLD_MD); px(img, 20, 10 + dy, GLD_SH)
        px(img, 18, 10 + dy, GLS_HI); px(img, 19, 10 + dy, EYE_DK)
        px(img, 18, 11 + dy, GLS_CY)
        hline(img, 18, 20, 12 + dy, NH_HI)
        px(img, 19, 13 + dy, NH_MID)

    return img


def draw_npc_satpam_cell(direction: str, frame: int) -> Image.Image:
    """Pak Budi (Satpam Pos Masuk) — Peaked navy security cap, crisp white uniform, epaulettes, badge & HT radio."""
    if direction == "left":
        return mirror_cell(draw_npc_satpam_cell("right", frame))

    img = draw_body_cell(direction, frame, eye_iris=EYE_BRN, eye_low=EYE_BRN2, warm_blush=False)
    dy = bob_for_frame(frame)

    # Layer 1: Dark Navy Security Trousers + Polished Black Boots
    black_boots = (NV_OUT, (34, 38, 52, 255), (56, 62, 82, 255), (96, 104, 128, 255), (72, 78, 98, 255))
    legs = draw_legwear_cell(direction, frame, pants_pal=(NV_OUT, NV_SHD, NV_MID, NV_HI), boots_pal=black_boots)
    img = Image.alpha_composite(img, legs)

    # Layer 2: Crisp White Security Uniform Shirt + Navy Epaulettes, Tie, Badge & Duty Belt + HT Radio
    if direction == "down":
        rect(img, 10, 15 + dy, 21, 22 + dy, CL_OUT)
        rect(img, 11, 16 + dy, 20, 21 + dy, CL_MID)
        vline(img, 11, 16 + dy, 20 + dy, CL_HI)
        hline(img, 12, 19, 16 + dy, CL_HI)
        vline(img, 20, 16 + dy, 20 + dy, CL_SHD)
        # Navy shoulder epaulettes
        hline(img, 10, 12, 15 + dy, NV_OUT); hline(img, 11, 12, 16 + dy, NV_MID)
        hline(img, 19, 21, 15 + dy, NV_OUT); hline(img, 19, 20, 16 + dy, NV_MID)
        # Navy uniform collar & tie
        px(img, 14, 16 + dy, NV_MID); px(img, 17, 16 + dy, NV_MID)
        vline(img, 15, 16 + dy, 20 + dy, NV_SHD)
        vline(img, 16, 16 + dy, 19 + dy, NV_MID)
        # Gleaming Gold Security Badge on left chest (viewer right) & pocket on left
        px(img, 18, 17 + dy, GLD_HI); px(img, 19, 18 + dy, GLD_MD)
        hline(img, 12, 13, 18 + dy, CL_SHD)
        # Heavy black duty belt + silver buckle + hip HT walkie-talkie!
        hline(img, 10, 21, 21 + dy, NV_OUT)
        px(img, 15, 21 + dy, SL_HI); px(img, 16, 21 + dy, SL_SH)
        # Short sleeves with navy cuff stripe
        rect(img, 9, 16 + dy, 11, 19 + dy, CL_OUT); px(img, 10, 17 + dy, CL_HI); px(img, 10, 18 + dy, NV_MID)
        rect(img, 20, 16 + dy, 22, 19 + dy, CL_OUT); px(img, 21, 17 + dy, CL_MID); px(img, 21, 18 + dy, NV_SHD)
        # Hip HT Radio with little antenna on right hip (viewer left)
        rect(img, 9, 20 + dy, 11, 23 + dy, NV_OUT)
        px(img, 10, 21 + dy, CH_HI); px(img, 10, 19 + dy, NV_OUT)
    elif direction == "up":
        rect(img, 10, 15 + dy, 21, 22 + dy, CL_OUT)
        rect(img, 11, 16 + dy, 20, 21 + dy, CL_MID)
        hline(img, 11, 20, 16 + dy, CL_HI)
        hline(img, 11, 12, 16 + dy, NV_MID); hline(img, 19, 20, 16 + dy, NV_MID)
        hline(img, 10, 21, 21 + dy, NV_OUT)
        rect(img, 9, 16 + dy, 11, 19 + dy, CL_OUT); px(img, 10, 17 + dy, CL_MID)
        rect(img, 20, 16 + dy, 22, 19 + dy, CL_OUT); px(img, 21, 17 + dy, CL_SHD)
    elif direction == "right":
        rect(img, 11, 15 + dy, 20, 22 + dy, CL_OUT)
        rect(img, 12, 16 + dy, 19, 21 + dy, CL_MID)
        vline(img, 19, 16 + dy, 20 + dy, CL_HI)
        vline(img, 12, 16 + dy, 20 + dy, CL_SHD)
        hline(img, 14, 17, 16 + dy, NV_MID)  # Epaulette
        px(img, 18, 18 + dy, GLD_HI)          # Chest badge
        hline(img, 11, 20, 21 + dy, NV_OUT)   # Duty belt
        px(img, 18, 21 + dy, SL_HI)
        # Side sleeve
        arm_dx = 1 if frame == 1 else (-1 if frame == 3 else 0)
        rect(img, 14 + arm_dx, 16 + dy, 17 + arm_dx, 19 + dy, CL_OUT)
        hline(img, 15 + arm_dx, 16 + arm_dx, 17 + dy, CL_HI)
        hline(img, 15 + arm_dx, 16 + arm_dx, 18 + dy, NV_MID)

    # Layer 3: Neat Dark Hair + Friendly Mustache
    hair = draw_hair_cell(direction, frame, (BK_OUT, BK_SHD, BK_MID, BK_HI, BK_SPEC), style="neat")
    img = Image.alpha_composite(img, hair)
    if direction == "down":
        hline(img, 14, 17, 12 + dy, BK_SHD)
        px(img, 15, 12 + dy, BK_OUT); px(img, 16, 12 + dy, BK_OUT)
    elif direction == "right":
        hline(img, 19, 20, 12 + dy, BK_SHD)

    # Layer 4: Iconic Peaked Navy Security Cap with Gold Emblem & Glossy Visor!
    if direction == "down":
        hline(img, 11, 20, 2 + dy, NV_OUT)
        rect(img, 10, 3 + dy, 21, 6 + dy, NV_OUT)
        hline(img, 11, 20, 3 + dy, NV_HI)
        rect(img, 11, 4 + dy, 20, 5 + dy, NV_MID)
        hline(img, 10, 21, 6 + dy, GLD_MD)  # Gold cap band
        # Gold security emblem at center
        px(img, 15, 4 + dy, GLD_HI); px(img, 16, 4 + dy, GLD_HI)
        px(img, 15, 5 + dy, GLD_MD); px(img, 16, 5 + dy, GLD_MD)
        # Crisp glossy dark visor brim
        hline(img, 10, 21, 7 + dy, NV_OUT)
        hline(img, 12, 19, 7 + dy, NV_SHD)
        hline(img, 13, 15, 7 + dy, NV_HI)
    elif direction == "up":
        hline(img, 11, 20, 2 + dy, NV_OUT)
        rect(img, 10, 3 + dy, 21, 7 + dy, NV_OUT)
        hline(img, 11, 20, 3 + dy, NV_HI)
        rect(img, 11, 4 + dy, 20, 5 + dy, NV_MID)
        hline(img, 11, 20, 6 + dy, GLD_SH)
    elif direction == "right":
        hline(img, 11, 20, 2 + dy, NV_OUT)
        rect(img, 10, 3 + dy, 21, 6 + dy, NV_OUT)
        hline(img, 11, 19, 3 + dy, NV_HI)
        rect(img, 11, 4 + dy, 20, 5 + dy, NV_MID)
        px(img, 19, 4 + dy, GLD_HI); px(img, 19, 5 + dy, GLD_MD)
        hline(img, 11, 20, 6 + dy, GLD_MD)
        # Forward-jutting glossy visor!
        hline(img, 16, 23, 7 + dy, NV_OUT)
        hline(img, 18, 22, 7 + dy, NV_SHD)
        px(img, 20, 7 + dy, NV_HI)

    return img


def draw_npc_student_yellow_cell(direction: str, frame: int) -> Image.Image:
    """Raka (Mahasiswa FE) — UNTIDAR Gold Almamater Jacket, white polo, chinos, campus sneakers & leather sling bag."""
    if direction == "left":
        return mirror_cell(draw_npc_student_yellow_cell("right", frame))

    img = draw_body_cell(direction, frame, eye_iris=EYE_IRIS, eye_low=EYE_LOW, warm_blush=True)
    dy = bob_for_frame(frame)

    # Layer 1: Charcoal Chinos + Crisp White Campus Sneakers
    sneakers = (SN_OUT, SN_SHD, SN_MID, SN_HI, NV_MID)
    legs = draw_legwear_cell(direction, frame, pants_pal=(CH_OUT, CH_SHD, CH_MID, CH_HI), boots_pal=sneakers)
    img = Image.alpha_composite(img, legs)

    # Layer 2: White Inner Tee + UNTIDAR Gold Almamater Jacket
    cloth = draw_clothing_cell(direction, frame)
    img = Image.alpha_composite(img, cloth)
    jacket = draw_armor_cell(direction, frame, "untidar")
    img = Image.alpha_composite(img, jacket)

    # Layer 3: Crossbody Leather Messenger Sling Strap & Side Satchel
    if direction == "down":
        for k in range(5):
            px(img, 12 + k, 16 + dy + k, BP_OUT)
            if k < 4:
                px(img, 13 + k, 16 + dy + k, BP_MID)
        rect(img, 19, 20 + dy, 22, 23 + dy, BP_OUT)
        rect(img, 20, 21 + dy, 21, 22 + dy, BP_MID)
        px(img, 20, 21 + dy, GLD_HI)
    elif direction == "up":
        for k in range(5):
            px(img, 19 - k, 16 + dy + k, BP_OUT)
        rect(img, 10, 20 + dy, 13, 23 + dy, BP_OUT)
        rect(img, 11, 21 + dy, 12, 22 + dy, BP_MID)
    elif direction == "right":
        rect(img, 11, 19 + dy, 15, 23 + dy, BP_OUT)
        rect(img, 12, 20 + dy, 14, 22 + dy, BP_MID)
        px(img, 13, 20 + dy, GLD_HI)

    # Layer 4: Stylish Dark Ink Campus Hair
    hair = draw_hair_cell(direction, frame, (BK_OUT, BK_SHD, BK_MID, BK_HI, BK_SPEC), style="neat")
    img = Image.alpha_composite(img, hair)
    return img


def draw_npc_student_casual_cell(direction: str, frame: int) -> Image.Image:
    """Dimas (Mahasiswa FT) — Cool Teknik teal-blue varsity overshirt, white tee, slate pants & blueprint pack."""
    if direction == "left":
        return mirror_cell(draw_npc_student_casual_cell("right", frame))

    img = draw_body_cell(direction, frame, eye_iris=EYE_BRN, eye_low=EYE_BRN2, warm_blush=False)
    dy = bob_for_frame(frame)

    # Layer 1: Dark Navy Cargo Trousers + Tan Campus Boots
    legs = draw_legwear_cell(direction, frame, pants_pal=(PN_OUT, PN_SHD, PN_MID, PN_HI))
    img = Image.alpha_composite(img, legs)

    # Layer 2: Crisp White Tee + Teal-Blue Open Teknik Overshirt / Varsity Jacket
    cloth = draw_clothing_cell(direction, frame)
    img = Image.alpha_composite(img, cloth)

    if direction == "down":
        rect(img, 10, 15 + dy, 21, 22 + dy, TL_OUT)
        rect(img, 11, 16 + dy, 20, 21 + dy, TL_MID)
        vline(img, 11, 16 + dy, 20 + dy, TL_HI)
        vline(img, 20, 16 + dy, 20 + dy, TL_SHD)
        # Stylish open varsity overshirt over crisp white tee + dark navy inner collar/hem
        rect(img, 15, 16 + dy, 16, 20 + dy, CL_HI)
        px(img, 14, 16 + dy, TL_HI); px(img, 17, 16 + dy, TL_SHD)
        px(img, 15, 16 + dy, CL_MID); px(img, 16, 16 + dy, CL_MID)
        # Chest pocket & orange-gold FT pin on viewer right
        px(img, 18, 18 + dy, TL_HI); px(img, 19, 18 + dy, GLD_HI)
        hline(img, 11, 14, 21 + dy, TL_SHD); hline(img, 17, 20, 21 + dy, TL_SHD)
        hline(img, 15, 16, 21 + dy, BLT_DK)
        # Varsity sleeves with white stripe cuff
        l_arm_y = 16 + dy + (1 if frame == 1 else (-1 if frame == 3 else 0))
        r_arm_y = 16 + dy + (-1 if frame == 1 else (1 if frame == 3 else 0))
        rect(img, 9, l_arm_y, 11, l_arm_y + 3, TL_OUT); px(img, 10, l_arm_y + 1, TL_HI); px(img, 10, l_arm_y + 2, CL_HI)
        rect(img, 20, r_arm_y, 22, r_arm_y + 3, TL_OUT); px(img, 21, r_arm_y + 1, TL_MID); px(img, 21, r_arm_y + 2, CL_MID)
    elif direction == "up":
        rect(img, 10, 15 + dy, 21, 22 + dy, TL_OUT)
        rect(img, 11, 16 + dy, 20, 21 + dy, TL_MID)
        hline(img, 11, 20, 16 + dy, TL_HI)
        # Canvas backpack + white engineering blueprint tube poking cleanly out right side!
        rect(img, 12, 16 + dy, 19, 22 + dy, CH_OUT)
        rect(img, 13, 17 + dy, 18, 21 + dy, CH_MID)
        hline(img, 13, 18, 17 + dy, CH_HI)
        hline(img, 13, 18, 19 + dy, CH_OUT)
        px(img, 15, 19 + dy, SL_HI); px(img, 16, 19 + dy, SL_HI)
        # Blueprint tube sticking diagonally out top-right of backpack (clear of hair!)
        rect(img, 20, 14 + dy, 22, 16 + dy, TL_OUT)
        px(img, 21, 15 + dy, CL_HI); px(img, 21, 14 + dy, TL_HI)
    elif direction == "right":
        rect(img, 11, 15 + dy, 20, 22 + dy, TL_OUT)
        rect(img, 12, 16 + dy, 19, 21 + dy, TL_MID)
        vline(img, 19, 16 + dy, 20 + dy, CL_HI)
        vline(img, 18, 16 + dy, 20 + dy, TL_HI)
        # Side canvas pack + blueprint tube peeking up
        rect(img, 9, 16 + dy, 12, 21 + dy, CH_OUT)
        rect(img, 10, 17 + dy, 11, 20 + dy, CH_MID)
        px(img, 10, 14 + dy, TL_OUT); px(img, 10, 15 + dy, CL_HI)
        arm_dx = 1 if frame == 1 else (-1 if frame == 3 else 0)
        rect(img, 14 + arm_dx, 16 + dy, 17 + arm_dx, 20 + dy, TL_OUT)
        rect(img, 15 + arm_dx, 17 + dy, 16 + arm_dx, 18 + dy, TL_HI)
        hline(img, 15 + arm_dx, 16 + arm_dx, 19 + dy, CL_HI)

    # Layer 3: Tousled Espresso Hair
    hair = draw_hair_cell(direction, frame, (ES_OUT, ES_SHD, ES_MID, ES_HI, ES_SPEC), style="adventurer")
    img = Image.alpha_composite(img, hair)
    return img


def draw_npc_student_female_cell(direction: str, frame: int) -> Image.Image:
    """Nadia (Mahasiswa FKIP — Perpustakaan) — Graceful cream-blue hijab, UNTIDAR yellow almamater, long navy skirt & textbooks."""
    if direction == "left":
        return mirror_cell(draw_npc_student_female_cell("right", frame))

    img = draw_body_cell(direction, frame, eye_iris=EYE_IRIS, eye_low=EYE_LOW, warm_blush=True)
    dy = bob_for_frame(frame)

    # Layer 1: Long Pleated Dark Navy Skirt + Neat Flat Shoes
    if direction in ("down", "up"):
        rect(img, 11, 21 + dy, 20, 26 + dy, NV_OUT)
        rect(img, 12, 22 + dy, 19, 25 + dy, NV_MID)
        vline(img, 12, 22 + dy, 25 + dy, NV_HI)
        vline(img, 15, 22 + dy, 25 + dy, NV_SHD)
        vline(img, 19, 22 + dy, 25 + dy, NV_SHD)
        # Neat dark shoes peeking cleanly at hem
        l_off = -1 if frame == 1 else 0
        r_off = -1 if frame == 3 else 0
        rect(img, 12, 26 + l_off, 14, 28 + l_off, BT_OUT); px(img, 13, 27 + l_off, BT_HI)
        rect(img, 17, 26 + r_off, 19, 28 + r_off, BT_OUT); px(img, 18, 27 + r_off, BT_HI)
    elif direction == "right":
        rect(img, 12, 21 + dy, 19, 26 + dy, NV_OUT)
        rect(img, 13, 22 + dy, 18, 25 + dy, NV_MID)
        vline(img, 18, 22 + dy, 25 + dy, NV_HI)
        vline(img, 13, 22 + dy, 25 + dy, NV_SHD)
        f_dx = 1 if frame == 1 else (-1 if frame == 3 else 0)
        rect(img, 14 + f_dx, 26, 18 + f_dx, 28, BT_OUT)
        hline(img, 15 + f_dx, 17 + f_dx, 27, BT_HI)

    # Layer 2: Tailored UNTIDAR Gold Almamater Blazer
    cloth = draw_clothing_cell(direction, frame)
    img = Image.alpha_composite(img, cloth)
    jacket = draw_armor_cell(direction, frame, "untidar")
    img = Image.alpha_composite(img, jacket)

    # Layer 3: Graceful Rounded Cream-Sky Hijab framing face cleanly + flowing softly over shoulders
    if direction == "down":
        hline(img, 13, 18, 3 + dy, HJ_OUT)
        hline(img, 11, 20, 4 + dy, HJ_OUT)
        hline(img, 10, 21, 5 + dy, HJ_OUT)
        rect(img, 9, 6 + dy, 22, 13 + dy, HJ_OUT)
        # Soft rounded dome highlight & side folds
        hline(img, 13, 18, 4 + dy, HJ_HI)
        hline(img, 11, 20, 5 + dy, HJ_HI)
        hline(img, 10, 21, 6 + dy, HJ_MID)
        vline(img, 10, 7 + dy, 12 + dy, HJ_HI)
        vline(img, 21, 7 + dy, 12 + dy, HJ_SHD)
        # Re-reveal soft rounded face oval inside hijab
        hline(img, 12, 19, 7 + dy, SK_HI)
        rect(img, 11, 8 + dy, 20, 12 + dy, SK_MID)
        vline(img, 11, 8 + dy, 11 + dy, SK_HI)
        vline(img, 20, 8 + dy, 11 + dy, SK_SHD)
        hline(img, 12, 19, 13 + dy, SK_SHD)
        # Expressive eyes & gentle smile
        hline(img, 12, 13, 9 + dy, EYE_DK)
        px(img, 12, 10 + dy, EYE_HI); px(img, 13, 10 + dy, EYE_DK)
        px(img, 12, 11 + dy, EYE_LOW); px(img, 13, 11 + dy, EYE_IRIS)
        hline(img, 18, 19, 9 + dy, EYE_DK)
        px(img, 18, 10 + dy, EYE_HI); px(img, 19, 10 + dy, EYE_DK)
        px(img, 18, 11 + dy, EYE_LOW); px(img, 19, 11 + dy, EYE_IRIS)
        px(img, 11, 12 + dy, SK_BLH); px(img, 20, 12 + dy, SK_BLH)
        px(img, 15, 12 + dy, SK_MTH); px(img, 16, 12 + dy, SK_MTH)
        # Soft draped hijab chest triangle with tiny pearl/gold pin
        rect(img, 11, 14 + dy, 20, 15 + dy, HJ_OUT)
        hline(img, 12, 19, 14 + dy, HJ_MID)
        hline(img, 13, 18, 15 + dy, HJ_HI)
        hline(img, 13, 18, 16 + dy, HJ_OUT)
        hline(img, 14, 17, 16 + dy, HJ_SHD)
        px(img, 15, 15 + dy, GLD_HI)
        # Crisp stack of FKIP library textbooks with white page edge!
        rect(img, 20, 18 + dy, 24, 22 + dy, NV_OUT)
        hline(img, 21, 23, 19 + dy, TL_HI); px(img, 23, 19 + dy, CL_HI)
        hline(img, 21, 23, 21 + dy, SC_MID); px(img, 23, 21 + dy, CL_HI)
        hline(img, 21, 23, 20 + dy, CL_MID)
    elif direction == "up":
        hline(img, 13, 18, 3 + dy, HJ_OUT)
        hline(img, 11, 20, 4 + dy, HJ_OUT)
        hline(img, 10, 21, 5 + dy, HJ_OUT)
        rect(img, 9, 6 + dy, 22, 13 + dy, HJ_OUT)
        hline(img, 10, 21, 14 + dy, HJ_OUT)
        hline(img, 12, 19, 15 + dy, HJ_OUT)
        hline(img, 13, 18, 4 + dy, HJ_HI)
        hline(img, 11, 20, 5 + dy, HJ_HI)
        rect(img, 10, 6 + dy, 21, 13 + dy, HJ_MID)
        hline(img, 11, 19, 6 + dy, HJ_HI)
        hline(img, 11, 20, 13 + dy, HJ_SHD)
        hline(img, 12, 19, 14 + dy, HJ_SHD)
        vline(img, 15, 10 + dy, 14 + dy, HJ_SHD)
    elif direction == "right":
        hline(img, 13, 18, 3 + dy, HJ_OUT)
        hline(img, 11, 20, 4 + dy, HJ_OUT)
        hline(img, 10, 20, 5 + dy, HJ_OUT)
        rect(img, 9, 6 + dy, 16, 14 + dy, HJ_OUT)
        hline(img, 13, 18, 4 + dy, HJ_HI)
        hline(img, 11, 19, 5 + dy, HJ_HI)
        hline(img, 10, 20, 6 + dy, HJ_MID)
        rect(img, 10, 6 + dy, 15, 13 + dy, HJ_MID)
        vline(img, 11, 7 + dy, 12 + dy, HJ_HI)
        vline(img, 15, 8 + dy, 13 + dy, HJ_SHD)
        hline(img, 11, 18, 14 + dy, HJ_OUT)
        hline(img, 12, 17, 14 + dy, HJ_MID)
        hline(img, 13, 17, 15 + dy, HJ_OUT)
        hline(img, 14, 16, 15 + dy, HJ_HI)
        # Stack of books held forward
        rect(img, 18, 18 + dy, 22, 22 + dy, NV_OUT)
        hline(img, 19, 21, 19 + dy, TL_HI)
        hline(img, 19, 21, 20 + dy, CL_HI)
        hline(img, 19, 21, 21 + dy, SC_MID)

    return img


def draw_npc_kantin_vendor_cell(direction: str, frame: int) -> Image.Image:
    """Mbak Sari (Penjaga Kantin) — Warm terracotta kerudung, cream blouse, sage-green café apron & serving tray."""
    if direction == "left":
        return mirror_cell(draw_npc_kantin_vendor_cell("right", frame))

    img = draw_body_cell(direction, frame, eye_iris=EYE_BRN, eye_low=EYE_BRN2, warm_blush=True)
    dy = bob_for_frame(frame)

    # Layer 1: Dark Trousers + Warm Brown Shoes
    legs = draw_legwear_cell(direction, frame, pants_pal=(CH_OUT, CH_SHD, CH_MID, CH_HI))
    img = Image.alpha_composite(img, legs)

    # Layer 2: Cream Blouse + Sage-Emerald Kantin Apron with Front Pocket
    cloth = draw_clothing_cell(direction, frame)
    img = Image.alpha_composite(img, cloth)

    if direction == "down":
        # Sage-emerald apron over blouse
        rect(img, 11, 17 + dy, 20, 24 + dy, SG_OUT)
        rect(img, 12, 17 + dy, 19, 23 + dy, SG_MID)
        vline(img, 12, 18 + dy, 22 + dy, SG_HI)
        vline(img, 19, 18 + dy, 22 + dy, SG_SHD)
        # Apron shoulder straps
        px(img, 13, 16 + dy, SG_MID); px(img, 18, 16 + dy, SG_MID)
        # Apron front pocket + cream trim
        hline(img, 13, 18, 20 + dy, SG_OUT)
        hline(img, 14, 17, 21 + dy, SG_HI)
        hline(img, 12, 19, 23 + dy, CL_HI)
        # Holding little warm snack basket / tray on right hand (viewer right)
        rect(img, 19, 19 + dy, 24, 22 + dy, WD_OUT)
        hline(img, 20, 23, 20 + dy, WD_HI)
        px(img, 21, 19 + dy, UN_HI); px(img, 22, 19 + dy, SC_MID)
    elif direction == "up":
        # Back apron waist tie bow!
        hline(img, 11, 20, 20 + dy, SG_OUT)
        hline(img, 12, 19, 20 + dy, SG_MID)
        rect(img, 14, 20 + dy, 17, 22 + dy, SG_OUT)
        px(img, 15, 21 + dy, SG_HI); px(img, 16, 21 + dy, SG_HI)
    elif direction == "right":
        rect(img, 12, 17 + dy, 20, 24 + dy, SG_OUT)
        rect(img, 13, 17 + dy, 19, 23 + dy, SG_MID)
        vline(img, 19, 18 + dy, 22 + dy, SG_HI)
        hline(img, 13, 19, 23 + dy, CL_HI)
        # Snack tray held forward
        rect(img, 18, 19 + dy, 23, 21 + dy, WD_OUT)
        hline(img, 19, 22, 20 + dy, WD_HI)
        px(img, 20, 19 + dy, UN_HI); px(img, 21, 19 + dy, SC_MID)

    # Layer 3: Soft Rounded Terracotta Headscarf / Kerudung
    if direction == "down":
        hline(img, 13, 18, 3 + dy, TR_OUT)
        hline(img, 11, 20, 4 + dy, TR_OUT)
        hline(img, 10, 21, 5 + dy, TR_OUT)
        rect(img, 9, 6 + dy, 22, 13 + dy, TR_OUT)
        hline(img, 13, 18, 4 + dy, TR_HI)
        hline(img, 11, 20, 5 + dy, TR_HI)
        hline(img, 10, 21, 6 + dy, TR_MID)
        vline(img, 10, 7 + dy, 12 + dy, TR_HI)
        vline(img, 21, 7 + dy, 12 + dy, TR_SHD)
        # Clean rounded inner face
        hline(img, 12, 19, 7 + dy, SK_HI)
        rect(img, 11, 8 + dy, 20, 12 + dy, SK_MID)
        vline(img, 11, 8 + dy, 11 + dy, SK_HI)
        hline(img, 12, 19, 13 + dy, SK_SHD)
        hline(img, 12, 13, 9 + dy, EYE_DK)
        px(img, 12, 10 + dy, EYE_HI); px(img, 13, 10 + dy, EYE_DK)
        px(img, 12, 11 + dy, EYE_BRN2); px(img, 13, 11 + dy, EYE_BRN)
        hline(img, 18, 19, 9 + dy, EYE_DK)
        px(img, 18, 10 + dy, EYE_HI); px(img, 19, 10 + dy, EYE_DK)
        px(img, 18, 11 + dy, EYE_BRN2); px(img, 19, 11 + dy, EYE_BRN)
        px(img, 11, 12 + dy, SK_BLH); px(img, 20, 12 + dy, SK_BLH)
        px(img, 15, 12 + dy, SK_MTH); px(img, 16, 12 + dy, SK_MTH)
        rect(img, 12, 14 + dy, 19, 15 + dy, TR_OUT)
        hline(img, 13, 18, 14 + dy, TR_MID)
        px(img, 16, 14 + dy, GLD_HI)
    elif direction == "up":
        hline(img, 13, 18, 3 + dy, TR_OUT)
        hline(img, 11, 20, 4 + dy, TR_OUT)
        hline(img, 10, 21, 5 + dy, TR_OUT)
        rect(img, 9, 6 + dy, 22, 13 + dy, TR_OUT)
        hline(img, 10, 21, 14 + dy, TR_OUT)
        hline(img, 12, 19, 15 + dy, TR_OUT)
        hline(img, 13, 18, 4 + dy, TR_HI)
        hline(img, 11, 20, 5 + dy, TR_HI)
        rect(img, 10, 6 + dy, 21, 13 + dy, TR_MID)
        hline(img, 11, 19, 6 + dy, TR_HI)
        hline(img, 11, 20, 13 + dy, TR_SHD)
        hline(img, 12, 19, 14 + dy, TR_SHD)
    elif direction == "right":
        hline(img, 13, 18, 3 + dy, TR_OUT)
        hline(img, 11, 20, 4 + dy, TR_OUT)
        hline(img, 10, 20, 5 + dy, TR_OUT)
        rect(img, 9, 6 + dy, 16, 14 + dy, TR_OUT)
        hline(img, 13, 18, 4 + dy, TR_HI)
        hline(img, 11, 19, 5 + dy, TR_HI)
        hline(img, 10, 20, 6 + dy, TR_MID)
        rect(img, 10, 6 + dy, 15, 13 + dy, TR_MID)
        vline(img, 11, 7 + dy, 12 + dy, TR_HI)
        vline(img, 15, 8 + dy, 13 + dy, TR_SHD)
        hline(img, 11, 18, 14 + dy, TR_OUT)
        hline(img, 12, 17, 14 + dy, TR_SHD)

    return img


# =====================================================================
# 12. UPGRADED 48x48 PIXEL ART UI PORTRAITS (Player & Prof. Untidar)
# =====================================================================
def draw_portrait_frame(bg_top: tuple, bg_bot: tuple) -> Image.Image:
    im = Image.new("RGBA", (48, 48), T)
    # Soft vertical dusk/academic backdrop gradient inside ornate gold pixel border
    for y in range(2, 46):
        t = (y - 2) / 43.0
        col = tuple(int(bg_top[i] * (1.0 - t) + bg_bot[i] * t) for i in range(3)) + (255,)
        hline(im, 2, 45, y, col)
    # Ornate gold & dark-slate pixel frame
    rect(im, 0, 0, 47, 0, NV_OUT); rect(im, 0, 47, 47, 47, NV_OUT)
    rect(im, 0, 0, 0, 47, NV_OUT); rect(im, 47, 0, 47, 47, NV_OUT)
    hline(im, 1, 46, 1, GLD_HI); hline(im, 1, 46, 46, GLD_SH)
    vline(im, 1, 1, 46, GLD_MD); vline(im, 46, 1, 46, GLD_SH)
    # Corner rivets
    for cx, cy in [(1, 1), (46, 1), (1, 46), (46, 46)]:
        px(im, cx, cy, GLD_HI)
    hline(im, 2, 45, 2, NV_OUT); hline(im, 2, 45, 45, NV_OUT)
    vline(im, 2, 2, 45, NV_OUT); vline(im, 45, 2, 45, NV_OUT)
    return im


def draw_player_portrait() -> Image.Image:
    im = draw_portrait_frame((36, 56, 92), (20, 32, 58))
    # Rounded Shoulders & Untidar Alma Mater Jacket (y=32..44)
    hline(im, 13, 34, 32, UN_OUT)
    hline(im, 11, 36, 33, UN_OUT)
    rect(im, 9, 34, 38, 44, UN_OUT)
    hline(im, 13, 34, 33, UN_HI)
    rect(im, 10, 34, 37, 44, UN_MID)
    rect(im, 10, 34, 15, 44, UN_HI)
    rect(im, 33, 34, 37, 44, UN_SHD)
    # White inner collared shirt & navy lapels
    rect(im, 20, 33, 27, 44, CL_HI)
    rect(im, 24, 34, 27, 44, CL_MID)
    vline(im, 19, 34, 44, NV_HI); vline(im, 18, 34, 44, NV_MID)
    vline(im, 28, 34, 44, NV_MID); vline(im, 29, 34, 44, NV_SHD)
    # Gold Untidar lapel crest
    rect(im, 31, 38, 34, 41, NV_MID)
    rect(im, 32, 39, 33, 40, GLD_HI)

    # Flowing Crimson-Gold Adventurer Scarf (y=29..36)
    hline(im, 16, 31, 29, SC_OUT)
    rect(im, 14, 30, 33, 35, SC_OUT)
    rect(im, 15, 30, 32, 34, SC_MID)
    hline(im, 15, 24, 30, SC_HI)
    hline(im, 15, 32, 34, SC_SHD)
    rect(im, 24, 31, 26, 33, GLD_HI)  # Gold scarf clasp
    # Hanging scarf tail
    rect(im, 25, 35, 30, 43, SC_OUT)
    rect(im, 26, 35, 29, 42, SC_MID)
    vline(im, 26, 36, 41, SC_HI)
    hline(im, 26, 29, 42, GLD_MD)

    # Neck
    rect(im, 20, 27, 27, 30, SK_OUT)
    rect(im, 21, 27, 26, 30, SK_SHD)

    # Sculpted Rounded Head & Tapered Jawline (y=11..28)
    rect(im, 14, 12, 33, 24, SK_OUT)
    hline(im, 15, 32, 25, SK_OUT)
    hline(im, 16, 31, 26, SK_OUT)
    hline(im, 18, 29, 27, SK_OUT)
    hline(im, 20, 27, 28, SK_OUT)
    rect(im, 15, 13, 32, 24, SK_MID)
    hline(im, 16, 31, 25, SK_MID)
    hline(im, 18, 29, 26, SK_SHD)
    hline(im, 20, 27, 27, SK_SHD)
    rect(im, 15, 14, 17, 23, SK_HI)
    rect(im, 30, 15, 32, 23, SK_SHD)
    # Ears
    rect(im, 12, 18, 14, 22, SK_OUT); rect(im, 13, 19, 14, 21, SK_MID)
    rect(im, 33, 18, 35, 22, SK_OUT); rect(im, 33, 19, 34, 21, SK_SHD)
    # Expressive JRPG Eyes (left x=17..20, right x=27..30, y=18..22)
    for ex in (17, 27):
        hline(im, ex, ex + 3, 18, EYE_DK)
        rect(im, ex, 19, ex + 3, 21, EYE_DK)
        rect(im, ex + 1, 20, ex + 2, 21, EYE_IRIS)
        hline(im, ex + 1, ex + 2, 21, EYE_LOW)
        rect(im, ex, 19, ex + 1, 19, EYE_HI)
        px(im, ex + 3, 21, EYE_HI)
    # Soft rosy blush & warm confident smile
    hline(im, 15, 17, 23, SK_BLH); hline(im, 30, 32, 23, SK_BLH)
    hline(im, 22, 25, 25, SK_MTH); px(im, 26, 24, SK_MTH)

    # Lush Sculpted Chestnut Adventurer Hair + Swept Fringe + Ahoge!
    hline(im, 17, 30, 6, HR_OUT)
    hline(im, 14, 33, 7, HR_OUT)
    hline(im, 12, 35, 8, HR_OUT)
    rect(im, 11, 9, 36, 17, HR_OUT)
    hline(im, 17, 30, 7, HR_MID)
    hline(im, 14, 33, 8, HR_MID)
    rect(im, 12, 9, 35, 15, HR_MID)
    # Crown halo sheen
    hline(im, 15, 23, 9, HR_HI); hline(im, 26, 32, 9, HR_HI)
    hline(im, 14, 21, 10, HR_HI); hline(im, 16, 20, 9, HR_SPEC)
    hline(im, 28, 30, 9, HR_SPEC)
    # Layered bangs sweeping cleanly above eyes
    for bx, bh in [(13, 17), (14, 17), (16, 16), (18, 16), (20, 17), (22, 18), (23, 18), (25, 17), (27, 16), (29, 16), (31, 17), (33, 17), (34, 17)]:
        vline(im, bx, 14, bh, HR_SHD if bx % 2 == 0 else HR_MID)
        px(im, bx, bh + 1, HR_OUT)
    # Side locks framing face
    rect(im, 11, 16, 13, 22, HR_OUT); vline(im, 12, 16, 20, HR_SHD)
    rect(im, 34, 16, 36, 22, HR_OUT); vline(im, 35, 16, 20, HR_SHD)
    # Bouncy top cowlick tuft
    px(im, 23, 4, HR_OUT); px(im, 24, 4, HR_OUT); px(im, 25, 5, HR_OUT)
    px(im, 23, 5, HR_HI); px(im, 24, 5, HR_SPEC); px(im, 24, 6, HR_HI)
    return im


def draw_npc_guide_portrait() -> Image.Image:
    im = draw_portrait_frame((28, 54, 62), (16, 32, 40))
    # Rounded Shoulders & Tailored Navy Professor Coat + Gold Lapels + Crimson Tie
    hline(im, 13, 34, 32, NV_OUT)
    hline(im, 11, 36, 33, NV_OUT)
    rect(im, 9, 34, 38, 44, NV_OUT)
    hline(im, 13, 34, 33, NV_HI)
    rect(im, 10, 34, 37, 44, NV_MID)
    rect(im, 10, 34, 15, 44, NV_HI)
    rect(im, 33, 34, 37, 44, NV_SHD)
    # White shirt & crimson academic tie
    rect(im, 20, 32, 27, 44, CL_HI)
    rect(im, 23, 34, 24, 44, SC_MID)
    vline(im, 23, 35, 43, SC_HI)
    # Gold lapels & academic pin
    rect(im, 18, 33, 19, 44, GLD_MD); vline(im, 18, 34, 43, GLD_HI)
    rect(im, 28, 33, 29, 44, GLD_MD)
    rect(im, 31, 38, 33, 40, GLD_HI)

    # Neck & Rounded Head
    rect(im, 20, 27, 27, 32, SK_OUT); rect(im, 21, 27, 26, 31, SK_SHD)
    rect(im, 14, 12, 33, 24, SK_OUT)
    hline(im, 15, 32, 25, SK_OUT)
    hline(im, 17, 30, 26, SK_OUT)
    hline(im, 19, 28, 27, SK_OUT)
    rect(im, 15, 13, 32, 24, SK_MID)
    hline(im, 16, 31, 25, SK_MID)
    hline(im, 18, 29, 26, SK_SHD)
    rect(im, 15, 14, 17, 23, SK_HI)
    rect(im, 30, 15, 32, 23, SK_SHD)
    rect(im, 12, 18, 14, 22, SK_OUT); rect(im, 13, 19, 14, 21, SK_MID)
    rect(im, 33, 18, 35, 22, SK_OUT); rect(im, 33, 19, 34, 21, SK_SHD)

    # Wise Silver Hair (parted waves)
    hline(im, 16, 31, 6, NH_OUT)
    hline(im, 13, 34, 7, NH_OUT)
    rect(im, 11, 8, 36, 17, NH_OUT)
    hline(im, 16, 31, 7, NH_HI)
    rect(im, 12, 8, 35, 14, NH_MID)
    hline(im, 14, 33, 9, NH_HI)
    hline(im, 16, 22, 8, NH_SPEC); hline(im, 26, 31, 8, NH_SPEC)
    vline(im, 21, 9, 14, NH_SHD)  # Clean hair part
    rect(im, 11, 14, 14, 20, NH_OUT); vline(im, 12, 14, 19, NH_HI); vline(im, 13, 15, 19, NH_MID)
    rect(im, 33, 14, 36, 20, NH_OUT); vline(im, 34, 14, 19, NH_MID); vline(im, 35, 15, 19, NH_SHD)

    # Round Gold-Rimmed Spectacles + Friendly Eyes
    for ex in (16, 26):
        rect(im, ex, 17, ex + 5, 22, GLD_SH)
        rect(im, ex + 1, 18, ex + 4, 21, GLS_CY)
        px(im, ex + 1, 18, GLS_HI)
        # Warm eye inside lens
        rect(im, ex + 2, 19, ex + 3, 20, EYE_DK)
        px(im, ex + 2, 19, EYE_HI)
    hline(im, 22, 25, 19, GLD_MD)  # Spectacle bridge

    # Distinguished Silver Mustache & Neat Academic Goatee
    rect(im, 18, 23, 29, 25, NH_OUT)
    hline(im, 19, 28, 24, NH_HI)
    hline(im, 20, 27, 25, NH_MID)
    rect(im, 21, 26, 26, 29, NH_OUT)
    rect(im, 22, 26, 25, 28, NH_HI)
    hline(im, 22, 25, 28, NH_MID)
    return im


def _draw_portrait_base_face(im: Image.Image, eye_iris=EYE_IRIS, eye_low=EYE_LOW, blush: bool = True) -> None:
    rect(im, 20, 27, 27, 31, SK_OUT); rect(im, 21, 27, 26, 30, SK_SHD)
    rect(im, 14, 12, 33, 24, SK_OUT)
    hline(im, 15, 32, 25, SK_OUT)
    hline(im, 16, 31, 26, SK_OUT)
    hline(im, 18, 29, 27, SK_OUT)
    hline(im, 20, 27, 28, SK_OUT)
    rect(im, 15, 13, 32, 24, SK_MID)
    hline(im, 16, 31, 25, SK_MID)
    hline(im, 18, 29, 26, SK_SHD)
    hline(im, 20, 27, 27, SK_SHD)
    rect(im, 15, 14, 17, 23, SK_HI)
    rect(im, 30, 15, 32, 23, SK_SHD)
    rect(im, 12, 18, 14, 22, SK_OUT); rect(im, 13, 19, 14, 21, SK_MID)
    rect(im, 33, 18, 35, 22, SK_OUT); rect(im, 33, 19, 34, 21, SK_SHD)
    for ex in (17, 27):
        hline(im, ex, ex + 3, 18, EYE_DK)
        rect(im, ex, 19, ex + 3, 21, EYE_DK)
        rect(im, ex + 1, 20, ex + 2, 21, eye_iris)
        hline(im, ex + 1, ex + 2, 21, eye_low)
        rect(im, ex, 19, ex + 1, 19, EYE_HI)
    if blush:
        hline(im, 15, 17, 23, SK_BLH); hline(im, 30, 32, 23, SK_BLH)
    hline(im, 22, 25, 25, SK_MTH); px(im, 26, 24, SK_MTH)


def draw_satpam_portrait() -> Image.Image:
    im = draw_portrait_frame((28, 44, 72), (16, 26, 46))
    # Crisp White Security Uniform Shirt + Navy Epaulettes, Tie & Gold Badge
    hline(im, 13, 34, 32, CL_OUT); hline(im, 11, 36, 33, CL_OUT)
    rect(im, 9, 34, 38, 44, CL_OUT)
    rect(im, 10, 34, 37, 44, CL_MID)
    rect(im, 10, 34, 16, 44, CL_HI)
    rect(im, 33, 34, 37, 44, CL_SHD)
    # Navy shoulder epaulettes & collar/tie
    rect(im, 10, 33, 16, 36, NV_OUT); rect(im, 11, 34, 15, 35, NV_MID)
    rect(im, 31, 33, 37, 36, NV_OUT); rect(im, 32, 34, 36, 35, NV_MID)
    rect(im, 21, 33, 26, 44, NV_SHD); rect(im, 22, 34, 25, 43, NV_MID)
    # Gold security badge on left chest
    rect(im, 30, 38, 34, 41, GLD_SH); rect(im, 31, 39, 33, 40, GLD_HI)
    _draw_portrait_base_face(im, eye_iris=EYE_BRN, eye_low=EYE_BRN2, blush=False)
    # Friendly mustache
    rect(im, 19, 23, 28, 25, BK_OUT); hline(im, 20, 27, 24, BK_SHD)
    # Side dark hair under cap
    rect(im, 12, 14, 14, 20, BK_OUT); vline(im, 13, 15, 19, BK_MID)
    rect(im, 33, 14, 35, 20, BK_OUT); vline(im, 34, 15, 19, BK_SHD)
    # Iconic Peaked Navy Security Cap with Gold Emblem & Glossy Visor
    hline(im, 15, 32, 5, NV_OUT); hline(im, 12, 35, 6, NV_OUT)
    rect(im, 10, 7, 37, 13, NV_OUT)
    hline(im, 15, 32, 6, NV_HI); rect(im, 12, 7, 35, 11, NV_MID)
    hline(im, 13, 34, 7, NV_HI)
    rect(im, 22, 8, 25, 11, GLD_MD); rect(im, 23, 8, 24, 9, GLD_HI)  # Gold emblem!
    hline(im, 11, 36, 12, GLD_MD)  # Gold band
    rect(im, 11, 13, 36, 15, NV_OUT); hline(im, 14, 33, 14, NV_SHD); hline(im, 16, 22, 14, NV_HI)
    return im


def draw_student_yellow_portrait() -> Image.Image:
    im = draw_portrait_frame((38, 56, 86), (22, 34, 56))
    hline(im, 13, 34, 32, UN_OUT); hline(im, 11, 36, 33, UN_OUT)
    rect(im, 9, 34, 38, 44, UN_OUT)
    rect(im, 10, 34, 37, 44, UN_MID); rect(im, 10, 34, 15, 44, UN_HI); rect(im, 33, 34, 37, 44, UN_SHD)
    rect(im, 20, 33, 27, 44, CL_HI)
    vline(im, 19, 34, 44, NV_MID); vline(im, 28, 34, 44, NV_SHD)
    # Leather messenger strap diagonally
    for k in range(11):
        rect(im, 14 + k, 33 + k, 16 + k, 34 + k, BP_OUT)
        px(im, 15 + k, 33 + k, BP_MID)
    _draw_portrait_base_face(im, eye_iris=EYE_IRIS, eye_low=EYE_LOW, blush=True)
    # Neat dark ink campus hair
    hline(im, 16, 31, 6, BK_OUT); hline(im, 13, 34, 7, BK_OUT)
    rect(im, 11, 8, 36, 16, BK_OUT)
    hline(im, 16, 31, 7, BK_MID); rect(im, 12, 8, 35, 14, BK_MID)
    hline(im, 14, 24, 9, BK_HI); hline(im, 27, 32, 9, BK_HI); hline(im, 16, 20, 9, BK_SPEC)
    for bx in range(13, 35, 2):
        vline(im, bx, 14, 16, BK_SHD)
    rect(im, 11, 15, 13, 20, BK_OUT); rect(im, 34, 15, 36, 20, BK_OUT)
    return im


def draw_student_casual_portrait() -> Image.Image:
    im = draw_portrait_frame((26, 54, 68), (16, 34, 46))
    hline(im, 13, 34, 32, TL_OUT); hline(im, 11, 36, 33, TL_OUT)
    rect(im, 9, 34, 38, 44, TL_OUT)
    rect(im, 10, 34, 37, 44, TL_MID); rect(im, 10, 34, 15, 44, TL_HI); rect(im, 33, 34, 37, 44, TL_SHD)
    rect(im, 20, 33, 27, 44, CL_HI)
    rect(im, 31, 38, 33, 40, GLD_HI)
    _draw_portrait_base_face(im, eye_iris=EYE_BRN, eye_low=EYE_BRN2, blush=False)
    # Tousled espresso hair
    hline(im, 16, 31, 6, ES_OUT); hline(im, 13, 34, 7, ES_OUT)
    rect(im, 11, 8, 36, 16, ES_OUT)
    hline(im, 16, 31, 7, ES_MID); rect(im, 12, 8, 35, 14, ES_MID)
    hline(im, 15, 24, 9, ES_HI); hline(im, 27, 32, 9, ES_HI); hline(im, 17, 21, 9, ES_SPEC)
    for bx in (14, 18, 22, 23, 27, 31, 33):
        vline(im, bx, 14, 17, ES_SHD)
    rect(im, 11, 15, 13, 21, ES_OUT); rect(im, 34, 15, 36, 21, ES_OUT)
    return im


def draw_student_female_portrait() -> Image.Image:
    im = draw_portrait_frame((34, 52, 84), (20, 30, 56))
    hline(im, 13, 34, 32, UN_OUT); hline(im, 11, 36, 33, UN_OUT)
    rect(im, 9, 34, 38, 44, UN_OUT)
    rect(im, 10, 34, 37, 44, UN_MID); rect(im, 10, 34, 15, 44, UN_HI); rect(im, 33, 34, 37, 44, UN_SHD)
    # Graceful Rounded Cream-Sky Hijab draping cleanly over shoulders
    hline(im, 17, 30, 6, HJ_OUT); hline(im, 14, 33, 7, HJ_OUT); hline(im, 12, 35, 8, HJ_OUT)
    rect(im, 10, 9, 37, 28, HJ_OUT)
    hline(im, 17, 30, 7, HJ_HI); hline(im, 14, 33, 8, HJ_HI)
    rect(im, 11, 9, 36, 27, HJ_MID)
    rect(im, 11, 10, 14, 26, HJ_HI); rect(im, 33, 10, 36, 26, HJ_SHD)
    # Draped rounded hijab shoulder shawl + gold pin (soft organic curve)
    hline(im, 15, 32, 27, HJ_OUT)
    hline(im, 14, 33, 28, HJ_OUT)
    rect(im, 14, 29, 33, 33, HJ_OUT)
    hline(im, 15, 32, 34, HJ_OUT)
    hline(im, 17, 30, 35, HJ_OUT)
    hline(im, 19, 28, 36, HJ_OUT)
    hline(im, 16, 31, 28, HJ_MID)
    rect(im, 15, 29, 32, 33, HJ_MID)
    hline(im, 16, 31, 34, HJ_HI)
    hline(im, 18, 29, 35, HJ_SHD)
    vline(im, 15, 29, 33, HJ_HI); vline(im, 32, 29, 33, HJ_SHD)
    rect(im, 23, 30, 24, 31, GLD_HI)
    # Soft face inside hijab frame
    rect(im, 15, 13, 32, 24, SK_MID)
    hline(im, 16, 31, 25, SK_MID); hline(im, 18, 29, 26, SK_SHD)
    rect(im, 15, 14, 17, 23, SK_HI); rect(im, 30, 15, 32, 23, SK_SHD)
    for ex in (17, 27):
        hline(im, ex, ex + 3, 18, EYE_DK)
        rect(im, ex, 19, ex + 3, 21, EYE_DK)
        rect(im, ex + 1, 20, ex + 2, 21, EYE_IRIS)
        hline(im, ex + 1, ex + 2, 21, EYE_LOW)
        rect(im, ex, 19, ex + 1, 19, EYE_HI)
    hline(im, 15, 17, 23, SK_BLH); hline(im, 30, 32, 23, SK_BLH)
    hline(im, 22, 25, 25, SK_MTH); px(im, 26, 24, SK_MTH)
    return im


def draw_kantin_portrait() -> Image.Image:
    im = draw_portrait_frame((58, 42, 36), (34, 24, 22))
    hline(im, 13, 34, 32, CL_OUT); hline(im, 11, 36, 33, CL_OUT)
    rect(im, 9, 34, 38, 44, CL_OUT); rect(im, 10, 34, 37, 44, CL_MID)
    # Sage-emerald café apron
    rect(im, 15, 35, 32, 44, SG_OUT); rect(im, 16, 36, 31, 44, SG_MID); rect(im, 16, 36, 19, 44, SG_HI)
    rect(im, 17, 33, 18, 36, SG_MID); rect(im, 29, 33, 30, 36, SG_MID)
    # Rounded Terracotta Kerudung
    hline(im, 17, 30, 6, TR_OUT); hline(im, 14, 33, 7, TR_OUT); hline(im, 12, 35, 8, TR_OUT)
    rect(im, 10, 9, 37, 28, TR_OUT)
    hline(im, 17, 30, 7, TR_HI); hline(im, 14, 33, 8, TR_HI)
    rect(im, 11, 9, 36, 27, TR_MID)
    rect(im, 11, 10, 14, 26, TR_HI); rect(im, 33, 10, 36, 26, TR_SHD)
    rect(im, 15, 27, 32, 33, TR_OUT); rect(im, 16, 28, 31, 32, TR_MID); rect(im, 23, 30, 24, 31, GLD_HI)
    # Warm smiling face inside kerudung
    rect(im, 15, 13, 32, 24, SK_MID)
    hline(im, 16, 31, 25, SK_MID); hline(im, 18, 29, 26, SK_SHD)
    rect(im, 15, 14, 17, 23, SK_HI); rect(im, 30, 15, 32, 23, SK_SHD)
    for ex in (17, 27):
        hline(im, ex, ex + 3, 18, EYE_DK)
        rect(im, ex, 19, ex + 3, 21, EYE_DK)
        rect(im, ex + 1, 20, ex + 2, 21, EYE_BRN)
        hline(im, ex + 1, ex + 2, 21, EYE_BRN2)
        rect(im, ex, 19, ex + 1, 19, EYE_HI)
    hline(im, 15, 17, 23, SK_BLH); hline(im, 30, 32, 23, SK_BLH)
    hline(im, 22, 25, 25, SK_MTH); px(im, 26, 24, SK_MTH)
    return im


# =====================================================================
# SHEET BUILDERS & QA SHOWCASE COMPOSITOR
# =====================================================================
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
        if row == 1:  # Facing UP: backpack renders above armor, beneath hair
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
    ui_dir = os.path.join(root, "assets", "ui")
    for d in (player_dir, equip_dir, npc_dir, ui_dir):
        os.makedirs(d, exist_ok=True)

    # 1. Generate all 10 Upgraded Player Modular Layers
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

    # 2. Generate 4 Upgraded Equipment Visual Spritesheets
    s_wood_sw = build_sheet(lambda d, f: draw_weapon_cell(d, f, "wooden"))
    s_iron_sw = build_sheet(lambda d, f: draw_weapon_cell(d, f, "iron"))
    s_cloth_ar = build_sheet(lambda d, f: draw_armor_cell(d, f, "cloth"))
    s_leath_ar = build_sheet(lambda d, f: draw_armor_cell(d, f, "leather"))

    s_wood_sw.save(os.path.join(equip_dir, "wooden_sword_sheet.png"))
    s_iron_sw.save(os.path.join(equip_dir, "iron_sword_sheet.png"))
    s_cloth_ar.save(os.path.join(equip_dir, "cloth_armor_sheet.png"))
    s_leath_ar.save(os.path.join(equip_dir, "leather_armor_sheet.png"))

    # 3. Generate ALL 6 Upgraded Campus NPC Spritesheets
    s_npc_guide = build_sheet(draw_npc_guide_cell)
    s_npc_satpam = build_sheet(draw_npc_satpam_cell)
    s_npc_mhs_y = build_sheet(draw_npc_student_yellow_cell)
    s_npc_mhs_c = build_sheet(draw_npc_student_casual_cell)
    s_npc_mhs_f = build_sheet(draw_npc_student_female_cell)
    s_npc_kantin = build_sheet(draw_npc_kantin_vendor_cell)

    s_npc_guide.save(os.path.join(npc_dir, "npc_guide.png"))
    s_npc_satpam.save(os.path.join(npc_dir, "npc_satpam.png"))
    s_npc_mhs_y.save(os.path.join(npc_dir, "npc_student_yellow.png"))
    s_npc_mhs_c.save(os.path.join(npc_dir, "npc_student_casual.png"))
    s_npc_mhs_f.save(os.path.join(npc_dir, "npc_student_female.png"))
    s_npc_kantin.save(os.path.join(npc_dir, "npc_kantin_vendor.png"))

    # 4. Generate Upgraded 48x48 UI Portraits (Player + ALL 6 Campus NPCs!)
    p_player = draw_player_portrait()
    p_guide = draw_npc_guide_portrait()
    p_satpam = draw_satpam_portrait()
    p_mhs_y = draw_student_yellow_portrait()
    p_mhs_c = draw_student_casual_portrait()
    p_mhs_f = draw_student_female_portrait()
    p_kantin = draw_kantin_portrait()

    p_player.save(os.path.join(ui_dir, "portrait_player.png"))
    p_guide.save(os.path.join(ui_dir, "portrait_npc_guide.png"))
    p_satpam.save(os.path.join(ui_dir, "portrait_npc_satpam.png"))
    p_mhs_y.save(os.path.join(ui_dir, "portrait_npc_student_yellow.png"))
    p_mhs_c.save(os.path.join(ui_dir, "portrait_npc_student_casual.png"))
    p_mhs_f.save(os.path.join(ui_dir, "portrait_npc_student_female.png"))
    p_kantin.save(os.path.join(ui_dir, "portrait_npc_kantin.png"))

    # 5. Render 3x-zoomed multi-backdrop visual QA showcase to scratch
    preview_dir = "/Users/restuwibisono/.gemini/antigravity/brain/7c959325-c427-4366-a620-f280a514e145/scratch"
    os.makedirs(preview_dir, exist_ok=True)

    comp_default = composite_sheets_directional(s_back, s_body, s_legs, s_cloth, s_armor, s_hair, s_front, s_weapon, s_fx)
    comp_leather_iron = composite_sheets_directional(s_back, s_body, s_legs, s_cloth, s_leath_ar, s_hair, s_front, s_iron_sw, s_fx)
    comp_cloth = composite_sheets_directional(s_back, s_body, s_legs, s_cloth, s_cloth_ar, s_hair, s_front, s_iron_sw, s_fx)

    # Row 1: Player Default, Leather+Iron, Cloth+Iron, Prof. Untidar (on 3 ground swatches: grass, plaza, asphalt!)
    # Row 2: Pak Budi, Raka FE, Dimas FT, Nadia FKIP, Mbak Sari + Portraits!
    gap = 10
    cols_r1 = [comp_default, comp_leather_iron, comp_cloth, s_npc_guide]
    cols_r2 = [s_npc_satpam, s_npc_mhs_y, s_npc_mhs_c, s_npc_mhs_f, s_npc_kantin]
    board_w = 128 * 5 + gap * 6
    board_h = 128 * 2 + 56 + gap * 4
    board = Image.new("RGBA", (board_w, board_h), (42, 48, 62, 255))

    # Paint realistic ground swatches behind Row 1 panels (grass / sunlit sandstone / dark asphalt / slate)
    swatches = [(86, 138, 72, 255), (196, 182, 148, 255), (62, 68, 78, 255), (86, 138, 72, 255)]
    for i, panel in enumerate(cols_r1):
        x0 = gap + i * (128 + gap)
        y0 = gap
        rect(board, x0, y0, x0 + 127, y0 + 127, swatches[i])
        board.alpha_composite(panel, (x0, y0))

    # Paint portraits in slot 5 of Row 1
    px0 = gap + 4 * (128 + gap)
    board.alpha_composite(p_player, (px0 + 8, gap + 12))
    board.alpha_composite(p_guide, (px0 + 68, gap + 12))

    # Paint Row 2 (5 Campus NPCs on alternating campus ground swatches)
    swatches2 = [(62, 68, 78, 255), (196, 182, 148, 255), (62, 68, 78, 255), (196, 182, 148, 255), (176, 152, 126, 255)]
    for i, panel in enumerate(cols_r2):
        x0 = gap + i * (128 + gap)
        y0 = gap * 2 + 128
        rect(board, x0, y0, x0 + 127, y0 + 127, swatches2[i])
        board.alpha_composite(panel, (x0, y0))

    board_zoomed = board.resize((board_w * 3, board_h * 3), Image.NEAREST)
    preview_path = os.path.join(preview_dir, "character_assets_v2_preview.png")
    board_zoomed.save(preview_path)

    print("[OK] Generated 10 player layers, 4 equipment sheets, 6 campus NPC sheets, 2 portraits.")
    print(f"[OK] Multi-backdrop QA preview saved to: {preview_path}")


if __name__ == "__main__":
    main()
