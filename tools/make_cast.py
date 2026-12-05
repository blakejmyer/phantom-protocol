#!/usr/bin/env python3
"""Builds the rest of the cast in Sena's style: low-poly T-pose meshes lofted
from rings, each with its own 256px pixel atlas and a 32px-wide pixel face.

    python3 tools/make_cast.py [name ...]   ->  assets/characters/<name>/<name>_tpose.obj
                                                assets/characters/<name>/<name>_tpose.mtl
                                                assets/characters/<name>/<name>.png

Every figure keeps Sena's joint landmarks (neck, shoulders, elbows, wrists,
hips, knees, ankles), so one Mixamo skeleton and one set of clips fits them
all; only girth, clothes, heads and hair change. Materials per figure:
"<name>_body", "<name>_hair" (swayed by the toon shader) and, for guards,
"<name>_visor" so the game can recolour the visor with alert state.

Sena herself is built by tools/make_sena.py; this file only borrows its Mesh.
"""
import json
import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from make_sena import Mesh, RECTS, TEX, X, Y, Z, HEAD_PIVOT, mirror  # noqa: E402

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PI = math.pi


def mul(c, k, add=0.0):
    return tuple(max(0.0, min(1.0, v * k + add)) for v in c)


def mix(a, b, t):
    return tuple(a[i] * (1 - t) + b[i] * t for i in range(3))


# ---------------------------------------------------------------- the cast
SKIN_A = (0.93, 0.79, 0.69)
SKIN_B = (0.88, 0.73, 0.62)
SKIN_C = (0.82, 0.67, 0.56)
INKBLACK = (0.105, 0.11, 0.125)
WHITE = (0.90, 0.90, 0.87)

DEFAULT = {
    "fem": False, "girth": 1.0, "jaw": 0.8, "head": 1.16,
    "skin": SKIN_B, "eye": (0.30, 0.26, 0.24), "age": 0, "lips": None,
    "hair": "crop", "hair_col": (0.13, 0.13, 0.15),
    "outfit": "suit",           # suit | coat | labcoat | parka | tunic | shirt | bare
    "top": (0.2, 0.2, 0.24), "shirt": WHITE, "tie": None, "trim": None,
    "legs": "slacks",           # slacks | cargo | skirt | bare
    "legs_col": (0.17, 0.18, 0.22),
    "feet": "shoe", "feet_col": (0.07, 0.07, 0.08),
    "gloves": None, "glasses": None, "phones": None, "earpiece": False,
    "helmet": None, "visor": None, "mask": False, "vest": None, "pads": None,
    "holster": False, "hardhat": None, "apron": None, "pack": None,
}

CAST = {
    # ---- story
    "oyama": {  # the Director: grey, exact, never raises her voice
        "fem": True, "jaw": 0.25, "skin": SKIN_C, "age": 2, "eye": (0.34, 0.36, 0.38),
        "hair": "long", "hair_col": (0.62, 0.64, 0.66),
        "outfit": "coat", "top": (0.27, 0.29, 0.31), "shirt": (0.80, 0.82, 0.78), "tie": (0.20, 0.36, 0.36),
        "legs_col": (0.20, 0.215, 0.23), "glasses": (0.52, 0.55, 0.60), "coat_hem": 0.74,
    },
    "moth": {  # the operator: lives in the van, headphones never off
        "fem": True, "jaw": 0.1, "skin": SKIN_A, "eye": (0.36, 0.52, 0.42), "girth": 0.96,
        "hair": "bob", "hair_col": (0.15, 0.16, 0.22),
        "outfit": "parka", "top": (0.30, 0.44, 0.36), "trim": (0.20, 0.30, 0.25), "shirt": (0.13, 0.14, 0.16),
        "legs": "cargo", "legs_col": (0.16, 0.17, 0.20), "feet": "shoe", "feet_col": (0.74, 0.74, 0.68),
        "phones": (0.14, 0.15, 0.16), "gloves": (0.12, 0.13, 0.14),
    },
    "kurobe": {  # her old instructor, now Shirogane's man
        "jaw": 0.85, "skin": SKIN_B, "age": 1, "eye": (0.20, 0.18, 0.18),
        "hair": "slick", "hair_col": (0.09, 0.09, 0.11),
        "outfit": "coat", "top": (0.085, 0.09, 0.10), "shirt": (0.84, 0.84, 0.80), "tie": (0.06, 0.06, 0.07),
        "legs_col": (0.08, 0.085, 0.095), "gloves": (0.07, 0.07, 0.08), "coat_hem": 0.56,
        "trim": (0.42, 0.10, 0.10),
    },
    "ishimine": {  # the neurologist who built KAGAMI
        "fem": True, "jaw": 0.2, "skin": SKIN_A, "age": 1, "eye": (0.36, 0.28, 0.22),
        "hair": "bun", "hair_col": (0.34, 0.25, 0.20),
        "outfit": "labcoat", "top": (0.84, 0.87, 0.82), "shirt": (0.30, 0.52, 0.48), "trim": (0.30, 0.52, 0.48),
        "legs_col": (0.24, 0.27, 0.28), "glasses": (0.50, 0.44, 0.34), "coat_hem": 0.60,
    },
    "kagami": {  # the machine's chosen shape: a blank person
        "fem": True, "jaw": 0.0, "skin": (0.70, 0.90, 0.80), "hair": "none", "girth": 0.94,
        "outfit": "bare", "legs": "bare", "feet": "bare", "mask": "blank",
    },
    "ceo": {  # Shirogane's chief executive
        "jaw": 1.0, "skin": SKIN_B, "age": 2, "girth": 1.16, "eye": (0.26, 0.26, 0.30),
        "hair": "slick", "hair_col": (0.50, 0.50, 0.52), "recede": True,
        "outfit": "suit", "top": (0.15, 0.17, 0.24), "shirt": (0.88, 0.88, 0.84), "tie": (0.62, 0.48, 0.18),
        "legs_col": (0.14, 0.155, 0.22), "glasses": (0.62, 0.56, 0.36),
    },
}

GUARD = {"outfit": "tunic", "legs": "cargo", "feet": "boot", "gloves": (0.09, 0.10, 0.11), "holster": True,
         "visor": True, "jaw": 0.9, "skin": SKIN_C, "hair": "none"}
VISOR = (0.45, 0.95, 0.85)


def guard(**kw):
    d = dict(GUARD)
    d.update(kw)
    return d


CAST.update({
    # ---- security
    "patrol": guard(top=(0.33, 0.38, 0.31), vest=(0.20, 0.24, 0.20), legs_col=(0.20, 0.23, 0.21),
                    helmet=(0.17, 0.20, 0.19), feet_col=(0.08, 0.09, 0.09)),
    "corp": guard(outfit="suit", legs="slacks", feet="shoe", top=(0.15, 0.19, 0.28), shirt=(0.78, 0.80, 0.74),
                  tie=(0.08, 0.09, 0.12), legs_col=(0.12, 0.15, 0.21), hair="crop", hair_col=(0.09, 0.09, 0.10),
                  visor="shades", earpiece=True, gloves=None, holster=False, skin=SKIN_B),
    "dock": guard(top=(0.22, 0.27, 0.30), vest=(0.80, 0.50, 0.18), legs_col=(0.17, 0.20, 0.23),
                  helmet=(0.66, 0.54, 0.20), feet_col=(0.08, 0.08, 0.08)),
    "lab": guard(top=(0.66, 0.72, 0.66), trim=(0.30, 0.52, 0.48), vest=(0.30, 0.52, 0.48), legs_col=(0.56, 0.62, 0.57),
                 helmet=(0.70, 0.76, 0.70), feet_col=(0.20, 0.24, 0.23), gloves=(0.30, 0.52, 0.48), skin=SKIN_B),
    "ministry": guard(top=(0.10, 0.12, 0.13), vest=(0.14, 0.30, 0.29), legs_col=(0.09, 0.10, 0.11),
                      helmet=(0.08, 0.09, 0.10), pads=(0.20, 0.42, 0.40), feet_col=(0.05, 0.05, 0.06)),
    "heavy": guard(top=(0.16, 0.18, 0.17), vest=(0.62, 0.50, 0.18), legs_col=(0.13, 0.15, 0.14),
                   helmet=(0.14, 0.16, 0.15), pads=(0.62, 0.50, 0.18), visor="plate", girth=1.2, scale=1.06,
                   feet_col=(0.05, 0.05, 0.06), jaw=1.0),
    "seeker": guard(top=(0.26, 0.28, 0.29), vest=(0.20, 0.22, 0.23), legs_col=(0.18, 0.20, 0.21),
                    helmet=(0.84, 0.86, 0.80), pads=(0.84, 0.86, 0.80), mask="plate", feet_col=(0.80, 0.82, 0.78),
                    skin=(0.84, 0.86, 0.82), gloves=(0.80, 0.82, 0.78)),
    # ---- the public
    "civ_suit": {"jaw": 0.7, "hair": "crop", "hair_col": (0.10, 0.10, 0.11), "outfit": "suit", "top": (0.20, 0.22, 0.27),
                 "shirt": (0.82, 0.82, 0.78), "tie": (0.36, 0.14, 0.14), "legs_col": (0.17, 0.18, 0.22)},
    "civ_office": {"fem": True, "jaw": 0.15, "skin": SKIN_A, "hair": "long", "hair_col": (0.18, 0.13, 0.12),
                   "outfit": "shirt", "top": (0.80, 0.80, 0.74), "legs": "skirt", "legs_col": (0.24, 0.26, 0.32),
                   "feet_col": (0.10, 0.09, 0.09)},
    "civ_coat": {"fem": True, "jaw": 0.2, "skin": SKIN_B, "hair": "bun", "hair_col": (0.30, 0.22, 0.16),
                 "outfit": "coat", "top": (0.62, 0.52, 0.40), "shirt": (0.30, 0.24, 0.22), "legs_col": (0.20, 0.20, 0.22),
                 "feet_col": (0.16, 0.12, 0.10), "coat_hem": 0.50},
    "civ_casual": {"jaw": 0.6, "skin": SKIN_C, "hair": "messy", "hair_col": (0.12, 0.11, 0.10), "outfit": "shirt",
                   "top": (0.48, 0.30, 0.26), "legs_col": (0.26, 0.32, 0.40), "feet_col": (0.74, 0.74, 0.70)},
    "civ_elder": {"jaw": 0.6, "skin": SKIN_B, "age": 2, "hair": "crop", "hair_col": (0.72, 0.72, 0.70), "recede": True,
                  "outfit": "coat", "top": (0.42, 0.44, 0.36), "shirt": (0.70, 0.68, 0.60), "legs_col": (0.30, 0.28, 0.24),
                  "feet_col": (0.14, 0.12, 0.10), "coat_hem": 0.62, "scale": 0.94},
    "civ_teen": {"fem": True, "jaw": 0.05, "skin": SKIN_A, "hair": "bob", "hair_col": (0.14, 0.13, 0.15),
                 "outfit": "parka", "top": (0.30, 0.42, 0.52), "trim": (0.78, 0.78, 0.74), "shirt": (0.78, 0.78, 0.74),
                 "legs_col": (0.16, 0.17, 0.20), "feet_col": (0.78, 0.78, 0.74), "phones": (0.80, 0.30, 0.26),
                 "scale": 0.93, "girth": 0.95},
    "civ_worker": {"jaw": 0.9, "skin": SKIN_C, "hair": "none", "hardhat": (0.82, 0.70, 0.24), "outfit": "tunic",
                   "top": (0.34, 0.42, 0.50), "vest": (0.86, 0.62, 0.20), "legs": "cargo", "legs_col": (0.28, 0.34, 0.42),
                   "feet": "boot", "feet_col": (0.12, 0.11, 0.10), "gloves": (0.62, 0.56, 0.40)},
    "civ_vendor": {"jaw": 0.8, "skin": SKIN_C, "age": 1, "hair": "crop", "hair_col": (0.18, 0.16, 0.15), "outfit": "shirt",
                   "top": (0.84, 0.84, 0.80), "apron": (0.22, 0.34, 0.44), "legs_col": (0.22, 0.22, 0.24), "girth": 1.08},
    "civ_child": {"fem": True, "jaw": 0.0, "skin": SKIN_A, "hair": "messy", "hair_col": (0.12, 0.11, 0.10), "outfit": "shirt",
                  "top": (0.84, 0.70, 0.26), "legs_col": (0.22, 0.26, 0.36), "feet_col": (0.80, 0.30, 0.26),
                  "scale": 0.68, "head": 1.36},
})

ORDER = ["oyama", "moth", "kurobe", "ishimine", "kagami", "ceo",
         "patrol", "corp", "dock", "lab", "ministry", "heavy", "seeker",
         "civ_suit", "civ_office", "civ_coat", "civ_casual", "civ_elder", "civ_teen", "civ_worker", "civ_vendor", "civ_child"]


def spec_of(name):
    s = dict(DEFAULT)
    s.update(CAST[name])
    s["name"] = name
    if s["lips"] is None:
        s["lips"] = (0.66, 0.42, 0.40) if s["fem"] else mix(s["skin"], (0.50, 0.30, 0.28), 0.55)
    return s


# ---------------------------------------------------------------- body profile
def profile(s):
    """(y, half width, half depth, centre z) down the trunk, shoulders to crotch."""
    if s["fem"]:
        rows = [(1.445, 0.150, 0.074, -0.004), (1.365, 0.152, 0.104, 0.010), (1.270, 0.132, 0.094, 0.004),
                (1.150, 0.118, 0.086, 0.0), (1.060, 0.138, 0.100, 0.0), (0.960, 0.168, 0.122, -0.004),
                (0.870, 0.160, 0.118, -0.004)]
    else:
        rows = [(1.445, 0.174, 0.078, -0.004), (1.365, 0.174, 0.108, 0.006), (1.270, 0.158, 0.101, 0.004),
                (1.150, 0.146, 0.097, 0.0), (1.060, 0.148, 0.102, 0.0), (0.960, 0.160, 0.118, -0.004),
                (0.870, 0.156, 0.115, -0.004)]
    g = s["girth"]
    return [(y, rx * g, rz * (g * 1.08 if g > 1.1 else g), cz) for y, rx, rz, cz in rows]


def body_at(prof, y):
    ys = [r[0] for r in prof][::-1] + []
    lo = [(0.70, 0.186, 0.116, 0.0), (0.50, 0.186, 0.110, 0.004), (0.30, 0.180, 0.106, 0.0)]
    rows = sorted(prof + lo)
    ys = [r[0] for r in rows]
    return tuple(float(np.interp(y, ys, [r[k] for r in rows])) for k in (1, 2, 3))


# ---------------------------------------------------------------- mesh
def build(s):
    m = Mesh()
    name = s["name"]
    B, H, V = name + "_body", name + "_hair", name + "_visor"
    fem, g = s["fem"], s["girth"]
    hs = s["head"]
    prof = profile(s)

    def hxf(p):
        return HEAD_PIVOT + (np.array(p) - HEAD_PIVOT) * hs

    def L(rings, n, rect, mat=B, **kw):
        return m.loft(rings, n, rect, mat=mat, **kw)

    # ---- head: Sena's rings, with the jaw squared off by "jaw"
    def hy(y):
        return (1.775 - y) / 0.262
    j = s["jaw"]
    base = [
        (1.775, -0.004, 0.004, 0.004, 2.0, 0.0), (1.768, -0.004, 0.040, 0.045, 2.0, 0.0),
        (1.745, -0.004, 0.066, 0.076, 2.0, 0.0), (1.700, -0.004, 0.081, 0.091, 2.0, 0.0),
        (1.655, -0.002, 0.085, 0.093, 2.0, 0.0), (1.622, 0.000, 0.082, 0.091, 2.0, 0.02),
        (1.592, 0.004, 0.075, 0.086, 1.95, 0.07), (1.565, 0.010, 0.064, 0.079, 1.85, 0.17),
        (1.543, 0.018, 0.049, 0.068, 1.75, 0.34), (1.527, 0.027, 0.031, 0.052, 1.65, 0.75),
        (1.519, 0.036, 0.012, 0.030, 1.60, 1.60),
    ]
    head = []
    for y, cz, ra, rb, pw, k in base:
        head.append(((0, y, cz), ra * (1.0 + j * k) * (1.0 + 0.03 * j), rb, hy(y), pw + j * 0.45 * min(1.0, k * 4)))
    L(head, 12, "face", cap1=True, xf=hxf)

    # ---- neck
    nk = 1.0 if fem else 1.18
    L([((0, 1.575, 0.0), 0.040 * nk, 0.042 * nk), ((0, 1.50, -0.004), 0.043 * nk, 0.046 * nk),
       ((0, 1.44, -0.004), 0.050 * nk, 0.050 * nk)], 8, "black")

    # ---- trunk
    tr = [((0, 1.465, -0.004), 0.060 * nk, 0.050 * nk)] + [((0, y, cz), rx, rz) for y, rx, rz, cz in prof[:5]]
    L(tr, 12, "torso")
    hp = [((0, y, cz), rx, rz) for y, rx, rz, cz in prof[4:]] + [((0, 0.830, -0.002), 0.090, 0.080)]
    L(hp, 12, "hips", cap1=True)
    if s["outfit"] != "bare":
        w = prof[4]
        L([((0, 1.045, 0.0), w[1] + 0.012, w[2] + 0.010), ((0, 1.005, -0.001), w[1] + 0.022, w[2] + 0.018)], 12, "belt")

    # ---- legs
    lg = s["legs"]
    k = g if g < 1.1 else 1.0 + (g - 1.0) * 0.6
    if not fem:
        k *= 1.04

    def leg(xf):
        if lg == "cargo":
            L([((0.088, 0.920, -0.004), 0.082 * k, 0.108 * k), ((0.094, 0.800, -0.002), 0.097 * k, 0.112 * k),
               ((0.094, 0.640, 0.002), 0.093 * k, 0.104 * k), ((0.094, 0.505, 0.006), 0.087 * k, 0.096 * k),
               ((0.094, 0.370, 0.000), 0.089 * k, 0.097 * k), ((0.094, 0.285, 0.000), 0.094 * k, 0.102 * k),
               ((0.094, 0.235, 0.000), 0.066, 0.072)], 10, "pants", cap0=True, cap1=True, xf=xf)
        elif lg == "slacks":
            L([((0.088, 0.920, -0.004), 0.080 * k, 0.102 * k), ((0.094, 0.800, -0.002), 0.088 * k, 0.102 * k),
               ((0.094, 0.640, 0.002), 0.078 * k, 0.088 * k), ((0.094, 0.505, 0.006), 0.070 * k, 0.078 * k),
               ((0.094, 0.300, 0.000), 0.064 * k, 0.072 * k), ((0.094, 0.095, 0.004), 0.062 * k, 0.074 * k),
               ((0.094, 0.085, 0.004), 0.045, 0.055)], 10, "pants", cap0=True, cap1=True, xf=xf)
        else:  # bare or skirt: a slim leg
            L([((0.088, 0.920, -0.004), 0.074 * k, 0.094 * k), ((0.094, 0.800, -0.002), 0.078 * k, 0.090 * k),
               ((0.094, 0.640, 0.002), 0.066 * k, 0.074 * k), ((0.094, 0.505, 0.006), 0.054 * k, 0.060 * k),
               ((0.094, 0.380, -0.006), 0.056 * k, 0.062 * k), ((0.094, 0.200, 0.000), 0.042 * k, 0.046 * k),
               ((0.094, 0.075, 0.002), 0.038, 0.044)], 10, "pants", cap0=True, cap1=True, xf=xf)
        if s["feet"] == "boot":
            L([((0.094, 0.270, 0.000), 0.060, 0.066), ((0.094, 0.170, 0.002), 0.062, 0.070),
               ((0.094, 0.060, 0.004), 0.066, 0.076)], 8, "boot", xf=xf)
        f = 0.86 if s["feet"] == "bare" else (1.0 if s["feet"] == "boot" else 0.93)
        fh = 0.8 if s["feet"] == "bare" else 1.0
        L([((0.094, 0.052 * fh, -0.088 * f), 0.046 * f, 0.046 * fh), ((0.094, 0.062 * fh, -0.060 * f), 0.062 * f, 0.060 * fh),
           ((0.094, 0.062 * fh, 0.020), 0.066 * f, 0.060 * fh), ((0.094, 0.054 * fh, 0.090 * f), 0.068 * f, 0.052 * fh),
           ((0.094, 0.046 * fh, 0.140 * f), 0.064 * f, 0.044 * fh), ((0.094, 0.036 * fh, 0.168 * f), 0.046 * f, 0.032 * fh)],
          8, "sole", a=X, b=Y, cap0=True, cap1=True, power=3.2, xf=xf)

    leg(None)
    leg(mirror)
    if lg == "skirt":
        L([((0, 1.02, 0.0), prof[4][1] + 0.014, prof[4][2] + 0.012), ((0, 0.93, -0.004), 0.180, 0.132),
           ((0, 0.70, -0.002), 0.176, 0.126), ((0, 0.56, 0.0), 0.166, 0.118)], 12, "hips", double=True)
    if s["holster"]:
        L([((-0.094, 0.735, 0.0), 0.101 * k, 0.115 * k), ((-0.094, 0.700, 0.0), 0.101 * k, 0.114 * k)], 10, "strap")
        m.box((-0.094 - 0.111 * k, 0.690, 0.005), (0.022, 0.075, 0.042), "holster", mat=B)

    # ---- outer layer
    of = s["outfit"]

    def shell(ys, px, pz, n, rect, arc=None, flare=0.0, top=(0.085, 0.072), double=True):
        rings = [((0, ys[0] + 0.018, -0.006), top[0] * nk, top[1] * nk)]
        for i, y in enumerate(ys):
            rx, rz, cz = body_at(prof, y)
            f = flare * max(0.0, (0.95 - y)) / 0.4
            sh = 0.55 if i == 0 else 1.0     # the shoulder line stays close in depth
            rings.append(((0, y, cz * 0.5), rx + px + f, rz + pz * sh + f * 0.7))
        return L(rings, n, rect, b=-Z, arc=arc, double=double)

    hem = s.get("coat_hem", 0.6)
    if of == "suit":
        shell([1.462, 1.385, 1.29, 1.195, 1.10, 1.00, 0.90], 0.024, 0.026, 14, "jacket", arc=(0.34, 2 * PI - 0.34))
    elif of in ("coat", "labcoat"):
        ys = [1.462, 1.385, 1.29, 1.195, 1.10, 1.00, 0.88]
        y = 0.88
        while y - 0.14 > hem + 0.02:
            y -= 0.14
            ys.append(y)
        ys.append(hem)
        shell(ys, 0.030, 0.032, 14, "jacket", arc=(0.30, 2 * PI - 0.30), flare=0.035 if of == "coat" else 0.02)
    elif of == "parka":
        shell([1.462, 1.385, 1.29, 1.195, 1.10, 1.00, 0.90, 0.86], 0.050, 0.046, 14, "jacket", double=False)
        # the hood, down, as a roll behind the neck
        L([((0, 1.565, -0.030), 0.070, 0.074), ((0, 1.540, -0.046), 0.120, 0.118),
           ((0, 1.480, -0.040), 0.132, 0.120), ((0, 1.445, -0.020), 0.110, 0.090)], 10, "collar",
          arc=(-2.2, 2.2), double=True)
    if s["vest"]:
        shell([1.455, 1.385, 1.29, 1.195, 1.11], 0.026, 0.030, 12, "jacket", double=False, top=(0.075, 0.066))
    if of in ("suit", "coat", "labcoat", "shirt"):
        # shirt collar, open at the throat
        L([((0, 1.512, -0.010), 0.050 * nk, 0.053 * nk), ((0, 1.468, -0.006), 0.064 * nk, 0.062 * nk)],
          10, "collar", arc=(-2.75, 2.75), double=True)
    if of == "tunic":
        L([((0, 1.545, -0.010), 0.062 * nk, 0.064 * nk), ((0, 1.470, -0.006), 0.070 * nk, 0.068 * nk)],
          10, "collar", double=False)
    if s["pads"]:
        for sx in (-1, 1):
            sw = prof[0][1]
            m.box((sx * (sw + 0.035), 1.462, -0.004), (0.068, 0.024, 0.074 * (g if g > 1 else 1)), "pack", mat=B)
    if s["pack"]:
        m.box((0, 1.28, -(prof[1][2] + 0.075)), (0.10, 0.15, 0.05), "holster", mat=B)
    if s["apron"]:
        L([((0, 1.34, 0.004), prof[1][1] + 0.012, prof[1][2] + 0.012), ((0, 1.10, 0.0), prof[4][1] + 0.016, prof[4][2] + 0.014),
           ((0, 0.92, 0.0), 0.176, 0.130), ((0, 0.62, 0.0), 0.178, 0.124)], 8, "holster",
          arc=(PI - 1.15, PI + 1.15), double=True)

    # ---- arms
    x0 = 0.160 if fem else 0.186
    x0 = x0 * (g if g > 1.0 else 1.0)
    ru, rl = {"suit": (0.058, 0.043), "coat": (0.064, 0.050), "labcoat": (0.062, 0.050), "parka": (0.080, 0.066),
              "tunic": (0.062, 0.047), "shirt": (0.054, 0.040), "bare": (0.044, 0.032)}[of]
    if not fem:
        ru, rl = ru * 1.10, rl * 1.08
    ru *= max(1.0, g * 0.96)

    def arm(xf):
        rings = [((x0, 1.400, -0.004), ru * 1.0, ru * 0.80), ((x0 + 0.08, 1.400, -0.004), ru * 1.04, ru * 0.96),
                 ((0.390, 1.400, -0.004), (ru + rl) * 0.52, (ru + rl) * 0.50), ((0.510, 1.400, -0.004), rl * 1.06, rl * 1.04)]
        if of == "parka":
            rings += [((0.575, 1.400, -0.004), rl * 1.08, rl * 1.04), ((0.605, 1.400, -0.004), 0.046, 0.044),
                      ((0.625, 1.400, -0.004), 0.044, 0.042)]
        else:
            rings += [((0.600, 1.400, -0.004), rl, rl * 0.96), ((0.625, 1.400, -0.004), rl * 0.92, rl * 0.86)]
        L(rings, 8, "sleeve", a=Z, b=Y, cap0=True, cap1=True, xf=xf)
        hk = 1.0 if fem else 1.10
        L([((0.615, 1.400, -0.004), 0.032 * hk, 0.026 * hk), ((0.670, 1.398, 0.000), 0.046 * hk, 0.022 * hk),
           ((0.735, 1.396, 0.002), 0.047 * hk, 0.019 * hk), ((0.790, 1.394, 0.002), 0.040 * hk, 0.016 * hk),
           ((0.812, 1.393, 0.002), 0.024 * hk, 0.010 * hk)], 8, "glove", a=Z, b=Y, cap1=True, xf=xf)
        L([((0.668, 1.394, 0.036), 0.016 * hk, 0.014 * hk), ((0.700, 1.392, 0.070), 0.014 * hk, 0.012 * hk),
           ((0.716, 1.391, 0.092), 0.008, 0.007)], 5, "strap" if s["gloves"] else "skin", a=X, b=Y, cap1=True, xf=xf)

    arm(None)
    arm(mirror)

    # ---- hair
    def cy(y):
        return (1.790 - y) / 0.25
    lift = {"slick": 0.036, "crop": 0.032, "bun": 0.034, "long": 0.030, "messy": 0.020}.get(s["hair"], 0.0)
    if s.get("recede"):
        lift += 0.014

    def cap_xf(p):
        p = np.array(p, dtype=float)
        f = max(0.0, min(1.0, (p[2] - 0.02) / 0.06))
        w = max(0.0, min(1.0, (1.765 - p[1]) / 0.06))
        p[1] += lift * f * w
        return hxf(p)

    def cap(pad=0.0, mat=H, rect="haircap", low=1.690):
        L([((0, 1.790 + pad, -0.006), 0.004, 0.004, cy(1.790)), ((0, 1.783 + pad, -0.006), 0.044 + pad, 0.050 + pad, cy(1.783)),
           ((0, 1.758 + pad * 0.6, -0.006), 0.074 + pad, 0.085 + pad, cy(1.758)), ((0, 1.714, -0.006), 0.092 + pad, 0.103 + pad, cy(1.714)),
           ((0, low, -0.004), 0.096 + pad, 0.106 + pad, cy(low))], 12, rect, mat=mat, xf=cap_xf)

    def back(bottom, arc=(-2.25, 2.25), pad=0.0, mat=H, rect="haircap", taper=0.9):
        rings = [((0, 1.690, -0.004), 0.096 + pad, 0.106 + pad, cy(1.690)), ((0, 1.640, -0.004), 0.099 + pad, 0.108 + pad, cy(1.640))]
        y = 1.590
        while y > bottom + 0.02:
            rings.append(((0, y, -0.006), 0.097 + pad, 0.103 + pad, min(1.0, cy(y))))
            y -= 0.05
        rings.append(((0, bottom, -0.012), (0.097 + pad) * taper, (0.100 + pad) * taper, 1.0))
        L(rings, 10, rect, mat=mat, arc=arc, double=True, xf=cap_xf)

    def on_head(deg, y, out=0.0):
        a = math.radians(deg)
        ys = [1.55, 1.59, 1.64, 1.69, 1.714, 1.758, 1.783]
        rx = [0.086, 0.097, 0.099, 0.096, 0.092, 0.074, 0.044]
        rz = [0.090, 0.103, 0.108, 0.106, 0.103, 0.085, 0.050]
        return np.array([math.sin(a) * (float(np.interp(y, ys, rx)) + out), y,
                         math.cos(a) * (float(np.interp(y, ys, rz)) + out) - 0.005])

    def lock(root, tip, width, thick=0.012, bulge=0.012):
        root, tip = np.array(root), np.array(tip)
        d = tip - root
        d = d / np.linalg.norm(d)
        radial = np.array([root[0], 0.0, root[2]])
        radial = radial / max(np.linalg.norm(radial), 1e-6)
        a = np.cross(Y, radial)
        if np.linalg.norm(a) < 1e-6:
            a = X
        a = a - d * np.dot(a, d)
        a = a / np.linalg.norm(a)
        b = np.cross(d, a)
        if np.dot(b, radial) < 0:
            b = -b
        mid = (root * 0.45 + tip * 0.55) + b * bulge
        L([(root - b * thick * 0.6, width, thick, 0.0), (mid, width * 0.80, thick * 0.9, 0.55),
           (root * 0.14 + tip * 0.86 + b * bulge * 0.3, width * 0.42, thick * 0.55, 0.86), (tip, width * 0.05, thick * 0.1, 1.0)],
          4, "lock", mat=H, a=a, b=-b, cap0=True, xf=hxf)

    rnd = random.Random(sum(ord(c) for c in name))
    hair = s["hair"]
    if s["helmet"] or s["hardhat"]:
        hair = "none"
    if hair in ("slick", "crop"):
        cap(0.002 if hair == "slick" else 0.006)
        back(1.585, arc=(-1.85, 1.85), pad=0.002 if hair == "slick" else 0.005, taper=0.88)
    elif hair == "bun":
        cap(0.003)
        back(1.585, arc=(-1.9, 1.9), pad=0.003, taper=0.86)
        L([((0, 1.722, -0.088), 0.020, 0.020), ((0, 1.726, -0.108), 0.046, 0.044), ((0, 1.728, -0.140), 0.052, 0.050),
           ((0, 1.726, -0.172), 0.040, 0.038), ((0, 1.724, -0.186), 0.012, 0.012)], 8, "lock", mat=H, a=X, b=Y, xf=hxf)
    elif hair == "long":
        cap(0.004)
        back(1.455, arc=(-2.30, 2.30), pad=0.004, taper=1.06)
        # the parting falls either side of the face
        for deg, ty in ((-62, 1.520), (62, 1.520), (-84, 1.470), (84, 1.470)):
            lock(on_head(deg, 1.735, -0.002), on_head(deg * 1.06, ty, 0.014) + np.array([0, 0, 0.012]), 0.040, 0.011, 0.012)
    elif hair == "bob":
        cap(0.002)
        back(1.575, arc=(-2.20, 2.20), pad=0.004, taper=1.0)
        L([((0, 1.726, -0.005), 0.088, 0.099, 0.0), ((0, 1.700, -0.005), 0.100, 0.111, 0.5),
           ((0, 1.676, -0.005), 0.103, 0.115, 0.9), ((0, 1.668, -0.005), 0.100, 0.112, 1.0)],
          8, "lock", mat=H, arc=(PI - 1.0, PI + 1.0), double=True, xf=hxf)
        for deg, ty in ((-80, 1.580), (80, 1.575), (-100, 1.572), (100, 1.580)):
            lock(on_head(deg, 1.700, -0.004), on_head(deg, ty, 0.014), 0.040, 0.012, 0.012)
        for deg in (-150, 180, 150, -122, 122):
            lock(on_head(deg, 1.690, -0.004), on_head(deg + rnd.uniform(-6, 6), 1.560 + rnd.uniform(-0.01, 0.01), 0.022), 0.044, 0.012, 0.014)
        for deg, up in ((-40, 0.012), (150, 0.016), (60, 0.010)):
            lock(on_head(deg, 1.765, -0.006), on_head(deg + rnd.uniform(-10, 10), 1.716, 0.008 + up * 0.4), 0.034, 0.010, 0.010)
    elif hair == "messy":
        cap(0.006)
        back(1.585, arc=(-2.0, 2.0), pad=0.006, taper=0.9)
        for deg in (-34, -10, 14, 38):
            lock(on_head(deg, 1.745, 0.0), on_head(deg + rnd.uniform(-8, 8), 1.690 + rnd.uniform(-0.008, 0.01), 0.016), 0.034, 0.011, 0.012)
        for deg in (-150, -110, -70, 70, 110, 150, 180, -20, 30):
            lock(on_head(deg, 1.770, -0.006), on_head(deg + rnd.uniform(-14, 14), 1.720, 0.016 + rnd.uniform(0, 0.01)), 0.036, 0.011, 0.012)

    # ---- headgear
    if s["helmet"]:
        lift = 0.012
        cap(0.016, mat=B, rect="haircap")
        back(1.575, arc=(-2.15, 2.15), pad=0.016, mat=B, taper=0.98)
    if s["visor"]:
        vy0, vy1 = (1.694, 1.630) if s["visor"] != "plate" else (1.694, 1.560)
        vp = 0.0
        if s["visor"] == "shades":
            vy0, vy1, vp = 1.676, 1.640, -0.012
        L([((0, vy0, -0.004), 0.104 + vp, 0.118 + vp, 0.0), ((0, (vy0 + vy1) * 0.5, -0.002), 0.106 + vp, 0.122 + vp, 0.5),
           ((0, vy1, 0.0), (0.100 if vy1 > 1.6 else 0.084) + vp, (0.116 if vy1 > 1.6 else 0.106) + vp, 1.0)],
          8, "pack", mat=V, arc=(PI - 1.22, PI + 1.22), double=True, xf=hxf)
    if s["hardhat"]:
        lift = 0.016
        cap(0.016, mat=B, low=1.704)
        L([((0, 1.708, 0.004), 0.114, 0.126, 0.9), ((0, 1.700, 0.012), 0.128, 0.150, 1.0)], 12, "haircap", mat=B, double=True, xf=cap_xf)
    if s["phones"]:
        for sx in (-1, 1):
            m.box((sx * 0.097, 1.648, -0.006), (0.014, 0.034, 0.028), "pack", mat=B, xf=hxf)
        L([((0, 1.650, -0.016), 0.103, 0.150, 0.0), ((0, 1.650, 0.004), 0.103, 0.150, 1.0)], 8, "strap",
          a=X, b=-Y, arc=(-PI / 2, PI / 2), double=True, xf=hxf)
    if s["earpiece"]:
        m.box((0.090, 1.640, -0.012), (0.010, 0.022, 0.016), "strap", mat=B, xf=hxf)

    m.finish()
    return m


def write(m, s, out):
    name = s["name"]
    tris = 0
    with open(os.path.join(out, name + "_tpose.obj"), "w") as f:
        f.write("# %s, T-pose base mesh. Generated by tools/make_cast.py\n" % name)
        f.write("mtllib %s_tpose.mtl\no %s\n" % (name, name))
        for p in m.v:
            f.write("v %.5f %.5f %.5f\n" % tuple(p))
        for t in m.vt:
            f.write("vt %.5f %.5f\n" % t)
        for n in m.vn:
            f.write("vn %.4f %.4f %.4f\n" % n)
        mats = []
        for suffix in ("_body", "_hair", "_visor"):
            mat = name + suffix
            fs = [idx for mm, idx in m.faces if mm == mat]
            if not fs:
                continue
            mats.append(mat)
            f.write("usemtl %s\ns 1\n" % mat)
            for idx in fs:
                tris += len(idx) - 2
                f.write("f " + " ".join("%d/%d/%d" % (i + 1, t + 1, m.vn_of[i] + 1) for i, t in idx) + "\n")
    with open(os.path.join(out, name + "_tpose.mtl"), "w") as f:
        for mat in mats:
            f.write("newmtl %s\nKa 1 1 1\nKd 1 1 1\nKs 0 0 0\nillum 1\nmap_Kd %s.png\n\n" % (mat, name))
    return tris


# ---------------------------------------------------------------- texture
class Painter:
    def __init__(self, seed):
        self.im = Image.new("RGB", (TEX, TEX), (20, 20, 22))
        self.d = ImageDraw.Draw(self.im)
        self.rnd = random.Random(seed)

    @staticmethod
    def c8(c):
        return tuple(int(max(0.0, min(1.0, v)) * 255) for v in c)

    def fill(self, name, col, grain=0.03, shade=0.0):
        x, y, w, h = RECTS[name]
        for j in range(h):
            for i in range(w):
                k = 1.0 + self.rnd.uniform(-grain, grain) - shade * (j / h)
                if (i // 2 + j // 2) % 2 == 0:
                    k -= grain * 0.6
                self.im.putpixel((x + i, y + j), self.c8([v * k for v in col]))

    def px(self, name, u, t):
        x, y, w, h = RECTS[name]
        return x + int(round(u * (w - 1))), y + int(round(t * (h - 1)))

    def rect(self, name, u0, t0, u1, t1, col):
        a = self.px(name, u0, t0)
        b = self.px(name, u1, t1)
        self.d.rectangle([min(a[0], b[0]), min(a[1], b[1]), max(a[0], b[0]), max(a[1], b[1])], fill=self.c8(col))

    def hline(self, name, t, col, u0=0.0, u1=1.0):
        self.rect(name, u0, t, u1, t, col)

    def vline(self, name, u, col, t0=0.0, t1=1.0):
        self.rect(name, u, t0, u, t1, col)

    def line(self, name, u0, t0, u1, t1, col):
        a = self.px(name, u0, t0)
        b = self.px(name, u1, t1)
        self.d.line([a[0], a[1], b[0], b[1]], fill=self.c8(col))


def paint(s):
    P = Painter(sum(ord(c) for c in s["name"]) + 3)
    skin = s["skin"]
    skin_sh = mix(mul(skin, 0.86), (0.70, 0.45, 0.45), 0.12)
    hair = s["hair_col"]
    lum = sum(hair) / 3.0
    hair_sh = mul(hair, 0.84) if lum > 0.4 else mul(hair, 1.0, 0.07)
    top, shirt = s["top"], s["shirt"]
    top_hi, top_sh, top_dk = mul(top, 1.12, 0.02), mul(top, 0.80), mul(top, 0.60)
    legs = s["legs_col"]
    legs_hi, legs_dk = mul(legs, 1.25, 0.03), mul(legs, 0.62)
    trim = s["trim"] or top_dk
    web = (0.24, 0.245, 0.25)
    metal = (0.62, 0.64, 0.66)
    of = s["outfit"]
    bare = of == "bare"
    seam = mul(skin, 1.12) if bare else None

    face(P, s, skin, skin_sh, hair, hair_sh)

    # ---- hair, or the helmet that replaces it
    hcol = s["helmet"] or s["hardhat"]
    if hcol:
        P.fill("haircap", hcol, 0.03)
        P.hline("haircap", 0.62, mul(hcol, 0.7))
        P.rect("haircap", 0.0, 0.66, 1.0, 1.0, mul(hcol, 0.85))
        P.vline("haircap", 0.5, mul(hcol, 1.25, 0.04), 0.0, 0.6)
        P.rect("haircap", 0.20, 0.70, 0.30, 0.92, mul(hcol, 0.55))
        P.rect("haircap", 0.70, 0.70, 0.80, 0.92, mul(hcol, 0.55))
    else:
        P.fill("haircap", hair, 0.02)
        x, y, w, h = RECTS["haircap"]
        step = 4 if s["hair"] in ("slick", "bun", "long") else 5
        for i in range(0, w, step):
            ln = P.rnd.randint(h // 3, h - 2) if step == 4 else P.rnd.randint(h // 4, h // 2)
            P.d.line([x + i, y + h - ln, x + i, y + h - 1], fill=P.c8(hair_sh))
        if s["hair"] == "long":
            P.d.line([x + w // 2, y, x + w // 2, y + h // 2], fill=P.c8(hair_sh))   # the parting
    P.fill("lock", hair, 0.015)
    x, y, w, h = RECTS["lock"]
    for i in range(w):
        if i % 8 == 4:
            P.d.line([x + i, y + 30, x + i, y + h - 1], fill=P.c8(hair_sh))
    P.d.rectangle([x, y + h - 5, x + w - 1, y + h - 1], fill=P.c8(hair_sh))

    # ---- flats
    P.fill("skin", skin, 0.012)
    P.fill("strap", s["gloves"] or web, 0.05)
    if not s["gloves"]:
        x, y, w, h = RECTS["strap"]
        for jj in range(2, h, 6):
            P.d.line([x, y + jj, x + w - 1, y + jj], fill=P.c8(mul(web, 0.6)))
    # "pack": visor glass, shoulder plates or headphone cups
    if s["visor"]:
        vc = VISOR
        P.fill("pack", vc, 0.02)
        P.rect("pack", 0.0, 0.0, 1.0, 0.10, mul(vc, 1.2, 0.1))
        P.rect("pack", 0.0, 0.86, 1.0, 1.0, mul(vc, 0.6))
        for u in (0.25, 0.5, 0.75):
            P.vline("pack", u, mul(vc, 0.8))
    else:
        pc = s["pads"] or s["phones"] or web
        P.fill("pack", pc, 0.04)
        P.rect("pack", 0.25, 0.25, 0.75, 0.75, mul(pc, 1.4, 0.05))
        P.rect("pack", 0.0, 0.0, 1.0, 0.06, mul(pc, 0.6))

    # ---- neck
    if of in ("parka",) or bare:
        P.fill("black", shirt if not bare else skin, 0.02)
    else:
        P.fill("black", skin, 0.012)
        P.rect("black", 0.0, 0.0, 1.0, 0.22, skin_sh)       # the jaw's shadow
    if bare:
        P.hline("black", 0.5, seam)

    # ---- what shows at the chest
    if of in ("suit", "coat"):
        P.fill("torso", shirt, 0.02)
        P.vline("torso", 0.5, mul(shirt, 0.82))
        for t in (0.30, 0.48, 0.66, 0.84):
            P.rect("torso", 0.49, t, 0.51, t + 0.01, mul(shirt, 0.6))
        if s["tie"]:
            P.rect("torso", 0.455, 0.10, 0.545, 0.92, s["tie"])
            P.rect("torso", 0.44, 0.08, 0.56, 0.16, mul(s["tie"], 1.25, 0.03))
            P.vline("torso", 0.5, mul(s["tie"], 1.3, 0.04), 0.18, 0.9)
        P.line("torso", 0.36, 0.0, 0.47, 0.12, mul(shirt, 0.75))
        P.line("torso", 0.64, 0.0, 0.53, 0.12, mul(shirt, 0.75))
    elif of == "labcoat":
        P.fill("torso", shirt, 0.03)
        x, y, w, h = RECTS["torso"]
        for jj in range(0, h, 4):
            P.d.line([x, y + jj, x + w - 1, y + jj], fill=P.c8(mul(shirt, 1.15, 0.02)))
        P.rect("torso", 0.40, 0.0, 0.60, 0.07, skin)                  # a scoop of throat
    elif of == "parka":
        P.fill("torso", shirt, 0.03)
    elif bare:
        P.fill("torso", skin, 0.012)
        P.vline("torso", 0.5, seam)
        P.hline("torso", 0.34, seam)
        P.hline("torso", 0.98, seam)
        P.vline("torso", 0.0, mul(skin, 0.86))
    else:  # tunic, shirt
        P.fill("torso", top, 0.03, 0.06)
        P.vline("torso", 0.5, top_dk)
        for u in (0.36, 0.64):
            P.rect("torso", u - 0.06, 0.30, u + 0.06, 0.46, top_hi)
            P.hline("torso", 0.30, top_dk, u - 0.06, u + 0.06)
        if s["tie"]:
            P.rect("torso", 0.46, 0.04, 0.54, 0.80, s["tie"])

    # ---- outer layer
    if of == "suit" or of == "coat" or of == "labcoat":
        long = of != "suit"
        lap = 0.36 if not long else (0.30 * 0.6 / max(0.3, 1.48 - s.get("coat_hem", 0.6)) + 0.08)
        P.fill("jacket", top, 0.025, 0.08)
        x, y, w, h = RECTS["jacket"]
        for edge, sg in ((0.0, 1), (1.0, -1)):
            # lapel: a wedge folded back from the collar to the top button
            for jj in range(int(lap * h)):
                t = jj / h
                wd = 0.085 * (1.0 - t / lap) + 0.012
                P.rect("jacket", edge, t, edge + sg * wd, t, top_hi if of != "labcoat" else mul(top, 0.92))
                P.rect("jacket", edge + sg * wd, t, edge + sg * (wd + 0.006), t, top_dk if of != "labcoat" else mul(top, 0.78))
            P.vline("jacket", edge, top_dk if of != "labcoat" else mul(top, 0.72))
            P.vline("jacket", edge + sg * 0.012, top_sh, lap, 1.0)
        # buttons on her left front, pockets, back seam
        for t in ((lap + 0.06, lap + 0.20) if not long else (lap + 0.05, lap + 0.15, lap + 0.25)):
            P.rect("jacket", 0.030, t, 0.045, t + 0.02, mul(top, 0.45) if of != "labcoat" else mul(top, 0.7))
        pt = 0.66 if not long else 0.50
        for u in (0.14, 0.86):
            P.rect("jacket", u - 0.055, pt, u + 0.055, pt + 0.02, top_sh if of != "labcoat" else mul(top, 0.8))
            if of == "labcoat":
                P.rect("jacket", u - 0.055, pt, u - 0.05, pt + 0.16, mul(top, 0.8))
                P.rect("jacket", u + 0.05, pt, u + 0.055, pt + 0.16, mul(top, 0.8))
        P.rect("jacket", 0.105, 0.30, 0.165, 0.315, top_sh if of != "labcoat" else mul(top, 0.8))   # breast pocket
        if of == "labcoat":
            P.rect("jacket", 0.115, 0.26, 0.125, 0.31, s["trim"])     # a pen
            P.rect("jacket", 0.84, 0.28, 0.90, 0.33, (0.92, 0.94, 0.90))   # pass card
            P.rect("jacket", 0.84, 0.28, 0.90, 0.295, s["trim"])
            P.rect("jacket", 0.0, 0.985, 1.0, 1.0, mul(top, 0.8))
        P.vline("jacket", 0.5, top_sh if of != "labcoat" else mul(top, 0.84), 0.06, 1.0)
        for u in (0.27, 0.73):
            P.vline("jacket", u, top_sh if of != "labcoat" else mul(top, 0.88), 0.22, 1.0)
        if long and of == "coat":
            P.rect("jacket", 0.40, 0.44, 0.60, 0.465, top_sh)        # half belt at the back
            P.vline("jacket", 0.5, top_dk, 0.60, 1.0)                 # vent
            if s["trim"]:
                P.rect("jacket", 0.0, 0.0, 0.006, 1.0, s["trim"])    # a line of lining at the edge
                P.rect("jacket", 0.994, 0.0, 1.0, 1.0, s["trim"])
        P.hline("jacket", 1.0, top_dk if of != "labcoat" else mul(top, 0.75))
        P.fill("collar", shirt if of != "labcoat" else top, 0.02)
        P.hline("collar", 1.0, mul(shirt if of != "labcoat" else top, 0.75))
    elif of == "parka":
        P.fill("jacket", top, 0.035, 0.10)
        # the loop's seam is the front: a zip under a storm flap
        P.rect("jacket", 0.0, 0.0, 0.03, 1.0, top_hi)
        P.rect("jacket", 0.97, 0.0, 1.0, 1.0, top_hi)
        P.vline("jacket", 0.0, metal)
        P.vline("jacket", 1.0, top_dk)
        for edge, sg in ((0.0, 1), (1.0, -1)):
            u = edge + sg * 0.12
            P.rect("jacket", u - 0.055, 0.56, u + 0.055, 0.78, top_sh)     # hand pockets
            P.rect("jacket", u - 0.055, 0.56, u + 0.055, 0.60, trim)
            uu = edge + sg * 0.045
            P.rect("jacket", uu, 0.05, uu, 0.32, (0.86, 0.86, 0.80))       # drawstrings
            P.rect("jacket", uu - 0.004, 0.32, uu + 0.004, 0.35, metal)
        P.rect("jacket", 0.0, 0.0, 1.0, 0.05, trim)
        for u in (0.25, 0.75):
            P.vline("jacket", u, top_sh, 0.10, 0.9)
        P.rect("jacket", 0.40, 0.22, 0.60, 0.40, trim)                    # back print: a pale moth
        P.rect("jacket", 0.44, 0.26, 0.49, 0.36, (0.80, 0.84, 0.74))
        P.rect("jacket", 0.51, 0.26, 0.56, 0.36, (0.80, 0.84, 0.74))
        P.rect("jacket", 0.495, 0.24, 0.505, 0.38, top_dk)
        P.rect("jacket", 0.0, 0.90, 1.0, 1.0, trim)                       # drawcord hem
        P.fill("collar", top_sh, 0.035)
        P.rect("collar", 0.0, 0.0, 1.0, 0.25, trim)
    else:
        vest = s["vest"] or top
        P.fill("jacket", vest, 0.04, 0.08)
        P.rect("jacket", 0.0, 0.0, 1.0, 0.08, mul(vest, 0.7))
        for u in (0.12, 0.30, 0.70, 0.88):
            P.rect("jacket", u - 0.05, 0.62, u + 0.05, 0.92, mul(vest, 0.8))      # pouches along the bottom
            P.rect("jacket", u - 0.05, 0.62, u + 0.05, 0.68, mul(vest, 1.25, 0.03))
        P.rect("jacket", 0.40, 0.18, 0.60, 0.34, mul(vest, 0.7))                  # back plate label
        P.rect("jacket", 0.06, 0.22, 0.20, 0.30, mul(vest, 1.3, 0.05))            # chest tab
        P.hline("jacket", 0.50, mul(vest, 0.7))
        P.fill("collar", top_sh, 0.03)
        P.hline("collar", 0.0, top_hi)

    # ---- sleeves and hands
    P.fill("sleeve", skin if bare else top, 0.012 if bare else 0.03, 0.0 if bare else 0.08)
    if bare:
        P.hline("sleeve", 0.08, seam)
        P.hline("sleeve", 0.52, seam)
        P.hline("sleeve", 0.96, seam)
    elif of == "parka":
        P.rect("sleeve", 0.0, 0.0, 1.0, 0.08, trim)
        P.rect("sleeve", 0.42, 0.24, 0.58, 0.40, trim)
        P.rect("sleeve", 0.46, 0.28, 0.54, 0.36, (0.80, 0.84, 0.74))
        P.rect("sleeve", 0.0, 0.86, 1.0, 1.0, trim)
        P.hline("sleeve", 0.62, top_sh)
    elif of in ("suit", "coat", "labcoat"):
        dk = top_dk if of != "labcoat" else mul(top, 0.78)
        P.hline("sleeve", 0.04, dk)
        P.hline("sleeve", 0.52, top_sh if of != "labcoat" else mul(top, 0.88))
        P.rect("sleeve", 0.0, 0.90, 1.0, 0.91, dk)
        if of != "labcoat":
            P.rect("sleeve", 0.0, 0.975, 1.0, 1.0, shirt)                 # a line of cuff
            for t in (0.93, 0.955):
                P.rect("sleeve", 0.74, t, 0.76, t, mul(top, 0.4))
        P.vline("sleeve", 0.0, top_sh if of != "labcoat" else mul(top, 0.85))
    else:
        P.rect("sleeve", 0.0, 0.0, 1.0, 0.10, top_dk)
        P.rect("sleeve", 0.42, 0.24, 0.58, 0.40, s["trim"] or top_dk)
        P.hline("sleeve", 0.60, top_sh)
        P.rect("sleeve", 0.0, 0.88, 1.0, 1.0, top_dk)
    gl = s["gloves"]
    if gl:
        P.fill("glove", gl, 0.04)
        P.rect("glove", 0.0, 0.0, 1.0, 0.10, mul(gl, 1.5, 0.04))
        P.rect("glove", 0.36, 0.22, 0.64, 0.46, mul(gl, 1.4, 0.04))
        for u in (0.12, 0.38, 0.50, 0.62, 0.88):
            P.vline("glove", u, mul(gl, 0.6), 0.70, 1.0)
    else:
        P.fill("glove", skin, 0.012)
        if bare:
            P.hline("glove", 0.04, seam)
        for u in (0.12, 0.38, 0.50, 0.62, 0.88):
            P.vline("glove", u, skin_sh if not bare else mul(skin, 0.86), 0.66, 1.0)
        P.rect("glove", 0.30, 0.30, 0.70, 0.32, skin_sh if not bare else seam)

    # ---- belt, hips, legs
    P.fill("belt", (0.10, 0.10, 0.11) if of != "tunic" else web, 0.05)
    P.rect("belt", 0.46, 0.15, 0.54, 0.85, metal)
    if s["vest"] or of == "tunic":
        for u in (0.12, 0.30, 0.70, 0.88):
            P.rect("belt", u - 0.03, 0.0, u + 0.03, 1.0, INKBLACK)
    lg = s["legs"]
    if lg == "bare":
        lc = skin if bare else legs
        P.fill("hips", lc, 0.012)
        P.fill("pants", lc, 0.012)
        if bare:
            P.vline("hips", 0.5, seam)
            P.hline("hips", 0.55, seam)
            P.hline("pants", 0.46, seam)
            P.hline("pants", 0.54, seam)
            P.hline("pants", 0.93, seam)
            P.vline("pants", 0.0, mul(skin, 0.86))
    else:
        P.fill("hips", legs, 0.04)
        if lg == "skirt":
            P.vline("hips", 0.0, legs_dk)
            P.hline("hips", 1.0, legs_dk)
        else:
            P.rect("hips", 0.47, 0.0, 0.53, 0.75, legs_dk)
            for u in (0.22, 0.78):
                P.rect("hips", u - 0.05, 0.10, u + 0.05, 0.14, legs_hi)
        P.fill("pants", legs if lg != "skirt" else s.get("tights", (0.16, 0.15, 0.16)), 0.04, 0.06)
        if lg == "slacks":
            P.vline("pants", 0.5, legs_hi, 0.05, 1.0)            # pressed crease
            P.vline("pants", 0.0, legs_dk)
            P.vline("pants", 0.25, legs_dk, 0.0, 0.25)
            P.vline("pants", 0.75, legs_dk, 0.0, 0.25)
            P.hline("pants", 0.985, legs_dk)
        elif lg == "cargo":
            P.vline("pants", 0.25, legs_dk)
            P.vline("pants", 0.75, legs_dk)
            P.rect("pants", 0.15, 0.30, 0.37, 0.50, legs_hi)
            P.rect("pants", 0.15, 0.30, 0.37, 0.34, legs_dk)
            P.rect("pants", 0.38, 0.56, 0.62, 0.70, legs_hi)
            P.hline("pants", 0.56, legs_dk, 0.38, 0.62)
            P.hline("pants", 0.70, legs_dk, 0.38, 0.62)
            for u in (0.08, 0.2, 0.33, 0.47, 0.6, 0.72, 0.9):
                P.vline("pants", u, legs_dk, 0.86, 1.0)

    # ---- feet
    fc = s["feet_col"] if s["feet"] != "bare" else skin
    fl = sum(fc) / 3.0
    f_hi = mul(fc, 1.5, 0.05) if fl < 0.4 else mul(fc, 0.8)
    f_dk = mul(fc, 0.5)
    P.fill("boot", fc, 0.04)
    P.rect("boot", 0.0, 0.0, 1.0, 0.08, f_hi)
    for t in (0.22, 0.40, 0.58, 0.76):
        P.hline("boot", t, f_hi, 0.38, 0.62)
    P.fill("sole", fc, 0.02 if s["feet"] == "bare" else 0.04)
    x, y, w, h = RECTS["sole"]
    if s["feet"] != "bare":
        soft = fl > 0.4          # trainers: a pale rubber sole
        sc = (0.90, 0.90, 0.86) if soft else f_dk
        P.d.rectangle([x, y, x + 5, y + h - 1], fill=P.c8(sc))
        P.d.rectangle([x + w - 6, y, x + w - 1, y + h - 1], fill=P.c8(sc))
        P.d.line([x + 6, y, x + 6, y + h - 1], fill=P.c8(f_hi))
        P.d.line([x + w - 7, y, x + w - 1 - 6, y + h - 1], fill=P.c8(f_hi))
        P.rect("sole", 0.3, 0.80, 0.7, 1.0, f_hi)
        if soft:
            P.rect("sole", 0.40, 0.25, 0.60, 0.70, f_hi)        # laces
    else:
        P.hline("sole", 0.10, seam)

    # ---- "holster": a sidearm, an apron or a pack
    hc = s["apron"] or s["pack"] or INKBLACK
    P.fill("holster", hc, 0.04)
    if s["apron"]:
        P.rect("holster", 0.25, 0.45, 0.75, 0.62, mul(hc, 0.8))
        P.hline("holster", 0.0, mul(hc, 0.7))
    else:
        P.rect("holster", 0.1, 0.05, 0.9, 0.22, web)
        P.rect("holster", 0.35, 0.10, 0.65, 0.18, metal)
    return P.im


def face(P, s, skin, skin_sh, hair, hair_sh):
    """A 32x22 thumbnail blown up 3x, as on Sena: square texels, eyes that are
    little more than shadow under the brow. Columns 9-22 are the face."""
    x, y, w, h = RECTS["face"]
    lw, lh = 32, 22
    c8 = P.c8
    sm = Image.new("RGB", (lw, lh), c8(skin))
    q = sm.load()
    deep = mix(mul(skin, 0.72), (0.55, 0.35, 0.36), 0.2)
    hi = mul(skin, 1.06, 0.01)
    ink = (0.16, 0.14, 0.18)
    masc = not s["fem"]
    fringe = s["hair"] == "bob"
    bald = s["hair"] == "none" or s["helmet"] or s["hardhat"]
    scalp = skin_sh if bald else hair_sh
    if s["helmet"]:
        scalp = mul(s["helmet"], 0.8)
    hl = 5 if not s.get("recede") else 4

    def put(i, j, col):
        if 0 <= i < lw and 0 <= j < lh:
            q[i, j] = c8(col)

    if s["mask"] == "blank":
        # KAGAMI: no features, one seam down the middle
        for j in range(lh):
            for i in range(lw):
                put(i, j, skin)
            for i in (9, 22):
                put(i, j, mul(skin, 0.86))
            put(15, j, mul(skin, 1.14))
            put(16, j, mul(skin, 0.80))
        for i in range(lw):
            put(i, 2, mul(skin, 1.12))
        P.im.paste(sm.resize((lw * 3, lh * 3), Image.NEAREST).crop((0, 0, w, h)), (x, y))
        return

    for j in range(lh):
        for i in range(lw):
            u = i / (lw - 1)
            if u < 0.27 or u > 0.73 or j < hl:
                put(i, j, scalp)
            elif i in (9, 22):
                put(i, j, skin_sh)
            elif i in (10, 21) and j > (14 if masc else 12):
                put(i, j, skin_sh)
    if masc:
        # sideburn and a harder cheekbone
        for j in range(hl, 11):
            put(9, j, scalp)
            put(22, j, scalp)
    if fringe:
        for i in range(10, 22):
            for j in range(5, 10):
                put(i, j, skin_sh)
    brow = deep if fringe else mix(hair, skin_sh, 0.25 if sum(hair) / 3 < 0.4 else 0.5)
    iris = s["eye"]
    for sx, e0 in ((-1, 11), (1, 18)):
        for i in range(e0, e0 + 3):
            put(i, 9, brow)
            put(i, 10, ink)
            put(i, 11, mix(skin, skin_sh, 0.2 if s["age"] < 2 else 0.7))
        if masc:
            # a narrower, harder eye: lid shadow outside, iris toward the nose
            inner = e0 + 2 if sx < 0 else e0
            put(inner, 10, iris)
            put(e0 + 1, 10, ink)
            outer = e0 if sx < 0 else e0 + 2
            put(outer, 9, brow)
            put(outer + sx, 9, brow)
        else:
            put(e0, 10, iris)
            put(e0 + 2, 10, iris)
    for j in (10, 11, 12, 13):
        put(15, j, hi)
        put(16, j, skin_sh)
    put(15, 14, skin_sh)
    put(16, 14, deep)
    if masc:
        put(14, 14, skin_sh)
        put(17, 14, skin_sh)
    for i in (15, 16):
        put(i, 16, s["lips"])
    if masc:
        put(14, 16, mix(s["lips"], skin, 0.45))
        put(17, 16, mix(s["lips"], skin, 0.45))
    if not masc:
        put(14, 16, skin_sh)
        put(17, 16, skin_sh)
    put(15, 17, skin_sh)
    put(16, 17, skin_sh)
    if s["age"] >= 1:
        put(13, 15, mix(skin, skin_sh, 0.7))
        put(18, 15, mix(skin, skin_sh, 0.7))
    if s["age"] >= 2:
        for i in range(12, 20):
            put(i, 7, mix(skin, skin_sh, 0.6))
    for i in range(11, 21):
        put(i, 20, skin_sh)
        put(i, 21, deep)
    if masc:
        for i in range(10, 22):
            put(i, 19, mix(skin, skin_sh, 0.5))
    gcol = s["glasses"]
    if gcol:
        lens = mix(skin, (0.75, 0.86, 0.90), 0.45)
        for e0 in (11, 18):
            for i in range(e0 - 1, e0 + 4):
                put(i, 8, brow)
                put(i, 9, gcol)
                put(i, 12, mix(gcol, skin, 0.55))
            for jj in (10, 11):
                put(e0 - 1, jj, mix(gcol, skin, 0.35))
                put(e0 + 3, jj, mix(gcol, skin, 0.35))
            for i in range(e0, e0 + 3):
                put(i, 11, lens)
        put(15, 9, gcol)
        put(16, 9, gcol)
        for i in list(range(4, 10)) + list(range(22, 28)):
            put(i, 9, gcol)
    if s["mask"] == "plate":
        plate = s.get("mask_col", (0.84, 0.86, 0.80))
        for j in range(hl, lh):
            for i in range(9, 23):
                put(i, j, plate if 9 < i < 22 else mul(plate, 0.8))
        for e0 in (11, 18):
            for i in range(e0, e0 + 3):
                put(i, 10, ink)
        for j in (15, 16, 17):
            for i in (13, 15, 16, 18):
                put(i, j, mul(plate, 0.6))
        put(15, 12, mul(plate, 0.8))
        put(16, 12, mul(plate, 0.8))
    if s["helmet"]:
        # chin strap
        for j in range(12, 20):
            put(9, j, ink)
            put(22, j, ink)
    P.im.paste(sm.resize((lw * 3, lh * 3), Image.NEAREST).crop((0, 0, w, h)), (x, y))


def main():
    names = [a for a in sys.argv[1:] if not a.startswith("-")] or ORDER
    mp = os.path.join(ROOT, "assets/characters/cast.json")
    meta = json.load(open(mp)) if os.path.exists(mp) else {}
    for name in names:
        s = spec_of(name)
        out = os.path.join(ROOT, "assets/characters", name)
        os.makedirs(out, exist_ok=True)
        m = build(s)
        tris = write(m, s, out)
        paint(s).save(os.path.join(out, name + ".png"))
        ys = [p[1] for p in m.v]
        meta[name] = {"girth": s["girth"], "scale": s.get("scale", 1.0), "fem": s["fem"]}
        print("%-10s verts %d  tris %d  height %.3f..%.3f" % (name, len(m.v), tris, min(ys), max(ys)))
    json.dump(meta, open(mp, "w"), indent=1, sort_keys=True)


if __name__ == "__main__":
    main()
