#!/usr/bin/env python3
"""All pictures of the interface, in the pixels of its letters. One of them is two of the scene's, a screen is 704 by 396.
Paper carries words, dark plates carry names, keys and the choice, a lamp stands by what is chosen, enamel names the place.
Usage: pixels.py [folder]"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter
import things

ROOT = Path(__file__).resolve().parents[2]
OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else ROOT / "godot/assets/ui/kit"
BUSTS = ROOT / "godot/assets/actors"
# outline, light edge, face, printed line, dark edge
PAPER = ((43, 27, 28), (255, 246, 216), (238, 221, 181), (212, 182, 134), (206, 176, 128))
WORN = ((43, 27, 28), (222, 198, 158), (201, 174, 132), (178, 148, 106), (170, 138, 98))
DARK = ((14, 12, 20), (92, 68, 70), (46, 35, 46), (70, 54, 62), (32, 25, 36))
LIT = ((14, 12, 20), (198, 126, 66), (56, 39, 45), (70, 54, 62), (36, 26, 35))
ENAMEL = ((14, 20, 26), (74, 128, 122), (31, 74, 78), (222, 200, 156), (20, 48, 54))
CAP = ((28, 20, 26), (255, 248, 224), (228, 210, 172), (190, 160, 118), (150, 116, 84))
RUST = ((150, 74, 38), (104, 48, 30), (60, 32, 28))
BRASS = (214, 150, 78)
SHADOW = 2
FACE = 48          # a portrait, frame included
# Middle of the face and how much of the picture to show, in the 660 x 720 of the busts
HEADS = {"cal": ("cal/busts/cal_bust_%s.png", ("neutral", "happy", "serious"), 432, 150, 186),
         "mina": ("mina/busts/mina_bust_%s.png", ("neutral", "happy", "surprised"), 316, 182, 236),
         "garage": ("mack/busts/mack_bust_%s.png", ("focused_nod", "hearty_laugh"), 326, 170, 246),
         "stall": ("nora/busts/nora_bust_%s.png", ("warm_smile", "cheerful_laugh"), 328, 226, 240),
         "station": ("finn/busts/finn_bust_%s.png", ("steady_talk", "relieved_smile"), 328, 180, 246)}
LAMP = """
....kkkk....
...k....k...
...kbbbbk...
..kbbbdddk..
..kkkkkkkk..
.kyywwyyyok.
.kywwwwyyok.
.kywwwwyyok.
.kywwwwyyok.
.kyywwyyyok.
..kyyyyook..
..kkkkkkkk..
.kbbbbddddk.
.kkkkkkkkkk."""
INKS = {"k": (30, 20, 24), "b": (196, 118, 54), "d": (120, 66, 42), "y": (255, 186, 60), "w": (255, 240, 170), "o": (226, 120, 36)}


def depth(inside):
    "How many steps each pixel is from the outside, 1 on the outline."
    d = np.zeros(inside.shape, int)
    while inside.any():
        d += inside
        p = np.pad(inside, 1)
        inside = inside & p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:]
    return d


def shape(h, w, cut, torn=False):
    y, x = np.mgrid[0:h, 0:w]
    inside = np.minimum(np.minimum(x + y, w - 1 - x + y), np.minimum(x + h - 1 - y, w - 1 - x + h - 1 - y)) >= cut
    if torn:   # teeth down both sides, four pixels each, so the middle can repeat
        bite = np.array([0, 1, 2, 1])[(y - 4) % 4] * ((y >= 4) & (y < h - 4))
        inside &= (x >= bite) & (x <= w - 1 - bite)
    return depth(inside)


def sheet(w, h, tones, cut=2, torn=False, line=False):
    d = shape(h, w, cut, torn)
    y, x = np.mgrid[0:h, 0:w]
    im = np.zeros((h, w, 4), np.uint8)
    im[..., :3] = tones[2]
    if line:
        im[((y == 3) | (y == h - 4)) & (x > 5) & (x < w - 6), :3] = tones[3]
    im[(d == 2) & (y < h - 2), :3] = tones[1]
    im[(d == 2) & ((y == h - 2) | (x > w / 2) & (y > 1)), :3] = tones[4]
    im[d == 1, :3] = tones[0]
    im[d > 0, 3] = 255
    return im


def dropped(im):
    "The same with a step of shadow below it."
    h, w = im.shape[:2]
    out = np.zeros((h + SHADOW, w, 4), np.uint8)
    out[SHADOW:][im[..., 3] > 0] = (14, 12, 20, 96)
    out[:h][im[..., 3] > 0] = im[im[..., 3] > 0]
    return out


def tail(tones):
    "Points down to whoever speaks. Its first two rows cover the edge of the paper above."
    w, h = 13, 9
    im = np.zeros((h, w, 4), np.uint8)
    for y in range(h):
        a = max(0, y - 2)
        b = w - 1 - a
        if a > b:
            break
        im[y, a:b + 1] = (*tones[2], 255)
        im[y, a] = im[y, b] = (*(tones[2] if y == 0 else tones[0]), 255)
        if y > 1 and b - a > 3:
            im[y, b - 1] = (*tones[4], 255)
    return im


def lamp():
    rows = LAMP.strip("\n").split("\n")
    im = np.zeros((len(rows), len(rows[0]), 4), np.uint8)
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c in INKS:
                im[y, x] = (*INKS[c], 255)
    return im


def behind(n, far=(38, 34, 54), near=(134, 82, 72)):
    "What stands behind a head: light from below, in three steps."
    y, x = np.mgrid[0:n, 0:n]
    glow = np.round(np.clip(1.15 - np.hypot(x - n * .5, y - n * .62) / (n * .75), 0, 1) * 3)[..., None] / 3
    return Image.fromarray((np.array(far) * (1 - glow) + np.array(near) * glow).astype(np.uint8)).convert("RGBA")


def portrait(path, cx, cy, span, frame=FACE):
    im = Image.open(BUSTS / path).convert("RGBA").transpose(Image.FLIP_LEFT_RIGHT)
    cx = im.width - cx
    n = frame - 4
    ground = behind(n)
    small = im.crop((cx - span // 2, cy - span // 2, cx + span // 2, cy + span // 2)).convert("RGBa")
    a = np.array(small.resize((n * 2, n * 2), Image.LANCZOS).resize((n, n), Image.BOX).convert("RGBA"))
    a[..., 3] = np.where(a[..., 3] > 130, 255, 0)
    ground.alpha_composite(Image.fromarray(a))
    face = ImageEnhance.Color(ImageEnhance.Contrast(ground.convert("RGB")).enhance(1.18)).enhance(1.1)
    face = face.filter(ImageFilter.UnsharpMask(0.6, 110, 2)).quantize(18, Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    out = sheet(frame, frame, DARK, cut=1)
    out[2:-2, 2:-2, :3] = np.array(face.convert("RGB"))
    return out


def driver(i, frame=FACE, sheet_of="faces"):
    "People of the opening, drawn pixel by pixel in studies/opening/art/source: the two from the water truck, and the neighbours."
    n = frame - 4
    a = np.array(Image.open(ROOT / "studies/opening/art/source" / (sheet_of + ".png")).convert("RGB"))[5::10, 5::10][2:46, i * 48 + 2:i * 48 + 46]
    out = sheet(frame, frame, DARK, cut=1)
    there = np.abs(a.astype(int) - 228).max(axis=2) > 10
    out[2:-2, 2:-2, :3] = np.where(there[..., None], a, np.array(behind(n).convert("RGB")))
    return out


def cut(path, left, top, right, bottom, high):
    "A band out of a portrait for the moment before a big shot, cut out and without a ground."
    im = Image.open(BUSTS / path).convert("RGBA").crop((left, top, right, bottom)).transpose(Image.FLIP_LEFT_RIGHT).convert("RGBa")
    w = round((right - left) * high / (bottom - top))
    a = np.array(im.resize((w * 2, high * 2), Image.LANCZOS).resize((w, high), Image.BOX).convert("RGBA"))
    solid = a[..., 3] > 130
    face = Image.fromarray(a[..., :3])
    face = ImageEnhance.Color(ImageEnhance.Contrast(face).enhance(1.22)).enhance(1.15)
    face = face.filter(ImageFilter.UnsharpMask(0.7, 120, 2)).quantize(28, Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE)
    return np.dstack([np.array(face.convert("RGB")), np.where(solid, 255, 0)]).astype(np.uint8)


def crab(what, frame=FACE):
    "A crab's face, cut out of its drawing by the atlas.py beside that drawing in studies/first-fight/crab-concept."
    n = frame - 4
    im = Image.open(Path(__file__).parent / ("art/crab_%s.png" % what)).convert("RGBA")
    if im.width != n:
        im = im.convert("RGBa").resize((n, n), Image.BOX).convert("RGBA")
        hard = im.filter(ImageFilter.UnsharpMask(0.6, 90, 0))
        hard.putalpha(im.getchannel("A").point(lambda v: 255 if v > 110 else 0))
        im = hard
    ground = behind(n, (34, 48, 62), (92, 118, 128))
    ground.alpha_composite(im)
    out = sheet(frame, frame, DARK, cut=1)
    out[2:-2, 2:-2, :3] = np.array(ground.convert("RGB"))
    return out


def drawn(rows, ink):
    rows = rows.strip("\n").split("\n")
    im = np.zeros((len(rows), max(map(len, rows)), 4), np.uint8)
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c in ink:
                im[y, x] = (*ink[c], 255)
    return im


ROUND = """
...kkk...
..krrok..
..krrok..
.krrrook.
.krrrook.
.krrrook.
.kccccck.
.kbybbdk.
.kbybbdk.
.kbybbdk.
.kbybbdk.
.kbybbdk.
.kbybbdk.
.kbybbdk.
.kdddddk.
.kbybbdk.
..kkkkk.."""


def shell(full):
    ink = {"k": (24, 17, 22), "r": (190, 84, 48), "o": (138, 52, 38), "c": (240, 216, 166), "b": (222, 164, 76), "y": (255, 226, 146), "d": (150, 96, 48)}
    return drawn(ROUND, ink if full else {"k": (92, 72, 74)})


def key():
    "A key cap: the face, and the lip below it that shows how far it can go down."
    im = sheet(12, 18, CAP, cut=1)
    im[14:17, 1:-1, :3] = CAP[4]
    im[14, 1:-1, :3] = CAP[3]
    return im


def tag(tones, h):
    "Hangs by the eyelet at its right end. Left of that it can be any length."
    w = 40
    y, x = np.mgrid[0:h, 0:w]
    inside = (x + y >= 1) & (x + h - 1 - y >= 1) & (w - 1 - x + y >= 6) & (w - 1 - x + h - 1 - y >= 6)
    d = depth(inside)
    im = np.zeros((h, w, 4), np.uint8)
    im[..., :3] = tones[2]
    im[(d == 2) & (y < h / 2), :3] = tones[1]
    im[(d == 2) & (y >= h / 2), :3] = tones[4]
    im[d == 1, :3] = tones[0]
    im[d > 0, 3] = 255
    r = np.hypot(x - (w - 9), y - (h - 1) / 2)
    im[r < 3.3, :3] = (150, 78, 44)
    im[r < 1.6, :3] = DARK[0]
    return dropped(im)


def sign():
    "Enamel on iron with bolts and chipped corners. Only the corners are worn, the middle repeats."
    n = 56
    im = sheet(n, n, ENAMEL, cut=2)
    y, x = np.mgrid[0:n, 0:n]
    edge = np.minimum(np.minimum(x, n - 1 - x), np.minimum(y, n - 1 - y))
    im[edge == 4, :3] = ENAMEL[3]
    r = np.random.default_rng(12)
    for cx, cy, size in ((3, n - 4, 6), (n - 6, 3, 5), (n - 3, n - 8, 4), (9, 2, 3), (2, 12, 3)):
        away = np.hypot(x - cx, (y - cy) * 1.2) + r.normal(0, .9, (n, n))
        chip = (away < size) & (edge > 0)
        im[chip, :3] = RUST[1]
        im[chip & (away < size - 1.6), :3] = RUST[2]
        im[chip & (away > size - 1.1), :3] = RUST[0]
    for bx in (7, n - 9):
        for by in (7, n - 9):
            im[by:by + 2, bx:bx + 2, :3] = (196, 176, 140)
            im[by + 1, bx + 1, :3] = (84, 66, 58)
    return dropped(im)


def chain():
    rows = [".kkk.", "kbbdk", "kb.dk", "kb.dk", "kbddk", ".kkk.", "..b..", "..d..", "..d..", "..b.."]
    ink = {"k": (24, 18, 24), "b": (150, 134, 118), "d": (92, 78, 74)}
    im = np.zeros((10, 5, 4), np.uint8)
    for y, r in enumerate(rows):
        for x, c in enumerate(r):
            if c in ink:
                im[y, x] = (*ink[c], 255)
    return im


def arrows():
    "East and south-east by hand, the others are those two turned."
    east = ["......k....", "......kk...", "......krk..", "kkkkkkkrrk.", "krrrrrrrrrk", "krrrrrrrrrk", "kddddddrdk.", "kkkkkkkdk..", "......kk...", "......k....", "..........."]
    south = ["kkk........", "krrk.......", "krrrk......", ".krrrk...k.", "..krrrk.krk", "...krrrkrrk", "....krrrrrk", ".....krrrrk", "....krrrrrk", "...kddddddk", "...kkkkkkkk"]
    ink = {"k": (43, 27, 28), "r": (190, 72, 40), "d": (138, 46, 32)}
    out = [None] * 8
    for first, rows in ((0, east), (1, south)):
        im = np.zeros((11, 11, 4), np.uint8)
        for y, r in enumerate(rows):
            for x, c in enumerate(r):
                if c in ink:
                    im[y, x] = (*ink[c], 255)
        for turn in range(4):
            out[first + turn * 2] = np.rot90(im, -turn)
    return out


def pocket(lit):
    n = 40
    im = sheet(n, n, DARK, cut=2)
    im[2:-2, 2:-2, :3] = (78, 52, 50) if lit else (44, 34, 44)
    im[2:5, 2:-2, :3] = (52, 34, 40) if lit else (30, 23, 33)
    im[2:-2, 2:4, :3] = (60, 40, 44) if lit else (35, 27, 37)
    im[1, 2:-2, :3] = im[2:-2, 1, :3] = BRASS if lit else (24, 18, 26)
    im[-2, 2:-2, :3] = im[2:-2, -2, :3] = (236, 178, 96) if lit else (92, 70, 74)
    return im


def small(im, w, h):
    "A painted thing as a little picture with a dark outline."
    c = im.convert("RGBa").resize((w * 2 - 4, h * 2 - 4), Image.LANCZOS).resize((w - 2, h - 2), Image.BOX).convert("RGBA")
    a = np.array(c)
    body = np.pad(a[..., 3] > 120, 1)
    rgb = ImageEnhance.Color(ImageEnhance.Contrast(c.convert("RGB")).enhance(1.15)).enhance(1.15).filter(ImageFilter.UnsharpMask(0.6, 90, 2))
    rgb = np.pad(np.array(rgb.quantize(16, Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")), ((1, 1), (1, 1), (0, 0)))
    around = body.copy()
    around[1:] |= body[:-1]; around[:-1] |= body[1:]; around[:, 1:] |= body[:, :-1]; around[:, :-1] |= body[:, 1:]
    out = np.zeros((h, w, 4), np.uint8)
    out[around] = (18, 13, 20, 255)
    out[body, :3] = rgb[body]
    return out


def pad():
    "A whole sheet of the delivery pad: a printed frame, two punched holes above, worn corners."
    n = 112
    im = sheet(n, n, PAPER, cut=3, torn=True)
    y, x = np.mgrid[0:n, 0:n]
    edge = np.minimum(np.minimum(x, n - 1 - x), np.minimum(y, n - 1 - y))
    across, down = np.minimum(x, n - 1 - x), np.minimum(y, n - 1 - y)
    frame = ((edge == 7) & ~((across < 11) & (down < 11))) | ((across + down == 18) & (across >= 7) & (down >= 7)) | ((edge == 9) & (across > 13) & (down > 13))
    im[frame, :3] = PAPER[3]
    r = np.random.default_rng(8)
    for cx, cy, size in ((0, n, 17), (n, 0, 13), (n, n, 9)):   # grease from a thumb
        away = np.hypot(x - cx, y - cy) + r.normal(0, 1.2, (n, n))
        im[(away < size) & (edge > 1), :3] = PAPER[4]
    im[(edge > 2) & (r.random((n, n)) > .9955), :3] = (214, 188, 142)
    return dropped(im)


def book():
    "Cal's journal lying open. Lines are 17 apart, the first at 118."
    w, h = 540, 312
    im = sheet(w, h, ((26, 16, 20), (122, 74, 50), (88, 50, 40), (88, 50, 40), (58, 32, 30)), cut=4)
    y, x = np.mgrid[0:h, 0:w]
    r = np.random.default_rng(5)
    for left, right in ((8, w // 2 - 1), (w // 2 + 1, w - 8)):
        for k in range(3):   # the edges of the pages underneath
            im[h - 9 + k, left + 2 - k:right - 2 + k, :3] = (205 - k * 22, 180 - k * 22, 136 - k * 20)
        page = (x >= left) & (x < right) & (y >= 7) & (y < h - 9)
        im[page, :3] = PAPER[2]
        im[page & ((y == 7) | (x == left)), :3] = PAPER[1]
        rules = page & ((y - 118) % 17 == 0) & (y >= 118) & (x > left + 14) & (x < right - 14)
        im[rules, :3] = (216, 192, 148)
        fleck = page & (r.random((h, w)) > .9965)
        im[fleck, :3] = (214, 188, 142)
    middle = w // 2
    for k, tone in enumerate(((120, 84, 66), (170, 136, 102), (196, 164, 124), (212, 184, 142), (224, 200, 158))):
        for side in (middle - 1 - k * 2, middle - 2 - k * 2, middle + k * 2, middle + 1 + k * 2):
            im[7:h - 9, side, :3] = tone
    cup = np.hypot(x - 478, y - 44)
    im[(cup > 20) & (cup < 22.4) & (r.random((h, w)) > .22) & (x < w - 9), :3] = (208, 170, 118)
    for cx, cy in ((8, 7), (w - 9, 7), (8, h - 10), (w - 9, h - 10)):
        im[(np.abs(x - cx) + np.abs(y - cy) < 5) & (y >= 7) & (y < h - 9), :3] = PAPER[4]
    return dropped(im)


def stamp():
    n = 30
    y, x = np.mgrid[0:n, 0:n]
    edge = np.minimum(np.minimum(x, n - 1 - x), np.minimum(y, n - 1 - y))
    im = np.zeros((n, n, 4), np.uint8)
    on = ((edge < 2) | (edge == 3)) & (x + y > 0) & (np.random.default_rng(2).random((n, n)) > .10)
    im[on] = (168, 48, 34, 255)
    return im


def ring(cx, cy, rx, ry, a0=0, a1=360):
    t = np.radians(np.linspace(a0, a1, 40))
    return list(zip(cx + np.cos(t) * rx, cy + np.sin(t) * ry))


def sketch(w, h, strokes, wash=()):
    im = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    for shape_of, tone in wash:
        d.polygon([(round(x), round(y)) for x, y in shape_of], fill=(*tone, 255))
    for pts in strokes:
        d.line([(round(x), round(y)) for x, y in pts], fill=(92, 62, 54, 255), width=1)
    return np.array(im)


def sketch_motor():
    s = [ring(28, 32, 8, 18), ring(28, 32, 3, 7), ring(102, 32, 8, 18, -90, 90), [(28, 14), (102, 14)], [(28, 50), (102, 50)], [(110, 28), (128, 28), (128, 35), (110, 35)],
         [(50, 14), (50, 5), (76, 5), (76, 14)], [(36, 50), (33, 57), (50, 57), (48, 50)], [(84, 50), (81, 57), (98, 57), (96, 50)], [(56, 27), (82, 27), (82, 38), (56, 38), (56, 27)], [(60, 31), (78, 31)], [(60, 34), (72, 34)]]
    s += [[(42 + i * 7, 15), (44 + i * 7, 25)] for i in range(9)] + [[(44 + i * 7, 40), (42 + i * 7, 49)] for i in range(9)]
    body = [(28, 14), (102, 14), (108, 22), (110, 32), (108, 42), (102, 50), (28, 50), (22, 42), (20, 32), (22, 22)]
    return sketch(132, 60, s, [(body, (206, 200, 166)), ([(56, 27), (82, 27), (82, 38), (56, 38)], (246, 232, 196))])


def sketch_bowls():
    s, wash = [], []
    for cx, cy in ((36, 24), (94, 30)):
        wash += [(ring(cx, cy, 26, 7, 180, 360) + ring(cx, cy, 26, 25, 0, 180), (246, 236, 206)), (ring(cx, cy, 23, 5), (222, 186, 128)), (ring(cx, cy + 3, 26, 7, 10, 170) + ring(cx, cy + 6, 25, 7, 170, 10), (122, 146, 160))]
        s += [ring(cx, cy, 26, 7), ring(cx, cy, 26, 25, 4, 176), ring(cx, cy + 25, 9, 2, 0, 180), ring(cx, cy, 23, 5)]
        s += [ring(cx - 11 + i * 7, cy + 1, 4, 2, 180, 350) for i in range(4)]
    s += [[(46, 21), (88, 3)], [(49, 23), (92, 6)]]
    return sketch(132, 60, s, wash)


def glow():
    y, x = np.mgrid[0:140, 0:140]
    a = np.clip(1 - np.hypot(x - 69.5, y - 69.5) / 70, 0, 1) ** 2.4
    im = np.zeros((140, 140, 4), np.uint8)
    im[..., :3] = (255, 158, 56)
    im[..., 3] = a * 255
    return im


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    put = lambda name, a: Image.fromarray(np.ascontiguousarray(a)).save(OUT / (name + ".png"), optimize=True)
    put("slip", dropped(sheet(64, 48, PAPER, torn=True, line=True)))
    put("slip_tail", tail(PAPER))
    put("slip_tail_up", tail(PAPER)[::-1])
    put("pad", pad())
    put("name", dropped(sheet(32, 16, DARK)))
    put("ask_lit", sheet(32, 16, LIT))
    put("lamp_small", lamp())
    put("glow", glow())
    put("key", key())
    put("tag", tag(PAPER, 26))
    put("tag_aside", tag(WORN, 21))
    put("sign", sign())
    put("chain", chain())
    for i, a in enumerate(arrows()):
        put("arrow_%d" % i, a)
    put("cell", pocket(False))
    put("cell_lit", pocket(True))
    put("journal", book())
    put("stamp", stamp())
    put("sketch_motor", sketch_motor())
    put("sketch_bowls", sketch_bowls())
    for i, who in enumerate(("driver", "mate")):
        put("face_%s_0" % who, driver(i))
    for i, who in enumerate(("toby", "clara", "burt")):
        put("face_%s_0" % who, driver(i, sheet_of="faces2"))
    for what in ("door", "lid", "ring", "plank", "lamp"):
        put("face_crab_%s_0" % what, crab(what))
        put("mini_crab_%s" % what, crab(what, 26))
    put("mini_cal", portrait(HEADS["cal"][0] % "neutral", 432, 146, 128, 26))
    put("mini_mina", portrait(HEADS["mina"][0] % "neutral", 316, 176, 172, 26))
    put("cut_cal", cut(HEADS["cal"][0] % "serious", 288, 66, 572, 224, 92))
    for full, end in ((True, ""), (False, "_out")):
        put("shell" + end, shell(full))
    for name, make in sorted(vars(things).items()):
        if name.startswith("icon_"):
            im = make()
            put(name, small(im, im.width // 4, im.height // 4))
    for who, (path, moods, cx, cy, span) in HEADS.items():
        for i, mood in enumerate(moods):
            put("face_%s_%d" % (who, i), portrait(path % mood, cx, cy, span))


if __name__ == "__main__":
    main()
