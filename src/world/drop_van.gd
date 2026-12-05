class_name DropVan
extends Node3D
## The crew van at the start of a stage: it has just let her out, idles a
## moment, then pulls away and is gone. Stage data: "dropoff": {"at": [x, y],
## "dir": degrees it faces and leaves by}.

var _mat: ShaderMaterial
var _t := 0.0
var _v := 0.0
var _dir := Vector3.RIGHT
var _level: Level
var _gone := 0.0


func init(lv: Level, def: Dictionary) -> void:
	_level = lv
	_mat = lv.make_actor_mat()
	var p := lv._at(def["at"]) + Vector2(def.get("dx", 0.0), def.get("dy", 0.0))
	var a := deg_to_rad(float(def.get("dir", 0.0)))
	position = Vector3(p.x, 0, p.y)
	rotation.y = -a
	_dir = Vector3(cos(a), 0, sin(a))
	add_child(Traffic.build_crew_van(_mat))
	var sh := Fx.blob_shadow()
	sh.scale = Vector3(14.0, 1.0, 5.6)
	add_child(sh)
	var l := lv.light_at(p)
	_mat.set_shader_parameter("tint", Vector3(clampf(l.r, 0.45, 0.85), clampf(l.g, 0.5, 0.85), clampf(l.b, 0.5, 0.85)) * 1.1)
	Snd.play_at("door", p, 30.0, -4.0, 0.8)


func _process(delta: float) -> void:
	_t += delta
	if _t < 1.6:
		# engine ticking over
		position.y = sin(_t * 40.0) * 0.006
		return
	_v = minf(_v + 5.5 * delta, 11.0)
	position += _dir * _v * delta
	position.y = 0.0
	_gone += delta
	_mat.set_shader_parameter("fade", clampf(1.25 - _gone / 2.6, 0.0, 1.0))
	if _gone > 3.4:
		queue_free()
