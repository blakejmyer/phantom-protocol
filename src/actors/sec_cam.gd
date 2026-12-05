class_name SecCam
extends Node3D
## Wall-mounted security camera. Sweeps a cone; when its meter fills it calls
## an alert. Can be looped by a terminal or a plug-in dive, or shot out.

var stage: Node
var level: Level
var pos := Vector2.ZERO
var ang := 0.0
var base_ang := 0.0
var sweep := deg_to_rad(40.0)
var view_range := 8.5
var half_fov := deg_to_rad(24.0)
var group := "cam"
var aware := 0.0
var sees := false
var off_t := 0.0
var destroyed := false
var _t := 0.0
var _head: Node3D
var _lens: ShaderMaterial
var _cone: MeshInstance3D
var _cone_mesh := ArrayMesh.new()
var _hold := 0.0


func init(s: Node, lv: Level, def: Dictionary) -> void:
	stage = s
	level = lv
	var t := lv.tile(lv._at(def["at"]))
	var mount := lv.center(t)
	base_ang = deg_to_rad(float(def.get("dir", 90.0)))
	sweep = deg_to_rad(float(def.get("sweep", 40.0)))
	view_range = def.get("range", 8.5)
	group = def.get("group", "cam")
	_t = float(def.get("phase", randf() * 6.0))
	if lv.cls_at(t.x, t.y) == Level.C_WALL:
		var d := lv._face_dir(t.x, t.y)
		mount += Vector2(Level.DIRS[d]) * (Level.T * 0.5 + 0.25)
	pos = mount
	ang = base_ang
	position = Vector3(pos.x, 2.55, pos.y)
	var mb := MeshBuf.new()
	var steel := Tex.uv("steel_box")
	mb.cube(Vector3(0, 0.22, 0), Vector3(0.05, 0.2, 0.05), Color(0.5, 0.5, 0.5), steel)
	add_child(mb.instance(lv.make_actor_mat()))
	_head = Node3D.new()
	add_child(_head)
	var hb := MeshBuf.new()
	hb.cube(Vector3(0.1, 0, 0), Vector3(0.26, 0.1, 0.11), Color(0.36, 0.40, 0.40), Tex.uv("white"))
	var body := hb.instance(lv.make_actor_mat())
	body.rotation.z = -0.5
	_head.add_child(body)
	var lb := MeshBuf.new()
	lb.cube(Vector3(0.36, -0.14, 0), Vector3(0.03, 0.05, 0.05), Color.WHITE, Tex.uv("white"))
	_lens = Fx.emit_mat(Color(0.4, 1.0, 0.85))
	var lens := lb.instance(_lens)
	_head.add_child(lens)
	_cone = MeshInstance3D.new()
	_cone.mesh = _cone_mesh
	_cone.material_override = Fx.overlay_mat(true)
	_cone.top_level = true
	add_child(_cone)


func hit_radius() -> float:
	return 0.5


func is_down() -> bool:
	return destroyed


func tick(dt: float) -> void:
	if destroyed:
		return
	if off_t > 0.0:
		off_t -= dt
		_cone.visible = false
		sees = false
		aware = 0.0
		_lens.set_shader_parameter("color", Color(0.25, 0.3, 0.3) if fmod(off_t, 0.5) < 0.25 else Color(0.1, 0.12, 0.12))
		if off_t <= 0.0:
			Snd.play_at("cam_on", pos, 16.0, -8.0)
		return
	var p: Player = stage.player
	# sweep, pausing at each end; freeze on a target
	if not sees and _hold <= 0.0:
		_t += dt
		ang = base_ang + sin(_t * 0.7) * sweep
	_hold = maxf(_hold - dt, 0.0)
	sees = false
	if not p.dead:
		var to := p.pos - pos
		var d := to.length()
		if d < view_range and absf(angle_difference(ang, to.angle())) < half_fov and level.los(pos, p.pos, p.crouched):
			if not (p.camo and d > p.camo_reveal_dist()):
				sees = true
	if sees:
		_hold = 1.0
		var to2 := p.pos - pos
		ang = rotate_toward(ang, clampf(angle_difference(base_ang, to2.angle()), -sweep - 0.2, sweep + 0.2) + base_ang, 1.6 * dt)
		var rate: float = 1.25 * [0.75, 1.0, 1.3][G.difficulty()]
		if p.crouched:
			rate *= 0.8
		aware = minf(aware + rate * dt, 1.0)
		if aware >= 1.0:
			if stage.phase != Stage.Phase.CONTACT:
				Snd.play_at("cam_alarm", pos, 30.0, -2.0)
			stage.raise_alert(p.pos, self)
	else:
		aware = maxf(aware - 0.45 * dt, 0.0)
	_head.rotation.y = -ang
	var col := Color(0.55, 0.88, 0.80)
	if aware >= 1.0:
		col = Color(0.95, 0.22, 0.16)
	elif aware > 0.05:
		col = Color(0.95, 0.72, 0.22)
	_lens.set_shader_parameter("color", Color(col.r, col.g, col.b, 1.0))
	_cone.visible = true
	Fx.build_cone(_cone_mesh, level, pos, ang, half_fov, view_range, p.crouched, col, aware if aware < 1.0 else 0.0, 10)


func disable(seconds: float) -> void:
	if destroyed:
		return
	off_t = maxf(off_t, seconds)
	aware = 0.0
	sees = false


func dive_ok() -> bool:
	return not destroyed and off_t <= 0.0


func on_dive(_p: Player) -> void:
	disable(24.0)
	Snd.play_at("cam_off", pos, 20.0, -4.0)


func on_shot(_dmg: int, _from: Vector2) -> void:
	if destroyed:
		return
	destroyed = true
	sees = false
	aware = 0.0
	_cone.visible = false
	_lens.set_shader_parameter("color", Color(0.05, 0.05, 0.05))
	_head.rotation.z = 0.6
	stage.fx.spark(pos, Color(0.6, 0.9, 1.0), 2.5)
	Snd.play_at("break", pos, 26.0, -3.0)
	stage.emit_noise(pos, 6.0, "impact", self)
