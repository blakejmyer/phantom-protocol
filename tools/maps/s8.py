#!/usr/bin/env python3
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build import Stage  # noqa: E402

W = 49
m = Stage(W, 27)
m.rect(0, 0, 48, 26, "#")


def mir(pts):
    """Each point plus its mirror image across the hall's centre line."""
    out = []
    for (x, y) in pts:
        out.append((x, y))
        if W - 1 - x != x:
            out.append((W - 1 - x, y))
    return out


# lift (start and exit)
m.rect(22, 23, 26, 25, ",")
m.set(24, 22, "D")
# the ring: south hall, west and east halls, north gallery
m.rect(13, 17, 35, 21, ".")
m.rect(4, 3, 12, 21, ":")
m.rect(36, 3, 44, 21, ":")
# core chamber inside the block
m.rect(18, 6, 30, 14, ".")
m.rect(23, 9, 25, 11, "W")
m.cells(mir([(19, 7), (19, 13)]), "t")
m.set(24, 16, ".")
m.set(24, 15, "L")
# furniture, mirrored
m.cells(mir([(7, 6), (7, 7), (9, 12), (9, 13), (7, 18), (10, 4)]), "S")
m.cells(mir([(5, 14), (11, 8), (6, 20), (10, 16)]), "=")
m.cells(mir([(17, 18), (17, 20), (21, 19)]), "W")
m.cells(mir([(15, 17), (20, 21)]), "=")

P = m.pt
P("start", 24, 24)
P("exit", 24, 24)
P("node_w", 3, 11)
P("node_e", 45, 11)
P("coredoor", 24, 15)
P("core", 24, 13)
P("kagami", 24, 12)
P("south", 24, 19)
P("west", 8, 16)
P("east", 40, 16)

node_do = lambda me, other: [["flag", me], ["checkpoint"], ["sfx", "surge"], ["shake", 0.3],
                             ["if", other, [["flag", "nodes"]]]]

data = {
    "target": {"id": "", "name": "KAGAMI", "role": "Not a person. Not any more"},
    "id": 8,
    "code": "MIRROR HALL",
    "place": "KAGAMI CORE - 140 M UNDER TOKYO BAY",
    "time": "04:44",
    "theme": "core",
    "music": "core",
    "ambience": {"core": 0.9, "drip": 0.25},
    "par": 520.0,
    "kit": {"gun": True, "camo": True, "dive": True, "blind": True, "ammo": 10, "gel": 2},
    "start": "start", "start_dir": -90,
    "npcs": [{"at": "kagami", "look": "kagami", "dir": 90, "id": "kagami"}],
    "guards": [
        {"route": [[24, 18]], "dir": 90, "scan": [90, 40, 140], "type": "heavy"},
        {"route": [[5, 4], [11, 5], [11, 19], [5, 19]], "pause": 1.4},
        {"route": [[8, 9], [8, 15]], "pause": 2.2},
        {"route": [[43, 4], [37, 5], [37, 19], [43, 19]], "pause": 1.4, "type": "seeker"},
        {"route": [[40, 9], [40, 15]], "pause": 2.2, "type": "seeker"},
    ],
    "lasers": [
        {"from": [4, 9], "to": [12, 9], "on": 2.6, "off": 1.7, "phase": 0.0},
        {"from": [4, 15], "to": [12, 15], "on": 2.6, "off": 1.7, "phase": 2.1},
    ],
    "turrets": [
        {"at": [45, 7], "dir": 180, "sweep": 28, "range": 8.5, "phase": 0.0},
        {"at": [45, 15], "dir": 180, "sweep": 28, "range": 8.5, "phase": 2.6},
    ],
    "drones": [
        {"route": [[38, 4], [42, 4], [42, 20], [38, 20]], "speed": 2.2},
    ],
    "terminals": [
        {"at": "node_w", "id": "n1", "label": "COOLING NODE WEST", "hold": 2.8, "do": node_do("n1", "n2")},
        {"at": "node_e", "id": "n2", "label": "COOLING NODE EAST", "hold": 2.8, "do": node_do("n2", "n1")},
    ],
    "pickups": [
        {"at": [4, 21], "kind": "shard", "id": "8a"},
        {"at": [44, 21], "kind": "shard", "id": "8b"},
        {"at": [4, 3], "kind": "shard", "id": "8c"},
        {"at": [44, 3], "kind": "ammo"},
        {"at": [13, 21], "kind": "gel"},
        {"at": [35, 21], "kind": "ammo"},
        {"at": [30, 14], "kind": "gel"},
    ],
    "objectives": [
        {"id": "nodes", "text": "Shut down the two cooling nodes: west and east", "at": "node_w", "kind": "flag", "terms": ["n1", "n2"]},
        {"id": "core", "text": "The core is open. Go in", "at": "core", "kind": "reach", "r": 1.6},
        {"id": "exit", "text": "Get to the lift before the hall comes down", "at": "exit", "kind": "exit"},
    ],
    "reinforce": {"at": [[4, 4], [44, 4]], "waves": 3, "type": "seeker"},
    "lights": [
        [[24, 24], "cool", 6.0, 0.7],
        [[24, 19], "teal", 10.0, 0.6], [[15, 19], "green", 7.0, 0.4], [[33, 19], "green", 7.0, 0.4],
        [[8, 6], "teal", 8.0, 0.5], [[8, 12], "red", 7.0, 0.4], [[8, 18], "teal", 8.0, 0.5],
        [[40, 6], "teal", 8.0, 0.5], [[40, 12], "red", 7.0, 0.4], [[40, 18], "teal", 8.0, 0.5],
        [[24, 8], "white", 9.0, 1.0], [[21, 12], "teal", 7.0, 0.7], [[27, 12], "teal", 7.0, 0.7],
    ],
    "props": [
        ["exit", "exit"],
        [[23, 16], "sign", "鏡", "teal"],
    ],
    "events": [
        {"on": "start", "do": [["link", "s8_start"]]},
        {"on": "near:south:4", "do": [["radio", "s8_hall"]]},
        {"on": "flag:n1", "do": [["radio", "s8_n1"]]},
        {"on": "flag:n2", "do": [["radio", "s8_n2"]]},
        {"on": "flag:nodes", "do": [["radio", "s8_n3"], ["unlock", "coredoor"], ["shake", 0.5], ["radio", "s8_open"], ["checkpoint"]]},
        {"on": "obj:core", "do": [["link", "s8_kagami"],
                                  ["choice", "The root token is in your hand. KAGAMI waits.", [
                                      ["silence", "SILENCE - burn the core. End it here."],
                                      ["broadcast", "BROADCAST - show the city every ledger."],
                                      ["release", "RELEASE - open the cage. Let the Choir go."]]]]},
        {"on": "choice:silence", "do": [["link", "s8_pick_silence"]]},
        {"on": "choice:broadcast", "do": [["link", "s8_pick_broadcast"]]},
        {"on": "choice:release", "do": [["link", "s8_pick_release"]]},
        {"on": "choice", "do": [["sfx", "boom"], ["shake", 0.9], ["music", "alert"], ["timer", 90.0, "COLLAPSE"],
                                ["strobe", [24, 19], "red"], ["strobe", [24, 8], "red"], ["strobe", [8, 12], "red"], ["strobe", [40, 12], "red"],
                                ["spawn", {"route": [[11, 3], [8, 18], [20, 19]], "loop": False, "type": "seeker"}],
                                ["spawn", {"route": [[37, 3], [40, 18], [28, 19]], "loop": False, "type": "seeker"}],
                                ["radio", "s8_run"]]},
    ],
}

m.emit(8, """
Stage 8 - MIRROR HALL. The KAGAMI core under the bay: a hall that is its own
reflection. Two cooling nodes in either order open the core; inside, one
choice with three answers; then the run back to the lift.
""", data)
