#!/usr/bin/env python3
"""Rebuild the one remaining T-1 architectural decal, the stopped enamel clock."""
from math import cos, pi, sin
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[1] / "godot/assets/world"


def build_clock_face():
    # Hard-edged rings with separate relief steps, no bevel on printed ticks.
    size = 66
    center = (size - 1) / 2
    y, x = np.indices((size, size)) - center
    r = np.hypot(x, y)
    img = Image.new("RGBA", (size, size))
    height = np.zeros_like(r)
    for radius, level, lit, mid, shade in [
        (32, .4, "796061", "4b3740", "352a39"),
        (29, .6, "edb960", "b78348", "815039"),
        (26, .1, "725046", "513638", "322731"),
        (24.5, .3, "f6e2b1", "e6c998", "d8b486"),
        (21, .3, "f4dfb4", "ebd3a5", "e7c99b"),
    ]:
        mask = r <= radius
        height[mask] = level
        for row, col in zip(*np.where(mask)):
            slope = x[row, col] + y[row, col]
            ink = lit if slope < -12 else shade if slope > 12 else mid
            img.putpixel((int(col), int(row)), tuple(bytes.fromhex(ink)) + (255,))

    draw = ImageDraw.Draw(img)
    def point(angle, length):
        return round(center + cos(angle)*length), round(center + sin(angle)*length)

    for i in range(60):
        a = i * pi/30
        major = i % 5 == 0
        draw.line((point(a, 18 if major else 22), point(a, 23)),
                  "#372531" if major else "#96765a", 2 if major else 1)
        if major:
            draw.point(point(a, 27), "#ffe399")
    draw.ellipse((18, 18, 47, 47), outline="#af8552")
    draw.line([(13, 19), (19, 22), (21, 26), (27, 29)], "#977362")
    for angle, length, width in [(-148, 13, 3), (14, 19, 2)]:
        draw.line([(32, 32), point(angle * pi/180, length)], "#311f2c", width)
    draw.ellipse((30, 30, 35, 35), fill="#ad5634", outline="#312534")
    draw.point((32, 31), "#ffc972")
    dy, dx = np.gradient(height)
    v = np.stack((-dx, -dy, np.ones_like(dx)), axis=2)
    v /= np.linalg.norm(v, axis=2, keepdims=True)
    img.save(OUT / "showcase_clock.png")
    Image.fromarray(np.rint((v + 1) * 127.5).astype(np.uint8)).save(OUT / "showcase_clock_normal.png")
    Image.new("RGB", img.size).save(OUT / "showcase_clock_emission.png")
    print(f"Clock: {size} px, {len(img.getcolors())} colors including transparent")


if __name__ == "__main__":
    build_clock_face()
