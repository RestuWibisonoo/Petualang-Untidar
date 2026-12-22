#!/usr/bin/env python3
"""
generate_world25d_assets.py
Deterministic pixel-art texture generator (Eastward x Ragnarok Online Classic 2002 palette)
for Wave 19 Hybrid 2.5D HD-2D World Stage (38 crisp NEAREST textures in assets/world3d/).
"""
from __future__ import annotations
import math
import os
import random
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT_DIR = os.path.join(ROOT, "assets", "world3d")
os.makedirs(OUT_DIR, exist_ok=True)

T = (0, 0, 0, 0)
OUT = (22, 24, 34, 255)


def save_tex(img: Image.Image, name: str) -> None:
    img.save(os.path.join(OUT_DIR, name), "PNG")


def fill_pixel_noise(im: Image.Image, palette: list[tuple[int, int, int, int]], seed: int, weights: list[float] | None = None) -> None:
    rng = random.Random(seed)
    px = im.load()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            if weights:
                r = rng.random()
                acc = 0.0
                col = palette[0]
                for c, wt in zip(palette, weights):
                    acc += wt
                    if r <= acc:
                        col = c
                        break
                px[x, y] = col
            else:
                px[x, y] = rng.choice(palette)


def draw_blade_tufts(im: Image.Image, count: int, colors: list[tuple[int, int, int, int]], seed: int) -> None:
    rng = random.Random(seed)
    d = ImageDraw.Draw(im)
    w, h = im.size
    for _ in range(count):
        x = rng.randint(1, w - 3)
        y = rng.randint(2, h - 2)
        c = rng.choice(colors)
        d.point((x, y), fill=c)
        d.point((x, y - 1), fill=c)
        if rng.random() < 0.55:
            d.point((x + 1, y - 1), fill=c)
        if rng.random() < 0.35:
            d.point((x - 1, y - 2), fill=c)


# ==============================================================================
# 1. TERRAIN & NATURE TEXTURES (64x64 seamless crisp pixel art)
# ==============================================================================
def gen_grass_lush() -> Image.Image:
    im = Image.new("RGBA", (64, 64))
    pal = [(74, 146, 62, 255), (84, 158, 68, 255), (66, 134, 56, 255), (96, 172, 74, 255)]
    fill_pixel_noise(im, pal, 1901, [0.42, 0.30, 0.18, 0.10])
    draw_blade_tufts(im, 65, [(118, 192, 86, 255), (56, 118, 48, 255), (138, 206, 98, 255)], 1902)
    # Tiny clover & wildflower specks
    rng = random.Random(1903)
    d = ImageDraw.Draw(im)
    for _ in range(8):
        fx, fy = rng.randint(3, 60), rng.randint(3, 60)
        fc = rng.choice([(252, 232, 118, 255), (255, 248, 236, 255), (244, 168, 194, 255)])
        d.point((fx, fy), fill=fc)
        d.point((fx + 1, fy), fill=fc)
    return im


def gen_grass_meadow() -> Image.Image:
    im = Image.new("RGBA", (64, 64))
    pal = [(104, 166, 66, 255), (118, 178, 72, 255), (92, 152, 58, 255), (134, 192, 82, 255)]
    fill_pixel_noise(im, pal, 1904, [0.40, 0.32, 0.16, 0.12])
    draw_blade_tufts(im, 72, [(154, 212, 96, 255), (80, 136, 52, 255), (176, 224, 110, 255)], 1905)
    rng = random.Random(1906)
    d = ImageDraw.Draw(im)
    for _ in range(14):
        fx, fy = rng.randint(2, 61), rng.randint(2, 61)
        fc = rng.choice([(255, 228, 96, 255), (255, 246, 238, 255), (156, 206, 255, 255), (255, 162, 188, 255)])
        d.rectangle([fx, fy, fx + 1, fy + 1], fill=fc)
    return im


def gen_campus_field() -> Image.Image:
    im = Image.new("RGBA", (64, 64))
    px = im.load()
    rng = random.Random(1907)
    for y in range(64):
        stripe = (y // 16) % 2 == 0
        for x in range(64):
            base = (82, 164, 72) if stripe else (72, 148, 64)
            j = rng.randint(-6, 6)
            px[x, y] = (max(0, min(255, base[0] + j)), max(0, min(255, base[1] + j)), max(0, min(255, base[2] + j)), 255)
    d = ImageDraw.Draw(im)
    # Subtle chalk lawn accent lines
    d.line([(0, 0), (63, 0)], fill=(232, 244, 224, 255))
    d.line([(0, 1), (63, 1)], fill=(116, 188, 102, 255))
    draw_blade_tufts(im, 34, [(106, 186, 88, 255), (60, 128, 54, 255)], 1908)
    return im


def gen_campus_plaza() -> Image.Image:
    im = Image.new("RGBA", (64, 64), (194, 182, 158, 255))
    d = ImageDraw.Draw(im)
    rng = random.Random(1909)
    grout = (146, 134, 114, 255)
    hi = (224, 214, 192, 255)
    for row in range(4):
        for col in range(4):
            ox = col * 16 + (8 if row % 2 == 1 else 0)
            oy = row * 16
            shade = rng.choice([(198, 186, 162, 255), (188, 176, 152, 255), (206, 194, 170, 255), (182, 170, 148, 255)])
            for wrap in (0, -64):
                x0 = ox + wrap
                if x0 + 15 >= 0 and x0 < 64:
                    d.rectangle([x0, oy, x0 + 15, oy + 15], fill=shade, outline=grout)
                    d.line([(x0 + 1, oy + 1), (x0 + 14, oy + 1)], fill=hi)
                    d.point((x0 + rng.randint(3, 12), oy + rng.randint(4, 12)), fill=grout)
    return im


def gen_campus_road() -> Image.Image:
    im = Image.new("RGBA", (64, 64))
    pal = [(96, 100, 112, 255), (88, 92, 104, 255), (104, 108, 120, 255), (78, 82, 94, 255)]
    fill_pixel_noise(im, pal, 1910, [0.44, 0.30, 0.16, 0.10])
    d = ImageDraw.Draw(im)
    # Subtle warm curb paving edge & dashed line hint
    d.line([(0, 2), (63, 2)], fill=(138, 136, 132, 255))
    d.line([(0, 61), (63, 61)], fill=(138, 136, 132, 255))
    for sx in (6, 38):
        d.rectangle([sx, 31, sx + 14, 32], fill=(224, 210, 156, 255))
    return im


def gen_dirt_trail() -> Image.Image:
    im = Image.new("RGBA", (64, 64))
    pal = [(178, 138, 92, 255), (166, 126, 82, 255), (190, 152, 104, 255), (150, 112, 72, 255)]
    fill_pixel_noise(im, pal, 1911, [0.40, 0.30, 0.18, 0.12])
    rng = random.Random(1912)
    d = ImageDraw.Draw(im)
    for _ in range(28):
        px, py = rng.randint(1, 62), rng.randint(1, 62)
        c = rng.choice([(132, 98, 62, 255), (210, 178, 132, 255), (120, 154, 84, 255)])
        d.rectangle([px, py, px + 1, py], fill=c)
    return im


def gen_forest_moss() -> Image.Image:
    im = Image.new("RGBA", (64, 64))
    pal = [(54, 104, 64, 255), (62, 114, 70, 255), (46, 92, 56, 255), (76, 126, 76, 255)]
    fill_pixel_noise(im, pal, 1913, [0.42, 0.28, 0.20, 0.10])
    draw_blade_tufts(im, 42, [(88, 144, 86, 255), (40, 78, 48, 255)], 1914)
    rng = random.Random(1915)
    d = ImageDraw.Draw(im)
    for _ in range(18):
        lx, ly = rng.randint(2, 61), rng.randint(2, 61)
        lc = rng.choice([(188, 122, 58, 255), (214, 156, 74, 255), (156, 92, 48, 255)])
        d.rectangle([lx, ly, lx + 1, ly + 1], fill=lc)
    return im


def gen_desert_sand() -> Image.Image:
    im = Image.new("RGBA", (64, 64))
    px = im.load()
    rng = random.Random(1916)
    for y in range(64):
        for x in range(64):
            wave = math.sin((x * 0.20) + math.sin(y * 0.20) * 1.4)
            if wave > 0.45:
                base = (234, 200, 126)
            elif wave < -0.45:
                base = (206, 166, 96)
            else:
                base = (222, 184, 112)
            j = rng.randint(-5, 5)
            px[x, y] = (max(0, min(255, base[0] + j)), max(0, min(255, base[1] + j)), max(0, min(255, base[2] + j)), 255)
    return im


def gen_ruin_stone() -> Image.Image:
    im = Image.new("RGBA", (64, 64), (186, 160, 116, 255))
    d = ImageDraw.Draw(im)
    rng = random.Random(1917)
    for r in range(4):
        for c in range(2):
            ox = c * 32 + (16 if r % 2 == 1 else 0)
            oy = r * 16
            col = rng.choice([(192, 166, 120, 255), (178, 152, 108, 255), (202, 176, 128, 255)])
            for wrap in (0, -64):
                x0 = ox + wrap
                if x0 + 31 >= 0 and x0 < 64:
                    d.rectangle([x0, oy, x0 + 31, oy + 15], fill=col, outline=(128, 106, 72, 255))
                    d.line([(x0 + 1, oy + 1), (x0 + 30, oy + 1)], fill=(224, 200, 150, 255))
    return im


def gen_water_surface() -> Image.Image:
    im = Image.new("RGBA", (64, 64))
    px = im.load()
    for y in range(64):
        for x in range(64):
            w1 = math.sin((x + y * 0.5) * 0.2945)
            w2 = math.cos((x * 0.5 - y) * 0.2945)
            v = (w1 + w2) * 0.5
            if v > 0.58:
                px[x, y] = (146, 224, 246, 232)
            elif v > 0.15:
                px[x, y] = (72, 174, 218, 224)
            elif v > -0.35:
                px[x, y] = (52, 148, 198, 224)
            else:
                px[x, y] = (40, 122, 174, 228)
    return im


def gen_water_foam() -> Image.Image:
    im = Image.new("RGBA", (64, 64), (56, 156, 206, 226))
    d = ImageDraw.Draw(im)
    for y in range(0, 64, 8):
        for x in range(0, 64, 16):
            ox = x + (8 if (y // 8) % 2 == 1 else 0)
            d.line([(ox % 64, y), ((ox + 7) % 64, y)], fill=(214, 246, 255, 240))
            d.line([((ox + 2) % 64, y + 1), ((ox + 6) % 64, y + 1)], fill=(156, 228, 248, 236))
    return im


def gen_cliff_texture(base_cols: list[tuple[int, int, int, int]], cap_col: tuple[int, int, int, int], seed: int) -> Image.Image:
    im = Image.new("RGBA", (64, 64))
    fill_pixel_noise(im, base_cols, seed)
    d = ImageDraw.Draw(im)
    rng = random.Random(seed + 11)
    # Stratified rock bands + vertical cracks
    for y in range(8, 64, 10):
        c_dark = (max(0, base_cols[0][0] - 26), max(0, base_cols[0][1] - 24), max(0, base_cols[0][2] - 22), 255)
        c_hi = (min(255, base_cols[0][0] + 24), min(255, base_cols[0][1] + 22), min(255, base_cols[0][2] + 18), 255)
        d.line([(0, y), (63, y)], fill=c_dark)
        d.line([(0, y + 1), (63, y + 1)], fill=c_hi)
    for _ in range(8):
        cx = rng.randint(4, 59)
        cy0 = rng.randint(6, 24)
        cy1 = min(62, cy0 + rng.randint(12, 30))
        d.line([(cx, cy0), (cx + rng.randint(-2, 2), cy1)], fill=(44, 40, 42, 255))
    # Top grass/moss/sandstone lip overhang
    for x in range(64):
        depth = 5 + int(2.2 * math.sin(x * 0.35))
        d.line([(x, 0), (x, depth)], fill=cap_col)
        d.point((x, depth + 1), fill=(46, 42, 44, 255))
    return im


def gen_wood_bridge() -> Image.Image:
    im = Image.new("RGBA", (64, 64), (138, 94, 54, 255))
    d = ImageDraw.Draw(im)
    rng = random.Random(1920)
    for y in range(0, 64, 8):
        shade = rng.choice([(148, 102, 58, 255), (136, 92, 52, 255), (156, 110, 64, 255)])
        d.rectangle([0, y, 63, y + 7], fill=shade)
        d.line([(0, y), (63, y)], fill=(176, 130, 82, 255))
        d.line([(0, y + 7), (63, y + 7)], fill=(86, 56, 30, 255))
        # Iron nails
        for nx in (5, 58):
            d.rectangle([nx, y + 3, nx + 1, y + 4], fill=(64, 60, 66, 255))
    return im


def gen_dungeon_floor() -> Image.Image:
    im = Image.new("RGBA", (64, 64), (70, 74, 92, 255))
    d = ImageDraw.Draw(im)
    rng = random.Random(1921)
    for r in range(4):
        for c in range(4):
            ox, oy = c * 16, r * 16
            col = rng.choice([(76, 80, 100, 255), (68, 72, 90, 255), (82, 86, 108, 255)])
            d.rectangle([ox, oy, ox + 15, oy + 15], fill=col, outline=(46, 48, 64, 255))
            d.line([(ox + 1, oy + 1), (ox + 14, oy + 1)], fill=(98, 104, 128, 255))
    return im


def gen_dungeon_wall() -> Image.Image:
    im = Image.new("RGBA", (64, 64), (56, 60, 78, 255))
    d = ImageDraw.Draw(im)
    rng = random.Random(1922)
    for r in range(4):
        for c in range(2):
            ox = c * 32 + (16 if r % 2 == 1 else 0)
            oy = r * 16
            col = rng.choice([(64, 68, 88, 255), (54, 58, 76, 255), (72, 76, 98, 255)])
            for wrap in (0, -64):
                x0 = ox + wrap
                if x0 + 31 >= 0 and x0 < 64:
                    d.rectangle([x0, oy, x0 + 31, oy + 15], fill=col, outline=(36, 38, 52, 255))
                    d.line([(x0 + 1, oy + 1), (x0 + 30, oy + 1)], fill=(92, 98, 124, 255))
    return im


def gen_tower_marble() -> Image.Image:
    im = Image.new("RGBA", (64, 64), (212, 218, 236, 255))
    d = ImageDraw.Draw(im)
    for r in range(2):
        for c in range(2):
            ox, oy = c * 32, r * 32
            d.rectangle([ox, oy, ox + 31, oy + 31], fill=(214, 220, 238, 255), outline=(168, 176, 204, 255))
            d.rectangle([ox + 3, oy + 3, ox + 28, oy + 28], outline=(238, 200, 82, 255))
            d.line([(ox + 5, oy + 5), (ox + 26, oy + 26)], fill=(236, 240, 250, 255))
    return im


# ==============================================================================
# 2. 3D BUILDING & ROOF TEXTURES (64x64)
# ==============================================================================
def gen_building_wall(wall_col: tuple, trim_col: tuple, win_col: tuple, frame_col: tuple, seed: int) -> Image.Image:
    im = Image.new("RGBA", (64, 64), wall_col)
    d = ImageDraw.Draw(im)
    rng = random.Random(seed)
    # Subtle plaster/brick micro-texture
    for _ in range(90):
        px, py = rng.randint(0, 63), rng.randint(6, 56)
        d.point((px, py), fill=(max(0, wall_col[0] - 10), max(0, wall_col[1] - 10), max(0, wall_col[2] - 10), 255))
    # Upper cornice & lower plinth
    d.rectangle([0, 0, 63, 6], fill=trim_col)
    d.line([(0, 6), (63, 6)], fill=frame_col)
    d.rectangle([0, 56, 63, 63], fill=trim_col)
    d.line([(0, 56), (63, 56)], fill=frame_col)
    # Two rows of crisp framed windows
    for wy in (14, 36):
        for wx in (9, 37):
            d.rectangle([wx, wy, wx + 17, wy + 13], fill=frame_col)
            d.rectangle([wx + 2, wy + 2, wx + 15, wy + 11], fill=win_col)
            d.line([(wx + 8, wy + 2), (wx + 8, wy + 11)], fill=frame_col)
            d.line([(wx + 2, wy + 6), (wx + 15, wy + 6)], fill=frame_col)
            # Warm highlight reflection
            d.line([(wx + 3, wy + 3), (wx + 6, wy + 3)], fill=(255, 252, 236, 255))
            d.rectangle([wx - 1, wy + 13, wx + 18, wy + 14], fill=trim_col)
    return im


def gen_roof_terracotta() -> Image.Image:
    im = Image.new("RGBA", (64, 64), (186, 84, 52, 255))
    d = ImageDraw.Draw(im)
    for y in range(0, 64, 8):
        for x in range(0, 64, 8):
            ox = x + (4 if (y // 8) % 2 == 1 else 0)
            for wrap in (0, -64):
                x0 = ox + wrap
                if x0 + 7 >= 0 and x0 < 64:
                    d.rectangle([x0, y, x0 + 7, y + 7], fill=(192, 88, 54, 255), outline=(128, 52, 32, 255))
                    d.line([(x0 + 1, y + 1), (x0 + 6, y + 1)], fill=(224, 122, 78, 255))
    return im


def gen_roof_slate() -> Image.Image:
    im = Image.new("RGBA", (64, 64), (66, 84, 114, 255))
    d = ImageDraw.Draw(im)
    for y in range(0, 64, 8):
        d.rectangle([0, y, 63, y + 7], fill=(72, 92, 124, 255))
        d.line([(0, y), (63, y)], fill=(104, 128, 164, 255))
        d.line([(0, y + 7), (63, y + 7)], fill=(44, 58, 82, 255))
        for x in range(0, 64, 16):
            ox = (x + (8 if (y // 8) % 2 == 1 else 0)) % 64
            d.line([(ox, y), (ox, y + 7)], fill=(48, 62, 88, 255))
    return im


def gen_roof_gold_dome() -> Image.Image:
    im = Image.new("RGBA", (64, 64), (44, 126, 94, 255))
    d = ImageDraw.Draw(im)
    for x in range(0, 64, 8):
        d.line([(x, 0), (x, 63)], fill=(242, 202, 78, 255))
        d.line([(x + 1, 0), (x + 1, 63)], fill=(64, 158, 116, 255))
    for y in range(0, 64, 16):
        d.line([(0, y), (63, y)], fill=(248, 214, 96, 255))
    return im


def gen_roof_kafra_blue() -> Image.Image:
    im = Image.new("RGBA", (64, 64), (48, 92, 182, 255))
    d = ImageDraw.Draw(im)
    for x in range(0, 64, 16):
        d.rectangle([x, 0, x + 7, 63], fill=(56, 108, 204, 255))
        d.rectangle([x + 8, 0, x + 15, 63], fill=(236, 240, 248, 255))
    d.rectangle([0, 56, 63, 63], fill=(244, 198, 68, 255))
    return im


# ==============================================================================
# 3. LAYERED 3D VEGETATION, PROPS & COMBAT FX (64x64)
# ==============================================================================
def gen_tree_foliage(pal: list[tuple], accent: tuple | None, shape_kind: str, seed: int) -> Image.Image:
    im = Image.new("RGBA", (64, 64), T)
    d = ImageDraw.Draw(im)
    rng = random.Random(seed)
    if shape_kind == "pine":
        # Tiered crisp pine boughs
        tiers = [(32, 6, 12, 18), (32, 18, 20, 34), (32, 32, 26, 54)]
        for cx, y0, hw, y1 in tiers:
            d.polygon([(cx, y0), (cx - hw, y1), (cx + hw, y1)], fill=pal[1], outline=OUT)
            d.polygon([(cx, y0 + 2), (cx - hw + 4, y1 - 3), (cx + 2, y1 - 3)], fill=pal[2])
        for _ in range(40):
            px, py = rng.randint(12, 52), rng.randint(12, 52)
            if im.getpixel((px, py))[3] > 0:
                d.rectangle([px, py, px + 1, py + 1], fill=rng.choice(pal))
    elif shape_kind == "palm":
        # Radiating tropical palm fronds
        cx, cy = 32, 32
        for ang_deg in range(0, 360, 45):
            rad = math.radians(ang_deg)
            pts = []
            for s in range(0, 27, 3):
                bx = cx + int(math.cos(rad) * s)
                by = cy + int(math.sin(rad) * s) + int((s * s) * 0.012)
                pts.append((bx, by))
            for i in range(len(pts) - 1):
                d.line([pts[i], pts[i + 1]], fill=pal[1], width=5 if i < 5 else 3)
                d.line([pts[i], pts[i + 1]], fill=pal[2], width=2)
        d.ellipse([26, 26, 38, 38], fill=(132, 86, 48, 255), outline=OUT)
    else:
        # Lush multi-clustered canopy (Banyan / Flamboyan / Bush)
        clusters = [
            (32, 30, 22), (18, 34, 15), (46, 34, 15),
            (24, 20, 15), (40, 20, 15), (32, 42, 16),
        ]
        if shape_kind == "bush":
            clusters = [(32, 42, 16), (20, 46, 12), (44, 46, 12), (32, 34, 13)]
        for cx, cy, rad in clusters:
            d.ellipse([cx - rad, cy - rad, cx + rad, cy + rad], fill=pal[0], outline=OUT)
        for cx, cy, rad in clusters:
            r2 = max(4, rad - 3)
            d.ellipse([cx - r2, cy - r2 - 1, cx + r2, cy + r2 - 1], fill=pal[1])
        for cx, cy, rad in clusters[:4]:
            r3 = max(3, rad - 7)
            d.ellipse([cx - r3 - 2, cy - r3 - 3, cx + r3 - 2, cy + r3 - 3], fill=pal[2])
        # Leaf dither & warm blossoms
        for _ in range(70):
            px, py = rng.randint(6, 57), rng.randint(6, 57)
            if im.getpixel((px, py))[3] > 0:
                c = accent if (accent and rng.random() < 0.24) else rng.choice(pal)
                d.rectangle([px, py, px + 1, py + 1], fill=c)
    return im


def gen_tall_grass(with_flowers: bool) -> Image.Image:
    im = Image.new("RGBA", (64, 64), T)
    d = ImageDraw.Draw(im)
    rng = random.Random(1940 if not with_flowers else 1941)
    greens = [(66, 146, 58, 255), (92, 174, 72, 255), (124, 202, 88, 255), (156, 222, 108, 255)]
    for i in range(18):
        bx = 6 + i * 3 + rng.randint(-1, 1)
        bh = rng.randint(18, 36)
        lean = rng.randint(-6, 6)
        c = rng.choice(greens)
        d.line([(bx, 62), (bx + lean, 62 - bh)], fill=c, width=2)
        d.point((bx + lean, 62 - bh - 1), fill=(182, 236, 126, 255))
    if with_flowers:
        fcols = [(255, 226, 88, 255), (255, 144, 176, 255), (255, 250, 240, 255), (144, 206, 255, 255)]
        for _ in range(9):
            fx = rng.randint(8, 56)
            fy = rng.randint(24, 44)
            fc = rng.choice(fcols)
            d.rectangle([fx - 2, fy - 2, fx + 2, fy + 2], fill=fc, outline=OUT)
            d.point((fx, fy), fill=(255, 246, 180, 255))
    return im


def gen_bark() -> Image.Image:
    im = Image.new("RGBA", (64, 64), (104, 72, 48, 255))
    d = ImageDraw.Draw(im)
    rng = random.Random(1950)
    for x in range(0, 64, 4):
        c = rng.choice([(92, 62, 40, 255), (118, 82, 54, 255), (82, 54, 34, 255)])
        d.rectangle([x, 0, x + 3, 63], fill=c)
    for _ in range(36):
        x = rng.randint(0, 62)
        y = rng.randint(0, 52)
        d.line([(x, y), (x, y + rng.randint(4, 12))], fill=(64, 42, 26, 255))
    return im


def gen_stone_pillar() -> Image.Image:
    im = Image.new("RGBA", (64, 64), (176, 182, 198, 255))
    d = ImageDraw.Draw(im)
    for x in range(0, 64, 8):
        d.rectangle([x, 0, x + 3, 63], fill=(198, 204, 220, 255))
        d.rectangle([x + 4, 0, x + 7, 63], fill=(148, 156, 176, 255))
    d.rectangle([0, 0, 63, 7], fill=(224, 200, 108, 255))
    d.rectangle([0, 56, 63, 63], fill=(124, 130, 148, 255))
    return im


def gen_ground_shadow() -> Image.Image:
    im = Image.new("RGBA", (64, 64), T)
    px = im.load()
    for y in range(64):
        for x in range(64):
            dx = (x - 31.5) / 26.0
            dy = (y - 31.5) / 22.0
            r2 = dx * dx + dy * dy
            if r2 <= 1.0:
                a = int(128.0 * ((1.0 - r2) ** 1.35))
                px[x, y] = (14, 18, 30, a)
    return im


def gen_aim_reticle() -> Image.Image:
    im = Image.new("RGBA", (64, 64), T)
    d = ImageDraw.Draw(im)
    c_main = (96, 236, 255, 235)
    c_gold = (255, 236, 120, 245)
    d.ellipse([10, 10, 53, 53], outline=c_main, width=3)
    d.ellipse([22, 22, 41, 41], outline=c_gold, width=2)
    # 4 crisp crosshair ticks
    d.rectangle([30, 2, 33, 14], fill=c_gold)
    d.rectangle([30, 50, 33, 61], fill=c_gold)
    d.rectangle([2, 30, 14, 33], fill=c_gold)
    d.rectangle([50, 30, 61, 33], fill=c_gold)
    return im


def gen_danger_ring() -> Image.Image:
    im = Image.new("RGBA", (64, 64), T)
    px = im.load()
    for y in range(64):
        for x in range(64):
            dx = (x - 31.5) / 29.0
            dy = (y - 31.5) / 29.0
            r = math.sqrt(dx * dx + dy * dy)
            if r <= 1.0:
                if r >= 0.82:
                    px[x, y] = (255, 64, 48, 240)
                elif r >= 0.72:
                    px[x, y] = (255, 138, 66, 170)
                else:
                    px[x, y] = (242, 44, 44, int(92.0 * (0.35 + 0.65 * r)))
    return im


def main() -> None:
    save_tex(gen_grass_lush(), "tex_grass_lush.png")
    save_tex(gen_grass_meadow(), "tex_grass_meadow.png")
    save_tex(gen_campus_field(), "tex_campus_field.png")
    save_tex(gen_campus_plaza(), "tex_campus_plaza.png")
    save_tex(gen_campus_road(), "tex_campus_road.png")
    save_tex(gen_dirt_trail(), "tex_dirt_trail.png")
    save_tex(gen_forest_moss(), "tex_forest_moss.png")
    save_tex(gen_desert_sand(), "tex_desert_sand.png")
    save_tex(gen_ruin_stone(), "tex_ruin_stone.png")
    save_tex(gen_water_surface(), "tex_water_surface.png")
    save_tex(gen_water_foam(), "tex_water_foam.png")
    save_tex(gen_cliff_texture([(114, 108, 102, 255), (102, 96, 92, 255), (126, 118, 110, 255)], (86, 158, 68, 255), 1925), "tex_cliff_rock.png")
    save_tex(gen_cliff_texture([(84, 92, 82, 255), (72, 82, 72, 255), (96, 104, 92, 255)], (62, 128, 70, 255), 1926), "tex_cliff_moss.png")
    save_tex(gen_cliff_texture([(186, 144, 88, 255), (170, 128, 76, 255), (202, 160, 100, 255)], (228, 194, 122, 255), 1927), "tex_cliff_sandstone.png")
    save_tex(gen_wood_bridge(), "tex_wood_bridge.png")
    save_tex(gen_dungeon_floor(), "tex_dungeon_floor.png")
    save_tex(gen_dungeon_wall(), "tex_dungeon_wall.png")
    save_tex(gen_tower_marble(), "tex_tower_marble.png")

    # Buildings & Roofs
    save_tex(gen_building_wall((236, 224, 198, 255), (192, 176, 148, 255), (112, 174, 214, 255), (84, 72, 62, 255), 1930), "tex_building_wall_cream.png")
    save_tex(gen_building_wall((218, 206, 182, 255), (176, 162, 136, 255), (255, 214, 112, 255), (72, 62, 54, 255), 1931), "tex_building_wall_cream_night.png")
    save_tex(gen_building_wall((178, 104, 78, 255), (144, 82, 60, 255), (132, 186, 222, 255), (68, 48, 42, 255), 1932), "tex_building_wall_brick.png")
    save_tex(gen_building_wall((234, 240, 232, 255), (56, 138, 104, 255), (246, 214, 104, 255), (38, 92, 72, 255), 1933), "tex_building_wall_mosque.png")
    save_tex(gen_building_wall((168, 118, 74, 255), (126, 84, 50, 255), (248, 204, 110, 255), (74, 48, 30, 255), 1934), "tex_building_wall_wood.png")
    save_tex(gen_roof_terracotta(), "tex_roof_terracotta.png")
    save_tex(gen_roof_slate(), "tex_roof_slate.png")
    save_tex(gen_roof_gold_dome(), "tex_roof_gold_dome.png")
    save_tex(gen_roof_kafra_blue(), "tex_roof_kafra_blue.png")

    # Foliage & Props
    save_tex(gen_tree_foliage([(46, 112, 48, 255), (68, 148, 62, 255), (108, 186, 80, 255)], None, "banyan", 1935), "foliage_banyan.png")
    save_tex(gen_tree_foliage([(56, 124, 52, 255), (86, 162, 68, 255), (124, 194, 84, 255)], (246, 98, 64, 255), "flamboyan", 1936), "foliage_flamboyan.png")
    save_tex(gen_tree_foliage([(34, 84, 54, 255), (48, 112, 68, 255), (74, 146, 88, 255)], None, "pine", 1937), "foliage_pine.png")
    save_tex(gen_tree_foliage([(56, 126, 52, 255), (82, 162, 64, 255), (126, 198, 86, 255)], None, "palm", 1938), "foliage_palm.png")
    save_tex(gen_tree_foliage([(44, 110, 50, 255), (72, 148, 64, 255), (112, 188, 82, 255)], (255, 224, 96, 255), "bush", 1939), "foliage_bush.png")
    save_tex(gen_tall_grass(False), "foliage_tall_grass.png")
    save_tex(gen_tall_grass(True), "foliage_flowers.png")
    save_tex(gen_bark(), "tex_bark.png")
    save_tex(gen_stone_pillar(), "tex_stone_pillar.png")
    save_tex(gen_ground_shadow(), "tex_ground_shadow.png")
    save_tex(gen_aim_reticle(), "tex_aim_reticle.png")
    save_tex(gen_danger_ring(), "tex_danger_ring.png")

    files = sorted(f for f in os.listdir(OUT_DIR) if f.endswith(".png"))
    print(f"Generated {len(files)} Wave 19 3D pixel-art textures in {OUT_DIR}")


if __name__ == "__main__":
    main()
