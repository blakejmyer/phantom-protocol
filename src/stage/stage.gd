class_name Stage
extends Node3D
## One mission. Builds the level, owns every actor, runs the alert phases,
## objectives, scripted events and checkpoints, and drives the camera.

enum Phase { CLEAR, TENSE, SWEEP, CONTACT }

const CAM_PITCH := 1.10


## Camera pitch from the options: straight-ish down, or tilted for more depth.
static func cam_pitch() -> float:
	return float(G.TILTS[clampi(int(G.settings.get("tilt", 1)), 0, G.TILTS.size() - 1)])

const CAM_DIST := 23.0
const CAM_FOV := 28.0
const SWEEP_TIME := 18.0
const TENSE_TIME := 22.0

var id := 1
var data := {}
var resume := {}
var level: Level
var player: Player
var guards: Array = []
var devices: Array = []
var civs: Array = []
var lockers: Array = []
var crowd_grid := {}
var _crowd_frame := 0
var blend := 0.0            # 0..1 how well the crowd is hiding the player
var npcs: Array = []
var interactables: Array = []
var pickups: Array = []
var fx: Fx
var cam: Camera3D
var hud: Hud
var phase: int = Phase.CLEAR
var phase_t := 0.0
var last_known := Vector2.ZERO
var objectives: Array = []
var flags := {}
var fired: Array = []
var fire_gate := 0.0
var _ghost_cv: Civilian = null
var _hack_node: Node = null
var tp_k := 0.0             # 0 top-down .. 1 over the shoulder
var _cam_tilted := false
var mode := "intro"      # intro | play | talk | cine | dead | done | paused
var time := 0.0
var timer := -1.0
var timer_label := ""
var stats := {
	"alerts": 0, "takedowns": 0, "shots": 0, "shot_down": 0, "damage": 0.0, "deaths": 0,
	"bodies": 0, "shards": 0, "dives": 0, "noises": 0, "spotted": 0, "hacks": 0, "kills": 0,
	"civ_dead": 0, "target": "",
}

var _queue: Array = []
var _queue_wait := 0.0
var _silent := false
var _near: Array = []
var _focus := Vector3.ZERO
var _shake := 0.0
var _hitstop := 0.0
var traffic: Traffic = null
var _lost_t := 0.0
var _waves := 0
var _checkpoint := {}
var _mode_t := 0.0
var _guard_seq := 0
var _cine := {}
var _prev_mode := "play"
var _taken: Array = []
var _used: Array = []
var _strobes: Array = []
var _ending := ""
var _ghost := false


func setup(stage_id: int, resume_data := {}) -> void:
	id = stage_id
	resume = resume_data


func _ready() -> void:
	data = Stages.get_data(id)
	level = Level.new()
	add_child(level)
	level.build(data)
	fx = Fx.new()
	add_child(fx)

	var kit: Dictionary = data.get("kit", {})
	player = Player.new()
	add_child(player)
	player.init(self, level, level._at(data["start"]), deg_to_rad(float(data.get("start_dir", -90))))
	for k in ["gun", "camo", "dive", "blind", "dash"]:
		player.kit[k] = kit.get(k, false)
	player.ammo = kit.get("ammo", 8)
	player.gel = kit.get("gel", 1)
	if G.debug.has("god"):
		player.god = true
	if G.debug.has("allkit"):
		for k in player.kit:
			player.kit[k] = true
	if G.debug.has("at"):
		var at := String(G.debug["at"]).split(",")
		player.pos = level.center(Vector2i(int(at[0]), int(at[1])))

	for def in data.get("guards", []):
		_spawn_guard(def)
	for def in data.get("cameras", []):
		_add_device(SecCam.new(), def)
	for def in data.get("lasers", []):
		_add_device(LaserGate.new(), def)
	for def in data.get("searchlights", []):
		_add_device(Searchlight.new(), def)
	for def in data.get("drones", []):
		_add_device(Drone.new(), def)
	for def in data.get("turrets", []):
		_add_device(Turret.new(), def)
	for def in data.get("npcs", []):
		_add_npc(def)
	for def in data.get("ports", []):
		_add_device(Port.new(), def)
	for def in data.get("lockers", []):
		var lk := Locker.new()
		add_child(lk)
		lk.init(level, def)
		lockers.append(lk)
	if data.has("dropoff") and not resume.has("cp"):
		var dv := DropVan.new()
		add_child(dv)
		dv.init(level, data["dropoff"])
	if data.has("traffic"):
		traffic = Traffic.new()
		add_child(traffic)
		traffic.init(self, level, data["traffic"])
	for def in data.get("civilians", []):
		var cv := Civilian.new()
		add_child(cv)
		cv.init(self, level, def, civs.size())
		civs.append(cv)
	for def in data.get("terminals", []):
		var t := Terminal.new()
		add_child(t)
		t.init(self, level, def)
		interactables.append(t)
	for def in data.get("pickups", []):
		var pk := Pickup.new()
		add_child(pk)
		pk.init(self, level, def)
		pickups.append(pk)
	for o in data.get("objectives", []):
		var od: Dictionary = o.duplicate()
		od["done"] = false
		objectives.append(od)
	for ev in data.get("events", []):
		var on: String = ev["on"]
		if on.begins_with("near:"):
			var parts := on.split(":")
			_near.append({"on": on, "pos": level.mpos(parts[1]), "r": float(parts[2]) if parts.size() > 2 else 3.0})

	cam = Camera3D.new()
	cam.fov = CAM_FOV
	cam.near = 1.0
	cam.far = 120.0
	cam.rotation.x = -cam_pitch()
	add_child(cam)
	cam.current = true
	hud = Hud.new()
	add_child(hud)
	hud.init(self)

	if resume.has("cp"):
		_apply_checkpoint(resume["cp"])
	stats["deaths"] = int(resume.get("deaths", 0))
	_refresh_actors()
	_focus = Vector3(player.pos.x, 0.9, player.pos.y)
	last_known = player.pos

	var amb: Dictionary = data.get("ambience", {})
	Snd.stop_ambience()
	for k in amb:
		Snd.ambience(k, amb[k])
	Snd.music(data.get("music", "infil_a"))
	if resume.has("cp") or G.debug.has("nointro"):
		mode = "play"
		hud.show_objective()
	else:
		mode = "intro"
		_mode_t = 0.0
		var from: Vector2 = level._at(data["intro_from"]) if data.has("intro_from") else player.pos + Vector2(0, -9)
		_focus = Vector3(from.x, 0.9, from.y)
		hud.start_intro(data.get("code", ""), data.get("place", ""), data.get("time", ""))
	_update_camera(0.0, true)
	if G.debug.has("tp"):
		# debug: hold the over-the-shoulder aim view for screenshots
		G.settings["aim_view"] = 1
		Input.action_press("aim")
	if G.debug.has("selftest") and ResourceLoader.exists("res://tools/selftest.gd"):
		var st: Node = load("res://tools/selftest.gd").new()
		add_child(st)
		st.init(self)
	if G.debug.has("bot") and ResourceLoader.exists("res://tools/bot.gd"):
		_ghost = true
		var bot: Node = load("res://tools/bot.gd").new()
		add_child(bot)
		bot.init(self)


func _exit_tree() -> void:
	Snd.stop_ambience()


# ----------------------------------------------------------------- spawns --

func _spawn_guard(def: Dictionary) -> Guard:
	var g := Guard.new()
	add_child(g)
	_guard_seq += 1
	g.init(self, level, def, _guard_seq)
	g.temp = def.get("temp", false)
	guards.append(g)
	_refresh_actors()
	return g


## Story characters who stand in the level (no AI): {at, look, dir, id}.
func _add_npc(def: Dictionary) -> void:
	var a := Actor.new()
	add_child(a)
	a.stage = self
	a.level = level
	a.alive = false
	a.mat = level.make_actor_mat()
	a.model = Humanoid.make(def.get("look", "ishimine"), a.mat)
	a.add_child(a.model)
	a.add_child(Fx.blob_shadow())
	a.place(level._at(def["at"]), deg_to_rad(float(def.get("dir", 90.0))))
	a.set_meta("id", def.get("id", ""))
	if def.get("sit", false):
		a.model.crouch = 1.0
	npcs.append(a)


func _add_device(d: Node3D, def: Dictionary) -> void:
	add_child(d)
	d.init(self, level, def)
	devices.append(d)


func despawn(g: Guard) -> void:
	guards.erase(g)
	g.queue_free()
	_refresh_actors()


func _refresh_actors() -> void:
	var a: Array = [player]
	a.append_array(guards)
	level.actors = a


# ------------------------------------------------------------------- loop --

func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if _hitstop > 0.0:
		_hitstop -= delta
		dt *= 0.05
	_mode_t += delta
	match mode:
		"intro":
			_tick_world(dt, false, true)
			var skip := Input.is_action_just_pressed("menu_ok") or Input.is_action_just_pressed("interact")
			if _mode_t > 3.6 or (skip and _mode_t > 0.4):
				mode = "play"
				hud.end_intro()
				hud.show_objective()
				_fire("start")
		"play":
			time += dt
			if hud.ghost.active and _hack_node and is_instance_valid(_hack_node):
				hud.ghost.b_pos = to_screen(_hack_node.pos, 1.5)
				if _ghost_cv and is_instance_valid(_ghost_cv):
					_watch_ghost()
			if G.debug.has("ghost") and _mode_t > 1.5 and not fired.has("dbg_ghost"):
				fired.append("dbg_ghost")
				if String(G.debug["ghost"]) == "dev" and not devices.is_empty():
					var near: Node = devices[0]
					for d in devices:
						if d.pos.distance_to(player.pos) < near.pos.distance_to(player.pos):
							near = d
					begin_hack(near)
					return
				for cv in civs:
					if cv.hackable:
						begin_ghost(cv)
						break
			if id == 0:
				_tick_sandbox(delta)
			_tick_world(dt, _queue_wait <= 0.0 and sandbox != 2)
			_tick_timer(dt)
			_check_near()
			_check_objectives()
			if Input.is_action_just_pressed("pause") and not G.main.is_fading():
				_prev_mode = mode
				mode = "paused"
				hud.open_pause()
			elif Input.is_action_just_pressed("intel"):
				hud.show_objective(6.0)
		"talk", "ghost":
			_update_fx_only(dt)
		"cine":
			_tick_world(dt, false, true)
			_cine["t"] += dt
			if _cine["t"] >= _cine["time"]:
				mode = "play"
				hud.letterbox(false)
		"dead":
			_tick_world(dt, false)
			if _mode_t > 1.5 and not hud.fail_open:
				hud.open_fail(_fail_reason)
		"done":
			_tick_world(dt, false, true)
		"paused":
			pass
	if mode != "paused" and mode != "talk" and mode != "ghost":
		_run_queue(dt)
	_update_camera(dt)


var _fail_reason := ""


func _tick_world(dt: float, control: bool, frozen_ai := false) -> void:
	player.tick(dt, control)
	dt *= player.time_scale()      # time dilation slows everything but her
	if not frozen_ai:
		for g in guards.duplicate():
			g.tick(dt)
		for d in devices:
			d.tick(dt)
		_update_phase(dt)
	else:
		for g in guards:
			g.model.animate(dt)
			g.update_material(dt)
	for pk in pickups:
		pk.tick(dt)
	if traffic and not frozen_ai:
		traffic.tick(dt)
	if not civs.is_empty():
		var near := 0
		# who is standing where, to the metre, so a crowd can keep its elbows in
		crowd_grid.clear()
		if civs.size() > 80:
			for cv in civs:
				if cv.visible and not cv.dead:
					var key := Vector2i(floori(cv.pos.x), floori(cv.pos.y))
					if crowd_grid.has(key):
						crowd_grid[key].append(cv)
					else:
						crowd_grid[key] = [cv]
		_crowd_frame += 1
		var ci := 0
		for cv in civs:
			ci += 1
			if not frozen_ai:
				# out of frame, a walker only needs to keep roughly to schedule
				if cv.visible or cv.kind == "mark" or cv.panicked():
					cv.tick(dt)
				elif (ci + _crowd_frame) % 10 == 0:
					cv.tick(dt * 10.0)
				else:
					continue
			elif cv.visible:
				cv.model.animate(dt)
				cv.update_material(dt)
			if not cv.panicked() and cv.pos.distance_to(player.pos) < 2.8:
				near += 1
		var hidden := near >= 2 and not player.running and not player.aiming and not player.rolling and phase != Phase.CONTACT
		blend = move_toward(blend, 1.0 if hidden else 0.0, dt * (2.5 if hidden else 4.0))
	for n in npcs:
		n.model.animate(dt)
		n.update_material(dt)
	_tick_strobes(dt)
	Snd.listener = player.pos


func _update_fx_only(_dt: float) -> void:
	pass


func resume_from_pause() -> void:
	mode = _prev_mode


func hitstop(t: float) -> void:
	_hitstop = t


func shake(amount: float) -> void:
	if G.settings["shake"]:
		_shake = maxf(_shake, amount)


# ------------------------------------------------------------ alert phases --

func raise_alert(at: Vector2, _by: Variant = null) -> void:
	last_known = at
	_lost_t = 0.0
	if mode != "play":
		return
	if phase != Phase.CONTACT:
		stats["alerts"] += 1
		phase = Phase.CONTACT
		Snd.play("alert", -1.0)
		Snd.music_state("alert")
		shake(0.25)
		hud.phase_changed()
		_fire("alert")
		_reinforce(at)
	for g in guards:
		if g.pos.distance_to(at) < 60.0:
			g.alert(at)


func report_sighting(at: Vector2) -> void:
	last_known = at
	_lost_t = 0.0


func body_found(b: Guard, by: Guard) -> void:
	stats["bodies"] += 1
	Snd.play("alert_soft", -4.0)
	if phase < Phase.SWEEP:
		set_tense(30.0)
	by.begin_search(b.pos, 14.0)
	for g in guards:
		if g != by and g.state == Guard.St.PATROL and g.pos.distance_to(b.pos) < 16.0:
			g.hear(b.pos, 99.0, "call")


func set_tense(t: float) -> void:
	if phase < Phase.TENSE:
		phase = Phase.TENSE
		hud.phase_changed()
	if phase == Phase.TENSE:
		phase_t = maxf(phase_t, t)


func _update_phase(dt: float) -> void:
	match phase:
		Phase.CONTACT:
			var any := false
			for g in guards:
				if g.sees:
					any = true
					break
			if not any:
				for d in devices:
					if d.sees:
						any = true
						break
			if any:
				_lost_t = 0.0
			else:
				_lost_t += dt
			if _lost_t > 5.5 or player.dead and _lost_t > 1.0:
				phase = Phase.SWEEP
				phase_t = SWEEP_TIME
				for g in guards:
					if g.state == Guard.St.COMBAT:
						g.begin_search(last_known, SWEEP_TIME)
				Snd.music_state("sweep")
				hud.phase_changed()
		Phase.SWEEP:
			phase_t -= dt
			if phase_t <= 0.0:
				phase = Phase.TENSE
				phase_t = TENSE_TIME
				for g in guards:
					g.stand_down()
				Snd.music_state("calm")
				hud.phase_changed()
		Phase.TENSE:
			phase_t -= dt
			if phase_t <= 0.0:
				phase = Phase.CLEAR
				hud.phase_changed()
				_fire("clear")


func _reinforce(at: Vector2) -> void:
	var r: Dictionary = data.get("reinforce", {})
	if r.is_empty() or _waves >= int(r.get("waves", 1)):
		return
	_waves += 1
	for m in r["at"]:
		var g := _spawn_guard({"route": [level._at(m)], "temp": true, "type": r.get("type", "guard")})
		g.alert(at)


func on_guard_down(_g: Guard) -> void:
	_refresh_actors()
	_fire("guard_down")
	if _g.boss:
		hitstop(0.25)
		shake(0.6)
		_fire("boss_down")


func on_guard_woke(_g: Guard) -> void:
	_refresh_actors()
	if phase < Phase.TENSE:
		set_tense(20.0)


func active_boss() -> Guard:
	for g in guards:
		if g.boss and g.state != Guard.St.DOWN:
			return g
	return null


# ------------------------------------------------------------------ world --

func emit_noise(at: Vector2, radius: float, what: String, src: Variant = null) -> void:
	for g in guards:
		if g != src:
			g.hear(at, radius, what)


## Circle-vs-circle separation from other standing actors, then walls again.
func separate(who: Actor, p: Vector2) -> Vector2:
	var others: Array = [player]
	others.append_array(guards)
	for o in others:
		if o == who or not o.blocks():
			continue
		if _ghost and (who == player or o == player):
			continue  # test bot: bodies never wedge the route shut
		var d: Vector2 = p - o.pos
		var l := d.length()
		var min_d: float = who.radius + o.radius
		if l < min_d and l > 0.001:
			p += d / l * (min_d - l) * (1.0 if who == player else 0.5)
	var crouch := who == player and player.crouched
	return level._push_out(p, who.radius, crouch)


func shootables() -> Array:
	var out: Array = []
	for g in guards:
		if not g.is_down():
			out.append(g)
	for d in devices:
		if (d is SecCam or d is Drone) and not d.is_down():
			out.append(d)
	return out


func fire_bullet(shooter: Actor, from: Vector2, dir: Vector2, _by_player: bool) -> void:
	var wall_d := level.ray(shooter.pos, dir, 18.0, Level.R_BULLET)
	var best: Node = null
	var best_t := wall_d
	var targets := shootables()
	if shooter is Player:
		for cv in civs:
			if not cv.dead:
				targets.append(cv)
	for d in devices:
		if d is Turret:
			targets.append(d)
	for t in targets:
		var rel: Vector2 = t.pos - shooter.pos
		var tt := rel.dot(dir)
		if tt < 0.0 or tt > best_t:
			continue
		var perp := absf(rel.cross(dir))
		var rad: float = t.hit_radius() if t.has_method("hit_radius") else 0.5
		if perp < rad:
			best = t
			best_t = tt
	var end := shooter.pos + dir * best_t
	var quiet: bool = shooter is Player and shooter.suppressed
	fx.tracer(from, end)
	if quiet:
		level.add_dyn(Vector3(from.x, 1.3, from.y), Color(0.8, 0.8, 0.7), 2.0, 0.05)
		Snd.play("shot_sup", -3.0, randf_range(0.96, 1.04))
		emit_noise(shooter.pos, 1.6, "shot", shooter)
	else:
		level.add_dyn(Vector3(from.x, 1.3, from.y), Color(1.0, 0.8, 0.5), 4.5, 0.07)
		Snd.play("shot", -2.0, randf_range(0.96, 1.04))
		emit_noise(shooter.pos, 9.0, "shot", shooter)
		for cv in civs:
			if cv.pos.distance_to(shooter.pos) < 14.0:
				cv.scare(shooter.pos)
	if best:
		fx.spark(end, Color(1.0, 0.6, 0.4))
		best.on_shot(1, shooter.pos)
	else:
		fx.spark(end)
		Snd.play_at("ricochet", end, 24.0, -6.0, randf_range(0.9, 1.1))
		emit_noise(end - dir * 0.4, 3.0 if quiet else 6.5, "impact", shooter)


func spawn_dive_fx(a: Vector2, b: Vector2) -> void:
	fx.dive_arc(a, b)
	level.add_dyn(Vector3(b.x, 1.5, b.y), Color(0.3, 1.0, 0.8), 4.0, 0.3)


func mouse_world() -> Vector2:
	var o := cam.project_ray_origin(G.mouse_pos)
	var n := cam.project_ray_normal(G.mouse_pos)
	if absf(n.y) < 0.001:
		return player.pos
	var t := (1.0 - o.y) / n.y
	var p := o + n * t
	return Vector2(p.x, p.z)


func to_screen(p: Vector2, height := 0.0) -> Vector2:
	return cam.unproject_position(Vector3(p.x, height, p.y))


func nearest_interactable(p: Player) -> Node:
	var best: Node = null
	var bd := INF
	for it in interactables:
		if it.can_use(p):
			var d: float = p.pos.distance_to(it.pos)
			if d < bd:
				bd = d
				best = it
	return best


## Public ground (stage "public" rects, in tiles): guards do not react to an
## unarmed pedestrian there.
func in_public(p: Vector2) -> bool:
	var t := level.tile(p)
	for r in data.get("public", []):
		if t.x >= int(r[0]) and t.y >= int(r[1]) and t.x <= int(r[2]) and t.y <= int(r[3]):
			return true
	return false


## The body the player is carrying, if any.
func carrying() -> Guard:
	return player.carried


## A bystander has seen something frightening: nearby guards come to look.
func on_civilian_panic(cv: Civilian) -> void:
	stats["noises"] += 1
	for other in civs:
		if other != cv and not other.panicked() and other.pos.distance_to(cv.pos) < 5.0 and randf() < 0.7:
			other.scare(cv.pos + (cv.pos - other.pos) * -0.2)
	for g in guards:
		g.hear(cv.pos, 13.0, "scream")
	if phase < Phase.TENSE:
		set_tense(16.0)


func on_civilian_killed(cv: Civilian, from: Vector2) -> void:
	var tid := String(data.get("target", {}).get("id", "?"))
	if cv.id == tid:
		hud.toast("TARGET SEDATED. THE MEMORY IS FOGGED")
	else:
		stats["civ_dead"] += 1
		hud.toast("CIVILIAN TRANQUILIZED")
	for o in civs:
		if o != cv and o.pos.distance_to(cv.pos) < 14.0:
			o.scare(from)
	emit_noise(cv.pos, 8.0, "scuffle", null)


## Every hack is the same act: plug in, then key the barrier open on the D-pad.
## A person is three barriers and their memories; a machine is one.
func begin_hack(node: Node) -> void:
	if node is Civilian:
		begin_ghost(node)
		return
	if G.debug.has("bot") or G.debug.has("selftest") or G.debug.has("campaign"):
		_apply_hack(node)
		return
	var nm := "DEVICE"
	if node is Terminal:
		nm = String(node.label)
	elif node is Guard:
		nm = "OPTIC FEED"
	elif node is Port:
		nm = "LOCK PORT"
	elif node is SecCam:
		nm = "CAMERA"
	elif node is Turret:
		nm = "TURRET"
	elif node is Drone:
		nm = "DRONE"
	elif node is LaserGate:
		nm = "LASER GRID"
	hud.ghost.hp0 = player.hp
	hud.ghost.b_pos = to_screen(node.pos, 1.2)
	var cb := func(ok: bool) -> void:
		_hack_node = null
		if not is_instance_valid(node):
			return
		if ok:
			hud.flash(Color(0.7, 1.0, 0.95, 0.3))
			_apply_hack(node)
		else:
			# the trace found her: whatever she was in knows where she is standing
			hud.flash(Color(1.0, 0.2, 0.15, 0.4))
			hud.toast("TRACED - HACK FAILED")
			emit_noise(node.pos, 9.0, "scuffle", null)
	hud.ghost.start(nm, "", [], false, cb, 1)
	_hack_node = node
	_ghost_cv = null


func _apply_hack(node: Node) -> void:
	if node is Terminal:
		node.activate(player)
	else:
		node.on_dive(player)


## Diving a person opens the hack overlay. The world keeps moving, so pick the moment.
func begin_ghost(cv: Civilian) -> void:
	if G.debug.has("bot") or G.debug.has("selftest") or G.debug.has("campaign"):
		cv.on_dive(player)
		return
	var tg: Dictionary = data.get("target", {})
	var nm: String = String(tg.get("name", "UNKNOWN")) if cv.id == String(tg.get("id", "?")) else "UNREGISTERED CIVILIAN"
	hud.ghost.hp0 = player.hp
	hud.ghost.b_pos = to_screen(cv.pos, 1.5)
	hud.ghost.start(nm, cv.look, Story.GHOST.get(id, Story.GHOST[0]), cv.dead, func(ok: bool) -> void:
		if ok:
			hud.flash(Color(0.7, 1.0, 0.95, 0.35))
			cv.on_dive(player)
		else:
			# thrown out: he felt it, and so did everyone near him
			hud.flash(Color(1.0, 0.2, 0.15, 0.4))
			hud.toast("EJECTED - TARGET SHAKEN")
			cv.scare(player.pos)
			emit_noise(cv.pos, 9.0, "scuffle", null))
	_ghost_cv = cv
	_hack_node = cv


## A ghost-hack in plain view of a guard is an alarm: it has to be done unseen.
func _watch_ghost() -> void:
	for g in guards:
		if g.is_down() or g.held or g._blind_t > 0.0:
			continue
		var to: Vector2 = _ghost_cv.pos - g.pos
		if to.length() < 10.0 and absf(angle_difference(g.ang, to.angle())) < deg_to_rad(55.0) and level.los(g.pos, _ghost_cv.pos):
			hud.ghost.abort()
			hud.toast("HACK WITNESSED - ALARM")
			raise_alert(player.pos)
			return


func on_mark_hacked(cv: Civilian) -> void:
	stats["hacks"] += 1
	if cv.id == String(data.get("target", {}).get("id", "?")):
		stats["target"] = "dead" if cv.dead else "alive"
		hud.toast("TARGET READ: DEAD MEMORY, PARTIAL" if cv.dead else "TARGET READ ALIVE")
	for a in cv.actions:
		_queue.append(a)
	if cv.objective != "":
		complete_objective(cv.objective)
	_fire("hack:" + cv.id)


func on_port(pt: Port) -> void:
	stats["hacks"] += 1
	Snd.play("unlock", -4.0)
	for a in pt.actions:
		_queue.append(a)
	if pt.objective != "":
		complete_objective(pt.objective)
	_fire("hack:" + pt.id)


func find_dive_target(p: Player) -> Node:
	var best: Node = null
	var best_score := INF
	var cands: Array = devices.duplicate()
	cands.append_array(guards)
	for cv in civs:
		if cv.hackable:
			cands.append(cv)
	var facing := p.aim_ang if p.aiming else p.ang
	for c in cands:
		if not c.dive_ok():
			continue
		var to: Vector2 = c.pos - p.pos
		var d := to.length()
		if d > Player.PLUG_RANGE or d < 0.2:
			continue
		var a := absf(angle_difference(facing, to.angle()))
		if a > deg_to_rad(100.0):
			continue
		if not level.los(p.pos, c.pos):
			continue
		var score := a * 5.0 + d * 0.2
		if score < best_score:
			best_score = score
			best = c
	return best


func disable_group(group: String, seconds: float) -> void:
	for d in devices:
		if d.get("group") == group or group == "all":
			d.disable(seconds)


# ----------------------------------------------------------- objectives ----

func current_objective() -> Dictionary:
	for o in objectives:
		if not o["done"]:
			return o
	return {}


func objective_pos() -> Variant:
	var o := current_objective()
	if o.is_empty() or not o.has("at"):
		return null
	if o.get("kind", "") == "terminal":
		for it in interactables:
			if it is Terminal and it.objective == o["id"]:
				return it.pos
	if o.has("terms"):
		# several terminals in any order: point at the first one still unused
		for tid in o["terms"]:
			for it in interactables:
				if it is Terminal and it.id == tid and not it.used:
					return it.pos
	return level._at(o["at"])


func complete_objective(oid: String) -> void:
	for o in objectives:
		if o["id"] == oid and not o["done"]:
			o["done"] = true
			if not _silent:
				Snd.play("objective", -3.0)
				hud.show_objective(6.0, true)
				_save_checkpoint_soon()
			_fire("obj:" + oid)


var _cp_soon := false


func _save_checkpoint_soon() -> void:
	_cp_soon = true


func _check_objectives() -> void:
	if _cp_soon and phase == Phase.CLEAR or _cp_soon and phase == Phase.TENSE:
		_cp_soon = false
		_save_checkpoint()
	var o := current_objective()
	if o.is_empty():
		return
	match o.get("kind", ""):
		"reach":
			if player.pos.distance_to(level._at(o["at"])) < float(o.get("r", 2.2)):
				complete_objective(o["id"])
		"exit":
			if player.pos.distance_to(level._at(o["at"])) < float(o.get("r", 1.6)):
				o["done"] = true
				_finish()
		"flag":
			if flags.get(o["id"], false):
				complete_objective(o["id"])


func on_terminal(t: Terminal) -> void:
	stats["hacks"] += 1
	if not _used.has(t.id):
		_used.append(t.id)
	for a in t.actions:
		_queue.append(a)
	if t.objective != "":
		complete_objective(t.objective)
	_fire("hack:" + t.id)


func on_pickup(pk: Pickup) -> void:
	_taken.append(pk.id)
	match pk.kind:
		"ammo":
			player.ammo += 4
			hud.toast("AMMUNITION +4")
			Snd.play("pickup", -4.0)
		"gel":
			player.gel += 1
			hud.toast("REPAIR GEL +1")
			Snd.play("pickup", -4.0)
		"shard":
			stats["shards"] += 1
			G.add_shard(pk.id)
			hud.toast("MEMORY SHARD RECOVERED")
			hud.show_shard(pk.id)
			Snd.play("shard", -3.0)
		_:
			hud.toast(pk.label if pk.label != "" else "ITEM ACQUIRED")
			Snd.play("pickup", -4.0)
	for a in pk.actions:
		_queue.append(a)
	if pk.objective != "":
		complete_objective(pk.objective)
	_fire("pickup:" + pk.id)


# ----------------------------------------------------------------- events --

func _fire(trigger: String) -> void:
	if fired.has(trigger):
		return
	fired.append(trigger)
	for ev in data.get("events", []):
		if ev["on"] == trigger:
			for a in ev["do"]:
				_queue.append(a)


func _check_near() -> void:
	for n in _near:
		if not fired.has(n["on"]) and player.pos.distance_to(n["pos"]) < n["r"]:
			_fire(n["on"])


func _run_queue(dt: float) -> void:
	if _queue_wait > 0.0:
		_queue_wait -= dt
		return
	while not _queue.is_empty() and mode != "talk" and mode != "cine":
		var a: Array = _queue.pop_front()
		if _do(a):
			return


## Run one scripted action. Returns true when it blocks the queue.
func _do(a: Array) -> bool:
	match String(a[0]):
		"link":
			if _silent:
				return false
			mode = "talk"
			hud.open_link(a[1], func() -> void: mode = "play")
			return true
		"radio":
			if not _silent:
				hud.radio(a[1])
		"hint":
			if not _silent and G.settings["hints"]:
				hud.hint(a[1])
		"banner":
			if not _silent:
				hud.toast(a[1])
		"unlock":
			level.set_locked(a[1], false)
			if not _silent:
				Snd.play_at("unlock", level.mpos(a[1]), 30.0, -4.0)
		"lock":
			level.set_locked(a[1], true)
		"spawn":
			_spawn_guard(a[1])
		"objective":
			complete_objective(a[1])
		"flag":
			flags[a[1]] = true
			_fire("flag:" + String(a[1]))
		"if":
			# ["if", flag, [actions]] - run the actions when the flag is set
			if flags.get(a[1], false):
				for sub in a[2]:
					_queue.append(sub)
		"checkpoint":
			if not _silent:
				_save_checkpoint()
		"give":
			player.kit[a[1]] = true
			if not _silent:
				hud.toast({"camo": "OPTICAL CAMO ONLINE", "dive": "DIVE JACK ONLINE", "blind": "BLINDSPOT ROUTINE ONLINE", "gun": "SIDEARM ACQUIRED"}.get(a[1], "UPGRADE"))
				Snd.play("objective", -3.0)
		"ammo":
			player.ammo += int(a[1])
		"gel":
			player.gel += int(a[1])
		"off":
			disable_group(a[1], float(a[2]))
			if not _silent:
				Snd.play("cam_off", -6.0)
		"alarm":
			if not _silent:
				raise_alert(player.pos)
		"tense":
			set_tense(float(a[1]) if a.size() > 1 else 25.0)
		"music":
			Snd.music(a[1])
		"sfx":
			if not _silent:
				Snd.play(a[1])
		"shake":
			if not _silent:
				shake(float(a[1]))
		"wait":
			if _silent:
				return false
			_queue_wait = float(a[1])
			return true
		"timer":
			timer = float(a[1])
			timer_label = a[2] if a.size() > 2 else "TIME"
		"timer_stop":
			timer = -1.0
		"warp":
			# lift ride or similar: black out, move, fade back in
			var wp: Vector2 = level._at(a[1])
			player.place(wp, deg_to_rad(float(a[2])) if a.size() > 2 else player.ang)
			player.vel = Vector2.ZERO
			player.aim_ang = player.ang
			_focus = Vector3(wp.x, 0.9, wp.y)
			if not _silent:
				hud.blackout(0.9)
				Snd.play("door", -2.0, 0.6)
		"strobe":
			var p: Vector2 = level._at(a[1])
			var c: Color = Themes.light_color(a[2] if a.size() > 2 else "red")
			_strobes.append({"d": level.add_dyn(Vector3(p.x, 2.6, p.y), c, 9.0), "c": c, "t": randf()})
		"cam":
			if _silent:
				return false
			var p: Vector2 = level._at(a[1])
			_cine = {"pos": p, "time": float(a[2]) if a.size() > 2 else 2.5, "t": 0.0}
			mode = "cine"
			hud.letterbox(true)
			return true
		"choice":
			if _silent:
				return false
			mode = "talk"
			hud.open_choice(a[1], a[2], func(pick: String) -> void:
				_ending = pick
				flags["choice_" + pick] = true
				mode = "play"
				_fire("choice:" + pick)
				_fire("choice"))
			return true
		"finish":
			_finish()
			return true
	return false


func _tick_timer(dt: float) -> void:
	if timer < 0.0:
		return
	timer -= dt
	if timer <= 0.0:
		timer = -1.0
		_fail_reason = "TIME EXPIRED"
		player.hp = 0.0
		player.dead = true
		player.alive = false
		player.model.play("down")
		on_player_dead()


func _tick_strobes(dt: float) -> void:
	for s in _strobes:
		s["t"] += dt
		var k := 0.5 + 0.5 * sin(s["t"] * 6.0)
		var c: Color = s["c"]
		s["d"]["c"] = Color(c.r * k, c.g * k, c.b * k)


# ------------------------------------------------------------ checkpoints --

func _save_checkpoint() -> void:
	if player.dead or mode == "done":
		return
	var done: Array = []
	for o in objectives:
		if o["done"]:
			done.append(o["id"])
	_checkpoint = {
		"pos": player.pos, "ang": player.ang, "fired": fired.duplicate(), "done": done,
		"flags": flags.duplicate(), "taken": _taken.duplicate(), "used": _used.duplicate(),
		"ammo": player.ammo, "gel": player.gel, "hp": maxf(player.hp, 60.0), "kit": player.kit.duplicate(),
		"stats": stats.duplicate(), "time": time, "timer": timer, "timer_label": timer_label,
	}
	hud.toast("CHECKPOINT")


func _apply_checkpoint(cp: Dictionary) -> void:
	_silent = true
	_checkpoint = cp
	player.place(cp["pos"], cp["ang"])
	player.ammo = cp["ammo"]
	player.gel = cp["gel"]
	player.hp = cp["hp"]
	player.kit = cp["kit"].duplicate()
	flags = cp["flags"].duplicate()
	time = cp["time"]
	timer = cp.get("timer", -1.0)
	timer_label = cp.get("timer_label", "")
	var keep: Dictionary = cp["stats"]
	for k in keep:
		stats[k] = keep[k]
	for pk in pickups:
		if cp["taken"].has(pk.id):
			pk.take(true)
	_taken = cp["taken"].duplicate()
	for it in interactables:
		if it is Terminal and cp["used"].has(it.id):
			it.mark_used()
			for a in it.actions:
				_do(a)
	_used = cp["used"].duplicate()
	for o in objectives:
		if cp["done"].has(o["id"]):
			o["done"] = true
	# replay every event that had fired, without its presentation
	for trig in cp["fired"]:
		fired.append(trig)
		for ev in data.get("events", []):
			if ev["on"] == trig:
				for a in ev["do"]:
					_do(a)
	_queue.clear()
	_queue_wait = 0.0
	_silent = false


func on_player_dead() -> void:
	if mode == "dead":
		return
	mode = "dead"
	_mode_t = 0.0
	stats["deaths"] += 1
	Snd.play("death", -2.0)
	Snd.music_state("")
	Snd.stop_music()


func retry() -> void:
	var r := {"deaths": stats["deaths"]}
	if not _checkpoint.is_empty():
		_checkpoint["stats"]["deaths"] = stats["deaths"]
		r["cp"] = _checkpoint
	G.to_stage(id, r)


func restart() -> void:
	G.to_stage(id, {"deaths": stats["deaths"]})


# ----------------------------------------------------------------- finish --

func _finish() -> void:
	if mode == "done":
		return
	mode = "done"
	_mode_t = 0.0
	var par: float = data.get("par", 480.0)
	var score := 10000
	score -= int(stats["alerts"]) * 1500
	score -= int(stats["deaths"]) * 800
	score -= int(maxf(0.0, time - par) * 4.0)
	score -= int(float(stats["damage"]) * 8.0)
	score -= int(stats["shots"]) * 40
	score -= int(stats["bodies"]) * 300
	score -= int(stats["kills"]) * 200
	score -= int(stats["civ_dead"]) * 1500
	if stats["target"] == "alive":
		score += 800
	elif stats["target"] == "dead":
		score -= 1500
	score += int(stats["shards"]) * 250
	var ghost: bool = stats["alerts"] == 0 and stats["takedowns"] == 0 and stats["shot_down"] == 0 and stats["target"] != "dead" and stats["civ_dead"] == 0
	if ghost:
		score += 1500
	elif stats["alerts"] == 0:
		score += 600
	score = clampi(score, 0, 15000)
	var rank := "D"
	if score >= 10500:
		rank = "S"
	elif score >= 9000:
		rank = "A"
	elif score >= 7000:
		rank = "B"
	elif score >= 4500:
		rank = "C"
	if stats["target"] == "dead" and rank in ["S", "A"]:
		rank = "B"   # a dead target is never a clean job
	var res := {
		"stage": id, "time": time, "score": score, "rank": rank, "ghost": ghost, "par": par,
		"ending": _ending, "difficulty": G.difficulty(),
	}
	for k in stats:
		res[k] = stats[k]
	var total := 0
	for pk in data.get("pickups", []):
		if pk.get("kind", "") == "shard":
			total += 1
	res["shards_total"] = total
	res["new_best"] = G.record_result(id, res) if id > 0 else false
	G.last_result = res
	Snd.play("complete", -2.0)
	Snd.stop_music()
	hud.show_clear()
	if id == 0 and not G.debug.has("bot"):
		# VR deck: nothing is scored, straight back to the menu
		var story: bool = G.flow.get("story", false)
		get_tree().create_timer(1.6).timeout.connect(func() -> void:
			if story:
				G.to_hub(1)
			else:
				G.to_title())
		return
	get_tree().create_timer(2.4).timeout.connect(func() -> void: G.to_results())


# ---------------------------------------------------------------- sandbox --
# The VR deck doubles as a bench for the character: look at her from anywhere
# and change how she moves while she is moving.

const SANDBOX_NAMES := ["OFF", "ORBIT", "FREE"]
var sandbox := 0            # 0 normal, 1 orbit camera round her, 2 free camera (she stands still)
var sb_sel := 0             # selected row of the tuning panel
var sb_yaw := 0.0
var sb_pitch := 0.55
var sb_dist := 8.0
var sb_pos := Vector3.ZERO
var sb_rep := 0.0


func _tick_sandbox(dt: float) -> void:
	if G.debug.has("sandbox") and not fired.has("dbg_sb"):
		fired.append("dbg_sb")       # debug: --sandbox=1|2 opens the bench straight away
		sandbox = int(G.debug["sandbox"])
		sb_pos = cam.global_position
		sb_yaw = 0.7
	if Input.is_action_just_pressed("sandbox"):
		sandbox = (sandbox + 1) % 3
		Snd.play("ui_ok", -8.0)
		if sandbox == 1:
			sb_yaw = 0.0
			sb_pitch = 0.55
			sb_dist = 8.0
		elif sandbox == 2:
			sb_pos = cam.global_position
	if sandbox == 0:
		return
	var rows := Player.TUNE.size() + 1
	if Input.is_action_just_pressed("tune_next"):
		sb_sel = posmod(sb_sel + 1, rows)
	if Input.is_action_just_pressed("tune_prev"):
		sb_sel = posmod(sb_sel - 1, rows)
	var d := int(Input.is_action_pressed("tune_inc")) - int(Input.is_action_pressed("tune_dec"))
	var fresh := Input.is_action_just_pressed("tune_inc") or Input.is_action_just_pressed("tune_dec")
	sb_rep = 0.35 if fresh else sb_rep - dt
	if d != 0 and (fresh or sb_rep <= 0.0):
		if not fresh:
			sb_rep = 0.07
		if sb_sel == rows - 1:
			Player.tune_reset()
		else:
			Player.tune(Player.TUNE[sb_sel][0], d)
		Snd.play("ui_move", -12.0)


func _sandbox_camera(dt: float) -> void:
	var rs := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	if G.mouse_active and Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):
		rs += G.mouse_rel * 0.15
	var zoom := Input.get_action_strength("aim") - Input.get_action_strength("fire")
	sb_yaw -= rs.x * 2.4 * dt
	sb_pitch = clampf(sb_pitch + rs.y * 1.8 * dt, -0.1 if sandbox == 2 else 0.04, 1.5)
	if sandbox == 1:
		sb_dist = clampf(sb_dist + zoom * 9.0 * dt, 1.6, 30.0)
		var c := Vector3(player.pos.x, 1.0, player.pos.y)
		cam.position = c + Vector3(sin(sb_yaw) * cos(sb_pitch), sin(sb_pitch), cos(sb_yaw) * cos(sb_pitch)) * sb_dist
		cam.look_at(c)
	else:
		var ls := Input.get_vector("move_left", "move_right", "move_up", "move_down")
		var fwd := Vector3(-sin(sb_yaw), 0, -cos(sb_yaw))
		var right := Vector3(cos(sb_yaw), 0, -sin(sb_yaw))
		sb_pos += (right * ls.x - fwd * ls.y) * 9.0 * dt + Vector3.UP * -zoom * 6.0 * dt
		sb_pos.y = clampf(sb_pos.y, 0.4, 40.0)
		cam.position = sb_pos
		cam.rotation = Vector3(-sb_pitch, sb_yaw, 0)
	cam.near = 0.2
	_cam_tilted = true


# ----------------------------------------------------------------- camera --

func _update_camera(dt: float, snap := false) -> void:
	var want := Vector3(player.pos.x, 0.9, player.pos.y)
	if mode == "cine":
		var p: Vector2 = _cine["pos"]
		want = Vector3(p.x, 0.9, p.y)
	elif mode == "play":
		var lead := player.vel * 0.3
		var peek := Vector2.ZERO
		var rs := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
		if rs.length() > 0.3:
			peek = rs * 5.0
		elif G.mouse_active and not G.pad:
			var m := (G.mouse_pos - Vector2(G.SCREEN) * 0.5) / Vector2(G.SCREEN)
			m = m.clampf(-0.5, 0.5)
			peek = Vector2(m.x * 8.0, m.y * 7.0) * (1.25 if player.aiming else 0.4)   # the closer camera leans further toward the aim
		want += Vector3(lead.x + peek.x, 0, lead.y + peek.y)
		if data.has("cam_x") and tp_k < 0.01:
			# keep the edge of the world out of frame on open-street maps
			want.x = clampf(want.x, data["cam_x"][0], data["cam_x"][1])
	var rate := 5.5
	if mode == "intro":
		rate = 1.5
	elif mode == "cine":
		rate = 2.2
	if snap:
		_focus = want if mode != "intro" else _focus
	else:
		_focus = _focus.lerp(want, 1.0 - exp(-dt * rate))
	var off := Vector3(0, sin(cam_pitch()) * CAM_DIST, cos(cam_pitch()) * CAM_DIST) * float(G.debug.get("zoom", 1.0)) / float(G.ZOOMS[clampi(int(G.settings.get("zoom", 2)), 0, G.ZOOMS.size() - 1)])
	var sh := Vector3.ZERO
	if _shake > 0.0:
		_shake = maxf(_shake - dt * 1.6, 0.0)
		sh = Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake * 0.45
	cam.position = _focus + off + sh
	# ---- over-the-shoulder aiming: swing down behind her and look along the gun
	tp_k = move_toward(tp_k, 1.0 if (mode == "play" and player.tp_aim) else 0.0, dt * 4.5)
	if tp_k > 0.001:
		var e := tp_k * tp_k * (3.0 - 2.0 * tp_k)
		var f2 := Vector2(cos(player.aim_ang), sin(player.aim_ang))
		var r2 := Vector2(-f2.y, f2.x)
		var back := minf(2.7, level.ray(player.pos, -f2, 3.0, Level.R_VISION) - 0.35)
		var side := minf(0.55, level.ray(player.pos, r2, 1.0, Level.R_VISION) - 0.3)
		var eye_h := 1.45 if player.crouched else 2.0
		var p2 := player.pos - f2 * maxf(back, 0.2) + r2 * maxf(side, 0.0)
		var tp_pos := Vector3(p2.x, eye_h, p2.y) + sh * 0.3
		var ahead := player.pos + f2 * 9.0 + r2 * 0.35
		var tp_look := Vector3(ahead.x, 1.15 if not player.crouched else 0.8, ahead.y)
		var top_pos := cam.position
		cam.position = top_pos.lerp(tp_pos, e)
		cam.look_at(_focus.lerp(tp_look, e), Vector3.UP)
		cam.fov = lerpf(CAM_FOV, 64.0, e)
		cam.near = lerpf(1.0, 0.15, e)
		_cam_tilted = true
	elif _cam_tilted:
		_cam_tilted = false
		cam.rotation = Vector3(-cam_pitch(), 0, 0)
		cam.fov = CAM_FOV
		cam.near = 1.0
	if sandbox == 0 and tp_k <= 0.001:
		cam.rotation = Vector3(-cam_pitch(), 0, 0)
	elif sandbox > 0:
		_sandbox_camera(dt)
	level.focus = _focus
