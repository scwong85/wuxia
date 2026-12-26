"""Paints assets/textures/ink_noise.png, the one texture every ink shader reads. It tiles.

Red: paper fibre. Green: soft wash blots. Blue: dry-brush streaks that run along X.
Usage: python art/make_textures.py   (needs numpy; Blender's Python has it)
"""
import struct
import zlib
from pathlib import Path

import numpy as np

SIZE = 512
rng = np.random.default_rng(7)
fx, fy = np.meshgrid(np.fft.fftfreq(SIZE) * SIZE, np.fft.fftfreq(SIZE) * SIZE)


def noise(weight):
    """White noise filtered in frequency space, so it always tiles. Spread evenly over 0..1."""
    field = np.fft.ifft2(np.fft.fft2(rng.standard_normal((SIZE, SIZE))) * weight).real
    ranks = field.ravel().argsort().argsort().reshape(SIZE, SIZE)
    return ranks / (SIZE * SIZE - 1)


far = np.hypot(fx, fy) + 1e-6
fibre = 0.6 * noise(np.exp(-((far - 90) / 60) ** 2)) + 0.4 * noise(np.exp(-((fx / 12) ** 2 + (fy / 110) ** 2)))
blots = noise(far**-1.6 * (far > 1.5) * np.exp(-((far / 90) ** 2)))
streaks = noise(np.exp(-((fx / 5) ** 2)) * np.exp(-((fy / 70) ** 2)) * (np.abs(fy) > 2))
pixels = (np.stack([fibre, blots, streaks], -1) * 255).astype(np.uint8)

raw = b"".join(b"\0" + row.tobytes() for row in pixels)
chunk = lambda kind, data: struct.pack(">I", len(data)) + kind + data + struct.pack(">I", zlib.crc32(kind + data))
out = Path(__file__).resolve().parents[1] / "assets/textures/ink_noise.png"
out.parent.mkdir(parents=True, exist_ok=True)
out.write_bytes(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", SIZE, SIZE, 8, 2, 0, 0, 0))
                + chunk(b"IDAT", zlib.compress(raw, 9)) + chunk(b"IEND", b""))
print(out, out.stat().st_size // 1024, "KB")
