#!/usr/bin/env python3
"""
generate_intro_cutscene_assets.py
Deterministic pixel-art asset generator for Wave 12:
5-Act Cinematic Pixel-Art Intro Cutscene ("Dari Mahasiswa Beban Menjadi Pahlawan Kampus").

Outputs crisp, zero-antialiasing pixel art to assets/ui/intro/:
- 5 Native 320x180 backgrounds (2x Nearest -> 640x360 super sharp):
    intro_act1_kos.png
    intro_act2_rift.png
    intro_act3_deadpan.png
    intro_act4_system.png
    intro_act5_campus_dawn.png
- 5 Multi-frame horizontal animated spritesheets (4 frames each):
    intro_act1_char_sheet.png       (384x96  = 4 x 96x96)
    intro_act2_rift_fx_sheet.png    (640x120 = 4 x 160x120)
    intro_act3_noodle_sheet.png     (512x96  = 4 x 128x96)
    intro_act4_hero_shock_sheet.png (384x96  = 4 x 96x96)
    intro_act5_hero_cape_sheet.png  (448x112 = 4 x 112x112)
- 1 Holographic 9-slice frame:
    intro_system_frame.png          (64x64)
"""

import math
import os
import random
from PIL import Image, ImageDraw

OUT_DIR = "assets/ui/intro"
W, H = 320, 180

# Tiny crisp 3x5 bitmap pixel font for micro-in-world props ("SMT 14", "REVISI", "UNTIDAR")
PIXEL_FONT_3X5 = {
    "A": ["010", "101", "111", "101", "101"],
    "B": ["110", "101", "110", "101", "110"],
    "C": ["011", "100", "100", "100", "011"],
    "D": ["110", "101", "101", "101", "110"],
    "E": ["111", "100", "110", "100", "111"],
    "F": ["111", "100", "110", "100", "100"],
    "G": ["011", "100", "101", "101", "011"],
    "H": ["101", "101", "111", "101", "101"],
    "I": ["111", "010", "010", "010", "111"],
    "K": ["101", "101", "110", "101", "101"],
    "L": ["100", "100", "100", "100", "111"],
    "M": ["101", "111", "111", "101", "101"],
    "N": ["110", "101", "101", "101", "101"],
    "O": ["010", "101", "101", "101", "010"],
    "P": ["110", "101", "110", "100", "100"],
    "R": ["110", "101", "110", "101", "101"],
    "S": ["011", "100", "010", "001", "110"],
    "T": ["111", "010", "010", "010", "010"],
    "U": ["101", "101", "101", "101", "111"],
    "V": ["101", "101", "101", "101", "010"],
    "W": ["101", "101", "111", "111", "101"],
    "X": ["101", "101", "010", "101", "101"],
    "Y": ["101", "101", "010", "010", "010"],
    "0": ["111", "101", "101", "101", "111"],
    "1": ["010", "110", "010", "010", "111"],
    "2": ["110", "001", "010", "100", "111"],
    "4": ["101", "101", "111", "001", "001"],
    "9": ["111", "101", "111", "001", "110"],
    " ": ["000", "000", "000", "000", "000"],
    "!": ["010", "010", "010", "000", "010"],
    "?": ["110", "001", "010", "000", "010"],
    "x": ["000", "101", "010", "101", "000"],
}


def draw_pixel_text(img: Image.Image, x: int, y: int, text: str, color: tuple, scale: int = 1, shadow: tuple = None):
    px = img.load()
    iw, ih = img.size
    cx = x
    for ch in text:
        glyph = PIXEL_FONT_3X5.get(ch.upper(), PIXEL_FONT_3X5.get(ch, PIXEL_FONT_3X5[" "]))
        for gy, row in enumerate(glyph):
            for gx, bit in enumerate(row):
                if bit == "1":
                    for sy in range(scale):
                        for sx in range(scale):
                            tx = cx + gx * scale + sx
                            ty = y + gy * scale + sy
                            if shadow is not None and 0 <= tx + 1 < iw and 0 <= ty + 1 < ih:
                                px[tx + 1, ty + 1] = shadow
                            if 0 <= tx < iw and 0 <= ty < ih:
                                px[tx, ty] = color
        cx += 4 * scale


def blend_pixel(dst: tuple, src: tuple) -> tuple:
    sa = src[3] / 255.0
    if sa <= 0.0:
        return dst
    if sa >= 1.0:
        return src
    da = dst[3] / 255.0
    out_a = sa + da * (1.0 - sa)
    if out_a <= 0.0:
        return (0, 0, 0, 0)
    r = int((src[0] * sa + dst[0] * da * (1.0 - sa)) / out_a)
    g = int((src[1] * sa + dst[1] * da * (1.0 - sa)) / out_a)
    b = int((src[2] * sa + dst[2] * da * (1.0 - sa)) / out_a)
    return (r, g, b, int(out_a * 255))


def put_blend(img: Image.Image, x: int, y: int, col: tuple):
    if 0 <= x < img.width and 0 <= y < img.height:
        cur = img.getpixel((x, y))
        img.putpixel((x, y), blend_pixel(cur, col))


def draw_dither_glow(img: Image.Image, cx: int, cy: int, radius: float, color_rgb: tuple, max_alpha: int = 120):
    px = img.load()
    iw, ih = img.size
    r_int = int(radius)
    bayer = (
        (0, 8, 2, 10),
        (12, 4, 14, 6),
        (3, 11, 1, 9),
        (15, 7, 13, 5),
    )
    for y in range(max(0, cy - r_int), min(ih, cy + r_int + 1)):
        for x in range(max(0, cx - r_int), min(iw, cx + r_int + 1)):
            d = math.hypot(x - cx, (y - cy) * 1.15)
            if d < radius:
                t = 1.0 - (d / radius)
                t = t * t
                thresh = bayer[y & 3][x & 3] / 16.0
                if t * 1.15 > thresh * 0.55:
                    a = int(max_alpha * t)
                    if a > 4:
                        px[x, y] = blend_pixel(px[x, y], (color_rgb[0], color_rgb[1], color_rgb[2], a))


def draw_rooster_bowl(draw: ImageDraw.ImageDraw, img: Image.Image, cx: int, cy: int, scale: int = 1):
    """Iconic Indonesian ceramic instant-noodle bowl (Mangkuk Ayam Jago style!)."""
    s = scale
    # Bowl rim & outer outline
    draw.rectangle([cx - 11 * s, cy - 2 * s, cx + 11 * s, cy + 5 * s], fill=(238, 236, 224, 255), outline=(28, 22, 32, 255))
    draw.rectangle([cx - 9 * s, cy + 5 * s, cx + 9 * s, cy + 8 * s], fill=(214, 210, 196, 255), outline=(28, 22, 32, 255))
    draw.rectangle([cx - 6 * s, cy + 8 * s, cx + 6 * s, cy + 10 * s], fill=(184, 178, 166, 255), outline=(28, 22, 32, 255))
    # Red rim stripe & green grass accent + tiny red rooster motif
    draw.rectangle([cx - 10 * s, cy - 1 * s, cx + 10 * s, cy - 1 * s + max(1, s - 1)], fill=(208, 48, 52, 255))
    draw.rectangle([cx - 3 * s, cy + 2 * s, cx + 2 * s, cy + 5 * s], fill=(204, 44, 44, 255))
    draw.rectangle([cx + 2 * s, cy + 4 * s, cx + 6 * s, cy + 5 * s], fill=(56, 138, 66, 255))
    # Golden instant noodles & soup inside top
    draw.rectangle([cx - 9 * s, cy - 4 * s, cx + 9 * s, cy - 1 * s], fill=(242, 188, 64, 255), outline=(28, 22, 32, 255))
    draw.rectangle([cx - 7 * s, cy - 3 * s, cx + 7 * s, cy - 2 * s], fill=(252, 220, 102, 255))
    # Tiny fried egg / scallion specks
    draw.rectangle([cx - 5 * s, cy - 3 * s, cx - 3 * s, cy - 2 * s], fill=(78, 178, 72, 255))
    draw.rectangle([cx + 2 * s, cy - 3 * s, cx + 4 * s, cy - 2 * s], fill=(236, 98, 54, 255))


# ==============================================================================
# 1. ACT 1 BACKGROUND: KAMAR KOS MAHASISWA ABADI (320x180)
# ==============================================================================
def gen_act1_kos() -> Image.Image:
    img = Image.new("RGBA", (W, H), (22, 18, 30, 255))
    d = ImageDraw.Draw(img)
    rng = random.Random(101)

    # Back wall (aged cream-sepia plaster in dim night lighting)
    for y in range(0, 118):
        t = y / 118.0
        r = int(42 + t * 14)
        g = int(36 + t * 12)
        b = int(52 + t * 10)
        d.line([(0, y), (W, y)], fill=(r, g, b, 255))

    # Subtle vertical wood baseboard & wall crack
    d.rectangle([0, 114, W, 119], fill=(54, 38, 34, 255))
    d.line([(0, 114), (W, 114)], fill=(24, 16, 22, 255))
    for cx, cy in [(68, 22), (69, 26), (71, 31), (70, 36), (72, 41)]:
        d.rectangle([cx, cy, cx + 1, cy + 3], fill=(28, 22, 36, 255))

    # Tiled kos floor (16x12 perspective tile grid)
    d.rectangle([0, 119, W, H], fill=(46, 38, 44, 255))
    for fy in range(119, H, 14):
        d.line([(0, fy), (W, fy)], fill=(32, 25, 32, 255))
    for fx in range(0, W, 24):
        d.line([(fx, 119), (fx - 18, H)], fill=(34, 27, 34, 255))

    # Night window on upper right (x=218..298, y=16..76)
    d.rectangle([214, 12, 302, 80], fill=(72, 48, 38, 255), outline=(20, 14, 20, 255))
    d.rectangle([218, 16, 298, 76], fill=(14, 18, 42, 255), outline=(26, 18, 24, 255))
    # Crescent moon & stars
    d.ellipse([272, 22, 286, 36], fill=(248, 236, 166, 255))
    d.ellipse([276, 21, 288, 33], fill=(14, 18, 42, 255))
    for _ in range(18):
        sx = rng.randint(220, 295)
        sy = rng.randint(18, 52)
        d.point((sx, sy), fill=(210, 224, 255, 255))
    # Distant dark town silhouette outside window
    for bx, bw, bh in [(218, 16, 22), (235, 14, 30), (250, 20, 18), (271, 15, 26), (286, 12, 20)]:
        d.rectangle([bx, 76 - bh, bx + bw, 76], fill=(22, 24, 44, 255))
        for wy in range(76 - bh + 4, 73, 6):
            for wx in range(bx + 3, bx + bw - 3, 5):
                if rng.random() < 0.35:
                    d.rectangle([wx, wy, wx + 1, wy + 2], fill=(238, 198, 92, 255))
    # Window panes & tattered curtain
    d.rectangle([257, 16, 259, 76], fill=(64, 42, 34, 255))
    d.rectangle([218, 46, 298, 48], fill=(64, 42, 34, 255))
    d.polygon([(216, 14), (232, 14), (226, 78), (214, 78)], fill=(68, 86, 124, 255))
    d.polygon([(284, 14), (300, 14), (302, 78), (290, 78)], fill=(68, 86, 124, 255))

    # Wall Calendar "SMT 14" (x=18..64, y=18..62)
    d.rectangle([18, 18, 64, 64], fill=(236, 232, 218, 255), outline=(22, 16, 24, 255))
    d.rectangle([18, 18, 64, 30], fill=(198, 44, 52, 255), outline=(22, 16, 24, 255))
    draw_pixel_text(img, 24, 21, "SMT 14", (255, 246, 220, 255), 1, (90, 18, 24, 255))
    # Calendar grid with frantic red X marks
    for gy in range(34, 60, 7):
        for gx in range(22, 60, 8):
            d.rectangle([gx, gy, gx + 5, gy + 4], fill=(214, 208, 196, 255))
            d.line([(gx, gy), (gx + 5, gy + 4)], fill=(208, 48, 52, 255))
            d.line([(gx + 5, gy), (gx, gy + 4)], fill=(208, 48, 52, 255))

    # Corkboard with "DO?" note & red tape (x=76..124, y=22..56)
    d.rectangle([76, 22, 124, 56], fill=(122, 84, 54, 255), outline=(28, 18, 20, 255))
    d.rectangle([80, 26, 98, 40], fill=(248, 234, 122, 255), outline=(44, 34, 24, 255))
    draw_pixel_text(img, 83, 30, "DO?", (180, 32, 38, 255), 1)
    d.rectangle([102, 28, 120, 48], fill=(244, 240, 230, 255), outline=(44, 34, 24, 255))
    d.line([(105, 33), (117, 33)], fill=(192, 46, 52, 255))
    d.line([(105, 37), (115, 37)], fill=(86, 86, 98, 255))
    d.line([(105, 41), (116, 41)], fill=(192, 46, 52, 255))

    # Towering Leaning Stacks of Thesis Revisions ("SKRIPSI" / "REVISI"!) (left-center & right-center)
    def draw_paper_tower(bx: int, base_y: int, layers: int, sway_seed: int):
        r2 = random.Random(sway_seed)
        for i in range(layers):
            ox = int(math.sin(i * 0.45) * 2.4) + r2.randint(-1, 1)
            py = base_y - i * 4
            w_p = 26 + (i % 3) * 2
            col_top = (232, 228, 218, 255) if i % 2 == 0 else (214, 208, 198, 255)
            d.rectangle([bx + ox, py - 4, bx + ox + w_p, py], fill=col_top, outline=(36, 30, 40, 255))
            if i % 4 == 2:
                # Red revision stamp mark sticking out!
                d.rectangle([bx + ox + w_p - 5, py - 3, bx + ox + w_p + 2, py - 1], fill=(214, 48, 56, 255))

    draw_paper_tower(16, 124, 13, 11)
    draw_paper_tower(46, 126, 9, 22)
    draw_paper_tower(266, 126, 11, 33)
    # Prominent red label on left tower
    d.rectangle([14, 68, 48, 79], fill=(204, 44, 52, 255), outline=(24, 14, 18, 255))
    draw_pixel_text(img, 18, 71, "REVISI", (255, 244, 218, 255), 1)

    # Thin boarding-room floor mattress (left-bottom)
    d.polygon([(8, 132), (82, 124), (96, 152), (10, 166)], fill=(68, 94, 142, 255), outline=(20, 18, 28, 255))
    d.polygon([(12, 132), (40, 128), (44, 140), (14, 146)], fill=(228, 224, 212, 255), outline=(28, 24, 34, 255))
    # Rumpled blanket fold
    d.line([(24, 146), (84, 136)], fill=(46, 68, 112, 255))
    d.line([(30, 154), (90, 144)], fill=(90, 120, 174, 255))

    # Low wooden folding desk (meja lipat) in center-right (x=116..242, y=106..150)
    d.rectangle([118, 116, 240, 136], fill=(116, 78, 52, 255), outline=(24, 16, 20, 255))
    d.rectangle([120, 117, 238, 121], fill=(146, 102, 68, 255))
    # Desk legs
    d.rectangle([126, 136, 132, 156], fill=(78, 52, 36, 255), outline=(20, 14, 18, 255))
    d.rectangle([226, 136, 232, 156], fill=(78, 52, 36, 255), outline=(20, 14, 18, 255))

    # Open Laptop with blank glowing document on left side of desk
    d.polygon([(126, 98), (154, 98), (156, 118), (128, 118)], fill=(48, 54, 68, 255), outline=(18, 18, 24, 255))
    d.rectangle([129, 101, 152, 115], fill=(198, 222, 246, 255))
    d.rectangle([131, 103, 144, 105], fill=(92, 124, 168, 255))
    d.rectangle([131, 107, 134, 109], fill=(214, 54, 62, 255))  # red typo squiggle
    d.polygon([(126, 118), (156, 118), (162, 125), (122, 125)], fill=(72, 80, 96, 255), outline=(18, 18, 24, 255))

    # Warm yellow desk lamp on right edge of desk
    d.rectangle([216, 118, 232, 123], fill=(58, 62, 76, 255), outline=(18, 16, 22, 255))
    d.line([(224, 118), (228, 96)], fill=(78, 84, 98, 255), width=2)
    d.line([(228, 96), (214, 88)], fill=(78, 84, 98, 255), width=2)
    d.polygon([(204, 92), (218, 84), (224, 94), (208, 98)], fill=(214, 164, 52, 255), outline=(24, 18, 20, 255))
    d.rectangle([208, 95, 219, 98], fill=(255, 246, 172, 255))

    # Rooster noodle bowl on desk center-right
    draw_rooster_bowl(d, img, 188, 118, 1)
    # Scattered instant noodle wrappers & crumpled paper balls on floor
    for px, py in [(106, 152), (144, 160), (204, 162), (254, 148), (278, 162)]:
        d.ellipse([px, py, px + 7, py + 5], fill=(224, 218, 206, 255), outline=(36, 30, 38, 255))
    d.rectangle([244, 136, 258, 144], fill=(214, 62, 52, 255), outline=(26, 18, 22, 255))
    d.rectangle([246, 138, 256, 141], fill=(252, 214, 72, 255))

    # Warm dithered lamp light pool + subtle laptop cyan glow
    draw_dither_glow(img, 204, 108, 76.0, (255, 210, 105), 88)
    draw_dither_glow(img, 140, 108, 34.0, (120, 196, 255), 42)
    return img


# ==============================================================================
# 2. ACT 2 BACKGROUND: LANGIT TERBELAH — THE GREAT RIFT (320x180)
# ==============================================================================
def gen_act2_rift() -> Image.Image:
    img = Image.new("RGBA", (W, H), (14, 8, 28, 255))
    d = ImageDraw.Draw(img)
    rng = random.Random(202)

    # Stormy crimson-violet apocalyptic night sky gradient
    for y in range(0, 132):
        t = y / 132.0
        r = int(20 + t * 54)
        g = int(10 + t * 14)
        b = int(38 + (1.0 - t) * 32)
        d.line([(0, y), (W, y)], fill=(r, g, b, 255))

    # Menacing swirling storm clouds
    for cy_band, col in [(22, (36, 16, 56, 255)), (48, (54, 20, 62, 255)), (76, (76, 24, 58, 255))]:
        for cx in range(-10, W + 20, 26):
            rx = rng.randint(18, 30)
            ry = rng.randint(8, 14)
            oy = rng.randint(-5, 6)
            d.ellipse([cx - rx, cy_band + oy - ry, cx + rx, cy_band + oy + ry], fill=col)

    # Colossal diagonal dimensional Rift tearing the sky open!
    draw_dither_glow(img, 164, 52, 92.0, (210, 48, 152), 115)
    draw_dither_glow(img, 164, 52, 48.0, (255, 88, 102), 120)

    rift_pts_outer = [
        (74, 16), (118, 26), (148, 32), (186, 40), (248, 20),
        (216, 52), (184, 68), (154, 72), (122, 58), (92, 34)
    ]
    rift_pts_mid = [
        (96, 24), (138, 38), (184, 44), (228, 30),
        (194, 56), (160, 62), (126, 48)
    ]
    rift_pts_core = [
        (118, 34), (156, 44), (206, 38), (178, 54), (146, 54)
    ]
    d.polygon(rift_pts_outer, fill=(138, 24, 128, 255), outline=(42, 10, 56, 255))
    d.polygon(rift_pts_mid, fill=(238, 56, 124, 255))
    d.polygon(rift_pts_core, fill=(255, 224, 244, 255))

    # Floating dark rocky shards & ominous red smoke plumes
    for sx, sy, sr in [(104, 72, 4), (138, 84, 3), (192, 82, 5), (226, 68, 3), (164, 88, 4)]:
        d.polygon([(sx, sy - sr), (sx + sr, sy), (sx, sy + sr), (sx - sr, sy)], fill=(28, 14, 38, 255), outline=(218, 66, 138, 255))

    # Distant Mountain ridge silhouette (Bukit Tidar!)
    mtn_pts = [(0, 128), (38, 104), (88, 114), (148, 92), (196, 102), (244, 110), (294, 98), (320, 112), (320, 180), (0, 180)]
    d.polygon(mtn_pts, fill=(24, 14, 34, 255))

    # Fire glow behind city skyline
    draw_dither_glow(img, 82, 128, 42.0, (255, 92, 38), 95)
    draw_dither_glow(img, 238, 126, 46.0, (255, 72, 52), 95)

    # Dark blacked-out City Skyline with panicked flickering amber windows & red fires
    buildings = [
        (0, 26, 56), (24, 22, 44), (44, 30, 62), (72, 24, 48), (94, 28, 54),
        (120, 34, 42), (152, 28, 58), (178, 26, 46), (202, 32, 64), (232, 26, 50),
        (256, 30, 58), (284, 36, 48),
    ]
    for bx, bw, bh in buildings:
        top = H - bh
        d.rectangle([bx, top, bx + bw, H], fill=(14, 10, 24, 255), outline=(44, 22, 48, 255))
        # Roof antenna
        if bw >= 28:
            d.line([(bx + bw // 2, top - 8), (bx + bw // 2, top)], fill=(68, 30, 62, 255))
            d.point((bx + bw // 2, top - 9), fill=(255, 64, 72, 255))
        for wy in range(top + 6, H - 8, 7):
            for wx in range(bx + 4, bx + bw - 4, 6):
                roll = rng.random()
                if roll < 0.16:
                    d.rectangle([wx, wy, wx + 2, wy + 3], fill=(255, 198, 78, 255))
                elif roll < 0.24:
                    d.rectangle([wx, wy, wx + 2, wy + 3], fill=(224, 64, 74, 255))

    # Shadowy flying monster silhouettes near horizon
    for mx, my in [(62, 64), (112, 86), (208, 76), (264, 58)]:
        d.polygon([(mx - 7, my - 2), (mx - 2, my + 1), (mx, my - 3), (mx + 2, my + 1), (mx + 7, my - 2), (mx, my + 3)], fill=(18, 8, 26, 255))
        d.point((mx - 1, my), fill=(255, 72, 82, 255))
        d.point((mx + 1, my), fill=(255, 72, 82, 255))

    return img


# ==============================================================================
# 3. ACT 3 BACKGROUND: MEDIUM CLOSE-UP KAMAR KOS + KIAMAT DI JENDELA (320x180)
# ==============================================================================
def gen_act3_deadpan() -> Image.Image:
    img = Image.new("RGBA", (W, H), (28, 22, 34, 255))
    d = ImageDraw.Draw(img)
    rng = random.Random(303)

    # Interior wall framing a HUGE wide window (x=34..286, y=10..112)
    d.rectangle([0, 0, W, H], fill=(38, 30, 44, 255))
    # Outside window: Fiery red-orange & violet apocalypse sky!
    for y in range(12, 110):
        t = (y - 12) / 98.0
        r = int(122 + t * 116)
        g = int(26 + t * 62)
        b = int(68 - t * 32)
        d.line([(36, y), (284, y)], fill=(r, g, b, 255))

    # Rift crack visible through window + smoke clouds + flying monster silhouettes
    d.polygon([(148, 12), (178, 12), (218, 44), (186, 52), (154, 34)], fill=(196, 44, 152, 255))
    d.polygon([(160, 14), (176, 14), (204, 42), (184, 45)], fill=(255, 226, 244, 255))

    # Fiery explosion plumes outside window
    draw_dither_glow(img, 84, 86, 36.0, (255, 168, 48), 140)
    draw_dither_glow(img, 244, 78, 42.0, (255, 112, 42), 140)
    for ex, ey, er in [(84, 92, 18), (244, 84, 22), (182, 96, 14)]:
        d.ellipse([ex - er, ey - er, ex + er, ey + er], fill=(252, 126, 44, 255))
        d.ellipse([ex - er + 5, ey - er + 5, ex + er - 5, ey + er - 5], fill=(255, 232, 112, 255))

    # Silhouetted burning town & flying gargoyle monsters outside
    for bx, bw, bh in [(36, 28, 32), (66, 24, 42), (92, 34, 26), (196, 28, 38), (226, 26, 44), (254, 30, 34)]:
        d.rectangle([bx, 110 - bh, bx + bw, 110], fill=(24, 12, 26, 255))
    for mx, my in [(74, 42), (112, 54), (232, 38), (262, 56)]:
        d.polygon([(mx - 9, my - 3), (mx - 3, my + 2), (mx, my - 4), (mx + 3, my + 2), (mx + 9, my - 3), (mx, my + 4)], fill=(20, 8, 22, 255))
        d.point((mx - 1, my), fill=(255, 86, 86, 255))
        d.point((mx + 1, my), fill=(255, 86, 86, 255))

    # Crisp wooden window frame & sill + blue curtains pulled aside
    d.rectangle([32, 8, 288, 14], fill=(66, 44, 36, 255), outline=(18, 12, 18, 255))
    d.rectangle([32, 108, 288, 116], fill=(78, 52, 42, 255), outline=(18, 12, 18, 255))
    d.rectangle([32, 8, 38, 116], fill=(66, 44, 36, 255), outline=(18, 12, 18, 255))
    d.rectangle([282, 8, 288, 116], fill=(66, 44, 36, 255), outline=(18, 12, 18, 255))
    d.rectangle([158, 14, 162, 108], fill=(62, 40, 34, 255))
    d.polygon([(0, 0), (46, 0), (36, 118), (0, 118)], fill=(48, 62, 92, 255), outline=(18, 14, 24, 255))
    d.polygon([(274, 0), (320, 0), (320, 118), (284, 118)], fill=(48, 62, 92, 255), outline=(18, 14, 24, 255))

    # Calm wooden foreground desk occupying bottom strip (y=124..180)
    d.rectangle([0, 124, W, H], fill=(104, 68, 46, 255))
    d.rectangle([0, 124, W, 130], fill=(138, 94, 62, 255))
    d.line([(0, 124), (W, 124)], fill=(22, 14, 18, 255))
    # Subtle wood grain lines
    for gy in [138, 152, 166]:
        d.line([(0, gy), (W, gy)], fill=(86, 56, 38, 255))

    # Chili sauce bottle (saos sambal!) on left of foreground desk
    d.rectangle([42, 102, 54, 138], fill=(204, 36, 42, 255), outline=(22, 12, 16, 255))
    d.rectangle([45, 94, 51, 102], fill=(236, 232, 224, 255), outline=(22, 12, 16, 255))
    d.rectangle([44, 112, 52, 126], fill=(248, 236, 198, 255))
    # Instant noodle seasoning sachet & glass of ice tea on right
    d.rectangle([248, 128, 272, 140], fill=(238, 188, 48, 255), outline=(28, 18, 18, 255))
    d.rectangle([252, 132, 268, 136], fill=(208, 46, 42, 255))
    d.rectangle([278, 108, 298, 140], fill=(184, 112, 52, 255), outline=(24, 18, 24, 255))
    d.rectangle([280, 110, 296, 118], fill=(216, 234, 248, 255))

    # Warm orange rim glow spilling inside from the chaotic window
    draw_dither_glow(img, 160, 74, 110.0, (255, 112, 56), 34)
    return img


# ==============================================================================
# 4. ACT 4 BACKGROUND: SYSTEM AWAKENING HOLOGRAM ROOM (320x180)
# ==============================================================================
def gen_act4_system() -> Image.Image:
    img = Image.new("RGBA", (W, H), (6, 12, 26, 255))
    d = ImageDraw.Draw(img)
    rng = random.Random(404)

    # Deep cyber-fantasy blue-cyan gradient
    for y in range(0, H):
        t = y / float(H)
        r = int(6 + t * 8)
        g = int(14 + math.sin(t * math.pi) * 26)
        b = int(32 + math.sin(t * math.pi) * 44)
        d.line([(0, y), (W, y)], fill=(r, g, b, 255))

    # Perspective neon digital floor grid (y=116..180)
    horizon_y = 116
    for i in range(1, 10):
        fy = horizon_y + int((i * i) * 0.85)
        if fy < H:
            d.line([(0, fy), (W, fy)], fill=(22, 92, 138, 255))
    for vx in range(-120, W + 121, 32):
        d.line([(160, horizon_y), (vx, H)], fill=(18, 76, 118, 255))

    # Vertical glowing data streams / magic circuit pillars in background
    for bx in [22, 54, 96, 148, 214, 268, 298]:
        col = (24, 148, 198, 120) if bx % 4 == 2 else (42, 212, 244, 90)
        for y in range(8, 116, 3):
            if rng.random() < 0.72:
                put_blend(img, bx, y, col)
                put_blend(img, bx + 1, y, col)

    # Silhouetted kos room furniture drenched in dark rim-lit cyan
    d.rectangle([8, 56, 38, 126], fill=(10, 18, 36, 255), outline=(42, 178, 224, 255))  # paper tower silhouette
    d.rectangle([282, 42, 312, 126], fill=(10, 18, 36, 255), outline=(42, 178, 224, 255))

    # Intense central-right cyan hologram glow radiating across room!
    draw_dither_glow(img, 204, 84, 118.0, (48, 218, 255), 110)
    draw_dither_glow(img, 98, 96, 68.0, (66, 168, 255), 74)

    # Geometric arcane tech hex rings around hologram center
    for rad, col in [(62, (48, 186, 232, 140)), (48, (96, 236, 255, 160))]:
        pts = []
        for k in range(6):
            a = math.radians(k * 60 + 15)
            pts.append((int(204 + math.cos(a) * rad), int(84 + math.sin(a) * rad * 0.72)))
        for k in range(6):
            p0 = pts[k]
            p1 = pts[(k + 1) % 6]
            d.line([p0, p1], fill=col)

    # Crisp subtle scanlines across dark corners
    for sy in range(0, H, 4):
        for sx in range(0, W, 2):
            put_blend(img, sx, sy, (0, 20, 40, 28))

    return img


# ==============================================================================
# 5. ACT 5 BACKGROUND: FAJAR EPIK GERBANG KAMPUS TUGURAN UNTIDAR (320x180)
# ==============================================================================
def gen_act5_campus_dawn() -> Image.Image:
    img = Image.new("RGBA", (W, H), (44, 34, 72, 255))
    d = ImageDraw.Draw(img)
    rng = random.Random(505)

    # Golden-hour dawn sky: deep royal indigo top -> rose peach -> radiant sunrise gold
    for y in range(0, 112):
        t = y / 112.0
        if t < 0.45:
            u = t / 0.45
            r = int(42 + u * 116)
            g = int(46 + u * 64)
            b = int(104 + u * 34)
        else:
            u = (t - 0.45) / 0.55
            r = int(158 + u * 96)
            g = int(110 + u * 108)
            b = int(138 - u * 48)
        d.line([(0, y), (W, y)], fill=(r, g, b, 255))

    # Rising golden sun near center-left horizon + heroic stepped sunbeams!
    sun_x, sun_y = 148, 92
    draw_dither_glow(img, sun_x, sun_y, 84.0, (255, 224, 116), 130)
    d.ellipse([sun_x - 16, sun_y - 16, sun_x + 16, sun_y + 16], fill=(255, 246, 184, 255))
    # Stepped diagonal heroic sunbeams
    for ang_deg in [-52, -28, -8, 16, 38]:
        a = math.radians(ang_deg - 90)
        p1 = (sun_x + int(math.cos(a - 0.08) * 140), sun_y + int(math.sin(a - 0.08) * 140))
        p2 = (sun_x + int(math.cos(a + 0.08) * 140), sun_y + int(math.sin(a + 0.08) * 140))
        overlay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        ImageDraw.Draw(overlay).polygon([(sun_x, sun_y), p1, p2], fill=(255, 236, 152, 34))
        img = Image.alpha_composite(img, overlay)
    d = ImageDraw.Draw(img)

    # Distant violet Rift storm clouds looming on upper-right horizon (what's threatening campus!)
    draw_dither_glow(img, 268, 30, 56.0, (176, 56, 188), 96)
    for cx, cy, rx, ry in [(248, 24, 28, 10), (278, 30, 32, 12), (298, 18, 24, 10)]:
        d.ellipse([cx - rx, cy - ry, cx + rx, cy + ry], fill=(68, 32, 92, 255))
    d.polygon([(252, 18), (292, 26), (274, 34), (258, 28)], fill=(232, 86, 178, 255))
    d.line([(260, 22), (284, 28)], fill=(255, 228, 248, 255))

    # Distant Mount Tidar & fluffy multi-puff golden dawn clouds
    d.polygon([(0, 112), (42, 88), (94, 96), (138, 108), (192, 96), (248, 86), (300, 96), (320, 106), (320, 120), (0, 120)], fill=(96, 84, 112, 255))
    for cx, cy, cw in [(46, 36, 26), (104, 24, 22), (186, 42, 24)]:
        d.ellipse([cx - cw, cy - 5, cx + cw, cy + 5], fill=(244, 168, 128, 255))
        d.ellipse([cx - cw + 6, cy - 10, cx + 4, cy + 3], fill=(254, 206, 152, 255))
        d.ellipse([cx - 4, cy - 9, cx + cw - 5, cy + 3], fill=(255, 220, 166, 255))

    # Distant Rektorat UNTIDAR grounded cleanly to horizon y=120 with grand entrance & stairs!
    d.polygon([(126, 84), (167, 68), (208, 84)], fill=(152, 62, 52, 255), outline=(48, 26, 34, 255))
    d.rectangle([134, 84, 200, 120], fill=(226, 212, 188, 255), outline=(56, 38, 42, 255))
    for wx in range(140, 194, 10):
        d.rectangle([wx, 90, wx + 5, 100], fill=(74, 108, 148, 255))
    # Rektorat portico entrance & steps
    d.rectangle([156, 104, 178, 120], fill=(54, 62, 88, 255), outline=(36, 26, 32, 255))
    d.rectangle([152, 117, 182, 120], fill=(196, 186, 168, 255))

    # Lush Campus Tropical Trees flanking the gate with multi-clump foliage
    for tx, ty, tr in [(26, 98, 22), (64, 102, 18), (258, 100, 20), (294, 96, 24)]:
        d.rectangle([tx - 4, ty, tx + 4, 124], fill=(84, 52, 38, 255), outline=(34, 20, 18, 255))
        d.ellipse([tx - tr, ty - tr + 2, tx + tr, ty + 8], fill=(32, 84, 50, 255), outline=(18, 42, 32, 255))
        d.ellipse([tx - tr + 2, ty - tr - 2, tx + 6, ty], fill=(56, 126, 66, 255))
        d.ellipse([tx - 6, ty - tr, tx + tr - 4, ty + 1], fill=(74, 148, 72, 255))
        d.ellipse([tx - tr // 2, ty - tr + 1, tx + tr // 3, ty - 6], fill=(112, 178, 86, 255))

    # Iconic GERBANG KAMPUS TUGURAN UNTIDAR (grand brick + cream pillars + gold arch sign!)
    # Left & Right main pillars
    for px in [98, 218]:
        d.rectangle([px, 76, px + 18, 126], fill=(228, 214, 186, 255), outline=(36, 24, 30, 255))
        d.rectangle([px + 2, 82, px + 16, 122], fill=(166, 78, 56, 255))
        d.rectangle([px - 2, 72, px + 20, 78], fill=(238, 192, 68, 255), outline=(36, 24, 30, 255))
    # Overhead campus archway beam with centered "UNTIDAR" gold emblem sign!
    d.rectangle([94, 62, 240, 76], fill=(38, 62, 118, 255), outline=(24, 20, 34, 255))
    d.rectangle([96, 63, 238, 65], fill=(248, 204, 72, 255))
    d.rectangle([96, 73, 238, 75], fill=(248, 204, 72, 255))
    draw_pixel_text(img, 154, 67, "UNTIDAR", (255, 236, 122, 255), 1, (18, 26, 56, 255))

    # Paved Campus Courtyard & Hero Foreground Road (perspective trapezoid)
    d.rectangle([0, 120, W, H], fill=(54, 106, 58, 255))
    for _ in range(42):
        gx = rng.randint(2, W - 4)
        gy = rng.randint(122, H - 3)
        d.rectangle([gx, gy, gx + 2, gy + 1], fill=(76, 134, 68, 255))
    d.polygon([(114, 120), (220, 120), (274, H), (60, H)], fill=(132, 126, 122, 255), outline=(44, 38, 46, 255))
    # Crisp paving stones & warm morning highlights
    for py in range(124, H, 10):
        t = (py - 120) / float(H - 120)
        xl = int(114 - t * 54)
        xr = int(220 + t * 54)
        d.line([(xl, py), (xr, py)], fill=(104, 98, 98, 255))
    # Golden sunlight strip across central road
    draw_dither_glow(img, 166, 144, 64.0, (255, 224, 134), 56)

    return img


# ==============================================================================
# 6. ACT 1 ANIMATED SPRITESHEET: SLOUCHED MAHASISWA ABADI (4 x 96x96 = 384x96)
# ==============================================================================
def gen_act1_char_sheet() -> Image.Image:
    fw, fh = 96, 96
    sheet = Image.new("RGBA", (fw * 4, fh), (0, 0, 0, 0))
    for fi in range(4):
        frame = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        d = ImageDraw.Draw(frame)
        bob = 1 if fi in (1, 2) else 0

        # Shadow under sitting student
        d.ellipse([18, 74, 74, 88], fill=(14, 10, 22, 150))

        # Crossed legs / cozy shorts
        d.ellipse([22, 66, 68, 84], fill=(46, 58, 92, 255), outline=(18, 14, 24, 255))
        # Rumpled faded oversized white/grey kos t-shirt (slouched torso)
        d.polygon([(28, 44 + bob), (60, 44 + bob), (64, 72 + bob), (24, 72 + bob)], fill=(182, 188, 198, 255), outline=(20, 16, 26, 255))
        d.polygon([(30, 48 + bob), (56, 48 + bob), (58, 68 + bob), (28, 68 + bob)], fill=(214, 218, 226, 255))

        # Arm propping chin lazily on table
        d.rectangle([50, 48 + bob, 60, 68], fill=(238, 194, 158, 255), outline=(24, 16, 22, 255))
        d.rectangle([22, 54 + bob, 32, 68 + bob], fill=(238, 194, 158, 255), outline=(24, 16, 22, 255))

        # Head (messy bedhead hair + pale tired student face)
        hy = 20 + bob
        d.ellipse([29, hy, 59, hy + 28], fill=(242, 198, 164, 255), outline=(22, 16, 24, 255))
        # Messy spiky dark-brown anime hair + ahoge cowlick
        d.polygon([(26, hy + 10), (30, hy - 3), (42, hy - 6), (56, hy - 2), (62, hy + 10), (58, hy + 16), (52, hy + 8), (36, hy + 9), (28, hy + 16)], fill=(42, 30, 38, 255), outline=(18, 12, 20, 255))
        d.line([(44, hy - 6), (48 + (fi % 2), hy - 11)], fill=(42, 30, 38, 255), width=2)

        # Dark eyebags (begadang revisi!)
        d.line([(36, hy + 18), (41, hy + 18)], fill=(154, 124, 146, 255))
        d.line([(48, hy + 18), (53, hy + 18)], fill=(154, 124, 146, 255))

        # Deadpan half-lidded eyes (Frame 2 = full tired blink!)
        if fi == 2:
            d.line([(35, hy + 15), (42, hy + 15)], fill=(22, 16, 24, 255))
            d.line([(47, hy + 15), (54, hy + 15)], fill=(22, 16, 24, 255))
        else:
            d.rectangle([36, hy + 13, 41, hy + 16], fill=(248, 248, 252, 255))
            d.rectangle([48, hy + 13, 53, hy + 16], fill=(248, 248, 252, 255))
            d.rectangle([38, hy + 14, 40, hy + 16], fill=(24, 20, 32, 255))
            d.rectangle([50, hy + 14, 52, hy + 16], fill=(24, 20, 32, 255))
            # Heavy half-closed eyelids
            d.line([(35, hy + 13), (42, hy + 13)], fill=(22, 16, 24, 255))
            d.line([(47, hy + 13), (54, hy + 13)], fill=(22, 16, 24, 255))

        # Flat lifeless mouth (Frame 3 = tiny weary sigh puff!)
        d.line([(42, hy + 22), (48, hy + 22)], fill=(96, 60, 62, 255))
        if fi == 3:
            d.ellipse([54, hy + 20, 60, hy + 25], fill=(228, 236, 248, 190))

        # Rising animated instant-noodle steam curls on right side (x=72..88)
        for si in range(2):
            sx = 72 + si * 9
            for step in range(5):
                sy = 64 - step * 7 - (fi * 2)
                wx = sx + int(math.sin((step + fi) * 1.4) * 3)
                d.rectangle([wx, sy, wx + 2, sy + 3], fill=(252, 248, 236, 175 - step * 26))

        # Tiny buzzing pixel fly orbiting tired head!
        fly_pos = [(16, 18), (22, 12), (28, 16), (20, 22)][fi]
        d.rectangle([fly_pos[0], fly_pos[1], fly_pos[0] + 1, fly_pos[1] + 1], fill=(24, 20, 28, 255))
        d.point((fly_pos[0] - 1, fly_pos[1] - 1), fill=(214, 228, 248, 190))
        d.point((fly_pos[0] + 2, fly_pos[1] - 1), fill=(214, 228, 248, 190))

        # Blinking comedy floating tag ("SMT 14" / "REVISI x99")
        tag_txt = "SMT 14" if fi in (0, 2) else "REVISI"
        tag_bg = (196, 44, 56, 230) if fi in (0, 2) else (44, 34, 62, 230)
        d.rectangle([58, 4, 92, 14], fill=tag_bg, outline=(252, 224, 124, 255))
        draw_pixel_text(frame, 62, 7, tag_txt, (255, 246, 212, 255), 1)

        sheet.paste(frame, (fi * fw, 0))
    return sheet


# ==============================================================================
# 7. ACT 2 ANIMATED SPRITESHEET: RIFT PULSE, LIGHTNING & MONSTERS (4 x 160x120)
# ==============================================================================
def gen_act2_rift_fx_sheet() -> Image.Image:
    fw, fh = 160, 120
    sheet = Image.new("RGBA", (fw * 4, fh), (0, 0, 0, 0))
    for fi in range(4):
        frame = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        d = ImageDraw.Draw(frame)
        pulse = [0, 4, 8, 3][fi]

        # Pulsating dimensional energy halo
        draw_dither_glow(frame, 80, 44, 48.0 + pulse * 2.5, (232, 62, 168), 115)
        d.ellipse([36 - pulse, 24 - pulse // 2, 124 + pulse, 64 + pulse // 2], outline=(246, 108, 218, 210), width=2)
        d.ellipse([50 - pulse // 2, 30, 110 + pulse // 2, 58], outline=(255, 226, 252, 235), width=2)

        # Jagged electric lightning bolts striking down on alternating frames!
        bolts = [
            [(78, 46), (66, 64), (74, 72), (56, 98), (62, 114)],
            [(86, 44), (104, 62), (94, 74), (118, 102), (112, 118)],
            [(64, 42), (48, 66), (58, 76), (38, 108)],
            [(96, 46), (84, 68), (94, 80), (80, 112)],
        ]
        b_pts = bolts[fi]
        d.line(b_pts, fill=(214, 78, 255, 220), width=4)
        d.line(b_pts, fill=(255, 248, 255, 255), width=2)

        # Emerging shadowy Slime & Horned Monster silhouettes dropping out of the portal!
        fall_y = 66 + fi * 7
        # Monster 1 (Slime)
        d.ellipse([38, fall_y, 56, fall_y + 14], fill=(32, 12, 44, 240), outline=(232, 72, 168, 255))
        d.rectangle([43, fall_y + 5, 45, fall_y + 7], fill=(255, 84, 92, 255))
        d.rectangle([49, fall_y + 5, 51, fall_y + 7], fill=(255, 84, 92, 255))
        # Monster 2 (Winged shadow beast)
        fy2 = 58 + ((fi + 2) % 4) * 8
        d.polygon([(112, fy2), (100, fy2 - 8), (104, fy2 + 4), (112, fy2 + 8), (120, fy2 + 4), (124, fy2 - 8)], fill=(26, 10, 38, 245), outline=(238, 76, 152, 255))
        d.point((110, fy2 + 1), fill=(255, 212, 82, 255))
        d.point((114, fy2 + 1), fill=(255, 212, 82, 255))

        sheet.paste(frame, (fi * fw, 0))
    return sheet


# ==============================================================================
# 8. ACT 3 ANIMATED SPRITESHEET: POKER-FACE NOODLE SLURP (4 x 128x96 = 512x96)
# ==============================================================================
def gen_act3_noodle_sheet() -> Image.Image:
    fw, fh = 128, 96
    sheet = Image.new("RGBA", (fw * 4, fh), (0, 0, 0, 0))
    for fi in range(4):
        frame = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        d = ImageDraw.Draw(frame)

        # Background window explosion flashes behind head for peak comedy contrast!
        if fi in (0, 2):
            draw_dither_glow(frame, 18 if fi == 0 else 110, 22, 26.0, (255, 198, 72), 140)
            ex = 18 if fi == 0 else 110
            d.ellipse([ex - 10, 12, ex + 10, 32], fill=(255, 232, 132, 210))
        elif fi == 1:
            d.line([(104, 4), (96, 22), (106, 28), (94, 48)], fill=(238, 124, 255, 220), width=2)

        # Shoulders & casual kos t-shirt
        d.polygon([(26, 62), (98, 62), (106, 95), (18, 95)], fill=(208, 214, 224, 255), outline=(22, 16, 26, 255))
        d.polygon([(52, 62), (72, 62), (66, 70), (58, 70)], fill=(240, 196, 162, 255), outline=(22, 16, 26, 255))

        # Medium close-up head (centered x=62)
        d.ellipse([38, 14, 86, 64], fill=(242, 198, 164, 255), outline=(22, 16, 24, 255))
        # Messy bangs & hair
        d.polygon([(34, 34), (38, 10), (62, 6), (86, 12), (90, 34), (84, 38), (78, 24), (64, 28), (52, 24), (40, 36)], fill=(42, 30, 38, 255), outline=(18, 12, 20, 255))

        # Absolute deadpan poker-face half-lidded eyes (-_-)
        for ex in [48, 68]:
            d.rectangle([ex, 35, ex + 10, 41], fill=(248, 248, 252, 255))
            d.rectangle([ex + 4, 37, ex + 7, 40], fill=(24, 20, 32, 255))
            # Thick deadpan upper lid
            d.rectangle([ex - 1, 33, ex + 11, 36], fill=(24, 18, 28, 255))
            # Dark eyebag
            d.line([(ex + 1, 43), (ex + 9, 43)], fill=(158, 126, 148, 255))

        # Mouth animation: calm -> lifting -> SLURP "o" -> unbothered chew
        if fi == 2:
            d.ellipse([58, 49, 66, 56], fill=(168, 76, 82, 255), outline=(26, 16, 22, 255))
        elif fi == 3:
            d.line([(56, 52), (68, 52)], fill=(96, 56, 60, 255), width=2)
            # Puffed chewing cheek!
            d.ellipse([70, 48, 78, 56], fill=(248, 188, 158, 255))
        else:
            d.line([(57, 52), (67, 52)], fill=(96, 56, 60, 255), width=2)

        # Big Rooster Noodle Bowl in foreground bottom-center!
        draw_rooster_bowl(d, frame, 62, 76, 2)

        # Chopsticks & wavy golden noodle strand moving up-down (slurp cycle!)
        lift_y = [60, 50, 48, 64][fi]
        # Wavy noodles lifted from bowl to mouth
        if fi in (0, 1, 2):
            top_noodle = 52 if fi == 2 else lift_y
            for strand in [-3, 0, 3]:
                pts = []
                for ny in range(top_noodle, 72, 3):
                    nx = 62 + strand + int(math.sin((ny + fi * 4) * 0.5) * 2)
                    pts.append((nx, ny))
                if len(pts) >= 2:
                    d.line(pts, fill=(252, 218, 92, 255), width=2)
                    d.line(pts, fill=(224, 168, 44, 255), width=1)

        # Hand holding wooden chopsticks
        d.line([(86, lift_y + 4), (56, lift_y)], fill=(192, 138, 82, 255), width=2)
        d.line([(86, lift_y + 8), (56, lift_y + 3)], fill=(168, 114, 64, 255), width=2)
        d.ellipse([82, lift_y + 2, 94, lift_y + 13], fill=(242, 198, 164, 255), outline=(22, 16, 24, 255))

        # Tiny slurp steam puff
        d.rectangle([42 + fi * 2, 62 - fi * 3, 45 + fi * 2, 65 - fi * 3], fill=(255, 250, 240, 170))
        sheet.paste(frame, (fi * fw, 0))
    return sheet


# ==============================================================================
# 9. ACT 4 ANIMATED SPRITESHEET: HERO SHOCKED BY SYSTEM (4 x 96x96 = 384x96)
# ==============================================================================
def gen_act4_hero_shock_sheet() -> Image.Image:
    fw, fh = 96, 96
    sheet = Image.new("RGBA", (fw * 4, fh), (0, 0, 0, 0))
    for fi in range(4):
        frame = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        d = ImageDraw.Draw(frame)
        jx = [0, -2, 1, -1][fi]
        jy = [0, -2, 0, -1][fi]

        # Rising cyan awakening aura behind character
        draw_dither_glow(frame, 44 + jx, 54, 38.0 + (fi % 2) * 5, (56, 224, 255), 110)

        # Recoiling torso in kos t-shirt with strong cyan right-side rim light!
        d.polygon([(22 + jx, 54 + jy), (58 + jx, 52 + jy), (62 + jx, 88), (16 + jx, 88)], fill=(176, 194, 214, 255), outline=(16, 22, 38, 255))
        d.line([(57 + jx, 52 + jy), (61 + jx, 87)], fill=(96, 242, 255, 255), width=2)

        # Raised shocked hands
        d.ellipse([10 + jx, 46 + jy, 22 + jx, 58 + jy], fill=(238, 194, 162, 255), outline=(18, 22, 36, 255))
        d.ellipse([60 + jx, 44 + jy, 72 + jx, 56 + jy], fill=(238, 194, 162, 255), outline=(56, 228, 255, 255))

        # Shocked head with bristling spiky anime hair!
        d.ellipse([26 + jx, 18 + jy, 60 + jx, 52 + jy], fill=(244, 200, 168, 255), outline=(18, 20, 34, 255))
        # Right-side cyan rim-light on face
        d.arc([26 + jx, 18 + jy, 60 + jx, 52 + jy], -65, 65, fill=(98, 244, 255, 255), width=2)
        # Spiky hair standing straight up in shock!
        sp = 3 if fi in (1, 3) else 0
        hair_pts = [
            (22 + jx, 34 + jy), (18 + jx, 22 + jy - sp), (28 + jx, 20 + jy),
            (26 + jx, 8 + jy - sp), (38 + jx, 14 + jy), (44 + jx, 4 + jy - sp),
            (52 + jx, 14 + jy), (64 + jx, 10 + jy - sp), (60 + jx, 24 + jy),
            (65 + jx, 30 + jy), (56 + jx, 32 + jy), (44 + jx, 24 + jy), (30 + jx, 28 + jy)
        ]
        d.polygon(hair_pts, fill=(38, 28, 42, 255), outline=(18, 20, 34, 255))

        # Huge wide-open saucer eyes with tiny pinprick pupils + cyan glint!
        for ex in [34 + jx, 48 + jx]:
            d.ellipse([ex, 28 + jy, ex + 9, 38 + jy], fill=(255, 255, 255, 255), outline=(22, 22, 36, 255))
            d.rectangle([ex + 4, 32 + jy, ex + 5, 34 + jy], fill=(18, 24, 42, 255))
            d.point((ex + 6, 31 + jy), fill=(72, 236, 255, 255))

        # Wide-open shocked jaw!
        mw = 10 if fi in (1, 2) else 8
        d.ellipse([44 - mw // 2 + jx, 41 + jy, 44 + mw // 2 + jx, 50 + jy], fill=(168, 52, 68, 255), outline=(24, 18, 30, 255))
        d.rectangle([41 + jx, 42 + jy, 47 + jx, 43 + jy], fill=(255, 255, 255, 255))

        # Floating dropped instant noodle bowl & spinning chopsticks on right!
        bowl_y = 64 - [0, 8, 5, 2][fi]
        draw_rooster_bowl(d, frame, 76, bowl_y, 1)
        # Spinning chopsticks
        ang = fi * 0.7
        cx_c, cy_c = 78, bowl_y - 14
        dx_c = int(math.cos(ang) * 10)
        dy_c = int(math.sin(ang) * 10)
        d.line([(cx_c - dx_c, cy_c - dy_c), (cx_c + dx_c, cy_c + dy_c)], fill=(208, 152, 92, 255), width=2)

        # Comic shock exclamation lines ("!")
        if fi in (0, 2):
            d.line([(10, 14), (18, 20)], fill=(255, 238, 118, 255), width=2)
            d.line([(16, 8), (22, 16)], fill=(96, 242, 255, 255), width=2)
        else:
            d.line([(8, 18), (18, 22)], fill=(96, 242, 255, 255), width=2)
            d.line([(18, 6), (24, 15)], fill=(255, 238, 118, 255), width=2)

        sheet.paste(frame, (fi * fw, 0))
    return sheet


# ==============================================================================
# 10. ACT 5 ANIMATED SPRITESHEET: HERO ALMAMATER CAPE BILLOW (4 x 112x112)
# ==============================================================================
def gen_act5_hero_cape_sheet() -> Image.Image:
    fw, fh = 112, 112
    sheet = Image.new("RGBA", (fw * 4, fh), (0, 0, 0, 0))
    for fi in range(4):
        frame = Image.new("RGBA", (fw, fh), (0, 0, 0, 0))
        d = ImageDraw.Draw(frame)

        # Ground hero shadow
        d.ellipse([30, 98, 78, 108], fill=(22, 20, 32, 145))

        # Subtle rising gold-cyan System aura behind hero!
        draw_dither_glow(frame, 56, 62, 34.0 + (fi % 2) * 4, (112, 234, 255), 62)
        draw_dither_glow(frame, 76, 68, 18.0 + (fi % 2) * 3, (96, 242, 255), 115)

        # Sturdy boots & dark jeans standing heroically facing the campus gate
        d.rectangle([42, 74, 52, 102], fill=(38, 48, 76, 255), outline=(18, 16, 26, 255))
        d.rectangle([58, 74, 68, 102], fill=(38, 48, 76, 255), outline=(18, 16, 26, 255))
        d.rectangle([40, 98, 53, 105], fill=(64, 42, 34, 255), outline=(18, 14, 22, 255))
        d.rectangle([57, 98, 70, 105], fill=(64, 42, 34, 255), outline=(18, 14, 22, 255))

        # Iconic YELLOW-GOLD UNTIDAR ALMAMATER JACKET billowing dramatically right-to-left!
        w1 = [0, 5, 9, 4][fi]
        w2 = [4, 9, 4, 0][fi]
        coat_pts = [
            (38, 40), (72, 40),
            (76, 68),
            (74 - w2 // 2, 86),
            (58 - w1 // 2, 82),
            (40 - w1, 88),
            (22 - w1, 78 + (fi % 2) * 2),
            (32 - w2 // 2, 58),
        ]
        d.polygon(coat_pts, fill=(238, 188, 42, 255), outline=(36, 24, 18, 255))
        # Sunny golden highlight & warm ochre shadow folds on almamater
        d.polygon([(40, 42), (70, 42), (72, 56), (38, 56)], fill=(252, 214, 78, 255))
        d.polygon([(46 - w1 // 2, 62), (62, 62), (58 - w1 // 2, 80), (42 - w1, 84)], fill=(204, 148, 28, 255))
        # Dark navy UNTIDAR collar & subtle crest mark on back
        d.polygon([(44, 38), (66, 38), (62, 45), (48, 45)], fill=(28, 46, 92, 255), outline=(18, 16, 26, 255))
        d.ellipse([51, 50, 59, 58], fill=(38, 62, 118, 255), outline=(255, 236, 134, 255))

        # Right clenched hand glowing with System blue-gold energy!
        d.rectangle([70, 46, 78, 66], fill=(238, 188, 42, 255), outline=(36, 24, 18, 255))
        d.ellipse([71, 64, 81, 74], fill=(242, 198, 164, 255), outline=(56, 234, 255, 255))
        # Sparkle rays on hand
        d.line([(76, 60 - (fi % 2) * 2), (76, 78 + (fi % 2) * 2)], fill=(142, 248, 255, 220), width=1)
        d.line([(68, 69), (84, 69)], fill=(255, 244, 158, 220), width=1)

        # Determined hero head (back-three-quarter view) with wind-swept fluttering hair!
        d.ellipse([43, 18, 67, 40], fill=(42, 30, 38, 255), outline=(18, 12, 22, 255))
        # Golden dawn rim-light on upper-left hair edge
        d.arc([43, 18, 67, 40], 170, 285, fill=(255, 226, 122, 255), width=2)
        # Wind-blown hair strands streaming left
        sw = [0, 3, 5, 2][fi]
        d.polygon([(44, 24), (32 - sw, 22 + (fi % 2)), (36 - sw // 2, 29), (44, 31)], fill=(42, 30, 38, 255))
        d.polygon([(46, 19), (36 - sw, 15), (42, 22)], fill=(56, 40, 52, 255))

        # Floating golden-cyan System motes rising around hero
        mote_coords = [
            (24, 68 - fi * 8), (84, 52 - fi * 6), (34, 38 - fi * 5), (78, 86 - fi * 7)
        ]
        for idx, (mx, my) in enumerate(mote_coords):
            mcol = (118, 244, 255, 230) if idx % 2 == 0 else (255, 232, 118, 230)
            d.rectangle([mx, my, mx + 2, my + 2], fill=mcol)

        sheet.paste(frame, (fi * fw, 0))
    return sheet


# ==============================================================================
# 11. BONUS 9-SLICE HOLOGRAM SYSTEM FRAME (64x64)
# ==============================================================================
def gen_system_frame() -> Image.Image:
    sz = 64
    img = Image.new("RGBA", (sz, sz), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)

    # Translucent deep holographic blue body
    d.rectangle([3, 3, sz - 4, sz - 4], fill=(8, 22, 46, 224))
    # Subtle horizontal scanlines inside panel
    for sy in range(5, sz - 5, 3):
        d.line([(5, sy), (sz - 6, sy)], fill=(18, 52, 92, 160))

    # Crisp neon cyan outer border + inner fine border
    d.rectangle([2, 2, sz - 3, sz - 3], outline=(46, 212, 252, 255))
    d.rectangle([4, 4, sz - 5, sz - 5], outline=(24, 128, 178, 220))

    # Bright glowing white-cyan tech corner brackets
    c_hi = (206, 252, 255, 255)
    c_glow = (78, 236, 255, 255)
    # Top-left
    d.line([(1, 1), (11, 1)], fill=c_hi, width=2)
    d.line([(1, 1), (1, 11)], fill=c_hi, width=2)
    d.rectangle([3, 3, 5, 5], fill=c_glow)
    # Top-right
    d.line([(sz - 12, 1), (sz - 2, 1)], fill=c_hi, width=2)
    d.line([(sz - 2, 1), (sz - 2, 11)], fill=c_hi, width=2)
    d.rectangle([sz - 6, 3, sz - 4, 5], fill=c_glow)
    # Bottom-left
    d.line([(1, sz - 12), (1, sz - 2)], fill=c_hi, width=2)
    d.line([(1, sz - 2), (11, sz - 2)], fill=c_hi, width=2)
    d.rectangle([3, sz - 6, 5, sz - 4], fill=c_glow)
    # Bottom-right
    d.line([(sz - 2, sz - 12), (sz - 2, sz - 2)], fill=c_hi, width=2)
    d.line([(sz - 12, sz - 2), (sz - 2, sz - 2)], fill=c_hi, width=2)
    d.rectangle([sz - 6, sz - 6, sz - 4, sz - 4], fill=c_glow)

    return img


def main() -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    outputs = [
        ("intro_act1_kos.png", gen_act1_kos()),
        ("intro_act2_rift.png", gen_act2_rift()),
        ("intro_act3_deadpan.png", gen_act3_deadpan()),
        ("intro_act4_system.png", gen_act4_system()),
        ("intro_act5_campus_dawn.png", gen_act5_campus_dawn()),
        ("intro_act1_char_sheet.png", gen_act1_char_sheet()),
        ("intro_act2_rift_fx_sheet.png", gen_act2_rift_fx_sheet()),
        ("intro_act3_noodle_sheet.png", gen_act3_noodle_sheet()),
        ("intro_act4_hero_shock_sheet.png", gen_act4_hero_shock_sheet()),
        ("intro_act5_hero_cape_sheet.png", gen_act5_hero_cape_sheet()),
        ("intro_system_frame.png", gen_system_frame()),
    ]
    for fname, im in outputs:
        path = os.path.join(OUT_DIR, fname)
        im.save(path, format="PNG")
        print(f"[IntroAssets] Generated {path} ({im.width}x{im.height})")
    print(f"[IntroAssets] Done! {len(outputs)} crisp pixel-art intro assets ready.")


if __name__ == "__main__":
    main()
