#!/usr/bin/env python3
"""Paints the dialogue portraits as lit, painterly busts on a green link screen.

Each head is modelled as a height field (skull, brow, nose, lips, hair, collar),
lit hard from one side with cast shadows, inked with a few drawn lines, then
reduced to 60x68 and snapped to a short green ramp, in the manner of late-90s
radio portraits. Three frames per character: neutral, talking, blink.

    python3 tools/make_codec_portraits.py            -> build/portraits/<look>.png and sheet.png
    python3 tools/make_codec_portraits.py --install  -> also assets/portraits/<look>.png

Every face here is the game's own character, built from the numbers below.
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
W, H, S = 60, 68, 6
CX = 30.0
CY = 29.0
yy, xx = np.mgrid[0:H * S, 0:W * S]
XX = (xx + 0.5) / S
YY = (yy + 0.5) / S

RAMP = [(0.00, (4, 14, 11)), (0.16, (10, 38, 28)), (0.34, (22, 74, 54)), (0.52, (46, 118, 84)),
        (0.70, (88, 164, 118)), (0.86, (140, 206, 156)), (1.00, (196, 240, 200))]


# ---------------------------------------------------------------- helpers
def blur(a, r):
    sg = max(0.3, r * S)
    n = int(sg * 3) + 1
    k = np.exp(-(np.arange(-n, n + 1) / sg) ** 2 / 2)
    k /= k.sum()
    a = np.apply_along_axis(lambda v: np.convolve(np.pad(v, n, mode="edge"), k, mode="valid"), 0, a)
    return np.apply_along_axis(lambda v: np.convolve(np.pad(v, n, mode="edge"), k, mode="valid"), 1, a)


def gauss(cx, cy, sx, sy):
    return np.exp(-((XX - cx) / sx) ** 2 / 2 - ((YY - cy) / sy) ** 2 / 2)


class Layer:
    """An 8-bit drawing surface in portrait units, read back as 0..1."""

    def __init__(self, v=0):
        self.im = Image.new("L", (W * S, H * S), int(v * 255))
        self.d = ImageDraw.Draw(self.im)

    def poly(self, pts, v=1.0):
        self.d.polygon([(x * S, y * S) for x, y in pts], fill=int(v * 255))
        return self

    def ell(self, cx, cy, rx, ry, v=1.0):
        self.d.ellipse([(cx - rx) * S, (cy - ry) * S, (cx + rx) * S, (cy + ry) * S], fill=int(v * 255))
        return self

    def line(self, pts, v=0.0, w=0.5):
        self.d.line([(x * S, y * S) for x, y in pts], fill=int(v * 255), width=max(1, int(round(w * S))), joint="curve")
        return self

    def arr(self):
        return np.asarray(self.im, dtype=np.float64) / 255.0


def sym(pts):
    return [(2 * CX - x, y) for x, y in pts][::-1]


def curve(p0, p1, p2, n=10):
    out = []
    for i in range(n + 1):
        t = i / n
        out.append(((1 - t) ** 2 * p0[0] + 2 * t * (1 - t) * p1[0] + t * t * p2[0],
                    (1 - t) ** 2 * p0[1] + 2 * t * (1 - t) * p1[1] + t * t * p2[1]))
    return out


# ---------------------------------------------------------------- the cast
BASE = {
    "fem": True, "w": 13.0, "taper": 0.60, "tp": 1.5, "chin": 0.0, "yaw": 0.6, "tilt": 0.0, "light": -1,
    "eye_h": 1.45, "eye_w": 2.9, "eye_tilt": 0.25, "iris": 0.34, "brow": 0.85, "brow_tilt": 0.5, "brow_v": 0.25,
    "nose": 0.0, "nose_w": 1.0, "mw": 1.0, "lip": 0.70, "age": 0, "skin": 0.86,
    "hair": 0.3, "neck": 5.2, "glasses": None, "phones": False, "helmet": False, "blank": False,
    "cloth": 0.4, "bg": 0.40,
}

CAST = {
    "sena": {"hair": 0.97, "yaw": 0.7, "tilt": -3.0, "eye_h": 1.5, "iris": 0.42, "brow_v": 0.55, "cloth": 0.62,
             "brow_tilt": 0.35, "bg": 0.26, "side": 0.7},
    "oyama": {"hair": 0.72, "yaw": -0.5, "light": 1, "age": 2, "eye_h": 1.05, "eye_tilt": 0.0, "brow_tilt": 0.8,
              "taper": 0.52, "lip": 0.74, "glasses": "rect", "skin": 0.80, "cloth": 0.30, "mw": 1.05, "bg": 0.30},
    "moth": {"hair": 0.20, "yaw": -0.4, "tilt": 4.0, "light": 1, "eye_h": 1.75, "eye_w": 3.1, "iris": 0.40,
             "brow_tilt": 0.1, "taper": 0.56, "w": 13.3, "nose": -0.8, "phones": True, "cloth": 0.50, "lip": 0.76,
             "bg": 0.50},
    "kurobe": {"fem": False, "hair": 0.10, "yaw": 0.9, "tilt": 2.0, "w": 13.0, "taper": 0.50, "tp": 2.2, "chin": 1.5,
               "eye_h": 1.05, "eye_tilt": -0.1, "iris": 0.16, "brow": 1.9, "brow_tilt": 1.5, "brow_v": 0.04, "side": 0.62, "scar": True,
               "nose": 0.8, "nose_w": 1.2, "mw": 1.15, "lip": 0.86, "age": 1, "skin": 0.78, "neck": 6.6,
               "cloth": 0.12, "bg": 0.50},
    "ishimine": {"hair": 0.36, "yaw": 0.4, "tilt": -2.0, "age": 1, "eye_h": 1.3, "eye_tilt": 0.1, "brow_tilt": -0.3,
                 "taper": 0.55, "glasses": "round", "side": 0.66, "cloth": 0.92, "lip": 0.74, "bg": 0.34},
    "kagami": {"blank": True, "hair": 0.0, "yaw": 0.0, "skin": 0.92, "taper": 0.58, "w": 12.4, "cloth": 0.92,
               "neck": 4.4, "bg": 0.16, "zoom": 1.12},
    "ceo": {"fem": False, "hair": 0.62, "yaw": -0.7, "light": 1, "w": 14.8, "taper": 0.30, "tp": 2.6, "chin": 1.0,
            "eye_h": 1.0, "eye_tilt": -0.2, "iris": 0.22, "brow": 1.7, "brow_tilt": 0.6, "brow_v": 0.42, "side": 0.6,
            "nose": 0.5, "nose_w": 1.35, "mw": 1.2, "lip": 0.86, "age": 2, "skin": 0.80, "neck": 7.6,
            "glasses": "rect", "cloth": 0.18, "bg": 0.42},
    "patrol": {"fem": False, "hair": 0.1, "yaw": 0.5, "w": 13.6, "taper": 0.40, "tp": 2.2, "chin": 1.2,
               "eye_h": 0.9, "brow": 1.3, "nose_w": 1.2, "mw": 1.1, "lip": 0.86, "skin": 0.74, "neck": 6.6,
               "helmet": True, "side": 0.6, "cloth": 0.30, "bg": 0.46},
}

ORDER = ["sena", "oyama", "moth", "kurobe", "ishimine", "kagami", "ceo", "patrol"]


def strands(lay_hi, lay_lo, guides, rnd, n=7, spread=1.2, w=0.35):
    """Brush hair in along guide curves: light strokes on one layer, dark on another."""
    for p0, p1, p2 in guides:
        for _ in range(n):
            o = rnd.uniform(-spread, spread)
            o2 = rnd.uniform(-spread, spread) * 1.4
            pts = curve((p0[0] + o * 0.5, p0[1]), (p1[0] + o, p1[1] + rnd.uniform(-1, 1)), (p2[0] + o2, p2[1] + rnd.uniform(-1.2, 1.2)))
            (lay_hi if rnd.random() < 0.5 else lay_lo).line(pts, 1.0, w * rnd.uniform(0.7, 1.5))


def hair_shapes(name, c, rnd):
    """(back mask, front mask, guides) for the hair, in portrait units."""
    back, front = Layer(), Layer()
    g = []
    L = lambda pts: pts + sym(pts)  # noqa: E731
    if name == "sena":
        # white, chopped at the jaw, a blunt fringe
        back.poly(L([(30, 4.5), (22, 5.5), (15.5, 10), (12.5, 18), (12, 28), (11, 37), (12.5, 45), (10.5, 51), (14.5, 48.5),
                     (15, 53), (18, 47), (20, 40)]))
        front.poly([(16, 14), (22, 8.5), (30, 7.5), (38, 8.5), (44, 14), (44.6, 24.6), (41.5, 23.6), (40.8, 25.0), (36, 24.2),
                    (35.4, 25.2), (30.5, 24.4), (29.6, 25.4), (24.5, 24.3), (23.8, 25.2), (19.5, 23.8), (18.6, 25.0), (15.4, 24.6)])
        for sgn in (-1, 1):
            x = CX + sgn * 13.2
            front.poly([(x - 1.9, 22), (x + 2.3, 22), (x + 2.0 - sgn * 0.6, 34), (x + 0.4 * sgn, 43), (x - 1.2 - sgn, 37)])
        for i in range(9):
            x = 16 + i * 3.5
            g.append(((30 + (x - 30) * 0.35, 8), (x, 15), (x + rnd.uniform(-0.5, 0.5), 24.5)))
        for sgn in (-1, 1):
            for k in range(4):
                x = CX + sgn * (12.5 + k * 1.3)
                g.append(((CX + sgn * 8, 8), (x + sgn * 2, 22), (x - sgn * 0.5, 47 + k)))
    elif name == "oyama":
        # long, grey, parted in the middle, past the shoulders
        back.poly(L([(30, 4.8), (23, 5.5), (16.5, 10), (13.5, 19), (13, 30), (11.5, 44), (10, 58), (9, 68), (22, 68), (21, 50)]))
        for sgn in (-1, 1):
            front.poly([(CX, 8.2), (CX + sgn * 6, 8.5), (CX + sgn * 12, 13), (CX + sgn * 14.6, 22), (CX + sgn * 15.4, 34),
                        (CX + sgn * 14.6, 46), (CX + sgn * 12.6, 44), (CX + sgn * 12.4, 30), (CX + sgn * 10.6, 20),
                        (CX + sgn * 5, 13.5), (CX + sgn * 0.3, 11.5)])
            for k in range(5):
                x = CX + sgn * (11.5 + k * 1.2)
                g.append(((CX + sgn * 1, 8), (x + sgn * 2, 22), (x - sgn * 0.6, 60 + k * 2)))
    elif name == "moth":
        # a dark bob with a ragged fringe, under headphones
        back.poly(L([(30, 4.6), (22, 5.5), (15, 10.5), (12.5, 19), (12.2, 30), (12.8, 40), (15, 45.5), (17, 41), (19.5, 44)]))
        front.poly([(15.6, 15), (21, 8.6), (30, 7.6), (39, 8.6), (44.4, 15), (44.8, 26), (42.5, 22.4), (40.5, 25.6), (38, 22.6),
                    (35.5, 25.8), (33, 22.8), (30.2, 26.0), (27.6, 22.6), (25, 25.6), (22.4, 22.4), (20, 25.4), (17.8, 22.6), (15.2, 26.5)])
        for sgn in (-1, 1):
            x = CX + sgn * 13.4
            front.poly([(x - 1.8, 22), (x + 2.0, 22), (x + 1.6, 36), (x - sgn * 0.4, 41.5), (x - 1.6, 35)])
        for i in range(9):
            x = 16 + i * 3.5
            g.append(((30 + (x - 30) * 0.35, 8), (x, 15), (x + rnd.uniform(-1, 1), 25)))
        for sgn in (-1, 1):
            for k in range(3):
                x = CX + sgn * (12.6 + k * 1.2)
                g.append(((CX + sgn * 8, 8), (x + sgn * 2, 22), (x, 42)))
    elif name in ("kurobe", "ceo"):
        # combed straight back; the CEO's is grey and going at the temples
        up = 0.0 if name == "kurobe" else 1.6
        wd = c["w"] + 1.4
        back.poly(L([(30, 5.2), (23, 5.8), (CX - wd + 2.5, 10.5), (CX - wd, 19), (CX - wd + 0.2, 27), (CX - wd + 1.6, 27), (CX - wd + 2.0, 21)]))
        front.poly([(CX - wd + 1.0, 21.5), (CX - wd + 1.2, 14), (CX - 8, 8.0), (CX, 6.8), (CX + 8, 8.0), (CX + wd - 1.2, 14), (CX + wd - 1.0, 21.5),
                    (CX + wd - 3.2, 15.5 - up), (CX + 6.5, 12.6 - up), (CX + 1.5, 13.6 - up * 0.6), (CX - 4, 12.0 - up), (CX - wd + 3.4, 15.5 - up)])
        for i in range(10):
            x = CX - 11 + i * 2.4
            g.append(((x * 0.9 + 3, 13.2), (x, 9.5), (x * 0.8 + 6 + c["yaw"] * 2, 6.0)))
    elif name == "ishimine":
        # drawn back into a bun, a few loose strands
        back.ell(CX + 3.5, 6.0, 6.2, 4.6)
        back.poly(L([(30, 6.2), (23, 6.8), (17, 11), (14.6, 19), (14.4, 27), (16.0, 27.5), (16.6, 21)]))
        front.poly([(15.2, 22), (15.6, 14.5), (21, 9.0), (30, 7.8), (39, 9.0), (44.4, 14.5), (44.8, 22), (42.6, 16.5), (37.5, 12.8),
                    (30.5, 14.2), (25.5, 12.4), (18.6, 15.6), (16.6, 21)])
        front.poly([(17.6, 16), (19.0, 16), (17.8, 30), (16.6, 36), (16.4, 26)])
        for i in range(10):
            x = CX - 11 + i * 2.4
            g.append(((x, 14.0), (x * 0.95 + 1.6, 10), (CX + 3 + (x - CX) * 0.3, 6.5)))
    return back.arr(), front.arr(), g


def render(name, frame, seed=0):
    c = dict(BASE)
    c.update(CAST[name])
    rnd = random.Random(sum(ord(ch) for ch in name) * 7 + 1)
    fem = c["fem"]
    lt = c["light"]
    cx = CX
    fx = c["yaw"] * 2.2                     # features slide with the turn of the head
    chin = CY + 18.0 + c["chin"]

    h = np.zeros_like(XX)
    alb = np.zeros_like(XX)
    part = np.zeros_like(XX)                 # 0 backdrop, 1 anything painted

    def put(mask, height, albedo):
        nonlocal h, alb, part
        m = mask > 0.5
        h = np.where(m, height, h)
        alb = np.where(m, albedo, alb)
        part = np.where(m, 1.0, part)

    hb, hf, guides = hair_shapes(name, c, rnd) if not (c["helmet"] or c["blank"]) else (np.zeros_like(XX), np.zeros_like(XX), [])
    hair_hi, hair_lo = Layer(), Layer()
    strands(hair_hi, hair_lo, guides, rnd)
    st = blur(hair_hi.arr(), 0.12) - blur(hair_lo.arr(), 0.12)
    hair_alb = c["hair"] * (1.0 + st * (0.30 if c["hair"] > 0.5 else 0.9)) + (st * 0.05 if c["hair"] < 0.5 else 0.0)

    # ---- back hair
    put(hb, blur(hb, 1.6) * 9.0 + st * 0.5, hair_alb)

    # ---- shoulders and collar
    nw = c["neck"]
    sh = Layer()
    slope = 53.5 if fem else 51.5
    sw = 23.0 if fem else 27.0
    sh.poly([(cx - sw - 6, 68), (cx - sw, slope + 6), (cx - nw - 3, slope), (cx + nw + 3, slope), (cx + sw, slope + 6), (cx + sw + 6, 68)])
    shm = sh.arr()
    cloth = np.full_like(XX, c["cloth"])
    detail = Layer(0.5)
    hi_c, lo_c = 0.5 + 0.22, 0.5 - 0.22
    if name == "sena":
        # stand collar of the jacket, open over a black roll-neck
        detail.poly([(cx - 4.5, 50), (cx + 4.5, 50), (cx + 3.4, 68), (cx - 3.4, 68)], 0.02)
        detail.line([(cx - 9.5, 49), (cx - 4.2, 57), (cx - 3.2, 68)], lo_c, 0.6)
        detail.line([(cx + 9.5, 49), (cx + 4.2, 57), (cx + 3.2, 68)], lo_c, 0.6)
        detail.poly([(cx - 22, 58), (cx - 13, 54.5), (cx - 12, 58), (cx - 21, 62)], 0.26)
        detail.poly([(cx + 22, 58), (cx + 13, 54.5), (cx + 12, 58), (cx + 21, 62)], 0.26)
    elif name in ("oyama", "kurobe", "ceo"):
        shirt = 0.95 / max(c["cloth"], 0.01) * 0.5
        detail.poly([(cx - nw - 1, 51), (cx + nw + 1, 51), (cx + 3.2, 68), (cx - 3.2, 68)], min(1.0, shirt))
        tie = {"oyama": 0.30, "kurobe": 0.06, "ceo": 0.55}[name]
        detail.poly([(cx - 1.8, 55), (cx + 1.8, 55), (cx + 2.4, 68), (cx - 2.4, 68)], min(1.0, tie / max(c["cloth"], 0.01) * 0.5))
        detail.poly([(cx - 2.0, 53.2), (cx + 2.0, 53.2), (cx + 1.4, 56.2), (cx - 1.4, 56.2)], min(1.0, tie * 1.3 / max(c["cloth"], 0.01) * 0.5))
        for sgn in (-1, 1):
            detail.line([(cx + sgn * (nw + 1.5), 51), (cx + sgn * 2.0, 57.5)], 0.30, 0.45)                # shirt collar edge
            detail.line([(cx + sgn * (nw + 4), 52), (cx + sgn * 5.5, 62), (cx + sgn * 3.0, 68)], lo_c * 0.7, 0.6)  # lapel
            detail.line([(cx + sgn * 11, 58.5), (cx + sgn * 6.0, 61.5)], lo_c * 0.7, 0.5)                 # notch
        if name == "kurobe":
            for sgn in (-1, 1):
                detail.poly([(cx + sgn * (nw + 3), 49.5), (cx + sgn * (nw + 9), 51.5), (cx + sgn * 10, 59), (cx + sgn * 6.5, 60)], 0.66)
    elif name == "moth":
        # hood bunched round the neck, drawstrings
        detail.poly([(cx - 4, 51), (cx + 4, 51), (cx + 2.5, 60), (cx - 2.5, 60)], 0.12)
        for sgn in (-1, 1):
            detail.line([(cx + sgn * 12, 50), (cx + sgn * 6, 55), (cx + sgn * 2.4, 61)], lo_c, 0.7)
            detail.line([(cx + sgn * 15, 53), (cx + sgn * 8, 58.5), (cx + sgn * 1.5, 63)], hi_c, 0.5)
            detail.line([(cx + sgn * 2.2, 61), (cx + sgn * 2.6, 68)], 0.95, 0.4)
        detail.line([(cx, 61), (cx, 68)], lo_c, 0.45)
    elif name == "ishimine":
        detail.poly([(cx - 5, 51), (cx + 5, 51), (cx + 2.5, 68), (cx - 2.5, 68)], 0.20)
        for sgn in (-1, 1):
            detail.line([(cx + sgn * (nw + 3.5), 51), (cx + sgn * 4.0, 60.5), (cx + sgn * 2.4, 68)], 0.32, 0.5)
            detail.line([(cx + sgn * 10.5, 57.5), (cx + sgn * 5.2, 60.5)], 0.36, 0.45)
        detail.poly([(cx + 11, 62), (cx + 16, 62), (cx + 16, 65.5), (cx + 11, 65.5)], 0.30)
    elif name == "patrol":
        detail.poly([(cx - 9, 53), (cx + 9, 53), (cx + 11, 68), (cx - 11, 68)], 0.34)
        for sgn in (-1, 1):
            detail.line([(cx + sgn * 9, 53), (cx + sgn * 11, 68)], 0.2, 0.6)
            detail.poly([(cx + sgn * 13, 54), (cx + sgn * 26, 57), (cx + sgn * 27, 61), (cx + sgn * 13.5, 58)], 0.62)
        detail.line([(cx - 9, 59), (cx + 9, 59)], 0.25, 0.5)
    dt = blur(detail.arr(), 0.12)
    put(shm, blur(shm, 2.4) * 9.0 + (dt - 0.5) * 1.2, np.clip(cloth * dt * 2.0, 0.0, 1.0))

    # ---- neck
    nk = Layer().poly([(cx - nw + fx * 0.3, 40), (cx + nw + fx * 0.3, 40), (cx + nw + 0.8, slope + 3.0), (cx - nw - 0.8, slope + 3.0)]).arr()
    neck_alb = c["skin"] if name not in ("sena", "moth", "patrol") else (0.10 if name != "moth" else 0.12)
    put(nk, 7.0 * np.sqrt(np.clip(1.0 - ((XX - cx - fx * 0.3) / (nw + 0.9)) ** 2, 0.0, 1.0)) + 1.0, neck_alb)
    if name in ("sena", "moth", "kurobe"):
        # a collar that stands in front of the neck
        col = Layer()
        ht = {"sena": 46.5, "moth": 47.0, "kurobe": 48.0}[name]
        for sgn in (-1, 1):
            col.poly([(cx + sgn * (nw + 4.5), ht), (cx + sgn * (nw - 1.2), ht + 2.5), (cx + sgn * 3.6, 56.5), (cx + sgn * (nw + 6), 55.5)])
        cm = col.arr()
        put(cm, blur(cm, 0.9) * 3.0 + 9.0, c["cloth"] * (0.9 if name != "kurobe" else 1.2))

    # ---- skull and face
    t = np.clip((YY - (CY + 3.0)) / (chin - (CY + 3.0)), 0.0, 1.0)
    rxy = c["w"] * (1.0 - c["taper"] * t ** c["tp"])
    nyv = np.where(YY < CY, (YY - CY) / 19.5, (YY - CY) / (chin - CY))
    nxv = (XX - cx) / rxy
    r2 = nxv ** 2 + np.abs(nyv) ** 2.3
    fm = (r2 < 1.0).astype(float)
    z = 13.0 * np.sqrt(np.clip(1.0 - r2, 0.0, 1.0)) + 2.0
    ey = CY - 0.8
    exs = (cx + fx - 5.7 + min(0.0, fx) * 0.12, cx + fx + 5.7 + max(0.0, fx) * 0.12)
    tip = CY + 7.6 + c["nose"]
    my = tip + 4.7
    mx = cx + fx * 1.15
    alb_f = np.full_like(XX, c["skin"])
    ink = Layer(1.0)
    glow = np.zeros_like(XX)
    if not c["blank"]:
        ms = 1.0 if fem else 1.5
        for ex in exs:
            z -= (1.9 if fem else 2.6) * gauss(ex, ey, 3.3, 1.9)
            z += (1.1 * ms) * gauss(ex, ey - 3.5, 4.3, 1.2)
        ty = np.clip((YY - (ey - 1.5)) / (tip - (ey - 1.5)), 0.0, 1.0)
        nx = cx + fx * (1.0 + 0.9 * ty)
        ridge = (1.0 + 3.4 * ty ** 1.3) * np.exp(-((XX - nx) / ((1.0 + 1.0 * ty) * c["nose_w"])) ** 2 / 2)
        ridge = np.where(YY > tip, ridge * np.exp(-((YY - tip) / 0.75) ** 2), ridge) * (YY > ey - 3.0)
        z += ridge
        for sgn in (-1, 1):
            z += 0.7 * c["nose_w"] * gauss(cx + fx * 1.8 + sgn * 1.9 * c["nose_w"], tip - 0.3, 0.9, 0.8)   # wings
            z += (0.9 if fem else 1.3) * gauss(cx + fx + sgn * 8.6, CY + 4.2, 3.4, 2.8)                    # cheekbones
            if not fem or c["age"] >= 2:
                z -= 0.8 * gauss(cx + fx + sgn * 7.2, CY + 10.5, 2.6, 3.4)                                  # hollow cheeks
        mw = c["mw"]
        z += 0.9 * gauss(mx, my - 1.0, 3.2 * mw, 0.75) + 1.1 * gauss(mx, my + 1.35, 2.6 * mw, 0.95)
        z -= 0.7 * gauss(mx, my + 0.1, 4.0 * mw, 0.4) + 0.5 * gauss(mx, my + 3.3, 3.0, 0.9)
        z += 1.3 * gauss(cx + fx * 0.8, chin - 3.6, 3.6 if fem else 4.6, 2.3)
        # lips
        lips = Layer()
        lips.poly([(mx - 3.3 * mw, my), (mx - 1.2, my - 1.25), (mx, my - 0.9), (mx + 1.2, my - 1.25), (mx + 3.3 * mw, my),
                   (mx + 1.6, my + (1.9 if fem else 1.3)), (mx - 1.6, my + (1.9 if fem else 1.3))])
        alb_f = np.where(blur(lips.arr(), 0.15) > 0.5, c["skin"] * c["lip"], alb_f)
        if frame == 1:
            op = Layer().ell(mx, my + 0.5, 2.3 * mw, 1.25).arr()
            alb_f = np.where(op > 0.5, 0.06, alb_f)
            z -= op * 1.2
            teeth = Layer().poly([(mx - 1.6 * mw, my - 0.5), (mx + 1.6 * mw, my - 0.5), (mx + 1.4 * mw, my + 0.1), (mx - 1.4 * mw, my + 0.1)]).arr()
            alb_f = np.where(teeth > 0.5, 0.8, alb_f)
        else:
            ink.line(curve((mx - 3.5 * mw, my + 0.25), (mx, my - 0.25 + (0.25 if fem else 0.45)), (mx + 3.5 * mw, my + 0.25)), 0.22, 0.42)
        # eyes
        for k, ex in enumerate(exs):
            sgn = -1 if k == 0 else 1
            near = 1.0 + 0.10 * sgn * np.sign(fx) * min(1.0, abs(fx))
            ew, eh = c["eye_w"] * near, c["eye_h"]
            tl = c["eye_tilt"] * sgn
            inner = (ex - sgn * ew, ey + 0.35 + tl * -0.6)
            outer = (ex + sgn * ew, ey - 0.15 + tl * -1.2 * -1 * -1)
            outer = (ex + sgn * ew, ey - 0.1 - c["eye_tilt"] * 0.9)
            if frame == 2 or c["helmet"]:
                if not c["helmet"]:
                    ink.line(curve(inner, (ex, ey + eh * 0.9), outer), 0.12, 0.5)
            else:
                eye = Layer().poly(curve(inner, (ex, ey - eh * 1.9), outer, 8) + curve(outer, (ex, ey + eh * 1.3), inner, 8)).arr()
                alb_f = np.where(eye > 0.5, 0.97, alb_f)
                z = np.where(eye > 0.5, z + 0.5, z)
                gz = fx * 0.22 + lt * -0.25
                ir = Layer().ell(ex + gz, ey - 0.15, eh * 1.05 + 0.25, eh * 1.05 + 0.25).arr() * eye
                alb_f = np.where(ir > 0.5, c["iris"], alb_f)
                pu = Layer().ell(ex + gz, ey - 0.15, eh * 0.5, eh * 0.5).arr() * eye
                alb_f = np.where(pu > 0.5, 0.03, alb_f)
                glow += Layer().ell(ex + gz + lt * 0.55, ey - 0.6, 0.38, 0.38).arr() * eye * 0.9
                ink.line(curve(inner, (ex, ey - eh * 1.9), outer), 0.05, 0.62 if fem else 0.5)
                if fem:
                    ink.line([outer, (outer[0] + sgn * 1.0, outer[1] - 0.75)], 0.1, 0.45)
                    ink.line(curve((ex - sgn * ew * 0.8, ey - eh * 1.5 - 0.9), (ex, ey - eh * 1.9 - 1.0), (ex + sgn * ew * 0.9, ey - eh - 1.1)), 0.62, 0.28)
                ink.line(curve((ex - sgn * ew * 0.6, ey + eh * 0.75), (ex, ey + eh * 1.3), outer), 0.55, 0.26)
            # brow: thick at the nose, tapering out and up
            b0 = (ex - sgn * (ew + 0.6), ey - 3.0 - eh * 0.6 + c["brow_tilt"] * 0.7)
            b1 = (ex + sgn * 0.8, ey - 3.9 - eh * 0.6)
            b2 = (ex + sgn * (ew + 1.6), ey - 3.2 - eh * 0.6 - c["brow_tilt"] * 0.25)
            pts = curve(b0, b1, b2, 8)
            bw = c["brow"]
            ink.poly([(p[0], p[1] - bw * (0.55 - 0.035 * i)) for i, p in enumerate(pts)] +
                     [(p[0], p[1] + bw * (0.55 - 0.05 * i)) for i, p in reversed(list(enumerate(pts)))], c["brow_v"])
        # nose: nostrils and the line under the tip
        for sgn in (-1, 1):
            ink.ell(cx + fx * 1.9 + sgn * 1.35 * c["nose_w"], tip + 0.75, 0.62, 0.36, 0.30)
        if c["age"] >= 1:
            for sgn in (-1, 1):
                ink.line(curve((cx + fx * 1.6 + sgn * 2.9 * c["nose_w"], tip - 0.4), (cx + fx + sgn * 5.2, tip + 2.6), (mx + sgn * 4.9 * mw, my + 1.6)), 0.55 if c["age"] > 1 else 0.7, 0.3)
        if c["age"] >= 2:
            for sgn in (-1, 1):
                ex = exs[0 if sgn < 0 else 1]
                ink.line(curve((ex - sgn * 2.4, ey + 2.6), (ex, ey + 3.5), (ex + sgn * 3.0, ey + 2.5)), 0.66, 0.26)
            ink.line(curve((cx + fx - 6, CY - 9.0), (cx + fx, CY - 9.6), (cx + fx + 6, CY - 9.0)), 0.74, 0.24)
            ink.line(curve((cx + fx - 5, CY - 11.2), (cx + fx, CY - 11.7), (cx + fx + 5, CY - 11.2)), 0.80, 0.22)
        if c.get("scar"):
            # an old cut through the left brow and down the cheek
            sx = exs[1] + 1.6
            ink.line([(sx - 0.6, ey - 6.5), (sx + 0.2, ey - 1.8)], 1.0, 0.1)
            over_scar = [(sx - 0.7, ey - 6.8), (sx + 0.1, ey - 2.2), (sx + 0.9, ey + 2.4), (sx + 1.2, ey + 7.5)]
            alb_f = np.where(Layer().line(over_scar, 1.0, 0.45).arr() > 0.5, alb_f * 1.0 + 0.16, alb_f)
            z -= Layer().line(over_scar, 1.0, 0.6).arr() * 0.5
        if name == "ceo":
            for sgn in (-1, 1):
                z += 1.3 * gauss(cx + fx + sgn * 8.0, my + 2.0, 3.2, 3.6)      # jowls
        if not fem:
            # stubble along the jaw, a harder philtrum
            jawm = fm * (YY > my - 2.5) * (r2 > 0.36) * (1.0 - gauss(mx, my, 4.5, 2.6))
            alb_f = alb_f * (1.0 - 0.22 * blur(jawm, 0.5))
            ink.line([(mx - 0.5, tip + 1.6), (mx - 0.6, my - 1.4)], 0.72, 0.24)
    else:
        z += 0.9 * gauss(cx, CY + 2, 5, 9)
        ink.line([(cx, CY - 19), (cx, chin + 2)], 0.62, 0.3)
        ink.line(curve((cx - 12, CY - 6), (cx, CY - 8.5), (cx + 12, CY - 6)), 0.80, 0.22)
        glow += gauss(cx - 0.7, CY - 2, 0.35, 12) * 0.30
    put(fm, z, alb_f)
    # ears (hidden by most hair)
    if name in ("kurobe", "ceo", "ishimine", "patrol"):
        for sgn in (-1, 1):
            er = Layer().ell(cx + sgn * (c["w"] + 0.3) + fx * 0.2, CY + 0.6, 1.5, 3.2).arr() * (1 - fm)
            put(er, 3.0 + blur(er, 0.5) * 2.0, c["skin"] * 0.92)

    # ---- hair over the face
    put(hf, np.maximum(h, 3.0) + 1.2 + blur(hf, 0.9) * 2.0 + st * 0.5, hair_alb)

    over = Layer(0.0)     # light drawn on top after shading
    dark = Layer(1.0)     # ink drawn over everything
    if c["glasses"]:
        for k, ex in enumerate(exs):
            if c["glasses"] == "round":
                pts = [(ex + math.cos(a) * 4.0, ey + 0.4 + math.sin(a) * 3.3) for a in np.linspace(0, 2 * PI_, 20)]
            else:
                pts = [(ex - 4.2, ey - 2.3), (ex + 4.2, ey - 2.3), (ex + 3.9, ey + 2.6), (ex - 3.9, ey + 2.6), (ex - 4.2, ey - 2.3)]
            dark.line(pts, 0.10 if name != "ceo" else 0.2, 0.55)
            sgn = -1 if k == 0 else 1
            dark.line([(ex + sgn * 4.1, ey - 1.2), (cx + sgn * (c["w"] + 0.6), ey - 1.6)], 0.3, 0.34)
            over.poly([(ex - 3.2 - lt * 0.8, ey - 1.9), (ex - 1.2 - lt * 0.8, ey - 1.9), (ex - 2.6 - lt * 0.8, ey + 2.0), (ex - 3.6 - lt * 0.8, ey + 2.0)], 0.42)
        dark.line(curve((exs[0] + 4.0, ey - 0.8), (cx + fx, ey - 1.7), (exs[1] - 4.0, ey - 0.8)), 0.3, 0.34)
    if c["phones"]:
        band = Layer()
        band.line(curve((cx - 14.8, 26), (cx - 13.5, 2.5), (cx, 2.6)) + curve((cx, 2.6), (cx + 13.5, 2.5), (cx + 14.8, 26)), 1.0, 1.7)
        bm = band.arr()
        put(bm, np.maximum(h, 6.0) + 2.0 + blur(bm, 0.5) * 1.5, 0.16)
        for sgn in (-1, 1):
            cup = Layer().poly([(cx + sgn * 12.6, 22.5), (cx + sgn * 17.4, 23.5), (cx + sgn * 17.6, 35), (cx + sgn * 12.8, 36.5)]).arr()
            put(cup, 11.0 + blur(cup, 0.8) * 3.0, 0.20)
            over.line([(cx + sgn * 15.2, 26.5), (cx + sgn * 15.3, 32.5)], 0.35, 0.5)
    if c["helmet"]:
        hm = Layer()
        wd = c["w"] + 2.6
        hm.poly([(cx - wd, 27), (cx - wd + 0.5, 15), (cx - 9, 6.5), (cx, 4.4), (cx + 9, 6.5), (cx + wd - 0.5, 15), (cx + wd, 27),
                 (cx + wd - 0.4, 37), (cx + wd - 3.4, 38), (cx + wd - 3.6, 21.5), (cx - wd + 3.6, 21.5), (cx - wd + 3.4, 38), (cx - wd + 0.4, 37)])
        hmm = hm.arr()
        put(hmm, np.maximum(h, 4.0) + 2.5 + blur(hmm, 1.6) * 5.0, 0.50)
        dark.line(curve((cx - wd + 1, 14), (cx, 10.5), (cx + wd - 1, 14)), 0.5, 0.4)
        dark.line([(cx + fx * 0.5, 4.6), (cx + fx * 0.8, 21)], 0.6, 0.35)
        vs = Layer().poly([(cx - wd + 2.4, 22.0), (cx + wd - 2.4, 22.0), (cx + wd - 3.0, 31.5), (cx + 2.6 + fx, 32.4), (cx + fx, 30.6), (cx - 2.6 + fx, 32.4), (cx - wd + 3.0, 31.5)]).arr()
        put(vs, np.maximum(h, 6.0) + 2.0 + blur(vs, 1.2) * 2.0, 0.55)
        glow += vs * (0.42 + 0.25 * gauss(cx + lt * 5, 25, 7, 3)) - vs * 0.10 * ((YY * 2).astype(int) % 2)
        for sgn in (-1, 1):
            dark.line([(cx + sgn * (wd - 3.2), 37.5), (mx + sgn * 5.6, chin - 2.6)], 0.25, 0.55)     # chin strap

    # ---- light
    h = blur(h, 0.22)
    gy, gx = np.gradient(h)
    gx, gy = gx * S, gy * S
    Lv = np.array([lt * c.get("side", 0.80), -0.36, 0.50])
    Lv = Lv / np.linalg.norm(Lv)
    nz = 1.0 / np.sqrt(gx * gx + gy * gy + 1.0)
    ndl = (-gx * Lv[0] - gy * Lv[1] + Lv[2]) * nz
    # cast shadows: march toward the light across the height field
    lxy = math.hypot(Lv[0], Lv[1])
    dx, dy = Lv[0] / lxy, Lv[1] / lxy
    occ = np.full_like(h, -1e9)
    for k in range(1, 46):
        d = k * 0.4
        sx, sy = int(round(d * dx * S)), int(round(d * dy * S))
        occ = np.maximum(occ, np.roll(h, (-sy, -sx), axis=(0, 1)) - d * Lv[2] / lxy)
    shd = blur(np.clip((occ - h - 0.15) / 0.9, 0.0, 1.0), 0.18)
    L2 = np.array([-lt * 0.85, -0.10, 0.25])
    L2 = L2 / np.linalg.norm(L2)
    rim = np.clip((-gx * L2[0] - gy * L2[1] + L2[2]) * nz, 0.0, 1.0)
    amb = 0.17 if not c["blank"] else 0.24
    lit = amb + 1.25 * np.clip(ndl, 0.0, 1.0) ** 1.15 * (1.0 - 0.9 * shd) + 0.30 * rim ** 2
    lum = alb * lit
    lum = lum * np.minimum(blur(ink.arr(), 0.10), 1.0) ** 1.0
    lum = lum * blur(dark.arr(), 0.08)
    lum = lum + glow + blur(over.arr(), 0.2)

    # ---- backdrop: a lit panel that falls off to the shadow side, with drifting bands
    bgv = c["bg"] * (0.75 + 0.55 * np.clip(0.5 - lt * (XX - CX) / 46.0, 0.0, 1.0)) * (1.05 - 0.35 * YY / H)
    r2d = random.Random(sum(ord(ch) for ch in name))
    for _ in range(7):
        bx = r2d.uniform(0, W)
        bgv += r2d.uniform(-0.05, 0.06) * np.exp(-((XX - bx) / r2d.uniform(1.0, 4.0)) ** 2)
    bgv -= 0.12 * shd * (1 - part)
    lum = np.where(part > 0.5, lum, bgv)
    # dry-brush grain
    nrnd = np.random.RandomState(sum(ord(ch) for ch in name))
    grain = nrnd.rand(H * S // 2, W * S // 2).repeat(2, 0).repeat(2, 1)
    lum = lum * (0.95 + 0.10 * blur(grain, 0.2))

    if c["tilt"]:
        im = Image.fromarray((np.clip(lum, 0, 1.5) / 1.5 * 65535).astype(np.uint16).astype(np.int32), "I")
        im = im.rotate(c["tilt"], resample=Image.BICUBIC, center=(CX * S, 44 * S), fillcolor=int(c["bg"] * 0.8 / 1.5 * 65535))
        lum = np.asarray(im, dtype=np.float64) / 65535 * 1.5
    # push in: the face fills the frame, cropped at the crown and the collar
    zm = c.get("zoom", 1.28)
    cw, chh = W * S / zm, H * S / zm
    x0, y0 = CX * S - cw / 2 + c.get("pan", 0.0) * S, 30.5 * S - chh / 2
    im = Image.fromarray((np.clip(lum, 0, 1.5) / 1.5 * 65535).astype(np.int32), "I")
    im = im.transform((W * S, H * S), Image.EXTENT, (x0, y0, x0 + cw, y0 + chh), Image.BICUBIC)
    lum = np.asarray(im, dtype=np.float64) / 65535 * 1.5
    small = lum.reshape(H, S, W, S).mean(axis=(1, 3))
    small = np.clip(small * 1.22, 0.0, 1.0) ** 0.80
    return small


PI_ = math.pi
BAYER = np.array([[0, 2], [3, 1]]) / 4.0 - 0.375


def to_green(small, levels=10):
    """Snap to a short ramp with a little ordered dither, then tint."""
    hh, ww = small.shape
    th = np.tile(BAYER, (hh // 2 + 1, ww // 2 + 1))[:hh, :ww]
    q = np.clip(np.floor(small * (levels - 1) + 0.5 + th * 0.38), 0, levels - 1) / (levels - 1)
    xs = [r[0] for r in RAMP]
    out = np.zeros((hh, ww, 3), dtype=np.uint8)
    for k in range(3):
        out[:, :, k] = np.interp(q, xs, [r[1][k] for r in RAMP]).astype(np.uint8)
    return Image.fromarray(out, "RGB")


def screen(im, k=5):
    """How it reads on the link display: blown up, with scanlines."""
    big = im.resize((im.width * k, im.height * k), Image.NEAREST)
    a = np.asarray(big, dtype=np.float64)
    rows = (np.arange(a.shape[0]) % k) >= k - 2
    a[rows] *= 0.72
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGB")


def main():
    names = [a for a in sys.argv[1:] if not a.startswith("-")] or ORDER
    out = os.path.join(ROOT, "build/portraits")
    os.makedirs(out, exist_ok=True)
    install = "--install" in sys.argv
    neutral = []
    for name in names:
        strip = Image.new("RGB", (W * 3, H))
        for f in range(3):
            im = to_green(render(name, f))
            strip.paste(im, (f * W, 0))
            if f == 0:
                neutral.append(im)
        strip.save(os.path.join(out, name + ".png"))
        if install:
            strip.save(os.path.join(ROOT, "assets/portraits", name + ".png"))
        print("painted", name)
    k, gap = 5, 6
    cols = 4
    rows = (len(neutral) + cols - 1) // cols
    sheet = Image.new("RGB", (cols * (W * k + gap) + gap, rows * (H * k + gap) + gap), (3, 10, 8))
    for i, im in enumerate(neutral):
        sheet.paste(screen(im, k), (gap + (i % cols) * (W * k + gap), gap + (i // cols) * (H * k + gap)))
    sheet.save(os.path.join(out, "sheet.png"))


if __name__ == "__main__":
    main()
