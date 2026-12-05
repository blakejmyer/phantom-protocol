#!/usr/bin/env python3
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import Stage  # noqa: E402

m = Stage(52, 31)
m.rect(0, 0, 51, 30, "#")
# parking (start / exit)
m.rect(2, 24, 10, 29, ",")
m.cells([(4, 25), (5, 25), (7, 28), (8, 28), (4, 28), (5, 28)], "c")
m.set(10, 24, "q")
m.set(11, 26, "D")
# atrium
m.rect(12, 18, 39, 28, ".")
m.cells([(15, 20), (15, 26), (36, 20), (36, 26), (25, 25), (26, 25)], "p")
m.cells([(20, 23), (21, 23), (30, 23), (31, 23), (18, 27), (33, 27)], "s")
m.rect(24, 20, 27, 20, "d")
# passages up to the wings
m.rect(13, 15, 13, 17, ".")
m.set(13, 15, "L")
m.rect(38, 15, 38, 17, ".")
m.set(38, 15, "L")
# west wing: offices
m.rect(2, 4, 14, 14, ":")
m.rect(8, 4, 8, 10, "#")
m.set(8, 7, "D")
m.cells([(3, 5), (4, 5), (3, 9), (4, 9), (10, 5), (11, 5), (11, 9), (12, 9), (5, 13), (6, 13)], "d")
m.cells([(2, 14), (14, 4)], "p")
# east wing: records
m.rect(37, 4, 49, 14, ";")
for x in (40, 43, 46):
    m.rect(x, 6, x, 11, "S")
m.cells([(37, 4), (49, 14), (48, 13)], "=")
# secure corridor
m.rect(16, 14, 35, 16, ",")
m.set(15, 14, "D")
m.set(36, 14, "D")
m.set(25, 17, "D")
m.cells([(18, 16), (32, 14), (24, 14), (27, 16)], "=")
m.set(17, 17, "^")
# vault
m.rect(20, 5, 30, 12, ";")
m.cells([(22, 7), (28, 7), (22, 10), (28, 10)], "S")
m.cells([(24, 8), (26, 8)], "t")
m.set(25, 13, "L")

P = m.pt
P("start", 3, 27)
P("exit", 3, 26)
P("term_w", 5, 3)
P("term_e", 47, 3)
P("root", 25, 4)
P("vault", 25, 13)
P("shut_w", 13, 15)
P("shut_e", 38, 15)
P("shut_c", 25, 17)
P("atrium", 14, 26)
P("mid", 25, 22)
P("corr", 25, 15)
P("vent", 17, 16)
P("wing_w", 13, 14)
P("wing_e", 38, 14)

TGT_DIR = m.target_spot("root", "tgt", "tgt_stand")

data = {
    "dropoff": {"at": [6, 26], "dir": 0},
    "target": {"id": "root", "name": "Secretary Arakaki", "role": "Cabinet signals secretary. He carries the root token"},
    "id": 6,
    "code": "KASUMI ANNEX",
    "place": "CABINET SIGNALS ANNEX - KASUMIGASEKI",
    "time": "22:05",
    "theme": "ministry",
    "music": "infil_b",
    "ambience": {"room": 0.6, "city": 0.2},
    "par": 660.0,
    "kit": {"gun": True, "camo": True, "dive": True, "blind": True, "ammo": 8, "gel": 2},
    "start": "start", "start_dir": 0,
    "guards": [
        {"route": [[13, 19], [38, 19]], "pause": 2.0},
        {"route": [[38, 27], [13, 27]], "pause": 2.0},
        {"route": [[25, 21]], "dir": 90, "scan": [90, 30, 150]},
        {"route": [[18, 22], [33, 22], [33, 25], [18, 25]], "pause": 1.2},
        {"route": [[5, 7], [5, 12], [12, 12], [12, 6]], "loop": False, "pause": 1.6},
        {"route": [[3, 6]], "dir": 0, "scan": [0, 90, 0, -60]},
        {"route": [[38, 5], [38, 13], [48, 12], [48, 5]], "pause": 1.4},
        {"route": [[44, 13]], "dir": -90, "scan": [-90, 180, -90, 0], "type": "heavy"},
        {"route": [[17, 15], [34, 15]], "pause": 2.2},
    ],
    "cameras": [
        {"at": [11, 19], "dir": 0, "sweep": 35, "range": 10.0, "phase": 0.0},
        {"at": [40, 27], "dir": 180, "sweep": 35, "range": 10.0, "phase": 2.0},
        {"at": [25, 29], "dir": -90, "sweep": 50, "range": 8.0, "phase": 1.0},
        {"at": [15, 15], "dir": 0, "sweep": 18, "range": 10.0, "phase": 3.0},
        {"at": [1, 10], "dir": 0, "sweep": 40, "range": 7.0, "phase": 0.5},
        {"at": [50, 9], "dir": 180, "sweep": 30, "range": 6.0, "phase": 1.5},
    ],
    "drones": [
        {"route": [[14, 21], [37, 21], [37, 24], [14, 24]], "speed": 2.2},
    ],
    "lasers": [
        {"from": [21, 14], "to": [21, 16], "on": 2.4, "off": 1.5, "phase": 0.0},
        {"from": [29, 14], "to": [29, 16], "on": 2.4, "off": 1.5, "phase": 2.0},
    ],
    "turrets": [
        {"at": [22, 4], "dir": 90, "sweep": 45, "range": 8.0, "phase": 0.0},
        {"at": [28, 4], "dir": 90, "sweep": 45, "range": 8.0, "phase": 3.0},
    ],
    "civilians": [
        {"at": "tgt", "kind": "mark", "id": "root", "look": "ceo", "dir": TGT_DIR, "objective": "root"},
    ],
    "terminals": [
        {"at": "term_w", "id": "aw", "label": "CLEARANCE: OFFICE OF RECORD", "hold": 2.4,
         "do": [["flag", "aw"], ["checkpoint"], ["if", "ae", [["flag", "auth"]]]]},
        {"at": "term_e", "id": "ae", "label": "CLEARANCE: ARCHIVE", "hold": 2.4,
         "do": [["flag", "ae"], ["checkpoint"], ["if", "aw", [["flag", "auth"]]]]},
    ],
    "pickups": [
        {"at": [12, 5], "kind": "key", "id": "pass", "label": "STAFF PASS", "do": [["unlock", "shut_e"], ["radio", "s6_pass"]]},
        {"at": [2, 13], "kind": "shard", "id": "6a"},
        {"at": [49, 4], "kind": "shard", "id": "6b"},
        {"at": [30, 5], "kind": "shard", "id": "6c"},
        {"at": [47, 13], "kind": "ammo"},
        {"at": [9, 29], "kind": "gel"},
        {"at": [34, 16], "kind": "ammo"},
    ],
    "objectives": [
        {"id": "auth", "text": "Register clearance at both wing terminals, west and east", "at": "term_w", "kind": "flag", "terms": ["aw", "ae"]},
        {"id": "root", "text": "The vault is open. Ghost-hack Secretary Arakaki", "at": "tgt_stand", "kind": "flag", "dive": "tgt"},
        {"id": "exit", "text": "Get back to the car park before the annex seals", "at": "exit", "kind": "exit"},
    ],
    "reinforce": {"at": [[3, 25], [9, 26]], "waves": 2},
    "lights": [
        [[4, 26], "sodium", 8.0, 0.6], [[8, 27], "cool", 6.0, 0.4],
        [[16, 22], "warm", 10.0, 0.6], [[25, 23], "warm", 11.0, 0.7], [[35, 22], "warm", 10.0, 0.6],
        [[20, 27], "cool", 7.0, 0.4], [[31, 27], "cool", 7.0, 0.4],
        [[5, 7], "warm", 8.0, 0.6], [[11, 11], "warm", 8.0, 0.6],
        [[43, 5], "blue", 8.0, 0.6], [[43, 13], "blue", 8.0, 0.6],
        [[20, 15], "white", 7.0, 0.5], [[31, 15], "white", 7.0, 0.5], [[25, 15], "red", 5.0, 0.5],
        [[25, 8], "teal", 10.0, 0.8],
    ],
    "props": [
        ["exit", "exit"],
        [[26, 17], "sign", "保全区画", "red"],
        [[12, 17], "sign", "記録課", "amber"],
        [[39, 17], "sign", "文書庫", "amber"],
        [[10, 23], "sign", "駐車場", "green"],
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
                                  ["sfx", "cam_alarm"], ["strobe", [25, 15], "red"], ["strobe", [25, 22], "red"], ["strobe", [6, 26], "red"],
                                  ["timer", 150.0, "SEAL"], ["tense", 60.0], ["music", "sweep"],
                                  ["spawn", {"route": [[12, 26], [20, 20], [24, 18]], "loop": False}],
                                  ["spawn", {"route": [[39, 26], [30, 20], [26, 18]], "loop": False, "type": "heavy"}],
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
