#!/usr/bin/env python3
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import Stage  # noqa: E402

m = Stage(38, 24)
m.rect(0, 0, 37, 23, "#")
# parking (start / exit)
m.rect(2, 16, 7, 21, ",")
m.cells([(3, 17), (4, 17), (3, 20), (4, 20)], "c")
m.set(7, 16, "q")
m.set(8, 19, "D")
# atrium
m.rect(9, 14, 28, 21, ".")
m.cells([(11, 15), (11, 20), (26, 15), (26, 20)], "p")
m.cells([(15, 18), (16, 18), (22, 18), (23, 18)], "s")
m.rect(18, 16, 21, 16, "d")
# west wing: offices
m.rect(2, 3, 10, 12, ":")
m.cells([(3, 4), (4, 4), (3, 8), (4, 8), (8, 5), (8, 9)], "d")
m.set(2, 12, "p")
m.set(10, 13, "L")
# east wing: records
m.rect(28, 3, 35, 12, ";")
for x in (31, 33):
    m.rect(x, 5, x, 9, "S")
m.cells([(28, 3), (35, 12)], "=")
m.set(28, 13, "L")
# secure corridor between the wings
m.rect(12, 10, 26, 12, ",")
m.set(11, 11, "D")
m.set(27, 11, "D")
m.set(19, 13, "D")
m.cells([(13, 12), (18, 10), (24, 12)], "=")
m.set(14, 13, "^")
# vault
m.rect(14, 3, 24, 8, ";")
m.cells([(15, 5), (23, 5)], "S")
m.cells([(18, 6), (20, 6)], "t")
m.set(19, 9, "L")

P = m.pt
P("start", 3, 19)
P("exit", 3, 18)
P("term_w", 8, 2)
P("term_e", 30, 2)
P("root", 19, 2)
P("vault", 19, 9)
P("shut_w", 10, 13)
P("shut_e", 28, 13)
P("shut_c", 19, 13)
P("atrium", 10, 19)
P("mid", 19, 17)
P("corr", 19, 11)
P("vent", 14, 12)
P("wing_w", 10, 12)
P("wing_e", 28, 12)

TGT_DIR = m.target_spot("root", "tgt", "tgt_stand")

data = {
    "dropoff": {"at": [6, 18], "dir": 0},
    "target": {"id": "root", "name": "Secretary Arakaki", "role": "Cabinet signals secretary. He carries the root token"},
    "id": 6,
    "code": "KASUMI ANNEX",
    "place": "CABINET SIGNALS ANNEX - KASUMIGASEKI",
    "time": "22:05",
    "theme": "ministry",
    "music": "infil_b",
    "ambience": {"room": 0.6, "city": 0.2},
    "par": 480.0,
    "kit": {"gun": True, "camo": True, "dive": True, "blind": True, "ammo": 8, "gel": 2},
    "start": "start", "start_dir": 0,
    "guards": [
        {"route": [[10, 15], [27, 15]], "pause": 2.0},
        {"route": [[13, 17], [25, 17], [25, 20], [13, 20]], "pause": 1.2},
        {"route": [[5, 6], [5, 11], [9, 11], [9, 5]], "loop": False, "pause": 1.6},
        {"route": [[29, 4], [29, 11], [35, 10], [35, 4]], "pause": 1.4},
        {"route": [[32, 11]], "dir": -90, "scan": [-90, 180, -90, 0], "type": "heavy"},
        {"route": [[13, 11], [25, 11]], "pause": 2.2},
    ],
    "cameras": [
        {"at": [8, 15], "dir": 0, "sweep": 35, "range": 10.0, "phase": 0.0},
        {"at": [19, 22], "dir": -90, "sweep": 50, "range": 8.0, "phase": 1.0},
        {"at": [1, 8], "dir": 0, "sweep": 40, "range": 7.0, "phase": 0.5},
    ],
    "drones": [
        {"route": [[10, 16], [27, 16], [27, 19], [10, 19]], "speed": 2.2},
    ],
    "lasers": [
        {"from": [16, 10], "to": [16, 12], "on": 2.4, "off": 1.5, "phase": 0.0},
        {"from": [22, 10], "to": [22, 12], "on": 2.4, "off": 1.5, "phase": 2.0},
    ],
    "turrets": [
        {"at": [15, 2], "dir": 90, "sweep": 45, "range": 8.0, "phase": 0.0},
    ],
    "civilians": [
        {"at": "tgt", "kind": "mark", "id": "root", "look": "ceo", "dir": TGT_DIR, "sit": True, "objective": "root"},
    ],
    "terminals": [
        {"at": "term_w", "id": "aw", "label": "CLEARANCE: OFFICE OF RECORD", "hold": 2.4,
         "do": [["flag", "aw"], ["checkpoint"], ["if", "ae", [["flag", "auth"]]]]},
        {"at": "term_e", "id": "ae", "label": "CLEARANCE: ARCHIVE", "hold": 2.4,
         "do": [["flag", "ae"], ["checkpoint"], ["if", "aw", [["flag", "auth"]]]]},
    ],
    "pickups": [
        {"at": [10, 3], "kind": "key", "id": "pass", "label": "STAFF PASS", "do": [["unlock", "shut_e"], ["radio", "s6_pass"]]},
        {"at": [2, 11], "kind": "shard", "id": "6a"},
        {"at": [35, 3], "kind": "shard", "id": "6b"},
        {"at": [24, 3], "kind": "shard", "id": "6c"},
        {"at": [34, 12], "kind": "ammo"},
        {"at": [7, 21], "kind": "gel"},
        {"at": [26, 12], "kind": "ammo"},
    ],
    "objectives": [
        {"id": "auth", "text": "Register clearance at both wing terminals, west and east", "at": "term_w", "kind": "flag", "terms": ["aw", "ae"]},
        {"id": "root", "text": "The vault is open. Ghost-hack Secretary Arakaki", "at": "tgt_stand", "kind": "flag", "dive": "tgt"},
        {"id": "exit", "text": "Get back to the car park before the annex seals", "at": "exit", "kind": "exit"},
    ],
    "reinforce": {"at": [[3, 18], [6, 19]], "waves": 2},
    "lights": [
        [[4, 18], "sodium", 8.0, 0.6], [[6, 20], "cool", 6.0, 0.4],
        [[12, 17], "warm", 10.0, 0.6], [[19, 18], "warm", 11.0, 0.7], [[26, 17], "warm", 10.0, 0.6],
        [[15, 21], "cool", 7.0, 0.4], [[23, 21], "cool", 7.0, 0.4],
        [[4, 5], "warm", 8.0, 0.6], [[8, 10], "warm", 8.0, 0.6],
        [[32, 4], "blue", 8.0, 0.6], [[32, 11], "blue", 8.0, 0.6],
        [[14, 11], "white", 7.0, 0.5], [[24, 11], "white", 7.0, 0.5], [[19, 11], "red", 5.0, 0.5],
        [[19, 5], "teal", 10.0, 0.8],
    ],
    "props": [
        ["exit", "exit"],
        [[20, 13], "sign", "保全区画", "red"],
        [[9, 13], "sign", "記録課", "amber"],
        [[29, 13], "sign", "文書庫", "amber"],
        [[8, 17], "sign", "駐車場", "green"],
    ],
    "events": [
        {"on": "start", "do": [["link", "s6_start"], ["unlock", "shut_w"]]},
        {"on": "near:atrium:3", "do": [["radio", "s6_atrium"]]},
        {"on": "near:mid:6", "do": [["checkpoint"]]},
        {"on": "flag:aw", "do": [["radio", "s6_first"]]},
        {"on": "flag:ae", "do": [["radio", "s6_second"]]},
        {"on": "flag:auth", "do": [["unlock", "vault"], ["link", "s6_false"], ["checkpoint"]]},
        {"on": "near:corr:3", "do": [["hint", "false"]]},
        {"on": "obj:root", "do": [["link", "s6_root"], ["lock", "shut_w"], ["lock", "shut_e"], ["lock", "shut_c"],
                                  ["sfx", "cam_alarm"], ["strobe", [19, 11], "red"], ["strobe", [19, 17], "red"], ["strobe", [5, 18], "red"],
                                  ["timer", 110.0, "SEAL"], ["tense", 60.0], ["music", "sweep"],
                                  ["spawn", {"route": [[9, 20], [15, 17], [18, 14]], "loop": False}],
                                  ["spawn", {"route": [[28, 20], [23, 17], [20, 14]], "loop": False, "type": "heavy"}],
                                  ["radio", "s6_run"]]},
        {"on": "near:vent:2.5", "do": [["radio", "s6_vent"]]},
    ],
}

m.emit(6, """
Stage 6 - KASUMI ANNEX. A government signals annex: marble, cameras, protocol.
Two clearances in either order open the vault; then the building seals and
the only way out is a floor vent and a run back through the atrium.
Story turn: the Director's voice on the link is not the Director.
""", data)
