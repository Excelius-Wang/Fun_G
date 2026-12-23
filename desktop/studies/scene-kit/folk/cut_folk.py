"""Cuts the approved single pictures of the townsfolk into a few pieces and moves the pieces, so they can work and walk.
No new drawing: every pixel comes from godot/assets/world/npc_*.png. Usage: python3 cut_folk.py [folder]
Writes *.png and folk.json into the game, or into the folder given."""
import json
import os
import sys
import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
SRC = os.path.join(HERE, "../../../godot/assets/world")
OUT = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "../../../godot/world/scenic/folk")
SCALE = 0.85          # 57 screen pixels to a metre, the same height as Cal and Mack
PAD = 14
book = {}


def load(name):
    a = np.array(Image.open(f"{SRC}/npc_{name}.png").convert("RGBA")).astype(float)
    # A little deeper and stronger, to stand next to Cal and Mack
    c = (a[..., :3] / 255) ** 1.16 * 255
    a[..., :3] = np.clip(c.mean(2, keepdims=True) + (c - c.mean(2, keepdims=True)) * 1.22, 0, 255)
    a[a[..., 3] < 128] = 0
    a[a[..., 3] >= 128, 3] = 255
    return np.pad(a, ((PAD, 0), (PAD, PAD), (0, 0)))


def warp(a, fx, fy=None):
    """Moves pixels by whole steps. fx and fy take (x, y) of the picture before padding and give the shift."""
    h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w]
    x, y = xx - PAD, yy - PAD
    dx = np.rint(fx(x, y) * np.ones((h, w))).astype(int)
    dy = np.rint(fy(x, y) * np.ones((h, w))).astype(int) if fy else np.zeros((h, w), int)
    sx, sy = np.clip(xx - dx, 0, w - 1), np.clip(yy - dy, 0, h - 1)
    return a[sy, sx]


def piece(a, box):
    x0, y0, x1, y1 = box
    o = np.zeros_like(a)
    s = np.s_[y0 + PAD:y1 + PAD, x0 + PAD:x1 + PAD]
    o[s] = a[s]
    return o


def without(a, box):
    return a - piece(a, box)


def move(a, dx, dy=0):
    return np.roll(a, (int(round(dy)), int(round(dx))), (0, 1))


def turn(a, deg, x, y):
    im = Image.fromarray(a.astype(np.uint8))
    return np.array(im.rotate(deg, Image.NEAREST, center=(x + PAD, y + PAD))).astype(float)


def over(*layers):
    o = np.zeros_like(layers[0])
    for l in layers:
        o = np.where(l[..., 3:] > 0, l, o)
    return o


def breathe(a, waist, d=1):
    """Chest and head sink a pixel, feet stay."""
    up = a.copy()
    cut = waist + PAD
    up[d:cut] = a[:cut - d]
    up[:d] = 0
    return up


ramp = lambda v, a, b: np.clip((v - a) / (b - a), 0, 1)


def save(name, frames, anims, foot):
    """One row of frames, shrunk with their edges kept hard and their colours kept to the original's."""
    first = frames[0]
    h, w = first.shape[:2]
    W, H = round(w * SCALE), round(h * SCALE)
    ink = Image.fromarray(np.vstack([f[f[..., 3] > 0][:, :3] for f in frames])[None].astype(np.uint8))
    pal = ink.quantize(56, method=Image.Quantize.MEDIANCUT)
    out = Image.new("RGBA", (W * len(frames), H))
    for i, f in enumerate(frames):
        im = Image.fromarray(f.astype(np.uint8)).convert("RGBa").resize((W, H), Image.LANCZOS).convert("RGBA")
        rgb = np.array(im.convert("RGB").quantize(palette=pal, dither=Image.Dither.NONE).convert("RGB"))
        alpha = (np.array(im)[..., 3] > 118) * 255
        out.paste(Image.fromarray(np.dstack([rgb, alpha]).astype(np.uint8), "RGBA"), (W * i, 0))
    out.save(os.path.join(OUT, name + ".png"), optimize=True)
    book[name] = {"w": W, "h": H, "n": len(frames), "foot": round((foot + PAD) * SCALE, 1), "anims": anims}


# Clara: basin on her hip. Skirt hides the knees, so two boots and a swinging hem are enough for a walk.
a = load("clara")
stand = [a, breathe(a, 58), breathe(a, 58), a]
body = without(a, (0, 101, 58, 123))
boot = piece(a, (38, 97, 58, 123))
far = boot.copy()
far[..., :3] *= 0.72
walk = []
for i in range(8):
    p = 2 * np.pi * i / 8
    legs = []
    for leg, q in ((far, p + np.pi), (boot, p)):
        legs.append(move(leg, -9 + 8 * np.cos(q), -4 * max(0.0, np.sin(-q)) + 1))
    bob = -1 if i % 4 in (1, 2) else 0
    b = warp(body, lambda x, y: 2.4 * np.sin(p - 0.9) * ramp(y, 74, 101))
    b = warp(b, lambda x, y: 0 * x, lambda x, y: np.where((x < 34) & (y > 48) & (y < 76), (1 if i % 4 in (2, 3) else 0), 0))
    walk.append(move(over(*legs, b), 0, bob))
save("clara", stand + walk, {"stand": [0, 1, 2, 3], "walk": list(range(4, 12))}, 120)

# Burt: draws spilt salt together with his rake.
a = load("burt")
frames = [a, breathe(a, 70)]
for dx, dy in ((-3, -2), (-6, -2), (-7, 0), (-5, 0), (-2, 0), (1, 0), (3, 0)):
    fall = lambda x, y: np.where(y > 98, 1 - ramp(x, 19, 23), 1 - ramp(x, 13, 27)) * (y > 29)
    f = warp(a, lambda x, y: dx * fall(x, y), lambda x, y: dy * (fall(x, y) > 0.9))
    lean = 1 if dx > -1 else 0
    f = warp(f, lambda x, y: lean * (y < 66) * (x > 26))
    frames.append(f)
save("burt", frames, {"stand": [0, 0, 1, 1], "rake": [2, 3, 4, 4, 5, 6, 7, 8, 8]}, 122)

# Garrick: taps the bar on his shoulder while he makes up his mind.
a = load("garrick")
def bar(q):
    f = warp(a, lambda x, y: 0 * x, lambda x, y: np.where((x < 24) & (y < 21), -q, np.where((x > 49) & (y > 18) & (y < 52), np.rint(q * 0.7), 0)))
    return f
save("garrick", [a, breathe(a, 62), bar(2), bar(4)], {"stand": [0, 0, 1, 1], "tap": [0, 2, 3, 2, 0, 0, 2, 3, 2, 0, 0, 1, 1, 1, 0, 0, 0, 1, 1, 1]}, 117)

# Toby: crouch, jump with his arms up, land.
a = load("toby")
def squat(d):
    f = warp(a, lambda x, y: 0 * x, lambda x, y: np.where(y < 53, d, np.rint(d * (1 - ramp(y, 53, 70)))))
    return f
arms = lambda q: warp(a, lambda x, y: 0 * x, lambda x, y: np.where(y < 54, -q * np.where(x < 19, ramp(18 - x, 0, 12), ramp(x, 38, 46)), 0))
save("toby", [a, breathe(a, 52), squat(3), squat(6), arms(5), arms(9)], {"stand": [0, 0, 1, 1], "jump": [2, 3, 4, 5, 5, 4, 2, 0]}, 76)

# Rusty: tail, one ear, a look round.
a = load("rusty")
tail, rest = piece(a, (0, 8, 11, 25)), without(a, (0, 8, 10, 25))
wag = [over(turn(tail, d, 10, 24), rest) for d in (0, 16, 30, 16, 0, -14)]
head = lambda f: over(without(f, (29, 0, 54, 24)), move(piece(f, (29, 0, 54, 24)), 0, 1))
save("rusty", wag + [head(wag[0]), head(wag[2])], {"stand": [0, 0, 6, 6], "wag": [0, 1, 2, 3, 4, 5], "beg": [6, 1, 7, 3, 6, 5]}, 54)

json.dump(book, open(os.path.join(OUT, "folk.json"), "w"), indent=1)
print({k: (v["w"], v["h"], v["n"]) for k, v in book.items()})
