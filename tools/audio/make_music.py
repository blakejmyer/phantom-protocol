#!/usr/bin/env python3
"""Composes and renders the soundtrack into assets/audio/music/.

    python3 tools/audio/make_music.py [track ...]

All tracks are seamless loops. The score leans on a few shared ideas so
the game has a musical identity: the HAZE motif (A D C A . F G A), koto
and bell voices over cold pads, and slow taiko under everything.
"""
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from synth import *  # noqa: E402,F401,F403

OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))), "assets/audio/music")
TRACKS = {}


def track(fn):
    TRACKS[fn.__name__] = fn
    return fn


def tr_notes(notes, semis):
    return [nn(x) + semis if isinstance(x, str) else x + semis for x in notes]


# the HAZE motif as (beat offset, note, length in beats); in D minor
MOTIF_A = [(0, "A4", 1.5), (1.5, "D5", 1.5), (3, "C5", 1), (4, "A4", 2), (6, "F4", 1), (7, "G4", 1), (8, "A4", 4)]
MOTIF_B = [(0, "Bb4", 1.5), (1.5, "A4", 1.5), (3, "G4", 1), (4, "E4", 2), (6, "F4", 1), (7, "E4", 1), (8, "D4", 4)]


def play_motif(tr, voice, motif, start, semis=0, gain=1.0, p=0.0, stretch=1.0, **kw):
    for off, note, ln in motif:
        tr.add(voice(nn(note) + semis, **kw), start + off * stretch, gain, p)


def drums(tr, pattern, start, bars, sounds, gain=1.0, swing=0.0, step=0.25):
    """pattern: {name: "x...x..." (16 steps per bar)}; sounds: {name: (array, gain, pan)}."""
    for name, pat in pattern.items():
        snd, g, p = sounds[name]
        for bar in range(bars):
            for i, ch in enumerate(pat):
                if ch == ".":
                    continue
                v = {"x": 1.0, "o": 0.55, "-": 0.3}[ch]
                sw = swing * step if i % 2 == 1 else 0.0
                tr.add(snd, start + bar * 4 + i * step + sw, g * v * gain, p)


# ------------------------------------------------------------------ title --

@track
def title():
    tr = Track(72, 96, 10)
    wet = tr.bus()
    chords = [["D2", "A2", "E3", "F3", "C4"], ["Bb1", "F2", "A2", "D3", "A3"],
              ["G1", "D2", "Bb2", "F3", "A3"], ["A1", "E2", "G2", "D3", "E3"]]
    for rep in range(3):
        for i, ch in enumerate(chords):
            b = rep * 32 + i * 8
            up = tr_notes(ch, 12)
            wet.add(pad(up, 8 * tr.spb, 700 + 250 * rep, 0.1, 1.6, 2.4), b, 0.5)
            tr.add(pan(sub(ch[0], 7.5 * tr.spb, 1.2, 0.4, 1.0), 0), b, 0.34)
    tr.mix(drone("D1", tr.beats * tr.spb, 150, 0.05)[:tr.len], 0.25)
    # A: koto states the motif, bare
    play_motif(wet, koto, MOTIF_A, 0, 0, 0.9, -0.15, dur=2.6)
    play_motif(wet, koto, MOTIF_B, 16, 0, 0.9, 0.15, dur=2.6)
    # B: choir takes it, bell answers
    for i, ch in enumerate(chords):
        b = 32 + i * 8
        wet.add(choir(tr_notes(ch[2:4], 12), 7 * tr.spb, 2.0, 2.2, "o"), b, 0.55)
    play_motif(wet, bell, MOTIF_A, 32, 12, 0.5, 0.25, dur=3.0, ratio=2.0, index=1.6, tau=1.1)
    play_motif(wet, koto, MOTIF_B, 48, 0, 0.85, -0.2, dur=2.6)
    play_motif(wet, bell, MOTIF_B, 48, 12, 0.3, 0.3, dur=3.0, ratio=2.0, index=1.6, tau=1.1)
    # C: everything, with the motif an octave down on e-piano
    for i, ch in enumerate(chords):
        b = 64 + i * 8
        wet.add(choir(tr_notes(ch[2:5], 12), 7 * tr.spb, 1.6, 2.2, "a"), b, 0.5)
    play_motif(wet, koto, MOTIF_A, 64, 0, 0.9, -0.15, dur=2.6)
    play_motif(wet, epiano, MOTIF_A, 64, -12, 0.6, 0.2, dur=2.4)
    play_motif(wet, koto, MOTIF_B, 80, 0, 0.9, 0.15, dur=2.6)
    play_motif(wet, bell, MOTIF_B, 80, 12, 0.35, -0.3, dur=3.0, ratio=2.0, index=1.6, tau=1.1)
    # slow drums
    tk = taiko()
    for bar in range(24):
        b = bar * 4
        if bar >= 4:
            wet.add(tk, b, 0.55 if bar % 2 == 0 else 0.35)
            if bar % 4 == 3:
                wet.add(tk, b + 2.5, 0.3)
                wet.add(taiko(1.0, 120, 70, 0.3), b + 3.25, 0.25, 0.3)
        if bar >= 8:
            for q in range(4):
                tr.add(shaker(), b + q + 0.5, 0.10, 0.4)
            tr.add(rim(), b + 2, 0.16, -0.3)
    tr.mix(reverb(wet.buf, 3.4, 0.42, 3800), 1.0)
    return tr


# --------------------------------------------------------------- briefing --

@track
def briefing():
    tr = Track(60, 32, 8)
    wet = tr.bus()
    tr.mix(drone("D1", tr.beats * tr.spb, 170, 0.08)[:tr.len], 0.4)
    for i, ch in enumerate([["D3", "A3", "E4"], ["D3", "Bb3", "F4"], ["D3", "G3", "E4"], ["D3", "A3", "C4"]]):
        wet.add(pad(ch, 8 * tr.spb, 600, 0.07, 2.0, 2.5), i * 8, 0.42)
    for b in range(32):
        tr.add(tick(1800 if b % 4 else 2400, 0.02), b, 0.10 if b % 4 else 0.16, 0.5)
        tr.add(tick(1500, 0.02), b + 0.5, 0.04, -0.5)
    for b, note in ((2, "A4"), (5, "D5"), (10, "C5"), (13, "A4"), (18, "F4"), (21, "G4"), (26, "A4"), (29.5, "E4")):
        wet.add(epiano(note, 2.5, 0.6), b, 0.42, 0.2 if int(b) % 2 else -0.2)
    wet.add(taiko(1.6, 80, 46, 0.6), 0, 0.4)
    wet.add(taiko(1.6, 80, 46, 0.6), 16, 0.3)
    tr.mix(reverb(wet.buf, 3.0, 0.4, 3200), 1.0)
    return tr


# ------------------------------------------------------- infiltration (a) --

@track
def infil_a():
    """Rain-soaked streets: D minor, 84 bpm, soft broken beat."""
    tr = Track(84, 96, 8)
    wet = tr.bus()
    chords = [["D3", "F3", "A3", "E4"], ["D3", "F3", "Bb3", "D4"], ["C3", "E3", "G3", "D4"], ["C3", "F3", "A3", "C4"]]
    roots = ["D2", "Bb1", "C2", "F1"]
    for rep in range(3):
        for i, ch in enumerate(chords):
            b = rep * 32 + i * 8
            wet.add(pad(ch, 8 * tr.spb, 620 + 120 * (rep == 2), 0.09, 1.4, 2.0), b, 0.42)
            # bass: long root, pickup notes
            r = roots[i]
            tr.add(bass(r, 2.6 * tr.spb, 420, "saw", 0.0, 0.5), b, 0.50)
            tr.add(bass(r, 0.4 * tr.spb, 480), b + 3.5, 0.34)
            tr.add(bass(r, 1.8 * tr.spb, 420, "saw", 0.0, 0.5), b + 4, 0.44)
            tr.add(bass(nn(r) + 7, 0.4 * tr.spb, 480), b + 6.5, 0.3)
            tr.add(bass(nn(r) + 12, 0.4 * tr.spb, 480), b + 7.25, 0.26)
    kit = {"k": (kick(0.3, 105, 42, 0.5, 0.11), 0.60, 0.0), "r": (rim(), 0.26, 0.25), "h": (hat(0.04, 0.010), 0.13, -0.3),
           "s": (shaker(), 0.11, 0.4)}
    pat_a = {"k": "x.........o.....", "r": "....x.......x...", "h": "..o...o...o...o."}
    pat_b = {"k": "x......o..x.....", "r": "....x.......x..o", "h": "x.o.x.o.x.o.x.oo", "s": "..x...x...x...x."}
    drums(tr, pat_a, 8, 6, kit, 1.0, 0.12)
    drums(tr, pat_b, 32, 8, kit, 1.0, 0.12)
    drums(tr, pat_a, 64, 4, kit, 1.0, 0.12)
    drums(tr, pat_b, 80, 4, kit, 1.0, 0.12)
    # motif fragments, far away
    play_motif(wet, epiano, MOTIF_A[:4], 16, 0, 0.36, 0.3, dur=2.2, vel=0.6)
    play_motif(wet, bell, MOTIF_A, 32, 12, 0.22, -0.3, dur=2.6, ratio=2.0, index=1.4, tau=0.9)
    play_motif(wet, epiano, MOTIF_B, 48, 0, 0.38, 0.25, dur=2.2, vel=0.6)
    play_motif(wet, koto, MOTIF_A[:4], 72, 0, 0.5, -0.2, dur=2.4)
    play_motif(wet, epiano, MOTIF_B[3:], 84, 0, 0.34, 0.25, dur=2.2, vel=0.6)
    d = tr.bus()
    for b in (6.5, 22.5, 38.5, 54.5, 70.5, 86.5):
        d.add(pluck("A5", 0.3, 3000, "square", 0.07), b, 0.10, 0.5)
        d.add(pluck("E6", 0.3, 3000, "square", 0.07), b + 0.25, 0.07, -0.5)
    tr.mix(delay(d.buf, tr.spb * 0.75, 0.5, 0.5, 5), 1.0)
    tr.mix(reverb(wet.buf, 2.8, 0.4, 3600), 1.0)
    return tr


# ------------------------------------------------------- infiltration (b) --

@track
def infil_b():
    """Glass tower / ministry: F# minor, 92 bpm, clean, glassy, precise."""
    tr = Track(92, 64, 8)
    wet = tr.bus()
    chords = [["F#3", "A3", "C#4", "G#4"], ["D3", "F#3", "A3", "E4"], ["E3", "G#3", "B3", "F#4"], ["C#3", "E3", "G#3", "B3"]]
    roots = ["F#1", "D2", "E2", "C#2"]
    for rep in range(2):
        for i, ch in enumerate(chords):
            b = rep * 32 + i * 8
            wet.add(pad(ch, 8 * tr.spb, 800, 0.06, 1.0, 1.8, "saw", 0.4), b, 0.36)
            for k in range(16):
                # pulsing 8th bass with accents
                acc = 1.0 if k % 4 == 0 else (0.6 if k % 2 == 0 else 0.42)
                note = roots[i] if k % 8 != 7 else nn(roots[i]) + 12
                tr.add(bass(note, 0.3 * tr.spb, 520, "square", 0.0, 0.12), b + k * 0.5, 0.36 * acc)
    kit = {"k": (kick(0.26, 110, 46, 0.4, 0.09), 0.52, 0.0), "r": (rim(), 0.2, -0.2), "h": (hat(0.03, 0.008, 8000), 0.12, 0.3),
           "t": (tick(3200, 0.02), 0.12, -0.5)}
    pat_a = {"h": "x.x.x.x.x.x.x.x.", "t": "......x.......x."}
    pat_b = {"k": "x.....x...x.....", "r": "....x.......x...", "h": "x.xox.xox.xox.xo", "t": "......x.......x."}
    drums(tr, pat_a, 0, 4, kit)
    drums(tr, pat_b, 16, 4, kit)
    drums(tr, pat_b, 32, 8, kit)
    # glass arpeggio
    d = tr.bus()
    for rep in range(2):
        for i, ch in enumerate(chords):
            b = rep * 32 + i * 8
            seq_n = [ch[0], ch[2], ch[3], ch[1], ch[2], ch[3], ch[2], ch[1]]
            if rep == 1 or i >= 2:
                for k in range(16):
                    note = nn(seq_n[k % 8]) + 12
                    d.add(pluck(note, 0.25, 3600, "pulse", 0.06), b + k * 0.5, 0.11 if k % 2 == 0 else 0.07, 0.6 * (-1) ** k)
    tr.mix(delay(d.buf, tr.spb * 0.75, 0.45, 0.4, 4), 1.0)
    play_motif(wet, bell, MOTIF_A, 16, 4 + 12, 0.2, 0.2, dur=2.4, ratio=3.5, index=1.8, tau=0.7)
    play_motif(wet, bell, MOTIF_B, 48, 4 + 12, 0.2, -0.2, dur=2.4, ratio=3.5, index=1.8, tau=0.7)
    tr.mix(reverb(wet.buf, 2.4, 0.36, 5200), 1.0)
    return tr


# ------------------------------------------------------- infiltration (c) --

@track
def infil_c():
    """Port and slums: C minor, 78 bpm, heavy air, metal on metal."""
    tr = Track(78, 64, 9)
    wet = tr.bus()
    tr.mix(drone("C1", tr.beats * tr.spb, 190, 0.06)[:tr.len], 0.4)
    chords = [["C3", "G3", "D4", "Eb4"], ["Ab2", "Eb3", "C4", "D4"], ["F2", "C3", "Ab3", "G4"], ["G2", "D3", "F3", "Bb3"]]
    roots = ["C2", "Ab1", "F1", "G1"]
    for rep in range(2):
        for i, ch in enumerate(chords):
            b = rep * 32 + i * 8
            wet.add(pad(ch, 8 * tr.spb, 520, 0.11, 1.8, 2.2), b, 0.4)
            r = roots[i]
            tr.add(bass(r, 1.4 * tr.spb, 360, "saw", 0.2, 0.4), b, 0.5)
            tr.add(bass(r, 0.5 * tr.spb, 420), b + 2.5, 0.36)
            tr.add(bass(nn(r) + 3, 0.5 * tr.spb, 420), b + 3.5, 0.3)
            tr.add(bass(r, 1.4 * tr.spb, 360, "saw", 0.2, 0.4), b + 4, 0.46)
            tr.add(bass(nn(r) + 7, 0.8 * tr.spb, 420), b + 6.5, 0.32)
    kit = {"k": (kick(0.4, 95, 38, 0.5, 0.16), 0.62, 0.0), "s": (snare(0.25, 170, 0.09, 0.8), 0.20, 0.1),
           "h": (hat(0.05, 0.016, 6000), 0.10, -0.35), "c": (clang(0.9, 420, 0.22), 0.16, 0.5), "m": (clang(0.5, 760, 0.1), 0.10, -0.5)}
    pat_a = {"k": "x.....o.....x...", "h": "..x...x...x...x.", "m": ".......x........"}
    pat_b = {"k": "x.....o...x..o..", "s": "....x.......x...", "h": "x.x.x.x.x.x.x.xo", "c": "..........x.....", "m": "...x...x......x."}
    drums(tr, pat_a, 0, 8, kit, 1.0, 0.1)
    drums(tr, pat_b, 32, 8, kit, 1.0, 0.1)
    for b in (0, 16, 32, 48):
        wet.add(taiko(1.6, 84, 44, 0.6), b, 0.42)
        wet.add(clang(2.0, 233, 0.7), b + 8, 0.14, -0.4)
    # low motif on a detuned string voice
    play_motif(wet, koto, MOTIF_A, 32, -2 - 12, 0.6, 0.2, dur=2.6, bright=0.8)
    play_motif(wet, koto, MOTIF_B, 48, -2 - 12, 0.6, -0.2, dur=2.6, bright=0.8)
    # fog-horn swell
    horn = pad(["C2", "G2"], 5 * tr.spb, 300, 0.03, 2.0, 2.5, "saw") * 0.6
    wet.add(horn, 20, 0.5, 0)
    tr.mix(reverb(wet.buf, 3.4, 0.45, 2800), 1.0)
    return tr


# ------------------------------------------------------- infiltration (d) --

@track
def infil_d():
    """Laboratory: E minor, 66 bpm, sterile, uneasy, a heartbeat under glass."""
    tr = Track(66, 64, 10)
    wet = tr.bus()
    tr.mix(drone("E1", tr.beats * tr.spb, 160, 0.09)[:tr.len], 0.36)
    chords = [["E3", "B3", "F#4", "G4"], ["E3", "C4", "F#4", "A4"], ["E3", "Bb3", "D4", "G4"], ["E3", "B3", "D#4", "F#4"]]
    for rep in range(2):
        for i, ch in enumerate(chords):
            b = rep * 32 + i * 8
            wet.add(pad(ch, 8 * tr.spb, 560, 0.05, 2.2, 2.6, "saw"), b, 0.34)
            if rep == 1:
                wet.add(choir([ch[2], ch[3]], 6.5 * tr.spb, 2.4, 2.4, "u", 0.35), b + 0.5, 0.42)
    hb = kick(0.3, 70, 38, 0.1, 0.12)
    for bar in range(16):
        b = bar * 4
        tr.add(hb, b, 0.55)
        tr.add(hb, b + 0.42, 0.34)
        if bar >= 4:
            tr.add(tick(4200, 0.015), b + 2, 0.06, 0.6)
            tr.add(tick(4200, 0.015), b + 3, 0.04, -0.6)
    d = tr.bus()
    seq_n = ["B5", "F#5", "G5", "E5", "D#6", "B5", "F#5", "G5"]
    for bar in (2, 6, 10, 14):
        for k in range(8):
            d.add(bell(seq_n[k], 1.6, 5.0, 1.2, 0.4), bar * 4 + k * 0.5, 0.10, 0.7 * (-1) ** k)
    tr.mix(delay(d.buf, tr.spb * 1.5, 0.5, 0.5, 4), 1.0)
    for b, note in ((8, "E5"), (11, "F#5"), (14, "G5"), (24, "B4"), (40, "E5"), (43, "D5"), (46, "B4"), (56, "F#5")):
        wet.add(epiano(note, 3.0, 0.5), b, 0.3, 0.3 if int(b) % 2 else -0.3)
    for b in (0, 32):
        wet.add(taiko(1.8, 78, 42, 0.7), b, 0.34)
    tr.mix(reverb(wet.buf, 3.8, 0.5, 4600), 1.0)
    return tr


# ---------------------------------------------------------------- maglev --

@track
def infil_e():
    """The maglev: A minor, 124 bpm, forward motion that never lets up."""
    tr = Track(124, 64, 6)
    wet = tr.bus()
    chords = [["A3", "C4", "E4", "B4"], ["F3", "A3", "C4", "G4"], ["D3", "F3", "A3", "E4"], ["E3", "G3", "B3", "D4"]]
    roots = ["A1", "F1", "D2", "E2"]
    for rep in range(2):
        for i, ch in enumerate(chords):
            b = rep * 32 + i * 8
            wet.add(pad(ch, 8 * tr.spb, 900, 0.08, 0.8, 1.2, "saw", 0.3), b, 0.34)
            r = nn(roots[i])
            line = [0, 0, 12, 0, 0, 7, 0, 12, 0, 0, 12, 0, 3, 0, 7, 10]
            for bar in range(2):
                for k in range(16):
                    acc = 1.0 if k % 4 == 0 else 0.62
                    tr.add(bass(r + line[k], 0.2 * tr.spb, 600, "saw", 0.15, 0.08), b + bar * 4 + k * 0.25, 0.34 * acc)
    kit = {"k": (kick(0.22, 120, 48, 0.5, 0.08), 0.56, 0.0), "s": (snare(0.16, 200, 0.05, 0.9), 0.22, 0.1),
           "h": (hat(0.03, 0.007, 8500), 0.11, 0.3), "o": (hat(0.12, 0.05, 7000), 0.09, -0.3), "j": (clang(0.2, 900, 0.04), 0.07, 0.6)}
    pat_a = {"k": "x...x...x...x...", "h": "..x...x...x...x.", "j": "x..x............"}
    pat_b = {"k": "x...x...x...x..o", "s": "....x.......x...", "h": "x.x.x.x.x.x.x.x.", "o": "..x...x...x...x.", "j": "x..x....x..x...."}
    drums(tr, pat_a, 0, 4, kit)
    drums(tr, pat_b, 16, 12, kit)
    play_motif(wet, pluck, MOTIF_A, 16, 7, 0.34, 0.2, 2.0, dur=0.9, cutoff=3000, kind="saw", tau=0.3)
    play_motif(wet, pluck, MOTIF_B, 40, 7, 0.34, -0.2, 2.0, dur=0.9, cutoff=3000, kind="saw", tau=0.3)
    tr.mix(reverb(wet.buf, 2.0, 0.3, 5000), 1.0)
    return tr


# ------------------------------------------------------------------- core --

@track
def core():
    """The Choir itself: D minor that keeps trying to resolve and cannot."""
    tr = Track(60, 64, 12)
    wet = tr.bus()
    tr.mix(drone("D1", tr.beats * tr.spb, 150, 0.07)[:tr.len], 0.42)
    clusters = [["D3", "A3", "E4", "F4"], ["D3", "Bb3", "E4", "A4"], ["D3", "G3", "C#4", "E4"], ["D3", "A3", "D4", "F4"],
                ["Bb2", "F3", "D4", "E4"], ["G2", "D3", "Bb3", "F4"], ["A2", "E3", "C#4", "G4"], ["D3", "A3", "E4", "A4"]]
    vow = "aouoeoua"
    for i, ch in enumerate(clusters):
        b = i * 8
        wet.add(choir(ch, 7.5 * tr.spb, 2.5, 3.0, vow[i], 0.25), b, 0.55)
        wet.add(pad(tr_notes(ch, -12), 8 * tr.spb, 420, 0.08, 2.0, 2.5), b, 0.3)
    play_motif(wet, bell, MOTIF_A, 8, 12, 0.3, 0.2, 2.0, dur=4.0, ratio=2.0, index=1.2, tau=1.6)
    play_motif(wet, bell, MOTIF_B, 40, 12, 0.3, -0.2, 2.0, dur=4.0, ratio=2.0, index=1.2, tau=1.6)
    tk = taiko(2.2, 76, 40, 0.9)
    for b in (0, 6, 16, 22, 32, 38, 48, 54, 60, 62):
        wet.add(tk, b, 0.45)
    hb = kick(0.3, 70, 38, 0.1, 0.12)
    for bar in range(16):
        tr.add(hb, bar * 4 + 2, 0.36)
        tr.add(hb, bar * 4 + 2.4, 0.2)
    tr.mix(reverb(wet.buf, 5.0, 0.55, 3600), 1.0)
    return tr


# ------------------------------------------------------------------ sweep --

@track
def sweep():
    """Guards are searching: a clock, a pedal note, a cluster that tightens."""
    tr = Track(104, 32, 6)
    wet = tr.bus()
    for i in range(4):
        b = i * 8
        ch = [["D3", "Eb3", "A3"], ["D3", "F3", "Ab3"], ["D3", "Eb3", "Bb3"], ["D3", "E3", "Ab3"]][i]
        wet.add(pad(ch, 8 * tr.spb, 700 + 150 * i, 0.12, 0.8, 1.2), b, 0.4)
        for k in range(16):
            acc = 1.0 if k % 4 == 0 else 0.55
            note = "D2" if k % 8 != 6 else "Eb2"
            tr.add(bass(note, 0.3 * tr.spb, 380 + 60 * i, "saw", 0.2, 0.1), b + k * 0.5, 0.42 * acc)
    kit = {"k": (kick(0.26, 100, 44, 0.3, 0.1), 0.5, 0.0), "t": (tick(2600, 0.02), 0.16, 0.4), "u": (tick(1900, 0.02), 0.10, -0.4),
           "h": (hat(0.03, 0.008), 0.09, 0.2), "r": (rim(), 0.18, -0.2)}
    drums(tr, {"k": "x.........x.....", "t": "x...x...x...x...", "u": "..x...x...x...x.", "h": "x.xxx.xxx.xxx.xx", "r": "............x..."}, 0, 8, kit)
    for b in (0, 16):
        wet.add(taiko(1.4, 88, 46, 0.5), b, 0.45)
        wet.add(taiko(1.0, 110, 60, 0.3), b + 14.5, 0.3, 0.3)
        wet.add(taiko(1.0, 110, 60, 0.3), b + 15.25, 0.36, -0.3)
    for b, note in ((4, "A4"), (7, "Ab4"), (12, "A4"), (20, "D5"), (23, "Eb5"), (28, "A4")):
        wet.add(koto(note, 1.6), b, 0.4, 0.3)
    tr.mix(reverb(wet.buf, 2.2, 0.35, 4000), 1.0)
    return tr


# ------------------------------------------------------------------ alert --

@track
def alert():
    """Contact: 144 bpm, driving. No heroics, just pursuit."""
    tr = Track(144, 64, 5)
    wet = tr.bus()
    roots = ["D2", "D2", "Bb1", "C2"]
    line = [0, 0, 12, 0, 0, 3, 0, 12, 0, 0, 10, 0, 7, 0, 3, 5]
    for rep in range(2):
        for i in range(4):
            b = rep * 32 + i * 8
            r = nn(roots[i])
            for bar in range(2):
                for k in range(16):
                    acc = 1.0 if k % 4 == 0 else 0.7
                    tr.add(bass(r + line[k], 0.2 * tr.spb, 800, "saw", 0.3, 0.07), b + bar * 4 + k * 0.25, 0.44 * acc)
            stab = [r + 24, r + 27, r + 30] if i % 2 == 0 else [r + 24, r + 29, r + 31]
            for off in (0, 1.5, 3, 4, 5.5, 7):
                st = pad(stab, 0.12 * tr.spb, 2600, 0.15, 0.005, 0.12, "saw", 0.5)
                wet.add(st, b + off, 0.5)
    kit = {"k": (kick(0.22, 130, 50, 0.8, 0.08), 0.74, 0.0), "s": (snare(0.2, 200, 0.07, 1.1), 0.40, 0.05),
           "h": (hat(0.03, 0.008, 8000), 0.14, 0.3), "o": (hat(0.14, 0.06, 6500), 0.11, -0.3), "t": (taiko(0.8, 130, 70, 0.25), 0.34, 0.2)}
    pat_a = {"k": "x.....x...x.....", "s": "....x.......x...", "h": "x.x.x.x.x.x.x.x.", "o": "..x...x...x...x."}
    pat_b = {"k": "x..x..x...x..x..", "s": "....x.......x.oo", "h": "xxxxxxxxxxxxxxxx", "t": "..........x..x.x"}
    for seg in range(4):
        drums(tr, pat_a, seg * 16, 3, kit)
        drums(tr, pat_b, seg * 16 + 12, 1, kit)
    # siren-like lead: two notes a tritone apart, crushed
    for rep in range(2):
        for bar in range(8):
            b = rep * 32 + bar * 4
            if bar % 4 >= 2:
                for k, note in enumerate(("D5", "Ab5", "D5", "Ab5")):
                    x = crush(pluck(note, 0.4, 2600, "square", 0.2), 5, 2)
                    wet.add(x, b + k, 0.22, 0.4 * (-1) ** k)
    play_motif(wet, pluck, MOTIF_A, 32, 0, 0.42, 0.0, 2.0, dur=1.2, cutoff=3400, kind="saw", tau=0.4)
    tr.mix(reverb(wet.buf, 1.6, 0.22, 5000), 1.0)
    return tr


# ----------------------------------------------------------------- ending --

@track
def ending():
    """After: the motif finally lands on a major chord."""
    tr = Track(68, 96, 12)
    wet = tr.bus()
    chords = [["D2", "A2", "E3", "F3", "A3"], ["Bb1", "F2", "D3", "F3", "A3"], ["F2", "C3", "F3", "A3", "C4"], ["C2", "G2", "E3", "G3", "D4"],
              ["D2", "A2", "D3", "F3", "C4"], ["Bb1", "F2", "D3", "G3", "A3"], ["G2", "D3", "G3", "Bb3", "D4"], ["A2", "E3", "A3", "C#4", "E4"],
              ["D2", "A2", "D3", "F#3", "A3"], ["G2", "D3", "G3", "B3", "D4"], ["Bb1", "F2", "D3", "F3", "A3"], ["D2", "A2", "D3", "F#3", "E4"]]
    for i, ch in enumerate(chords):
        b = i * 8
        wet.add(pad(tr_notes(ch, 12), 8 * tr.spb, 800 + 30 * i, 0.09, 1.6, 2.4), b, 0.44)
        tr.add(pan(sub(ch[0], 7.5 * tr.spb, 1.2, 0.4, 1.0), 0), b, 0.3)
        if i >= 4:
            wet.add(choir(tr_notes(ch[2:5], 12), 7 * tr.spb, 2.0, 2.4, "a" if i >= 8 else "o"), b, 0.5)
    play_motif(wet, epiano, MOTIF_A, 0, 0, 0.6, -0.1, dur=2.6, vel=0.7)
    play_motif(wet, epiano, MOTIF_B, 16, 0, 0.6, 0.1, dur=2.6, vel=0.7)
    play_motif(wet, koto, MOTIF_A, 32, 0, 0.85, -0.15, dur=2.8)
    play_motif(wet, bell, MOTIF_A, 32, 12, 0.3, 0.3, dur=3.0, ratio=2.0, index=1.5, tau=1.2)
    play_motif(wet, koto, MOTIF_B, 48, 0, 0.85, 0.15, dur=2.8)
    # the major-key answer: A D C# A . F# G A
    major = [(0, "A4", 1.5), (1.5, "D5", 1.5), (3, "C#5", 1), (4, "A4", 2), (6, "F#4", 1), (7, "G4", 1), (8, "A4", 4)]
    major_b = [(0, "B4", 1.5), (1.5, "A4", 1.5), (3, "G4", 1), (4, "F#4", 2), (6, "E4", 1), (7, "F#4", 1), (8, "D4", 6)]
    play_motif(wet, koto, major, 64, 0, 0.9, -0.15, dur=3.0)
    play_motif(wet, bell, major, 64, 12, 0.34, 0.3, dur=3.2, ratio=2.0, index=1.5, tau=1.3)
    play_motif(wet, koto, major_b, 80, 0, 0.9, 0.15, dur=3.0)
    play_motif(wet, epiano, major_b, 80, -12, 0.5, -0.2, dur=3.0, vel=0.7)
    tk = taiko()
    for bar in range(8, 24):
        wet.add(tk, bar * 4, 0.5 if bar % 2 == 0 else 0.3)
        if bar % 4 == 3:
            wet.add(taiko(1.0, 120, 70, 0.3), bar * 4 + 3, 0.3, 0.3)
    tr.mix(reverb(wet.buf, 3.8, 0.45, 4000), 1.0)
    return tr


def main():
    want = set(sys.argv[1:])
    for name, fn in TRACKS.items():
        if want and name not in want:
            continue
        tr = fn()
        x = master(tr.render(True), 0.85, 1.25, -5.0, 5.0)
        save(os.path.join(OUT, name + ".ogg"), x, quality=4)
        print("music %-10s %6.1fs  rms %.1f dB" % (name, len(x) / SR, rms_db(x)))


if __name__ == "__main__":
    main()
