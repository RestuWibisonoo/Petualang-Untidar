#!/usr/bin/env python3
"""
generate_pixel_fonts.py
Generates handcrafted, 100% pixel-grid-aligned TrueType (.ttf) pixel fonts
for Petualang Untidar (Godot 4.7.2, 640x360 Nearest viewport):
  1. assets/fonts/untidar_pixel.ttf         - Crisp proportional 5x7 RPG pixel font (native 8px & 16px)
  2. assets/fonts/untidar_pixel_bold.ttf    - Crisp bold display pixel font (native 8px & 16px)
  3. assets/fonts/untidar_pixel_compact.ttf - Compact 4x6 pixel font for tiny HUD/world nameplates (native 8px)

Uses exact orthogonal boundary-loop tracing (outer CW, hole CCW) so every glyph
is watertight with zero overlapping seams — guaranteeing razor-sharp FreeType
rendering with antialiasing=NONE, subpixel_positioning=DISABLED, and clean 1px outlines!
"""

from __future__ import annotations
import os
import struct
from PIL import Image, ImageDraw

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
FONT_DIR = os.path.join(ROOT, "assets", "fonts")
PREVIEW_PATH = "/Users/restuwibisono/.gemini/antigravity/brain/7c959325-c427-4366-a620-f280a514e145/scratch/pixel_fonts_specimen.png"

os.makedirs(FONT_DIR, exist_ok=True)


# =====================================================================
# 1. HANDCRAFTED 5x7 PROPORTIONAL PIXEL GLYPHS (Cap=7px, x-height=5px, desc=2px)
#    Rows are ordered top-to-bottom. Each glyph tuple is (baseline_row_from_top, rows)
#    where baseline_row_from_top is the 0-based index of the baseline pixel row
#    (so row index == baseline_row sits at y=0..1 in font coords).
#    Standard layout: 9 rows total (indices 0..8):
#      0..6 = ascender/cap zone (y = +6 down to 0) -> 7px cap height
#      2..6 = lowercase x-height zone (y = +4 down to 0) -> 5px x-height
#      7..8 = descender zone (y = -1, -2) -> 2px descender
# =====================================================================
GLYPHS_REGULAR: dict[str, list[str]] = {
    " ": [
        "...",
        "...",
        "...",
        "...",
        "...",
        "...",
        "...",
        "...",
        "...",
    ],
    # Uppercase A-Z (clean classic 16-bit GBA/SNES RPG proportions, 4-5px wide, 7px tall)
    "A": [
        ".###.",
        "#...#",
        "#...#",
        "#####",
        "#...#",
        "#...#",
        "#...#",
        ".....",
        ".....",
    ],
    "B": [
        "####.",
        "#...#",
        "#...#",
        "####.",
        "#...#",
        "#...#",
        "####.",
        ".....",
        ".....",
    ],
    "C": [
        ".###.",
        "#...#",
        "#....",
        "#....",
        "#....",
        "#...#",
        ".###.",
        ".....",
        ".....",
    ],
    "D": [
        "####.",
        "#...#",
        "#...#",
        "#...#",
        "#...#",
        "#...#",
        "####.",
        ".....",
        ".....",
    ],
    "E": [
        "####",
        "#...",
        "#...",
        "###.",
        "#...",
        "#...",
        "####",
        "....",
        "....",
    ],
    "F": [
        "####",
        "#...",
        "#...",
        "###.",
        "#...",
        "#...",
        "#...",
        "....",
        "....",
    ],
    "G": [
        ".###.",
        "#...#",
        "#....",
        "#..##",
        "#...#",
        "#...#",
        ".###.",
        ".....",
        ".....",
    ],
    "H": [
        "#...#",
        "#...#",
        "#...#",
        "#####",
        "#...#",
        "#...#",
        "#...#",
        ".....",
        ".....",
    ],
    "I": [
        "###",
        ".#.",
        ".#.",
        ".#.",
        ".#.",
        ".#.",
        "###",
        "...",
        "...",
    ],
    "J": [
        "..###",
        "...#.",
        "...#.",
        "...#.",
        "#..#.",
        "#..#.",
        ".##..",
        ".....",
        ".....",
    ],
    "K": [
        "#...#",
        "#..#.",
        "#.#..",
        "##...",
        "#.#..",
        "#..#.",
        "#...#",
        ".....",
        ".....",
    ],
    "L": [
        "#...",
        "#...",
        "#...",
        "#...",
        "#...",
        "#...",
        "####",
        "....",
        "....",
    ],
    "M": [
        "#...#",
        "##.##",
        "#.#.#",
        "#.#.#",
        "#...#",
        "#...#",
        "#...#",
        ".....",
        ".....",
    ],
    "N": [
        "#...#",
        "##..#",
        "#.#.#",
        "#..##",
        "#...#",
        "#...#",
        "#...#",
        ".....",
        ".....",
    ],
    "O": [
        ".###.",
        "#...#",
        "#...#",
        "#...#",
        "#...#",
        "#...#",
        ".###.",
        ".....",
        ".....",
    ],
    "P": [
        "####.",
        "#...#",
        "#...#",
        "####.",
        "#....",
        "#....",
        "#....",
        ".....",
        ".....",
    ],
    "Q": [
        ".###.",
        "#...#",
        "#...#",
        "#...#",
        "#.#.#",
        "#..#.",
        ".##.#",
        ".....",
        ".....",
    ],
    "R": [
        "####.",
        "#...#",
        "#...#",
        "####.",
        "#.#..",
        "#..#.",
        "#...#",
        ".....",
        ".....",
    ],
    "S": [
        ".###.",
        "#...#",
        "#....",
        ".###.",
        "....#",
        "#...#",
        ".###.",
        ".....",
        ".....",
    ],
    "T": [
        "#####",
        "..#..",
        "..#..",
        "..#..",
        "..#..",
        "..#..",
        "..#..",
        ".....",
        ".....",
    ],
    "U": [
        "#...#",
        "#...#",
        "#...#",
        "#...#",
        "#...#",
        "#...#",
        ".###.",
        ".....",
        ".....",
    ],
    "V": [
        "#...#",
        "#...#",
        "#...#",
        "#...#",
        "#...#",
        ".#.#.",
        "..#..",
        ".....",
        ".....",
    ],
    "W": [
        "#...#",
        "#...#",
        "#...#",
        "#.#.#",
        "#.#.#",
        "##.##",
        "#...#",
        ".....",
        ".....",
    ],
    "X": [
        "#...#",
        "#...#",
        ".#.#.",
        "..#..",
        ".#.#.",
        "#...#",
        "#...#",
        ".....",
        ".....",
    ],
    "Y": [
        "#...#",
        "#...#",
        ".#.#.",
        "..#..",
        "..#..",
        "..#..",
        "..#..",
        ".....",
        ".....",
    ],
    "Z": [
        "#####",
        "....#",
        "...#.",
        "..#..",
        ".#...",
        "#....",
        "#####",
        ".....",
        ".....",
    ],
    # Lowercase a-z (crisp 5px x-height, generous open counters, graceful ascenders/descenders)
    "a": [
        "....",
        "....",
        ".##.",
        "...#",
        ".###",
        "#..#",
        ".###",
        "....",
        "....",
    ],
    "b": [
        "#...",
        "#...",
        "###.",
        "#..#",
        "#..#",
        "#..#",
        "###.",
        "....",
        "....",
    ],
    "c": [
        "....",
        "....",
        ".###",
        "#...",
        "#...",
        "#...",
        ".###",
        "....",
        "....",
    ],
    "d": [
        "...#",
        "...#",
        ".###",
        "#..#",
        "#..#",
        "#..#",
        ".###",
        "....",
        "....",
    ],
    "e": [
        "....",
        "....",
        ".##.",
        "#..#",
        "####",
        "#...",
        ".###",
        "....",
        "....",
    ],
    "f": [
        "..##",
        ".#..",
        "###.",
        ".#..",
        ".#..",
        ".#..",
        ".#..",
        "....",
        "....",
    ],
    "g": [
        "....",
        "....",
        ".###",
        "#..#",
        "#..#",
        "#..#",
        ".###",
        "...#",
        ".##.",
    ],
    "h": [
        "#...",
        "#...",
        "###.",
        "#..#",
        "#..#",
        "#..#",
        "#..#",
        "....",
        "....",
    ],
    "i": [
        "#",
        ".",
        "#",
        "#",
        "#",
        "#",
        "#",
        ".",
        ".",
    ],
    "j": [
        "..#",
        "...",
        "..#",
        "..#",
        "..#",
        "..#",
        "..#",
        "#.#",
        ".#.",
    ],
    "k": [
        "#...",
        "#...",
        "#..#",
        "#.#.",
        "##..",
        "#.#.",
        "#..#",
        "....",
        "....",
    ],
    "l": [
        "#.",
        "#.",
        "#.",
        "#.",
        "#.",
        "#.",
        ".#",
        "..",
        "..",
    ],
    "m": [
        ".....",
        ".....",
        "##.#.",
        "#.#.#",
        "#.#.#",
        "#.#.#",
        "#...#",
        ".....",
        ".....",
    ],
    "n": [
        "....",
        "....",
        "###.",
        "#..#",
        "#..#",
        "#..#",
        "#..#",
        "....",
        "....",
    ],
    "o": [
        "....",
        "....",
        ".##.",
        "#..#",
        "#..#",
        "#..#",
        ".##.",
        "....",
        "....",
    ],
    "p": [
        "....",
        "....",
        "###.",
        "#..#",
        "#..#",
        "#..#",
        "###.",
        "#...",
        "#...",
    ],
    "q": [
        "....",
        "....",
        ".###",
        "#..#",
        "#..#",
        "#..#",
        ".###",
        "...#",
        "...#",
    ],
    "r": [
        "...",
        "...",
        "#.#",
        "##.",
        "#..",
        "#..",
        "#..",
        "...",
        "...",
    ],
    "s": [
        "....",
        "....",
        ".###",
        "#...",
        ".##.",
        "...#",
        "###.",
        "....",
        "....",
    ],
    "t": [
        ".#.",
        ".#.",
        "###",
        ".#.",
        ".#.",
        ".#.",
        "..#",
        "...",
        "...",
    ],
    "u": [
        "....",
        "....",
        "#..#",
        "#..#",
        "#..#",
        "#..#",
        ".###",
        "....",
        "....",
    ],
    "v": [
        ".....",
        ".....",
        "#...#",
        "#...#",
        "#...#",
        ".#.#.",
        "..#..",
        ".....",
        ".....",
    ],
    "w": [
        ".....",
        ".....",
        "#...#",
        "#...#",
        "#.#.#",
        "#.#.#",
        ".#.#.",
        ".....",
        ".....",
    ],
    "x": [
        "....",
        "....",
        "#..#",
        ".##.",
        ".##.",
        "#..#",
        "#..#",
        "....",
        "....",
    ],
    "y": [
        "....",
        "....",
        "#..#",
        "#..#",
        "#..#",
        "#..#",
        ".###",
        "...#",
        ".##.",
    ],
    "z": [
        "....",
        "....",
        "####",
        "..#.",
        ".#..",
        "#...",
        "####",
        "....",
        "....",
    ],
    # Digits 0-9 (tabular 4px width so HUD HP/STA/EXP numbers never jitter!)
    "0": [
        ".##.",
        "#..#",
        "#.##",
        "##.#",
        "#..#",
        "#..#",
        ".##.",
        "....",
        "....",
    ],
    "1": [
        "..#.",
        ".##.",
        "..#.",
        "..#.",
        "..#.",
        "..#.",
        ".###",
        "....",
        "....",
    ],
    "2": [
        ".##.",
        "#..#",
        "...#",
        "..#.",
        ".#..",
        "#...",
        "####",
        "....",
        "....",
    ],
    "3": [
        "###.",
        "...#",
        "...#",
        ".##.",
        "...#",
        "...#",
        "###.",
        "....",
        "....",
    ],
    "4": [
        "#..#",
        "#..#",
        "#..#",
        "####",
        "...#",
        "...#",
        "...#",
        "....",
        "....",
    ],
    "5": [
        "####",
        "#...",
        "###.",
        "...#",
        "...#",
        "#..#",
        ".##.",
        "....",
        "....",
    ],
    "6": [
        ".##.",
        "#...",
        "###.",
        "#..#",
        "#..#",
        "#..#",
        ".##.",
        "....",
        "....",
    ],
    "7": [
        "####",
        "...#",
        "..#.",
        "..#.",
        ".#..",
        ".#..",
        ".#..",
        "....",
        "....",
    ],
    "8": [
        ".##.",
        "#..#",
        "#..#",
        ".##.",
        "#..#",
        "#..#",
        ".##.",
        "....",
        "....",
    ],
    "9": [
        ".##.",
        "#..#",
        "#..#",
        ".###",
        "...#",
        "...#",
        ".##.",
        "....",
        "....",
    ],
    # Punctuation & Symbols (tight proportional 1px dots/colons for crisp kerning!)
    ".": [".", ".", ".", ".", ".", ".", "#", ".", "."],
    ",": ["..", "..", "..", "..", "..", "..", ".#", ".#", "#."],
    ":": [".", ".", "#", ".", ".", "#", ".", ".", "."],
    ";": ["..", "..", ".#", "..", "..", ".#", ".#", "#.", ".."],
    "!": ["#", "#", "#", "#", "#", ".", "#", ".", "."],
    "?": [".##.", "#..#", "...#", "..#.", "..#.", "....", "..#.", "....", "...."],
    "-": ["...", "...", "...", "###", "...", "...", "...", "...", "..."],
    "_": ["....", "....", "....", "....", "....", "....", "....", "####", "...."],
    "+": ["...", "...", ".#.", "###", ".#.", "...", "...", "...", "..."],
    "=": ["...", "...", "###", "...", "###", "...", "...", "...", "..."],
    "/": ["...#", "..#.", "..#.", ".#..", ".#..", "#...", "#...", "....", "...."],
    "\\": ["#...", ".#..", ".#..", "..#.", "..#.", "...#", "...#", "....", "...."],
    "|": ["#", "#", "#", "#", "#", "#", "#", "#", "."],
    "(": [".#", "#.", "#.", "#.", "#.", "#.", ".#", "..", ".."],
    ")": ["#.", ".#", ".#", ".#", ".#", ".#", "#.", "..", ".."],
    "[": ["##", "#.", "#.", "#.", "#.", "#.", "##", "..", ".."],
    "]": ["##", ".#", ".#", ".#", ".#", ".#", "##", "..", ".."],
    "{": [".##", ".#.", ".#.", "#..", ".#.", ".#.", ".##", "...", "..."],
    "}": ["##.", ".#.", ".#.", "..#", ".#.", ".#.", "##.", "...", "..."],
    "'": ["#", "#", ".", ".", ".", ".", ".", ".", "."],
    "\"": ["#.#", "#.#", "...", "...", "...", "...", "...", "...", "..."],
    "`": ["#.", ".#", "..", "..", "..", "..", "..", "..", ".."],
    "~": ["....", "....", ".#.#", "#.#.", "....", "....", "....", "....", "...."],
    "<": ["..#", ".#.", "#..", ".#.", "..#", "...", "...", "...", "..."],
    ">": ["#..", ".#.", "..#", ".#.", "#..", "...", "...", "...", "..."],
    "*": ["...", ".#.", "#.#", ".#.", "#.#", "...", "...", "...", "..."],
    "#": [".....", ".#.#.", "#####", ".#.#.", "#####", ".#.#.", ".....", ".....", "....."],
    "$": ["..#..", ".####", "#.#..", ".###.", "..#.#", "####.", "..#..", ".....", "....."],
    "%": ["#..#", "...#", "..#.", ".#..", ".#..", "#...", "#..#", "....", "...."],
    "&": [".##..", "#..#.", ".##..", "#.#.#", "#..#.", "#..#.", ".##.#", ".....", "....."],
    "@": [".###.", "#...#", "#.###", "#.#.#", "#.###", "#....", ".###.", ".....", "....."],
    "^": ["..#..", ".#.#.", "#...#", ".....", ".....", ".....", ".....", ".....", "....."],
    # Extended Indonesian / RPG Typography Symbols
    "\u2022": ["..", "..", "##", "##", "..", "..", "..", "..", ".."],  # • bullet
    "\u2013": ["....", "....", "....", "####", "....", "....", "....", "....", "...."],  # – en-dash
    "\u2014": [".....", ".....", ".....", "#####", ".....", ".....", ".....", ".....", "....."],  # — em-dash
    "\u2026": [".....", ".....", ".....", ".....", ".....", ".....", "#.#.#", ".....", "....."],  # … ellipsis
    "\u00d7": ["...", "...", "#.#", ".#.", "#.#", "...", "...", "...", "..."],  # × multiply
    "\u00b0": [".#.", "#.#", ".#.", "...", "...", "...", "...", "...", "..."],  # ° degree
    "\u2713": ["....#", "....#", "...#.", "#..#.", ".#.#.", "..#..", ".....", ".....", "....."],  # ✓ check
    "\u2192": [".....", "..#..", "...#.", "#####", "...#.", "..#..", ".....", ".....", "....."],  # →
    "\u2190": [".....", "..#..", ".#...", "#####", ".#...", "..#..", ".....", ".....", "....."],  # ←
    "\u2191": ["..#..", ".###.", "#.#.#", "..#..", "..#..", "..#..", ".....", ".....", "....."],  # ↑
    "\u2193": [".....", "..#..", "..#..", "..#..", "#.#.#", ".###.", "..#..", ".....", "....."],  # ↓
    "\u2018": [".#", "#.", "..", "..", "..", "..", "..", "..", ".."],  # ‘
    "\u2019": ["#", "#", ".", ".", ".", ".", ".", ".", "."],  # ’
    "\u201c": ["#.#", "#.#", "...", "...", "...", "...", "...", "...", "..."],  # “
    "\u201d": ["#.#", "#.#", "...", "...", "...", "...", "...", "...", "..."],  # ”
}


# =====================================================================
# 2. COMPACT PIXEL GLYPHS (Cap=5px/6px, x-height=4px, desc=1px -> ultra neat mini text!)
#    Layout: 7 rows total (indices 0..6):
#      0..5 = ascender/cap zone (y = +5 down to 0) -> 6px cap height
#      2..5 = lowercase x-height zone (y = +3 down to 0) -> 4px x-height (5px for e/a/s clarity!)
#      6    = descender zone (y = -1) -> 1px descender
# =====================================================================
GLYPHS_COMPACT: dict[str, list[str]] = {
    " ": ["...", "...", "...", "...", "...", "...", "...", "..."],
    "A": [".##.", "#..#", "#..#", "####", "#..#", "#..#", "....", "...."],
    "B": ["###.", "#..#", "###.", "#..#", "#..#", "###.", "....", "...."],
    "C": [".###", "#...", "#...", "#...", "#...", ".###", "....", "...."],
    "D": ["###.", "#..#", "#..#", "#..#", "#..#", "###.", "....", "...."],
    "E": ["####", "#...", "###.", "#...", "#...", "####", "....", "...."],
    "F": ["####", "#...", "###.", "#...", "#...", "#...", "....", "...."],
    "G": [".###", "#...", "#...", "#.##", "#..#", ".###", "....", "...."],
    "H": ["#..#", "#..#", "####", "#..#", "#..#", "#..#", "....", "...."],
    "I": ["###", ".#.", ".#.", ".#.", ".#.", "###", "...", "..."],
    "J": ["..##", "...#", "...#", "#..#", "#..#", ".##.", "....", "...."],
    "K": ["#..#", "#.#.", "##..", "#.#.", "#..#", "#..#", "....", "...."],
    "L": ["#...", "#...", "#...", "#...", "#...", "####", "....", "...."],
    "M": ["#...#", "##.##", "#.#.#", "#...#", "#...#", "#...#", ".....", "....."],
    "N": ["#..#", "##.#", "#.##", "#..#", "#..#", "#..#", "....", "...."],
    "O": [".##.", "#..#", "#..#", "#..#", "#..#", ".##.", "....", "...."],
    "P": ["###.", "#..#", "#..#", "###.", "#...", "#...", "....", "...."],
    "Q": [".##.", "#..#", "#..#", "#..#", "#.##", ".###", "....", "...."],
    "R": ["###.", "#..#", "###.", "#.#.", "#..#", "#..#", "....", "...."],
    "S": [".###", "#...", ".##.", "...#", "#..#", ".##.", "....", "...."],
    "T": ["###", ".#.", ".#.", ".#.", ".#.", ".#.", "...", "..."],
    "U": ["#..#", "#..#", "#..#", "#..#", "#..#", ".##.", "....", "...."],
    "V": ["#..#", "#..#", "#..#", "#..#", ".##.", ".##.", "....", "...."],
    "W": ["#...#", "#...#", "#...#", "#.#.#", "##.##", "#...#", ".....", "....."],
    "X": ["#..#", "#..#", ".##.", ".##.", "#..#", "#..#", "....", "...."],
    "Y": ["#.#", "#.#", ".#.", ".#.", ".#.", ".#.", "...", "..."],
    "Z": ["####", "...#", "..#.", ".#..", "#...", "####", "....", "...."],
    # Compact Lowercase (uniform 4px x-height rows 2..5, clean 2px descenders!)
    "a": ["....", "....", ".##.", ".###", "#..#", ".###", "....", "...."],
    "b": ["#...", "#...", "###.", "#..#", "#..#", "###.", "....", "...."],
    "c": ["....", "....", ".###", "#...", "#...", ".###", "....", "...."],
    "d": ["...#", "...#", ".###", "#..#", "#..#", ".###", "....", "...."],
    "e": ["....", "....", ".##.", "####", "#...", ".###", "....", "...."],
    "f": [".##", "#..", "###", "#..", "#..", "#..", "...", "..."],
    "g": ["....", "....", ".###", "#..#", "#..#", ".###", "...#", ".##."],
    "h": ["#...", "#...", "###.", "#..#", "#..#", "#..#", "....", "...."],
    "i": ["#", ".", "#", "#", "#", "#", ".", "."],
    "j": [".#", "..", ".#", ".#", ".#", ".#", ".#", "#."],
    "k": ["#...", "#...", "#.#.", "##..", "#.#.", "#..#", "....", "...."],
    "l": ["#", "#", "#", "#", "#", "#", ".", "."],
    "m": [".....", ".....", "##.#.", "#.#.#", "#.#.#", "#...#", ".....", "....."],
    "n": ["....", "....", "###.", "#..#", "#..#", "#..#", "....", "...."],
    "o": ["....", "....", ".##.", "#..#", "#..#", ".##.", "....", "...."],
    "p": ["....", "....", "###.", "#..#", "#..#", "###.", "#...", "#..."],
    "q": ["....", "....", ".###", "#..#", "#..#", ".###", "...#", "...#"],
    "r": ["...", "...", "#.#", "##.", "#..", "#..", "...", "..."],
    "s": ["....", "....", ".###", "##..", "..##", "###.", "....", "...."],
    "t": [".#.", "###", ".#.", ".#.", ".#.", "..#", "...", "..."],
    "u": ["....", "....", "#..#", "#..#", "#..#", ".###", "....", "...."],
    "v": ["...", "...", "#.#", "#.#", "#.#", ".#.", "...", "..."],
    "w": [".....", ".....", "#...#", "#.#.#", "#.#.#", ".#.#.", ".....", "....."],
    "x": ["...", "...", "#.#", ".#.", "#.#", "#.#", "...", "..."],
    "y": ["....", "....", "#..#", "#..#", "#..#", ".###", "...#", ".##."],
    "z": ["...", "...", "###", "..#", ".#.", "###", "...", "..."],
    # Compact Digits (tabular 4px uniform)
    "0": [".##.", "#..#", "#.##", "##.#", "#..#", ".##.", "....", "...."],
    "1": [".#.", "##.", ".#.", ".#.", ".#.", "###", "...", "..."],
    "2": [".##.", "#..#", "..#.", ".#..", "#...", "####", "....", "...."],
    "3": ["###.", "...#", ".##.", "...#", "...#", "###.", "....", "...."],
    "4": ["#..#", "#..#", "####", "...#", "...#", "...#", "....", "...."],
    "5": ["####", "#...", "###.", "...#", "#..#", ".##.", "....", "...."],
    "6": [".##.", "#...", "###.", "#..#", "#..#", ".##.", "....", "...."],
    "7": ["####", "...#", "..#.", ".#..", ".#..", ".#..", "....", "...."],
    "8": [".##.", "#..#", ".##.", "#..#", "#..#", ".##.", "....", "...."],
    "9": [".##.", "#..#", ".###", "...#", "...#", ".##.", "....", "...."],
    # Punctuation
    ".": [".", ".", ".", ".", ".", "#", ".", "."],
    ",": ["..", "..", "..", "..", "..", ".#", "#.", ".."],
    ":": [".", ".", "#", ".", "#", ".", ".", "."],
    ";": ["..", "..", ".#", "..", ".#", ".#", "#.", ".."],
    "!": ["#", "#", "#", "#", ".", "#", ".", "."],
    "?": [".##.", "#..#", "..#.", "..#.", "....", "..#.", "....", "...."],
    "-": ["...", "...", "###", "...", "...", "...", "...", "..."],
    "_": ["...", "...", "...", "...", "...", "...", "###", "..."],
    "+": ["...", ".#.", "###", ".#.", "...", "...", "...", "..."],
    "=": ["...", "###", "...", "###", "...", "...", "...", "..."],
    "/": ["..#", "..#", ".#.", ".#.", "#..", "#..", "...", "..."],
    "\\": ["#..", "#..", ".#.", ".#.", "..#", "..#", "...", "..."],
    "|": ["#", "#", "#", "#", "#", "#", ".", "."],
    "(": [".#", "#.", "#.", "#.", "#.", ".#", "..", ".."],
    ")": ["#.", ".#", ".#", ".#", ".#", "#.", "..", ".."],
    "[": ["##", "#.", "#.", "#.", "#.", "##", "..", ".."],
    "]": ["##", ".#", ".#", ".#", ".#", "##", "..", ".."],
    "'": ["#", "#", ".", ".", ".", ".", ".", "."],
    "\"": ["#.#", "#.#", "...", "...", "...", "...", "...", "..."],
    "*": ["...", "#.#", ".#.", "#.#", "...", "...", "...", "..."],
    "%": ["#.#", "..#", ".#.", "#..", "#.#", "...", "...", "..."],
    "&": [".#..", "#.#.", ".#.#", "#.#.", "#.#.", ".#.#", "....", "...."],
    "\u2022": ["..", "..", "##", "##", "..", "..", "..", ".."],
    "\u2013": ["...", "...", "###", "...", "...", "...", "...", "..."],
    "\u2014": ["....", "....", "####", "....", "....", "....", "....", "...."],
    "\u2026": [".....", ".....", ".....", ".....", ".....", "#.#.#", ".....", "....."],
    "\u00d7": ["...", "...", "#.#", ".#.", "#.#", "...", "...", "..."],
    "\u2713": ["...#", "..#.", "#.#.", ".#..", "....", "....", "....", "...."],
}


def make_bold_glyphs(src: dict[str, list[str]]) -> dict[str, list[str]]:
    """Creates a crisp pixel-bold version by smearing 1px right with handcrafted open-counter overrides."""
    out: dict[str, list[str]] = {}
    for ch, rows in src.items():
        if ch == " ":
            out[ch] = [r + "." for r in rows]
            continue
        w = len(rows[0])
        new_rows = []
        for r in rows:
            buf = ["."] * (w + 1)
            for x, c in enumerate(r):
                if c == "#":
                    buf[x] = "#"
                    buf[x + 1] = "#"
            new_rows.append("".join(buf))
        out[ch] = new_rows
    # Keep wide multi-stem letters super crisp & open in bold!
    out["m"] = [
        ".......",
        ".......",
        "###.##.",
        "##.#.##",
        "##.#.##",
        "##.#.##",
        "##.#.##",
        ".......",
        ".......",
    ]
    out["w"] = [
        ".......",
        ".......",
        "##...##",
        "##.#.##",
        "##.#.##",
        "##.#.##",
        ".##.##.",
        ".......",
        ".......",
    ]
    out["M"] = [
        "##...##",
        "###.###",
        "##.#.##",
        "##.#.##",
        "##...##",
        "##...##",
        "##...##",
        ".......",
        ".......",
    ]
    out["W"] = [
        "##...##",
        "##...##",
        "##...##",
        "##.#.##",
        "##.#.##",
        "###.###",
        "##...##",
        ".......",
        ".......",
    ]
    return out


# =====================================================================
# 3. EXACT ORTHOGONAL PIXEL-GRID CONTOUR TRACER (CW OUTER, CCW HOLES)
# =====================================================================
def bitmap_to_contours(rows: list[str], baseline_row: int, px_unit: int) -> list[list[tuple[int, int]]]:
    """
    Converts an ASCII pixel bitmap into exact watertight TrueType contours.
    Coordinate system: pixel (x, r) occupies [x, x+1] x [y, y+1]
    where y = baseline_row - r (so row == baseline_row sits on y in [0, 1]).
    """
    h = len(rows)
    w = len(rows[0]) if h else 0
    lit: set[tuple[int, int]] = set()
    for r, row in enumerate(rows):
        y = baseline_row - r
        for x, ch in enumerate(row):
            if ch == "#":
                lit.add((x, y))

    if not lit:
        return []

    # Build directed boundary segments keeping filled interior on the RIGHT
    # (which yields CW outer contours and CCW inner hole contours in Y-up TrueType!)
    edges: dict[tuple[int, int], list[tuple[int, int]]] = {}

    def add_edge(p0: tuple[int, int], p1: tuple[int, int]) -> None:
        edges.setdefault(p0, []).append(p1)

    for (x, y) in lit:
        if (x, y + 1) not in lit:  # top exposed -> left to right
            add_edge((x, y + 1), (x + 1, y + 1))
        if (x + 1, y) not in lit:  # right exposed -> top to bottom
            add_edge((x + 1, y + 1), (x + 1, y))
        if (x, y - 1) not in lit:  # bottom exposed -> right to left
            add_edge((x + 1, y), (x, y))
        if (x - 1, y) not in lit:  # left exposed -> bottom to top
            add_edge((x, y), (x, y + 1))

    # Trace closed loops; at any diagonal saddle vertex with 2 outgoing edges,
    # always turn RIGHT relative to incoming direction so loops never self-intersect!
    contours: list[list[tuple[int, int]]] = []
    remaining = {k: list(v) for k, v in edges.items()}

    while True:
        start = None
        for pt, outs in remaining.items():
            if outs:
                start = pt
                break
        if start is None:
            break

        cur = start
        nxt = remaining[cur].pop(0)
        loop = [cur]
        prev = cur
        cur = nxt

        while cur != start:
            loop.append(cur)
            outs = remaining[cur]
            if len(outs) == 1:
                nxt = outs.pop(0)
            else:
                # Incoming vector (dx, dy); right turn is (dy, -dx)
                dx, dy = cur[0] - prev[0], cur[1] - prev[1]
                right_dir = (dy, -dx)
                chosen_idx = 0
                for idx, cand in enumerate(outs):
                    if (cand[0] - cur[0], cand[1] - cur[1]) == right_dir:
                        chosen_idx = idx
                        break
                nxt = outs.pop(chosen_idx)
            prev = cur
            cur = nxt

        # Simplify collinear consecutive points
        simp: list[tuple[int, int]] = []
        n = len(loop)
        for i in range(n):
            p_prev = loop[(i - 1) % n]
            p_cur = loop[i]
            p_next = loop[(i + 1) % n]
            if (p_cur[0] - p_prev[0]) * (p_next[1] - p_cur[1]) != (p_cur[1] - p_prev[1]) * (p_next[0] - p_cur[0]):
                simp.append((p_cur[0] * px_unit, p_cur[1] * px_unit))
        if len(simp) >= 3:
            contours.append(simp)

    return contours


# =====================================================================
# 4. PURE-PYTHON STANDARDS-COMPLIANT TRUETYPE (.TTF) WRITER
# =====================================================================
def _ttf_checksum(data: bytes) -> int:
    pad = (-len(data)) % 4
    buf = data + (b"\x00" * pad)
    total = 0
    for i in range(0, len(buf), 4):
        total = (total + struct.unpack(">I", buf[i:i + 4])[0]) & 0xFFFFFFFF
    return total


def _encode_glyf_record(contours: list[list[tuple[int, int]]]) -> tuple[bytes, tuple[int, int, int, int]]:
    if not contours:
        return b"", (0, 0, 0, 0)

    pts: list[tuple[int, int]] = []
    end_pts: list[int] = []
    for c in contours:
        pts.extend(c)
        end_pts.append(len(pts) - 1)

    xs = [p[0] for p in pts]
    ys = [p[1] for p in pts]
    x_min, y_min, x_max, y_max = min(xs), min(ys), max(xs), max(ys)

    out = bytearray()
    out += struct.pack(">hhhhh", len(contours), x_min, y_min, x_max, y_max)
    for ep in end_pts:
        out += struct.pack(">H", ep)
    out += struct.pack(">H", 0)  # instructionLength = 0

    # Flags: all points are on-curve (0x01), 16-bit signed deltas for simplicity & exactness
    out += bytes([0x01] * len(pts))

    prev_x = 0
    for x, _ in pts:
        out += struct.pack(">h", x - prev_x)
        prev_x = x

    prev_y = 0
    for _, y in pts:
        out += struct.pack(">h", y - prev_y)
        prev_y = y

    while len(out) % 4 != 0:
        out += b"\x00"

    return bytes(out), (x_min, y_min, x_max, y_max)


def build_ttf(
    out_path: str,
    family_name: str,
    subfamily_name: str,
    glyph_map: dict[str, list[str]],
    baseline_row: int,
    cap_px: int,
    x_px: int,
    asc_px: int,
    desc_px: int,
    line_gap_px: int = 1,
    gap_px: int = 1,
    units_per_em: int = 1024,
    px_unit: int = 128,
    weight_class: int = 400,
) -> None:
    """Writes a rock-solid, 100% FreeType/HarfBuzz-compatible TrueType (.ttf) pixel font."""
    # Glyph 0 = .notdef (empty box), followed by sorted Unicode codepoints
    notdef_rows = [
        "####",
        "#..#",
        "#..#",
        "#..#",
        "#..#",
        "####",
    ] + ["...."] * max(0, (baseline_row + 1) - 6 + abs(desc_px))
    # Pad/trim notdef to exact row count
    target_rows = len(next(iter(glyph_map.values())))
    notdef_rows = (notdef_rows + ["...."] * target_rows)[:target_rows]

    codepoints = sorted(ord(ch) for ch in glyph_map.keys())
    glyph_entries: list[tuple[int | None, list[str]]] = [(None, notdef_rows)]
    for cp in codepoints:
        glyph_entries.append((cp, glyph_map[chr(cp)]))

    num_glyphs = len(glyph_entries)

    glyf_chunks: list[bytes] = []
    loca_offsets: list[int] = []
    hmtx_records: list[tuple[int, int]] = []
    cur_offset = 0

    g_xmin, g_ymin, g_xmax, g_ymax = 32767, 32767, -32768, -32768
    max_pts = 0
    max_contours = 0
    max_adv = 0

    for cp, rows in glyph_entries:
        contours = bitmap_to_contours(rows, baseline_row, px_unit)
        rec, (x0, y0, x1, y1) = _encode_glyf_record(contours)
        loca_offsets.append(cur_offset)
        glyf_chunks.append(rec)
        cur_offset += len(rec)

        w_px = len(rows[0]) if rows else 3
        adv = (w_px + (0 if cp == 32 else gap_px)) * px_unit
        lsb = x0 if contours else 0
        hmtx_records.append((adv, lsb))
        max_adv = max(max_adv, adv)

        if contours:
            g_xmin = min(g_xmin, x0)
            g_ymin = min(g_ymin, y0)
            g_xmax = max(g_xmax, x1)
            g_ymax = max(g_ymax, y1)
            max_pts = max(max_pts, sum(len(c) for c in contours))
            max_contours = max(max_contours, len(contours))

    loca_offsets.append(cur_offset)

    if g_xmin > g_xmax:
        g_xmin = g_ymin = g_xmax = g_ymax = 0

    ascender = asc_px * px_unit
    descender = desc_px * px_unit  # negative!
    line_gap = line_gap_px * px_unit

    # --- glyf ---
    tbl_glyf = b"".join(glyf_chunks)

    # --- loca (format 1: 32-bit offsets) ---
    tbl_loca = b"".join(struct.pack(">I", off) for off in loca_offsets)

    # --- hmtx ---
    tbl_hmtx = b"".join(struct.pack(">Hh", adv, lsb) for adv, lsb in hmtx_records)

    # --- maxp (v1.0) ---
    tbl_maxp = struct.pack(
        ">IH H H H H H H H H H H H H H",
        0x00010000,
        num_glyphs,
        max_pts,
        max_contours,
        0, 0, 2, 0, 0, 0, 0, 0, 0, 0, 0,
    )

    # --- hhea ---
    tbl_hhea = struct.pack(
        ">IhhhHhhh hhh hhhh h H",
        0x00010000,
        ascender,
        descender,
        line_gap,
        max_adv,
        g_xmin,
        0,
        g_xmax,
        1, 0, 0,
        0, 0, 0, 0,
        0,
        num_glyphs,
    )

    # --- cmap (Format 4 segments) ---
    # Group consecutive codepoints with consecutive glyph IDs into Format 4 segments
    cp_to_gid = {cp: gid for gid, (cp, _) in enumerate(glyph_entries) if cp is not None}
    segments: list[tuple[int, int, int]] = []  # (start_cp, end_cp, id_delta)
    i = 0
    while i < len(codepoints):
        s_cp = codepoints[i]
        s_gid = cp_to_gid[s_cp]
        e_cp = s_cp
        while i + 1 < len(codepoints) and codepoints[i + 1] == e_cp + 1 and cp_to_gid[codepoints[i + 1]] == s_gid + (codepoints[i + 1] - s_cp):
            i += 1
            e_cp = codepoints[i]
        segments.append((s_cp, e_cp, (s_gid - s_cp) & 0xFFFF))
        i += 1
    segments.append((0xFFFF, 0xFFFF, 1))

    seg_count = len(segments)
    seg_count_x2 = seg_count * 2
    search_range = 2 * (1 << (seg_count.bit_length() - 1))
    entry_selector = seg_count.bit_length() - 1
    range_shift = seg_count_x2 - search_range

    fmt4 = bytearray()
    fmt4 += struct.pack(">HHHHHHH", 4, 0, 0, seg_count_x2, search_range, entry_selector, range_shift)
    for _, e_cp, _ in segments:
        fmt4 += struct.pack(">H", e_cp)
    fmt4 += struct.pack(">H", 0)  # reservedPad
    for s_cp, _, _ in segments:
        fmt4 += struct.pack(">H", s_cp)
    for _, _, delta in segments:
        fmt4 += struct.pack(">H", delta)
    for _ in segments:
        fmt4 += struct.pack(">H", 0)  # idRangeOffset = 0
    struct.pack_into(">H", fmt4, 2, len(fmt4))
    fmt4_bytes = bytes(fmt4)

    # Two cmap encoding records pointing to the same Format 4 subtable (Unicode BMP 0/3 & Windows BMP 3/1)
    subtable_off = 4 + 2 * 8
    tbl_cmap = struct.pack(">HH", 0, 2)
    tbl_cmap += struct.pack(">HHI", 0, 3, subtable_off)
    tbl_cmap += struct.pack(">HHI", 3, 1, subtable_off)
    tbl_cmap += fmt4_bytes

    # --- OS/2 (version 4) ---
    avg_w = sum(a for a, _ in hmtx_records[1:]) // max(1, len(hmtx_records) - 1)
    is_bold = weight_class >= 700
    fs_sel = (0x0020 if is_bold else 0x0040) | 0x0080  # USE_TYPO_METRICS | REGULAR/BOLD
    tbl_os2 = struct.pack(
        ">HhHH H hhhh hhhh hhh 10s IIII 4s HHH hhh HH II hh HHH",
        4,                  # version
        avg_w,              # xAvgCharWidth
        weight_class,       # usWeightClass
        5,                  # usWidthClass (medium)
        0,                  # fsType (installable)
        units_per_em // 2, units_per_em // 2, 0, units_per_em // 4,
        units_per_em // 2, units_per_em // 2, 0, units_per_em // 2,
        px_unit, (cap_px // 2) * px_unit, 0,
        bytes([2, 0, 5, 3, 0, 0, 0, 0, 0, 0]),  # panose
        0x00000001, 0, 0, 0,  # ulUnicodeRange1..4 (Basic Latin)
        b"UNTD",            # achVendID
        fs_sel,
        min(codepoints),
        min(0xFFFF, max(codepoints)),
        ascender,
        descender,
        line_gap,
        ascender,
        abs(descender),
        0x00000001, 0,      # ulCodePageRange1..2
        x_px * px_unit,     # sxHeight
        cap_px * px_unit,   # sCapHeight
        0,                  # usDefaultChar
        32,                 # usBreakChar
        1,                  # usMaxContext
    )

    # --- name ---
    ps_name = (family_name + "-" + subfamily_name).replace(" ", "")
    full_name = family_name if subfamily_name == "Regular" else f"{family_name} {subfamily_name}"
    name_strings = {
        0: "Copyright Petualang Untidar Team",
        1: family_name,
        2: subfamily_name,
        3: f"UNTD:{ps_name}:1.0",
        4: full_name,
        5: "Version 1.000",
        6: ps_name,
    }
    name_records: list[tuple[int, int, int, int, bytes]] = []
    for nid, text in sorted(name_strings.items()):
        # Mac Roman (1, 0, 0)
        name_records.append((1, 0, 0, nid, text.encode("ascii", errors="replace")))
        # Windows UTF-16BE (3, 1, 0x0409)
        name_records.append((3, 1, 0x0409, nid, text.encode("utf-16-be")))
    name_records.sort(key=lambda r: (r[0], r[1], r[2], r[3]))

    str_blob = bytearray()
    rec_blob = bytearray()
    for pid, eid, lid, nid, raw in name_records:
        rec_blob += struct.pack(">HHHHHH", pid, eid, lid, nid, len(raw), len(str_blob))
        str_blob += raw
    str_offset = 6 + len(rec_blob)
    tbl_name = struct.pack(">HHH", 0, len(name_records), str_offset) + bytes(rec_blob) + bytes(str_blob)

    # --- post (format 3.0) ---
    tbl_post = struct.pack(">IiiHIIIII", 0x00030000, 0, -px_unit, px_unit, 0, 0, 0, 0, 0)

    # --- head (checksumAdjustment filled after full assembly) ---
    def make_head(cs_adj: int) -> bytes:
        return struct.pack(
            ">IIIIHHQQhhhhHHhhh",
            0x00010000,         # version
            0x00010000,         # fontRevision
            cs_adj,             # checkSumAdjustment
            0x5F0F3CF5,         # magicNumber
            0x000B,             # flags (baseline y=0, lsb x=0, integer ppem)
            units_per_em,
            0, 0,               # created, modified
            g_xmin, g_ymin, g_xmax, g_ymax,
            0x0001 if is_bold else 0x0000,
            8,                  # lowestRecPPEM
            2,                  # fontDirectionHint
            1,                  # indexToLocFormat (long 32-bit)
            0,                  # glyphDataFormat
        )

    tables = {
        b"OS/2": tbl_os2,
        b"cmap": tbl_cmap,
        b"glyf": tbl_glyf,
        b"head": make_head(0),
        b"hhea": tbl_hhea,
        b"hmtx": tbl_hmtx,
        b"loca": tbl_loca,
        b"maxp": tbl_maxp,
        b"name": tbl_name,
        b"post": tbl_post,
    }

    sorted_tags = sorted(tables.keys())
    num_tables = len(sorted_tags)
    max_pow2 = 1 << (num_tables.bit_length() - 1)
    s_range = max_pow2 * 16
    e_sel = num_tables.bit_length() - 1
    r_shift = num_tables * 16 - s_range

    header = struct.pack(">IHHHH", 0x00010000, num_tables, s_range, e_sel, r_shift)
    offset = 12 + num_tables * 16
    directory = bytearray()
    body = bytearray()
    head_offset_in_file = 0

    for tag in sorted_tags:
        raw = tables[tag]
        cs = _ttf_checksum(raw)
        if tag == b"head":
            head_offset_in_file = offset
        directory += struct.pack(">4sIII", tag, cs, offset, len(raw))
        pad = (-len(raw)) % 4
        body += raw + (b"\x00" * pad)
        offset += len(raw) + pad

    full = bytearray(header + directory + body)
    total_cs = _ttf_checksum(bytes(full))
    cs_adj = (0xB1B0AFBA - total_cs) & 0xFFFFFFFF
    struct.pack_into(">I", full, head_offset_in_file + 8, cs_adj)

    with open(out_path, "wb") as f:
        f.write(full)


def write_godot_font_import(ttf_rel_path: str) -> None:
    """
    Writes Godot 4 crisp pixel-art .import configuration for a .ttf font:
      - antialiasing = 0 (NONE — 100% crisp 1-bit pixel edges!)
      - hinting = 0 (NONE — preserves exact integer pixel coordinates!)
      - subpixel_positioning = 0 (DISABLED — strict integer pixel snap!)
      - multichannel_signed_distance_field = false
      - generate_mipmaps = false
      - oversampling = 1.0
    """
    abs_ttf = os.path.join(ROOT, ttf_rel_path)
    imp_path = abs_ttf + ".import"
    content = f"""[remap]

importer="font_data_dynamic"
type="FontFile"
valid=true

[deps]

source_file="res://{ttf_rel_path}"

[params]

Fallbacks=[]
compress=true
preload=[]
language_support={{}}
script_support={{}}
opentype_features={{}}
allow_system_fallback=true
force_autohinter=false
modulate_color_glyphs=false
hinting=0
subpixel_positioning=0
keep_rounding_remainders=true
antialiasing=0
multichannel_signed_distance_field=false
msdf_pixel_range=8
msdf_size=48
generate_mipmaps=false
disable_embedded_bitmaps=true
oversampling=1.0
"""
    with open(imp_path, "w", encoding="utf-8") as f:
        f.write(content)


def render_specimen_preview() -> None:
    """Renders a 3x-zoomed pixel preview of all 3 fonts on dark & light backgrounds."""
    im = Image.new("RGBA", (620, 290), (20, 24, 38, 255))
    d = ImageDraw.Draw(im)

    def draw_bitmap_text(
        text: str,
        x0: int,
        y0: int,
        gmap: dict[str, list[str]],
        color: tuple,
        outline: tuple | None = None,
        gap: int = 1,
    ) -> None:
        cx = x0
        for ch in text:
            rows = gmap.get(ch, gmap["?"])
            if outline:
                for ry, row in enumerate(rows):
                    for rx, cell in enumerate(row):
                        if cell == "#":
                            for ox, oy in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                                d.point((cx + rx + ox, y0 + ry + oy), fill=outline)
            for ry, row in enumerate(rows):
                for rx, cell in enumerate(row):
                    if cell == "#":
                        d.point((cx + rx, y0 + ry), fill=color)
            cx += len(rows[0]) + (0 if ch == " " else gap)

    bold_map = make_bold_glyphs(GLYPHS_REGULAR)

    # Dark UI panel swatch
    d.rectangle([10, 10, 610, 168], fill=(22, 28, 44, 255), outline=(92, 112, 152, 255))
    draw_bitmap_text("PETUALANG UNTIDAR - Bold 8px", 20, 20, bold_map, (255, 228, 102, 255), (10, 12, 22, 255))
    draw_bitmap_text("Kampus Tuguran UNTIDAR (Regular 8px)", 20, 38, GLYPHS_REGULAR, (255, 240, 174, 255), (10, 12, 22, 255))
    draw_bitmap_text("Lv.1  HP 100/100  STA 100/100  EXP 0/100  [K] Potion x3", 20, 56, GLYPHS_REGULAR, (242, 246, 255, 255))
    draw_bitmap_text("Selamat datang di Gerbang Utama Kampus Tuguran!", 20, 74, GLYPHS_REGULAR, (236, 240, 248, 255))
    draw_bitmap_text("ABCDEFGHIJKLMNOPQRSTUVWXYZ abcdefghijklmnopqrstuvwxyz", 20, 92, GLYPHS_REGULAR, (206, 224, 248, 255))
    draw_bitmap_text("0123456789 !?.,:;-+=/()[]\"' • — ✓ → [E] Masuk GKU", 20, 110, GLYPHS_REGULAR, (172, 236, 184, 255))
    draw_bitmap_text("Compact 6px: GKU dr. H. R. Suparsono | Fakultas Ekonomi | Masjid Kampus", 20, 132, GLYPHS_COMPACT, (255, 244, 198, 255), (10, 12, 22, 255))
    draw_bitmap_text("Compact HUD: Lv.1 HP 100/100 STA 100/100 EXP 0/100 [ESC] Pause", 20, 148, GLYPHS_COMPACT, (240, 246, 255, 255))

    # Bright sunlit grass/plaza readability swatch (with 1px outline)
    d.rectangle([10, 178, 610, 280], fill=(118, 168, 86, 255), outline=(66, 98, 48, 255))
    d.rectangle([310, 178, 610, 280], fill=(228, 234, 242, 255), outline=(140, 152, 168, 255))
    draw_bitmap_text("GKU dr. H. R. Suparsono", 24, 194, GLYPHS_COMPACT, (255, 246, 206, 255), (18, 22, 36, 255))
    draw_bitmap_text("Fakultas Ekonomi", 330, 194, GLYPHS_COMPACT, (255, 246, 206, 255), (18, 22, 36, 255))
    draw_bitmap_text("[E] Masuk GKU dr. H. R. Suparsono", 24, 218, GLYPHS_REGULAR, (255, 234, 96, 255), (16, 20, 32, 255))
    draw_bitmap_text("Kampus Tuguran UNTIDAR", 330, 218, GLYPHS_REGULAR, (255, 242, 172, 255), (16, 20, 32, 255))
    draw_bitmap_text("Pos Masuk  •  Perpustakaan  •  Masjid Kampus", 24, 246, GLYPHS_COMPACT, (255, 255, 255, 255), (18, 22, 36, 255))

    # Scale 2x nearest so specimen is effortlessly readable
    im_2x = im.resize((im.width * 2, im.height * 2), Image.Resampling.NEAREST)
    im_2x.save(PREVIEW_PATH)


def main() -> None:
    bold_glyphs = make_bold_glyphs(GLYPHS_REGULAR)

    # 1. Primary 5x7 Proportional Pixel Font (native 8px -> 1px = 128 units; crisp 2x at 16px!)
    build_ttf(
        out_path=os.path.join(FONT_DIR, "untidar_pixel.ttf"),
        family_name="Untidar Pixel",
        subfamily_name="Regular",
        glyph_map=GLYPHS_REGULAR,
        baseline_row=6,
        cap_px=7,
        x_px=5,
        asc_px=7,
        desc_px=-2,
        line_gap_px=1,
        gap_px=1,
        units_per_em=1024,
        px_unit=128,
        weight_class=400,
    )
    write_godot_font_import("assets/fonts/untidar_pixel.ttf")

    # 2. Bold Display Pixel Font (native 8px & 16px)
    build_ttf(
        out_path=os.path.join(FONT_DIR, "untidar_pixel_bold.ttf"),
        family_name="Untidar Pixel Bold",
        subfamily_name="Bold",
        glyph_map=bold_glyphs,
        baseline_row=6,
        cap_px=7,
        x_px=5,
        asc_px=7,
        desc_px=-2,
        line_gap_px=1,
        gap_px=1,
        units_per_em=1024,
        px_unit=128,
        weight_class=700,
    )
    write_godot_font_import("assets/fonts/untidar_pixel_bold.ttf")

    # 3. Compact 4x6 Mini Pixel Font (native 8px -> 1px = 128 units; crisp compact nameplates & HUD!)
    build_ttf(
        out_path=os.path.join(FONT_DIR, "untidar_pixel_compact.ttf"),
        family_name="Untidar Pixel Compact",
        subfamily_name="Regular",
        glyph_map=GLYPHS_COMPACT,
        baseline_row=5,
        cap_px=6,
        x_px=4,
        asc_px=6,
        desc_px=-2,
        line_gap_px=1,
        gap_px=1,
        units_per_em=1024,
        px_unit=128,
        weight_class=400,
    )
    write_godot_font_import("assets/fonts/untidar_pixel_compact.ttf")

    render_specimen_preview()
    print(f"[OK] Generated 3 pixel TrueType fonts in {FONT_DIR} + specimen: {PREVIEW_PATH}")


if __name__ == "__main__":
    main()
