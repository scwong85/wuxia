"""Makes the music and the sound of places in assets/music from plucked strings, a flute, drums and noise, so nothing has
to be licensed. Everything is written into a ring, so each piece goes on without a seam.
Its pieces calm, road, fight and boss are not in use at present (see PIECES in scripts/view/music.gd); water, birds, wind and bamboo are.

Usage: python art/make_music.py   (needs numpy, and ffmpeg for the Ogg files)
"""
import subprocess
import wave
from pathlib import Path

import numpy as np

RATE = 32000
OUT = Path(__file__).resolve().parents[1] / "assets/music"
rng = np.random.default_rng(8)


class Ring:
    def __init__(self, seconds):
        self.sound = np.zeros((int(RATE * seconds), 2))

    def put(self, at, sound, loud=1.0, side=0.0):
        n = len(self.sound)
        place = (int(at * RATE) + np.arange(len(sound))) % n
        for ear, share in enumerate([np.sqrt((1 - side) / 2), np.sqrt((1 + side) / 2)]):
            np.add.at(self.sound[:, ear], place, sound * loud * share)

    def hall(self, seconds, wet):
        """An echo of a room, carried around the end of the ring."""
        n = len(self.sound)
        x = np.arange(min(n, int(RATE * seconds * 1.5))) / RATE
        for ear in range(2):
            room = rng.standard_normal(len(x)) * np.exp(-x * 5.0 / seconds) * np.minimum(1, x / 0.02)
            f = np.fft.rfftfreq(n, 1 / RATE)
            answer = np.fft.rfft(room, n) * np.exp(-(f / 3200) ** 2)
            wave_of_it = np.fft.irfft(np.fft.rfft(self.sound[:, ear]) * answer, n)
            self.sound[:, ear] += wet * wave_of_it / np.abs(wave_of_it).max() * np.abs(self.sound[:, ear]).max()


def time(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def pitch(note):
    return 440 * 2 ** ((note - 69) / 12)


def pluck(note, seconds=2.6, bright=1.0, slide=0.0):
    """A silk string: partials that fade the faster the higher they are."""
    x = time(seconds)
    f = pitch(note) * 2 ** (slide / 12 * np.exp(-x * 14))
    phase = 2 * np.pi * np.cumsum(f) / RATE
    out = np.zeros(len(x))
    for k in range(1, 13):
        if pitch(note) * k > RATE * 0.45:
            break
        out += np.sin(phase * k * (1 + 0.0002 * k * k)) * np.sin(np.pi * k * 0.21) / k ** (1.25 / bright) * np.exp(-x * (1.1 + 0.55 * k + note / 90))
    out += 0.05 * rng.standard_normal(len(x)) * np.exp(-x * 160)
    return out * np.minimum(1, x / 0.002) * np.clip((seconds - x) / 0.2, 0, 1)


def flute(note, seconds, slide=-0.6):
    x = time(seconds + 0.25)
    shake = 0.16 * np.clip((x - 0.45) / 0.5, 0, 1) * np.sin(2 * np.pi * 4.8 * x)
    phase = 2 * np.pi * np.cumsum(pitch(note) * 2 ** ((shake + slide * np.exp(-x * 16)) / 12)) / RATE
    swell = np.minimum(1, x / 0.12) * np.clip((seconds + 0.25 - x) / 0.3, 0, 1) * (0.8 + 0.2 * np.sin(np.pi * np.clip(x / seconds, 0, 1)))
    breath = noise(len(x), pitch(note) * 1.5, pitch(note) * 5)
    return (np.sin(phase) + 0.32 * np.sin(2 * phase) + 0.10 * np.sin(3 * phase) + 0.10 * breath) * swell


def noise(count, low, high):
    """Its end fits its beginning."""
    bands = np.fft.rfft(rng.standard_normal(count))
    f = np.maximum(np.fft.rfftfreq(count, 1 / RATE), 1)
    out = np.fft.irfft(bands * np.exp(-(np.log(f / np.sqrt(low * high)) / (0.5 * np.log(high / low))) ** 2), count)
    return out / np.abs(out).max()


def drum(low=52, seconds=0.9, hard=1.0):
    x = time(seconds)
    body = np.sin(2 * np.pi * np.cumsum(low * (1 + 1.4 * np.exp(-x * 26))) / RATE) * np.exp(-x * 5.5)
    return body + 0.35 * hard * noise(len(x), 200, 1800) * np.exp(-x * 60)


def block(high=880):
    x = time(0.12)
    return np.sin(2 * np.pi * high * x) * np.exp(-x * 60) + 0.3 * np.sin(2 * np.pi * high * 2.71 * x) * np.exp(-x * 90)


def melody(scale, bars, low, high, busy):
    """Two phrases in the order A A B A, each a walk along the scale that ends on a resting note. [(beat, length, note)]"""
    tones = [n for n in range(low, high) if n % 12 in scale]
    rests = [i for i, n in enumerate(tones) if n % 12 == scale[0] or n % 12 == scale[-2]]
    length = bars // 4 * 4

    def phrase():
        made, beat, at = [], 0.0, rests[len(rests) // 2]
        while beat < length - 2:
            step = rng.choice([1.0, 2.0, 0.5, 1.5, 3.0], p=busy)
            at = int(np.clip(at + rng.choice([-2, -1, -1, 1, 1, 2, 3]), 0, len(tones) - 1))
            if rng.random() > 0.14:
                made.append((beat, step, tones[at]))
            beat += step
        end = min(rests, key=lambda i: abs(i - at))
        return made + [(length - 2.0, 2.0, tones[end])]

    a, b = phrase(), phrase()
    return [(beat + length * i, long, note) for i, part in enumerate([a, a, b, a]) for beat, long, note in part]


def calm():
    beat, bars = 60 / 63, 24
    ring = Ring(bars * 4 * beat)
    scale = [2, 4, 6, 9, 11]
    for at, long, note in melody(scale, bars, 62, 82, [0.38, 0.30, 0.12, 0.10, 0.10]):
        late = rng.normal(0, 0.012)
        ring.put(at * beat + late + 0.02, pluck(note, 3.2, 1.0, rng.choice([0, 0, -1.0])), 0.55, 0.15)
        if rng.random() < 0.2:
            ring.put(at * beat + late, pluck(note - 12, 3.2), 0.3, -0.2)
    for bar in range(bars):
        root = [38, 45, 43, 45][bar // 2 % 4]
        for i, step in enumerate([0, 7, 12]):
            ring.put((bar * 4 + i * (1 if bar % 2 else 1.5)) * beat, pluck(root + step, 4.0, 0.8), 0.42, -0.35 + 0.2 * i)
    for start in (8, 40, 72):
        for at, long, note in [(0, 3, 74), (3, 1, 76), (4, 3, 78), (7, 1, 76), (8, 5, 74), (13, 2.5, 69)]:
            ring.put((start + at) * beat, flute(note, long * beat), 0.13, 0.4)
    ring.hall(2.6, 0.32)
    return ring.sound, 0.55


def road():
    beat, bars = 60 / 84, 32
    ring = Ring(bars * 4 * beat)
    scale = [11, 2, 4, 6, 9]
    for bar in range(bars):
        root = [35, 35, 38, 33, 40, 35, 38, 42][bar % 8]
        for i, step in enumerate([0, 12, 7, 12, 0, 12, 7, 15 if root in (35, 40) else 16]):
            ring.put((bar * 4 + i * 0.5) * beat + rng.normal(0, 0.006), pluck(root + step + (12 if i % 2 else 0), 1.8, 0.9), 0.36 if i % 4 else 0.5, -0.3 + 0.08 * i)
        ring.put(bar * 4 * beat, drum(58, 0.9, 0.3), 0.30)
        if bar % 2:
            ring.put((bar * 4 + 2.5) * beat, drum(74, 0.5, 0.3), 0.16)
    for at, long, note in melody(scale, bars, 66, 86, [0.34, 0.30, 0.16, 0.10, 0.10]):
        if (at // 16) % 2 == 0:
            ring.put(at * beat, flute(note, max(long * beat, 0.4)), 0.17, 0.3)
        else:
            ring.put(at * beat, pluck(note, 2.4, 1.2), 0.45, 0.25)
    ring.hall(1.9, 0.26)
    return ring.sound, 0.55


def fight():
    beat, bars = 60 / 132, 32
    ring = Ring(bars * 4 * beat)
    scale = [4, 7, 9, 11, 2]
    for bar in range(bars):
        for at, low, loud in [(0, 50, 0.95), (0.75, 66, 0.4), (1.5, 58, 0.7), (2, 50, 0.8), (3, 66, 0.55), (3.5, 66, 0.45)]:
            ring.put((bar * 4 + at) * beat, drum(low, 0.6), loud * 0.8)
        if bar % 4 == 3:
            for i in range(8):
                ring.put((bar * 4 + 2 + i * 0.25) * beat, drum(80 + 4 * i, 0.3), 0.2 + 0.05 * i, 0.3)
        for i in range(8):
            ring.put((bar * 4 + i * 0.5) * beat, block(760 if i % 2 else 940), 0.10 if i % 4 else 0.16, -0.5)
        root = [40, 40, 43, 38][bar // 2 % 4]
        for i, step in enumerate([0, 0, 12, 0, 7, 0, 12, 10]):
            ring.put((bar * 4 + i * 0.5) * beat, pluck(root + step, 0.9, 1.25), 0.5, 0.2)
    for at, long, note in melody(scale, bars, 64, 84, [0.40, 0.12, 0.36, 0.10, 0.02]):
        if long >= 1.5:  # a long note is played as a tremolo
            for i in range(int(long * 4)):
                ring.put((at + i * 0.25) * beat, pluck(note, 0.5, 1.5), 0.30, -0.15)
        else:
            ring.put(at * beat, pluck(note, 1.2, 1.5, rng.choice([0, -1.0])), 0.5, -0.15)
    ring.hall(1.0, 0.16)
    return ring.sound, 0.62


def boss():
    beat, bars = 60 / 112, 28
    ring = Ring(bars * 4 * beat)
    for bar in range(bars):
        for at, low, loud in [(0, 42, 1.0), (0.5, 42, 0.6), (1.75, 54, 0.6), (2.5, 46, 0.85), (3.25, 60, 0.5), (3.5, 60, 0.6)]:
            ring.put((bar * 4 + at) * beat, drum(low, 1.1), loud * 0.85)
        root = [33, 33, 36, 32][bar // 2 % 4]
        for i in range(4):
            ring.put((bar * 4 + i) * beat, pluck(root + (12 if i == 2 else 0), 1.6, 1.2), 0.55, -0.25)
        if bar % 4 == 0:  # a gong
            x = time(5.0)
            gong = sum(np.sin(2 * np.pi * f * x * (1 + 0.004 * np.exp(-x * 3))) * a * np.exp(-x * d) for f, a, d in [(98, 1, 0.7), (147, 0.7, 0.9), (213, 0.6, 1.3), (331, 0.4, 1.8), (497, 0.3, 2.6)])
            ring.put(bar * 4 * beat, gong * np.minimum(1, x / 0.02) * np.clip((5 - x) / 0.5, 0, 1), 0.24, 0.2)
    for at, long, note in melody([9, 0, 2, 4, 7], bars, 57, 77, [0.36, 0.20, 0.24, 0.12, 0.08]):
        ring.put(at * beat, pluck(note, 1.8, 1.45, -1.0), 0.5, 0.15)
        if long >= 2:
            ring.put(at * beat, flute(note + 12, long * beat, -1.6), 0.14, 0.5)
    ring.hall(2.2, 0.24)
    return ring.sound, 0.64


def swells(count, waves, least=0.4):
    """A slow rise and fall that comes back to where it began."""
    x = np.arange(count) / count
    out = sum(np.sin(2 * np.pi * (k * x + rng.random())) / k ** 0.5 for k in waves)
    return least + (1 - least) * (out - out.min()) / (out.max() - out.min())


def two(count, low, high, waves, least):
    return np.stack([noise(count, low, high) * swells(count, waves, least) for _ in range(2)], axis=1)


def water():
    count = RATE * 24
    ring = Ring(24)
    ring.sound += 0.5 * two(count, 350, 2200, range(20, 90, 7), 0.55) + 0.25 * two(count, 120, 600, range(3, 30, 4), 0.6)
    for i in range(90):
        x = time(0.09)
        start = rng.uniform(500, 1300)
        ring.put(rng.uniform(0, 24), np.sin(2 * np.pi * np.cumsum(start * (1 + 5 * x)) / RATE) * np.exp(-x * 45), rng.uniform(0.03, 0.12), rng.uniform(-0.8, 0.8))
    return ring.sound, 0.35


def birds():
    count = RATE * 28
    ring = Ring(28)
    ring.sound += 0.22 * two(count, 200, 1100, range(1, 6), 0.5)
    for call in range(13):
        at, side, high, kind = rng.uniform(0, 28), rng.uniform(-0.9, 0.9), rng.uniform(2300, 4200), rng.integers(3)
        for i in range(rng.integers(2, 6)):
            x = time(0.16 if kind else 0.08)
            f = high * (1 + [0.25, -0.18, 0.12][kind] * np.sin(np.pi * x / x[-1])) * (1 - 0.03 * i)
            ring.put(at + i * [0.13, 0.24, 0.19][kind], np.sin(2 * np.pi * np.cumsum(f) / RATE) * np.sin(np.pi * x / x[-1]) ** 2, rng.uniform(0.05, 0.14), side)
    ring.hall(1.6, 0.3)
    return ring.sound, 0.32


def wind():
    count = RATE * 30
    return 0.8 * two(count, 90, 420, range(1, 9), 0.25) + 0.25 * two(count, 500, 1500, range(1, 9), 0.05), 0.4


def bamboo():
    count = RATE * 30
    ring = Ring(30)
    gust = swells(count, range(1, 9), 0.15)[:, None]
    ring.sound += gust * (0.45 * two(count, 100, 450, range(1, 7), 0.5) + 0.4 * two(count, 2200, 7000, range(30, 200, 17), 0.35))
    for i in range(16):  # stems that knock against each other
        ring.put(rng.uniform(0, 30), block(rng.uniform(280, 520)), rng.uniform(0.05, 0.16), rng.uniform(-0.8, 0.8))
    ring.hall(0.9, 0.2)
    return ring.sound, 0.36


OUT.mkdir(parents=True, exist_ok=True)
for name, make in {"calm": calm, "road": road, "fight": fight, "boss": boss, "water": water, "birds": birds, "wind": wind, "bamboo": bamboo}.items():
    sound, loud = make()
    # The same loudness for all of a kind; only the highest peaks are rounded off.
    sound = sound / np.sqrt(np.mean(sound ** 2)) * loud * 0.2
    sound = np.tanh(sound * 1.1) / 1.1
    plain = OUT / f"{name}.wav"
    with wave.open(str(plain), "wb") as file:
        file.setnchannels(2)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes((np.clip(sound, -1, 1) * 32767).astype("<i2").tobytes())
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", str(plain), "-map_metadata", "-1", "-fflags", "+bitexact", "-c:a", "libvorbis", "-q:a", "1", str(OUT / f"{name}.ogg")], check=True)
    plain.unlink()
    print(f"{name}: {len(sound) / RATE:.1f} s, peak {np.abs(sound).max():.2f}, {(OUT / f'{name}.ogg').stat().st_size // 1024} KB")
