"""What every painted far side shares: colours, noise and dithered steps. 57 pixels = 1 metre of the set."""
import numpy as np
from PIL import Image

P = 57
hexa = lambda s: np.array([int(s[i:i + 2], 16) for i in (0, 2, 4)], float)
B4 = (np.array([[0, 8, 2, 10], [12, 4, 14, 6], [3, 11, 1, 9], [15, 7, 13, 5]]) + 0.5) / 16 - 0.5


def hsh0(k):
    return float((np.sin(k * 91.7) * 43758.5453) % 1.0)


def noise(x, y, seed):
    def h(a, b):
        v = np.sin(a * 127.1 + b * 311.7 + seed * 74.7) * 43758.5453
        return v - np.floor(v)
    i, j = np.floor(x), np.floor(y)
    f, g = x - i, y - j
    f, g = f * f * (3 - 2 * f), g * g * (3 - 2 * g)
    return (h(i, j) * (1 - f) + h(i + 1, j) * f) * (1 - g) + (h(i, j + 1) * (1 - f) + h(i + 1, j + 1) * f) * g


def fbm(x, y, seed, n=4):
    s, a, t = 0, 0.5, 0
    for k in range(n):
        s = s + a * noise(x * 2 ** k, y * 2 ** k, seed + k * 13)
        t += a
        a *= 0.5
    return s / t


def bands(v, stops, steps):
    """v in 0..1 to a stepped, dithered ramp through the given colours."""
    h, w = v.shape
    d = B4[np.arange(h)[:, None] % 4, np.arange(w)[None] % 4]
    v = np.clip(np.floor(v * steps + 0.5 + d * 0.85) / steps, 0, 1) * (len(stops) - 1)
    i = np.minimum(v.astype(int), len(stops) - 2)
    c = np.array([hexa(s) for s in stops])
    return c[i] + (c[i + 1] - c[i]) * (v - i)[..., None]


def keep(path, rgb, a=None):
    h, w = rgb.shape[:2]
    a = np.full((h, w), 255.0) if a is None else a
    Image.fromarray(np.dstack([rgb.clip(0, 255), a]).astype(np.uint8)).save(path, optimize=True)
