"""Cuts what still comes from a generated picture: the table by the bunk. Writes into godot/opening/art.
Usage: python3 layers.py . The source is in source/, 57 pixels = 1 metre of the picture.
Everything else is painted by paint_air.py, paint_shore.py and paint_flat.py or built by wall.gd, flat.gd, column.gd and town.gd."""
import os
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, "../../../godot/opening/art/table.png")

im = Image.open(os.path.join(HERE, "source/table.png")).convert("RGB").resize((704, 396), Image.Resampling.LANCZOS)
im.quantize(160, method=Image.Quantize.MEDIANCUT, dither=Image.Dither.NONE).convert("RGB").save(OUT, optimize=True)
print("table", im.size, os.path.getsize(OUT) // 1024, "KB")
