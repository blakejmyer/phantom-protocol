#!/usr/bin/env python3
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import Stage  # noqa: E402

m = Stage(36, 27)
m.rect(0, 0, 35, 21, "#")
m.frame(0, 0, 35, 21, "W")

# service alley behind the tower: the van drops her at the dock door
m.rect(0, 22, 35, 22, "B")
m.rect(0, 23, 35, 25, "a")
m.rect(0, 26, 35, 26, ",")
m.cells([(10, 23), (11, 23), (20, 25)], "k")
# maintenance bay
m.rect(2, 16, 6, 20, ";")
m.cells([(2, 16), (3, 16), (6, 20)], "=")
m.set(7, 17, "D")
m.set(4, 21, ";")
m.set(4, 22, "D")
# service corridor, under the office, into the main hall
m.rect(8, 16, 15, 17, ";")
m.set(12, 17, "=")
# security office (keycard, camera grid)
m.rect(2, 2, 7, 6, ",")
m.cells([(6, 4), (6, 5)], "d")
m.set(5, 7, "D")
# open-plan office
m.rect(2, 8, 14, 14, ".")
for y in (10, 12):
    for (a, b) in ((4, 6), (9, 11)):
        m.rect(a, y, b, y, "d")
m.cells([(2, 14), (14, 8)], "p")
m.set(10, 15, "D")
m.set(15, 11, "D")
# main hall
m.rect(16, 2, 19, 17, ":")
m.cells([(16, 6), (16, 7), (19, 11)], "s")
m.cells([(16, 2), (19, 17)], "p")
# gallery under the executive wing
m.rect(20, 14, 34, 16, ":")
m.set(24, 16, "p")
m.cells([(31, 14), (32, 14)], "s")
# executive wing: keycard door, beam passage, floor vent from the gallery
m.rect(21, 2, 28, 12, ".")
m.frame(23, 4, 27, 10, "G")
m.rect(24, 5, 26, 9, ":")
m.set(25, 7, "d")
m.set(25, 10, "D")
m.cells([(24, 2), (25, 2)], "d")
m.set(28, 2, "p")
m.set(20, 3, "L")
m.set(20, 7, "D")
m.set(27, 13, "^")
# Tsukuda's office
m.rect(30, 2, 34, 7, ",")
m.cells([(32, 5), (33, 5)], "d")
m.set(34, 7, "p")
m.set(29, 5, "D")
# roof access
m.rect(30, 9, 34, 12, ";")
m.cells([(30, 9), (31, 9), (34, 12)], "=")
m.set(29, 11, "L")

P = m.pt
P("start", 5, 25)
P("locker", 5, 17)
P("bay_door", 8, 17)
P("office_in", 10, 15)
P("sec_term", 5, 1)
P("ledger", 32, 1)
P("execdoor", 20, 3)
P("roofdoor", 29, 11)
P("exec_in", 22, 7)
P("exit", 33, 11)
P("hall_mid", 17, 9)
P("ceo_in", 30, 5)

TGT_DIR = m.target_spot("ledger", "tgt", "tgt_stand")

data = {
    "target": {"id": "ledger", "name": "Reika Tsukuda", "role": "Vice-president, records. The ledger keys live in her head"},
    "id": 2,
    "code": "GLASS SILENCE",
    "place": "SHIROGANE TOWER - SERVICE DOCK",
    "time": "23:40",
    "theme": "tower",
    "music": "infil_b",
    "ambience": {"room": 0.7, "city": 0.15},
    "par": 360.0,
    "kit": {"gun": True, "camo": True, "dive": True, "blind": True, "ammo": 6, "gel": 1},
    "start": "start", "start_dir": 0,
    "dropoff": {"at": [7, 23], "dir": 180},
    "guards": [
        {"route": [[3, 9], [13, 9], [13, 13], [3, 13]], "pause": 1.0},
        {"route": [[4, 4]], "dir": 90, "scan": [90, 0, 90, 180]},
        {"route": [[17, 3], [18, 17]], "pause": 1.8},
        {"route": [[21, 15], [33, 15]], "pause": 2.0},
        {"route": [[28, 3], [22, 3], [22, 11], [28, 11]], "loop": False, "pause": 1.5},
        {"route": [[31, 3]], "dir": 0, "scan": [0, 90, 0, 45]},
    ],
    "cameras": [
        {"at": [1, 11], "dir": 0, "sweep": 45, "range": 9.0, "phase": 0.0},
        {"at": [18, 1], "dir": 90, "sweep": 28, "range": 10.0, "phase": 2.0},
        {"at": [35, 4], "dir": 180, "sweep": 35, "range": 7.0, "phase": 3.0},
    ],
    "lasers": [
        {"from": [21, 5], "to": [22, 5], "on": 2.2, "off": 1.7, "phase": 0.0},
        {"from": [21, 9], "to": [22, 9], "on": 2.2, "off": 1.7, "phase": 1.9},
    ],
    "civilians": [
        {"at": "tgt", "kind": "mark", "id": "ledger", "look": "civ_office", "dir": TGT_DIR, "objective": "ledger"},
    ],
    "terminals": [
        {"at": "sec_term", "id": "sec", "label": "CAMERA GRID", "hold": 1.6, "do": [["off", "cam", 60.0], ["radio", "s2_cams"]]},
    ],
    "pickups": [
        {"at": "locker", "kind": "item", "id": "camo", "label": "REFRACTIVE WEAVE ACQUIRED", "objective": "camo"},
        {"at": [3, 3], "kind": "key", "id": "key", "label": "EXECUTIVE KEYCARD", "do": [["unlock", "execdoor"], ["radio", "s2_key"]]},
        {"at": [7, 2], "kind": "shard", "id": "2a"},
        {"at": [24, 8], "kind": "shard", "id": "2b"},
        {"at": [34, 2], "kind": "shard", "id": "2c"},
        {"at": [19, 2], "kind": "ammo"},
        {"at": [2, 20], "kind": "gel"},
    ],
    "objectives": [
        {"id": "camo", "text": "Collect the prototype weave from the maintenance locker", "at": "locker", "kind": "pickup"},
        {"id": "ledger", "text": "Find Vice-president Tsukuda in the executive wing and ghost-hack her", "at": "tgt_stand", "kind": "flag", "dive": "tgt"},
        {"id": "exit", "text": "Lockdown. Get to the roof access stair", "at": "exit", "kind": "exit"},
    ],
    "reinforce": {"at": [[17, 17], [18, 17]], "waves": 2},
    "lights": [
        [[3, 18], "cool", 7.0, 0.8],
        [[5, 24], "violet", 10.0, 1.3], [[12, 25], "cool", 8.0, 0.9], [[20, 24], "violet", 10.0, 1.0], [[30, 24], "cool", 10.0, 0.9],
        [[11, 16], "white", 6.0, 0.55],
        [[5, 10], "white", 9.0, 0.6], [[11, 12], "white", 9.0, 0.6],
        [[4, 4], "teal", 6.0, 0.7],
        [[17, 5], "warm", 8.0, 0.7], [[18, 14], "warm", 8.0, 0.7],
        [[27, 15], "warm", 9.0, 0.65],
        [[22, 3], "warm", 8.0, 0.75],
        [[25, 7], "cool", 5.0, 0.7],
        [[32, 4], "amber", 8.0, 0.8],
        [[32, 11], "red", 6.0, 0.5],
    ],
    "props": [
        ["exit", "exit"],
        [[18, 1], "sign", "白銀", "blue"],
        [[13, 15], "sign", "受付", "amber"],
        [[24, 13], "sign", "役員", "teal"],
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
                                    ["strobe", [25, 3], "red"], ["strobe", [22, 11], "red"], ["tense", 40.0],
                                    ["spawn", {"route": [[17, 17], [17, 15], [27, 15]], "loop": False, "pause": 1.0}],
                                    ["spawn", {"route": [[18, 17], [18, 8], [18, 4]], "loop": False, "pause": 1.0}],
                                    ["radio", "s2_run"]]},
    ],
}

m.emit(2, """
Stage 2 - GLASS SILENCE. Shirogane Tower, level 61, after hours.
Introduces: optical camo, security cameras, laser gates, glass, keycards.
Three ways into the executive wing: keycard door, timed beam passage, floor vent.
Compact cut: one hall, one office floor, the wing and Tsukuda's office.
""", data)
