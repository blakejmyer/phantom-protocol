#!/usr/bin/env python3
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import Stage  # noqa: E402

m = Stage(71, 11)


def car(x0, x1, floor, roofed=True):
    m.rect(x0, 4, x1, 6, floor)
    if roofed:
        m.rect(x0 - 1, 3, x1 + 1, 3, "#")


def gangway(x, kind="D"):
    m.rect(x, 3, x, 6, "#")
    m.set(x, 5, kind)


m.rect(1, 3, 1, 6, "#")
car(2, 10, ",")            # 1 cargo
m.cells([(4, 4), (5, 4), (8, 6), (9, 6), (7, 4)], "=")
gangway(11)
car(12, 22, ":")           # 2 passenger
m.cells([(13, 4), (14, 4), (17, 4), (18, 4), (21, 4), (13, 6), (14, 6), (17, 6), (18, 6), (21, 6)], "s")
gangway(23)
car(24, 36, ";", False)    # 3 flatbed
m.rect(28, 4, 31, 5, "C")
m.cells([(25, 4), (26, 6), (33, 4), (34, 6), (35, 6)], "x")
gangway(37)
m.set(23, 3, "#"); m.set(37, 3, "#")
car(38, 48, ",")           # 4 security
m.cells([(40, 4), (43, 6), (47, 4)], "=")
gangway(49, "L")
car(50, 61, ";", False)    # 5 flatbed (duel)
m.cells([(53, 5), (54, 5), (58, 5), (59, 5)], "C")
m.cells([(56, 4), (51, 6), (61, 4)], "x")
gangway(62, "L")
m.set(49, 3, "#"); m.set(62, 3, "#")
car(63, 68, ":")           # 6 lead car
m.cells([(68, 6), (64, 4)], "=")
m.rect(69, 3, 69, 6, "#")

P = m.pt
P("start", 3, 5)
P("lockterm", 43, 3)
P("d5", 49, 5)
P("d6", 62, 5)
P("duel", 51, 5)
P("arena", 56, 6)
P("ishi", 65, 5)
P("ishi_npc", 67, 4)
P("car2", 13, 5)
P("car4", 25, 5)
P("car5", 39, 5)

TGT_DIR = m.target_spot("lockterm", "tgt", "tgt_stand")

data = {
    "target": {"id": "lock", "name": "Chief Hida", "role": "Train security chief. The coupling lock answers to him"},
    "id": 5,
    "code": "HAYATE 07",
    "place": "TOHOKU MAGLEV - SERVICE 07, NORTHBOUND",
    "time": "04:31",
    "theme": "train",
    "music": "infil_e",
    "ambience": {"train": 0.9, "rain": 0.3},
    "backdrop": "rails", "track_row": 5,
    "par": 360.0,
    "kit": {"gun": True, "camo": True, "dive": True, "blind": True, "ammo": 8, "gel": 2},
    "start": "start", "start_dir": 0,
    "npcs": [{"at": "ishi_npc", "look": "ishimine", "dir": 180, "id": "ishimine"}],
    "guards": [
        {"route": [[12, 5], [22, 5]], "pause": 2.6},
        {"route": [[20, 4]], "dir": 180, "scan": [180, 180, 90]},
        {"route": [[25, 5], [27, 6], [32, 6], [35, 4]], "loop": False, "pause": 1.6},
        {"route": [[46, 5]], "dir": 180, "scan": [180, 150, 210], "type": "heavy"},
    ],
    "cameras": [
        {"at": [17, 3], "dir": 90, "sweep": 55, "range": 7.0, "phase": 0.0},
        {"at": [6, 3], "dir": 90, "sweep": 40, "range": 5.0, "phase": 1.0, "group": "decoy"},
    ],
    "drones": [
        {"route": [[24, 4], [36, 4], [36, 6], [24, 6]], "speed": 2.6},
    ],
    "lasers": [
        {"from": [41, 4], "to": [41, 6], "on": 2.2, "off": 1.6, "phase": 0.0},
        {"from": [45, 4], "to": [45, 6], "on": 2.2, "off": 1.6, "phase": 1.9},
    ],
    "turrets": [
        {"at": [49, 4], "dir": 180, "sweep": 8, "range": 9.0, "phase": 0.0},
    ],
    "civilians": [
        {"at": "tgt", "kind": "mark", "id": "lock", "look": "civ_suit", "dir": TGT_DIR, "objective": "lock"},
    ],
    "terminals": [
    ],
    "pickups": [
        {"at": [10, 4], "kind": "shard", "id": "5a"},
        {"at": [2, 6], "kind": "ammo"},
        {"at": [22, 6], "kind": "gel"},
        {"at": [36, 5], "kind": "shard", "id": "5b"},
        {"at": [48, 6], "kind": "ammo"},
        {"at": [50, 4], "kind": "ammo"},
    ],
    "objectives": [
        {"id": "lock", "text": "Work forward to the security car and ghost-hack Chief Hida", "at": "tgt_stand", "kind": "flag", "dive": "tgt"},
        {"id": "kurobe", "text": "Kurobe holds the last flatbed. Put him down", "at": "arena", "kind": "flag"},
        {"id": "ishi", "text": "Reach Dr. Ishimine in the lead car", "at": "ishi", "kind": "reach", "r": 2.0},
    ],
    "lights": [
        [[4, 5], "amber", 6.0, 0.6, 2.4], [[9, 5], "amber", 5.0, 0.4, 2.4],
        [[15, 5], "white", 6.0, 0.6, 2.4], [[20, 5], "white", 6.0, 0.6, 2.4],
        [[30, 6], "cool", 7.0, 0.35, 2.6],
        [[40, 5], "red", 6.0, 0.5, 2.4], [[46, 5], "teal", 6.0, 0.55, 2.4],
        [[56, 5], "cool", 8.0, 0.4, 2.6],
        [[65, 5], "warm", 6.0, 0.8, 2.4],
    ],
    "props": [],
    "events": [
        {"on": "start", "do": [["radio", "s5_start"], ["timer", 480.0, "ARRIVAL"]]},
        {"on": "near:car2:2", "do": [["hint", "seats"], ["radio", "s5_car2"]]},
        {"on": "near:car4:2", "do": [["checkpoint"], ["radio", "s5_roof"]]},
        {"on": "near:car5:2", "do": [["checkpoint"], ["radio", "s5_sec"]]},
        {"on": "obj:lock", "do": [["unlock", "d5"], ["checkpoint"], ["radio", "s5_lock"]]},
        {"on": "near:duel:1.6", "do": [["link", "s5_kurobe"], ["lock", "d5"], ["music", "alert"],
                                      ["spawn", {"route": [[60, 5]], "dir": 180, "type": "boss", "look": "kurobe", "name": "KUROBE", "hp": 9}],
                                      ["hint", "boss"]]},
        {"on": "boss_down", "do": [["flag", "kurobe"], ["unlock", "d6"], ["music", "infil_e"], ["timer_stop"], ["radio", "s5_down"]]},
        {"on": "obj:ishi", "do": [["link", "s5_ishimine"], ["finish"]]},
    ],
}

m.emit(5, """
Stage 5 - HAYATE 07. A maglev at speed, six cars, one direction: forward.
Introduces: tight single-aisle stealth, a countdown, the duel with Kurobe.
The cars are cut away on the camera side; open flatbeds break up the interiors.
""", data)
