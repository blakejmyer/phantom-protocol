extends Node3D
## Debug line-up of character models:  -- --scene=model_view [--arg=front|top]
## Not reachable from the game's menus.

var _view := "front"
var _rigs: Array = []


func _process(dt: float) -> void:
	for r in _rigs:
		r.animate(dt)


func setup(a: Variant, _cb: Variant = null) -> void:
	_view = String(a)


func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.10, 0.14, 0.14)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 24.0
	if _view == "top":
		cam.position = Vector3(3.2, 6.3, 0.0)
		cam.look_at(Vector3(0, 1.0, 0))
	else:
		cam.position = Vector3(6.2, 1.7, 0.0)
		cam.look_at(Vector3(0, 1.15, 0))
	cam.current = true
	var names := ["sena", "patrol", "heavy", "oyama", "moth"]
	if _view == "strike":
		names = ["sena"]
	if _view == "turn":
		names = ["sena", "sena", "sena", "sena", "sena", "sena"]
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = 4.1
		cam.position = Vector3(9.0, 1.25, 0.0)
		cam.look_at(Vector3(0, 0.95, 0))
	if _view == "b":
		names = ["corp", "kurobe", "ishimine", "dock", "seeker"]
	if _view.begins_with("sena3"):
		_sena3(cam)
		return
	if _view.begins_with("sena2"):
		_sena2(cam)
		return
	for i in names.size():
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/actor.gdshader")
		m.set_shader_parameter("atlas", Tex.texture)
		m.set_shader_parameter("tint", Vector3(1.5, 1.6, 1.55))
		m.set_shader_parameter("fog_near", 90.0)
		m.set_shader_parameter("fog_far", 100.0)
		var h := Humanoid.make(names[i], m)
		h.position = Vector3(0, 0, (i - (names.size() - 1) * 0.5) * 0.95)
		h.rotation.y = -0.5 if i % 2 == 0 else 0.5
		add_child(h)
		h.set_visor(Color(0.45, 0.95, 0.85))
		if _view == "strike":
			h.rotation.y = 0.9
			h.play("strike")
			h.pose_t = 0.2
			h.roll_k = 0.0
		if _view == "turn":
			# front, side, back, then walk, aim and crouch at three-quarters
			h.position.z = (2.5 - i) * 1.15
			h.rotation.y = [0.0, -PI * 0.5, PI, -0.7, -0.7, -0.7][i]
			h.move = 0.6 if i == 3 else 0.0
			h.phase = 1.3
			h.aim = 1.0 if i == 4 else 0.0
			h.crouch = 1.0 if i == 5 else 0.0
			for _k in 60:
				h.animate(0.016)
		h.animate(0.016)


## The new skinned-mesh Sena (T-pose base, before rigging): front, side, back
## and two three-quarter views, or the in-game overhead angle with "sena2top".
func _sena2(cam: Camera3D) -> void:
	var mesh: Mesh = load("res://assets/characters/sena/sena_tpose.obj")
	var tex: Texture2D = load("res://assets/characters/sena/sena.png")
	var top := _view == "sena2top"
	var face := _view == "sena2face"
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 3.3
	cam.position = Vector3(9.0, 1.0, 0.0)
	cam.look_at(Vector3(0, 0.95, 0))
	var yaws := [0.0, -PI * 0.5, PI, -0.7]
	var spots := [1.95, 0.75, -0.45, -2.0]
	if top:
		cam.position = Vector3(5.0, 8.0, 0.0)
		cam.look_at(Vector3(0, 0.9, 0))
	if face:
		cam.size = 1.15
		cam.position = Vector3(9.0, 1.45, 0.0)
		cam.look_at(Vector3(0, 1.45, 0))
		yaws = [0.0, -0.7, -PI * 0.5, 2.5]
		spots = [0.78, 0.26, -0.26, -0.78]
	for i in yaws.size():
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		for sidx in mesh.get_surface_count():
			var m := ShaderMaterial.new()
			m.shader = load("res://shaders/toon.gdshader")
			m.set_shader_parameter("tex", tex)
			m.set_shader_parameter("light_dir", Vector3(0.75, 0.8, 0.45))
			m.set_shader_parameter("tint", Vector3(1.12, 1.12, 1.12))
			if String(mesh.surface_get_material(sidx).resource_name).contains("hair"):
				m.set_shader_parameter("sway", 0.05)
				m.set_shader_parameter("sway_rect", Vector4(160.0 / 256.0, 0.0, 192.0 / 256.0, 64.0 / 256.0))
				m.set_shader_parameter("wind", Vector3(0.0, 0.0, -0.6) if yaws[i] == -0.7 else Vector3.ZERO)
			mi.set_surface_override_material(sidx, m)
		# the mesh faces +Z (Mixamo's convention); the game's figures face +X
		mi.rotation.y = PI * 0.5 + yaws[i]
		mi.position = Vector3(0, 0, spots[i])
		add_child(mi)


## The Mixamo-rigged Sena playing every clip in assets/characters/sena/mixamo,
## as a labelled grid ("sena3"), or one clip close up ("sena3:walking").
func _sena3(cam: Camera3D) -> void:
	var dir := "res://assets/characters/sena/mixamo/"
	var clips: Array[String] = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".fbx"):
			clips.append(f.get_basename())
	clips.sort()
	var only := _view.get_slice(":", 1) if _view.contains(":") else ""
	if only != "":
		clips = [only]
	var cols := 7 if only == "" else 1
	var rows := int(ceil(clips.size() / float(cols)))
	var dz := 1.75
	var dy := 2.35
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = rows * dy + 0.2 if only == "" else 2.4
	var mid_y := (rows * dy) * 0.5 - 0.25 if only == "" else 0.95
	cam.position = Vector3(9.0, mid_y + 1.6, 0.0)
	cam.look_at(Vector3(0, mid_y, 0))
	SenaRig.pin_everything = true    # a contact sheet: nobody walks out of their cell
	for i in clips.size():
		var rig := SenaRig.make_rig()
		var col := i % cols
		var row := i / cols
		rig.position = Vector3(0, (rows - 1 - row) * dy, ((cols - 1) * 0.5 - col) * dz)
		rig.rotation.y = -0.6
		add_child(rig)
		rig.force_clip(clips[i])
		_rigs.append(rig)
