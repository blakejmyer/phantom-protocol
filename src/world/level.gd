class_name Level
extends Node3D
## A stage's world: parses the two-characters-per-tile map, builds low-poly
## geometry with baked vertex light, and answers every spatial question the
## actors ask (collision, line of sight, paths, light, noise surfaces).
## All gameplay runs on the XZ plane as Vector2(x, z).

const T := 2.0
const WALL_H := 3.0
const LOW_H := 1.2

enum { C_VOID, C_OPEN, C_WALL, C_LOW, C_GLASS, C_VENT, C_DOOR, C_PIT }
enum { R_VISION, R_BULLET, R_LIGHT }
enum { N_QUIET, N_GRATE, N_PUDDLE }

const SUN_DIR := Vector3(-0.35, 0.62, 0.70)

var w := 0
var h := 0
var theme := {}
var theme_name := ""
var chars := PackedStringArray()   # terrain char per tile
var cls := PackedByteArray()
var noise_kind := PackedByteArray()
var markers := {}                  # String -> Vector2i
var doors := {}                    # tile index -> door dict
var lights: Array = []             # static lights {p: Vector3, c: Vector3, r: float}
var world_mat: ShaderMaterial
var actor_mats: Array = []
var astar := AStarGrid2D.new()
var astar_p := AStarGrid2D.new()
var mount_dirs := {}               # tile index -> face direction for wall mounts
var actors: Array = []             # nodes that open doors (set by Stage)
var focus := Vector3.ZERO          # camera target, for dynamic light selection

var custom_floors := {}
var _tile_lights := {}
var _lcache := {}
var _dyn: Array = []
var _mb := MeshBuf.new()
var _rain: MeshInstance3D
var _rain_mat: ShaderMaterial
var _rng := RandomNumberGenerator.new()
var _props: Array = []
var _signs: Array = []


# ------------------------------------------------------------------ build --

func build(data: Dictionary) -> void:
	theme_name = data.get("theme", "street")
	theme = Themes.DATA[theme_name].duplicate()
	if G.debug.has("zoom"):
		theme["fog_near"] *= float(G.debug["zoom"]) * 1.2
		theme["fog_far"] *= float(G.debug["zoom"]) * 1.4
	for k in data.get("theme_override", {}):
		theme[k] = data["theme_override"][k]
	_rng.seed = hash(String(data.get("code", "x")))
	custom_floors = data.get("floors", {})
	_parse(data["map"])
	# named points (any length) declared beside the map
	var pts: Dictionary = data.get("points", {})
	for k in pts:
		markers[k] = Vector2i(int(pts[k][0]), int(pts[k][1]))
	_setup_materials()
	_collect_auto_lights()
	for l in data.get("lights", []):
		var hgt: float = l[4] if l.size() > 4 else 3.2
		add_light(_at(l[0]), hgt, Themes.light_color(l[1]), l[2], l[3])
	for t in data.get("terminals", []):
		var tt := tile(_at(t["at"]))
		var fd: Vector2i = DIRS[_face_dir(tt.x, tt.y)]
		add_light(center(tt) + Vector2(fd) * 1.5, 1.3, Color(0.35, 0.95, 0.82), 4.5, 0.6)
	_props = data.get("props", [])
	for p in _props:
		_prop_lights(p)
	_index_lights()
	_build_static()
	for p in _props:
		_build_prop(p)
	_auto_decor()
	_street_dress()
	bake(_mb)
	var mi := _mb.instance(world_mat)
	mi.name = "World"
	add_child(mi)
	_build_doors()
	_build_astar()
	_build_env()
	if data.has("backdrop"):
		var bd := Backdrop.new()
		add_child(bd)
		bd.init(self, data)
	for s in _signs:
		add_child(s)


func _parse(rows: Array) -> void:
	h = rows.size()
	w = 0
	for r in rows:
		w = maxi(w, (String(r).length() + 1) / 2)
	chars.resize(w * h)
	cls.resize(w * h)
	noise_kind.resize(w * h)
	for y in h:
		var row := String(rows[y]).rpad(w * 2)
		for x in w:
			var ch := row[x * 2]
			var mk := row[x * 2 + 1]
			var i := y * w + x
			chars[i] = ch
			cls[i] = _class_of(ch)
			noise_kind[i] = N_GRATE if ch == "%" else (N_PUDDLE if ch == "~" else N_QUIET)
			if mk != " ":
				assert(not markers.has(mk), "duplicate marker '%s'" % mk)
				markers[mk] = Vector2i(x, y)


static func _class_of(ch: String) -> int:
	match ch:
		" ":
			return C_VOID
		".", ",", ":", ";", "%", "~":
			return C_OPEN
		"#", "W", "M", "H", "B", "C", "v", "S", "t":
			return C_WALL
		"=", "x", "c", "d", "p", "q", "s", "m", "k":
			return C_LOW
		"G":
			return C_GLASS
		"^":
			return C_VENT
		"D", "L":
			return C_DOOR
		"w", "_":
			return C_PIT
	return C_OPEN


func _setup_materials() -> void:
	world_mat = ShaderMaterial.new()
	world_mat.shader = load("res://shaders/world.gdshader")
	world_mat.set_shader_parameter("atlas", Tex.texture)
	world_mat.set_shader_parameter("fog_color", theme["fog"])
	world_mat.set_shader_parameter("fog_near", theme["fog_near"])
	world_mat.set_shader_parameter("fog_far", theme["fog_far"])
	world_mat.set_shader_parameter("wet", theme["wet"])


## A material for one character (each actor owns one so it can be tinted).
func make_actor_mat(xray := Color(0, 0, 0, 0)) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/actor.gdshader")
	m.set_shader_parameter("atlas", Tex.texture)
	m.set_shader_parameter("fog_color", theme["fog"])
	m.set_shader_parameter("fog_near", theme["fog_near"])
	m.set_shader_parameter("fog_far", theme["fog_far"])
	if xray.a > 0.0:
		var x := ShaderMaterial.new()
		x.shader = load("res://shaders/xray.gdshader")
		x.set_shader_parameter("color", Color(xray.r, xray.g, xray.b))
		x.render_priority = 1
		m.next_pass = x
	return m


# ------------------------------------------------------------- map access --

func inside(tx: int, ty: int) -> bool:
	return tx >= 0 and ty >= 0 and tx < w and ty < h


func cls_at(tx: int, ty: int) -> int:
	if tx < 0 or ty < 0 or tx >= w or ty >= h:
		return C_VOID
	return cls[ty * w + tx]


func char_at(tx: int, ty: int) -> String:
	if tx < 0 or ty < 0 or tx >= w or ty >= h:
		return " "
	return chars[ty * w + tx]


func tile(p: Vector2) -> Vector2i:
	return Vector2i(floori(p.x / T), floori(p.y / T))


func center(t: Vector2i) -> Vector2:
	return Vector2((t.x + 0.5) * T, (t.y + 0.5) * T)


func has_marker(m: String) -> bool:
	return markers.has(m)


func mtile(m: String) -> Vector2i:
	assert(markers.has(m), "unknown marker '%s'" % m)
	return markers[m]


func mpos(m: String) -> Vector2:
	return center(mtile(m))


## Accepts a marker name or an [x, y] tile pair.
func _at(v: Variant) -> Vector2:
	if v is String:
		return mpos(v)
	if v is Vector2:
		return v
	return center(Vector2i(int(v[0]), int(v[1])))


func to3(p: Vector2, y := 0.0) -> Vector3:
	return Vector3(p.x, y, p.y)


func walkable(tx: int, ty: int) -> bool:
	return cls_at(tx, ty) == C_OPEN


func floor_noise(p: Vector2) -> int:
	var t := tile(p)
	if not inside(t.x, t.y):
		return N_QUIET
	return noise_kind[t.y * w + t.x]


func blocks_move(tx: int, ty: int, crouched_player := false) -> bool:
	var c := cls_at(tx, ty)
	if c == C_OPEN:
		return false
	if c == C_DOOR:
		var d: Dictionary = doors.get(ty * w + tx, {})
		return d.is_empty() or d["open"] < 0.55
	if c == C_VENT:
		return not crouched_player
	return true


# ---------------------------------------------------------------- queries --

## Distance travelled from o along unit dir d until something blocks, up to max_d.
## low_blocks: low cover hides the target (it is crouched), unless the viewer
## is right up against that cover and can look over it.
func ray(o: Vector2, d: Vector2, max_d: float, mode: int, low_blocks := false) -> float:
	var tx := floori(o.x / T)
	var ty := floori(o.y / T)
	var sx := 1 if d.x > 0.0 else -1
	var sy := 1 if d.y > 0.0 else -1
	var tdx := absf(T / d.x) if absf(d.x) > 1e-6 else INF
	var tdy := absf(T / d.y) if absf(d.y) > 1e-6 else INF
	var tmx := INF
	var tmy := INF
	if absf(d.x) > 1e-6:
		tmx = ((tx + 1) * T - o.x) / d.x if d.x > 0.0 else (tx * T - o.x) / d.x
	if absf(d.y) > 1e-6:
		tmy = ((ty + 1) * T - o.y) / d.y if d.y > 0.0 else (ty * T - o.y) / d.y
	var dist := 0.0
	for _i in 256:
		if tmx < tmy:
			dist = tmx
			tmx += tdx
			tx += sx
		else:
			dist = tmy
			tmy += tdy
			ty += sy
		if dist >= max_d:
			return max_d
		var c := cls_at(tx, ty)
		match c:
			C_OPEN, C_PIT:
				pass
			C_WALL, C_VENT:
				return dist
			C_VOID:
				if mode != R_LIGHT:
					return dist
			C_DOOR:
				if mode != R_LIGHT:
					var dd: Dictionary = doors.get(ty * w + tx, {})
					if dd.is_empty() or dd["open"] < 0.5:
						return dist
			C_GLASS:
				if mode == R_BULLET:
					return dist
			C_LOW:
				if mode == R_VISION and low_blocks and dist > 1.0:
					return dist
	return max_d


func los(a: Vector2, b: Vector2, low_blocks := false) -> bool:
	var d := b - a
	var l := d.length()
	if l < 0.05:
		return true
	return ray(a, d / l, l, R_VISION, low_blocks) >= l - 0.01


func clear_shot(a: Vector2, b: Vector2) -> bool:
	var d := b - a
	var l := d.length()
	if l < 0.05:
		return true
	return ray(a, d / l, l, R_BULLET) >= l - 0.01


## Slide a circle through the grid.
func move_circle(p: Vector2, delta: Vector2, r: float, crouched_player := false) -> Vector2:
	var steps := maxi(1, ceili(delta.length() / (r * 0.8)))
	var d := delta / steps
	for _i in steps:
		p += d
		p = _push_out(p, r, crouched_player)
		p = _push_out(p, r, crouched_player)
	return p


func _push_out(p: Vector2, r: float, cp: bool) -> Vector2:
	var tx0 := floori((p.x - r) / T)
	var tx1 := floori((p.x + r) / T)
	var ty0 := floori((p.y - r) / T)
	var ty1 := floori((p.y + r) / T)
	for ty in range(ty0, ty1 + 1):
		for tx in range(tx0, tx1 + 1):
			if not blocks_move(tx, ty, cp):
				continue
			var cx := clampf(p.x, tx * T, (tx + 1) * T)
			var cy := clampf(p.y, ty * T, (ty + 1) * T)
			var dv := p - Vector2(cx, cy)
			var l := dv.length()
			if l >= r:
				continue
			if l > 0.0001:
				p += dv / l * (r - l)
			else:
				# centre is inside the tile: leave through the nearest edge
				var ex := minf(p.x - tx * T, (tx + 1) * T - p.x)
				var ey := minf(p.y - ty * T, (ty + 1) * T - p.y)
				if ex < ey:
					p.x = tx * T - r if p.x - tx * T < T * 0.5 else (tx + 1) * T + r
				else:
					p.y = ty * T - r if p.y - ty * T < T * 0.5 else (ty + 1) * T + r
	return p


func nearest_open(p: Vector2) -> Vector2i:
	var t := tile(p)
	if inside(t.x, t.y) and not astar.is_point_solid(t):
		return t
	for rad in range(1, 8):
		var best := Vector2i(-1, -1)
		var bd := INF
		for y in range(t.y - rad, t.y + rad + 1):
			for x in range(t.x - rad, t.x + rad + 1):
				if inside(x, y) and not astar.is_point_solid(Vector2i(x, y)):
					var dd := center(Vector2i(x, y)).distance_squared_to(p)
					if dd < bd:
						bd = dd
						best = Vector2i(x, y)
		if best.x >= 0:
			return best
	return t


## Walking route between two world points, as tile centres ending at b.
func path(a: Vector2, b: Vector2) -> PackedVector2Array:
	var ta := nearest_open(a)
	var tb := nearest_open(b)
	var pts := astar.get_point_path(ta, tb, true)
	if pts.size() > 0 and tile(b) == tb:
		pts[pts.size() - 1] = b
	return pts


func path_len(a: Vector2, b: Vector2) -> float:
	var pts := path(a, b)
	if pts.is_empty():
		return INF
	var l := a.distance_to(pts[0])
	for i in range(1, pts.size()):
		l += pts[i - 1].distance_to(pts[i])
	return l


func reachable(a: Vector2, b: Vector2) -> bool:
	var ta := nearest_open(a)
	var tb := nearest_open(b)
	var pts := astar.get_point_path(ta, tb, false)
	return pts.size() > 0


## True when a circle can walk straight from a to b (used to smooth paths).
func walk_clear(a: Vector2, b: Vector2, r := 0.3) -> bool:
	var d := b - a
	var l := d.length()
	if l < 0.05:
		return true
	d /= l
	var side := Vector2(-d.y, d.x) * r
	var steps := ceili(l / 0.5)
	for i in range(steps + 1):
		var p := a + d * (l * float(i) / steps)
		for o in [side, -side]:
			var t := tile(p + o)
			if blocks_move(t.x, t.y) and cls_at(t.x, t.y) != C_DOOR:
				return false
	return true


func _build_astar() -> void:
	astar.region = Rect2i(0, 0, w, h)
	astar.cell_size = Vector2(T, T)
	astar.offset = Vector2(T * 0.5, T * 0.5)
	astar.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	astar.update()
	for y in h:
		for x in w:
			var c := cls[y * w + x]
			var solid := c != C_OPEN
			if c == C_DOOR:
				solid = doors[y * w + x]["locked"]
				astar.set_point_weight_scale(Vector2i(x, y), 1.6)
			astar.set_point_solid(Vector2i(x, y), solid)
	# the player's own grid also crawls through vents (used by the test bot
	# and by the level validator)
	astar_p.region = astar.region
	astar_p.cell_size = astar.cell_size
	astar_p.offset = astar.offset
	astar_p.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	astar_p.update()
	for y in h:
		for x in w:
			var c := cls[y * w + x]
			var solid := c != C_OPEN and c != C_VENT
			if c == C_DOOR:
				solid = doors[y * w + x]["locked"]
			astar_p.set_point_solid(Vector2i(x, y), solid)


func player_path(a: Vector2, b: Vector2) -> PackedVector2Array:
	var ta := tile(a)
	var tb := tile(b)
	if not inside(tb.x, tb.y) or astar_p.is_point_solid(tb):
		tb = nearest_open(b)
	if not inside(ta.x, ta.y) or astar_p.is_point_solid(ta):
		ta = nearest_open(a)
	return astar_p.get_point_path(ta, tb, true)


# ------------------------------------------------------------------ doors --

func _build_doors() -> void:
	for y in h:
		for x in w:
			if cls[y * w + x] != C_DOOR:
				continue
			var locked := chars[y * w + x] == "L"
			# panels slide along x when walls stand to the east and west
			var along_x := cls_at(x - 1, y) != C_OPEN and cls_at(x + 1, y) != C_OPEN
			var d := {"tile": Vector2i(x, y), "locked": locked, "open": 0.0, "along_x": along_x, "nodes": [], "was_locked": locked, "hold": 0.0}
			var c := Vector3((x + 0.5) * T, 0, (y + 0.5) * T)
			for side in 2:
				var mb := MeshBuf.new()
				var half := Vector3(0.5, 1.2, 0.14) if along_x else Vector3(0.14, 1.2, 0.5)
				var off := (Vector3(-0.5, 0, 0) if side == 0 else Vector3(0.5, 0, 0)) if along_x else (Vector3(0, 0, -0.5) if side == 0 else Vector3(0, 0, 0.5))
				var tex := Tex.uv("door_locked" if locked else "door")
				var hr := Rect2(tex.position + Vector2(tex.size.x * 0.5 * side, 0), Vector2(tex.size.x * 0.5, tex.size.y))
				var pc := c + off + Vector3(0, 1.2, 0)
				mb.box(pc - half, pc + half, hr, Tex.uv("door_top"))
				bake(mb)
				var mi := mb.instance(world_mat)
				add_child(mi)
				d["nodes"].append(mi)
			doors[y * w + x] = d


func door_at(t: Vector2i) -> Dictionary:
	return doors.get(t.y * w + t.x, {})


func set_locked(marker: String, locked: bool) -> void:
	var t := mtile(marker)
	var d: Dictionary = doors.get(t.y * w + t.x, {})
	if d.is_empty():
		return
	d["locked"] = locked
	astar.set_point_solid(t, locked)
	astar_p.set_point_solid(t, locked)
	_retexture_door(d)


func _retexture_door(d: Dictionary) -> void:
	# rebuild the panels with the matching texture
	var t: Vector2i = d["tile"]
	var c := Vector3((t.x + 0.5) * T, 0, (t.y + 0.5) * T)
	var along_x: bool = d["along_x"]
	for side in 2:
		var mb := MeshBuf.new()
		var half := Vector3(0.5, 1.2, 0.14) if along_x else Vector3(0.14, 1.2, 0.5)
		var off := (Vector3(-0.5, 0, 0) if side == 0 else Vector3(0.5, 0, 0)) if along_x else (Vector3(0, 0, -0.5) if side == 0 else Vector3(0, 0, 0.5))
		var tex := Tex.uv("door_locked" if d["locked"] else "door")
		var hr := Rect2(tex.position + Vector2(tex.size.x * 0.5 * side, 0), Vector2(tex.size.x * 0.5, tex.size.y))
		var pc := c + off + Vector3(0, 1.2, 0)
		mb.box(pc - half, pc + half, hr, Tex.uv("door_top"))
		bake(mb)
		var mi: MeshInstance3D = d["nodes"][side]
		mi.mesh = mb.commit()


func _update_doors(delta: float) -> void:
	for key in doors:
		var d: Dictionary = doors[key]
		var want := 0.0
		if not d["locked"]:
			var c := center(d["tile"])
			for a in actors:
				if is_instance_valid(a) and a.opens_doors() and a.pos.distance_squared_to(c) < 6.3:
					want = 1.0
					break
		if want > 0.5:
			d["hold"] = 0.6
		elif d["hold"] > 0.0:
			d["hold"] -= delta
			want = 1.0
		var prev: float = d["open"]
		d["open"] = move_toward(prev, want, delta * 3.5)
		if d["open"] != prev:
			if prev == 0.0 or (prev == 1.0 and want < 0.5):
				Snd.play_at("door", center(d["tile"]), 14.0, -6.0)
			var s: float = d["open"] * 0.93
			var n0: MeshInstance3D = d["nodes"][0]
			var n1: MeshInstance3D = d["nodes"][1]
			if d["along_x"]:
				n0.position.x = -s
				n1.position.x = s
			else:
				n0.position.z = -s
				n1.position.z = s


# ----------------------------------------------------------------- lights --

func add_light(p: Vector2, height: float, c: Color, radius: float, intensity: float) -> void:
	lights.append({"p": Vector3(p.x, height, p.y), "c": Vector3(c.r, c.g, c.b) * intensity, "r": radius})


func _index_lights() -> void:
	_tile_lights.clear()
	for i in lights.size():
		var l: Dictionary = lights[i]
		var p: Vector3 = l["p"]
		var r: float = l["r"]
		for ty in range(floori((p.z - r) / T), floori((p.z + r) / T) + 1):
			for tx in range(floori((p.x - r) / T), floori((p.x + r) / T) + 1):
				var key := ty * 4096 + tx
				if not _tile_lights.has(key):
					_tile_lights[key] = PackedInt32Array()
				_tile_lights[key].append(i)


func _light_sum(p: Vector3, n: Vector3, shadows := true) -> Vector3:
	var out := Vector3.ZERO
	var key := floori((p.z + n.z * 0.05) / T) * 4096 + floori((p.x + n.x * 0.05) / T)
	if not _tile_lights.has(key):
		return out
	var p2 := Vector2(p.x + n.x * 0.1, p.z + n.z * 0.1)
	for li in _tile_lights[key]:
		var l: Dictionary = lights[li]
		var lp: Vector3 = l["p"]
		var d := lp - p
		var r: float = l["r"]
		var dd := d.length_squared()
		if dd >= r * r:
			continue
		var dist := sqrt(dd)
		var att := 1.0 - dd / (r * r)
		att *= att
		var nd := 1.0
		if dist > 0.01:
			nd = 0.3 + 0.7 * maxf(n.dot(d / dist), 0.0)
		if p.y > lp.y:
			continue
		if shadows:
			var l2 := Vector2(lp.x, lp.z)
			var dv := p2 - l2
			var dl := dv.length()
			if dl > 0.3:
				if ray(l2, dv / dl, dl - 0.2, R_LIGHT) < dl - 0.21:
					continue
		out += l["c"] * (att * nd)
	return out


## Baked light for a surface point (returns linear multiplier, 1.0 = neutral).
func lit(p: Vector3, n: Vector3, wet := false) -> Vector3:
	var key := Vector3i(roundi(p.x * 8.0), roundi(p.y * 8.0) * 8 + roundi(n.y + 1.0) * 3 + roundi(n.x + 1.0), roundi(p.z * 8.0) * 4 + roundi(n.z + 1.0))
	if _lcache.has(key):
		return _lcache[key]
	var amb: Color = theme["ambient"]
	var l := Vector3(amb.r, amb.g, amb.b) * (0.82 + 0.18 * n.y) * AMBIENT_GAIN
	var sun: Color = theme["sun"]
	if sun.r + sun.g + sun.b > 0.0:
		l += Vector3(sun.r, sun.g, sun.b) * (0.25 + 0.75 * maxf(n.dot(SUN_DIR), 0.0)) * 1.6
	l += _light_sum(p, n)
	if n.y > 0.9 and p.y < 0.2:
		# contact shadow where floors meet walls
		var occ := 0
		for o in [Vector2(-0.45, -0.45), Vector2(0.45, -0.45), Vector2(-0.45, 0.45), Vector2(0.45, 0.45)]:
			var c := cls_at(floori((p.x + o.x) / T), floori((p.z + o.y) / T))
			if c == C_WALL or c == C_VOID or c == C_VENT or c == C_DOOR:
				occ += 1
		l *= 1.0 - 0.13 * occ
		if wet:
			# wet ground smears the lights toward the camera
			for k in range(1, 4):
				l += _light_sum(p + Vector3(0, 0, -1.1 * k), n, false) * (0.34 / k)
	elif absf(n.y) < 0.1 and p.y < 0.2:
		l *= 0.8
	_lcache[key] = l
	return l


func bake(mb: MeshBuf) -> void:
	for i in mb.v.size():
		var t := mb.col[i]
		var l := lit(mb.v[i], mb.n[i], t.a > 0.5)
		mb.col[i] = Color(clampf(t.r * l.x * 0.5, 0.0, 1.0), clampf(t.g * l.y * 0.5, 0.0, 1.0), clampf(t.b * l.z * 0.5, 0.0, 1.0), t.a)


## Light at a point on the floor plane, for tinting characters.
func light_at(p: Vector2) -> Color:
	var l := lit(Vector3(snappedf(p.x, 0.5), 1.0, snappedf(p.y, 0.5)), Vector3.UP)
	for d in _dyn:
		var dp: Vector3 = d["p"]
		var r: float = d["r"]
		var dd := Vector2(dp.x, dp.z).distance_squared_to(p)
		if dd < r * r:
			var a := 1.0 - dd / (r * r)
			var c: Color = d["c"]
			l += Vector3(c.r, c.g, c.b) * (a * a * d["k"])
	return Color(l.x, l.y, l.z)


## Dynamic light. ttl < 0 keeps it until removed. Returns the handle.
func add_dyn(p: Vector3, c: Color, r: float, ttl := -1.0) -> Dictionary:
	var d := {"p": p, "c": c, "r": r, "ttl": ttl, "life": ttl, "k": 1.0}
	_dyn.append(d)
	return d


func remove_dyn(d: Dictionary) -> void:
	_dyn.erase(d)


func _update_dyn(delta: float) -> void:
	var i := _dyn.size() - 1
	while i >= 0:
		var d: Dictionary = _dyn[i]
		if d["ttl"] >= 0.0:
			d["life"] -= delta
			d["k"] = clampf(d["life"] / maxf(d["ttl"], 0.001), 0.0, 1.0)
			if d["life"] <= 0.0:
				_dyn.remove_at(i)
		i -= 1
	var list := _dyn.duplicate()
	if list.size() > 8:
		list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return a["p"].distance_squared_to(focus) < b["p"].distance_squared_to(focus))
	var pos := PackedVector4Array()
	var col := PackedVector4Array()
	for k in 8:
		if k < list.size():
			var d: Dictionary = list[k]
			var p: Vector3 = d["p"]
			var c: Color = d["c"]
			pos.append(Vector4(p.x, p.y, p.z, d["r"]))
			col.append(Vector4(c.r * d["k"], c.g * d["k"], c.b * d["k"], 0.0))
		else:
			pos.append(Vector4.ZERO)
			col.append(Vector4.ZERO)
	world_mat.set_shader_parameter("dyn_pos", pos)
	world_mat.set_shader_parameter("dyn_col", col)


func set_flash(c: Color) -> void:
	world_mat.set_shader_parameter("flash", Vector3(c.r, c.g, c.b))


# -------------------------------------------------------- static geometry --

func _floor_tex(ch: String) -> String:
	match ch:
		".":
			return theme["f1"]
		",":
			return theme["f2"]
		":":
			return theme["f3"]
		";":
			return theme["f4"]
		"%":
			return "grate"
		"~":
			return "puddle"
	if custom_floors.has(ch):
		return custom_floors[ch]
	return theme["f1"]


## Floor char to draw under a solid prop: borrow from a neighbouring floor.
func _floor_under(tx: int, ty: int) -> String:
	for o in [Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1)]:
		var ch := char_at(tx + o.x, ty + o.y)
		if ch in [".", ",", ":", ";"] or custom_floors.has(ch):
			return ch
	return "."


func _solid_h(tx: int, ty: int) -> float:
	match char_at(tx, ty):
		"#", "W", "M", "^":
			return WALL_H
		"H":
			return theme["tall_h"] + _storey_bonus(tx, ty)
		"B":
			return theme["tall2_h"] + _storey_bonus(tx + 40, ty)
	return 0.0


## Streets in a "tall_vary" theme are cut into buildings a few tiles wide.
## Each has its own height and facade. Looks only: collision is by tile.
func _bldg(tx: int, ty: int) -> Vector2i:
	return Vector2i((tx + (ty / 5) * 2) / 4, ty / 5)


func _storey_bonus(tx: int, ty: int) -> float:
	if not theme.get("tall_vary", false):
		return 0.0
	var st := float(theme.get("storey", 2.0))
	return [-st, 0.0, 0.0, st, 0.0, -st, st][hash(_bldg(tx, ty)) % 7]


## A wall spec entry is a texture name, or a list to pick from by position.
func _pick(entry: Variant, x: int, y: int, k: int) -> String:
	if entry is Array:
		return entry[hash(Vector3i(x, y, k)) % entry.size()]
	return entry


func _wall_spec(ch: String) -> Array:
	match ch:
		"#", "^":
			return theme["w1"]
		"W":
			return theme["w2"]
		"M":
			return theme["w3"]
		"H":
			return theme["tall"]
		"B":
			return theme["tall2"]
	return theme["w1"]


const AMBIENT_GAIN := 1.55
const DIRS: Array[Vector2i] = [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]


func _build_static() -> void:
	var wet: bool = theme["wet"] > 0.0
	var done := {}
	for y in h:
		for x in w:
			var ch := chars[y * w + x]
			var c := cls[y * w + x]
			var mn := Vector3(x * T, 0, y * T)
			var mx := Vector3((x + 1) * T, 0, (y + 1) * T)
			if c == C_VOID:
				continue
			# ---- floor
			var hgt := _solid_h(x, y)
			if hgt == 0.0:
				var fch := ch if c == C_OPEN else _floor_under(x, y)
				if ch == "w":
					_mb.top(mn + Vector3(0, -0.5, 0), mx + Vector3(0, -0.5, 0), Tex.uv("water"), Color(1, 1, 1), 2, 2, true)
					_pit_walls(x, y, -0.5)
				elif ch == "_":
					_pit_walls(x, y, -6.0)
				else:
					var ft := _floor_tex(fch)
					var is_wet := wet and ft != "carpet" and ft != "tatami"
					if fch == "~":
						is_wet = true
					_mb.top(mn, mx, Tex.uv(ft), Color.WHITE, 2, 2, is_wet)
			# ---- walls
			if hgt > 0.0:
				_build_wall(x, y, ch, hgt)
			elif c == C_DOOR:
				# header above the doorway and jambs
				var spec: Array = theme["w1"]
				var top_r := Tex.uv(spec[1])
				top_r.size.y *= 0.3
				for d in 4:
					if cls_at(x + DIRS[d].x, y + DIRS[d].y) == C_WALL:
						continue
					_mb.face(mn + Vector3(0, 2.4, 0), mx + Vector3(0, WALL_H, 0), d, top_r)
				_mb.bottom(mn + Vector3(0, 2.4, 0), mx + Vector3(0, 2.4, 0), Tex.uv("black"))
				_mb.top(mn, mx + Vector3(0, WALL_H, 0), Tex.uv(spec[2]))
			elif c == C_GLASS:
				for d in 4:
					var nc := cls_at(x + DIRS[d].x, y + DIRS[d].y)
					if nc == C_OPEN or nc == C_PIT or nc == C_LOW:
						var inset := Vector3(0.8, 0, 0) if (d == 1 or d == 3) else Vector3(0, 0, 0.8)
						var sgn := 1.0 if (d == 1 or d == 2) else -1.0
						_mb.face(mn + inset * (1.0 if sgn < 0 else 0.0) - inset * 0.0, mx - inset * (1.0 if sgn > 0 else 0.0), d, Tex.uv("glass"))
				_mb.top(mn + Vector3(0.75, WALL_H * 0.0 + 2.6, 0.75) * 0.0 + Vector3(0, 2.6, 0), mx + Vector3(0, 2.6, 0), Tex.uv("glass"))
			elif c == C_LOW or (c == C_WALL and hgt == 0.0):
				if not done.has(y * w + x):
					_build_solid_prop(x, y, ch, done)


func _pit_walls(x: int, y: int, depth: float) -> void:
	var mn := Vector3(x * T, depth, y * T)
	var mx := Vector3((x + 1) * T, 0, (y + 1) * T)
	for d in 4:
		var nc := cls_at(x + DIRS[d].x, y + DIRS[d].y)
		if nc != C_PIT and nc != C_VOID:
			# inward-facing wall of the pit, seen from inside
			var od := (d + 2) % 4
			var nmn := mn + Vector3(DIRS[d].x * T, 0, DIRS[d].y * T)
			var nmx := mx + Vector3(DIRS[d].x * T, 0, DIRS[d].y * T)
			var r := Tex.uv("wall_conc")
			if depth > -1.0:
				r.size.y *= 0.25
			_mb.face(nmn, nmx, od, r, Color(0.7, 0.75, 0.75))


func _build_wall(x: int, y: int, ch: String, hgt: float) -> void:
	var spec := _wall_spec(ch)
	var mn := Vector3(x * T, 0, y * T)
	var mx := Vector3((x + 1) * T, 0, (y + 1) * T)
	for d in 4:
		var nx: int = x + DIRS[d].x
		var ny: int = y + DIRS[d].y
		var nh := _solid_h(nx, ny)
		if nh >= hgt or cls_at(nx, ny) == C_VOID and not _void_visible(nx, ny):
			continue
		var y0 := 0.0
		if nh > 0.0:
			y0 = nh
		# lower 2 m
		if y0 < 2.0:
			var lower: String = _pick(spec[0], x + d * 3, y, 0)
			if ch == "^":
				lower = "vent"
			_mb.face(mn + Vector3(0, 0, 0), mx + Vector3(0, 2.0, 0), d, Tex.uv(lower), Color.WHITE, 2, 1)
		if hgt <= WALL_H + 0.01:
			var r := Tex.uv(_pick(spec[1], x, y, 1))
			r.size.y *= 0.5
			_mb.face(mn + Vector3(0, 2.0, 0), mx + Vector3(0, WALL_H, 0), d, r, Color.WHITE, 2, 1)
		else:
			var storey := float(theme.get("storey", 2.0))
			var yy := maxf(2.0, y0)
			var k := 0
			while yy < hgt - 0.01:
				var seg := minf(storey, hgt - yy)
				var name := _pick(spec[1], x * 7 + d, y * 3, k)
				if theme.get("tall_vary", false):
					# one facade per building; the top floor is often blank
					var bd := _bldg(x, y)
					name = _pick(spec[1], bd.x, bd.y, 5)
					if yy + seg > hgt - 0.01 and seg < storey - 0.01:
						name = "bru_band"
				var r := Tex.uv(name)
				r.size.y *= seg / storey
				_mb.face(mn + Vector3(0, yy, 0), mx + Vector3(0, yy + seg, 0), d, r, Color.WHITE, 2, 1)
				yy += seg
				k += 1
	# outdoors the roofs catch the sky glow, which keeps them from reading as void
	var roof_tint := Color(1.75, 1.9, 1.95) if float(theme["wet"]) > 0.0 else Color.WHITE
	if theme.get("outdoor", false) and float(theme["wet"]) <= 0.0:
		roof_tint = Color(1.15, 1.15, 1.12)
	_mb.top(mn, mx + Vector3(0, hgt, 0), Tex.uv(_pick(spec[2], x, y, 2)), roof_tint)


func _void_visible(_nx: int, _ny: int) -> bool:
	return true


func _run(x: int, y: int, ch: String, done: Dictionary) -> Rect2i:
	# merge a straight run of identical prop tiles starting at (x, y)
	var lx := 1
	while char_at(x + lx, y) == ch and not done.has(y * w + x + lx):
		lx += 1
	var ly := 1
	if lx == 1:
		while char_at(x, y + ly) == ch and not done.has((y + ly) * w + x):
			ly += 1
	return Rect2i(x, y, lx, ly)


func _build_solid_prop(x: int, y: int, ch: String, done: Dictionary) -> void:
	var mn := Vector3(x * T, 0, y * T)
	var mx := Vector3((x + 1) * T, 0, (y + 1) * T)
	var seed_v := hash(Vector2i(x, y))
	match ch:
		"=", "x":
			var spec: Array = theme["low"] if ch == "=" else theme["low2"]
			if (seed_v & 7) == 0:
				spec = theme["low2"] if ch == "=" else theme["low"]
			var ins := 0.12
			_mb.box(mn + Vector3(ins, 0, ins), mx + Vector3(-ins, LOW_H, -ins), Tex.uv(spec[0]), Tex.uv(spec[1]))
			if (seed_v & 3) == 1:
				# a smaller box on top breaks the silhouette
				var o := Vector3(0.5, LOW_H, 0.45)
				_mb.box(mn + o, mn + o + Vector3(0.9, 0.55, 0.9), Tex.uv(theme["low2"][0]), Tex.uv(theme["low2"][1]))
		"c":
			var run := _run(x, y, ch, done)
			_mark(run, done)
			_build_car(run, seed_v)
		"C":
			var run := _run(x, y, ch, done)
			_mark(run, done)
			var names := ["cont_red", "cont_teal", "cont_ochre", "cont_grey"]
			var nm: String = names[seed_v % 4]
			var a := Vector3(run.position.x * T + 0.1, 0, run.position.y * T + 0.1)
			var b := Vector3(run.end.x * T - 0.1, 2.6, run.end.y * T - 0.1)
			var r := Tex.uv(nm)
			for i in run.size.x:
				for j in run.size.y:
					var ta := Vector3(maxf((run.position.x + i) * T, a.x), 0, maxf((run.position.y + j) * T, a.z))
					var tb := Vector3(minf((run.position.x + i + 1) * T, b.x), 2.6, minf((run.position.y + j + 1) * T, b.z))
					if j == 0:
						_mb.face(ta, tb, 0, r)
					if j == run.size.y - 1:
						_mb.face(ta, tb, 2, r)
					if i == 0:
						_mb.face(ta, tb, 3, r)
					if i == run.size.x - 1:
						_mb.face(ta, tb, 1, r)
					_mb.top(ta, tb, Tex.uv(nm + "_top"))
		"d":
			var ins := 0.15
			_mb.box(mn + Vector3(ins, 0, ins), mx + Vector3(-ins, 0.85, -ins), Tex.uv("desk_side"), Tex.uv("desk_top"))
			# monitor
			var o := Vector3(1.05, 0.85, 0.35)
			_mb.box(mn + o, mn + o + Vector3(0.6, 0.45, 0.12), Tex.uv("screen"), Tex.uv("black"))
		"m":
			# market table: trestle top with trays of goods ("k" is an unseen blocker)
			_mb.box(mn + Vector3(0.12, 0.62, 0.12), mx + Vector3(-0.12, 0.74, -0.12), Tex.uv("crate"), Tex.uv("crate_top"))
			for lx in [0.2, 1.72]:
				for lz in [0.2, 1.72]:
					_mb.box(mn + Vector3(lx, 0, lz), mn + Vector3(lx + 0.08, 0.62, lz + 0.08), Tex.uv("steel_box"), Tex.uv("steel_box"))
			# produce in earthy, slightly dusty colours: greens, roots, squash, citrus
			var goods := [Color(0.50, 0.66, 0.34), Color(0.30, 0.46, 0.27), Color(0.92, 0.56, 0.24), Color(0.74, 0.30, 0.22), Color(0.62, 0.47, 0.30), Color(0.92, 0.80, 0.42), Color(0.44, 0.30, 0.42), Color(0.90, 0.87, 0.76)]
			for i in 4:
				var gx := 0.22 + (i % 2) * 0.8
				var gz := 0.22 + (i / 2) * 0.8
				var gh := 0.10 + ((seed_v >> (i * 2)) & 3) * 0.05
				_mb.box(mn + Vector3(gx, 0.74, gz), mn + Vector3(gx + 0.7, 0.74 + gh, gz + 0.7), Tex.uv("white"), Tex.uv("white"), goods[(seed_v + i * 5) % goods.size()] * 0.62)
		"p":
			var ins := 0.1
			_mb.box(mn + Vector3(ins, 0, ins), mx + Vector3(-ins, 0.75, -ins), Tex.uv("planter_side"), Tex.uv("planter_top"))
			_mb.box(mn + Vector3(0.45, 0.75, 0.45), mx + Vector3(-0.45, 1.25, -0.45), Tex.uv("planter_top"), Tex.uv("planter_top"))
		"q":
			for o in [Vector3(0.15, 0, 0.2), Vector3(1.05, 0, 0.15), Vector3(0.55, 0, 1.05)]:
				_mb.box(mn + o, mn + o + Vector3(0.78, 1.15, 0.78), Tex.uv("barrel_side"), Tex.uv("barrel_top"))
		"s":
			_mb.box(mn + Vector3(0.1, 0, 0.1), mx + Vector3(-0.1, 0.55, -0.1), Tex.uv("seat_side"), Tex.uv("seat_top"))
			_mb.box(mn + Vector3(0.1, 0.55, 0.1), mx + Vector3(-0.1, 1.2, -1.5), Tex.uv("seat_side"), Tex.uv("steel_box"))
		"v":
			var d := _open_dir(x, y)
			var a := mn + Vector3(0.25, 0, 0.25)
			var b := mx + Vector3(-0.25, 2.0, -0.25)
			var sides := [Tex.uv("vend_side"), Tex.uv("vend_side"), Tex.uv("vend_side"), Tex.uv("vend_side")]
			sides[d] = Tex.uv("vend_front")
			_mb.box(a, b, sides, Tex.uv("steel_box"))
		"S":
			_mb.box(mn + Vector3(0.1, 0, 0.1), mx + Vector3(-0.1, 2.3, -0.1), Tex.uv("wall_server"), Tex.uv("roof_b"))
		"t":
			_mb.box(mn + Vector3(0.3, 0, 0.3), mx + Vector3(-0.3, 0.3, -0.3), Tex.uv("steel_box"), Tex.uv("steel_box"))
			_mb.box(mn + Vector3(0.4, 0.3, 0.4), mx + Vector3(-0.4, 2.3, -0.4), Tex.uv("tank"), Tex.uv("tank_top"))
			_mb.box(mn + Vector3(0.3, 2.3, 0.3), mx + Vector3(-0.3, 2.55, -0.3), Tex.uv("steel_box"), Tex.uv("tank_top"))


func _mark(run: Rect2i, done: Dictionary) -> void:
	for j in run.size.y:
		for i in run.size.x:
			done[(run.position.y + j) * w + run.position.x + i] = true


func _open_dir(x: int, y: int) -> int:
	for d in [2, 1, 3, 0]:
		if cls_at(x + DIRS[d].x, y + DIRS[d].y) == C_OPEN:
			return d
	return 2


const CAR_COLORS := [Color(0.34, 0.42, 0.44), Color(0.50, 0.48, 0.40), Color(0.30, 0.34, 0.30), Color(0.46, 0.30, 0.24), Color(0.56, 0.58, 0.54), Color(0.25, 0.30, 0.38)]


func _build_car(run: Rect2i, seed_v: int) -> void:
	var col: Color = CAR_COLORS[seed_v % CAR_COLORS.size()]
	var along_x := run.size.x >= run.size.y
	var cx := (run.position.x + run.size.x * 0.5) * T
	var cz := (run.position.y + run.size.y * 0.5) * T
	var length := maxf(run.size.x, run.size.y) * T - 0.4
	var half_l := length * 0.5
	var half_w := 0.85
	var body_mn: Vector3
	var body_mx: Vector3
	var cab_mn: Vector3
	var cab_mx: Vector3
	if along_x:
		body_mn = Vector3(cx - half_l, 0.22, cz - half_w)
		body_mx = Vector3(cx + half_l, 0.85, cz + half_w)
		cab_mn = Vector3(cx - half_l * 0.55, 0.85, cz - half_w + 0.08)
		cab_mx = Vector3(cx + half_l * 0.35, 1.38, cz + half_w - 0.08)
	else:
		body_mn = Vector3(cx - half_w, 0.22, cz - half_l)
		body_mx = Vector3(cx + half_w, 0.85, cz + half_l)
		cab_mn = Vector3(cx - half_w + 0.08, 0.85, cz - half_l * 0.35)
		cab_mx = Vector3(cx + half_w - 0.08, 1.38, cz + half_l * 0.55)
	var side := Tex.uv("car_side")
	var lower := Rect2(side.position + Vector2(0, side.size.y * 0.42), Vector2(side.size.x, side.size.y * 0.58))
	var upper := Rect2(side.position, Vector2(side.size.x, side.size.y * 0.42))
	var front := Tex.uv("car_front")
	var back := Tex.uv("car_back")
	var f_low := Rect2(front.position + Vector2(0, front.size.y * 0.42), Vector2(front.size.x, front.size.y * 0.58))
	var b_low := Rect2(back.position + Vector2(0, back.size.y * 0.42), Vector2(back.size.x, back.size.y * 0.58))
	var f_up := Rect2(front.position, Vector2(front.size.x, front.size.y * 0.42))
	var sides_low: Array
	var sides_up: Array
	if along_x:
		sides_low = [lower, f_low, lower, b_low]
		sides_up = [upper, f_up, upper, f_up]
	else:
		sides_low = [b_low, lower, f_low, lower]
		sides_up = [f_up, upper, f_up, upper]
	_mb.box(body_mn, body_mx, sides_low, Tex.uv("car_roof"), col)
	_mb.box(cab_mn, cab_mx, sides_up, Tex.uv("car_roof"), col)
	# wheels: dark blocks under the body
	_mb.box(body_mn + Vector3(0.05, -0.22, 0.05), body_mx + Vector3(-0.05, -0.6, -0.05), Tex.uv("black"), Tex.uv("black"))


# ------------------------------------------------------- lights from props --

func _collect_auto_lights() -> void:
	for y in h:
		for x in w:
			var ch := chars[y * w + x]
			var c := center(Vector2i(x, y))
			match ch:
				"v":
					var d: Vector2i = DIRS[_open_dir(x, y)]
					add_light(c + Vector2(d) * 1.2, 1.4, Color(0.62, 0.95, 0.85), 5.5, 0.85)
				"t":
					add_light(c, 1.6, Color(0.4, 1.0, 0.65), 4.5, 0.6)
				"S":
					if (x + y) % 2 == 0:
						add_light(c + Vector2(0, 1.2), 1.4, Color(0.35, 0.95, 0.82), 3.2, 0.3)


func _prop_lights(p: Array) -> void:
	var pos := _at(p[0])
	match String(p[1]):
		"lamp":
			var c: Color = Themes.light_color(p[2] if p.size() > 2 else "sodium")
			add_light(pos, 3.6, c, 9.5, 1.15)
		"spot":
			var c: Color = Themes.light_color(p[2] if p.size() > 2 else "white")
			add_light(pos, 3.0, c, p[3] if p.size() > 3 else 6.0, 1.0)
		"sign":
			var c: Color = Themes.light_color(p[3] if p.size() > 3 else "teal")
			var t := tile(pos)
			var d: Vector2i = DIRS[_face_dir(t.x, t.y)]
			add_light(pos + Vector2(d) * 1.4, 2.2, c, 5.5, 0.55)
		"exit":
			add_light(pos, 1.2, Color(0.5, 1.0, 0.7), 4.0, 0.7)


func _face_dir(x: int, y: int) -> int:
	if mount_dirs.has(y * w + x):
		return mount_dirs[y * w + x]
	return _open_dir(x, y)


# ------------------------------------------------------------------ props --

func _build_prop(p: Array) -> void:
	var pos := _at(p[0])
	var t := tile(pos)
	match String(p[1]):
		"lamp":
			# street lamp: pole plus a head that carries the emissive texel
			var c := to3(pos)
			var off := Vector3(0.75, 0, -0.75)
			_mb.box(c + off + Vector3(-0.06, 0, -0.06), c + off + Vector3(0.06, 3.7, 0.06), Tex.uv("steel_box"), Tex.uv("steel_box"))
			_mb.box(c + off + Vector3(-0.7, 3.6, -0.12), c + off + Vector3(0.1, 3.75, 0.12), Tex.uv("steel_box"), Tex.uv("steel_box"), Color.WHITE, true)
			_mb.bottom(c + off + Vector3(-0.66, 3.59, -0.1), c + off + Vector3(-0.2, 3.59, 0.1), Tex.uv("lamp"), Color(4, 4, 4))
		"stall":
			# market stall: four posts and a marigold canvas roof over one tile
			var c := to3(pos)
			var steel := Tex.uv("steel_box")
			for sx in [-0.85, 0.85]:
				for sz in [-0.85, 0.85]:
					_mb.box(c + Vector3(sx - 0.04, 0, sz - 0.04), c + Vector3(sx + 0.04, 2.25, sz + 0.04), steel, steel)
			# one muted orange-yellow canvas for every stall
			_mb.box(c + Vector3(-1.05, 2.25, -1.05), c + Vector3(1.05, 2.33, 1.05), Tex.uv("awning"), Tex.uv("awning"), Color(0.74, 0.74, 0.74), true)
		"sign":
			_wall_sign(t, String(p[2]), Themes.light_color(p[3] if p.size() > 3 else "teal"), p[4] if p.size() > 4 else 1.0)
		"banner":
			_wall_banner(t, String(p[2]), Themes.light_color(p[3] if p.size() > 3 else "amber"))
		"lanterns":
			# a string of paper lanterns between two points
			var hy: float = p[4] if p.size() > 4 else 2.9
			var a := to3(pos, hy)
			var b := to3(_at(p[2]), hy)
			_cable(a, b)
			var col: Color = Themes.light_color(p[3] if p.size() > 3 else "red")
			var n := maxi(int(a.distance_to(b) / 1.1), 2)
			for i in range(1, n):
				var f := float(i) / n
				var q := a.lerp(b, f)
				q.y -= sin(f * PI) * 0.7 + 0.2
				var tint := Color(col.r * 2.2, col.g * 2.2, col.b * 2.2) if i % 2 == 1 else Color(2.1, 2.0, 1.7)
				_mb.box(q + Vector3(-0.13, -0.17, -0.13), q + Vector3(0.13, 0.17, 0.13), Tex.uv("white"), Tex.uv("white"), tint, true)
		"viaduct":
			# an elevated rail line across the street: deck, parapets and piers
			var a := to3(pos)
			var b := to3(_at(p[2]))
			var x0 := minf(a.x, b.x) - T * 0.5
			var x1 := maxf(a.x, b.x) + T * 0.5
			var z0 := minf(a.z, b.z) - T * 0.5
			var z1 := maxf(a.z, b.z) + T * 0.5
			var conc := Tex.uv("up_conc")
			_mb.box(Vector3(x0, 3.7, z0), Vector3(x1, 4.5, z1), conc, Tex.uv("roof"), Color.WHITE, true)
			_mb.box(Vector3(x0, 4.5, z0), Vector3(x0 + 0.25, 5.2, z1), conc, conc)
			_mb.box(Vector3(x1 - 0.25, 4.5, z0), Vector3(x1, 5.2, z1), conc, conc)
			for pz in [z0 + 0.2, z1 - 1.0]:
				_mb.box(Vector3(x0 + 0.6, 0, pz), Vector3(x1 - 0.6, 3.7, pz + 0.8), conc, conc)
		"boat":
			var c := to3(pos, -0.5)
			_mb.box(c + Vector3(-2.6, 0, -0.8), c + Vector3(2.6, 0.55, 0.8), Tex.uv("boat"), Tex.uv("wood"))
			_mb.box(c + Vector3(-1.2, 0.55, -0.7), c + Vector3(1.4, 1.3, 0.7), Tex.uv("tarp"), Tex.uv("tarp"))
		"cable":
			# overhead cable between two markers
			var a := to3(pos, p[3] if p.size() > 3 else 5.0)
			var b := to3(_at(p[2]), p[3] if p.size() > 3 else 5.0)
			_cable(a, b)
		"pipe":
			var a := to3(pos, 2.5)
			var b := to3(_at(p[2]), 2.5)
			var mn := Vector3(minf(a.x, b.x) - 0.12, 2.4, minf(a.z, b.z) - 0.12)
			var mx := Vector3(maxf(a.x, b.x) + 0.12, 2.64, maxf(a.z, b.z) + 0.12)
			_mb.box(mn, mx, Tex.uv("steel_box"), Tex.uv("steel_box"), Color(0.8, 0.55, 0.4), true)
		"exit":
			var c := to3(pos, 0.03)
			_mb.top(c + Vector3(-0.9, 0, -0.9), c + Vector3(0.9, 0, 0.9), Tex.uv("hazard"), Color(0.6, 1.3, 0.9))


func _cable(a: Vector3, b: Vector3) -> void:
	var segs := 6
	var prev := a
	var dir := (b - a)
	var side := Vector3(-dir.z, 0, dir.x).normalized() * 0.03
	for i in range(1, segs + 1):
		var f := float(i) / segs
		var p := a.lerp(b, f)
		p.y -= sin(f * PI) * 0.7
		_mb.quad(prev - side, p - side, p + side, prev + side, Tex.uv("black"), Vector3.UP, Color(0.4, 0.4, 0.4))
		prev = p


func _label(text: String, pos: Vector3, rot_y: float, color: Color, px := 0.045, vertical := false) -> Label3D:
	var l := Label3D.new()
	var s := text
	if vertical:
		s = "\n".join(text.split(""))
	l.text = s
	l.font = G.font
	l.font_size = 16
	l.pixel_size = px
	l.outline_size = 0
	l.modulate = color
	l.shaded = false
	l.double_sided = false
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	l.line_spacing = -3.0
	l.position = pos
	l.rotation.y = rot_y
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	_signs.append(l)
	return l


const FACE_ROT := [PI, PI * 0.5, 0.0, -PI * 0.5]


func _wall_sign(t: Vector2i, text: String, color: Color, scale_f := 1.0) -> void:
	var d := _face_dir(t.x, t.y)
	var dv := Vector3(DIRS[d].x, 0, DIRS[d].y)
	var c := Vector3((t.x + 0.5) * T, 2.25, (t.y + 0.5) * T) + dv * (T * 0.5 + 0.06)
	var wid := maxf(text.length() * 0.72 * scale_f + 0.3, 1.0)
	var right := Vector3.UP.cross(dv)
	var a := c - right * wid * 0.5 + Vector3(0, 0.5 * scale_f, 0)
	var b := c + right * wid * 0.5 + Vector3(0, 0.5 * scale_f, 0)
	_mb.quad(a, b, b - Vector3(0, 1.0 * scale_f, 0), a - Vector3(0, 1.0 * scale_f, 0), Tex.uv("black"), dv, Color(3.0, 3.0, 3.0))
	_label(text, c + dv * 0.03, FACE_ROT[d], color, 0.045 * scale_f)


func _wall_banner(t: Vector2i, text: String, color: Color) -> void:
	var d := _face_dir(t.x, t.y)
	var dv := Vector3(DIRS[d].x, 0, DIRS[d].y)
	var hgt := maxf(text.length() * 0.74 + 0.3, 1.2)
	var top_y := minf(_solid_h(t.x, t.y), 6.0) - 0.3
	if top_y < hgt + 0.4:
		top_y = hgt + 0.4
	var c := Vector3((t.x + 0.5) * T, top_y - hgt * 0.5, (t.y + 0.5) * T) + dv * (T * 0.5 + 0.06)
	var right := Vector3.UP.cross(dv)
	var a := c - right * 0.45 + Vector3(0, hgt * 0.5, 0)
	var b := c + right * 0.45 + Vector3(0, hgt * 0.5, 0)
	_mb.quad(a, b, b - Vector3(0, hgt, 0), a - Vector3(0, hgt, 0), Tex.uv("sign_board"), dv, Color(color.r * 1.5, color.g * 1.5, color.b * 1.5))
	_label(text, c + dv * 0.03, FACE_ROT[d], Color(0.08, 0.1, 0.1), 0.045, true)


## Rooftop dressing for outdoor stages: a parapet lip along every roof edge so
## building outlines read from above, plus scattered plant (AC units, vent
## stacks, skylights, pipe runs) on the interior of large roofs.
func _auto_decor() -> void:
	if float(theme["wet"]) <= 0.0 and not theme.get("outdoor", false):
		return
	var steel := Tex.uv("steel_box")
	var lip_tint := Color(1.25, 1.3, 1.3)
	for y in h:
		for x in w:
			var hgt := _solid_h(x, y)
			if hgt <= 0.0:
				continue
			var mn := Vector3(x * T, hgt, y * T)
			var interior := true
			for d in 4:
				var nh := _solid_h(x + DIRS[d].x, y + DIRS[d].y)
				if nh >= hgt:
					continue
				interior = false
				# parapet strip on this edge
				var a := mn
				var b := mn + Vector3(T, 0.22, T)
				var dv: Vector2i = DIRS[d]
				if dv.x > 0:
					a.x = mn.x + T - 0.16
				elif dv.x < 0:
					b.x = mn.x + 0.16
				elif dv.y > 0:
					a.z = mn.z + T - 0.16
				else:
					b.z = mn.z + 0.16
				_mb.box(a, b, steel, steel, lip_tint)
			if not interior or (hgt > WALL_H + 0.01 and not theme.get("street_dress", false)):
				continue
			for dy in [-1, 1]:
				for dx in [-1, 1]:
					if _solid_h(x + dx, y + dy) < hgt:
						interior = false
			if not interior:
				continue
			var r := hash(Vector3i(x, y, 7717)) % 100
			var c := mn + Vector3(T * 0.5, 0, T * 0.5)
			if r < 9:
				# AC unit with a grille on top
				_mb.box(c + Vector3(-0.6, 0, -0.45), c + Vector3(0.6, 0.7, 0.45), steel, Tex.uv("vent"), Color(1.15, 1.2, 1.2))
			elif r < 14:
				# vent stack
				_mb.box(c + Vector3(-0.22, 0, -0.22), c + Vector3(0.22, 1.1, 0.22), steel, Tex.uv("black"), Color(1.1, 1.15, 1.15))
				_mb.box(c + Vector3(-0.3, 1.1, -0.3), c + Vector3(0.3, 1.2, 0.3), steel, steel, Color(1.2, 1.25, 1.25))
			elif r < 20:
				# skylight, dimly lit from the room below
				_mb.box(c + Vector3(-0.7, 0, -0.5), c + Vector3(0.7, 0.14, 0.5), steel, steel, lip_tint)
				var warm := r % 2 == 0
				_mb.top(c + Vector3(-0.6, 0.15, -0.4), c + Vector3(0.6, 0.15, 0.4), Tex.uv("glass"), Color(2.4, 2.0, 1.3) if warm else Color(1.2, 2.2, 2.0))
			elif r < 30:
				# pipe run across the tile
				if r % 2 == 0:
					_mb.box(mn + Vector3(0, 0.08, T * 0.5 - 0.09), mn + Vector3(T, 0.26, T * 0.5 + 0.09), steel, steel, Color(1.1, 1.1, 1.05))
				else:
					_mb.box(mn + Vector3(T * 0.5 - 0.09, 0.08, 0), mn + Vector3(T * 0.5 + 0.09, 0.26, T), steel, steel, Color(1.1, 1.1, 1.05))


## Street dressing for the daytime downtown. Shape comes from concrete:
## floor slabs that cantilever past the wall, piers between buildings, roof
## plant and planting. A few big signs carry the colour. Everything is above
## head height and within a metre of the wall, so play space is untouched.
func _street_dress() -> void:
	if not theme.get("street_dress", false):
		return
	var steel := Tex.uv("steel_box")
	var conc := Tex.uv("bru_band")
	var st := float(theme.get("storey", 2.0))
	var loud := Color(1.25, 1.25, 1.2)
	for y in h:
		for x in w:
			var hgt := _solid_h(x, y)
			if hgt <= WALL_H + 0.01:
				continue
			var bd := _bldg(x, y)
			var kind := hash(Vector3i(bd.x, bd.y, 77)) % 6
			for d in 4:
				var nx: int = x + DIRS[d].x
				var ny: int = y + DIRS[d].y
				if not inside(nx, ny) or cls_at(nx, ny) == C_VOID:
					continue
				var nh := _solid_h(nx, ny)
				if nh >= hgt - 0.01:
					continue
				var dv := Vector3(DIRS[d].x, 0, DIRS[d].y)
				var right := Vector3.UP.cross(dv)
				var c := Vector3((x + 0.5) * T, 0, (y + 0.5) * T) + dv * (T * 0.5)
				var r := hash(Vector3i(x * 3 + d, y, 911)) % 100
				var base := maxf(nh, 2.0)
				# a pier where one building ends and the next begins
				var tx: int = x + int(absf(right.x))
				var ty: int = y + int(absf(right.z))
				if _bldg(tx, ty) != bd and _solid_h(tx, ty) > WALL_H:
					var pc := c + Vector3(absf(right.x), 0, absf(right.z)) * (T * 0.5)
					var ph := minf(hgt, _solid_h(tx, ty)) + 0.3
					_mb.box(Vector3(pc.x - 0.16 - maxf(-dv.x, 0.0) * 0.3, base, pc.z - 0.16 - maxf(-dv.z, 0.0) * 0.3), Vector3(pc.x + 0.16 + maxf(dv.x, 0.0) * 0.3, ph, pc.z + 0.16 + maxf(dv.z, 0.0) * 0.3), conc, conc, Color(1.08, 1.08, 1.06))
				if kind <= 1:
					# cantilevered floor slabs with a solid upstand
					var yy := 2.0 + st
					while yy < hgt - 0.3:
						if yy > base + 0.2:
							var out := 0.55 if kind == 0 else 0.3
							var mn := Vector3(c.x - absf(right.x) * T * 0.5 + minf(dv.x, 0.0) * out, yy - 0.16, c.z - absf(right.z) * T * 0.5 + minf(dv.z, 0.0) * out)
							var mx := Vector3(c.x + absf(right.x) * T * 0.5 + maxf(dv.x, 0.0) * out, yy + (0.55 if kind == 0 else 0.1), c.z + absf(right.z) * T * 0.5 + maxf(dv.z, 0.0) * out)
							_mb.box(mn, mx, conc, conc, Color(1.1, 1.1, 1.08), true)
						yy += st
				elif kind == 2 and r < 55:
					# planting spilling over the parapet
					var a := c + dv * 0.1 - right * 1.0 + Vector3(0, hgt + 0.25, 0)
					var b := c + dv * 0.1 + right * 1.0 + Vector3(0, hgt + 0.25, 0)
					_mb.quad(a, b, b - Vector3(0, 1.7, 0), a - Vector3(0, 1.7, 0), Tex.uv("ivy"), dv, Color(1.1, 1.15, 1.0))
				if r < 9 and hgt - base > 3.2:
					# a tall banner sign on a frame, edge-on to the wall
					var uvr := Tex.uv("sign_v%d" % (r % 4))
					uvr.size.x *= 0.5
					if r % 2 == 1:
						uvr.position.x += uvr.size.x
					var y0 := base + 1.0
					var y1 := minf(y0 + 3.0, hgt - 0.2)
					var a := c + dv * 0.25
					var b := a + dv * 1.3
					_mb.quad(Vector3(a.x, y1, a.z), Vector3(b.x, y1, b.z), Vector3(b.x, y0, b.z), Vector3(a.x, y0, a.z), uvr, right, loud)
					_mb.quad(Vector3(b.x, y1, b.z) - right * 0.1, Vector3(a.x, y1, a.z) - right * 0.1, Vector3(a.x, y0, a.z) - right * 0.1, Vector3(b.x, y0, b.z) - right * 0.1, uvr, -right, loud)
					_mb.quad(Vector3(a.x, y1, a.z) - right * 0.1, Vector3(b.x, y1, b.z) - right * 0.1, Vector3(b.x, y1, b.z), Vector3(a.x, y1, a.z), steel, Vector3.UP)
					_mb.quad(Vector3(b.x, y1, b.z), Vector3(b.x, y1, b.z) - right * 0.1, Vector3(b.x, y0, b.z) - right * 0.1, Vector3(b.x, y0, b.z), steel, dv)
				elif r < 17 and kind >= 3 and hgt - base > 2.2:
					# a signboard flat to the wall
					var uvr := Tex.uv("sign_h%d" % (r % 4))
					uvr.size.y *= 0.5
					if r % 2 == 1:
						uvr.position.y += uvr.size.y
					var sy := base + 2.0
					var a := c + dv * 0.14 - right * 0.97 + Vector3(0, sy, 0)
					var b := c + dv * 0.14 + right * 0.97 + Vector3(0, sy, 0)
					_mb.quad(a, b, b - Vector3(0, 1.1, 0), a - Vector3(0, 1.1, 0), uvr, dv, loud)
					_mb.quad(a - dv * 0.14, b - dv * 0.14, b, a, steel, Vector3.UP)
				elif r < 30 and kind >= 2:
					# an air conditioner on a bracket
					var yy := base + 0.9 + float(r % 2) * st
					if yy + 0.6 < hgt:
						var m := c + right * (float(r % 4) * 0.4 - 0.6)
						var mn := Vector3(minf(m.x, m.x + dv.x * 0.45) - absf(right.x) * 0.38, yy, minf(m.z, m.z + dv.z * 0.45) - absf(right.z) * 0.38)
						var mx := Vector3(maxf(m.x, m.x + dv.x * 0.45) + absf(right.x) * 0.38, yy + 0.55, maxf(m.z, m.z + dv.z * 0.45) + absf(right.z) * 0.38)
						_mb.box(mn, mx, Tex.uv("vent"), steel, Color(1.15, 1.15, 1.12))
	# roofs: plant rooms, cooling arrays, tanks, masts
	for y in h:
		for x in w:
			var hgt := _solid_h(x, y)
			if hgt <= WALL_H + 0.01:
				continue
			var flat := true
			for d in 4:
				if _solid_h(x + DIRS[d].x, y + DIRS[d].y) < hgt:
					flat = false
			if not flat:
				continue
			var r := hash(Vector3i(x, y, 4421)) % 100
			var c := Vector3((x + 0.5) * T, hgt, (y + 0.5) * T)
			if r < 7:
				# plant room, sometimes carrying the building's one big sign
				_mb.box(c + Vector3(-1.0, 0, -0.9), c + Vector3(1.0, 1.9, 0.9), Tex.uv("bru_slit"), Tex.uv("roof_conc"), Color(1.08, 1.08, 1.06))
				if r < 3:
					var uvr := Tex.uv("sign_h%d" % (r % 4))
					uvr.size.y *= 0.5
					var a := c + Vector3(-1.0, 3.1, 0.92)
					var b := c + Vector3(1.0, 3.1, 0.92)
					_mb.quad(a, b, b - Vector3(0, 1.1, 0), a - Vector3(0, 1.1, 0), uvr, Vector3(0, 0, 1), loud)
			elif r < 13:
				# a row of cooling units
				for i in 2:
					var o := Vector3(-0.5 + i * 1.0, 0, 0)
					_mb.box(c + o + Vector3(-0.42, 0.12, -0.6), c + o + Vector3(0.42, 0.8, 0.6), steel, Tex.uv("vent"), Color(1.2, 1.2, 1.17))
			elif r < 17:
				_mb.box(c + Vector3(-0.7, 0, -0.7), c + Vector3(0.7, 0.4, 0.7), steel, steel)
				_mb.box(c + Vector3(-0.6, 0.4, -0.6), c + Vector3(0.6, 1.8, 0.6), Tex.uv("tank"), Tex.uv("tank_top"), Color(1.15, 1.15, 1.1))
			elif r < 20:
				_mb.box(c + Vector3(-0.06, 0, -0.06), c + Vector3(0.06, 3.2, 0.06), steel, steel)
				_mb.box(c + Vector3(-0.5, 2.6, -0.04), c + Vector3(0.5, 2.68, 0.04), steel, steel)
				_mb.box(c + Vector3(-0.35, 2.1, -0.04), c + Vector3(0.35, 2.18, 0.04), steel, steel)
			elif r < 26:
				# rooftop planter
				_mb.box(c + Vector3(-0.9, 0, -0.4), c + Vector3(0.9, 0.45, 0.4), Tex.uv("planter_side"), Tex.uv("planter_top"))


# ------------------------------------------------------------ environment --

func _build_env() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = theme["bg"]
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	if theme["rain"] > 0.0:
		_build_rain(theme["rain"])


func _build_rain(amount: float) -> void:
	var count := int(900 * amount)
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in count:
		var seed_c := Color(rng.randf(), rng.randf(), rng.randf(), 1.0)
		v.append(Vector3.ZERO)
		v.append(Vector3.ZERO)
		c.append(seed_c)
		c.append(seed_c)
		uv.append(Vector2(0, 0))
		uv.append(Vector2(1, 0))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, arr)
	m.custom_aabb = AABB(Vector3(-1000, -50, -1000), Vector3(2000, 100, 2000))
	_rain_mat = ShaderMaterial.new()
	_rain_mat.shader = load("res://shaders/rain.gdshader")
	_rain = MeshInstance3D.new()
	_rain.mesh = m
	_rain.material_override = _rain_mat
	_rain.extra_cull_margin = 1000.0
	add_child(_rain)


func _process(delta: float) -> void:
	_update_doors(delta)
	_update_dyn(delta)
	if _rain_mat:
		_rain_mat.set_shader_parameter("center", focus)
