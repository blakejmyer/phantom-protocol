#!/usr/bin/env python3
"""Builds Sena's base model: a low-poly T-pose mesh and its pixel texture.

The mesh is lofted from cross-section rings, part by part, and written as an
OBJ that Mixamo's auto-rigger accepts (Y up, facing +Z, arms along X):

    python3 tools/make_sena.py   ->  assets/characters/sena/sena_tpose.obj
                                     assets/characters/sena/sena_tpose.mtl
                                     assets/characters/sena/sena.png

Two materials share the one texture: "sena_body" and "sena_hair". Hair is
kept apart so the game can sway it in a shader after Mixamo has rigged her.
"""
import math
import os
import random
import sys

import numpy as np
from PIL import Image, ImageDraw

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets/characters/sena")
TEX = 256
FACE = "pixel"   # "pixel": chunky low-res face; "clean": round drawn eyes (--face=clean)

X = np.array([1.0, 0.0, 0.0])
Y = np.array([0.0, 1.0, 0.0])
Z = np.array([0.0, 0.0, 1.0])

# ---------------------------------------------------------------- atlas
# name: (x, y, w, h) in pixels
RECTS = {
    "face": (0, 0, 96, 64),
    "haircap": (96, 0, 64, 32),
    "lock": (160, 0, 32, 64),
    "black": (192, 0, 32, 32),
    "skin": (224, 0, 32, 32),
    "strap": (192, 32, 32, 32),
    "pack": (224, 32, 32, 32),
    "collar": (96, 32, 64, 32),
    "torso": (0, 64, 64, 64),
    "jacket": (64, 64, 128, 64),
    "belt": (192, 64, 64, 16),
    "holster": (192, 80, 32, 48),
    "sole": (224, 80, 32, 48),
    "sleeve": (0, 128, 64, 48),
    "glove": (64, 128, 64, 48),
    "boot": (128, 128, 64, 48),
    "pants": (0, 176, 96, 80),
    "hips": (96, 176, 96, 48),
}


class Mesh:
    def __init__(self):
        self.v = []      # positions
        self.vt = []     # uvs
        self.vn = []     # normals (filled in at the end)
        self.faces = []  # (material, [(vi, ti), ...], centre hint)
        self.smooth_groups = []  # lists of face indices sharing smooth normals

    def _uv(self, rect, u, t):
        x, y, w, h = RECTS[rect]
        # half-texel inset keeps nearest sampling inside the rect
        px = x + 0.5 + u * (w - 1.0)
        py = y + 0.5 + t * (h - 1.0)
        self.vt.append((px / TEX, 1.0 - py / TEX))
        return len(self.vt) - 1

    def _add_face(self, mat, idx, hint, group):
        # wind every face so it points away from its part's centre line
        p = [np.array(self.v[i[0]]) for i in idx]
        n = np.cross(p[1] - p[0], p[2] - p[0])
        c = sum(p) / len(p)
        if np.dot(n, c - hint) < 0:
            idx = idx[::-1]
        self.faces.append((mat, idx))
        group.append(len(self.faces) - 1)

    def loft(self, rings, n, rect, mat="sena_body", a=X, b=Z, cap0=False, cap1=False,
             arc=None, double=False, power=2.0, xf=None):
        """rings: (centre, ra, rb[, t]). Point = c + a*ra*sin(th) - b*rb*cos(th).
        th=0 is the seam (-b side), th=pi the +b side. arc=(th0, th1) leaves it open."""
        group = []
        dup = {}
        th0, th1 = arc if arc else (0.0, 2.0 * math.pi)
        # cumulative length for v, unless every ring carries its own t
        ts = []
        if all(len(r) > 3 and r[3] is not None for r in rings):
            ts = [r[3] for r in rings]
        else:
            acc = [0.0]
            for k in range(1, len(rings)):
                d = np.linalg.norm(np.array(rings[k][0]) - np.array(rings[k - 1][0]))
                d = max(d, abs(rings[k][1] - rings[k - 1][1]))
                acc.append(acc[-1] + d)
            ts = [x / acc[-1] for x in acc]
        grid = []
        for k, r in enumerate(rings):
            c = np.array(r[0], dtype=float)
            row = []
            for i in range(n + 1):
                f = i / n
                th = th0 + (th1 - th0) * f
                s, co = math.sin(th), math.cos(th)
                pw = r[4] if len(r) > 4 else power
                if pw != 2.0:
                    e = 2.0 / pw
                    s = math.copysign(abs(s) ** e, s)
                    co = math.copysign(abs(co) ** e, co)
                p = c + a * r[1] * s - b * r[2] * co
                if xf:
                    p = xf(p)
                if i == n and not arc:
                    vi = row[0][0]  # close the loop on the same position
                else:
                    self.v.append(tuple(p))
                    vi = len(self.v) - 1
                row.append((vi, self._uv(rect, f, ts[k])))
            grid.append(row)
        cs = [xf(np.array(r[0], dtype=float)) if xf else np.array(r[0], dtype=float) for r in rings]
        for k in range(len(rings) - 1):
            hint = (cs[k] + cs[k + 1]) * 0.5
            for i in range(n):
                quad = [grid[k][i], grid[k][i + 1], grid[k + 1][i + 1], grid[k + 1][i]]
                # drop degenerate edges
                seen, q2 = set(), []
                for q in quad:
                    if q[0] not in seen:
                        seen.add(q[0])
                        q2.append(q)
                if len(q2) < 3:
                    continue
                self._add_face(mat, q2, hint, group)
                if double:
                    # the lining gets its own vertices, so its normals face inwards
                    back = []
                    for vi, ti in self.faces[-1][1][::-1]:
                        if vi not in dup:
                            self.v.append(self.v[vi])
                            dup[vi] = len(self.v) - 1
                        back.append((dup[vi], ti))
                    self.faces.append((mat, back))
        for flag, k, inward in ((cap0, 0, 1), (cap1, len(rings) - 1, -1)):
            if not flag:
                continue
            c = cs[k]
            self.v.append(tuple(c))
            ci = len(self.v) - 1
            ct = self._uv(rect, 0.5, ts[k])
            other = cs[k + inward] if 0 <= k + inward < len(cs) else c
            hint = c + (other - c) * 0.5
            for i in range(n):
                self._add_face(mat, [grid[k][i], grid[k][i + 1], (ci, ct)], hint, group)
        self.smooth_groups.append(group)
        return group

    def box(self, c, h, rect, mat="sena_body", xf=None):
        c = np.array(c, dtype=float)
        h = np.array(h, dtype=float)
        for axis in range(3):
            for sign in (-1.0, 1.0):
                u_ax, v_ax = [(2, 1), (0, 2), (0, 1)][axis]
                corners = []
                for du, dv in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
                    p = c.copy()
                    p[axis] += sign * h[axis]
                    p[u_ax] += du * h[u_ax]
                    p[v_ax] += dv * h[v_ax]
                    if xf:
                        p = xf(p)
                    self.v.append(tuple(p))
                    corners.append((len(self.v) - 1, self._uv(rect, (du + 1) / 2, (1 - dv) / 2)))
                g = []
                self._add_face(mat, corners, xf(c) if xf else c, g)
                self.smooth_groups.append(g)

    def finish(self):
        """Smooth normals within each part, flat between parts."""
        self.fn = [None] * len(self.faces)
        acc = {}
        for fi, (_, idx) in enumerate(self.faces):
            p = [np.array(self.v[i[0]]) for i in idx]
            n = np.cross(p[1] - p[0], p[2] - p[0])
            for i in idx:
                acc.setdefault(i[0], np.zeros(3))
                acc[i[0]] += n
        # positions are unique per part (boxes per face), so per-position is per-part
        self.vn = []
        self.vn_of = {}
        for vi, n in acc.items():
            ln = np.linalg.norm(n)
            n = n / ln if ln > 1e-12 else Y
            self.vn.append(tuple(n))
            self.vn_of[vi] = len(self.vn) - 1

    def write(self, path, mtl):
        tris = 0
        with open(path, "w") as f:
            f.write("# Sena Kirishima, T-pose base mesh. Generated by tools/make_sena.py\n")
            f.write("mtllib %s\no sena\n" % mtl)
            for p in self.v:
                f.write("v %.5f %.5f %.5f\n" % p)
            for t in self.vt:
                f.write("vt %.5f %.5f\n" % t)
            for n in self.vn:
                f.write("vn %.4f %.4f %.4f\n" % n)
            for mat in ("sena_body", "sena_hair"):
                f.write("usemtl %s\ns 1\n" % mat)
                for m, idx in self.faces:
                    if m != mat:
                        continue
                    tris += len(idx) - 2
                    f.write("f " + " ".join("%d/%d/%d" % (i + 1, t + 1, self.vn_of[i] + 1) for i, t in idx) + "\n")
        return tris


def mirror(p):
    return np.array([-p[0], p[1], p[2]])


# ---------------------------------------------------------------- the figure
HEAD_PIVOT = np.array([0.0, 1.53, 0.0])
HEAD_SCALE = 1.16   # a little big-headed, so she reads from the overhead camera


def head_xf(p):
    return HEAD_PIVOT + (np.array(p) - HEAD_PIVOT) * HEAD_SCALE


def build():
    m = Mesh()

    # ---- head: rings top to bottom, v mapped by height so the face paints upright
    def hy(y):
        return (1.775 - y) / 0.262
    # (centre, half width, half depth, profile power): the jaw narrows to a soft point
    head = [
        ((0, 1.775, -0.004), 0.004, 0.004, 2.0),
        ((0, 1.768, -0.004), 0.040, 0.045, 2.0),
        ((0, 1.745, -0.004), 0.066, 0.076, 2.0),
        ((0, 1.700, -0.004), 0.081, 0.091, 2.0),
        ((0, 1.655, -0.002), 0.085, 0.093, 2.0),
        ((0, 1.622, 0.000), 0.082, 0.091, 2.0),
        ((0, 1.592, 0.004), 0.075, 0.086, 1.95),
        ((0, 1.565, 0.010), 0.064, 0.079, 1.85),
        ((0, 1.543, 0.018), 0.049, 0.068, 1.75),
        ((0, 1.527, 0.027), 0.031, 0.052, 1.65),
        ((0, 1.519, 0.036), 0.012, 0.030, 1.60),
    ]
    head = [(c, ra, rb, hy(c[1]), pw) for c, ra, rb, pw in head]
    m.loft(head, 12, "face", cap1=True, xf=head_xf)
    # ear-piece: the small comms unit behind her left ear
    m.box((0.086, 1.640, -0.012), (0.010, 0.022, 0.016), "strap", xf=head_xf)

    # ---- neck and turtleneck
    m.loft([((0, 1.575, 0.0), 0.040, 0.042), ((0, 1.50, -0.004), 0.043, 0.046),
            ((0, 1.44, -0.004), 0.050, 0.050)], 8, "black")

    # ---- torso (black top) down into the hips
    m.loft([
        ((0, 1.465, -0.004), 0.060, 0.050),
        ((0, 1.445, -0.004), 0.150, 0.074),
        ((0, 1.365, 0.010), 0.152, 0.104),
        ((0, 1.270, 0.004), 0.132, 0.094),
        ((0, 1.150, 0.000), 0.118, 0.086),
        ((0, 1.060, 0.000), 0.138, 0.100),
    ], 12, "torso")
    m.loft([
        ((0, 1.060, 0.000), 0.138, 0.100),
        ((0, 0.960, -0.004), 0.168, 0.122),
        ((0, 0.870, -0.004), 0.160, 0.118),
        ((0, 0.830, -0.002), 0.090, 0.080),
    ], 12, "hips", cap1=True)

    # ---- belt
    m.loft([((0, 1.045, 0.0), 0.150, 0.110), ((0, 1.005, -0.001), 0.163, 0.120)], 12, "belt")

    # ---- legs: baggy cargo trousers bloused into the boots
    def leg(xf):
        m.loft([
            ((0.088, 0.920, -0.004), 0.082, 0.108),
            ((0.094, 0.800, -0.002), 0.097, 0.112),
            ((0.094, 0.640, 0.002), 0.093, 0.104),
            ((0.094, 0.505, 0.006), 0.087, 0.096),
            ((0.094, 0.370, 0.000), 0.089, 0.097),
            ((0.094, 0.285, 0.000), 0.094, 0.102),
            ((0.094, 0.235, 0.000), 0.066, 0.072),
        ], 10, "pants", cap0=True, cap1=True, xf=xf)
        # boot shaft
        m.loft([
            ((0.094, 0.270, 0.000), 0.060, 0.066),
            ((0.094, 0.170, 0.002), 0.062, 0.070),
            ((0.094, 0.060, 0.004), 0.066, 0.076),
        ], 8, "boot", xf=xf)
        # foot, lofted heel to toe with a boxy profile
        m.loft([
            ((0.094, 0.052, -0.088), 0.046, 0.046),
            ((0.094, 0.062, -0.060), 0.062, 0.060),
            ((0.094, 0.062, 0.020), 0.066, 0.060),
            ((0.094, 0.054, 0.090), 0.068, 0.052),
            ((0.094, 0.046, 0.140), 0.064, 0.044),
            ((0.094, 0.036, 0.168), 0.046, 0.032),
        ], 8, "sole", a=X, b=Y, cap0=True, cap1=True, power=3.2, xf=xf)

    leg(None)
    leg(mirror)
    # thigh rig on her right leg: strap and holster
    m.loft([((-0.094, 0.735, 0.0), 0.101, 0.115), ((-0.094, 0.700, 0.0), 0.101, 0.114)], 10, "strap")
    m.box((-0.205, 0.690, 0.005), (0.022, 0.075, 0.042), "holster")
    # knee tape on the left, as on the sheet
    m.loft([((0.094, 0.560, 0.004), 0.093, 0.102), ((0.094, 0.535, 0.005), 0.091, 0.100)], 10, "strap")

    # ---- jacket: cropped, oversized, gathered hem
    m.loft([
        ((0, 1.480, -0.006), 0.085, 0.072),
        ((0, 1.462, -0.006), 0.190, 0.104),
        ((0, 1.385, 0.000), 0.218, 0.150),
        ((0, 1.290, 0.000), 0.214, 0.158),
        ((0, 1.195, 0.000), 0.204, 0.152),
        ((0, 1.130, 0.000), 0.172, 0.126),
        ((0, 1.120, 0.000), 0.150, 0.108),
    ], 14, "jacket", b=-Z, arc=(0.27, 2.0 * math.pi - 0.27), double=True)
    # stand-up collar, open at the throat
    m.loft([((0, 1.545, -0.012), 0.082, 0.080), ((0, 1.470, -0.006), 0.072, 0.070)],
           12, "collar", arc=(-2.55, 2.55), double=True)

    def arm(xf):
        m.loft([
            ((0.160, 1.400, -0.004), 0.092, 0.072),
            ((0.260, 1.400, -0.004), 0.094, 0.084),
            ((0.390, 1.400, -0.004), 0.088, 0.083),
            ((0.510, 1.400, -0.004), 0.085, 0.081),
            ((0.575, 1.400, -0.004), 0.074, 0.070),
            ((0.605, 1.400, -0.004), 0.046, 0.044),
            ((0.625, 1.400, -0.004), 0.044, 0.042),
        ], 8, "sleeve", a=Z, b=Y, cap0=True, cap1=True, xf=xf)
        # gloved hand, palm down, as a mitten: Mixamo's "no fingers" skeleton fits it
        m.loft([
            ((0.615, 1.400, -0.004), 0.032, 0.026),
            ((0.670, 1.398, 0.000), 0.046, 0.022),
            ((0.735, 1.396, 0.002), 0.047, 0.019),
            ((0.790, 1.394, 0.002), 0.040, 0.016),
            ((0.812, 1.393, 0.002), 0.024, 0.010),
        ], 8, "glove", a=Z, b=Y, cap1=True, xf=xf)
        # thumb
        m.loft([
            ((0.668, 1.394, 0.036), 0.016, 0.014),
            ((0.700, 1.392, 0.070), 0.014, 0.012),
            ((0.716, 1.391, 0.092), 0.008, 0.007),
        ], 5, "skin", a=X, b=Y, cap1=True, xf=xf)

    arm(None)
    arm(mirror)

    # ---- sling worn under the jacket: right shoulder to left hip, front and back
    t_y = [1.060, 1.150, 1.270, 1.365, 1.445]
    t_rx = [0.138, 0.118, 0.132, 0.152, 0.150]
    t_rz = [0.100, 0.086, 0.094, 0.104, 0.074]
    t_cz = [0.000, 0.000, 0.004, 0.010, -0.004]

    def torso_z(x, y, side):
        rx = float(np.interp(y, t_y, t_rx))
        rz = float(np.interp(y, t_y, t_rz))
        cz = float(np.interp(y, t_y, t_cz))
        return cz + side * (rz * math.sqrt(max(0.0, 1.0 - (x / rx) ** 2)) + 0.007)

    for side in (1.0, -1.0):
        pts = []
        for k in range(9):
            f = k / 8.0
            x = -0.105 + 0.200 * f
            y = 1.425 - 0.330 * f
            pts.append(np.array([x, y, torso_z(x, y, side)]))
        for k in range(8):
            p0, p1 = pts[k], pts[k + 1]
            dd = (p1 - p0) / np.linalg.norm(p1 - p0)
            w = np.cross(dd, Z) * 0.019
            quad = []
            for p, sg, u, t in ((p0, -1, 0.0, k / 8.0), (p0, 1, 1.0, k / 8.0), (p1, 1, 1.0, (k + 1) / 8.0), (p1, -1, 0.0, (k + 1) / 8.0)):
                q = p + w * sg
                q[2] = torso_z(q[0], q[1], side)
                m.v.append(tuple(q))
                quad.append((len(m.v) - 1, m._uv("strap", u, t)))
            g = []
            m._add_face("sena_body", quad, (p0 + p1) * 0.5 - np.array([0, 0, side * 0.2]), g)
            m.smooth_groups.append(g)

    # ---- hair: a cap over the skull, open at the face, with choppy locks over it
    H = "sena_hair"

    def cy(y):
        return (1.790 - y) / 0.25
    m.loft([
        ((0, 1.790, -0.006), 0.004, 0.004, cy(1.790)),
        ((0, 1.783, -0.006), 0.044, 0.050, cy(1.783)),
        ((0, 1.758, -0.006), 0.074, 0.085, cy(1.758)),
        ((0, 1.714, -0.006), 0.092, 0.103, cy(1.714)),
        ((0, 1.690, -0.004), 0.096, 0.106, cy(1.690)),
    ], 12, "haircap", mat=H, xf=head_xf)
    back = (-2.25, 2.25)
    m.loft([
        ((0, 1.690, -0.004), 0.096, 0.106, cy(1.690)),
        ((0, 1.640, -0.004), 0.099, 0.108, cy(1.640)),
        ((0, 1.590, -0.006), 0.097, 0.103, cy(1.590)),
        ((0, 1.550, -0.012), 0.086, 0.090, cy(1.550)),
    ], 10, "haircap", mat=H, arc=back, double=True, xf=head_xf)

    def on_head(deg_from_front, y, out=0.0):
        """A point on the hair cap. 0 deg is the face, +90 her left ear, 180 the nape."""
        a = math.radians(deg_from_front)
        # cap radius by height
        ys = [1.55, 1.59, 1.64, 1.69, 1.714, 1.758, 1.783]
        rx = [0.086, 0.097, 0.099, 0.096, 0.092, 0.074, 0.044]
        rz = [0.090, 0.103, 0.108, 0.106, 0.103, 0.085, 0.050]
        ex = float(np.interp(y, ys, rx)) + out
        ez = float(np.interp(y, ys, rz)) + out
        return np.array([math.sin(a) * ex, y, math.cos(a) * ez - 0.005])

    rnd = random.Random(7)

    def lock(root, tip, width, thick=0.012, bulge=0.012, twist=0.0):
        root = np.array(root)
        tip = np.array(tip)
        d = tip - root
        ln = np.linalg.norm(d)
        d = d / ln
        radial = np.array([root[0], 0.0, root[2]])
        radial = radial / max(np.linalg.norm(radial), 1e-6)
        a = np.cross(Y, radial)                    # along the scalp
        if np.linalg.norm(a) < 1e-6:
            a = X
        a = a - d * np.dot(a, d)
        a = a / np.linalg.norm(a)
        b = np.cross(d, a)
        if np.dot(b, radial) < 0:
            b = -b
        if twist:
            a, b = a * math.cos(twist) + b * math.sin(twist), b * math.cos(twist) - a * math.sin(twist)
        mid = (root * 0.45 + tip * 0.55) + b * bulge
        m.loft([
            (root - b * thick * 0.6, width, thick, 0.0),
            (mid, width * 0.80, thick * 0.9, 0.55),
            (root * 0.14 + tip * 0.86 + b * bulge * 0.3, width * 0.42, thick * 0.55, 0.86),
            (tip, width * 0.05, thick * 0.1, 1.0),
        ], 4, "lock", mat=H, a=a, b=-b, cap0=True, xf=head_xf)

    # fringe: parted off-centre, longest between the eyes
    fringe = [(-56, 1.668, 0.036), (-36, 1.676, 0.034), (-17, 1.664, 0.032), (0, 1.636, 0.026),
              (15, 1.668, 0.032), (33, 1.660, 0.034), (54, 1.672, 0.036)]
    for deg, tip_y, w in fringe:
        r = on_head(deg, 1.722, -0.004)
        t = on_head(deg + rnd.uniform(-4, 4), tip_y, 0.012)
        lock(r, t, w, 0.011, 0.016)
    # side pieces framing the jaw
    for deg, tip_y, fwd in ((-78, 1.560, 0.018), (80, 1.548, 0.020), (-98, 1.575, 0.0), (100, 1.565, 0.0)):
        r = on_head(deg, 1.700, -0.004)
        t = on_head(deg, tip_y, 0.016) + np.array([0, 0, fwd])
        lock(r, t, 0.038, 0.012, 0.014)
    # upper layer round the back
    for deg in (-150, -122, 180, 124, 152):
        r = on_head(deg, 1.716, -0.004)
        t = on_head(deg + rnd.uniform(-6, 6), 1.600 + rnd.uniform(-0.012, 0.012), 0.030)
        lock(r, t, 0.044, 0.013, 0.020)
    # lower layer: the choppy ends at the nape
    for deg in (-166, -136, -108, 108, 138, 166, 180):
        r = on_head(deg, 1.640, -0.004)
        t = on_head(deg + rnd.uniform(-8, 8), 1.515 + rnd.uniform(-0.012, 0.014), 0.030)
        lock(r, t, 0.040, 0.012, 0.016)
    # crown tufts that catch the wind
    for deg, lift in ((-140, 0.016), (170, 0.022), (120, 0.014), (-60, 0.008), (40, 0.010)):
        r = on_head(deg, 1.765, -0.006)
        t = on_head(deg + rnd.uniform(-10, 10), 1.712, 0.008 + lift * 0.4)
        lock(r, t, 0.036, 0.010, 0.010)

    m.finish()
    return m


# ---------------------------------------------------------------- texture
def paint():
    im = Image.new("RGB", (TEX, TEX), (20, 20, 22))
    d = ImageDraw.Draw(im)
    rnd = random.Random(3)

    def c8(c):
        return tuple(int(max(0.0, min(1.0, v)) * 255) for v in c)

    def fill(name, col, grain=0.03, shade=0.0):
        """Base coat with pixel grain; shade darkens towards the bottom of the rect."""
        x, y, w, h = RECTS[name]
        for j in range(h):
            for i in range(w):
                k = 1.0 + rnd.uniform(-grain, grain) - shade * (j / h)
                # chunky 2px weave
                if (i // 2 + j // 2) % 2 == 0:
                    k -= grain * 0.6
                im.putpixel((x + i, y + j), c8([v * k for v in col]))

    def px(name, u, t):
        x, y, w, h = RECTS[name]
        return x + int(round(u * (w - 1))), y + int(round(t * (h - 1)))

    def rect(name, u0, t0, u1, t1, col):
        a = px(name, u0, t0)
        b = px(name, u1, t1)
        d.rectangle([a[0], a[1], b[0], b[1]], fill=c8(col))

    def hline(name, t, col, u0=0.0, u1=1.0):
        rect(name, u0, t, u1, t, col)

    def vline(name, u, col, t0=0.0, t1=1.0):
        rect(name, u, t0, u, t1, col)

    SKIN = (0.93, 0.79, 0.69)
    SKIN_SH = (0.80, 0.63, 0.55)
    HAIR = (0.93, 0.94, 0.96)
    HAIR_SH = (0.78, 0.81, 0.87)
    HAIR_DK = (0.54, 0.58, 0.68)
    BLACK = (0.105, 0.11, 0.125)
    BLACK_HI = (0.19, 0.20, 0.23)
    PANTS = (0.17, 0.175, 0.19)
    PANTS_HI = (0.25, 0.255, 0.275)
    PANTS_DK = (0.10, 0.105, 0.115)
    JACKET = (0.60, 0.60, 0.59)
    JACKET_HI = (0.68, 0.68, 0.67)
    JACKET_SH = (0.47, 0.475, 0.47)
    JACKET_DK = (0.36, 0.365, 0.37)
    WEB = (0.24, 0.245, 0.25)
    METAL = (0.62, 0.64, 0.66)
    TEAL = (0.35, 0.86, 0.78)

    # ---- face (front of the head is the middle of the rect)
    fill("face", SKIN, 0.012)
    x, y, w, h = RECTS["face"]
    # scalp sides and back carry hair colour in case a gap shows
    for i in range(w):
        u = i / (w - 1)
        if u < 0.27 or u > 0.73:
            d.line([x + i, y, x + i, y + h - 1], fill=c8(HAIR_SH))
    d.rectangle([x, y, x + w - 1, y + 13], fill=c8(HAIR_SH))
    cx = x + w // 2
    # soft jaw shadow and cheek
    d.rectangle([x + 26, y + 60, x + 69, y + 63], fill=c8(SKIN_SH))
    INK = (0.13, 0.12, 0.16)
    for sx in (-1, 1):
        ex = cx + sx * 9
        ey = y + 34
        # brow: a short stroke, lifting outwards
        d.line([ex - 3 * sx, ey - 8, ex + 4 * sx, ey - 9], fill=c8((0.66, 0.67, 0.74)))
        # a reduced, round eye: one dark oval, a grey iris and a single glint
        d.ellipse([ex - 3, ey - 4, ex + 3, ey + 4], fill=c8(INK))
        d.ellipse([ex - 2, ey - 2, ex + 2, ey + 3], fill=c8((0.40, 0.47, 0.56)))
        d.ellipse([ex - 1, ey - 1, ex + 1, ey + 2], fill=c8(INK))
        d.point([ex - 1, ey - 2], fill=c8((1, 1, 1)))
        d.point([ex - 2, ey - 2], fill=c8((1, 1, 1)))
        # upper lid: a heavier line with a flick at the outer corner
        d.line([ex - 3, ey - 4, ex + 3, ey - 4], fill=c8(INK))
        d.point([ex + 4 * sx, ey - 4], fill=c8(INK))
        d.point([ex + 5 * sx, ey - 5], fill=c8(INK))
    # nose and mouth
    d.rectangle([cx, y + 43, cx, y + 44], fill=c8(SKIN_SH))
    d.rectangle([cx - 2, y + 50, cx + 2, y + 50], fill=c8((0.66, 0.42, 0.40)))

    if FACE == "pixel":
        pixel_face(im, c8, SKIN, SKIN_SH, HAIR_SH)

    # ---- hair
    fill("haircap", HAIR, 0.015)
    x, y, w, h = RECTS["haircap"]
    for i in range(0, w, 5):
        ln = rnd.randint(h // 4, h // 2)
        d.line([x + i, y + h - ln, x + i, y + h - 1], fill=c8(HAIR_SH))
    fill("lock", HAIR, 0.012)
    x, y, w, h = RECTS["lock"]
    for i in range(w):
        u = i / (w - 1)
        # four faces per lock: shade two of them, and streak towards the tip
        if i % 8 == 4:
            d.line([x + i, y + 30, x + i, y + h - 1], fill=c8(HAIR_SH))
    d.rectangle([x, y + h - 5, x + w - 1, y + h - 1], fill=c8(HAIR_SH))

    # ---- flats
    fill("black", BLACK, 0.03)
    fill("skin", SKIN, 0.012)
    fill("strap", WEB, 0.05)
    x, y, w, h = RECTS["strap"]
    for j in range(2, h, 6):
        d.line([x, y + j, x + w - 1, y + j], fill=c8(PANTS_DK))
    fill("pack", (0.30, 0.305, 0.30), 0.04, 0.2)
    rect("pack", 0.0, 0.42, 1.0, 0.47, WEB)
    rect("pack", 0.40, 0.42, 0.60, 0.50, METAL)
    rect("pack", 0.0, 0.0, 1.0, 0.04, JACKET_DK)

    # ---- turtleneck: ribbed
    fill("torso", BLACK, 0.03)
    x, y, w, h = RECTS["torso"]
    for i in range(0, w, 4):
        d.line([x + i, y, x + i, y + h - 1], fill=c8(BLACK_HI))
    fill("hips", PANTS, 0.04)
    rect("hips", 0.44, 0.0, 0.56, 0.75, PANTS_DK)          # fly
    for u in (0.22, 0.78):
        rect("hips", u - 0.05, 0.10, u + 0.05, 0.14, PANTS_HI)  # pocket mouths

    # ---- belt with a buckle at the front
    fill("belt", WEB, 0.05)
    hline("belt", 0.0, PANTS_DK)
    hline("belt", 1.0, PANTS_DK)
    rect("belt", 0.46, 0.15, 0.54, 0.85, METAL)
    for u in (0.12, 0.30, 0.70, 0.88):
        rect("belt", u - 0.02, 0.0, u + 0.02, 1.0, BLACK)   # pouches

    # ---- jacket: light grey, dark shoulder yokes, open over the black top
    fill("jacket", JACKET, 0.03, 0.10)
    x, y, w, h = RECTS["jacket"]
    rect("jacket", 0.0, 0.0, 1.0, 0.07, JACKET_SH)
    # worn open: a zip and facing down each front edge (the rect's two sides)
    rect("jacket", 0.0, 0.0, 0.035, 1.0, JACKET_HI)
    rect("jacket", 0.965, 0.0, 1.0, 1.0, JACKET_HI)
    vline("jacket", 0.0, JACKET_DK)
    vline("jacket", 1.0, JACKET_DK)
    vline("jacket", 0.045, JACKET_SH)
    vline("jacket", 0.955, JACKET_SH)
    # shoulder yokes
    for u in (0.25, 0.75):
        rect("jacket", u - 0.07, 0.03, u + 0.07, 0.20, JACKET_DK)
    # side seams, chest pockets, back yoke
    for u in (0.25, 0.75):
        vline("jacket", u, JACKET_SH, 0.20, 0.86)
    for u in (0.13, 0.87):
        rect("jacket", u - 0.045, 0.42, u + 0.045, 0.44, JACKET_SH)
        rect("jacket", u - 0.045, 0.44, u + 0.045, 0.62, JACKET_HI)
        rect("jacket", u - 0.045, 0.62, u + 0.045, 0.63, JACKET_SH)
    hline("jacket", 0.30, JACKET_SH, 0.32, 0.68)
    vline("jacket", 0.5, JACKET_SH, 0.30, 0.86)
    # ribbed hem
    rect("jacket", 0.0, 0.86, 1.0, 1.0, JACKET_DK)
    for i in range(0, w, 3):
        d.line([x + i, y + int(0.87 * h), x + i, y + h - 1], fill=c8(WEB))

    fill("collar", JACKET, 0.03)
    hline("collar", 0.0, JACKET_HI)
    rect("collar", 0.0, 0.80, 1.0, 1.0, JACKET_SH)

    # ---- sleeve (shoulder at the top of the rect, cuff at the bottom)
    fill("sleeve", JACKET, 0.03, 0.08)
    rect("sleeve", 0.0, 0.0, 1.0, 0.10, JACKET_DK)        # yoke continues over the shoulder
    rect("sleeve", 0.40, 0.26, 0.60, 0.46, JACKET_DK)     # unit patch on the upper arm
    rect("sleeve", 0.44, 0.30, 0.56, 0.42, BLACK)
    a = px("sleeve", 0.46, 0.40)
    b = px("sleeve", 0.54, 0.32)
    d.line([a[0], a[1], b[0], b[1]], fill=c8(JACKET))
    hline("sleeve", 0.62, JACKET_SH)
    hline("sleeve", 0.74, JACKET_SH)
    rect("sleeve", 0.0, 0.86, 1.0, 1.0, JACKET_DK)        # ribbed cuff
    x, y, w, h = RECTS["sleeve"]
    for i in range(0, w, 3):
        d.line([x + i, y + int(0.87 * h), x + i, y + h - 1], fill=c8(WEB))
    vline("sleeve", 0.0, JACKET_SH)

    # ---- fingerless glove
    fill("glove", BLACK, 0.04)
    rect("glove", 0.0, 0.0, 1.0, 0.10, WEB)
    rect("glove", 0.36, 0.22, 0.64, 0.46, BLACK_HI)       # knuckle guard on the back of the hand
    rect("glove", 0.0, 0.68, 1.0, 1.0, SKIN)
    for u in (0.38, 0.50, 0.62):
        vline("glove", u, SKIN_SH, 0.70, 1.0)
    for u in (0.12, 0.88):
        vline("glove", u, SKIN_SH, 0.70, 1.0)

    # ---- boots
    fill("boot", BLACK, 0.04)
    rect("boot", 0.0, 0.0, 1.0, 0.08, BLACK_HI)
    for t in (0.22, 0.40, 0.58, 0.76):
        hline("boot", t, BLACK_HI, 0.38, 0.62)             # laces up the front
    vline("boot", 0.5, PANTS_DK)
    fill("sole", BLACK, 0.04)
    x, y, w, h = RECTS["sole"]
    # the loop seam runs under the foot: both edges of the rect are the tread
    d.rectangle([x, y, x + 5, y + h - 1], fill=c8((0.05, 0.05, 0.055)))
    d.rectangle([x + w - 6, y, x + w - 1, y + h - 1], fill=c8((0.05, 0.05, 0.055)))
    d.line([x + 6, y, x + 6, y + h - 1], fill=c8(BLACK_HI))
    d.line([x + w - 7, y, x + w - 7, y + h - 1], fill=c8(BLACK_HI))
    rect("sole", 0.3, 0.80, 0.7, 1.0, BLACK_HI)            # toe cap

    # ---- trousers
    fill("pants", PANTS, 0.04, 0.06)
    vline("pants", 0.25, PANTS_DK)
    vline("pants", 0.75, PANTS_DK)
    # cargo pocket on the outside of the thigh
    rect("pants", 0.15, 0.30, 0.37, 0.50, PANTS_HI)
    rect("pants", 0.15, 0.30, 0.37, 0.34, PANTS_DK)
    rect("pants", 0.25, 0.34, 0.27, 0.37, METAL)
    # knee panel
    rect("pants", 0.38, 0.56, 0.62, 0.70, PANTS_HI)
    hline("pants", 0.56, PANTS_DK, 0.38, 0.62)
    hline("pants", 0.70, PANTS_DK, 0.38, 0.62)
    # creases where the leg blouses into the boot
    for u in (0.08, 0.2, 0.33, 0.47, 0.6, 0.72, 0.9):
        vline("pants", u, PANTS_DK, 0.86, 1.0)

    fill("holster", BLACK, 0.04)
    rect("holster", 0.1, 0.05, 0.9, 0.22, WEB)
    rect("holster", 0.35, 0.10, 0.65, 0.18, METAL)
    return im


def pixel_face(im, c8, skin, skin_sh, hair_sh):
    """The face as a 32x22 thumbnail blown up 3x: big square texels, eyes that
    are little more than shadow under the brow, in the late-90s console manner."""
    x, y, w, h = RECTS["face"]
    lw, lh = 32, 22
    sm = Image.new("RGB", (lw, lh), c8(skin))
    q = sm.load()
    deep = (0.66, 0.49, 0.44)
    hi = (0.98, 0.86, 0.77)
    ink = (0.16, 0.14, 0.18)

    def put(i, j, col):
        if 0 <= i < lw and 0 <= j < lh:
            q[i, j] = c8(col)

    for j in range(lh):
        for i in range(lw):
            u = i / (lw - 1)
            if u < 0.27 or u > 0.73 or j < 5:
                put(i, j, hair_sh)
            elif i in (9, 22):
                put(i, j, skin_sh)                 # the cheeks turn away
            elif i in (10, 21) and j > 12:
                put(i, j, skin_sh)
    for i in range(10, 22):
        put(i, 5, skin_sh)                         # shade under the fringe
        put(i, 6, skin_sh if i % 3 else skin)
    for sx, e0 in ((-1, 11), (1, 18)):
        # brow, then the eye: three texels under it
        for i in range(e0, e0 + 3):
            put(i, 9, deep)
            put(i, 10, ink)
            put(i, 11, skin_sh)
        # pupil in the middle, iris either side, so she looks straight ahead
        put(e0, 10, (0.38, 0.46, 0.58))
        put(e0 + 2, 10, (0.38, 0.46, 0.58))
        put(e0 + (2 if sx < 0 else 0), 9, skin_sh)
    # nose: a lit bridge with shade down one side and under the tip
    for j in (10, 11, 12, 13):
        put(15, j, hi)
        put(16, j, skin_sh)
    put(15, 14, skin_sh)
    put(16, 14, deep)
    # mouth and the shadow beneath the lip
    for i in (15, 16):
        put(i, 16, (0.62, 0.42, 0.40))
    put(14, 16, skin_sh)
    put(17, 16, skin_sh)
    put(15, 17, skin_sh)
    put(16, 17, skin_sh)
    for i in range(11, 21):
        put(i, 20, skin_sh)
        put(i, 21, deep)
    big = sm.resize((lw * 3, lh * 3), Image.NEAREST).crop((0, 0, w, h))
    im.paste(big, (x, y))


def main():
    global FACE
    for arg in sys.argv[1:]:
        if arg.startswith("--face="):
            FACE = arg.split("=", 1)[1]
    os.makedirs(OUT, exist_ok=True)
    m = build()
    tris = m.write(os.path.join(OUT, "sena_tpose.obj"), "sena_tpose.mtl")
    with open(os.path.join(OUT, "sena_tpose.mtl"), "w") as f:
        for name in ("sena_body", "sena_hair"):
            f.write("newmtl %s\nKa 1 1 1\nKd 1 1 1\nKs 0 0 0\nillum 1\nmap_Kd sena.png\n\n" % name)
    paint().save(os.path.join(OUT, "sena.png"))
    ys = [p[1] for p in m.v]
    print("verts %d  tris %d  height %.3f..%.3f" % (len(m.v), tris, min(ys), max(ys)))


if __name__ == "__main__":
    main()
