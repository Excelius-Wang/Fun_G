#!/usr/bin/env python3
"""Build 3x2 same-camera comparison board:
  Left : Pre-change T-1 (scenic terraces, uniform signage, lush greenery)
  Right: Plan C (reclaimed ruins, anti-symmetry patchwork, arid salt erosion, warm lived-in interiors)
"""
import os
import sys
from PIL import Image, ImageDraw, ImageFont


def load_font(size: int):
    for p in (
        "/usr/share/fonts/truetype/wqy/wqy-zenhei.ttc",
        "/usr/share/fonts/opentype/noto/NotoSansCJK-Bold.ttc",
        "/System/Library/Fonts/PingFang.ttc",
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
    ):
        if os.path.exists(p):
            try:
                return ImageFont.truetype(p, size)
            except Exception:
                pass
    return ImageFont.load_default()


def main() -> None:
    root = sys.argv[1] if len(sys.argv) > 1 else "desktop/build/plan-c-compare"
    before_dir = os.path.join(root, "before")
    after_dir = os.path.join(root, "after")
    out_path = os.path.join(root, "plan_c_compare.png")

    rows = [
        ("west.png", "西段：修理铺 × 中段望海通道 × 末班车面摊"),
        ("east.png", "东段：末班车面摊 × 路牌空地 × 配水站"),
        ("drive.png", "行车拉远：三店同框 × 水洼 × 海岸远景"),
    ]

    pad = 20
    header_h = 58
    lbl_h = 34
    cell_w, cell_h = 928, 522

    W = pad * 3 + cell_w * 2
    H = header_h + (lbl_h + cell_h + pad) * len(rows) + pad
    canvas = Image.new("RGB", (W, H), (18, 20, 26))
    dr = ImageDraw.Draw(canvas)
    f_title = load_font(26)
    f_lbl = load_font(18)

    dr.text(
        (pad, 15),
        "Oldshore《旧岸》方案 C 同机位对比（38° 正交 · Godot 4.8 Mobile · 左：旧 T-1 景区感 / 右：方案 C 旧骨新补）",
        fill=(246, 232, 204),
        font=f_title,
    )

    for r_idx, (fname, desc) in enumerate(rows):
        b_path = os.path.join(before_dir, fname)
        a_path = os.path.join(after_dir, fname)
        for c_idx, (path, tag, bg, fg, border) in enumerate([
            (b_path, f"改造前 T-1 · {desc}", (44, 46, 56), (210, 214, 224), (82, 86, 102)),
            (a_path, f"改造后 方案 C · {desc}", (56, 46, 38), (248, 232, 202), (184, 134, 86)),
        ]):
            if not os.path.exists(path):
                raise FileNotFoundError(f"Missing shot: {path}")
            x = pad + c_idx * (cell_w + pad)
            y_lbl = header_h + r_idx * (lbl_h + cell_h + pad)
            y_img = y_lbl + lbl_h
            dr.rectangle([x, y_lbl, x + cell_w, y_img], fill=bg)
            dr.text((x + 12, y_lbl + 6), tag, fill=fg, font=f_lbl)
            im = Image.open(path).convert("RGB").resize((cell_w, cell_h), Image.Resampling.LANCZOS)
            canvas.paste(im, (x, y_img))
            dr.rectangle([x, y_img, x + cell_w - 1, y_img + cell_h - 1], outline=border, width=2)

    canvas.save(out_path, optimize=True)
    print(f"SAVED PLAN-C COMPARISON BOARD: {out_path} ({canvas.size})")


if __name__ == "__main__":
    main()
