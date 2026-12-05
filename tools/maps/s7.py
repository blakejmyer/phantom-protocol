#!/usr/bin/env python3
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import Stage  # noqa: E402

m = Stage(42, 32)
m.rect(0, 0, 41, 31, "H")
m.rect(2, 2, 39, 29, "~")
# dry ground
m.rect(2, 10, 11, 12, ".")
m.rect(2, 26, 11, 28, ".")
m.rect(5, 13, 7, 25, ".")
m.rect(14, 20, 39, 22, ".")
m.rect(29, 9, 31, 22, ".")
m.rect(14, 3, 16, 28, ".")
m.rect(14, 26, 31, 28, ".")
m.cells([(4, 11), (8, 27), (6, 19), (20, 21), (34, 22), (15, 14), (24, 27), (30, 13)], "~")
# canals and plank bridges
m.rect(12, 2, 13, 29, "w")
m.rect(2, 15, 11, 16, "w")
m.cells([(12, 11), (13, 11), (12, 27), (13, 27), (6, 15), (6, 16)], ",")


def shack(x0, y0, x1, y1, floor=";", wall="#"):
    m.rect(x0, y0, x1, y1, wall)
    m.rect(x0 + 1, y0 + 1, x1 - 1, y1 - 1, floor)


shack(3, 4, 9, 8, ";", "W")
m.set(6, 8, "D"); m.set(9, 6, "D")
m.cells([(4, 5), (8, 7)], "=")
# pump house
shack(18, 10, 28, 18, ":", "M")
m.set(18, 14, "D"); m.set(23, 18, "D")
m.cells([(20, 12), (21, 12), (25, 16), (26, 16)], "t")
m.cells([(27, 11), (19, 17)], "=")
# safehouse
shack(30, 3, 37, 8, ";", "W")
m.set(33, 8, "D")
m.cells([(31, 4), (36, 7)], "=")
m.set(36, 4, "d")
# cable shaft
shack(32, 23, 38, 28, ":", "M")
m.set(32, 25, "L")
m.cells([(37, 24), (33, 27)], "=")
# clutter on the roads
m.cells([(9, 10), (5, 28), (10, 26), (7, 21), (16, 8), (15, 18), (22, 20), (27, 22), (36, 20), (19, 28), (29, 17)], "=")
m.cells([(3, 12), (16, 24), (31, 10), (38, 22)], "q")

P = m.pt
P("start", 3, 27)
P("relay", 23, 10)
P("moth", 33, 6)
P("moth_npc", 35, 5)
P("shaft", 32, 25)
P("exit", 35, 26)
P("road_a", 6, 11)
P("bridge", 11, 11)
P("pump", 17, 14)
P("alley", 6, 22)
P("east", 16, 21)

TGT_DIR = m.target_spot("relay", "tgt", "tgt_stand")

data = {
    "dropoff": {"at": [6, 26], "dir": 0},
    "target": {"id": "relay", "name": "Genzo", "role": "Fixer who runs the pump house relay"},
    "id": 7,
    "code": "LOW TIDE",
    "place": "KOTO SINK WARD - BELOW THE SEAWALL",
    "time": "03:18",
    "theme": "slum",
    "music": "infil_c",
    "ambience": {"rain": 0.9, "sea": 0.4, "drip": 0.3},
    "par": 480.0,
    "kit": {"gun": True, "camo": True, "dive": True, "blind": True, "ammo": 6, "gel": 2},
    "start": "start", "start_dir": -90,
    "npcs": [{"at": "moth_npc", "look": "moth", "dir": 180, "id": "moth"}],
    "guards": [
        {"route": [[3, 11], [10, 11]], "pause": 2.0, "type": "seeker"},
        {"route": [[15, 21], [38, 21]], "pause": 2.0, "type": "seeker"},
        {"route": [[20, 14], [26, 13], [26, 15], [22, 16]], "pause": 1.4, "type": "seeker"},
        {"route": [[30, 10], [30, 19]], "pause": 2.4, "type": "seeker"},
        {"route": [[4, 27], [10, 27]], "pause": 2.4, "look": "dock"},
        {"route": [[15, 11]], "dir": 180, "scan": [180, 140, 220], "look": "dock"},
    ],
    "drones": [
        {"route": [[18, 4], [28, 4], [28, 8], [18, 8]], "speed": 2.2},
    ],
    "searchlights": [
        {"route": [[15, 24], [30, 27]], "speed": 2.2, "radius": 2.4},
    ],
    "civilians": [
        {"at": "tgt", "kind": "mark", "id": "relay", "look": "civ_elder", "dir": TGT_DIR, "objective": "relay"},
    ],
    "terminals": [
    ],
    "pickups": [
        {"at": [8, 5], "kind": "shard", "id": "7a"},
        {"at": [7, 24], "kind": "shard", "id": "7b"},
        {"at": [27, 17], "kind": "shard", "id": "7c"},
        {"at": [9, 12], "kind": "ammo"},
        {"at": [2, 28], "kind": "gel"},
        {"at": [19, 11], "kind": "ammo"},
        {"at": [31, 7], "kind": "gel"},
    ],
    "objectives": [
        {"id": "relay", "text": "No uplink. Ghost-hack Genzo, the fixer in the pump house", "at": "tgt_stand", "kind": "flag", "dive": "tgt"},
        {"id": "moth", "text": "Find Moth's safehouse in the north-east", "at": "moth", "kind": "reach", "r": 1.8},
        {"id": "exit", "text": "Take the cable shaft down to the Mirror Hall", "at": "exit", "kind": "exit"},
    ],
    "reinforce": {"at": [[3, 3], [39, 21]], "waves": 2, "type": "seeker"},
    "lights": [
        [[4, 27], "sodium", 7.0, 0.7], [[10, 27], "warm", 7.0, 0.5],
        [[6, 6], "amber", 7.0, 0.8],
        [[6, 20], "warm", 6.0, 0.6],
        [[6, 11], "sodium", 8.0, 0.6], [[11, 11], "red", 5.0, 0.5],
        [[15, 11], "cool", 6.0, 0.5], [[15, 21], "sodium", 7.0, 0.6],
        [[23, 14], "teal", 9.0, 0.7],
        [[30, 15], "cool", 6.0, 0.4], [[33, 5], "warm", 7.0, 0.9],
        [[35, 25], "green", 6.0, 0.7], [[26, 21], "sodium", 7.0, 0.5],
    ],
    "props": [
        ["exit", "exit"],
        [[10, 9], "lamp"], [[4, 25], "lamp"], [[17, 22], "lamp"], [[28, 19], "lamp"],
        [[4, 8], "sign", "雀荘", "red"],
        [[24, 18], "sign", "揚水", "teal"],
        [[9, 9], "cable", [15, 9], 5.0],
        [[17, 9], "cable", [30, 8], 6.0],
        [[10, 29], "boat"],
    ],
    "events": [
        {"on": "start", "do": [["link", "s7_start"], ["hint", "water"]]},
        {"on": "near:road_a:5", "do": [["hint", "seekers"]]},
        {"on": "near:alley:4", "do": [["checkpoint"]]},
        {"on": "near:bridge:3", "do": [["checkpoint"]]},
        {"on": "near:pump:3", "do": [["checkpoint"]]},
        {"on": "obj:relay", "do": [["give", "dive"], ["give", "blind"], ["link", "s7_relay"], ["checkpoint"]]},
        {"on": "obj:moth", "do": [["link", "s7_moth"], ["unlock", "shaft"], ["checkpoint"], ["tense", 40.0],
                                  ["spawn", {"route": [[15, 4], [30, 10], [30, 20]], "loop": False, "type": "seeker"}],
                                  ["spawn", {"route": [[39, 21], [31, 21], [16, 27]], "loop": False, "type": "seeker"}],
                                  ["radio", "s7_run"]]},
    ],
}

m.emit(7, """
Stage 7 - LOW TIDE. The flooded wards under the seawall, disavowed and alone.
Introduces: seekers (camo does not fool them up close), loud standing water,
and a first half with no uplink: no dive until the relay is patched.
""", data)
