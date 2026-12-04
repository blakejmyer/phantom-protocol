class_name Drone
extends Node3D
## Hovering sentry. Flies its route over low cover, sees over it too, and
## shadows the player once it has a lock so the guards always know where to
## look. Unarmed. Two shots or one dive bring it down.

enum St { PATROL, TRACK, OFF, DEAD }

var stage: Node
var level: Level
var pos := Vector2.ZERO
var ang := 0.0
var state := St.PATROL
var route := PackedVector2Array()
var route_i := 0
var step := 1
var loop := true
var speed := 2.4
var view_range := 7.5
var half_fov := deg_to_rad(42.0)
var aware := 0.0
var sees := false
var hp := 2
var off_t := 0.0
var _body: Node3D
var _eye: ShaderMaterial
var _cone: MeshInstance3D
var _cone_mesh := ArrayMesh.new()
var _shadow: MeshInstance3D
var _t := 0.0
var _hover := 2.1
var _lost := 0.0
var _wait := 0.0
var _mat: ShaderMaterial


func init(s: Node, lv: Level, def: Dictionary) -> void:
	stage = s
	level = lv
	var r: Variant = def["route"]
	if r is String:
		for ch in String(r):
			route.append(lv.mpos(ch))
	else:
		for p in r:
			route.append(lv._at(p))
	loop = def.get("loop", route.size() > 2)
	speed = def.get("speed", 2.4)
	pos = route[0]
	if route.size() > 1:
		ang = (route[1] - route[0]).angle()
	_mat = lv.make_actor_mat(Color(0.75, 0.45, 0.2, 1.0))
	_body = Node3D.new()
	add_child(_body)
	var mb := MeshBuf.new()
	var w := Tex.uv("white")
	var grey := Color(0.20, 0.23, 0.24)
	mb.cube(Vector3(0, 0, 0), Vector3(0.24, 0.09, 0.17), grey, w)
	mb.cube(Vector3(0.2, -0.03, 0), Vector3(0.07, 0.07, 0.09), Color(0.1, 0.1, 0.11), w)
	for o in [Vector3(0.26, 0.06, 0.3), Vector3(0.26, 0.06, -0.3), Vector3(-0.26, 0.06, 0.3), Vector3(-0.26, 0.06, -0.3)]:
		mb.cube(o * 0.5, Vector3(0.14, 0.015, 0.03), grey.darkened(0.2), w)
		mb.cube(o, Vector3(0.15, 0.012, 0.15), Color(0.13, 0.15, 0.16), w)
	_body.add_child(mb.instance(_mat))
	var eb := MeshBuf.new()
	eb.cube(Vector3(0.275, -0.03, 0), Vector3(0.01, 0.035, 0.05), Color.WHITE, w)
	_eye = Fx.emit_mat(Color(0.4, 1.0, 0.85))
	_body.add_child(eb.instance(_eye))
	_shadow = Fx.blob_shadow(0.36)
	add_child(_shadow)
	_cone = MeshInstance3D.new()
	_cone.mesh = _cone_mesh
	_cone.material_override = Fx.overlay_mat(true)
	_cone.top_level = true
	add_child(_cone)
	_t = randf() * 5.0


func hit_radius() -> float:
	return 0.5


func is_down() -> bool:
	return state == St.DEAD or state == St.OFF


func blocks() -> bool:
	return false


func tick(dt: float) -> void:
	_t += dt
	var p: Player = stage.player
	if state == St.DEAD:
		_hover = move_toward(_hover, 0.15, dt * 6.0)
		_apply()
		return
	if state == St.OFF:
		off_t -= dt
		_hover = move_toward(_hover, 0.25, dt * 3.0)
		_eye.set_shader_parameter("color", Color(0.1, 0.12, 0.12))
		_cone.visible = false
		if off_t <= 0.0:
			state = St.PATROL
			Snd.play_at("cam_on", pos, 16.0, -8.0)
		_apply()
		return
	_hover = move_toward(_hover, 2.1, dt * 2.0)
	# perception: flying eye, low cover does not hide the player
	sees = false
	if not p.dead:
		var to := p.pos - pos
		var d := to.length()
		if d < view_range + (2.0 if state == St.TRACK else 0.0):
			var a := absf(angle_difference(ang, to.angle()))
			if (a < half_fov or d < 1.6) and level.los(pos, p.pos, false):
				if not (p.camo and d > p.camo_reveal_dist() * 1.5):
					sees = true
	if sees:
		_lost = 0.0
		var rate: float = 1.5 * [0.75, 1.0, 1.3][G.difficulty()]
		aware = minf(aware + rate * dt, 1.0)
		if aware >= 1.0:
			if state != St.TRACK:
				Snd.play_at("drone_alert", pos, 30.0, -2.0)
			state = St.TRACK
			stage.raise_alert(p.pos, self)
	else:
		aware = maxf(aware - 0.35 * dt, 0.0)
	match state:
		St.PATROL:
			if _wait > 0.0:
				_wait -= dt
				ang += dt * 0.9
			elif route.size() > 1:
				var goal := route[route_i]
				if _fly(goal, speed * (0.3 if sees else 1.0), dt):
					_wait = 1.0
					if loop:
						route_i = (route_i + 1) % route.size()
					else:
						if route_i + step < 0 or route_i + step >= route.size():
							step = -step
						route_i += step
			else:
				ang += sin(_t * 0.6) * dt * 1.2
		St.TRACK:
			var goal: Vector2 = stage.last_known
			if sees:
				goal = p.pos
			if pos.distance_to(goal) > 3.5:
				_fly(goal, 4.2, dt)
			else:
				ang = rotate_toward(ang, (goal - pos).angle(), 4.0 * dt)
			if not sees:
				_lost += dt
				ang += sin(_t * 2.0) * dt * 1.5
			if stage.phase <= Stage.Phase.TENSE and _lost > 3.0:
				state = St.PATROL
				aware = 0.0
	var col := Color(0.55, 0.88, 0.80)
	if state == St.TRACK:
		col = Color(0.95, 0.22, 0.16)
	elif aware > 0.05:
		col = Color(0.95, 0.72, 0.22)
	_eye.set_shader_parameter("color", Color(col.r, col.g, col.b, 1.0))
	_cone.visible = true
	Fx.build_cone(_cone_mesh, level, pos, ang, half_fov, view_range, false, col, aware if state != St.TRACK else 0.0, 12)
	_apply()


func _fly(goal: Vector2, spd: float, dt: float) -> bool:
	var to := goal - pos
	var d := to.length()
	if d < 0.2:
		return true
	ang = rotate_toward(ang, to.angle(), 3.5 * dt)
	var mv := to / d * minf(spd * dt, d)
	# drones clear low cover but not walls
	var np := pos + mv
	var t := level.tile(np)
	var c := level.cls_at(t.x, t.y)
	if c == Level.C_WALL or c == Level.C_VOID or c == Level.C_VENT or (c == Level.C_DOOR and level.blocks_move(t.x, t.y)):
		return state == St.PATROL
	pos = np
	return false


func _apply() -> void:
	position = Vector3(pos.x, 0, pos.y)
	_body.position.y = _hover + (sin(_t * 2.3) * 0.06 if state < St.OFF else 0.0)
	_body.rotation.y = -ang
	_body.rotation.z = sin(_t * 1.7) * 0.05 if state < St.OFF else 0.3
	var l := level.light_at(pos)
	_mat.set_shader_parameter("tint", Vector3(l.r, l.g, l.b))


func disable(seconds: float) -> void:
	if state == St.DEAD:
		return
	state = St.OFF
	off_t = seconds
	sees = false
	aware = 0.0


func dive_ok() -> bool:
	return state == St.PATROL or state == St.TRACK


func on_dive(_p: Player) -> void:
	disable(18.0)
	Snd.play_at("cam_off", pos, 20.0, -4.0)


func on_shot(dmg: int, from: Vector2) -> void:
	if state == St.DEAD:
		return
	hp -= dmg
	stage.fx.spark(pos, Color(0.6, 0.9, 1.0), _hover)
	if hp <= 0:
		state = St.DEAD
		sees = false
		aware = 0.0
		_cone.visible = false
		_eye.set_shader_parameter("color", Color(0.05, 0.05, 0.05))
		Snd.play_at("break", pos, 26.0, -3.0)
		stage.emit_noise(pos, 7.0, "impact", self)
	elif state != St.TRACK:
		aware = 1.0
		state = St.TRACK
		stage.raise_alert(from, self)
