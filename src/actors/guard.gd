class_name Guard
extends Actor
## Patrolling hostile. Sees with a cone, hears noise, investigates what it
## cannot explain, fights when it is sure, searches when it loses you.

enum St { PATROL, SUSPICIOUS, INVESTIGATE, COMBAT, SEARCH, RETURN, DOWN, BLIND }

const STATE_NAMES := ["PATROL", "SUSPICIOUS", "INVESTIGATE", "COMBAT", "SEARCH", "RETURN", "DOWN", "BLIND"]

var kind := "guard"          # guard | heavy | seeker
var state := St.PATROL
var aware := 0.0
var sees := false
var route := PackedVector2Array()
var route_i := 0
var route_step := 1
var loop := true
var pause := 1.4
var looks: Array = []
var target := Vector2.ZERO
var hp := 2
var max_hp := 2
var boss := false
var boss_name := ""
var _strike_cd := 0.0
var temp := false
var found := false
var dead := false          # never set now: darts and chokes both only put him to sleep
var hidden := false        # stowed in a locker
var carried := false
var held := false          # in a choke hold
var _wake_t := 0.0
var _zap_t := 0.0
var body_goal: Guard = null
var bark := ""
var bark_t := 0.0
var view_range := 9.0
var half_fov := deg_to_rad(36.0)
var walk_speed := 1.75
var id := 0

var _path := PackedVector2Array()
var _path_i := 0
var _repath := 0.0
var _t := 0.0
var _wait := 0.0
var _look_i := 0
var _look_t := 0.0
var _aim_t := 0.0
var _burst := 0
var _shot_cd := 0.0
var _cone: MeshInstance3D
var _cone_mesh := ArrayMesh.new()
var _home := Vector2.ZERO
var _home_ang := 0.0
var _search_left := 0.0
var _scan_base := 0.0
var _scan_t := 0.0
var _body_check := 0.0
var _blind_t := 0.0
var _unseen_t := 0.0
var _stuck_t := 0.0
var _stride := 0.0
var _shadow: MeshInstance3D
var _down_delay := -1.0
var _speed_now := 0.0


func init(s: Node, lv: Level, def: Dictionary, index: int) -> void:
	stage = s
	level = lv
	id = index
	kind = def.get("type", "guard")
	var look_name: String = def.get("look", lv.theme.get("guard", "patrol"))
	match kind:
		"heavy":
			look_name = "heavy"
			hp = 5
			walk_speed = 1.45
			radius = 0.38
		"seeker":
			look_name = "seeker"
			hp = 3
			walk_speed = 2.0
			view_range = 10.0
		"boss":
			look_name = def.get("look", "kurobe")
			boss = true
			boss_name = def.get("name", "KUROBE")
			hp = int(def.get("hp", 9))
			walk_speed = 1.7
			view_range = 11.0
			radius = 0.36
	max_hp = hp
	mat = lv.make_actor_mat(Color(0.75, 0.45, 0.2, 1.0))
	model = Humanoid.make(look_name, mat)
	model.gun_ready = 1.0
	add_child(model)
	_shadow = Fx.blob_shadow()
	add_child(_shadow)
	var r: Variant = def.get("route", "")
	if r is String:
		for ch in String(r):
			route.append(lv.mpos(ch))
	else:
		for p in r:
			route.append(lv._at(p))
	loop = def.get("loop", route.size() > 2)
	pause = def.get("pause", 1.4)
	for a in def.get("scan", []):
		looks.append(deg_to_rad(float(a)))
	_home = route[0] if route.size() > 0 else lv._at(def.get("at", [1, 1]))
	_home_ang = deg_to_rad(float(def.get("dir", 90.0)))
	if route.size() > 1:
		_home_ang = (route[1] - route[0]).angle()
	if route.is_empty():
		route.append(_home)
	place(_home, _home_ang)
	model.phase = randf() * TAU
	_cone = MeshInstance3D.new()
	_cone.mesh = _cone_mesh
	_cone.material_override = Fx.overlay_mat(true)
	_cone.top_level = true
	add_child(_cone)
	_body_check = randf() * 0.3
	_wait = randf() * pause


func opens_doors() -> bool:
	return state != St.DOWN


func is_down() -> bool:
	return state == St.DOWN


func blocks() -> bool:
	return state != St.DOWN


func alert_level() -> int:
	match state:
		St.COMBAT:
			return 3
		St.SEARCH:
			return 2
		St.SUSPICIOUS, St.INVESTIGATE:
			return 1
	return 0


# ------------------------------------------------------------- perception --

func can_see_point(p: Vector2, low_blocks: bool, rng := -1.0) -> bool:
	var to := p - pos
	var d := to.length()
	if d > (rng if rng > 0.0 else view_range):
		return false
	if d > 1.3 and absf(angle_difference(ang, to.angle())) > half_fov:
		return false
	return level.los(pos, p, low_blocks)


func _perceive(dt: float) -> void:
	sees = false
	var p: Player = stage.player
	if p.dead or _blind_t > 0.0:
		aware = maxf(aware - 0.5 * dt, 0.0)
		return
	var to := p.pos - pos
	var d := to.length()
	var rng := view_range
	var fov := half_fov
	if state == St.COMBAT or state == St.SEARCH:
		rng += 3.0
		fov += deg_to_rad(14.0)
	var visible := false
	var close := 0.8 if p.crouched else 1.15
	if d < rng:
		var a := absf(angle_difference(ang, to.angle()))
		if a < fov or d < close:
			visible = level.los(pos, p.pos, p.crouched)
	if visible and stage.in_public(p.pos) and stage.phase < 2 and not p.aiming and not p.camo and stage.carrying() == null and p.suit == 0:
		# on a public street she is one more pedestrian until she gives them a reason
		visible = false
	if visible and p.camo and kind != "seeker":
		if d > p.camo_reveal_dist():
			visible = false
	if visible:
		sees = true
		_unseen_t = 0.0
		var k := 1.0 - clampf((d - 1.5) / (rng - 1.5), 0.0, 1.0)
		var rate := lerpf(0.75, 5.0, k * k)
		if p.crouched:
			rate *= 0.75
		if p.camo:
			rate *= 0.6
		if d > 2.5:
			rate *= p.suit_k
		if state == St.SUSPICIOUS or state == St.INVESTIGATE or state == St.SEARCH:
			rate *= 1.7
		if stage.phase != 0:
			rate *= 1.25
		if stage.blend > 0.0 and d > 2.2:
			# one face in a moving crowd: very hard to pick out
			rate *= lerpf(1.0, 0.06, stage.blend)
		rate *= [0.72, 1.0, 1.35][G.difficulty()]
		if state == St.COMBAT:
			aware = 1.0
		else:
			aware = minf(aware + rate * dt, 1.0)
		target = p.pos
	else:
		_unseen_t += dt
		if _unseen_t > 0.8 and state != St.COMBAT:
			var decay := 0.28 if (state == St.PATROL or state == St.RETURN) else 0.12
			aware = maxf(aware - decay * dt, 0.0)


## Called by the stage for every noise in the world.
func hear(npos: Vector2, radius_n: float, what: String) -> void:
	if state == St.DOWN or state == St.BLIND:
		return
	var d := pos.distance_to(npos)
	var r := radius_n
	if not level.los(pos, npos):
		r *= 0.62
	if d > r:
		return
	match state:
		St.PATROL, St.RETURN, St.SUSPICIOUS, St.INVESTIGATE:
			if body_goal != null:
				return
			target = npos
			aware = maxf(aware, 0.3)
			if state != St.SUSPICIOUS:
				_say(["Hm?", "What was that?", "A noise...", "Someone there?"].pick_random() if what != "shot" else "Gunfire?!")
				Snd.play_at("huh", pos, 22.0, -4.0, randf_range(0.9, 1.1))
				stage.stats["noises"] += 1
			_enter(St.SUSPICIOUS)
		St.SEARCH:
			target = npos
			_go_to(npos)
		St.COMBAT:
			if not sees and (what == "shot" or what == "impact"):
				stage.report_sighting(npos)


func _check_bodies() -> void:
	if state == St.COMBAT or state == St.DOWN or state == St.BLIND or body_goal != null:
		return
	for b in stage.guards:
		if b == self or b.state != St.DOWN or b.found or b.hidden or b.carried:
			continue
		if can_see_point(b.pos, true, 8.5):
			body_goal = b
			target = b.pos
			_say("...!")
			Snd.play_at("huh", pos, 22.0, -2.0, 1.25)
			_enter(St.INVESTIGATE)
			return


# ----------------------------------------------------------------- states --

func _enter(s: int) -> void:
	state = s
	_t = 0.0
	match s:
		St.SUSPICIOUS:
			_t = 0.85
			_path = PackedVector2Array()
		St.INVESTIGATE:
			_go_to(target)
			_t = 14.0
			_scan_t = 0.0
		St.COMBAT:
			_aim_t = 0.0
			_burst = 0
			_repath = 0.0
			body_goal = null
		St.SEARCH:
			_scan_t = 0.0
			_go_to(target)
		St.RETURN:
			body_goal = null
			var back := _home
			if route.size() > 1:
				back = route[route_i]
			_go_to(back)
		St.BLIND:
			model.play("confused")
			_path = PackedVector2Array()


func alert(to: Vector2) -> void:
	if state == St.DOWN:
		return
	if state == St.BLIND:
		return
	target = to
	aware = 1.0
	if state != St.COMBAT:
		_enter(St.COMBAT)


func begin_search(around: Vector2, time_s: float) -> void:
	if state == St.DOWN or state == St.BLIND:
		return
	target = around
	_search_left = time_s
	aware = minf(aware, 0.6)
	_enter(St.SEARCH)


func stand_down() -> void:
	if state == St.SEARCH or state == St.COMBAT or state == St.INVESTIGATE or state == St.SUSPICIOUS:
		aware = 0.0
		_enter(St.RETURN)


func tick(dt: float) -> void:
	if bark_t > 0.0:
		bark_t -= dt
	_strike_cd = maxf(_strike_cd - dt, 0.0)
	if _down_delay >= 0.0:
		_down_delay -= dt
		if _down_delay < 0.0:
			_go_down()
	if state == St.DOWN:
		if _zap_t > 0.0:
			_zap_t -= dt
			if randf() < dt * 14.0:
				stage.fx.spark(pos + Vector2(randf_range(-0.5, 0.5), randf_range(-0.5, 0.5)), Color(0.55, 0.8, 1.0), randf_range(0.15, 0.6))
		# the unconscious come round eventually, unless they have been put away
		if not dead and not hidden and not carried and not boss:
			_wake_t -= dt
			if _wake_t <= 0.0:
				wake()
				return
		model.animate(dt)
		update_material(dt)
		return
	if held:
		model.animate(dt)
		update_material(dt)
		sync()
		return
	_perceive(dt)
	_body_check -= dt
	if _body_check <= 0.0:
		_body_check = 0.3
		_check_bodies()
	_speed_now = 0.0
	match state:
		St.PATROL:
			_tick_patrol(dt)
			_react()
		St.SUSPICIOUS:
			turn_toward((target - pos).angle(), 5.0, dt)
			_t -= dt
			if aware >= 1.0:
				stage.raise_alert(target, self)
			elif _t <= 0.0:
				_enter(St.INVESTIGATE)
		St.INVESTIGATE:
			_tick_investigate(dt)
		St.COMBAT:
			_tick_combat(dt)
		St.SEARCH:
			_tick_search(dt)
		St.RETURN:
			if _follow(walk_speed * 1.15, dt):
				if temp:
					stage.despawn(self)
					return
				state = St.PATROL
				_wait = pause
			_react()
		St.BLIND:
			_blind_t -= dt
			if _blind_t <= 0.0:
				model.play("")
				target = pos + dir() * 2.0
				aware = 0.0
				_say("...what just happened?")
				_enter(St.INVESTIGATE)
	model.move = _speed_now / 4.6
	model.phase += _speed_now * dt * 3.6
	model.aim = 1.0 if (state == St.COMBAT and sees) else 0.0
	model.animate(dt)
	_update_visor()
	_update_cone()
	sync()
	update_material(dt)


func _react() -> void:
	if aware >= 1.0:
		stage.raise_alert(target, self)
	elif aware >= 0.42:
		_say(["Hm?", "Movement...", "Who's there?", "Something moved."].pick_random())
		Snd.play_at("huh", pos, 22.0, -5.0, randf_range(0.9, 1.1))
		stage.stats["spotted"] += 1
		_enter(St.SUSPICIOUS)


func _tick_patrol(dt: float) -> void:
	if route.size() <= 1:
		# sentry: hold the post, cycle through look directions
		if pos.distance_to(_home) > 0.4:
			if _path.is_empty():
				_go_to(_home)
			_follow(walk_speed, dt)
			return
		var want := _home_ang
		if looks.size() > 0:
			_look_t += dt
			if _look_t > pause * 2.2:
				_look_t = 0.0
				_look_i = (_look_i + 1) % looks.size()
			want = looks[_look_i]
		turn_toward(want, 2.2, dt)
		return
	if _wait > 0.0:
		_wait -= dt
		# idle glance while waiting at a waypoint
		ang += sin(_wait * 2.4) * 0.5 * dt
		return
	var goal := route[route_i]
	if _path.is_empty():
		_go_to(goal)
	if _follow(walk_speed, dt):
		_wait = pause
		if loop:
			route_i = (route_i + 1) % route.size()
		else:
			if route_i + route_step < 0 or route_i + route_step >= route.size():
				route_step = -route_step
			route_i += route_step
		_path = PackedVector2Array()


func _tick_investigate(dt: float) -> void:
	_t -= dt
	if aware >= 1.0:
		stage.raise_alert(target, self)
		return
	var speed := 3.2 if body_goal != null else 2.3
	var arrived := _path.is_empty() or _follow(speed, dt)
	if body_goal != null and pos.distance_to(body_goal.pos) < 1.9:
		arrived = true
	if arrived or _t <= 0.0:
		if body_goal != null:
			body_goal.found = true
			var b := body_goal
			body_goal = null
			if not b.dead:
				# only out cold: shake him awake, both now on edge
				_say("Hey. Hey! Get up!")
				b.wake()
				stage.set_tense(25.0)
				begin_search(b.pos, 10.0)
				return
			_say("Man down! Sweep the area!")
			stage.body_found(b, self)
			return
		if _scan_t == 0.0:
			_scan_base = ang
		_scan_t += dt
		ang = _scan_base + sin(_scan_t * 2.0) * 1.1
		if _scan_t > 3.0:
			_say(["Nothing.", "Must be the rain.", "Just rats.", "All clear."].pick_random())
			aware = 0.0
			_enter(St.RETURN)


func _tick_combat(dt: float) -> void:
	var p: Player = stage.player
	_shot_cd -= dt
	_repath -= dt
	if sees:
		stage.report_sighting(p.pos)
	var d := pos.distance_to(p.pos)
	var can_shoot := sees and d < 11.5 and level.clear_shot(pos, p.pos)
	if can_shoot:
		turn_toward((p.pos - pos).angle(), 9.0, dt)
		if d > 6.5:
			if _repath <= 0.0:
				_repath = 0.35
				_go_to(p.pos)
			_follow(2.4, dt)
		_aim_t += dt
		var delay: float = [0.8, 0.6, 0.45][G.difficulty()]
		if kind == "heavy":
			delay += 0.15
		# squads take turns: only one guard opens a burst at a time, so a
		# firefight stays readable instead of being an instant wall of damage
		if _burst == 0 and _aim_t > delay and _shot_cd <= 0.0 and stage.time < stage.fire_gate:
			_shot_cd = 0.05
		if _aim_t > delay and _shot_cd <= 0.0:
			if _burst == 0:
				stage.fire_gate = stage.time + [0.62, 0.42, 0.2][G.difficulty()]
			_shoot(p, d)
			_burst += 1
			_shot_cd = 0.12
			if _burst >= 3:
				_burst = 0
				_aim_t = 0.0
	else:
		_aim_t = maxf(_aim_t - dt * 0.5, 0.0)
		_burst = 0
		var goal: Vector2 = stage.last_known
		if _repath <= 0.0:
			_repath = 0.4
			_go_to(goal)
		var run := 4.5 if kind != "heavy" else 3.4
		if kind == "seeker":
			run = 5.2
		if pos.distance_to(goal) > 1.2:
			_follow(run, dt)
		else:
			_scan_t += dt
			ang += sin(_scan_t * 3.0) * 2.5 * dt


func _shoot(p: Player, d: float) -> void:
	var chance := clampf(0.80 - d * 0.04, 0.2, 0.85)
	if p.running:
		chance *= 0.7
	if p.crouched:
		chance *= 0.85
	if p.camo:
		chance *= 0.5
	if p.rolling:
		chance *= 0.3
	var hit := randf() < chance
	var end := p.pos
	if not hit:
		var dirv := (p.pos - pos).normalized()
		var side := Vector2(-dirv.y, dirv.x) * randf_range(0.5, 1.3) * (1.0 if randf() < 0.5 else -1.0)
		var miss := (p.pos + side - pos).normalized()
		end = pos + miss * level.ray(pos, miss, 22.0, Level.R_BULLET)
		stage.fx.spark(end)
	stage.fx.tracer(pos + dir() * 0.5, end, Color(1.0, 0.75, 0.45, 0.9))
	level.add_dyn(Vector3(pos.x + cos(ang) * 0.6, 1.4, pos.y + sin(ang) * 0.6), Color(1.0, 0.72, 0.4), 5.0, 0.07)
	Snd.play_at("shot_guard", pos, 40.0, -3.0, randf_range(0.94, 1.06))
	if hit:
		p.hurt(9.0 if kind != "heavy" else 13.0, pos)


func _tick_search(dt: float) -> void:
	_search_left -= dt
	if aware >= 1.0:
		stage.raise_alert(target, self)
		return
	if _search_left <= 0.0:
		_say(["Lost them.", "Gone. Back to post.", "Area secure."].pick_random())
		aware = 0.0
		_enter(St.RETURN)
		return
	if _path.is_empty() or _follow(2.9, dt):
		if _scan_t == 0.0:
			_scan_base = ang
		_scan_t += dt
		ang = _scan_base + sin(_scan_t * 2.6) * 1.2
		if _scan_t > 1.8:
			_scan_t = 0.0
			# pick another spot near the last known position
			for _k in 8:
				var q: Vector2 = target + Vector2(randf_range(-9, 9), randf_range(-9, 9))
				var t := level.tile(q)
				if level.walkable(t.x, t.y) and level.reachable(pos, q):
					_go_to(q)
					break


# --------------------------------------------------------------- movement --

func _go_to(p: Vector2) -> void:
	_path = level.path(pos, p)
	_path_i = 0
	_stuck_t = 0.0


## Walk along the current path. Returns true on arrival.
func _follow(speed: float, dt: float) -> bool:
	if _path.is_empty():
		return true
	# skip ahead when the next corner is directly walkable
	while _path_i < _path.size() - 1 and level.walk_clear(pos, _path[_path_i + 1], radius):
		_path_i += 1
	var goal := _path[_path_i]
	var to := goal - pos
	var d := to.length()
	if d < 0.25:
		_path_i += 1
		if _path_i >= _path.size():
			_path = PackedVector2Array()
			return true
		return false
	var want := to.angle()
	turn_toward(want, 7.5 if state == St.COMBAT else 4.5, dt)
	var facing_k := clampf(1.0 - absf(angle_difference(ang, want)) / 1.6, 0.15, 1.0)
	var step := minf(speed * facing_k * dt, d)
	var before := pos
	pos = level.move_circle(pos, to / d * step, radius)
	pos = stage.separate(self, pos)
	var moved := pos.distance_to(before)
	_speed_now = moved / maxf(dt, 0.0001)
	# boots you can hear before you see them
	_stride += moved
	if _stride >= 1.25:
		_stride = 0.0
		Snd.play_at("step_boot", pos, 13.0, -11.0, randf_range(0.9, 1.05))
	if moved < step * 0.3:
		_stuck_t += dt
		if _stuck_t > 1.2:
			_stuck_t = 0.0
			_go_to(_path[_path.size() - 1])
	else:
		_stuck_t = 0.0
	return false


# ---------------------------------------------------------------- damage --

func can_takedown(p: Player) -> bool:
	if state == St.DOWN or _down_delay >= 0.0 or _strike_cd > 0.0:
		return false
	if state == St.BLIND:
		return true
	if kind != "guard":
		# CQC works on regular guards from any side, even mid-firefight.
		# Armoured units still have to be taken from behind.
		var from_dir := (p.pos - pos).angle()
		return absf(angle_difference(ang, from_dir)) > deg_to_rad(105.0)
	return true


## Get back up after being knocked out, groggy and suspicious.
func wake() -> void:
	if state != St.DOWN or dead:
		return
	alive = true
	found = false
	hp = maxi(hp, 1)
	_cone.visible = true
	_shadow.visible = true
	model.pose = ""
	model.set_visor(Color(0.45, 0.95, 0.85))
	_say(["Ugh... what hit me?", "Who... who did that?", "My head..."].pick_random())
	state = St.RETURN
	begin_search(pos, 12.0)
	stage.on_guard_woke(self)


func grab() -> void:
	held = true
	sees = false
	aware = 0.0
	_cone.visible = false
	model.play("confused")


func release() -> void:
	held = false
	_cone.visible = true
	model.pose = ""
	stage.raise_alert(stage.player.pos, self)


func take_down(_by: Player, how := "choke") -> void:
	held = false
	if boss and hp > 3:
		# too strong to drop in one move: each clean strike takes a third
		hp -= 3
		_strike_cd = 3.5
		_blind_t = 0.0
		hit_flash()
		model.play("hit")
		Snd.play_at("takedown", pos, 20.0, -2.0)
		stage.shake(0.25)
		_say("Good. Again.")
		stage.raise_alert(_by.pos, self)
		return
	_down_delay = 0.16
	sees = false
	aware = 0.0
	dead = false   # nothing she does kills
	_wake_t = [75.0, 55.0, 40.0][G.difficulty()]
	if how == "shock":
		_zap_t = 1.2
		Snd.play_at("shock", pos, 24.0, -1.0)
		stage.emit_noise(pos, 5.5, "knock", self)
	elif how == "strike":
		Snd.play_at("takedown", pos, 20.0, -3.0)
		stage.emit_noise(pos, 2.6, "scuffle", self)
	else:
		Snd.play_at("takedown", pos, 20.0, -6.0)
	if dead:
		stage.stats["kills"] += 1


func on_shot(dmg: int, from: Vector2) -> void:
	if state == St.DOWN:
		return
	hit_flash()
	var unaware := state != St.COMBAT and state != St.SEARCH
	var d := dmg
	if unaware:
		d = 2 if kind != "guard" else 99
	hp -= d
	Snd.play_at("hit", pos, 26.0, -3.0)
	if hp <= 0:
		# tranquilizer rounds: he is asleep, the same as a choke, and will come round
		dead = false
		_wake_t = [75.0, 55.0, 40.0][G.difficulty()]
		_go_down()
		stage.stats["shot_down"] += 1
	else:
		model.play("hit")
		stage.raise_alert(from, self)


func dive_ok() -> bool:
	return state != St.DOWN and state != St.BLIND and stage.player.kit["blind"]


func on_dive(_p: Player) -> void:
	_blind_t = 8.0 if not boss else 4.0
	aware = 0.0
	sees = false
	_say("—static—")
	_enter(St.BLIND)


func _go_down() -> void:
	state = St.DOWN
	alive = false
	sees = false
	aware = 0.0
	_cone.visible = false
	_shadow.visible = false
	model.play("down")
	model.set_visor(Color(0.05, 0.08, 0.08))
	Snd.play_at("body", pos, 18.0, -6.0)
	stage.on_guard_down(self)


func _say(text: String) -> void:
	bark = text
	bark_t = 2.2


# ------------------------------------------------------------ presentation --

func _update_visor() -> void:
	match state:
		St.COMBAT:
			model.set_visor(Color(1.0, 0.22, 0.15), 0.6)
		St.SEARCH:
			model.set_visor(Color(1.0, 0.4, 0.15))
		St.SUSPICIOUS, St.INVESTIGATE:
			model.set_visor(Color(1.0, 0.75, 0.2))
		St.BLIND:
			model.set_visor(Color(0.3, 0.3, 0.35), 1.0)
		_:
			model.set_visor(Color(0.45, 0.95, 0.85).lerp(Color(1.0, 0.75, 0.2), aware))


func cone_color() -> Color:
	match state:
		St.COMBAT:
			return Color(0.95, 0.22, 0.16)
		St.SEARCH:
			return Color(0.95, 0.42, 0.16)
		St.SUSPICIOUS, St.INVESTIGATE:
			return Color(0.95, 0.72, 0.22)
	return Color(0.55, 0.88, 0.80)


func _update_cone() -> void:
	if state == St.BLIND:
		_cone.visible = false
		return
	_cone.visible = true
	var fov := half_fov
	var rng := view_range
	if state == St.COMBAT or state == St.SEARCH:
		rng += 3.0
		fov += deg_to_rad(14.0)
	var fill := aware if state != St.COMBAT else 0.0
	Fx.build_cone(_cone_mesh, level, pos, ang, fov, rng, stage.player.crouched, cone_color(), fill)
