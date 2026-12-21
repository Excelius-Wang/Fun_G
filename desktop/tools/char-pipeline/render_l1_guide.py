#!/usr/bin/env python3
"""Oldshore L1 Motion Mother Machine (B-Type-8 Parameterized).
Reads CC0 Quaternius ual.bin and renders 38-deg orthographic color-coded 8-frame pose guides
calibrated per B-Type-8 archetype (with sleek bare-skull radius so anime hair never inflates!).

Usage:
  /usr/bin/python3 desktop/tools/char-pipeline/render_l1_guide.py \
    --body-type F_Youth --mode all --out-dir desktop/build/l1-motion-guide/F_Youth
"""
import argparse
import math
import os
import struct
from PIL import Image, ImageDraw

DEFAULT_UAL = "desktop/motion/exploration-v1/ual.bin"

# B-Type-8 Core Human Archetype Skeleton Parameters
# (h_scale: relative stature; sh_scale: shoulder breadth; hip_scale: hip width;
#  skull_r: bare skull radius tuned for anime hair volume; torso_r: chest radius;
#  idle_px: recommended native 1x pixel height in Greystone 2K dual-track standard)
ARCHETYPES = {
    "M_Lean":  {"h_scale": 1.00, "sh_scale": 1.00, "hip_scale": 1.00, "skull_r": 1.52, "torso_r": 1.55, "idle_px": 108},
    "F_Tall":  {"h_scale": 0.96, "sh_scale": 0.86, "hip_scale": 0.96, "skull_r": 1.46, "torso_r": 1.32, "idle_px": 104},
    "F_Youth": {"h_scale": 0.89, "sh_scale": 0.80, "hip_scale": 0.90, "skull_r": 1.44, "torso_r": 1.24, "idle_px": 96},
    "M_Stout": {"h_scale": 1.05, "sh_scale": 1.22, "hip_scale": 1.15, "skull_r": 1.56, "torso_r": 2.02, "idle_px": 114},
    "M_Mid":   {"h_scale": 0.98, "sh_scale": 1.02, "hip_scale": 1.02, "skull_r": 1.52, "torso_r": 1.62, "idle_px": 106},
    "F_Mid":   {"h_scale": 0.93, "sh_scale": 0.86, "hip_scale": 0.96, "skull_r": 1.46, "torso_r": 1.38, "idle_px": 100},
    "N_Elder": {"h_scale": 0.90, "sh_scale": 0.90, "hip_scale": 0.94, "skull_r": 1.48, "torso_r": 1.44, "idle_px": 98},
    "N_Child": {"h_scale": 0.68, "sh_scale": 0.72, "hip_scale": 0.76, "skull_r": 1.42, "torso_r": 1.10, "idle_px": 74},
}


class Vec3:
    __slots__ = ("x", "y", "z")
    def __init__(self, x=0.0, y=0.0, z=0.0):
        self.x, self.y, self.z = float(x), float(y), float(z)
    def __add__(self, o): return Vec3(self.x + o.x, self.y + o.y, self.z + o.z)
    def __sub__(self, o): return Vec3(self.x - o.x, self.y - o.y, self.z - o.z)
    def __mul__(self, s): return Vec3(self.x * s, self.y * s, self.z * s)
    def dot(self, o): return self.x * o.x + self.y * o.y + self.z * o.z
    def cross(self, o):
        return Vec3(self.y * o.z - self.z * o.y, self.z * o.x - self.x * o.z, self.x * o.y - self.y * o.x)
    def length(self): return math.sqrt(self.dot(self))
    def unit(self):
        l = self.length()
        return self * (1.0 / max(1e-8, l))


class Xform:
    __slots__ = ("x", "y", "z", "t")
    def __init__(self, x=None, y=None, z=None, t=None):
        self.x = x if x is not None else Vec3(1, 0, 0)
        self.y = y if y is not None else Vec3(0, 1, 0)
        self.z = z if z is not None else Vec3(0, 0, 1)
        self.t = t if t is not None else Vec3(0, 0, 0)
    def dir(self, v):
        return self.x * v.x + self.y * v.y + self.z * v.z
    def __call__(self, v):
        return self.dir(v) + self.t
    def __mul__(self, r):
        return Xform(self.dir(r.x), self.dir(r.y), self.dir(r.z), self(r.t))
    def pivot(self, at):
        return Xform(self.x, self.y, self.z, at - self.dir(at))


def rx(deg):
    a = math.radians(deg); c, s = math.cos(a), math.sin(a)
    return Xform(Vec3(1, 0, 0), Vec3(0, c, s), Vec3(0, -s, c))

def ry(deg):
    a = math.radians(deg); c, s = math.cos(a), math.sin(a)
    return Xform(Vec3(c, 0, -s), Vec3(0, 1, 0), Vec3(s, 0, c))

def rz(deg):
    a = math.radians(deg); c, s = math.cos(a), math.sin(a)
    return Xform(Vec3(c, s, 0), Vec3(-s, c, 0), Vec3(0, 0, 1))

def ease(x):
    x = max(0.0, min(1.0, x))
    return x * x * (3.0 - 2.0 * x)

def mixf(a, b, t):
    return a + (b - a) * t

def segment_xform(orig, end, target, tip):
    a = (end - orig).unit()
    b = (tip - target).unit()
    n = a.cross(b)
    denom = max(1e-5, 1.0 + a.dot(b))
    def rot(v):
        return v + n.cross(v) + n.cross(n.cross(v)) * (1.0 / denom)
    m = Xform(rot(Vec3(1, 0, 0)), rot(Vec3(0, 1, 0)), rot(Vec3(0, 0, 1)))
    m.t = target - m.dir(orig)
    return m


def load_ual(path):
    with open(path, "rb") as f:
        data = f.read()
    assert len(data) == 96 * 22 * 48, f"Unexpected ual.bin size: {len(data)}"
    samples = []
    off = 0
    for _ in range(96):
        joints = []
        for _ in range(22):
            vals = struct.unpack_from("<12f", data, off)
            off += 48
            joints.append(Xform(
                Vec3(vals[0], vals[1], vals[2]),
                Vec3(vals[3], vals[4], vals[5]),
                Vec3(vals[6], vals[7], vals[8]),
                Vec3(vals[9], vals[10], vals[11]),
            ))
        samples.append(joints)
    return samples


def build_rest(arch):
    hs = arch["h_scale"]
    ss = arch["sh_scale"]
    hp = arch["hip_scale"]
    return {
        "waist":    Vec3(0.0, 9.6 * hs, 0.0),
        "pelvis":   Vec3(0.0, 9.6 * hs, 0.0),
        "sp0":      Vec3(0.0, 10.7 * hs, 0.0),
        "sp1":      Vec3(0.0, 12.2 * hs, 0.0),
        "sp2":      Vec3(0.0, 13.8 * hs, 0.0),
        "neck":     Vec3(0.0, 14.8 * hs, 0.0),
        "head":     Vec3(0.0, 15.5 * hs, 0.0),
        "head_top": Vec3(0.0, 19.2 * hs, 0.0),
        "l_clav":   Vec3(0.7 * ss, 14.2 * hs, 0.0),
        "l_uparm":  Vec3(2.15 * ss, 14.0 * hs, 0.0),
        "l_loarm":  Vec3(4.0 * ss, 12.0 * hs, 0.1),
        "l_hand":   Vec3(5.6 * ss, 9.9 * hs, 0.0),
        "r_clav":   Vec3(-0.7 * ss, 14.2 * hs, 0.0),
        "r_uparm":  Vec3(-2.15 * ss, 14.0 * hs, 0.0),
        "r_loarm":  Vec3(-4.0 * ss, 12.0 * hs, 0.1),
        "r_hand":   Vec3(-5.6 * ss, 9.9 * hs, 0.0),
        "l_thigh":  Vec3(1.15 * hp, 9.3 * hs, 0.0),
        "l_calf":   Vec3(1.15 * hp, 5.1 * hs, -0.05),
        "l_foot":   Vec3(1.15 * hp, 1.1 * hs, 0.0),
        "l_toe":    Vec3(1.15 * hp, 0.3 * hs, -1.6 * hs),
        "r_thigh":  Vec3(-1.15 * hp, 9.3 * hs, 0.0),
        "r_calf":   Vec3(-1.15 * hp, 5.1 * hs, -0.05),
        "r_foot":   Vec3(-1.15 * hp, 1.1 * hs, 0.0),
        "r_toe":    Vec3(-1.15 * hp, 0.3 * hs, -1.6 * hs),
    }


def eval_pose(samples, rest, arch, mode_name, u):
    # mode_name: "walk" | "run" (heroic athletic ~24deg run, approved Cal standard!) | "jog" (gentle ~18deg run)
    hs = arch["h_scale"]
    raw_mode = 1 if mode_name == "walk" else 2
    n = 24
    idx = (24 + 24 * raw_mode) + int(round(n * u)) % n
    c = samples[idx]
    running = (raw_mode == 2)
    is_jog = (mode_name == "jog")
    u2m = 10.6 * hs
    s_ratio = u2m / 13.5
    sole_y = 1.1 * hs
    walk_model = 16.0 * hs
    run_model = (21.8 if is_jog else 25.5) * hs

    def rot(j):
        return Xform(c[j].x, c[j].y, c[j].z, Vec3(0, 0, 0))

    skin = {}
    def bind(name, par_name, r):
        p = rest[name]
        t = skin[par_name](p) - r.dir(p)
        skin[name] = Xform(r.x, r.y, r.z, t)

    raw_py = (c[0].t.y - 0.917) * u2m - 0.10 * s_ratio
    if is_jog:
        raw_py = (raw_py + 0.35 * hs) * 0.55 + 0.08 * hs
    base = Xform(t=Vec3(
        c[0].t.x * (13.55 * s_ratio),
        raw_py,
        (c[0].t.z - 0.053) * u2m - 0.12 * s_ratio,
    ))
    skin["waist"] = base
    skin["pelvis"] = base * rot(0).pivot(rest["pelvis"])
    if is_jog:
        bind("sp0", "pelvis", rx(8.0) * rot(1))
        bind("sp1", "sp0", rx(14.0) * rot(2))
        bind("sp2", "sp1", rx(20.0) * rot(3))
        bind("neck", "sp2", rx(10.0) * rot(4))
        bind("head", "neck", rx(14.0) * rot(5))
    else:
        bind("sp0", "pelvis", rx(0.0) * rot(1))
        bind("sp1", "sp0", rx(6.0) * rot(2))
        bind("sp2", "sp1", rx(15.0) * rot(3))
        bind("neck", "sp2", rx(8.0) * rot(4))
        bind("head", "neck", rx(20.0 if running else 14.0) * rot(5))

    up_ang = 40.0
    lo_ang = 40.0
    for h in (0, 1):
        side = "l" if h else "r"
        src = 6 if h else 14
        s = 1.0 if h else -1.0
        bind(f"{side}_clav", "sp2", rx(18.0 if is_jog else 15.0) * rot(src))
        bind(f"{side}_uparm", f"{side}_clav", rot(src + 1) * rz(s * up_ang))
        bind(f"{side}_loarm", f"{side}_uparm", rot(src + 2) * rz(s * lo_ang))
        bind(f"{side}_hand", f"{side}_loarm", rot(src + 3) * rz(s * lo_ang))

        a = c[src + 6].t
        foot_r = rot(src + 6)
        pelvis_pt = skin["pelvis"](rest[f"{side}_thigh"])
        l = (rest[f"{side}_calf"] - rest[f"{side}_thigh"]).length()
        k = (rest[f"{side}_foot"] - rest[f"{side}_calf"]).length()
        swing = ease((a.y - 0.16) / 0.22)
        step = (run_model / 3.47) if running else (walk_model / 1.30)
        z = a.z * mixf(step, u2m * (13.45 / 13.5), swing) + 0.27 * s_ratio
        if is_jog:
            z *= 0.88
        lift = max(0.0, min(a.y - 0.103, c[src + 7].t.y - 0.015)) * u2m * (0.78 if is_jog else 1.0)
        sole = max(
            sole_y,
            sole_y * foot_r.y.y + 2.2 * s_ratio * foot_r.z.y,
            sole_y * foot_r.y.y - 0.45 * s_ratio * foot_r.z.y,
        )
        ankle = Vec3(a.x * u2m * (12.0 / 13.5), sole + lift, z)
        d = ankle - pelvis_pt
        dist = max(0.6 * s_ratio, min(k + l - 0.02, d.length()))
        f_dir = d.unit()
        pole = c[src + 5].t - c[src + 4].t
        bend = pole - f_dir * f_dir.dot(pole)
        if bend.z > -0.02:
            fb = Vec3(s * 0.10, 0.0, -1.0)
            bend = fb - f_dir * f_dir.dot(fb)
        reach = (dist * dist + l * l - k * k) / (2.0 * dist)
        knee = pelvis_pt + f_dir * reach + bend.unit() * math.sqrt(max(0.0, l * l - reach * reach))
        skin[f"{side}_thigh"] = segment_xform(rest[f"{side}_thigh"], rest[f"{side}_calf"], pelvis_pt, knee)
        skin[f"{side}_calf"] = segment_xform(rest[f"{side}_calf"], rest[f"{side}_foot"], knee, ankle)
        skin[f"{side}_foot"] = Xform(foot_r.x, foot_r.y, foot_r.z, ankle - foot_r.dir(rest[f"{side}_foot"]))

    pts = {k: skin[k](rest[k]) for k in skin}
    pts["head_center"] = skin["head"](Vec3(0.0, 16.9 * hs, 0.0))
    pts["head_face"] = skin["head"](Vec3(0.0, 16.6 * hs, -1.55 * (arch["skull_r"] / 1.52)))
    pts["l_toe_pt"] = skin["l_foot"](rest["l_toe"])
    pts["r_toe_pt"] = skin["r_foot"](rest["r_toe"])
    return pts


def render_mannequin_cell(pts, arch, yaw_deg, cell_w=336, cell_h=378):
    squeeze = math.cos(math.radians(38.0))
    slant = math.sin(math.radians(38.0))
    cam = ry(yaw_deg)
    ppm = 13.8
    base_y = cell_h - 46
    hs = arch["h_scale"]
    tr = arch["torso_r"]
    sr = arch["skull_r"]

    def proj(v):
        p = cam.dir(v)
        sx = cell_w * 0.5 + p.x * ppm
        sy = base_y - (p.y * squeeze + p.z * slant) * ppm
        depth = p.y * slant - p.z * squeeze
        return sx, sy, depth

    prims = []
    def add_seg(a, b, r, col, outline=(25, 23, 40)):
        for k in range(3):
            t0, t1 = k / 3.0, (k + 1) / 3.0
            p0 = a + (b - a) * t0
            p1 = a + (b - a) * t1
            x0, y0, d0 = proj(p0)
            x1, y1, d1 = proj(p1)
            prims.append(((d0 + d1) * 0.5, "seg", x0, y0, x1, y1, r * ppm, col, outline))

    def add_ball(p, r, col, outline=(25, 23, 40)):
        x, y, d = proj(p)
        prims.append((d, "ball", x, y, r * ppm, col, outline))

    # Torso (Cobalt Blue)
    add_seg(pts["pelvis"], pts["sp1"], tr * 0.90, (56, 98, 178))
    add_seg(pts["sp1"], pts["sp2"], tr, (74, 122, 206))
    add_ball(pts["pelvis"], tr * 0.90, (48, 84, 156))
    add_seg(pts["l_uparm"], pts["r_uparm"], tr * 0.66, (86, 134, 218))

    # Sleek Head (Gold + Dark Visor)
    add_ball(pts["head_center"], sr, (242, 200, 88))
    add_ball(pts["head_face"], sr * 0.32, (46, 38, 66))

    arm_r = 0.68 * (0.45 + 0.55 * arch["sh_scale"])
    leg_r = 0.86 * (0.45 + 0.55 * arch["hip_scale"])

    # Near Right Arm (Bright Vermilion Red)
    add_seg(pts["r_uparm"], pts["r_loarm"], arm_r, (232, 86, 62))
    add_seg(pts["r_loarm"], pts["r_hand"], arm_r * 0.86, (246, 114, 84))
    add_ball(pts["r_hand"], arm_r * 0.82, (255, 168, 128))

    # Far Left Arm (Deep Maroon)
    add_seg(pts["l_uparm"], pts["l_loarm"], arm_r, (148, 42, 62))
    add_seg(pts["l_loarm"], pts["l_hand"], arm_r * 0.86, (168, 56, 76))
    add_ball(pts["l_hand"], arm_r * 0.82, (196, 98, 108))

    # Near Right Leg (Bright Emerald Green)
    add_seg(pts["r_thigh"], pts["r_calf"], leg_r, (62, 184, 118))
    add_seg(pts["r_calf"], pts["r_foot"], leg_r * 0.84, (82, 204, 138))
    add_seg(pts["r_foot"], pts["r_toe_pt"], leg_r * 0.82, (124, 224, 162))

    # Far Left Leg (Deep Forest Teal)
    add_seg(pts["l_thigh"], pts["l_calf"], leg_r, (30, 104, 92))
    add_seg(pts["l_calf"], pts["l_foot"], leg_r * 0.84, (42, 124, 110))
    add_seg(pts["l_foot"], pts["l_toe_pt"], leg_r * 0.82, (64, 148, 132))

    prims.sort(key=lambda item: item[0])
    im = Image.new("RGB", (cell_w, cell_h), (212, 212, 212))
    draw = ImageDraw.Draw(im)
    draw.line([(28, base_y), (cell_w - 28, base_y)], fill=(184, 184, 184), width=2)

    for item in prims:
        if item[1] == "seg":
            _, _, x0, y0, x1, y1, r, col, outl = item
            w_out = max(3, int(round(r * 2 + 5)))
            w_in = max(2, int(round(r * 2)))
            draw.line([(x0, y0), (x1, y1)], fill=outl, width=w_out)
            draw.ellipse([x0 - r - 2.5, y0 - r - 2.5, x0 + r + 2.5, y0 + r + 2.5], fill=outl)
            draw.ellipse([x1 - r - 2.5, y1 - r - 2.5, x1 + r + 2.5, y1 + r + 2.5], fill=outl)
            draw.line([(x0, y0), (x1, y1)], fill=col, width=w_in)
            draw.ellipse([x0 - r, y0 - r, x0 + r, y0 + r], fill=col)
            draw.ellipse([x1 - r, y1 - r, x1 + r, y1 + r], fill=col)
        else:
            _, _, x, y, r, col, outl = item
            draw.ellipse([x - r - 2.5, y - r - 2.5, x + r + 2.5, y + r + 2.5], fill=outl)
            draw.ellipse([x - r, y - r, x + r, y + r], fill=col)
    return im


def build_8frame_sheet(samples, rest, arch, mode_name, yaw_deg, out_path):
    sheet = Image.new("RGB", (1344, 756), (212, 212, 212))
    for i in range(8):
        pts = eval_pose(samples, rest, arch, mode_name, i / 8.0)
        cell = render_mannequin_cell(pts, arch, yaw_deg, 336, 378)
        sheet.paste(cell, ((i % 4) * 336, (i // 4) * 378))
    sheet.save(out_path)
    print(f"Saved L1 guide [{mode_name}] -> {out_path}")


def main():
    ap = argparse.ArgumentParser(description="Oldshore B-Type-8 L1 Motion Guide Generator")
    ap.add_argument("--body-type", default="M_Lean", choices=sorted(ARCHETYPES.keys()))
    ap.add_argument("--mode", default="all", choices=["walk", "run", "jog", "all"])
    ap.add_argument("--yaw", type=float, default=-74.0)
    ap.add_argument("--ual", default=DEFAULT_UAL)
    ap.add_argument("--out-dir", default="")
    args = ap.parse_args()

    out_dir = args.out_dir or os.path.join("desktop/build/l1-motion-guide", args.body_type)
    os.makedirs(out_dir, exist_ok=True)
    arch = ARCHETYPES[args.body_type]
    rest = build_rest(arch)
    samples = load_ual(args.ual)

    modes = ["walk", "run"] if args.mode == "all" else [args.mode]
    for m in modes:
        fname = f"l1_{args.body_type}_{m}_right_8f_guide.png"
        build_8frame_sheet(samples, rest, arch, m, args.yaw, os.path.join(out_dir, fname))
    print(f"Archetype {args.body_type}: recommended native idle height = {arch['idle_px']}px")


if __name__ == "__main__":
    main()
