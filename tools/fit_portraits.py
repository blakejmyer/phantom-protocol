#!/usr/bin/env python3
"""Fits the hand-drawn link portraits to the game's portrait frame.

    python3 tools/fit_portraits.py   assets/portraits/src/<look>.png -> assets/portraits/<look>.png

Sources are 1-bit drawings of any size. Each is cropped to the frame's 60:68
shape around the face and reduced to 180x204 (three texels per interface
pixel), still pure black and white: shaders/link_portrait.gdshader adds the
colour and the interference. Looks with no drawing yet (KAGAMI, the generic
guard) keep the first frame of their old strip, enlarged to the same size.
"""
import os
import subprocess
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DIR = os.path.join(ROOT, "assets/portraits")
W, H = 180, 204
# look: (centre x, top, height) as fractions of the source, to frame the face
CROP = {
    "sena": (0.50, 0.04, 0.92), "oyama": (0.50, 0.0, 1.0), "moth": (0.50, 0.03, 0.94),
    "kurobe": (0.50, 0.0, 1.0), "ishimine": (0.50, 0.0, 0.98), "ceo": (0.50, 0.0, 1.0),
}
LEGACY = ["kagami", "patrol"]


def main():
    for look, (cx, top, hf) in CROP.items():
        im = Image.open(os.path.join(DIR, "src", look + ".png")).convert("L")
        ch = im.height * hf
        cw = ch * W / H
        x0 = min(max(0.0, im.width * cx - cw / 2), im.width - cw)
        box = (x0, im.height * top, x0 + cw, im.height * top + ch)
        out = im.resize((W, H), Image.BOX, box=box).point(lambda v: 255 if v > 118 else 0)
        out.save(os.path.join(DIR, look + ".png"))
        print("fitted", look)
    for look in LEGACY:
        old = subprocess.run(["git", "show", "origin/main:assets/portraits/%s.png" % look], cwd=ROOT, capture_output=True).stdout
        tmp = os.path.join(DIR, "src", look + "_strip.png")
        if old and not os.path.exists(tmp):
            open(tmp, "wb").write(old)
        im = Image.open(tmp).convert("L").crop((0, 0, 60, 68))
        im.point(lambda v: min(255, int(v * 1.9))).resize((W, H), Image.NEAREST).save(os.path.join(DIR, look + ".png"))
        print("kept", look)


if __name__ == "__main__":
    main()
