class_name Portrait
extends SubViewport
## Dialogue portrait. Named characters use hand-styled pixel art from
## assets/portraits (three frames: neutral, talking, blink; see
## tools/make_portraits.py). Anyone without art falls back to a bust of the
## real 3D model.

const W := 60
const H := 68

var _root: Node3D
var _model: Humanoid = null
var _mat: ShaderMaterial
var _look := ""
var _t := 0.0
var talking := false
var _art: Sprite2D
var _blink := 2.0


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
	cam.position = Vector3(1.72, 1.94, 0.47)
	_root.add_child(cam)
	cam.look_at(Vector3(0.0, 1.90, 0.0))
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
	if _art:
		_art.queue_free()
		_art = null
	if look == "":
		return
	var path := "res://assets/portraits/%s.png" % look
	if ResourceLoader.exists(path):
		_art = Sprite2D.new()
		_art.texture = load(path)
		_art.centered = false
		_art.region_enabled = true
		_art.region_rect = Rect2(0, 0, W, H)
		_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		add_child(_art)
		return
	_model = Humanoid.make(look, _mat)
	_model.set_visor(Color(0.45, 0.95, 0.85))
	_root.add_child(_model)


func _process(delta: float) -> void:
	_t += delta
	if _art:
		_blink -= delta
		if _blink < -0.12:
			_blink = randf_range(2.0, 5.0)
		var frame := 0
		if talking and fmod(_t, 0.26) < 0.13:
			frame = 1
		elif _blink < 0.0:
			frame = 2
		_art.region_rect = Rect2(frame * W, 0, W, H)
	if _model:
		_model.animate(delta)
		_model.head.rotation.y = sin(_t * 0.7) * 0.06
		if talking:
			_model.head.rotation.z = sin(_t * 9.0) * 0.035
			_model.head.rotation.y += sin(_t * 5.3) * 0.03
