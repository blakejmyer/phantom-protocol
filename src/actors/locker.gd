class_name Locker
extends Node3D
## A steel locker against a wall. One body fits inside, and a stowed body is
## never found.

var pos := Vector2.ZERO
var full := false
var _door: MeshInstance3D


func init(lv: Level, def: Dictionary) -> void:
	var t := lv.tile(lv._at(def["at"]))
	var d := lv._face_dir(t.x, t.y)
	var dv := Vector3(Level.DIRS[d].x, 0, Level.DIRS[d].y)
	var right := Vector3.UP.cross(dv)
	var c := Vector3((t.x + 0.5) * Level.T, 0, (t.y + 0.5) * Level.T) + dv * (Level.T * 0.5 + 0.28)
	pos = Vector2(c.x, c.z) + Vector2(Level.DIRS[d]) * 0.55
	var mb := MeshBuf.new()
	var w := Tex.uv("white")
	var body := Color(0.24, 0.30, 0.31)
	var half := right.abs() * 0.48 + dv.abs() * 0.28 + Vector3(0, 1.05, 0)
	mb.cube(c + Vector3(0, 1.05, 0), half, body, w, body.lightened(0.15))
	# vents and handle on the door face
	var f := c + dv * 0.29
	for i in 3:
		mb.cube(f + Vector3(0, 1.72 - i * 0.1, 0), right.abs() * 0.26 + dv.abs() * 0.01 + Vector3(0, 0.018, 0), body.darkened(0.5), w)
	mb.cube(f + right * 0.3 + Vector3(0, 1.05, 0), right.abs() * 0.03 + dv.abs() * 0.02 + Vector3(0, 0.09, 0), Color(0.6, 0.62, 0.6), w)
	add_child(mb.instance(lv.make_actor_mat()))
	var tag := MeshBuf.new()
	tag.cube(f + Vector3(0, 1.9, 0), right.abs() * 0.1 + dv.abs() * 0.012 + Vector3(0, 0.03, 0), Color.WHITE, w)
	_door = tag.solid().instance(Fx.emit_mat(Color(0.4, 1.0, 0.8)))
	add_child(_door)


func stow() -> void:
	full = true
	_door.material_override.set_shader_parameter("color", Color(1.0, 0.45, 0.25))
