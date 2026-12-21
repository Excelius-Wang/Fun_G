#!/usr/bin/env python3
"""Native 128 px, 3.2 m material tiles for Oldshore. Albedo modulates the Parts tint.
All drawing, including height, wraps on both axes. No resampling of game assets.
"""
from pathlib import Path
from random import Random

import numpy as np
from PIL import Image

DESKTOP = Path(__file__).resolve().parents[1]
OUT = DESKTOP / "godot/assets/world"
N = 128


class Tile:
    def __init__(self, ramp, seed, base=0):
        self.palette = np.array([list(bytes.fromhex(c)) for c in ramp.split()], dtype=np.uint8)
        self.ink = np.full((N, N), base, np.uint8)
        self.height = np.zeros((N, N), np.float32)
        self.rng = Random(seed)

    def dab(self, x, y, color, height=0, w=1, h=1):
        for j in range(y, y + h):
            for i in range(x, x + w):
                self.ink[j % N, i % N] = color
                self.height[j % N, i % N] = height

    def chips(self, count, colors):
        # Interlocking broken dabs. Keep most of the field quiet for feet and cast shadows.
        r = self.rng
        for _ in range(count):
            x, y = r.randrange(N), r.randrange(N)
            c = r.choice(colors)
            length = r.randint(2, 5)
            self.dab(x, y, c, -.04, length)
            self.dab(x + 1, y + 1, c, -.04, length - 1)
            if r.random() < .35:
                self.dab(x + length + 1, y + 1, c, -.04)

    def fissure(self, x, y, runs, dark, lip):
        for dx, dy in runs:
            steps = max(abs(dx), abs(dy))
            for i in range(steps):
                u, v = x + round(dx*i/steps), y + round(dy*i/steps)
                if i % 4 in (1, 2):
                    self.dab(u, v + 1, lip, .04)
                self.dab(u, v, dark, -.21)
            x, y = x + dx, y + dy

    def images(self):
        # Central differences on the *relief*, so paint and rust don't become embossed.
        h = self.height
        vectors = np.stack((np.roll(h, 1, 1) - np.roll(h, -1, 1),
                            np.roll(h, 1, 0) - np.roll(h, -1, 0),
                            np.ones_like(h)), axis=2)
        vectors /= np.linalg.norm(vectors, axis=2, keepdims=True)
        normal = np.rint((vectors + 1) * 127.5).astype(np.uint8)
        return Image.fromarray(self.palette[self.ink]), Image.fromarray(normal)


def road():
    t = Tile("d6d4d9 c5c5cd cdcbd2 dedbde e5e0de bdbbc5 b3b1bd a69fa9 "
             "8c8795 f3eae0 cbc4be e0d2c1 c1bbc0 96909d", 17)
    r = t.rng
    # Faded wheel-polished islands, then pockets of exposed aggregate.
    for _ in range(32):
        x, y = r.randrange(N), r.randrange(N)
        c = r.choice([1, 2, 2, 3])
        for j in range(r.randint(3, 8)):
            t.dab(x + r.randint(-3, 3), y + j, c, 0, r.randint(7, 16))
    t.chips(320, [1, 2, 3, 4, 5, 10, 12])
    for _ in range(76):
        x, y = r.randrange(N), r.randrange(N)
        for _ in range(r.randint(2, 5)):
            u, v = x + r.randrange(8), y + r.randrange(5)
            t.dab(u, v, r.choice([6, 7, 5]), -.1, r.choice([1, 2]))
            if r.random() < .52:
                t.dab(u, v - 1, r.choice([4, 9, 11]), .09)
    t.fissure(114, 17, [(5, 2), (3, -1), (4, 3), (7, 0), (4, 4), (6, 1), (4, 3)], 8, 4)
    t.fissure(5, 21, [(-1, 4), (2, 3), (-2, 4)], 13, 3)
    t.fissure(54, 90, [(5, -1), (3, -3), (6, 0), (2, 2), (5, -1)], 13, 4)
    return t


def masonry(kind):
    # Shared relief convention: shadowed joint, one warm arris, sunken lower edge.
    w, h, colors, seed = {
        "sidewalk": (32, 16, "827c84 fff4da b4a9a6 d2c9c0 e1d9cf d9d5d5 e4ded6 "
                     "dfd8cc ece7de c0babe f7e7c9 c9b9a8 998f8b a7a0a4", 61),
        "concrete": (64, 32, "918e95 fbf1df bcb5b4 d3ceca e4ded5 dcd9d4 eae5db "
                     "dfdcd8 f0ebe0 c7c4c4 fff1d9 b4a89d 79747c a6a0a0", 43),
        "brick": (16, 8, "817986 f7dbb6 ac9291 bba3a1 c9ada2 dcc2a8 d2b6ab "
                  "e1cbaa ecd4b8 b09a96 f8e3c7 c08d73 8a7475 a98c7e", 24),
    }[kind]
    t = Tile(colors, seed)
    r = t.rng
    for y in range(0, N, h):
        offset = w // 2 if y // h % 2 and kind != "concrete" else 0
        for x in range(offset, N + offset, w):
            face = r.choice([4, 5, 5, 6, 7])
            t.dab(x, y, 0, -.42, w, h)
            t.dab(x + 1, y + 1, 2, -.10, w - 1, h - 1)
            t.dab(x + 1, y + 1, 1, .16, w - 2, h - 2)
            t.dab(x + 2, y + 2, face, 0, w - 3, h - 3)
            for _ in range(w * h // 56):
                u, v = x + r.randint(2, w - 6), y + r.randint(2, h - 3)
                t.dab(u, v, r.choice([3, 8, 9, 11]), -.06, r.randint(2, 4))
                if r.random() < .44:
                    t.dab(u + 1, v + 1, r.choice([3, 8, 10]), .04, 2)
            if r.random() < .68:
                t.dab(x + 1, y + 1, 13, -.18, r.randint(1, 3))
                t.dab(x + 1, y + 2, 2, -.13)
            if kind == "brick":
                t.dab(x + 2, y + h - 2, 3, -.04, r.randint(6, 11))
                if r.random() < .4:
                    t.dab(x + 3, y + 2, 10, .08, r.randint(3, 8))
            elif kind == "concrete":
                for a in [7, w - 8]:
                    for b in [6, h - 7]:
                        t.dab(x + a, y + b, 12, -.36, 2, 2)
                        t.dab(x + a, y + b + 2, 10, .09, 2)
                        t.dab(x + a + 2, y + b + 1, 13, -.10)
                for _ in range(19):
                    u, v = x + r.randint(4, w - 4), y + r.randint(4, h - 4)
                    t.dab(u, v, 13, -.15)
                    t.dab(u, v + 1, 8, .04)
            if kind == "sidewalk" and r.random() < .21:
                side = r.choice([-1, 1])
                runs = [(side * r.randint(1, 4), dy) for dy in (2, 3, -1, 3)]
                t.fissure(x + (2 if side > 0 else w - 2), y + r.randint(2, 5), runs, 12, 8)
    if kind == "concrete":
        t.fissure(90, 1, [(2, 5), (-3, 7), (1, 3), (-4, 4), (-2, 6)], 12, 8)
        t.fissure(89, 13, [(3, 3), (6, 1)], 13, 10)
        t.fissure(2, 77, [(6, 3), (4, -1), (7, 5), (5, 1), (8, 7)], 12, 8)
    return t


def metal():
    t = Tile("828492 a1a4ae bbbec8 d3d6db f1ebdd dad8cf c4c6ca a8a9b4 "
             "797783 eae3cf fff4d6 996458 c18a69 d8ab83 635966 c5beb0", 52)
    r = t.rng
    # 20 cm pitch, with a broader flat between ridges.
    for x in range(N):
        i = x % 8
        t.dab(x, 0, [2, 3, 4, 5, 2, 1, 2, 2][i],
              [0, .15, .41, .39, .21, .02, 0, 0][i], 1, N)
    for x in range(0, N, 32):
        for y in range((x // 32 % 2) * 16, N, 64):
            t.dab(x, y, 8, -.24, 32)
            t.dab(x, y + 1, 9, .19, 32)
            t.dab(x, y + 2, 0, -.09, 1, 62)
            for i in (2, 18):
                if r.random() < .72:
                    t.dab(x + i - 1, y + 5, 13, 0, 3, r.randint(4, 8))
                    t.dab(x + i, y + 5, 12, 0, 1, r.randint(8, 16))
                    t.dab(x + i, y + 5, 11, 0, 1, r.randint(3, 6))
                t.dab(x + i, y + 3, 14, .35, 2, 2)
                t.dab(x + i, y + 3, 10, .56)
            for _ in range(10):
                t.dab(x + r.randrange(2, 31), y + r.randrange(10, 56),
                      r.choice([3, 5, 7, 13, 15]), 0, 1, r.randrange(2, 7))
    return t


def wood():
    t = Tile("726372 f0dbb3 99837c b0998e d6bd9d cab29c e0c6a6 c5a999 "
             "b59a83 eed5ae 897370 f5e3bc e1cdb4 a98471", 38)
    r = t.rng
    for y in range(0, N, 8):
        offset = r.randrange(6, 60)
        for x in [offset, offset + 64]:
            t.dab(x, y, 0, -.38, 64, 8)
            t.dab(x + 1, y + 1, 1, .1, 63)
            t.dab(x + 1, y + 2, r.randrange(4, 8), 0, 63, 5)
            t.dab(x + 1, y + 7, 2, -.13, 63)
            for _ in range(9):
                u, v = x + r.randrange(3, 48), y + r.randrange(2, 6)
                length = r.randrange(3, 13)
                c = r.choice([3, 8, 9, 12, 13])
                t.dab(u, v, c, -.05, length)
                t.dab(u + length, v + 1, c, -.05, 3)
            for u in (x + 3, x + 61):
                t.dab(u, y + 3, 10, -.2)
                t.dab(u, y + 4, 11, .02)
            if r.random() < .48:
                u = x + r.randrange(12, 46)
                t.dab(u - 2, y + 3, 8, 0, 9)
                t.dab(u, y + 4, 10, -.12, 5)
                t.dab(u - 1, y + 5, 9, .03, 7)
    return t


def main():
    qa = DESKTOP / "build/recess"
    qa.mkdir(parents=True, exist_ok=True)
    OUT.mkdir(parents=True, exist_ok=True)
    sheet = Image.new("RGB", (N * 3, N * 2))
    tiles = dict(road=road(), sidewalk=masonry("sidewalk"), concrete=masonry("concrete"),
                 wood=wood(), metal=metal(), brick=masonry("brick"))
    for i, (name, tile) in enumerate(tiles.items()):
        img, normal = tile.images()
        img.save(OUT / f"arch_{name}.png")
        normal.save(OUT / f"arch_{name}_normal.png")
        sheet.paste(img, (i % 3 * N, i // 3 * N))
        a = np.asarray(img, dtype=float)
        delta = np.abs(np.diff(a, axis=1)).mean(axis=2)
        print(f"{name:10} colors={len(img.getcolors())} eq_h={(delta == 0).mean():.2f} "
              f"p95 horizontal mean RGB delta={np.percentile(delta, 95):.1f}")
    sheet.resize((N * 9, N * 6), Image.Resampling.NEAREST).save(qa / "materials.png")


if __name__ == "__main__":
    main()
