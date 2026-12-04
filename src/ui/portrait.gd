class_name Portrait
extends SubViewport
## Renders a low-poly bust of a character into a small texture, for dialogue.
## The real 3D head is used, so portraits always match the in-game models.

const W := 60
const H := 68

var _root: Node3D
var _model: Humanoid = null
var _mat: ShaderMaterial
var _look := ""
var _t := 0.0
var talking := false


func _init() -> void:
	size = Vector2i(W, H)
	own_world_3d = true
	transparent_bg = false
	render_target_update_mode = SubViewport.UPDATE_ALWAYS
	msaa_3d = Viewport.MSAA_DISABLED


func _ready() -> void:
	_root = Node3D.new()
	add_child(_root)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.07, 0.07)
	var we := WorldEnvironment.new()
	we.environment = env
	_root.add_child(we)
	var cam := Camera3D.new()
	cam.fov = 26.0
	cam.position = Vector3(1.55, 1.74, 0.42)
	_root.add_child(cam)
	cam.look_at(Vector3(0.0, 1.71, 0.0))
	cam.current = true
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/actor.gdshader")
	_mat.set_shader_parameter("atlas", Tex.texture)
	_mat.set_shader_parameter("tint", Vector3(0.85, 1.0, 0.92))
	_mat.set_shader_parameter("fog_color", Color(0.03, 0.07, 0.07))
	_mat.set_shader_parameter("fog_near", 50.0)
	_mat.set_shader_parameter("fog_far", 60.0)
	if _look != "":
		var l := _look
		_look = ""
		set_look(l)


func set_look(look: String) -> void:
	if look == _look:
		return
	_look = look
	if _root == null:
		return
	if _model:
		_model.queue_free()
		_model = null
	if look == "":
		return
	_model = Humanoid.make(look, _mat)
	_model.set_visor(Color(0.45, 0.95, 0.85))
	_root.add_child(_model)


func _process(delta: float) -> void:
	_t += delta
	if _model:
		_model.animate(delta)
		_model.head.rotation.y = sin(_t * 0.7) * 0.06
		if talking:
			_model.head.rotation.z = sin(_t * 9.0) * 0.035
			_model.head.rotation.y += sin(_t * 5.3) * 0.03
