"""Makes the music from CC0 recordings in art/source/music (SOURCES.txt there says whose they are).
battle.ogg: war drums and an erhu, a loop. opening.ogg: the same players, cut to the opening film. village.ogg and road.ogg: two guzheng pieces.
Needs numpy, scipy and ffmpeg. Usage: python3 art/make_battle_music.py [folder to write to]"""
import os
import subprocess
import sys

import numpy as np
from scipy.signal import butter, fftconvolve, sosfilt

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "../assets/music")
RATE, BEAT = 44100, 60 / 140
BAR = 4 * BEAT


def read(name):
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", f"{HERE}/source/music/{name}.mp3", "-ac", "2", "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True, check=True).stdout
    return np.frombuffer(raw, "f4").reshape(-1, 2).astype(float)


def write(name, song, loud=-16.5):
    """Brings a piece to one loudness (LUFS), holds the peaks and saves it."""
    said = subprocess.run(["ffmpeg", "-hide_banner", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-", "-af", "ebur128", "-f", "null", "-"], input=song.astype("f4").tobytes(), capture_output=True).stderr.decode()
    song = song * 10 ** ((loud - float(said.split("I:")[-1].split("LUFS")[0])) / 20)
    song = np.where(np.abs(song) > 0.7, np.sign(song) * (0.7 + 0.25 * np.tanh((np.abs(song) - 0.7) / 0.25)), song)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "3", f"{OUT}/{name}.ogg"], input=song.astype("f4").tobytes(), check=True)
    print(name, round(len(song) / RATE, 2), "s, peak", round(float(np.abs(song).max()), 2))


def strokes(voice):
    """Where the player changes the note: seconds."""
    a = voice[::2]
    rate, size, hop = RATE / 2, 2048, 128
    pitch = []
    for i in range(0, len(a) - size, hop):
        x = a[i:i + size] * np.hanning(size)
        c = np.fft.irfft(np.abs(np.fft.rfft(x, 2 * size)) ** 2)
        m = 17 + np.argmax(c[17:96])
        pitch.append(np.round(69.2 - 0.4 + 12 * np.log2(rate / m / 440)) if c[m] > 0.5 * c[0] and np.sqrt((x ** 2).mean()) > 0.004 else np.nan)
    found, i = [], 0
    while i < len(pitch):
        j = i
        while j < len(pitch) and pitch[j] == pitch[i]:
            j += 1
        if (j - i) * hop / rate > 0.16 and not (found and found[-1][1] == pitch[i] and i * hop / rate - found[-1][2] < 0.12):
            found.append([(i * hop + size / 2) / rate, pitch[i], j * hop / rate])
        i = max(j, i + 1)
    return np.array([one[0] for one in found])


def on_the_beat(times):
    """The nearest places in half beats that keep the player's phrasing, long notes rather on a beat. Times in, times out."""
    half = BEAT / 2
    long = np.append(np.diff(times), 1.0)
    reach = int(times[-1] / half * 1.2) + 8
    cost = np.full((len(times), reach), np.inf)
    back = np.zeros((len(times), reach), int)
    weak = np.array([0.0, 0.10, 0.03, 0.10, 0.01, 0.10, 0.03, 0.10])
    cost[0, :8] = weak * 2
    for i in range(1, len(times)):
        for at in range(1, reach):
            for step in range(1, min(at, 14) + 1):
                c = cost[i - 1, at - step] + 1.2 * np.log(step * half / long[i - 1]) ** 2 + weak[at % 8] * min(long[i] / 0.45, 2.5)
                if c < cost[i, at]:
                    cost[i, at], back[i, at] = c, at - step
    way = [int(np.argmin(cost[-1]))]
    for i in range(len(times) - 1, 0, -1):
        way.append(int(back[i, way[-1]]))
    return np.array(way[::-1]) * half


def moved(voice, here, there):
    """The voice with its moments moved from here to there; the pitch stays."""
    here, there = np.concatenate([[here[0] - 0.4], here, [here[-1] + 1.2]]), np.concatenate([[there[0] - 0.4], there, [there[-1] + 1.2]])
    shift = max(0.0, -there[0])
    there = there + shift
    size, hop, seek = 2048, 1024, 380
    made = np.zeros(int(there[-1] * RATE) + size)
    window = np.hanning(size + 1)[:-1]
    padded = np.pad(voice, (seek + size, 3 * size + seek))
    last = None
    for at in range(int(there[0] * RATE), len(made) - size, hop):
        want = int(np.interp(at / RATE, there, here) * RATE) + seek + size
        if want < 0 or want + size + seek > len(padded):
            break
        if last is not None:
            follows = padded[last + hop:last + hop + size]
            region = padded[want - seek:want + seek + size]
            fit = fftconvolve(region, follows[::-1], "valid") / np.sqrt(np.convolve(region ** 2, np.ones(size), "valid") + 1e-6)
            want += int(np.argmax(fit)) - seek
        made[at:at + size] += padded[want:want + size] * window
        last = want
    return made, shift


def hall(sound, seconds=1.9, share=0.3):
    """A little room around a dry recording. Mono in, stereo out."""
    noise = np.random.default_rng(7).standard_normal((int(seconds * RATE), 2)) * np.exp(-6.0 * np.linspace(0, 1, int(seconds * RATE)))[:, None]
    noise = sosfilt(butter(2, [250, 4200], "bandpass", fs=RATE, output="sos"), noise, axis=0)
    noise /= np.sqrt((noise ** 2).sum(0))
    wet = np.stack([fftconvolve(sound, noise[:, i]) for i in (0, 1)], 1)
    wet = np.pad(wet, ((int(0.025 * RATE), 0), (0, 0)))
    dry = np.pad(sound, (0, len(wet) - len(sound)))[:, None]
    return dry + share * wet


class Tape:
    def __init__(self, seconds, loop=False):
        self.data, self.loop = np.zeros((int(round(seconds * RATE)), 2)), loop

    def lay(self, sound, at, volume=1.0, fade_in=0.004, fade_out=0.004):
        n = len(sound)
        shape = np.minimum(1, np.minimum(np.arange(n) / (fade_in * RATE), np.arange(n)[::-1] / (fade_out * RATE)))
        where = np.arange(n) + int(round(at * RATE))
        if self.loop:
            where %= len(self.data)
        ok = (where >= 0) & (where < len(self.data))
        np.add.at(self.data, where[ok], (sound * shape[:, None] * volume)[ok])


def bars(sound, first, last):
    return sound[int(round(first * BAR * RATE)):int(round(last * BAR * RATE))]


def rising(sound, low, high):
    return sound * np.linspace(low, high, len(sound))[:, None]


drums, parts, erhu = read("war_drums"), read("drum_parts"), read("erhu").mean(1)
erhu = sosfilt(butter(4, 210, "highpass", fs=RATE, output="sos"), erhu)
times = strokes(erhu)
beats = on_the_beat(times)
song, late = moved(erhu, times, beats)
off = np.abs(np.log(np.diff(beats) / np.diff(times)))
print("erhu:", len(times), "strokes,", round(beats[-1] / BAR, 1), "bars, stretched by", round(float(np.exp(np.median(off))), 2), "at the median and", round(float(np.exp(off.max())), 2), "at most")
song = hall(song)
gong = bars(parts, 20, 28)
sticks, big, bigger = bars(parts, 8, 12), bars(parts, 0, 8), bars(parts, 12, 20)

# The loop of battle: drums, then the erhu over them, then drums and sticks alone, and all together before it begins again
sings = 8
rest = int(np.ceil((sings * BAR + beats[-1]) / BAR / 4)) * 4
long = rest + 20
tape = Tape(long * BAR, loop=True)
tape.lay(gong, 0, 0.8, fade_out=2)
for bar in range(0, rest, 8):
    tape.lay(bars(drums, bar % 16, bar % 16 + 8), bar * BAR, 0.62)
tape.lay(song, sings * BAR - late, 0.72, fade_out=0.3)
tape.lay(big, rest * BAR, 0.95)
tape.lay(sticks, (rest + 8) * BAR, 6.0)
for bar in range(4):
    tape.lay(big[:int(1.5 * BEAT * RATE)], (rest + 8 + bar) * BAR, 0.6 + 0.08 * bar, fade_out=0.4)
tape.lay(gong, (rest + 12) * BAR, 0.6, fade_out=2)
tape.lay(bars(drums, 0, 8), (rest + 12) * BAR, 0.55)
tape.lay(rising(bigger, 0.45, 0.7), (rest + 12) * BAR)
write("battle", tape.data)

# The opening film (tools/film/opening_cut.py): 28 bars to the moment when the crowd turns, 30 to the black
tape = Tape(53.0)
tape.lay(gong, 0.7, 0.35, fade_out=2)
tape.lay(rising(sticks, 1.2, 3.0), 0)
tape.lay(bars(drums, 0, 5.5), 4 * BAR, 0.62, fade_out=0.05)  # sixty years of fights
tape.lay(gong, 9.5 * BAR, 0.8, fade_out=2)  # somebody sits there
tape.lay(big[:int(BEAT * RATE)], 12.5 * BAR, 0.7, fade_out=0.3)  # they kneel
end = int((21.5 * BAR + late) * RATE)
lament = song[:end] * np.interp(np.arange(end) / RATE - late + BAR, [0, 6 * BAR, 9.5 * BAR, 10.5 * BAR, 18 * BAR, 22.5 * BAR], [0.7, 0.72, 0.72, 0.75, 0.75, 0.5])[:, None]
tape.lay(lament, BAR - late, 1.15, fade_out=1.6)
tape.lay(rising(sticks, 2.0, 4.0), 18 * BAR)  # nineteen days
tape.lay(gong, 22 * BAR, 0.7, fade_out=2)
for i, beat in enumerate((96, 100, 104, 106)):  # the empty place and the dream
    tape.lay(big[:int(1.5 * BEAT * RATE)], beat * BEAT, 0.25 + 0.08 * i, fade_out=0.4)
tape.lay(rising(sticks[:int(BAR * RATE)], 1.0, 4.5), 27 * BAR)
tape.lay(gong, 28 * BAR, 0.9, fade_out=2)
tape.lay(bars(drums, 0, 2), 28 * BAR, 0.75)
tape.lay(bars(bigger, 0, 2), 28 * BAR, 0.65)
tape.lay(big[:int(BEAT * RATE)], 30 * BAR, 1.1, fade_out=0.3)
tape.data *= np.clip((53.0 - np.arange(len(tape.data)) / RATE) / 0.9, 0, 1)[:, None]
write("opening", tape.data)

for source, name in (("karst_mountains", "village"), ("guzheng_fantasie", "road")):
    write(name, read(source), -18.0)
