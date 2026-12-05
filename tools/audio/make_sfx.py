#!/usr/bin/env python3
"""Builds every sound effect and ambience loop into assets/audio/sfx/.

    python3 tools/audio/make_sfx.py [name ...]
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from synth import *  # noqa: E402,F401,F403

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "assets/audio/sfx")
SFX = {}


def sfx(peak=0.8, wet=0.0, decay=0.8):
    def deco(fn):
        SFX[fn.__name__] = (fn, peak, wet, decay)
        return fn
    return deco


def seq(parts, length=0):
    """[(start_sec, mono), ...] -> one mono buffer (at least `length` samples)."""
    n = max(max(int(s * SR) + len(x) for s, x in parts), length)
    out = np.zeros(n)
    for s, x in parts:
        i = int(s * SR)
        out[i:i + len(x)] += x
    return out


# --------------------------------------------------------------- movement --

@sfx(0.7)
def step():
    # heel then sole on pavement: a low thud with a short gritty scuff after it
    n = n_samples(0.16)
    t = np.arange(n) / SR
    heel = np.sin(2 * np.pi * (150 * np.exp(-t / 0.03) + 62) * t) * np.exp(-t / 0.022) * 1.3
    heel += bp(noise(n), 1100, 1.0) * np.exp(-t / 0.008) * 0.9
    sole = (bp(noise(n), 2400, 0.8) + lp(noise(n), 500, 2)) * np.exp(-((t - 0.055) / 0.018) ** 2) * 0.45
    return fade(heel + sole, 0.0005, 0.03)


@sfx(0.7)
def step_boot():
    # a guard's heavier boot, so patrols can be heard coming
    n = n_samples(0.2)
    t = np.arange(n) / SR
    x = np.sin(2 * np.pi * (110 * np.exp(-t / 0.04) + 48) * t) * np.exp(-t / 0.035) * 1.5
    x += bp(noise(n), 700, 1.0) * np.exp(-t / 0.014)
    x += bp(noise(n), 1800, 1.2) * np.exp(-((t - 0.07) / 0.02) ** 2) * 0.3
    return fade(x, 0.0005, 0.04)


@sfx(0.5)
def step_soft():
    # office carpet and tile
    n = n_samples(0.12)
    t = np.arange(n) / SR
    x = lp(noise(n), 420, 2) * np.exp(-t / 0.03) * 1.6 + np.sin(2 * np.pi * 85 * t) * np.exp(-t / 0.025) * 0.6
    return fade(x, 0.001, 0.03)


@sfx(0.6)
def step_metal():
    n = n_samples(0.16)
    t = np.arange(n) / SR
    x = bp(noise(n), 1500, 2.0) * np.exp(-t / 0.01)
    for f, a in ((412, 0.5), (988, 0.35), (1730, 0.2)):
        x += np.sin(2 * np.pi * f * t) * np.exp(-t / 0.035) * a
    return fade(x, 0.0005, 0.03)


@sfx(0.6)
def step_water():
    n = n_samples(0.22)
    t = np.arange(n) / SR
    x = bp(noise(n), 1800, 0.8) * np.exp(-t / 0.05) * (1 + 0.5 * np.sin(2 * np.pi * 31 * t))
    x += hp(noise(n), 4000, 1) * np.exp(-t / 0.02) * 0.5
    return fade(x, 0.002, 0.05)


@sfx(0.5)
def cloth():
    n = n_samples(0.2)
    e = np.sin(np.pi * np.arange(n) / n) ** 1.5
    return bp(noise(n), 1400, 0.7) * e


@sfx(0.75)
def knock():
    out = []
    for i, s in enumerate((0.0, 0.14)):
        n = n_samples(0.12)
        t = np.arange(n) / SR
        x = np.sin(2 * np.pi * (410 - 30 * i) * t) * np.exp(-t / 0.02) + np.sin(2 * np.pi * 1130 * t) * np.exp(-t / 0.008) * 0.5
        x += bp(noise(n), 2000, 1.0) * np.exp(-t / 0.004) * 0.6
        out.append((s, fade(x, 0.0003, 0.02)))
    return seq(out)


# ----------------------------------------------------------------- combat --

def _shot(body, crack, tail, tone):
    n = n_samples(0.5)
    t = np.arange(n) / SR
    x = hp(noise(n), 900, 1) * np.exp(-t / crack) * 1.2
    x += lp(noise(n), 700, 2) * np.exp(-t / body) * 1.6
    f = tone * (0.5 + 0.5 * np.exp(-t / 0.02))
    x += np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.05) * 0.9
    x += bp(noise(n), 1600, 0.6) * np.exp(-t / tail) * 0.25
    return fade(sat(x, 2.2), 0.0002, 0.05)


@sfx(0.92, 0.16, 0.8)
def shot():
    # bare sidearm: sharp, bright report
    return _shot(0.038, 0.010, 0.13, 270)


@sfx(0.7, 0.08, 0.5)
def shot_sup():
    # suppressed sidearm: a hard thup with mechanical click
    n = n_samples(0.3)
    t = np.arange(n) / SR
    x = lp(noise(n), 1500, 2) * np.exp(-t / 0.018) * 1.6
    x += bp(noise(n), 3200, 1.2) * np.exp(-t / 0.006) * 0.9
    x += np.sin(2 * np.pi * np.cumsum(170 * (0.5 + 0.5 * np.exp(-t / 0.015))) / SR) * np.exp(-t / 0.03)
    x += seq([(0.045, tick(3100, 0.02) * 0.5)], n)[:n]
    return fade(sat(x, 1.8), 0.0002, 0.04)


@sfx(0.9, 0.18, 0.9)
def shot_guard():
    return _shot(0.05, 0.012, 0.16, 210)


@sfx(0.9, 0.15, 0.8)
def shot_turret():
    return _shot(0.035, 0.008, 0.1, 330) + np.pad(tick(1900, 0.04), (0, n_samples(0.5) - n_samples(0.04))) * 0.6


@sfx(0.7)
def hit():
    n = n_samples(0.18)
    t = np.arange(n) / SR
    x = lp(noise(n), 900, 2) * np.exp(-t / 0.025) * 1.5 + np.sin(2 * np.pi * 150 * t) * np.exp(-t / 0.04)
    return fade(sat(x, 1.5), 0.0005, 0.03)


@sfx(0.8)
def hurt():
    n = n_samples(0.3)
    t = np.arange(n) / SR
    x = lp(noise(n), 600, 2) * np.exp(-t / 0.04) * 1.6
    x += np.sin(2 * np.pi * np.cumsum(260 * np.exp(-t / 0.12)) / SR) * np.exp(-t / 0.08)
    x += crush(np.sin(2 * np.pi * 1400 * t) * np.exp(-t / 0.05), 3, 6) * 0.35
    return fade(sat(x, 1.6), 0.0005, 0.05)


@sfx(0.85, 0.12, 0.6)
def knife():
    # laser combat knife: the blade ignites with a rising hum, then one hot slash
    n = n_samples(0.55)
    t = np.arange(n) / SR
    f = 190 + 520 * np.clip(t / 0.09, 0, 1)
    hum = (np.sin(2 * np.pi * np.cumsum(f) / SR) + 0.5 * np.sin(2 * np.pi * np.cumsum(f * 2.01) / SR)) * np.exp(-((t - 0.12) / 0.11) ** 2) * 0.6
    buzz = bp(noise(n), 3400, 2.5) * np.exp(-((t - 0.13) / 0.07) ** 2) * 0.5
    slash = hp(noise(n), 1800, 1) * np.exp(-((t - 0.17) / 0.028) ** 2) * 1.4
    sizzle = hp(noise(n), 5200, 1) * np.where(t > 0.19, np.exp(-(t - 0.19) / 0.09), 0) * 0.45
    thud = np.sin(2 * np.pi * np.cumsum(120 * np.exp(-np.maximum(t - 0.2, 0) / 0.05)) / SR) * np.where(t > 0.2, np.exp(-(t - 0.2) / 0.06), 0) * 0.7
    return fade(sat(hum + buzz + slash + sizzle + thud, 1.4), 0.002, 0.06)


@sfx(0.85, 0.1, 0.5)
def shock():
    # contact stunner: a hard snap, then crackling arcs dying away
    n = n_samples(0.9)
    t = np.arange(n) / SR
    gate = (np.sin(2 * np.pi * 47 * t) > 0.2) * (np.sin(2 * np.pi * 13.3 * t + 1.0) > -0.6)
    arcs = hp(noise(n), 2600, 1) * gate * np.exp(-t / 0.3) * 1.2
    buzz = np.sign(np.sin(2 * np.pi * 118 * t)) * np.exp(-t / 0.22) * 0.35
    snap = hp(noise(n), 1200, 1) * np.exp(-t / 0.012) * 1.6
    return fade(sat(arcs + buzz + snap, 1.6), 0.0005, 0.08)


@sfx(0.8)
def takedown():
    n = n_samples(0.42)
    t = np.arange(n) / SR
    whoosh = bp(noise(n), 1100, 0.8) * np.exp(-((t - 0.07) / 0.04) ** 2)
    thud = (lp(noise(n), 500, 2) * 1.8 + np.sin(2 * np.pi * np.cumsum(140 * np.exp(-np.maximum(t - 0.13, 0) / 0.05)) / SR)) * np.where(t > 0.13, np.exp(-(t - 0.13) / 0.05), 0)
    crackle = hp(noise(n), 2500, 1) * np.where(t > 0.14, np.exp(-(t - 0.14) / 0.015), 0) * 0.5
    return fade(sat(whoosh * 0.7 + thud + crackle, 1.5), 0.002, 0.05)


@sfx(0.6)
def body():
    n = n_samples(0.45)
    t = np.arange(n) / SR
    x = lp(noise(n), 350, 2) * np.exp(-t / 0.06) * 2 + bp(noise(n), 1200, 0.8) * np.where(t > 0.1, np.exp(-(t - 0.1) / 0.05), 0) * 0.5
    x += np.sin(2 * np.pi * 70 * t) * np.exp(-t / 0.08)
    return fade(x, 0.001, 0.05)


@sfx(0.6, 0.2, 0.6)
def ricochet():
    n = n_samples(0.35)
    t = np.arange(n) / SR
    f = 2600 * np.exp(-t / 0.25) + 900
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.09) + hp(noise(n), 3000, 1) * np.exp(-t / 0.006)
    return fade(x, 0.0003, 0.05)


@sfx(0.6)
def empty():
    return seq([(0.0, tick(1500, 0.03)), (0.05, tick(2700, 0.02) * 0.6)])


@sfx(0.75, 0.2, 0.7)
def brk():  # exported as "break"
    n = n_samples(0.5)
    t = np.arange(n) / SR
    x = hp(noise(n), 3500, 1) * np.exp(-t / 0.07)
    for k in range(9):
        s = RNG.random() * 0.25
        f = 2200 + RNG.random() * 5000
        x += np.sin(2 * np.pi * f * t) * np.where(t > s, np.exp(-(t - s) / 0.03), 0) * 0.3
    x += bp(noise(n), 700, 1) * np.exp(-t / 0.03)
    return fade(x, 0.0005, 0.05)


@sfx(0.9, 0.25, 1.4)
def death():
    n = n_samples(1.6)
    t = np.arange(n) / SR
    f = 420 * np.exp(-t / 0.5) + 40
    x = osc("saw", f, n) * np.exp(-t / 0.6)
    x = crush(lp(x, 1800, 2), 4, 5)
    x += noise(n) * np.exp(-t / 0.25) * 0.4 * (np.sin(2 * np.pi * 23 * t) > 0)
    x += np.sin(2 * np.pi * 55 * t) * np.exp(-t / 0.7) * 0.8
    return fade(x, 0.001, 0.3)


# ------------------------------------------------------------- cyber kit --

@sfx(0.7, 0.3, 1.2)
def camo_on():
    n = n_samples(0.7)
    t = np.arange(n) / SR
    f = 300 + 2400 * (t / 0.7) ** 2
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.sin(np.pi * t / 0.7) ** 2 * 0.6
    x += bp(noise(n), 5000, 2) * (t / 0.7) ** 2 * np.exp(-np.maximum(t - 0.55, 0) / 0.04) * 0.6
    x *= 1 + 0.5 * np.sin(2 * np.pi * 47 * t)
    return fade(x, 0.01, 0.1)


@sfx(0.6, 0.25, 1.0)
def camo_off():
    n = n_samples(0.5)
    t = np.arange(n) / SR
    f = 2400 * np.exp(-t / 0.18) + 200
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / 0.2) * 0.6
    x += bp(noise(n), 3000, 2) * np.exp(-t / 0.08) * 0.5
    x *= 1 + 0.5 * np.sin(2 * np.pi * 61 * t)
    return fade(x, 0.003, 0.1)


@sfx(0.8, 0.3, 1.0)
def dive():
    n = n_samples(0.6)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for k in range(10):
        s = k * 0.028
        f = 700 * 2 ** (k / 4.0)
        x += np.sin(2 * np.pi * f * t) * np.where(t > s, np.exp(-(t - s) / 0.03), 0) * 0.5
    x += crush(bp(noise(n), 4200, 3) * np.exp(-((t - 0.3) / 0.08) ** 2), 4, 4) * 0.8
    x += np.sin(2 * np.pi * 90 * t) * np.exp(-((t - 0.32) / 0.07) ** 2) * 0.8
    return fade(x, 0.002, 0.1)


@sfx(0.85, 0.35, 1.4)
def ghost_in():
    # falling into someone else's head: a long downward sweep and a sub hit
    n = n_samples(1.5)
    t = np.arange(n) / SR
    f = 1800 * np.exp(-t * 2.6) + 55
    x = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.minimum(t / 0.05, 1) * np.exp(-t / 0.9) * 0.7
    x += crush(bp(noise(n), 3000, 2) * np.exp(-t / 0.25), 4, 5) * 0.5
    x += np.sin(2 * np.pi * 44 * t) * np.exp(-((t - 0.9) / 0.25) ** 2) * 1.2
    for k in range(14):
        s0 = 0.25 + k * 0.06
        x += np.sin(2 * np.pi * (2400 - k * 120) * t) * np.where(t > s0, np.exp(-(t - s0) / 0.02), 0) * 0.18
    return fade(x, 0.002, 0.2)


@sfx(0.7, 0.2, 0.6)
def ghost_lock():
    n = n_samples(0.32)
    t = np.arange(n) / SR
    x = bp(noise(n), 5000, 2) * np.exp(-t / 0.004) * 1.2
    for f, a in ((660, 0.6), (990, 0.45), (1320, 0.3)):
        x += np.sin(2 * np.pi * f * t) * np.exp(-t / 0.09) * a
    x += np.sin(2 * np.pi * 70 * t) * np.exp(-t / 0.05) * 0.9
    return fade(x, 0.0005, 0.05)


@sfx(0.7)
def ghost_miss():
    n = n_samples(0.3)
    t = np.arange(n) / SR
    x = crush(np.sign(np.sin(2 * np.pi * 92 * t)) * np.exp(-t / 0.12), 3, 6)
    x += crush(bp(noise(n), 2200, 1.5) * np.exp(-t / 0.06), 3, 8) * 0.8
    return fade(x, 0.001, 0.04)


@sfx(0.8, 0.5, 1.8)
def ghost_done():
    # the wall gives: a bright chord opening over a low swell
    n = n_samples(1.6)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for k, f in enumerate((220.0, 329.6, 440.0, 554.4, 659.3, 880.0)):
        s0 = k * 0.045
        env = np.where(t > s0, np.minimum((t - s0) / 0.02, 1) * np.exp(-(t - s0) / 0.7), 0)
        x += (np.sin(2 * np.pi * f * t) + 0.3 * np.sin(2 * np.pi * f * 2.005 * t)) * env * 0.3
    x += np.sin(2 * np.pi * 55 * t) * np.minimum(t / 0.3, 1) * np.exp(-t / 0.8) * 0.6
    x += hp(noise(n), 6000, 1) * np.exp(-t / 0.05) * 0.4
    return fade(x, 0.002, 0.3)


@sfx(0.5)
def ghost_mem():
    # one memory going past
    n = n_samples(0.14)
    t = np.arange(n) / SR
    x = crush(np.sin(2 * np.pi * (900 + 2600 * t / 0.14) * t) * np.exp(-t / 0.05), 4, 3)
    x += hp(noise(n), 5000, 1) * np.exp(-t / 0.02) * 0.4
    return fade(x, 0.001, 0.03)


@sfx(0.5)
def hack_start():
    parts = []
    for k in range(6):
        parts.append((k * 0.045, crush(tick(1200 + 500 * (k % 3), 0.035), 5, 3)))
    return seq(parts)


@sfx(0.7, 0.25, 0.9)
def hack_done():
    parts = []
    for k, note in enumerate(("D5", "A5", "D6", "F6")):
        x = pluck(note, 0.25, 4000, "square", 0.08)
        parts.append((k * 0.06, x))
    return seq(parts)


@sfx(0.6)
def deny():
    n = n_samples(0.09)
    a = fade(osc("square", 196, n) * 0.5 + osc("square", 185, n) * 0.5, 0.002, 0.01)
    return lp(seq([(0.0, a), (0.13, a)]), 2400, 2)


@sfx(0.6, 0.2, 0.8)
def heal():
    n = n_samples(0.6)
    t = np.arange(n) / SR
    x = sweep_bp(noise(n), 2400, 4400, 3) * np.sin(np.pi * t / 0.6) ** 1.5
    x += np.sin(2 * np.pi * np.cumsum(500 + 900 * t) / SR) * np.sin(np.pi * t / 0.6) ** 2 * 0.3
    return fade(x, 0.01, 0.1)


@sfx(0.6, 0.15, 0.6)
def pickup():
    return seq([(0.0, pluck("A5", 0.2, 3600, "square", 0.06)), (0.07, pluck("E6", 0.3, 3600, "square", 0.1))])


@sfx(0.7, 0.4, 1.8)
def shard():
    parts = []
    for k, note in enumerate(("D5", "F5", "A5", "E6")):
        parts.append((k * 0.11, bell(note, 1.6, 3.5, 2.5, 0.6)))
    return seq(parts)


@sfx(0.7, 0.35, 1.5)
def objective():
    return seq([(0.0, bell("A4", 1.2, 2.0, 2.0, 0.5)), (0.13, bell("D5", 1.2, 2.0, 2.0, 0.5)), (0.26, bell("A5", 1.8, 2.0, 2.5, 0.8))])


@sfx(0.85, 0.3, 1.8)
def complete():
    parts = []
    for k, (note, s) in enumerate((("D4", 0.0), ("A4", 0.14), ("D5", 0.28), ("F5", 0.42), ("A5", 0.6))):
        parts.append((s, koto(note, 2.0) + bell(note, 2.0, 2.0, 1.5, 0.9) * 0.5))
    parts.append((0.6, pad(["D3", "A3", "F4"], 1.2, 1400, 0.1, 0.05, 1.2).mean(axis=1) * 0.7))
    return seq(parts)


# ------------------------------------------------------------ alert state --

@sfx(0.95, 0.25, 1.0)
def alert():
    # the "found you" stinger: a detuned brass-like stab with a hard transient
    n = n_samples(0.9)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for note in ("D3", "Ab3", "D4", "Eb4", "A4"):
        f = hz(note)
        x += osc("saw", f * (1 + 0.012 * np.exp(-t / 0.05)), n, RNG.random()) + osc("saw", f * 1.007, n, RNG.random())
    x = sweep_lp(x, 6000, 900, 0.5) * np.exp(-t / 0.3)
    x += hp(noise(n), 2000, 1) * np.exp(-t / 0.012) * 3
    x += np.sin(2 * np.pi * np.cumsum(120 * np.exp(-t / 0.05) + 45) / SR) * np.exp(-t / 0.15) * 4
    return fade(sat(x * 0.3, 2.0), 0.0005, 0.15)


@sfx(0.6, 0.3, 1.0)
def alert_soft():
    n = n_samples(0.5)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for note in ("D4", "Ab4"):
        x += osc("tri", hz(note), n) * np.exp(-t / 0.2)
    return fade(lp(x, 2500, 2), 0.004, 0.1)


@sfx(0.6, 0.2, 0.7)
def huh():
    n = n_samples(0.3)
    t = np.arange(n) / SR
    f = 520 + 380 * (t / 0.3)
    x = osc("tri", f, n) * np.sin(np.pi * t / 0.3) ** 0.7
    return fade(lp(x, 3000, 2), 0.004, 0.05)


@sfx(0.75, 0.2, 0.8)
def cam_alarm():
    n = n_samples(0.2)
    a = fade(osc("square", 1320, n) * 0.5, 0.002, 0.01)
    b = fade(osc("square", 990, n) * 0.5, 0.002, 0.01)
    return lp(seq([(0.0, a), (0.22, b), (0.44, a), (0.66, b)]), 3600, 2)


@sfx(0.45)
def cam_on():
    return seq([(0.0, tick(1700, 0.03)), (0.06, tick(2300, 0.04))])


@sfx(0.45)
def cam_off():
    n = n_samples(0.35)
    t = np.arange(n) / SR
    x = osc("square", 900 * np.exp(-t / 0.12) + 60, n) * np.exp(-t / 0.12)
    return fade(lp(x, 2600, 2), 0.002, 0.05)


@sfx(0.8, 0.2, 0.7)
def laser_trip():
    n = n_samples(0.5)
    t = np.arange(n) / SR
    x = osc("saw", 1480, n) * (np.sin(2 * np.pi * 16 * t) > 0) * np.exp(-t / 0.3)
    x += np.sin(2 * np.pi * 2960 * t) * np.exp(-t / 0.02)
    return fade(lp(x, 4200, 2), 0.001, 0.08)


@sfx(0.7, 0.2, 0.8)
def drone_alert():
    n = n_samples(0.6)
    t = np.arange(n) / SR
    f = 700 + 500 * np.sign(np.sin(2 * np.pi * 7 * t))
    x = osc("square", f, n) * np.exp(-t / 0.4)
    return fade(lp(crush(x, 5, 3), 3200, 2), 0.002, 0.1)


@sfx(0.65)
def turret_lock():
    parts = [(k * 0.08, tick(1900 + 250 * k, 0.04)) for k in range(4)]
    return seq(parts)


# ------------------------------------------------------------ environment --

@sfx(0.6, 0.15, 0.6)
def door():
    n = n_samples(0.5)
    t = np.arange(n) / SR
    x = sweep_bp(noise(n), 900, 2300, 2.5, 0.7) * np.sin(np.pi * np.minimum(t / 0.42, 1)) ** 0.8
    x += np.sin(2 * np.pi * 95 * t) * np.exp(-((t - 0.4) / 0.03) ** 2) * 1.2
    x += seq([(0.4, tick(700, 0.04))], n)[:n]
    return fade(x, 0.01, 0.05)


@sfx(0.7, 0.2, 0.8)
def unlock():
    return seq([(0.0, tick(1100, 0.04)), (0.09, clang(0.5, 620, 0.12) * 1.2), (0.2, pluck("D6", 0.3, 4000, "square", 0.1) * 0.5)])


# ---------------------------------------------------------------- UI/radio --

@sfx(0.35)
def ui_move():
    return crush(tick(1500, 0.035), 5, 2)


@sfx(0.5, 0.15, 0.5)
def ui_ok():
    return seq([(0.0, pluck("D5", 0.12, 3500, "square", 0.05)), (0.05, pluck("A5", 0.22, 3500, "square", 0.08))])


@sfx(0.45)
def ui_back():
    return seq([(0.0, pluck("A4", 0.1, 2500, "square", 0.05)), (0.05, pluck("D4", 0.2, 2500, "square", 0.07))])


@sfx(0.7, 0.12, 0.4)
def horn():
    """small-van horn: two reedy tones a third apart"""
    n = int(SR * 0.42)
    t = np.arange(n) / SR
    x = np.sign(np.sin(2 * np.pi * 415 * t)) * 0.5 + np.sign(np.sin(2 * np.pi * 523 * t)) * 0.5
    x = np.convolve(x, np.ones(9) / 9.0, mode="same")
    env = np.minimum(1.0, t / 0.012) * np.minimum(1.0, (0.42 - t) / 0.05)
    return x * env


@sfx(0.3)
def blip():
    return crush(tick(1050, 0.022), 5, 2)


@sfx(0.6, 0.2, 0.6)
def radio():
    # incoming-call chirp
    n = n_samples(0.11)
    a = fade(osc("sine", 1568, n) * 0.5 + osc("square", 1568, n) * 0.12, 0.003, 0.02)
    return seq([(0.0, a), (0.15, a)])


@sfx(0.7, 0.25, 0.9)
def link_open():
    n = n_samples(0.5)
    t = np.arange(n) / SR
    x = hp(noise(n), 1500, 1) * np.exp(-t / 0.1) * 0.6 * (1 + np.sin(2 * np.pi * 50 * t))
    x += np.sin(2 * np.pi * np.cumsum(300 + 1500 * (t / 0.5) ** 0.5) / SR) * np.exp(-t / 0.2) * 0.5
    return seq([(0.0, fade(x, 0.002, 0.1)), (0.3, pluck("A5", 0.3, 4000, "square", 0.1) * 0.6)])


@sfx(0.6, 0.2, 0.8)
def link_close():
    n = n_samples(0.35)
    t = np.arange(n) / SR
    x = np.sin(2 * np.pi * np.cumsum(1700 * np.exp(-t / 0.12) + 200) / SR) * np.exp(-t / 0.12) * 0.6
    x += hp(noise(n), 1500, 1) * np.exp(-t / 0.05) * 0.4
    return fade(x, 0.002, 0.08)


@sfx(0.8, 0.35, 1.6)
def boom():
    n = n_samples(1.6)
    t = np.arange(n) / SR
    x = lp(noise(n), 500, 2) * np.exp(-t / 0.4) * 2
    x += np.sin(2 * np.pi * np.cumsum(80 * np.exp(-t / 0.2) + 30) / SR) * np.exp(-t / 0.35) * 2
    x += hp(noise(n), 2000, 1) * np.exp(-t / 0.03)
    return fade(sat(x, 2.0), 0.0005, 0.3)


@sfx(0.7, 0.3, 1.2)
def surge():
    """power going down / systems dying"""
    n = n_samples(1.3)
    t = np.arange(n) / SR
    f = 900 * np.exp(-t / 0.4) + 35
    x = osc("saw", f, n) * np.exp(-t / 0.7)
    x += noise(n) * np.exp(-t / 0.1) * 0.5
    return fade(lp(x, 2400, 2), 0.002, 0.3)


# ---------------------------------------------------------------- ambience --

def _loop(x, xf=1.0):
    """Crossfade the end into the start so the buffer loops cleanly."""
    k = int(xf * SR)
    w = np.linspace(0, 1, k)
    if x.ndim == 2:
        w = w[:, None]
    head = x[:k] * w + x[-k:] * (1 - w)
    return np.concatenate([head, x[k:-k]])


def amb_rain():
    n = n_samples(14)
    out = np.zeros((n, 2))
    for ch in range(2):
        hiss = hp(lp(noise(n), 9000, 1), 1800, 1) * 0.5
        mid = bp(noise(n), 900, 0.6) * 0.35
        g = 0.85 + 0.15 * lp(noise(n), 0.4, 1) / 0.02
        drops = np.zeros(n)
        for _ in range(900):
            i = RNG.integers(0, n - 400)
            f = 1800 + RNG.random() * 4500
            m = 300
            tt = np.arange(m) / SR
            drops[i:i + m] += np.sin(2 * np.pi * f * tt) * np.exp(-tt / 0.002) * RNG.random() * 0.5
        out[:, ch] = (hiss + mid) * np.clip(g, 0.6, 1.2) + drops
    return _loop(out, 1.5)


def amb_city():
    n = n_samples(18)
    out = np.zeros((n, 2))
    t = np.arange(n) / SR
    for ch in range(2):
        rumble = lp(noise(n), 110, 2) * 3.0
        air = bp(noise(n), 420, 0.5) * 0.25
        swell = 0.6 + 0.4 * np.sin(2 * np.pi * t / 9 + ch)
        hum = np.sin(2 * np.pi * 100 * t) * 0.05 + np.sin(2 * np.pi * 150 * t + 1) * 0.03
        out[:, ch] = (rumble + air) * swell + hum
    # one distant siren-like tone drifting past, very quiet
    f = 560 + 90 * np.sin(2 * np.pi * 0.45 * t)
    s = np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-((t - 9) / 3.0) ** 2) * 0.05
    wet = reverb(pan(lp(s, 1500, 1), -0.4), 3.0, 0.8)[:n]
    return _loop(out + wet, 2.0)


def amb_room():
    n = n_samples(10)
    out = np.zeros((n, 2))
    t = np.arange(n) / SR
    for ch in range(2):
        vent = bp(noise(n), 260, 0.7) * 0.8 + lp(noise(n), 90, 2) * 2.0
        hum = np.sin(2 * np.pi * 50 * t) * 0.12 + np.sin(2 * np.pi * 100 * t + ch) * 0.06 + np.sin(2 * np.pi * 200 * t) * 0.02
        fl = hp(noise(n), 6000, 1) * 0.03 * (1 + np.sin(2 * np.pi * 100 * t))
        out[:, ch] = vent + hum + fl
    return _loop(out, 1.5)


def amb_train():
    n = n_samples(8 * 0.48 * 2)
    out = np.zeros((n, 2))
    t = np.arange(n) / SR
    for ch in range(2):
        rush = bp(noise(n), 500, 0.5) * 0.7 + lp(noise(n), 120, 2) * 2.5 + hp(noise(n), 3000, 1) * 0.12
        out[:, ch] = rush * (0.85 + 0.15 * np.sin(2 * np.pi * 0.26 * t + ch))
    # rail joints: da-dum .. da-dum
    for k in range(16):
        base = k * 0.48
        for off, g in ((0.0, 1.0), (0.11, 0.7)):
            i = int((base + off) * SR)
            c = kick(0.12, 150, 70, 0.6, 0.03) * g * 0.5
            c = c[:max(0, n - i)]
            out[i:i + len(c)] += pan(c, 0.2 if off else -0.2)
    return _loop(out, 0.48)


def amb_sea():
    n = n_samples(16)
    out = np.zeros((n, 2))
    t = np.arange(n) / SR
    for ch in range(2):
        wash = bp(noise(n), 700, 0.5) * (0.35 + 0.65 * np.sin(2 * np.pi * t / 8 + ch * 0.7) ** 2)
        low = lp(noise(n), 140, 2) * 2.0
        out[:, ch] = wash * 0.6 + low
    # buoy bell and creaks
    for s, f in ((3.0, 880), (11.0, 660)):
        i = int(s * SR)
        b = clang(1.5, f, 0.6) * 0.12
        out[i:i + len(b)] += pan(b, 0.5)
    return _loop(out, 2.0)


def amb_drip():
    n = n_samples(12)
    out = np.zeros((n, 2))
    t = np.arange(n) / SR
    for ch in range(2):
        out[:, ch] = lp(noise(n), 160, 2) * 1.6 + bp(noise(n), 2000, 0.6) * 0.03
    dry = np.zeros((n, 2))
    for _ in range(14):
        i = RNG.integers(0, n - SR)
        f = 900 + RNG.random() * 1400
        m = n_samples(0.12)
        tt = np.arange(m) / SR
        d = np.sin(2 * np.pi * (f + 900 * tt / 0.12) * tt) * np.exp(-tt / 0.02) * (0.2 + 0.3 * RNG.random())
        dry[i:i + m] += pan(d, RNG.random() * 1.6 - 0.8)
    out += reverb(dry, 2.4, 0.7)[:n]
    return _loop(out, 1.5)


def amb_core():
    n = n_samples(16)
    t = np.arange(n) / SR
    d = drone("D1", 16, 180, 0.11) * 0.8
    out = d[:n].copy()
    for ch in range(2):
        sh = bp(noise(n), 3200, 6) * 0.06 * (0.6 + 0.4 * np.sin(2 * np.pi * t / 8 + ch))
        beat = np.sin(2 * np.pi * 55 * t) * np.exp(-((t % 1.6) / 0.09)) * 0.25
        out[:, ch] += sh + beat
    return _loop(out, 2.0)


AMB = {"rain": (amb_rain, 0.5), "city": (amb_city, 0.5), "room": (amb_room, 0.4), "train": (amb_train, 0.6),
       "sea": (amb_sea, 0.5), "drip": (amb_drip, 0.45), "core": (amb_core, 0.55)}


def main():
    want = set(sys.argv[1:])
    for name, (fn, peak, wet, decay) in SFX.items():
        out_name = "break" if name == "brk" else name
        if want and out_name not in want:
            continue
        x = np.asarray(fn(), dtype=np.float64)
        if wet > 0:
            x = reverb(x, decay, wet).mean(axis=1)
        x = trim(x / (np.max(np.abs(x)) + 1e-9) * peak)
        save(os.path.join(OUT, out_name + ".ogg"), fade(x, 0.0005, 0.02), mono=True, quality=5)
        print("sfx %-12s %.2fs" % (out_name, len(x) / SR))
    for name, (fn, peak) in AMB.items():
        if want and name not in want:
            continue
        x = fn()
        x = x / (np.max(np.abs(x)) + 1e-9) * peak
        save(os.path.join(OUT, name + ".ogg"), x, quality=3)
        print("amb %-12s %.2fs" % (name, len(x) / SR))


if __name__ == "__main__":
    main()
