class_name CityFlyover
extends Node3D
## Daytime Tokyo from a distance: a dense block of city threaded by curving
## elevated expressways, with the crew van somewhere in the traffic. Long-lens
## aerial shots follow it and cut every few seconds, like the opening of a
## film. Used behind the title menu and the hub.

const HAZE := Color(0.19, 0.18, 0.36)     # dusk over the megatowers
const EXTENT := 330.0
const CELL := 26.0

var cam: Camera3D
var van: Node3D
var t := 0.0

var _mat: ShaderMaterial
var _car_mat: ShaderMaterial
var _rng := RandomNumberGenerator.new()
var _paths: Array = []      # {"pts": PackedVector3Array, "len": PackedFloat32Array, "total": float, "closed": bool, "half": float}
var _cars: Array = []       # {"node", "path", "d", "v", "off"}
var _van_d := 0.0
var close := false          # hold a near view of the van instead of cutting between shots
var _close_k := 0.0
var map := false            # rise to a view of the whole city, for mission select
var _map_k := 0.0
var _pins: Array = []       # {"node", "mat"} beacons standing on the mission sites
## Where each operation sits in the city, by stage id.
const SITES := [
	Vector3.ZERO, Vector3(-165, 0, 110), Vector3(-45, 0, -55), Vector3(230, 0, 20), Vector3(-205, 0, -50),
	Vector3(70, 0, 115), Vector3(160, 0, -175), Vector3(-80, 0, 225), Vector3(35, 0, -195),
]
const PIN_H := 110.0
var _shot := -1
var _shot_t := 0.0
var _w := Rect2()
var _shots := [
	# kind, lens, hold seconds, then numbers that place the camera
	{"kind": "tele", "fov": 17.0, "time": 8.5, "ahead": 150.0, "side": 6.0, "up": 66.0},
	{"kind": "top", "fov": 20.0, "time": 8.0, "up": 210.0, "lead": 14.0, "spin": 0.5},
	{"kind": "fixed", "fov": 24.0, "time": 9.0, "at": Vector3(-250, 250, 250)},
	{"kind": "tele", "fov": 13.0, "time": 7.5, "ahead": 190.0, "side": -5.0, "up": 46.0},
	{"kind": "top", "fov": 15.0, "time": 8.0, "up": 260.0, "lead": 40.0, "spin": -0.9},
	{"kind": "fixed", "fov": 21.0, "time": 9.0, "at": Vector3(270, 270, -230)},
	{"kind": "wide", "fov": 34.0, "time": 9.5, "at": Vector3(40, 230, 330)},
]


func _ready() -> void:
	_rng.seed = 4107
	_w = Tex.uv("white")
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = HAZE
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	cam = Camera3D.new()
	cam.near = 6.0
	cam.far = 1200.0
	add_child(cam)
	cam.current = true
	_mat = VanRide.mat(Vector3(1.04, 1.08, 1.10), 240.0, 860.0)
	_mat.set_shader_parameter("fog_color", HAZE)
	_car_mat = VanRide.mat(Vector3(1.15, 1.13, 1.08), 260.0, 900.0)
	_car_mat.set_shader_parameter("fog_color", HAZE)
	_mat.set_shader_parameter("wobble_scale", 0.0)
	_car_mat.set_shader_parameter("wobble_scale", 0.0)
	_make_paths()
	_build_city()
	_build_roads()
	_build_van()
	_build_pins()
	for i in 46:
		_add_car(i)
	_next_shot()
	_update(0.0)


func _build_pins() -> void:
	for i in range(1, SITES.size()):
		var mb := MeshBuf.new()
		mb.cube(Vector3(0, PIN_H * 0.5, 0), Vector3(1.1, PIN_H * 0.5, 1.1), Color.WHITE, _w)
		mb.cube(Vector3(0, PIN_H, 0), Vector3(5.0, 5.0, 5.0), Color.WHITE, _w)
		mb.cube(Vector3(0, 0.6, 0), Vector3(16.0, 0.6, 16.0), Color.WHITE, _w)
		var m: ShaderMaterial = Fx.emit_mat(Color(0.4, 0.9, 0.8), 0.0)
		var mi := mb.solid().instance(m)
		mi.position = SITES[i]
		mi.visible = false
		add_child(mi)
		_pins.append({"node": mi, "mat": m})


## Colour the beacons: the chosen site, sites already cleared, and the rest.
func set_pins(sel: int, unlocked: int, col_sel: Color, col_open: Color, col_locked: Color) -> void:
	for i in _pins.size():
		var id := i + 1
		var m: ShaderMaterial = _pins[i]["mat"]
		var col := col_sel if id == sel else (col_open if id <= unlocked else col_locked)
		m.set_shader_parameter("color", col)
		_pins[i]["node"].scale = Vector3(1.6, 1.0, 1.6) if id == sel else Vector3.ONE


# ------------------------------------------------------------------- paths --

func _make_paths() -> void:
	# the main line: a long figure of eight that crosses over itself
	var a := PackedVector3Array()
	var n := 260
	for i in n:
		var u := TAU * i / n
		a.append(Vector3(168.0 * sin(u) + 22.0 * sin(3.0 * u), 15.0 + 5.5 * cos(u), 96.0 * sin(2.0 * u) + 14.0 * sin(u)))
	_add_path(a, true, 5.2)
	# a second expressway sweeping across the north side
	var b := PackedVector3Array()
	for i in 150:
		var x := -EXTENT + 2.0 * EXTENT * i / 149.0
		b.append(Vector3(x, 12.0 + 2.0 * sin(x / 120.0), -178.0 + 34.0 * sin(x / 86.0)))
	_add_path(b, false, 6.4)
	# a third, lower, down the east side, passing under the main line's reach
	var c := PackedVector3Array()
	for i in 150:
		var z := -EXTENT + 2.0 * EXTENT * i / 149.0
		c.append(Vector3(238.0 + 30.0 * sin(z / 74.0), 9.0, z))
	_add_path(c, false, 5.2)
	# a stacked loop ramp in the south-west
	for k in 2:
		var r := PackedVector3Array()
		for i in 80:
			var u := TAU * i / 80.0 * (1.0 if k == 0 else -1.0)
			r.append(Vector3(-214.0 + 44.0 * cos(u), 9.0 + k * 8.0, 196.0 + 44.0 * sin(u)))
		_add_path(r, true, 4.4)


func _add_path(pts: PackedVector3Array, closed: bool, half: float) -> void:
	var lens := PackedFloat32Array()
	var total := 0.0
	lens.append(0.0)
	var count := pts.size() + (1 if closed else 0)
	for i in range(1, count):
		total += pts[(i - 1) % pts.size()].distance_to(pts[i % pts.size()])
		lens.append(total)
	_paths.append({"pts": pts, "len": lens, "total": total, "closed": closed, "half": half})


## Position and forward direction `d` metres along a path.
func _at(path: Dictionary, d: float) -> Array:
	var total: float = path["total"]
	d = fposmod(d, total)
	var lens: PackedFloat32Array = path["len"]
	var pts: PackedVector3Array = path["pts"]
	var i := lens.bsearch(d) - 1
	i = clampi(i, 0, lens.size() - 2)
	var p0 := pts[i % pts.size()]
	var p1 := pts[(i + 1) % pts.size()]
	var seg := maxf(lens[i + 1] - lens[i], 0.001)
	return [p0.lerp(p1, (d - lens[i]) / seg), (p1 - p0).normalized()]


func _near_road(p: Vector2, margin: float) -> bool:
	for path in _paths:
		var pts: PackedVector3Array = path["pts"]
		var lim: float = path["half"] + margin
		for i in range(0, pts.size(), 2):
			if Vector2(pts[i].x, pts[i].z).distance_squared_to(p) < lim * lim:
				return true
	return false


# -------------------------------------------------------------------- city --

func _c(c: Color) -> Color:
	return Color(c.r * 0.5, c.g * 0.5, c.b * 0.5)


## Art direction for the far city. Hazy daylight: towers are painted in two
## cool families (teal-grey and blue-violet) with dark crowns, and their feet
## dissolve into pale mist. Low-rise fill is dark and cluttered, so the big
## shapes read as huge. Warm colour is rationed: a few ochre blocks, red roof
## beacons and small signs.
const MIST := Color(0.74, 0.84, 0.80)
const PAL_TEAL := [Color(0.26, 0.44, 0.47), Color(0.34, 0.52, 0.54), Color(0.20, 0.36, 0.42), Color(0.40, 0.58, 0.58)]
const PAL_VIOLET := [Color(0.28, 0.31, 0.62), Color(0.36, 0.40, 0.72), Color(0.22, 0.25, 0.50), Color(0.32, 0.40, 0.66)]
const PAL_MID := [Color(0.40, 0.52, 0.56), Color(0.48, 0.60, 0.62), Color(0.58, 0.68, 0.68), Color(0.34, 0.46, 0.50), Color(0.44, 0.48, 0.62), Color(0.52, 0.56, 0.60)]
const PAL_LOW := [Color(0.23, 0.29, 0.31), Color(0.29, 0.33, 0.35), Color(0.33, 0.30, 0.31), Color(0.26, 0.34, 0.36), Color(0.36, 0.38, 0.38)]
const OCHRE := Color(0.76, 0.67, 0.25)
const BEACON := Color(0.95, 0.26, 0.16)
## Cluster centres [x, z, radius]: megatowers gather here.
const DISTRICTS := [[-70.0, -30.0, 170.0], [150.0, -120.0, 130.0], [-150.0, 140.0, 120.0], [95.0, 160.0, 110.0]]
## Fixed camera positions; buildings beside them stay low.
const CAM_SPOTS := [Vector2(-250, 250), Vector2(270, -230), Vector2(40, 330)]


func _district(c: Vector2) -> float:
	var k := 0.0
	for d in DISTRICTS:
		k = maxf(k, 1.0 - c.distance_to(Vector2(d[0], d[1])) / float(d[2]))
	return k


## Box whose sides run from `lo` at the foot to `hi` at the top.
func _gbox(mb: MeshBuf, mn: Vector3, mx: Vector3, lo: Color, hi: Color, top_c: Color) -> void:
	var l := _c(lo)
	for d in 4:
		var base := mb.v.size()
		mb.face(mn, mx, d, _w, _c(hi))
		mb.col[base + 2] = Color(l.r, l.g, l.b, 0.0)
		mb.col[base + 3] = Color(l.r, l.g, l.b, 0.0)
	mb.top(mn, mx, _w, _c(top_c))


## A flat panel standing just proud of one face of a box. a..b are -1..1
## across the face, y0..y1 its height.
func _panel(mb: MeshBuf, mid: Vector3, half: Vector3, d: int, a: float, b: float, y0: float, y1: float, col: Color) -> void:
	var e := 0.12
	var mn := Vector3(mid.x - half.x - e, y0, mid.z - half.z - e)
	var mx := Vector3(mid.x + half.x + e, y1, mid.z + half.z + e)
	if d == 0 or d == 2:
		mn.x = mid.x + half.x * a
		mx.x = mid.x + half.x * b
	else:
		mn.z = mid.z + half.z * a
		mx.z = mid.z + half.z * b
	mb.face(mn, mx, d, _w, _c(col))


func _build_city() -> void:
	var mb := MeshBuf.new()
	var e := EXTENT + 260.0
	mb.top(Vector3(-e, -0.2, -e), Vector3(e, 0.0, e), _w, _c(Color(0.36, 0.42, 0.43)))
	# surface streets on the block grid, with a centre line and crossings
	var road := _c(Color(0.22, 0.26, 0.29))
	var paint := _c(Color(0.84, 0.88, 0.84))
	var gx := -EXTENT
	while gx <= EXTENT:
		mb.top(Vector3(gx - 4.0, 0.0, -EXTENT), Vector3(gx + 4.0, 0.30, EXTENT), _w, road)
		mb.top(Vector3(-EXTENT, 0.0, gx - 4.0), Vector3(EXTENT, 0.32, gx + 4.0), _w, road)
		var s := -EXTENT
		while s < EXTENT:
			mb.top(Vector3(gx - 0.12, 0.0, s + 6.0), Vector3(gx + 0.12, 0.75, s + CELL - 6.0), _w, paint)
			mb.top(Vector3(s + 6.0, 0.0, gx - 0.12), Vector3(s + CELL - 6.0, 0.75, gx + 0.12), _w, paint)
			for k in 5:
				mb.top(Vector3(gx - 3.4 + k * 1.5, 0.0, s + 4.4), Vector3(gx - 2.7 + k * 1.5, 0.75, s + 6.0), _w, paint)
				mb.top(Vector3(s + 4.4, 0.0, gx - 3.4 + k * 1.5), Vector3(s + 6.0, 0.75, gx - 2.7 + k * 1.5), _w, paint)
			s += CELL
		gx += CELL
	# every block is a knot of low-rise or one or two mid-rises; the megatowers
	# are placed first and take four blocks each, streets and all
	var taken := {}
	var n := int((2.0 * EXTENT + 260.0) / CELL)
	for ix in n:
		for iz in n:
			var x0 := -EXTENT - 130.0 + ix * CELL
			var z0 := -EXTENT - 130.0 + iz * CELL
			var c2 := Vector2(x0 + CELL, z0 + CELL)
			var inner2 := absf(c2.x) < EXTENT and absf(c2.y) < EXTENT
			var free := not _near_road(c2, 62.0)
			for k in [Vector2i(ix, iz), Vector2i(ix + 1, iz), Vector2i(ix, iz + 1), Vector2i(ix + 1, iz + 1), Vector2i(ix - 1, iz), Vector2i(ix, iz - 1), Vector2i(ix - 1, iz - 1), Vector2i(ix + 1, iz - 1), Vector2i(ix - 1, iz + 1)]:
				if taken.has(k):
					free = false
			for spot in CAM_SPOTS:
				if c2.distance_to(spot) < 170.0:
					free = false
			for i in range(1, SITES.size()):
				if c2.distance_to(Vector2(SITES[i].x, SITES[i].z)) < 44.0:
					free = false
			var kd := _district(c2) if inner2 else 0.3
			if free and _rng.randf() < 0.12 + 0.6 * kd:
				for k in [Vector2i(ix, iz), Vector2i(ix + 1, iz), Vector2i(ix, iz + 1), Vector2i(ix + 1, iz + 1)]:
					taken[k] = true
				_mega(mb, Vector3(x0 + 6.0, 0, z0 + 6.0), Vector3(x0 + 2.0 * CELL - 6.0, 0, z0 + 2.0 * CELL - 6.0), _rng.randf_range(120.0, 165.0) + 55.0 * kd * _rng.randf(), inner2)
	for ix in n:
		for iz in n:
			if taken.has(Vector2i(ix, iz)):
				continue
			var x := -EXTENT - 130.0 + ix * CELL
			var z := -EXTENT - 130.0 + iz * CELL
			var c := Vector2(x + CELL * 0.5, z + CELL * 0.5)
			var inner := absf(c.x) < EXTENT and absf(c.y) < EXTENT
			var mn := Vector3(x + 5.0, 0, z + 5.0)
			var mx := Vector3(x + CELL - 5.0, 0, z + CELL - 5.0)
			if _near_road(c, 13.5):
				# under the expressway: sheds and yards wherever a pier is not
				_lowrise(mb, mn, mx, inner, 6.0)
			elif _rng.randf() < 0.05 and inner:
				_trees(mb, c)
			elif _near_road(c, 46.0):
				# keep sight lines to the expressways open
				if _rng.randf() < 0.3:
					_midrise(mb, mn, mx, _rng.randf_range(20.0, 32.0), inner)
				else:
					_lowrise(mb, mn, mx, inner)
			elif _rng.randf() < 0.68:
				if _rng.randf() < 0.4:
					# two slimmer buildings share the block
					var split := _rng.randf_range(-3.0, 3.0)
					_midrise(mb, mn, Vector3(c.x + split - 0.6, 0, mx.z), _rng.randf_range(30.0, 76.0), inner)
					_midrise(mb, Vector3(c.x + split + 0.6, 0, mn.z), mx, _rng.randf_range(30.0, 76.0), inner)
				else:
					_midrise(mb, mn, mx, _rng.randf_range(34.0, 84.0), inner)
			else:
				_lowrise(mb, mn, mx, inner)
	add_child(mb.instance(_mat))


## The giants: a core with shafts of different heights clamped to its sides,
## so the outline steps and no two read alike. Vertical lines only.
func _mega(mb: MeshBuf, mn: Vector3, mx: Vector3, h: float, detail: bool) -> void:
	var fam: Array = PAL_VIOLET if _rng.randf() < 0.42 else PAL_TEAL
	var wall: Color = fam[_rng.randi() % fam.size()]
	var mid := (mn + mx) * 0.5
	var half := (mx - mn) * 0.5
	var core := Vector3(half.x * _rng.randf_range(0.56, 0.72), 0, half.z * _rng.randf_range(0.56, 0.72))
	_shaft(mb, mid, core, h, wall, detail, true)
	var first := _rng.randi() % 4
	for i in _rng.randi_range(2, 4):
		var d := (first + i) % 4
		var sh := h * _rng.randf_range(0.46, 0.9)
		var tone: Color = fam[_rng.randi() % fam.size()]
		var c := mid
		var hs := Vector3.ZERO
		var slide := _rng.randf_range(-0.3, 0.3)
		var wide := _rng.randf_range(0.35, 0.8)
		if d == 0 or d == 2:
			var out := (half.z - core.z) * 0.5
			hs = Vector3(core.x * wide, 0, out)
			c += Vector3(core.x * slide, 0, (core.z + out) * (-1.0 if d == 0 else 1.0))
		else:
			var out := (half.x - core.x) * 0.5
			hs = Vector3(out, 0, core.z * wide)
			c += Vector3((core.x + out) * (1.0 if d == 1 else -1.0), 0, core.z * slide)
		_shaft(mb, c, hs, sh, tone, detail, false)
	# podium that ties the foot together, already half lost in the mist
	_gbox(mb, Vector3(mn.x - 3.0, 0, mn.z - 3.0), Vector3(mx.x + 3.0, _rng.randf_range(9.0, 16.0), mx.z + 3.0), wall.lerp(MIST, 0.6), wall.lerp(MIST, 0.4), wall.lerp(MIST, 0.5))


func _shaft(mb: MeshBuf, mid: Vector3, half: Vector3, h: float, wall: Color, detail: bool, crown: bool) -> void:
	var mn := Vector3(mid.x - half.x, 0, mid.z - half.z)
	var mx := Vector3(mid.x + half.x, h, mid.z + half.z)
	var dark := wall.darkened(0.42)
	_gbox(mb, mn, mx, wall.lerp(MIST, 0.72), wall.darkened(0.1), dark)
	# the dark crown that every tall building wears
	var ch := h * _rng.randf_range(0.05, 0.11)
	_gbox(mb, Vector3(mn.x - 0.15, h - ch, mn.z - 0.15), Vector3(mx.x + 0.15, h + 0.4, mx.z + 0.15), dark.lightened(0.1), dark, dark.darkened(0.2))
	if detail:
		for d in 4:
			var r := _rng.randf()
			if r < 0.6:
				# a recessed grid of dark glass with a few lit floors
				var a := _rng.randf_range(-0.85, -0.5)
				var b := _rng.randf_range(0.3, 0.85)
				var y0 := h * _rng.randf_range(0.35, 0.55)
				var y1 := h * _rng.randf_range(0.78, 0.88)
				_panel(mb, mid, half, d, a, b, y0, y1, wall.darkened(0.5))
				for i in 7:
					var fy := _rng.randf_range(y0 + 2.0, y1 - 2.0)
					var fa := _rng.randf_range(a, b - 0.3)
					_panel(mb, mid, half + Vector3(0.05, 0, 0.05), d, fa, minf(fa + _rng.randf_range(0.15, 0.5), b), fy, fy + 0.7, wall.lerp(Color(0.78, 0.92, 0.95), 0.75))
			elif r < 0.85:
				# a pale service ladder the full height
				var a2 := _rng.randf_range(-0.7, 0.5)
				_panel(mb, mid, half, d, a2, a2 + 0.10, h * 0.08, h - ch, wall.lightened(0.28))
				_panel(mb, mid, half, d, a2 + 0.14, a2 + 0.17, h * 0.2, h - ch, wall.darkened(0.3))
	if not crown:
		return
	# roof plant, masts and warning lights
	var top := Vector3(mid.x, h + 0.4, mid.z)
	mb.cube(top + Vector3(-half.x * 0.3, 2.0, half.z * 0.2), Vector3(half.x * 0.4, 2.0, half.z * 0.45), _c(dark.lightened(0.12)), _w)
	mb.cube(top + Vector3(half.x * 0.45, 1.2, -half.z * 0.4), Vector3(half.x * 0.25, 1.2, half.z * 0.25), _c(dark.lightened(0.2)), _w)
	for i in _rng.randi_range(1, 3):
		var p := top + Vector3(half.x * _rng.randf_range(-0.8, 0.8), 0, half.z * _rng.randf_range(-0.8, 0.8))
		var mh := _rng.randf_range(9.0, 26.0)
		mb.cube(p + Vector3(0, mh * 0.5, 0), Vector3(0.3, mh * 0.5, 0.3), _c(dark), _w)
		mb.cube(p + Vector3(0, mh + 0.7, 0), Vector3(0.7, 0.7, 0.7), _c(BEACON), _w)


## Ordinary office and housing blocks: horizontal window ribbons, a setback
## near the top, and now and then one painted ochre.
func _midrise(mb: MeshBuf, mn: Vector3, mx: Vector3, h: float, detail: bool) -> void:
	var wall: Color = PAL_MID[_rng.randi() % PAL_MID.size()]
	var accent := _rng.randf() < 0.07
	if accent:
		wall = OCHRE
	var mid := (mn + mx) * 0.5
	var half := (mx - mn) * 0.5
	var set_h := h * _rng.randf_range(0.68, 0.86)
	_gbox(mb, mn, Vector3(mx.x, set_h, mx.z), wall.lerp(MIST, 0.45), wall, wall.darkened(0.3))
	var up := Vector3(half.x * _rng.randf_range(0.5, 0.8), 0, half.z * _rng.randf_range(0.5, 0.8))
	var um := mid + Vector3((half.x - up.x) * _rng.randf_range(-1.0, 1.0), 0, (half.z - up.z) * _rng.randf_range(-1.0, 1.0))
	_gbox(mb, Vector3(um.x - up.x, set_h, um.z - up.z), Vector3(um.x + up.x, h, um.z + up.z), wall, wall.darkened(0.12), wall.darkened(0.38))
	if detail:
		var glass := Color(0.17, 0.25, 0.31) if not accent else Color(0.30, 0.38, 0.40)
		var y := 4.0
		while y < set_h - 2.0:
			for d in 4:
				_panel(mb, mid, half, d, -1.0, 1.0, y, y + 1.5, glass.lerp(MIST, 0.35 * (1.0 - y / set_h)))
			y += 4.2
		if _rng.randf() < 0.5:
			for d in 4:
				_panel(mb, mid, half + Vector3(0.1, 0, 0.1), d, -0.08, 0.08, 0.0, set_h, wall.lightened(0.12))
	var top := Vector3(um.x, h, um.z)
	mb.cube(top + Vector3(0, 1.0, 0), Vector3(up.x * 0.4, 1.0, up.z * 0.4), _c(wall.darkened(0.45)), _w)
	if _rng.randf() < 0.5:
		mb.prism(Vector3(mid.x - half.x * 0.5, set_h + 1.5, mid.z + half.z * 0.5), Vector2(1.3, 1.3), Vector2(1.3, 1.3), 1.5, _c(Color(0.56, 0.62, 0.62)), _w, 8)
	if _rng.randf() < 0.3:
		var mh := _rng.randf_range(5.0, 11.0)
		mb.cube(top + Vector3(up.x * 0.5, mh * 0.5, up.z * 0.5), Vector3(0.18, mh * 0.5, 0.18), _c(wall.darkened(0.5)), _w)
		mb.cube(top + Vector3(up.x * 0.5, mh + 0.4, up.z * 0.5), Vector3(0.4, 0.4, 0.4), _c(BEACON), _w)
	if detail and _rng.randf() < 0.16:
		_billboard(mb, Vector3(mid.x, set_h, mid.z + half.z * 0.8), half.x * 0.8)


## The old city between the giants: four small dark buildings to a block,
## roofs crowded with tanks, sheds and signs.
func _lowrise(mb: MeshBuf, mn: Vector3, mx: Vector3, detail: bool, max_h := 17.0) -> void:
	var mid := (mn + mx) * 0.5
	var sx := mid.x + _rng.randf_range(-2.5, 2.5)
	var sz := mid.z + _rng.randf_range(-2.5, 2.5)
	var lots := [[mn.x, mn.z, sx - 0.4, sz - 0.4], [sx + 0.4, mn.z, mx.x, sz - 0.4], [mn.x, sz + 0.4, sx - 0.4, mx.z], [sx + 0.4, sz + 0.4, mx.x, mx.z]]
	for lot in lots:
		var a := Vector3(lot[0], 0, lot[1])
		var b := Vector3(lot[2], _rng.randf_range(minf(5.0, max_h * 0.5), max_h), lot[3])
		var wall: Color = PAL_LOW[_rng.randi() % PAL_LOW.size()]
		_gbox(mb, a, b, wall.lerp(MIST, 0.12), wall, wall.lightened(0.22))
		if not detail:
			continue
		var lm := (a + b) * 0.5
		var lh := (b - a) * 0.5
		var y := 2.6
		while y < b.y - 1.6:
			for d in 4:
				_panel(mb, Vector3(lm.x, 0, lm.z), lh, d, -0.85, 0.85, y, y + 0.9, Color(0.11, 0.15, 0.18))
			y += 3.0
		var top := Vector3(lm.x, b.y, lm.z)
		var r := _rng.randf()
		if r < 0.35:
			mb.cube(top + Vector3(lh.x * 0.3, 0.9, -lh.z * 0.3), Vector3(lh.x * 0.4, 0.9, lh.z * 0.4), _c(wall.darkened(0.25)), _w)
		elif r < 0.6:
			mb.prism(top + Vector3(-lh.x * 0.3, 1.3, lh.z * 0.2), Vector2(1.1, 1.1), Vector2(1.1, 1.1), 1.3, _c(Color(0.48, 0.53, 0.52)), _w, 6)
		elif r < 0.72:
			# a small rooftop sign, the only loud colour down here
			var ad: Color = [Color(0.80, 0.20, 0.16), Color(0.90, 0.88, 0.80), OCHRE, Color(0.12, 0.50, 0.44)][_rng.randi() % 4]
			mb.cube(top + Vector3(0, 1.6, lh.z * 0.8), Vector3(lh.x * 0.8, 1.1, 0.12), _c(ad), _w)
			mb.cube(top + Vector3(0, 0.3, lh.z * 0.8), Vector3(0.1, 0.3, 0.1), _c(Color(0.2, 0.22, 0.22)), _w)


func _billboard(mb: MeshBuf, at: Vector3, bw: float) -> void:
	var ad: Color = [Color(0.16, 0.36, 0.72), Color(0.82, 0.22, 0.18), Color(0.92, 0.90, 0.84), Color(0.12, 0.52, 0.42), OCHRE][_rng.randi() % 5]
	mb.cube(at + Vector3(0, 2.2, 0), Vector3(0.12, 2.2, 0.12), _c(Color(0.3, 0.32, 0.32)), _w)
	mb.cube(at + Vector3(0, 6.2, 0), Vector3(bw, 2.0, 0.18), _c(ad), _w)
	mb.cube(at + Vector3(0, 6.2, 0.2), Vector3(bw * 0.62, 0.5, 0.03), _c(Color(0.96, 0.96, 0.92) if ad.v < 0.8 else Color(0.14, 0.18, 0.24)), _w)


func _trees(mb: MeshBuf, c: Vector2) -> void:
	for i in 7:
		var p := Vector3(c.x + _rng.randf_range(-8.0, 8.0), 0.0, c.y + _rng.randf_range(-8.0, 8.0))
		var s := _rng.randf_range(2.2, 4.0)
		mb.cube(p + Vector3(0, 1.6, 0), Vector3(0.25, 1.6, 0.25), _c(Color(0.28, 0.22, 0.16)), _w)
		var g := Color(0.20, 0.42, 0.20).lerp(Color(0.34, 0.52, 0.24), _rng.randf())
		mb.prism(p + Vector3(0, 3.2 + s * 0.6, 0), Vector2(s, s), Vector2(s * 0.55, s * 0.55), s * 0.75, _c(g), _w, 6, _c(g.lightened(0.15)))


# ------------------------------------------------------------------- roads --

func _quad(mb: MeshBuf, a: Vector3, b: Vector3, c: Vector3, d: Vector3, nrm: Vector3, col: Color) -> void:
	if (b - a).cross(d - a).dot(nrm) > 0.0:
		mb.quad(b, a, d, c, _w, nrm, col)
	else:
		mb.quad(a, b, c, d, _w, nrm, col)


func _build_roads() -> void:
	var mb := MeshBuf.new()
	var deck := _c(Color(0.27, 0.31, 0.35))
	var under := _c(Color(0.38, 0.43, 0.44))
	var wall := _c(Color(0.84, 0.87, 0.82))
	var paint := _c(Color(0.95, 0.95, 0.90))
	var up := Vector3.UP
	for path in _paths:
		var total: float = path["total"]
		var half: float = path["half"]
		var step := 3.0
		var count := int(total / step)
		var prev: Array = []
		for i in count + 1:
			var d := minf(i * step, total - 0.01) if not path["closed"] else fmod(i * step, total)
			if path["closed"] and i == count:
				d = 0.0
			var pt: Array = _at(path, d)
			var p: Vector3 = pt[0]
			var f: Vector3 = pt[1]
			var side := Vector3(-f.z, 0, f.x).normalized()
			var cur := [p, side]
			if not prev.is_empty():
				var p0: Vector3 = prev[0]
				var s0: Vector3 = prev[1]
				var l0 := p0 - s0 * half
				var r0 := p0 + s0 * half
				var l1 := p - side * half
				var r1 := p + side * half
				_quad(mb, l0, r0, r1, l1, up, deck)
				var drop := Vector3(0, -1.5, 0)
				_quad(mb, l0 + drop, r0 + drop, r1 + drop, l1 + drop, -up, under)
				# parapets and the deck edge below them
				for k in 2:
					var a0 := l0 if k == 0 else r0
					var a1 := l1 if k == 0 else r1
					var out := (-s0 if k == 0 else s0)
					var rise := Vector3(0, 1.15, 0)
					_quad(mb, a0 + rise, a1 + rise, a1 + drop, a0 + drop, out, wall)
					_quad(mb, a0 + rise - out * 0.3, a1 + rise - out * 0.3, a1 - out * 0.3, a0 - out * 0.3, -out, wall)
					_quad(mb, a0 + rise, a1 + rise, a1 + rise - out * 0.3, a0 + rise - out * 0.3, up, wall)
					# solid edge line
					var e0 := a0 - out * 0.75 + Vector3(0, 0.22, 0)
					var e1 := a1 - out * 0.75 + Vector3(0, 0.22, 0)
					_quad(mb, e0, e1, e1 - out * 0.16, e0 - out * 0.16, up, paint)
				# broken centre line, two dashes in five
				if i % 5 < 2:
					var lift := Vector3(0, 0.22, 0)
					_quad(mb, p0 - s0 * 0.09 + lift, p0 + s0 * 0.09 + lift, p + side * 0.09 + lift, p - side * 0.09 + lift, up, paint)
				# piers
				if i % 9 == 0:
					var base := Vector3(p.x, 0, p.z)
					mb.cube(base + Vector3(0, (p.y - 1.5) * 0.5, 0), Vector3(1.1, (p.y - 1.5) * 0.5, 1.1), under, _w)
					mb.cube(Vector3(p.x, p.y - 1.9, p.z), Vector3(absf(side.x) * half * 0.8 + 1.1, 0.4, absf(side.z) * half * 0.8 + 1.1), under, _w)
			prev = cur
	add_child(mb.instance(_mat))


# ---------------------------------------------------------------- vehicles --

func _build_van() -> void:
	van = Node3D.new()
	add_child(van)
	van.add_child(Traffic.build_crew_van(_car_mat))
	var sh := Fx.blob_shadow()
	sh.scale = Vector3(14.0, 1.0, 5.6)
	van.add_child(sh)
	van.scale = Vector3.ONE * 1.3
	_van_d = 40.0


func _add_car(i: int) -> void:
	var kinds := ["van", "truck", "van", "van", "truck"]
	var cols := Traffic.PAINT.keys()
	var node := Node3D.new()
	add_child(node)
	node.add_child(Traffic.build(kinds[i % kinds.size()], Traffic.PAINT[cols[i % cols.size()]], true, _car_mat))
	node.scale = Vector3.ONE * 1.25
	var pi: int = [0, 0, 0, 1, 1, 2, 2, 3, 4][i % 9]
	var path: Dictionary = _paths[pi]
	var lane := 1 if i % 2 == 0 else -1
	_cars.append({"node": node, "path": path, "d": path["total"] * fmod(i * 0.381966, 1.0), "v": 17.0 + lane * 2.0, "off": lane * path["half"] * 0.46})


func _ride(node: Node3D, path: Dictionary, d: float, off: float) -> void:
	var pt: Array = _at(path, d)
	var p: Vector3 = pt[0]
	var f: Vector3 = pt[1]
	var side := Vector3(-f.z, 0, f.x).normalized()
	node.position = p + side * off
	node.rotation.y = atan2(-f.z, f.x)
	node.rotation.z = asin(clampf(f.y, -0.5, 0.5))


# ------------------------------------------------------------------- shots --

func _next_shot() -> void:
	_shot = (_shot + 1) % _shots.size()
	_shot_t = 0.0


func _process(delta: float) -> void:
	_update(delta)


func _update(dt: float) -> void:
	t += dt
	_shot_t += dt
	var main: Dictionary = _paths[0]
	_van_d += 19.0 * dt
	_ride(van, main, _van_d, -main["half"] * 0.46)
	for car in _cars:
		car["d"] += car["v"] * dt
		_ride(car["node"], car["path"], car["d"], car["off"])
	var shot: Dictionary = _shots[_shot]
	if _shot_t > float(shot["time"]) and not close and _close_k <= 0.0:
		_next_shot()
		shot = _shots[_shot]
	var vp := van.position
	var k := _shot_t / float(shot["time"])
	var look := vp + Vector3(0, 1.5, 0)
	match String(shot["kind"]):
		"tele":
			# far down the road ahead, the van coming on through the bends
			var ahead: Array = _at(main, _van_d - _shot_t * 19.0 + float(shot["ahead"]) + 60.0)
			var a: Vector3 = ahead[0]
			var f: Vector3 = ahead[1]
			var side := Vector3(-f.z, 0, f.x)
			cam.position = a + side * float(shot["side"]) + Vector3(0, float(shot["up"]), 0)
		"top":
			# straight down on the interchange, turning slowly
			var lead: Array = _at(main, _van_d + float(shot["lead"]))
			var c: Vector3 = lead[0]
			var ang := float(shot["spin"]) * (k - 0.5) + _shot * 1.3
			cam.position = Vector3(c.x + sin(ang) * 50.0, float(shot["up"]), c.z + cos(ang) * 50.0)
			look = c
		_:
			var at: Vector3 = shot["at"]
			cam.position = at + Vector3(sin(k * 0.6) * 12.0, k * 6.0, 0)
			if String(shot["kind"]) == "wide":
				look = Vector3(vp.x * 0.35, 20.0, vp.z * 0.35 - 30.0)
	cam.fov = float(shot["fov"])
	cam.look_at(look)
	# the push-in: ease from whatever the shot was to a view riding behind the van
	_close_k = move_toward(_close_k, 1.0 if close else 0.0, dt / 2.4)
	if _close_k > 0.0:
		var e := _close_k * _close_k * (3.0 - 2.0 * _close_k)
		var here: Array = _at(main, _van_d)
		var f: Vector3 = here[1]
		var side := Vector3(-f.z, 0, f.x)
		var near_pos := vp - f * 17.0 + side * 6.5 + Vector3(0, 7.5, 0)
		var far_tf := cam.global_transform
		cam.position = near_pos
		cam.look_at(vp + f * 5.0 + Vector3(0, 1.6, 0))
		var near_tf := cam.global_transform
		cam.global_transform = far_tf.interpolate_with(near_tf, e)
		cam.fov = lerpf(float(shot["fov"]), 34.0, e)
	# the pull-out: up to a wide view of the whole city with the sites lit
	_map_k = move_toward(_map_k, 1.0 if map else 0.0, dt / 1.8)
	for pin in _pins:
		pin["node"].visible = _map_k > 0.25
	if _map_k > 0.0:
		var e2 := _map_k * _map_k * (3.0 - 2.0 * _map_k)
		var from_tf := cam.global_transform
		var from_fov := cam.fov
		cam.position = Vector3(sin(t * 0.05) * 24.0, 400.0, 385.0)
		cam.look_at(Vector3(0, 0, 25.0))
		var map_tf := cam.global_transform
		cam.global_transform = from_tf.interpolate_with(map_tf, e2)
		cam.fov = lerpf(from_fov, 47.0, e2)
