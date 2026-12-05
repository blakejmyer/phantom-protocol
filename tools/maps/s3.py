#!/usr/bin/env python3
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import Stage  # noqa: E402

m = Stage(54, 30)
m.rect(0, 0, 53, 29, "w")
m.rect(0, 0, 53, 1, "H")
m.rect(0, 0, 1, 23, "H")
m.rect(52, 0, 53, 23, "H")
# yard and quay
m.rect(2, 2, 51, 20, ".")
m.rect(2, 21, 51, 22, ",")
m.rect(2, 23, 51, 23, "%")
# piers
m.rect(3, 24, 4, 26, ";")
m.rect(47, 24, 48, 27, ";")
# warehouse
m.rect(2, 2, 30, 7, "M")
m.rect(3, 3, 29, 6, ":")
m.cells([(9, 3), (10, 3), (15, 5), (16, 5), (16, 6), (22, 3), (23, 4)], "=")
m.cells([(3, 6), (29, 3)], "q")
m.set(6, 7, "D")
m.set(26, 7, "D")
m.set(30, 5, "^")
# harbour office
m.rect(33, 2, 41, 7, "#")
m.rect(34, 3, 40, 6, ";")
m.cells([(34, 3), (35, 3)], "d")
m.set(37, 7, "D")
# containers
for (a, b, c, d) in [(5, 10, 8, 11), (5, 14, 8, 15), (12, 9, 13, 13), (16, 10, 21, 11), (16, 14, 21, 15),
                     (25, 9, 26, 12), (25, 15, 30, 16), (30, 10, 35, 11), (34, 14, 35, 18), (39, 12, 44, 13),
                     (39, 16, 40, 19), (45, 16, 50, 17), (10, 17, 13, 18), (18, 18, 21, 19), (46, 4, 49, 5)]:
    m.rect(a, b, c, d, "C")
m.cells([(10, 10), (3, 13), (15, 17), (23, 18), (28, 13), (29, 13), (32, 14), (37, 15), (42, 10), (43, 17), (47, 12), (50, 20), (44, 3)], "x")
m.cells([(9, 15), (22, 9), (31, 18), (47, 19), (2, 9), (51, 3)], "q")
m.cells([(14, 21), (15, 21), (27, 22), (40, 21), (41, 21)], "=")
m.cells([(11, 14), (24, 20), (38, 9), (46, 14)], "~")

P = m.pt
P("start", 4, 22)
P("manifest", 38, 2)
P("box", 47, 5)
P("exit", 48, 26)
P("wh_door", 6, 9)
P("office_door", 37, 9)
P("yard_mid", 23, 13)
P("ne", 44, 8)

TGT_DIR = m.target_spot("manifest", "tgt", "tgt_stand")

data = {
    "dropoff": {"at": [7, 20], "dir": 0},
    "target": {"id": "manifest", "name": "Goro Onuki", "role": "Harbourmaster, Pier 9. He signs every manifest"},
    "id": 3,
    "code": "PIER NINE",
    "place": "OHI CONTAINER TERMINAL - PIER 9",
    "time": "03:52",
    "theme": "port",
    "music": "infil_c",
    "ambience": {"sea": 0.7, "rain": 0.45},
    "par": 600.0,
    "kit": {"gun": True, "camo": True, "dive": True, "blind": True, "ammo": 8, "gel": 1},
    "start": "start", "start_dir": -90,
    "guards": [
        {"route": [[8, 21], [30, 21]], "pause": 2.2},
        {"route": [[36, 22], [50, 21]], "pause": 2.2},
        {"route": [[5, 4], [27, 5]], "pause": 2.0},
        {"route": [[36, 5]], "dir": 90, "scan": [90, 30, 150]},
        {"route": [[10, 16], [23, 16], [23, 13], [10, 13]], "pause": 1.0},
        {"route": [[43, 8], [50, 8]], "pause": 1.8},
        {"route": [[32, 13], [32, 19]], "pause": 1.5},
        {"route": [[47, 7]], "dir": 90, "scan": [90, 45, 135], "type": "heavy"},
        {"route": [[3, 9], [23, 8]], "pause": 2.5},
    ],
    "cameras": [
        {"at": [35, 7], "dir": 90, "sweep": 40, "range": 8.0, "phase": 0.0},
        {"at": [16, 7], "dir": 90, "sweep": 55, "range": 8.0, "phase": 2.5},
    ],
    "searchlights": [
        {"route": [[4, 20], [36, 20]], "speed": 2.6, "radius": 2.6},
        {"route": [[15, 8], [31, 8]], "speed": 2.2, "radius": 2.4},
        {"route": [[37, 10], [37, 21]], "speed": 2.4, "radius": 2.6},
        {"route": [[43, 10], [50, 10], [50, 14], [45, 14]], "speed": 2.2, "radius": 2.4, "loop": True},
    ],
    "drones": [
        {"route": [[15, 12], [24, 12], [24, 13], [15, 13]], "speed": 2.2},
        {"route": [[42, 15], [51, 15], [51, 20], [42, 20]], "speed": 2.4},
    ],
    "civilians": [
        {"at": "tgt", "kind": "mark", "id": "manifest", "look": "civ_worker", "dir": TGT_DIR, "objective": "manifest"},
    ],
    "terminals": [
        {"at": "box", "id": "box", "label": "CONTAINER K-77", "hold": 2.8, "objective": "box"},
    ],
    "pickups": [
        {"at": [28, 6], "kind": "shard", "id": "3a"},
        {"at": [50, 19], "kind": "shard", "id": "3b"},
        {"at": [40, 6], "kind": "ammo"},
        {"at": [4, 3], "kind": "gel"},
        {"at": [9, 13], "kind": "ammo"},
    ],
    "objectives": [
        {"id": "manifest", "text": "Ghost-hack Harbourmaster Onuki in the harbour office", "at": "tgt_stand", "kind": "flag", "dive": "tgt"},
        {"id": "box", "text": "Find container K-77 in the north-east yard and open it", "at": "box", "kind": "terminal"},
        {"id": "exit", "text": "Reach the launch at the east pier", "at": "exit", "kind": "exit"},
    ],
    "reinforce": {"at": [[3, 8], [50, 3]], "waves": 2},
    "lights": [
        [[4, 21], "sodium", 8.0, 0.8], [[16, 21], "sodium", 8.0, 0.7], [[28, 21], "sodium", 8.0, 0.7], [[40, 21], "sodium", 8.0, 0.7], [[49, 22], "sodium", 8.0, 0.8],
        [[10, 9], "cool", 7.0, 0.5], [[23, 13], "cool", 8.0, 0.5], [[37, 13], "cool", 7.0, 0.45],
        [[16, 4], "warm", 10.0, 0.7], [[6, 4], "warm", 8.0, 0.6], [[26, 5], "warm", 8.0, 0.6],
        [[37, 5], "teal", 7.0, 0.8],
        [[47, 7], "red", 7.0, 0.6], [[44, 9], "cool", 7.0, 0.4],
        [[3, 25], "cool", 5.0, 0.5], [[48, 26], "green", 5.0, 0.6],
    ],
    "props": [
        ["exit", "exit"],
        [[50, 26], "boat"],
        [[6, 22], "lamp"], [[18, 22], "lamp"], [[30, 22], "lamp"], [[42, 22], "lamp"],
        [[14, 7], "sign", "第九埠頭", "amber"],
        [[38, 7], "sign", "港務", "teal"],
        [[8, 9], "cable", [24, 9], 6.0],
        [[27, 13], "cable", [38, 14], 6.0],
    ],
    "events": [
        {"on": "start", "do": [["radio", "s3_start"], ["wait", 3.0], ["give", "dive"], ["hint", "dive"]]},
        {"on": "near:wh_door:5", "do": [["hint", "lights"]]},
        {"on": "near:yard_mid:5", "do": [["checkpoint"], ["radio", "s3_yard"]]},
        {"on": "near:office_door:4", "do": [["radio", "s3_office"]]},
        {"on": "obj:manifest", "do": [["radio", "s3_manifest"], ["checkpoint"]]},
        {"on": "near:ne:4", "do": [["radio", "s3_heavy"], ["hint", "heavy"]]},
        {"on": "obj:box", "do": [["link", "s3_box"], ["tense", 45.0],
                                 ["spawn", {"route": [[40, 4], [44, 8], [37, 20]], "loop": False}],
                                 ["spawn", {"route": [[3, 8], [24, 20], [45, 21]], "loop": False}],
                                 ["radio", "s3_run"]]},
    ],
}

m.emit(3, """
Stage 3 - PIER NINE. A container terminal on the bay, rain and floodlights.
Introduces: remote dive, searchlights, drones, the heavy trooper.
Wide yard with three lanes, a warehouse interior and the quay as routes.
""", data)
