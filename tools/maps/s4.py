#!/usr/bin/env python3
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import Stage  # noqa: E402

m = Stage(48, 30)
m.rect(0, 0, 47, 29, "#")
# freight lift (start)
m.rect(2, 23, 6, 27, ",")
m.cells([(2, 23), (6, 27)], "=")
m.set(7, 25, "D")
# south corridor
m.rect(8, 24, 29, 25, ":")
m.cells([(12, 25), (22, 24)], "=")
m.set(30, 24, "D")
# ward one, glass onto the corridor
m.rect(9, 16, 20, 22, ".")
m.rect(9, 23, 20, 23, "G")
m.set(14, 23, "D")
m.cells([(10, 18), (10, 20), (13, 18), (13, 20), (16, 18), (16, 20), (19, 17), (19, 21)], "x")
m.set(14, 15, "D")
m.cells([(21, 19), (22, 19)], "^")
# storage
m.rect(23, 17, 27, 21, ":")
m.cells([(23, 17), (24, 17), (27, 21), (26, 19)], "=")
m.set(25, 16, "D")
# hub corridor
m.rect(8, 12, 30, 14, ",")
m.cells([(12, 12), (18, 14), (26, 12)], "=")
m.set(31, 13, "D")
# lab A
m.rect(2, 3, 12, 10, ".")
m.cells([(3, 3), (5, 3), (7, 3), (9, 3)], "t")
m.cells([(4, 7), (5, 7), (8, 7), (9, 7)], "d")
m.set(10, 11, "D")
m.cells([(13, 7), (14, 7)], "^")
# registry
m.rect(15, 3, 24, 10, ";")
for x in (17, 19, 21, 23):
    m.rect(x, 5, x, 7, "S")
m.set(20, 11, "D")
# east corridor
m.rect(32, 13, 44, 15, ",")
m.cells([(34, 15), (39, 13), (42, 15)], "=")
# Ishimine's lab
m.rect(33, 3, 44, 11, ".")
m.cells([(34, 3), (36, 3), (42, 3), (44, 3)], "t")
m.cells([(37, 5), (38, 5), (39, 5), (40, 5)], "d")
m.rect(33, 8, 36, 8, "G")
m.rect(41, 8, 44, 8, "G")
m.set(38, 12, "L")
# pump hall
m.rect(31, 17, 44, 27, ",")
m.rect(34, 20, 35, 23, "t")
m.rect(39, 20, 40, 23, "t")
m.cells([(31, 17), (32, 17), (44, 21), (37, 26), (31, 27)], "=")
m.cells([(33, 25), (42, 18), (37, 19)], "%")
m.set(38, 16, "D")

P = m.pt
P("start", 4, 25)
P("registry", 20, 2)
P("ishidoor", 38, 12)
P("ishi", 38, 7)
P("ishi_npc", 38, 4)
P("exit", 43, 26)
P("ward", 14, 21)
P("hub", 14, 13)
P("reg_in", 20, 9)
P("east", 33, 14)
P("pump", 38, 18)

TGT_DIR = m.target_spot("registry", "tgt", "tgt_stand")

data = {
    "target": {"id": "registry", "name": "Dr. Sagawa", "role": "Registrar of the continuity clinic"},
    "id": 4,
    "code": "DEEP WARD",
    "place": "SHIROGANE CONTINUITY CLINIC - SUBLEVEL 6",
    "time": "01:07",
    "theme": "lab",
    "music": "infil_d",
    "ambience": {"room": 0.8, "drip": 0.4},
    "par": 600.0,
    "kit": {"gun": True, "camo": True, "dive": True, "blind": True, "ammo": 8, "gel": 1},
    "start": "start", "start_dir": 0,
    "npcs": [{"at": "ishi_npc", "look": "ishimine", "dir": 90, "id": "ishimine"}],
    "guards": [
        {"route": [[9, 24], [28, 25]], "pause": 2.0},
        {"route": [[11, 17], [18, 17], [18, 22], [11, 22]], "pause": 1.4},
        {"route": [[9, 13], [29, 13]], "pause": 2.0},
        {"route": [[6, 5]], "dir": 90, "scan": [90, 20, 160]},
        {"route": [[16, 9], [24, 9]], "pause": 2.5},
        {"route": [[33, 14], [43, 14]], "pause": 2.0},
        {"route": [[32, 19], [43, 19], [43, 25], [32, 25]], "pause": 1.2},
        {"route": [[25, 19]], "dir": -90, "scan": [-90, 180, -90, 0]},
    ],
    "cameras": [
        {"at": [7, 13], "dir": 0, "sweep": 22, "range": 11.0, "phase": 0.0},
        {"at": [30, 25], "dir": 180, "sweep": 20, "range": 10.0, "phase": 2.0},
        {"at": [1, 6], "dir": 0, "sweep": 40, "range": 8.0, "phase": 1.0},
    ],
    "turrets": [
        {"at": [18, 2], "dir": 90, "sweep": 50, "range": 8.0, "phase": 0.0},
        {"at": [45, 14], "dir": 180, "sweep": 16, "range": 11.0, "phase": 1.5},
        {"at": [37, 28], "dir": -90, "sweep": 55, "range": 8.5, "phase": 3.0},
    ],
    "lasers": [
        {"from": [36, 13], "to": [36, 15], "on": 2.4, "off": 1.6, "phase": 0.0},
        {"from": [41, 13], "to": [41, 15], "on": 2.4, "off": 1.6, "phase": 2.0},
    ],
    "civilians": [
        {"at": "tgt", "kind": "mark", "id": "registry", "look": "civ_coat", "dir": TGT_DIR, "objective": "registry"},
    ],
    "terminals": [
        {"at": [27, 16], "id": "power", "label": "WARD POWER", "hold": 1.6, "do": [["off", "turret", 50.0], ["off", "laser", 50.0], ["radio", "s4_power"]]},
    ],
    "pickups": [
        {"at": [3, 10], "kind": "shard", "id": "4a"},
        {"at": [27, 17], "kind": "gel"},
        {"at": [23, 21], "kind": "shard", "id": "4b"},
        {"at": [24, 3], "kind": "ammo"},
        {"at": [44, 11], "kind": "shard", "id": "4c"},
        {"at": [44, 17], "kind": "ammo"},
    ],
    "objectives": [
        {"id": "registry", "text": "Find the registrar, Dr. Sagawa, and ghost-hack him", "at": "tgt_stand", "kind": "flag", "dive": "tgt"},
        {"id": "ishi", "text": "Dr. Ishimine's laboratory is unlocked. Reach her", "at": "ishi", "kind": "reach", "r": 2.2},
        {"id": "exit", "text": "Leave through the pump hall service lift", "at": "exit", "kind": "exit"},
    ],
    "reinforce": {"at": [[3, 25], [5, 25]], "waves": 2},
    "lights": [
        [[4, 25], "cool", 6.0, 0.7],
        [[13, 24], "white", 7.0, 0.5], [[24, 25], "white", 7.0, 0.5],
        [[12, 19], "green", 8.0, 0.6], [[18, 19], "green", 8.0, 0.6],
        [[25, 19], "amber", 6.0, 0.6],
        [[12, 13], "white", 8.0, 0.5], [[24, 13], "white", 8.0, 0.5],
        [[6, 6], "teal", 9.0, 0.7], [[10, 9], "cool", 6.0, 0.5],
        [[20, 6], "blue", 9.0, 0.7],
        [[38, 14], "red", 9.0, 0.45],
        [[38, 5], "warm", 9.0, 0.85], [[34, 10], "cool", 6.0, 0.5], [[43, 10], "cool", 6.0, 0.5],
        [[33, 22], "teal", 8.0, 0.55], [[42, 22], "teal", 8.0, 0.55], [[38, 26], "sodium", 7.0, 0.6],
    ],
    "props": [
        ["exit", "exit"],
        [[11, 15], "sign", "第一病棟", "green"],
        [[21, 11], "sign", "記録", "blue"],
        [[39, 16], "sign", "排水", "amber"],
        [[8, 12], "pipe", [30, 12], 2.8],
        [[32, 15], "pipe", [44, 15], 2.8],
    ],
    "events": [
        {"on": "start", "do": [["radio", "s4_start"]]},
        {"on": "near:ward:5", "do": [["radio", "s4_ward"], ["hint", "vents"]]},
        {"on": "near:hub:5", "do": [["checkpoint"], ["hint", "turrets"]]},
        {"on": "near:reg_in:3", "do": [["radio", "s4_reg"]]},
        {"on": "obj:registry", "do": [["link", "s4_registry"], ["unlock", "ishidoor"], ["checkpoint"]]},
        {"on": "near:east:3", "do": [["radio", "s4_east"]]},
        {"on": "obj:ishi", "do": [["link", "s4_ishimine"], ["give", "blind"], ["hint", "blind"], ["checkpoint"],
                                  ["sfx", "cam_alarm"], ["strobe", [38, 14], "red"], ["strobe", [38, 22], "red"], ["tense", 45.0],
                                  ["spawn", {"route": [[9, 13], [29, 13], [33, 14]], "loop": False, "type": "heavy"}],
                                  ["spawn", {"route": [[10, 24], [29, 24], [33, 19]], "loop": False}],
                                  ["radio", "s4_run"]]},
    ],
}

m.emit(4, """
Stage 4 - DEEP WARD. A continuity clinic six floors under a hospital.
Introduces: sentry turrets, vent crawls, the blindspot routine (dive on people).
Story turn: Sena's own name is in the registry.
""", data)
