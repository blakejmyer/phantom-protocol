#!/usr/bin/env python3
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import Stage  # noqa: E402

m = Stage(46, 28)
m.rect(0, 0, 45, 27, "#")
m.frame(0, 0, 45, 27, "W")

# maintenance bay (start)
m.rect(1, 21, 6, 26, ";")
m.cells([(1, 21), (2, 21), (6, 26)], "=")
m.set(7, 24, "D")
# service corridor
m.rect(8, 24, 30, 25, ";")
m.cells([(13, 24), (20, 25), (26, 24)], "=")
m.set(16, 23, "^")
# copy room
m.rect(14, 21, 18, 22, ".")
m.cells([(14, 21), (18, 21)], "=")
m.set(16, 20, "D")
# elevator lobby
m.rect(31, 21, 38, 26, ":")
m.cells([(34, 24), (35, 24)], "d")
m.cells([(32, 22), (37, 22)], "p")
m.cells([(31, 26), (32, 26)], "s")
m.set(34, 20, "D")
# open-plan office
m.rect(2, 9, 22, 19, ".")
for y in (11, 12, 15, 16):
    for (a, b) in ((4, 7), (10, 13), (16, 19)):
        m.rect(a, y, b, y, "d")
m.cells([(2, 19), (22, 9)], "p")
m.set(23, 14, "D")
# security office
m.rect(2, 3, 7, 7, ",")
m.cells([(6, 5), (6, 6)], "d")
m.set(5, 8, "D")
# server archive
m.rect(9, 3, 22, 7, ";")
for x in (11, 14, 17, 20):
    m.rect(x, 4, x, 6, "S")
m.set(23, 5, "D")
# main hall
m.rect(24, 3, 27, 19, ":")
m.cells([(24, 9), (24, 10), (27, 15), (27, 16)], "s")
m.cells([(24, 3), (27, 3)], "p")
# gallery
m.rect(28, 17, 43, 19, ":")
m.cells([(31, 17), (38, 19)], "p")
m.cells([(41, 17), (42, 17)], "s")
# executive wing
m.rect(29, 3, 36, 15, ".")
m.frame(31, 9, 35, 13, "G")
m.rect(32, 10, 34, 12, ":")
m.set(33, 11, "d")
m.set(33, 13, "D")
m.cells([(32, 4), (33, 4)], "d")
m.set(36, 3, "p")
m.set(28, 6, "L")
m.set(28, 12, "D")
m.set(33, 16, "^")
# CEO office
m.rect(38, 3, 43, 8, ",")
m.cells([(40, 5), (41, 5)], "d")
m.cells([(38, 8), (43, 8)], "p")
m.set(37, 6, "D")
# roof access
m.rect(38, 11, 43, 15, ";")
m.cells([(38, 11), (39, 11), (43, 15)], "=")
m.set(37, 13, "L")

P = m.pt
P("start", 3, 25)
P("locker", 5, 22)
P("bay_door", 9, 24)
P("office_in", 16, 18)
P("sec_term", 4, 2)
P("arc_term", 15, 2)
P("ledger", 41, 2)
P("execdoor", 28, 6)
P("roofdoor", 37, 13)
P("exec_in", 30, 6)
P("exit", 42, 13)
P("hall_mid", 25, 12)
P("lobby", 34, 22)
P("ceo_in", 38, 6)

TGT_DIR = m.target_spot("ledger", "tgt", "tgt_stand")

data = {
    "target": {"id": "ledger", "name": "Reika Tsukuda", "role": "Vice-president, records. The ledger keys live in her head"},
    "id": 2,
    "code": "GLASS SILENCE",
    "place": "SHIROGANE TOWER - LEVEL 61",
    "time": "23:40",
    "theme": "tower",
    "music": "infil_b",
    "ambience": {"room": 0.7, "city": 0.15},
    "par": 540.0,
    "kit": {"gun": True, "camo": True, "dive": True, "blind": True, "ammo": 6, "gel": 1},
    "start": "start", "start_dir": 0,
    "guards": [
        {"route": [[9, 24], [29, 25]], "pause": 2.0},
        {"route": [[35, 23]], "dir": 180, "scan": [180, 120, 240]},
        {"route": [[3, 10], [21, 10], [21, 14], [3, 14]], "pause": 1.0},
        {"route": [[21, 18], [3, 18]], "pause": 2.2},
        {"route": [[4, 5]], "dir": 90, "scan": [90, 0, 90, 180]},
        {"route": [[25, 4], [26, 18]], "pause": 1.8},
        {"route": [[29, 18], [42, 18]], "pause": 2.0},
        {"route": [[34, 6], [29, 6], [29, 15], [35, 15]], "loop": False, "pause": 1.5},
        {"route": [[35, 4]], "dir": 180, "scan": [180, 90, 180, 135]},
    ],
    "cameras": [
        {"at": [1, 14], "dir": 0, "sweep": 45, "range": 9.0, "phase": 0.0},
        {"at": [25, 2], "dir": 90, "sweep": 28, "range": 10.0, "phase": 2.0},
        {"at": [39, 23], "dir": 180, "sweep": 40, "range": 8.0, "phase": 1.0},
        {"at": [44, 5], "dir": 180, "sweep": 35, "range": 7.0, "phase": 3.0},
    ],
    "lasers": [
        {"from": [29, 10], "to": [30, 10], "on": 2.2, "off": 1.7, "phase": 0.0},
        {"from": [29, 14], "to": [30, 14], "on": 2.2, "off": 1.7, "phase": 1.9},
        {"from": [18, 3], "to": [18, 7], "on": 2.0, "off": 1.5, "phase": 0.0},
        {"from": [12, 3], "to": [12, 7], "on": 2.0, "off": 1.5, "phase": 1.2},
    ],
    "civilians": [
        {"at": "tgt", "kind": "mark", "id": "ledger", "look": "civ_office", "dir": TGT_DIR, "objective": "ledger"},
    ],
    "terminals": [
        {"at": "sec_term", "id": "sec", "label": "CAMERA GRID", "hold": 1.6, "do": [["off", "cam", 60.0], ["radio", "s2_cams"]]},
        {"at": "arc_term", "id": "arc", "label": "BEAM CONTROL", "hold": 1.6, "do": [["off", "laser", 75.0], ["radio", "s2_beams"]]},
    ],
    "pickups": [
        {"at": "locker", "kind": "item", "id": "camo", "label": "REFRACTIVE WEAVE ACQUIRED", "objective": "camo"},
        {"at": [3, 4], "kind": "key", "id": "key", "label": "EXECUTIVE KEYCARD", "do": [["unlock", "execdoor"], ["radio", "s2_key"]]},
        {"at": [10, 5], "kind": "shard", "id": "2a"},
        {"at": [32, 12], "kind": "shard", "id": "2b"},
        {"at": [21, 7], "kind": "ammo"},
        {"at": [38, 26], "kind": "gel"},
        {"at": [43, 3], "kind": "shard", "id": "2c"},
    ],
    "objectives": [
        {"id": "camo", "text": "Collect the prototype weave from the maintenance locker", "at": "locker", "kind": "pickup"},
        {"id": "ledger", "text": "Find Vice-president Tsukuda in the executive archive and ghost-hack her", "at": "tgt_stand", "kind": "flag", "dive": "tgt"},
        {"id": "exit", "text": "Lockdown. Get to the roof access stair", "at": "exit", "kind": "exit"},
    ],
    "reinforce": {"at": [[33, 25], [36, 25]], "waves": 2},
    "lights": [
        [[3, 23], "cool", 7.0, 0.8],
        [[12, 24], "white", 6.0, 0.55], [[22, 24], "white", 6.0, 0.55],
        [[34, 23], "warm", 9.0, 0.9],
        [[6, 13], "white", 9.0, 0.6], [[13, 13], "white", 9.0, 0.6], [[19, 13], "white", 9.0, 0.6],
        [[11, 18], "cool", 8.0, 0.45],
        [[4, 5], "teal", 6.0, 0.7],
        [[15, 5], "blue", 9.0, 0.55],
        [[25, 7], "warm", 8.0, 0.7], [[26, 15], "warm", 8.0, 0.7],
        [[35, 18], "warm", 9.0, 0.65],
        [[32, 5], "warm", 8.0, 0.75],
        [[33, 11], "cool", 5.0, 0.7],
        [[40, 5], "amber", 8.0, 0.8],
        [[40, 13], "red", 6.0, 0.5],
        [[16, 21], "white", 4.5, 0.5],
    ],
    "props": [
        ["exit", "exit"],
        [[26, 2], "sign", "白銀", "blue"],
        [[35, 20], "sign", "受付", "amber"],
        [[30, 16], "sign", "役員", "teal"],
    ],
    "events": [
        {"on": "start", "do": [["radio", "s2_start"]]},
        {"on": "obj:camo", "do": [["give", "camo"], ["hint", "camo"], ["checkpoint"], ["radio", "s2_weave"]]},
        {"on": "near:bay_door:3", "do": [["hint", "cameras"]]},
        {"on": "near:office_in:6", "do": [["radio", "s2_office"]]},
        {"on": "near:hall_mid:6", "do": [["checkpoint"], ["radio", "s2_hall"]]},
        {"on": "near:exec_in:4", "do": [["checkpoint"]]},
        {"on": "near:ceo_in:2", "do": [["radio", "s2_ceo"]]},
        {"on": "obj:ledger", "do": [["link", "s2_kurobe"], ["lock", "execdoor"], ["unlock", "roofdoor"], ["sfx", "cam_alarm"],
                                    ["strobe", [33, 5], "red"], ["strobe", [30, 12], "red"], ["tense", 40.0],
                                    ["spawn", {"route": [[34, 22], [34, 18], [29, 18]], "loop": False, "pause": 1.0}],
                                    ["spawn", {"route": [[35, 22], [26, 18], [26, 8]], "loop": False, "pause": 1.0}],
                                    ["radio", "s2_run"]]},
    ],
}

m.emit(2, """
Stage 2 - GLASS SILENCE. Shirogane Tower, level 61, after hours.
Introduces: optical camo, security cameras, laser gates, glass, keycards.
Three ways into the executive wing: keycard door, beam passage, floor vent.
""", data)
