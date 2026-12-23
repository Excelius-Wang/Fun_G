"""Makes the sounds of a place in the wind. Recordings where there are good ones, noise shaped by hand where there are not.
Usage: python3 make.py [folder]"""
import sys
from pathlib import Path

import numpy as np

from lib import HERE, RAW, SR, band, read, speed, write

OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else HERE.parents[2] / "godot/world/scenic/sounds"
rng = np.random.default_rng(3)


def noise(seconds):
    return rng.standard_normal((int(seconds * SR), 1))


def level(a, db, peak=0.8):
    """To a loudness, for things that go on."""
    a = a * 10 ** (db / 20) / np.sqrt((a ** 2).mean())
    return np.tanh(a / peak) * peak


def hit(a, peak):
    """To a peak, for things that happen once. Starts at the sound itself and ends in silence."""
    a = a[max(0, int(np.argmax(np.abs(a).max(1) > 0.05 * np.abs(a).max())) - 96):].copy()
    n = min(len(a), 2400)
    a[-n:] *= np.linspace(1, 0, n)[:, None]
    return a / np.abs(a).max() * peak


def ring(a, seconds):
    """Folds the end over the start, so it can go round for ever."""
    n = int(seconds * SR)
    f = len(a) - n
    x = np.linspace(0, np.pi / 2, f)[:, None]
    out = a[:n].copy()
    out[:f] = out[:f] * np.sin(x) + a[n:n + f] * np.cos(x)
    return out


def slow(seconds, rate, low=0.0):
    """A wandering curve between low and 1 that changes about rate times a second."""
    n = int(seconds * SR)
    k = np.interp(np.arange(n), np.linspace(0, n, max(4, int(seconds * rate))), rng.random(max(4, int(seconds * rate))))
    return (low + (1 - low) * k)[:, None]


def save(name, a, q=4):
    write(OUT / (name + ".ogg"), a, q)


# Wind: a real storm heard from far off. One quiet stretch, and one where it leans on things
storm = read(RAW / "storm.flac", 1)
save("wind", ring(level(band(storm[4 * SR:27 * SR], 70, 1500, 1), -24), 20.0))
save("gust", ring(level(band(storm[52 * SR:70 * SR], 110, 1700, 1), -21), 15.0))
# Salt and sand running over stone
save("sand", ring(level(band(noise(10.5), 1500, 4200, 1) * slow(10.5, 3, 0.35), -27), 9.0))
# Canvas: slack cloth snaps back several times a second, never quite evenly
flap = np.zeros((int(10.5 * SR), 1))
t = 0.0
while t < 10.2:
    n = int(rng.uniform(0.05, 0.13) * SR)
    i = int(t * SR)
    snap = band(noise(n / SR + 0.02)[:n], 90, rng.uniform(420, 1100)) * np.sin(np.linspace(0, np.pi, n))[:, None] ** rng.uniform(1.0, 2.6) * rng.uniform(0.25, 1.0)
    m = min(n, len(flap) - i)
    flap[i:i + m] += snap[:m]
    t += rng.uniform(0.07, 0.24)
save("cloth", ring(level(flap, -25), 9.0))

# The old generator: one big slow cylinder, two strokes a second like its smoke, and something loose on it
def thump(k):
    n = int(0.40 * SR)
    x = np.arange(n) / SR
    f = 58 + 40 * np.exp(-x * 45)
    body = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-x * 17) + 0.35 * np.sin(2 * np.pi * 131 * x) * np.exp(-x * 30)
    puff = band(noise(0.40), 180, 1500)[:, 0] * np.exp(-x * 24) * 0.45
    return (body + puff)[:, None] * k


engine = np.zeros((4 * SR, 1))
for i in range(8):
    late = int(rng.normal(0, 0.006) * SR) if i else 0
    for wave, off in ((thump(rng.uniform(0.85, 1.0)), 0.0), (hit(read(RAW / "metal/tools_08.ogg", 1), 0.07 * rng.uniform(0.7, 1.2)), 0.27)):
        at = (np.arange(len(wave)) + int((i * 0.5 + off) * SR) + late) % len(engine)
        np.add.at(engine, at, wave)
# A real motor under it, or the strokes sound like somebody stamping
motor = ring(read(RAW / "motor.mp3", 1)[: int(4.6 * SR)], 4.0)
motor = band(motor, 60, 2600, 1) / np.sqrt((motor ** 2).mean()) * np.sqrt((engine ** 2).mean()) * 0.95
save("engine", level(band(engine * 0.6, 60, 3800, 1) + motor * (0.8 + 0.2 * np.sin(2 * np.pi * 2 * np.arange(4 * SR) / SR))[:, None], -23))

# Loose sheet of iron on the roof
for i, (name, r, hi) in enumerate((("metal_sheet_03", 0.72, 3200), ("metal_sheet_06", 0.80, 3000), ("metal_slam_01", 0.95, 3600))):
    save("bang_%d" % (i + 1), hit(band(speed(read(RAW / ("metal/%s.ogg" % name), 1), r), 90, hi, 1), 0.7))
# Boots
for side in "LR":
    for i in (1, 2, 3):
        k = i + (3 if side == "R" else 0)
        for kind, hi in (("Stone", 4200), ("Sand", 3000)):
            save("%s_%d" % (kind.lower(), k), hit(band(read(next(RAW.glob("steps/**/ogg/Fantozzi-%s%s%d.ogg" % (kind, side, i))), 1), 90, hi, 1), 0.5))
n = int(0.34 * SR)
save("skid", hit(band(noise(0.34), 700, 5200) * (np.linspace(1, 0, n)[:, None] ** 1.4) * slow(0.34, 90, 0.35), 0.4))
# The weighbridge plate takes a weight
save("plate", hit(band(read(RAW / "things/metal_12.ogg", 1), 60, 2200, 1), 0.5))
# Hanging things
for i in (1, 2, 3):
    save("chain_%d" % i, hit(band(speed(read(RAW / ("chain/chain_0%d.ogg" % i), 1), 0.8), 500, 6500, 1), 0.35))
for i in (1, 2):
    save("creak_%d" % i, hit(band(speed(read(RAW / ("metal/wood_squeak_0%d.ogg" % i), 1), 0.42), 200, 2600, 1), 0.35))
# Mack at the bench
for i, k in enumerate((5, 7, 9, 10)):
    save("tool_%d" % (i + 1), hit(band(read(RAW / ("metal/tools_%02d.ogg" % k), 1), 250, 5200, 1), 0.35))
# Burt's rake through salt: teeth, then crust
for i in (1, 2, 3):
    s = rng.uniform(0.42, 0.55)
    x = np.linspace(0, 1, int(s * SR))[:, None]
    save("rake_%d" % i, hit(band(noise(s), 1300, 6800)[: len(x)] * np.sin(np.pi * x ** 0.7) * slow(s, 70, 0.15)[: len(x)], 0.35))
# Small birds: wings, then a real one from somebody's back yard
n = int(0.8 * SR)
x = np.arange(n)[:, None] / SR
save("wings", hit(band(noise(0.8), 500, 3600)[:n] * np.maximum(0, np.sin(2 * np.pi * (15 * x - 3 * x ** 2))) ** 2 * np.exp(-3.2 * x), 0.35))
birds = band(read(RAW / "birds.ogg", 1), 1800, 8000)
for i, (at, long) in enumerate(((14.78, 0.50), (21.54, 0.58), (5.02, 0.52))):
    save("chirp_%d" % (i + 1), hit(birds[int(at * SR):int((at + long) * SR)], 0.25))
print(len(list(OUT.glob("*.ogg"))), "sounds")
