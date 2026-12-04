class_name Turret
extends Node3D
## Automated gun. Sweeps, locks on with an audible warning, then fires bursts
## for as long as it has a line. Armoured: only a terminal or a dive stops it.

var stage: Node
var level: Level
var pos := Vector2.ZERO
var ang := 0.0
var base_ang := 0.0
var sweep := deg_to_rad(45.0)
var view_range := 9.0
var half_fov := deg_to_rad(20.0)
var group := "turret"
var aware := 0.0
var sees := false
var off_t := 0.0
var _t := 0.0
var _head: Node3D
var _eye: ShaderMaterial
var _cone: MeshInstance3D
var _cone_mesh := ArrayMesh.new()
var _shot_cd := 0.0
var _lock := 0.0
var _mat: ShaderMaterial


func init(s: Node, lv: Level, def: Dictionary) -> void:
	stage = s
	level = lv
	var t := lv.tile(lv._at(def["at"]))
	var mount := lv.center(t)
	base_ang = deg_to_rad(float(def.get("dir", 90.0)))
	sweep = deg_to_rad(float(def.get("sweep", 45.0)))
	view_range = def.get("range", 9.0)
	group = def.get("group", "turret")
	_t = float(def.get("phase", randf() * 6.0))
	if lv.cls_at(t.x, t.y) == Level.C_WALL:
		var d := lv._face_dir(t.x, t.y)
		mount += Vector2(Level.DIRS[d]) * (Level.T * 0.5 + 0.35)
	pos = mount
	ang = base_ang
	position = Vector3(pos.x, 2.3, pos.y)
	_mat = lv.make_actor_mat()
	var w := Tex.uv("white")
	var mb := MeshBuf.new()
	mb.cube(Vector3(0, 0.35, 0), Vector3(0.1, 0.35, 0.1), Color(0.2, 0.22, 0.22), w)
	add_child(mb.instance(_mat))
	_head = Node3D.new()
	add_child(_head)
	var hb := MeshBuf.new()
	hb.cube(Vector3(0, 0, 0), Vector3(0.22, 0.14, 0.2), Color(0.16, 0.18, 0.18), w)
	hb.cube(Vector3(0.38, -0.02, 0.08), Vector3(0.2, 0.035, 0.035), Color(0.08, 0.08, 0.09), w)
	hb.cube(Vector3(0.38, -0.02, -0.08), Vector3(0.2, 0.035, 0.035), Color(0.08, 0.08, 0.09), w)
	hb.cube(Vector3(0.0, 0.16, 0), Vector3(0.12, 0.03, 0.12), Color(0.32, 0.26, 0.10), w)
	var body := hb.instance(_mat)
	body.rotation.z = -0.38
	_head.add_child(body)
	var eb := MeshBuf.new()
	eb.cube(Vector3(0.2, 0.0, 0), Vector3(0.03, 0.04, 0.05), Color.WHITE, w)
	_eye = Fx.emit_mat(Color(0.4, 1.0, 0.85))
	var eye := eb.instance(_eye)
	eye.rotation.z = -0.38
	_head.add_child(eye)
	_cone = MeshInstance3D.new()
	_cone.mesh = _cone_mesh
	_cone.material_override = Fx.overlay_mat(true)
	_cone.top_level = true
	add_child(_cone)


func is_down() -> bool:
	return off_t > 0.0


func hit_radius() -> float:
	return 0.5


func tick(dt: float) -> void:
	var l := level.light_at(pos)
	_mat.set_shader_parameter("tint", Vector3(l.r, l.g, l.b))
	_shot_cd -= dt
	if off_t > 0.0:
		off_t -= dt
		_cone.visible = false
		sees = false
		aware = 0.0
		_lock = 0.0
		_eye.set_shader_parameter("color", Color(0.1, 0.12, 0.12))
		_head.rotation.z = -0.5
		return
	_head.rotation.z = 0.0
	var p: Player = stage.player
	sees = false
	if not p.dead:
		var to := p.pos - pos
		var d := to.length()
		if d < view_range and absf(angle_difference(ang, to.angle())) < half_fov and level.los(pos, p.pos, p.crouched):
			if not (p.camo and d > p.camo_reveal_dist()):
				sees = true
	if sees:
		var to2 := p.pos - pos
		ang = rotate_toward(ang, to2.angle(), 2.6 * dt)
		aware = minf(aware + 2.4 * dt, 1.0)
		if aware >= 1.0:
			if _lock == 0.0:
				Snd.play_at("turret_lock", pos, 30.0, -2.0)
			_lock += dt
			stage.raise_alert(p.pos, self)
			if _lock > 0.55 and _shot_cd <= 0.0 and level.clear_shot(pos, p.pos):
				_shot_cd = 0.14
				_fire(p, to2.length())
	else:
		_lock = 0.0
		aware = maxf(aware - 0.6 * dt, 0.0)
		if aware <= 0.0:
			_t += dt
			ang = rotate_toward(ang, base_ang + sin(_t * 0.6) * sweep, 1.2 * dt)
	_head.rotation.y = -ang
	var col := Color(0.55, 0.88, 0.80)
	if aware >= 1.0:
		col = Color(0.95, 0.22, 0.16)
	elif aware > 0.05:
		col = Color(0.95, 0.72, 0.22)
	_eye.set_shader_parameter("color", Color(col.r, col.g, col.b, 1.0))
	_cone.visible = true
	Fx.build_cone(_cone_mesh, level, pos, ang, half_fov, view_range, p.crouched, col, aware if aware < 1.0 else 0.0, 8)


func _fire(p: Player, d: float) -> void:
	var chance := clampf(0.5 - d * 0.02, 0.15, 0.5)
	if p.running:
		chance *= 0.75
	var hit := randf() < chance
	var end := p.pos
	if not hit:
		var dirv := (p.pos - pos).normalized()
		var side := Vector2(-dirv.y, dirv.x) * randf_range(0.4, 1.1) * (1.0 if randf() < 0.5 else -1.0)
		var miss := (p.pos + side - pos).normalized()
		end = pos + miss * level.ray(pos, miss, 22.0, Level.R_BULLET)
		stage.fx.spark(end)
	stage.fx.tracer(pos, end, Color(1.0, 0.6, 0.35, 0.9), 1.6)
	level.add_dyn(Vector3(pos.x, 2.0, pos.y), Color(1.0, 0.65, 0.35), 5.0, 0.06)
	Snd.play_at("shot_turret", pos, 40.0, -3.0, randf_range(0.95, 1.05))
	if hit:
		p.hurt(8.0, pos)


func disable(seconds: float) -> void:
	off_t = maxf(off_t, seconds)
	aware = 0.0
	sees = false


func dive_ok() -> bool:
	return off_t <= 0.0


func on_dive(_p: Player) -> void:
	disable(20.0)
	Snd.play_at("cam_off", pos, 20.0, -4.0)


func on_shot(_dmg: int, _from: Vector2) -> void:
	stage.fx.spark(pos, Color(1.0, 0.9, 0.6), 2.3)
	Snd.play_at("ricochet", pos, 26.0, -6.0)
