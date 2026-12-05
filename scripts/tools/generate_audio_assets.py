#!/usr/bin/env python3
"""
generate_audio_assets.py
Synthesizes cohesive 16-bit RPG BGM tracks (.ogg via ffmpeg) and low-latency
SFX (.wav) for Petualang Untidar using pure Python stdlib (math, random, wave, struct).
"""

import math
import os
import random
import struct
import subprocess
import tempfile
import wave

ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
BGM_DIR = os.path.join(ROOT, "assets", "audio", "bgm")
SFX_DIR = os.path.join(ROOT, "assets", "audio", "sfx")

os.makedirs(BGM_DIR, exist_ok=True)
os.makedirs(SFX_DIR, exist_ok=True)

SR_BGM = 32000
SR_SFX = 22050

# Note frequency lookup (MIDI -> Hz)
NOTE_NAMES = {"C": 0, "C#": 1, "Db": 1, "D": 2, "D#": 3, "Eb": 3, "E": 4, "F": 5,
              "F#": 6, "Gb": 6, "G": 7, "G#": 8, "Ab": 8, "A": 9, "A#": 10, "Bb": 10, "B": 11}


def note_hz(name: str) -> float:
    if not name or name == "-":
        return 0.0
    if len(name) >= 3 and name[1] in ("#", "b"):
        pc = NOTE_NAMES[name[:2]]
        octave = int(name[2:])
    else:
        pc = NOTE_NAMES[name[0]]
        octave = int(name[1:])
    midi = (octave + 1) * 12 + pc
    return 440.0 * (2.0 ** ((midi - 69) / 12.0))


def write_wav(path: str, samples: list[float], sr: int, peak_gain: float = 0.72) -> None:
    peak = max((abs(s) for s in samples), default=1.0)
    scale = (peak_gain / peak) if peak > 1e-6 else 1.0
    pcm = bytearray()
    for s in samples:
        v = max(-1.0, min(1.0, s * scale))
        pcm += struct.pack("<h", int(v * 32767.0))
    with wave.open(path, "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(sr)
        wf.writeframes(pcm)


def write_ogg(ogg_path: str, samples: list[float], sr: int, peak_gain: float = 0.55) -> None:
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tf:
        tmp_wav = tf.name
    try:
        write_wav(tmp_wav, samples, sr, peak_gain=peak_gain)
        subprocess.run(
            ["ffmpeg", "-y", "-loglevel", "error", "-i", tmp_wav, "-c:a", "libvorbis", "-q:a", "4", ogg_path],
            check=True,
        )
    finally:
        if os.path.exists(tmp_wav):
            os.remove(tmp_wav)


def lowpass(samples: list[float], cutoff_hz: float, sr: int) -> list[float]:
    dt = 1.0 / sr
    rc = 1.0 / (2.0 * math.pi * cutoff_hz)
    alpha = dt / (rc + dt)
    out = [0.0] * len(samples)
    y = 0.0
    for i, x in enumerate(samples):
        y += alpha * (x - y)
        out[i] = y
    return out


def osc(wave_type: str, phase: float) -> float:
    p = phase % 1.0
    if wave_type == "sine":
        return math.sin(2.0 * math.pi * p)
    if wave_type == "tri":
        return 4.0 * abs(p - 0.5) - 1.0
    if wave_type == "square":
        return 0.7 if p < 0.5 else -0.7
    if wave_type == "pulse25":
        return 0.7 if p < 0.25 else -0.7
    if wave_type == "saw":
        return 2.0 * p - 1.0
    if wave_type == "bell":
        return 0.65 * math.sin(2.0 * math.pi * p) + 0.25 * math.sin(4.0 * math.pi * p) + 0.1 * math.sin(6.0 * math.pi * p)
    return 0.0


def env_adsr(t: float, dur: float, a: float = 0.015, d: float = 0.08, s: float = 0.65, r: float = 0.06) -> float:
    if t < 0.0 or t >= dur:
        return 0.0
    if t < a:
        return t / max(1e-5, a)
    if t < a + d:
        return 1.0 - (1.0 - s) * ((t - a) / max(1e-5, d))
    if t > dur - r:
        return s * max(0.0, (dur - t) / max(1e-5, r))
    return s


def mix_note(buf: list[float], sr: int, start_s: float, dur_s: float, freq: float,
             wave_type: str, amp: float, a: float = 0.015, d: float = 0.08, s: float = 0.6, r: float = 0.06,
             vibrato_hz: float = 0.0, vibrato_depth: float = 0.0) -> None:
    if freq <= 0.0:
        return
    n_total = len(buf)
    i0 = int(start_s * sr)
    n_len = int(dur_s * sr)
    phase = 0.0
    for k in range(n_len):
        t = k / sr
        f = freq * (1.0 + vibrato_depth * math.sin(2.0 * math.pi * vibrato_hz * t)) if vibrato_hz > 0.0 else freq
        phase += f / sr
        val = osc(wave_type, phase) * env_adsr(t, dur_s, a, d, s, r) * amp
        idx = (i0 + k) % n_total  # Wrap tail seamlessly for clean loop!
        buf[idx] += val


def mix_drum(buf: list[float], sr: int, start_s: float, kind: str, amp: float, rng: random.Random) -> None:
    n_total = len(buf)
    i0 = int(start_s * sr)
    if kind == "kick":
        n_len = int(0.14 * sr)
        phase = 0.0
        for k in range(n_len):
            t = k / sr
            f = 135.0 * math.exp(-t * 28.0) + 42.0
            phase += f / sr
            val = math.sin(2.0 * math.pi * phase) * math.exp(-t * 22.0) * amp
            buf[(i0 + k) % n_total] += val
    elif kind == "snare":
        n_len = int(0.11 * sr)
        for k in range(n_len):
            t = k / sr
            tone = math.sin(2.0 * math.pi * 190.0 * t) * math.exp(-t * 36.0) * 0.4
            noise = rng.uniform(-1.0, 1.0) * math.exp(-t * 30.0) * 0.6
            buf[(i0 + k) % n_total] += (tone + noise) * amp
    elif kind == "hat":
        n_len = int(0.045 * sr)
        prev = 0.0
        for k in range(n_len):
            t = k / sr
            n = rng.uniform(-1.0, 1.0)
            hp = n - prev * 0.8
            prev = n
            buf[(i0 + k) % n_total] += hp * math.exp(-t * 75.0) * amp


# =====================================================================
# BGM TRACKS (4 seamless loopable 16-bit RPG themes)
# =====================================================================
def generate_bgm_main_menu() -> None:
    bpm = 96.0
    beat = 60.0 / bpm
    bars = 8
    total_s = bars * 4 * beat
    buf = [0.0] * int(total_s * SR_BGM)

    chords = [
        ("F3", ["F4", "A4", "C5", "E5"]),
        ("G3", ["G4", "B4", "D5", "E5"]),
        ("E3", ["E4", "G4", "B4", "D5"]),
        ("A3", ["A4", "C5", "E5", "G5"]),
        ("D3", ["D4", "F4", "A4", "C5"]),
        ("G3", ["G4", "B4", "D5", "F5"]),
        ("C3", ["C4", "E4", "G4", "B4"]),
        ("C3", ["C4", "E4", "G4", "C5"]),
    ]
    melody = [
        (0.0, 1.5, "A5"), (1.5, 0.5, "G5"), (2.0, 1.0, "E5"), (3.0, 1.0, "C5"),
        (4.0, 2.0, "D5"), (6.0, 1.0, "E5"), (7.0, 1.0, "G5"),
        (8.0, 1.5, "G5"), (9.5, 0.5, "E5"), (10.0, 1.0, "D5"), (11.0, 1.0, "B4"),
        (12.0, 3.0, "C5"), (15.0, 1.0, "E5"),
        (16.0, 1.5, "F5"), (17.5, 0.5, "E5"), (18.0, 1.0, "D5"), (19.0, 1.0, "C5"),
        (20.0, 1.5, "B4"), (21.5, 0.5, "C5"), (22.0, 1.0, "D5"), (23.0, 1.0, "G5"),
        (24.0, 2.0, "E5"), (26.0, 1.0, "D5"), (27.0, 1.0, "C5"),
        (28.0, 3.5, "C5"),
    ]

    for bar_idx, (bass_n, arp) in enumerate(chords):
        t0 = bar_idx * 4 * beat
        mix_note(buf, SR_BGM, t0, 3.8 * beat, note_hz(bass_n), "sine", 0.30, a=0.05, d=0.2, s=0.75, r=0.25)
        for step in range(8):
            an = arp[step % len(arp)]
            mix_note(buf, SR_BGM, t0 + step * 0.5 * beat, 0.75 * beat, note_hz(an), "tri", 0.16, a=0.01, d=0.14, s=0.35, r=0.12)

    for b_start, b_dur, n in melody:
        mix_note(buf, SR_BGM, b_start * beat, b_dur * beat * 0.96, note_hz(n), "bell", 0.28, a=0.02, d=0.15, s=0.55, r=0.18, vibrato_hz=4.5, vibrato_depth=0.004)

    buf = lowpass(buf, 4200.0, SR_BGM)
    write_ogg(os.path.join(BGM_DIR, "bgm_main_menu.ogg"), buf, SR_BGM, peak_gain=0.52)


def generate_bgm_campus() -> None:
    bpm = 122.0
    beat = 60.0 / bpm
    bars = 8
    total_s = bars * 4 * beat
    buf = [0.0] * int(total_s * SR_BGM)
    rng = random.Random(101)

    chords = [
        ("G2", ["G3", "B3", "D4"]),
        ("D2", ["F#3", "A3", "D4"]),
        ("E2", ["G3", "B3", "E4"]),
        ("C2", ["G3", "C4", "E4"]),
        ("G2", ["G3", "B3", "D4"]),
        ("A2", ["A3", "C4", "E4"]),
        ("C2", ["G3", "C4", "E4"]),
        ("D2", ["A3", "D4", "F#4"]),
    ]
    melody = [
        (0.0, 0.5, "B4"), (0.5, 0.5, "D5"), (1.0, 1.0, "G5"), (2.0, 0.5, "F#5"), (2.5, 0.5, "E5"), (3.0, 1.0, "D5"),
        (4.0, 1.0, "A4"), (5.0, 0.5, "B4"), (5.5, 0.5, "C5"), (6.0, 1.5, "D5"), (7.5, 0.5, "B4"),
        (8.0, 1.0, "E5"), (9.0, 0.5, "D5"), (9.5, 0.5, "B4"), (10.0, 1.0, "G4"), (11.0, 1.0, "A4"),
        (12.0, 1.5, "C5"), (13.5, 0.5, "B4"), (14.0, 2.0, "A4"),
        (16.0, 0.5, "B4"), (16.5, 0.5, "D5"), (17.0, 1.0, "G5"), (18.0, 1.0, "A5"), (19.0, 1.0, "G5"),
        (20.0, 1.0, "E5"), (21.0, 0.5, "D5"), (21.5, 0.5, "C5"), (22.0, 1.5, "E5"), (23.5, 0.5, "D5"),
        (24.0, 1.0, "C5"), (25.0, 0.5, "B4"), (25.5, 0.5, "A4"), (26.0, 1.0, "B4"), (27.0, 1.0, "G4"),
        (28.0, 1.5, "A4"), (29.5, 0.5, "B4"), (30.0, 1.5, "D5"),
    ]

    for bar_idx, (bass_n, triad) in enumerate(chords):
        t0 = bar_idx * 4 * beat
        # Bouncy RPG bass
        for step, off_b in [(0, 0.0), (1, 1.5), (2, 2.0), (3, 3.0)]:
            f = note_hz(bass_n) * (1.5 if step == 2 else 1.0)
            mix_note(buf, SR_BGM, t0 + off_b * beat, 0.45 * beat, f, "tri", 0.34, a=0.01, d=0.06, s=0.6, r=0.05)
        # Light chord stabs on offbeats
        for off_b in [0.5, 1.5, 2.5, 3.5]:
            for cn in triad:
                mix_note(buf, SR_BGM, t0 + off_b * beat, 0.25 * beat, note_hz(cn), "pulse25", 0.06, a=0.008, d=0.05, s=0.3, r=0.04)
        # Gentle groove percussion
        mix_drum(buf, SR_BGM, t0 + 0.0 * beat, "kick", 0.22, rng)
        mix_drum(buf, SR_BGM, t0 + 2.0 * beat, "kick", 0.18, rng)
        mix_drum(buf, SR_BGM, t0 + 1.0 * beat, "hat", 0.09, rng)
        mix_drum(buf, SR_BGM, t0 + 3.0 * beat, "hat", 0.09, rng)

    for b_start, b_dur, n in melody:
        mix_note(buf, SR_BGM, b_start * beat, b_dur * beat * 0.9, note_hz(n), "pulse25", 0.22, a=0.012, d=0.08, s=0.65, r=0.06, vibrato_hz=5.5, vibrato_depth=0.004)
        mix_note(buf, SR_BGM, b_start * beat, b_dur * beat * 0.9, note_hz(n), "tri", 0.16, a=0.012, d=0.08, s=0.65, r=0.06)

    buf = lowpass(buf, 4600.0, SR_BGM)
    write_ogg(os.path.join(BGM_DIR, "bgm_campus.ogg"), buf, SR_BGM, peak_gain=0.52)


def generate_bgm_combat_arena() -> None:
    bpm = 148.0
    beat = 60.0 / bpm
    bars = 8
    total_s = bars * 4 * beat
    buf = [0.0] * int(total_s * SR_BGM)
    rng = random.Random(202)

    roots = ["D2", "D2", "Bb1", "C2", "D2", "F2", "G2", "A2"]
    lead = [
        (0.0, 0.5, "D5"), (0.5, 0.5, "F5"), (1.0, 0.5, "A5"), (1.5, 0.5, "G5"), (2.0, 1.0, "F5"), (3.0, 1.0, "E5"),
        (4.0, 0.5, "D5"), (4.5, 0.5, "C5"), (5.0, 1.0, "D5"), (6.0, 1.5, "A4"),
        (8.0, 0.5, "Bb4"), (8.5, 0.5, "D5"), (9.0, 1.0, "F5"), (10.0, 0.5, "E5"), (10.5, 0.5, "D5"), (11.0, 1.0, "C5"),
        (12.0, 1.0, "E5"), (13.0, 1.0, "G5"), (14.0, 1.5, "E5"),
        (16.0, 0.5, "D5"), (16.5, 0.5, "F5"), (17.0, 0.5, "A5"), (17.5, 0.5, "Bb5"), (18.0, 1.0, "A5"), (19.0, 1.0, "G5"),
        (20.0, 1.0, "F5"), (21.0, 0.5, "G5"), (21.5, 0.5, "A5"), (22.0, 1.5, "F5"),
        (24.0, 1.0, "G5"), (25.0, 0.5, "F5"), (25.5, 0.5, "E5"), (26.0, 1.0, "D5"), (27.0, 1.0, "F5"),
        (28.0, 1.0, "E5"), (29.0, 1.0, "C#5"), (30.0, 1.5, "A4"),
    ]

    for bar_idx, r_note in enumerate(roots):
        t0 = bar_idx * 4 * beat
        rf = note_hz(r_note)
        for step in range(8):
            f = rf * (2.0 if step % 2 == 1 else 1.0)
            mix_note(buf, SR_BGM, t0 + step * 0.5 * beat, 0.35 * beat, f, "saw", 0.20, a=0.006, d=0.04, s=0.5, r=0.03)
        for b in range(4):
            if b in (0, 2):
                mix_drum(buf, SR_BGM, t0 + b * beat, "kick", 0.32, rng)
            else:
                mix_drum(buf, SR_BGM, t0 + b * beat, "snare", 0.24, rng)
            mix_drum(buf, SR_BGM, t0 + (b + 0.5) * beat, "hat", 0.12, rng)

    for b_start, b_dur, n in lead:
        mix_note(buf, SR_BGM, b_start * beat, b_dur * beat * 0.88, note_hz(n), "square", 0.21, a=0.008, d=0.05, s=0.65, r=0.04)

    buf = lowpass(buf, 4400.0, SR_BGM)
    write_ogg(os.path.join(BGM_DIR, "bgm_combat_arena.ogg"), buf, SR_BGM, peak_gain=0.54)


def generate_bgm_dungeon_boss() -> None:
    bpm = 140.0
    beat = 60.0 / bpm
    bars = 8
    total_s = bars * 4 * beat
    buf = [0.0] * int(total_s * SR_BGM)
    rng = random.Random(303)

    roots = ["E2", "E2", "C2", "B1", "E2", "A1", "C2", "B1"]
    lead = [
        (0.0, 1.5, "E5"), (1.5, 0.5, "G5"), (2.0, 1.0, "F#5"), (3.0, 1.0, "D#5"),
        (4.0, 1.5, "E5"), (5.5, 0.5, "B4"), (6.0, 2.0, "G4"),
        (8.0, 1.0, "C5"), (9.0, 0.5, "D5"), (9.5, 0.5, "E5"), (10.0, 1.0, "G5"), (11.0, 1.0, "F#5"),
        (12.0, 1.5, "D#5"), (13.5, 0.5, "E5"), (14.0, 1.5, "B4"),
        (16.0, 1.0, "B5"), (17.0, 0.5, "A5"), (17.5, 0.5, "G5"), (18.0, 1.0, "F#5"), (19.0, 1.0, "G5"),
        (20.0, 1.5, "A5"), (21.5, 0.5, "G5"), (22.0, 1.0, "E5"), (23.0, 1.0, "C5"),
        (24.0, 1.0, "G5"), (25.0, 1.0, "E5"), (26.0, 1.0, "C5"), (27.0, 1.0, "E5"),
        (28.0, 1.5, "F#5"), (29.5, 0.5, "G5"), (30.0, 1.5, "D#5"),
    ]

    for bar_idx, r_note in enumerate(roots):
        t0 = bar_idx * 4 * beat
        rf = note_hz(r_note)
        # Galloping dramatic boss ostinato
        for step in range(8):
            f = rf if step % 4 != 3 else rf * 1.5
            mix_note(buf, SR_BGM, t0 + step * 0.5 * beat, 0.32 * beat, f, "saw", 0.24, a=0.005, d=0.04, s=0.55, r=0.03)
        # Heavy boss drums
        mix_drum(buf, SR_BGM, t0 + 0.0 * beat, "kick", 0.36, rng)
        mix_drum(buf, SR_BGM, t0 + 1.5 * beat, "kick", 0.28, rng)
        mix_drum(buf, SR_BGM, t0 + 2.0 * beat, "kick", 0.34, rng)
        mix_drum(buf, SR_BGM, t0 + 1.0 * beat, "snare", 0.26, rng)
        mix_drum(buf, SR_BGM, t0 + 3.0 * beat, "snare", 0.30, rng)

    for b_start, b_dur, n in lead:
        mix_note(buf, SR_BGM, b_start * beat, b_dur * beat * 0.9, note_hz(n), "saw", 0.22, a=0.01, d=0.06, s=0.7, r=0.05, vibrato_hz=6.0, vibrato_depth=0.005)
        mix_note(buf, SR_BGM, b_start * beat, b_dur * beat * 0.9, note_hz(n) * 0.5, "square", 0.10, a=0.01, d=0.06, s=0.6, r=0.05)

    buf = lowpass(buf, 4000.0, SR_BGM)
    write_ogg(os.path.join(BGM_DIR, "bgm_dungeon_boss.ogg"), buf, SR_BGM, peak_gain=0.55)


def generate_bgm_wilds() -> None:
    """Upbeat, sunny 16-bit open-world adventure BGM for Untidar Wilds (Lembah Tidar)."""
    bpm = 132.0
    beat = 60.0 / bpm
    bars = 8
    total_s = bars * 4 * beat
    buf = [0.0] * int(total_s * SR_BGM)
    rng = random.Random(404)

    chords = [
        ("D2", ["D4", "F#4", "A4"]),
        ("A2", ["E4", "A4", "C#5"]),
        ("B2", ["D4", "F#4", "B4"]),
        ("G2", ["D4", "G4", "B4"]),
        ("D2", ["D4", "F#4", "A4"]),
        ("G2", ["D4", "G4", "B4"]),
        ("E2", ["E4", "G4", "B4"]),
        ("A2", ["E4", "A4", "C#5"]),
    ]
    melody = [
        (0.0, 0.5, "A4"), (0.5, 0.5, "D5"), (1.0, 1.0, "F#5"), (2.0, 0.5, "E5"), (2.5, 0.5, "D5"), (3.0, 1.0, "A5"),
        (4.0, 1.0, "E5"), (5.0, 0.5, "F#5"), (5.5, 0.5, "G5"), (6.0, 1.5, "F#5"), (7.5, 0.5, "E5"),
        (8.0, 1.0, "D5"), (9.0, 0.5, "E5"), (9.5, 0.5, "F#5"), (10.0, 1.0, "B4"), (11.0, 1.0, "D5"),
        (12.0, 1.0, "G5"), (13.0, 0.5, "F#5"), (13.5, 0.5, "E5"), (14.0, 2.0, "D5"),
        (16.0, 0.5, "F#5"), (16.5, 0.5, "G5"), (17.0, 1.0, "A5"), (18.0, 0.5, "B5"), (18.5, 0.5, "A5"), (19.0, 1.0, "F#5"),
        (20.0, 1.0, "G5"), (21.0, 0.5, "A5"), (21.5, 0.5, "B5"), (22.0, 1.5, "G5"), (23.5, 0.5, "F#5"),
        (24.0, 1.0, "E5"), (25.0, 0.5, "F#5"), (25.5, 0.5, "G5"), (26.0, 1.0, "B5"), (27.0, 1.0, "A5"),
        (28.0, 1.0, "E5"), (29.0, 0.5, "F#5"), (29.5, 0.5, "G5"), (30.0, 1.5, "A5"),
    ]

    for bar_idx, (bass_n, triad) in enumerate(chords):
        t0 = bar_idx * 4 * beat
        rf = note_hz(bass_n)
        for step, off_b in [(0, 0.0), (1, 1.0), (2, 1.5), (3, 2.0), (4, 3.0), (5, 3.5)]:
            f = rf * (1.5 if step in (2, 5) else 1.0)
            mix_note(buf, SR_BGM, t0 + off_b * beat, 0.40 * beat, f, "tri", 0.30, a=0.008, d=0.05, s=0.6, r=0.04)
        # Bright breezy harp arpeggio
        for step in range(8):
            cn = triad[step % len(triad)]
            mix_note(buf, SR_BGM, t0 + step * 0.5 * beat, 0.42 * beat, note_hz(cn), "bell", 0.11, a=0.006, d=0.08, s=0.35, r=0.05)
        # Crisp energetic explorer beat
        mix_drum(buf, SR_BGM, t0 + 0.0 * beat, "kick", 0.24, rng)
        mix_drum(buf, SR_BGM, t0 + 1.5 * beat, "kick", 0.16, rng)
        mix_drum(buf, SR_BGM, t0 + 2.0 * beat, "kick", 0.22, rng)
        mix_drum(buf, SR_BGM, t0 + 1.0 * beat, "snare", 0.15, rng)
        mix_drum(buf, SR_BGM, t0 + 3.0 * beat, "snare", 0.17, rng)
        for hstep in range(8):
            mix_drum(buf, SR_BGM, t0 + hstep * 0.5 * beat, "hat", 0.07 if hstep % 2 == 0 else 0.05, rng)

    for b_start, b_dur, n in melody:
        mix_note(buf, SR_BGM, b_start * beat, b_dur * beat * 0.90, note_hz(n), "pulse25", 0.20, a=0.01, d=0.07, s=0.65, r=0.05, vibrato_hz=5.8, vibrato_depth=0.004)
        mix_note(buf, SR_BGM, b_start * beat, b_dur * beat * 0.90, note_hz(n), "tri", 0.18, a=0.01, d=0.07, s=0.65, r=0.05)

    buf = lowpass(buf, 5000.0, SR_BGM)
    write_ogg(os.path.join(BGM_DIR, "bgm_wilds.ogg"), buf, SR_BGM, peak_gain=0.54)


# =====================================================================
# RPG SFX (15 crisp low-latency .wav files)
# =====================================================================
def generate_all_sfx() -> None:
    rng = random.Random(777)

    # 1. Sword Swing (metallic whoosh)
    n = int(0.14 * SR_SFX)
    buf = []
    phase = 0.0
    for i in range(n):
        t = i / SR_SFX
        env = math.sin(math.pi * (t / 0.14)) * math.exp(-t * 9.0)
        f = 780.0 - 520.0 * (t / 0.14)
        phase += f / SR_SFX
        buf.append((rng.uniform(-1.0, 1.0) * 0.65 + math.sin(2.0 * math.pi * phase) * 0.35) * env)
    write_wav(os.path.join(SFX_DIR, "sfx_sword_swing.wav"), lowpass(buf, 3200.0, SR_SFX), SR_SFX, 0.72)

    # 2. Hit Enemy (punchy impact crunch)
    n = int(0.13 * SR_SFX)
    buf = []
    phase = 0.0
    for i in range(n):
        t = i / SR_SFX
        f = 240.0 * math.exp(-t * 24.0) + 65.0
        phase += f / SR_SFX
        env = math.exp(-t * 26.0)
        buf.append((osc("square", phase) * 0.55 + rng.uniform(-1.0, 1.0) * 0.45) * env)
    write_wav(os.path.join(SFX_DIR, "sfx_hit_enemy.wav"), lowpass(buf, 2800.0, SR_SFX), SR_SFX, 0.80)

    # 3. Player Hurt (low descending thud)
    n = int(0.22 * SR_SFX)
    buf = []
    phase = 0.0
    for i in range(n):
        t = i / SR_SFX
        f = 220.0 - 130.0 * (t / 0.22)
        phase += f / SR_SFX
        env = math.exp(-t * 11.0)
        buf.append((osc("saw", phase) * 0.65 + rng.uniform(-1.0, 1.0) * 0.2) * env)
    write_wav(os.path.join(SFX_DIR, "sfx_player_hurt.wav"), lowpass(buf, 1600.0, SR_SFX), SR_SFX, 0.78)

    # 4. Dodge Roll (airy wind dash)
    n = int(0.18 * SR_SFX)
    buf = []
    for i in range(n):
        t = i / SR_SFX
        env = math.sin(math.pi * (t / 0.18)) * 0.9
        buf.append(rng.uniform(-1.0, 1.0) * env)
    write_wav(os.path.join(SFX_DIR, "sfx_dodge_roll.wav"), lowpass(buf, 1900.0, SR_SFX), SR_SFX, 0.58)

    # 5. Enemy Defeated (retro dissolve)
    n = int(0.32 * SR_SFX)
    buf = [0.0] * n
    for idx, hz in enumerate([440.0, 349.0, 293.0, 220.0]):
        mix_note(buf, SR_SFX, idx * 0.065, 0.09, hz, "square", 0.5, a=0.005, d=0.03, s=0.4, r=0.03)
    write_wav(os.path.join(SFX_DIR, "sfx_enemy_defeated.wav"), lowpass(buf, 3000.0, SR_SFX), SR_SFX, 0.72)

    # 6. Boss Slam (deep shockwave boom)
    n = int(0.45 * SR_SFX)
    buf = []
    phase = 0.0
    for i in range(n):
        t = i / SR_SFX
        f = 130.0 * math.exp(-t * 9.0) + 34.0
        phase += f / SR_SFX
        env = math.exp(-t * 6.5)
        buf.append((math.sin(2.0 * math.pi * phase) * 0.7 + rng.uniform(-1.0, 1.0) * 0.45 * math.exp(-t * 10.0)) * env)
    write_wav(os.path.join(SFX_DIR, "sfx_boss_slam.wav"), lowpass(buf, 1200.0, SR_SFX), SR_SFX, 0.85)

    # 7. Item Pickup (bright twin coin chime)
    buf = [0.0] * int(0.24 * SR_SFX)
    mix_note(buf, SR_SFX, 0.0, 0.08, note_hz("B5"), "bell", 0.6, a=0.004, d=0.03, s=0.5, r=0.03)
    mix_note(buf, SR_SFX, 0.07, 0.16, note_hz("E6"), "bell", 0.7, a=0.004, d=0.05, s=0.5, r=0.07)
    write_wav(os.path.join(SFX_DIR, "sfx_item_pickup.wav"), buf, SR_SFX, 0.72)

    # 8. Potion Heal (sparkling restorative arp)
    buf = [0.0] * int(0.42 * SR_SFX)
    for idx, nt in enumerate(["C5", "E5", "G5", "C6", "E6"]):
        mix_note(buf, SR_SFX, idx * 0.06, 0.16, note_hz(nt), "bell", 0.55, a=0.008, d=0.05, s=0.5, r=0.07)
    write_wav(os.path.join(SFX_DIR, "sfx_potion_heal.wav"), buf, SR_SFX, 0.72)

    # 9. Equip Item (metallic clink)
    buf = [0.0] * int(0.18 * SR_SFX)
    mix_note(buf, SR_SFX, 0.0, 0.06, 620.0, "tri", 0.6, a=0.003, d=0.02, s=0.3, r=0.02)
    mix_note(buf, SR_SFX, 0.045, 0.12, 930.0, "bell", 0.65, a=0.003, d=0.04, s=0.3, r=0.05)
    write_wav(os.path.join(SFX_DIR, "sfx_equip_item.wav"), buf, SR_SFX, 0.70)

    # 10. Chest Open (classic RPG treasure fanfare)
    buf = [0.0] * int(0.60 * SR_SFX)
    for idx, (nt, d) in enumerate([("G4", 0.10), ("B4", 0.10), ("D5", 0.10), ("G5", 0.28)]):
        mix_note(buf, SR_SFX, idx * 0.095, d, note_hz(nt), "pulse25", 0.5, a=0.006, d=0.04, s=0.65, r=0.05)
        mix_note(buf, SR_SFX, idx * 0.095, d, note_hz(nt), "bell", 0.4, a=0.006, d=0.04, s=0.65, r=0.05)
    write_wav(os.path.join(SFX_DIR, "sfx_chest_open.wav"), lowpass(buf, 4500.0, SR_SFX), SR_SFX, 0.76)

    # 11. Door Open (warm portal chime)
    buf = [0.0] * int(0.26 * SR_SFX)
    mix_note(buf, SR_SFX, 0.0, 0.10, note_hz("D4"), "tri", 0.55, a=0.01, d=0.03, s=0.5, r=0.04)
    mix_note(buf, SR_SFX, 0.08, 0.16, note_hz("A4"), "tri", 0.60, a=0.01, d=0.04, s=0.5, r=0.07)
    write_wav(os.path.join(SFX_DIR, "sfx_door_open.wav"), buf, SR_SFX, 0.70)

    # 12. Door Locked (dull rattle)
    buf = [0.0] * int(0.20 * SR_SFX)
    mix_note(buf, SR_SFX, 0.0, 0.06, 150.0, "square", 0.55, a=0.004, d=0.02, s=0.3, r=0.02)
    mix_note(buf, SR_SFX, 0.08, 0.09, 118.0, "square", 0.55, a=0.004, d=0.03, s=0.3, r=0.03)
    write_wav(os.path.join(SFX_DIR, "sfx_door_locked.wav"), lowpass(buf, 1100.0, SR_SFX), SR_SFX, 0.72)

    # 13. Level Up (triumphant golden fanfare!)
    buf = [0.0] * int(0.85 * SR_SFX)
    seq = [(0.0, 0.10, "C5"), (0.10, 0.10, "E5"), (0.20, 0.10, "G5"), (0.30, 0.12, "C6"),
           (0.44, 0.10, "G5"), (0.55, 0.28, "C6")]
    for st, dr, nt in seq:
        mix_note(buf, SR_SFX, st, dr, note_hz(nt), "pulse25", 0.45, a=0.006, d=0.03, s=0.7, r=0.05)
        mix_note(buf, SR_SFX, st, dr, note_hz(nt), "bell", 0.45, a=0.006, d=0.03, s=0.7, r=0.05)
    write_wav(os.path.join(SFX_DIR, "sfx_level_up.wav"), lowpass(buf, 4800.0, SR_SFX), SR_SFX, 0.78)

    # 14. Quest Complete (heroic chime)
    buf = [0.0] * int(0.68 * SR_SFX)
    for st, dr, nt in [(0.0, 0.12, "D5"), (0.12, 0.12, "F#5"), (0.24, 0.12, "A5"), (0.36, 0.30, "D6")]:
        mix_note(buf, SR_SFX, st, dr, note_hz(nt), "bell", 0.6, a=0.008, d=0.04, s=0.65, r=0.08)
    write_wav(os.path.join(SFX_DIR, "sfx_quest_complete.wav"), buf, SR_SFX, 0.76)

    # 15. UI Click (crisp soft confirm tick)
    buf = [0.0] * int(0.06 * SR_SFX)
    mix_note(buf, SR_SFX, 0.0, 0.045, 760.0, "tri", 0.65, a=0.002, d=0.015, s=0.3, r=0.015)
    write_wav(os.path.join(SFX_DIR, "sfx_ui_click.wav"), buf, SR_SFX, 0.55)

    # 16. Parry Clang (sharp ringing metallic deflection for Perfect Parry [F])
    n = int(0.34 * SR_SFX)
    buf = []
    for i in range(n):
        t = i / SR_SFX
        env_ring = math.exp(-t * 10.5)
        env_snap = math.exp(-t * 58.0)
        metal = (
            0.42 * math.sin(2.0 * math.pi * 1185.0 * t)
            + 0.34 * math.sin(2.0 * math.pi * 1790.0 * t)
            + 0.28 * math.sin(2.0 * math.pi * 2680.0 * t)
            + 0.18 * math.sin(2.0 * math.pi * 3910.0 * t)
        )
        transient = rng.uniform(-1.0, 1.0) * 0.55 * env_snap
        buf.append(metal * env_ring + transient)
    write_wav(os.path.join(SFX_DIR, "sfx_parry_clang.wav"), lowpass(buf, 6200.0, SR_SFX), SR_SFX, 0.80)

    # 17. Arcane Bolt (magical crystalline whoosh for [R])
    n = int(0.24 * SR_SFX)
    buf = []
    ph1 = 0.0
    ph2 = 0.0
    for i in range(n):
        t = i / SR_SFX
        f1 = 560.0 + 780.0 * math.exp(-t * 14.0)
        f2 = 1120.0 + 420.0 * math.sin(t * 48.0)
        ph1 += f1 / SR_SFX
        ph2 += f2 / SR_SFX
        env = math.sin(min(1.0, t / 0.025) * math.pi * 0.5) * math.exp(-t * 11.0)
        shimmer = osc("bell", ph1) * 0.55 + math.sin(2.0 * math.pi * ph2) * 0.25 + rng.uniform(-1.0, 1.0) * 0.22 * math.exp(-t * 16.0)
        buf.append(shimmer * env)
    write_wav(os.path.join(SFX_DIR, "sfx_arcane_bolt.wav"), lowpass(buf, 5400.0, SR_SFX), SR_SFX, 0.74)

    # 18. Crate Break (snappy woody crack + crystal shatter for BreakableProp)
    n = int(0.22 * SR_SFX)
    buf = []
    ph = 0.0
    for i in range(n):
        t = i / SR_SFX
        f = 320.0 * math.exp(-t * 22.0) + 92.0
        ph += f / SR_SFX
        crack = (osc("square", ph) * 0.45 + rng.uniform(-1.0, 1.0) * 0.65) * math.exp(-t * 18.0)
        splinter = math.sin(2.0 * math.pi * 1420.0 * t) * 0.22 * math.exp(-max(0.0, t - 0.025) * 32.0) if t > 0.025 else 0.0
        buf.append(crack + splinter)
    write_wav(os.path.join(SFX_DIR, "sfx_crate_break.wav"), lowpass(buf, 3400.0, SR_SFX), SR_SFX, 0.78)

    # 19. Whirlwind Slash (360-degree swirling gale + dual blade sweep)
    n = int(0.38 * SR_SFX)
    buf = []
    ph = 0.0
    for i in range(n):
        t = i / SR_SFX
        prog = t / 0.38
        swirl = 0.55 + 0.45 * math.sin(2.0 * math.pi * 7.5 * t)
        env = math.sin(math.pi * prog) * (1.0 - 0.25 * prog)
        f = 420.0 + 460.0 * math.sin(math.pi * prog)
        ph += f / SR_SFX
        wind = rng.uniform(-1.0, 1.0) * 0.68 * swirl
        blade = osc("saw", ph) * 0.32 * swirl
        buf.append((wind + blade) * env)
    write_wav(os.path.join(SFX_DIR, "sfx_whirlwind.wav"), lowpass(buf, 3600.0, SR_SFX), SR_SFX, 0.78)

    # 20. Footstep (ultra-soft, subtle low-passed step tap so it never fatigues ears)
    n = int(0.065 * SR_SFX)
    buf = []
    ph = 0.0
    for i in range(n):
        t = i / SR_SFX
        f = 145.0 * math.exp(-t * 45.0) + 55.0
        ph += f / SR_SFX
        env = math.sin(min(1.0, t / 0.008) * math.pi * 0.5) * math.exp(-t * 48.0)
        tap = (math.sin(2.0 * math.pi * ph) * 0.55 + rng.uniform(-1.0, 1.0) * 0.45) * env
        buf.append(tap)
    write_wav(os.path.join(SFX_DIR, "sfx_footstep.wav"), lowpass(buf, 950.0, SR_SFX), SR_SFX, 0.26)


def main() -> None:
    generate_bgm_main_menu()
    generate_bgm_campus()
    generate_bgm_combat_arena()
    generate_bgm_dungeon_boss()
    generate_bgm_wilds()
    generate_all_sfx()
    print("[OK] Generated 5 OGG BGM tracks & 20 WAV SFX assets.")


if __name__ == "__main__":
    main()
