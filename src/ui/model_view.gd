extends Node3D
## Debug line-up of character models:  -- --scene=model_view [--arg=front|top]
## Not reachable from the game's menus.

var _view := "front"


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
