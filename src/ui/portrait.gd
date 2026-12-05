class_name Portrait
extends SubViewport
## Dialogue portrait. Named characters use the black-and-white drawings in
## assets/portraits (fitted by tools/fit_portraits.py), shown through
## shaders/link_portrait.gdshader in the link colour chosen in Options.
## Anyone without art falls back to a bust of the real 3D model.

const W := 60        # size in interface pixels
const H := 68
const RES := 3       # texels per interface pixel; scale source rects by this
## Link colours to try: name, dark tone, light tone, ghost fringe.
const TINTS := [
	["GREEN", Color(0.02, 0.07, 0.10), Color(0.36, 0.95, 0.62), Color(0.15, 0.45, 0.95)],
	["RED", Color(0.09, 0.02, 0.07), Color(1.00, 0.30, 0.26), Color(0.95, 0.60, 0.15)],
	["ORANGE", Color(0.09, 0.04, 0.08), Color(1.00, 0.58, 0.20), Color(0.90, 0.20, 0.45)],
	["YELLOW", Color(0.07, 0.06, 0.10), Color(0.98, 0.88, 0.36), Color(0.95, 0.40, 0.15)],
	["BLUE", Color(0.03, 0.03, 0.12), Color(0.38, 0.72, 1.00), Color(0.75, 0.30, 0.95)],
]

var _root: Node3D
var _model: Humanoid = null
var _mat: ShaderMaterial
var _look := ""
var _t := 0.0
var talking := false
var _art: Sprite2D
var _fx: ShaderMaterial


func _init() -> void:
	size = Vector2i(W * RES, H * RES)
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
		_art.scale = Vector2(size) / _art.texture.get_size()
		_art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_art.texture_repeat = CanvasItem.TEXTURE_REPEAT_DISABLED
		_fx = ShaderMaterial.new()
		_fx.shader = load("res://shaders/link_portrait.gdshader")
		_fx.set_shader_parameter("seed", float(look.hash() % 97))
		_art.material = _fx
		add_child(_art)
		return
	_model = Humanoid.make(look, _mat)
	if _model is CastRig:
		# the skinned figures stand at their true height, not the box figures' 1.2x
		var cam := _root.get_child(1) as Camera3D
		cam.position = Vector3(1.72, 1.66, 0.47) * Vector3(1, _model.scale.y, 1)
		cam.look_at(Vector3(0.0, 1.62 * _model.scale.y, 0.0))
	_model.set_visor(Color(0.45, 0.95, 0.85))
	_root.add_child(_model)


func _process(delta: float) -> void:
	_t += delta
	if _art:
		var tint: Array = TINTS[posmod(int(G.debug.get("tint", G.settings.get("link_tint", 0))), TINTS.size())]
		_fx.set_shader_parameter("ink", tint[1])
		_fx.set_shader_parameter("glow", tint[2])
		_fx.set_shader_parameter("ghost", tint[3])
		_fx.set_shader_parameter("talk", 1.0 if talking else 0.0)
	if _model:
		_model.animate(delta)
		_model.head.rotation.y = sin(_t * 0.7) * 0.06
		if talking:
			_model.head.rotation.z = sin(_t * 9.0) * 0.035
			_model.head.rotation.y += sin(_t * 5.3) * 0.03


## A region given in interface pixels, as texels of this viewport's texture.
static func src(r: Rect2) -> Rect2:
	return Rect2(r.position * RES, r.size * RES)
