#!/usr/bin/env python3
"""Draws the game icon (pixel emblem: a half-cloaked figure in a scope ring)."""
import os
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
S = 64
im = Image.new("RGBA", (S, S), (7, 13, 14, 255))
d = ImageDraw.Draw(im)
# backdrop bands
for y in range(S):
    k = y / S
    d.line([(0, y), (S, y)], fill=(int(8 + 14 * k), int(18 + 30 * k), int(20 + 30 * k), 255))
# ring
d.ellipse([8, 8, 55, 55], outline=(127, 214, 194, 255), width=2)
d.ellipse([13, 13, 50, 50], outline=(40, 84, 80, 255), width=1)
# figure: head, shoulders, coat
fig = (214, 222, 214, 255)
d.rectangle([28, 18, 35, 25], fill=fig)
d.polygon([(22, 29), (41, 29), (44, 50), (19, 50)], fill=(60, 96, 98, 255))
d.rectangle([30, 29, 33, 50], fill=(232, 164, 60, 255))
# optical camo: dither away the right half
for y in range(14, 54):
    for x in range(32, 50):
        if (x + y) % 2 == 0 or (x > 40 and (x * 3 + y) % 3 != 0):
            k = y / S
            im.putpixel((x, y), (int(8 + 14 * k), int(18 + 30 * k), int(20 + 30 * k), 255))
# scan line
d.line([(6, 40), (57, 40)], fill=(232, 164, 60, 255))
im = im.resize((256, 256), Image.NEAREST)
im.save(os.path.join(ROOT, "icon.png"))
