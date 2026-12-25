#!/usr/bin/env python3
"""python3 -I atlas.py [folder to write to]: the sixteen drawings of the big crab become what the game loads.
battle/art/big_crab.png       every picture on one sheet, 5 to a row, in the order big_crab.gd names them
battle/art/big_crab_door.png  the door alone, for when it flies and lies about
tools/ui-kit/art/crab_door.png its face for the order of turns
"""
import os, sys
from collections import Counter
from concurrent.futures import ProcessPoolExecutor
from pathlib import Path
import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
DESKTOP = HERE.parents[3]
W, H = 640, 540
# name: drawing, near which columns a foot stands on the ground, how many edges of door and claw rest on it
STANDS = {"carry": ("carry", [55, 105, 125, 395], 0), "reach": ("reach", [55, 105, 125, 395], 0), "pull": ("pull", [55, 105, 125, 397], 0), "over": ("over", [55, 107, 125, 397], 0),
          "swing": ("swing", [55, 105, 125, 384], 0), **{n: ("hide", [55, 105, 125, 477], 1) for n in ("hide", "lid", "wink", "aside", "peek", "alone")}, "land": ("land", [55, 105, 125], 2),
          "flinch": ("flinch", [54, 105, 124, 298, 477], 0), "jolt": ("jolt", [54, 105, 124], 0), "torn": ("torn", [], 0), "bare": ("bare", [55, 105, 125, 372], 0),
          "flee_1": ("flee_1", [142, 423], 0), "flee_2": ("flee_2", [92, 123], 0), "run_1": ("run_1", [54, 99], 0), "run_2": ("run_2", [113, 492], 0),
          "strike": ("strike", [10, 59, 100, 298, 326, 341, 372, 424, 439], 0)}
DARK, LINE, LID, LID_LIT, AMBER, AMBER_DIM, GLINT = (43, 15, 30), (66, 27, 38), (158, 54, 42), (210, 80, 46), (234, 148, 46), (191, 106, 37), (255, 221, 152)
SHADE = (38, 34, 78)
yy, xx = np.mgrid[0:H, 0:W]
PORT = (358.0, 384.5, 20.6)      # the hole of the porthole while the door stands on the ground: middle and radius


def load(name):
    return np.asarray(Image.open(HERE / "poses" / (name + ".png")).convert("RGBA")).copy()


def acting(name, a):
    "What the eyes do behind the door."
    cx, cy, r = PORT
    c = a[..., :3].astype(int)
    a[((xx - 358) ** 2 + (yy - 384) ** 2 < 27 ** 2) & (c[..., 2] > c[..., 0])] = (*DARK, 255)      # bits of glass
    hole = (xx - cx) ** 2 + (yy - cy) ** 2 < r * r

    def put(mask, colour):
        a[mask & hole] = (*colour, 255)

    if name in ("lid", "wink", "aside"):
        px, py, lid = {"lid": (369.0, 386.0, .52), "wink": (369.0, 386.0, .86), "aside": (349.0, 387.0, .20)}[name]
        put(hole, AMBER)
        put((xx - cx) * .8 - (yy - cy) * .5 < -13, AMBER_DIM)
        put(((xx - cx) ** 2 + (yy - cy) ** 2 > (r - 1.6) ** 2) & (yy > cy), AMBER_DIM)
        put(((xx - px) / 7.4) ** 2 + ((yy - py) / 9.6) ** 2 < 1, DARK)
        put((xx >= round(px) - 1) & (xx < round(px) + 3) & (yy >= round(py) - 6) & (yy < round(py) - 4), GLINT)
        edge = cy - r + 2 * r * lid + (xx - cx) * .32
        put(yy < edge, LID)
        put((yy < edge - 5) & (yy > edge - 9) & (np.abs(xx - cx + 3) < 11), LID_LIT)
        put((yy < edge) & (yy >= edge - 2), LINE)
    if name in ("peek", "alone"):      # the tiny eye sinks behind the upper rim of the door
        down = {"peek": 11, "alone": 27}[name]
        box = (slice(300, 327), slice(374, 404))
        old = a[box].copy()
        a[box] = 0
        if down < 27:
            a[box][down:] = old[:27 - down]


def fringe(a):
    "Edge pixels that are neither a colour of the crab nor of the door take the colour next to them."
    on = a[..., 3] > 0
    c = a[..., :3].astype(int)
    for y, x in zip(*np.where(on)):
        near = [(y + v, x + u) for v in (-1, 0, 1) for u in (-1, 0, 1) if (v or u) and 0 <= y + v < H and 0 <= x + u < W]
        if all(on[p] for p in near):
            continue
        inside = [tuple(c[p]) for p in near if on[p]]
        if not inside:
            a[y, x, 3] = 0
        elif c[y, x][1] >= c[y, x][0] - 12 and not any(max(abs(c[y, x] - np.array(q))) < 14 for q in inside):
            a[y, x, :3] = Counter(inside).most_common(1)[0][0]


def stand(a, feet, edges):
    "Under every foot lies a small shade, and under door and claw."
    on = a[..., 3] > 0
    low = [int(np.where(on[:, x])[0].max()) if on[:, x].any() else -1 for x in range(W)]

    def dot(x, y, colour):
        if 0 <= x < W and 0 <= y < H and not on[y, x]:
            a[y, x] = (*colour, 255)

    for near in feet:
        x = max(range(max(0, near - 10), min(W, near + 11)), key=lambda q: (low[q], -abs(q - near)))
        y = low[x]
        for v, left, right in ((-2, 5, 1), (-1, 9, 2), (0, 13, 4), (1, 11, 3), (2, 6, 1)):      # trails off to the left, away from the sun
            for u in range(-left, right + 1):
                dot(x + u, y + v, SHADE)
    for x0, x1, y0 in ((276, 424, 503), (462, 518, 503))[:edges]:
        for v, less in ((0, 0), (1, 3), (2, 9), (3, 22)):
            for x in range(x0 - 10 + less, x1 - less):
                if a[y0 + v, x, 3] == 0:
                    a[y0 + v, x] = (*SHADE, 255)


def picture(name):
    drawing, feet, edges = STANDS[name]
    a = load(drawing)
    if drawing == "hide":
        acting(name, a)
    fringe(a)
    stand(a, feet, edges)
    return a


def door():
    "Cut out of the picture in which it stands on the ground, the porthole open, the finger that holds it painted out."
    d = load("hide")[327:504, 290:418].copy()
    d[80:97, :34] = d[97:114, :34]
    d[62:114, :10] = d[58, 4]
    h, w = d.shape[:2]
    y, x = np.mgrid[0:h, 0:w]
    d[(x + 290 - 358) ** 2 + (y + 327 - 384.5) ** 2 < 20.6 ** 2] = 0
    d = d[:, 9:]      # without its side: the slab in the scene has a thickness of its own
    w -= 9
    y, x = np.mgrid[0:h, 0:w]
    r = np.hypot(x - np.clip(x, 15, w - 16), y - np.clip(y, 15, h - 16))
    d[r > 15.4] = 0
    d[(r <= 15.4) & (r > 14.3) & (d[..., 3] > 0)] = (*DARK, 255)
    return d


def main():
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else None
    art = out or DESKTOP / "godot/battle/art"
    sheet = Image.new("RGBA", (W * 5, H * 5))
    with ProcessPoolExecutor(8) as pool:
        for n, a in enumerate(pool.map(picture, STANDS)):
            sheet.paste(Image.fromarray(a), (n % 5 * W, n // 5 * H))
    sheet.save(art / "big_crab.png", optimize=True)
    Image.fromarray(door()).save(art / "big_crab_door.png")
    Image.fromarray(load("hide")[298:408, 306:416]).save((out or DESKTOP / "tools/ui-kit/art") / "crab_door.png")


if __name__ == "__main__":
    main()
