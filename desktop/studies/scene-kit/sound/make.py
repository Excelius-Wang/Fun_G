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

# ---- The first fight, godot/battle. Everything is out on the open salt, so it is dry and close.
rng = np.random.default_rng(11)


def t(seconds):
    return np.arange(int(seconds * SR))[:, None] / SR


def mix(*parts):
    """Lays sounds over each other. A part is (sound, strength) or (sound, strength, starts at)."""
    n = max(len(p[0]) + int((p[2] if len(p) > 2 else 0) * SR) for p in parts)
    out = np.zeros((n, 1))
    for p in parts:
        i = int((p[2] if len(p) > 2 else 0) * SR)
        out[i:i + len(p[0])] += p[0] * p[1]
    return out


def bit(path, ratio=1.0, seconds=9.0, lo=None, hi=None):
    """A recording at another speed, from where it starts, at full height."""
    a = speed(read(RAW / path, 1), ratio)
    a = a[max(0, int(np.argmax(np.abs(a).max(1) > 0.06 * np.abs(a).max())) - 60):][: int(seconds * SR)]
    a = band(a, lo, hi)
    return a / np.abs(a).max()


def fall(seconds, rate):
    return np.exp(-t(seconds) * rate)


def boom(seconds, high, low, rate):
    """A deep thud whose note drops from high to low."""
    x = t(seconds)
    f = low + (high - low) * np.exp(-x * 22)
    return np.sin(2 * np.pi * np.cumsum(f, 0) / SR) * np.exp(-x * rate) * np.minimum(1, x * 400)


def crack(seconds, rate, lo=500, hi=7500):
    """The sharp front of a blast. Small speakers play little else of it."""
    a = band(noise(seconds), lo, hi) * fall(seconds, rate)
    return a / np.abs(a).max()


def taps(path, seconds, gap, ratio, swell=lambda u: 1.0):
    """The same small knock again and again, no two alike."""
    parts, at = [], 0.0
    while at < seconds:
        parts.append((bit(path % rng.integers(1, 5), ratio * rng.uniform(0.85, 1.2), 0.12), swell(at / seconds) * rng.uniform(0.35, 1.0), at))
        at += gap * rng.uniform(0.6, 1.4)
    return mix(*parts)


# Salt crust gives way
for i in (1, 2):
    grit = band(noise(0.7), 900, 6200) * fall(0.7, 7) * slow(0.7, 60, 0.1)
    save("crust_%d" % i, hit(mix((bit("metal/wood_breaking_0%d.ogg" % i, 0.8, 0.7, 120, 5200), 0.8), (grit / np.abs(grit).max(), 0.9), (boom(0.4, 110, 52, 12), 0.7)), 0.7))
# The turret goes round on its gears
x = t(0.55)
whirr = sum(np.sin(2 * np.pi * 96 * k * x + k) / k for k in (1, 2, 3, 5, 7)) * (0.7 + 0.3 * np.sign(np.sin(2 * np.pi * 27 * x))) + band(noise(0.55), 600, 2600) * 0.6
save("turret", hit(whirr * np.minimum(1, x * 18) * np.clip((0.55 - x) * 9, 0, 1), 0.4))
save("breech", hit(mix((bit("metal/metal_close_01.ogg", 0.85, 0.5, 90, 5000), 1.0), (bit("things/slam_03.ogg", 0.9, 0.4, 80, 4000), 0.8, 0.09)), 0.6))
GUNS = RAW / "guns/Prepared SFX Library"


def shot(path, at, ratio, seconds, lo, hi):
    """One shot out of a longer recording."""
    a = band(speed(read(GUNS / path, 1)[int((at - 0.02) * SR):int((at + seconds * ratio + 0.1) * SR)], ratio), lo, hi)[: int(seconds * SR)]
    return a / np.abs(a).max()


# The machine gun, single shots so that the picture can time them
for i, at in enumerate((0.611, 3.257, 6.021)):
    save("shot_%d" % (i + 1), hit(shot("AK-47/C_28P.wav", at, 0.94, 0.42, 90, 9000), 0.75))
# The gun: a cannon, a rifle slowed down for its bark, then the report coming back off the salt
roar = band(noise(1.6), 140, 1300) * fall(1.6, 3.6)
save("cannon", np.tanh(hit(mix((bit("cannon_fire.ogg", 0.86, 2.6, 30, 7000), 1.0), (shot("Mosin Nagant/M_21P.wav", 1.034, 0.42, 1.8, 50, 6000), 0.9), (boom(1.1, 150, 46, 6), 0.45), (crack(0.5, 13), 0.6), (roar / np.abs(roar).max(), 0.6), (bit("metal/metal_slam_01.ogg", 0.7, 0.4, 200, 4000), 0.3)), 1.0) * 1.9) * 0.92, 5)
save("blast", np.tanh(hit(mix((bit("things/explosion.ogg", 0.85, 1.8, 40, 6000), 1.0), (boom(0.9, 120, 48, 7), 0.35), (crack(0.6, 9, 300, 5000), 0.9), (bit("metal/wood_breaking_01.ogg", 0.7, 0.6, 150, 5000), 0.7, 0.03)), 1.0) * 1.6) * 0.88, 5)
# The hatch: a slab of ship's steel that is struck, slams and rattles in its claws
for i, r in ((1, 0.62), (2, 0.70)):
    save("door_%d" % i, hit(mix((bit("metal/metal_hit_0%d.ogg" % (i + 1), r, 1.4, 90, 5200), 0.9), (bit("things/gong_0%d.ogg" % i, 0.9, 1.4, 140, 3800) * fall(1.4, 3)[: len(bit("things/gong_0%d.ogg" % i, 0.9, 1.4, 140, 3800))], 0.55), (boom(0.35, 150, 70, 14), 0.6)), 0.8))
save("slam", hit(mix((bit("metal/metal_slam_01.ogg", 0.62, 0.9, 110, 4800), 1.0), (bit("metal/metal_hit_03.ogg", 0.7, 0.8, 200, 5000), 0.6), (boom(0.5, 110, 55, 14), 0.4), (band(noise(0.4), 900, 5000) * fall(0.4, 12) / 3, 0.5)), 0.8))
save("rattle", hit(band(taps("metal/metal_hit_0%d.ogg", 0.6, 0.036, 0.62, lambda u: 0.4 + 0.6 * u), 180, 4200), 0.55))
for i in (1, 2):
    save("lid_%d" % i, hit(bit("things/pot_0%d.ogg" % i, 0.9, 1.1, 200, 7000), 0.55))
# Bullets off steel: the tick, then the whine as they go
for i in (1, 2, 3):
    x = t(0.38)
    f = rng.uniform(2300, 3300) * np.exp(-x * rng.uniform(2.0, 3.6))
    whine = np.sin(2 * np.pi * np.cumsum(f, 0) / SR) * np.exp(-x * 11) * np.minimum(1, x * 60)
    save("ping_%d" % i, hit(mix((bit("things/metal_0%d.ogg" % (i + 3), 1.5, 0.2, 700, 9000), 1.0), (whine, 0.35, 0.01)), 0.5))
# Legs on salt, and a claw that shuts
for i in (1, 2):
    save("skitter_%d" % i, hit(band(taps("metal/wood_hit_0%d.ogg", 0.62, 0.030, 2.0, lambda u: 1.0 - 0.6 * u), 500, 7000), 0.45))
    save("snap_%d" % i, hit(mix((bit("metal/wood_hit_0%d.ogg" % (i + 4), 1.35, 0.25, 300, 8000), 1.0), (bit("things/switch_0%d.ogg" % i, 0.8, 0.1, 500, 9000), 0.7, 0.012)), 0.6))
# The pickup: the engine races, the tracks slide
m = read(RAW / "motor.mp3", 1)
x = t(1.0)
at = np.cumsum(0.9 + 1.5 * np.sin(np.pi * np.clip(x, 0, 1)) ** 0.8, 0)[:, 0]
race = np.interp(at, np.arange(len(m)), m[:, 0])[:, None]
save("rev", hit(band(np.tanh(race / np.abs(race).max() * 7), 130, 3600) * np.minimum(1, x * 20) * np.clip((1.0 - x) * 5, 0, 1), 0.7))
save("idle", ring(level(band(np.tanh(speed(m, 0.82)[: int(3.4 * SR)] / np.abs(m).max() * 4), 90, 2200, 1), -25), 3.0))
slide = band(noise(0.8), 350, 3600) * slow(0.8, 40, 0.4) * fall(0.8, 3)
save("slide", hit(mix((slide / np.abs(slide).max(), 1.0), (boom(0.6, 80, 45, 5), 0.5)), 0.65))
# The horn climbs until it finds the note the hatch shakes to, and stays there
x = t(1.05)
steps = np.interp(x, [0, 0.10, 0.16, 0.26, 0.32, 0.42, 0.48, 1.05], [294, 294, 330, 330, 370, 370, 415, 415])
horn = sum(np.sin(2 * np.pi * np.cumsum(steps * r, 0) / SR * k + k) / k ** 0.8 for r in (1.0, 1.26) for k in range(1, 9))
save("horn", hit(np.tanh(band(horn / 5, 260, 3600)) * np.minimum(1, x * 60) * np.clip((1.05 - x) * 14, 0, 1), 0.6))
# Mina mends: a ratchet, then the arc
save("wrench", hit(bit("metal/tools_05.ogg", 1.0, 0.7, 250, 6500), 0.5))
for i in (1, 2):
    x = t(0.16)
    arc = band(noise(0.16), 1800, 9000) * (np.sin(2 * np.pi * 100 * x) > rng.uniform(-0.2, 0.3)) * slow(0.16, 200, 0.1)
    save("weld_%d" % i, hit(arc * np.clip((0.16 - x) * 30, 0, 1), 0.4))
# Orders: a slip of paper, a rubber stamp, a dead switch
for i in (1, 2):
    save("turn_%d" % i, hit(bit("things/paper_0%d.ogg" % (i + 1), 1.5, 0.11, 700, 9000), 0.25))
save("stamp", hit(mix((bit("things/wooden_01.ogg", 0.9, 0.16, 90, 4200), 1.0), (bit("things/paper_01.ogg", 1.2, 0.10, 800, 8000), 0.35)), 0.45))
save("dead", hit(bit("things/switch_02.ogg", 0.7, 0.14, 200, 3000), 0.35))
# The opening. The water truck's horn: two reeds, a little apart, from an old bus
x = t(0.42)
reeds = sum(np.sign(np.sin(2 * np.pi * f * x + 0.4)) * a for f, a in ((233, 1.0), (294, 0.8), (296, 0.5)))
save("honk", hit(np.tanh(band(reeds / 2, 200, 2600)) * np.minimum(1, x * 45) * np.clip((0.42 - x) * 16, 0, 1), 0.6))
# The second one breaks off in the middle
save("honk_cut", hit(np.tanh(band(reeds / 2, 200, 2600)) * np.minimum(1, x * 45) * np.clip((0.17 - x) * 60, 0, 1), 0.6))
# Water into a tin bucket, and thinner out of a hole in the tank
w = read(RAW / "water/loop_water_02.ogg", 1)
tin = sum(band(w, f * 0.94, f * 1.06, 2) * g for f, g in ((520, 1.6), (1240, 1.2), (2150, 0.8)))
save("pour", ring(level(band(w, 220, 6500) + tin, -22), 5.5))
save("leak", ring(level(band(speed(read(RAW / "water/loop_water_01.ogg", 1), 1.25), 900, 7500), -25), 2.2))
for i, n in ((1, "splash_01"), (2, "splash_05")):       # a wheel in the brine
    save("splash_%d" % i, hit(mix((bit("water/%s.ogg" % n, 0.8, 1.2, 120, 6000), 1.0), (boom(0.4, 90, 50, 10), 0.35)), 0.65))
for i in (1, 2, 3):
    save("coin_%d" % i, hit(bit("chain/item_coins_0%d.ogg" % i, 1.0, 0.5, 700, 9000), 0.35))
# What runs under the ground at night: two slow wheels that are not quite in step. The upper tones are for small loudspeakers
x = t(9.0)
low = sum(np.sin(2 * np.pi * f * x) * a for f, a in ((41, 1.0), (43, 0.9), (82, 0.6), (86, 0.5), (123, 0.35), (129, 0.3), (164, 0.18)))
save("hum", ring(level(low * (0.8 + 0.2 * np.sin(2 * np.pi * x / 4.0)) + band(noise(9.0), 60, 300) * 0.25, -20), 8.0))
# A pump that draws sand
for i in (1, 2):
    n = [3, 2][i - 1]
    cough = np.zeros((int(1.1 * SR), 1))
    for k in range(n):
        a = int((0.04 + k * 0.30 + rng.uniform(0, 0.05)) * SR)
        one = mix((boom(0.26, 130, 62, 12), 1.0), (band(noise(0.26), 700, 3600) * fall(0.26, 15) / 3, 0.8), (bit("metal/metal_hit_0%d.ogg" % (k + 1), 0.6, 0.22, 150, 2400), 0.5))
        cough[a:a + len(one)] += one[: len(cough) - a] * (1 - 0.18 * k)
    save("cough_%d" % i, hit(cough, 0.6))
print(len(list(OUT.glob("*.ogg"))), "sounds")
