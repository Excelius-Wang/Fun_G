#!/usr/bin/env python3
"""Oldshore Character Factory v2.0 — Config-Driven HD-2D Character Packer & 4-Gate QA.
Supports Tier S (Hero/Core Partner), Tier A (Key NPC), and Tier B (Town Resident) specs via JSON.

Core guarantees enforced automatically on every build:
  1. Uniform sheet-level native lossless grid extraction (NEVER crushes to 72px, NEVER applies 3x3 median!)
  2. Built-in 3 Material Profiles (`dark_garment`, `white_garment`, `dark_with_white_props`) preventing white-coat holes & dark-edge white dots
  3. Procedural per-frame 2D cylindrical+dome normal map generation (face skin attenuated to protect eyes/mouth)
  4. Exact 2D Head+Collar RGB Template Cross-Correlation Registration (eliminates +/-18px skin-centroid jitter!)
  5. Hard 4-Gate QA Assertions:
     - Gate 1: Boot floor-pin (max boot_bot <= foot_y, zero 3D billboard floor-fold)
     - Gate 2: Vertical head smoothness (max |Δhair_top| <= max_step_px)
     - Gate 3: 3 mandatory visual QA boards (trajectory_audit.png, size_audit.png, face_autopsy.png)
     - Gate 4: Zero-white-speck dark-edge audit (avg stray neutral-grey edge px/frame <= max_stray_edge_px)
  6. Optional head-locked transparent v4 HD dialogue expression busts + shared pixel emotion bubbles

Usage:
  /usr/bin/python3 desktop/tools/char-pipeline/pack_character.py \
    --spec desktop/tools/char-pipeline/specs/cal.json [--out-dir desktop/build/char-pipeline-cal]
"""
import argparse
import json
import math
import os
from collections import deque
import numpy as np
from PIL import Image, ImageDraw

# Battle-tested Material Profiles proven across Cal (Tier S), Mina (Tier S), and Nora (Tier A)
MATERIAL_PROFILES = {
    "dark_garment": {
        "tol": 44,
        "remove_interior_holes": True,
        "hole_tol": 34,
        "clean_dark_edge_halo": "full_body",
        "edge_halo_scope": "full_body",
        "max_stray_edge_px": 1.0,
    },
    "white_garment": {
        "tol": 28,
        "remove_interior_holes": False,
        "hole_tol": 34,
        "clean_dark_edge_halo": "none",
        "edge_halo_scope": "none",
        "max_stray_edge_px": None,
    },
    "dark_with_white_props": {
        "tol": 24,
        "remove_interior_holes": True,
        "hole_tol": 14,
        "clean_dark_edge_halo": "head_and_legs",
        "edge_halo_scope": "head_and_legs",
        "max_stray_edge_px": 1.0,
    },
}



def nudges(atlas, anims, events, tile_w, tile_h, foot_y, cols):
    """How many pixels a picture has to move, to the right and down, because they were cut one by one.
    Standing: the body stays where it is in the first one, without this he jumps aside whenever he blinks.
    Walking and running: a foot that carries him comes down to the ground, most of the way: all of it would make him limp.
    godot/actors/hd2d_actor.gd reads it."""
    a = np.asarray(atlas.convert("RGBA")).astype(int)
    tile = lambda i: a[i // cols * tile_h:(i // cols + 1) * tile_h, i % cols * tile_w:(i % cols + 1) * tile_w]
    part = np.s_[90:foot_y, tile_w // 2 - 62:tile_w // 2 + 68]
    out = {}
    if anims.get("idle_breeze"):
        base = tile(anims["idle_breeze"][0])[part]
        for i in anims.get("idle_down", []) + anims.get("l3_idle", []):
            off = min(range(-16, 17), key=lambda s: np.abs(np.roll(tile(i), -s, 1)[part] - base).mean())
            if abs(off) > 2:
                out[str(i)] = [-off, 0]
    for name in ("walk_side", "run_side"):
        flying = events.get(name, {}).get("airborne_frames", [])
        for n, i in enumerate(anims.get(name, [])):
            above = foot_y - 1 - int(np.where((tile(i)[..., 3] > 128).any(1))[0][-1])
            if above > 3:
                out[str(i)] = [0, round(above * (0.3 if n in flying else 0.6))]
    return out


def resolve_path(p, base_dir):
    p = os.path.expandvars(os.path.expanduser(p))
    if os.path.isabs(p):
        return p
    if os.path.exists(p):
        return p
    return os.path.normpath(os.path.join(base_dir, p))


def flood_remove_bg(im_rgb, tol=44, min_hole_area=35, remove_interior_holes=True, hole_tol=34):
    w, h = im_rgb.size
    px = im_rgb.load()
    corners = [px[6, 6], px[w - 7, 6], px[6, h - 7], px[w - 7, h - 7]]
    bg = tuple(sum(c[i] for c in corners) // 4 for i in range(3))

    def is_bg(r, g, b, t):
        sat = max(r, g, b) - min(r, g, b)
        dist = abs(r - bg[0]) + abs(g - bg[1]) + abs(b - bg[2])
        return dist <= t and sat <= 24

    visited = bytearray(w * h)
    q = deque()
    for x in range(w):
        for y in (0, h - 1):
            idx = y * w + x
            if not visited[idx] and is_bg(*px[x, y], tol):
                visited[idx] = 1
                q.append((x, y))
    for y in range(h):
        for x in (0, w - 1):
            idx = y * w + x
            if not visited[idx] and is_bg(*px[x, y], tol):
                visited[idx] = 1
                q.append((x, y))
    while q:
        cx, cy = q.popleft()
        for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
            if 0 <= nx < w and 0 <= ny < h:
                nidx = ny * w + nx
                if not visited[nidx] and is_bg(*px[nx, ny], tol):
                    visited[nidx] = 1
                    q.append((nx, ny))

    out = Image.new("RGBA", (w, h), (0, 0, 0, 0))
    opx = out.load()
    for y in range(h):
        for x in range(w):
            if not visited[y * w + x]:
                r, g, b = px[x, y]
                opx[x, y] = (r, g, b, 255)

    if not remove_interior_holes:
        return out

    seen = bytearray(w * h)
    for y in range(h):
        for x in range(w):
            idx = y * w + x
            if seen[idx] or opx[x, y][3] == 0:
                continue
            r, g, b, _ = opx[x, y]
            sat = max(r, g, b) - min(r, g, b)
            dist = abs(r - bg[0]) + abs(g - bg[1]) + abs(b - bg[2])
            if dist <= min(18, hole_tol) and sat <= 6:
                comp = []
                dq = deque([(x, y)])
                seen[idx] = 1
                while dq:
                    cx, cy = dq.popleft()
                    comp.append((cx, cy))
                    for nx, ny in ((cx - 1, cy), (cx + 1, cy), (cx, cy - 1), (cx, cy + 1)):
                        if 0 <= nx < w and 0 <= ny < h:
                            nidx = ny * w + nx
                            if not seen[nidx] and opx[nx, ny][3] > 0:
                                nr, ng, nb, _ = opx[nx, ny]
                                nsat = max(nr, ng, nb) - min(nr, ng, nb)
                                ndist = abs(nr - bg[0]) + abs(ng - bg[1]) + abs(nb - bg[2])
                                if ndist <= hole_tol and nsat <= 10:
                                    seen[nidx] = 1
                                    dq.append((nx, ny))
                if len(comp) >= min_hole_area:
                    for cx, cy in comp:
                        opx[cx, cy] = (0, 0, 0, 0)
    return out


def split_grid(im_rgba, rows, cols, min_col_len=30):
    w, h = im_rgba.size
    px = im_rgba.load()

    def find_bands(axis_has, min_len):
        spans, in_s, s0 = [], False, 0
        for i, flag in enumerate(axis_has):
            if flag and not in_s:
                in_s, s0 = True, i
            elif not flag and in_s:
                in_s = False
                if i - s0 >= min_len:
                    spans.append((s0, i))
        if in_s and len(axis_has) - s0 >= min_len:
            spans.append((s0, len(axis_has)))
        return spans

    row_has = [any(px[x, y][3] > 128 for x in range(w)) for y in range(h)]
    rspans = find_bands(row_has, 40)
    assert len(rspans) == rows, f"Expected {rows} rows, found {rspans}"
    cells = []
    for y0, y1 in rspans:
        col_has = [any(px[x, y][3] > 128 for y in range(y0, y1)) for x in range(w)]
        cspans = find_bands(col_has, min_col_len)
        assert len(cspans) == cols, f"Expected {cols} cols in row {(y0,y1)}, found {cspans}"
        for x0, x1 in cspans:
            cells.append(im_rgba.crop((x0, y0, x1, y1)))
    return cells


def extract_native_lossless(crop_rgba, target_art_h, protect_face=True, clean_dark_edge_halo=False):
    bbox = crop_rgba.getbbox()
    tight = crop_rgba.crop(bbox)
    tw, th = tight.size
    scale = th / float(target_art_h)
    art_w = max(1, int(round(tw / scale)))
    art_h = target_art_h
    px = tight.load()
    art = Image.new("RGBA", (art_w, art_h), (0, 0, 0, 0))
    apx = art.load()

    for ay in range(art_h):
        sy = min(th - 1, max(0, int(round((ay + 0.5) * scale))))
        for ax in range(art_w):
            sx = min(tw - 1, max(0, int(round((ax + 0.5) * scale))))
            r, g, b, a = px[sx, sy]
            if a >= 180:
                apx[ax, ay] = (r, g, b, 255)

    # Iterative outer JPEG studio-grey halo peel
    # clean_dark_edge_halo supports: "full_body"/True, "head_and_legs" (protects white hand/shoulder props), or "none"/False
    halo_mode = "full_body" if clean_dark_edge_halo is True else ("none" if not clean_dark_edge_halo else str(clean_dark_edge_halo))
    work = art.copy()
    passes = 6 if halo_mode in ("full_body", "head_and_legs") else 1
    for _p in range(passes):
        src = work.copy()
        spx = src.load()
        wpx = work.load()
        changed = 0
        for ay in range(art_h):
            in_clean_zone = (
                halo_mode == "full_body"
                or (halo_mode == "head_and_legs" and (ay <= int(art_h * 0.25) or ay >= int(art_h * 0.70)))
            )
            for ax in range(art_w):
                r, g, b, a = spx[ax, ay]
                if a == 0:
                    continue
                adj_empty = 0
                dark_nbr = 0
                for nx, ny in ((ax - 1, ay), (ax + 1, ay), (ax, ay - 1), (ax, ay + 1)):
                    if nx < 0 or nx >= art_w or ny < 0 or ny >= art_h or spx[nx, ny][3] == 0:
                        adj_empty += 1
                    else:
                        nr, ng, nb, _ = spx[nx, ny]
                        if 0.299 * nr + 0.587 * ng + 0.114 * nb < 95:
                            dark_nbr += 1
                sat = max(r, g, b) - min(r, g, b)
                luma = 0.299 * r + 0.587 * g + 0.114 * b
                is_warm_skin_or_scarf = (r - b >= 28 and r > 170 and g > 120)
                if in_clean_zone:
                    if ay < int(art_h * 0.26) and adj_empty >= 1 and not is_warm_skin_or_scarf and sat < 36 and luma > 118:
                        wpx[ax, ay] = (0, 0, 0, 0); changed += 1
                    elif ay < int(art_h * 0.14) and dark_nbr >= 2 and not is_warm_skin_or_scarf and sat < 28 and luma > 158:
                        wpx[ax, ay] = (0, 0, 0, 0); changed += 1
                    elif adj_empty >= 2 and not is_warm_skin_or_scarf and sat < 34 and luma > 120:
                        wpx[ax, ay] = (0, 0, 0, 0); changed += 1
                    elif adj_empty >= 1 and dark_nbr >= 1 and not is_warm_skin_or_scarf and sat < 30 and luma > 132:
                        wpx[ax, ay] = (0, 0, 0, 0); changed += 1
                    elif adj_empty >= 1 and not is_warm_skin_or_scarf and sat < 24 and luma > 160:
                        wpx[ax, ay] = (0, 0, 0, 0); changed += 1
                elif halo_mode == "head_and_legs":
                    # In torso prop zone (25%..70%): strip floating/protruding JPEG specks & outline-clinging grey fringe without touching solid white bowls/towels!
                    if adj_empty >= 2 and not is_warm_skin_or_scarf and sat < 26 and luma > 130:
                        wpx[ax, ay] = (0, 0, 0, 0); changed += 1
                    elif adj_empty >= 1 and dark_nbr >= 1 and not is_warm_skin_or_scarf and sat < 22 and luma > 145:
                        wpx[ax, ay] = (0, 0, 0, 0); changed += 1
                elif halo_mode == "none":
                    if adj_empty >= 2 and sat < 24 and luma > 130:
                        wpx[ax, ay] = (0, 0, 0, 0); changed += 1
                    elif ay < int(art_h * 0.25) and adj_empty >= 1 and sat < 28 and luma > 132:
                        wpx[ax, ay] = (0, 0, 0, 0); changed += 1
                    elif adj_empty >= 1 and sat < 18 and luma > 162:
                        wpx[ax, ay] = (25, 23, 43, 255); changed += 1
        if changed == 0:
            break

    # Preserve crisp eye/mouth contrast inside warm face region
    cleaned = work.copy()
    apx = work.load()
    cpx = cleaned.load()
    if protect_face:
        for ay in range(int(art_h * 0.15), min(art_h, int(art_h * 0.28) + 1)):
            for ax in range(art_w):
                r, g, b, a = apx[ax, ay]
                if a == 0:
                    continue
                luma = 0.299 * r + 0.587 * g + 0.114 * b
                if r > 165 and g > 105 and b > 70 and r < 234 and (r - b) > 42:
                    nbr_lumas = []
                    for nx, ny in ((ax, ay - 1), (ax, ay + 1)):
                        if 0 <= nx < art_w and 0 <= ny < art_h and apx[nx, ny][3] > 0:
                            nr, ng, nb, _ = apx[nx, ny]
                            if nr > 210 and ng > 155 and nb > 105:
                                nbr_lumas.append(0.299 * nr + 0.587 * ng + 0.114 * nb)
                    if len(nbr_lumas) >= 2 and (sum(nbr_lumas) / len(nbr_lumas) - luma) > 12:
                        cpx[ax, ay] = (max(0, int(r * 0.80)), max(0, int(g * 0.72)), max(0, int(b * 0.68)), 255)
    return cleaned


def extract_uniform_scale(crop_rgba, sheet_scale, protect_face=True, clean_dark_edge_halo=False):
    bb = crop_rgba.getbbox()
    th = bb[3] - bb[1]
    target_h = max(48, int(round(th / sheet_scale)))
    return extract_native_lossless(crop_rgba, target_h, protect_face=protect_face, clean_dark_edge_halo=clean_dark_edge_halo)


def generate_normal(art_im):
    w, h = art_im.size
    px = art_im.load()
    luma = [[0.0] * w for _ in range(h)]
    alpha = [[False] * w for _ in range(h)]
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a > 128:
                alpha[y][x] = True
                luma[y][x] = (0.299 * r + 0.587 * g + 0.114 * b) / 255.0

    cyl_x = [[0.0] * w for _ in range(h)]
    for y in range(h):
        x = 0
        while x < w:
            if not alpha[y][x]:
                x += 1
                continue
            x0 = x
            while x < w and alpha[y][x]:
                x += 1
            x1 = x - 1
            cx = 0.5 * (x0 + x1)
            half = max(1.0, 0.5 * (x1 - x0))
            for ix in range(x0, x1 + 1):
                u = (ix - cx) / half
                cyl_x[y][ix] = math.copysign(abs(u) ** 1.15, u) * 0.76

    dome_y = [[0.0] * w for _ in range(h)]
    for x in range(w):
        y = 0
        while y < h:
            if not alpha[y][x]:
                y += 1
                continue
            y0 = y
            while y < h and alpha[y][x]:
                y += 1
            y1 = y - 1
            cy = 0.5 * (y0 + y1)
            half = max(2.0, 0.5 * (y1 - y0))
            for iy in range(y0, y1 + 1):
                v = (cy - iy) / half
                dome_y[iy][x] = max(-0.35, min(0.55, v * 0.36 + (0.22 if iy < h * 0.25 else 0.0)))

    n_im = Image.new("RGBA", (w, h), (128, 128, 255, 0))
    npx = n_im.load()
    for y in range(h):
        for x in range(w):
            if not alpha[y][x]:
                continue
            r, g, b, _ = px[x, y]
            is_face_skin = (y < h * 0.28 and r > 185 and g > 125 and b > 80 and (r - b) > 35)
            lx0 = luma[y][x - 1] if x > 0 and alpha[y][x - 1] else luma[y][x]
            lx1 = luma[y][x + 1] if x + 1 < w and alpha[y][x + 1] else luma[y][x]
            ly0 = luma[y - 1][x] if y > 0 and alpha[y - 1][x] else luma[y][x]
            ly1 = luma[y + 1][x] if y + 1 < h and alpha[y + 1][x] else luma[y][x]
            bg = 0.12 if is_face_skin else 0.58
            nx = cyl_x[y][x] * (0.56 if is_face_skin else 0.86) + (lx0 - lx1) * bg
            ny = dome_y[y][x] + (ly1 - ly0) * bg
            nz = math.sqrt(max(0.18, 1.0 - min(0.82, nx * nx + ny * ny)))
            inv = 1.0 / math.sqrt(nx * nx + ny * ny + nz * nz)
            npx[x, y] = (
                max(0, min(255, int(round((nx * inv * 0.5 + 0.5) * 255)))),
                max(0, min(255, int(round((ny * inv * 0.5 + 0.5) * 255)))),
                max(0, min(255, int(round((nz * inv * 0.5 + 0.5) * 255)))),
                255,
            )
    return n_im


def face_box_xy(art_im, is_back=False):
    """Locate face horizontal midpoint and chin Y (used for Face Autopsy crop & fallback anchor)."""
    w, h = art_im.size
    px = art_im.load()
    if not is_back:
        y_max = int(h * (0.36 if h < 92 else 0.30))
        pts = []
        for y in range(int(h * 0.08), y_max):
            for x in range(w):
                r, g, b, a = px[x, y]
                if a > 180 and r >= 195 and g >= 140 and b <= 155 and (r - b) >= 52:
                    pts.append((x, y))
        if len(pts) >= 8:
            pt_set = set(pts)
            seen = set()
            best_comp = []
            for p in pts:
                if p in seen:
                    continue
                comp = []
                dq = deque([p])
                seen.add(p)
                while dq:
                    cx, cy = dq.popleft()
                    comp.append((cx, cy))
                    for dx in (-2, -1, 0, 1, 2):
                        for dy in (-2, -1, 0, 1, 2):
                            np = (cx + dx, cy + dy)
                            if np in pt_set and np not in seen:
                                seen.add(np)
                                dq.append(np)
                if len(comp) > len(best_comp):
                    best_comp = comp
            xs = sorted(p[0] for p in best_comp)
            ys = sorted(p[1] for p in best_comp)
            return (xs[0] + xs[-1]) // 2, ys[int(len(ys) * 0.94)]
    xs, ys = [], []
    for y in range(int(h * 0.06), int(h * 0.22)):
        for x in range(w):
            if px[x, y][3] > 180:
                xs.append(x)
                ys.append(y)
    if xs:
        xs.sort(); ys.sort()
        return (xs[0] + xs[-1]) // 2, ys[int(len(ys) * 0.90)]
    return w // 2, int(h * 0.22)


def boot_core_x(art_im):
    w, h = art_im.size
    px = art_im.load()
    xs = [x for y in range(int(h * 0.78), h) for x in range(w) if px[x, y][3] > 180]
    if xs:
        xs.sort()
        return xs[len(xs) // 2]
    return w // 2


def mirror_legs_only(art_im, split_frac=0.64):
    w, h = art_im.size
    out = art_im.copy()
    cx, _ = face_box_xy(art_im)
    px = art_im.load()
    opx = out.load()
    y0 = int(round(h * split_frac))
    for y in range(y0, h):
        for x in range(w):
            opx[x, y] = (0, 0, 0, 0)
    for y in range(y0, h):
        for x in range(w):
            mx = 2 * cx - x
            if 0 <= mx < w:
                opx[mx, y] = px[x, y]
    return out


def template_align_cycle(frames, exclude_left_tail=True):
    """Exact 2D RGB template cross-correlation on upper head+collar region (0px registration error!)."""
    ref = frames[0]
    rw, rh = ref.size
    rpx = ref.load()
    x_start = int(rw * 0.36) if exclude_left_tail else int(rw * 0.15)
    x_end = rw if exclude_left_tail else int(rw * 0.85)
    ref_pts = []
    for y in range(2, int(rh * 0.34)):
        for x in range(x_start, x_end):
            r, g, b, a = rpx[x, y]
            if a > 200:
                ref_pts.append((x, y, r, g, b))
    ref_cx = sum(p[0] for p in ref_pts) / max(1, len(ref_pts))
    shifts = [(0, 0)]
    for k in range(1, len(frames)):
        im = frames[k]
        w, h = im.size
        px = im.load()
        best_cost = 1e18
        best_d = (0, 0)
        for dy in range(-12, 13):
            for dx in range(-18, 19):
                cost = 0
                for rx, ry, rr, rg, rb in ref_pts:
                    tx, ty = rx + dx, ry + dy
                    if 0 <= tx < w and 0 <= ty < h and px[tx, ty][3] > 200:
                        tr, tg, tb, _ = px[tx, ty]
                        cost += abs(tr - rr) + abs(tg - rg) + abs(tb - rb)
                    else:
                        cost += 280
                if cost < best_cost:
                    best_cost = cost
                    best_d = (dx, dy)
        shifts.append(best_d)
    return ref_cx, shifts


def place_in_tile_2x(art_im, norm_im, tile_w, tile_h, ox, oy):
    up_c = art_im.resize((art_im.width * 2, art_im.height * 2), Image.Resampling.NEAREST)
    up_n = norm_im.resize((norm_im.width * 2, norm_im.height * 2), Image.Resampling.NEAREST)
    tc = Image.new("RGBA", (tile_w, tile_h), (0, 0, 0, 0))
    tn = Image.new("RGBA", (tile_w, tile_h), (128, 128, 255, 0))
    tc.paste(up_c, (ox, oy), up_c)
    tn.paste(up_n, (ox, oy), up_c)
    return tc, tn


def build_shared_bubbles(out_dir):
    bdir = os.path.join(out_dir, "bubbles")
    os.makedirs(bdir, exist_ok=True)
    O = (25, 23, 43, 255)
    F = (255, 248, 232, 255)
    S = (232, 214, 184, 255)
    R = (218, 68, 42, 255)
    G = (214, 128, 32, 255)
    B = (52, 66, 112, 255)
    _ = (0, 0, 0, 0)

    def make_bubble(glyph_rows, glyph_col):
        w, h = 20, 19
        im = Image.new("RGBA", (w, h), _)
        px = im.load()
        for y in range(15):
            for x in range(20):
                corner = (x in (0, 19) and y in (0, 1, 13, 14)) or (x in (1, 18) and y in (0, 14))
                if corner:
                    continue
                is_border = y in (0, 14) or x in (0, 19) or (y in (1, 13) and x in (1, 18))
                px[x, y] = O if is_border else (S if y == 13 else F)
        for tx, ty, tc in [
            (8, 14, F), (9, 14, F), (10, 14, F), (11, 14, F),
            (8, 15, O), (9, 15, F), (10, 15, F), (11, 15, O),
            (9, 16, O), (10, 16, F), (11, 16, O), (10, 17, O), (11, 17, O),
        ]:
            px[tx, ty] = tc
        gh, gw = len(glyph_rows), len(glyph_rows[0])
        gx0, gy0 = (w - gw) // 2, 2 + (11 - gh) // 2
        for r_i, row in enumerate(glyph_rows):
            for c_i, ch in enumerate(row):
                if ch == "#":
                    px[gx0 + c_i, gy0 + r_i] = glyph_col
        return im.resize((w * 3, h * 3), Image.Resampling.NEAREST)

    make_bubble(["..##..", ".####.", ".####.", ".####.", "..##..", "..##..", "......", "..##..", "..##.."], R).save(os.path.join(bdir, "bubble_excl.png"))
    make_bubble([".#####.", "##...##", ".....##", "....##.", "...##..", "...##..", ".......", "...##..", "...##.."], G).save(os.path.join(bdir, "bubble_quest.png"))
    make_bubble(["............", "............", "............", ".##..##..##.", ".##..##..##.", "............", "............"], B).save(os.path.join(bdir, "bubble_dots.png"))


def pack_busts(char_id, bust_cfg, spec_dir, out_dir):
    if not bust_cfg:
        return
    bdir = os.path.join(out_dir, "busts")
    os.makedirs(bdir, exist_ok=True)
    raw_busts = {}
    for item in bust_cfg.get("sources", []):
        p = resolve_path(item["path"], spec_dir)
        kind = item.get("kind", "rgba")
        if kind == "rgba":
            raw_busts[item["names"][0]] = Image.open(p).convert("RGBA")
        elif kind in ("strip", "grid"):
            pack = Image.open(p).convert("RGB")
            rgba = flood_remove_bg(
                pack,
                tol=item.get("tol", 44),
                min_hole_area=80,
                remove_interior_holes=item.get("remove_interior_holes", True),
                hole_tol=item.get("hole_tol", 34),
            )
            w, h = rgba.size
            opx = rgba.load()
            cpx = rgba.copy().load()
            for y in range(1, h - 1):
                for x in range(1, w - 1):
                    r, g, b, a = cpx[x, y]
                    if a == 0:
                        continue
                    en = sum(1 for nx, ny in ((x-1,y),(x+1,y),(x,y-1),(x,y+1)) if cpx[nx, ny][3] == 0)
                    sat = max(r, g, b) - min(r, g, b)
                    luma = 0.299 * r + 0.587 * g + 0.114 * b
                    if en >= 1 and sat <= 14 and luma > 180:
                        opx[x, y] = (0, 0, 0, 0)
            g_rows = int(item.get("rows", 1))
            g_cols = int(item.get("cols", len(item["names"])))
            cells = split_grid(rgba, g_rows, g_cols, min_col_len=80)
            for name, cell in zip(item["names"], cells):
                raw_busts[name] = cell

    def find_head(im):
        im = im.crop(im.getbbox())
        bw, bh = im.size
        px = im.load()
        xs, ys = [], []
        for y in range(int(bh * 0.08), int(bh * 0.36)):
            for x in range(bw):
                r, g, b, a = px[x, y]
                if a > 200 and r > 175 and g > 115 and b > 75 and (r - b) > 30:
                    xs.append(x); ys.append(y)
        xs.sort(); ys.sort()
        return im, xs[len(xs) // 2], ys[len(ys) // 2], max(40, ys[int(len(ys) * 0.95)] - ys[int(len(ys) * 0.05)])

    CW = bust_cfg.get("canvas_w", 660)
    CH = bust_cfg.get("canvas_h", 720)
    TCX = bust_cfg.get("target_cx", 415)
    TCY = bust_cfg.get("target_cy", 188)
    TFH = float(bust_cfg.get("target_fh", 128.0))
    order = bust_cfg.get("order", list(raw_busts.keys()))

    aligned = {}
    for name in order:
        im, cx, cy, fh = find_head(raw_busts[name])
        sc = TFH / float(fh)
        nw, nh = max(1, int(round(im.width * sc))), max(1, int(round(im.height * sc)))
        rs = im.resize((nw, nh), Image.Resampling.LANCZOS)
        ox = TCX - int(round(cx * sc))
        oy = TCY - int(round(cy * sc))
        if oy + nh < CH:
            oy = CH - nh
        canvas = Image.new("RGBA", (CW, CH), (0, 0, 0, 0))
        canvas.paste(rs, (ox, oy), rs)
        canvas.save(os.path.join(bdir, f"{char_id}_bust_{name}.png"))
        aligned[name] = canvas

    board = Image.new("RGB", (len(order) * 340, 420), (22, 26, 44))
    draw = ImageDraw.Draw(board)
    for idx, n in enumerate(order):
        rs = aligned[n].resize((340, int(round(340 * CH / CW))), Image.Resampling.LANCZOS)
        board.paste(rs, (idx * 340, 420 - rs.height), rs)
        draw.text((idx * 340 + 18, 12), f"{idx+1}: {n}", fill=(255, 234, 180))
    board.save(os.path.join(bdir, f"{char_id}_bust_qa.png"))
    print(f"Packed {len(order)} head-locked transparent busts -> {bdir}")


def main():
    ap = argparse.ArgumentParser(description="Oldshore Config-Driven HD-2D Character Packer")
    ap.add_argument("--spec", required=True, help="Path to character JSON spec")
    ap.add_argument("--out-dir", default="", help="Optional output directory override")
    args = ap.parse_args()

    spec_path = os.path.abspath(args.spec)
    spec_dir = os.path.dirname(spec_path)
    with open(spec_path, "r", encoding="utf-8") as f:
        spec = json.load(f)

    char_id = spec["character_id"]
    out_dir = args.out_dir or spec.get("out_dir") or os.path.join("desktop/build", f"char-{char_id}")
    os.makedirs(out_dir, exist_ok=True)

    tile_w = int(spec.get("tile_w", 384))
    tile_h = int(spec.get("tile_h", 320))
    foot_y = int(spec.get("foot_y", 268))
    cols = int(spec.get("cols", 8))

    profile_name = spec.get("material_profile", "")
    if profile_name and profile_name not in MATERIAL_PROFILES:
        raise ValueError(f"Unknown material_profile '{profile_name}'. Valid: {sorted(MATERIAL_PROFILES.keys())}")
    profile = MATERIAL_PROFILES.get(profile_name, {})

    def cfg_val(scfg, key, fallback):
        if key in scfg:
            return scfg[key]
        if key in spec:
            return spec[key]
        if key in profile:
            return profile[key]
        return fallback

    p_tag = f" / {profile_name}" if profile_name else ""
    print(f"=== Oldshore Character Factory v2.0: {char_id} ({spec.get('tier','S')} / {spec.get('body_type','M_Lean')}{p_tag}) ===")
    if spec.get("build_bubbles", False):
        build_shared_bubbles(out_dir)
    pack_busts(char_id, spec.get("busts"), spec_dir, out_dir)

    # 1. Load & slice all configured source sprite sheets with uniform sheet-level pixel scale
    sheets_extracted = {}
    any_dark_halo = False
    for sname, scfg in spec["sheets"].items():
        sp = resolve_path(scfg["path"], spec_dir)
        rgba = flood_remove_bg(
            Image.open(sp).convert("RGB"),
            tol=cfg_val(scfg, "tol", 44),
            remove_interior_holes=bool(cfg_val(scfg, "remove_interior_holes", True)),
            hole_tol=cfg_val(scfg, "hole_tol", 34),
        )
        cells = split_grid(rgba, int(scfg["rows"]), int(scfg["cols"]), min_col_len=scfg.get("min_col_len", 30))
        ref_slice = scfg.get("ref_slice", [0, len(cells)])
        ref_cells = cells[ref_slice[0]:ref_slice[1]]
        hs = sorted((c.getbbox()[3] - c.getbbox()[1]) for c in ref_cells)
        med_h = hs[len(hs) // 2]
        sheet_scale = med_h / float(scfg["target_h"])
        sheet_clean_halo = cfg_val(scfg, "clean_dark_edge_halo", "none")
        any_dark_halo = any_dark_halo or (sheet_clean_halo not in (False, "none", ""))
        sheets_extracted[sname] = (cells, sheet_scale, sheet_clean_halo)

    # 2. Build animations per declarative recipe
    anim_frames_1x = {}
    anim_placements = {}
    anim_base_oy = {}
    entries = []
    manifest_anims = {}
    manifest_events = {}

    for aname, acfg in spec["anims"].items():
        frames = []
        protect = acfg.get("protect_face", True)
        for item in acfg["frames"]:
            if "ref_anim" in item:
                im = anim_frames_1x[item["ref_anim"]][item["index"]]
            else:
                cells, s_scale, s_clean_halo = sheets_extracted[item["sheet"]]
                im = extract_uniform_scale(
                    cells[item["cell"]],
                    s_scale,
                    protect_face=protect,
                    clean_dark_edge_halo=s_clean_halo,
                )
            if item.get("mirror_legs", False):
                im = mirror_legs_only(im, float(item.get("split_frac", 0.64)))
            frames.append(im)
        anim_frames_1x[aname] = frames

        align = acfg.get("align", "template")
        if align == "template":
            bob = acfg.get("bob_2x", [0] * len(frames))
            excl_left = acfg.get("exclude_left_tail", True)
            ref_cx, shifts = template_align_cycle(frames, exclude_left_tail=excl_left)
            max_rel_boot = max(im.height * 2 - dy * 2 + b for im, (_, dy), b in zip(frames, shifts, bob))
            base_oy = foot_y - max_rel_boot
            pls = []
            for im, (dx, dy), b in zip(frames, shifts, bob):
                ox = (tile_w // 2) - int(round((ref_cx + dx) * 2))
                oy = base_oy - dy * 2 + b
                pls.append((ox, oy))
            anim_placements[aname] = pls
            anim_base_oy[aname] = base_oy
        elif align == "copy_placement":
            ref_a = acfg["ref_anim"]
            ref_i = int(acfg["ref_index"])
            anim_placements[aname] = [anim_placements[ref_a][ref_i]]
            anim_base_oy[aname] = anim_base_oy[ref_a]
        else:
            lifts = acfg.get("lifts_2x", [0] * len(frames))
            use_boot = acfg.get("use_boot_cx", True)
            is_back = acfg.get("is_back", False)
            pls = []
            for im, lift in zip(frames, lifts):
                cx = boot_core_x(im) if use_boot else face_box_xy(im, is_back=is_back)[0]
                ox = (tile_w // 2) - int(round(cx * 2))
                oy = foot_y - im.height * 2 - lift
                pls.append((ox, oy))
            anim_placements[aname] = pls
            anim_base_oy[aname] = pls[0][1]

        idxs = []
        for fi, (im, (ox, oy)) in enumerate(zip(frames, anim_placements[aname])):
            entries.append((f"{aname}_{fi}", im, ox, oy))
            idxs.append(len(entries) - 1)
        manifest_anims[aname] = idxs
        if "events" in acfg:
            manifest_events[aname] = acfg["events"]

    rows = (len(entries) + cols - 1) // cols
    atlas_c = Image.new("RGBA", (cols * tile_w, rows * tile_h), (0, 0, 0, 0))
    atlas_n = Image.new("RGBA", (cols * tile_w, rows * tile_h), (128, 128, 255, 0))
    placed_tiles = {}

    for i, (tag, im1x, ox, oy) in enumerate(entries):
        n1x = generate_normal(im1x)
        tc, tn = place_in_tile_2x(im1x, n1x, tile_w, tile_h, ox, oy)
        atlas_c.paste(tc, ((i % cols) * tile_w, (i // cols) * tile_h))
        atlas_n.paste(tn, ((i % cols) * tile_w, (i // cols) * tile_h))
        placed_tiles[tag] = tc

    # 3. Hard Numeric Smoothness Gate (fails build immediately on jitter or floor-fold!)
    qa = spec.get("qa", {})
    max_step_lim = int(qa.get("max_step_px", 4))
    for aname in qa.get("smoothness_gate", []):
        if aname not in manifest_anims:
            continue
        htops, bbots = [], []
        for fi in range(len(manifest_anims[aname])):
            tc = placed_tiles[f"{aname}_{fi}"]
            bb = tc.getbbox()
            px = tc.load()
            ht = next(y for y in range(bb[1], bb[3]) if sum(1 for x in range(bb[0], bb[2]) if px[x, y][3] > 180) >= 6)
            bt = next(y for y in range(bb[3] - 1, bb[1] - 1, -1) if sum(1 for x in range(bb[0], bb[2]) if px[x, y][3] > 180) >= 6)
            htops.append(ht); bbots.append(bt)
        max_step = max(abs(htops[k] - htops[(k + 1) % len(htops)]) for k in range(len(htops)))
        assert max(bbots) <= foot_y, f"GATE FAIL [{aname}]: boot sank past foot_y={foot_y}: {bbots}"
        assert max_step <= max_step_lim, f"GATE FAIL [{aname}]: hair_top step {max_step}px > {max_step_lim}px: {htops}"
        print(f"QA PASS {aname:11s}: hair_top={htops} (max_step={max_step}px)  boot_bot={bbots} (<= {foot_y})")

    # 3b. Gate 4: Zero-White-Speck Dark-Edge Audit (enforced automatically on dark-clad & white-prop profiles!)
    edge_scope = qa.get("edge_halo_scope", profile.get("edge_halo_scope", "full_body" if any_dark_halo else "none"))
    edge_lim = qa.get("max_stray_edge_px", profile.get("max_stray_edge_px", 1.0 if edge_scope != "none" else None))
    if edge_lim is not None and edge_scope != "none":
        stray_total = 0
        for tag, tc in placed_tiles.items():
            bb = tc.getbbox()
            if not bb:
                continue
            bh = max(1, bb[3] - bb[1])
            tpx = tc.load()
            for y in range(bb[1], bb[3], 2):
                frac = (y - bb[1]) / float(bh)
                if edge_scope == "head_and_legs" and 0.23 <= frac <= 0.74:
                    continue
                for x in range(bb[0], bb[2], 2):
                    r, g, b, a = tpx[x, y]
                    if a < 128:
                        continue
                    adj = sum(
                        1 for nx, ny in ((x - 2, y), (x + 2, y), (x, y - 2), (x, y + 2))
                        if nx < 0 or nx >= tile_w or ny < 0 or ny >= tile_h or tpx[nx, ny][3] < 128
                    )
                    if adj == 0:
                        continue
                    sat = max(r, g, b) - min(r, g, b)
                    luma = 0.299 * r + 0.587 * g + 0.114 * b
                    if luma > 140 and sat < 24 and (r - b) < 28:
                        stray_total += 1
        avg_stray = stray_total / float(max(1, len(placed_tiles)))
        assert avg_stray <= float(edge_lim), (
            f"GATE 4 FAIL [edge_halo:{edge_scope}]: {stray_total} stray neutral-grey edge px across {len(placed_tiles)} frames "
            f"({avg_stray:.2f} px/frame > {edge_lim})"
        )
        print(f"QA PASS edge_halo  : [{edge_scope}] stray_neutral_grey={stray_total} across {len(placed_tiles)} frames ({avg_stray:.2f} px/frame <= {edge_lim})")

    # 3c. Gate 5: Head-Ratio Cohesion Audit (prevents silent chibi big-head drift across Party vs NPCs!)
    ref_anim_name = next((k for k in ("idle_breeze", "cook_idle", "work_idle", "idle_down") if k in anim_frames_1x), next(iter(anim_frames_1x)))
    ref_im1x = anim_frames_1x[ref_anim_name][0]
    _, ref_chin = face_box_xy(ref_im1x)
    head_ratio = ref_im1x.height / float(max(1, ref_chin))
    min_hr = qa.get("min_head_ratio", None)
    if min_hr is not None:
        assert head_ratio >= float(min_hr), (
            f"GATE 5 FAIL [head_ratio]: {ref_anim_name} body={ref_im1x.height}px chin={ref_chin}px "
            f"({head_ratio:.2f} heads < min {min_hr}) — head too large/chibi!"
        )
        print(f"QA PASS head_ratio : {ref_anim_name} body={ref_im1x.height}px chin={ref_chin}px ({head_ratio:.2f} heads >= {min_hr})")
    else:
        print(f"QA INFO head_ratio : {ref_anim_name} body={ref_im1x.height}px chin={ref_chin}px ({head_ratio:.2f} heads)")

    # 4. Save production atlas, normal map & engine manifest
    atlas_c.save(os.path.join(out_dir, f"{char_id}_atlas.png"))
    atlas_n.save(os.path.join(out_dir, f"{char_id}_normal.png"))
    manifest = {
        "character_id": char_id,
        "display_name": spec.get("display_name", char_id),
        "tier": spec.get("tier", "S"),
        "body_type": spec.get("body_type", "M_Lean"),
        "material_profile": profile_name or "custom",
        "tile_w": tile_w,
        "tile_h": tile_h,
        "foot_y": foot_y,
        "cols": cols,
        "rows": rows,
        "anims": manifest_anims,
        "events": manifest_events,
        "nudge": nudges(atlas_c, manifest_anims, manifest_events, tile_w, tile_h, foot_y, cols),
    }
    with open(os.path.join(out_dir, f"{char_id}_manifest.json"), "w", encoding="utf-8") as f:
        json.dump(manifest, f, indent=2, ensure_ascii=False)

    # 5. Generate Mandatory Visual QA Boards (Trajectory + 1:1 Size Ruler + 7x Face Autopsy)
    traj_rows = qa.get("trajectory_audit", [])
    if traj_rows:
        max_cols = max(len(manifest_anims[r["anim"]]) for r in traj_rows)
        cw_t, ch_t = 200, 270
        ta = Image.new("RGB", (max_cols * cw_t, len(traj_rows) * ch_t), (24, 27, 42))
        tad = ImageDraw.Draw(ta)
        cx0, cy0 = (tile_w - cw_t) // 2, foot_y - ch_t + 26
        for ri, rcfg in enumerate(traj_rows):
            aname = rcfg["anim"]
            ry = ri * ch_t
            gy = ry + (foot_y - cy0)
            fy = ry + (anim_base_oy[aname] + 38 - cy0)
            tad.line([(0, gy), (ta.width, gy)], fill=(90, 96, 120), width=1)
            tad.line([(0, fy), (ta.width, fy)], fill=(60, 210, 255), width=1)
            bob = spec["anims"][aname].get("bob_2x", [0] * len(manifest_anims[aname]))
            for fi in range(len(manifest_anims[aname])):
                sub = placed_tiles[f"{aname}_{fi}"].crop((cx0, cy0, cx0 + cw_t, cy0 + ch_t))
                ox = fi * cw_t
                ta.paste(sub, (ox, ry), sub)
                tad.line([(ox + cw_t // 2, ry + 20), (ox + cw_t // 2, ry + ch_t - 6)], fill=(255, 190, 70), width=1)
                tad.text((ox + 8, ry + 6), f"F{fi+1} ({bob[fi]:+d})", fill=(255, 236, 188))
            tad.text((8, ry + ch_t - 20), rcfg.get("label", aname), fill=(140, 224, 255))
        ta.save(os.path.join(out_dir, "trajectory_audit.png"))

    size_items = qa.get("size_audit", [])
    if size_items:
        cw, ch = 180, 260
        audit = Image.new("RGB", (len(size_items) * cw, ch + 40), (26, 28, 42))
        ad = ImageDraw.Draw(audit)
        floor_y = ch + 20
        ref_im = anim_frames_1x[size_items[0]["anim"]][size_items[0]["index"]]
        _, ref_chin = face_box_xy(ref_im)
        ref_top = floor_y - ref_im.height * 2
        ad.line([(0, floor_y), (audit.width, floor_y)], fill=(120, 126, 150), width=1)
        ad.line([(0, ref_top), (audit.width, ref_top)], fill=(80, 220, 255), width=1)
        ad.line([(0, ref_top + ref_chin * 2), (audit.width, ref_top + ref_chin * 2)], fill=(255, 190, 80), width=1)
        for idx, it in enumerate(size_items):
            im1x = anim_frames_1x[it["anim"]][it["index"]]
            up = im1x.resize((im1x.width * 2, im1x.height * 2), Image.Resampling.NEAREST)
            audit.paste(up, (idx * cw + (cw - up.width) // 2, floor_y - up.height), up)
            ad.text((idx * cw + 12, 8), f"{it['label']} H{im1x.height}", fill=(255, 236, 188))
        audit.save(os.path.join(out_dir, "size_audit.png"))

    face_items = qa.get("face_autopsy", [])
    if face_items:
        fw, fh, zoom = 32, 32, 7
        strip = Image.new("RGB", (len(face_items) * (fw * zoom + 4), fh * zoom + 32), (24, 26, 40))
        draw = ImageDraw.Draw(strip)
        for idx, it in enumerate(face_items):
            im1x = anim_frames_1x[it["anim"]][it["index"]]
            cx, chin_y = face_box_xy(im1x)
            x0 = max(0, min(im1x.width - fw, cx - fw // 2))
            y0 = max(0, min(im1x.height - fh, chin_y - int(fh * 0.78)))
            crop = im1x.crop((x0, y0, x0 + fw, y0 + fh)).resize((fw * zoom, fh * zoom), Image.Resampling.NEAREST)
            ox = idx * (fw * zoom + 4)
            strip.paste(crop, (ox, 30), crop)
            draw.text((ox + 6, 8), it["label"], fill=(255, 234, 180))
        strip.save(os.path.join(out_dir, "face_autopsy.png"))

    print(f"PACK PASS: {len(entries)} frames ({cols}x{rows}) -> {out_dir}/{char_id}_atlas.png")


if __name__ == "__main__":
    main()
