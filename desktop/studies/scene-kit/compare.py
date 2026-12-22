"""Puts the scene beside the early version, and a reference if given, at the size a player sees.
Usage: python3 compare.py <front.png 1920x1080> <out.png> [reference 1920x1080] [--early x,y] [--here x,y]
The two options give the top left corner of the 800x600 crop, for buildings other than the repair shop."""
import argparse
import os
from PIL import Image

here = os.path.dirname(os.path.abspath(__file__))
early = os.path.join(here, "../../previews/greystone-38/street-b.png")
W, H = 800, 600
corner = lambda text: tuple(int(n) for n in text.split(","))
ask = argparse.ArgumentParser()
ask.add_argument("front")
ask.add_argument("out")
ask.add_argument("reference", nargs="?")
ask.add_argument("--early", type=corner, default=(200, 110))
ask.add_argument("--here", type=corner, default=(480, 170))
opt = ask.parse_args()
views = [(early, opt.early), (opt.front, opt.here)]
if opt.reference:
    views.append((opt.reference, (1000, 20)))
sheet = Image.new("RGB", (len(views) * (W + 12) - 12, H), (16, 16, 18))
for i, (file, (x, y)) in enumerate(views):
    im = Image.open(file).convert("RGB")
    if im.size != (1920, 1080):
        im = im.resize((1920, 1080), Image.NEAREST)
    sheet.paste(im.crop((x, y, x + W, y + H)), (i * (W + 12), 0))
sheet.save(opt.out)
