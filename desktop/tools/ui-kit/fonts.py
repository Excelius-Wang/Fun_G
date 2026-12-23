#!/usr/bin/env python3
"""Cut the pixel font of the interface down to the characters a Chinese and English text needs.
The cut fonts get names of their own.
Usage: fonts.py fusion-pixel-12px-proportional-zh_hans.ttf.woff2 fusion-pixel-12px-proportional-latin.ttf.woff2
Reading .woff2 needs the brotli package. Source and licence: README.md"""
import sys
from pathlib import Path
from fontTools import subset
from fontTools.ttLib import TTFont

GAME = Path(__file__).resolve().parents[2] / "godot"


def characters():
    han = "".join(bytes((a, b)).decode("gb2312", "ignore") for a in range(0xA1, 0xF8) for b in range(0xA1, 0xFF))
    return set(han) | set(map(chr, range(0x20, 0x17F))) | set("—…“”‘’·•→←↑↓×") | {c for f in (GAME / "i18n").glob("*.po") for c in f.read_text("utf-8") if ord(c) >= 32}


def cut(source, name, target, keep=lambda c: True):
    font = TTFont(source)
    font.flavor = None
    o = subset.Options()
    o.layout_features, o.name_IDs, o.notdef_outline, o.hinting = ["kern", "liga", "locl", "palt"], [0, 1, 2, 3, 4, 5, 6, 13, 14], True, False
    s = subset.Subsetter(o)
    s.populate(unicodes=[ord(c) for c in characters() if keep(c)])
    s.subset(font)
    for r in font["name"].names:
        if r.nameID in (1, 3, 4, 16):
            font["name"].setName(name, r.nameID, r.platformID, r.platEncID, r.langID)
        elif r.nameID == 6:
            font["name"].setName(name.replace(" ", ""), 6, r.platformID, r.platEncID, r.langID)
    font.save(target)
    print(target, len(font.getBestCmap()), Path(target).stat().st_size)


if __name__ == "__main__":
    out = GAME / "assets/ui/fonts"
    out.mkdir(parents=True, exist_ok=True)
    cut(sys.argv[1], "Oldshore Pixel", out / "pixel.ttf")
    cut(sys.argv[2], "Oldshore Pixel Latin", out / "pixel_latin.ttf", lambda c: ord(c) < 0x2E80)   # narrow quotes and dots for English
