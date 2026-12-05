class_name Civilian
extends Actor
## A member of the public: commuters, shoppers, children, stall vendors, and
## the occasional person worth hacking (a "mark").
##
## Civilians are not enemies. A walking crowd hides Sena from guards, but they
## scatter and scream at a drawn gun, a gunshot or a body, and that brings
## security running.

enum St { STROLL, WAIT, PANIC }

var id := ""
var kind := "walker"       # walker | vendor | child | mark | idle
var state := St.STROLL
var route: Array[Vector2] = []
var hackable := false
var hacked := false
var look := ""
var dead := false
var actions: Array = []
var objective := ""

var _i := 0
var _dir := 1
var _wait := 0.0
var _speed := 1.4
var _panic_t := 0.0
var _flee := Vector2.ZERO
var _side := 0.0
var _shadow: MeshInstance3D
var _bob := 0.0
var _look_cd := 0.0
var _anim_dt := 0.0
var _anim_n := 0
var _idx := 0

const LOOKS_ADULT := ["civ_suit", "civ_office", "civ_coat", "civ_casual", "civ_elder", "civ_teen", "civ_worker"]


func init(s: Node, lv: Level, def: Dictionary, index: int) -> void:
	stage = s
	level = lv
	_idx = index
	alive = false          # never blocks doors or bodies
	id = def.get("id", "")
	kind = def.get("kind", "walker")
	look = def.get("look", "")
	if look == "":
		if kind == "child":
			look = "civ_child"
		elif kind == "vendor":
			look = "civ_vendor"
		else:
			look = LOOKS_ADULT[(index * 5 + 2) % LOOKS_ADULT.size()]
	mat = lv.make_actor_mat()
	model = Humanoid.make(look, mat)
	add_child(model)
	_shadow = Fx.blob_shadow()
	add_child(_shadow)
	var r = def.get("route", [def.get("at", [0, 0])])
	if r is String:
		for ch in r:
			route.append(lv.mpos(ch))
	else:
		for p in r:
			route.append(lv._at(p))
	_speed = float(def.get("speed", 1.25 + fmod(index * 0.37, 0.5)))
	if kind == "child":
		_speed += 0.5
	_side = fmod(index * 0.618, 1.0) - 0.5
	_i = int(def.get("from", index)) % route.size()
	_dir = 1 if index % 2 == 0 else -1
	hackable = def.get("hack", kind == "mark")
	actions = def.get("do", [])
	objective = def.get("objective", "")
	if kind == "mark" and def.get("desk", true):
		_build_desk(lv, bool(def.get("sit", false)))
	place(route[_i], deg_to_rad(float(def.get("dir", 90.0))))
	if def.has("off") and route.size() > 1:
		# a crowd starts strung out along its lane, not stacked on the corners
		var nx := route[clampi(_i + _dir, 0, route.size() - 1)]
		_side = fmod(index * 0.618, 1.0) * 2.0 - 1.0
		var n := (nx - route[_i]).orthogonal().normalized()
		pos = route[_i].lerp(nx, float(def["off"])) + n * _side * 0.8 * _dir
		sync()
	if route.size() < 2:
		state = St.WAIT
		_wait = INF
	else:
		_next()
	model.phase = index * 1.7


## A target belongs somewhere: a desk with a screen in front of them, and for
## the senior ones a chair to be found sitting in. Local +X is the way they face.
func _build_desk(lv: Level, seated: bool) -> void:
	var dm := lv.make_actor_mat()
	var uv := Tex.uv("white")
	var top := Color(0.20, 0.21, 0.23)
	var side := Color(0.11, 0.12, 0.13)
	var mb := MeshBuf.new()
	mb.cube(Vector3(0.78, 0.74, 0.0), Vector3(0.36, 0.025, 0.82), top, uv)
	mb.cube(Vector3(0.78, 0.36, -0.78), Vector3(0.33, 0.36, 0.03), side, uv)
	mb.cube(Vector3(0.78, 0.36, 0.78), Vector3(0.33, 0.36, 0.03), side, uv)
	mb.cube(Vector3(1.10, 0.42, 0.0), Vector3(0.02, 0.28, 0.76), side, uv)
	# screen, stand and a slab of paperwork
	mb.cube(Vector3(0.86, 0.80, 0.18), Vector3(0.05, 0.035, 0.05), side, uv)
	mb.cube(Vector3(0.88, 1.00, 0.18), Vector3(0.015, 0.17, 0.27), Color(0.05, 0.055, 0.06), uv)
	mb.cube(Vector3(0.66, 0.775, -0.36), Vector3(0.11, 0.012, 0.15), Color(0.72, 0.72, 0.68), uv)
	if seated:
		mb.cube(Vector3(-0.02, 0.44, 0.0), Vector3(0.22, 0.03, 0.22), side, uv)
		mb.cube(Vector3(-0.24, 0.78, 0.0), Vector3(0.03, 0.34, 0.21), side, uv)
		mb.cube(Vector3(-0.02, 0.21, 0.0), Vector3(0.035, 0.21, 0.035), Color(0.3, 0.31, 0.32), uv)
	add_child(mb.instance(dm))
	var glow := MeshBuf.new()
	glow.cube(Vector3(0.862, 1.00, 0.18), Vector3(0.004, 0.15, 0.25), Color.WHITE, uv)
	add_child(glow.solid().instance(Fx.emit_mat(Color(0.55, 0.85, 1.0), 0.7)))
	var l := lv.light_at(pos)
	dm.set_shader_parameter("tint", Vector3(clampf(l.r, 0.5, 1.0), clampf(l.g, 0.5, 1.0), clampf(l.b, 0.5, 1.0)))
	if seated:
		model.set("sit", true)


func blocks() -> bool:
	return false


func opens_doors() -> bool:
	return false


func panicked() -> bool:
	return state == St.PANIC


func _next() -> void:
	if route.size() < 2:
		return
	_i += _dir
	if _i >= route.size() or _i < 0:
		_dir = -_dir
		_i += _dir * 2
	state = St.STROLL


func _target() -> Vector2:
	var t := route[_i]
	# keep to one side of the path so opposing streams pass each other
	var prev := route[clampi(_i - _dir, 0, route.size() - 1)]
	var along := (t - prev)
	if along.length() > 0.1:
		var n := Vector2(-along.y, along.x).normalized()
		t += n * _side * 1.6 * _dir
	return t


func tick(dt: float) -> void:
	if dead:
		model.animate(dt)
		update_material(dt)
		return
	var p: Player = stage.player
	var moved := 0.0
	match state:
		St.STROLL:
			var t := _target()
			var to := t - pos
			if to.length() < 0.5:
				if kind == "vendor" or randf() < 0.25:
					state = St.WAIT
					_wait = randf_range(1.0, 5.0)
				_next_keep_state()
			else:
				var v := to.normalized() * _speed
				# wait at the kerb until the crossing signal says walk
				var tr: Traffic = stage.traffic
				if tr and not tr.can_walk() and not tr.in_road(pos) and tr.in_road(pos + to.normalized() * 1.1):
					turn_toward(to.angle(), 5.0, dt)
				else:
					# step around the player and each other rather than through them
					var away := pos - p.pos
					if away.length() < 0.9 and away.length() > 0.01:
						v += away.normalized() * 1.2
					v += _crowd_push()
					var np := level.move_circle(pos, v * dt, radius, false)
					moved = np.distance_to(pos)
					pos = np
					turn_toward(v.angle(), 7.0, dt)
		St.WAIT:
			_wait -= dt
			_look_cd -= dt
			if _look_cd <= 0.0 and kind != "mark":
				_look_cd = randf_range(1.5, 4.0)
				ang += randf_range(-0.7, 0.7)
			if _wait <= 0.0:
				state = St.STROLL
		St.PANIC:
			_panic_t -= dt
			var v := _flee * (3.6 if kind != "child" else 3.9)
			var np := level.move_circle(pos, v * dt, radius, false)
			moved = np.distance_to(pos)
			if moved < 0.02:
				# cornered: cower in place
				_flee = _flee.rotated(randf_range(1.2, 2.4))
				model.crouch = 1.0
			pos = np
			turn_toward(_flee.angle(), 10.0, dt)
			if _panic_t <= 0.0:
				model.crouch = 0.0
				model.pose = ""
				state = St.WAIT if route.size() < 2 else St.STROLL
				_wait = INF if route.size() < 2 else 0.0
	if state != St.PANIC and not hacked:
		_witness(p)
	model.move = moved / maxf(dt, 0.0001) / Player.RUN_SPEED * 1.1
	model.phase += moved * (4.4 if state != St.PANIC else 3.4)
	sync()
	# a street full of people: only the ones in frame are drawn and animated
	var f: Vector3 = stage.get("_focus")
	var zf := float(G.ZOOMS[clampi(int(G.settings.get("zoom", 2)), 0, G.ZOOMS.size() - 1)]) / float(G.debug.get("zoom", 1.0))
	var seen := absf(pos.x - f.x) < 17.5 / zf and pos.y - f.z < 9.5 / zf and pos.y - f.z > -19.0 / zf
	if int(stage.get("sandbox")) > 0:
		seen = true
	if seen != visible:
		visible = seen
	if seen:
		# walkers in a crowd are animated on alternate frames; nobody can tell
		_anim_dt += dt
		_anim_n += 1
		if kind != "walker" or state == St.PANIC or (_anim_n + _idx) % 2 == 0:
			model.animate(_anim_dt)
			update_material(_anim_dt)
			_anim_dt = 0.0


func _next_keep_state() -> void:
	var s := state
	_next()
	if s == St.WAIT:
		state = St.WAIT


## Ease away from whoever is shoulder to shoulder with her (visible crowds only).
func _crowd_push() -> Vector2:
	var grid: Dictionary = stage.get("crowd_grid")
	if grid.is_empty():
		return Vector2.ZERO
	var push := Vector2.ZERO
	var cx := floori(pos.x)
	var cy := floori(pos.y)
	for oy in range(-1, 2):
		for ox in range(-1, 2):
			for o: Civilian in grid.get(Vector2i(cx + ox, cy + oy), []):
				if o == self:
					continue
				var d := pos - o.pos
				var l := d.length()
				if l < 0.7 and l > 0.001:
					push += d / l * (0.7 - l) * 2.4
	return push.limit_length(1.0)


## Things that frighten a bystander: a weapon held up close by, or a body.
func _witness(p: Player) -> void:
	var d := pos.distance_to(p.pos)
	if d < 6.5 and (p.aiming or p.model.pose == "strike") and not p.camo and level.los(pos, p.pos):
		scare(p.pos)
		return
	if stage.phase == Stage.Phase.CONTACT and d < 9.0:
		scare(p.pos)
		return
	for g in stage.guards:
		if g.is_down() and pos.distance_to(g.pos) < 4.0 and level.los(pos, g.pos):
			scare(g.pos)
			return


func scare(from: Vector2) -> void:
	if dead or state == St.PANIC or kind == "mark" and hacked:
		return
	state = St.PANIC
	_panic_t = randf_range(6.0, 9.0)
	var away := pos - from
	_flee = (away.normalized() if away.length() > 0.05 else Vector2.RIGHT).rotated(randf_range(-0.5, 0.5))
	if kind == "mark":
		_flee = Vector2.ZERO    # a target freezes where he is
		model.set("sit", false)
		model.crouch = 1.0
	model.play("confused")
	Snd.play_at("huh", pos, 26.0, -2.0, randf_range(1.25, 1.6) if kind != "child" else 1.9)
	stage.on_civilian_panic(self)


# ---- ghost-hack: only people marked hackable

## A target can be read alive or dead; a dead one is worth much less.
func dive_ok() -> bool:
	return hackable and not hacked


func is_down() -> bool:
	return dead


func on_shot(_dmg: int, from: Vector2) -> void:
	if dead:
		return
	dead = true
	state = St.WAIT
	_wait = INF
	_shadow.visible = false
	model.set("sit", false)
	model.crouch = 0.0
	model.play("down")
	Snd.play_at("hit", pos, 26.0, -3.0)
	Snd.play_at("body", pos, 22.0, -4.0)
	stage.on_civilian_killed(self, from)


func on_dive(_p: Player) -> void:
	hacked = true
	model.play("confused")
	stage.on_mark_hacked(self)


func hit_radius() -> float:
	return 0.4
