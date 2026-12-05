# Stage format

A stage is one dictionary (`DATA`) in `src/stages/sN.gd`, written by the Python
builders in `tools/maps` (edit `sN.py`, run it, and it regenerates `sN.gd`).

Size guide: stages are deliberately compact. Aim for a shortest objective route
of 50 to 130 tiles, about six guards and at most seven devices (cameras, lasers,
turrets, searchlights, drones), with two ways to every objective.

## The map

`"map"` is a list of strings, two characters per tile: the terrain, then a
spare column (stage 1 uses it for single-letter markers; the builders leave it
blank and use named `"points"` instead). North is up; one tile is 2 m.

| Char | Meaning |
| --- | --- |
| `.` `,` `:` `;` | The theme's four floors |
| `0`-`9` | Custom floor, named in `"floors"` |
| `%` `~` | Metal grate, standing water: walkable but loud |
| `#` `W` `M` | The theme's three wall styles (3 m) |
| `H` `B` | Tall buildings |
| `=` `x` `d` `p` `q` `s` | Low cover: crates, desks, planters, barrels, seats |
| `c` `C` | Car, shipping container (adjacent tiles merge) |
| `v` `S` `t` | Vending machine, server rack, tank (full-height) |
| `G` | Glass: blocks movement and bullets, not sight |
| `^` | Floor vent: only a crouching player fits |
| `D` `L` | Door, locked door (`unlock` / `lock` events) |
| `w` `_` | Deep water, pit |
| space | Void |

Low cover hides a crouching player from anything more than a metre away.

## Everything else

- `"points"`: `{name: [x, y]}`. Use the names anywhere a position is expected.
- `"guards"`: `route` (list of positions), `pause`, `scan` (angles to look
  along while waiting), `type` (`guard`, `heavy`, `seeker`, `boss`), `look`.
- `"cameras"`, `"turrets"`: `at` (a wall tile), `dir`, `sweep`, `range`.
- `"lasers"`: `from`, `to`, and `on` / `off` seconds for a timed beam.
- `"searchlights"`, `"drones"`: `route`, `speed`.
- `"civilians"`: `route` or `at`, `kind` (`walker`, `vendor`, `child`, `idle`,
  `mark`), optional `look`. A `mark` can be ghost-hacked: give it `id`, `do`
  and `objective`.
- `"ports"`: a dive-able lock on a wall tile: `at`, `id`, `do`, `objective`.
- `"lockers"`: `at` (a wall tile). One body fits in each.
- `"public"`: rectangles `[x0, y0, x1, y1]` where she blends into the crowd
  until she draws a weapon or carries a body.
- Event action `["warp", point, dir_deg]` moves the player (lifts).
- `"traffic"`: street traffic. `road` (tile rectangle), `cross` (tile columns
  of each zebra crossing), `cycle` (`[drive_s, walk_s]`), `vehicles` (world
  `x`, `y`, `dir`, `kind` of `van` or `truck`, `color`) and `parked` (`at`,
  `dir` in degrees). Civilians wait for the walk signal; drivers brake.
- `"floors"`: extra floor tiles, e.g. `{"a": "asphalt", "z": "asphalt_cross"}`.
  Tile `m` is a market table and `k` an unseen blocker (under parked vehicles).
- `"cam_x"`: clamp the camera's x in metres so the map edge stays off screen.
- Props `lanterns` (`[from, "lanterns", to, colour]`) and `viaduct`.
- `"terminals"`: `at` (a wall tile), `label`, `hold`, then either
  `objective` (completes it) or `do` (a list of actions).
- `"pickups"`: `kind` is `ammo`, `gel`, `shard`, `key` or `item`.
- `"objectives"`: done in order. `kind` is `terminal`, `pickup`, `reach`,
  `flag` or `exit`.
- `"events"`: `{"on": trigger, "do": [actions]}`. Triggers: `start`,
  `near:<point>:<radius>`, `obj:<id>`, `hack:<id>`, `pickup:<id>`,
  `flag:<name>`, `alert`, `boss_down`, `choice:<key>`. Actions include
  `radio`, `link`, `hint`, `unlock`, `lock`, `spawn`, `give`, `off`, `tense`,
  `timer`, `strobe`, `checkpoint`, `flag`, `if`, `choice`, `music`, `finish`.
  `src/stage/stage.gd` (`_do`) is the full list.

Angles are degrees: 0 east, 90 south, 180 west, -90 north.

## Checking a stage

```sh
python3 tools/maps/s3.py        # regenerate
tools/validate.sh 3             # the bot plays it and reports
godot --path . -- --stage=3 --nointro --god     # walk around it yourself
```
