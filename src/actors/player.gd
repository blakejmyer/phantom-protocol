class_name Player
extends Actor
## Lt. Sena Kirishima, callsign HAZE. Movement, stances, takedowns, the
## sidearm, optical camouflage and the remote "dive" hack.

const RUN_SPEED := 5.2
const WALK_SPEED := 2.4
const CROUCH_SPEED := 2.1
const AIM_SPEED := 1.8
const ACCEL := 46.0
const TAKEDOWN_RANGE := 1.85
const DIVE_RANGE := 13.0
const DIVE_COST := 34.0
const DIVE_TIME := 0.75
const CAMO_MIN := 15.0
const CAMO_DRAIN := 9.5
const ENERGY_REGEN := 8.0
const HEAL_AMOUNT := 50.0

var vel := Vector2.ZERO
var crouched := false
var aiming := false
var aim_ang := 0.0
var hp := 100.0
var max_hp := 100.0
var energy := 100.0
var camo := false
var ammo := 8
var gel := 1
var kit := {"gun": true, "camo": false, "dive": false, "blind": false}
var busy := 0.0
var dead := false
var running := false
var noise_ring := 0.0
var prompt := {}
var hold := 0.0
var hold_kind := ""
var dive_target: Node = null
var auto_target: Node = null
var god := false

var _step := 0.0
var _fire_cd := 0.0
var _knock_cd := 0.0
var _regen_wait := 0.0
var _camo_k := 0.0
var _shimmer := 0.0
var _invuln := 0.0
var _aim_hold := 0.0
var _stagger := 0.0
var _hold_done := false
var _shadow: MeshInstance3D
var _empty_cd := 0.0


func init(s: Node, lv: Level, p: Vector2, a: float) -> void:
	stage = s
	level = lv
	mat = lv.make_actor_mat(Color(0.25, 0.75, 0.68, 1.0))
	model = Humanoid.make("sena", mat)
	add_child(model)
	_shadow = Fx.blob_shadow()
	add_child(_shadow)
	aim_ang = a
	place(p, a)


func speed_frac() -> float:
	return vel.length() / RUN_SPEED


## How close a viewer must be to see through the camouflage.
func camo_reveal_dist() -> float:
	return 4.6 if running else 2.1


func tick(dt: float, control: bool) -> void:
	_fire_cd -= dt
	_knock_cd -= dt
	_invuln -= dt
	_aim_hold -= dt
	_empty_cd -= dt
	noise_ring = maxf(noise_ring - dt * 9.0, 0.0)
	if dead:
		model.animate(dt)
		update_material(dt)
		return
	if busy > 0.0:
		busy -= dt
		control = false
	if _stagger > 0.0:
		_stagger -= dt
		control = false

	# ---- stance
	if control and Input.is_action_just_pressed("crouch"):
		_toggle_crouch()

	# ---- aim direction
	var mv := Vector2.ZERO
	if control:
		mv = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var mag := minf(mv.length(), 1.0)
	aiming = control and kit["gun"] and Input.is_action_pressed("aim")
	var want := _wanted_aim_dir(control)
	auto_target = _pick_auto_target(want) if (aiming or _aim_hold > 0.0) else null
	if auto_target:
		want = (auto_target.pos - pos).normalized()
	if aiming or _aim_hold > 0.0:
		aim_ang = rotate_toward(aim_ang, want.angle(), 16.0 * dt)
	else:
		aim_ang = ang

	# ---- hold actions (terminal hack / remote dive) slow or stop movement
	_update_holds(dt, control)
	if hold_kind == "hack":
		mag = 0.0

	# ---- movement
	var top := RUN_SPEED
	if aiming or hold_kind == "dive":
		top = AIM_SPEED
	elif crouched:
		top = CROUCH_SPEED
	elif Input.is_action_pressed("sneak") or mag < 0.62:
		top = WALK_SPEED
	var wish := Vector2.ZERO
	if mag > 0.05:
		wish = mv / maxf(mv.length(), 0.001) * top * (1.0 if mag > 0.62 or crouched or aiming else maxf(mag / 0.62, 0.45))
	vel = vel.move_toward(wish, ACCEL * dt)
	var before := pos
	if vel.length_squared() > 0.0001:
		pos = level.move_circle(pos, vel * dt, radius, crouched)
		pos = stage.separate(self, pos)
	var moved := pos.distance_to(before)
	var real_speed := moved / maxf(dt, 0.0001)
	running = real_speed > WALK_SPEED + 0.6 and not crouched
	if aiming or _aim_hold > 0.0:
		ang = aim_ang
	elif hold_kind == "hack" and prompt.has("node"):
		turn_toward((prompt["node"].pos - pos).angle(), 14.0, dt)
	elif vel.length() > 0.4:
		turn_toward(vel.angle(), 15.0, dt)

	# ---- footsteps and the noise they make
	_step += moved
	var stride := 1.55 if running else (0.85 if crouched else 1.0)
	if _step >= stride:
		_step = 0.0
		_footstep()

	# ---- actions
	if control:
		_find_prompt()
		if Input.is_action_just_pressed("interact"):
			_interact()
		if Input.is_action_just_pressed("knock") and _knock_cd <= 0.0:
			_knock()
		if Input.is_action_just_pressed("camo"):
			_toggle_camo()
		if Input.is_action_just_pressed("heal"):
			_heal()
		if Input.is_action_just_pressed("fire"):
			_fire(want)
	else:
		prompt = {}

	# ---- energy
	if camo:
		energy -= (CAMO_DRAIN + (5.0 if running else 0.0)) * dt
		_regen_wait = 1.2
		if energy <= 0.0:
			energy = 0.0
			set_camo(false)
	elif _regen_wait > 0.0:
		_regen_wait -= dt
	else:
		energy = minf(energy + ENERGY_REGEN * dt, 100.0)

	# ---- presentation
	model.move = real_speed / RUN_SPEED * (1.6 if crouched else 1.1)
	model.phase += moved * (4.6 if crouched or real_speed < WALK_SPEED + 0.5 else 3.4)
	model.crouch = 1.0 if crouched else 0.0
	model.aim = 1.0 if (aiming or _aim_hold > 0.0) else 0.0
	model.animate(dt)
	_camo_k = move_toward(_camo_k, 1.0 if camo else 0.0, dt * 5.0)
	_shimmer = maxf(_shimmer - dt * 1.8, 0.0)
	mat.set_shader_parameter("camo", _camo_k)
	mat.set_shader_parameter("shimmer", _shimmer)
	_shadow.visible = _camo_k < 0.5
	sync()
	update_material(dt)


func _wanted_aim_dir(control: bool) -> Vector2:
	if control:
		var rs := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
		if rs.length() > 0.35:
			return rs.normalized()
		if G.mouse_active and not G.pad:
			var m: Vector2 = stage.mouse_world()
			if m.distance_to(pos) > 0.3:
				return (m - pos).normalized()
	return Vector2(cos(aim_ang), sin(aim_ang)) if (aiming or _aim_hold > 0.0) else dir()


## Aim assist: snap to a hostile near the wanted direction. Without a mouse or
## right stick the cone is wide, so keyboard-only play still works.
func _pick_auto_target(want: Vector2) -> Node:
	var precise := (G.mouse_active and not G.pad) or Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down").length() > 0.35
	var cone := deg_to_rad(9.0) if precise else deg_to_rad(55.0)
	var best: Node = null
	var best_score := INF
	for t in stage.shootables():
		var to: Vector2 = t.pos - pos
		var d := to.length()
		if d > 16.0 or d < 0.2:
			continue
		var a := absf(angle_difference(want.angle(), to.angle()))
		if a > cone:
			continue
		if not level.clear_shot(pos, t.pos):
			continue
		var score := a * 6.0 + d * (0.05 if precise else 0.25)
		if score < best_score:
			best_score = score
			best = t
	return best


func _toggle_crouch() -> void:
	if crouched:
		var t := level.tile(pos)
		if level.cls_at(t.x, t.y) == Level.C_VENT or _near_vent():
			Snd.play("deny", -8.0)
			return
		crouched = false
	else:
		crouched = true
	Snd.play("cloth", -10.0, 1.2 if crouched else 0.9)


func _near_vent() -> bool:
	# standing up while half inside a crawlspace would wedge the player
	for o in [Vector2(radius, 0), Vector2(-radius, 0), Vector2(0, radius), Vector2(0, -radius)]:
		var t := level.tile(pos + o)
		if level.cls_at(t.x, t.y) == Level.C_VENT:
			return true
	return false


func _footstep() -> void:
	var kind := level.floor_noise(pos)
	var r := 0.0
	var snd := "step"
	var vol := -16.0
	match kind:
		Level.N_GRATE:
			snd = "step_metal"
			r = 8.0 if running else (0.0 if crouched else 4.5)
			vol = -8.0
		Level.N_PUDDLE:
			snd = "step_water"
			r = 7.0 if running else (0.0 if crouched else 3.5)
			vol = -9.0
		_:
			r = 5.0 if running else 0.0
	if crouched:
		vol -= 8.0
	elif not running:
		vol -= 4.0
	Snd.play(snd, vol, randf_range(0.92, 1.08))
	if r > 0.0:
		noise_ring = r
		stage.emit_noise(pos, r, "step", self)


func _find_prompt() -> void:
	prompt = {}
	var best: Node = null
	var best_d := TAKEDOWN_RANGE
	for g in stage.guards:
		if g.can_takedown(self):
			var d := pos.distance_to(g.pos)
			if d < best_d and level.los(pos, g.pos):
				best_d = d
				best = g
	if best:
		prompt = {"kind": "takedown", "node": best, "text": "TAKEDOWN", "action": "interact"}
		return
	var it: Node = stage.nearest_interactable(self)
	if it:
		prompt = {"kind": "use", "node": it, "text": it.prompt_text(), "action": "interact", "hold": it.hold_time > 0.0}


func _interact() -> void:
	if prompt.is_empty():
		return
	if prompt["kind"] == "takedown":
		var g: Guard = prompt["node"]
		busy = 0.5
		vel = Vector2.ZERO
		ang = (g.pos - pos).angle()
		model.play("strike")
		g.take_down(self)
		stage.stats["takedowns"] += 1
		stage.hitstop(0.07)
		G.rumble(0.3, 0.6, 0.15)
		if camo:
			set_camo(false)
	elif prompt["kind"] == "use":
		var it: Node = prompt["node"]
		if it.hold_time <= 0.0:
			it.activate(self)


func _update_holds(dt: float, control: bool) -> void:
	var kind := ""
	var rate := 0.0
	dive_target = null
	if control:
		if Input.is_action_pressed("interact") and prompt.get("kind", "") == "use" and prompt.get("hold", false):
			kind = "hack"
			rate = 1.0 / maxf(prompt["node"].hold_time, 0.05)
		elif Input.is_action_pressed("hack") and kit["dive"]:
			dive_target = stage.find_dive_target(self)
			if dive_target and energy >= DIVE_COST:
				kind = "dive"
				rate = 1.0 / DIVE_TIME
			elif Input.is_action_just_pressed("hack"):
				Snd.play("deny", -8.0)
		elif kit["dive"]:
			# passive highlight of what a dive would hit
			dive_target = stage.find_dive_target(self)
	if kind == "" or (hold_kind != "" and kind != hold_kind):
		hold = 0.0
		hold_kind = ""
		_hold_done = false
		if model.pose == "hack":
			model.play("")
		if kind == "":
			return
	if _hold_done:
		return
	if hold_kind == "":
		Snd.play("hack_start", -6.0)
	hold_kind = kind
	model.pose = "hack"
	hold += rate * dt
	if hold >= 1.0:
		hold = 0.0
		_hold_done = true
		if kind == "hack":
			prompt["node"].activate(self)
		else:
			energy -= DIVE_COST
			_regen_wait = 1.5
			dive_target.on_dive(self)
			stage.stats["dives"] += 1
			stage.spawn_dive_fx(pos, dive_target.pos)
			Snd.play("dive", -3.0)
		hold_kind = ""
		model.play("")


func _knock() -> void:
	_knock_cd = 0.8
	model.play("knock")
	Snd.play("knock", -2.0)
	noise_ring = 8.0
	stage.emit_noise(pos, 8.0, "knock", self)


func _toggle_camo() -> void:
	if not kit["camo"]:
		return
	if camo:
		set_camo(false)
	elif energy >= CAMO_MIN:
		set_camo(true)
	else:
		Snd.play("deny", -8.0)


func set_camo(on: bool) -> void:
	if camo == on:
		return
	camo = on
	_shimmer = 1.0
	Snd.play("camo_on" if on else "camo_off", -4.0)


func _heal() -> void:
	if gel <= 0 or hp >= max_hp:
		Snd.play("deny", -8.0)
		return
	gel -= 1
	hp = minf(hp + HEAL_AMOUNT, max_hp)
	Snd.play("heal", -4.0)
	stage.hud.flash(Color(0.4, 0.9, 0.6, 0.25))


func _fire(want: Vector2) -> void:
	if not kit["gun"] or _fire_cd > 0.0:
		return
	if ammo <= 0:
		if _empty_cd <= 0.0:
			_empty_cd = 0.25
			Snd.play("empty", -6.0)
			stage.hud.pulse_ammo()
		return
	var t := _pick_auto_target(want)
	var d := want
	if t:
		d = (t.pos - pos).normalized()
	ammo -= 1
	_fire_cd = 0.28
	_aim_hold = 0.4
	aim_ang = d.angle()
	ang = aim_ang
	if camo:
		set_camo(false)
	stage.stats["shots"] += 1
	stage.fire_bullet(self, pos + d * 0.45, d, true)
	G.rumble(0.5, 0.2, 0.08)


func hurt(dmg: float, _from: Vector2) -> void:
	if dead or _invuln > 0.0 or god:
		return
	var scale_d: float = [0.6, 1.0, 1.45][G.difficulty()]
	hp -= dmg * scale_d
	stage.stats["damage"] += dmg * scale_d
	hit_flash()
	model.play("hit")
	stage.shake(0.3)
	stage.hud.flash(Color(0.8, 0.15, 0.1, 0.3))
	Snd.play("hurt", -3.0, randf_range(0.95, 1.05))
	G.rumble(0.7, 0.7, 0.2)
	hold = 0.0
	hold_kind = ""
	if camo:
		set_camo(false)
	if hp <= 0.0:
		hp = 0.0
		dead = true
		alive = false
		model.play("down")
		mat.set_shader_parameter("camo", 0.0)
		stage.on_player_dead()


func stagger(t: float) -> void:
	_stagger = t
	vel = Vector2.ZERO
	model.play("hit")
