#!/usr/bin/env python3
"""
generate_interior_exit_asset.py
Generates a pixel-crisp 48x32 top-down RPG interior southern exit doorway sprite:
- Recessed wall breach with masonry/wooden jamb caps on left & right (8px each)
- Woven threshold mat + soft warm daylight glow spilling inward onto room floor
- Recessed step-down open doorway leading to bright exterior light at bottom edge
"""

import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT_PATH = os.path.join(ROOT, "assets", "objects", "interior_exit.png")


def build_interior_exit() -> Image.Image:
    w, h = 48, 32
    img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    px = img.load()

    def set_px(x: int, y: int, col: tuple[int, int, int, int]) -> None:
        if 0 <= x < w and 0 <= y < h:
            px[x, y] = col

    def blend_px(x: int, y: int, col: tuple[int, int, int, int]) -> None:
        if not (0 <= x < w and 0 <= y < h):
            return
        br, bg, bb, ba = px[x, y]
        sr, sg, sb, sa = col
        if ba == 0:
            px[x, y] = col
            return
        a = sa / 255.0
        oa = ba / 255.0
        out_a = a + oa * (1.0 - a)
        if out_a <= 0:
            return
        r = int((sr * a + br * oa * (1.0 - a)) / out_a)
        g = int((sg * a + bg * oa * (1.0 - a)) / out_a)
        b = int((sb * a + bb * oa * (1.0 - a)) / out_a)
        px[x, y] = (r, g, b, int(out_a * 255))

    # 1. Soft warm exterior daylight trapezoid spilling inward onto the room floor (y = 0..14)
    for y in range(0, 15):
        t = y / 14.0  # 0 at top (faintest), 1 near doorway threshold (brightest)
        spread = int((1.0 - t) * 5)
        x0 = max(4, 10 - spread)
        x1 = min(43, 37 + spread)
        for x in range(x0, x1 + 1):
            edge_dist = min(x - x0, x1 - x)
            edge_fade = min(1.0, (edge_dist + 1) / 4.0)
            alpha = int((22 + 95 * (t ** 1.35)) * edge_fade)
            blend_px(x, y, (255, 244, 194, alpha))

    # 2. Woven welcome mat / interior floor threshold (x = 11..36, y = 7..14)
    mat_border = (62, 42, 30, 240)
    mat_outer = (156, 78, 52, 245)
    mat_inner = (188, 114, 68, 248)
    mat_weave = (168, 96, 56, 245)
    mat_trim = (232, 198, 116, 250)

    for y in range(7, 15):
        for x in range(11, 37):
            if y == 7 or y == 14 or x == 11 or x == 36:
                set_px(x, y, mat_border)
            elif y == 8 or y == 13 or x == 12 or x == 35:
                set_px(x, y, mat_outer)
            elif (y == 9 or y == 12) and (x % 3 == 0):
                set_px(x, y, mat_trim)
            else:
                set_px(x, y, mat_weave if (x + y) % 2 == 0 else mat_inner)

    # Subtle shadow line above mat top
    for x in range(12, 36):
        blend_px(x, 6, (20, 14, 10, 68))

    # 3. Recessed wall opening (x = 9..38, y = 15..31)
    # Stone/wood threshold sill at y = 15..17
    sill_hi = (224, 214, 192, 255)
    sill_mid = (182, 170, 148, 255)
    sill_shd = (118, 108, 94, 255)
    for x in range(9, 39):
        set_px(x, 15, sill_hi if x % 8 != 0 else sill_mid)
        set_px(x, 16, sill_mid if x % 8 != 0 else sill_shd)
        set_px(x, 17, sill_shd)

    # Open recessed exit passage stepping outward into warm daylight (x = 10..37, y = 18..31)
    for y in range(18, 32):
        t = (y - 18) / 13.0  # 0 at inner shadow -> 1 at bright open exterior edge
        for x in range(10, 38):
            # Base recessed floor gradient transitioning from shadowed doorway to luminous exit
            r = int(84 + 168 * (t ** 0.85))
            g = int(80 + 166 * (t ** 0.85))
            b = int(76 + 132 * (t ** 0.90))
            # Subtle tile/plank vertical seams inside threshold
            if x in (17, 24, 31) and y < 27:
                r = max(0, r - 18)
                g = max(0, g - 18)
                b = max(0, b - 16)
            # Subtle horizontal step line at y = 22
            if y == 22:
                r = max(0, r - 24)
                g = max(0, g - 24)
                b = max(0, b - 20)
            elif y == 23:
                r = min(255, r + 14)
                g = min(255, g + 12)
                b = min(255, b + 8)
            # Inner jamb cast shadows on left & right 2px
            if x in (10, 37):
                r = int(r * 0.56)
                g = int(g * 0.56)
                b = int(b * 0.60)
            elif x in (11, 36):
                r = int(r * 0.78)
                g = int(g * 0.78)
                b = int(b * 0.82)
            # Top overhang contact shadow right under sill (y = 18..19)
            if y == 18:
                r = int(r * 0.52)
                g = int(g * 0.50)
                b = int(b * 0.54)
            elif y == 19:
                r = int(r * 0.74)
                g = int(g * 0.73)
                b = int(b * 0.76)

            # Soft bright daylight glow fade at very bottom 2 rows so it blends into any backdrop
            alpha = 255
            if y == 30:
                alpha = 235
            elif y == 31:
                alpha = 185
            set_px(x, y, (min(255, r), min(255, g), min(255, b), alpha))

    # 4. Left & Right Doorway Wall Jamb Caps (x = 0..9 and x = 38..47, y = 14..31)
    outline = (28, 30, 42, 255)
    stone_hi = (158, 164, 180, 255)
    stone_mid = (114, 120, 138, 255)
    stone_dark = (74, 78, 96, 255)
    trim_wood_hi = (176, 126, 76, 255)
    trim_wood_mid = (132, 88, 52, 255)
    trim_wood_dark = (82, 52, 32, 255)

    for side in ("left", "right"):
        for y in range(14, 32):
            for i in range(10):
                x = i if side == "left" else (47 - i)
                # Outer fade column i == 0 blends cleanly into adjacent wall tile
                if i == 0:
                    if y in (14, 31):
                        set_px(x, y, (28, 30, 42, 160))
                    elif y == 15:
                        set_px(x, y, (158, 164, 180, 180))
                    else:
                        set_px(x, y, (114, 120, 138, 180))
                    continue

                # Inner wooden door jamb trim (i = 7..9)
                if i == 9:
                    set_px(x, y, outline)
                elif i == 8:
                    if y == 14 or y == 31:
                        set_px(x, y, outline)
                    elif y in (15, 16):
                        set_px(x, y, trim_wood_hi)
                    else:
                        set_px(x, y, trim_wood_mid if y % 4 != 0 else trim_wood_dark)
                elif i == 7:
                    if y == 14 or y == 31:
                        set_px(x, y, outline)
                    else:
                        set_px(x, y, trim_wood_dark)
                else:
                    # Stone wall jamb block (i = 1..6)
                    if y == 14 or y == 31:
                        set_px(x, y, outline)
                    elif y == 15:
                        set_px(x, y, stone_hi)
                    elif y == 16 or (y == 23 and i > 1):
                        set_px(x, y, stone_mid if y == 16 else stone_dark)
                    elif y >= 28:
                        set_px(x, y, stone_dark)
                    else:
                        # Masonry brick joint detail
                        if (y == 22 and i in (3, 4)) or (y == 27 and i in (2, 5)):
                            set_px(x, y, stone_dark)
                        elif y < 22:
                            set_px(x, y, stone_mid)
                        else:
                            set_px(x, y, (96, 102, 120, 255))

    return img


def main() -> None:
    os.makedirs(os.path.dirname(OUT_PATH), exist_ok=True)
    img = build_interior_exit()
    img.save(OUT_PATH)
    print(f"[InteriorExit] Saved {OUT_PATH} ({img.width}x{img.height})")


if __name__ == "__main__":
    main()
