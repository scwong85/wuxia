"""Cuts the battle music to the length of the opening film: its beginning, then a jump on the beat to its end, so that the last
beats fall on the last pictures. Usage: python3 tools/film/opening_music.py assets/music/battle.ogg assets/music/opening.ogg
With another piece find SHIFT and SPLICE anew: two places that sound alike, SHIFT seconds apart, and set the times of the turn in opening_cut.py."""
import subprocess
import sys

import numpy as np

SHIFT, SPLICE, END, BLEND, RATE = 20.54, 28.80, 53.0, 0.12, 44100
raw = subprocess.run(["ffmpeg", "-v", "error", "-i", sys.argv[1], "-ac", "2", "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True, check=True).stdout
song = np.frombuffer(raw, "f4").reshape(-1, 2)
n, jump = int(END * RATE), int(SHIFT * RATE)
t = np.arange(n)[:, None] / RATE
late = song[jump:jump + n]
late = np.pad(late, ((0, n - len(late)), (0, 0)))
share = np.clip((t - SPLICE) / BLEND + 0.5, 0, 1)
made = song[:n] * np.cos(share * np.pi / 2) + late * np.sin(share * np.pi / 2)
made *= np.clip((END - t) / 0.5, 0, 1)
subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", "2", "-i", "-", "-c:a", "libvorbis", "-q:a", "3", sys.argv[2]], input=np.clip(made, -1, 1).astype("f4").tobytes(), check=True)
