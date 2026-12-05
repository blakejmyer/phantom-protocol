#!/usr/bin/env python3
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import Stage  # noqa: E402

m = Stage(38, 30)
m.rect(0, 0, 37, 29, "w")
m.rect(0, 0, 37, 1, "H")
m.rect(0, 0, 1, 23, "H")
m.rect(36, 0, 37, 23, "H")
# yard and quay
m.rect(2, 2, 35, 20, ".")
m.rect(2, 21, 35, 22, ",")
m.rect(2, 23, 35, 23, "%")
# piers
m.rect(3, 24, 4, 26, ";")
m.rect(31, 24, 32, 27, ";")
# warehouse
m.rect(2, 2, 14, 7, "M")
m.rect(3, 3, 13, 6, ":")
m.cells([(6, 3), (7, 4), (9, 5), (10, 5)], "=")
m.cells([(3, 6), (13, 3)], "q")
m.set(4, 7, "D")
m.set(10, 7, "D")
m.set(14, 5, "^")
# harbour office
m.rect(17, 2, 25, 7, "#")
m.rect(18, 3, 24, 6, ";")
m.cells([(18, 3), (19, 3)], "d")
m.set(21, 7, "D")
# containers
for (a, b, c, d) in [(2, 10, 5, 11), (2, 14, 5, 15), (9, 9, 10, 12), (9, 15, 14, 16), (14, 10, 19, 11),
                     (18, 14, 19, 18), (23, 12, 28, 13), (23, 16, 24, 19), (29, 16, 34, 17), (2, 18, 5, 19),
                     (30, 10, 33, 11)]:
    m.rect(a, b, c, d, "C")
m.cells([(7, 18), (12, 13), (13, 13), (16, 14), (21, 15), (26, 10), (27, 17), (34, 12), (34, 20), (28, 3)], "x")
m.cells([(6, 9), (15, 18), (31, 19), (35, 3)], "q")
m.cells([(11, 22), (24, 21), (25, 21)], "=")
m.cells([(8, 20), (22, 9), (30, 14)], "~")

P = m.pt
P("start", 4, 22)
P("manifest", 22, 2)
P("box", 31, 11)
P("exit", 32, 26)
P("wh_door", 5, 9)
P("office_door", 21, 9)
P("yard_mid", 11, 14)
P("ne", 28, 8)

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
    "par": 420.0,
    "kit": {"gun": True, "camo": True, "dive": True, "blind": True, "ammo": 8, "gel": 1},
    "start": "start", "start_dir": -90,
    "guards": [
        {"route": [[8, 21], [33, 21]], "pause": 2.2},
        {"route": [[3, 4], [12, 5]], "pause": 2.0},
        {"route": [[20, 5]], "dir": 90, "scan": [90, 30, 150]},
        {"route": [[7, 13], [16, 13], [16, 8], [7, 8]], "pause": 1.0},
        {"route": [[27, 8], [34, 8]], "pause": 1.8},
        {"route": [[31, 9]], "dir": 90, "scan": [90, 45, 135], "type": "heavy"},
    ],
    "cameras": [
        {"at": [19, 7], "dir": 90, "sweep": 40, "range": 8.0, "phase": 0.0},
        {"at": [7, 7], "dir": 90, "sweep": 55, "range": 8.0, "phase": 2.5},
    ],
    "searchlights": [
        {"route": [[4, 20], [30, 20]], "speed": 2.6, "radius": 2.6},
        {"route": [[21, 10], [21, 20]], "speed": 2.4, "radius": 2.6},
    ],
    "drones": [
        {"route": [[26, 14], [35, 14], [35, 20], [26, 20]], "speed": 2.4},
    ],
    "civilians": [
        {"at": "tgt", "kind": "mark", "id": "manifest", "look": "civ_worker", "dir": TGT_DIR, "objective": "manifest"},
    ],
    "terminals": [
        {"at": "box", "id": "box", "label": "CONTAINER K-77", "hold": 2.8, "objective": "box"},
    ],
    "pickups": [
        {"at": [12, 6], "kind": "shard", "id": "3a"},
        {"at": [34, 19], "kind": "shard", "id": "3b"},
        {"at": [24, 6], "kind": "ammo"},
        {"at": [4, 3], "kind": "gel"},
        {"at": [7, 12], "kind": "ammo"},
    ],
    "objectives": [
        {"id": "manifest", "text": "Ghost-hack Harbourmaster Onuki in the harbour office", "at": "tgt_stand", "kind": "flag", "dive": "tgt"},
        {"id": "box", "text": "Find container K-77 in the east yard and open it", "at": "box", "kind": "terminal"},
        {"id": "exit", "text": "Reach the launch at the east pier", "at": "exit", "kind": "exit"},
    ],
    "reinforce": {"at": [[3, 8], [34, 3]], "waves": 2},
    "lights": [
        [[4, 21], "sodium", 8.0, 0.8], [[16, 21], "sodium", 8.0, 0.7], [[28, 21], "sodium", 8.0, 0.7], [[33, 22], "sodium", 8.0, 0.8],
        [[11, 13], "cool", 8.0, 0.5], [[21, 13], "cool", 7.0, 0.45],
        [[5, 4], "warm", 8.0, 0.6], [[11, 4], "warm", 8.0, 0.6],
        [[21, 5], "teal", 7.0, 0.8],
        [[31, 9], "red", 7.0, 0.6], [[28, 9], "cool", 7.0, 0.4],
        [[3, 25], "cool", 5.0, 0.5], [[32, 26], "green", 5.0, 0.6],
    ],
    "props": [
        ["exit", "exit"],
        [[34, 26], "boat"],
        [[6, 22], "lamp"], [[18, 22], "lamp"], [[30, 22], "lamp"],
        [[12, 7], "sign", "第九埠頭", "amber"],
        [[22, 7], "sign", "港務", "teal"],
        [[11, 13], "cable", [22, 14], 6.0],
    ],
    "events": [
        {"on": "start", "do": [["radio", "s3_start"], ["wait", 3.0], ["give", "dive"], ["hint", "dive"]]},
        {"on": "near:wh_door:5", "do": [["hint", "lights"]]},
        {"on": "near:yard_mid:5", "do": [["checkpoint"], ["radio", "s3_yard"]]},
        {"on": "near:office_door:4", "do": [["radio", "s3_office"]]},
        {"on": "obj:manifest", "do": [["radio", "s3_manifest"], ["checkpoint"]]},
        {"on": "near:ne:4", "do": [["radio", "s3_heavy"], ["hint", "heavy"]]},
        {"on": "obj:box", "do": [["link", "s3_box"], ["tense", 45.0],
                                 ["spawn", {"route": [[24, 9], [28, 8], [21, 20]], "loop": False}],
                                 ["spawn", {"route": [[3, 8], [8, 20], [29, 21]], "loop": False}],
                                 ["radio", "s3_run"]]},
    ],
}

m.emit(3, """
Stage 3 - PIER NINE. A container terminal on the bay, rain and floodlights.
Introduces: the dive on machines, searchlights, drones, the heavy trooper.
Compact cut: the container yard and the quay are the two lanes to the office;\nthe short warehouse and its vent are a third way along the north wall.
""", data)
