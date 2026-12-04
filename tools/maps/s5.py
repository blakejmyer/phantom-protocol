#!/usr/bin/env python3
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import Stage  # noqa: E402

m = Stage(83, 11)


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
car(24, 34, ".")           # 3 dining
m.cells([(26, 4), (27, 4), (30, 6), (31, 6), (33, 4)], "d")
m.cells([(24, 6), (34, 6)], "p")
gangway(35)
car(36, 48, ";", False)    # 4 flatbed
m.rect(40, 4, 43, 5, "C")
m.cells([(37, 4), (38, 6), (45, 4), (46, 6), (47, 6)], "x")
gangway(49)
m.set(35, 3, "#"); m.set(49, 3, "#")
car(50, 60, ",")           # 5 security
m.cells([(52, 4), (55, 6), (59, 4)], "=")
gangway(61, "L")
car(62, 73, ";", False)    # 6 flatbed (duel)
m.cells([(65, 5), (66, 5), (70, 5), (71, 5)], "C")
m.cells([(68, 4), (63, 6), (73, 4)], "x")
gangway(74, "L")
m.set(61, 3, "#"); m.set(74, 3, "#")
car(75, 80, ":")           # 7 lead car
m.cells([(80, 6), (76, 4)], "=")
m.rect(81, 3, 81, 6, "#")

P = m.pt
P("start", 3, 5)
P("lockterm", 55, 3)
P("d5", 61, 5)
P("d6", 74, 5)
P("duel", 63, 5)
P("arena", 68, 6)
P("ishi", 77, 5)
P("ishi_npc", 79, 4)
P("car2", 13, 5)
P("car3", 25, 5)
P("car4", 37, 5)
P("car5", 51, 5)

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
    "par": 420.0,
    "kit": {"gun": True, "camo": True, "dive": True, "blind": True, "ammo": 8, "gel": 2},
    "start": "start", "start_dir": 0,
    "npcs": [{"at": "ishi_npc", "look": "ishimine", "dir": 180, "id": "ishimine"}],
    "guards": [
        {"route": [[12, 5], [22, 5]], "pause": 2.6},
        {"route": [[20, 4]], "dir": 180, "scan": [180, 180, 90]},
        {"route": [[25, 5], [34, 5]], "pause": 2.2},
        {"route": [[32, 4]], "dir": 180, "scan": [180, 110, 180]},
        {"route": [[37, 5], [39, 6], [44, 6], [47, 4]], "loop": False, "pause": 1.6},
        {"route": [[58, 5]], "dir": 180, "scan": [180, 150, 210], "type": "heavy"},
    ],
    "cameras": [
        {"at": [29, 3], "dir": 90, "sweep": 55, "range": 7.0, "phase": 0.0},
        {"at": [6, 3], "dir": 90, "sweep": 40, "range": 5.0, "phase": 1.0, "group": "decoy"},
    ],
    "drones": [
        {"route": [[36, 4], [48, 4], [48, 6], [36, 6]], "speed": 2.6},
    ],
    "lasers": [
        {"from": [53, 4], "to": [53, 6], "on": 2.2, "off": 1.6, "phase": 0.0},
        {"from": [57, 4], "to": [57, 6], "on": 2.2, "off": 1.6, "phase": 1.9},
    ],
    "turrets": [
        {"at": [61, 4], "dir": 180, "sweep": 8, "range": 9.0, "phase": 0.0},
    ],
    "civilians": [
        {"at": "tgt", "kind": "mark", "id": "lock", "look": "civ_suit", "dir": TGT_DIR, "objective": "lock"},
    ],
    "terminals": [
    ],
    "pickups": [
        {"at": [10, 4], "kind": "shard", "id": "5a"},
        {"at": [2, 6], "kind": "ammo"},
        {"at": [34, 4], "kind": "gel"},
        {"at": [48, 5], "kind": "shard", "id": "5b"},
        {"at": [60, 6], "kind": "ammo"},
        {"at": [62, 4], "kind": "ammo"},
    ],
    "objectives": [
        {"id": "lock", "text": "Work forward to the security car and ghost-hack Chief Hida", "at": "tgt_stand", "kind": "flag", "dive": "tgt"},
        {"id": "kurobe", "text": "Kurobe holds the last flatbed. Put him down", "at": "arena", "kind": "flag"},
        {"id": "ishi", "text": "Reach Dr. Ishimine in the lead car", "at": "ishi", "kind": "reach", "r": 2.0},
    ],
    "lights": [
        [[4, 5], "amber", 6.0, 0.6, 2.4], [[9, 5], "amber", 5.0, 0.4, 2.4],
        [[15, 5], "white", 6.0, 0.6, 2.4], [[20, 5], "white", 6.0, 0.6, 2.4],
        [[27, 5], "warm", 6.0, 0.7, 2.4], [[32, 5], "warm", 6.0, 0.7, 2.4],
        [[42, 6], "cool", 7.0, 0.35, 2.6],
        [[52, 5], "red", 6.0, 0.5, 2.4], [[58, 5], "teal", 6.0, 0.55, 2.4],
        [[68, 5], "cool", 8.0, 0.4, 2.6],
        [[77, 5], "warm", 6.0, 0.8, 2.4],
    ],
    "props": [],
    "events": [
        {"on": "start", "do": [["radio", "s5_start"], ["timer", 480.0, "ARRIVAL"]]},
        {"on": "near:car2:2", "do": [["hint", "seats"], ["radio", "s5_car2"]]},
        {"on": "near:car3:2", "do": [["checkpoint"]]},
        {"on": "near:car4:2", "do": [["checkpoint"], ["radio", "s5_roof"]]},
        {"on": "near:car5:2", "do": [["checkpoint"], ["radio", "s5_sec"]]},
        {"on": "obj:lock", "do": [["unlock", "d5"], ["checkpoint"], ["radio", "s5_lock"]]},
        {"on": "near:duel:1.6", "do": [["link", "s5_kurobe"], ["lock", "d5"], ["music", "alert"],
                                      ["spawn", {"route": [[72, 5]], "dir": 180, "type": "boss", "look": "kurobe", "name": "KUROBE", "hp": 9}],
                                      ["hint", "boss"]]},
        {"on": "boss_down", "do": [["flag", "kurobe"], ["unlock", "d6"], ["music", "infil_e"], ["timer_stop"], ["radio", "s5_down"]]},
        {"on": "obj:ishi", "do": [["link", "s5_ishimine"], ["finish"]]},
    ],
}

m.emit(5, """
Stage 5 - HAYATE 07. A maglev at speed, seven cars, one direction: forward.
Introduces: tight single-aisle stealth, a countdown, the duel with Kurobe.
The cars are cut away on the camera side; open flatbeds break up the interiors.
""", data)
