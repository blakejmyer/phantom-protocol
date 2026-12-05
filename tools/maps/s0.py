#!/usr/bin/env python3
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import Stage  # noqa: E402

m = Stage(53, 29)
m.rect(0, 0, 52, 28, "#")
# the dash hall, south of the first rooms: open floor and people to go through
m.rect(1, 17, 20, 27, ".")
m.set(5, 16, "D")
m.cells([(7, 21), (13, 24), (14, 24), (17, 20)], "=")
# five rooms in a row, each one adding a system
for x0, x1 in ((1, 9), (11, 20), (22, 30), (32, 41), (43, 51)):
    m.rect(x0, 1, x1, 15, ".")
for x in (10, 21, 42):
    m.set(x, 8, "D")
m.set(31, 8, "L")

# room 1: movement. Blocks to run round, roll past and crouch behind.
m.cells([(4, 4), (4, 5), (6, 11), (7, 11)], "=")
m.rect(3, 13, 7, 13, "W")
# room 2: close quarters. A screen wall to press against and knock on.
m.rect(14, 5, 14, 11, "W")
m.set(14, 8, ".")
m.cells([(17, 4), (18, 12)], "=")
# room 3: devices. A camera over the locked door, cover to dive from.
m.cells([(25, 6), (25, 7), (25, 9), (25, 10)], "=")
m.rect(27, 2, 27, 4, "W")
m.rect(27, 12, 27, 14, "W")
# room 4: the mark at his desk behind a screen, one guard walking the south half
m.rect(34, 9, 39, 9, "W")
m.cells([(33, 12), (37, 13)], "=")
# room 5: the way out, watched
m.cells([(46, 6), (46, 7), (46, 9), (46, 10)], "=")

P = m.pt
P("start", 3, 8)
P("first", 8, 8)
P("screen", 13, 7)
P("port", 29, 0)
P("port_stand", 29, 5)
P("vdoor", 31, 8)
P("mark", 40, 4)
P("mark_stand", 37, 4)
P("exit", 50, 8)
P("dash_in", 5, 18)

data = {
    "target": {"id": "dummy", "name": "Calibration construct", "role": "A stand-in with nothing in its head but test patterns"},
    "id": 0,
    "code": "VR TRAINING",
    "place": "SECTION VAN - SIMULATION LINK",
    "time": "--:--",
    "theme": "vr",
    "music": "briefing",
    "ambience": {"room": 0.5},
    "par": 9999.0,
    "kit": {"gun": True, "camo": False, "dive": True, "blind": True, "dash": True, "ammo": 30, "gel": 3},
    "start": "start", "start_dir": 0,
    "guards": [
        {"route": [[17, 8]], "dir": 0, "scan": [0, 20, 0, -20]},
        {"route": [[34, 12], [40, 12]], "pause": 2.5},
        {"route": [[48, 8]], "dir": 180, "scan": [180, 150, 180, 210]},
        # dash hall: five to chain through. They get back up after a while.
        {"route": [[4, 23]], "dir": 90, "scan": [90, 60, 120]},
        {"route": [[9, 26]], "dir": 0, "scan": [0, 40, -40]},
        {"route": [[11, 20]], "dir": 90, "scan": [90, 130, 50]},
        {"route": [[16, 25]], "dir": 180, "scan": [180, 140, 220]},
        {"route": [[19, 21]], "dir": 180, "scan": [180, 210, 150]},
    ],
    "cameras": [
        {"at": [31, 5], "dir": 180, "sweep": 30, "range": 6.0, "phase": 0.0},
    ],
    "ports": [
        {"at": "port", "id": "vdoor", "objective": "door", "do": [["unlock", "vdoor"], ["radio", "vr_door"]]},
    ],
    "lockers": [
        {"at": [16, 0]}, {"at": [19, 16]},
    ],
    "civilians": [
        {"at": "mark", "kind": "mark", "id": "dummy", "look": "ceo", "dir": 180, "sit": True, "objective": "ghost"},
    ],
    "pickups": [
        {"at": [24, 3], "kind": "ammo"}, {"at": [2, 14], "kind": "gel"},
    ],
    "objectives": [
        {"id": "move", "text": "Move to the first door. Try a roll and a crouch on the way", "at": "first", "kind": "reach", "r": 1.6},
        {"id": "cqc", "text": "Put the sentry to sleep from behind", "at": [16, 8], "kind": "flag"},
        {"id": "door", "text": "Remote dive the lock from across the room", "at": "port_stand", "kind": "flag", "dive": "port"},
        {"id": "ghost", "text": "Ghost-hack the construct at the desk without being seen", "at": "mark_stand", "kind": "flag", "dive": "mark"},
        {"id": "exit", "text": "Optical camo is yours. Walk past the last sentry to the pad", "at": "exit", "kind": "exit", "r": 1.0},
    ],
    "lights": [
        [[5, 8], "cool", 12.0, 0.7], [[16, 8], "cool", 12.0, 0.7], [[26, 8], "cool", 12.0, 0.7],
        [[6, 22], "cool", 12.0, 0.7], [[15, 22], "cool", 12.0, 0.7],
        [[37, 5], "cool", 12.0, 0.7], [[37, 12], "cool", 10.0, 0.5], [[47, 8], "cool", 12.0, 0.7],
    ],
    "props": [
        ["exit", "exit"],
        [[5, 0], "sign", "MOVE", "blue"],
        [[16, 0], "sign", "CQC", "blue"],
        [[26, 0], "sign", "DIVE", "blue"],
        [[37, 0], "sign", "GHOST", "blue"],
        [[47, 0], "sign", "CAMO", "blue"],
        [[7, 16], "sign", "DASH", "blue"],
    ],
    "events": [
        {"on": "start", "do": [["radio", "vr_start"], ["hint", "vr_move"]]},
        {"on": "near:dash_in:2.5", "do": [["radio", "vr_dash"], ["hint", "vr_dash"]]},
        {"on": "obj:move", "do": [["radio", "vr_cqc"], ["hint", "vr_wall"]]},
        {"on": "near:screen:2.5", "do": [["hint", "takedown"]]},
        {"on": "guard_down", "do": [["flag", "cqc"], ["radio", "vr_body"], ["hint", "carry"]]},
        {"on": "near:port_stand:5", "do": [["radio", "vr_dive"], ["hint", "dive"]]},
        {"on": "obj:door", "do": [["hint", "gun"]]},
        {"on": "near:mark_stand:6", "do": [["radio", "vr_ghost"], ["hint", "ghost"]]},
        {"on": "obj:ghost", "do": [["give", "camo"], ["radio", "vr_camo"], ["hint", "camo"]]},
    ],
}

m.emit(0, """
Stage 0 - VR TRAINING. The body calibration Sena runs from the van before
her first job, and the VR deck on the title menu. Five rooms, one system
each: movement, close quarters, the remote dive, the ghost-hack, and the
optical camo she earns at the end. Nothing here is scored.
""", data)
