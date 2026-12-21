#!/usr/bin/env python3
"""Greystone salt-flat scrub. One hard-edged texel per 2.5 cm at runtime."""
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

OUT_DIR = Path("desktop/godot/assets/world")
QA_DIR = Path("desktop/build/plan-c-compare")


def height_to_normal(hmap: np.ndarray, alpha: np.ndarray, strength: float = 2.0) -> Image.Image:
    pad = np.pad(hmap, 1, mode="edge")
    gx = (
        (pad[1:-1, 2:] - pad[1:-1, :-2])
        + 0.45 * (pad[:-2, 2:] - pad[:-2, :-2])
        + 0.45 * (pad[2:, 2:] - pad[2:, :-2])
    )
    gy = (
        (pad[2:, 1:-1] - pad[:-2, 1:-1])
        + 0.45 * (pad[2:, :-2] - pad[:-2, :-2])
        + 0.45 * (pad[2:, 2:] - pad[:-2, 2:])
    )
    nx = -gx * strength * alpha
    ny = -gy * strength * alpha
    nz = np.ones_like(nx)
    inv = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz)
    rgb = np.stack([
        (nx * inv * 0.5 + 0.5) * 255.0,
        (ny * inv * 0.5 + 0.5) * 255.0,
        (nz * inv * 0.5 + 0.5) * 255.0,
    ], axis=2)
    return Image.fromarray(np.clip(rgb, 0, 255).astype(np.uint8))


def build_coastal_shrub(seed: int, w: int = 40, h: int = 26, *, thorn: bool = False) -> tuple[Image.Image, Image.Image]:
    """Draw jointed saltbush twigs or bent straw blades directly onto a pixel grid."""
    rng = np.random.default_rng(seed)
    alb = Image.new("RGBA", (w, h))
    height = Image.new("L", (w, h))
    paint, relief = ImageDraw.Draw(alb), ImageDraw.Draw(height)
    # Separate shaded stalks, ochre middles, sun-bleached tips and a few live shoots.
    palette = ["#59453b", "#796044", "#93724e", "#ac8b58", "#c8a966", "#dfc48a", "#696646"]
    root = (w // 2 - 2, h - 1)

    def stroke(points, shade, width=1):
        paint.line(points, fill=palette[shade], width=width)
        relief.line(points, fill=62 + min(shade, 4) * 37, width=width)

    def point(x, y):
        return max(1, min(w - 2, round(x))), max(1, min(h - 1, round(y)))

    # Wind from the west. Leave air between the three clumps and cut the base
    # into uneven tufts instead of filling a continuous mound.
    for offset, reach, spread in [(-.17, .61, .33), (.04, .96, .33), (.21, .54, .24)]:
        for _ in range(9 if thorn else 15):
            angle = rng.uniform(-1, 1)
            length = reach * h * rng.uniform(.44, 1.0) * (1.0 - .44 * abs(angle))
            dx = w * (spread * angle + .1)
            x = root[0] + w * offset + rng.uniform(-2, 2)
            y = root[1] - rng.integers(0, 3)
            base = point(x, y)
            knee = point(x + .38 * dx - 1, y - .58 * length)
            tip = point(x + dx, y - length)
            shade = int(rng.integers(1, 4))
            stroke([base, knee], shade - 1, 2)
            stroke([knee, tip], shade + 1)
            if thorn:
                # Thin forks with one dry spine on the windward side.
                fork = point(knee[0] - rng.uniform(2, 6), knee[1] - rng.uniform(2, 5))
                stroke([knee, fork], shade)
                stroke([fork, point(fork[0] + 1, fork[1] - 3)], shade + 2)
            elif length > h * .5:
                stroke([tip, point(tip[0] + 2, tip[1] + 1)], 5)
    for dx, dy in [(-5, 4), (6, 6)]:
        stroke([root, point(root[0] + dx, root[1] - dy)], 6, 2)
    alpha = np.asarray(alb.getchannel("A"), dtype=np.float32) / 255
    return alb, height_to_normal(np.asarray(height, dtype=np.float32) / 255, alpha, strength=1.15)


def main():
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    QA_DIR.mkdir(parents=True, exist_ok=True)
    items = {
        "foliage_shrub_a": build_coastal_shrub(512),
        "foliage_shrub_b": build_coastal_shrub(829, 32, 22, thorn=True),
    }
    qa = Image.new("RGBA", (86, 33), (54, 46, 47, 255))
    x = 5
    for name, (alb, nrm) in items.items():
        alb.save(OUT_DIR / f"{name}.png", optimize=True)
        nrm.save(OUT_DIR / f"{name}_normal.png", optimize=True)
        qa.alpha_composite(alb, (x, 30 - alb.height))
        x += alb.width + 5
        print(f"BUILT {name}: {alb.size}")
    qa.resize((688, 264), Image.Resampling.NEAREST).save(QA_DIR / "scrub.png")


if __name__ == "__main__":
    main()
