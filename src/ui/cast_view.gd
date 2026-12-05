extends Node3D
## Debug sheets of the T-pose cast built by tools/make_cast.py:
##   -- --scene=cast_view --arg=turn:oyama      front, side, back, three-quarter
##   -- --scene=cast_view --arg=face:oyama      four close views of the head
##   -- --scene=cast_view --arg=top:oyama       the in-game overhead angle
##   -- --scene=cast_view --arg=line:oyama+moth+kurobe   a line-up, facing front
## Not reachable from the game's menus.

var _mode := "turn"
var _names: Array = ["oyama"]


func setup(a: Variant, _cb: Variant = null) -> void:
	var kv := String(a).split(":", true, 1)
	_mode = kv[0]
	if kv.size() > 1:
		_names = Array(kv[1].split("+"))


func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.10, 0.14, 0.14)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var cam := Camera3D.new()
	add_child(cam)
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 3.3
	cam.position = Vector3(9.0, 1.0, 0.0)
	cam.look_at(Vector3(0, 0.95, 0))
	cam.current = true
	var yaws := [0.0, -PI * 0.5, PI, -0.7]
	var spots := [1.95, 0.75, -0.45, -2.0]
	var who: Array = []
	match _mode:
		"top":
			cam.position = Vector3(5.0, 8.0, 0.0)
			cam.look_at(Vector3(0, 0.9, 0))
		"face":
			cam.size = 1.15
			cam.position = Vector3(9.0, 1.45, 0.0)
			cam.look_at(Vector3(0, 1.45, 0))
			yaws = [0.0, -0.7, -PI * 0.5, 2.5]
			spots = [0.78, 0.26, -0.26, -0.78]
		"line":
			yaws = []
			spots = []
			cam.size = 2.6
			cam.look_at(Vector3(0, 1.0, 0))
			for i in _names.size():
				yaws.append(0.0)
				spots.append(((_names.size() - 1) * 0.5 - i) * 0.72)
				who.append(_names[i])
		"heads":
			yaws = []
			spots = []
			cam.size = 1.15
			cam.position = Vector3(9.0, 1.45, 0.0)
			cam.look_at(Vector3(0, 1.45, 0))
			for i in _names.size():
				yaws.append(-0.35)
				spots.append(((_names.size() - 1) * 0.5 - i) * 0.33)
				who.append(_names[i])
	for i in yaws.size():
		var n: String = who[i] if who.size() > i else _names[0]
		var mi := figure(n, Vector3(0.0, 0.0, -0.6) if is_equal_approx(yaws[i], -0.7) else Vector3.ZERO)
		# the meshes face +Z (Mixamo's convention); the game's figures face +X
		mi.rotation.y = PI * 0.5 + yaws[i]
		mi.position = Vector3(0, 0, spots[i])
		if _mode == "line":
			# arms down for the line-up would need the rig; pack them close instead
			mi.rotation.y += -0.45
		add_child(mi)


static func figure(n: String, wind := Vector3.ZERO) -> MeshInstance3D:
	var mesh: Mesh = load("res://assets/characters/%s/%s_tpose.obj" % [n, n])
	var tex: Texture2D = load("res://assets/characters/%s/%s.png" % [n, n])
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	for sidx in mesh.get_surface_count():
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/toon.gdshader")
		m.set_shader_parameter("tex", tex)
		m.set_shader_parameter("light_dir", Vector3(0.75, 0.8, 0.45))
		m.set_shader_parameter("tint", Vector3(1.12, 1.12, 1.12))
		var mat_name := String(mesh.surface_get_material(sidx).resource_name)
		if mat_name.contains("hair"):
			m.set_shader_parameter("sway", 0.05)
			m.set_shader_parameter("sway_rect", Vector4(160.0 / 256.0, 0.0, 192.0 / 256.0, 64.0 / 256.0))
			m.set_shader_parameter("wind", wind)
		if mat_name.contains("visor"):
			m.set_shader_parameter("shadow", Vector3(0.9, 0.95, 1.0))
			m.set_shader_parameter("tint", Vector3(1.3, 1.3, 1.3))
		mi.set_surface_override_material(sidx, m)
	return mi
