#!/usr/bin/env python3
"""Bakes DotGothic16 (SIL OFL) into a pixel-exact bitmap font.

Godot's outline rasteriser drops single-pixel features of this face (the dot
of every "i"), so the game ships a pre-rasterised BMFont instead. The glyph
set is ASCII, kana, a little punctuation and every other character that
appears in the game's scripts, so re-run this after adding Japanese text:

    python3 tools/make_font.py
"""
import glob
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
TTF = os.path.join(ROOT, "tools/font_src/DotGothic16-Regular.ttf")
OUT = os.path.join(ROOT, "assets/fonts/dotgothic16")

chars = set(chr(c) for c in range(32, 127))
chars |= set(chr(c) for c in range(0x3041, 0x3097))   # hiragana
chars |= set(chr(c) for c in range(0x30A1, 0x30FD))   # katakana
chars |= set("、。・「」『』…—–‘’“”×→←↑↓■□▲▼◆◇●○°§±")
for path in glob.glob(os.path.join(ROOT, "src/**/*.gd"), recursive=True):
    with open(path, encoding="utf-8") as fh:
        chars |= set(ch for ch in fh.read() if ord(ch) > 126 and not ch.isspace())

font = ImageFont.truetype(TTF, 16)
ascent, descent = font.getmetrics()
CELL_H = ascent + descent
glyphs = []
for ch in sorted(chars):
    adv = int(round(font.getlength(ch)))
    if adv <= 0:
        continue
    im = Image.new("1", (max(adv, 1) + 2, CELL_H), 0)
    d = ImageDraw.Draw(im)
    d.fontmode = "1"
    d.text((0, 0), ch, fill=1, font=font)
    box = im.getbbox()
    if box is None and ch != " ":
        continue  # not in the face
    glyphs.append((ch, adv, im))

# vertical extent actually used by the face
top, bottom = CELL_H, 0
for ch, adv, im in glyphs:
    box = im.getbbox()
    if box:
        top = min(top, box[1])
        bottom = max(bottom, box[3])
line_h = bottom - top
base = ascent - top

W = 512
x = y = 0
rows = []
for ch, adv, im in glyphs:
    w = adv
    if x + w + 1 > W:
        x = 0
        y += line_h + 1
    rows.append((ch, adv, im, x, y))
    x += w + 1
H = 1
while H < y + line_h + 1:
    H *= 2
atlas = Image.new("RGBA", (W, H), (255, 255, 255, 0))
lines = [
    'info face="DotGothic16" size=16 bold=0 italic=0 charset="" unicode=1 stretchH=100 smooth=0 aa=1 padding=0,0,0,0 spacing=1,1',
    "common lineHeight=%d base=%d scaleW=%d scaleH=%d pages=1 packed=0" % (line_h, base, W, H),
    'page id=0 file="dotgothic16.png"',
    "chars count=%d" % len(rows),
]
for ch, adv, im, gx, gy in rows:
    crop = im.crop((0, top, adv, bottom)).convert("L")
    rgba = Image.merge("RGBA", (crop.point(lambda v: 255), crop.point(lambda v: 255), crop.point(lambda v: 255), crop))
    atlas.paste(rgba, (gx, gy))
    lines.append("char id=%d x=%d y=%d width=%d height=%d xoffset=0 yoffset=0 xadvance=%d page=0 chnl=15" % (ord(ch), gx, gy, adv, line_h, adv))
atlas.save(OUT + ".png")
with open(OUT + ".fnt", "w", encoding="utf-8") as fh:
    fh.write("\n".join(lines) + "\n")
print("glyphs=%d line_h=%d base=%d atlas=%dx%d" % (len(rows), line_h, base, W, H))
