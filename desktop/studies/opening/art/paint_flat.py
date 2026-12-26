"""Pictures for the salt flat where one walks and drives in the dust: the crust from above, and the dust that blows over it.
No generated pictures. Usage: python3 paint_flat.py [crust billow] [--out=FOLDER]
crust.png is its colour, crust_face.png which way every spot faces (red, green) and how high it lies (blue), crust_plate.png where the middle of its plate is; one spot is one pixel of the exploring camera.
billow_a.png: light from the right, the left, above. billow_b.png: from below, from us, how thick. One spot is two pixels."""
import os
import subprocess
import sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter
from paint_air import HERE, OUT, TMP, along, hue

LOW, HIGH = -0.14, 0.36                     # metres, salt.gdshader has the same


def run(name, *shape):
    os.makedirs(TMP, exist_ok=True)
    exe, src, f = os.path.join(TMP, name), os.path.join(HERE, name + ".cpp"), os.path.join(TMP, name + ".f32")
    if not os.path.exists(exe) or os.path.getmtime(exe) < os.path.getmtime(src):
        subprocess.run(["g++", "-O3", "-march=native", "-ffast-math", "-fopenmp", src, "-o", exe], check=True)
    subprocess.run([exe, f], check=True)
    return np.fromfile(f, np.float32).reshape(shape)


def crust():
    a = run("crust", 1024, 2048, 7)
    h, tone, line, loose = [a[..., i] for i in range(4)]
    gx, gz = 1 / 57, 1 / (57 * 0.6157)
    nx = -(np.roll(h, -1, 1) - np.roll(h, 1, 1)) / (2 * gx)
    nz = -(np.roll(h, -1, 0) - np.roll(h, 1, 0)) / (2 * gz)
    n = 1 / np.sqrt(nx * nx + nz * nz + 1)
    # What lies deep gets less of the sky
    deep = np.maximum(gaussian_filter(h, (3, 5), mode="wrap") - h, 0) * 24 + np.maximum(gaussian_filter(h, (9, 15), mode="wrap") - h, 0) * 6
    c = along(np.clip((tone - 0.36) / 0.60, 0, 1), ["c2b5aa", "dcd1c5", "ece4da", "f7f2ea", "fefcf8"])
    rose = gaussian_filter(np.random.default_rng(3).standard_normal(h.shape), (60, 100), mode="wrap")
    rose = np.clip(rose / rose.std() * 0.5, -1, 1)[..., None]
    c = c * (1 + rose * np.array([0.030, -0.010, -0.050]))                    # here a little warmer, there a little colder
    c = c * np.clip(1 - 0.55 * deep, 0.46, 1)[..., None] ** np.array([1.0, 1.06, 1.08])
    c = c + (hue("5a4b48") - c) * (0.80 * np.clip(line, 0, 1))[..., None]     # mud under the crust
    rgb = np.clip(c, 0, 1) ** (1 / 2.2) * 255
    grain = np.random.default_rng(8).random(h.shape)[..., None] - 0.5
    rgb = np.clip(np.round(rgb / 255 * 30 + grain * 0.55) / 30, 0, 1) * 255   # few tones, with grains of salt where two of them meet
    face = np.dstack([nx * n * 0.5 + 0.5, nz * n * 0.5 + 0.5, (h - LOW) / (HIGH - LOW)])
    plate = np.dstack([a[..., 4] / 3.6 + 0.5, a[..., 5] / 3.6 + 0.5, a[..., 6]])[::2, ::2]
    return {"crust": rgb, "crust_face": np.clip(face, 0, 1) * 255, "crust_plate": np.clip(plate, 0, 1) * 255}


def billow():
    a = run("billow", 384, 768, 6)
    thick = np.clip(a[..., 5:] / 0.98, 0, 1)
    near = gaussian_filter(thick[..., 0], 4, mode="wrap") + 1e-3               # where it is thinnest it takes its tone from the dust beside it
    lit = a[..., :5].copy()
    for i in range(5):
        lit[..., i] = np.where(thick[..., 0] > 0.15, lit[..., i], gaussian_filter(lit[..., i] * thick[..., 0], 4, mode="wrap") / near)
        lo, hi = np.percentile(lit[..., i], [1, 99])
        lit[..., i] = np.clip((lit[..., i] - lo) / (hi - lo), 0, 1)
    return {"billow_a": lit[..., :3] * 255, "billow_b": np.dstack([lit[..., 3], lit[..., 4], thick[..., 0]]) * 255}


if __name__ == "__main__":
    want = [a for a in sys.argv[1:] if not a.startswith("--")] or ["crust", "billow"]
    out = next((a[6:] for a in sys.argv if a.startswith("--out=")), OUT)
    for name, f in (("crust", crust), ("billow", billow)):
        if name in want:
            for k, v in f().items():
                p = os.path.join(out, k + ".png")
                Image.fromarray(np.round(v).astype(np.uint8)).save(p, optimize=True)
                print(k, v.shape[1], v.shape[0], os.path.getsize(p) // 1024, "KB")
