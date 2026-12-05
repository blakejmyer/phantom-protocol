class_name Traffic
extends Node3D
## Street traffic for daytime stages: kei vans and kei trucks that keep to
## their lane, stop for the crossing signal and brake for anyone in the road,
## plus the pedestrian signals themselves. Parked vehicles live here too.
##
## Stage data:
##   "traffic": {
##     "road": [x0, y0, x1, y1],          tiles covered by the carriageway
##     "cross": [[x0, x1], ...],          tile columns of each zebra crossing
##     "cycle": [drive_s, walk_s],
##     "vehicles": [{"y": world_y, "dir": 1, "x": world_x, "kind": "van", "color": "white"}],
##     "parked": [{"at": [tx, ty], "dir": deg, "kind": "truck", "color": "blue", "load": true}],
##   }

const PAINT := {
	"white": Color(0.86, 0.87, 0.84), "silver": Color(0.62, 0.66, 0.67), "green": Color(0.55, 0.68, 0.58),
	"blue": Color(0.42, 0.56, 0.68), "yellow": Color(0.86, 0.72, 0.30), "red": Color(0.68, 0.30, 0.26),
	"teal": Color(0.30, 0.52, 0.52), "cream": Color(0.84, 0.79, 0.64),
}
const GAP := 1.6          # all-red seconds between the two phases
const CRUISE := 7.5

var stage: Node
var level: Level
var road := Rect2()
var cross: Array = []      # [x0, x1] in metres
var drive_s := 13.0
var walk_s := 9.0
var cars: Array = []       # dictionaries, see _add
var _t := 0.0
var _signals: Array = []   # [walk_mesh, stop_mesh]


func init(s: Node, lv: Level, def: Dictionary) -> void:
	stage = s
	level = lv
	var r: Array = def.get("road", [0, 0, 0, 0])
	road = Rect2(r[0] * Level.T, r[1] * Level.T, (r[2] - r[0] + 1) * Level.T, (r[3] - r[1] + 1) * Level.T)
	for c in def.get("cross", []):
		cross.append([c[0] * Level.T, (c[1] + 1) * Level.T])
	var cyc: Array = def.get("cycle", [13.0, 9.0])
	drive_s = cyc[0]
	walk_s = cyc[1]
	for v in def.get("vehicles", []):
		_add(v, false)
	for v in def.get("parked", []):
		_add(v, true)
	for c in cross:
		for corner in [Vector2(c[0] - 0.5, road.position.y - 0.5), Vector2(c[1] + 0.5, road.end.y + 0.5)]:
			_add_signal(corner)
	_show_signals()


func in_road(p: Vector2) -> bool:
	return road.has_point(p)


func cars_go() -> bool:
	return _t < drive_s


func can_walk() -> bool:
	return _t > drive_s + GAP and _t < drive_s + GAP + walk_s


func _period() -> float:
	return drive_s + GAP + walk_s + GAP + 3.0


func _add(def: Dictionary, parked: bool) -> void:
	var kind: String = def.get("kind", "van")
	var node := Node3D.new()
	add_child(node)
	var col: Color = PAINT.get(def.get("color", "white"), PAINT["white"])
	node.add_child(build(kind, col, def.get("load", kind == "truck"), level.make_actor_mat()))
	var car := {"node": node, "kind": kind, "parked": parked, "v": 0.0, "dir": 1, "len": 3.3, "wid": 1.5,
		"pos": Vector2.ZERO, "ang": 0.0, "blocked": 0.0, "horn": 0.0}
	if parked:
		car["pos"] = level._at(def["at"]) + Vector2(def.get("dx", 0.0), def.get("dy", 0.0))
		car["ang"] = deg_to_rad(float(def.get("dir", 0.0)))
	else:
		car["dir"] = int(def.get("dir", 1))
		car["pos"] = Vector2(float(def.get("x", 0.0)), float(def["y"]))
		car["ang"] = 0.0 if car["dir"] > 0 else PI
		car["v"] = CRUISE
		car["cruise"] = CRUISE * float(def.get("speed", 1.0))
	cars.append(car)
	_place(car)


func _place(car: Dictionary) -> void:
	var n: Node3D = car["node"]
	n.position = Vector3(car["pos"].x, 0, car["pos"].y)
	n.rotation.y = -car["ang"]


func tick(dt: float) -> void:
	var was_walk := can_walk()
	_t = fmod(_t + dt, _period())
	if was_walk != can_walk():
		_show_signals()
		if can_walk():
			for c in cross:
				Snd.play_at("blip", Vector2((c[0] + c[1]) * 0.5, road.get_center().y), 30.0, -10.0, 1.4)
	var bodies: Array = [stage.player]
	bodies.append_array(stage.civs)
	for g in stage.guards:
		if not g.is_down():
			bodies.append(g)
	var x_min := -9.0
	var x_max := level.w * Level.T + 9.0
	for car in cars:
		if car["parked"]:
			_shove(car)
			continue
		var d: int = car["dir"]
		var pos: Vector2 = car["pos"]
		var front: float = pos.x + d * float(car["len"]) * 0.5
		var want: float = car["cruise"]
		if not cars_go():
			for c in cross:
				var line: float = (c[0] - 1.0) if d > 0 else (c[1] + 1.0)
				var gap: float = (line - front) * d
				if gap > -0.6 and gap < 14.0:
					want = minf(want, maxf(gap, 0.0) * 1.3)
		var human := false
		for b in bodies:
			var rel: float = (b.pos.x - front) * d
			if rel > -0.4 and rel < 7.0 and absf(b.pos.y - pos.y) < 1.5:
				want = minf(want, maxf(rel - 1.3, 0.0) * 1.6)
				if b == stage.player and rel < 3.0:
					human = true
		for o in cars:
			if o == car or o["parked"] or o["dir"] != d:
				continue
			var rel: float = (o["pos"].x - o["dir"] * o["len"] * 0.5 - front) * d
			if rel > -1.0 and rel < 9.0:
				want = minf(want, maxf(rel - 1.6, 0.0) * 1.4)
		var v: float = car["v"]
		v = move_toward(v, want, (14.0 if want < v else 3.5) * dt)
		car["v"] = v
		pos.x += v * d * dt
		if pos.x > x_max:
			pos.x = x_min
		elif pos.x < x_min:
			pos.x = x_max
		car["pos"] = pos
		# a driver held up by the player leans on the horn
		car["horn"] = maxf(car["horn"] - dt, 0.0)
		if human and v < 0.5 and cars_go():
			car["blocked"] += dt
			if car["blocked"] > 1.4 and car["horn"] <= 0.0:
				car["horn"] = 3.5
				Snd.play_at("horn", pos, 34.0, -3.0, 1.0 if car["kind"] == "van" else 0.85)
				stage.emit_noise(pos, 7.0, "knock", null)
		else:
			car["blocked"] = 0.0
		_place(car)
		_shove(car)


## Nobody walks through a vehicle: push the player out of its footprint.
func _shove(car: Dictionary) -> void:
	var p: Player = stage.player
	var rel: Vector2 = (p.pos - car["pos"]).rotated(-car["ang"])
	var hx: float = car["len"] * 0.5 + p.radius
	var hy: float = car["wid"] * 0.5 + p.radius
	if absf(rel.x) >= hx or absf(rel.y) >= hy:
		return
	var px := hx - absf(rel.x)
	var py := hy - absf(rel.y)
	if py < px or not car["parked"]:
		rel.y = signf(rel.y if rel.y != 0.0 else 1.0) * hy
	else:
		rel.x = signf(rel.x if rel.x != 0.0 else 1.0) * hx
	var np: Vector2 = car["pos"] + rel.rotated(car["ang"])
	p.pos = level._push_out(np, p.radius, p.crouched)


# ------------------------------------------------------------- signals ----

func _add_signal(at: Vector2) -> void:
	var mb := MeshBuf.new()
	var w := Tex.uv("white")
	var c := Vector3(at.x, 0, at.y)
	var steel := Color(0.36, 0.40, 0.40)
	mb.cube(c + Vector3(0, 1.5, 0), Vector3(0.05, 1.5, 0.05), steel, w)
	mb.cube(c + Vector3(0, 2.75, 0), Vector3(0.16, 0.36, 0.16), Color(0.12, 0.14, 0.14), w)
	add_child(mb.instance(level.make_actor_mat()))
	var pair: Array = []
	for i in 2:
		var lamp := MeshBuf.new()
		lamp.cube(c + Vector3(0, 2.58 + i * 0.32, 0), Vector3(0.175, 0.12, 0.175), Color.WHITE, w)
		var m := lamp.solid().instance(Fx.emit_mat(Color(0.3, 1.0, 0.75) if i == 0 else Color(1.0, 0.25, 0.2)))
		add_child(m)
		pair.append(m)
	_signals.append(pair)


func _show_signals() -> void:
	for pair in _signals:
		pair[0].visible = can_walk()
		pair[1].visible = not can_walk()


# -------------------------------------------------------------- models ----

## A kei van or kei truck facing +X, about 3.3 m long and 1.5 m wide.
static func build(kind: String, col: Color, loaded: bool, mat: Material) -> MeshInstance3D:
	var mb := MeshBuf.new()
	var w := Tex.uv("white")
	var dark := Color(0.09, 0.11, 0.12)
	var glass := Color(0.16, 0.26, 0.30)
	var trim := Color(0.22, 0.24, 0.25)
	var roof := col.lightened(0.12)
	# wheels
	for sx in [-1.05, 1.05]:
		for sz in [-0.68, 0.68]:
			mb.cube(Vector3(sx, 0.27, sz), Vector3(0.27, 0.27, 0.11), dark, w)
			mb.cube(Vector3(sx, 0.27, sz + signf(sz) * 0.115), Vector3(0.12, 0.12, 0.01), Color(0.55, 0.57, 0.56), w)
	# chassis and bumpers
	mb.cube(Vector3(0, 0.36, 0), Vector3(1.62, 0.10, 0.70), trim, w)
	mb.cube(Vector3(1.63, 0.40, 0), Vector3(0.05, 0.11, 0.72), trim, w)
	mb.cube(Vector3(-1.63, 0.40, 0), Vector3(0.05, 0.11, 0.72), trim, w)
	if kind == "truck":
		# cab over the front axle
		mb.cube(Vector3(1.08, 1.08, 0), Vector3(0.54, 0.64, 0.72), col, w, roof)
		mb.cube(Vector3(1.625, 1.36, 0), Vector3(0.012, 0.25, 0.62), glass, w)
		for sz in [-0.725, 0.725]:
			mb.cube(Vector3(1.16, 1.36, sz), Vector3(0.36, 0.23, 0.012), glass, w)
			mb.cube(Vector3(1.50, 1.20, sz * 1.12), Vector3(0.04, 0.09, 0.05), dark, w)
		# flat bed with drop sides
		mb.cube(Vector3(-0.56, 0.60, 0), Vector3(1.08, 0.06, 0.72), trim.lightened(0.15), w)
		for sz in [-0.71, 0.71]:
			mb.cube(Vector3(-0.56, 0.80, sz), Vector3(1.08, 0.15, 0.025), col, w, roof)
		mb.cube(Vector3(-1.62, 0.80, 0), Vector3(0.025, 0.15, 0.72), col, w, roof)
		mb.cube(Vector3(0.50, 0.98, 0), Vector3(0.03, 0.33, 0.70), trim, w)
		if loaded:
			mb.cube(Vector3(-0.05, 0.98, -0.28), Vector3(0.36, 0.32, 0.34), Color(0.62, 0.50, 0.32), w, Color(0.70, 0.58, 0.38))
			mb.cube(Vector3(-0.85, 0.90, 0.22), Vector3(0.40, 0.24, 0.40), Color(0.30, 0.46, 0.60), w, Color(0.36, 0.54, 0.70))
			mb.cube(Vector3(-0.90, 1.28, 0.20), Vector3(0.28, 0.14, 0.28), Color(0.70, 0.36, 0.28), w)
			mb.cube(Vector3(-0.10, 0.84, 0.42), Vector3(0.30, 0.18, 0.20), Color(0.45, 0.62, 0.40), w)
	else:
		# one tall box, nose nearly flat
		mb.cube(Vector3(-0.04, 1.10, 0), Vector3(1.56, 0.66, 0.72), col, w, roof)
		mb.cube(Vector3(0.02, 1.80, 0), Vector3(1.40, 0.04, 0.64), roof, w)
		mb.cube(Vector3(1.525, 1.40, 0), Vector3(0.012, 0.24, 0.62), glass, w)
		mb.cube(Vector3(-1.605, 1.42, 0), Vector3(0.012, 0.20, 0.56), glass, w)
		for sz in [-0.725, 0.725]:
			mb.cube(Vector3(0.98, 1.40, sz), Vector3(0.38, 0.22, 0.012), glass, w)
			mb.cube(Vector3(-0.42, 1.40, sz), Vector3(0.86, 0.20, 0.012), glass, w)
			mb.cube(Vector3(-0.05, 0.86, sz), Vector3(1.50, 0.045, 0.014), col.darkened(0.35), w)
			mb.cube(Vector3(0.32, 1.02, sz), Vector3(0.012, 0.52, 0.014), col.darkened(0.3), w)
			mb.cube(Vector3(1.42, 1.22, sz * 1.12), Vector3(0.04, 0.09, 0.05), dark, w)
	# lamps and the yellow kei plates
	var nose := 1.64 if kind == "truck" else 1.535
	for sz in [-0.5, 0.5]:
		mb.cube(Vector3(nose, 0.72, sz), Vector3(0.012, 0.09, 0.13), Color(1.0, 0.97, 0.82), w)
		mb.cube(Vector3(-1.64 if kind == "truck" else -1.61, 0.72, sz), Vector3(0.012, 0.09, 0.10), Color(0.85, 0.22, 0.18), w)
	mb.cube(Vector3(1.69, 0.42, 0), Vector3(0.012, 0.08, 0.17), Color(0.95, 0.80, 0.22), w)
	mb.cube(Vector3(-1.69, 0.42, 0), Vector3(0.012, 0.08, 0.17), Color(0.95, 0.80, 0.22), w)
	var mi := mb.instance(mat)
	# soft contact shadow
	var sh := Fx.blob_shadow()
	sh.scale = Vector3(3.4, 1.0, 1.9)
	mi.add_child(sh)
	return mi


## The crew's own van, facing +X. Seen from outside only.
static func build_crew_van(mat: Material) -> MeshInstance3D:
	var mb := MeshBuf.new()
	var w := Tex.uv("white")
	var body := Color(0.33, 0.43, 0.40)
	var roof := Color(0.40, 0.50, 0.47)
	var dark := Color(0.04, 0.045, 0.05)
	var glass := Color(0.10, 0.18, 0.22)
	# faces +X: cab forward, tall box behind
	mb.cube(Vector3(-0.3, 1.45, 0), Vector3(2.5, 0.95, 1.05), body, w, roof)
	mb.cube(Vector3(2.5, 1.20, 0), Vector3(0.36, 0.66, 1.03), body, w, roof)
	mb.cube(Vector3(2.87, 1.52, 0), Vector3(0.012, 0.30, 0.90), glass, w)
	mb.cube(Vector3(0, 0.42, 0), Vector3(2.85, 0.10, 1.02), dark, w)
	for sz in [-1.06, 1.06]:
		mb.cube(Vector3(2.3, 1.55, sz), Vector3(0.42, 0.26, 0.012), glass, w)
		mb.cube(Vector3(-0.3, 0.88, sz), Vector3(2.4, 0.03, 0.012), Color(0.75, 0.42, 0.12), w)
		for sx in [-1.75, 1.95]:
			mb.cube(Vector3(sx, 0.40, sz * 0.93), Vector3(0.40, 0.40, 0.13), dark, w)
	mb.cube(Vector3(-0.2, 2.44, 0), Vector3(0.55, 0.05, 0.55), roof.lightened(0.1), w)
	mb.cube(Vector3(-2.3, 3.0, 0.6), Vector3(0.03, 0.6, 0.03), dark, w)
	for sz in [-0.7, 0.7]:
		mb.cube(Vector3(2.88, 0.85, sz), Vector3(0.012, 0.08, 0.2), Color(1.0, 0.98, 0.85), w)
		mb.cube(Vector3(-2.82, 0.9, sz), Vector3(0.012, 0.1, 0.16), Color(1.0, 0.16, 0.12), w)
	return mb.instance(mat)
