#!/usr/bin/env python3
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import Stage  # noqa: E402

m = Stage(58, 43)

# ---------------------------------------------------------------- street --
# North to south: the Hoshikawa forecourt with market blocks either side, a
# two-lane street with zebra crossings, then a dense covered market.
m.rect(0, 13, 57, 39, "B")
m.vline(0, 39, 39, "H")
m.vline(57, 39, 39, "H")
m.rect(0, 40, 57, 42, "W")            # rooftops beyond the south shopfronts
m.rect(0, 13, 57, 13, "H")            # the tower itself rises behind the lobby
m.vline(0, 13, 39, "H")
m.vline(57, 13, 39, "H")
m.rect(1, 24, 56, 24, "W")            # shopfronts on the north side
m.rect(1, 25, 56, 29, ",")            # forecourt, north market and pavement
m.rect(0, 30, 57, 33, "a")            # the street runs out under the viaducts
m.rect(1, 34, 56, 38, ",")            # pavement and the south market
m.rect(0, 39, 57, 39, ",")
m.vline(0, 30, 33, "k")
m.vline(57, 30, 33, "k")
CROSS = [(6, 7), (27, 30)]
for x0, x1 in CROSS:
    m.rect(x0, 30, x1, 33, "z")
for x in range(1, 57):
    if x % 3 != 0 and m.get(x, 31) == "a":
        m.set(x, 31, "l")

STALLS = []          # (x, y, colour) of every awning


def stall_row(y, x0, x1, gaps, colours, huts=()):
    """A row of market tables with awnings; `gaps` are left open to walk through."""
    k = 0
    for x in range(x0, x1 + 1):
        if x in gaps:
            continue
        if x in huts:
            m.set(x, y, "W")
            continue
        m.set(x, y, "m")
        STALLS.append((x, y, colours[k % len(colours)]))
        k += 1


COLS = ["red", "amber", "blue", "green", "teal"]
# south market: two alleys (rows 36 and 38) between three rows of trading
stall_row(35, 1, 56, {4, 5, 6, 7, 8, 13, 19, 26, 27, 28, 29, 30, 31, 37, 43, 49, 55}, COLS, huts={10, 11, 22, 23, 40, 41, 52, 53})
stall_row(37, 2, 55, {5, 12, 18, 24, 29, 35, 42, 48, 54}, COLS[2:] + COLS[:2], huts={8, 9, 15, 16, 32, 33, 45, 46})
# the back alley is lined on its far side too, so it never hides under a roof
stall_row(39, 1, 56, {14, 25, 31, 36, 47, 56, 17, 41}, COLS[3:] + COLS[:3], huts={6, 7, 20, 21, 28, 29, 44, 45, 50, 51})
m.cells([(14, 39), (25, 39), (36, 39), (47, 39)], "v")
m.cells([(1, 36), (31, 39), (56, 39)], "q")
m.cells([(17, 39), (41, 39)], "=")
# north market blocks either side of the forecourt
stall_row(26, 1, 11, {4, 9}, COLS[1:], huts={6, 7})
stall_row(28, 1, 11, {5, 6, 7, 8}, COLS[3:], huts={2})
stall_row(26, 47, 56, {50, 54}, COLS[4:] + COLS[:3], huts={52})
stall_row(28, 47, 56, {49, 53}, COLS, huts={55, 56})
m.cells([(12, 25), (46, 25)], "v")
# forecourt furniture
m.cells([(21, 27), (25, 27), (33, 27), (37, 27), (19, 25), (39, 25)], "p")
m.cells([(42, 28), (43, 28)], "k")     # a van unloading at the kerb
m.cells([(53, 36), (54, 36)], "k")     # a kei truck wedged into the market alley
m.set(34, 34, "k")                     # and one half on the pavement
m.set(35, 34, "k")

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
P("start", 3, 34)
P("alley_mouth", 15, 26)
P("first_cross", 7, 34)
P("drop", 20, 38)
P("alley_in", 16, 23)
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
P("market", 14, 36)
P("crossing", 28, 34)
P("glass", 36, 8)

civs = []
LANES = [
    [[1, 36], [12, 36], [24, 36], [36, 36], [48, 36], [52, 36]],              # market alley
    [[56, 38], [44, 38], [30, 38], [18, 38], [2, 38]],                        # back alley
    [[2, 34], [14, 34], [26, 34], [40, 34], [55, 34]],                        # south pavement
    [[55, 29], [44, 29], [31, 29], [18, 29], [2, 29]],                        # north pavement
    [[28, 38], [28, 34], [28, 29], [23, 26], [14, 27], [12, 27], [1, 27]],    # over the main crossing
    [[45, 27], [34, 28], [29, 29], [29, 34], [29, 36], [36, 36], [42, 36], [42, 38]],
    [[1, 25], [5, 27], [7, 29], [7, 34], [6, 36], [12, 36], [12, 38]],        # over the west crossing
    [[47, 27], [56, 27], [54, 25], [47, 25]],                                 # east market block
]
COUNTS = [9, 7, 6, 6, 8, 7, 5, 4]
n = 0
for li, lane in enumerate(LANES):
    for k in range(COUNTS[li]):
        kind = "child" if (n % 8 == 4) else "walker"
        civs.append({"route": lane, "from": k, "kind": kind})
        n += 1
# someone behind most tables
for k, (x, y, _c) in enumerate(STALLS):
    if k % 3 != 0:
        continue
    side = {35: 1, 37: 1, 26: 1, 28: 1, 39: -1}[y]
    if m.get(x, y + side) not in (",",):
        side = -side
    if m.get(x, y + side) != ",":
        continue
    civs.append({"at": [x, y + side], "kind": "vendor", "dir": -90 * side})
civs += [
    {"at": [29, 21], "kind": "idle", "look": "civ_office", "dir": 90},          # receptionist
    {"at": [16, 21], "kind": "idle", "look": "civ_worker", "dir": 0},           # smoker in the alley
    {"at": [41, 27], "kind": "idle", "look": "civ_worker", "dir": 0},           # driver unloading
    {"route": [[12, 4], [20, 4], [20, 6], [12, 6]], "kind": "walker", "look": "civ_suit", "speed": 1.1},
    {"at": [17, 3], "kind": "idle", "look": "civ_office", "dir": -90},
    {"at": [41, 3], "kind": "mark", "id": "ceo", "look": "ceo", "dir": 90, "objective": "ghost"},
]

data = {
    "target": {"id": "ceo", "name": "Daigo Hoshikawa", "role": "Director, Hoshikawa Continuity. The ledger is in his cyberbrain"},
    "id": 1,
    "code": "OPEN AIR",
    "place": "KABUTO WARD - HOSHIKAWA CONTINUITY",
    "time": "19:40",
    "theme": "tokyo_day",
    "music": "infil_a",
    "ambience": {"city": 0.9},
    "par": 480.0,
    "kit": {"gun": True, "camo": False, "dive": False, "blind": False, "ammo": 6, "gel": 1},   # the rest comes online as the new body is calibrated
    "start": "start", "start_dir": 0,
    "public": [[1, 29, 56, 38], [1, 25, 12, 28], [46, 25, 56, 28]],
    "dropoff": {"at": [5, 33], "dir": 180},
    "cam_x": [10.6, 105.4],
    "floors": {"a": "asphalt", "z": "asphalt_cross", "l": "asphalt_line_h"},
    "traffic": {
        "road": [0, 30, 57, 33], "cross": [[6, 7], [27, 30]], "cycle": [12.0, 9.0],
        "vehicles": [
            {"y": 61.7, "dir": 1, "x": 4.0, "kind": "van", "color": "white"},
            {"y": 61.7, "dir": 1, "x": 34.0, "kind": "truck", "color": "blue"},
            {"y": 61.7, "dir": 1, "x": 78.0, "kind": "van", "color": "yellow", "speed": 0.9},
            {"y": 61.7, "dir": 1, "x": 104.0, "kind": "truck", "color": "white", "load": False},
            {"y": 65.9, "dir": -1, "x": 66.0, "kind": "truck", "color": "green"},
            {"y": 65.9, "dir": -1, "x": 48.0, "kind": "van", "color": "silver"},
            {"y": 65.9, "dir": -1, "x": 86.0, "kind": "van", "color": "cream", "speed": 0.92},
            {"y": 65.9, "dir": -1, "x": 110.0, "kind": "truck", "color": "red"},
        ],
        "parked": [
            {"at": [42, 28], "dx": 1.0, "dir": 0, "kind": "van", "color": "teal"},
            {"at": [53, 36], "dx": 1.0, "dir": 180, "kind": "truck", "color": "white"},
            {"at": [34, 34], "dx": 1.0, "dir": 0, "kind": "truck", "color": "yellow"},
        ],
    },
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
        {"at": "drop", "kind": "gear", "id": "camo", "label": "OPTICAL CAMO ACQUIRED", "objective": "camo",
         "do": [["give", "camo"], ["radio", "s1_camo"], ["hint", "camo"], ["checkpoint"]]},
        {"at": [43, 15], "kind": "gel"},
        {"at": [38, 19], "kind": "ammo"},
        {"at": [42, 23], "kind": "shard", "id": "1a"},
        {"at": [31, 3], "kind": "shard", "id": "1b"},
    ],
    "objectives": [
        {"id": "walk", "text": "Walk to the crossing", "at": "first_cross", "kind": "reach", "r": 2.5},
        {"id": "camo", "text": "Collect the optical camo from the dead drop in the back alley", "at": "drop", "kind": "flag"},
        {"id": "plaza", "text": "Cross with the crowd to the west alley", "at": "alley_mouth", "kind": "reach", "r": 3.5},
        {"id": "door", "text": "Dive the service door lock in the west alley", "at": "port_stand", "kind": "flag", "dive": "port"},
        {"id": "lift", "text": "Ride the service lift to the executive floor", "at": "lift", "kind": "terminal"},
        {"id": "ghost", "text": "Ghost-hack Director Hoshikawa", "at": "ceo_stand", "kind": "flag", "dive": "ceo"},
        {"id": "exit", "text": "Reach the terrace and step off", "at": "jump", "kind": "exit"},
    ],
    "reinforce": {"at": [[29, 23], [39, 16]], "waves": 1},
    "lights": [
        # night market: warm pools under the stalls, cool light at the crossings
        [[8, 36], "warm", 7.0, 0.55], [[20, 36], "warm", 7.0, 0.55], [[33, 36], "warm", 7.0, 0.55], [[46, 36], "warm", 7.0, 0.55],
        [[14, 38], "warm", 6.0, 0.45], [[40, 38], "warm", 6.0, 0.45],
        [[6, 31], "cool", 8.0, 0.5], [[28, 31], "cool", 9.0, 0.5], [[45, 31], "cool", 8.0, 0.35],
        [[6, 27], "warm", 7.0, 0.5], [[51, 27], "warm", 7.0, 0.5], [[16, 24], "cool", 7.0, 0.4],
        [[3, 34], "warm", 6.0, 0.45],
        [[29, 21], "warm", 9.0, 0.5],
        [[29, 15], "cool", 8.0, 0.4],
        [[39, 4], "warm", 8.0, 0.5],
        [[16, 4], "cool", 9.0, 0.4],
        [[28, 8], "white", 10.0, 0.35],
    ],
    "props": [
        ["jump", "exit"],
        [[29, 24], "sign", "星川", "blue"],
        [[5, 24], "sign", "義体整備", "amber"],
        [[10, 24], "sign", "喫茶", "green"],
        [[48, 24], "sign", "書店", "teal"],
        [[54, 24], "sign", "花", "red"],
        [[10, 35], "sign", "魚", "blue"], [[23, 35], "sign", "茶", "green"], [[40, 35], "sign", "麺", "amber"], [[53, 35], "sign", "米", "red"],
        [[9, 37], "sign", "酒", "red"], [[16, 37], "sign", "電", "teal"], [[33, 37], "sign", "肉", "amber"], [[46, 37], "sign", "本", "blue"],
        [[7, 26], "sign", "薬", "green"], [[52, 26], "sign", "花", "red"],
        [[18, 24], "banner", "白銀電子", "blue"],
        [[40, 24], "banner", "金融", "red"],
        [[18, 29], "lamp"], [[40, 29], "lamp"], [[13, 34], "lamp"], [[44, 34], "lamp"],
        [[0, 30], "viaduct", [1, 33]], [[56, 30], "viaduct", [57, 33]],
    ] + [[[x, y], "stall", c] for x, y, c in STALLS] + [
        [[x, 35], "lanterns", [x + 5, 37], "red"] for x in (2, 14, 32, 44)
    ] + [
        [[x, 37], "lanterns", [x + 5, 39], "amber"] for x in (8, 20, 37, 49)
    ] + [
        [[1, 26], "lanterns", [11, 28], "red"], [[47, 26], "lanterns", [56, 28], "red"],
        [[5, 35], "cable", [13, 39], 3.4], [[24, 35], "cable", [35, 39], 3.4], [[42, 35], "cable", [50, 39], 3.4],
    ],
    "events": [
        # the mission doubles as the calibration run for her new body: one system at a time
        {"on": "start", "do": [["radio", "s1_start"], ["hint", "move"]]},
        {"on": "obj:walk", "do": [["radio", "s1_drop"], ["hint", "crowd"]]},
        {"on": "obj:camo", "do": [["hint", "street"]]},
        {"on": "obj:plaza", "do": [["radio", "s1_alley"], ["hint", "cones"], ["checkpoint"]]},
        {"on": "near:alley_in:3.5", "do": [["radio", "s1_hands"], ["hint", "takedown"]]},
        {"on": "guard_down", "do": [["radio", "s1_carry"], ["hint", "carry"]]},
        {"on": "near:port_stand:3", "do": [["give", "dive"], ["radio", "s1_dive"], ["hint", "dive"]]},
        {"on": "obj:door", "do": [["checkpoint"]]},
        {"on": "near:lift_stand:5", "do": [["radio", "s1_gun"], ["hint", "gun"]]},
        {"on": "near:glass:6", "do": [["radio", "s1_glass"], ["hint", "ghost"]]},
        {"on": "obj:ghost", "do": [["link", "s1_ghost"], ["give", "blind"], ["unlock", "terrace"], ["tense", 30.0], ["radio", "s1_out"],
                                   ["spawn", {"route": [[12, 10], [30, 8], [44, 8]], "loop": False, "pause": 1.0}]]},
    ],
}

m.emit(1, """
Stage 1 - OPEN AIR. A market street at midday, then the Hoshikawa building.
It doubles as the tutorial: Sena is in a new body and the crew bring one
system online at a time. Walk, cross with the crowd, crouch, choke, carry,
dive a lock, optical camo, sidearm, then ghost-hack a person. Exit by the terrace.
""", data)
