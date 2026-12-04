class_name Backdrop
extends Node3D
## Moving scenery for the train stage: the track bed streams past below the
## cars, catenary masts whip by, and their lamps sweep light along the train.

const SPEED := 38.0
const SPAN := 150.0

var level: Level
var _mat: ShaderMaterial
var _masts: Array = []
var _lights: Array = []
var _t := 0.0
var _x0 := 0.0
var _zc := 0.0


func init(lv: Level, data: Dictionary) -> void:
	level = lv
	var w := lv.w * Level.T
	var h := lv.h * Level.T
	_x0 = w * 0.5
	_zc = float(data.get("track_row", lv.h / 2)) * Level.T + Level.T * 0.5
	_mat = ShaderMaterial.new()
	_mat.shader = load("res://shaders/rails.gdshader")
	_mat.set_shader_parameter("fog_color", lv.theme["fog"])
	_mat.set_shader_parameter("fog_near", lv.theme["fog_near"])
	_mat.set_shader_parameter("fog_far", lv.theme["fog_far"])
	_mat.set_shader_parameter("speed", SPEED)
	_mat.set_shader_parameter("track_a", _zc)
	_mat.set_shader_parameter("track_b", _zc + 6.5)
	var mb := MeshBuf.new()
	var y := -1.5
	mb.quad(Vector3(-80, y, -60), Vector3(w + 80, y, -60), Vector3(w + 80, y, h + 60), Vector3(-80, y, h + 60), Rect2(0, 0, 1, 1), Vector3.UP)
	add_child(mb.instance(_mat))
	# catenary masts on the far (north) side and their lamps
	var pole_mat := lv.make_actor_mat()
	for i in 3:
		var pm := MeshBuf.new()
		var wtex := Tex.uv("white")
		pm.cube(Vector3(0, 3.0, 0), Vector3(0.16, 4.5, 0.16), Color(0.16, 0.18, 0.18), wtex)
		pm.cube(Vector3(0, 7.2, 2.6), Vector3(0.1, 0.1, 2.8), Color(0.16, 0.18, 0.18), wtex)
		pm.cube(Vector3(0, 6.9, 0.5), Vector3(0.3, 0.12, 0.3), Color(2.0, 1.8, 1.2), wtex)
		var node := pm.instance(pole_mat)
		add_child(node)
		_masts.append(node)
		_lights.append(lv.add_dyn(Vector3(0, 5.0, _zc), Color(1.0, 0.8, 0.5), 15.0))


func _process(delta: float) -> void:
	_t += delta
	var near := INF
	var near_x := 0.0
	for i in _masts.size():
		var x := _x0 + SPAN * 0.5 - fposmod(_t * SPEED + i * (SPAN / 3.0), SPAN)
		var node: Node3D = _masts[i]
		node.position = Vector3(x, -1.5, _zc - 5.2)
		var d: Dictionary = _lights[i]
		d["p"] = Vector3(x, 4.5, _zc - 1.0)
		if absf(x - level.focus.x) < near:
			near = absf(x - level.focus.x)
			near_x = x
	_mat.set_shader_parameter("light_pos", Vector3(near_x, 1.0, _zc + 2.0))
