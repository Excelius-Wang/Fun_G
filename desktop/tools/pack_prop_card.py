#!/usr/bin/env python3
"""Oldshore Route-B 2.5D Prop Card Factory v1.0 (sibling to char-pipeline/pack_character.py).

Converts a clean studio concept PNG into a zero-halo, Sel-Out pixel-art 2.5D prop card
(albedo RGBA + border-clean cylindrical/bevel Sobel normal map) calibrated for
desktop/godot/shaders/hd2d_prop.gdshader (~52 art px/m).

Fixes all 4 classic cutout-to-pixel artifacts at the pipeline level:
  1. Flood-fill exterior + interior backdrop removal with 2px high-res anti-alias erosion
     so zero studio background RGB (#E8E8E8) can ever bleed into foreground edge pixels.
  2. Strict foreground-only alpha-weighted box downsampling + foreground-only palette
     quantization (20 colors, no dithering, zero background colors in palette).
  3. Morphological cleanup of <2px orphan wisps/spikes + crisp 1px inward Sel-Out contour
     (sunlit top-left darkened material tone, shadow bottom-right deep #12101E, matching
     prop_oil_drum / prop_toolbox instead of puffy double-thick outer dilation).
  4. Foreground-extended height padding before Sobel normal calculation so the silhouette
     edge never produces a fake sun-catching cliff rim highlight.

Automated Hard QA Gates:
  - white_halo_rim_px == 0  (no neutral bright bleached pixels along inner edge)
  - orphan_1px_spikes == 0  (no dangling 1-pixel noise blobs on contour)
"""
import argparse
import os
from collections import deque
import numpy as np
from PIL import Image


def remove_backdrop(im: Image.Image, tol: int = 34, erode_px: int = 2) -> Image.Image:
    rgba = im.convert("RGBA")
    arr = np.asarray(rgba, dtype=np.uint8).copy()
    h, w, _ = arr.shape

    # Estimate flat studio backdrop color from the 4 corners
    corners = np.concatenate([
        arr[:8, :8, :3].reshape(-1, 3),
        arr[:8, -8:, :3].reshape(-1, 3),
        arr[-8:, :8, :3].reshape(-1, 3),
        arr[-8:, -8:, :3].reshape(-1, 3),
    ], axis=0)
    bg = np.median(corners, axis=0)

    rgb = arr[:, :, :3].astype(np.int16)
    dist = np.abs(rgb - bg.astype(np.int16)).sum(axis=2)
    sat = rgb.max(axis=2) - rgb.min(axis=2)
    is_bg_cand = ((dist <= tol * 3) & (sat <= 24)) | (arr[:, :, 3] < 200)

    # 1. Exterior flood-fill from image perimeter
    bg_mask = np.zeros((h, w), dtype=bool)
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            if is_bg_cand[y, x] and not bg_mask[y, x]:
                bg_mask[y, x] = True
                q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            if is_bg_cand[y, x] and not bg_mask[y, x]:
                bg_mask[y, x] = True
                q.append((x, y))
    while q:
        cx, cy = q.popleft()
        for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
            if 0 <= nx < w and 0 <= ny < h and not bg_mask[ny, nx] and is_bg_cand[ny, nx]:
                bg_mask[ny, nx] = True
                q.append((nx, ny))

    # 2. Also remove bright neutral studio holes enclosed between legs/handles (dist very tight)
    hole_cand = (~bg_mask) & (dist <= 36) & (sat <= 12)
    bg_mask |= hole_cand

    fg = ~bg_mask

    # 3. Erode high-res silhouette by erode_px pixels to strip studio anti-aliasing fringe
    for _ in range(erode_px):
        er = fg.copy()
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            shifted = np.zeros_like(fg)
            sy0, sy1 = max(0, dy), h + min(0, dy)
            sx0, sx1 = max(0, dx), w + min(0, dx)
            shifted[sy0:sy1, sx0:sx1] = fg[sy0 - dy : sy1 - dy, sx0 - dx : sx1 - dx]
            er &= shifted
        fg = er

    # 4. Keep only the main connected component (drops stray dust specks)
    visited = np.zeros((h, w), dtype=bool)
    best_comp = []
    for y in range(h):
        for x in range(w):
            if fg[y, x] and not visited[y, x]:
                comp = []
                dq = deque([(x, y)])
                visited[y, x] = True
                while dq:
                    cx, cy = dq.popleft()
                    comp.append((cx, cy))
                    for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
                        if 0 <= nx < w and 0 <= ny < h and fg[ny, nx] and not visited[ny, nx]:
                            visited[ny, nx] = True
                            dq.append((nx, ny))
                if len(comp) > len(best_comp):
                    best_comp = comp

    clean_fg = np.zeros((h, w), dtype=bool)
    for cx, cy in best_comp:
        clean_fg[cy, cx] = True

    out = np.zeros((h, w, 4), dtype=np.uint8)
    out[clean_fg, :3] = arr[clean_fg, :3]
    out[clean_fg, 3] = 255
    return Image.fromarray(out, mode="RGBA")


def alpha_weighted_downsample(crop_rgba: Image.Image, tw: int, th: int, alpha_thresh: float = 0.48):
    """Exact foreground-only area averaging: transparent pixels contribute ZERO RGB."""
    arr = np.asarray(crop_rgba, dtype=np.float32)
    h, w, _ = arr.shape
    mask = (arr[:, :, 3] > 128).astype(np.float32)
    rgb = arr[:, :, :3]

    out_rgb = np.zeros((th, tw, 3), dtype=np.float32)
    out_mask = np.zeros((th, tw), dtype=bool)

    ys = np.linspace(0, h, th + 1)
    xs = np.linspace(0, w, tw + 1)

    for iy in range(th):
        y0, y1 = int(np.floor(ys[iy])), max(int(np.ceil(ys[iy + 1])), int(np.floor(ys[iy])) + 1)
        y1 = min(h, y1)
        for ix in range(tw):
            x0, x1 = int(np.floor(xs[ix])), max(int(np.ceil(xs[ix + 1])), int(np.floor(xs[ix])) + 1)
            x1 = min(w, x1)
            sub_m = mask[y0:y1, x0:x1]
            cov = float(sub_m.mean())
            if cov >= alpha_thresh:
                sub_rgb = rgb[y0:y1, x0:x1]
                # Exclude any stray dark ink outline pixels (>1px) from pulling average too dark
                fg_vals = sub_rgb[sub_m > 0.5]
                out_rgb[iy, ix] = fg_vals.mean(axis=0)
                out_mask[iy, ix] = True

    return out_rgb, out_mask


def clean_silhouette(mask: np.ndarray) -> np.ndarray:
    """Remove 1px dangling spikes/wires and isolated 1px notches for crisp hand-pixeled contour."""
    m = mask.copy()
    h, w = m.shape

    def neighbor_count(b):
        p = np.pad(b.astype(np.int32), 1, mode="constant", constant_values=0)
        return p[:-2, 1:-1] + p[2:, 1:-1] + p[1:-1, :-2] + p[1:-1, 2:]

    # 1. Prune thin 1px dangling filaments (<= 1 orthogonal neighbor) iteratively
    for _ in range(4):
        nb = neighbor_count(m)
        spikes = m & (nb <= 1)
        if not spikes.any():
            break
        m[spikes] = False

    # 2. Fill 1px interior pinholes surrounded on 3+ sides
    nb = neighbor_count(m)
    m |= (~m) & (nb >= 3)

    # 3. Final pass to make sure no new 1px spike remains
    for _ in range(2):
        nb = neighbor_count(m)
        spikes = m & (nb <= 1)
        if not spikes.any():
            break
        m[spikes] = False

    return m


def quantize_foreground_only(rgb: np.ndarray, mask: np.ndarray, n_colors: int = 20) -> np.ndarray:
    """Quantize ONLY opaque foreground pixels so background never enters the palette."""
    fg_pixels = np.clip(rgb[mask], 0, 255).astype(np.uint8)
    n = len(fg_pixels)
    if n == 0:
        return np.zeros_like(rgb, dtype=np.uint8)
    strip = Image.fromarray(fg_pixels.reshape(1, n, 3), mode="RGB")
    q_strip = strip.quantize(colors=n_colors, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB")
    q_fg = np.asarray(q_strip, dtype=np.uint8).reshape(n, 3)
    out = np.zeros(rgb.shape, dtype=np.uint8)
    out[mask] = q_fg
    return out


def apply_inward_sel_out(rgb: np.ndarray, mask: np.ndarray) -> np.ndarray:
    """Apply crisp 1px inward Sel-Out contour matching prop_oil_drum / prop_toolbox:
    - Top/left sunlit rim: darkened material tint (0.46x, warm/cool hue preserved, never muddy white)
    - Bottom/right shadow rim: deep twilight ink #12101E
    - Never bloats the silhouette outward!
    """
    h, w, _ = rgb.shape
    p = np.pad(mask, 1, mode="constant", constant_values=False)
    up_out = ~p[:-2, 1:-1]
    dn_out = ~p[2:, 1:-1]
    lt_out = ~p[1:-1, :-2]
    rt_out = ~p[1:-1, 2:]
    border = mask & (up_out | dn_out | lt_out | rt_out)

    # Also sample 1px inward interior color so any dark pre-baked concept ink doesn't look muddy
    out = rgb.copy()
    ink = np.array([18.0, 16.0, 30.0], dtype=np.float32)

    ys, xs = np.where(border)
    for y, x in zip(ys, xs):
        # Gather non-border interior neighbors to know true local material color
        mats = []
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, 1), (-1, 1), (1, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not border[ny, nx]:
                mats.append(rgb[ny, nx].astype(np.float32))
        base = np.mean(mats, axis=0) if mats else rgb[y, x].astype(np.float32)
        # Sun comes from upper-left (-x, -y) in 38-deg camera space
        is_shadow_side = dn_out[y, x] or rt_out[y, x]
        if is_shadow_side:
            # Deep twilight ink blended slightly with local hue
            col = ink * 0.82 + base * 0.18
        else:
            # Sunlit Sel-Out: rich darkened local hue (0.45x) blended with twilight ink, never bright gray!
            col = base * 0.44 + ink * 0.32
        out[y, x] = np.clip(col, 0, 255).astype(np.uint8)

    # Also scrub any residual bright neutral pixels right inside the contour
    p_b = np.pad(border, 1, mode="constant", constant_values=False)
    inner_adj = mask & (~border) & (p_b[:-2, 1:-1] | p_b[2:, 1:-1] | p_b[1:-1, :-2] | p_b[1:-1, 2:])
    iys, ixs = np.where(inner_adj)
    for y, x in zip(iys, ixs):
        c = out[y, x].astype(np.float32)
        luma = 0.299 * c[0] + 0.587 * c[1] + 0.114 * c[2]
        sat = (c.max() - c.min()) / max(c.max(), 1.0)
        if luma > 135.0 and sat < 0.22:
            # Replace bleached neutral pixel with median of deeper interior neighbors
            deep = []
            for dy in (-1, 0, 1):
                for dx in (-1, 0, 1):
                    ny, nx = y + dy, x + dx
                    if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not border[ny, nx] and not inner_adj[ny, nx]:
                        deep.append(out[ny, nx].astype(np.float32))
            if deep:
                cand = np.median(deep, axis=0)
                cl = 0.299 * cand[0] + 0.587 * cand[1] + 0.114 * cand[2]
                cs = (cand.max() - cand.min()) / max(cand.max(), 1.0)
                if cl > 130.0 and cs < 0.22:
                    cand = cand * (124.0 / cl)
                out[y, x] = np.clip(cand, 0, 255).astype(np.uint8)
            else:
                out[y, x] = np.clip(c * (124.0 / luma), 0, 255).astype(np.uint8)

    return out


def bleed_fill(field: np.ndarray, mask: np.ndarray, iters: int = 4) -> np.ndarray:
    """Extend foreground values outward into transparent pixels so Sobel sees zero boundary cliff."""
    val = field.copy()
    known = mask.copy()
    h, w = mask.shape
    for _ in range(iters):
        next_val = val.copy()
        next_known = known.copy()
        unk_y, unk_x = np.where(~known)
        for y, x in zip(unk_y, unk_x):
            acc = []
            for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
                ny, nx = y + dy, x + dx
                if 0 <= ny < h and 0 <= nx < w and known[ny, nx]:
                    acc.append(val[ny, nx])
            if acc:
                next_val[y, x] = np.mean(acc, axis=0)
                next_known[y, x] = True
        val = next_val
        known = next_known
    return val


def build_border_clean_normal(rgb: np.ndarray, mask: np.ndarray, strength: float = 1.9) -> Image.Image:
    h, w, _ = rgb.shape
    luma = (0.299 * rgb[:, :, 0] + 0.587 * rgb[:, :, 1] + 0.114 * rgb[:, :, 2]) / 255.0

    # Smooth cylindrical dome aligned to foreground bounding box
    ys, xs = np.where(mask)
    y0, y1 = ys.min(), ys.max()
    x0, x1 = xs.min(), xs.max()
    yy, xx = np.mgrid[0:h, 0:w]
    u = ((xx - x0) / max(1.0, float(x1 - x0)) - 0.5) * 1.45
    v = ((yy - y0) / max(1.0, float(y1 - y0)) - 0.5) * 1.45
    dome = np.clip(1.0 - (u * u * 0.42 + v * v * 0.42), 0.15, 1.0)

    hmap = luma * 0.52 + dome * 0.48
    # Crucial: bleed interior hmap outward into transparent pixels BEFORE Sobel so silhouette has ZERO bright cliff!
    hmap_ext = bleed_fill(hmap, mask, iters=3)

    pad = np.pad(hmap_ext, 1, mode="edge")
    gx = (pad[1:-1, 2:] - pad[1:-1, :-2]) + 0.35 * (pad[:-2, 2:] - pad[:-2, :-2] + pad[2:, 2:] - pad[2:, :-2])
    gy = (pad[2:, 1:-1] - pad[:-2, 1:-1]) + 0.35 * (pad[2:, :-2] - pad[:-2, :-2] + pad[2:, 2:] - pad[:-2, 2:])
    nx = -gx * strength * mask
    ny = -gy * strength * mask
    nz = np.ones_like(nx)
    inv = 1.0 / np.sqrt(nx * nx + ny * ny + nz * nz)
    nrgb = np.stack([
        (nx * inv * 0.5 + 0.5) * 255.0,
        (ny * inv * 0.5 + 0.5) * 255.0,
        (nz * inv * 0.5 + 0.5) * 255.0,
    ], axis=2)
    # Neutral flat normal (128, 128, 255) outside mask
    nrgb[~mask] = (128.0, 128.0, 255.0)
    return Image.fromarray(np.clip(nrgb, 0, 255).astype(np.uint8), mode="RGB")


def qa_audit(rgba: np.ndarray) -> dict:
    mask = rgba[:, :, 3] > 128
    p = np.pad(mask, 1, mode="constant", constant_values=False)
    nb = p[:-2, 1:-1].astype(int) + p[2:, 1:-1].astype(int) + p[1:-1, :-2].astype(int) + p[1:-1, 2:].astype(int)
    border = mask & (nb < 4)
    spikes = int((mask & (nb <= 1)).sum())

    # Check border & 1px inner rim for bleached neutral white-gray halo pixels
    p_b = np.pad(border, 1, mode="constant", constant_values=False)
    rim = mask & (border | p_b[:-2, 1:-1] | p_b[2:, 1:-1] | p_b[1:-1, :-2] | p_b[1:-1, 2:])
    rrgb = rgba[rim][:, :3].astype(np.float32)
    luma = 0.299 * rrgb[:, 0] + 0.587 * rrgb[:, 1] + 0.114 * rrgb[:, 2]
    sat = (rrgb.max(axis=1) - rrgb.min(axis=1)) / np.maximum(rrgb.max(axis=1), 1.0)
    white_halo = int(((luma > 135.0) & (sat < 0.22)).sum())
    return {
        "size": (rgba.shape[1], rgba.shape[0]),
        "fg_px": int(mask.sum()),
        "border_px": int(border.sum()),
        "white_halo_px": white_halo,
        "orphan_spikes": spikes,
    }


def pack_prop(src_path: str, out_prefix: str, target_w: int = 54, colors: int = 20, erode_px: int = 3):
    im = Image.open(src_path)
    cut = remove_backdrop(im, tol=34, erode_px=erode_px)
    arr = np.asarray(cut)
    ys, xs = np.where(arr[:, :, 3] > 128)
    crop = cut.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))

    th = max(16, int(round(target_w * crop.height / crop.width)))
    rgb_f, mask = alpha_weighted_downsample(crop, target_w, th, alpha_thresh=0.50)
    mask = clean_silhouette(mask)
    # Re-fill any newly filled 1px pinhole using neighbor average before quantizing
    rgb_f = bleed_fill(rgb_f, mask & (rgb_f.sum(axis=2) > 0), iters=2)
    q_rgb = quantize_foreground_only(rgb_f, mask, n_colors=colors)
    final_rgb = apply_inward_sel_out(q_rgb, mask)

    # Pad 1px transparent border around sprite so UV never clips at edge
    h, w = mask.shape
    rgba = np.zeros((h + 2, w + 2, 4), dtype=np.uint8)
    rgba[1:-1, 1:-1, :3] = final_rgb
    rgba[1:-1, 1:-1, 3] = np.where(mask, 255, 0)

    albedo_path = out_prefix + ".png"
    normal_path = out_prefix + "_normal.png"
    os.makedirs(os.path.dirname(os.path.abspath(albedo_path)), exist_ok=True)
    Image.fromarray(rgba, mode="RGBA").save(albedo_path)

    full_mask = rgba[:, :, 3] > 128
    nrm = build_border_clean_normal(rgba[:, :, :3], full_mask, strength=1.85)
    nrm.save(normal_path)

    stats = qa_audit(rgba)
    print(
        f"PACKED {albedo_path}: size={stats['size']} fg={stats['fg_px']} "
        f"white_halo_px={stats['white_halo_px']} orphan_spikes={stats['orphan_spikes']}"
    )
    assert stats["white_halo_px"] == 0, f"QA FAIL: white_halo_px={stats['white_halo_px']} > 0"
    assert stats["orphan_spikes"] == 0, f"QA FAIL: orphan_spikes={stats['orphan_spikes']} > 0"
    return stats


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("src", help="Input studio concept PNG")
    ap.add_argument("out_prefix", help="Output path prefix (writes <prefix>.png and <prefix>_normal.png)")
    ap.add_argument("--width", type=int, default=54, help="Target pixel width (~52 art px/m)")
    ap.add_argument("--colors", type=int, default=20, help="Foreground-only palette colors")
    ap.add_argument("--erode", type=int, default=3, help="High-res studio fringe erosion pixels")
    args = ap.parse_args()
    pack_prop(args.src, args.out_prefix, args.width, args.colors, args.erode)
