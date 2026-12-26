"""Deterministic, seamless original weathered material maps. Development only."""
from pathlib import Path
import numpy as np
from PIL import Image

N = 128
rng = np.random.default_rng(882413)
freq = np.fft.fftfreq(N)
u, v = np.meshgrid(freq, freq, indexing="ij")
radius = np.hypot(u, v)

def band(scale):
    white = rng.normal(size=(N, N))
    filt = np.exp(-0.5 * (radius * scale) ** 2)
    z = np.fft.ifft2(np.fft.fft2(white) * filt).real
    return (z - z.mean()) / (z.std() + 1e-8)

def write(name, rgb):
    Image.fromarray(np.clip(rgb, 0, 255).astype("uint8")).save(Path(__file__).parent / name, optimize=True)

coarse, medium, fine, grain = band(70), band(22), band(6), band(1)
stone = 210 + coarse * 13 + medium * 13 + fine * 10 + grain * 6
# Fine mineral veins and tiny pitted surfaces. Periodic filters keep the maps seamless.
veins = np.exp(-np.abs(band(27)) * 11)
stone -= veins * 12 + np.maximum(fine - 0.9, 0) * 13
write("weathered-stone.png", np.stack([stone * 1.015, stone, stone * .965], axis=2))
earth = 191 + band(85) * 13 + band(27) * 15 + band(8) * 13 + band(1) * 8
moss = np.clip(band(38) - .30, 0, 1.4) * 8
write("packed-earth.png", np.stack([earth * 1.05 - moss, earth * .98 + moss * .5, earth * .85 - moss], axis=2))
