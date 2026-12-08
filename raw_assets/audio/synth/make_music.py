"""Makes the game's music: looping stereo OGG tracks plus a victory fanfare.

Every track is written note by note below (melody, chords, bass and drum
patterns), played twice (the second time with a harmony voice and fuller
drums), and the echo that rings past the end is wrapped round to the start,
so the loop has no seam.

Needs Python 3 with numpy (pip install numpy) and ffmpeg. From the project
folder (name tracks to make only those):
    python3 raw_assets/audio/synth/make_music.py . [village_theme ...]
"""

import os
import subprocess
import sys
import tempfile
import wave as wavefile

import numpy as np

from synth import (
    adsr,
    attack_ramp,
    convolve,
    exp_decay,
    filtered_noise,
    freq,
    lowpass,
    midi,
    place,
    reverb_ir,
    times,
    wave,
)

SR = 32000
CHORD_SHAPES = {"": [0, 4, 7], "m": [0, 3, 7], "7": [0, 4, 7, 10], "dim": [0, 3, 6]}
SCALES = {"major": [0, 2, 4, 5, 7, 9, 11], "minor": [0, 2, 3, 5, 7, 8, 10]}


# --- instruments ---------------------------------------------------------------
# Each takes (frequency, seconds held, velocity) and returns mono samples
# (which may ring on past the held time).


def lead_pulse(f, held, vel, duty=0.25, bright=4500.0):
    n = int((held + 0.12) * SR)
    t = times(n, SR)
    vib = 1.0 + 0.006 * np.clip((t - 0.22) / 0.2, 0.0, 1.0) * np.sin(2 * np.pi * 5.5 * t)
    s = wave("square", f * vib, SR, duty, bright)
    return s * adsr(n, SR, 0.008, 0.12, 0.65, 0.1, hold=held) * vel


def lead_flute(f, held, vel):
    n = int((held + 0.18) * SR)
    t = times(n, SR)
    vib = 1.0 + 0.007 * np.clip((t - 0.25) / 0.25, 0.0, 1.0) * np.sin(2 * np.pi * 5.0 * t)
    ph = 2 * np.pi * np.cumsum(f * vib) / SR
    s = np.sin(ph) + 0.32 * np.sin(2 * ph) + 0.12 * np.sin(3 * ph) + 0.04 * np.sin(4 * ph)
    breath = filtered_noise(n, SR, np.random.default_rng(int(f)), f * 1.5, f * 4) * 0.03
    return (s + breath) * adsr(n, SR, 0.05, 0.15, 0.8, 0.16, hold=held) * vel * 0.8


def pluck(f, held, vel, partials=((1, 1.0), (2, 0.5), (3, 0.25), (4, 0.12), (5, 0.06))):
    ring = min(held + 0.6, 1.6)
    n = int(ring * SR)
    t = times(n, SR)
    s = np.zeros(n)
    for k, a in partials:
        if k * f > 0.45 * SR:
            continue
        s += a * np.sin(2 * np.pi * k * f * t) * np.exp(-t * (2.5 + 2.2 * k))
    damp = np.clip(1.0 - (t - held - 0.25) / 0.2, 0.0, 1.0)
    return s * attack_ramp(n, SR, 0.003) * damp * vel


def steel(f, held, vel):
    # A steel-drum-like tone: a few slightly out-of-tune partials.
    ring = min(held + 0.5, 1.4)
    n = int(ring * SR)
    t = times(n, SR)
    s = np.zeros(n)
    for ratio, a, d in ((1.0, 1.0, 2.2), (2.0, 0.55, 4.0), (3.01, 0.2, 6.0), (4.2, 0.12, 9.0)):
        if ratio * f < 0.45 * SR:
            s += a * np.sin(2 * np.pi * ratio * f * t) * np.exp(-t * d)
    damp = np.clip(1.0 - (t - held - 0.2) / 0.2, 0.0, 1.0)
    return s * attack_ramp(n, SR, 0.004) * damp * vel


def bell(f, held, vel):
    ring = 2.0
    n = int(ring * SR)
    t = times(n, SR)
    s = np.zeros(n)
    for ratio, a, d in ((1.0, 1.0, 1.2), (2.76, 0.4, 2.5), (5.4, 0.18, 4.0), (8.9, 0.08, 7.0)):
        if ratio * f < 0.45 * SR:
            s += a * np.sin(2 * np.pi * ratio * f * t) * np.exp(-t * d)
    return s * attack_ramp(n, SR, 0.002) * vel


def arp_pulse(f, held, vel):
    n = int((held + 0.05) * SR)
    s = wave("square", np.full(n, f), SR, 0.125, 3500.0)
    return s * adsr(n, SR, 0.004, 0.06, 0.35, 0.05, hold=held) * vel


def bass_tri(f, held, vel):
    n = int((held + 0.06) * SR)
    s = wave("triangle", np.full(n, f), SR) + 0.25 * np.sin(2 * np.pi * f * times(n, SR))
    return s * adsr(n, SR, 0.004, 0.08, 0.85, 0.05, hold=held) * vel


def bass_pulse(f, held, vel):
    n = int((held + 0.05) * SR)
    s = wave("square", np.full(n, f), SR, 0.5, 1200.0) * 0.7
    s += 0.5 * wave("triangle", np.full(n, f), SR)
    return s * adsr(n, SR, 0.003, 0.05, 0.75, 0.04, hold=held) * vel


def pad(f, held, vel):
    n = int((held + 0.7) * SR)
    s = np.zeros(n)
    for detune in (-0.004, 0.0, 0.004):
        s += wave("saw", np.full(n, f * (1.0 + detune)), SR, brightness=900.0)
    return s * adsr(n, SR, 0.45, 0.3, 0.8, 0.7, hold=held) * vel / 3.0


INSTRUMENTS = {
    "pulse": lead_pulse,
    "pulse50": lambda f, h, v: lead_pulse(f, h, v, 0.5, 3000.0),
    "flute": lead_flute,
    "pluck": pluck,
    "steel": steel,
    "bell": bell,
    "arp": arp_pulse,
    "bass": bass_tri,
    "bass_pulse": bass_pulse,
    "pad": pad,
}


# --- drums ---------------------------------------------------------------------

DRUM_RNG = np.random.default_rng(11)


def _kick():
    n = int(0.3 * SR)
    t = times(n, SR)
    f = 45 + 110 * np.exp(-t / 0.03)
    body = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.12)
    click = filtered_noise(n, SR, DRUM_RNG, 1500, 6000) * np.exp(-t / 0.003) * 0.3
    return (body + click) * attack_ramp(n, SR, 0.001)


def _snare():
    n = int(0.25 * SR)
    t = times(n, SR)
    rattle = filtered_noise(n, SR, DRUM_RNG, 1200, 7000) * np.exp(-t / 0.06)
    tone_ = np.sin(2 * np.pi * 190 * t) * np.exp(-t / 0.04)
    return (rattle * 0.7 + tone_ * 0.5) * attack_ramp(n, SR, 0.001)


def _hat():
    n = int(0.08 * SR)
    t = times(n, SR)
    return filtered_noise(n, SR, DRUM_RNG, 7000, 14000) * np.exp(-t / 0.015)


def _shaker():
    n = int(0.09 * SR)
    t = times(n, SR)
    env = np.clip(t / 0.015, 0.0, 1.0) * np.exp(-t / 0.03)
    return filtered_noise(n, SR, DRUM_RNG, 4000, 11000) * env


def _tom():
    n = int(0.35 * SR)
    t = times(n, SR)
    f = 90 + 60 * np.exp(-t / 0.05)
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.15) * attack_ramp(n, SR, 0.001)


DRUMS = {"k": _kick(), "s": _snare(), "h": _hat(), "c": _shaker(), "t": _tom()}
DRUM_GAIN = {"k": 0.55, "s": 0.32, "h": 0.12, "c": 0.1, "t": 0.35}


# --- songs ---------------------------------------------------------------------
# melody: one string per bar, "NOTE:beats" tokens ("r" = rest).
# chords: one string per bar; two chords split the bar in half.
# drums: one or more lines per pass, 16 steps per bar, letter = drum, "." = none.

SONGS = {
    "village_theme": {
        "bpm": 112,
        "key": ("C", "major"),
        "lead": "pulse",
        "harmony": "arp",
        "bass": "boom",
        "comp": "arp8",
        "reverb": (1.2, 0.16),
        "chords": [
            "C", "Am", "F", "G", "C", "Am", "F G", "C",
            "F", "G", "Em", "Am", "F", "G", "Dm G", "C",
        ],
        "melody": [
            "G4:.5 C5:.5 E5:1 D5:.5 C5:.5 E5:1",
            "A4:1 C5:.5 E5:.5 A5:2",
            "A5:.5 G5:.5 F5:1 C5:1 A4:1",
            "B4:1 D5:1 G5:2",
            "G4:.5 C5:.5 E5:1 D5:.5 C5:.5 G5:1",
            "A5:1 G5:.5 E5:.5 C5:2",
            "F5:1 A5:1 G5:.75 F5:.25 D5:1",
            "C5:3 r:1",
            "A5:1.5 G5:.5 F5:1 A5:1",
            "G5:1.5 F5:.5 D5:1 B4:1",
            "E5:1 G5:1 B5:1.5 A5:.5",
            "A5:1 E5:1 C5:2",
            "F5:.5 G5:.5 A5:1 C6:1 A5:1",
            "B5:.5 A5:.5 G5:1 D5:1 B4:1",
            "D5:1 F5:1 B5:1 D6:1",
            "C6:2 G5:1 E5:1",
        ],
        "drums": [
            ["k.......k.......", "c.c.c.c.c.c.c.c."],
            ["k.......k.k.....", "....s.......s...", "c.ccc.c.c.ccc.c."],
        ],
    },
    "fields_theme": {
        "bpm": 132,
        "key": ("A", "minor"),
        "lead": "pulse",
        "harmony": "pulse50",
        "bass": "gallop",
        "comp": "arp8",
        "reverb": (1.0, 0.14),
        "chords": [
            "Am", "F", "C", "G", "Am", "F", "G", "E",
            "F", "G", "Am", "Am", "F", "G", "E", "E",
        ],
        "melody": [
            "A4:.5 C5:.5 E5:.5 A5:1 G5:.5 E5:1",
            "F5:1.5 E5:.5 C5:1 A4:1",
            "G4:.5 C5:.5 E5:.5 G5:1 F5:.5 E5:1",
            "D5:2 B4:1 D5:1",
            "A4:.5 C5:.5 E5:.5 A5:1 B5:.5 C6:1",
            "A5:1.5 G5:.5 F5:1 E5:1",
            "D5:.5 E5:.5 F5:.5 G5:1 F5:.5 D5:1",
            "E5:2 G#5:1 B5:1",
            "C6:1.5 B5:.5 A5:1 F5:1",
            "B5:1.5 A5:.5 G5:1 D5:1",
            "E5:.5 A5:.5 C6:.5 E6:1 D6:.5 C6:1",
            "B5:1 A5:1 E5:2",
            "F5:.5 A5:.5 C6:1 B5:.5 A5:.5 F5:1",
            "G5:.5 B5:.5 D6:1 C6:.5 B5:.5 G5:1",
            "G#5:1 B5:1 E6:1.5 D6:.5",
            "B5:1 G#5:1 E5:2",
        ],
        "drums": [
            ["k.....k.k.......", "....s.......s...", "h.h.h.h.h.h.h.h."],
            ["k.....k.k.....k.", "....s.......s..s", "hhh.hhh.hhh.hhh."],
        ],
    },
    "cave_theme": {
        "bpm": 84,
        "key": ("D", "minor"),
        "lead": "pluck",
        "harmony": "flute",
        "bass": "long",
        "comp": "pad",
        "reverb": (2.6, 0.3),
        "sparkles": "bell",
        "chords": [
            "Dm", "Dm", "Bb", "Bb", "Gm", "Gm", "A", "A",
            "Dm", "Dm", "F", "C", "Gm", "Bb", "A7", "A",
        ],
        "melody": [
            "D5:1.5 F5:.5 A5:2",
            "G5:1 F5:1 E5:2",
            "D5:1.5 F5:.5 Bb5:2",
            "A5:2 r:2",
            "G5:1.5 Bb5:.5 D6:2",
            "C6:1 Bb5:1 A5:2",
            "A5:1 C#6:1 E6:1 C#6:1",
            "A5:3 r:1",
            "D6:1.5 C6:.5 A5:2",
            "F5:1 G5:1 A5:2",
            "C6:1.5 A5:.5 F5:2",
            "E5:1 G5:1 C6:2",
            "Bb5:1.5 A5:.5 G5:2",
            "F5:1 D5:1 Bb4:2",
            "A4:1 C#5:1 E5:1 G5:1",
            "A5:2 r:2",
        ],
        "drums": [
            ["t...............", "................"],
            ["t.......t.......", "........c......."],
        ],
    },
    "shrine_theme": {
        # The Forgotten Shrine: slow and old, a flute over soft pads.
        "bpm": 76,
        "key": ("E", "minor"),
        "lead": "flute",
        "harmony": "pluck",
        "bass": "long",
        "comp": "pad",
        "reverb": (3.0, 0.32),
        "sparkles": "bell",
        "chords": [
            "Em", "D", "C", "D", "Em", "G", "Am", "B",
            "C", "D", "Em", "Em", "Am", "C", "B7", "B",
        ],
        "melody": [
            "E5:1.5 G5:.5 B5:2",
            "A5:1 F#5:1 D5:2",
            "E5:1.5 G5:.5 C6:1.5 B5:.5",
            "A5:3 r:1",
            "B5:1.5 A5:.5 G5:1 E5:1",
            "D5:1 G5:1 B5:2",
            "C6:1.5 B5:.5 A5:1 E5:1",
            "F#5:2 D#5:2",
            "E5:1 G5:1 C6:2",
            "D6:1.5 C6:.5 A5:2",
            "B5:1 G5:1 E5:1 G5:1",
            "B5:3 r:1",
            "A5:1.5 C6:.5 E6:2",
            "D6:1 C6:1 G5:2",
            "F#5:1 A5:1 D#6:1 B5:1",
            "B5:2 r:2",
        ],
        "drums": [
            ["t...............", "................"],
            ["t.......t.......", "........c......."],
        ],
    },
    "boss_theme": {
        "bpm": 160,
        "key": ("E", "minor"),
        "lead": "pulse",
        "harmony": "pulse50",
        "bass": "drive",
        "comp": "arp16",
        "reverb": (0.9, 0.12),
        "chords": [
            "Em", "Em", "C", "D", "Em", "Em", "C", "B7",
            "Am", "B7", "Em", "C", "Am", "B7", "Em", "B7",
        ],
        "melody": [
            "E5:.5 E5:.5 G5:.5 E5:.5 B5:1 A5:.5 G5:.5",
            "F#5:.5 G5:.5 F#5:.5 E5:.5 D5:1 E5:1",
            "E5:.5 E5:.5 G5:.5 E5:.5 C6:1 B5:.5 A5:.5",
            "A5:.5 B5:.5 A5:.5 F#5:.5 D5:2",
            "E6:1 D6:.5 B5:.5 G5:1 B5:1",
            "A5:.5 G5:.5 F#5:.5 G5:.5 E5:2",
            "C6:1 B5:.5 A5:.5 G5:1 E5:1",
            "D#5:1 F#5:1 B5:1 A5:1",
            "C6:1.5 B5:.5 A5:1 E5:1",
            "B5:1.5 A5:.5 F#5:1 D#5:1",
            "E5:.5 G5:.5 B5:.5 E6:.5 D6:1 B5:1",
            "C6:.5 B5:.5 A5:.5 G5:.5 E5:2",
            "A5:.5 C6:.5 E6:.5 C6:.5 A5:1 C6:1",
            "B5:.5 D#6:.5 F#6:.5 D#6:.5 B5:2",
            "G5:.5 F#5:.5 E5:.5 F#5:.5 G5:1 B5:1",
            "A5:1 G5:1 F#5:1 D#5:1",
        ],
        "drums": [
            ["k...k...k...k...", "....s.......s...", "h.h.h.h.h.h.h.h."],
            ["k...k...k...k.k.", "....s.......s.ss", "hhhhhhhhhhhhhhhh"],
        ],
    },
    "beach_theme": {
        "bpm": 100,
        "key": ("F", "major"),
        "lead": "steel",
        "harmony": "pluck",
        "bass": "calypso",
        "comp": "offbeat",
        "swing": 0.08,
        "reverb": (1.3, 0.18),
        "chords": [
            "F", "Dm", "Bb", "C", "F", "Dm", "Gm C", "F",
            "Bb", "C", "Am", "Dm", "Gm", "C", "Bb C", "F",
        ],
        "melody": [
            "C5:.5 F5:.5 A5:1 G5:.5 F5:.5 A5:1",
            "D5:1 F5:.5 A5:1.5 C6:1",
            "D6:1 C6:.5 Bb5:.5 F5:1 D5:1",
            "E5:1 G5:1 C6:1 Bb5:1",
            "A5:.5 C6:.5 A5:.5 F5:.5 G5:1 A5:1",
            "F5:1 D5:1 A4:2",
            "Bb4:1 D5:1 C5:.5 E5:.5 G5:1",
            "F5:3 r:1",
            "F5:.5 Bb5:.5 D6:1 C6:.5 Bb5:.5 F5:1",
            "G5:.5 C6:.5 E6:1 D6:.5 C6:.5 G5:1",
            "A5:1 C6:1 E6:1 C6:1",
            "D6:1.5 C6:.5 A5:2",
            "Bb5:1 A5:.5 G5:.5 D5:2",
            "E5:1 G5:.5 Bb5:.5 C6:2",
            "D6:1 Bb5:1 C6:1 E5:1",
            "F5:2 A5:1 C6:1",
        ],
        "drums": [
            ["k.......k.......", "cccccccccccccccc"],
            ["k.....k.k.......", "......s.......s.", "cccccccccccccccc"],
        ],
    },
    "house_theme": {
        "bpm": 92,
        "key": ("G", "major"),
        "lead": "flute",
        "harmony": "pluck",
        "bass": "long",
        "comp": "pluck_arp",
        "reverb": (1.4, 0.2),
        "chords": [
            "G", "Em", "C", "D", "G", "Em", "Am D", "G",
            "C", "D", "Bm", "Em", "C", "D", "Am D", "G",
        ],
        "melody": [
            "B4:1 D5:1 G5:1.5 F#5:.5",
            "E5:1 G5:1 B5:2",
            "C6:1 B5:.5 A5:.5 G5:1 E5:1",
            "F#5:2 A5:1 D5:1",
            "B4:1 D5:1 G5:1 B5:1",
            "A5:1 G5:1 E5:2",
            "C5:1 E5:1 D5:.5 F#5:.5 A5:1",
            "G5:3 r:1",
            "E5:1 G5:1 C6:1.5 B5:.5",
            "A5:1 F#5:1 D5:2",
            "D5:1 F#5:1 B5:1.5 A5:.5",
            "G5:1 E5:1 B4:2",
            "C5:.5 E5:.5 G5:1 C6:1 B5:1",
            "A5:.5 F#5:.5 D5:1 F#5:1 A5:1",
            "C6:1 B5:1 A5:1 F#5:1",
            "G5:2 D5:1 B4:1",
        ],
        "drums": [
            ["................"],
            ["c.......c.......", "................"],
        ],
    },
    "mothership_theme": {
        "bpm": 88,
        "key": ("F", "minor"),
        "lead": "flute",
        "harmony": "pluck",
        "bass": "long",
        "comp": "pad",
        "reverb": (2.8, 0.32),
        "sparkles": "bell",
        "chords": [
            "Fm", "Fm", "Db", "Db", "Bbm", "Bbm", "C", "C",
            "Fm", "Fm", "Ab", "Eb", "Db", "Bbm", "C7", "C",
        ],
        "melody": [
            "C5:2 Ab4:1 F4:1",
            "G4:1 Ab4:1 C5:2",
            "Db5:2 F5:1 Ab5:1",
            "F5:3 r:1",
            "Bb4:1.5 Db5:.5 F5:2",
            "Eb5:1 Db5:1 Bb4:2",
            "C5:1 E5:1 G5:1 Bb5:1",
            "C6:3 r:1",
            "F5:1.5 Ab5:.5 C6:2",
            "Bb5:1 Ab5:1 G5:2",
            "Ab5:1.5 C6:.5 Eb6:2",
            "Db6:1 C6:1 Bb5:1 G5:1",
            "Ab5:2 F5:1 Db5:1",
            "Bb4:1 Db5:1 F5:2",
            "E5:1 G5:1 Bb5:1 Db6:1",
            "C6:2 r:2",
        ],
        "drums": [
            ["k..k............", "................"],
            ["k..k............", "........t......."],
        ],
    },
    "final_boss_theme": {
        "bpm": 172,
        "key": ("G", "minor"),
        "lead": "pulse",
        "harmony": "pulse50",
        "bass": "drive",
        "comp": "arp16",
        "reverb": (0.9, 0.12),
        "chords": [
            "Gm", "Gm", "Eb", "F", "Gm", "Gm", "Eb", "D",
            "Cm", "D", "Gm", "Eb", "Cm", "D", "Gm", "D",
        ],
        "melody": [
            "G5:.5 G5:.5 Bb5:.5 G5:.5 D6:1 C6:.5 Bb5:.5",
            "A5:.5 Bb5:.5 A5:.5 G5:.5 F5:1 D5:1",
            "G5:.5 G5:.5 Bb5:.5 G5:.5 Eb6:1 D6:.5 C6:.5",
            "C6:.5 D6:.5 C6:.5 A5:.5 F5:2",
            "G6:1 F6:.5 D6:.5 Bb5:1 D6:1",
            "C6:.5 Bb5:.5 A5:.5 Bb5:.5 G5:2",
            "Eb6:1 D6:.5 C6:.5 Bb5:1 G5:1",
            "F#5:1 A5:1 D6:1 C6:1",
            "Eb6:1.5 D6:.5 C6:1 G5:1",
            "D6:1.5 C6:.5 A5:1 F#5:1",
            "G5:.5 Bb5:.5 D6:.5 G6:.5 F6:1 D6:1",
            "Eb6:.5 D6:.5 C6:.5 Bb5:.5 G5:2",
            "C6:.5 Eb6:.5 G6:.5 Eb6:.5 C6:1 Eb6:1",
            "D6:.5 F#6:.5 A6:.5 F#6:.5 D6:2",
            "Bb5:.5 A5:.5 G5:.5 A5:.5 Bb5:1 D6:1",
            "C6:1 Bb5:1 A5:1 F#5:1",
        ],
        "drums": [
            ["k...k...k...k...", "....s.......s...", "hhhhhhhhhhhhhhhh"],
            ["k.k.k...k.k.k...", "....s.......s.ss", "hhhhhhhhhhhhhhhh"],
        ],
    },
    "woods_theme": {
        # The Whispering Woods: a plucked tune over a flute, light and a little
        # mysterious, with soft taps for footsteps in the leaves.
        "bpm": 100,
        "key": ("B", "minor"),
        "lead": "pluck",
        "harmony": "flute",
        "bass": "boom",
        "comp": "pluck_arp",
        "reverb": (1.8, 0.22),
        "sparkles": "bell",
        "chords": [
            "Bm", "G", "D", "A", "Bm", "G", "Em", "F#",
            "G", "A", "D", "Bm", "Em", "G", "F#7", "F#",
        ],
        "melody": [
            "F#5:1.5 D5:.5 B4:1 D5:1",
            "G5:1.5 F#5:.5 E5:1 D5:1",
            "F#5:1 A5:1 D6:1.5 C#6:.5",
            "A5:3 r:1",
            "B5:1.5 A5:.5 F#5:1 D5:1",
            "G5:1 B5:1 D6:1 B5:1",
            "E5:1 G5:1 B5:1.5 A5:.5",
            "F#5:2 C#5:2",
            "D5:1 G5:1 B5:1.5 A5:.5",
            "A5:1 C#6:1 E6:1 C#6:1",
            "D6:1.5 C#6:.5 A5:1 F#5:1",
            "F#5:1 D5:1 B4:2",
            "E5:1 G5:1 B5:1 E6:1",
            "D6:1 B5:1 G5:2",
            "F#5:1 A#5:1 C#6:1 E6:1",
            "F#5:2 r:2",
        ],
        "drums": [
            ["t.......t.......", "..c...c...c...c."],
            ["t.....t.t.......", "..c...c...c...cc"],
        ],
    },
    "mine_theme": {
        # The Old Mine: slow and echoing, a metallic tune over a deep pad,
        # bell drips, and tom hits like distant picks on rock.
        "bpm": 76,
        "key": ("E", "minor"),
        "lead": "steel",
        "harmony": "pluck",
        "bass": "long",
        "comp": "pad",
        "reverb": (3.0, 0.34),
        "sparkles": "bell",
        "chords": [
            "Em", "Em", "C", "C", "Am", "Am", "B", "B",
            "Em", "G", "D", "Am", "C", "Am", "B7", "B",
        ],
        "melody": [
            "E5:1.5 G5:.5 B5:2",
            "A5:1 G5:1 F#5:2",
            "E5:1.5 G5:.5 C6:2",
            "B5:2 r:2",
            "A5:1.5 C6:.5 E6:2",
            "D6:1 C6:1 B5:2",
            "B5:1 D#6:1 F#6:1 D#6:1",
            "B5:3 r:1",
            "E6:1.5 D6:.5 B5:2",
            "G5:1 A5:1 B5:2",
            "D6:1.5 A5:.5 F#5:2",
            "E5:1 A5:1 C6:2",
            "C6:1.5 B5:.5 G5:2",
            "E5:1 C5:1 A4:2",
            "B4:1 D#5:1 F#5:1 A5:1",
            "B5:2 r:2",
        ],
        "drums": [
            ["t...t.......t...", "................"],
            ["t...t.......t...", "....c.......c..."],
        ],
    },
    "night_theme": {
        # Night over the outdoor areas (src/effects/night.gd): a slow lullaby
        # on the flute over a plucked harp, bell stars twinkling, and only a
        # soft shaker the second time round.
        "bpm": 66,
        "key": ("D", "minor"),
        "lead": "flute",
        "harmony": "pluck",
        "bass": "long",
        "comp": "pluck_arp",
        "reverb": (2.6, 0.3),
        "sparkles": "bell",
        "chords": [
            "Dm", "Bb", "F", "C", "Dm", "Gm", "A", "A",
            "Bb", "C", "F", "Dm", "Gm", "Bb", "A7", "A",
        ],
        "melody": [
            "A4:1.5 D5:.5 F5:2",
            "D5:1 F5:1 Bb5:2",
            "A5:1.5 G5:.5 F5:1 C5:1",
            "E5:3 r:1",
            "A4:1.5 D5:.5 F5:1 A5:1",
            "G5:1.5 F5:.5 D5:2",
            "E5:1 C#5:1 E5:1 G5:1",
            "C#5:3 r:1",
            "F5:1.5 G5:.5 Bb5:2",
            "G5:1.5 A5:.5 C6:2",
            "A5:1 C6:1 F5:2",
            "D5:1 F5:1 A5:2",
            "Bb5:1.5 A5:.5 G5:1 D5:1",
            "F5:1 D5:1 Bb4:2",
            "C#5:1 E5:1 G5:1 E5:1",
            "A4:3 r:1",
        ],
        "drums": [
            ["................"],
            ["....c.......c...", "................"],
        ],
    },
}


def parse_chord(name):
    for size in (2, 1):
        root = name[:size]
        if size == 2 and (len(name) < 2 or name[1] not in "#b"):
            continue
        quality = name[size:]
        if quality in CHORD_SHAPES:
            base = midi(root + "3") % 12
            return base, CHORD_SHAPES[quality]
    raise ValueError(name)


def chord_spans(song):
    """[(start beat, beats, root pitch class, shape)] for every chord."""
    spans = []
    for bar, text in enumerate(song["chords"]):
        names = text.split()
        length = 4.0 / len(names)
        for i, name in enumerate(names):
            root, shape = parse_chord(name)
            spans.append((bar * 4.0 + i * length, length, root, shape))
    return spans


def parse_melody(song):
    events = []
    for bar, text in enumerate(song["melody"]):
        at = bar * 4.0
        total = 0.0
        for token in text.split():
            name, beats = token.split(":")
            beats = float(beats)
            if name != "r":
                events.append((at + total, beats, midi(name)))
            total += beats
        assert abs(total - 4.0) < 1e-6, f"bar {bar + 1} lasts {total} beats"
    return events


def harmonize(events, key):
    """The melody moved down a third, staying in the key's scale."""
    root = midi(key[0] + "4") % 12
    scale = SCALES[key[1]]
    out = []
    for start, beats, m in events:
        pc = (m - root) % 12
        if pc in scale:
            degree = scale.index(pc)
            target = scale[(degree - 2) % 7]
            step = (pc - target) % 12
            out.append((start, beats, m - step))
        else:
            out.append((start, beats, m - 4))
    return out


def bass_line(song, spans):
    style = song["bass"]
    events = []
    for start, length, root, shape in spans:
        low = 36 + (root - 0) % 12
        if low > 45:
            low -= 12
        fifth = low + 7
        octave = low + 12
        if style == "boom":
            pattern = [(0, 1, low), (1, 1, fifth), (2, 1, octave), (3, 1, fifth)]
        elif style == "gallop":
            pattern = [(0, .5, low), (.5, .5, low), (1, .5, octave), (1.5, .5, low),
                       (2, .5, low), (2.5, .5, low), (3, .5, fifth), (3.5, .5, octave)]
        elif style == "drive":
            pattern = [(i * .5, .45, low if i % 4 != 3 else octave) for i in range(8)]
        elif style == "long":
            pattern = [(0, 2, low), (2, 2, low if length < 4 else fifth - 12)]
        elif style == "calypso":
            pattern = [(0, 1.5, low), (1.5, .5, fifth), (2, 1, octave), (3, 1, fifth)]
        else:
            raise ValueError(style)
        scale = length / 4.0
        for at, beats, m in pattern:
            if at * scale < length - 1e-6:
                events.append((start + at * scale, beats * scale, m))
    return events


def comp_part(song, spans):
    """The chord part: arpeggios, pads, or off-beat stabs."""
    style = song["comp"]
    events = []
    for start, length, root, shape in spans:
        tones = [60 + (root % 12) + s for s in shape]
        tones = [t - 12 if t > 67 else t for t in tones]
        tones.sort()
        up = tones + [tones[0] + 12]
        if style == "arp8":
            steps = int(length * 2)
            seq = up + up[-2:0:-1]
            for i in range(steps):
                events.append((start + i * .5, .4, seq[i % len(seq)] + 12))
        elif style == "arp16":
            steps = int(length * 4)
            for i in range(steps):
                events.append((start + i * .25, .2, up[i % len(up)] + 12))
        elif style == "pad":
            for t in tones:
                events.append((start, length, t))
        elif style == "offbeat":
            for i in range(int(length)):
                for t in tones:
                    events.append((start + i + .5, .3, t + 12))
        elif style == "pluck_arp":
            for i in range(int(length)):
                events.append((start + i, .9, up[i % len(up)]))
        else:
            raise ValueError(style)
    return events


def sparkle_part(song, bars, rng):
    root = midi(song["key"][0] + "6")
    scale = SCALES[song["key"][1]]
    pentatonic = [s for s in scale if s in (0, 2, 3, 4, 7, 9, 10)]
    events = []
    for bar in range(bars):
        if rng.random() < 0.55:
            at = bar * 4.0 + rng.integers(0, 8) * 0.5
            events.append((at, 1.0, root + int(rng.choice(pentatonic))))
    return events


def render_part(buffer, events, instrument, gain, beat, swing, pan, rng, offset_beats=0.0):
    make = INSTRUMENTS[instrument]
    left = np.cos((pan + 1.0) * np.pi / 4.0)
    right = np.sin((pan + 1.0) * np.pi / 4.0)
    for start, beats, m in events:
        at = start + offset_beats
        if swing and abs((at % 1.0) - 0.5) < 1e-6:
            at += swing
        vel = gain * (1.0 + rng.uniform(-0.06, 0.06))
        s = make(freq(m), beats * beat, vel)
        i = int(round(at * beat * SR))
        place(buffer[0], s * left, i)
        place(buffer[1], s * right, i)


def render_drums(buffer, lines, bars, beat, swing, offset_beats, rng):
    for bar in range(bars):
        for line in lines:
            for i, letter in enumerate(line):
                if letter == ".":
                    continue
                at = offset_beats + bar * 4.0 + i * 0.25
                if swing and i % 4 == 2:
                    at += swing
                hit = DRUMS[letter] * DRUM_GAIN[letter] * (1.0 + rng.uniform(-0.1, 0.1))
                pan = {"h": 0.25, "c": -0.25}.get(letter, 0.0)
                s = int(round(at * beat * SR))
                place(buffer[0], hit * np.cos((pan + 1) * np.pi / 4), s)
                place(buffer[1], hit * np.sin((pan + 1) * np.pi / 4), s)


def render_song(name, song):
    rng = np.random.default_rng(sum(ord(c) for c in name))
    beat = 60.0 / song["bpm"]
    bars = len(song["melody"])
    passes = 2
    loop_beats = bars * 4.0 * passes
    loop_n = int(round(loop_beats * beat * SR))
    tail_n = int(3.5 * SR)
    dry = np.zeros((2, loop_n + tail_n))
    spans = chord_spans(song)
    melody = parse_melody(song)
    harmony = harmonize(melody, song["key"])
    bass = bass_line(song, spans)
    comp = comp_part(song, spans)
    swing = song.get("swing", 0.0)
    lead_gain = {"pulse": 0.24, "flute": 0.32, "pluck": 0.4, "steel": 0.36}[song["lead"]]
    harmony_gain = {"arp": 0.13, "pulse50": 0.1, "flute": 0.2, "pluck": 0.22}[song["harmony"]]
    comp_inst = {"arp8": "arp", "arp16": "arp", "pad": "pad", "offbeat": "pluck",
                 "pluck_arp": "pluck"}[song["comp"]]
    comp_gain = {"arp": 0.09, "pad": 0.13, "pluck": 0.16}[comp_inst]
    bass_inst = "bass_pulse" if song["bass"] == "drive" else "bass"
    bass_gain = 0.34 if bass_inst == "bass" else 0.28
    for p in range(passes):
        offset = p * bars * 4.0
        render_part(dry, melody, song["lead"], lead_gain, beat, swing, -0.1, rng, offset)
        render_part(dry, comp, comp_inst, comp_gain, beat, swing, 0.35, rng, offset)
        render_part(dry, bass, bass_inst, bass_gain, beat, swing, 0.0, rng, offset)
        if p == 1:
            render_part(dry, harmony, song["harmony"], harmony_gain, beat, swing, 0.3, rng,
                        offset)
        if "sparkles" in song:
            render_part(dry, sparkle_part(song, bars, rng), song["sparkles"], 0.08, beat, 0.0,
                        0.5 * (1 if p else -1), rng, offset)
        render_drums(dry, song["drums"][p], bars, beat, swing, offset, rng)
    # Echo: a mono feed (minus the bass) into a stereo room.
    seconds, amount = song["reverb"]
    ir_l = reverb_ir(SR, seconds, np.random.default_rng(1))
    ir_r = reverb_ir(SR, seconds, np.random.default_rng(2))
    feed = lowpass(dry[0] + dry[1], SR, 6000.0) * 0.5
    wet = np.stack([convolve(feed, ir_l), convolve(feed, ir_r)])[:, : dry.shape[1]]
    mixed = dry + wet * amount * 2.2
    # Wrap the part that rings past the loop's end back onto its start.
    out = mixed[:, :loop_n].copy()
    out[:, :tail_n] += mixed[:, loop_n:loop_n + tail_n]
    return out


def victory_fanfare():
    beat = 60.0 / 120.0
    rng = np.random.default_rng(5)
    total = 6.0
    buffer = np.zeros((2, int(total * SR)))
    lead = [(0, .33, "G4"), (.33, .33, "C5"), (.67, .33, "E5"), (1, 1, "G5"), (2, .5, "E5"),
            (2.5, 1.5, "G5"), (4, .33, "A5"), (4.33, .33, "B5"), (4.67, .33, "C6"),
            (5, 3, "C6")]
    harm = [(1, 1, "E5"), (2, .5, "C5"), (2.5, 1.5, "E5"), (5, 3, "G5")]
    third = [(5, 3, "E5")]
    bass = [(0, 1, "C3"), (1, 1, "C3"), (2, 1, "G2"), (3, 1, "G2"), (4, 1, "F2"),
            (5, 3, "C3")]

    def ev(items):
        return [(a, b, midi(n)) for a, b, n in items]

    render_part(buffer, ev(lead), "pulse", 0.26, beat, 0.0, -0.1, rng)
    render_part(buffer, ev(harm), "pulse50", 0.12, beat, 0.0, 0.3, rng)
    render_part(buffer, ev(third), "flute", 0.2, beat, 0.0, 0.2, rng)
    render_part(buffer, ev(bass), "bass", 0.36, beat, 0.0, 0.0, rng)
    render_drums(buffer, ["k...k...k...k...", "............ssss"], 1, beat, 0.0, 0.0, rng)
    render_drums(buffer, ["k..............."], 1, beat, 0.0, 5.0, rng)
    ir_l = reverb_ir(SR, 1.4, np.random.default_rng(1))
    ir_r = reverb_ir(SR, 1.4, np.random.default_rng(2))
    feed = (buffer[0] + buffer[1]) * 0.5
    wet = np.stack([convolve(feed, ir_l), convolve(feed, ir_r)])[:, : buffer.shape[1]]
    out = buffer + wet * 0.35
    fade = int(0.6 * SR)
    out[:, -fade:] *= np.linspace(1.0, 0.0, fade)
    return out


def finish(x, target_rms=0.12, peak=0.89):
    rms = np.sqrt(np.mean(x**2))
    scale = min(target_rms / (rms + 1e-9), peak / (np.max(np.abs(x)) + 1e-9))
    return x * scale


def write_ogg(path, x):
    pcm = (np.clip(x, -1.0, 1.0) * 32767.0).astype("<i2").T.copy()
    with tempfile.TemporaryDirectory() as folder:
        temp = os.path.join(folder, "track.wav")
        with wavefile.open(temp, "wb") as handle:
            handle.setnchannels(2)
            handle.setsampwidth(2)
            handle.setframerate(SR)
            handle.writeframes(pcm.tobytes())
        subprocess.run(
            ["ffmpeg", "-loglevel", "error", "-y", "-i", temp, "-map_metadata", "-1",
             "-c:a", "libvorbis", "-q:a", "3", path],
            check=True,
        )


def main():
    project = sys.argv[1]
    wanted = sys.argv[2:]
    folder = os.path.join(project, "assets", "audio", "music")
    for name, song in SONGS.items():
        if wanted and name not in wanted:
            continue
        x = finish(render_song(name, song))
        write_ogg(os.path.join(folder, name + ".ogg"), x)
        print(f"{name}: {x.shape[1] / SR:.1f} s, peak {np.max(np.abs(x)):.2f}")
    if not wanted or "victory_fanfare" in wanted:
        x = finish(victory_fanfare())
        write_ogg(os.path.join(folder, "victory_fanfare.ogg"), x)
        print(f"victory_fanfare: {x.shape[1] / SR:.1f} s")


if __name__ == "__main__":
    main()
