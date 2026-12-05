#!/usr/bin/env python3
"""Paints the dialogue portraits as pixel art.

Each face is drawn large from simple shapes, reduced to 60x68 and snapped to a
small palette, which gives the hand-pixelled codec look. Three frames per
character (neutral, talking, blink) are written side by side:

    python3 tools/make_portraits.py     ->  assets/portraits/<look>.png
"""
import os
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "assets/portraits")
W, H, S = 60, 68, 8


def rgb(c, k=1.0):
    return tuple(max(0, min(255, int(v * 255 * k))) for v in c) + (255,)


def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


class Canvas:
    def __init__(self):
        self.im = Image.new("RGB", (W * S, H * S), (0, 0, 0))
        self.d = ImageDraw.Draw(self.im, "RGBA")

    def poly(self, pts, col, outline=None, ow=1.0):
        p = [(x * S, y * S) for x, y in pts]
        self.d.polygon(p, fill=col)
        if outline:
            self.d.line(p + [p[0]], fill=outline, width=int(ow * S), joint="curve")

    def line(self, pts, col, w=1.0):
        self.d.line([(x * S, y * S) for x, y in pts], fill=col, width=max(1, int(w * S)), joint="curve")

    def ell(self, cx, cy, rx, ry, col, outline=None, ow=1.0):
        box = [(cx - rx) * S, (cy - ry) * S, (cx + rx) * S, (cy + ry) * S]
        self.d.ellipse(box, fill=col, outline=outline, width=int(ow * S) if outline else 0)

    def shade(self, pts, col, alpha):
        ov = Image.new("RGBA", self.im.size, (0, 0, 0, 0))
        ImageDraw.Draw(ov).polygon([(x * S, y * S) for x, y in pts], fill=col[:3] + (int(alpha * 255),))
        self.im.paste(ov, (0, 0), ov)

    def glow(self, pts, col, w, blur):
        ov = Image.new("RGBA", self.im.size, (0, 0, 0, 0))
        ImageDraw.Draw(ov).line([(x * S, y * S) for x, y in pts], fill=col, width=int(w * S))
        ov = ov.filter(ImageFilter.GaussianBlur(blur * S))
        self.im.paste(ov, (0, 0), ov)
        self.im.paste(ov, (0, 0), ov)


def background(c):
    for y in range(H):
        t = y / H
        col = mix((0.035, 0.085, 0.085), (0.02, 0.045, 0.05), t)
        c.d.rectangle([0, y * S, W * S, (y + 1) * S], fill=rgb(col))
    for x in range(6, W, 12):
        c.line([(x, 0), (x, H)], (60, 110, 100, 26), 0.25)
    for y in range(8, H, 12):
        c.line([(0, y), (W, y)], (60, 110, 100, 26), 0.25)


def face_outline(p):
    jw, cw, cy = p.get("jaw", 11.0), p.get("chin", 4.0), p.get("chin_y", 47.0)
    fw = p.get("face_w", 12.5)
    return [(30 - fw + 1.5, 17), (30 - fw, 24), (30 - fw, 31), (30 - jw, 39), (30 - cw - 2.5, 44.5), (30 - cw, cy),
            (30 + cw, cy), (30 + cw + 2.5, 44.5), (30 + jw, 39), (30 + fw, 31), (30 + fw, 24), (30 + fw - 1.5, 17),
            (30 + 7, 12.5), (30, 11.5), (30 - 7, 12.5)]


def eye(c, p, cx, cy, side, blink):
    ew, eh = p.get("eye_w", 4.2), p.get("eye_h", 2.3)
    ink = rgb(p.get("ink", (0.10, 0.08, 0.09)))
    tilt = p.get("eye_tilt", 0.5) * side
    if blink:
        c.line([(cx - ew, cy + 0.6 - tilt * 0.3), (cx, cy + 1.3), (cx + ew, cy + 0.6 + tilt * 0.3)], ink, 0.9)
        return
    white = rgb(p.get("eye_white", (0.90, 0.92, 0.88)))
    c.poly([(cx - ew, cy + 0.3 - tilt * 0.4), (cx - ew * 0.5, cy - eh), (cx + ew * 0.5, cy - eh), (cx + ew, cy + 0.3 + tilt * 0.4),
            (cx + ew * 0.6, cy + eh * 0.8), (cx - ew * 0.6, cy + eh * 0.8)], white)
    iris = p["iris"]
    look = p.get("look_x", 0.4)
    c.ell(cx + look, cy - 0.1, eh * 0.95, eh * 1.0, rgb(iris, 0.75))
    c.ell(cx + look, cy + 0.3, eh * 0.75, eh * 0.7, rgb(iris, 1.25))
    c.ell(cx + look, cy - 0.1, eh * 0.42, eh * 0.5, (12, 12, 16, 255))
    c.ell(cx + look - 0.9, cy - 0.9, 0.55, 0.55, (255, 255, 250, 255))
    # upper lid, heavier for lashes
    lid = p.get("lid", 0.9)
    c.line([(cx - ew - 0.3, cy + 0.4 - tilt * 0.4), (cx - ew * 0.5, cy - eh - 0.1), (cx + ew * 0.5, cy - eh - 0.1),
            (cx + ew + 0.3, cy + 0.4 + tilt * 0.4)], ink, lid)
    if p.get("lashes"):
        ox = cx + side * (ew + 0.2)
        c.line([(ox - side * 0.4, cy + 0.1), (ox + side * 0.7, cy - 0.9)], ink, 0.5)
    if p.get("bags"):
        c.line([(cx - ew * 0.7, cy + eh + 1.2), (cx + ew * 0.7, cy + eh + 1.2)], rgb(p["skin"], 0.72), 0.5)


def base_face(c, p, mouth, blink):
    skin = p["skin"]
    ink = rgb(p.get("ink", (0.10, 0.08, 0.09)))
    # neck
    nw = p.get("neck_w", 5.0)
    c.poly([(30 - nw, 40), (30 + nw, 40), (30 + nw + 1, 56), (30 - nw - 1, 56)], rgb(skin, 0.80))
    c.shade([(30 - nw, 44), (30 + nw, 44), (30 + nw, 50), (30, 52), (30 - nw, 50)], (30, 20, 25), 0.38)
    # ears
    for sx in (-1, 1):
        ex = 30 + sx * (p.get("face_w", 12.5) + 0.6)
        c.ell(ex, 31, 1.8, 3.4, rgb(skin, 0.86), ink, 0.5)
    fo = face_outline(p)
    c.poly(fo, rgb(skin), ink, 0.9)
    # form shadow on the side away from the light, and under the hairline
    c.shade([(34, 12), (44, 14), (43, 31), (41, 40), (36, 46.5), (33, 47), (38, 40), (39, 30), (38, 20)], (60, 30, 50), 0.26)
    c.shade([(18, 14), (42, 14), (42, 19), (30, 18), (18, 19)], (50, 25, 45), 0.22)
    # cheek light
    c.shade([(19.5, 33), (24, 32), (25, 37), (21, 39)], (255, 240, 220), 0.16)
    ey = p.get("eye_y", 30.0)
    ex = p.get("eye_x", 6.6)
    for sx in (-1, 1):
        eye(c, p, 30 + sx * ex, ey, sx, blink)
        # brow
        by = ey - p.get("brow_h", 4.6)
        ba = p.get("brow_tilt", 0.6)
        c.line([(30 + sx * (ex - 3.6), by + ba), (30 + sx * (ex + 0.5), by - 0.4), (30 + sx * (ex + 3.9), by + 0.3 - ba * 0.2)],
               rgb(p.get("brow", p["hair"]), 0.75), p.get("brow_w", 0.8))
    # nose
    c.line([(30.6, 34.5), (31.6, 37.6), (30.2, 38.4)], rgb(skin, 0.62), 0.6)
    c.shade([(31.2, 33), (32.6, 37.5), (31.4, 38.3)], (70, 35, 50), 0.25)
    # mouth
    my = p.get("mouth_y", 42.0)
    mw = p.get("mouth_w", 3.4)
    lip = p.get("lip")
    if mouth:
        c.poly([(30 - mw * 0.8, my - 0.5), (30 + mw * 0.8, my - 0.5), (30 + mw * 0.55, my + 2.0), (30 - mw * 0.55, my + 2.0)], (48, 18, 22, 255))
        c.line([(30 - mw * 0.6, my - 0.2), (30 + mw * 0.6, my - 0.2)], (225, 220, 210, 255), 0.5)
        if lip:
            c.line([(30 - mw * 0.55, my + 2.2), (30 + mw * 0.55, my + 2.2)], rgb(lip), 0.7)
    else:
        sm = p.get("smile", 0.0)
        c.line([(30 - mw, my - sm), (30 - mw * 0.4, my + 0.2), (30 + mw * 0.4, my + 0.2), (30 + mw, my - sm)], rgb(skin, 0.42), 0.7)
        if lip:
            c.line([(30 - mw * 0.6, my + 1.1), (30 + mw * 0.6, my + 1.1)], rgb(lip), 0.9)
        else:
            c.line([(30 - mw * 0.5, my + 1.6), (30 + mw * 0.5, my + 1.6)], rgb(skin, 0.78), 0.5)
    for ln in p.get("lines", []):
        c.line(ln, rgb(skin, 0.66), 0.5)


def shoulders(c, p):
    top = p["top"]
    ink = (10, 14, 16, 255)
    sw = p.get("shoulder", 25.0)
    c.poly([(30 - sw, 68), (30 - sw + 2, 58), (30 - 9, 52.5), (30 - 5, 51), (30 + 5, 51), (30 + 9, 52.5), (30 + sw - 2, 58), (30 + sw, 68)],
           rgb(top), ink, 0.9)
    c.shade([(31, 51), (30 + 9, 52.5), (30 + sw - 2, 58), (30 + sw, 68), (36, 68)], (0, 0, 10), 0.30)


# ------------------------------------------------------------ characters --

def sena(c, mouth, blink):
    p = dict(skin=(0.93, 0.80, 0.72), hair=(0.83, 0.86, 0.84), iris=(0.36, 0.62, 0.56), jaw=10.2, chin=3.2, chin_y=46.6,
             eye_w=4.5, eye_h=2.6, lashes=True, lid=1.1, lip=(0.72, 0.42, 0.42), brow=(0.50, 0.53, 0.52), brow_w=0.7,
             neck_w=4.2, top=(0.16, 0.27, 0.29), shoulder=22.0, face_w=12.0, brow_tilt=0.9, mouth_w=3.0)
    hair, hd, hl, ink = rgb(p["hair"]), rgb(p["hair"], 0.66), rgb(p["hair"], 1.12), (26, 30, 34, 255)
    # back hair: asymmetric bob, long on the viewer's right
    c.poly([(15, 30), (14.5, 18), (19, 9.5), (30, 6.5), (41, 9), (46.5, 18), (48, 34), (47.5, 47), (44, 50), (41, 44), (19, 36), (16.5, 38)], hd, ink, 0.9)
    shoulders(c, p)
    # high collar with the amber unit stripe
    c.poly([(21.5, 54), (24.5, 46), (28, 50.5), (30, 53), (32, 50.5), (35.5, 46), (38.5, 54), (30, 58)], rgb((0.12, 0.20, 0.22)), (10, 14, 16, 255), 0.8)
    c.poly([(8, 60), (16.5, 56.2), (17.5, 58.4), (8.6, 62.6)], rgb((0.88, 0.60, 0.20)))
    c.line([(30, 58), (30, 68)], (10, 14, 16, 255), 0.7)
    base_face(c, p, mouth, blink)
    # interface seam under the eye: the one visible sign of the prosthetic body
    c.line([(38.6, 34.4), (40.6, 36.2), (40.4, 39.6)], (190, 150, 120, 255), 0.45)
    c.ell(40.5, 36.2, 0.55, 0.55, rgb((0.95, 0.66, 0.22)))
    # fringe swept across the brow from a left part
    c.poly([(16.5, 27), (15.5, 17), (20, 10), (30, 7.2), (40.5, 9.5), (45.5, 17), (46.5, 30), (44.2, 40), (42.6, 30), (41.5, 23.5),
            (38.5, 20.5), (33, 22.5), (28, 20.4), (23.5, 23.6), (20.6, 21.5), (19, 26), (17.8, 33)], hair, ink, 0.9)
    c.shade([(31, 7.4), (40.5, 9.5), (45.5, 17), (46.5, 30), (44.2, 40), (43, 30), (41.5, 22), (37, 14)], (40, 60, 70), 0.30)
    for a, b in (((22.5, 11.5), (20.8, 20.5)), ((27.5, 9.5), (27.6, 19.6)), ((34, 9.6), (36.5, 20)), ((43.6, 20), (44.6, 36))):
        c.line([a, b], hd, 0.5)
    c.line([(24.5, 10.2), (23.2, 17.5)], hl, 0.8)
    c.line([(30.5, 8.8), (31.6, 16.5)], hl, 0.7)


def oyama(c, mouth, blink):
    p = dict(skin=(0.86, 0.74, 0.66), hair=(0.62, 0.65, 0.64), iris=(0.30, 0.32, 0.30), jaw=10.8, chin=3.8, eye_w=4.0, eye_h=1.9,
             lid=0.9, lip=(0.58, 0.36, 0.36), brow_tilt=0.3, top=(0.25, 0.28, 0.29), shoulder=23.0, look_x=0.0, mouth_w=3.2,
             lines=[[(23.2, 37.5), (22.2, 41.2)], [(36.8, 37.5), (37.8, 41.2)], [(25.5, 21.5), (34.5, 21.5)], [(21.5, 33.6), (24.5, 34.2)], [(38.5, 33.6), (35.5, 34.2)]])
    hair, hd, ink = rgb(p["hair"]), rgb(p["hair"], 0.68), (24, 28, 30, 255)
    c.poly([(14.5, 50), (14, 20), (19, 10), (30, 7), (41, 10), (46, 20), (45.5, 50), (40, 52), (20, 52)], hd, ink, 0.9)
    shoulders(c, p)
    c.poly([(24, 52), (30, 60), (36, 52), (34, 50.5), (30, 55), (26, 50.5)], rgb((0.80, 0.82, 0.78)))
    c.poly([(28.6, 56), (31.4, 56), (32.2, 68), (27.8, 68)], rgb((0.16, 0.30, 0.30)))
    c.line([(24, 52), (19, 68)], (10, 14, 16, 255), 0.6)
    c.line([(36, 52), (41, 68)], (10, 14, 16, 255), 0.6)
    base_face(c, p, mouth, blink)
    # centre part, straight to the shoulders
    c.poly([(30, 8), (22, 9.5), (16, 16), (15, 30), (15.2, 48), (18.6, 49), (18.4, 30), (19.6, 22), (24, 17.5), (29.6, 13.2)], hair, ink, 0.9)
    c.poly([(30, 8), (38, 9.5), (44, 16), (45, 30), (44.8, 48), (41.4, 49), (41.6, 30), (40.4, 22), (36, 17.5), (30.4, 13.2)], hair, ink, 0.9)
    c.shade([(30.4, 8), (38, 9.5), (44, 16), (45, 30), (44.8, 48), (41.4, 49), (41.6, 30), (40.4, 22)], (30, 40, 50), 0.28)
    for x in (17, 43):
        c.line([(x, 22), (x - 0.2 * (30 - x) / 13, 46)], hd, 0.5)
    # thin rectangular glasses
    g = (36, 66, 64, 255)
    for sx in (-1, 1):
        cx = 30 + sx * 6.6
        c.poly([(cx - 5, 27.2), (cx + 5, 27.2), (cx + 4.6, 33.2), (cx - 4.6, 33.2)], (150, 215, 200, 34), g, 0.6)
    c.line([(28.4, 28.6), (31.6, 28.6)], g, 0.6)


def moth(c, mouth, blink):
    # the handler: a heavyset man whose eyes were replaced with implant optics
    p = dict(skin=(0.80, 0.67, 0.57), hair=(0.13, 0.14, 0.16), iris=(0.2, 0.2, 0.2), jaw=12.4, chin=5.6, chin_y=47.6, face_w=13.0,
             top=(0.27, 0.40, 0.33), shoulder=27.0, neck_w=6.6, brow_tilt=0.5, brow_w=1.2, brow_h=4.4, mouth_w=3.8, smile=0.25,
             lines=[[(22.2, 37.6), (21.4, 41.4)], [(37.8, 37.6), (38.6, 41.4)]])
    hair, hl, ink = rgb(p["hair"]), rgb((0.30, 0.32, 0.35)), (8, 9, 12, 255)
    c.poly([(15.6, 27), (15, 17), (19.6, 9.6), (30, 6.8), (40.4, 9.6), (45, 17), (44.4, 27)], hair, ink, 0.9)
    shoulders(c, p)
    # field coat with a stand collar
    c.poly([(19.5, 56.5), (22.5, 49.5), (27, 53), (30, 56.5), (33, 53), (37.5, 49.5), (40.5, 56.5), (30, 62)], rgb((0.20, 0.31, 0.26)), (10, 14, 16, 255), 0.8)
    c.line([(30, 62), (30, 68)], (10, 14, 16, 255), 0.7)
    base_face(c, p, mouth, True)
    # stubble along the jaw
    c.shade([(18.6, 37), (22, 43.5), (26, 46.8), (34, 46.8), (38, 43.5), (41.4, 37), (39, 42), (34.5, 44.6), (30, 43.6), (25.5, 44.6), (21, 42)], (30, 30, 36), 0.30)
    # cropped hair, receding at the temples
    c.poly([(17.4, 22), (16.4, 16.4), (20.4, 10.4), (30, 7.6), (39.6, 10.4), (43.6, 16.4), (42.6, 22), (40.6, 17), (36, 14), (30, 15), (24, 14), (19.4, 17)], hair, ink, 0.9)
    for x in (24, 28, 32, 36):
        c.line([(x, 13.2), (x + (x - 30) * 0.1, 9.2)], hl, 0.45)
    # implant optics: one matte housing set into the brow line, two amber apertures
    case, edge = (22, 24, 27, 255), (70, 76, 80, 255)
    c.poly([(18.6, 26.4), (41.4, 26.4), (42.2, 29.6), (40.6, 33.4), (33.6, 33.8), (30, 32.2), (26.4, 33.8), (19.4, 33.4), (17.8, 29.6)], case, ink, 0.8)
    c.line([(19.6, 27.4), (40.4, 27.4)], edge, 0.5)
    lit = (255, 190, 80, 255) if not blink else (150, 100, 40, 255)
    for sx in (-1, 1):
        cx = 30 + sx * 6.6
        c.ell(cx, 30.2, 2.6, 2.3, (8, 9, 11, 255), edge, 0.45)
        c.glow([(cx - 0.6, 30.2), (cx + 0.6, 30.2)], (255, 170, 60, 150), 1.6, 0.8)
        c.ell(cx, 30.2, 1.35, 1.25, lit)
    # housing bolts at the temples and a comm bead at the ear
    for sx in (-1, 1):
        c.ell(30 + sx * 11.4, 28.2, 0.6, 0.6, edge)
        c.ell(30 + sx * 11.4, 31.6, 0.6, 0.6, edge)
    c.ell(16.6, 33.4, 1.1, 1.3, (20, 22, 26, 255))
    c.ell(16.6, 33.4, 0.5, 0.5, rgb((0.55, 0.90, 0.50)))


def kurobe(c, mouth, blink):
    p = dict(skin=(0.84, 0.73, 0.64), hair=(0.07, 0.07, 0.09), iris=(0.24, 0.22, 0.22), jaw=11.8, chin=5.0, chin_y=47.4, eye_w=4.3,
             eye_h=1.5, lid=1.0, brow_tilt=1.3, brow_w=1.1, top=(0.06, 0.07, 0.08), shoulder=26.5, neck_w=5.8, look_x=0.0, mouth_w=3.6,
             smile=-0.5, brow_h=3.6, face_w=12.8, lines=[[(22.4, 37.2), (21.8, 40.6)], [(37.6, 37.2), (38.2, 40.6)]])
    hair, hl, ink = rgb(p["hair"]), rgb((0.26, 0.28, 0.32)), (4, 4, 6, 255)
    c.poly([(16, 26), (15.6, 17), (20, 9.6), (30, 7), (40, 9.6), (44.4, 17), (44, 26)], hair, ink, 0.9)
    shoulders(c, p)
    c.poly([(23, 52.5), (30, 62), (37, 52.5), (35, 50.6), (30, 56), (25, 50.6)], rgb((0.84, 0.84, 0.80)))
    c.poly([(28.7, 57), (31.3, 57), (32, 68), (28, 68)], rgb((0.10, 0.10, 0.12)))
    c.line([(23, 52.5), (17, 68)], (30, 32, 36, 255), 0.6)
    c.line([(37, 52.5), (43, 68)], (30, 32, 36, 255), 0.6)
    base_face(c, p, mouth, blink)
    # slicked straight back, sharp widow's peak
    c.poly([(17, 23), (16.2, 16.5), (20, 10), (30, 7.4), (40, 10), (43.8, 16.5), (43, 23), (41.4, 18.4), (36, 15.4), (30, 17.6), (24, 15.4), (18.6, 18.4)], hair, ink, 0.9)
    for x in (23, 27, 33, 37):
        c.line([(x, 14.6), (x + (x - 30) * 0.12, 8.8)], hl, 0.45)
    # old scar through the left brow
    c.line([(38.6, 22.6), (36.2, 28.2)], (236, 196, 180, 255), 0.6)
    c.line([(36.6, 31.4), (36, 33.6)], (236, 196, 180, 255), 0.5)


def ishimine(c, mouth, blink):
    p = dict(skin=(0.90, 0.79, 0.71), hair=(0.36, 0.30, 0.27), iris=(0.36, 0.28, 0.22), jaw=10.6, chin=3.6, eye_w=4.2, eye_h=2.4,
             lashes=True, lip=(0.66, 0.42, 0.40), brow_tilt=-0.2, top=(0.80, 0.84, 0.79), shoulder=22.5, smile=0.4, neck_w=4.4, mouth_w=3.0,
             lines=[[(22, 34), (24.6, 34.4)], [(38, 34), (35.4, 34.4)]])
    hair, hd, hl, ink = rgb(p["hair"]), rgb(p["hair"], 0.66), rgb(p["hair"], 1.4), (22, 16, 16, 255)
    c.ell(30, 6.6, 6.2, 4.6, hd, ink, 0.9)
    c.poly([(15.6, 30), (15, 18), (19.6, 9.6), (30, 7), (40.4, 9.6), (45, 18), (44.4, 30)], hd, ink, 0.9)
    shoulders(c, p)
    c.poly([(23.6, 52.4), (30, 61), (36.4, 52.4), (34.6, 50.6), (30, 55.6), (25.4, 50.6)], rgb((0.30, 0.50, 0.47)))
    c.line([(23.6, 52.4), (20.5, 68)], (120, 130, 124, 255), 0.6)
    c.line([(36.4, 52.4), (39.5, 68)], (120, 130, 124, 255), 0.6)
    c.poly([(38.6, 60), (44.6, 60), (44.6, 64), (38.6, 64)], rgb((0.92, 0.94, 0.90)), (90, 100, 96, 255), 0.4)
    base_face(c, p, mouth, blink)
    # hair drawn back into a bun, loose strand on one side
    c.poly([(16.6, 28), (15.8, 18), (20, 10.2), (30, 7.6), (40, 10.2), (44.2, 18), (43.4, 28), (41.6, 21), (36.5, 16.4), (30, 15.2), (23.5, 16.4), (18.4, 21)], hair, ink, 0.9)
    c.line([(18.2, 22), (17.4, 31), (18.8, 38)], hair, 0.9)
    for a, b in (((24, 10.4), (22, 16.6)), ((30, 8.6), (30, 14.6)), ((36, 10.4), (38, 16.6))):
        c.line([a, b], hl, 0.5)
    # round glasses
    g = (60, 54, 50, 255)
    for sx in (-1, 1):
        c.ell(30 + sx * 6.6, 30.2, 4.9, 4.5, (190, 225, 215, 30), g, 0.6)
    c.line([(28.3, 29.6), (31.7, 29.6)], g, 0.6)


def kagami(c, mouth, blink):
    # no face: a smooth pale mask that only reflects, with one seam of light
    base, ink = (0.72, 0.88, 0.80), (20, 44, 40, 255)
    c.poly([(8, 68), (12, 57), (24, 51.5), (36, 51.5), (48, 57), (52, 68)], rgb(base, 0.62), ink, 0.9)
    c.poly([(25.4, 40), (34.6, 40), (35.6, 54), (24.4, 54)], rgb(base, 0.55))
    c.poly([(19, 16), (17.6, 24), (17.8, 32), (20.6, 40), (25.6, 46), (30, 47.6), (34.4, 46), (39.4, 40), (42.2, 32), (42.4, 24), (41, 16), (36, 10.4), (30, 8.8), (24, 10.4)],
           rgb(base), ink, 0.9)
    c.shade([(31, 9), (36, 10.4), (41, 16), (42.4, 24), (42.2, 32), (39.4, 40), (34.4, 46), (31, 47.4)], (10, 60, 60), 0.36)
    c.shade([(21, 15), (26, 11.4), (27, 26), (23, 36), (20, 30)], (255, 255, 255), 0.30)
    w = 0.9 if not blink else 0.3
    c.glow([(30, 14), (30, 43)], (120, 255, 200, 200), 2.2 if mouth else 1.5, 1.6 if mouth else 1.1)
    c.line([(30, 13.6), (30, 43.4)], (230, 255, 240, 255), w + (0.5 if mouth else 0.0))
    for y in (22, 30, 38):
        c.line([(22.5, y), (27.4, y)], (150, 190, 176, 255), 0.35)
        c.line([(32.6, y), (37.5, y)], (110, 150, 140, 255), 0.35)


def guard(c, mouth, blink):
    hc, ink = (0.20, 0.24, 0.22), (8, 10, 10, 255)
    c.poly([(5, 68), (8, 57), (22, 51.5), (38, 51.5), (52, 57), (55, 68)], rgb((0.30, 0.35, 0.29)), ink, 0.9)
    c.poly([(22, 52), (30, 58), (38, 52), (38, 68), (22, 68)], rgb((0.17, 0.20, 0.18)), ink, 0.6)
    c.poly([(24.6, 42), (35.4, 42), (36.4, 54), (23.6, 54)], rgb((0.10, 0.12, 0.12)))
    c.poly([(18.4, 30), (18.6, 40), (23.6, 46.4), (30, 48), (36.4, 46.4), (41.4, 40), (41.6, 30)], rgb((0.76, 0.64, 0.55)), ink, 0.8)
    c.line([(26.8, 43), (33.2, 43)], (70, 44, 40, 255), 0.7)
    if mouth:
        c.poly([(27.4, 42.6), (32.6, 42.6), (31.8, 44.6), (28.2, 44.6)], (44, 18, 20, 255))
    c.poly([(15, 33), (14.4, 20), (19, 10.6), (30, 7.4), (41, 10.6), (45.6, 20), (45, 33), (42, 36.6), (18, 36.6)], rgb(hc), ink, 0.9)
    c.shade([(31, 7.6), (41, 10.6), (45.6, 20), (45, 33), (42, 36.6), (33, 36.6)], (0, 0, 0), 0.34)
    c.line([(20.6, 12.6), (27.6, 9.6)], rgb(hc, 1.7), 0.6)
    v = (120, 245, 215, 255) if not blink else (70, 150, 130, 255)
    c.glow([(18.6, 30.6), (41.4, 30.6)], (90, 255, 210, 150), 4.0, 1.4)
    c.poly([(17.4, 27.6), (42.6, 27.6), (41.8, 33.8), (18.2, 33.8)], v, ink, 0.7)
    c.line([(19.4, 29.2), (33, 29.2)], (225, 255, 245, 255), 0.5)
    c.poly([(13.6, 30), (17, 30), (17, 42), (15, 43.4), (13.6, 41)], rgb(hc, 0.8), ink, 0.6)
    c.poly([(46.4, 30), (43, 30), (43, 42), (45, 43.4), (46.4, 41)], rgb(hc, 0.6), ink, 0.6)


CHARS = {"sena": sena, "oyama": oyama, "moth": moth, "kurobe": kurobe, "ishimine": ishimine, "kagami": kagami, "patrol": guard}


def render(fn, mouth, blink):
    c = Canvas()
    background(c)
    fn(c, mouth, blink)
    return c.im.resize((W, H), Image.LANCZOS)


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, fn in CHARS.items():
        frames = [render(fn, False, False), render(fn, True, False), render(fn, False, True)]
        sheet = Image.new("RGB", (W * 3, H))
        for i, f in enumerate(frames):
            sheet.paste(f, (i * W, 0))
        # one shared palette per character so the three frames never shimmer
        sheet = sheet.quantize(colors=28, method=Image.MEDIANCUT, dither=Image.NONE).convert("RGB")
        sheet.save(os.path.join(OUT, name + ".png"))
        print("wrote", name)


if __name__ == "__main__":
    main()
