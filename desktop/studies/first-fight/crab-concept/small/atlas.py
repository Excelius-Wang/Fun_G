#!/usr/bin/env python3
"""python3 -I atlas.py [folder to write to]: two drawings become the three small crabs the game loads.
crab.png    six pictures of one crab: stand, ready, bite / hit, flee_1, flee_2. The slot on its back is magenta where a thing goes in
things.png  the lid, the ring and the plank, seen from the front
lamp.png    the emergency lamp of the water truck, for the crab in the opening
Written: battle/art/small_crab.png (a row for each thing: stand, blink, ready, bite. Last row: hit, flee_1, flee_2),
battle/art/small_crab_<thing>.png (the thing alone, for when it flies), tools/ui-kit/art/crab_<thing>.png (faces for the order of turns)
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE.parent / "drawn"))
from blobs import blobs

DESKTOP = HERE.parents[3]
W, H, K, GROUND = 240, 200, 3, 180
THINGS = ["lid", "ring", "plank", "lamp"]
DARK, SHADE = (43, 15, 30), (38, 34, 78)
# Where the thing stands in the slot: pixels to the right of the middle of the slot, and down from its upper edge to the foot of the thing
LID, LID_LIT = (158, 54, 42), (210, 80, 46)
FACE = (109, 88)      # the corner of the face for the order of turns, 44 pixels wide
SEAT = {"stand": (-2, 16), "ready": (-2, 15), "bite": (-2, 16)}
ASIDE = {"plank": -6}      # the plank is wide and would push into the eyes


def cells(path, cols, w, h, top=0, least=24):
    "One pixel for every block, the flat ground taken away. top: how many pixels lie above the first row of cells."
    a = np.asarray(Image.open(path).convert("RGB")).astype(int)
    blocks = a[:a.shape[0] // K * K, :a.shape[1] // K * K].reshape(a.shape[0] // K, K, a.shape[1] // K, K, 3)
    print(path.name, a.shape[1::-1], "broken blocks %.4f" % ((blocks.max((1, 3)) - blocks.min((1, 3))).max(2) > 10).mean())
    a = a[K // 2::K, K // 2::K]
    lab, n = blobs(np.abs(a - a[2, 2]).max(2) < 10)
    solid = np.ones(a.shape[:2], bool)
    for k in range(1, len(n)):
        if n[k] >= 4:
            solid &= lab != k
    lab, n = blobs(solid)
    n[0] = 0
    solid &= n[lab] >= least
    im = np.dstack([a, solid * 255]).astype(np.uint8)
    im[~solid] = 0
    im = im[top:]
    return [im[y * h:(y + 1) * h, x * w:(x + 1) * w].copy() for y in range(im.shape[0] // h) for x in range(cols)]


def slot(a):
    r, g, b = (a[..., i].astype(int) for i in range(3))
    return (a[..., 3] > 0) & (r > 150) & (b > 150) & (g < 110)


def carrying(a, thing, seat, aside=0):
    "The thing stands in the slot, behind the near rim and the hind legs."
    hole = slot(a)
    ys, xs = np.where(hole)
    out = a.copy()
    out[hole] = (*DARK, 255)
    h, w = thing.shape[:2]
    x0 = (xs.min() + xs.max()) // 2 - w // 2 + seat[0] + aside
    y0 = ys.min() + seat[1] - h
    free = hole | (a[..., 3] == 0)
    strap = (a[..., 3] > 0) & (a[..., 2].astype(int) > a[..., 0].astype(int) + 8) & ~hole
    for x in range(W):      # the far rim is behind the thing, the iron straps on it are not
        if hole[:, x].any():
            y = top = int(np.where(hole[:, x])[0].min())
            while a[y - 1, x, 3]:
                y -= 1
            if top - y < 12 and not strap[y:top, max(0, x - 1):x + 2].any():
                free[y:top, x] = True
    for y, x in zip(*np.where(thing[..., 3] > 0)):
        v, u = y + y0, x + x0
        if 0 <= v < H and 0 <= u < W and free[v, u] and (hole[v, u] or v < ys.max()):
            out[v, u] = thing[y, x]
    return out


def blink(a):
    "Both eyes shut: the lids are the colour of the shell, a dark line where they meet."
    a = a.copy()
    r, g, b = (a[..., i].astype(int) for i in range(3))
    amber = (a[..., 3] > 0) & (r > 180) & (g > 95) & (abs(g - r * 0.62) < 26) & (b < 75)
    lab, n = blobs(amber)
    n[0] = 0
    for k in np.argsort(n)[::-1][:2]:
        ys, xs = np.where(lab == k)
        cx, cy, rx, ry = (xs.min() + xs.max()) / 2, (ys.min() + ys.max()) / 2, (xs.max() - xs.min()) / 2 + 0.6, (ys.max() - ys.min()) / 2 + 0.6
        print("eye", k, n[k], cx, cy, rx, ry)
        yy, xx = np.mgrid[0:H, 0:W]
        eye = ((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2 <= 1.0
        a[eye] = (*LID, 255)
        a[eye & (yy < cy - ry * 0.35)] = (*LID_LIT, 255)
        a[eye & (abs(yy - cy - 1.5 - ((xx - cx) / rx) ** 2 * -2.0) < 0.6)] = (*DARK, 255)
    return a


def stand(a, until=W):
    "Under every foot on the ground lies a small shade. until: the claws begin there, they do not stand."
    on = a[..., 3] > 0
    low = [int(np.where(on[:, x])[0].max()) if on[:, x].any() else -1 for x in range(W)]
    done = -99
    for x in range(3, min(until, W - 3)):
        if low[x] < GROUND - 9 or low[x] != max(low[max(0, x - 6):x + 7]) or x - done < 9:
            continue
        done = x
        for v, left, right in ((-1, 3, 1), (0, 6, 2), (1, 4, 1)):
            for u in range(x - left, x + right + 1):
                if 0 <= u < W and not on[low[x] + v, u]:
                    a[low[x] + v, u] = (*SHADE, 255)


def trim(a):
    ys, xs = np.where(a[..., 3] > 0)
    return a[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def main():
    out = Path(sys.argv[1]) if len(sys.argv) > 1 else None
    art = out or DESKTOP / "godot/battle/art"
    kit = out or DESKTOP / "tools/ui-kit/art"
    six = dict(zip(["stand", "ready", "bite", "hit", "flee_1", "flee_2"], cells(HERE / "crab.png", 3, W, H, 100)))
    things = dict(zip(THINGS, map(trim, cells(HERE / "things.png", 3, 120, 120) + cells(HERE / "lamp.png", 1, 120, 120))))
    six["blink"] = blink(six["stand"])
    whole = Image.new("RGBA", (W * 4, H * (len(THINGS) + 1)))
    for row, thing in enumerate(THINGS):
        for col, name in enumerate(("stand", "blink", "ready", "bite")):
            a = carrying(six[name], things[thing], SEAT[name if name != "blink" else "stand"], ASIDE.get(thing, 0))
            if name != "bite":
                stand(a, 139)
            whole.paste(Image.fromarray(a), (col * W, row * H))
            if name == "stand":
                x, y = FACE
                Image.fromarray(a[y:y + 44, x:x + 44]).save(kit / ("crab_%s.png" % thing))
        Image.fromarray(things[thing]).save(art / ("small_crab_%s.png" % thing))
    for col, name in enumerate(("hit", "flee_1", "flee_2")):
        a = six[name]
        if name != "hit":
            stand(a)
        whole.paste(Image.fromarray(a), (col * W, len(THINGS) * H))
    whole.save(art / "small_crab.png", optimize=True)


if __name__ == "__main__":
    main()
