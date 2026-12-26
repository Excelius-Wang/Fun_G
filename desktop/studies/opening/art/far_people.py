"""Nora in the title, as small as she is from out on the salt: her own pictures from nora_moves.png made smaller by area, not by leaving pixels out,
then put back on a few flat tones with one dark pixel round her. Usage: python3 far_people.py [OUT.png]"""
import json
import os
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import binary_dilation

HERE = os.path.dirname(os.path.abspath(__file__))
ART = os.path.join(HERE, "../../../godot/opening/art")
FAR = 14.0 / 36.2                          # LENS / WALL in title.gd
TONES = ["2a1f2b", "4a2c30", "6d3a34", "8f4a3c", "b05a45", "5a4038", "86603f", "b0824e", "d0a262", "3a4050", "55606e", "c98a68", "eebf94", "fbdcb4"]

book = json.load(open(os.path.join(ART, "moves.json")))["nora"]
sheet = Image.open(os.path.join(ART, "nora_moves.png")).convert("RGBA")
w, h = book["cell"]
wait = book["moves"]["worry"]["cells"]        # her hands in one another. At night nobody holds a hand over the eyes
cells = [wait[i] for i in (2, 2, 3, 4, 5, 6)]
pal = np.array([[int(t[i:i + 2], 16) for i in (0, 2, 4)] for t in TONES], float)
W, H = round(w * FAR) + 2, round(h * FAR) + 1
out = np.zeros((H, W * len(cells), 4), np.uint8)
for n, c in enumerate(cells):
    x, y = c % (sheet.width // w) * w, c // (sheet.width // w) * h
    a = np.array(sheet.crop((x, y, x + w, y + h)), float) / 255
    a[..., :3] = a[..., :3] ** 2.2 * a[..., 3:]
    small = np.stack([np.array(Image.fromarray(a[..., k].astype(np.float32)).resize((W - 2, H - 1), Image.BOX)) for k in range(4)], -1)
    on = np.zeros((H, W), bool)
    on[1:, 1:-1] = small[..., 3] > 0.46
    rgb = np.zeros((H, W, 3))
    rgb[1:, 1:-1] = (small[..., :3] / np.maximum(small[..., 3:], 1e-3)) ** (1 / 2.2) * 255
    near = np.argmin(((rgb[..., None, :] * 1.08 - pal) ** 2 * [2, 3, 1.4]).sum(-1), -1)
    pic = np.dstack([pal[near], on * 255.0])
    pic[~on] = 0
    out[:, n * W:(n + 1) * W] = pic
path = sys.argv[1] if len(sys.argv) > 1 else os.path.join(ART, "nora_far.png")
Image.fromarray(out).save(path, optimize=True)
print(W, H, len(cells), os.path.getsize(path), "bytes")
