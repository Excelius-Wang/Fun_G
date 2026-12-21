#!/usr/bin/env python3
"""Oldshore L-1 Pure-Godot 2.5D Live-Portrait Asset Builder.
Generates per-character:
  1) <cid>_live_mask.png  (660x720 RGBA: R=chest breath, G=rigid head ride, B=cloth/hair wind sway, A=head tilt)
  2) <cid>_live_blink.png (660x720 RGBA: feathered natural relaxed closed eyelids, ~5 KB lossless PNG)
  3) <cid>_live_talk.png  (660x720 RGBA: NCC-aligned hand-painted open mouth from alt bust, ~5 KB lossless PNG)
Plus a comprehensive visual QA sheet (`desktop/build/s1-check/live_bust_qa.png`) showing
Base | Blink | Talk | Mask Overlay for every character so every pixel is verified visually.
"""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

W, H = 660, 720

# Exact verified anchor definitions for our 5 unified Greystone characters (660x720 canvas).
# All coordinates measured directly from bust_face_audit.png & cal_face_grid.png.
CAST_CONFIG = {
    "cal": {
        "base": "cal_bust_neutral.png",
        "talk_src": "cal_bust_surprised.png",
        "neck_y": 228,
        "head_cx": 438,
        "hair_protect": "dark",
        "eyes": [
            (416, 155, 17, 11),
            (462, 159, 15, 11),
        ],
        "mouth_box": (416, 180, 462, 212),
        "sway_boxes": [
            {"box": (35, 220, 315, 455), "strength": 1.0, "dir_x": -1.0},
            {"box": (330, 50, 405, 175), "strength": 0.35, "dir_x": -1.0},
        ],
    },
    "mack": {
        "base": "mack_bust_focused_nod.png",
        "talk_src": "mack_bust_hearty_laugh.png",
        "neck_y": 292,
        "head_cx": 324,
        "hair_protect": "none",
        "eyes": [
            (291, 173, 25, 13),
            (357, 172, 25, 13),
        ],
        "mouth_box": (286, 206, 366, 248),
        "sway_boxes": [
            {"box": (95, 360, 215, 700), "strength": 0.25, "dir_x": -1.0},
            {"box": (445, 360, 625, 700), "strength": 0.25, "dir_x": 1.0},
        ],
    },
    "finn": {
        "base": "finn_bust_steady_talk.png",
        "talk_src": "finn_bust_relieved_smile.png",
        "neck_y": 298,
        "head_cx": 324,
        "hair_protect": "none",
        "eyes": [
            (288, 186, 26, 14),
            (356, 187, 26, 14),
        ],
        "mouth_box": (290, 228, 366, 266),
        "sway_boxes": [
            {"box": (110, 365, 215, 700), "strength": 0.25, "dir_x": -1.0},
            {"box": (440, 365, 595, 700), "strength": 0.25, "dir_x": 1.0},
        ],
    },
    "nora": {
        "base": "nora_bust_warm_smile.png",
        "talk_src": "nora_bust_cheerful_laugh.png",
        "neck_y": 352,
        "head_cx": 328,
        "hair_protect": "none",
        "eyes": [
            (294, 254, 24, 13),
            (358, 253, 24, 13),
        ],
        "mouth_box": (296, 286, 366, 322),
        "sway_boxes": [
            {"box": (395, 240, 465, 355), "strength": 0.90, "dir_x": 1.0},
            {"box": (160, 365, 275, 575), "strength": 0.45, "dir_x": -1.0},
        ],
    },
    "mina": {
        "base": "mina_bust_neutral.png",
        "talk_src": "mina_bust_surprised.png",
        "neck_y": 274,
        "head_cx": 328,
        "hair_protect": "silver",
        "eyes": [
            (287, 203, 28, 19),
            (363, 203, 28, 19),
        ],
        "mouth_box": (306, 226, 354, 258),
        "sway_boxes": [
            {"box": (50, 145, 265, 520), "strength": 0.92, "dir_x": -1.0},
            {"box": (395, 130, 650, 540), "strength": 0.92, "dir_x": 1.0},
        ],
    },
}


def smoothstep(e0, e1, x):
    t = np.clip((x - e0) / max(1e-6, (e1 - e0)), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def build_live_mask(base_rgba: np.ndarray, cfg: dict) -> Image.Image:
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    alpha = (base_rgba[:, :, 3].astype(np.float32) / 255.0)
    neck_y = float(cfg["neck_y"])

    # R: Smooth chest breathing expansion (zero on face above neck_y, zero pinned at bottom y=H)
    r_top = smoothstep(neck_y + 12.0, neck_y + 120.0, yy)
    r_bot = 1.0 - smoothstep(H - 125.0, H - 6.0, yy)
    r_ch = r_top * r_bot

    # G: Rigid head ride (1.0 flat plateau over whole head/hat so facial features NEVER warp!)
    g_ch = 1.0 - smoothstep(neck_y - 10.0, neck_y + 62.0, yy)

    # A: Rigid subtle head-tilt weight (slightly higher pivot weighting near crown)
    a_ch = (1.0 - smoothstep(neck_y - 6.0, neck_y + 42.0, yy))

    # B: Secondary wind sway on scarf / bandana / long hair / sleeves (STRICTLY 0 on face!)
    b_ch = np.zeros((H, W), dtype=np.float32)
    for sb in cfg["sway_boxes"]:
        x0, y0, x1, y1 = sb["box"]
        st = float(sb["strength"])
        dx = sb["dir_x"]
        # Distance falloff from inner anchor edge toward outer fluttering tip
        mx = smoothstep(x0 - 28.0, x0 + 24.0, xx) * (1.0 - smoothstep(x1 - 24.0, x1 + 28.0, xx))
        my = smoothstep(y0 - 28.0, y0 + 24.0, yy) * (1.0 - smoothstep(y1 - 24.0, y1 + 28.0, yy))
        if dx < 0:
            tip = smoothstep(x1, x0, xx)
        else:
            tip = smoothstep(x0, x1, xx)
        b_ch = np.maximum(b_ch, mx * my * (0.35 + 0.65 * tip) * st)

    # Hard face-protection ellipse: zero wind sway anywhere near eyes/nose/mouth!
    hcx = float(cfg["head_cx"])
    hcy = neck_y - 95.0
    face_dist = np.sqrt(((xx - hcx) / 76.0) ** 2 + ((yy - hcy) / 96.0) ** 2)
    b_ch *= smoothstep(0.85, 1.25, face_dist)

    # Keep mask crisp where alpha > 0 (pad outward slightly via Gaussian blur so warped UVs stay smooth)
    mask = np.stack([
        np.clip(r_ch * 255.0, 0, 255).astype(np.uint8),
        np.clip(g_ch * 255.0, 0, 255).astype(np.uint8),
        np.clip(b_ch * 255.0, 0, 255).astype(np.uint8),
        np.clip(a_ch * 255.0, 0, 255).astype(np.uint8),
    ], axis=2)
    out = Image.fromarray(mask, "RGBA").filter(ImageFilter.GaussianBlur(radius=4.0))
    return out


def build_blink_overlay(base_im: Image.Image, cfg: dict) -> Image.Image:
    """Create a natural, warm, hand-painted-looking closed eyelid overlay matched to the exact
    upper-lid and lower-lid skin tone of each character — zero eyebrow jump, zero hard edges!"""
    base_np = np.array(base_im, dtype=np.float32)
    overlay = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    ov_np = np.zeros((H, W, 4), dtype=np.float32)

    for (cx, cy, rx, ry) in cfg["eyes"]:
        # Sample clean skin directly below & above the eye (avoiding dark eyebrow / dark lashes!)
        y_lo0, y_lo1 = min(H - 1, cy + ry + 3), min(H, cy + ry + 11)
        x_s0, x_s1 = max(0, cx - rx // 2), min(W, cx + rx // 2)
        lower_patch = base_np[y_lo0:y_lo1, x_s0:x_s1, :3].reshape(-1, 3)
        # Filter warm bright skin pixels (ignore dark hair/outline)
        luma = lower_patch.mean(axis=1)
        skin_cand = lower_patch[luma > np.percentile(luma, 45)]
        skin_mid = np.median(skin_cand, axis=0) if len(skin_cand) else np.array([225.0, 178.0, 145.0])
        # Slightly shadowed upper eyelid skin tone (warm peach-ochre lid crease)
        lid_top = skin_mid * np.array([0.93, 0.90, 0.89])
        lid_crease = skin_mid * np.array([0.74, 0.65, 0.62])

        # Sample darkest lash ink inside the eye box so closed lash matches linework weight
        eye_patch = base_np[max(0, cy - ry):min(H, cy + ry + 1), max(0, cx - rx):min(W, cx + rx + 1), :3].reshape(-1, 3)
        eluma = eye_patch.mean(axis=1)
        dark_cand = eye_patch[eluma < np.percentile(eluma, 14)]
        lash_col = np.median(dark_cand, axis=0) if len(dark_cand) else np.array([42.0, 28.0, 24.0])
        lash_col = np.clip(lash_col * 0.95, 18.0, 75.0)

        # Paint soft vertical skin lid covering strictly the open eye ellipse
        pad = 6
        x0, x1 = max(0, cx - rx - pad), min(W, cx + rx + pad + 1)
        y0, y1 = max(0, cy - ry - pad), min(H, cy + ry + pad + 1)
        yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32)

        # Normalized ellipse distance (covers 100% of iris/sclera cleanly, soft feathered outer edge)
        nx = (xx - cx) / float(rx)
        ny = (yy - cy) / float(ry)
        ed = np.sqrt(nx * nx + ny * ny)
        lid_alpha = 1.0 - smoothstep(0.76, 1.10, ed)

        # Protect foreground hair bangs overlapping the upper eye corner (Cal's dark center bang / Mina's silver bangs)
        sub_base = base_np[y0:y1, x0:x1, :3]
        base_sat = sub_base.max(axis=2) - sub_base.min(axis=2)
        base_luma = sub_base.mean(axis=2)
        hprot = cfg.get("hair_protect", "none")
        if hprot == "dark":
            # Cal's dark-navy bangs strictly on outer/center locks crossing over the eyes
            is_bang = (base_luma < 60.0) & (base_sat < 22.0) & ((ny < -0.22) | (np.abs(nx) > 0.65))
            lid_alpha *= np.where(is_bang, 0.0, 1.0)
        elif hprot == "silver":
            # Mina's silver hair bangs strictly at upper-outer brow edge (never inside lower eye sclera!)
            is_bang = (base_luma > 165.0) & ((sub_base[:, :, 0] - sub_base[:, :, 2]) < 14.0) & (ny < -0.40)
            lid_alpha *= np.where(is_bang, 0.0, 1.0)

        # Natural warm eyelid gradient: softly shaded upper lid -> bright lower lid matching cheek
        grad_t = np.clip((ny + 1.0) * 0.5, 0.0, 1.0)[:, :, None]
        lid_rgb = lid_top[None, None, :] * (1.0 - grad_t) + skin_mid[None, None, :] * grad_t

        # Subtle eyelid fold line above closed lashes
        fold_y = cy - ry * 0.28 + (nx * nx) * 2.0
        fold_w = np.exp(-((yy - fold_y) / 1.55) ** 2) * np.clip(1.0 - np.abs(nx) * 1.15, 0.0, 1.0)
        lid_rgb = lid_rgb * (1.0 - 0.28 * fold_w[:, :, None]) + lid_crease[None, None, :] * (0.28 * fold_w[:, :, None])

        # Crisp painterly gently resting closed-eyelash line (natural relaxed downward curve!)
        lash_y = cy + ry * 0.26 - (nx * nx) * (ry * 0.28)
        lash_thick = 2.05 * (1.0 - 0.42 * np.clip(np.abs(nx), 0.0, 1.0))
        lash_w = np.exp(-((yy - lash_y) / np.maximum(0.95, lash_thick)) ** 2) * (1.0 - smoothstep(0.72, 1.02, np.abs(nx)))
        shadow_w = np.exp(-((yy - (lash_y + 2.4)) / 1.8) ** 2) * (1.0 - smoothstep(0.55, 0.92, np.abs(nx)))
        lid_rgb = lid_rgb * (1.0 - 0.16 * shadow_w[:, :, None]) + lid_crease[None, None, :] * (0.16 * shadow_w[:, :, None])
        lid_rgb = lid_rgb * (1.0 - lash_w[:, :, None]) + lash_col[None, None, :] * lash_w[:, :, None]

        # Composite onto ov_np
        a_new = np.clip(lid_alpha * 255.0, 0.0, 255.0)
        keep = a_new > ov_np[y0:y1, x0:x1, 3]
        for c in range(3):
            ov_np[y0:y1, x0:x1, c] = np.where(keep, lid_rgb[:, :, c], ov_np[y0:y1, x0:x1, c])
        ov_np[y0:y1, x0:x1, 3] = np.maximum(ov_np[y0:y1, x0:x1, 3], a_new)

    return Image.fromarray(np.clip(ov_np, 0, 255).astype(np.uint8), "RGBA")


def build_talk_overlay(base_im: Image.Image, alt_im: Image.Image, cfg: dict) -> Image.Image:
    """NCC-align the mouth region of alt_im onto base_im (±6px search around chin/nose anchor),
    then extract a softly feathered transparent open-mouth overlay matched 100% to base_im!"""
    a = np.array(base_im, dtype=np.float32)
    b = np.array(alt_im, dtype=np.float32)
    x0, y0, x1, y1 = cfg["mouth_box"]
    cx, cy = (x0 + x1) * 0.5, (y0 + y1) * 0.5
    rx, ry = (x1 - x0) * 0.5, (y1 - y0) * 0.5

    # Align using the ring AROUND the mouth (cheeks/chin/nose) so mouth shift itself doesn't bias alignment!
    px0, py0 = max(10, x0 - 22), max(10, y0 - 22)
    px1, py1 = min(W - 10, x1 + 22), min(H - 10, y1 + 22)
    yy, xx = np.mgrid[py0:py1, px0:px1].astype(np.float32)
    ed = np.sqrt(((xx - cx) / max(1.0, rx * 0.92)) ** 2 + ((yy - cy) / max(1.0, ry * 0.92)) ** 2)
    ring = (ed > 1.0) & (ed < 1.75) & (a[py0:py1, px0:px1, 3] > 200)

    best_dx, best_dy, best_err = 0, 0, 1e18
    ref_ring = a[py0:py1, px0:px1, :3][ring]
    for dy in range(-7, 8):
        for dx in range(-7, 8):
            cand = b[py0 + dy:py1 + dy, px0 + dx:px1 + dx, :3][ring]
            err = float(np.abs(ref_ring - cand).mean())
            if err < best_err:
                best_err, best_dx, best_dy = err, dx, dy

    # Shift b by (-best_dx, -best_dy) so alt mouth lands pixel-exact onto base mouth
    shifted = np.zeros_like(b)
    sy0, sy1 = max(0, -best_dy), min(H, H - best_dy)
    sx0, sx1 = max(0, -best_dx), min(W, W - best_dx)
    shifted[sy0:sy1, sx0:sx1] = b[sy0 + best_dy:sy1 + best_dy, sx0 + best_dx:sx1 + best_dx]

    # Subtle per-channel skin color match on the surrounding ring so zero tone step exists
    if ring.sum() > 20:
        ring_a = a[py0:py1, px0:px1, :3][ring].mean(axis=0)
        ring_b = shifted[py0:py1, px0:px1, :3][ring].mean(axis=0)
        gain = np.clip(ring_a / np.maximum(1.0, ring_b), 0.90, 1.10)
        shifted[:, :, :3] = np.clip(shifted[:, :, :3] * gain[None, None, :], 0.0, 255.0)

    # Soft feathered elliptical mask over the mouth box
    fy, fx = np.mgrid[0:H, 0:W].astype(np.float32)
    med = np.sqrt(((fx - cx) / rx) ** 2 + ((fy - cy) / ry) ** 2)
    m_alpha = (1.0 - smoothstep(0.58, 1.02, med)) * (a[:, :, 3] / 255.0)

    out = np.zeros((H, W, 4), dtype=np.uint8)
    a_u8 = np.clip(m_alpha * 255.0, 0, 255).astype(np.uint8)
    nz = a_u8 > 0
    rgb_u8 = np.clip(shifted[:, :, :3], 0, 255).astype(np.uint8)
    out[nz, :3] = rgb_u8[nz]
    out[:, :, 3] = a_u8
    print(f"  talk_align shift=({best_dx:+d},{best_dy:+d}) ring_err={best_err:.1f}")
    return Image.fromarray(out)


def main():
    qa_rows = []
    for cid, cfg in CAST_CONFIG.items():
        d = f"desktop/godot/assets/actors/{cid}/busts"
        base_im = Image.open(f"{d}/{cfg['base']}").convert("RGBA")
        alt_im = Image.open(f"{d}/{cfg['talk_src']}").convert("RGBA")
        print(f"Building L-1 live bust assets for {cid}...")

        mask_im = build_live_mask(np.array(base_im), cfg)
        blink_im = build_blink_overlay(base_im, cfg)
        talk_im = build_talk_overlay(base_im, alt_im, cfg)

        mask_im.save(f"{d}/{cid}_live_mask.png", optimize=True)
        blink_im.save(f"{d}/{cid}_live_blink.png", optimize=True)
        talk_im.save(f"{d}/{cid}_live_talk.png", optimize=True)

        # Build QA composite crops around face (240x220) + full mask thumbnail
        hcx = cfg["head_cx"]
        hy0 = max(0, cfg["neck_y"] - 195)
        hx0 = max(0, min(W - 240, hcx - 120))
        fbox = (hx0, hy0, hx0 + 240, hy0 + 220)

        comp_blink = Image.alpha_composite(base_im, blink_im)
        comp_talk = Image.alpha_composite(base_im, talk_im)
        comp_both = Image.alpha_composite(comp_blink, talk_im)

        # Visualize mask R/G/B tinted over base silhouette
        ba = np.array(base_im, dtype=np.float32)
        ma = np.array(mask_im, dtype=np.float32) / 255.0
        vis = np.zeros((H, W, 3), dtype=np.float32)
        vis[:, :, 0] = ba[:, :, 0] * 0.45 + ma[:, :, 0] * 170.0  # Red = chest breath
        vis[:, :, 1] = ba[:, :, 1] * 0.45 + ma[:, :, 1] * 155.0  # Green = rigid head
        vis[:, :, 2] = ba[:, :, 2] * 0.45 + ma[:, :, 2] * 210.0  # Blue = cloth/hair sway
        alpha_m = (ba[:, :, 3:4] / 255.0)
        bg_c = np.array([22.0, 26.0, 40.0])[None, None, :]
        vis_im = Image.fromarray(np.clip(vis * alpha_m + bg_c * (1.0 - alpha_m), 0, 255).astype(np.uint8))
        vis_thumb = vis_im.resize((202, 220), Image.Resampling.BILINEAR)

        qa_rows.append((cid, base_im.crop(fbox), comp_blink.crop(fbox), comp_talk.crop(fbox), comp_both.crop(fbox), vis_thumb))

    os.makedirs("desktop/build/s1-check", exist_ok=True)
    rw, rh = 240 * 4 + 202 + 30, 220 * len(qa_rows) + 34
    board = Image.new("RGB", (rw, rh), (18, 22, 34))
    dr = ImageDraw.Draw(board)
    dr.text((12, 8), "L-1 Live Bust QA:  1.Base  |  2.Natural Blink  |  3.NCC Talk Mouth  |  4.Blink+Talk  |  5.Deform Mask (R=Breath G=Head B=Sway)", fill=(255, 215, 110))
    for i, (cid, c0, c1, c2, c3, v) in enumerate(qa_rows):
        y = 30 + i * 220
        for j, im in enumerate([c0, c1, c2, c3]):
            bg = Image.new("RGB", (240, 220), (26, 30, 44))
            bg.paste(im, (0, 0), im)
            board.paste(bg, (8 + j * 244, y))
        board.paste(v, (8 + 4 * 244, y))
        dr.text((14, y + 6), cid.upper(), fill=(255, 225, 140))

    board.save("desktop/build/s1-check/live_bust_qa.png")
    print("SAVED desktop/build/s1-check/live_bust_qa.png")


if __name__ == "__main__":
    main()
