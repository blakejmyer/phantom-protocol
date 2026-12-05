#!/usr/bin/env python3
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import Stage  # noqa: E402

m = Stage(37, 26)
m.rect(0, 0, 36, 25, "#")
# freight lift (start)
m.rect(2, 19, 4, 23, ",")
m.cells([(2, 19), (4, 23)], "=")
m.set(5, 21, "D")
# south corridor
m.rect(6, 21, 20, 22, ":")
m.cells([(9, 22), (16, 21)], "=")
m.set(21, 21, "D")
# ward one, glass onto the corridor
m.rect(7, 14, 15, 19, ".")
m.rect(7, 20, 15, 20, "G")
m.set(10, 20, "D")
m.cells([(9, 16), (9, 18), (12, 16), (12, 18), (15, 14)], "x")
m.set(10, 13, "D")
# hub corridor
m.rect(2, 10, 20, 12, ",")
m.cells([(7, 10), (12, 12), (17, 10)], "=")
m.set(21, 11, "D")
# side office: its vent goes around the registry door
m.rect(2, 4, 5, 8, ".")
m.cells([(2, 4), (3, 4)], "d")
m.set(4, 9, "D")
m.cells([(6, 6), (7, 6)], "^")
# registry
m.rect(8, 2, 17, 8, ";")
for x in (10, 12, 14, 16):
    m.rect(x, 4, x, 6, "S")
m.set(13, 9, "D")
# east corridor
m.rect(22, 11, 34, 13, ",")
m.cells([(24, 13), (29, 11), (33, 13)], "=")
# Ishimine's lab
m.rect(23, 2, 34, 9, ".")
m.cells([(24, 2), (26, 2), (31, 2), (33, 2)], "t")
m.cells([(27, 4), (28, 4), (29, 4), (30, 4)], "d")
m.rect(23, 7, 26, 7, "G")
m.rect(31, 7, 34, 7, "G")
m.set(28, 10, "L")
# pump hall
m.rect(22, 15, 33, 23, ",")
m.rect(25, 18, 26, 20, "t")
m.rect(30, 18, 31, 20, "t")
m.cells([(22, 15), (23, 15), (33, 19), (28, 22)], "=")
m.cells([(24, 22), (32, 16)], "%")
m.set(28, 14, "D")

P = m.pt
P("start", 3, 21)
P("registry", 15, 1)
P("ishidoor", 28, 10)
P("ishi", 28, 6)
P("ishi_npc", 28, 3)
P("exit", 32, 22)
P("ward", 10, 18)
P("hub", 10, 11)
P("reg_in", 13, 8)
P("east", 23, 12)
P("pump", 28, 16)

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
    "par": 420.0,
    "kit": {"gun": True, "camo": True, "dive": True, "blind": True, "ammo": 8, "gel": 1},
    "start": "start", "start_dir": 0,
    "npcs": [{"at": "ishi_npc", "look": "ishimine", "dir": 90, "id": "ishimine"}],
    "guards": [
        {"route": [[7, 21], [19, 22]], "pause": 2.0},
        {"route": [[8, 15], [14, 15], [14, 19], [8, 19]], "pause": 1.4},
        {"route": [[3, 11], [19, 11]], "pause": 2.0},
        {"route": [[9, 7], [17, 7]], "pause": 2.5},
        {"route": [[23, 12], [33, 12]], "pause": 2.0},
        {"route": [[23, 16], [32, 16], [32, 22], [23, 22]], "pause": 1.2},
    ],
    "cameras": [
        {"at": [1, 11], "dir": 0, "sweep": 22, "range": 11.0, "phase": 0.0},
        {"at": [21, 22], "dir": 180, "sweep": 20, "range": 10.0, "phase": 2.0},
    ],
    "turrets": [
        {"at": [11, 1], "dir": 90, "sweep": 50, "range": 8.0, "phase": 0.0},
        {"at": [35, 12], "dir": 180, "sweep": 16, "range": 11.0, "phase": 1.5},
    ],
    "lasers": [
        {"from": [26, 11], "to": [26, 13], "on": 2.4, "off": 1.6, "phase": 0.0},
        {"from": [31, 11], "to": [31, 13], "on": 2.4, "off": 1.6, "phase": 2.0},
    ],
    "civilians": [
        {"at": "tgt", "kind": "mark", "id": "registry", "look": "civ_coat", "dir": TGT_DIR, "sit": True, "objective": "registry"},
    ],
    "terminals": [
        {"at": [19, 9], "id": "power", "label": "WARD POWER", "hold": 1.6, "do": [["off", "turret", 50.0], ["off", "laser", 50.0], ["radio", "s4_power"]]},
    ],
    "pickups": [
        {"at": [3, 8], "kind": "shard", "id": "4a"},
        {"at": [2, 12], "kind": "gel"},
        {"at": [15, 19], "kind": "shard", "id": "4b"},
        {"at": [17, 2], "kind": "ammo"},
        {"at": [34, 9], "kind": "shard", "id": "4c"},
        {"at": [33, 15], "kind": "ammo"},
    ],
    "objectives": [
        {"id": "registry", "text": "Find the registrar, Dr. Sagawa, and ghost-hack him", "at": "tgt_stand", "kind": "flag", "dive": "tgt"},
        {"id": "ishi", "text": "Dr. Ishimine's laboratory is unlocked. Reach her", "at": "ishi", "kind": "reach", "r": 2.2},
        {"id": "exit", "text": "Leave through the pump hall service lift", "at": "exit", "kind": "exit"},
    ],
    "reinforce": {"at": [[3, 21], [4, 21]], "waves": 2},
    "lights": [
        [[3, 21], "cool", 6.0, 0.7],
        [[9, 21], "white", 7.0, 0.5], [[17, 22], "white", 7.0, 0.5],
        [[9, 17], "green", 8.0, 0.6], [[13, 17], "green", 8.0, 0.6],
        [[6, 11], "white", 8.0, 0.5], [[16, 11], "white", 8.0, 0.5],
        [[4, 6], "teal", 6.0, 0.6],
        [[13, 5], "blue", 9.0, 0.7],
        [[28, 12], "red", 9.0, 0.45],
        [[28, 4], "warm", 9.0, 0.85], [[24, 8], "cool", 6.0, 0.5], [[33, 8], "cool", 6.0, 0.5],
        [[24, 19], "teal", 8.0, 0.55], [[32, 19], "teal", 8.0, 0.55], [[28, 22], "sodium", 7.0, 0.6],
    ],
    "props": [
        ["exit", "exit"],
        [[8, 13], "sign", "第一病棟", "green"],
        [[14, 9], "sign", "記録", "blue"],
        [[29, 14], "sign", "排水", "amber"],
        [[2, 10], "pipe", [20, 10], 2.8],
        [[22, 13], "pipe", [34, 13], 2.8],
    ],
    "events": [
        {"on": "start", "do": [["radio", "s4_start"]]},
        {"on": "near:ward:5", "do": [["radio", "s4_ward"], ["hint", "vents"]]},
        {"on": "near:hub:5", "do": [["checkpoint"], ["hint", "turrets"]]},
        {"on": "near:reg_in:3", "do": [["radio", "s4_reg"]]},
        {"on": "obj:registry", "do": [["link", "s4_registry"], ["unlock", "ishidoor"], ["checkpoint"]]},
        {"on": "near:east:3", "do": [["radio", "s4_east"]]},
        {"on": "obj:ishi", "do": [["link", "s4_ishimine"], ["give", "blind"], ["hint", "blind"], ["checkpoint"],
                                  ["sfx", "cam_alarm"], ["strobe", [28, 12], "red"], ["strobe", [28, 19], "red"], ["tense", 45.0],
                                  ["spawn", {"route": [[3, 11], [19, 11], [23, 12]], "loop": False, "type": "heavy"}],
                                  ["spawn", {"route": [[7, 21], [19, 21], [23, 17]], "loop": False}],
                                  ["radio", "s4_run"]]},
    ],
}

m.emit(4, """
Stage 4 - DEEP WARD. A continuity clinic six floors under a hospital.
Introduces: sentry turrets, vent crawls, the blindspot routine (dive on people).
Story turn: Sena's own name is in the registry.
""", data)
