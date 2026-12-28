"""Writes the music of the opening film, second by second to its cut. Usage: python3 tools/film/opening_music.py <out.wav>

Plucked strings, a bamboo flute, drums, breath and water, all made from noise and sines; nothing is sampled.
"""
import sys
import wave

import numpy as np

RATE = 44100
LONG = 61.0
rng = np.random.default_rng(5)
mix = np.zeros((int(RATE * LONG), 2))
wet = np.zeros_like(mix)
NOTES = {n: i for i, n in enumerate(["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"])}


def hz(name):
    return 440.0 * 2 ** ((NOTES[name[:-1]] + 12 * int(name[-1]) - 57) / 12)


def put(at, sound, loud=1.0, side=0.0, room=0.35):
    i = int(at * RATE)
    sound = sound[: max(len(mix) - i, 0)] * loud
    pair = np.c_[sound * np.sqrt(0.5 - side / 2), sound * np.sqrt(0.5 + side / 2)] * 1.3
    mix[i:i + len(sound)] += pair
    wet[i:i + len(sound)] += pair * room


def low(sound, cut):
    f = np.fft.rfft(sound)
    w = np.fft.rfftfreq(len(sound), 1 / RATE)
    return np.fft.irfft(f / (1 + (w / cut) ** 4), len(sound))


def band(sound, a, b):
    return low(sound, b) - low(sound, a)


def pluck(note, long=4.0, bright=0.5, bend=0.0):
    """A silk string: a delay line whose noise wears off."""
    f = hz(note)
    n = int(RATE * long)
    size = int(RATE / f)
    loop = low(np.r_[rng.uniform(-1, 1, size), np.zeros(size)], 900 + 5000 * bright)[:size]
    loop -= loop.mean()
    out = np.empty(n)
    keep = 0.5 ** (1 / (f * long * 0.24))
    for start in range(0, n, size):
        out[start:start + size] = loop[: min(size, n - start)]
        loop = keep * (0.5 * loop + 0.5 * np.roll(loop, 1)) if bright < 0.3 else keep * (0.72 * loop + 0.28 * np.roll(loop, 1))
    if bend:  # the finger slides on the string
        t = np.arange(n) / RATE
        warp = np.cumsum(1 + bend * np.exp(-((t - 0.35) / 0.13) ** 2) + 0.004 * np.sin(2 * np.pi * 5.2 * t) * (t > 0.5) * np.exp(-t))
        out = np.interp(np.clip(warp, 0, n - 1), np.arange(n), out)
    out *= np.minimum(np.arange(n) / 60, 1) * np.minimum((n - np.arange(n)) / 3000, 1)
    return out / (np.abs(out).max() + 1e-9)


def flute(notes):
    """notes: (note, seconds). One breath."""
    total = sum(s for _, s in notes)
    n = int(RATE * (total + 0.4))
    t = np.arange(n) / RATE
    f = np.empty(n)
    at = 0.0
    f[:] = hz(notes[-1][0])
    for note, s in notes:
        f[(t >= at) & (t < at + s)] = hz(note)
        at += s
    k = int(RATE * 0.05)
    f = np.convolve(np.pad(f, k, mode="edge"), np.ones(2 * k + 1) / (2 * k + 1), "valid")
    f *= 1 + 0.007 * np.sin(2 * np.pi * 5.0 * t) * np.clip(t - 0.5, 0, 1)
    p = 2 * np.pi * np.cumsum(f) / RATE
    air = band(rng.normal(0, 1, n), 900, 3600)
    air /= np.abs(air).max()
    loud = np.minimum(t / 0.18, 1) * np.clip((total + 0.35 - t) / 0.55, 0, 1) * (0.85 + 0.15 * np.sin(2 * np.pi * 0.7 * t))
    return (np.sin(p) + 0.28 * np.sin(2 * p) + 0.12 * np.sin(3 * p) + 0.22 * air) * loud * 0.6


def drum(f=62.0, long=1.6, snap=0.4):
    t = np.arange(int(RATE * long)) / RATE
    body = np.sin(2 * np.pi * np.cumsum(f * (1 + 1.3 * np.exp(-t * 38))) / RATE) * np.exp(-t * 4.2)
    return np.tanh((body + snap * low(rng.normal(0, 1, len(t)), 2600) * np.exp(-t * 60)) * 1.6)


def bell(f=196.0, long=6.0):
    t = np.arange(int(RATE * long)) / RATE
    return sum(a * np.sin(2 * np.pi * f * r * t + r) * np.exp(-t * d) for r, a, d in [(1, 1, 0.55), (2.01, 0.5, 0.9), (2.74, 0.42, 1.3), (4.1, 0.22, 2.2), (5.42, 0.14, 3.4)]) * 0.45


def swish(long, a, b, peak=0.5):
    n = int(RATE * long)
    t = np.linspace(0, 1, n)
    shape = np.where(t < peak, (t / peak) ** 2, ((1 - t) / (1 - peak)) ** 1.6)
    noise = band(rng.normal(0, 1, n), a, b)
    return noise / np.abs(noise).max() * shape


def drone(notes, long, rise, fall):
    t = np.arange(int(RATE * long)) / RATE
    out = np.zeros(len(t))
    for i, note in enumerate(notes):
        for d in (-0.6, 0.0, 0.7):
            f = hz(note) * 2 ** (d / 170)
            for k in range(1, 7):
                out += np.sin(2 * np.pi * f * k * t + i + d * 9) / k ** 1.7 * (0.8 + 0.2 * np.sin(2 * np.pi * (0.11 + 0.05 * i) * t + k))
    return out / np.abs(out).max() * np.minimum(t / rise, 1) * np.clip((long - t) / fall, 0, 1)


def wood(f=900.0):
    t = np.arange(int(RATE * 0.25)) / RATE
    return (np.sin(2 * np.pi * f * t) + 0.6 * np.sin(2 * np.pi * f * 1.51 * t)) * np.exp(-t * 42) * 0.7


# 1. The drop, and the first five notes of a tune that nobody knows to the end
put(0.68, np.sin(2 * np.pi * np.cumsum(np.linspace(420, 1150, 3500)) / RATE) * np.exp(-np.linspace(0, 6, 3500)), 0.4, 0, 1.0)
put(0.72, drum(48, 2.4, 0.1), 0.35)
put(0.5, drone(["D2", "A2"], 7.4, 3.0, 1.2), 0.15)
TUNE = ["A3", "C4", "D4", "F4", "D4"]
for at, note, bend in [(1.5, "D3", 0), (2.3, "A3", 0), (3.0, "C4", 0), (3.6, "D4", 0.12), (4.7, "F4", 0), (5.4, "D4", 0.06)]:
    put(at, pluck(note, 4.5, 0.5, bend), 0.42, rng.uniform(-0.3, 0.3))

# 2. Three duels, each a gathering and a blow
for i, (at, cut, root) in enumerate([(7.1, 7.9, "D2"), (9.45, 10.3, "C2"), (11.85, 12.7, "A1")]):
    for k in range(5):
        put(at + 0.05 + k * (cut - at) / 5.4, drum(88 - i * 6, 0.35, 0.6), 0.22 + 0.06 * k, -0.4 + 0.2 * k)
    put(cut - 0.28, swish(0.55, 900, 7500, 0.55), 0.5, (-0.4, 0.4, 0)[i])
    put(cut, drum(52, 1.9, 0.9), 0.95)
    ring = bell(1150 + 190 * i, 1.6)
    put(cut + 0.02, ring * np.exp(-np.arange(len(ring)) / RATE * 2.4), 0.30, 0.2, 0.7)
    for j, note in enumerate(("D3", "A3", "D4") if i == 0 else ("C3", "G3", "C4") if i == 1 else ("A2", "E3", "A3")):
        put(cut + 0.012 * j, pluck(note, 3.0, 0.8), 0.45, -0.3 + 0.3 * j)
    put(at, drone([root], 2.7, 0.4, 0.5), 0.2)
for k in range(6):
    put(13.6 + k * 0.3, drum(60, 0.7, 0.2), 0.32 * 0.8 ** k)

# 3. Wind, and steps
put(14.8, swish(9.2, 160, 900, 0.5), 0.34, 0, 0.5)
put(15.2, drone(["D2", "A2", "E3"], 8.6, 3.0, 1.0), 0.13)
for k in range(8):
    put(16.4 + k * 0.5, low(rng.normal(0, 1, 5000), 700) * np.exp(-np.linspace(0, 8, 5000)), 0.7 + 0.05 * k, 0.12 * (-1) ** k, 0.6)
put(17.0, flute([("A4", 0.9), ("C5", 0.5), ("D5", 1.5)]), 0.20, 0.2, 0.9)
put(20.5, drum(46, 2.6, 0.1), 0.5)
put(20.6, pluck("D3", 5, 0.4, 0.05), 0.5)

# 4. The mask: one bell. Then all of them go down in the same moment, and nothing else is heard
put(23.6, bell(146.8, 6), 0.42, 0, 0.9)
put(23.4, drone(["D3", "D#3"], 3.8, 1.4, 0.4), 0.09)
put(25.55, swish(1.5, 300, 2600, 0.8), 0.32, 0, 0.8)
put(27.0, swish(0.7, 500, 3000, 0.95), 0.4, 0, 0.3)
put(27.68, drum(44, 3.0, 0.7), 1.0)
put(27.72, sum(np.roll(np.pad(wood(500 + 60 * k), (0, 4000)), 130 * k) for k in range(9)), 0.16)

# 5. Peace: the same four notes, again and again, never one of them different
for k in range(25):
    note = ("D4", "F4", "A4", "F4")[k % 4]
    put(30.5 + k * 0.28, pluck(note, 1.6, 0.6), 0.34, 0, 0.35)
    if k % 4 == 0:
        put(30.5 + k * 0.28, pluck("D3", 2.0, 0.4), 0.34, 0, 0.35)
put(30.4, drone(["D3", "A3"], 7.0, 1.0, 0.25), 0.08)

# 6. Nineteen strokes, closer and closer, and then water
put(37.5, drone(["D2", "D#2"], 5.0, 3.5, 0.15), 0.26)
for k in range(19):
    at = 37.95 + (41.7 - 37.9) * k / 19
    put(at, wood(760 + 14 * k), 0.24 + 0.012 * k, -0.6 + k / 15.8)
    put(at, drum(56 + k * 1.2, 0.4, 0.4), 0.18 + 0.028 * k)
put(39.2, swish(2.8, 120, 1500, 0.95), 0.5)
put(42.0, swish(2.0, 300, 5200, 0.3), 0.6, 0, 0.8)

# 7. A slow heart, and somebody
put(44.4, drone(["A1", "E2", "A2"], 6.6, 1.4, 0.7), 0.24)
for at in (45.2, 45.5, 46.6, 46.9, 48.0, 48.3, 49.4, 49.7):
    put(at, drum(47, 0.8, 0.05), 0.5 if round(at * 10) % 14 else 0.34)
put(48.1, pluck("A3", 4, 0.5, 0.12), 0.4)
put(48.75, pluck("C4", 4, 0.5), 0.34)

# 8. Everybody breathes in. Silence. They turn round
put(50.6, drone(["D2", "G#2", "D3"], 4.8, 2.0, 0.1), 0.2)
put(51.6, flute([("D5", 0.8), ("C5", 0.8), ("G#4", 1.3)]), 0.12, -0.2, 1.0)
for k in range(14):  # many mouths, not quite one
    put(53.85 + rng.uniform(0, 0.10), swish(1.36, 700 + 130 * k, 2600 + 240 * k, 0.93), 0.10, rng.uniform(-0.9, 0.9), 0.25)
put(55.42, drum(40, 2.4, 1.0), 1.0, 0, 0.8)
put(55.42, bell(155.6, 1.3) + bell(164.8, 1.3), 0.35, 0, 0.8)

# 9. Morning, and the tune once more. It stops where it always stops
for k in range(6):
    n = int(RATE * 0.11)
    t = np.arange(n) / RATE
    put(57.0 + k * 0.46 + rng.uniform(0, 0.12), np.sin(2 * np.pi * (3300 + 260 * (k % 3) + 700 * np.sin(2 * np.pi * 17 * t)) * t) * np.hanning(n), 0.05, 0.7 - 0.25 * k, 0.6)
for at, note in zip((57.1, 57.6, 58.05, 58.5, 59.05), TUNE):
    put(at, pluck(note, 2.4, 0.45), 0.42, 0, 0.6)

# A room around it all
n = int(RATE * 2.6)
tail = rng.normal(0, 1, (n, 2)) * np.exp(-np.arange(n) / RATE * 2.5)[:, None]
size = 2 ** int(np.ceil(np.log2(len(mix) + n)))
for c in (0, 1):
    tail[:, c] = low(tail[:, c], 3800)
    echo = np.fft.irfft(np.fft.rfft(wet[:, c], size) * np.fft.rfft(tail[:, c] / np.sqrt((tail[:, c] ** 2).sum()), size), size)[: len(mix)]
    mix[:, c] += echo * 0.55
t = np.arange(len(mix)) / RATE
mix *= np.clip((60.9 - t) / 0.9, 0, 1)[:, None]
mix = np.tanh(mix / np.percentile(np.abs(mix), 99.7) * 0.75) * 0.9
with wave.open(sys.argv[1], "wb") as out:
    out.setnchannels(2), out.setsampwidth(2), out.setframerate(RATE)
    out.writeframes((mix * 32000).astype("<i2").tobytes())
