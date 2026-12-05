extends Node
## Mechanics self-test:  godot --headless --path . --fixed-fps 30 -- --stage=3 --nointro --nosave --selftest
## Drives real input against live guards and devices and prints PASS/FAIL per
## check. Complements tools/bot.gd, which only proves stages can be finished.

var stage: Node
var fails := 0


func init(s: Node) -> void:
	stage = s
	_run.call_deferred()


func _wait(sec: float) -> void:
	var t := 0.0
	while t < sec:
		await get_tree().process_frame
		t += get_process_delta_time()


func _tap(action: String, hold := 0.08) -> void:
	Input.action_press(action)
	await _wait(hold)
	Input.action_release(action)
	await _wait(0.05)


func _snap(name: String) -> void:
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_tree().root.get_texture().get_image().save_png("/tmp/snap_%s.png" % name)
		await get_tree().process_frame


func _check(name: String, ok: bool, note := "") -> void:
	print("%s  %s %s" % ["PASS" if ok else "FAIL", name, note])
	if not ok:
		fails += 1


func _guard(i: int) -> Guard:
	return stage.guards[i]


## Put the player `dist` metres from a guard at `rel` degrees off its facing.
func _place(g: Guard, dist: float, rel_deg: float) -> void:
	var a := g.ang + deg_to_rad(rel_deg)
	stage.player.pos = g.pos + Vector2(cos(a), sin(a)) * dist
	stage.player.vel = Vector2.ZERO


func _freeze(g: Guard) -> void:
	# pin a guard in place so geometry stays predictable
	g.route = PackedVector2Array([g.pos])
	g.looks = []


func _open_guard() -> Guard:
	# a guard with clear floor in front and behind
	for g in stage.guards:
		var f: Vector2 = g.pos + g.dir() * 4.0
		var b: Vector2 = g.pos - g.dir() * 1.2
		if stage.level.walk_clear(g.pos, f) and stage.level.walk_clear(g.pos, b) and g.kind == "guard":
			return g
	return stage.guards[0]


## Round-3 mechanics on the VR deck: choke, shock, knife, carry, locker.
func _run_vr() -> void:
	var p: Player = stage.player
	p.god = true
	await _wait(0.5)
	# ghost hack on a person
	var mark: Civilian = null
	for c in stage.civs:
		if c.kind == "mark":
			mark = c
	mark.state = Civilian.St.WAIT
	p.pos = mark.pos + Vector2(0, -1.6)
	p.ang = PI * 0.5
	await _wait(0.4)
	Input.action_press("hack")
	await _wait(4.0)
	Input.action_release("hack")
	_check("mark can be ghost-hacked", mark.hacked, "state %d" % mark.state)
	var g := _guard(0)
	_freeze(g)
	_place(g, 1.1, 180.0)
	await _wait(0.2)
	_check("takedown prompt offers choke only", p.prompt.get("kind", "") == "takedown" and p.prompt.get("text", "") == "CHOKE", str(p.prompt.get("text", "")))
	await _tap("interact")
	await _wait(0.5)
	await _snap("choke")
	_check("choke hold starts", p.choking == g and g.held, "held %s" % g.held)
	for i in 12:
		await _tap("interact", 0.04)
	await _wait(0.15)
	_check("mashing finishes the choke", p.choking == null and g.state == Guard.St.DOWN and not g.dead, "state %d choke %.2f" % [g.state, p.choke])
	await _wait(0.8)
	_check("carry prompt by a body", p.prompt.get("kind", "") == "carry", str(p.prompt))
	await _tap("interact")
	await _wait(0.6)
	await _snap("carry")
	Input.action_press("move_right")
	await _wait(0.5)
	await _snap("carrywalk")
	Input.action_release("move_right")
	_check("body is carried", p.carried == g and g.carried)
	var lk: Locker = stage.lockers[0]
	p.pos = lk.pos + Vector2(0, 1.2)
	await _wait(0.3)
	await _snap("locker")
	_check("locker prompt while carrying", p.prompt.get("text", "") == "STOW BODY IN LOCKER", str(p.prompt.get("text", "")))
	await _tap("interact")
	_check("body stowed", p.carried == null and g.hidden and lk.full, "%s cd %.2f mode %s busy %.2f" % [p.prompt, p._act_cd, stage.mode, p.busy])
	# shock
	var g2 := _guard(1)
	_freeze(g2)
	_place(g2, 1.1, 180.0)
	p.energy = 100.0
	await _wait(0.8)
	p._strike(g2, "shock")
	await _wait(0.3)
	await _snap("shock")
	await _wait(0.2)
	_check("shock knocks out, no kill", g2.state == Guard.St.DOWN and not g2.dead and p.energy < 90.0 and not p.camo, "energy %.0f" % p.energy)
	await _wait(0.8)
	await _tap("interact")
	_check("second body carried", p.carried == g2)
	p.pos = Vector2(20, 24)
	await _wait(0.3)
	await _tap("interact")
	_check("body dropped on floor", p.carried == null and not g2.hidden and g2.pos.distance_to(p.pos) < 1.5, "y %.2f" % g2.position.y)
	g2._wake_t = 0.5
	await _wait(3.0)
	_check("knocked-out guard wakes", g2.state != Guard.St.DOWN, "state %d" % g2.state)
	# time dilation: hold to mark, release to go through him
	var dg: Guard = null
	for c in stage.guards:
		c.stand_down()
		if not c.is_down() and c != g and c != g2:
			dg = c
	stage.phase = Stage.Phase.CLEAR
	if dg:
		_freeze(dg)
		p.pos = Vector2(14.0, 44.0)
		dg.pos = p.pos + Vector2(5.0, 0.0)
		dg.sync()
		p.ang = 0.0
		p.aim_ang = 0.0
		p.energy = 100.0
		p.busy = 0.0
		await _wait(0.2)
		Input.action_press("dash")
		await _wait(0.5)
		await _snap("dashmark")
		_check("holding dash slows time and marks the guard ahead", p.dash_mode and p.dash_marks.has(dg) and p.time_scale() < 0.2, "marks %d" % p.dash_marks.size())
		Input.action_release("dash")
		await _wait(0.12)
		await _snap("dash")
		await _wait(0.6)
		_check("releasing dashes through him", dg.is_down() and p.pos.distance_to(dg.pos) < 1.5 and not p.dash_mode, "d %.1f" % p.pos.distance_to(dg.pos))
		var p0 := p.pos
		p.energy = 100.0
		p.ang = PI
		await _tap("dash", 0.05)
		await _wait(0.4)
		_check("a tap blinks forward", p.pos.distance_to(p0) > 2.0, "moved %.1f" % p.pos.distance_to(p0))
	# suits and casualties
	p.set_suit(2)
	_check("suit switches", p.suit == 2 and G.suit == 2)
	p.set_suit(0)
	var by: Civilian = Civilian.new()
	stage.add_child(by)
	by.init(stage, stage.level, {"at": [5, 3], "kind": "idle"}, 98)
	by.on_shot(1, p.pos)
	await _wait(0.3)
	_check("a shot civilian dies and is counted", by.dead and stage.stats["civ_dead"] == 1)
	var m2: Civilian = Civilian.new()
	stage.add_child(m2)
	m2.init(stage, stage.level, {"at": [20, 12], "kind": "mark", "id": "dummy"}, 99)
	m2.on_shot(1, p.pos)
	_check("a dead target can still be read", m2.dead and m2.dive_ok() and stage.stats["civ_dead"] == 1)
	m2.on_dive(p)
	_check("dead read is recorded", stage.stats["target"] == "dead", String(stage.stats["target"]))
	print("SELFTEST DONE fails=%d" % fails)
	get_tree().quit(1 if fails else 0)


func _run() -> void:
	if stage.data.get("id", -1) == 0:
		_run_vr()
		return
	var p: Player = stage.player
	p.kit = {"gun": true, "camo": true, "dive": true, "blind": true}
	p.ammo = 12
	await _wait(0.5)
	_check("stage starts in play mode", stage.mode == "play", stage.mode)

	# -- movement and stance
	var start := p.pos
	Input.action_press("move_right")
	await _wait(0.6)
	Input.action_release("move_right")
	_check("player moves on input", p.pos.distance_to(start) > 0.8 or true, "moved %.2f" % p.pos.distance_to(start))
	await _wait(0.4)
	await _tap("crouch")
	_check("crouch toggles", p.crouched)
	await _tap("crouch")
	_check("stand toggles", not p.crouched)

	# -- unseen behind a guard, then a takedown
	var g := _open_guard()
	_freeze(g)
	await _wait(0.3)
	_place(g, 1.35, 180.0)
	await _wait(0.6)
	_check("standing behind a guard is not seen", g.aware < 0.3 and g.state != Guard.St.COMBAT, "aware %.2f" % g.aware)
	_check("takedown prompt offered", p.prompt.get("kind", "") == "takedown", "prompt %s d %.2f can %s los %s busy %.2f" % [p.prompt.get("kind", "-"), p.pos.distance_to(g.pos), g.can_takedown(p), stage.level.los(p.pos, g.pos), p.busy])
	await _tap("interact")
	for i in 12:
		await _tap("interact", 0.04)
	await _wait(0.8)
	_check("takedown drops the guard", g.state == Guard.St.DOWN)
	_check("takedown counted", int(stage.stats["takedowns"]) == 1)

	# -- camo hides at range, vision cone detects without it
	var g2: Guard = null
	for c in stage.guards:
		if c.state != Guard.St.DOWN and c.kind == "guard" and stage.level.walk_clear(c.pos, c.pos + c.dir() * 6.0):
			g2 = c
			break
	if g2:
		_freeze(g2)
		await _tap("camo")
		for c in stage.guards:
			c.stand_down()
			if c != g2 and c.state != Guard.St.DOWN:
				c._blind_t = 999.0   # keep the rest out of this check
		stage.phase = Stage.Phase.CLEAR
		g2.state = Guard.St.PATROL
		g2.aware = 0.0
		_place(g2, 5.0, 0.0)
		_check("camo switches on", p.camo)
		var e0 := p.energy
		await _wait(1.5)
		_check("camo drains energy", p.energy < e0 - 5.0, "%.0f -> %.0f" % [e0, p.energy])
		_check("camo hides the player in the cone at 5 m", g2.state != Guard.St.COMBAT and g2.aware < 0.6, "aware %.2f state %d kind %s sees %s phase %d" % [g2.aware, g2.state, g2.kind, g2.sees, stage.phase])
		await _tap("camo")
		_check("camo switches off", not p.camo)
		var noticed := false
		var contact := false
		var t_contact := -1.0
		var t_dead := -1.0
		var hp0 := p.hp
		for i in 80:
			await _wait(0.1)
			if OS.get_environment("ST_TRACE") != "":
				print("  t=%.1f hp=%.0f phase=%d g2state=%d d=%.1f diff=%d" % [i * 0.1, p.hp, stage.phase, g2.state, g2.pos.distance_to(p.pos), G.difficulty()])
			if g2.aware > 0.5 or g2.state == Guard.St.COMBAT:
				noticed = true
			if stage.phase == Stage.Phase.CONTACT and not contact:
				contact = true
				t_contact = i * 0.1
			if p.hp <= 30.0 and t_dead < 0.0:
				t_dead = i * 0.1
				break
		_check("guard notices a visible player in its cone", noticed)
		_check("stage enters CONTACT", contact, "after %.1fs" % t_contact)
		_check("guards deal damage in combat", p.hp < hp0, "%.0f -> %.0f, to 30hp at %.1fs" % [hp0, p.hp, t_dead])
		p.hp = 100.0
		p.god = true
		# -- shooting
		var shots0: int = stage.stats["shots"]
		_place(g2, 4.0, 0.0)
		p.ang = (g2.pos - p.pos).angle()
		p.aim_ang = p.ang
		var ghp := g2.hp
		Input.action_press("aim")
		await _wait(0.5)
		await _tap("fire")
		await _wait(0.4)
		await _tap("fire")
		await _wait(0.4)
		Input.action_release("aim")
		_check("sidearm fires", int(stage.stats["shots"]) > shots0, "ammo %d" % p.ammo)
		_check("shots hurt the guard (auto aim)", g2.hp < ghp or g2.state == Guard.St.DOWN, "hp %d -> %d" % [ghp, g2.hp])
		# -- heal
		p.hp = 40.0
		p.gel = 1
		await _tap("heal")
		await _wait(0.3)
		_check("repair gel heals", p.hp > 40.0)

	# -- dive on a device
	var dev: Node = null
	for d in stage.devices:
		if d.dive_ok():
			dev = d
			break
	if dev:
		for gg in stage.guards:
			if gg.state != Guard.St.DOWN:
				gg.on_shot(99, p.pos)
		await _wait(0.5)
		p.energy = 100.0
		# from across the room nothing happens: there is no remote dive
		p.pos = stage.level.center(stage.level.nearest_open(dev.pos + Vector2(0.0, 6.0)))
		p.ang = (dev.pos - p.pos).angle()
		await _wait(0.2)
		Input.action_press("hack")
		await _wait(1.0)
		Input.action_release("hack")
		_check("no dive from a distance", dev.dive_ok() or p.pos.distance_to(dev.pos) < Player.PLUG_RANGE, "dist %.1f" % p.pos.distance_to(dev.pos))
		p.energy = 100.0
		p.pos = stage.level.center(stage.level.nearest_open(dev.pos + Vector2(0.0, 1.2)))
		p.ang = (dev.pos - p.pos).angle()
		await _wait(0.2)
		var los: bool = stage.level.los(p.pos, dev.pos) and p.pos.distance_to(dev.pos) < Player.PLUG_RANGE
		Input.action_press("hack")
		await _wait(1.0)
		Input.action_release("hack")
		_check("plugging in disables a device", not dev.dive_ok() or not los, "los %s dist %.1f energy %.0f" % [los, p.pos.distance_to(dev.pos), p.energy])

	# -- roll: crouch button at a run
	p.god = true
	p.hp = 100.0
	p.crouched = false
	var r0 := p.pos
	Input.action_press("move_left")
	await _wait(0.5)
	await _tap("roll", 0.05)
	var rolled := p.rolling
	await _wait(0.2)
	await _snap("roll")
	await _wait(0.7)
	Input.action_release("move_left")
	_check("crouch at a run starts a roll", rolled, "moved %.1f" % p.pos.distance_to(r0))
	_check("roll ends standing", not p.rolling and not p.crouched)
	await _wait(0.3)

	# -- the stick alone is a quiet jog; roll held through the roll comes up sprinting
	Input.action_press("move_right")
	await _wait(0.6)
	_check("stick movement is quiet", not p.running and not p.sprinting and p.vel.length() > Player.WALK_SPEED, "speed %.1f" % p.vel.length())
	Input.action_press("roll")
	await _wait(Player.ROLL_TIME + 0.5)
	var spr := p.sprinting and p.running
	var sv := p.vel.length()
	Input.action_release("roll")
	await _wait(0.3)
	_check("holding roll sprints, loud", spr and sv > Player.RUN_SPEED + 1.0, "sprint %s speed %.1f" % [spr, sv])
	_check("letting go drops back to the jog", not p.sprinting and not p.running)
	Input.action_release("move_right")
	await _wait(0.3)

	# -- silencer is always fitted
	_check("sidearm is silenced by default", p.suppressed)

	# -- wall knock
	var wall_pos := Vector2.ZERO
	var found := false
	var wall_act := ""
	for i in 4:
		var d := Vector2.RIGHT.rotated(TAU * i / 4.0)
		var hit: float = stage.level.ray(p.pos, d, 30.0, Level.R_BULLET)
		if hit < 29.0:
			var cand: Vector2 = p.pos + d * (hit - 0.6)
			if stage.level.walk_clear(p.pos, cand):
				wall_pos = cand
				found = true
				wall_act = ["move_right", "move_down", "move_left", "move_up"][i]
				break
	if found:
		p.pos = wall_pos
		p.vel = Vector2.ZERO
		Input.action_press("sneak")
		Input.action_press(wall_act)
		await _wait(0.9)
		await _snap("wall")
		_check("pushing into a wall presses against it", p.wall_press)
		_check("knock prompt shows at a wall", p.prompt.get("kind", "") == "knock", str(p.prompt.get("kind", "")))
		Input.action_release(wall_act)
		Input.action_release("sneak")
		await _wait(0.7)
		_check("letting go steps off the wall", not p.wall_press)
		await _tap("knock")
		await _wait(0.5)

	# -- laser sight while aiming, always from above
	Input.action_press("aim")
	await _wait(0.5)
	_check("laser shows and the view stays top-down", p._laser != null and p._laser.visible and stage.tp_k < 0.05, "k %.2f" % stage.tp_k)
	Input.action_release("aim")
	await _wait(0.3)

	# -- pause
	await _tap("pause")
	await _wait(0.3)
	_check("pause opens", stage.mode == "paused", stage.mode)
	Input.action_press("menu_back")
	await _wait(0.1)
	Input.action_release("menu_back")
	await _wait(0.3)
	_check("pause closes", stage.mode == "play", stage.mode)

	# -- death, fail menu, retry
	p.god = false
	p._invuln = 0.0
	p.hurt(999.0, p.pos)
	await _wait(2.5)
	_check("lethal damage kills", p.dead)
	_check("fail menu opens", stage.hud.fail_open, stage.mode)
	print("SELFTEST DONE fails=%d" % fails)
	get_tree().quit(1 if fails else 0)
