#!/usr/bin/env python3
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import Stage  # noqa: E402

W = 49
m = Stage(W, 33)
m.rect(0, 0, 48, 32, "#")


def mir(pts):
    """Each point plus its mirror image across the hall's centre line."""
    out = []
    for (x, y) in pts:
        out.append((x, y))
        if W - 1 - x != x:
            out.append((W - 1 - x, y))
    return out


# lift (start and exit)
m.rect(22, 29, 26, 31, ",")
m.set(24, 28, "D")
# the ring: south hall, west and east halls, north gallery
m.rect(13, 23, 35, 27, ".")
m.rect(4, 9, 12, 27, ":")
m.rect(36, 9, 44, 27, ":")
m.rect(4, 3, 44, 8, ";")
# core chamber inside the block
m.rect(18, 12, 30, 20, ".")
m.rect(23, 15, 25, 17, "W")
m.cells(mir([(19, 13), (19, 19)]), "t")
m.set(24, 22, ".")
m.set(24, 21, "L")
# furniture, mirrored
m.cells(mir([(7, 12), (7, 13), (9, 18), (9, 19), (7, 24), (10, 10)]), "S")
m.cells(mir([(5, 20), (11, 14), (6, 26), (10, 22)]), "=")
m.cells(mir([(12, 5), (18, 5), (21, 3), (15, 7), (8, 6)]), "S")
m.cells(mir([(22, 6), (10, 3), (5, 8)]), "x")
m.cells(mir([(17, 24), (17, 26), (21, 25)]), "W")
m.cells(mir([(15, 23), (20, 27)]), "=")
m.cells([(24, 6)], "x")

P = m.pt
P("start", 24, 30)
P("exit", 24, 30)
P("node_w", 3, 17)
P("node_e", 45, 17)
P("node_n", 24, 2)
P("coredoor", 24, 21)
P("core", 24, 19)
P("kagami", 24, 18)
P("south", 24, 25)
P("west", 8, 22)
P("east", 40, 22)
P("north", 24, 7)

node_do = lambda me, a, b: [["flag", me], ["checkpoint"], ["sfx", "surge"], ["shake", 0.3],
                             ["if", a, [["if", b, [["flag", "nodes"]]]]]]

data = {
    "target": {"id": "", "name": "KAGAMI", "role": "Not a person. Not any more"},
    "id": 8,
    "code": "MIRROR HALL",
    "place": "KAGAMI CORE - 140 M UNDER TOKYO BAY",
    "time": "04:44",
    "theme": "core",
    "music": "core",
    "ambience": {"core": 0.9, "drip": 0.25},
    "par": 720.0,
    "kit": {"gun": True, "camo": True, "dive": True, "blind": True, "ammo": 10, "gel": 2},
    "start": "start", "start_dir": -90,
    "npcs": [{"at": "kagami", "look": "kagami", "dir": 90, "id": "kagami"}],
    "guards": [
        {"route": [[24, 24]], "dir": 90, "scan": [90, 40, 140], "type": "heavy"},
        {"route": [[5, 10], [11, 11], [11, 25], [5, 25]], "pause": 1.4},
        {"route": [[8, 15], [8, 21]], "pause": 2.2},
        {"route": [[43, 10], [37, 11], [37, 25], [43, 25]], "pause": 1.4, "type": "seeker"},
        {"route": [[40, 15], [40, 21]], "pause": 2.2, "type": "seeker"},
        {"route": [[6, 4], [22, 4]], "pause": 2.0},
        {"route": [[42, 7], [26, 7]], "pause": 2.0},
        {"route": [[14, 25], [20, 24]], "pause": 2.6},
        {"route": [[34, 25], [28, 24]], "pause": 2.6},
    ],
    "cameras": [
        {"at": [24, 9], "dir": -90, "sweep": 60, "range": 9.0, "phase": 0.0},
        {"at": [3, 5], "dir": 0, "sweep": 30, "range": 9.0, "phase": 1.0},
        {"at": [45, 5], "dir": 180, "sweep": 30, "range": 9.0, "phase": 2.5},
    ],
    "lasers": [
        {"from": [4, 15], "to": [12, 15], "on": 2.6, "off": 1.7, "phase": 0.0},
        {"from": [4, 21], "to": [12, 21], "on": 2.6, "off": 1.7, "phase": 2.1},
    ],
    "turrets": [
        {"at": [45, 13], "dir": 180, "sweep": 28, "range": 8.5, "phase": 0.0},
        {"at": [45, 21], "dir": 180, "sweep": 28, "range": 8.5, "phase": 2.6},
    ],
    "drones": [
        {"route": [[14, 4], [34, 4]], "speed": 2.4, "loop": False},
        {"route": [[38, 10], [42, 10], [42, 26], [38, 26]], "speed": 2.2},
    ],
    "terminals": [
        {"at": "node_w", "id": "n1", "label": "COOLING NODE WEST", "hold": 2.8, "do": node_do("n1", "n2", "n3")},
        {"at": "node_e", "id": "n2", "label": "COOLING NODE EAST", "hold": 2.8, "do": node_do("n2", "n1", "n3")},
        {"at": "node_n", "id": "n3", "label": "COOLING NODE NORTH", "hold": 2.8, "do": node_do("n3", "n1", "n2")},
    ],
    "pickups": [
        {"at": [4, 27], "kind": "shard", "id": "8a"},
        {"at": [44, 27], "kind": "shard", "id": "8b"},
        {"at": [4, 3], "kind": "shard", "id": "8c"},
        {"at": [44, 3], "kind": "ammo"},
        {"at": [13, 27], "kind": "gel"},
        {"at": [35, 27], "kind": "ammo"},
        {"at": [30, 20], "kind": "gel"},
    ],
    "objectives": [
        {"id": "nodes", "text": "Shut down the three cooling nodes: west, east and north", "at": "node_w", "kind": "flag", "terms": ["n1", "n2", "n3"]},
        {"id": "core", "text": "The core is open. Go in", "at": "core", "kind": "reach", "r": 1.6},
        {"id": "exit", "text": "Get to the lift before the hall comes down", "at": "exit", "kind": "exit"},
    ],
    "reinforce": {"at": [[4, 4], [44, 4]], "waves": 3, "type": "seeker"},
    "lights": [
        [[24, 30], "cool", 6.0, 0.7],
        [[24, 25], "teal", 10.0, 0.6], [[15, 25], "green", 7.0, 0.4], [[33, 25], "green", 7.0, 0.4],
        [[8, 12], "teal", 8.0, 0.5], [[8, 18], "red", 7.0, 0.4], [[8, 24], "teal", 8.0, 0.5],
        [[40, 12], "teal", 8.0, 0.5], [[40, 18], "red", 7.0, 0.4], [[40, 24], "teal", 8.0, 0.5],
        [[10, 5], "green", 9.0, 0.5], [[24, 5], "teal", 10.0, 0.6], [[38, 5], "green", 9.0, 0.5],
        [[24, 14], "white", 9.0, 1.0], [[21, 18], "teal", 7.0, 0.7], [[27, 18], "teal", 7.0, 0.7],
    ],
    "props": [
        ["exit", "exit"],
        [[23, 22], "sign", "鏡", "teal"],
    ],
    "events": [
        {"on": "start", "do": [["link", "s8_start"]]},
        {"on": "near:south:4", "do": [["radio", "s8_hall"]]},
        {"on": "flag:n1", "do": [["radio", "s8_n1"]]},
        {"on": "flag:n2", "do": [["radio", "s8_n2"]]},
        {"on": "flag:n3", "do": [["radio", "s8_n3"]]},
        {"on": "flag:nodes", "do": [["unlock", "coredoor"], ["shake", 0.5], ["radio", "s8_open"], ["checkpoint"]]},
        {"on": "obj:core", "do": [["link", "s8_kagami"],
                                  ["choice", "The root token is in your hand. KAGAMI waits.", [
                                      ["silence", "SILENCE - burn the core. End it here."],
                                      ["broadcast", "BROADCAST - show the city every ledger."],
                                      ["release", "RELEASE - open the cage. Let the Choir go."]]]]},
        {"on": "choice:silence", "do": [["link", "s8_pick_silence"]]},
        {"on": "choice:broadcast", "do": [["link", "s8_pick_broadcast"]]},
        {"on": "choice:release", "do": [["link", "s8_pick_release"]]},
        {"on": "choice", "do": [["sfx", "boom"], ["shake", 0.9], ["music", "alert"], ["timer", 110.0, "COLLAPSE"],
                                ["strobe", [24, 25], "red"], ["strobe", [24, 14], "red"], ["strobe", [8, 18], "red"], ["strobe", [40, 18], "red"],
                                ["spawn", {"route": [[10, 5], [8, 24], [20, 25]], "loop": False, "type": "seeker"}],
                                ["spawn", {"route": [[38, 5], [40, 24], [28, 25]], "loop": False, "type": "seeker"}],
                                ["radio", "s8_run"]]},
    ],
}

m.emit(8, """
Stage 8 - MIRROR HALL. The KAGAMI core under the bay: a hall that is its own
reflection. Three cooling nodes in any order open the core; inside, one
choice with three answers; then the run back to the lift.
""", data)
