#!/usr/bin/env python3
"""Oldshore Route-B 2.5D Scene Asset Factory v1.2 (sibling to char-pipeline/pack_character.py).

Converts clean studio concept PNGs into zero-halo pixel-art 2.5D scene assets across 4 modes:
  - prop          : upright ground prop card (inward Sel-Out contour, cylindrical dome normal,
                    52 art px/m -> desktop/godot/shaders/hd2d_prop.gdshader)
  - wall_patch    : flush 3D architectural wall decal/attachment (soft AO rim instead of thick
                    ink shell, flat high-relief Sobel normal with zero dome bulge ->
                    desktop/godot/shaders/hd2d_facade.gdshader)
  - facade_skin   : full-building 40 art px/m architectural facade skin mounted on a 3D wall
                    shell, with optional normalized alpha cutouts [u0,v0,u1,v1] that reveal
                    real 3D recessed window/door cavities behind the skin -> hd2d_facade.gdshader
  - ruin_backdrop : distant cliff/ruin silhouette (softened atmospheric contrast)

Supports single-asset CLI or batch --manifest <file.json>.

Automated Hard QA Gates:
  - white_halo_rim_px == 0  (no neutral bright bleached pixels along inner edge)
  - orphan_1px_spikes == 0  (no dangling 1-pixel noise blobs on contour)
"""
import argparse
import json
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


def apply_inward_sel_out(rgb: np.ndarray, mask: np.ndarray, mode: str = "prop") -> np.ndarray:
    """Apply crisp 1px inward edge treatment calibrated per asset mode:
    - prop: sunlit top-left darkened material tint (0.44x), shadow bottom-right deep #12101E
    - wall_patch: subtle bolted contact-AO edge (0.62x sunlit / 0.42x shadow) so attachments
      fuse naturally into 3D concrete walls without looking like cartoon stickers
    - ruin_backdrop: soft atmospheric rim
    """
    h, w, _ = rgb.shape
    p = np.pad(mask, 1, mode="constant", constant_values=False)
    up_out = ~p[:-2, 1:-1]
    dn_out = ~p[2:, 1:-1]
    lt_out = ~p[1:-1, :-2]
    rt_out = ~p[1:-1, 2:]
    border = mask & (up_out | dn_out | lt_out | rt_out)

    out = rgb.copy()
    ink = np.array([18.0, 16.0, 30.0], dtype=np.float32)

    ys, xs = np.where(border)
    for y, x in zip(ys, xs):
        mats = []
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1), (-1, -1), (1, 1), (-1, 1), (1, -1)):
            ny, nx = y + dy, x + dx
            if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not border[ny, nx]:
                mats.append(rgb[ny, nx].astype(np.float32))
        base = np.mean(mats, axis=0) if mats else rgb[y, x].astype(np.float32)
        is_shadow_side = dn_out[y, x] or rt_out[y, x]
        if mode == "wall_patch":
            if is_shadow_side:
                col = base * 0.42 + ink * 0.36
            else:
                col = base * 0.62 + ink * 0.16
        elif mode == "ruin_backdrop":
            col = base * 0.68 + np.array([48.0, 44.0, 56.0], dtype=np.float32) * 0.24
        else:
            if is_shadow_side:
                col = ink * 0.82 + base * 0.18
            else:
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


def build_border_clean_normal(
    rgb: np.ndarray, mask: np.ndarray, strength: float = 1.9, dome_weight: float = 0.48
) -> Image.Image:
    h, w, _ = rgb.shape
    luma = (0.299 * rgb[:, :, 0] + 0.587 * rgb[:, :, 1] + 0.114 * rgb[:, :, 2]) / 255.0

    # Smooth cylindrical dome for freestanding props; flat relief (dome_weight=0.08) for wall_patch!
    ys, xs = np.where(mask)
    y0, y1 = ys.min(), ys.max()
    x0, x1 = xs.min(), xs.max()
    yy, xx = np.mgrid[0:h, 0:w]
    u = ((xx - x0) / max(1.0, float(x1 - x0)) - 0.5) * 1.45
    v = ((yy - y0) / max(1.0, float(y1 - y0)) - 0.5) * 1.45
    dome = np.clip(1.0 - (u * u * 0.42 + v * v * 0.42), 0.15, 1.0)

    hmap = luma * (1.0 - dome_weight) + dome * dome_weight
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


def clamp_v2_saturation(rgb_f: np.ndarray, max_sat: float = 0.56) -> np.ndarray:
    """Keep AI-generated wall skins inside Oldshore V2 calibrated saturation envelope."""
    arr = np.clip(rgb_f / 255.0, 0.0, 1.0)
    mx = arr.max(axis=2, keepdims=True)
    mn = arr.min(axis=2, keepdims=True)
    sat = np.where(mx > 1e-4, (mx - mn) / np.maximum(mx, 1e-4), 0.0)
    over = sat > max_sat
    if not over.any():
        return rgb_f
    luma = (0.299 * arr[:, :, 0:1] + 0.587 * arr[:, :, 1:2] + 0.114 * arr[:, :, 2:3])
    factor = np.where(over, max_sat / np.maximum(sat, 1e-4), 1.0)
    desat = luma + (arr - luma) * factor
    return np.clip(desat * 255.0, 0.0, 255.0)


def pack_facade_skin(
    src_path: str,
    out_prefix: str,
    target_w: int = 404,
    target_h: int = 162,
    colors: int = 24,
    cutouts: list = None,
    crop_box: list = None,
    max_sat: float = 0.54,
):
    """Pack a full-wall straight-on architectural elevation into a 40 art px/m pixel facade skin
    with exact transparent alpha cutouts over 3D recessed window/door cavities."""
    im = Image.open(src_path).convert("RGB")
    if crop_box and len(crop_box) == 4:
        w0, h0 = im.size
        im = im.crop((
            int(round(crop_box[0] * w0)),
            int(round(crop_box[1] * h0)),
            int(round(crop_box[2] * w0)),
            int(round(crop_box[3] * h0)),
        ))
    small = im.resize((target_w, target_h), Image.Resampling.BOX)
    rgb_f = clamp_v2_saturation(np.asarray(small, dtype=np.float32), max_sat=max_sat)

    mask = np.ones((target_h, target_w), dtype=bool)
    luma_raw = 0.299 * rgb_f[:, :, 0] + 0.587 * rgb_f[:, :, 1] + 0.114 * rgb_f[:, :, 2]
    cutouts = cutouts or []
    for rect in cutouts:
        u0, v0, u1, v1 = rect[0], rect[1], rect[2], rect[3]
        dark_thresh = rect[4] if len(rect) >= 5 else None
        x0 = max(0, int(round(u0 * target_w)))
        x1 = min(target_w, int(round(u1 * target_w)))
        y0 = max(0, int(round(v0 * target_h)))
        y1 = min(target_h, int(round(v1 * target_h)))
        if dark_thresh is not None:
            # Flood-fill only the connected dark interior opening from its center so dark
            # rebar or shadow slits ABOVE a rolled shutter never get accidentally punched out!
            sub_dark = luma_raw[y0:y1, x0:x1] < float(dark_thresh)
            sh, sw = sub_dark.shape
            cy, cx = sh // 2, sw // 2
            hole = np.zeros((sh, sw), dtype=bool)
            dq = deque()
            for sy in range(max(0, cy - 3), min(sh, cy + 4)):
                for sx in range(max(0, cx - 3), min(sw, cx + 4)):
                    if sub_dark[sy, sx] and not hole[sy, sx]:
                        hole[sy, sx] = True
                        dq.append((sx, sy))
            while dq:
                px, py = dq.popleft()
                for nx, ny in ((px - 1, py), (px + 1, py), (px, py - 1), (px, py + 1)):
                    if 0 <= nx < sw and 0 <= ny < sh and sub_dark[ny, nx] and not hole[ny, nx]:
                        hole[ny, nx] = True
                        dq.append((nx, ny))
            mask[y0:y1, x0:x1] &= ~hole
        else:
            mask[y0:y1, x0:x1] = False

    q_rgb = quantize_foreground_only(rgb_f, mask, n_colors=colors)

    # Darken 1px masonry edge around interior cutouts so transitions into 3D window frames read crisp
    if cutouts:
        p = np.pad(mask, 1, mode="constant", constant_values=True)
        hole_rim = mask & (~(p[:-2, 1:-1] & p[2:, 1:-1] & p[1:-1, :-2] & p[1:-1, 2:]))
        ink = np.array([28.0, 24.0, 34.0], dtype=np.float32)
        q_rgb[hole_rim] = np.clip(q_rgb[hole_rim].astype(np.float32) * 0.52 + ink * 0.48, 0, 255).astype(np.uint8)

    rgba = np.zeros((target_h, target_w, 4), dtype=np.uint8)
    rgba[:, :, :3] = q_rgb
    rgba[:, :, 3] = np.where(mask, 255, 0)

    albedo_path = out_prefix + ".png"
    normal_path = out_prefix + "_normal.png"
    os.makedirs(os.path.dirname(os.path.abspath(albedo_path)), exist_ok=True)
    Image.fromarray(rgba, mode="RGBA").save(albedo_path)

    nrm = build_border_clean_normal(rgba[:, :, :3], mask, strength=2.45, dome_weight=0.0)
    nrm.save(normal_path)

    # Verify V2 saturation & non-empty opaque area
    fg_arr = rgba[mask][:, :3].astype(np.float32) / 255.0
    mx = fg_arr.max(axis=1)
    mn = fg_arr.min(axis=1)
    s_med = float(np.median(np.where(mx > 1e-4, (mx - mn) / np.maximum(mx, 1e-4), 0.0)))
    print(
        f"PACKED [facade_skin] {albedo_path}: size=({target_w}, {target_h}) "
        f"cutouts={len(cutouts)} fg_ratio={mask.mean():.2f} S_med={s_med:.3f}"
    )
    assert s_med <= max_sat, f"QA FAIL: facade saturation S_med={s_med:.3f} > {max_sat}"
    return {"size": (target_w, target_h), "cutouts": len(cutouts), "s_med": s_med}


def pack_prop(
    src_path: str,
    out_prefix: str,
    target_w: int = 54,
    colors: int = 20,
    erode_px: int = 3,
    mode: str = "prop",
):
    im = Image.open(src_path)
    cut = remove_backdrop(im, tol=34, erode_px=erode_px)
    arr = np.asarray(cut)
    ys, xs = np.where(arr[:, :, 3] > 128)
    crop = cut.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))

    th = max(16, int(round(target_w * crop.height / crop.width)))
    rgb_f, mask = alpha_weighted_downsample(crop, target_w, th, alpha_thresh=0.50)
    mask = clean_silhouette(mask)
    rgb_f = bleed_fill(rgb_f, mask & (rgb_f.sum(axis=2) > 0), iters=2)
    q_rgb = quantize_foreground_only(rgb_f, mask, n_colors=colors)
    final_rgb = apply_inward_sel_out(q_rgb, mask, mode=mode)

    h, w = mask.shape
    rgba = np.zeros((h + 2, w + 2, 4), dtype=np.uint8)
    rgba[1:-1, 1:-1, :3] = final_rgb
    rgba[1:-1, 1:-1, 3] = np.where(mask, 255, 0)

    albedo_path = out_prefix + ".png"
    normal_path = out_prefix + "_normal.png"
    os.makedirs(os.path.dirname(os.path.abspath(albedo_path)), exist_ok=True)
    Image.fromarray(rgba, mode="RGBA").save(albedo_path)

    full_mask = rgba[:, :, 3] > 128
    if mode == "wall_patch":
        nrm = build_border_clean_normal(rgba[:, :, :3], full_mask, strength=2.65, dome_weight=0.10)
    elif mode == "ruin_backdrop":
        nrm = build_border_clean_normal(rgba[:, :, :3], full_mask, strength=1.20, dome_weight=0.15)
    else:
        nrm = build_border_clean_normal(rgba[:, :, :3], full_mask, strength=1.85, dome_weight=0.48)
    nrm.save(normal_path)

    stats = qa_audit(rgba)
    print(
        f"PACKED [{mode}] {albedo_path}: size={stats['size']} fg={stats['fg_px']} "
        f"white_halo_px={stats['white_halo_px']} orphan_spikes={stats['orphan_spikes']}"
    )
    assert stats["white_halo_px"] == 0, f"QA FAIL: white_halo_px={stats['white_halo_px']} > 0"
    assert stats["orphan_spikes"] == 0, f"QA FAIL: orphan_spikes={stats['orphan_spikes']} > 0"
    return stats


def pack_manifest(manifest_path: str):
    data = json.load(open(manifest_path, "r", encoding="utf-8"))
    results = []
    for entry in data.get("assets", []):
        src = os.path.expandvars(entry["src"])
        out_prefix = os.path.expandvars(entry["out_prefix"])
        mode = str(entry.get("mode", "prop"))
        if mode == "facade_skin":
            results.append(pack_facade_skin(
                src,
                out_prefix,
                target_w=int(entry.get("width", 404)),
                target_h=int(entry.get("height", 162)),
                colors=int(entry.get("colors", 24)),
                cutouts=entry.get("cutouts", []),
                crop_box=entry.get("crop_box", None),
                max_sat=float(entry.get("max_sat", 0.54)),
            ))
        else:
            results.append(pack_prop(
                src,
                out_prefix,
                target_w=int(entry.get("width", 54)),
                colors=int(entry.get("colors", 20)),
                erode_px=int(entry.get("erode", 3)),
                mode=mode,
            ))
    print(f"MANIFEST PASS: {len(results)} assets packed cleanly.")


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("src", nargs="?", help="Input studio concept PNG")
    ap.add_argument("out_prefix", nargs="?", help="Output path prefix (writes <prefix>.png and <prefix>_normal.png)")
    ap.add_argument("--manifest", help="Batch JSON manifest of 2.5D scene assets")
    ap.add_argument("--mode", choices=["prop", "wall_patch", "facade_skin", "ruin_backdrop"], default="prop")
    ap.add_argument("--width", type=int, default=54, help="Target pixel width (~52 art px/m props, 40 art px/m facades)")
    ap.add_argument("--height", type=int, default=162, help="Target pixel height (facade_skin mode)")
    ap.add_argument("--colors", type=int, default=20, help="Foreground-only palette colors")
    ap.add_argument("--erode", type=int, default=3, help="High-res studio fringe erosion pixels")
    args = ap.parse_args()
    if args.manifest:
        pack_manifest(args.manifest)
    else:
        assert args.src and args.out_prefix, "Provide src and out_prefix, or --manifest"
        if args.mode == "facade_skin":
            pack_facade_skin(args.src, args.out_prefix, args.width, args.height, args.colors)
        else:
            pack_prop(args.src, args.out_prefix, args.width, args.colors, args.erode, args.mode)
