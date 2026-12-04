class_name Port
extends Node3D
## A networked lock or panel that Sena opens by diving it from a distance
## instead of walking up to a keyboard. Mounted on a wall tile.

var stage: Node
var level: Level
var pos := Vector2.ZERO
var id := ""
var group := "port"
var sees := false
var used := false
var aware := 0.0
var actions: Array = []
var objective := ""
var _mat: ShaderMaterial


func init(s: Node, lv: Level, def: Dictionary) -> void:
	stage = s
	level = lv
	id = def.get("id", "")
	actions = def.get("do", [])
	objective = def.get("objective", "")
	var t := lv.tile(lv._at(def["at"]))
	var d := lv._face_dir(t.x, t.y)
	var dv := Vector3(Level.DIRS[d].x, 0, Level.DIRS[d].y)
	var c := Vector3((t.x + 0.5) * Level.T, 1.25, (t.y + 0.5) * Level.T) + dv * (Level.T * 0.5 + 0.05)
	pos = Vector2(c.x, c.z) + Vector2(Level.DIRS[d]) * 0.25
	var mb := MeshBuf.new()
	mb.cube(c, Vector3(0.16, 0.24, 0.16) - dv.abs() * 0.10, Color(0.20, 0.22, 0.23), Tex.uv("white"))
	var body := mb.instance(lv.make_actor_mat())
	add_child(body)
	var lb := MeshBuf.new()
	lb.cube(c + dv * 0.07 + Vector3(0, 0.1, 0), Vector3(0.06, 0.035, 0.06) - dv.abs() * 0.04, Color.WHITE, Tex.uv("white"))
	_mat = Fx.emit_mat(Color(1.0, 0.45, 0.25), 0.6)
	add_child(lb.solid().instance(_mat))
	lv.add_dyn(Vector3(pos.x, 1.3, pos.y), Color(1.0, 0.5, 0.3), 2.2)


func tick(_dt: float) -> void:
	pass


func is_down() -> bool:
	return used


func disable(_sec: float) -> void:
	pass


func dive_ok() -> bool:
	return not used


func on_dive(_p: Player) -> void:
	used = true
	_mat.set_shader_parameter("color", Color(0.4, 1.0, 0.8))
	_mat.set_shader_parameter("pulse", 0.0)
	stage.on_port(self)
