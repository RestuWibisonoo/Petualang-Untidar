#!/usr/bin/env python3
"""
generate_wave18_audio.py
Synthesizes 4 classic Ragnarok-inspired biome BGM loops (.ogg) and 3 crisp
pixel-retro SFX (.wav) for Wave 18 of Petualang Untidar.
"""

import math
import os
import random
import sys

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
if SCRIPT_DIR not in sys.path:
    sys.path.insert(0, SCRIPT_DIR)

from generate_audio_assets import (  # noqa: E402
    BGM_DIR,
    SFX_DIR,
    SR_BGM,
    SR_SFX,
    lowpass,
    mix_drum,
    mix_note,
    note_hz,
    write_ogg,
    write_wav,
)


def generate_bgm_ro_plains() -> None:
    """Greenwind Plains — Cheerful, breezy Prontera-field pastoral melody in D Major."""
    bpm = 128.0
    beat = 60.0 / bpm
    bars = 8
    total_s = bars * 4 * beat
    buf = [0.0] * int(total_s * SR_BGM)
    rng = random.Random(1801)

    chords = [
        ("D3", ["D4", "F#4", "A4", "D5"]),
        ("A2", ["C#4", "E4", "A4", "C#5"]),
        ("B2", ["D4", "F#4", "B4", "D5"]),
        ("F#2", ["C#4", "F#4", "A4", "C#5"]),
        ("G2", ["B3", "D4", "G4", "B4"]),
        ("D3", ["D4", "F#4", "A4", "D5"]),
        ("E2", ["E4", "G4", "B4", "E5"]),
        ("A2", ["E4", "A4", "C#5", "E5"]),
    ]
    melody = [
        (0.0, 0.5, "F#5"), (0.5, 0.5, "A5"), (1.0, 1.0, "D6"), (2.0, 0.5, "C#6"), (2.5, 0.5, "B5"), (3.0, 1.0, "A5"),
        (4.0, 1.0, "E5"), (5.0, 0.5, "F#5"), (5.5, 0.5, "G5"), (6.0, 1.5, "A5"), (7.5, 0.5, "G5"),
        (8.0, 1.0, "F#5"), (9.0, 0.5, "E5"), (9.5, 0.5, "D5"), (10.0, 1.0, "B4"), (11.0, 1.0, "D5"),
        (12.0, 1.5, "C#5"), (13.5, 0.5, "D5"), (14.0, 2.0, "E5"),
        (16.0, 0.5, "G5"), (16.5, 0.5, "A5"), (17.0, 1.0, "B5"), (18.0, 0.5, "A5"), (18.5, 0.5, "G5"), (19.0, 1.0, "F#5"),
        (20.0, 1.0, "A5"), (21.0, 0.5, "G5"), (21.5, 0.5, "F#5"), (22.0, 1.5, "D5"), (23.5, 0.5, "F#5"),
        (24.0, 1.0, "G5"), (25.0, 0.5, "F#5"), (25.5, 0.5, "E5"), (26.0, 1.0, "D5"), (27.0, 1.0, "B4"),
        (28.0, 1.0, "C#5"), (29.0, 1.0, "E5"), (30.0, 1.5, "A5"),
    ]

    for bar_idx, (bass_n, arp) in enumerate(chords):
        t0 = bar_idx * 4 * beat
        for step, off_b in [(0, 0.0), (1, 1.5), (2, 2.0), (3, 3.0)]:
            f = note_hz(bass_n) * (1.5 if step == 2 else 1.0)
            mix_note(buf, SR_BGM, t0 + off_b * beat, 0.45 * beat, f, "tri", 0.30, a=0.01, d=0.06, s=0.6, r=0.05)
        for s in range(8):
            mix_note(buf, SR_BGM, t0 + s * 0.5 * beat, 0.42 * beat, note_hz(arp[s % 4]), "bell", 0.11, a=0.008, d=0.09, s=0.30, r=0.06)
        mix_drum(buf, SR_BGM, t0 + 0.0 * beat, "kick", 0.20, rng)
        mix_drum(buf, SR_BGM, t0 + 2.0 * beat, "kick", 0.16, rng)
        mix_drum(buf, SR_BGM, t0 + 1.0 * beat, "hat", 0.09, rng)
        mix_drum(buf, SR_BGM, t0 + 3.0 * beat, "hat", 0.09, rng)

    for b_start, b_dur, n in melody:
        mix_note(buf, SR_BGM, b_start * beat, b_dur * beat * 0.94, note_hz(n), "pulse25", 0.22, a=0.012, d=0.09, s=0.58, r=0.08, vibrato_hz=5.2, vibrato_depth=0.004)
        mix_note(buf, SR_BGM, b_start * beat, b_dur * beat * 0.90, note_hz(n) * 0.5, "sine", 0.10, a=0.02, d=0.10, s=0.5, r=0.08)

    buf = lowpass(buf, 4800.0, SR_BGM)
    write_ogg(os.path.join(BGM_DIR, "bgm_ro_plains.ogg"), buf, SR_BGM, peak_gain=0.54)


def generate_bgm_ro_forest() -> None:
    """Moonshade Forest & Crypt — Mystical pentatonic bamboo flute & harp in E Minor."""
    bpm = 100.0
    beat = 60.0 / bpm
    bars = 8
    total_s = bars * 4 * beat
    buf = [0.0] * int(total_s * SR_BGM)
    rng = random.Random(1802)

    chords = [
        ("E2", ["E4", "G4", "B4", "D5"]),
        ("D2", ["D4", "G4", "A4", "D5"]),
        ("C2", ["E4", "G4", "B4", "E5"]),
        ("B1", ["D4", "F#4", "A4", "B4"]),
        ("E2", ["E4", "B4", "D5", "G5"]),
        ("A2", ["E4", "A4", "C5", "E5"]),
        ("D2", ["D4", "F#4", "A4", "D5"]),
        ("E2", ["E4", "G4", "B4", "E5"]),
    ]
    melody = [
        (0.0, 1.5, "E5"), (1.5, 0.5, "G5"), (2.0, 1.0, "A5"), (3.0, 1.0, "B5"),
        (4.0, 1.5, "A5"), (5.5, 0.5, "G5"), (6.0, 2.0, "D5"),
        (8.0, 1.0, "E5"), (9.0, 1.0, "G5"), (10.0, 1.0, "B5"), (11.0, 1.0, "D6"),
        (12.0, 2.5, "B5"), (14.5, 1.5, "A5"),
        (16.0, 1.5, "G5"), (17.5, 0.5, "A5"), (18.0, 1.0, "B5"), (19.0, 1.0, "G5"),
        (20.0, 1.5, "E5"), (21.5, 0.5, "D5"), (22.0, 2.0, "E5"),
        (24.0, 1.0, "D5"), (25.0, 1.0, "E5"), (26.0, 1.0, "G5"), (27.0, 1.0, "A5"),
        (28.0, 3.2, "E5"),
    ]

    for bar_idx, (bass_n, harp) in enumerate(chords):
        t0 = bar_idx * 4 * beat
        mix_note(buf, SR_BGM, t0, 3.8 * beat, note_hz(bass_n), "sine", 0.28, a=0.06, d=0.22, s=0.72, r=0.28)
        for s in range(8):
            an = harp[s % 4]
            mix_note(buf, SR_BGM, t0 + s * 0.5 * beat, 0.85 * beat, note_hz(an), "bell", 0.14, a=0.008, d=0.18, s=0.28, r=0.14)
        # Subtle wooden taiko/shaker pulse
        mix_drum(buf, SR_BGM, t0 + 0.0 * beat, "kick", 0.14, rng)
        mix_drum(buf, SR_BGM, t0 + 2.5 * beat, "hat", 0.06, rng)

    for b_start, b_dur, n in melody:
        # Breathy flute = sine + gentle tri overtone + expressive vibrato
        mix_note(buf, SR_BGM, b_start * beat, b_dur * beat * 0.96, note_hz(n), "sine", 0.28, a=0.045, d=0.12, s=0.70, r=0.16, vibrato_hz=5.4, vibrato_depth=0.007)
        mix_note(buf, SR_BGM, b_start * beat, b_dur * beat * 0.92, note_hz(n), "tri", 0.11, a=0.05, d=0.12, s=0.50, r=0.14, vibrato_hz=5.4, vibrato_depth=0.007)

    buf = lowpass(buf, 3800.0, SR_BGM)
    write_ogg(os.path.join(BGM_DIR, "bgm_ro_forest.ogg"), buf, SR_BGM, peak_gain=0.52)


def generate_bgm_ro_desert() -> None:
    """Sunscorch Ruins & Pyramid — Exotic Morocc-style Phrygian Dominant desert groove."""
    bpm = 118.0
    beat = 60.0 / bpm
    bars = 8
    total_s = bars * 4 * beat
    buf = [0.0] * int(total_s * SR_BGM)
    rng = random.Random(1803)

    # D Phrygian Dominant (D - Eb - F# - G - A - Bb - C)
    chords = [
        ("D2", ["D4", "F#4", "A4"]),
        ("Eb2", ["Eb4", "G4", "Bb4"]),
        ("D2", ["D4", "F#4", "A4"]),
        ("C2", ["C4", "E4", "G4"]),
        ("D2", ["D4", "F#4", "A4"]),
        ("G2", ["G4", "Bb4", "D5"]),
        ("Eb2", ["Eb4", "G4", "Bb4"]),
        ("A2", ["C#4", "E4", "A4"]),
    ]
    melody = [
        (0.0, 0.75, "D5"), (0.75, 0.25, "Eb5"), (1.0, 1.0, "F#5"), (2.0, 0.5, "G5"), (2.5, 0.5, "F#5"), (3.0, 1.0, "Eb5"),
        (4.0, 1.0, "G5"), (5.0, 0.5, "F#5"), (5.5, 0.5, "Eb5"), (6.0, 2.0, "D5"),
        (8.0, 0.5, "A5"), (8.5, 0.5, "Bb5"), (9.0, 1.0, "A5"), (10.0, 0.5, "G5"), (10.5, 0.5, "F#5"), (11.0, 1.0, "Eb5"),
        (12.0, 1.5, "F#5"), (13.5, 0.5, "Eb5"), (14.0, 2.0, "D5"),
        (16.0, 0.75, "D5"), (16.75, 0.25, "F#5"), (17.0, 1.0, "A5"), (18.0, 0.5, "Bb5"), (18.5, 0.5, "A5"), (19.0, 1.0, "G5"),
        (20.0, 1.0, "Bb5"), (21.0, 0.5, "A5"), (21.5, 0.5, "G5"), (22.0, 1.5, "F#5"), (23.5, 0.5, "G5"),
        (24.0, 1.0, "Eb5"), (25.0, 0.5, "F#5"), (25.5, 0.5, "G5"), (26.0, 1.0, "F#5"), (27.0, 1.0, "Eb5"),
        (28.0, 1.5, "E5"), (29.5, 0.5, "F#5"), (30.0, 1.5, "A5"),
    ]

    for bar_idx, (bass_n, triad) in enumerate(chords):
        t0 = bar_idx * 4 * beat
        for off_b, mult in [(0.0, 1.0), (1.0, 1.5), (1.5, 1.0), (2.5, 1.0), (3.0, 1.5)]:
            mix_note(buf, SR_BGM, t0 + off_b * beat, 0.42 * beat, note_hz(bass_n) * mult, "tri", 0.32, a=0.008, d=0.07, s=0.52, r=0.05)
        # Oud rhythmic plucks
        for s in [0.0, 0.5, 1.5, 2.0, 3.0, 3.5]:
            cn = triad[int(s * 2) % len(triad)]
            mix_note(buf, SR_BGM, t0 + s * beat, 0.30 * beat, note_hz(cn), "saw", 0.085, a=0.004, d=0.07, s=0.22, r=0.04)
        # Darabuka-style groove
        mix_drum(buf, SR_BGM, t0 + 0.0 * beat, "kick", 0.24, rng)
        mix_drum(buf, SR_BGM, t0 + 1.5 * beat, "snare", 0.14, rng)
        mix_drum(buf, SR_BGM, t0 + 2.0 * beat, "kick", 0.18, rng)
        mix_drum(buf, SR_BGM, t0 + 3.0 * beat, "snare", 0.15, rng)
        mix_drum(buf, SR_BGM, t0 + 0.5 * beat, "hat", 0.08, rng)
        mix_drum(buf, SR_BGM, t0 + 2.5 * beat, "hat", 0.08, rng)

    for b_start, b_dur, n in melody:
        mix_note(buf, SR_BGM, b_start * beat, b_dur * beat * 0.94, note_hz(n), "pulse25", 0.23, a=0.015, d=0.08, s=0.58, r=0.07, vibrato_hz=6.0, vibrato_depth=0.008)

    buf = lowpass(buf, 4400.0, SR_BGM)
    write_ogg(os.path.join(BGM_DIR, "bgm_ro_desert.ogg"), buf, SR_BGM, peak_gain=0.55)


def generate_bgm_endless_spire() -> None:
    """Endless Spire 10F — Heroic dramatic tower climb theme in C Minor / Eb Major."""
    bpm = 136.0
    beat = 60.0 / bpm
    bars = 8
    total_s = bars * 4 * beat
    buf = [0.0] * int(total_s * SR_BGM)
    rng = random.Random(1804)

    chords = [
        ("C2", ["C4", "Eb4", "G4", "C5"]),
        ("Ab1", ["C4", "Eb4", "Ab4", "C5"]),
        ("Bb1", ["D4", "F4", "Bb4", "D5"]),
        ("G1", ["D4", "G4", "B4", "D5"]),
        ("C2", ["C4", "Eb4", "G4", "C5"]),
        ("F2", ["C4", "F4", "Ab4", "C5"]),
        ("Ab1", ["Eb4", "Ab4", "C5", "Eb5"]),
        ("G1", ["D4", "G4", "B4", "D5"]),
    ]
    melody = [
        (0.0, 0.75, "C5"), (0.75, 0.25, "D5"), (1.0, 1.0, "Eb5"), (2.0, 1.0, "G5"), (3.0, 1.0, "F5"),
        (4.0, 1.5, "Eb5"), (5.5, 0.5, "D5"), (6.0, 2.0, "C5"),
        (8.0, 0.75, "D5"), (8.75, 0.25, "Eb5"), (9.0, 1.0, "F5"), (10.0, 1.0, "Bb5"), (11.0, 1.0, "Ab5"),
        (12.0, 1.5, "G5"), (13.5, 0.5, "F5"), (14.0, 2.0, "G5"),
        (16.0, 0.5, "C6"), (16.5, 0.5, "Bb5"), (17.0, 1.0, "G5"), (18.0, 0.5, "Ab5"), (18.5, 0.5, "G5"), (19.0, 1.0, "Eb5"),
        (20.0, 1.0, "F5"), (21.0, 0.5, "G5"), (21.5, 0.5, "Ab5"), (22.0, 2.0, "C6"),
        (24.0, 1.0, "Eb6"), (25.0, 1.0, "D6"), (26.0, 1.0, "C6"), (27.0, 1.0, "Ab5"),
        (28.0, 1.5, "G5"), (29.5, 0.5, "A5"), (30.0, 1.8, "B5"),
    ]

    for bar_idx, (bass_n, arp) in enumerate(chords):
        t0 = bar_idx * 4 * beat
        # Driving 8th-note heroic bass
        for s in range(8):
            oct_m = 2.0 if (s % 2 == 1) else 1.0
            mix_note(buf, SR_BGM, t0 + s * 0.5 * beat, 0.42 * beat, note_hz(bass_n) * oct_m, "saw", 0.20, a=0.005, d=0.05, s=0.55, r=0.03)
        for s in range(8):
            mix_note(buf, SR_BGM, t0 + s * 0.5 * beat, 0.36 * beat, note_hz(arp[s % 4]), "bell", 0.11, a=0.005, d=0.06, s=0.35, r=0.04)
        mix_drum(buf, SR_BGM, t0 + 0.0 * beat, "kick", 0.26, rng)
        mix_drum(buf, SR_BGM, t0 + 1.0 * beat, "snare", 0.18, rng)
        mix_drum(buf, SR_BGM, t0 + 2.0 * beat, "kick", 0.24, rng)
        mix_drum(buf, SR_BGM, t0 + 2.5 * beat, "kick", 0.16, rng)
        mix_drum(buf, SR_BGM, t0 + 3.0 * beat, "snare", 0.20, rng)
        for s in range(8):
            mix_drum(buf, SR_BGM, t0 + s * 0.5 * beat, "hat", 0.08, rng)

    for b_start, b_dur, n in melody:
        mix_note(buf, SR_BGM, b_start * beat, b_dur * beat * 0.94, note_hz(n), "square", 0.21, a=0.01, d=0.07, s=0.62, r=0.06, vibrato_hz=5.8, vibrato_depth=0.005)
        mix_note(buf, SR_BGM, b_start * beat, b_dur * beat * 0.90, note_hz(n), "bell", 0.14, a=0.008, d=0.08, s=0.45, r=0.08)

    buf = lowpass(buf, 5200.0, SR_BGM)
    write_ogg(os.path.join(BGM_DIR, "bgm_endless_spire.ogg"), buf, SR_BGM, peak_gain=0.56)


def generate_sfx_wave18() -> None:
    # 1. sfx_card_drop.wav — Iconic sparkling crystal harp chime arpeggio!
    dur = 0.78
    buf = [0.0] * int(dur * SR_SFX)
    notes = [("C6", 0.00), ("E6", 0.055), ("G6", 0.11), ("B6", 0.165), ("C7", 0.22), ("E7", 0.29), ("G7", 0.36)]
    for name, t0 in notes:
        f = note_hz(name)
        mix_note(buf, SR_SFX, t0, 0.38, f, "bell", 0.34, a=0.004, d=0.14, s=0.18, r=0.18)
        mix_note(buf, SR_SFX, t0, 0.28, f * 2.0, "sine", 0.12, a=0.004, d=0.10, s=0.12, r=0.12)
    write_wav(os.path.join(SFX_DIR, "sfx_card_drop.wav"), buf, SR_SFX, peak_gain=0.78)

    # 2. sfx_pet_happy.wav — Cute bouncy chirp + sparkle!
    dur = 0.44
    buf = [0.0] * int(dur * SR_SFX)
    for k in range(int(0.18 * SR_SFX)):
        t = k / SR_SFX
        f = 580.0 + 520.0 * math.sin((t / 0.18) * math.pi * 0.85)
        env = math.sin((t / 0.18) * math.pi)
        buf[k] += math.sin(2.0 * math.pi * f * t) * env * 0.55
    mix_note(buf, SR_SFX, 0.14, 0.12, note_hz("A5"), "bell", 0.35, a=0.005, d=0.05, s=0.35, r=0.05)
    mix_note(buf, SR_SFX, 0.22, 0.20, note_hz("D6"), "bell", 0.42, a=0.005, d=0.08, s=0.35, r=0.08)
    write_wav(os.path.join(SFX_DIR, "sfx_pet_happy.wav"), buf, SR_SFX, peak_gain=0.74)

    # 3. sfx_fishing_splash.wav — Retro water splash burst + joyful bubble pops!
    dur = 0.46
    buf = [0.0] * int(dur * SR_SFX)
    rng = random.Random(1818)
    prev = 0.0
    for k in range(int(0.32 * SR_SFX)):
        t = k / SR_SFX
        n = rng.uniform(-1.0, 1.0)
        # Band-shaped water splash noise
        lp = prev + 0.28 * (n - prev)
        prev = lp
        env = (t / 0.025 if t < 0.025 else math.exp(-(t - 0.025) * 9.5))
        buf[k] += lp * env * 0.72
    # Rising bubble pops
    for start_t, base_f in [(0.06, 360.0), (0.14, 520.0), (0.24, 710.0)]:
        i0 = int(start_t * SR_SFX)
        blen = int(0.07 * SR_SFX)
        ph = 0.0
        for k in range(blen):
            if i0 + k >= len(buf):
                break
            t = k / SR_SFX
            f = base_f * (1.0 + 1.8 * (t / 0.07))
            ph += f / SR_SFX
            buf[i0 + k] += math.sin(2.0 * math.pi * ph) * math.sin((t / 0.07) * math.pi) * 0.34
    write_wav(os.path.join(SFX_DIR, "sfx_fishing_splash.wav"), buf, SR_SFX, peak_gain=0.76)


def main() -> None:
    print("Generating Wave 18 RO Biome BGM tracks (.ogg)...")
    generate_bgm_ro_plains()
    generate_bgm_ro_forest()
    generate_bgm_ro_desert()
    generate_bgm_endless_spire()
    print("Generating Wave 18 Iconic SFX (.wav)...")
    generate_sfx_wave18()
    for fname in [
        "bgm/bgm_ro_plains.ogg",
        "bgm/bgm_ro_forest.ogg",
        "bgm/bgm_ro_desert.ogg",
        "bgm/bgm_endless_spire.ogg",
        "sfx/sfx_card_drop.wav",
        "sfx/sfx_pet_happy.wav",
        "sfx/sfx_fishing_splash.wav",
    ]:
        p = os.path.join(os.path.dirname(BGM_DIR), fname)
        sz = os.path.getsize(p) if os.path.exists(p) else 0
        print(f"  OK: {fname} ({sz / 1024.0:.1f} KB)")


if __name__ == "__main__":
    main()
