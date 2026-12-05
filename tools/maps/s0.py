#!/usr/bin/env python3
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import Stage  # noqa: E402

m = Stage(40, 26)
m.rect(0, 0, 39, 25, "#")
m.rect(1, 1, 38, 24, ".")
# bay walls: four test bays around a central floor
m.rect(13, 1, 13, 9, "W")
m.rect(26, 1, 26, 9, "W")
m.rect(13, 16, 13, 24, "W")
m.rect(26, 16, 26, 24, "W")
m.cells([(13, 5), (26, 5), (13, 20), (26, 20)], "D")
m.rect(1, 12, 6, 13, ",")
# cover blocks
m.cells([(17, 11), (18, 11), (21, 14), (22, 14)], "=")
m.cells([(5, 4), (6, 4), (8, 7)], "=")
m.cells([(31, 4), (32, 4), (34, 7)], "x")
m.rect(18, 19, 21, 19, "G")
m.set(36, 21, "L")
m.rect(36, 16, 38, 20, "W")
m.rect(37, 22, 38, 24, ":")
m.rect(36, 22, 36, 24, "W")
m.set(36, 23, "L")

P = m.pt
P("start", 3, 12)
P("exit", 19, 12)
P("vdoor", 36, 23)
P("vport", 36, 22)

data = {
    "target": {"id": "dummy", "name": "Training dummy", "role": "Practice target"},
    "id": 0,
    "code": "VR TRAINING",
    "place": "OFFICE SEVEN - SIMULATION DECK",
    "time": "--:--",
    "theme": "vr",
    "music": "briefing",
    "ambience": {"room": 0.6},
    "par": 9999.0,
    "kit": {"gun": True, "camo": True, "dive": True, "blind": True, "ammo": 30, "gel": 3},
    "start": "start", "start_dir": 0,
    "guards": [
        # bay 1 (north-west): one patrol, for chokes, shocks and the knife
        {"route": [[3, 3], [11, 3], [11, 8], [3, 8]], "pause": 1.5},
        {"route": [[8, 5]], "dir": 90, "scan": [90, 0, 180]},
        # bay 2 (north): a pair, for carrying and hiding bodies
        {"route": [[15, 3], [24, 3]], "pause": 2.0},
        {"route": [[24, 8], [15, 8]], "pause": 2.0},
        # bay 3 (north-east): a heavy and a seeker
        {"route": [[29, 3], [36, 8]], "pause": 2.0, "type": "heavy"},
        {"route": [[36, 3], [29, 8]], "pause": 2.0, "type": "seeker"},
    ],
    "cameras": [
        {"at": [19, 25], "dir": -90, "sweep": 40, "range": 7.0, "phase": 0.0},
    ],
    "turrets": [
        {"at": [32, 25], "dir": -90, "sweep": 35, "range": 7.0},
    ],
    "ports": [
        {"at": "vport", "id": "vdoor", "do": [["unlock", "vdoor"]]},
    ],
    "lockers": [
        {"at": [3, 0]}, {"at": [9, 0]}, {"at": [17, 0]}, {"at": [22, 0]}, {"at": [0, 18]}, {"at": [39, 12]},
    ],
    "civilians": [
        {"route": [[3, 18], [11, 18], [11, 23], [3, 23]], "kind": "walker"},
        {"route": [[11, 23], [3, 23], [3, 18], [11, 18]], "kind": "walker", "from": 1},
        {"route": [[4, 19], [10, 19], [10, 23], [4, 23]], "kind": "walker", "from": 2},
        {"route": [[10, 23], [4, 23], [4, 19], [10, 19]], "kind": "child", "from": 3},
        {"at": [7, 17], "kind": "vendor", "dir": 90},
        {"at": [7, 21], "kind": "mark", "id": "dummy", "look": "ceo", "dir": -90},
    ],
    "pickups": [
        {"at": [16, 13], "kind": "ammo"}, {"at": [23, 12], "kind": "ammo"}, {"at": [2, 14], "kind": "gel"},
    ],
    "objectives": [
        {"id": "exit", "text": "Free practice. Step on the centre pad to leave", "at": "exit", "kind": "exit", "r": 0.9},
    ],
    "lights": [
        [[7, 5], "teal", 10.0, 0.6], [[19, 5], "teal", 10.0, 0.6], [[32, 5], "teal", 10.0, 0.6],
        [[7, 20], "cool", 10.0, 0.6], [[19, 21], "cool", 10.0, 0.6], [[32, 20], "cool", 10.0, 0.6],
        [[19, 12], "white", 12.0, 0.6],
    ],
    "props": [
        ["exit", "exit"],
        [[7, 0], "sign", "CQC", "teal"],
        [[19, 0], "sign", "BODIES", "teal"],
        [[32, 0], "sign", "ARMOUR", "amber"],
        [[7, 25], "sign", "CROWD", "green"],
        [[23, 25], "sign", "DEVICES", "blue"],
    ],
    "events": [
        {"on": "start", "do": [["banner", "VR TRAINING"], ["hint", "vr"]]},
    ],
}

m.emit(0, """
Stage 0 - VR TRAINING. A bare test deck reached from the title menu.
Bays: CQC (choke, shock, knife), bodies and lockers, armoured units,
a small crowd with a hackable mark, and devices. Nothing here is scored.
""", data)
