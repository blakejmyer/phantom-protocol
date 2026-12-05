class_name LaserGate
extends Node3D
## Trip beams between two points. Touching an active beam raises an alert.
## Beams can cycle on a timer; a terminal or a dive on the emitter kills them.

var stage: Node
var level: Level
var a := Vector2.ZERO
var b := Vector2.ZERO
var pos := Vector2.ZERO      # emitter end, the dive target
var on_t := 0.0              # 0 = always on
var off_dur := 0.0
var group := "laser"
var off_t := 0.0
var active := true
var sees := false
var aware := 0.0
var _t := 0.0
var _beams: MeshInstance3D
var _mat: ShaderMaterial
var _cool := 0.0


func init(s: Node, lv: Level, def: Dictionary) -> void:
	stage = s
	level = lv
	a = lv._at(def["from"])
	b = lv._at(def["to"])
	# stretch the beam to the walls on either side
	var d := (b - a).normalized()
	a -= d * (lv.ray(a, -d, 4.0, Level.R_BULLET))
	b += d * (lv.ray(b, d, 4.0, Level.R_BULLET))
	pos = a + d * 0.15
	on_t = def.get("on", 0.0)
	off_dur = def.get("off", 0.0)
	_t = def.get("phase", 0.0)
	group = def.get("group", "laser")
	_mat = Fx.emit_mat(Color(1.0, 0.18, 0.12, 0.85), 0.25)
	_beams = MeshInstance3D.new()
	var mesh := ArrayMesh.new()
	for h in [0.35, 0.85, 1.35]:
		var m := Fx.quad_between(Vector3(a.x, h, a.y), Vector3(b.x, h, b.y), 0.035, Color.WHITE)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, m.surface_get_arrays(0))
	_beams.mesh = mesh
	_beams.material_override = _mat
	add_child(_beams)
	# emitter posts
	var mb := MeshBuf.new()
	for e in [a, b]:
		mb.cube(Vector3(e.x, 0.8, e.y), Vector3(0.07, 0.8, 0.07), Color(0.3, 0.32, 0.32), Tex.uv("white"))
	add_child(mb.instance(lv.make_actor_mat()))


func is_down() -> bool:
	return false


func tick(dt: float) -> void:
	_cool = maxf(_cool - dt, 0.0)
	if off_t > 0.0:
		off_t -= dt
		active = false
	elif on_t > 0.0:
		_t += dt
		active = fmod(_t, on_t + off_dur) < on_t
	else:
		active = true
	_beams.visible = active
	if not active or _cool > 0.0:
		return
	var p: Player = stage.player
	if p.dead:
		return
	if _dist_to_segment(p.pos) < p.radius + 0.05:
		_cool = 2.5
		Snd.play_at("laser_trip", p.pos, 30.0, -2.0)
		stage.raise_alert(p.pos, self)


func _dist_to_segment(p: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func disable(seconds: float) -> void:
	off_t = maxf(off_t, seconds)


func dive_ok() -> bool:
	return off_t <= 0.0


func on_dive(_p: Player) -> void:
	disable(14.0)
	Snd.play_at("cam_off", pos, 20.0, -4.0)
