class_name VanRide
extends Node3D
## The crew van on a Tokyo avenue at dusk: an endless street that scrolls past
## while the van holds the middle of the frame. Used behind the title menu, as
## the hub between missions, and as the set for the pursuit sequence.
##
## Forward is -Z. The van stays near the origin and the street moves.

const CHUNK := 24.0
const CHUNKS := 9
const LANES := [-5.25, -1.75, 1.75, 5.25]
const ROAD_HALF := 7.4
const FOG := Color(0.24, 0.23, 0.42)      # dusk: blue-violet haze
const DUSK := Vector3(0.64, 0.63, 0.86)   # every driving scene is graded down to it

var cam: Camera3D
var van: Node3D
var sena: Humanoid
var moth: Humanoid
var driver: Humanoid
var sena_holder: Node3D
var speed := 15.0
var view := "title"         # title | hub | chase | aim
var van_x := -1.75
var traffic: Array = []     # {"node", "x", "z", "v", "kind"}
var shake := 0.0
var t := 0.0
var aim_dir := Vector3(0, 0, -1)

var _chunks: Array = []
var _world_mat: ShaderMaterial
var _actor_mat: ShaderMaterial
var _sena_mat: ShaderMaterial
var _rng := RandomNumberGenerator.new()
var _cam_pos := Vector3.ZERO
var _cam_look := Vector3.ZERO
var _cam_fov := 40.0
var _snap := true
var _bay := Vector3(0.1, 0.62, 0.2)
var _door := Vector3(-0.84, 0.60, 0.62)   # the sill of the open sliding door
var _wheels: Array = []
var _lean := 0.0
var _last_x := -1.75


static func mat(tint: Vector3, fog_near := 55.0, fog_far := 230.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/actor.gdshader")
	m.set_shader_parameter("atlas", Tex.texture)
	m.set_shader_parameter("tint", tint * DUSK)
	m.set_shader_parameter("fog_color", FOG)
	m.set_shader_parameter("fog_near", fog_near)
	m.set_shader_parameter("fog_far", fog_far)
	return m


func _ready() -> void:
	_rng.seed = 20410704
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = FOG
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	cam = Camera3D.new()
	cam.near = 0.3
	cam.far = 180.0
	add_child(cam)
	cam.current = true
	_world_mat = mat(Vector3(1.10, 1.08, 1.02))
	_actor_mat = mat(Vector3(1.12, 1.10, 1.05))
	_sena_mat = mat(Vector3(1.12, 1.10, 1.05))
	for i in CHUNKS:
		var c := _build_chunk(i)
		c.position.z = 30.0 - i * CHUNK
		add_child(c)
		_chunks.append(c)
	_build_van()
	for i in 6:
		_add_traffic(i)
	_update(0.0)


# ------------------------------------------------------------------ street --

func _build_chunk(index: int) -> Node3D:
	var node := Node3D.new()
	var mb := MeshBuf.new()
	var w := Tex.uv("white")
	var asphalt := Color(0.30, 0.32, 0.34)
	var paint := Color(0.92, 0.92, 0.88)
	# carriageway, kerbs, pavements
	_box(mb, Vector3(-ROAD_HALF, -0.3, -CHUNK), Vector3(ROAD_HALF, 0.0, 0.0), asphalt)
	for s in [-1.0, 1.0]:
		_box(mb, Vector3(minf(s * ROAD_HALF, s * 11.0), -0.3, -CHUNK), Vector3(maxf(s * ROAD_HALF, s * 11.0), 0.16, 0.0), Color(0.58, 0.60, 0.58))
		_box(mb, Vector3(s * ROAD_HALF - 0.12, 0.0, -CHUNK), Vector3(s * ROAD_HALF + 0.12, 0.012, 0.0), paint)
	for lx in [-3.5, 0.0, 3.5]:
		for k in 4:
			var z0 := -k * 6.0 - 0.8
			_box(mb, Vector3(lx - 0.07, 0.0, z0 - 2.4), Vector3(lx + 0.07, 0.012, z0), paint)
	# a zebra crossing and signal gantry on some blocks, a rail viaduct on others
	if index % 3 == 1:
		for k in 9:
			var x0 := -ROAD_HALF + 0.6 + k * 1.6
			_box(mb, Vector3(x0, 0.0, -15.5), Vector3(x0 + 0.8, 0.014, -11.5), Color(0.92, 0.92, 0.88))
		for s in [-1.0, 1.0]:
			_box(mb, Vector3(s * 7.9 - 0.08, 0, -10.6), Vector3(s * 7.9 + 0.08, 5.4, -10.4), Color(0.2, 0.22, 0.22))
		_box(mb, Vector3(-7.9, 5.3, -10.6), Vector3(7.9, 5.45, -10.4), Color(0.5, 0.52, 0.52))
		for lx in [-5.25, -1.75, 1.75, 5.25]:
			_box(mb, Vector3(lx - 0.55, 4.75, -10.7), Vector3(lx + 0.55, 5.25, -10.45), Color(0.05, 0.06, 0.06))
			_box(mb, Vector3(lx - 0.42, 4.88, -10.42), Vector3(lx - 0.18, 5.12, -10.40), Color(0.3, 1.6, 1.0))
	elif index % 4 == 2:
		_box(mb, Vector3(-13.0, 7.0, -14.0), Vector3(13.0, 8.3, -8.0), Color(0.66, 0.67, 0.64))
		_box(mb, Vector3(-13.0, 8.3, -14.0), Vector3(13.0, 9.2, -13.7), Color(0.20, 0.22, 0.22))
		_box(mb, Vector3(-13.0, 8.3, -8.3), Vector3(13.0, 9.2, -8.0), Color(0.20, 0.22, 0.22))
		for s in [-1.0, 1.0]:
			_box(mb, Vector3(s * 9.0 - 0.7, 0, -12.0), Vector3(s * 9.0 + 0.7, 7.0, -10.0), Color(0.22, 0.24, 0.24))
		_box(mb, Vector3(-13.0, 6.9, -13.9), Vector3(13.0, 7.0, -13.7), Color(0.8, 0.55, 0.2))
	# street lamps and utility poles with sagging lines
	for s in [-1.0, 1.0]:
		for z in [-4.0, -16.0]:
			var px: float = s * 8.1
			_box(mb, Vector3(px - 0.07, 0, z - 0.07), Vector3(px + 0.07, 6.2, z + 0.07), Color(0.18, 0.20, 0.20))
			_box(mb, Vector3(minf(px, px - s * 1.6), 6.1, z - 0.06), Vector3(maxf(px, px - s * 1.6), 6.22, z + 0.06), Color(0.18, 0.20, 0.20))
			_box(mb, Vector3(px - s * 1.6 - 0.25, 5.96, z - 0.14), Vector3(px - s * 1.6 + 0.25, 6.08, z + 0.14), Color(0.86, 0.86, 0.82))
		var ux: float = s * 10.4
		_box(mb, Vector3(ux - 0.1, 0, -10.1), Vector3(ux + 0.1, 8.0, -9.9), Color(0.16, 0.15, 0.14))
		_box(mb, Vector3(ux - 0.9, 7.4, -10.06), Vector3(ux + 0.9, 7.52, -9.94), Color(0.16, 0.15, 0.14))
		for wx in [-0.8, 0.0, 0.8]:
			_box(mb, Vector3(ux + wx - 0.02, 7.3, -CHUNK), Vector3(ux + wx + 0.02, 7.34, 0.0), Color(0.03, 0.03, 0.03))
	# buildings shoulder to shoulder, with lit windows and stacked signs
	for s in [-1.0, 1.0]:
		var z := 0.0
		while z > -CHUNK + 0.1:
			var width := minf(_rng.randf_range(5.0, 11.0), z + CHUNK)
			if z - width > -CHUNK and z - width < -CHUNK + 4.0:
				width = z + CHUNK
			_building(mb, s, z, width)
			z -= width
	node.add_child(mb.instance(_world_mat))
	return node


func _box(mb: MeshBuf, a: Vector3, b: Vector3, c: Color) -> void:
	var mn := Vector3(minf(a.x, b.x), minf(a.y, b.y), minf(a.z, b.z))
	var mx := Vector3(maxf(a.x, b.x), maxf(a.y, b.y), maxf(a.z, b.z))
	mb.cube((mn + mx) * 0.5, (mx - mn) * 0.5, Color(c.r * 0.5, c.g * 0.5, c.b * 0.5), Tex.uv("white"))


func _building(mb: MeshBuf, s: float, z: float, width: float) -> void:
	var walls := [Color(0.80, 0.80, 0.76), Color(0.70, 0.72, 0.72), Color(0.86, 0.84, 0.78), Color(0.62, 0.66, 0.68), Color(0.76, 0.70, 0.64), Color(0.66, 0.74, 0.76)]
	var wall: Color = walls[_rng.randi() % walls.size()]
	var h := _rng.randf_range(9.0, 20.0)
	if _rng.randf() < 0.3:
		h = _rng.randf_range(24.0, 44.0)
	var face := s * 11.0
	var back := s * (11.0 + _rng.randf_range(9.0, 14.0))
	_box(mb, Vector3(face, 0, z - width + 0.15), Vector3(back, h, z - 0.15), wall)
	# shopfront: a lit strip at street level under an awning
	var shop: Color = [Color(0.30, 0.36, 0.40), Color(0.24, 0.34, 0.38), Color(0.40, 0.36, 0.30), Color(0.28, 0.32, 0.42)][_rng.randi() % 4]
	_box(mb, Vector3(face - s * 0.04, 0.5, z - width + 0.6), Vector3(face, 2.6, z - 0.6), shop * 0.75)
	var aw: Color = [Color(0.75, 0.28, 0.22), Color(0.22, 0.48, 0.50), Color(0.72, 0.55, 0.22), Color(0.28, 0.34, 0.52)][_rng.randi() % 4]
	_box(mb, Vector3(face - s * 1.3, 2.9, z - width + 0.4), Vector3(face, 3.05, z - 0.4), aw)
	# windows: one lit band per floor, broken into bays
	var floors := int((h - 4.5) / 3.1)
	var bays := maxi(int(width / 2.2), 1)
	var bay_w := (width - 0.8) / bays
	for f in floors:
		var y := 4.6 + f * 3.1
		for b in bays:
			var r := _rng.randf()
			var col := Color(0.05, 0.08, 0.09)
			col = Color(0.22, 0.30, 0.36)
			if r < 0.3:
				col = Color(0.36, 0.48, 0.56)
			elif r < 0.42:
				col = Color(0.86, 0.88, 0.84)    # blinds down
			var z0 := z - 0.4 - b * bay_w
			_box(mb, Vector3(face - s * 0.03, y, z0 - bay_w + 0.25), Vector3(face, y + 1.5, z0 - 0.25), col * 0.8)
	# signs: vertical boards on brackets with blocks of light for lettering
	var signs := _rng.randi_range(1, 3)
	for i in signs:
		var neon: Color = [Color(0.90, 0.24, 0.18), Color(0.16, 0.56, 0.52), Color(0.96, 0.70, 0.16), Color(0.20, 0.38, 0.80), Color(0.96, 0.96, 0.92), Color(0.12, 0.14, 0.18)][_rng.randi() % 6]
		var sz := z - _rng.randf_range(0.8, maxf(width - 0.8, 0.9))
		var y0 := _rng.randf_range(4.0, minf(h - 4.5, 10.0))
		var sh := _rng.randf_range(2.6, 4.6)
		var out := _rng.randf_range(0.9, 1.6)
		_box(mb, Vector3(face - s * out, y0, sz - 0.09), Vector3(face - s * 0.15, y0 + sh, sz + 0.09), Color(0.94, 0.94, 0.90) if neon.v < 0.9 else Color(0.80, 0.22, 0.18))
		var n := int(sh / 0.85)
		for k in n:
			var yy := y0 + 0.2 + k * (sh - 0.3) / n
			for zz in [sz - 0.11, sz + 0.095]:
				_box(mb, Vector3(face - s * (out - 0.14), yy, zz), Vector3(face - s * 0.3, yy + 0.55, zz + 0.015), neon)
	# roof clutter
	if _rng.randf() < 0.6:
		var cx := face + s * _rng.randf_range(2.0, 5.0)
		var cz := z - width * 0.5
		_box(mb, Vector3(cx - 1.0, h, cz - 1.0), Vector3(cx + 1.0, h + 1.6, cz + 1.0), wall.darkened(0.25))
		if _rng.randf() < 0.5:
			_box(mb, Vector3(cx - 0.05, h + 1.6, cz - 0.05), Vector3(cx + 0.05, h + 5.0, cz + 0.05), Color(0.14, 0.15, 0.15))
			_box(mb, Vector3(cx - 0.12, h + 4.9, cz - 0.12), Vector3(cx + 0.12, h + 5.1, cz + 0.12), Color(0.9, 0.2, 0.15))


# --------------------------------------------------------------------- van --

func _build_van() -> void:
	van = Node3D.new()
	add_child(van)
	var mb := MeshBuf.new()
	var w := Tex.uv("white")
	var body := Color(0.33, 0.43, 0.40)
	var roof := Color(0.40, 0.50, 0.47)
	var trim := Color(0.05, 0.06, 0.065)
	var glass := Color(0.10, 0.20, 0.24)
	var inner := Color(0.07, 0.085, 0.09)
	# chassis and floor
	mb.cube(Vector3(0, 0.50, 0), Vector3(1.02, 0.10, 2.85), trim, w)
	mb.cube(Vector3(0, 0.44, -2.92), Vector3(1.05, 0.14, 0.08), trim, w)
	mb.cube(Vector3(0, 0.44, 2.92), Vector3(1.05, 0.14, 0.08), trim, w)
	# cab
	mb.cube(Vector3(0, 0.95, -2.35), Vector3(1.04, 0.36, 0.50), body, w)
	mb.cube(Vector3(0, 1.62, -2.86), Vector3(0.92, 0.36, 0.015), glass, w)
	for sx in [-1.04, 1.04]:
		mb.cube(Vector3(sx, 1.02, -1.95), Vector3(0.02, 0.44, 0.74), body, w)
		mb.cube(Vector3(sx, 1.66, -1.52), Vector3(0.02, 0.30, 0.06), body, w)
		mb.cube(Vector3(sx, 1.66, -2.80), Vector3(0.02, 0.30, 0.06), body, w)
		mb.cube(Vector3(sx * 1.01, 1.62, -2.14), Vector3(0.008, 0.26, 0.56), Color(glass.r, glass.g, glass.b) * 0.8, w)
		mb.cube(Vector3(sx * 1.12, 1.45, -2.60), Vector3(0.05, 0.10, 0.06), trim, w)
	mb.cube(Vector3(0, 2.02, -2.08), Vector3(1.04, 0.05, 0.80), roof, w)
	mb.cube(Vector3(0, 1.30, -1.26), Vector3(1.02, 0.72, 0.03), inner, w)     # bulkhead
	# bay: right wall whole, left wall open between the pillars
	mb.cube(Vector3(1.04, 1.38, 0.78), Vector3(0.02, 0.82, 2.06), body, w)
	mb.cube(Vector3(-1.04, 1.38, -1.06), Vector3(0.02, 0.82, 0.22), body, w)
	mb.cube(Vector3(-1.04, 1.38, 2.42), Vector3(0.02, 0.82, 0.42), body, w)
	mb.cube(Vector3(-1.04, 0.72, 0.68), Vector3(0.02, 0.14, 1.52), body, w)
	mb.cube(Vector3(-1.10, 1.42, 2.30), Vector3(0.02, 0.72, 0.86), body.lightened(0.06), w)   # door slid back
	mb.cube(Vector3(0, 1.38, 2.84), Vector3(1.04, 0.82, 0.02), body, w)
	mb.cube(Vector3(0, 1.62, 2.87), Vector3(0.70, 0.24, 0.01), glass, w)
	mb.cube(Vector3(0, 2.22, 0.78), Vector3(1.04, 0.04, 2.06), roof, w)
	# grab rail over the door she leans out of
	mb.cube(Vector3(-1.00, 2.10, 0.62), Vector3(0.02, 0.02, 0.70), trim, w)
	# sensor mast, dish and a light bar that stays dark
	mb.cube(Vector3(0.62, 2.9, 2.3), Vector3(0.03, 0.66, 0.03), trim, w)
	mb.cube(Vector3(0.62, 3.5, 2.3), Vector3(0.22, 0.03, 0.22), Color(0.3, 0.33, 0.33), w)
	mb.cube(Vector3(-0.5, 2.38, 2.35), Vector3(0.28, 0.12, 0.28), Color(0.22, 0.25, 0.25), w)
	mb.cube(Vector3(0, 2.11, -2.3), Vector3(0.6, 0.04, 0.10), trim, w)
	# amber flank stripe, lamps, plates
	for sx in [-1.065, 1.065]:
		mb.cube(Vector3(sx, 0.92, -2.2), Vector3(0.006, 0.03, 0.62), Color(0.75, 0.42, 0.12), w)
	mb.cube(Vector3(1.065, 0.92, 0.8), Vector3(0.006, 0.03, 2.0), Color(0.75, 0.42, 0.12), w)
	for sx in [-0.72, 0.72]:
		mb.cube(Vector3(sx, 0.86, -2.87), Vector3(0.2, 0.08, 0.012), Color(1.0, 0.98, 0.85), w)
		mb.cube(Vector3(sx, 0.9, 2.87), Vector3(0.16, 0.10, 0.012), Color(1.0, 0.16, 0.12), w)
	mb.cube(Vector3(0, 0.62, 2.935), Vector3(0.22, 0.09, 0.01), Color(0.55, 0.57, 0.55), w)
	# the console against the bulkhead and a second rack on the right wall
	mb.cube(Vector3(0.05, 0.92, -1.02), Vector3(0.78, 0.32, 0.20), Color(0.12, 0.14, 0.15), w)
	mb.cube(Vector3(0.74, 1.25, 1.2), Vector3(0.24, 0.62, 0.9), Color(0.10, 0.12, 0.13), w)
	mb.cube(Vector3(0.1, 0.84, 0.45), Vector3(0.24, 0.24, 0.24), Color(0.14, 0.16, 0.16), w)    # her seat
	van.add_child(mb.instance(_actor_mat))
	# screens and status lights glow whatever the light outside
	var glow := MeshBuf.new()
	for i in 3:
		glow.cube(Vector3(-0.45 + i * 0.5, 1.56, -1.21), Vector3(0.21, 0.17, 0.01), Color.WHITE, w)
	for i in 5:
		glow.cube(Vector3(0.49, 0.9 + i * 0.22, 0.5 + (i % 2) * 0.7), Vector3(0.01, 0.05, 0.14), Color.WHITE, w)
	van.add_child(glow.solid().instance(Fx.emit_mat(Color(0.35, 1.0, 0.82), 0.25)))
	var amber := MeshBuf.new()
	amber.cube(Vector3(0.49, 1.7, 1.75), Vector3(0.01, 0.04, 0.05), Color.WHITE, w)
	amber.cube(Vector3(0.3, 1.26, -1.19), Vector3(0.05, 0.02, 0.01), Color.WHITE, w)
	van.add_child(amber.solid().instance(Fx.emit_mat(Color(1.0, 0.6, 0.2), 0.6)))
	# the lead from the console to the socket at the back of her neck
	var lead := MeshBuf.new()
	lead.cube(Vector3(0.1, 1.42, -0.42), Vector3(0.012, 0.012, 0.52), Color(0.02, 0.02, 0.02), w)
	lead.cube(Vector3(0.1, 1.30, -0.94), Vector3(0.012, 0.13, 0.012), Color(0.02, 0.02, 0.02), w)
	var lead_mi := lead.instance(_actor_mat)
	lead_mi.name = "Lead"
	van.add_child(lead_mi)
	# wheels
	for sx in [-0.98, 0.98]:
		for sz in [-1.95, 1.75]:
			var wh := MeshBuf.new()
			wh.prism(Vector3.ZERO, Vector2(0.40, 0.40), Vector2(0.40, 0.40), 0.14, Color(0.035, 0.035, 0.04), w, 10)
			var mi := wh.instance(_actor_mat)
			mi.position = Vector3(sx, 0.40, sz)
			mi.rotation.z = PI * 0.5
			van.add_child(mi)
			_wheels.append(mi)
	var sh := Fx.blob_shadow()
	sh.scale = Vector3(5.4, 1.0, 14.0)
	van.add_child(sh)
	# crew
	sena_holder = Node3D.new()
	van.add_child(sena_holder)
	set_suit(G.suit)
	moth = Humanoid.make("moth", _actor_mat)
	moth.position = Vector3(0.30, 0.6, 1.02)
	moth.rotation.y = PI * 0.9
	van.add_child(moth)
	driver = Humanoid.make("civ_worker", _actor_mat)
	driver.position = Vector3(0.5, 0.2, -1.9)
	driver.rotation.y = PI * 0.5
	driver.crouch = 1.0
	van.add_child(driver)


func set_suit(i: int) -> void:
	if sena:
		sena.queue_free()
	sena = SenaRig.make_rig(Player.SUITS[posmod(i, Player.SUITS.size())]["look"], _sena_mat)
	sena_holder.add_child(sena)
	sena.rotation.y = PI * 0.5


# ----------------------------------------------------------------- traffic --

func _add_traffic(i: int) -> void:
	var kinds := ["van", "truck", "van", "van", "truck", "van"]
	var cols := ["white", "silver", "yellow", "blue", "green", "cream"]
	var node := Node3D.new()
	add_child(node)
	var m := Traffic.build(kinds[i % kinds.size()], Traffic.PAINT[cols[i % cols.size()]], true, _world_mat)
	m.rotation.y = PI * 0.5
	node.add_child(m)
	var lane: float = [1.75, 5.25][i % 2]
	var car := {"node": node, "x": lane, "z": -18.0 - i * 21.0, "v": _rng.randf_range(9.0, 12.0), "kind": kinds[i % kinds.size()]}
	traffic.append(car)


func _tick_traffic(dt: float) -> void:
	for car in traffic:
		car["z"] += (speed - car["v"]) * dt
		if car["z"] > 34.0:
			car["z"] = -120.0 - _rng.randf_range(0.0, 30.0)
			var lanes: Array = LANES.duplicate()
			if view == "title" or view == "hub":
				# keep the camera side of the van clear
				lanes = [1.75, 5.25]
			car["x"] = lanes[_rng.randi() % lanes.size()]
			car["v"] = _rng.randf_range(9.0, 12.0)
		elif car["z"] < -150.0:
			car["z"] = 30.0
		var n: Node3D = car["node"]
		n.position = Vector3(car["x"], 0.0, car["z"])


# ------------------------------------------------------------------ update --

func _process(delta: float) -> void:
	_update(delta)


func _update(dt: float) -> void:
	t += dt
	for c in _chunks:
		c.position.z += speed * dt
		if c.position.z > 30.0 + CHUNK:
			c.position.z -= CHUNK * CHUNKS
	_tick_traffic(dt)
	# the van rides its springs and leans into lane changes
	var vx := (van_x - _last_x) / maxf(dt, 0.0001)
	_last_x = van_x
	_lean = lerpf(_lean, clampf(vx * 0.012, -0.07, 0.07), 1.0 - exp(-dt * 6.0))
	van.position = Vector3(van_x, sin(t * 7.3) * 0.012 + sin(t * 2.1) * 0.01, 0.0)
	van.rotation = Vector3(sin(t * 1.7) * 0.004, clampf(-vx * 0.02, -0.12, 0.12), _lean)
	_pose_crew(dt)
	_camera(dt)


func _pose_crew(dt: float) -> void:
	var out := view == "chase" or view == "aim"
	var lead := van.get_node_or_null("Lead")
	if lead:
		lead.visible = not out
	if out:
		# braced in the open sliding door, leaning out, turning with the reticle
		sena_holder.position = sena_holder.position.lerp(_door, 1.0 - exp(-dt * 8.0))
		sena_holder.rotation.z = lerpf(sena_holder.rotation.z, 0.24, 1.0 - exp(-dt * 6.0))
		sena.crouch = 0.3
		sena.set_rifle(true)
		sena.aim = 1.0
		sena.pose = ""
		# leaning out of a van at speed: the road, and the air, run back past her
		(sena as SenaRig).wind = Vector3(0.0, 0.0, speed * 0.8)
		var yaw := atan2(-aim_dir.z, aim_dir.x)
		sena.rotation.y = lerp_angle(sena.rotation.y, yaw - van.rotation.y, 1.0 - exp(-dt * 14.0))
	else:
		# jacked in at the console
		sena_holder.position = sena_holder.position.lerp(_bay + Vector3(0, -0.36, 0), 1.0 - exp(-dt * 8.0))
		sena_holder.rotation.z = lerpf(sena_holder.rotation.z, 0.0, 1.0 - exp(-dt * 6.0))
		sena.crouch = 1.0
		sena.set_rifle(false)
		sena.aim = 0.0
		sena.pose = "hack"
		(sena as SenaRig).wind = Vector3.ZERO
		sena.rotation.y = lerp_angle(sena.rotation.y, PI * 0.5, 1.0 - exp(-dt * 8.0))
	sena.move = 0.0
	sena.animate(dt)
	moth.move = 0.0
	moth.animate(dt)
	driver.animate(dt)


func _camera(dt: float) -> void:
	var p := van.position
	var want_pos: Vector3
	var want_look: Vector3
	var fov := 40.0
	match view:
		"hub":
			want_pos = p + Vector3(-4.6, 2.15, 1.7 + sin(t * 0.21) * 0.5)
			want_look = p + Vector3(1.6, 1.25, -0.4)
			fov = 38.0
		"chase":
			# over her shoulder in the open door, a little wider than the steady aim
			# It follows the reticle only part of the way, and never crosses into the van.
			var cd := (aim_dir * 0.45 + Vector3(0, 0, -0.55)).normalized()
			want_pos = Vector3(minf(p.x - 2.1 - cd.x * 2.0, p.x - 2.4), 2.45, 0.62 - cd.z * 3.1)
			want_look = Vector3(p.x - 1.5, 1.75, 0.62) + cd * 14.0
			fov = 48.0
		"aim":
			want_pos = Vector3(p.x - 2.0 - aim_dir.x * 1.5, 2.3, 0.62 - aim_dir.z * 2.4)
			want_look = Vector3(p.x - 1.5, 1.8, 0.62) + aim_dir * 14.0
			fov = 38.0
		_:
			# title: a slow drift around the open side of the van
			var a := sin(t * 0.13) * 0.55
			want_pos = p + Vector3(-7.2 - cos(a) * 0.8, 2.5 + sin(t * 0.09) * 0.5, 3.6 + sin(a) * 4.0)
			want_look = p + Vector3(0.3, 1.25, -0.6)
			fov = 36.0
	var k := 1.0 if _snap else 1.0 - exp(-dt * 4.5)
	_snap = false
	_cam_pos = _cam_pos.lerp(want_pos, k)
	_cam_look = _cam_look.lerp(want_look, k)
	_cam_fov = lerpf(_cam_fov, fov, k)
	var sh := Vector3.ZERO
	if shake > 0.0:
		shake = maxf(shake - dt * 1.8, 0.0)
		sh = Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * shake * 0.35
	cam.position = _cam_pos + sh
	cam.fov = _cam_fov
	cam.look_at(_cam_look)


func set_view(v: String, snap := false) -> void:
	view = v
	_snap = _snap or snap
