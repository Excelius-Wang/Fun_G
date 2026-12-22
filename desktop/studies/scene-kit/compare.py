"""Puts the scene beside a benchmark picture: whole screens on top, pieces at the size a player sees below.
Usage: python3 compare.py <front.png 1920x1080> <out.png> <benchmark 1920x1080> [--here x,y] [--ref x,y]
--here and --ref give the top left corner of the 940x700 piece. Keep the sheet out of git, the benchmark is not ours.
Also prints how much of each screen is bright and how much is busy. They point at a problem, they are not a score."""
import argparse
import numpy as np
from PIL import Image, ImageFilter

W, H, GAP = 940, 700, 16


def corner(text):
    return tuple(int(n) for n in text.split(","))


def measure(im):
    y = np.asarray(im).astype(float) @ [.2126, .7152, .0722] / 255
    grey = im.convert("L")
    fine = np.abs(np.asarray(grey).astype(float) - np.asarray(grey.filter(ImageFilter.GaussianBlur(2))).astype(float)) / 255
    tiles = fine.reshape(36, 30, 64, 30).mean((1, 3))
    return 100 * (y > .6).mean(), 100 * (tiles > .03).mean()


ask = argparse.ArgumentParser()
ask.add_argument("front")
ask.add_argument("out")
ask.add_argument("benchmark")
ask.add_argument("--here", type=corner, default=(430, 170))
ask.add_argument("--ref", type=corner, default=(980, 0))
opt = ask.parse_args()
small = W * 1080 // 1920
sheet = Image.new("RGB", (W * 2 + GAP, small + GAP + H), (16, 16, 18))
for i, (name, file, (x, y)) in enumerate([("benchmark", opt.benchmark, opt.ref), ("ours", opt.front, opt.here)]):
    im = Image.open(file).convert("RGB")
    if im.size != (1920, 1080):
        im = im.resize((1920, 1080), Image.LANCZOS)
    sheet.paste(im.resize((W, small), Image.LANCZOS), (i * (W + GAP), 0))
    sheet.paste(im.crop((x, y, x + W, y + H)), (i * (W + GAP), small + GAP))
    print("%-10s bright %2.0f%%  busy %2.0f%%" % (name, *measure(im)))
sheet.save(opt.out)
