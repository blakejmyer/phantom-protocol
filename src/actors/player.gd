class_name Player
extends Actor
## Lt. Sena Kirishima, callsign HAZE. Movement, stances, takedowns, the
## sidearm, optical camouflage and the plug-in "dive" hack.

# Movement feel. These are variables, not constants, so the VR sandbox can tune
# them live; TUNE lists what the panel shows: [name, label, min, max, step].
static var RUN_SPEED := 3.9       # full stick: a quiet jog that nobody hears
static var SPRINT_SPEED := 7.4    # roll held after the roll: fast and loud
static var WALK_SPEED := 2.4
static var CROUCH_SPEED := 2.1
static var AIM_SPEED := 1.8
static var ACCEL := 46.0
static var TURN_RATE := 15.0
static var ROLL_TIME := 0.62
static var ROLL_DIST := 3.7
static var ROLL_COOLDOWN := 0.25
static var WALL_SPEED := 1.6
const TUNE := [
	["RUN_SPEED", "JOG SPEED", 2.0, 9.0, 0.1], ["SPRINT_SPEED", "SPRINT SPEED", 4.0, 12.0, 0.1], ["WALK_SPEED", "WALK SPEED", 1.0, 5.0, 0.1],
	["CROUCH_SPEED", "CROUCH SPEED", 0.8, 4.0, 0.1], ["AIM_SPEED", "AIM SPEED", 0.5, 4.0, 0.1],
	["ACCEL", "ACCELERATION", 6.0, 80.0, 2.0], ["TURN_RATE", "TURN RATE", 4.0, 30.0, 1.0],
	["ROLL_TIME", "ROLL TIME", 0.3, 1.2, 0.02], ["ROLL_DIST", "ROLL DISTANCE", 1.5, 6.0, 0.1],
	["ROLL_COOLDOWN", "ROLL COOLDOWN", 0.0, 1.0, 0.05], ["WALL_SPEED", "WALL SIDLE SPEED", 0.5, 3.0, 0.1],
]
static var _tune_base := {}
const TONE_DARK := 0.45
const TONE_BRIGHT := 0.85
const TAKEDOWN_RANGE := 1.85
const PLUG_RANGE := 2.6     # she has to be close enough to jack in: there is no hacking from across a room
const PLUG_TIME := 0.4      # the moment it takes to plug in before the breach opens
const DIVE_COST := 34.0
const CAMO_MIN := 15.0
const CAMO_DRAIN := 9.5
const ENERGY_REGEN := 8.0
const HEAL_AMOUNT := 50.0
const SHOCK_COST := 22.0
const CARRY_SPEED := 2.3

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
var kit := {"gun": true, "camo": false, "dive": false, "blind": false, "dash": false}
var busy := 0.0
var dead := false
var running := false          # sprinting: the only loud way to move
var sprinting := false
const ANIM_REF := 5.2
var prompt := {}
var hold := 0.0
var hold_kind := ""
var dive_target: Node = null
var auto_target: Node = null
var god := false
var rolling := false
var suppressed := true     # the sidearm always carries its silencer
var carried: Guard = null   # body being carried
var tp_aim := false         # over-the-shoulder aiming is active this frame

var _step := 0.0
var _foot := false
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
var _roll_t := 0.0
var _roll_cd := 0.0
var _roll_dir := Vector2.ZERO
var _roll_was_crouched := false
var _roll_f := 0.0
# ---- time dilation
const DASH_COST := 16.0
const DASH_DIST := 6.0
const DASH_RANGE := 13.0
const DASH_SPEED := 45.0
var dash_mode := false          # holding the button: time is slow and targets are being marked
var dash_marks: Array = []      # guards, in the order she will go through them
var dash_dir := Vector2.RIGHT
var _dash_hold := -1.0
var _dash_q: Array = []         # {"to": Vector2, "g": Guard or null}
var _dash_t := -1.0
var _dash_len := 0.1
var _dash_from := Vector2.ZERO
var _dash_to := Vector2.ZERO
var _dash_g: Guard = null
var _dash_gap := 0.0
var _dash_k := 0.0
var _ghost_cd := 0.0
var wall_press := false     # back to a wall, sidling
var _wall_dir := Vector2.ZERO
var _wall_t := 0.0
var _wall_off := 0.0
var choking: Guard = null
var choke := 0.0            # 0..1 progress of a choke hold
var _choke_t := 0.0
var _choke_was_crouched := false
const CHOKE_GAP := 0.42      # how far in front of her the guard is held
var suit := 0
var suit_k := 1.0           # how fast guards make her out, from the suit against the ground

## Suit patterns. STREET passes for a civilian on public ground; the others are
## camouflage that works where the ground matches.
const SUITS := [
	{"name": "STREET", "look": "sena"},
	{"name": "LIGHT", "look": "sena_light"},
	{"name": "DARK", "look": "sena_dark"},
	{"name": "CAMO", "look": "sena_camo"},
]
var _act_cd := 0.0


func init(s: Node, lv: Level, p: Vector2, a: float) -> void:
	stage = s
	level = lv
	mat = lv.make_actor_mat(Color(0.25, 0.75, 0.68, 1.0))
	suit = int(G.debug.get("suit", G.suit))
	model = SenaRig.make_rig(SUITS[suit]["look"], mat)
	add_child(model)
	model.set_silencer(true)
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
	if stage.hud.ghost.active:
		control = false    # she is in someone's head: the body stays where it is
	_update_laser()
	_fire_cd -= dt
	_knock_cd -= dt
	_invuln -= dt
	_aim_hold -= dt
	_empty_cd -= dt
	_roll_cd -= dt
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

	if rolling:
		_tick_roll(dt)
		return
	if _dash_t >= 0.0 or not _dash_q.is_empty():
		_tick_dash(dt)
		return
	if control and kit.get("dash", false) and not choking and carried == null and _tick_dash_input(dt):
		return
	_dash_k = move_toward(_dash_k, 0.0, dt * 6.0)
	mat.set_shader_parameter("dash", _dash_k)
	if choking:
		_tick_choke(dt, control)
		return

	# ---- stance: crouch is a toggle; the roll has its own button and keeps her stance
	if control and Input.is_action_just_pressed("roll") and _roll_cd <= 0.0 and carried == null:
		var rd := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		if rd.length() > 0.3 or vel.length() > 1.0:
			if rd.length() > 0.3:
				vel = rd.normalized() * maxf(vel.length(), 1.0)
			_start_roll()
			_tick_roll(dt)
			return
	if control and Input.is_action_just_pressed("crouch"):
		_toggle_crouch()

	# ---- aim direction
	var mv := Vector2.ZERO
	if control:
		mv = Input.get_vector("move_left", "move_right", "move_up", "move_down")
		var dp := G.dpad()
		var sb := int(stage.get("sandbox"))
		if dp != Vector2.ZERO and sb == 0:
			mv = dp.normalized() * 0.55     # the D-pad is always a walk
		if sb == 1:
			mv = mv.rotated(-float(stage.get("sb_yaw")))     # the orbit camera turns the stick with it
	var mag := minf(mv.length(), 1.0)
	var was_aiming := aiming
	aiming = control and kit["gun"] and Input.is_action_pressed("aim") and carried == null and int(stage.get("sandbox")) == 0
	tp_aim = false   # levels are always seen from above; the shoulder view belongs to the van pursuit
	var want: Vector2
	if tp_aim:
		# over the shoulder: the stick or mouse turns her, movement is relative
		# to where she faces
		if not was_aiming:
			aim_ang = ang
			G.mouse_rel = Vector2.ZERO
		var rs := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
		if absf(rs.x) > 0.15:
			aim_ang += rs.x * absf(rs.x) * 3.2 * dt
		aim_ang += G.mouse_rel.x * 0.0045
		aim_ang = wrapf(aim_ang, -PI, PI)
		want = Vector2(cos(aim_ang), sin(aim_ang))
		auto_target = _pick_auto_target(want, deg_to_rad(7.0))
		var fwd := want
		mv = fwd * (-mv.y) + Vector2(-fwd.y, fwd.x) * mv.x
	else:
		want = _wanted_aim_dir(control)
		auto_target = _pick_auto_target(want) if (aiming or _aim_hold > 0.0) else null
		if auto_target:
			want = (auto_target.pos - pos).normalized()
		if aiming or _aim_hold > 0.0:
			aim_ang = rotate_toward(aim_ang, want.angle(), 16.0 * dt)
		else:
			aim_ang = ang
	G.mouse_rel = Vector2.ZERO

	# ---- wall press: push into a wall and she puts her back to it and sidles
	_tick_wall(dt, mv, control and not aiming and carried == null)
	if wall_press:
		var tang := Vector2(-_wall_dir.y, _wall_dir.x)
		mv = tang * mv.dot(tang)
		mag = minf(mv.length(), 1.0)

	# ---- hold actions (plugging in to a terminal, device or person) slow or stop movement
	_update_holds(dt, control)
	if hold_kind == "hack":
		mag = 0.0

	# ---- movement
	# sprint: only out of a roll, and only while the roll button stays down
	if sprinting and (not control or not Input.is_action_pressed("roll") or mag < 0.3 or carried or aiming or crouched or wall_press or hold_kind != ""):
		sprinting = false
	var top := SPRINT_SPEED if sprinting else RUN_SPEED
	if carried:
		top = CARRY_SPEED
	elif aiming or hold_kind == "dive":
		top = AIM_SPEED
	elif crouched:
		top = CROUCH_SPEED
	elif Input.is_action_pressed("sneak") or mag < 0.62:
		top = WALK_SPEED
	if wall_press:
		top = minf(top, WALL_SPEED)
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
	running = sprinting and real_speed > RUN_SPEED * 0.75
	if aiming or _aim_hold > 0.0:
		ang = aim_ang
	elif wall_press:
		turn_toward((-_wall_dir).angle(), 14.0, dt)
	elif hold_kind == "hack" and prompt.has("node"):
		turn_toward((prompt["node"].pos - pos).angle(), 14.0, dt)
	elif vel.length() > 0.4:
		turn_toward(vel.angle(), TURN_RATE, dt)

	# ---- footsteps and the noise they make
	_step += moved
	var stride := 1.55 if running else (0.85 if crouched else 1.0)
	if _step >= stride:
		_step = 0.0
		_footstep()

	# ---- actions
	if control:
		_find_prompt()
		var td: bool = prompt.get("kind", "") == "takedown"
		_act_cd = maxf(_act_cd - dt, 0.0)
		if Input.is_action_just_pressed("interact") and _act_cd <= 0.0:
			_interact()
		# takedowns are the choke (interact) or the gun; nothing else for now
		if Input.is_action_just_pressed("knock") and _knock_cd <= 0.0 and carried == null and not td:
			_knock()
		if Input.is_action_just_pressed("camo"):
			_toggle_camo()
		if Input.is_action_just_pressed("heal"):
			_heal()
		if Input.is_action_just_pressed("fire"):
			_fire(want)
		if prompt.is_empty() and _knock_cd <= 0.0 and wall_press:
			prompt = {"kind": "knock", "text": "KNOCK", "action": "knock"}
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

	suit_k = move_toward(suit_k, _suit_factor(), dt * 1.5)
	if carried:
		# over the shoulder
		carried.pos = pos
		carried.ang = ang + PI * 0.5
		carried.sync()
		carried.position.y = 0.95
		if camo:
			set_camo(false)

	# ---- presentation
	model.move = real_speed / ANIM_REF * (1.6 if crouched else 1.1)
	model.phase += moved * (4.6 if crouched or real_speed < WALK_SPEED + 0.5 else 3.4)
	model.crouch = 1.0 if crouched else 0.0
	model.set("wall", wall_press)
	model.aim = 1.0 if (aiming or _aim_hold > 0.0) else 0.0
	(model as SenaRig).carrying = carried != null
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
func _pick_auto_target(want: Vector2, force_cone := -1.0) -> Node:
	var precise := (G.mouse_active and not G.pad) or Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down").length() > 0.35
	var cone := deg_to_rad(9.0) if precise else deg_to_rad(55.0)
	if force_cone > 0.0:
		cone = force_cone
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
	var vol := -8.0
	var tl := level.tile(pos)
	if level.char_at(tl.x, tl.y) in [",", ";"]:
		snd = "step_soft"
	match kind:
		Level.N_GRATE:
			snd = "step_metal"
			r = 11.0 if running else (0.0 if crouched else 4.5)
			vol = -5.0
		Level.N_PUDDLE:
			snd = "step_water"
			r = 10.0 if running else (0.0 if crouched else 3.5)
			vol = -6.0
		_:
			r = 8.0 if running else 0.0
	if crouched:
		vol -= 9.0
	elif running:
		vol += 3.0
	else:
		vol -= 4.0
	# left and right feet land a little differently
	_foot = not _foot
	Snd.play(snd, vol, (0.94 if _foot else 1.03) * randf_range(0.96, 1.04))
	if r > 0.0:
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
	if carried:
		var lk := _locker_near()
		prompt = {"kind": "drop", "node": lk, "text": "STOW BODY IN LOCKER" if lk else "DROP BODY", "action": "interact"}
		return
	if best:
		prompt = {"kind": "takedown", "node": best, "action": "interact",
			"text": "CHOKE"}
		return
	# a body on the floor can be picked up and moved
	var body: Guard = null
	var bd := 1.5
	for g in stage.guards:
		if g.state == Guard.St.DOWN and not g.hidden and not g.boss and pos.distance_to(g.pos) < bd:
			bd = pos.distance_to(g.pos)
			body = g
	if body:
		prompt = {"kind": "carry", "node": body, "text": "CARRY BODY", "action": "interact"}
		return
	var it: Node = stage.nearest_interactable(self)
	if it:
		# anything that is a hack (a held use) is on the hack button, like a dive
		var held: bool = it.hold_time > 0.0
		prompt = {"kind": "use", "node": it, "text": it.prompt_text(), "action": "hack" if held else "interact", "hold": held}
	elif kit["dive"] and dive_target and energy >= DIVE_COST:
		prompt = {"kind": "dive", "node": dive_target, "text": "PLUG IN", "action": "hack", "hold": true}


func _interact() -> void:
	if prompt.is_empty():
		return
	if prompt["kind"] == "takedown":
		var tg: Guard = prompt["node"]
		if tg.boss or G.debug.has("bot"):
			_strike(tg, "strike")
		else:
			_start_choke(tg)
	elif prompt["kind"] == "carry":
		carried = prompt["node"]
		carried.carried = true
		crouched = false
		Snd.play("cloth", -4.0, 0.7)
		if camo:
			set_camo(false)
	elif prompt["kind"] == "drop":
		var lk: Locker = prompt["node"]
		var g: Guard = carried
		carried = null
		g.carried = false
		if lk:
			g.hidden = true
			g.visible = false
			lk.stow()
			Snd.play("door", -3.0, 1.3)
			stage.hud.toast("BODY STOWED")
		else:
			g.place(pos + dir() * 0.7, ang)
			g.model.position.y = 0.0
			Snd.play_at("body", pos, 14.0, -8.0)
	elif prompt["kind"] == "use":
		var it: Node = prompt["node"]
		if it.hold_time <= 0.0:
			it.activate(self)


func _update_holds(dt: float, control: bool) -> void:
	var kind := ""
	var rate := 0.0
	dive_target = null
	if control:
		if Input.is_action_pressed("hack") and prompt.get("kind", "") == "use" and prompt.get("hold", false):
			kind = "hack"
			rate = 1.0 / PLUG_TIME
		elif Input.is_action_pressed("hack") and kit["dive"]:
			dive_target = stage.find_dive_target(self)
			if dive_target and energy >= DIVE_COST:
				kind = "dive"
				rate = 1.0 / PLUG_TIME
			elif Input.is_action_just_pressed("hack"):
				Snd.play("deny", -8.0)
		elif kit["dive"]:
			# passive highlight of what she could plug in to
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
		# plugged in: every hack is the same directional breach from here
		if kind == "hack":
			stage.begin_hack(prompt["node"])
		else:
			energy -= DIVE_COST
			_regen_wait = 1.5
			stage.stats["dives"] += 1
			stage.spawn_dive_fx(pos, dive_target.pos)
			Snd.play("dive", -3.0)
			stage.begin_hack(dive_target)
		hold_kind = ""
		model.play("")


func _locker_near() -> Locker:
	for lk in stage.lockers:
		if not lk.full and pos.distance_to(lk.pos) < 1.6:
			return lk
	return null


## A single hard blow from behind: bosses, who cannot be choked, and the test bot.
func _strike(g: Guard, how: String) -> void:
	if how == "shock":
		if energy < SHOCK_COST:
			Snd.play("deny", -8.0)
			stage.hud.toast("NOT ENOUGH CYBER")
			return
		energy -= SHOCK_COST
		_regen_wait = 1.5
	busy = 0.5
	vel = Vector2.ZERO
	ang = (g.pos - pos).angle()
	model.play("strike")
	var kp := pos + Vector2(cos(ang), sin(ang)) * 0.7
	level.add_dyn(Vector3(kp.x, 1.2, kp.y), Color(0.6, 0.8, 1.0), 5.0, 0.5)
	g.take_down(self, how)
	stage.stats["takedowns"] += 1
	stage.hitstop(0.07)
	G.rumble(0.3, 0.6, 0.15)
	if camo:
		set_camo(false)


## Choke hold: grab, then tap the button until he goes limp. Quiet and
## non-lethal, but it takes time and she cannot move while it lasts.
func _start_choke(g: Guard) -> void:
	choking = g
	choke = 0.12
	_choke_t = 0.0
	vel = Vector2.ZERO
	ang = (g.pos - pos).angle()
	g.grab()
	g.ang = ang
	g.pos = pos + dir() * CHOKE_GAP
	# the hold is done standing, whatever stance she came in with
	_choke_was_crouched = crouched
	crouched = false
	model.crouch = 0.0
	model.pose = "choke"
	Snd.play("cloth", -3.0, 0.8)
	if camo:
		set_camo(false)


func _tick_choke(dt: float, control: bool) -> void:
	_choke_t += dt
	var g := choking
	if control and Input.is_action_just_pressed("interact"):
		choke += 0.115
		G.rumble(0.2, 0.2, 0.05)
		g.hit_flash()
	choke -= dt * 0.16
	var broke := choke <= 0.0 or _choke_t > 6.0 or g.state == Guard.St.DOWN
	var let_go := control and Input.get_vector("move_left", "move_right", "move_up", "move_down").length() > 0.8 and _choke_t > 0.4
	if choke >= 1.0:
		choking = null
		crouched = _choke_was_crouched
		model.pose = ""
		g.take_down(self, "choke")
		stage.stats["takedowns"] += 1
		stage.hitstop(0.05)
		_act_cd = 0.7   # stray taps must not pick the body straight up
	elif broke or let_go:
		choking = null
		crouched = _choke_was_crouched
		model.pose = ""
		if g.state != Guard.St.DOWN:
			g.release()
			if broke:
				stagger(0.5)
	running = false
	model.move = 0.0
	model.aim = 0.0
	model.animate(dt)
	sync()
	update_material(dt)


# ----------------------------------------------------------- time dilation --

func time_scale() -> float:
	if dash_mode:
		return 0.08
	if _dash_t >= 0.0 or not _dash_q.is_empty():
		return 0.15
	return 1.0


func dash_max() -> int:
	return mini(5, int(energy / DASH_COST))


## Tap: one blink, onto a guard if one is ahead. Hold: time slows and every guard
## the aim sweeps across is marked; let go and she goes through them in order.
## Returns true while it owns the frame.
func _tick_dash_input(dt: float) -> bool:
	if Input.is_action_just_pressed("dash"):
		_dash_hold = 0.0
		dash_marks.clear()
	if G.debug.has("dash") and stage.time > 1.0 and _dash_hold < 0.0 and stage.fired.find("dbg_dash") < 0:
		stage.fired.append("dbg_dash")     # debug: chain through everyone in reach
		for g in stage.guards:
			if not g.is_down() and g.pos.distance_to(pos) < 30.0:
				_dash_q.append({"g": g})
		_tick_dash(dt)
		return true
	if _dash_hold < 0.0:
		return false
	var mv := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	var rs := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	dash_dir = _wanted_aim_dir(true)
	if rs.length() < 0.35 and mv.length() > 0.4 and (G.pad or not G.mouse_active):
		dash_dir = mv.normalized()
	if Input.is_action_pressed("dash"):
		_dash_hold += dt
		if _dash_hold > 0.18 and not dash_mode:
			dash_mode = true
			wall_press = false
			Snd.play("camo_on", -5.0, 1.6)
		if not dash_mode:
			return false
		# marking: sweep the aim across them
		vel = Vector2.ZERO
		turn_toward(dash_dir.angle(), 18.0, dt)
		if dash_marks.size() < dash_max():
			for g in stage.guards:
				if g.is_down() or dash_marks.has(g):
					continue
				var to: Vector2 = g.pos - pos
				if to.length() < DASH_RANGE and absf(angle_difference(dash_dir.angle(), to.angle())) < deg_to_rad(9.0) and level.los(pos, g.pos):
					dash_marks.append(g)
					Snd.play("ui_move", -6.0, 1.0 + dash_marks.size() * 0.12)
					G.rumble(0.2, 0.0, 0.05)
					break
		_dash_k = move_toward(_dash_k, 0.6, dt * 6.0)
		_dash_present(dt)
		return true
	# released
	_dash_hold = -1.0
	if dash_mode:
		dash_mode = false
		for g in dash_marks:
			_dash_q.append({"g": g})
		dash_marks.clear()
	if _dash_q.is_empty():
		if energy < DASH_COST:
			Snd.play("deny", -8.0)
			return false
		# a single blink: onto whoever is ahead, or just forward
		var best: Guard = null
		var best_a := deg_to_rad(28.0)
		for g in stage.guards:
			var to: Vector2 = g.pos - pos
			var a := absf(angle_difference(dash_dir.angle(), to.angle()))
			if not g.is_down() and to.length() < 9.0 and a < best_a and level.los(pos, g.pos):
				best = g
				best_a = a
		if best:
			_dash_q.append({"g": best})
		else:
			var d := DASH_DIST
			while d > 0.6 and not level.walk_clear(pos, pos + dash_dir * d):
				d -= 0.4
			if d <= 0.6:
				return false
			_dash_q.append({"to": pos + dash_dir * d})
	_tick_dash(dt)
	return true


func _tick_dash(dt: float) -> void:
	_dash_k = 1.0
	if _dash_t < 0.0:
		_dash_gap -= dt
		if _dash_gap > 0.0:
			_dash_present(dt)
			return
		# next leg
		var leg: Dictionary = {}
		while not _dash_q.is_empty() and leg.is_empty():
			var cand: Dictionary = _dash_q.pop_front()
			var g: Guard = cand.get("g")
			if g == null:
				leg = cand
			elif is_instance_valid(g) and not g.is_down() and energy >= DASH_COST and level.los(pos, g.pos):
				# arrive behind him if there is room, otherwise on the near side
				var to := g.pos - g.dir() * 0.75
				if not level.walk_clear(g.pos, to):
					to = g.pos - (g.pos - pos).normalized() * 0.75
				leg = {"to": to, "g": g}
		if leg.is_empty():
			busy = 0.12
			_dash_present(dt)
			return
		energy = maxf(energy - DASH_COST, 0.0)
		_regen_wait = 1.5
		_dash_from = pos
		_dash_to = leg["to"]
		_dash_g = leg.get("g")
		_dash_len = clampf(_dash_from.distance_to(_dash_to) / DASH_SPEED, 0.06, 0.2)
		_dash_t = 0.0
		_ghost_cd = 0.0
		ang = (_dash_to - _dash_from).angle()
		rolling = false
		crouched = false
		wall_press = false
		if camo:
			set_camo(false)
		Snd.play("camo_off", -3.0, 1.9)
		stage.fx.tracer(_dash_from, _dash_to, Color(0.5, 0.9, 1.0, 0.9), 1.0)
	_dash_t += dt
	var k := clampf(_dash_t / _dash_len, 0.0, 1.0)
	pos = _dash_from.lerp(_dash_to, k * k * (3.0 - 2.0 * k))
	_ghost_cd -= dt
	if _ghost_cd <= 0.0:
		_ghost_cd = 0.022
		_afterimage()
	if k >= 1.0:
		_dash_t = -1.0
		_dash_gap = 0.13
		vel = Vector2.ZERO
		if _dash_g and is_instance_valid(_dash_g) and not _dash_g.is_down():
			ang = (_dash_g.pos - pos).angle()
			model.play("strike")
			_dash_g.take_down(self, "strike")
			stage.stats["takedowns"] += 1
			stage.fx.ring(_dash_g.pos, 1.6, Color(0.5, 0.9, 1.0, 0.8))
			level.add_dyn(Vector3(pos.x, 1.2, pos.y), Color(0.5, 0.85, 1.0), 6.0, 0.4)
			stage.shake(0.25)
			G.rumble(0.3, 0.7, 0.12)
			Snd.play("hit", -4.0, 1.3)
		_dash_g = null
	_dash_present(dt)


## A frozen copy of her, left hanging in the air where she was.
func _afterimage() -> void:
	var rig := model as SenaRig
	if rig == null or rig.mesh == null:
		return
	var baked: ArrayMesh = rig.mesh.bake_mesh_from_current_skeleton_pose()
	if baked == null:
		return
	var mi := MeshInstance3D.new()
	mi.mesh = baked
	stage.fx._add(mi, 0.55, "fade", Color(0.35, 0.8, 1.0, 0.55))
	mi.global_transform = rig.mesh.global_transform


func _dash_present(dt: float) -> void:
	prompt = {}
	dive_target = null
	running = false
	model.move = 0.0 if _dash_t < 0.0 else 1.0
	model.crouch = 0.0
	model.aim = 0.0
	model.animate(dt)
	mat.set_shader_parameter("dash", _dash_k)
	mat.set_shader_parameter("camo", _camo_k)
	sync()
	update_material(dt)


## Pushing into a wall for a moment puts her back to it; letting go, or pulling
## away, steps her off again.
func _tick_wall(dt: float, mv: Vector2, ok: bool) -> void:
	if not ok or hold_kind != "" or G.debug.has("bot"):
		wall_press = false
		_wall_t = 0.0
		return
	if wall_press:
		var wt2 := level.tile(pos + _wall_dir * 1.1)
		var gone := level.ray(pos, _wall_dir, 1.0, Level.R_BULLET) > 0.8 or not (level.cls_at(wt2.x, wt2.y) in [Level.C_WALL, Level.C_LOW])
		if mv.length() < 0.25 or mv.normalized().dot(_wall_dir) < -0.1:
			_wall_off += dt
		else:
			_wall_off = 0.0
		if gone or _wall_off > (0.45 if mv.length() < 0.25 else 0.08):
			wall_press = false
			_wall_t = 0.0
		return
	var found := Vector2.ZERO
	if mv.length() > 0.5 and not running:
		var d := mv.normalized()
		for c in [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP]:
			if d.dot(c) > 0.8 and level.ray(pos, c, 1.0, Level.R_BULLET) < 0.62:
				# only real walls and cover: never a door, a vent or glass she may want through
				var wt := level.tile(pos + c * 1.1)
				if level.cls_at(wt.x, wt.y) in [Level.C_WALL, Level.C_LOW]:
					found = c
	if found == Vector2.ZERO:
		_wall_t = 0.0
		return
	_wall_t += dt
	if _wall_t > 0.2:
		wall_press = true
		_wall_dir = found
		_wall_off = 0.0
		vel = Vector2.ZERO


## The VR sandbox: nudge one tunable, or put them all back.
static func tune_get(name: String) -> float:
	var sc: Script = Player
	return float(sc.get(name))


static func tune(name: String, steps: int) -> void:
	var sc: Script = Player
	for row in TUNE:
		if row[0] == name:
			if not _tune_base.has(name):
				_tune_base[name] = sc.get(name)
			sc.set(name, clampf(snappedf(float(sc.get(name)) + steps * float(row[4]), 0.01), float(row[2]), float(row[3])))


static func tune_reset() -> void:
	var sc: Script = Player
	for k in _tune_base:
		sc.set(k, _tune_base[k])
	_tune_base.clear()


## The closest wall within arm's reach: {"dir": unit vector, "at": point}.
func _wall_near() -> Dictionary:
	var best := {}
	var best_d := 1.05
	for i in 8:
		var d := Vector2.RIGHT.rotated(TAU * i / 8.0)
		var hit := level.ray(pos, d, 1.1, Level.R_BULLET)
		if hit < best_d:
			best_d = hit
			best = {"dir": d, "at": pos + d * hit}
	return best


## Rap on the nearest wall to pull guards over. With no wall in reach she taps
## the floor instead, which carries less far.
func _knock() -> void:
	_knock_cd = 0.8
	var wall := _wall_near()
	if wall.is_empty():
		model.play("knock")
		Snd.play("knock", -8.0, 0.8)
		stage.emit_noise(pos, 4.5, "knock", self)
		return
	var d: Vector2 = wall["dir"]
	ang = d.angle()
	vel = Vector2.ZERO
	busy = 0.3
	model.play("knock")
	Snd.play("knock", -2.0)
	stage.fx.spark(wall["at"], Color(0.6, 0.9, 0.85))
	stage.emit_noise(wall["at"], 9.0, "knock", self)



func _start_roll() -> void:
	rolling = true
	_roll_t = 0.0
	_roll_dir = vel.normalized()
	_roll_was_crouched = crouched
	crouched = true            # low profile for sight lines while tumbling
	wall_press = false
	_roll_f = 0.0
	ang = _roll_dir.angle()
	hold = 0.0
	hold_kind = ""
	prompt = {}
	aiming = false
	tp_aim = false
	model.play("roll")
	Snd.play("step", -6.0, 0.7)
	stage.emit_noise(pos, 3.0, "step", self)


func _tick_roll(dt: float) -> void:
	_roll_t += dt
	var k := minf(_roll_t / ROLL_TIME, 1.0)
	# the ground she covers follows the clip's own root motion, so feet and floor agree
	var f := SenaRig.roll_frac(k)
	var spd := (f - _roll_f) * ROLL_DIST / maxf(dt, 0.0001)
	_roll_f = f
	vel = _roll_dir * spd
	var before := pos
	pos = level.move_circle(pos, vel * dt, radius, true)
	pos = stage.separate(self, pos)
	var moved := pos.distance_to(before)
	running = false
	model.move = 0.0
	model.crouch = 1.0
	model.aim = 0.0
	model.roll_k = clampf(k, 0.0, 1.0)
	if k >= 1.0:
		rolling = false
		crouched = _roll_was_crouched
		_roll_cd = ROLL_COOLDOWN
		model.roll_k = 0.0
		model.pose = ""
		# still holding roll with the stick over: she comes up out of it sprinting
		if Input.is_action_pressed("roll") and Input.get_vector("move_left", "move_right", "move_up", "move_down").length() > 0.3 and carried == null:
			if crouched:
				_toggle_crouch()
			sprinting = not crouched
		vel = _roll_dir * (CROUCH_SPEED if crouched else (SPRINT_SPEED * 0.8 if sprinting else RUN_SPEED * 0.8))
	elif spd > 1.0 and moved < spd * dt * 0.2 and k > 0.15:
		# hit a wall: stop short
		_roll_t = ROLL_TIME
	model.animate(dt)
	mat.set_shader_parameter("camo", _camo_k)
	sync()
	update_material(dt)


func set_suit(i: int) -> void:
	suit = posmod(i, SUITS.size())
	G.suit = suit
	var old := model
	model = SenaRig.make_rig(SUITS[suit]["look"], mat)
	model.phase = old.phase
	add_child(model)
	old.queue_free()
	model.set_silencer(suppressed)
	Snd.play("cloth", -4.0, 1.3)
	Snd.play("camo_on", -12.0, 1.6)
	stage.hud.toast("SUIT: " + String(SUITS[suit]["name"]))


## Brightness of the ground she stands on, 0 dark .. 1 bright.
func ground_tone() -> float:
	var l := level.light_at(pos)
	return clampf((l.r * 0.3 + l.g * 0.5 + l.b * 0.2), 0.0, 1.5)


## Multiplier on how quickly a guard recognises her (lower is better hidden).
func _suit_factor() -> float:
	var t := ground_tone()
	var bright := smoothstep(TONE_DARK, TONE_BRIGHT, t)
	match suit:
		1:
			return lerpf(1.35, 0.55, bright)
		2:
			return lerpf(0.55, 1.35, bright)
		3:
			return 0.8
	return 1.0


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


# ---- laser sight: shows exactly where a shot will go when aiming from above

var _laser: MeshInstance3D = null
var _laser_dot: MeshInstance3D = null


func _update_laser() -> void:
	if _laser == null:
		var mb := MeshBuf.new()
		mb.cube(Vector3(0.5, 0, 0), Vector3(0.5, 0.012, 0.012), Color.WHITE, Tex.uv("white"))
		_laser = mb.solid().instance(Fx.emit_mat(Color(1.0, 0.12, 0.10), 0.0))
		stage.add_child(_laser)
		var db := MeshBuf.new()
		db.cube(Vector3.ZERO, Vector3(0.07, 0.07, 0.07), Color.WHITE, Tex.uv("white"))
		_laser_dot = db.solid().instance(Fx.emit_mat(Color(1.0, 0.35, 0.3), 0.6))
		stage.add_child(_laser_dot)
	var on: bool = aiming and not dead and stage.mode == "play"
	_laser.visible = on
	_laser_dot.visible = on
	if not on:
		return
	var a := aim_ang
	var d := Vector2(cos(a), sin(a))
	var reach := minf(level.ray(pos, d, 18.0, Level.R_BULLET), 18.0)
	if auto_target:
		d = (auto_target.pos - pos).normalized()
		a = d.angle()
		reach = minf(reach, pos.distance_to(auto_target.pos))
	else:
		# stop on the first body in the way
		for g in stage.guards:
			if g.is_down():
				continue
			var to: Vector2 = g.pos - pos
			var along := to.dot(d)
			if along > 0.3 and along < reach and absf(to.cross(d)) < 0.4:
				reach = along
	var from := pos + d * 0.45
	_laser.position = Vector3(from.x, 1.22, from.y)
	_laser.rotation = Vector3(0, -a, 0)
	_laser.scale = Vector3(maxf(reach - 0.45, 0.05), 1, 1)
	var end := pos + d * reach
	_laser_dot.position = Vector3(end.x, 1.22, end.y)
