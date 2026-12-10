"""Makes the game's sound effects (22050 Hz, mono, 16-bit WAV) into
assets/audio/sfx/. Every sound is built from plain waves and noise below.

Needs Python 3 with numpy (pip install numpy). From the project folder:
    python3 raw_assets/audio/synth/make_sfx.py .
"""

import os
import sys
import wave as wavefile

import numpy as np

from synth import (
    adsr,
    attack_ramp,
    exp_decay,
    filtered_noise,
    freq,
    glide,
    highpass,
    lowpass,
    midi,
    place,
    times,
    wave,
)

SR = 22050
RNG = np.random.default_rng(7)


def n_of(seconds):
    return int(seconds * SR)


def tone(kind, f0, f1, seconds, duty=0.5, brightness=None, curve="exp"):
    n = n_of(seconds)
    return wave(kind, glide(f0, f1, n, SR, curve), SR, duty, brightness)


def noise(seconds, low=None, high=None):
    return filtered_noise(n_of(seconds), SR, RNG, low, high)


def mix(length, *parts):
    """parts: (sound, start seconds, gain)."""
    out = np.zeros(n_of(length))
    for sound, start, gain in parts:
        place(out, sound * gain, n_of(start))
    return out


def notes(sequence, kind="square", duty=0.5, gap=0.0, decay=None, tail=0.3, brightness=None):
    """sequence: (note name, seconds) pairs played one after another."""
    total = sum(s for _, s in sequence) + tail
    out = np.zeros(n_of(total))
    at = 0.0
    for name, seconds in sequence:
        if name != "r":
            f = freq(midi(name))
            length = seconds + (tail if decay else 0.0) - gap
            n = n_of(length)
            s = wave(kind, np.full(n, f), SR, duty, brightness)
            if decay:
                s *= exp_decay(n, SR, decay) * attack_ramp(n, SR, 0.004)
            else:
                s *= adsr(n, SR, 0.004, 0.03, 0.75, 0.02)
            place(out, s, n_of(at))
        at += seconds
    return out


def fade_edges(x, fade_in=0.002, fade_out=0.01):
    x = x.copy()
    a = min(len(x), n_of(fade_in))
    b = min(len(x), n_of(fade_out))
    if a > 0:
        x[:a] *= np.linspace(0.0, 1.0, a)
    if b > 0:
        x[-b:] *= np.linspace(1.0, 0.0, b)
    return x


def trim_silence(x, threshold=0.0015):
    loud = np.nonzero(np.abs(x) > threshold * np.max(np.abs(x)))[0]
    if len(loud) == 0:
        return x
    return x[: loud[-1] + n_of(0.01)]


# --- the sounds ---------------------------------------------------------------


def sword_swing():
    # A quick whoosh that rises and falls, plus the crystal blade's ring.
    n = n_of(0.2)
    t = times(n, SR)
    low = filtered_noise(n, SR, RNG, 500, 1800)
    high = filtered_noise(n, SR, RNG, 1800, 6000)
    sweep = np.clip(t / 0.09, 0.0, 1.0)
    shape = np.sin(np.pi * np.clip(t / 0.2, 0.0, 1.0)) ** 1.5
    whoosh = (low * (1.0 - sweep) + high * sweep) * shape
    ring_n = n_of(0.32)
    ring = tone("sine", 2637, 2480, 0.32) + 0.45 * tone("sine", 3951, 3800, 0.32)
    ring *= exp_decay(ring_n, SR, 0.07) * attack_ramp(ring_n, SR, 0.01)
    return mix(0.36, (whoosh, 0.0, 0.55), (ring, 0.03, 0.22))


def sword_hit():
    n = n_of(0.14)
    thud = tone("square", 260, 90, 0.14, duty=0.5, brightness=2500)
    thud *= exp_decay(n, SR, 0.04)
    crack = noise(0.05, 300, 5000) * exp_decay(n_of(0.05), SR, 0.012)
    ping = tone("sine", 1760, 1700, 0.12) * exp_decay(n_of(0.12), SR, 0.03)
    return mix(0.16, (thud, 0.0, 0.6), (crack, 0.0, 0.5), (ping, 0.0, 0.15))


def arrow_shoot():
    n = n_of(0.22)
    twang = tone("triangle", 420, 300, 0.22) * exp_decay(n, SR, 0.06)
    twang += 0.3 * tone("square", 840, 600, 0.22, duty=0.3, brightness=3000) * exp_decay(
        n, SR, 0.03
    )
    whoosh = noise(0.14, 2000, 7000)
    whoosh *= np.sin(np.pi * np.linspace(0, 1, len(whoosh))) ** 2
    return mix(0.24, (twang, 0.0, 0.7), (whoosh, 0.02, 0.18))


def arrow_hit():
    n = n_of(0.1)
    thunk = tone("sine", 220, 90, 0.1) * exp_decay(n, SR, 0.03)
    tick = noise(0.03, 800, 6000) * exp_decay(n_of(0.03), SR, 0.006)
    return mix(0.11, (thunk, 0.0, 0.8), (tick, 0.0, 0.4))


def enemy_hurt():
    n = n_of(0.12)
    blip = tone("square", 700, 280, 0.12, duty=0.25, brightness=4000)
    blip *= adsr(n, SR, 0.002, 0.04, 0.6, 0.05)
    return mix(0.13, (blip, 0.0, 0.55))


def enemy_die():
    pop = noise(0.25, 200, 4000) * exp_decay(n_of(0.25), SR, 0.05)
    fall = tone("square", 600, 80, 0.3, duty=0.5, brightness=2500)
    fall *= adsr(n_of(0.3), SR, 0.002, 0.05, 0.7, 0.15)
    sparkle = notes([("E6", 0.04), ("B6", 0.04), ("E7", 0.04)], "square", 0.25, decay=0.04)
    return mix(0.42, (pop, 0.0, 0.45), (fall, 0.0, 0.35), (sparkle, 0.12, 0.12))


def boss_stomp():
    n = n_of(0.5)
    boom = tone("sine", 95, 38, 0.5) * exp_decay(n, SR, 0.14) * attack_ramp(n, SR, 0.003)
    rumble = noise(0.5, 30, 400) * exp_decay(n, SR, 0.12)
    crack = noise(0.06, 300, 3000) * exp_decay(n_of(0.06), SR, 0.015)
    return mix(0.5, (boom, 0.0, 0.9), (rumble, 0.0, 0.5), (crack, 0.0, 0.35))


def boss_roar():
    n = n_of(0.9)
    t = times(n, SR)
    f = glide(150, 82, n, SR) * (1.0 + 0.03 * np.sin(2 * np.pi * 23 * t))
    growl = wave("saw", f, SR, brightness=900)
    growl += 0.6 * wave("saw", f * 1.01, SR, brightness=900)
    grit = filtered_noise(n, SR, RNG, 200, 1500)
    env = adsr(n, SR, 0.08, 0.2, 0.75, 0.4)
    roar = (growl * 0.6 + grit * 0.4) * env * (0.8 + 0.2 * np.sin(2 * np.pi * 9 * t))
    return mix(0.9, (lowpass(roar, SR, 1800), 0.0, 0.8))


def boss_charge():
    n = n_of(0.45)
    rise = tone("square", 120, 520, 0.45, duty=0.5, brightness=1500)
    rise *= attack_ramp(n, SR, 0.3) * adsr(n, SR, 0.01, 0.0, 1.0, 0.06)
    rush = noise(0.45, 300, 2500) * attack_ramp(n, SR, 0.4)
    return mix(0.46, (rise, 0.0, 0.35), (rush, 0.0, 0.25))


def orb_fire():
    n = n_of(0.3)
    t = times(n, SR)
    f = glide(260, 900, n, SR) * (1.0 + 0.05 * np.sin(2 * np.pi * 30 * t))
    pew = wave("triangle", f, SR) * adsr(n, SR, 0.005, 0.08, 0.5, 0.15)
    shimmer = wave("sine", f * 2.0, SR) * exp_decay(n, SR, 0.08)
    return mix(0.31, (pew, 0.0, 0.6), (shimmer, 0.0, 0.2))


def player_hurt():
    n = n_of(0.28)
    t = times(n, SR)
    f = glide(520, 160, n, SR) * (1.0 + 0.08 * np.sin(2 * np.pi * 38 * t))
    ouch = wave("square", f, SR, duty=0.5, brightness=3000) * adsr(n, SR, 0.002, 0.06, 0.6, 0.1)
    hit = noise(0.08, 200, 4000) * exp_decay(n_of(0.08), SR, 0.02)
    return mix(0.3, (ouch, 0.0, 0.45), (hit, 0.0, 0.4))


def jump():
    n = n_of(0.14)
    up = tone("square", 330, 700, 0.14, duty=0.25, brightness=5000)
    up *= adsr(n, SR, 0.002, 0.03, 0.6, 0.06)
    return mix(0.15, (up, 0.0, 0.35))


def land():
    n = n_of(0.09)
    thump = tone("sine", 140, 60, 0.09) * exp_decay(n, SR, 0.025)
    dust = noise(0.06, 200, 2500) * exp_decay(n_of(0.06), SR, 0.015)
    return mix(0.1, (thump, 0.0, 0.7), (dust, 0.0, 0.25))


def dash():
    n = n_of(0.22)
    t = times(n, SR)
    low = filtered_noise(n, SR, RNG, 300, 1500)
    high = filtered_noise(n, SR, RNG, 1500, 5000)
    sweep = np.clip(t / 0.12, 0.0, 1.0)
    shape = np.sin(np.pi * np.clip(t / 0.22, 0.0, 1.0)) ** 1.2
    whoosh = (high * (1.0 - sweep) + low * sweep) * shape
    zip_ = tone("square", 900, 300, 0.1, duty=0.125, brightness=4000)
    zip_ *= exp_decay(n_of(0.1), SR, 0.03)
    return mix(0.23, (whoosh, 0.0, 0.55), (zip_, 0.0, 0.1))


def potion():
    bubbles = np.zeros(n_of(0.5))
    for i in range(7):
        start = 0.05 * i + RNG.uniform(0, 0.02)
        f0 = 400 + 90 * i + RNG.uniform(-30, 30)
        b = tone("sine", f0, f0 * 1.8, 0.07) * exp_decay(n_of(0.07), SR, 0.03)
        place(bubbles, b, n_of(start))
    chime = notes(
        [("C6", 0.07), ("E6", 0.07), ("G6", 0.07), ("C7", 0.25)], "triangle", decay=0.15
    )
    return mix(1.0, (bubbles, 0.0, 0.5), (chime, 0.32, 0.45))


def coin():
    a = notes([("B5", 0.06)], "square", 0.5, decay=None, tail=0.0, brightness=6000)
    b = notes([("E6", 0.28)], "square", 0.5, decay=0.09, tail=0.1, brightness=6000)
    return mix(0.45, (a, 0.0, 0.3), (b, 0.06, 0.3))


def heart():
    chime = notes([("G5", 0.06), ("C6", 0.06), ("E6", 0.06), ("G6", 0.2)], "triangle", decay=0.12)
    sparkle = notes([("C7", 0.05), ("E7", 0.2)], "sine", decay=0.08)
    return mix(0.6, (chime, 0.0, 0.55), (sparkle, 0.18, 0.15))


def item_get():
    # A small fanfare: a run up, then a held major chord.
    lead = notes(
        [("G4", 0.09), ("C5", 0.09), ("E5", 0.09), ("G5", 0.09), ("C6", 0.55)],
        "square",
        0.25,
        decay=0.35,
        tail=0.4,
        brightness=5000,
    )
    harmony = notes(
        [("r", 0.36), ("E5", 0.55)], "square", 0.125, decay=0.35, tail=0.4, brightness=4000
    )
    third = notes([("r", 0.36), ("G5", 0.55)], "triangle", decay=0.4, tail=0.4)
    bass = notes([("C3", 0.36), ("C4", 0.55)], "triangle", decay=0.3, tail=0.4)
    return mix(1.4, (lead, 0.0, 0.35), (harmony, 0.0, 0.18), (third, 0.0, 0.25), (bass, 0.0, 0.4))


def purchase():
    first = coin()
    return mix(0.6, (first, 0.0, 0.8), (first, 0.11, 0.8))


def chest_open():
    n = n_of(0.3)
    t = times(n, SR)
    f = 150 + 40 * np.sin(2 * np.pi * 7 * t) + 120 * t
    creak = wave("saw", f, SR, brightness=1200) * adsr(n, SR, 0.02, 0.1, 0.6, 0.12)
    pop = tone("sine", 300, 120, 0.08) * exp_decay(n_of(0.08), SR, 0.02)
    return mix(0.42, (lowpass(creak, SR, 1500), 0.0, 0.35), (pop, 0.28, 0.6))


def door_unlock():
    click = noise(0.02, 1500, 8000) * exp_decay(n_of(0.02), SR, 0.004)
    clack = noise(0.03, 600, 5000) * exp_decay(n_of(0.03), SR, 0.008)
    ping = notes([("A6", 0.05), ("E7", 0.25)], "sine", decay=0.1)
    return mix(0.5, (click, 0.0, 0.6), (clack, 0.09, 0.7), (ping, 0.15, 0.3))


def door():
    n = n_of(0.18)
    thud = tone("sine", 120, 70, 0.18) * exp_decay(n, SR, 0.05)
    knock = noise(0.05, 150, 1500) * exp_decay(n_of(0.05), SR, 0.015)
    step = noise(0.04, 300, 2000) * exp_decay(n_of(0.04), SR, 0.01)
    return mix(0.25, (thud, 0.0, 0.7), (knock, 0.0, 0.5), (step, 0.12, 0.3))


def locked():
    bonk = notes([("D4", 0.08), ("A3", 0.18)], "square", 0.5, decay=0.06, brightness=2000)
    rattle = noise(0.08, 800, 4000) * exp_decay(n_of(0.08), SR, 0.02)
    return mix(0.4, (bonk, 0.0, 0.35), (rattle, 0.0, 0.25))


def crystal_break():
    out = np.zeros(n_of(0.8))
    burst = noise(0.3, 2500, 9000) * exp_decay(n_of(0.3), SR, 0.05)
    place(out, burst * 0.5, 0)
    for _ in range(14):
        start = RNG.uniform(0.0, 0.25)
        f = RNG.uniform(1800, 5200)
        length = RNG.uniform(0.15, 0.45)
        n = n_of(length)
        ping = wave("sine", np.full(n, f), SR) + 0.3 * wave("sine", np.full(n, f * 2.76), SR)
        ping *= exp_decay(n, SR, length / 4) * attack_ramp(n, SR, 0.002)
        place(out, ping * RNG.uniform(0.08, 0.18), n_of(start))
    thump = tone("sine", 200, 80, 0.12) * exp_decay(n_of(0.12), SR, 0.03)
    place(out, thump * 0.5, 0)
    return out


def crystal_clink():
    n = n_of(0.4)
    ping = wave("sine", np.full(n, 2093.0), SR) + 0.5 * wave("sine", np.full(n, 3290.0), SR)
    ping += 0.25 * wave("sine", np.full(n, 5400.0), SR)
    ping *= exp_decay(n, SR, 0.09) * attack_ramp(n, SR, 0.001)
    tick = noise(0.02, 3000, 9000) * exp_decay(n_of(0.02), SR, 0.004)
    return mix(0.4, (ping, 0.0, 0.35), (tick, 0.0, 0.3))


def splash():
    n = n_of(0.45)
    t = times(n, SR)
    body = filtered_noise(n, SR, RNG, 400, 3500) * np.exp(-t / 0.1) * attack_ramp(n, SR, 0.01)
    spray = filtered_noise(n, SR, RNG, 3000, 9000) * np.exp(-t / 0.05)
    drops = np.zeros(n)
    for _ in range(6):
        f0 = RNG.uniform(500, 1200)
        d = tone("sine", f0, f0 * 1.6, 0.05) * exp_decay(n_of(0.05), SR, 0.015)
        place(drops, d, n_of(RNG.uniform(0.05, 0.3)))
    return mix(0.45, (body, 0.0, 0.45), (spray, 0.0, 0.2), (drops, 0.0, 0.3))


def menu_move():
    blip = notes([("A5", 0.035)], "square", 0.25, decay=0.025, tail=0.02, brightness=5000)
    return mix(0.06, (blip, 0.0, 0.3))


def menu_select():
    blip = notes([("A5", 0.05), ("E6", 0.12)], "square", 0.25, decay=0.05, brightness=5000)
    return mix(0.3, (blip, 0.0, 0.3))


def menu_back():
    blip = notes([("E6", 0.05), ("A5", 0.12)], "square", 0.25, decay=0.05, brightness=5000)
    return mix(0.3, (blip, 0.0, 0.3))


def pause():
    blip = notes([("E6", 0.06), ("B5", 0.06), ("E6", 0.06), ("B6", 0.15)], "square", 0.5,
                 decay=0.05, brightness=5000)
    return mix(0.5, (blip, 0.0, 0.25))


def game_over():
    lead = notes(
        [("G5", 0.22), ("F#5", 0.22), ("F5", 0.22), ("E5", 0.22), ("r", 0.1), ("C5", 0.8)],
        "square",
        0.25,
        decay=0.5,
        tail=0.5,
        brightness=4000,
    )
    bass = notes(
        [("C4", 0.22), ("B3", 0.22), ("Bb3", 0.22), ("A3", 0.22), ("r", 0.1), ("C3", 0.8)],
        "triangle",
        decay=0.5,
        tail=0.5,
    )
    return mix(2.4, (lead, 0.0, 0.3), (bass, 0.0, 0.45))


def text_blip():
    blip = notes([("D5", 0.03)], "square", 0.5, decay=0.02, tail=0.02, brightness=3000)
    return mix(0.06, (blip, 0.0, 0.25))


def bomb_fuse():
    # A short sizzle when a bomb is lit.
    n = n_of(0.5)
    hiss = noise(0.5, 3000, 9000)
    crackle = (RNG.random(n) < 0.004) * RNG.uniform(-1.0, 1.0, n)
    flicker = 0.7 + 0.3 * np.sin(2 * np.pi * 23 * times(n, SR))
    body = (hiss * 0.5 * flicker + crackle) * adsr(n, SR, 0.03, 0.1, 0.7, 0.15)
    return body


def bomb_explode():
    # A deep boom, a burst of noise and a long rumble.
    n = n_of(1.2)
    boom = tone("sine", 110, 32, 1.2) * exp_decay(n, SR, 0.28)
    burst = lowpass(noise(1.2, None, None), SR, 2400) * exp_decay(n, SR, 0.18)
    crack = noise(0.06, 1500, 9000) * exp_decay(n_of(0.06), SR, 0.015)
    rumble = lowpass(noise(1.2), SR, 180) * exp_decay(n, SR, 0.45) * attack_ramp(n, SR, 0.05)
    return mix(1.25, (boom, 0.0, 0.9), (burst, 0.0, 0.6), (crack, 0.0, 0.5), (rumble, 0.0, 0.9))


def wall_crumble():
    # Stones breaking off and tumbling down.
    out = np.zeros(n_of(1.0))
    for _ in range(18):
        start = RNG.uniform(0.0, 0.6)
        length = RNG.uniform(0.04, 0.12)
        n = n_of(length)
        low = RNG.uniform(150, 500)
        knock = noise(length, low, low * 6) * exp_decay(n, SR, length / 3)
        place(out, knock * RNG.uniform(0.3, 0.7), n_of(start))
    thud = tone("sine", 90, 45, 0.4) * exp_decay(n_of(0.4), SR, 0.12)
    place(out, thud * 0.8, 0)
    dust = lowpass(noise(1.0), SR, 900) * exp_decay(n_of(1.0), SR, 0.3)
    return out + dust * 0.25


def secret():
    # A bright, rising arpeggio: something hidden was found.
    run = [("C5", 0.07), ("E5", 0.07), ("G5", 0.07), ("B5", 0.07), ("D6", 0.07),
           ("G6", 0.45)]
    lead = notes(run, "square", 0.25, decay=0.25, tail=0.4, brightness=5000)
    echo = notes([("r", 0.05)] + run, "triangle", decay=0.3, tail=0.4)
    shimmer = notes([("r", 0.35), ("D7", 0.1), ("G7", 0.4)], "sine", decay=0.2, tail=0.3)
    return mix(1.2, (lead, 0.0, 0.3), (echo, 0.0, 0.3), (shimmer, 0.0, 0.12))


def sentry_warn():
    # Three quick rising beeps: a sentry is about to fire.
    beeps = notes([("A5", 0.08), ("r", 0.04), ("C6", 0.08), ("r", 0.04), ("E6", 0.12)],
                  "square", 0.3, decay=0.08, tail=0.05, brightness=4000)
    whine = tone("sine", 600, 1500, 0.4) * attack_ramp(n_of(0.4), SR, 0.3)
    return mix(0.45, (beeps, 0.0, 0.35), (whine, 0.0, 0.12))


def spin_ready():
    # A bright double ping: the spin attack is charged.
    ping = notes([("E6", 0.06), ("B6", 0.22)], "triangle", decay=0.12, tail=0.2)
    shine = tone("sine", 3951, 3951, 0.25) * exp_decay(n_of(0.25), SR, 0.06)
    return mix(0.4, (ping, 0.0, 0.5), (shine, 0.06, 0.15))


def sword_spin():
    # A long whoosh that goes round twice, with the blade's ring on top.
    n = n_of(0.42)
    t = times(n, SR)
    low = filtered_noise(n, SR, RNG, 400, 1500)
    high = filtered_noise(n, SR, RNG, 1500, 5500)
    turn = 0.5 + 0.5 * np.sin(2 * np.pi * t / 0.21 - np.pi / 2)
    shape = np.sin(np.pi * np.clip(t / 0.42, 0.0, 1.0)) ** 0.8
    whoosh = (low * (1.0 - turn) + high * turn) * shape
    ring = tone("sine", 2349, 2093, 0.45) + 0.4 * tone("sine", 3520, 3136, 0.45)
    ring *= exp_decay(n_of(0.45), SR, 0.12) * attack_ramp(n_of(0.45), SR, 0.02)
    return mix(0.5, (whoosh, 0.0, 0.6), (ring, 0.02, 0.2))


def grass_cut():
    # A short leafy rustle: two quick bursts of bright noise.
    a = noise(0.07, 2500, 9000) * exp_decay(n_of(0.07), SR, 0.02)
    b = noise(0.09, 1500, 6000) * exp_decay(n_of(0.09), SR, 0.03)
    return mix(0.14, (a, 0.0, 0.6), (b, 0.035, 0.5))


def pot_break():
    # Clay shattering: a dull knock, a crunchy burst, then a few shards
    # tinkling down.
    out = np.zeros(n_of(0.5))
    knock = tone("sine", 260, 110, 0.09) * exp_decay(n_of(0.09), SR, 0.025)
    place(out, knock * 0.6, 0)
    crunch = noise(0.12, 900, 5000) * exp_decay(n_of(0.12), SR, 0.03)
    place(out, crunch * 0.55, 0)
    for _ in range(7):
        f = RNG.uniform(900, 2400)
        length = RNG.uniform(0.04, 0.09)
        n = n_of(length)
        shard = wave("triangle", np.full(n, f), SR) * exp_decay(n, SR, length / 3)
        place(out, shard * RNG.uniform(0.1, 0.2), n_of(RNG.uniform(0.04, 0.32)))
    return out


def block_push():
    # A heavy stone block grinding over stone: low rumbling noise that
    # swells and fades, with a few gritty ticks.
    n = n_of(0.3)
    t = times(n, SR)
    swell = np.sin(np.pi * np.clip(t / 0.3, 0, 1)) ** 0.7
    rumble = filtered_noise(n, SR, RNG, 60, 500) * swell
    grit = filtered_noise(n, SR, RNG, 1500, 4000) * swell * 0.25
    out = rumble * 0.8 + grit
    for _ in range(5):
        tick = noise(0.015, 2000, 6000) * exp_decay(n_of(0.015), SR, 0.004)
        place(out, tick * 0.3, n_of(RNG.uniform(0.03, 0.25)))
    return out


def block_lock():
    # The block drops into its socket: a deep thud, then a soft rising chime.
    out = np.zeros(n_of(0.7))
    thud = tone("sine", 140, 55, 0.18) * exp_decay(n_of(0.18), SR, 0.05)
    place(out, thud * 0.9, 0)
    dust = noise(0.1, 200, 1500) * exp_decay(n_of(0.1), SR, 0.03)
    place(out, dust * 0.4, 0)
    for i, name in enumerate(("E5", "B5")):
        n = n_of(0.35)
        ping = wave("sine", np.full(n, freq(midi(name))), SR) * exp_decay(n, SR, 0.1)
        place(out, ping * attack_ramp(n, SR, 0.004) * 0.3, n_of(0.12 + i * 0.09))
    return out


def low_health():
    # Two soft, high beeps: the warning for the last heart.
    beep = notes([("B5", 0.07), ("r", 0.05), ("B5", 0.07)], "square", 0.25, decay=0.05,
                 tail=0.05, brightness=3000)
    return beep


def burrow():
    # Earth bursting open: a low, crumbly rush of dirt and a few pebbles.
    n = n_of(0.32)
    t = times(n, SR)
    swell = np.clip(t / 0.04, 0, 1) * np.exp(-t / 0.1)
    out = filtered_noise(n, SR, RNG, 80, 900) * swell
    for _ in range(4):
        pebble = noise(0.02, 1200, 3500) * exp_decay(n_of(0.02), SR, 0.006)
        place(out, pebble * 0.35, n_of(RNG.uniform(0.04, 0.24)))
    return out


def shield_block():
    # A shot glancing off the shield: a bright metal clang with a short ring.
    out = np.zeros(n_of(0.45))
    click = noise(0.02, 2000, 8000) * exp_decay(n_of(0.02), SR, 0.005)
    place(out, click * 0.5, 0)
    for f, amp, length in ((1180, 0.5, 0.09), (1730, 0.35, 0.07), (2610, 0.3, 0.05),
                           (3920, 0.2, 0.035)):
        n = n_of(0.45)
        ring = wave("sine", np.full(n, f), SR) * exp_decay(n, SR, length)
        place(out, ring * amp, 0)
    return out


def waystone_wake():
    # An old stone waking: a low hum swells under a slow, rising chime.
    n = n_of(1.3)
    t = times(n, SR)
    swell = np.clip(t / 0.5, 0, 1) * np.exp(-np.clip(t - 0.6, 0, None) / 0.3)
    hum = (wave("sine", np.full(n, 110.0), SR) + 0.5 * wave("sine", np.full(n, 165.0), SR))
    out = hum * swell * 0.35
    for i, name in enumerate(("A4", "E5", "A5", "C#6", "E6")):
        m = n_of(0.6)
        ping = wave("triangle", np.full(m, freq(midi(name))), SR) * exp_decay(m, SR, 0.18)
        place(out, ping * attack_ramp(m, SR, 0.005) * 0.25, n_of(0.15 + i * 0.12))
    shimmer = notes([("A6", 0.12), ("E7", 0.4)], "sine", decay=0.15, tail=0.3)
    place(out, shimmer * 0.1, n_of(0.75))
    return out


def waystone_travel():
    # Whisked away: a rising airy sweep with sparkles on top.
    n = n_of(0.7)
    t = times(n, SR)
    shape = np.sin(np.pi * np.clip(t / 0.7, 0, 1)) ** 1.2
    low = filtered_noise(n, SR, RNG, 300, 1200)
    high = filtered_noise(n, SR, RNG, 1500, 6000)
    rise = np.clip(t / 0.7, 0, 1)
    out = (low * (1.0 - rise) + high * rise) * shape * 0.5
    sweep = tone("sine", 300, 1800, 0.7) * shape * 0.25
    out = out + sweep
    for _ in range(6):
        f = RNG.uniform(2500, 5000)
        m = n_of(0.08)
        spark = wave("sine", np.full(m, f), SR) * exp_decay(m, SR, 0.025)
        place(out, spark * 0.2, n_of(RNG.uniform(0.2, 0.6)))
    return out


def brazier_light():
    # Old coals catching fire: a soft whoosh that swells, then crackles.
    n = n_of(0.9)
    t = times(n, SR)
    whoosh = filtered_noise(n, SR, RNG, 200, 2200)
    whoosh *= np.clip(t / 0.18, 0, 1) * np.exp(-np.clip(t - 0.2, 0, None) / 0.25)
    out = whoosh * 0.6
    roar = wave("sine", np.full(n, 70.0), SR) * np.clip(t / 0.15, 0, 1) * np.exp(-t / 0.35)
    out += roar * 0.25
    for i in range(9):
        pop = noise(0.012, 2500, 8000) * exp_decay(n_of(0.012), SR, 0.003)
        place(out, pop * (0.5 - i * 0.03), n_of(0.12 + i * 0.075 + (i % 3) * 0.013))
    return out


def egg_hatch():
    # A leathery egg splitting: a wet crack, a squelch and a tiny chirp.
    out = np.zeros(n_of(0.45))
    crack = noise(0.05, 1500, 6000) * exp_decay(n_of(0.05), SR, 0.012)
    place(out, crack * 0.6, 0)
    squelch = filtered_noise(n_of(0.18), SR, RNG, 150, 900)
    squelch *= np.sin(np.pi * np.clip(times(n_of(0.18), SR) / 0.18, 0, 1)) ** 0.6
    place(out, squelch * 0.7, n_of(0.02))
    chirp = tone("square", 1400, 2600, 0.09, duty=0.25) * exp_decay(n_of(0.09), SR, 0.04)
    place(out, chirp * 0.25, n_of(0.22))
    return out


def gong():
    # A big bronze gong: a soft thump, then a deep shimmering ring that swells
    # a little and dies away slowly. Its partials are not in tune with each
    # other, which is what makes it sound like metal.
    n = n_of(2.4)
    t = times(n, SR)
    out = np.zeros(n)
    f0 = 92.0
    for ratio, gain, decay in ((1.0, 0.5, 0.9), (1.52, 0.35, 0.7), (2.11, 0.3, 0.55),
                               (2.73, 0.22, 0.45), (3.4, 0.16, 0.35), (4.6, 0.1, 0.25)):
        f = f0 * ratio * (1.0 + 0.012 * np.clip(t / 0.6, 0, 1))
        phase = 2.0 * np.pi * np.cumsum(f) / SR
        beat = 1.0 + 0.25 * np.sin(2.0 * np.pi * (1.3 + ratio * 0.4) * t)
        swell = np.clip(t / 0.04, 0, 1) * (1.0 + 0.4 * np.clip(t / 0.25, 0, 1))
        out += np.sin(phase) * gain * beat * swell * np.exp(-t / decay)
    thump = filtered_noise(n_of(0.08), SR, RNG, 60, 600) * exp_decay(n_of(0.08), SR, 0.02)
    place(out, thump * 0.8, 0)
    return out


def fanfare():
    # The trial is won: a short bright fanfare on two voices.
    top = notes([("G4", 0.1), ("C5", 0.1), ("E5", 0.1), ("G5", 0.2), ("E5", 0.1),
                 ("G5", 0.5)], "square", duty=0.25, tail=0.25)
    low = notes([("E4", 0.1), ("G4", 0.1), ("C5", 0.1), ("E5", 0.2), ("C5", 0.1),
                 ("E5", 0.5)], "square", duty=0.5, tail=0.25)
    bass = notes([("C3", 0.3), ("G3", 0.3), ("C4", 0.6)], "triangle", tail=0.25)
    length = max(len(top), len(low), len(bass)) / SR
    return mix(length, (top, 0.0, 0.5), (low, 0.0, 0.3), (bass, 0.0, 0.5))


def target_hit():
    # An arrow thunks into a straw target, and a little bell rings: a hit!
    out = np.zeros(n_of(0.5))
    thunk = filtered_noise(n_of(0.06), SR, RNG, 150, 1800) * exp_decay(n_of(0.06), SR, 0.015)
    place(out, thunk * 0.9, 0)
    knock = tone("sine", 220, 140, 0.08) * exp_decay(n_of(0.08), SR, 0.03)
    place(out, knock * 0.5, 0)
    ding = notes([("E6", 0.06), ("B6", 0.3)], "triangle", decay=0.12, tail=0.2)
    place(out, ding * 0.35, n_of(0.05))
    return out


def spring():
    # A springboard throws the hero up: a wooden clack, then a "boing" that
    # rises in pitch and wobbles as the spring shakes.
    n = n_of(0.45)
    t = times(n, SR)
    f = 160.0 + 360.0 * (1.0 - np.exp(-t / 0.05))
    f *= 1.0 + 0.09 * np.sin(2.0 * np.pi * 22.0 * t) * np.exp(-t / 0.18)
    phase = 2.0 * np.pi * np.cumsum(f) / SR
    boing = (np.sin(phase) + 0.3 * np.sin(2.0 * phase)) * np.exp(-t / 0.14)
    out = boing * attack_ramp(n, SR, 0.003)
    clack = filtered_noise(n_of(0.04), SR, RNG, 400, 3000) * exp_decay(n_of(0.04), SR, 0.008)
    place(out, clack * 0.6, 0)
    return out


def hop():
    # An alien hopper leaps: a soft wet push off the ground, then a rubbery
    # "bwop" that slides up in pitch.
    n = n_of(0.2)
    t = times(n, SR)
    f = 180.0 + 420.0 * (t / 0.2) ** 0.7
    phase = 2.0 * np.pi * np.cumsum(f) / SR
    bwop = (np.sin(phase) + 0.25 * np.sin(3.0 * phase)) * np.exp(-t / 0.07)
    out = bwop * attack_ramp(n, SR, 0.004)
    squish = filtered_noise(n_of(0.05), SR, RNG, 200, 1400) * exp_decay(n_of(0.05), SR, 0.012)
    place(out, squish * 0.5, 0)
    return out


def cast():
    # A fishing line is cast: a thin whoosh as the rod swings, the reel
    # whirring out, then a small plop as the float lands on the water.
    out = np.zeros(n_of(0.6))
    n = n_of(0.22)
    t = times(n, SR)
    swish = filtered_noise(n, SR, RNG, 1500, 7000) * np.sin(np.pi * t / 0.22) ** 2
    place(out, swish * 0.35, 0)
    whirr = np.zeros(n_of(0.25))
    for i in range(14):
        click = filtered_noise(n_of(0.008), SR, RNG, 2500, 8000) * exp_decay(n_of(0.008), SR, 0.002)
        place(whirr, click * (1.0 - i / 16.0), n_of(i * 0.017))
    place(out, whirr * 0.3, n_of(0.12))
    plop = tone("sine", 900, 300, 0.09) * exp_decay(n_of(0.09), SR, 0.03)
    drip = filtered_noise(n_of(0.12), SR, RNG, 500, 2500) * exp_decay(n_of(0.12), SR, 0.04)
    place(out, plop * 0.5, n_of(0.42))
    place(out, drip * 0.25, n_of(0.42))
    return out


def bite():
    # A fish bites: the float is pulled under with two quick bloops.
    out = np.zeros(n_of(0.35))
    for i, f0 in enumerate((420, 560)):
        n = n_of(0.08)
        t = times(n, SR)
        f = f0 * (1.0 + 1.2 * (t / 0.08))
        phase = 2.0 * np.pi * np.cumsum(f) / SR
        blob = np.sin(phase) * np.exp(-t / 0.03) * attack_ramp(n, SR, 0.003)
        place(out, blob * 0.6, n_of(i * 0.11))
    splash_bit = filtered_noise(n_of(0.1), SR, RNG, 800, 4000) * exp_decay(n_of(0.1), SR, 0.03)
    place(out, splash_bit * 0.3, n_of(0.11))
    return out


def reel():
    # One good pull on the line: the reel ratchets round in a few clicks.
    out = np.zeros(n_of(0.18))
    for i in range(5):
        click = filtered_noise(n_of(0.012), SR, RNG, 1800, 6500) * exp_decay(n_of(0.012), SR, 0.003)
        tick = tone("square", 1400 + 120 * i, 1400 + 120 * i, 0.01, duty=0.3)
        tick *= exp_decay(n_of(0.01), SR, 0.003)
        place(out, click * 0.6, n_of(i * 0.026))
        place(out, tick * 0.15, n_of(i * 0.026))
    return out


def line_snap():
    # The line snaps: a sharp twang that wobbles down, and the reel spins free.
    n = n_of(0.5)
    t = times(n, SR)
    f = 900.0 * np.exp(-t / 0.25) + 180.0
    f *= 1.0 + 0.04 * np.sin(2.0 * np.pi * 30.0 * t)
    phase = 2.0 * np.pi * np.cumsum(f) / SR
    twang = (np.sin(phase) + 0.4 * np.sin(2.0 * phase) + 0.2 * np.sin(3.0 * phase))
    out = twang * np.exp(-t / 0.12) * attack_ramp(n, SR, 0.002)
    snap = filtered_noise(n_of(0.03), SR, RNG, 2000, 9000) * exp_decay(n_of(0.03), SR, 0.006)
    place(out, snap * 0.8, 0)
    return out * 0.7


def cloak_glide():
    # The feather cloak spreads: a soft rising whoosh and a flap of cloth.
    n = n_of(0.4)
    t = times(n, SR)
    air = filtered_noise(n, SR, RNG, 400, 2400)
    shape = np.sin(np.pi * np.clip(t / 0.4, 0.0, 1.0)) ** 1.5
    out = air * shape * 0.6
    for start in (0.0, 0.07):
        flap = filtered_noise(n_of(0.05), SR, RNG, 150, 900) * exp_decay(n_of(0.05), SR, 0.015)
        place(out, flap * 0.9, int(start * SR))
    return out


def gore_splat():
    # A creature bursting: a low wet thud, a squelchy splash that wobbles and
    # falls, then a few drips.
    n = n_of(0.25)
    thud = tone("sine", 150, 45, 0.25) * exp_decay(n, SR, 0.07) * attack_ramp(n, SR, 0.002)
    m = n_of(0.32)
    t = times(m, SR)
    squelch = filtered_noise(m, SR, RNG, 250, 2600) * exp_decay(m, SR, 0.09)
    squelch = lowpass(squelch * (0.55 + 0.45 * np.sin(2 * np.pi * 34 * t)), SR, 1900)
    parts = [(thud, 0.0, 0.9), (squelch, 0.0, 0.8)]
    for start, pitch in ((0.2, 950), (0.29, 720), (0.38, 1150)):
        drip = tone("sine", pitch, pitch * 0.45, 0.05) * exp_decay(n_of(0.05), SR, 0.012)
        parts.append((drip, start, 0.22))
    return mix(0.46, *parts)


def level_up():
    # A new level: a quick run up and a bright chord that rings out.
    run = notes(
        [("C5", 0.06), ("E5", 0.06), ("G5", 0.06), ("C6", 0.06), ("E6", 0.06), ("G6", 0.42)],
        "square",
        0.25,
        decay=0.3,
        tail=0.35,
        brightness=6000,
    )
    ring = notes([("r", 0.3), ("E6", 0.42)], "triangle", decay=0.4, tail=0.35)
    chord = notes(
        [("r", 0.3), ("C6", 0.42)], "square", 0.125, decay=0.35, tail=0.35, brightness=4500
    )
    bass = notes([("C4", 0.3), ("G4", 0.42)], "triangle", decay=0.3, tail=0.35)
    return mix(1.1, (run, 0.0, 0.35), (ring, 0.0, 0.3), (chord, 0.0, 0.18), (bass, 0.0, 0.35))


def thunder():
    # A sharp crack, a deep boom, then a long rumble that rolls away.
    n = n_of(3.2)
    t = times(n, SR)
    crack = noise(0.14, 700, 7000) * exp_decay(n_of(0.14), SR, 0.035)
    boom = tone("sine", 72, 34, 1.6) * exp_decay(n_of(1.6), SR, 0.45)
    rumble = lowpass(noise(3.2), SR, 150) * attack_ramp(n, SR, 0.2) * exp_decay(n, SR, 1.2)
    roll = lowpass(noise(3.2), SR, 450) * exp_decay(n, SR, 0.7)
    roll *= 0.6 + 0.4 * np.sin(2 * np.pi * 2.2 * t)
    return mix(3.2, (crack, 0.0, 0.45), (boom, 0.02, 0.8), (rumble, 0.0, 1.0), (roll, 0.05, 0.5))


def rain():
    # Four seconds of steady rain: a soft hiss with drops pattering in it. It
    # fades in and out, so that the game can overlap two into one long shower.
    n = n_of(4.0)
    hiss = noise(4.0, 1800, 8000) * 0.5
    low = lowpass(noise(4.0), SR, 700) * 0.35
    patter = np.zeros(n)
    for _ in range(260):
        length = RNG.uniform(0.003, 0.008)
        drop = noise(length, 1500, 6000) * exp_decay(n_of(length), SR, length / 3)
        place(patter, drop * RNG.uniform(0.2, 0.6), n_of(RNG.uniform(0.0, 3.95)))
    x = hiss + low + patter
    edge = n_of(0.9)
    x[:edge] *= np.linspace(0.0, 1.0, edge)
    x[-edge:] *= np.linspace(1.0, 0.0, edge)
    return x


def chirp():
    # A small bird's call: three quick tweets, the last one falling.
    out = np.zeros(n_of(0.35))
    for start, f0, f1, length in [
        (0.0, 3200, 4600, 0.05),
        (0.08, 3400, 4800, 0.045),
        (0.16, 4300, 2900, 0.09),
    ]:
        n = n_of(length)
        shape = np.sin(np.pi * np.linspace(0.0, 1.0, n)) ** 1.5
        tweet = wave("sine", glide(f0, f1, n, SR, curve="lin"), SR) * shape
        place(out, tweet, n_of(start))
    return out


def flap():
    # Wings beating as a bird takes off: soft whooshes, quick, then slower.
    out = np.zeros(n_of(0.6))
    start = 0.0
    for i in range(6):
        n = n_of(0.05)
        shape = np.sin(np.pi * np.linspace(0.0, 1.0, n)) * (1.0 - i * 0.13)
        place(out, filtered_noise(n, SR, RNG, 300, 2200) * shape, n_of(start))
        start += 0.055 + i * 0.012
    return out


def crickets():
    # Four seconds of crickets on a warm night: three crickets, each at its
    # own pitch and pace, trilling in short bursts of quick pulses. Like the
    # rain it fades in and out, so the game overlaps two into one long night.
    n = n_of(4.0)
    out = np.zeros(n)
    for pitch, pulses, pulse_gap, burst_gap, level in [
        (4300, 3, 0.022, 0.62, 1.0),
        (4750, 4, 0.019, 0.83, 0.7),
        (3900, 2, 0.026, 0.51, 0.55),
    ]:
        start = RNG.uniform(0.0, burst_gap)
        while start < 3.9:
            for i in range(pulses):
                length = 0.012
                m = n_of(length)
                shape = np.sin(np.pi * np.linspace(0.0, 1.0, m)) ** 2
                pulse = wave("sine", np.full(m, float(pitch)), SR) * shape * level
                place(out, pulse, n_of(start + i * pulse_gap))
            start += burst_gap * RNG.uniform(0.85, 1.15)
    edge = n_of(0.9)
    out[:edge] *= np.linspace(0.0, 1.0, edge)
    out[-edge:] *= np.linspace(1.0, 0.0, edge)
    return out


def owl():
    # A tawny owl far off: a short hoo, a pause, then a long wavering hoooo.
    out = np.zeros(n_of(1.6))
    for start, f0, f1, length in [(0.0, 410, 380, 0.22), (0.5, 420, 360, 0.9)]:
        m = n_of(length)
        t = times(m, SR)
        shape = np.sin(np.pi * np.linspace(0.0, 1.0, m)) ** 0.8
        wobble = 1.0 + 0.012 * np.sin(2 * np.pi * 7.0 * t)
        hoot = wave("sine", glide(f0, f1, m, SR, curve="lin") * wobble, SR)
        breath = lowpass(noise(length), SR, 900) * 0.15
        place(out, (hoot + breath) * shape, n_of(start))
    return out


def growl():
    # A low, rough growl that swells and fades: the prowler about to pounce.
    n = n_of(0.55)
    t = times(n, SR)
    rasp = lowpass(noise(0.55), SR, 380) * (0.6 + 0.4 * np.sin(2 * np.pi * 23.0 * t))
    hum = tone("saw", 82, 70, 0.55, brightness=0.3) * 0.5
    swell = np.sin(np.pi * np.linspace(0.0, 1.0, n)) ** 0.7
    return (rasp + hum) * swell


def bark():
    # Two quick, friendly barks: a rough rising-then-falling yap each.
    out = np.zeros(n_of(0.42))
    for start, top in [(0.0, 720), (0.2, 660)]:
        m = n_of(0.13)
        rise = glide(430, top, m // 3, SR, curve="lin")
        fall = glide(top, 380, m - m // 3, SR, curve="lin")
        voice = wave("saw", np.concatenate([rise, fall]), SR, brightness=0.6)
        voice = lowpass(voice, SR, 1800)
        rasp = noise(0.13, 400, 2600) * 0.35
        shape = attack_ramp(m, SR, 0.008) * exp_decay(m, SR, 0.07)
        place(out, (voice + rasp) * shape, n_of(start))
    return out


def whine():
    # A soft, hopeful whimper that rises and falls.
    m = n_of(0.6)
    t = times(m, SR)
    pitch = np.concatenate([glide(820, 1150, m // 2, SR), glide(1150, 760, m - m // 2, SR)])
    voice = wave("sine", pitch * (1.0 + 0.02 * np.sin(2 * np.pi * 9.0 * t)), SR)
    breath = noise(0.6, 900, 3000) * 0.08
    return (voice + breath) * np.sin(np.pi * np.linspace(0.0, 1.0, m)) ** 0.9


def dig():
    # Paws scraping at the earth: three short scratches of dry noise.
    out = np.zeros(n_of(0.5))
    for start in (0.0, 0.16, 0.32):
        m = n_of(0.11)
        scrape = noise(0.11, 300, 2200) * exp_decay(m, SR, 0.05) * attack_ramp(m, SR, 0.005)
        place(out, scrape, n_of(start))
    return out


def anvil():
    # A hammer on the anvil: a heavy knock and a long bright ring.
    out = np.zeros(n_of(0.9))
    knock = noise(0.03, 400, 5000) * exp_decay(n_of(0.03), SR, 0.008)
    place(out, knock * 0.6, 0)
    for f, amp, length in ((880, 0.45, 0.35), (1320, 0.3, 0.25), (2250, 0.28, 0.18),
                           (3400, 0.16, 0.1)):
        n = n_of(0.9)
        ring = wave("sine", np.full(n, f), SR) * exp_decay(n, SR, length)
        place(out, ring * amp, 0)
    return out


def armor_clang():
    # A blow stopped by a steel plate: a dull thud under a short, low clang.
    out = np.zeros(n_of(0.4))
    thud = noise(0.06, 80, 900) * exp_decay(n_of(0.06), SR, 0.02)
    place(out, thud * 0.8, 0)
    for f, amp, length in ((520, 0.5, 0.12), (790, 0.35, 0.09), (1460, 0.25, 0.05)):
        n = n_of(0.4)
        ring = wave("sine", np.full(n, f), SR) * exp_decay(n, SR, length)
        place(out, ring * amp, 0)
    return out


def scrap_pickup():
    # A shard of alien metal picked up: two quick tinny clinks and a warble.
    out = np.zeros(n_of(0.35))
    for start, f in ((0.0, 2400), (0.07, 3100)):
        n = n_of(0.2)
        ping = wave("sine", np.full(n, float(f)), SR) * exp_decay(n, SR, 0.04)
        place(out, ping * 0.5, n_of(start))
    n = n_of(0.25)
    warble = wave("sine", glide(900, 1500, n, SR), SR) * exp_decay(n, SR, 0.08) * 0.25
    place(out, warble, n_of(0.08))
    return out


def plate_mend():
    # A steel plate back in place: a soft rising two-note chime.
    out = np.zeros(n_of(0.5))
    for start, name in ((0.0, "E6"), (0.08, "B6")):
        n = n_of(0.4)
        note = wave("sine", np.full(n, freq(midi(name))), SR) * exp_decay(n, SR, 0.12)
        place(out, note * 0.4, n_of(start))
    return out


def orb_deflect():
    # An alien orb batted back with the sword: a sharp ting and a rising zip.
    out = np.zeros(n_of(0.4))
    click = noise(0.015, 3000, 9000) * exp_decay(n_of(0.015), SR, 0.004)
    place(out, click * 0.5, 0)
    for f, amp, length in ((1960, 0.45, 0.07), (2940, 0.3, 0.05), (4400, 0.15, 0.03)):
        n = n_of(0.3)
        ring = wave("sine", np.full(n, float(f)), SR) * exp_decay(n, SR, length)
        place(out, ring * amp, 0)
    n = n_of(0.22)
    zip_up = wave("triangle", glide(500, 2400, n, SR), SR) * exp_decay(n, SR, 0.06) * 0.3
    place(out, zip_up, n_of(0.02))
    return out


def heavy_swing():
    # The finisher's swing: a longer, lower whoosh with a growl under it.
    n = n_of(0.3)
    t = times(n, SR)
    low = filtered_noise(n, SR, RNG, 250, 1100)
    high = filtered_noise(n, SR, RNG, 1100, 4500)
    sweep = np.clip(t / 0.16, 0.0, 1.0)
    shape = np.sin(np.pi * np.clip(t / 0.3, 0.0, 1.0)) ** 1.3
    whoosh = (low * (1.0 - sweep) + high * sweep) * shape
    growl = tone("saw", 150, 70, 0.26, brightness=1200) * exp_decay(n_of(0.26), SR, 0.09)
    ring_n = n_of(0.4)
    ring = tone("sine", 1976, 1760, 0.4) + 0.4 * tone("sine", 2960, 2637, 0.4)
    ring *= exp_decay(ring_n, SR, 0.1) * attack_ramp(ring_n, SR, 0.02)
    return mix(0.45, (whoosh, 0.0, 0.6), (growl, 0.0, 0.25), (ring, 0.05, 0.2))


def heavy_hit():
    # The finisher lands: a deep thump, a hard crack and a low ring.
    n = n_of(0.3)
    thump = tone("sine", 190, 45, 0.3) * exp_decay(n, SR, 0.08)
    body = tone("square", 150, 55, 0.2, duty=0.5, brightness=1800)
    body *= exp_decay(n_of(0.2), SR, 0.05)
    crack = noise(0.08, 200, 6500) * exp_decay(n_of(0.08), SR, 0.016)
    ping_n = n_of(0.28)
    ping = tone("sine", 1175, 1108, 0.28) + 0.5 * tone("sine", 1760, 1661, 0.28)
    ping *= exp_decay(ping_n, SR, 0.07)
    return mix(0.34, (thump, 0.0, 0.8), (body, 0.0, 0.4), (crack, 0.0, 0.6), (ping, 0.01, 0.16))


def perfect_dodge():
    # Time slows: an airy sweep down and a soft glassy chime.
    n = n_of(0.34)
    t = times(n, SR)
    air = filtered_noise(n, SR, RNG, 1200, 7000) * np.sin(np.pi * np.clip(t / 0.34, 0.0, 1.0))
    fall = tone("sine", 1800, 520, 0.3) * exp_decay(n_of(0.3), SR, 0.12)
    out = mix(0.6, (air, 0.0, 0.3), (fall, 0.0, 0.3))
    for start, name in ((0.04, "A6"), (0.1, "E7")):
        m = n_of(0.4)
        note = wave("sine", np.full(m, freq(midi(name))), SR) * exp_decay(m, SR, 0.11)
        place(out, note * 0.28, n_of(start))
    return out


def fury():
    # The sword catches fire: a rising roar and three quick rising notes.
    n = n_of(0.45)
    t = times(n, SR)
    roar = filtered_noise(n, SR, RNG, 300, 3500) * np.clip(t / 0.3, 0.0, 1.0) ** 1.5
    roar *= np.clip((0.45 - t) / 0.12, 0.0, 1.0)
    rise = tone("saw", 110, 330, 0.4, brightness=2200) * attack_ramp(n_of(0.4), SR, 0.1)
    rise *= np.clip((0.4 - times(n_of(0.4), SR)) / 0.1, 0.0, 1.0)
    chime = notes([("E5", 0.07), ("A5", 0.07), ("E6", 0.2)], "square", duty=0.25, decay=0.1)
    return mix(0.75, (roar, 0.0, 0.35), (rise, 0.0, 0.22), (chime, 0.18, 0.4))


SOUNDS = {
    "weapons/sword_swing": sword_swing,
    "weapons/sword_hit": sword_hit,
    "weapons/arrow_shoot": arrow_shoot,
    "weapons/arrow_hit": arrow_hit,
    "enemies/enemy_hurt": enemy_hurt,
    "enemies/enemy_die": enemy_die,
    "enemies/boss_stomp": boss_stomp,
    "enemies/boss_roar": boss_roar,
    "enemies/boss_charge": boss_charge,
    "enemies/orb_fire": orb_fire,
    "player/player_hurt": player_hurt,
    "player/jump": jump,
    "player/land": land,
    "player/dash": dash,
    "player/potion": potion,
    "items/coin": coin,
    "items/heart": heart,
    "items/item_get": item_get,
    "items/purchase": purchase,
    "objects/chest_open": chest_open,
    "objects/door_unlock": door_unlock,
    "objects/door": door,
    "objects/locked": locked,
    "objects/crystal_break": crystal_break,
    "objects/crystal_clink": crystal_clink,
    "environment/splash": splash,
    "ui/menu_move": menu_move,
    "ui/menu_select": menu_select,
    "ui/menu_back": menu_back,
    "ui/pause": pause,
    "ui/game_over": game_over,
    "ui/text_blip": text_blip,
    # Added later: kept at the end, so the sounds above stay exactly the same.
    "weapons/bomb_fuse": bomb_fuse,
    "weapons/bomb_explode": bomb_explode,
    "objects/wall_crumble": wall_crumble,
    "ui/secret": secret,
    "enemies/sentry_warn": sentry_warn,
    "weapons/spin_ready": spin_ready,
    "weapons/sword_spin": sword_spin,
    "environment/grass_cut": grass_cut,
    "objects/pot_break": pot_break,
    "objects/block_push": block_push,
    "objects/block_lock": block_lock,
    "ui/low_health": low_health,
    "enemies/burrow": burrow,
    "weapons/shield_block": shield_block,
    "objects/waystone_wake": waystone_wake,
    "objects/waystone_travel": waystone_travel,
    "enemies/egg_hatch": egg_hatch,
    "objects/brazier_light": brazier_light,
    "objects/gong": gong,
    "ui/fanfare": fanfare,
    "objects/target_hit": target_hit,
    "objects/spring": spring,
    "enemies/hop": hop,
    "objects/cast": cast,
    "objects/bite": bite,
    "objects/reel": reel,
    "objects/line_snap": line_snap,
    "player/glide": cloak_glide,
    "enemies/gore_splat": gore_splat,
    "ui/level_up": level_up,
    "environment/thunder": thunder,
    "environment/rain": rain,
    "environment/chirp": chirp,
    "environment/flap": flap,
    "environment/crickets": crickets,
    "environment/owl": owl,
    "enemies/growl": growl,
    "environment/bark": bark,
    "environment/whine": whine,
    "environment/dig": dig,
    "objects/anvil": anvil,
    "player/armor_clang": armor_clang,
    "objects/scrap_pickup": scrap_pickup,
    "player/plate_mend": plate_mend,
    "weapons/orb_deflect": orb_deflect,
    "weapons/heavy_swing": heavy_swing,
    "weapons/heavy_hit": heavy_hit,
    "player/perfect_dodge": perfect_dodge,
    "player/fury": fury,
}

# Every sound is scaled so its loudest moment reaches this level.
PEAK = 0.85
# ... times this, to balance sounds the player hears often or rarely.
LEVEL = {
    "weapons/sword_swing": 0.75,
    "player/jump": 0.7,
    "player/land": 0.6,
    "ui/menu_move": 0.6,
    "ui/text_blip": 0.5,
    "weapons/arrow_hit": 0.7,
    "enemies/boss_stomp": 1.0,
    "items/coin": 0.75,
    "weapons/bomb_fuse": 0.45,
    "weapons/bomb_explode": 1.0,
    "enemies/sentry_warn": 0.55,
    "weapons/spin_ready": 0.6,
    "weapons/sword_spin": 0.8,
    "environment/grass_cut": 0.6,
    "objects/pot_break": 0.7,
    "objects/block_push": 0.6,
    "objects/block_lock": 0.8,
    "ui/low_health": 0.4,
    "enemies/burrow": 0.7,
    "weapons/shield_block": 0.7,
    "objects/waystone_wake": 0.8,
    "objects/waystone_travel": 0.7,
    "enemies/egg_hatch": 0.65,
    "objects/brazier_light": 0.7,
    "objects/gong": 0.95,
    "ui/fanfare": 0.7,
    "objects/target_hit": 0.7,
    "objects/spring": 0.65,
    "enemies/hop": 0.5,
    "objects/cast": 0.55,
    "objects/bite": 0.6,
    "objects/reel": 0.5,
    "objects/line_snap": 0.6,
    "player/glide": 0.5,
    "enemies/gore_splat": 0.85,
    "ui/level_up": 0.75,
    "environment/thunder": 0.95,
    "environment/rain": 0.4,
    "environment/chirp": 0.35,
    "environment/flap": 0.4,
    "environment/crickets": 0.3,
    "environment/owl": 0.45,
    "enemies/growl": 0.6,
    "environment/bark": 0.6,
    "environment/whine": 0.4,
    "environment/dig": 0.5,
    "objects/anvil": 0.55,
    "player/armor_clang": 0.75,
    "objects/scrap_pickup": 0.5,
    "player/plate_mend": 0.4,
    "weapons/orb_deflect": 0.65,
    "weapons/heavy_swing": 0.7,
    "weapons/heavy_hit": 0.95,
    "player/perfect_dodge": 0.6,
    "player/fury": 0.7,
}


def write_wav(path, samples):
    data = np.clip(samples, -1.0, 1.0)
    pcm = (data * 32767.0).astype("<i2")
    with wavefile.open(path, "wb") as handle:
        handle.setnchannels(1)
        handle.setsampwidth(2)
        handle.setframerate(SR)
        handle.writeframes(pcm.tobytes())


def main():
    project = sys.argv[1]
    for name, make in SOUNDS.items():
        x = make()
        x = trim_silence(x)
        x = highpass(x, SR, 30.0, 1)
        x = fade_edges(x)
        x *= PEAK * LEVEL.get(name, 0.9) / (np.max(np.abs(x)) + 1e-9)
        path = os.path.join(project, "assets", "audio", "sfx", name + ".wav")
        write_wav(path, x)
        print(f"{name}: {len(x) / SR:.2f} s")


if __name__ == "__main__":
    main()
