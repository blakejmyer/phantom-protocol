extends Node
## The van between missions. Moth names the next target, the player picks a
## suit and deploys. Some nights the van is followed, and then it is a running
## fight: steer through traffic and shoot from the roof hatch until the
## pursuit breaks off.

const W := 480.0
const H := 270.0
const AMBUSH_BEFORE := [3, 5, 7]     # story stages that open with a pursuit

var id := 1
var drill := false
var _ride: VanRide = null     # the street-level set, only while a pursuit runs
var _city: CityFlyover = null
var _c: Control
var _menu: MenuList
var _state := "menu"       # menu | warn | fight | clear | down
var _t := 0.0
var _st := 0.0
var _data := {}
var _line := ""

# ---- pursuit
var hull := 100.0
var _wave := 0
var _waves: Array = []
var _foes: Array = []
var _spawn_wait := 0.0
var _aim := Vector2(240, 120)
var _fire_cd := 0.0
var _mag := 14
var _reload := 0.0
var _steer := 0.0
var _hit_cd := 0.0
var _hurt := 0.0
var _kills := 0
var _fx: Array = []         # short-lived tracer / flash nodes: [node, ttl]
var _glow_mats := {}
var _last_mouse := Vector2.ZERO


func setup(stage_id: Variant, as_drill: Variant = false) -> void:
	if stage_id is String:
		# debug: --scene=hub --arg=ambush
		id = 0
		drill = true
		return
	id = int(stage_id)
	drill = as_drill is bool and as_drill


func _ready() -> void:
	_data = Stages.get_data(maxi(id, 1)) if not drill else {}
	_city = CityFlyover.new()
	add_child(_city)
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)
	_c = Control.new()
	_c.size = Vector2(W, H)
	_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_c)
	_c.draw.connect(_draw)
	Snd.stop_ambience()
	Snd.ambience("city", 0.45)
	Snd.ambience("train", 0.18)
	Snd.music("briefing", "", "")
	var tg: Dictionary = _data.get("target", {})
	if id >= G.STAGE_COUNT:
		_line = "No face this time. The last mark is KAGAMI itself, under the bay."
	else:
		_line = "Got a name. %s. %s. Say the word and I'll put you at the door." % [tg.get("name", "Unknown"), tg.get("role", "")]
	_build_menu()
	var skip := G.debug.has("bot") or G.debug.has("campaign")
	var due: bool = drill or (G.flow.get("story", true) and AMBUSH_BEFORE.has(id) and not G.ambushed.has(id))
	if G.debug.has("arg") and String(G.debug["arg"]) == "ambush":
		due = true
		drill = true
	if due and not skip:
		G.ambushed[id] = true
		_begin_pursuit()


func _exit_tree() -> void:
	Snd.stop_ambience()


func _build_menu() -> void:
	_menu = MenuList.new()
	_menu.add("DEPLOY", func() -> void: G.to_briefing(id))
	_menu.add("SUIT", Callable(), func() -> String: return String(Player.SUITS[G.suit]["name"]), func(d: int) -> void:
		G.suit = posmod(G.suit + d, Player.SUITS.size())
		Snd.play("cloth", -5.0, 1.3))
	_menu.add("PURSUIT DRILL", func() -> void:
		drill = true
		_begin_pursuit())
	_menu.add("BACK TO TITLE", func() -> void: G.to_title())


# ----------------------------------------------------------------- pursuit --

func _begin_pursuit() -> void:
	if _ride == null:
		# cut from the skyline down to the street
		_city.queue_free()
		_city = null
		_ride = VanRide.new()
		add_child(_ride)
		move_child(_ride, 0)
	_state = "warn"
	_st = 0.0
	hull = 100.0
	_wave = 0
	_kills = 0
	_mag = 14
	for f in _foes:
		f["node"].queue_free()
	_foes.clear()
	var d := G.difficulty()
	_waves = [["bike", "bike"], ["car", "bike", "drone"], ["car", "bike", "bike", "drone"]]
	if d >= 1 and id >= 5:
		_waves.append(["car", "car", "drone", "drone"])
	Snd.play("alert", -4.0)
	Snd.music("alert", "", "")
	_ride.set_view("chase")
	_ride.speed = 19.0
	_aim = Vector2(240, 110)


func _end_pursuit(won: bool) -> void:
	_state = "clear" if won else "down"
	_st = 0.0
	if won:
		Snd.play("complete", -6.0)
	else:
		Snd.play("boom", -2.0)
		_ride.shake = 1.0


func _back_to_menu() -> void:
	for f in _foes:
		f["node"].queue_free()
	_foes.clear()
	Snd.music("briefing", "", "")
	if drill and id == 0:
		G.to_title()
		return
	_ride.queue_free()
	_ride = null
	_city = CityFlyover.new()
	add_child(_city)
	move_child(_city, 0)
	drill = false
	_state = "menu"


func _spawn(kind: String, n: int) -> void:
	var node := Node3D.new()
	_ride.add_child(node)
	var w := Tex.uv("white")
	var mb := MeshBuf.new()
	var dark := Color(0.06, 0.07, 0.08)
	var hp := 2
	match kind:
		"bike":
			mb.cube(Vector3(0, 0.55, 0), Vector3(0.20, 0.22, 0.85), Color(0.16, 0.17, 0.19), w)
			mb.cube(Vector3(0, 0.82, -0.55), Vector3(0.28, 0.14, 0.20), Color(0.30, 0.10, 0.09), w)
			for z in [-0.82, 0.82]:
				mb.cube(Vector3(0, 0.32, z), Vector3(0.09, 0.32, 0.32), dark, w)
			mb.cube(Vector3(0, 1.0, -0.78), Vector3(0.34, 0.03, 0.03), dark, w)
			var rider := Humanoid.make("ministry", VanRide.mat(Vector3(1.12, 1.10, 1.05)))
			rider.position = Vector3(0, 0.25, 0.1)
			rider.rotation.y = PI * 0.5
			rider.crouch = 1.0
			rider.aim = 1.0
			node.add_child(rider)
			node.set_meta("rider", rider)
			hp = 2
		"car":
			mb.cube(Vector3(0, 0.55, 0), Vector3(0.92, 0.28, 2.15), Color(0.09, 0.10, 0.12), w, Color(0.13, 0.14, 0.16))
			mb.cube(Vector3(0, 1.05, 0.2), Vector3(0.80, 0.24, 1.05), Color(0.07, 0.08, 0.09), w, Color(0.11, 0.12, 0.13))
			mb.cube(Vector3(0, 1.05, -0.87), Vector3(0.74, 0.20, 0.02), Color(0.10, 0.20, 0.24), w)
			for sx in [-0.9, 0.9]:
				for sz in [-1.35, 1.35]:
					mb.cube(Vector3(sx, 0.32, sz), Vector3(0.12, 0.32, 0.32), dark, w)
			for sx in [-0.6, 0.6]:
				mb.cube(Vector3(sx, 0.62, -2.16), Vector3(0.18, 0.06, 0.012), Color(1.0, 0.95, 0.8), w)
			mb.cube(Vector3(0, 1.34, 0.2), Vector3(0.36, 0.05, 0.12), Color(0.9, 0.2, 0.15), w)
			var gunner := Humanoid.make("heavy", VanRide.mat(Vector3(1.12, 1.10, 1.05)))
			gunner.position = Vector3(0.0, 0.55, 0.75)
			gunner.rotation.y = PI * 0.5
			gunner.aim = 1.0
			node.add_child(gunner)
			node.set_meta("rider", gunner)
			hp = 6
		"drone":
			mb.cube(Vector3.ZERO, Vector3(0.36, 0.14, 0.36), Color(0.14, 0.15, 0.17), w, Color(0.2, 0.21, 0.23))
			for sx in [-0.5, 0.5]:
				for sz in [-0.5, 0.5]:
					mb.cube(Vector3(sx, 0.08, sz), Vector3(0.24, 0.015, 0.24), Color(0.3, 0.32, 0.33), w)
			mb.cube(Vector3(0, -0.2, -0.1), Vector3(0.08, 0.08, 0.26), dark, w)
			hp = 2
	node.add_child(mb.instance(VanRide.mat(Vector3(1.12, 1.10, 1.05))))
	var eye := MeshBuf.new()
	eye.cube(Vector3(0, 1.36 if kind == "car" else (0.0 if kind == "drone" else 0.84), -0.4 if kind == "drone" else 0.2), Vector3(0.1, 0.04, 0.1), Color.WHITE, w)
	node.add_child(eye.solid().instance(Fx.emit_mat(Color(1.0, 0.25, 0.2), 0.8)))
	var side := -1.0 if n % 2 == 0 else 1.0
	var slot := Vector3(side * randf_range(3.6, 5.6), 0.0, randf_range(-6.0, 1.5))
	if kind == "drone":
		slot = Vector3(side * randf_range(2.0, 5.0), randf_range(4.2, 5.8), randf_range(-12.0, -6.0))
	var f := {"node": node, "kind": kind, "hp": hp, "pos": Vector3(slot.x, slot.y, 16.0 + n * 5.0), "slot": slot,
		"fire": randf_range(2.0, 3.5), "lock": 0.0, "dead": 0.0, "flash": 0.0, "wob": randf() * 6.0, "shift": randf_range(3.0, 6.0)}
	if kind == "drone":
		f["pos"] = Vector3(slot.x, 14.0, -40.0)
	node.position = f["pos"]
	_foes.append(f)


func _tick_fight(dt: float) -> void:
	# ---- steering
	var want := Input.get_axis("move_left", "move_right")
	_steer = move_toward(_steer, want, dt * 5.0)
	_ride.van_x = clampf(_ride.van_x + _steer * 8.5 * dt, -6.0, 6.0)
	# ---- reticle
	var aiming := Input.is_action_pressed("aim")
	var rs := Input.get_vector("aim_left", "aim_right", "aim_up", "aim_down")
	if rs.length() > 0.15:
		_aim += rs * (150.0 if aiming else 280.0) * dt
	elif G.mouse_active and G.mouse_pos.distance_to(_last_mouse) > 0.2:
		_aim = G.mouse_pos
	_last_mouse = G.mouse_pos
	_aim = _aim.clamp(Vector2(8, 8), Vector2(W - 8, H - 30))
	if G.debug.has("autofire"):
		var best: Dictionary = {}
		for f in _foes:
			if f["dead"] <= 0.0 and not _ride.cam.is_position_behind(f["node"].position):
				best = f
				break
		if not best.is_empty():
			_aim = _ride.cam.unproject_position(best["node"].position + Vector3(0, 0.8, 0)) / _scale()
	_ride.set_view("aim" if aiming else "chase")
	var ray_o := _ride.cam.project_ray_origin(_aim * _scale())
	var ray_n := _ride.cam.project_ray_normal(_aim * _scale())
	var far := ray_o + ray_n * 40.0
	var from := _ride.van.position + Vector3(0, 2.9, 0.55)
	var dir := (far - from)
	dir.y = 0.0
	if dir.length() > 0.1 and not aiming:
		_ride.aim_dir = dir.normalized()
	# ---- shooting
	_fire_cd -= dt
	if _reload > 0.0:
		_reload -= dt
		if _reload <= 0.0:
			_mag = 14
	var pull := Input.is_action_pressed("fire") or G.debug.has("autofire")
	if pull and _fire_cd <= 0.0 and _reload <= 0.0:
		_fire_cd = 0.17
		_mag -= 1
		if _mag <= 0:
			_reload = 1.1
			Snd.play("empty", -6.0)
		_shoot(from, far, aiming)
	# ---- pursuers
	var alive := 0
	for f in _foes:
		_tick_foe(f, dt)
		if f["dead"] <= 0.0:
			alive += 1
	_foes = _foes.filter(func(f: Dictionary) -> bool: return f["dead"] < 1.6)
	if alive == 0:
		_spawn_wait -= dt
		if _spawn_wait <= 0.0:
			if _wave >= _waves.size():
				if _foes.is_empty():
					_end_pursuit(true)
			else:
				var kinds: Array = _waves[_wave]
				for i in kinds.size():
					_spawn(kinds[i], i)
				_wave += 1
				_spawn_wait = 1.6
	# ---- civilian traffic is in the way
	_hit_cd -= dt
	for car in _ride.traffic:
		if absf(car["x"] - _ride.van_x) < 1.9 and absf(car["z"]) < 4.4 and _hit_cd <= 0.0:
			_hit_cd = 0.8
			_damage(4.0)
			car["x"] += signf(car["x"] - _ride.van_x + 0.01) * 1.6
			_ride.van_x -= signf(car["x"] - _ride.van_x) * 0.5
			Snd.play("break", -4.0, 0.8)
			_ride.shake = maxf(_ride.shake, 0.6)
	_hurt = maxf(_hurt - dt * 2.0, 0.0)
	if hull <= 0.0:
		_end_pursuit(false)


func _scale() -> float:
	return float(_ride.get_viewport().get_visible_rect().size.x) / W


func _shoot(from: Vector3, far: Vector3, aimed: bool) -> void:
	Snd.play("shot", -6.0, randf_range(0.96, 1.05))
	G.rumble(0.2, 0.4, 0.08)
	var hit: Dictionary = {}
	var best := (20.0 if aimed else 15.0) * _scale()
	for f in _foes:
		if f["dead"] > 0.0:
			continue
		var c: Vector3 = f["node"].position + Vector3(0, 0.0 if f["kind"] == "drone" else 0.8, 0)
		if _ride.cam.is_position_behind(c):
			continue
		var sp := _ride.cam.unproject_position(c)
		# nearer targets are bigger on screen
		var dist := _ride.cam.position.distance_to(c)
		var rad := best * clampf(14.0 / dist, 0.7, 2.4)
		var d := sp.distance_to(_aim * _scale())
		if d < rad:
			hit = f
			far = c
			break
	_tracer(from, far)
	if hit.is_empty():
		return
	hit["hp"] -= 2 if aimed else 1
	hit["flash"] = 1.0
	Snd.play("hit", -6.0, randf_range(0.9, 1.1))
	if hit["hp"] <= 0:
		hit["dead"] = 0.001
		_kills += 1
		Snd.play("boom", -8.0, 1.2)
		_ride.shake = maxf(_ride.shake, 0.35)


func _tracer(a: Vector3, b: Vector3) -> void:
	var mb := MeshBuf.new()
	var len := a.distance_to(b)
	mb.cube(Vector3(0, 0, -len * 0.5), Vector3(0.03, 0.03, len * 0.5), Color.WHITE, Tex.uv("white"))
	var mi := mb.solid().instance(Fx.emit_mat(Color(1.0, 0.85, 0.5)))
	_ride.add_child(mi)
	mi.position = a
	mi.look_at(b, Vector3.UP if absf((b - a).normalized().y) < 0.98 else Vector3.RIGHT)
	_fx.append([mi, 0.06])


func _tick_foe(f: Dictionary, dt: float) -> void:
	var node: Node3D = f["node"]
	var pos: Vector3 = f["pos"]
	if f["dead"] > 0.0:
		# wreck: drop back, spin, sink out of sight
		f["dead"] += dt
		pos.z += 16.0 * dt
		pos.y = maxf(pos.y - 6.0 * dt, 0.0) if f["kind"] == "drone" else pos.y
		node.rotation.y += dt * 5.0
		node.rotation.z += dt * 2.0
		f["pos"] = pos
		node.position = pos
		return
	f["wob"] += dt
	f["shift"] -= dt
	if f["shift"] <= 0.0:
		# change station now and then so they are never a fixed target
		f["shift"] = randf_range(3.0, 6.0)
		var s: Vector3 = f["slot"]
		if f["kind"] == "drone":
			f["slot"] = Vector3(randf_range(-5.0, 5.0), randf_range(4.0, 6.0), randf_range(-13.0, -6.0))
		else:
			f["slot"] = Vector3(signf(s.x) * randf_range(3.4, 5.8) * (-1.0 if randf() < 0.3 else 1.0), 0.0, randf_range(-7.0, 2.0))
	var slot: Vector3 = f["slot"]
	var goal := slot + Vector3(sin(f["wob"] * 1.3) * 0.5, 0.0, sin(f["wob"] * 0.8) * 0.8)
	if f["kind"] != "drone":
		# keep out from under the van's wheels unless they mean to ram
		goal.x = signf(goal.x - _ride.van_x) * maxf(absf(goal.x - _ride.van_x), 2.9) + _ride.van_x
		goal.x = clampf(goal.x, -6.6, 6.6)
	var k := 1.0 - exp(-dt * (1.4 if f["kind"] != "drone" else 2.0))
	var before := pos
	pos = pos.lerp(goal, k)
	f["pos"] = pos
	node.position = pos + Vector3(0, sin(f["wob"] * 3.0) * 0.12 if f["kind"] == "drone" else 0.0, 0)
	node.rotation.y = clampf(-(pos.x - before.x) / maxf(dt, 0.001) * 0.03, -0.3, 0.3)
	node.rotation.z = clampf(-(pos.x - before.x) / maxf(dt, 0.001) * 0.05, -0.35, 0.35) if f["kind"] == "bike" else 0.0
	if node.has_meta("rider"):
		var rider: Humanoid = node.get_meta("rider")
		var to_van := _ride.van.position - pos
		rider.rotation.y = atan2(-to_van.z, to_van.x) - node.rotation.y
		rider.animate(dt)
	f["flash"] = maxf(f["flash"] - dt * 6.0, 0.0)
	# side-swipe: the van is heavier than anything chasing it
	if f["kind"] != "drone" and absf(pos.x - _ride.van_x) < 2.2 and absf(pos.z) < 3.6 and _hit_cd <= 0.0:
		_hit_cd = 0.7
		f["hp"] -= 2
		f["flash"] = 1.0
		f["pos"].x += signf(pos.x - _ride.van_x) * 1.6
		_damage(3.0)
		Snd.play("break", -5.0, 0.7)
		_ride.shake = maxf(_ride.shake, 0.6)
		if f["hp"] <= 0:
			f["dead"] = 0.001
			_kills += 1
			Snd.play("boom", -8.0, 1.2)
		return
	# gunfire: a visible lock first, then the burst
	if pos.z > 9.0 or pos.z < -30.0:
		return
	f["fire"] -= dt
	if f["fire"] <= 0.0 and f["lock"] <= 0.0:
		f["lock"] = 0.75
		Snd.play("turret_lock", -10.0, 1.2)
	if f["lock"] > 0.0:
		f["lock"] -= dt
		if f["lock"] <= 0.0:
			f["fire"] = randf_range(2.4, 4.2) * [1.25, 1.0, 0.8][G.difficulty()]
			var muzzle := pos + Vector3(0, 1.2 if f["kind"] != "drone" else -0.2, 0)
			_tracer(muzzle, _ride.van.position + Vector3(randf_range(-0.6, 0.6), 1.4, randf_range(-1.5, 1.5)))
			Snd.play("shot_guard", -7.0, randf_range(0.95, 1.05))
			var dmg: float = {"bike": 5.0, "car": 8.0, "drone": 4.0}[f["kind"]]
			if absf(_steer) > 0.6:
				dmg *= 0.4      # a swerving van is a poor target
			_damage(dmg * [0.75, 1.0, 1.25][G.difficulty()])


func _damage(d: float) -> void:
	if G.debug.has("god"):
		return
	hull = maxf(hull - d, 0.0)
	_hurt = 1.0
	_ride.shake = maxf(_ride.shake, 0.3)
	G.rumble(0.5, 0.6, 0.15)


# ------------------------------------------------------------------- frame --

func _process(delta: float) -> void:
	_t += delta
	_st += delta
	for e in _fx:
		e[1] -= delta
		if e[1] <= 0.0:
			e[0].queue_free()
	_fx = _fx.filter(func(e: Array) -> bool: return e[1] > 0.0)
	_c.queue_redraw()
	if G.main.is_fading():
		return
	match _state:
		"menu":
			_menu.update(delta)
		"warn":
			if _st > 2.2:
				_state = "fight"
				_spawn_wait = 0.2
		"fight":
			_tick_fight(delta)
		"clear":
			for f in _foes:
				_tick_foe(f, delta)
			if _st > 2.6:
				_back_to_menu()
		"down":
			_ride.speed = move_toward(_ride.speed, 0.0, delta * 9.0)
			if _st > 2.8:
				_ride.speed = 19.0
				_begin_pursuit()


func _draw() -> void:
	match _state:
		"menu":
			_draw_menu()
		"warn":
			_c.draw_rect(Rect2(0, 96, W, 44), Color(0.25, 0.02, 0.02, 0.75))
			if fmod(_st, 0.5) < 0.34:
				G.draw_text(_c, Vector2(240, 100), "CONTACT REAR", G.C_RED, 1, 32)
			G.draw_text(_c, Vector2(240, 146), "MOTH: We're being followed. Get up top and keep them off us.", G.C_TEXT, 1)
		"fight", "clear", "down":
			_draw_fight()


func _draw_menu() -> void:
	_c.draw_rect(Rect2(0, 0, W, 24), Color(0, 0, 0, 0.6))
	_c.draw_rect(Rect2(0, H - 24, W, 24), Color(0, 0, 0, 0.6))
	G.draw_text(_c, Vector2(10, 4), "OFFICE SEVEN - MOBILE UNIT", G.C_DIM)
	G.draw_text(_c, Vector2(W - 10, 4), "TOKYO  2041", G.C_DIM, 2)
	# target card
	var tg: Dictionary = _data.get("target", {})
	var r := Rect2(254, 28, 214, 128)
	G.draw_panel(_c, r, G.C_PANEL, G.C_AMBER, 0.9)
	if fmod(_t, 1.2) < 0.9:
		G.draw_text(_c, r.position + Vector2(10, 4), "TARGET IDENTIFIED", G.C_AMBER)
	_c.draw_rect(Rect2(r.position + Vector2(10, 22), Vector2(r.size.x - 20, 1)), G.C_LINE)
	G.draw_text(_c, r.position + Vector2(10, 25), String(tg.get("name", "UNKNOWN")).to_upper(), G.C_TEXT)
	var lines := G.wrap(String(tg.get("role", "")), r.size.x - 20)
	for i in mini(lines.size(), 3):
		G.draw_text(_c, r.position + Vector2(10, 42 + i * 15), lines[i], G.C_DIM)
	G.draw_text(_c, r.position + Vector2(10, 92), "OP %d  %s" % [id, String(Stages.TITLES[id])], G.C_TEAL)
	var place := G.wrap(String(_data.get("place", "")), r.size.x - 20)
	if not place.is_empty():
		G.draw_text(_c, r.position + Vector2(10, 108), place[0], G.C_DIM)
	# rules of the job
	G.draw_panel(_c, Rect2(254, 159, 214, 18), G.C_PANEL, G.C_LINE, 0.85)
	G.draw_text(_c, Vector2(262, 160), "ALIVE +800", G.C_TEAL)
	G.draw_text(_c, Vector2(460, 160), "DEAD -1500", G.C_RED, 2)
	G.draw_panel(_c, Rect2(254, 180, 214, 66), G.C_PANEL, G.C_LINE, 0.9)
	_menu.draw(_c, Vector2(270, 181), 186, 16)
	# Moth on the internal channel
	var shown := _line.substr(0, int(_t * 38.0))
	var wl := G.wrap("MOTH: " + shown, 236.0)
	G.draw_panel(_c, Rect2(8, H - 24 - 8 - wl.size() * 14.0 - 6, 242, wl.size() * 14.0 + 8), G.C_PANEL, G.C_LINE, 0.85)
	for i in wl.size():
		G.draw_text(_c, Vector2(14, H - 24 - 8 - wl.size() * 14.0 - 4 + i * 14.0), wl[i], Color("9bd08a") if i == 0 else G.C_TEXT)
	G.draw_text(_c, Vector2(8, H - 20), "%s SELECT   %s %s SUIT" % [G.glyph("menu_ok"), "A" if not G.pad else "D-L", "D" if not G.pad else "D-R"], G.C_DIM)


func _draw_fight() -> void:
	if _hurt > 0.0:
		_c.draw_rect(Rect2(0, 0, W, H), Color(0.8, 0.1, 0.05, 0.18 * _hurt))
	_c.draw_rect(Rect2(0, 0, W, 26), Color(0, 0, 0, 0.5))
	_c.draw_rect(Rect2(0, H - 24, W, 24), Color(0, 0, 0, 0.5))
	# hull
	G.draw_text(_c, Vector2(12, 4), "VAN", G.C_TEXT)
	_c.draw_rect(Rect2(44, 12, 122, 8), Color(0, 0, 0, 0.6))
	var hc := G.C_TEAL if hull > 35.0 else G.C_RED
	_c.draw_rect(Rect2(45, 13, 120.0 * hull / 100.0, 6), hc)
	G.draw_text(_c, Vector2(W - 12, 4), "WAVE %d / %d" % [mini(_wave, _waves.size()), _waves.size()], G.C_TEXT, 2)
	# magazine
	for i in 14:
		_c.draw_rect(Rect2(W - 70 + i * 4, H - 40, 2, 7), G.C_AMBER if i < _mag and _reload <= 0.0 else Color(G.C_DIM, 0.4))
	if _reload > 0.0:
		G.draw_text(_c, Vector2(W - 12, H - 58), "RELOAD", G.C_AMBER, 2)
	# lock-on warnings and the reticle
	var sc := _scale()
	for f in _foes:
		if f["dead"] > 0.0 or _ride.cam.is_position_behind(f["node"].position):
			continue
		var sp: Vector2 = _ride.cam.unproject_position(f["node"].position + Vector3(0, 0.8, 0)) / sc
		if f["lock"] > 0.0 and fmod(_t, 0.16) < 0.1:
			_c.draw_rect(Rect2(sp - Vector2(9, 9), Vector2(18, 18)), G.C_RED, false, 1.0)
		elif f["flash"] > 0.0:
			_c.draw_rect(Rect2(sp - Vector2(6, 6), Vector2(12, 12)), Color(1, 1, 1, f["flash"]), false, 1.0)
	if _state == "fight":
		var a := _aim.round()
		var col := G.C_TEXT if _reload <= 0.0 else G.C_DIM
		var g := 4.0 if Input.is_action_pressed("aim") else 7.0
		for d in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			_c.draw_line(a + d * g, a + d * (g + 5.0), col, 1.0)
		_c.draw_rect(Rect2(a, Vector2(1, 1)), G.C_AMBER)
		G.draw_text(_c, Vector2(8, H - 20), "%s STEER   %s AIM   %s FIRE   %s STEADY AIM" % [G.glyph("move"), "MOUSE" if not G.pad else "R-STICK", G.glyph("fire"), G.glyph("aim")], G.C_DIM)
	elif _state == "clear":
		_c.draw_rect(Rect2(0, 100, W, 40), Color(0, 0, 0, 0.6))
		G.draw_text(_c, Vector2(240, 104), "PURSUIT BROKEN", G.C_TEAL, 1, 32)
	elif _state == "down":
		_c.draw_rect(Rect2(0, 100, W, 40), Color(0.2, 0, 0, 0.7))
		G.draw_text(_c, Vector2(240, 104), "VAN DISABLED", G.C_RED, 1, 32)
		G.draw_text(_c, Vector2(240, 146), "Running it again", G.C_DIM, 1)
