#!/usr/bin/env python3
"""
generate_campus_vegetation.py
Generates 12 handcrafted 16-bit pixel-art trees & tropical Indonesian campus understory
assets using organic multi-cluster foliage algorithms, hue-shifted outlines (no flat black),
directional top-left sunlight shading, gnarled bark/root textures, and grounded shadows:
  1. tree_banyan.png          (80x84)  Lush grand shade Banyan / Trembesi with aerial roots
  2. tree_banyan_medium.png   (66x70)  Asymmetric Angsana / medium shade campus tree
  3. tree_flamboyan.png       (76x78)  Blooming golden-orange Flamboyan / Tabebuya Kuning
  4. tree_flamboyan_pink.png  (72x74)  Blooming tropical Tabebuya Pink
  5. tree_palm.png            (54x84)  Graceful curved Royal Palm with pinnate fronds & coconuts
  6. tree_pine.png            (46x76)  Layered organic jagged Cemara / Pine
  7. veg_bush_lush.png        (34x24)  Organic layered garden shrub
  8. veg_bush_flowering.png   (36x26)  Blooming tropical Ixora / Bougainvillea shrub
  9. veg_fern_cluster.png     (28x20)  Shaded tropical fern cluster
 10. veg_grass_tuft.png       (22x16)  Ground root grass & wildflower tuft (non-solid accent)
 11. veg_tree_planter_ring.png(46x26)  Carved stone tree well for trees on paved plazas
 12. veg_petal_pile.png       (36x18)  Organic fallen golden/pink blossom cluster on ground
"""

from __future__ import annotations
import math
import os
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
OUT_DIR = os.path.join(ROOT, "assets", "objects", "campus")
PREVIEW_PATH = "/Users/restuwibisono/.gemini/antigravity/brain/7c959325-c427-4366-a620-f280a514e145/scratch/vegetation_v2_preview.png"

os.makedirs(OUT_DIR, exist_ok=True)
T = (0, 0, 0, 0)


def h2d(x: int, y: int, seed: int = 0) -> int:
    n = (x * 374761393 + y * 668265263 + seed * 1442695041) & 0xFFFFFFFF
    n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF
    return n ^ (n >> 16)


def px(im: Image.Image, x: int, y: int, c: tuple) -> None:
    if 0 <= x < im.width and 0 <= y < im.height:
        im.putpixel((x, y), c)


def alpha_oval(im: Image.Image, x0: int, y0: int, x1: int, y1: int, c: tuple) -> None:
    ov = Image.new("RGBA", im.size, T)
    ImageDraw.Draw(ov).ellipse([x0, y0, x1, y1], fill=c)
    im.alpha_composite(ov)


def apply_hue_outline(im: Image.Image, outline_col: tuple, shadow_col: tuple | None = None) -> None:
    """Adds a crisp 1px pixel-art hue-shifted outline around opaque pixels without muddy inner borders."""
    w, h = im.size
    src = im.load()
    to_paint: list[tuple[int, int, tuple]] = []
    for y in range(h):
        for x in range(w):
            if src[x, y][3] >= 200:
                continue
            has_solid = False
            below_solid = (y > 0 and src[x, y - 1][3] >= 200)
            for dx, dy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                nx, ny = x + dx, y + dy
                if 0 <= nx < w and 0 <= ny < h and src[nx, ny][3] >= 200:
                    has_solid = True
                    break
            if has_solid:
                c = shadow_col if (shadow_col and below_solid) else outline_col
                to_paint.append((x, y, c))
    for x, y, c in to_paint:
        px(im, x, y, c)


def paint_leaf_cluster(
    im: Image.Image,
    cx: float,
    cy: float,
    rx: float,
    ry: float,
    palette: tuple[tuple, tuple, tuple, tuple, tuple],
    seed: int,
    light_bias: float = 0.0,
) -> None:
    """
    Paints an organic irregular pixel-art leaf cluster (NOT a smooth geometric oval!).
    palette = (deep_shadow, dark, mid, light, sunlit_tip)
    """
    x0 = max(1, int(cx - rx - 2))
    x1 = min(im.width - 2, int(cx + rx + 2))
    y0 = max(1, int(cy - ry - 2))
    y1 = min(im.height - 2, int(cy + ry + 2))
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            dx = (x - cx) / max(1.0, rx)
            dy = (y - cy) / max(1.0, ry)
            # Perturb radius organically using deterministic angle/pixel hash -> serrated leaf contour!
            ang = int((math.atan2(dy, dx) + math.pi) * 6.0)
            jitter = ((h2d(ang, int(cx) + int(cy), seed) % 100) / 100.0 - 0.5) * 0.28
            px_noise = ((h2d(x, y, seed + 13) % 100) / 100.0 - 0.5) * 0.16
            dist = math.sqrt(dx * dx + dy * dy) + jitter + px_noise
            if dist > 1.0:
                continue
            # Top-left directional sunlight gradient + subtle leaf-cluster dithering!
            shade = (-dx * 0.35 - dy * 0.65) + light_bias
            # Organic 2x2 leaf dither micro-texture
            dither = (((x & 1) ^ (y & 1)) * 0.10 - 0.05) + ((h2d(x // 2, y // 2, seed + 29) % 100) / 100.0 - 0.5) * 0.22
            val = shade + dither
            if dist > 0.82 and dy > 0.15:
                col = palette[0]
            elif val < -0.32:
                col = palette[0]
            elif val < -0.04:
                col = palette[1]
            elif val < 0.28:
                col = palette[2]
            elif val < 0.56:
                col = palette[3]
            else:
                col = palette[4]
            px(im, x, y, col)


def paint_gnarled_trunk(
    im: Image.Image,
    cx: int,
    y_top: int,
    y_bot: int,
    w_top: int,
    w_bot: int,
    bark: tuple[tuple, tuple, tuple, tuple],
    curve: float = 0.0,
    roots: bool = True,
    aerial_roots: bool = False,
) -> None:
    """Organic tapered trunk with bark ridges, top-left warm highlight, flared roots & optional banyan vines."""
    # bark = (outline, dark, mid, highlight)
    h = max(1, y_bot - y_top)
    for y in range(y_top, y_bot + 1):
        t = (y - y_top) / h
        flare = (t * t * t) * 4.5 if roots else 0.0
        half_w = (w_top * (1.0 - t) + w_bot * t) * 0.5 + flare
        ox = cx + math.sin(t * math.pi) * curve
        lx = int(ox - half_w)
        rx = int(ox + half_w)
        for x in range(lx, rx + 1):
            rel = (x - lx) / max(1.0, rx - lx)
            # Bark striation texture
            ridge = ((h2d(x, y // 3, 77) % 10) < 3)
            if x == lx or x == rx:
                c = bark[0]
            elif rel < 0.30:
                c = bark[3] if not ridge else bark[2]
            elif rel < 0.65:
                c = bark[2] if not ridge else bark[1]
            else:
                c = bark[1] if not ridge else bark[0]
            # Carve organic root toes at very bottom
            if roots and y >= y_bot - 2 and abs(x - int(ox)) in (2, 3):
                continue
            px(im, x, y, c)
    # Flared root highlights & little base moss/grass sprigs
    if roots:
        px(im, cx - int(w_bot * 0.6) - 2, y_bot - 1, bark[3])
        px(im, cx + int(w_bot * 0.6) + 1, y_bot - 1, bark[1])
    if aerial_roots:
        for ax, ay0, ay1 in ((cx - 12, y_top + 2, y_bot - 8), (cx - 8, y_top + 1, y_bot - 5), (cx + 11, y_top + 2, y_bot - 6)):
            for y in range(ay0, ay1):
                px(im, ax, y, bark[1] if y % 2 == 0 else bark[2])
                px(im, ax + 1, y, bark[0])


# Shared Hue-Shifted Palettes (Minish Cap / CrossCode harmony!)
BARK_WARM = ((44, 28, 22, 255), (76, 48, 34, 255), (114, 74, 48, 255), (152, 104, 68, 255))
BARK_PALM = ((52, 46, 40, 255), (108, 96, 82, 255), (146, 134, 114, 255), (182, 170, 148, 255))
BARK_PINE = ((46, 26, 22, 255), (86, 48, 34, 255), (122, 72, 48, 255), (156, 98, 66, 255))

LEAF_BANYAN = (
    (26, 62, 44, 255),    # deep cool shadow
    (42, 96, 54, 255),    # dark emerald
    (66, 136, 64, 255),   # lush mid
    (108, 176, 74, 255),  # sunlit bright green
    (156, 214, 94, 255),  # warm sunlit leaf tip
)
OUT_GREEN = (18, 42, 34, 255)

LEAF_ANGSANA = (
    (30, 68, 42, 255),
    (52, 108, 52, 255),
    (82, 148, 62, 255),
    (128, 186, 76, 255),
    (174, 222, 102, 255),
)

LEAF_FLAM_GOLD = (
    (138, 52, 30, 255),   # warm russet shadow
    (194, 86, 36, 255),   # deep marigold orange
    (234, 138, 44, 255),  # vibrant orange-gold
    (252, 196, 66, 255),  # sunlit golden yellow
    (255, 234, 128, 255), # bright cream-gold petal tip
)
OUT_FLAM_GOLD = (74, 30, 24, 255)

LEAF_FLAM_PINK = (
    (126, 44, 82, 255),   # deep plum shadow
    (184, 72, 122, 255),  # rich magenta
    (226, 114, 162, 255), # tropical pink blossom
    (248, 168, 202, 255), # soft sunlit rose
    (255, 224, 238, 255), # luminous petal highlight
)
OUT_FLAM_PINK = (72, 26, 52, 255)

LEAF_PINE = (
    (20, 50, 44, 255),
    (32, 78, 58, 255),
    (52, 114, 74, 255),
    (82, 152, 92, 255),
    (124, 192, 114, 255),
)
OUT_PINE = (14, 34, 32, 255)


# =====================================================================
# 1. GRAND BANYAN / TREMBESI (80x84)
# =====================================================================
def make_tree_banyan() -> Image.Image:
    im = Image.new("RGBA", (80, 84), T)
    # Soft layered dappled ground shadow
    alpha_oval(im, 8, 63, 72, 81, (16, 32, 24, 78))
    alpha_oval(im, 16, 66, 64, 79, (14, 28, 22, 64))

    # Build opaque tree body on separate canvas so hue outline never paints on shadow!
    body = Image.new("RGBA", im.size, T)
    # Under-canopy dark shadow boughs + gnarled trunk + aerial roots
    paint_gnarled_trunk(body, 40, 40, 74, 12, 16, BARK_WARM, curve=-1.5, roots=True, aerial_roots=True)

    # Organic layered leaf clusters: back/bottom shaded lobes first -> mid -> front sunlit crown!
    clusters = [
        # Deep underside foliage rim
        (22, 42, 15, 11, -0.35, 11), (58, 42, 15, 11, -0.45, 12), (40, 46, 20, 11, -0.38, 13),
        # Mid-canopy sweeping boughs
        (16, 33, 13, 12, -0.05, 21), (64, 34, 13, 12, -0.25, 22),
        (28, 36, 16, 13, 0.02, 23),  (52, 36, 16, 13, -0.15, 24),
        (40, 34, 18, 14, 0.05, 25),
        # Upper-mid layered clusters
        (22, 22, 14, 12, 0.16, 31),  (56, 23, 14, 12, -0.05, 32),
        (38, 22, 17, 13, 0.22, 33),
        # Sunlit top-left billowing crown clusters!
        (30, 14, 13, 10, 0.34, 41),  (48, 15, 12, 10, 0.18, 42),
        (38, 12, 12, 9,  0.38, 43),
    ]
    for cx, cy, rx, ry, bias, sd in clusters:
        paint_leaf_cluster(body, cx, cy, rx, ry, LEAF_BANYAN, sd, bias)

    apply_hue_outline(body, OUT_GREEN)
    im.alpha_composite(body)

    # Little grass sprigs hugging the roots so tree blends naturally into lawn!
    for gx, gy in ((29, 73), (32, 75), (47, 75), (51, 73)):
        px(im, gx, gy, LEAF_BANYAN[1]); px(im, gx, gy - 1, LEAF_BANYAN[3]); px(im, gx + 1, gy, LEAF_BANYAN[2])
    im.save(os.path.join(OUT_DIR, "tree_banyan.png"))
    return im


# =====================================================================
# 2. MEDIUM CAMPUS SHADE TREE / ANGSANA (66x70)
# =====================================================================
def make_tree_banyan_medium() -> Image.Image:
    im = Image.new("RGBA", (66, 70), T)
    alpha_oval(im, 9, 52, 57, 67, (16, 32, 24, 78))

    body = Image.new("RGBA", im.size, T)
    paint_gnarled_trunk(body, 33, 34, 61, 8, 11, BARK_WARM, curve=2.0, roots=True)

    clusters = [
        (20, 35, 13, 10, -0.35, 51), (46, 36, 13, 10, -0.42, 52), (33, 38, 15, 10, -0.32, 53),
        (17, 26, 12, 11, 0.04, 54),  (48, 27, 12, 11, -0.18, 55), (33, 27, 15, 12, 0.08, 56),
        (24, 17, 12, 10, 0.25, 57),  (42, 18, 12, 10, 0.08, 58),  (32, 13, 11, 9, 0.36, 59),
    ]
    for cx, cy, rx, ry, bias, sd in clusters:
        paint_leaf_cluster(body, cx, cy, rx, ry, LEAF_ANGSANA, sd, bias)

    apply_hue_outline(body, OUT_GREEN)
    im.alpha_composite(body)
    for gx, gy in ((25, 60), (41, 60)):
        px(im, gx, gy, LEAF_ANGSANA[1]); px(im, gx, gy - 1, LEAF_ANGSANA[3])
    im.save(os.path.join(OUT_DIR, "tree_banyan_medium.png"))
    return im


# =====================================================================
# 3 & 4. BLOOMING FLAMBOYAN / TABEBUYA (GOLDEN-ORANGE & PINK!)
# =====================================================================
def _make_flamboyan_variant(
    filename: str,
    size: tuple[int, int],
    petal_pal: tuple,
    out_col: tuple,
    seed_off: int,
    curve: float,
) -> Image.Image:
    w, h = size
    cx0 = w // 2
    im = Image.new("RGBA", (w, h), T)
    alpha_oval(im, 8, h - 18, w - 8, h - 2, (18, 30, 24, 78))

    # Subtle scattered fallen petals right on the shadow around trunk roots!
    for i in range(14):
        fx = 12 + (h2d(i, 1, seed_off + 99) % (w - 24))
        fy = h - 14 + (h2d(i, 2, seed_off + 99) % 10)
        px(im, fx, fy, petal_pal[3 if i % 2 == 0 else 2])
        if i % 3 == 0:
            px(im, fx + 1, fy, petal_pal[4])

    body = Image.new("RGBA", im.size, T)
    paint_gnarled_trunk(body, cx0, int(h * 0.44), h - 9, 8, 11, BARK_WARM, curve=curve, roots=True)
    # Visible dark wooden V-branches cradling the umbrella blossom canopy!
    d = ImageDraw.Draw(body)
    d.line([(cx0 - 1, int(h * 0.48)), (cx0 - 14, int(h * 0.36))], fill=BARK_WARM[1], width=3)
    d.line([(cx0 + 1, int(h * 0.48)), (cx0 + 14, int(h * 0.36))], fill=BARK_WARM[0], width=3)

    # Dark tropical green leaf peeks tucked beneath the umbrella blossom clusters
    paint_leaf_cluster(body, cx0 - 16, int(h * 0.46), 11, 7, LEAF_BANYAN, seed_off + 1, -0.35)
    paint_leaf_cluster(body, cx0 + 16, int(h * 0.46), 11, 7, LEAF_BANYAN, seed_off + 2, -0.45)
    paint_leaf_cluster(body, cx0, int(h * 0.48), 14, 7, LEAF_BANYAN, seed_off + 3, -0.38)

    # Sweeping umbrella canopy of layered organic blossom clusters!
    clusters = [
        (cx0 - 20, int(h * 0.38), 14, 10, -0.20, seed_off + 11),
        (cx0 + 20, int(h * 0.38), 14, 10, -0.35, seed_off + 12),
        (cx0,      int(h * 0.40), 18, 10, -0.22, seed_off + 13),
        (cx0 - 14, int(h * 0.28), 15, 11, 0.14,  seed_off + 14),
        (cx0 + 14, int(h * 0.29), 15, 11, -0.05, seed_off + 15),
        (cx0,      int(h * 0.27), 16, 12, 0.18,  seed_off + 16),
        (cx0 - 8,  int(h * 0.18), 13, 9,  0.35,  seed_off + 17),
        (cx0 + 9,  int(h * 0.19), 12, 9,  0.18,  seed_off + 18),
    ]
    for cx, cy, rx, ry, bias, sd in clusters:
        paint_leaf_cluster(body, cx, cy, rx, ry, petal_pal, sd, bias)

    apply_hue_outline(body, out_col)
    im.alpha_composite(body)
    im.save(os.path.join(OUT_DIR, filename))
    return im


def make_tree_flamboyan() -> Image.Image:
    return _make_flamboyan_variant("tree_flamboyan.png", (76, 78), LEAF_FLAM_GOLD, OUT_FLAM_GOLD, 200, curve=-2.5)


def make_tree_flamboyan_pink() -> Image.Image:
    return _make_flamboyan_variant("tree_flamboyan_pink.png", (72, 74), LEAF_FLAM_PINK, OUT_FLAM_PINK, 300, curve=2.2)


# =====================================================================
# 5. GRACEFUL TROPICAL ROYAL PALM (54x84)
# =====================================================================
def make_tree_palm() -> Image.Image:
    im = Image.new("RGBA", (54, 84), T)
    alpha_oval(im, 13, 70, 41, 82, (16, 30, 22, 76))

    body = Image.new("RGBA", im.size, T)
    # Slender gracefully curved ringed trunk!
    y_top, y_bot = 28, 76
    for y in range(y_top, y_bot + 1):
        t = (y - y_top) / max(1, y_bot - y_top)
        cx = 27.0 + math.sin(t * math.pi) * 2.8
        half_w = 2.2 + t * 1.4 + (t * t * t) * 2.4
        lx, rx = int(cx - half_w), int(cx + half_w)
        is_ring = (y % 4 == 0)
        for x in range(lx, rx + 1):
            rel = (x - lx) / max(1.0, rx - lx)
            if is_ring:
                c = BARK_PALM[1]
            elif rel < 0.35:
                c = BARK_PALM[3]
            elif rel < 0.7:
                c = BARK_PALM[2]
            else:
                c = BARK_PALM[1]
            px(body, x, y, c)

    # Green glossy crownshaft + 3 coconuts nestled beneath!
    for y in range(20, 31):
        for x in range(24, 30):
            px(body, x, y, LEAF_BANYAN[2 if x < 27 else 1])
    for cx, cy in ((24, 29), (29, 29), (27, 31)):
        for dy in (-1, 0, 1):
            for dx in (-1, 0, 1):
                if abs(dx) + abs(dy) <= 1:
                    px(body, cx + dx, cy + dy, BARK_WARM[2 if dy < 0 else 1])

    # 8 Arching Curved Pinnate Palm Fronds with serrated drooping leaflets!
    # Each frond: (angle_deg, length, droop, lit_level)
    fronds = [
        (-160, 22, 11, 3), (-125, 20, 7, 4), (-55, 20, 7, 3), (-20, 22, 11, 2),
        (165,  21, 14, 2), (15,   21, 14, 1), (-90, 17, 3, 4), (90, 15, 6, 2),
    ]
    ox, oy = 27.0, 21.0
    for ang_deg, length, droop, lit in fronds:
        rad = math.radians(ang_deg)
        ux, uy = math.cos(rad), math.sin(rad)
        for step in range(1, length + 1):
            t = step / float(length)
            fx = ox + ux * step
            fy = oy + uy * step + (t * t) * droop
            ix, iy = int(round(fx)), int(round(fy))
            # Spine + drooping pixel leaflets along each frond!
            spine_c = LEAF_BANYAN[min(4, lit + 1)] if t < 0.55 else LEAF_BANYAN[lit]
            px(body, ix, iy, spine_c)
            px(body, ix, iy - 1, LEAF_BANYAN[min(4, lit + 1)])
            leaflet_len = int(math.sin(t * math.pi) * 5.0) + 1
            for l in range(1, leaflet_len + 1):
                # Leaflets droop downward organically
                lc = LEAF_BANYAN[lit] if l <= 2 else LEAF_BANYAN[max(0, lit - 1)]
                px(body, ix, iy + l, lc)
                if step % 2 == 0:
                    px(body, ix + (1 if ux >= 0 else -1), iy + l, LEAF_BANYAN[max(0, lit - 1)])

    apply_hue_outline(body, OUT_GREEN)
    im.alpha_composite(body)
    im.save(os.path.join(OUT_DIR, "tree_palm.png"))
    return im


# =====================================================================
# 6. ORGANIC LAYERED CEMARA / PINE TREE (46x76)
# =====================================================================
def make_tree_pine() -> Image.Image:
    im = Image.new("RGBA", (46, 76), T)
    alpha_oval(im, 8, 61, 38, 73, (14, 28, 26, 80))

    body = Image.new("RGBA", im.size, T)
    paint_gnarled_trunk(body, 23, 48, 68, 6, 9, BARK_PINE, curve=0.0, roots=True)

    # 6 cascading asymmetric organic evergreen bough tiers (jagged pine needles, NOT flat triangles!)
    tiers = [
        # (center_y, half_width, height, light_bias, seed)
        (52, 18, 14, -0.22, 601),
        (42, 16, 13, -0.10, 602),
        (33, 14, 12,  0.02, 603),
        (24, 11, 11,  0.14, 604),
        (16,  8, 10,  0.24, 605),
        (9,   5,  8,  0.34, 606),
    ]
    for cy, hw, th, bias, sd in tiers:
        for dy in range(-th // 2, th // 2 + 1):
            t = (dy + th / 2.0) / max(1.0, float(th))
            cur_hw = hw * (0.22 + 0.78 * t)
            for dx in range(-int(cur_hw) - 2, int(cur_hw) + 3):
                # Drooping jagged needle fringe at bottom of each tier!
                droop = (h2d(dx + 30, sd, 19) % 3) if t > 0.65 else 0
                if abs(dx) > cur_hw + (1 if (h2d(dx + 10, dy + 10, sd) % 4 == 0) else 0):
                    continue
                x = 23 + dx
                y = cy + dy + droop
                rel_x = dx / max(1.0, cur_hw)
                shade = (-rel_x * 0.45 - (t - 0.5) * 0.65) + bias
                dither = ((h2d(x, y, sd + 5) % 100) / 100.0 - 0.5) * 0.25
                val = shade + dither
                if val < -0.28:
                    c = LEAF_PINE[0]
                elif val < 0.0:
                    c = LEAF_PINE[1]
                elif val < 0.25:
                    c = LEAF_PINE[2]
                elif val < 0.50:
                    c = LEAF_PINE[3]
                else:
                    c = LEAF_PINE[4]
                px(body, x, y, c)

    apply_hue_outline(body, OUT_PINE)
    im.alpha_composite(body)
    im.save(os.path.join(OUT_DIR, "tree_pine.png"))
    return im


# =====================================================================
# 7-12. UNDERSTORY ECOSYSTEM (Bushes, Ferns, Root Grass, Tree Wells, Petals)
# =====================================================================
def make_bush_lush() -> Image.Image:
    im = Image.new("RGBA", (34, 24), T)
    alpha_oval(im, 3, 15, 31, 23, (16, 32, 24, 72))
    body = Image.new("RGBA", im.size, T)
    for cx, cy, rx, ry, b, s in (
        (10, 14, 8, 6, -0.15, 701), (24, 14, 8, 6, -0.28, 702),
        (17, 11, 10, 7, 0.16, 703), (14, 9, 6, 5, 0.30, 704),
    ):
        paint_leaf_cluster(body, cx, cy, rx, ry, LEAF_BANYAN, s, b)
    apply_hue_outline(body, OUT_GREEN)
    im.alpha_composite(body)
    im.save(os.path.join(OUT_DIR, "veg_bush_lush.png"))
    return im


def make_bush_flowering() -> Image.Image:
    im = Image.new("RGBA", (36, 26), T)
    alpha_oval(im, 3, 16, 33, 25, (16, 32, 24, 72))
    body = Image.new("RGBA", im.size, T)
    for cx, cy, rx, ry, b, s in (
        (11, 15, 9, 6, -0.12, 711), (25, 15, 9, 6, -0.26, 712),
        (18, 12, 11, 7, 0.14, 713),
    ):
        paint_leaf_cluster(body, cx, cy, rx, ry, LEAF_ANGSANA, s, b)
    # Bright tropical blossom clusters (red, gold, pink)!
    for bx, by, c1, c2 in (
        (10, 11, (226, 68, 72, 255), (255, 212, 108, 255)),
        (17, 8,  (252, 198, 68, 255), (255, 244, 186, 255)),
        (24, 12, (238, 104, 158, 255), (255, 216, 232, 255)),
        (14, 15, (238, 104, 158, 255), (255, 216, 232, 255)),
        (21, 16, (226, 68, 72, 255), (255, 212, 108, 255)),
    ):
        px(body, bx, by, c1); px(body, bx + 1, by, c1); px(body, bx, by + 1, c1)
        px(body, bx, by, c2)
    apply_hue_outline(body, OUT_GREEN)
    im.alpha_composite(body)
    im.save(os.path.join(OUT_DIR, "veg_bush_flowering.png"))
    return im


def make_fern_cluster() -> Image.Image:
    im = Image.new("RGBA", (28, 20), T)
    alpha_oval(im, 4, 13, 24, 19, (14, 28, 22, 60))
    body = Image.new("RGBA", im.size, T)
    # 5 radiating arching tropical fern fronds
    ox, oy = 14, 15
    for ang_deg, ln, lit in ((-155, 11, 2), (-125, 11, 3), (-90, 10, 4), (-55, 11, 3), (-25, 11, 2)):
        rad = math.radians(ang_deg)
        for s in range(1, ln + 1):
            t = s / float(ln)
            x = int(round(ox + math.cos(rad) * s))
            y = int(round(oy + math.sin(rad) * s + t * t * 3.5))
            px(body, x, y, LEAF_BANYAN[lit])
            if s % 2 == 0 and s < ln:
                px(body, x, y - 1, LEAF_BANYAN[min(4, lit + 1)])
                px(body, x, y + 1, LEAF_BANYAN[max(0, lit - 1)])
    apply_hue_outline(body, OUT_GREEN)
    im.alpha_composite(body)
    im.save(os.path.join(OUT_DIR, "veg_fern_cluster.png"))
    return im


def make_grass_tuft() -> Image.Image:
    im = Image.new("RGBA", (22, 16), T)
    # Natural curved blade fan (zero heavy outline so it merges organically into grass tiles!)
    blades = [
        (5, 13, -2, -5, LEAF_BANYAN[2], LEAF_BANYAN[4]),
        (8, 13, -1, -7, LEAF_BANYAN[1], LEAF_BANYAN[3]),
        (11, 14, 0, -8, LEAF_BANYAN[1], LEAF_BANYAN[4]),
        (14, 13, 1, -7, LEAF_BANYAN[2], LEAF_BANYAN[3]),
        (17, 13, 2, -5, LEAF_BANYAN[1], LEAF_BANYAN[3]),
    ]
    for bx, by, dx, dy, c_base, c_tip in blades:
        steps = abs(dy)
        for s in range(steps + 1):
            t = s / float(steps)
            x = int(round(bx + dx * t * t))
            y = int(round(by + dy * t))
            px(im, x, y, c_tip if t > 0.6 else c_base)
    # 2 tiny delicate daisy blossoms
    px(im, 7, 6, (255, 246, 210, 255)); px(im, 15, 7, (252, 216, 88, 255))
    im.save(os.path.join(OUT_DIR, "veg_grass_tuft.png"))
    return im


def make_tree_planter_ring() -> Image.Image:
    """Carved sandstone & batu candi tree planter well for trees standing on paved plazas!"""
    im = Image.new("RGBA", (46, 26), T)
    d = ImageDraw.Draw(im)
    alpha_oval(im, 2, 10, 44, 25, (18, 24, 30, 82))
    # Outer raised stone ring
    d.ellipse([3, 6, 42, 23], fill=(166, 150, 128, 255), outline=(66, 56, 48, 255))
    d.ellipse([3, 4, 42, 20], fill=(212, 198, 174, 255), outline=(66, 56, 48, 255))
    # Rich dark garden soil inside ring + tiny grass sprigs
    d.ellipse([8, 7, 37, 17], fill=(92, 62, 42, 255), outline=(56, 36, 24, 255))
    d.ellipse([10, 9, 35, 16], fill=(74, 48, 32, 255))
    for gx, gy in ((13, 12), (20, 14), (29, 12), (32, 14)):
        px(im, gx, gy, LEAF_BANYAN[2]); px(im, gx, gy - 1, LEAF_BANYAN[3])
    # Stone joint notches around rim
    for rx, ry in ((22, 4), (22, 20), (8, 12), (37, 12)):
        px(im, rx, ry, (118, 102, 84, 255))
    im.save(os.path.join(OUT_DIR, "veg_tree_planter_ring.png"))
    return im


def make_petal_pile() -> Image.Image:
    im = Image.new("RGBA", (36, 18), T)
    for i in range(24):
        x = 3 + (h2d(i, 3, 808) % 30)
        y = 3 + (h2d(i, 7, 808) % 12)
        c = LEAF_FLAM_GOLD[3 if i % 2 == 0 else 2] if i % 4 != 0 else LEAF_FLAM_GOLD[4]
        px(im, x, y, c)
        if i % 3 == 0:
            px(im, x + 1, y, LEAF_FLAM_GOLD[1])
    im.save(os.path.join(OUT_DIR, "veg_petal_pile.png"))
    return im


def main() -> None:
    items = [
        ("Banyan Grand (80x84)", make_tree_banyan()),
        ("Angsana Med (66x70)", make_tree_banyan_medium()),
        ("Flamboyan Gold (76x78)", make_tree_flamboyan()),
        ("Tabebuya Pink (72x74)", make_tree_flamboyan_pink()),
        ("Royal Palm (54x84)", make_tree_palm()),
        ("Cemara Pine (46x76)", make_tree_pine()),
        ("Bush Lush", make_bush_lush()),
        ("Bush Flower", make_bush_flowering()),
        ("Fern", make_fern_cluster()),
        ("Grass Tuft", make_grass_tuft()),
        ("Tree Well", make_tree_planter_ring()),
        ("Petal Pile", make_petal_pile()),
    ]

    # Compose crisp 2x preview sheet for close pixel inspection!
    sheet = Image.new("RGBA", (1020, 440), (76, 128, 66, 255))
    ds = ImageDraw.Draw(sheet)
    x, y, row_h = 20, 20, 0
    for label, im in items:
        im2 = im.resize((im.width * 2, im.height * 2), Image.Resampling.NEAREST)
        if x + im2.width > 1000:
            x = 20
            y += row_h + 32
            row_h = 0
        sheet.alpha_composite(im2, (x, y))
        ds.text((x, y + im2.height + 4), label, fill=(255, 244, 184, 255))
        x += max(im2.width, 96) + 22
        row_h = max(row_h, im2.height)

    sheet.save(PREVIEW_PATH)
    print(f"[OK] Generated 12 handcrafted organic vegetation assets. Preview: {PREVIEW_PATH}")


if __name__ == "__main__":
    main()
