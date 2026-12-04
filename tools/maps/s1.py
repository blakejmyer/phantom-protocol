#!/usr/bin/env python3
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import Stage  # noqa: E402

m = Stage(58, 40)

# ---------------------------------------------------------------- street --
m.rect(0, 13, 57, 39, "B")
m.rect(0, 13, 57, 13, "H")            # the tower itself rises behind the lobby
m.vline(0, 13, 39, "H")
m.vline(57, 13, 39, "H")
m.rect(1, 25, 56, 27, ",")            # plaza and pavement
m.rect(1, 28, 56, 33, ".")            # market street
m.rect(0, 34, 57, 34, "W")            # shopfronts on the south side
m.rect(1, 24, 56, 24, "W")            # shopfronts on the north side
# market stalls: a table under each awning
STALLS_N = [(5, "amber"), (9, "red"), (13, "blue"), (35, "green"), (39, "amber"), (43, "red"), (48, "blue"), (52, "amber")]
STALLS_S = [(7, "green"), (11, "amber"), (20, "red"), (24, "blue"), (33, "amber"), (41, "green"), (46, "red"), (51, "blue")]
for x, _c in STALLS_N:
    m.set(x, 28, "d")
for x, _c in STALLS_S:
    m.set(x, 33, "d")
m.cells([(16, 33), (29, 33), (37, 33)], "v")
m.cells([(18, 28), (31, 33), (54, 33)], "q")
m.cells([(2, 33), (3, 33), (55, 28)], "=")
m.cells([(21, 27), (25, 27), (33, 27), (37, 27), (8, 25), (48, 25)], "p")

# ----------------------------------------------- Hoshikawa building, ground --
m.rect(18, 14, 40, 24, "M")
m.rect(19, 15, 39, 16, ";")           # service corridor
m.rect(22, 18, 36, 23, ":")           # lobby
m.rect(27, 20, 31, 20, "d")           # reception
m.cells([(22, 18), (36, 18), (22, 23), (36, 23)], "p")
m.cells([(23, 21), (24, 21), (34, 21), (35, 21)], "s")
m.set(24, 17, "D")
m.set(34, 17, "D")
m.cells([(28, 24), (29, 24), (30, 24)], "L")      # staffed front doors
m.set(18, 15, "L")                                # service door, west alley
m.cells([(21, 16), (37, 15)], "=")
m.rect(37, 18, 39, 23, ";")           # store room
m.set(38, 17, "D")
m.cells([(39, 22), (39, 23)], "=")
# side alleys
m.rect(14, 14, 17, 24, ".")
m.rect(41, 14, 44, 24, ".")
m.cells([(14, 18), (14, 19), (17, 22)], "=")
m.cells([(44, 16), (41, 20), (42, 20)], "=")
m.set(14, 14, "q")

# ------------------------------------------------------ executive floor --
m.rect(8, 0, 51, 12, "M")
m.rect(10, 8, 46, 9, ":")             # corridor
m.rect(10, 10, 14, 11, ":")           # lift lobby
m.rect(10, 2, 22, 6, ",")             # open office
for y in (3, 5):
    for a in (11, 15, 19):
        m.rect(a, y, a + 1, y, "d")
m.set(16, 7, "D")
m.rect(24, 2, 32, 6, ";")             # boardroom
m.rect(26, 4, 30, 4, "d")
m.set(28, 7, "D")
m.rect(35, 2, 44, 6, ",")             # director's office
m.rect(35, 7, 44, 7, "G")
m.set(37, 7, "D")
m.cells([(40, 4), (41, 4), (42, 4)], "d")
m.cells([(35, 2), (44, 6)], "p")
m.rect(46, 2, 49, 9, ";")             # terrace
m.rect(50, 1, 51, 11, "_")            # open air
m.set(45, 4, "L")
m.cells([(46, 2), (46, 9)], "p")
m.cells([(20, 9), (32, 8)], "p")

P = m.pt
P("start", 3, 30)
P("alley_mouth", 15, 26)
P("port", 18, 17)
P("port_stand", 16, 17)
P("sdoor", 18, 15)
P("lift", 29, 14)
P("lift_stand", 29, 15)
P("lift_top", 12, 10)
P("ceo", 41, 3)
P("ceo_stand", 39, 8)
P("terrace", 45, 4)
P("jump", 49, 5)
P("lobby", 29, 22)
P("market", 12, 30)
P("glass", 36, 8)

civs = []
LANES = [
    [[2, 30], [14, 30], [28, 30], [42, 30], [55, 30]],
    [[55, 31], [40, 31], [27, 31], [13, 31], [2, 31]],
    [[2, 26], [12, 26], [22, 26], [36, 26], [46, 26], [55, 26]],
    [[55, 29], [44, 29], [30, 29], [19, 29], [4, 29]],
    [[3, 32], [17, 32], [29, 32], [44, 32], [54, 32]],
]
n = 0
for li, lane in enumerate(LANES):
    for k in range(6 if li != 2 else 7):
        kind = "child" if (n % 9 == 4) else "walker"
        civs.append({"route": lane, "from": k, "kind": kind})
        n += 1
for x, _c in STALLS_N:
    civs.append({"at": [x, 29], "kind": "vendor", "dir": 90})
for x, _c in STALLS_S:
    civs.append({"at": [x, 32], "kind": "vendor", "dir": -90})
civs += [
    {"at": [29, 21], "kind": "idle", "look": "civ_office", "dir": 90},          # receptionist
    {"at": [16, 21], "kind": "idle", "look": "civ_worker", "dir": 0},           # smoker in the alley
    {"route": [[12, 4], [20, 4], [20, 6], [12, 6]], "kind": "walker", "look": "civ_suit", "speed": 1.1},
    {"at": [17, 3], "kind": "idle", "look": "civ_office", "dir": -90},
    {"at": [41, 3], "kind": "mark", "id": "ceo", "look": "ceo", "dir": 90, "objective": "ghost"},
]

data = {
    "id": 1,
    "code": "OPEN AIR",
    "place": "KABUTO WARD - HOSHIKAWA CONTINUITY",
    "time": "12:40",
    "theme": "tokyo_day",
    "music": "infil_a",
    "ambience": {"city": 0.9},
    "par": 480.0,
    "kit": {"gun": True, "camo": True, "dive": True, "blind": True, "ammo": 6, "gel": 1},
    "start": "start", "start_dir": 0,
    "public": [[1, 28, 56, 33]],
    "guards": [
        {"route": [[27, 26]], "dir": 90, "scan": [90, 60, 120]},
        {"route": [[31, 26]], "dir": 90, "scan": [90, 120, 60]},
        {"route": [[16, 25]], "dir": 90, "scan": [90, 30, 150, 90, -90]},
        {"route": [[15, 16], [16, 23]], "pause": 2.5},
        {"route": [[20, 15], [38, 16]], "pause": 2.0},
        {"route": [[23, 22], [35, 22]], "pause": 3.0},
        {"route": [[12, 8], [44, 9]], "pause": 2.5},
        {"route": [[36, 5]], "dir": 90, "scan": [90, 0, 90, 45]},
        {"route": [[30, 8]], "dir": 180, "scan": [180, 0]},
    ],
    "cameras": [
        {"at": [33, 14], "dir": 90, "sweep": 40, "range": 6.0, "phase": 0.0},
        {"at": [22, 7], "dir": 90, "sweep": 35, "range": 6.0, "phase": 1.5},
    ],
    "ports": [
        {"at": "port", "id": "sdoor", "objective": "door", "do": [["unlock", "sdoor"], ["radio", "s1_door"]]},
    ],
    "lockers": [
        {"at": [15, 13]}, {"at": [26, 14]}, {"at": [38, 24]}, {"at": [25, 10]},
    ],
    "civilians": civs,
    "terminals": [
        {"at": "lift", "id": "lift", "label": "SERVICE LIFT", "hold": 1.2, "objective": "lift",
         "do": [["warp", "lift_top", 0], ["banner", "44F - EXECUTIVE LEVEL"], ["checkpoint"], ["radio", "s1_top"]]},
    ],
    "pickups": [
        {"at": [43, 15], "kind": "gel"},
        {"at": [38, 19], "kind": "ammo"},
        {"at": [42, 23], "kind": "shard", "id": "1a"},
        {"at": [31, 3], "kind": "shard", "id": "1b"},
    ],
    "objectives": [
        {"id": "plaza", "text": "Cross the market to the Hoshikawa building", "at": "alley_mouth", "kind": "reach", "r": 3.5},
        {"id": "door", "text": "Dive the lock on the service door in the side alley", "at": "port_stand", "kind": "flag", "dive": "port"},
        {"id": "lift", "text": "Ride the service lift to the executive floor", "at": "lift", "kind": "terminal"},
        {"id": "ghost", "text": "Ghost-hack Director Hoshikawa", "at": "ceo_stand", "kind": "flag", "dive": "ceo"},
        {"id": "exit", "text": "Reach the terrace and step off", "at": "jump", "kind": "exit"},
    ],
    "reinforce": {"at": [[29, 23], [39, 16]], "waves": 1},
    "lights": [
        [[29, 21], "warm", 9.0, 0.5],
        [[29, 15], "cool", 8.0, 0.4],
        [[39, 4], "warm", 8.0, 0.5],
        [[16, 4], "cool", 9.0, 0.4],
        [[28, 8], "white", 10.0, 0.35],
    ],
    "props": [
        ["jump", "exit"],
        [[29, 24], "sign", "星川", "blue"],
        [[6, 34], "sign", "ラーメン", "amber"],
        [[14, 34], "sign", "薬", "green"],
        [[22, 34], "sign", "電脳修理", "teal"],
        [[35, 34], "sign", "酒", "red"],
        [[44, 34], "sign", "質", "amber"],
        [[52, 34], "sign", "金融", "blue"],
        [[5, 24], "sign", "義体整備", "amber"],
        [[11, 24], "sign", "喫茶", "green"],
        [[47, 24], "sign", "書店", "teal"],
        [[53, 24], "sign", "花", "red"],
        [[10, 34], "banner", "白銀電子", "blue"],
        [[27, 34], "banner", "義体整備", "amber"],
        [[48, 34], "banner", "金融", "red"],
        [[3, 27], "lamp"], [[18, 27], "lamp"], [[40, 27], "lamp"], [[54, 27], "lamp"],
    ] + [[[x, 28], "stall", c] for x, c in STALLS_N] + [[[x, 33], "stall", c] for x, c in STALLS_S],
    "events": [
        {"on": "start", "do": [["radio", "s1_start"], ["hint", "crowd"]]},
        {"on": "near:market:5", "do": [["hint", "move"]]},
        {"on": "obj:plaza", "do": [["radio", "s1_alley"], ["hint", "camo"], ["checkpoint"]]},
        {"on": "near:port_stand:3", "do": [["hint", "dive"]]},
        {"on": "obj:door", "do": [["checkpoint"], ["hint", "takedown"]]},
        {"on": "near:glass:6", "do": [["radio", "s1_glass"], ["hint", "ghost"]]},
        {"on": "obj:ghost", "do": [["link", "s1_ghost"], ["unlock", "terrace"], ["tense", 30.0], ["radio", "s1_out"],
                                   ["spawn", {"route": [[12, 10], [30, 8], [44, 8]], "loop": False, "pause": 1.0}]]},
    ],
}

m.emit(1, """
Stage 1 - OPEN AIR. A market street at midday, then the Hoshikawa building.
Introduces: crowds as cover, public and watched ground, diving a door lock,
optical camo, takedowns, and ghost-hacking a person. Exit by the terrace.
""", data)
