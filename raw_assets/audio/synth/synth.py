"""Small synthesizer helpers shared by the sound-effect and music makers."""

import numpy as np

TAU = 2.0 * np.pi
NOTE_OFFSETS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def midi(name):
    """'C#5' / 'Bb4' / 'E6' -> MIDI number."""
    letter = name[0]
    rest = name[1:]
    shift = 0
    while rest and rest[0] in "#b":
        shift += 1 if rest[0] == "#" else -1
        rest = rest[1:]
    return 12 * (int(rest) + 1) + NOTE_OFFSETS[letter] + shift


def freq(m):
    return 440.0 * 2.0 ** ((m - 69) / 12.0)


def times(n, sr):
    return np.arange(n) / sr


def adsr(n, sr, attack, decay, sustain, release, hold=None):
    """Envelope of n samples. The note is held for `hold` seconds (default: the
    whole length minus the release), then released."""
    t = times(n, sr)
    if hold is None:
        hold = max(n / sr - release, 0.0)
    env = np.ones(n)
    a = t < attack
    env[a] = t[a] / max(attack, 1e-6)
    d = (t >= attack) & (t < attack + decay)
    env[d] = 1.0 - (1.0 - sustain) * (t[d] - attack) / max(decay, 1e-6)
    env[t >= attack + decay] = sustain
    # Level at the moment of release, then a linear fade.
    if hold < attack:
        level = hold / max(attack, 1e-6)
    elif hold < attack + decay:
        level = 1.0 - (1.0 - sustain) * (hold - attack) / max(decay, 1e-6)
    else:
        level = sustain
    r = t >= hold
    env[r] = level * np.clip(1.0 - (t[r] - hold) / max(release, 1e-6), 0.0, 1.0)
    return env


def exp_decay(n, sr, seconds):
    return np.exp(-times(n, sr) / seconds)


def attack_ramp(n, sr, seconds):
    return np.clip(times(n, sr) / max(seconds, 1e-6), 0.0, 1.0)


def phase_of(freqs, sr):
    """Running phase for a per-sample frequency array."""
    return TAU * np.cumsum(freqs) / sr


def additive(phase, inst_freq, sr, amp_of_k, limit=None, k_max=60):
    """Sum of harmonics sin(k * phase) * amp_of_k(k), leaving out any harmonic
    above the limit (default 45 % of the sample rate), so nothing aliases."""
    if limit is None:
        limit = 0.45 * sr
    top = float(np.max(inst_freq))
    out = np.zeros_like(phase)
    for k in range(1, k_max + 1):
        if k * float(np.min(inst_freq)) > limit:
            break
        a = amp_of_k(k)
        if a == 0.0:
            continue
        if k * top > limit:
            # Fade the harmonic out where it would pass the limit.
            mask = np.clip((limit - k * inst_freq) / (0.05 * limit) + 1.0, 0.0, 1.0)
            out += a * mask * np.sin(k * phase)
        else:
            out += a * np.sin(k * phase)
    return out


def pulse_amps(duty, brightness=None, base=None):
    def amp(k):
        a = np.sin(np.pi * k * duty) / k
        if brightness is not None and base is not None:
            a /= 1.0 + (k * base / brightness) ** 2
        return a

    return amp


def triangle_amps(k):
    if k % 2 == 0:
        return 0.0
    return (1.0 if (k // 2) % 2 == 0 else -1.0) / (k * k)


def saw_amps(brightness=None, base=None):
    def amp(k):
        a = 1.0 / k
        if brightness is not None and base is not None:
            a /= 1.0 + (k * base / brightness) ** 2
        return a

    return amp


def wave(kind, freqs, sr, duty=0.5, brightness=None):
    """A band-limited wave following the per-sample frequency array freqs."""
    ph = phase_of(freqs, sr)
    base = float(np.mean(freqs))
    if kind == "sine":
        return np.sin(ph)
    if kind == "triangle":
        return additive(ph, freqs, sr, triangle_amps) * (8.0 / np.pi**2)
    if kind == "square":
        return additive(ph, freqs, sr, pulse_amps(duty, brightness, base)) * (4.0 / np.pi)
    if kind == "saw":
        return additive(ph, freqs, sr, saw_amps(brightness, base)) * (2.0 / np.pi)
    raise ValueError(kind)


def glide(f0, f1, n, sr, curve="exp"):
    t = np.linspace(0.0, 1.0, n)
    if curve == "exp":
        return f0 * (f1 / f0) ** t
    return f0 + (f1 - f0) * t


def filtered_noise(n, sr, rng, low=None, high=None, order=2):
    """White noise with a soft band-pass made in the frequency domain."""
    x = rng.standard_normal(n)
    spec = np.fft.rfft(x)
    f = np.fft.rfftfreq(n, 1.0 / sr)
    f[0] = 1e-3
    gain = np.ones_like(f)
    if low is not None:
        gain /= 1.0 + (low / f) ** (2 * order)
    if high is not None:
        gain /= 1.0 + (f / high) ** (2 * order)
    y = np.fft.irfft(spec * np.sqrt(gain), n)
    return y / (np.std(y) + 1e-9)


def lowpass(x, sr, cutoff, order=2):
    n = len(x)
    spec = np.fft.rfft(x)
    f = np.fft.rfftfreq(n, 1.0 / sr)
    return np.fft.irfft(spec / np.sqrt(1.0 + (f / cutoff) ** (2 * order)), n)


def highpass(x, sr, cutoff, order=2):
    n = len(x)
    spec = np.fft.rfft(x)
    f = np.fft.rfftfreq(n, 1.0 / sr)
    f[0] = 1e-3
    return np.fft.irfft(spec / np.sqrt(1.0 + (cutoff / f) ** (2 * order)), n)


def convolve(x, ir):
    n = len(x) + len(ir) - 1
    size = 1 << (n - 1).bit_length()
    y = np.fft.irfft(np.fft.rfft(x, size) * np.fft.rfft(ir, size), size)
    return y[:n]


def reverb_ir(sr, seconds, rng, damping=4000.0, predelay=0.012):
    """A plain room echo: decaying noise that gets darker as it fades."""
    n = int(seconds * sr)
    early = filtered_noise(n, sr, rng, low=150.0, high=damping)
    late = filtered_noise(n, sr, rng, low=150.0, high=damping * 0.35)
    t = times(n, sr)
    fade = t / seconds
    ir = (early * (1.0 - fade) + late * fade) * np.exp(-6.9 * t / seconds)
    ir[: int(predelay * sr)] = 0.0
    return ir / np.sqrt(np.sum(ir**2))


def place(buffer, sound, start):
    """Adds sound into buffer starting at sample start (clipped to the end)."""
    if start >= len(buffer):
        return
    end = min(len(buffer), start + len(sound))
    buffer[start:end] += sound[: end - start]
