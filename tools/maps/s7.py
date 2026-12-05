#!/usr/bin/env python3
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import Stage  # noqa: E402

m = Stage(56, 32)
m.rect(0, 0, 55, 31, "H")
m.rect(2, 2, 53, 29, "~")
# dry ground
m.rect(2, 10, 25, 12, ".")
m.rect(2, 26, 25, 28, ".")
m.rect(11, 13, 13, 25, ".")
m.rect(28, 20, 53, 22, ".")
m.rect(43, 9, 45, 22, ".")
m.rect(28, 3, 30, 28, ".")
m.rect(28, 26, 45, 28, ".")
m.cells([(6, 11), (17, 12), (21, 10), (8, 27), (19, 26), (12, 19), (34, 21), (48, 22), (29, 14), (38, 27), (44, 13)], "~")
# canals and plank bridges
m.rect(26, 2, 27, 29, "w")
m.rect(2, 15, 25, 16, "w")
m.cells([(26, 11), (27, 11), (26, 27), (27, 27), (12, 15), (12, 16), (22, 15), (22, 16)], ",")


def shack(x0, y0, x1, y1, floor=";", wall="#"):
    m.rect(x0, y0, x1, y1, wall)
    m.rect(x0 + 1, y0 + 1, x1 - 1, y1 - 1, floor)


shack(4, 4, 9, 8)
m.set(7, 8, "D"); m.set(9, 6, "D")
m.cells([(5, 5), (8, 7)], "=")
shack(14, 4, 20, 9, ";", "W")
m.set(14, 7, "D"); m.set(17, 9, "D")
m.cells([(15, 5), (19, 8), (19, 5)], "=")
shack(4, 19, 10, 25, ";", "W")
m.set(7, 19, "D"); m.set(10, 22, "D")
m.cells([(5, 20), (9, 24), (5, 24)], "=")
shack(15, 19, 22, 24)
m.set(15, 21, "D"); m.set(22, 22, "D")
m.cells([(16, 20), (21, 23), (18, 23)], "=")
m.rect(23, 22, 25, 22, ".")
# pump house
shack(32, 10, 42, 18, ":", "M")
m.set(32, 14, "D"); m.set(37, 18, "D")
m.cells([(34, 12), (35, 12), (39, 16), (40, 16)], "t")
m.cells([(41, 11), (33, 17)], "=")
# safehouse
shack(44, 3, 51, 8, ";", "W")
m.set(47, 8, "D")
m.cells([(45, 4), (50, 7)], "=")
m.set(50, 4, "d")
# cable shaft
shack(46, 23, 52, 28, ":", "M")
m.set(46, 25, "L")
m.cells([(51, 24), (47, 27)], "=")
# clutter on the roads
m.cells([(9, 10), (15, 12), (23, 10), (5, 28), (14, 26), (22, 28), (30, 8), (29, 18), (36, 20), (41, 22), (50, 20), (33, 28), (43, 17)], "=")
m.cells([(3, 12), (20, 27), (30, 24), (45, 10), (52, 22)], "q")

P = m.pt
P("start", 3, 27)
P("relay", 37, 10)
P("moth", 47, 6)
P("moth_npc", 49, 5)
P("shaft", 46, 25)
P("exit", 49, 26)
P("road_a", 12, 11)
P("bridge", 25, 11)
P("pump", 31, 14)
P("alley", 12, 22)
P("east", 30, 21)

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
    "par": 660.0,
    "kit": {"gun": True, "camo": True, "dive": True, "blind": True, "ammo": 6, "gel": 2},
    "start": "start", "start_dir": -90,
    "npcs": [{"at": "moth_npc", "look": "moth", "dir": 180, "id": "moth"}],
    "guards": [
        {"route": [[3, 11], [24, 11]], "pause": 2.0, "type": "seeker"},
        {"route": [[29, 21], [52, 21]], "pause": 2.0, "type": "seeker"},
        {"route": [[34, 14], [40, 13], [40, 16], [36, 16]], "pause": 1.4, "type": "seeker"},
        {"route": [[44, 10], [44, 19]], "pause": 2.4, "type": "seeker"},
        {"route": [[17, 6]], "dir": 90, "scan": [90, 180, 90, 0], "look": "dock"},
        {"route": [[4, 27], [24, 27]], "pause": 2.4, "look": "dock"},
        {"route": [[29, 11]], "dir": 180, "scan": [180, 140, 220], "look": "dock"},
        {"route": [[12, 18], [12, 24]], "pause": 2.0, "look": "dock"},
        {"route": [[29, 4], [29, 9]], "pause": 3.0, "look": "dock"},
    ],
    "drones": [
        {"route": [[26, 4], [27, 28]], "speed": 2.6, "loop": False},
        {"route": [[32, 4], [42, 4], [42, 8], [32, 8]], "speed": 2.2},
    ],
    "searchlights": [
        {"route": [[29, 24], [44, 27]], "speed": 2.2, "radius": 2.4},
        {"route": [[16, 14], [24, 13], [20, 18]], "speed": 2.0, "radius": 2.4, "loop": True},
    ],
    "civilians": [
        {"at": "tgt", "kind": "mark", "id": "relay", "look": "civ_elder", "dir": TGT_DIR, "objective": "relay"},
    ],
    "terminals": [
    ],
    "pickups": [
        {"at": [8, 5], "kind": "shard", "id": "7a"},
        {"at": [21, 20], "kind": "shard", "id": "7b"},
        {"at": [41, 17], "kind": "shard", "id": "7c"},
        {"at": [15, 8], "kind": "ammo"},
        {"at": [9, 20], "kind": "gel"},
        {"at": [33, 11], "kind": "ammo"},
        {"at": [45, 7], "kind": "gel"},
    ],
    "objectives": [
        {"id": "relay", "text": "No uplink. Ghost-hack Genzo, the fixer in the pump house", "at": "tgt_stand", "kind": "flag", "dive": "tgt"},
        {"id": "moth", "text": "Find Moth's safehouse in the north-east", "at": "moth", "kind": "reach", "r": 1.8},
        {"id": "exit", "text": "Take the cable shaft down to the Mirror Hall", "at": "exit", "kind": "exit"},
    ],
    "reinforce": {"at": [[3, 3], [52, 28]], "waves": 2, "type": "seeker"},
    "lights": [
        [[4, 27], "sodium", 7.0, 0.7], [[16, 27], "warm", 7.0, 0.5],
        [[6, 6], "warm", 6.0, 0.8], [[17, 6], "amber", 7.0, 0.8],
        [[7, 22], "warm", 6.0, 0.7], [[18, 21], "green", 6.0, 0.6],
        [[12, 11], "sodium", 8.0, 0.6], [[23, 11], "red", 5.0, 0.5],
        [[29, 11], "cool", 6.0, 0.5], [[29, 21], "sodium", 7.0, 0.6],
        [[37, 14], "teal", 9.0, 0.7],
        [[44, 15], "cool", 6.0, 0.4], [[47, 5], "warm", 7.0, 0.9],
        [[49, 25], "green", 6.0, 0.7], [[40, 21], "sodium", 7.0, 0.5],
    ],
    "props": [
        ["exit", "exit"],
        [[13, 9], "lamp"], [[4, 25], "lamp"], [[31, 22], "lamp"], [[42, 19], "lamp"],
        [[16, 9], "sign", "雀荘", "red"],
        [[8, 19], "sign", "修理", "amber"],
        [[38, 18], "sign", "揚水", "teal"],
        [[9, 9], "cable", [14, 9], 5.0],
        [[10, 25], "cable", [15, 24], 5.0],
        [[31, 9], "cable", [44, 8], 6.0],
        [[23, 28], "boat"],
    ],
    "events": [
        {"on": "start", "do": [["link", "s7_start"], ["hint", "water"]]},
        {"on": "near:road_a:5", "do": [["hint", "seekers"]]},
        {"on": "near:alley:4", "do": [["checkpoint"]]},
        {"on": "near:bridge:3", "do": [["checkpoint"]]},
        {"on": "near:pump:3", "do": [["checkpoint"]]},
        {"on": "obj:relay", "do": [["give", "dive"], ["give", "blind"], ["link", "s7_relay"], ["checkpoint"]]},
        {"on": "obj:moth", "do": [["link", "s7_moth"], ["unlock", "shaft"], ["checkpoint"], ["tense", 40.0],
                                  ["spawn", {"route": [[29, 4], [44, 10], [44, 20]], "loop": False, "type": "seeker"}],
                                  ["spawn", {"route": [[52, 21], [45, 21], [30, 27]], "loop": False, "type": "seeker"}],
                                  ["radio", "s7_run"]]},
    ],
}

m.emit(7, """
Stage 7 - LOW TIDE. The flooded wards under the seawall, disavowed and alone.
Introduces: seekers (camo does not fool them up close), loud standing water,
and a first half with no uplink: no dive until the relay is patched.
""", data)
