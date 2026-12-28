"""Makes every sound in assets/sounds from noise and tones, so nothing has to be licensed.

A hit plays three layers: the swing, the contact and the body.
Usage: python art/make_sounds.py   (needs numpy)
"""
import wave
from pathlib import Path

import numpy as np

RATE = 32000
OUT = Path(__file__).resolve().parents[1] / "assets/sounds"
rng = np.random.default_rng(21)


def time(seconds):
    return np.arange(int(RATE * seconds)) / RATE


def noise(seconds, low, high):
    count = int(RATE * seconds)
    bands = np.fft.rfft(rng.standard_normal(count))
    f = np.fft.rfftfreq(count, 1 / RATE)
    bands *= np.exp(-(np.log(np.maximum(f, 1) / np.sqrt(low * high)) / (0.5 * np.log(high / low))) ** 2)
    out = np.fft.irfft(bands, count)
    return out / np.abs(out).max()


def fall(x, attack, decay):
    return np.minimum(1, x / attack) * np.exp(-x * decay)


def swell(x, peak, wide):
    return np.exp(-((x - peak) / wide) ** 2)


def tone(seconds, start, end, bend=12.0):
    x = time(seconds)
    f = end + (start - end) * np.exp(-x * bend)
    return np.sin(2 * np.pi * np.cumsum(f) / RATE)


def ring(seconds, partials, decay):
    x = time(seconds)
    return sum(a * np.sin(2 * np.pi * f * x + i) * np.exp(-x * decay * (1 + i * 0.35)) for i, (f, a) in enumerate(partials))


def roar(seconds):
    x = time(seconds)
    pitch = 62 + 58 * swell(x, 0.40, 0.34) + 5 * np.sin(x * 31)
    phase = 2 * np.pi * np.cumsum(pitch) / RATE
    voice = sum(np.sin(phase * n + n) / n ** 0.75 for n in range(1, 16))
    rough = 0.62 + 0.38 * np.sin(2 * np.pi * np.cumsum(27 + 9 * np.sin(x * 5)) / RATE)
    return np.tanh(voice * rough * 0.7) * fall(x, 0.09, 1.1) * np.clip((seconds - x) / 0.6, 0, 1)


def mix(*layers):
    out = np.zeros(max(len(layer) for layer in layers))
    for layer in layers:
        out[:len(layer)] += layer
    return out


def swing(seconds, low, high, peak, wide):
    x = time(seconds)
    return (noise(seconds, low, high) * swell(x, peak, wide) + 0.5 * noise(seconds, low * 2, high * 2) * swell(x, peak * 1.15, wide * 0.6))


SOUNDS = {
    "swing_blade": (swing(0.22, 1400, 5200, 0.06, 0.035), 0.42),
    "swing_blade_heavy": (mix(swing(0.38, 700, 3600, 0.10, 0.06), 0.4 * noise(0.38, 150, 500) * swell(time(0.38), 0.11, 0.07)), 0.55),
    "swing_fist": (swing(0.18, 400, 1700, 0.05, 0.03), 0.42),
    "swing_fist_heavy": (swing(0.34, 180, 1100, 0.10, 0.06), 0.6),
    "contact_blade": (mix(noise(0.14, 2500, 9000) * fall(time(0.14), 0.001, 55),
                          0.35 * ring(0.3, [(3150, 1), (4730, 0.6), (6890, 0.4)], 22)), 0.55),
    "contact_fist": (mix(noise(0.12, 500, 2600) * fall(time(0.12), 0.001, 60), tone(0.16, 240, 90, 40) * fall(time(0.16), 0.002, 30)), 0.7),
    "swing_pole": (swing(0.26, 300, 1500, 0.08, 0.045), 0.45),
    "swing_pole_heavy": (mix(swing(0.44, 160, 1000, 0.14, 0.08), 0.5 * tone(0.44, 90, 60) * swell(time(0.44), 0.14, 0.07)), 0.6),
    "contact_pole": (mix(noise(0.14, 700, 3600) * fall(time(0.14), 0.001, 50), tone(0.2, 330, 140, 30) * fall(time(0.2), 0.002, 26)), 0.65),
    "swing_needle": (mix(swing(0.14, 2600, 8000, 0.03, 0.018), 0.3 * ring(0.2, [(5200, 1), (7100, 0.5)], 30)), 0.3),
    "swing_needle_heavy": (mix(swing(0.3, 1800, 7000, 0.08, 0.05), 0.3 * ring(0.35, [(4100, 1), (6200, 0.5)], 14)), 0.4),
    "contact_needle": (mix(noise(0.07, 3000, 10000) * fall(time(0.07), 0.001, 90), tone(0.1, 420, 180, 40) * fall(time(0.1), 0.001, 45)), 0.5),
    "body": (mix(tone(0.2, 150, 62, 30) * fall(time(0.2), 0.002, 22), 0.4 * noise(0.1, 200, 900) * fall(time(0.1), 0.002, 50)), 0.7),
    "body_heavy": (mix(tone(0.42, 130, 40, 16) * fall(time(0.42), 0.002, 10), 0.5 * noise(0.2, 120, 700) * fall(time(0.2), 0.002, 24)), 0.9),
    "parry": (mix(ring(0.7, [(1870, 1), (2790, 0.8), (4210, 0.6), (5630, 0.35)], 8), 0.6 * noise(0.06, 3000, 10000) * fall(time(0.06), 0.001, 80)), 0.6),
    "break": (mix(tone(0.7, 210, 46, 9) * fall(time(0.7), 0.003, 6), 0.7 * noise(0.5, 250, 2200) * fall(time(0.5), 0.004, 11),
                  0.3 * ring(0.7, [(620, 1), (930, 0.7)], 6)), 0.85),
    "finisher": (mix(tone(1.0, 110, 34, 7) * fall(time(1.0), 0.003, 4), noise(0.25, 1200, 7000) * fall(time(0.25), 0.001, 22),
                     0.25 * ring(1.0, [(780, 1), (1175, 0.7), (1560, 0.5)], 4)), 0.95),
    "dodge": (noise(0.24, 300, 1500) * swell(time(0.24), 0.07, 0.05), 0.4),
    "burst": (mix(tone(0.4, 170, 52, 18) * fall(time(0.4), 0.002, 11), noise(0.35, 300, 3200) * fall(time(0.35), 0.004, 15)), 0.6),
    "shatter": (mix(ring(0.6, [(2650, 1), (3870, 0.8), (5210, 0.7), (6930, 0.5)], 11), noise(0.25, 3000, 11000) * fall(time(0.25), 0.001, 22)), 0.55),
    "charge": (mix(tone(0.6, 60, 190, 4) * swell(time(0.6), 0.35, 0.16), 0.4 * noise(0.6, 200, 900) * swell(time(0.6), 0.36, 0.14)), 0.5),
    "dry": (noise(0.12, 500, 1800) * swell(time(0.12), 0.04, 0.02), 0.25),
    "land": (mix(tone(0.14, 130, 70, 30) * fall(time(0.14), 0.002, 32), 0.5 * noise(0.14, 300, 1600) * fall(time(0.14), 0.004, 34)), 0.4),
    "splash": (mix(noise(0.45, 500, 3800) * fall(time(0.45), 0.012, 9), 0.5 * tone(0.3, 420, 160, 14) * fall(time(0.3), 0.01, 14)), 0.45),
    "swap": (mix(ring(0.25, [(2300, 1), (3480, 0.5)], 20), noise(0.2, 1500, 6000) * swell(time(0.2), 0.05, 0.03)), 0.35),
    # A roar: a growling voice that rises and falls, with wind around it.
    "dragon": (mix(roar(1.7), 0.55 * noise(1.7, 160, 1500) * swell(time(1.7), 0.42, 0.38), 0.5 * tone(1.2, 120, 38, 3) * fall(time(1.2), 0.03, 3)), 0.75),
    # Three swallows from a gourd.
    "drink": (sum(np.pad(tone(0.13, 210 + 40 * i, 430 + 60 * i, 22) * swell(time(0.13), 0.05, 0.03), (int(RATE * 0.15 * i), int(RATE * 0.15 * (2 - i)))) for i in range(3)), 0.4),
    # Iron gauntlets and leg guards: a short, dull clank over the blow of a fist. The last one, so that the others stay as they were.
    "contact_iron": (mix(ring(0.26, [(980, 1), (1530, 0.7), (2470, 0.45), (3320, 0.2)], 24), 0.5 * noise(0.05, 1500, 6000) * fall(time(0.05), 0.001, 90)), 0.5),
}

OUT.mkdir(parents=True, exist_ok=True)
for name, (sound, loud) in SOUNDS.items():
    end = np.linspace(1, 0, min(400, len(sound)))
    sound = sound / np.abs(sound).max() * loud
    sound[-len(end):] *= end
    with wave.open(str(OUT / f"{name}.wav"), "wb") as file:
        file.setnchannels(1)
        file.setsampwidth(2)
        file.setframerate(RATE)
        file.writeframes((sound * 32767).astype("<i2").tobytes())
print(f"{len(SOUNDS)} sounds, {sum(f.stat().st_size for f in OUT.glob('*.wav')) // 1024} KB")
