class_name Hud
extends CanvasLayer
## In-mission interface: vitals, weapon, alert phase, objective, prompts,
## awareness markers, radio subtitles, hints, plus the pause/fail overlays.
## Everything is drawn by hand on a 480x270 canvas for a crisp period look.

const W := 480.0
const H := 270.0

var stage: Stage
var c: Control
var link: Link
var ghost: GhostDive
var fail_open := false

var _t := 0.0
var _flash := Color(0, 0, 0, 0)
var _obj_t := 0.0
var _obj_new := false
var _toasts: Array = []
var _hint := ""
var _hint_t := 0.0
var _radio: Array = []
var _radio_t := 0.0
var _radio_len := 0.0
var _radio_portrait: Portrait
var _phase_pulse := 0.0
var _ammo_pulse := 0.0
var _letter := 0.0
var _letter_on := false
var _intro := {}
var _intro_t := -1.0
var _clear_t := -1.0
var _menu: MenuList = null
var _menu_kind := ""
var _fail_reason := ""
var _options: MenuList = null
var _shard := {}
var _shard_t := 0.0
var _choice := {}


func init(s: Stage) -> void:
	stage = s
	layer = 10
	G.main.ui(self)
	c = Control.new()
	c.size = Vector2(W, H)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	c.draw.connect(_draw_hud)
	_radio_portrait = Portrait.new()
	add_child(_radio_portrait)
	link = Link.new()
	add_child(link)
	ghost = GhostDive.new()
	add_child(ghost)


# ------------------------------------------------------------------ feeds --

func flash(col: Color) -> void:
	_flash = col


var _black := 0.0


## Cut to black and fade back (lift rides, scene jumps).
func blackout(sec: float) -> void:
	_black = sec


func toast(text: String) -> void:
	_toasts.append({"text": text, "t": 2.8})
	if _toasts.size() > 4:
		_toasts.pop_front()


func hint(key: String) -> void:
	_hint = Story.hint(key)
	_hint_t = 6.0


func radio(id: String) -> void:
	for line in Story.RADIO.get(id, []):
		_radio.append(line)
	if _radio_t <= 0.0 and not _radio.is_empty():
		_next_radio()


func _next_radio() -> void:
	if _radio.is_empty():
		_radio_t = 0.0
		return
	var line: Array = _radio[0]
	_radio_len = 1.6 + String(line[1]).length() * 0.055
	_radio_t = _radio_len
	_radio_portrait.set_look(Story.SPEAKERS.get(line[0], {}).get("look", ""))
	Snd.play("radio", -9.0)


func show_objective(time_s := 5.0, is_new := false) -> void:
	_obj_t = minf(time_s, 3.5)
	_obj_new = is_new


func phase_changed() -> void:
	_phase_pulse = 1.0


func pulse_ammo() -> void:
	_ammo_pulse = 1.0


func letterbox(on: bool) -> void:
	_letter_on = on


func start_intro(code: String, place: String, time_s: String) -> void:
	_intro = {"code": code, "place": place, "time": time_s}
	_intro_t = 0.0
	_letter_on = true
	_letter = 1.0


func end_intro() -> void:
	_intro_t = -1.0
	_letter_on = false


func show_clear() -> void:
	_clear_t = 0.0


func show_shard(id: String) -> void:
	_shard = Story.SHARDS.get(id, {})
	_shard_t = 7.0


func open_link(id: String, done: Callable) -> void:
	link.start(Story.LINK.get(id, []), done)


func open_choice(prompt: String, options: Array, done: Callable) -> void:
	_choice = {"prompt": prompt, "options": options, "done": done}
	_menu = MenuList.new()
	_menu_kind = "choice"
	for o in options:
		var key: String = o[0]
		_menu.add(o[1], func() -> void:
			_menu = null
			_menu_kind = ""
			var d: Callable = _choice["done"]
			_choice = {}
			d.call(key))


# ----------------------------------------------------------------- menus --

var _pause_frame := 0


func open_pause() -> void:
	_pause_frame = Engine.get_process_frames()
	_menu = MenuList.new()
	_menu_kind = "pause"
	_menu.title = "PAUSED"
	_menu.add("RESUME", _close_pause)
	_menu.add("OPTIONS", func() -> void:
		_options = Options.build(func() -> void: _options = null))
	_menu.add("RETRY FROM CHECKPOINT", func() -> void: stage.retry())
	_menu.add("RESTART MISSION", func() -> void: stage.restart())
	_menu.add("ABORT TO TITLE", func() -> void: G.to_title())
	_menu.on_back = _close_pause
	Snd.play("ui_ok", -6.0)
	Snd.duck(1.0)


func _close_pause() -> void:
	_menu = null
	_menu_kind = ""
	_options = null
	Snd.duck(0.0)
	stage.resume_from_pause()


func open_fail(reason: String) -> void:
	fail_open = true
	_fail_reason = reason
	_menu = MenuList.new()
	_menu_kind = "fail"
	_menu.add("RETRY FROM CHECKPOINT", func() -> void: stage.retry())
	_menu.add("RESTART MISSION", func() -> void: stage.restart())
	_menu.add("ABORT TO TITLE", func() -> void: G.to_title())


func _process(delta: float) -> void:
	_t += delta
	if ghost.active and stage.mode == "play":
		var gp: Player = stage.player
		ghost.a_pos = stage.to_screen(gp.pos, 1.5)
		if gp.dead or gp.hp < ghost.hp0 - 0.5:
			ghost.abort()
		ghost.update(delta)
	_flash.a = maxf(_flash.a - delta * 1.2, 0.0)
	_phase_pulse = maxf(_phase_pulse - delta * 1.5, 0.0)
	_ammo_pulse = maxf(_ammo_pulse - delta * 3.0, 0.0)
	_letter = move_toward(_letter, 1.0 if _letter_on else 0.0, delta * 3.0)
	if _intro_t >= 0.0:
		_intro_t += delta
	_black = maxf(_black - delta, 0.0)
	if _clear_t >= 0.0:
		_clear_t += delta
	if _options:
		_options.update(delta)
	elif _menu and not G.main.is_fading():
		_menu.update(delta)
		# Start on a pad should close the pause menu as well as open it
		if _menu_kind == "pause" and _menu and Engine.get_process_frames() > _pause_frame + 1 \
				and Input.is_action_just_pressed("pause") and not Input.is_action_just_pressed("menu_back"):
			_close_pause()
	if stage.mode == "paused" or stage.mode == "talk":
		c.queue_redraw()
		return
	if _obj_t > 0.0:
		_obj_t -= delta
	if _hint_t > 0.0 and not (_radio_t > 0.0 and not _radio.is_empty()):
		_hint_t -= delta
	if _shard_t > 0.0:
		_shard_t -= delta
	for i in range(_toasts.size() - 1, -1, -1):
		_toasts[i]["t"] -= delta
		if _toasts[i]["t"] <= 0.0:
			_toasts.remove_at(i)
	if _radio_t > 0.0:
		_radio_t -= delta
		_radio_portrait.talking = _radio_t > 0.6
		if _radio_t <= 0.0:
			_radio.pop_front()
			_next_radio()
	c.queue_redraw()


# ------------------------------------------------------------------- draw --

func _bar(x: float, y: float, w: float, h: float, frac: float, col: Color, segs := 10) -> void:
	c.draw_rect(Rect2(x - 1, y - 1, w + 2, h + 2), Color(G.C_BG, 0.85))
	c.draw_rect(Rect2(x - 1, y - 1, w + 2, h + 2), G.C_LINE, false, 1.0)
	var fw := roundf(w * clampf(frac, 0.0, 1.0))
	c.draw_rect(Rect2(x, y, fw, h), col)
	c.draw_rect(Rect2(x, y, fw, 1), col.lightened(0.35))
	for i in range(1, segs):
		c.draw_rect(Rect2(x + roundf(w * i / segs), y, 1, h), Color(G.C_BG, 0.9))


func _draw_hud() -> void:
	var p: Player = stage.player
	var playing := stage.mode == "play" or stage.mode == "dead" or stage.mode == "paused" or stage.mode == "talk"
	if playing and _letter < 0.5:
		_draw_world_markers(p)
		_draw_vitals(p)
		if not link.active:
			_draw_weapon(p)
		_draw_phase()
		_draw_objective()
		_draw_prompt(p)
		_draw_reticle(p)
		_draw_dash(p)
		if int(stage.get("sandbox")) > 0:
			_draw_sandbox(p)
		elif stage.id == 0 and stage.mode == "play":
			G.draw_text(c, Vector2(8, 252), "%s SANDBOX" % (("SHARE" if G.ps_pad() else "SELECT") if G.pad else "F1"), G.C_DIM, 0, 12)
		if p.choking:
			var cr := Rect2(190, 150, 100, 7)
			c.draw_rect(cr.grow(1), Color(G.C_BG, 0.85))
			c.draw_rect(cr.grow(1), G.C_LINE, false, 1.0)
			c.draw_rect(Rect2(cr.position, Vector2(cr.size.x * clampf(p.choke, 0.0, 1.0), cr.size.y)), G.C_AMBER)
			if fmod(_t, 0.3) < 0.18:
				G.draw_text(c, Vector2(240, 160), "TAP %s" % G.glyph("interact"), G.C_TEXT, 1)
		if stage.blend > 0.05 and not link.active:
			G.draw_text(c, Vector2(240, 248), "- BLENDING IN -", Color(G.C_TEAL, stage.blend), 1)
		_draw_radio()
		_draw_hint()
		_draw_toasts()
		_draw_crosshair(p)
	if _black > 0.0:
		c.draw_rect(Rect2(0, 0, 480, 270), Color(0, 0, 0, clampf(_black / 0.35, 0.0, 1.0)))
		_draw_boss()
	ghost.draw(c)
	if _flash.a > 0.0:
		c.draw_rect(Rect2(0, 0, W, H), _flash)
	if _letter > 0.0:
		var bh := roundf(26.0 * _letter)
		c.draw_rect(Rect2(0, 0, W, bh), Color.BLACK)
		c.draw_rect(Rect2(0, H - bh, W, bh), Color.BLACK)
	if _intro_t >= 0.0:
		_draw_intro()
	if _clear_t >= 0.0:
		_draw_clear()
	if _menu_kind == "fail":
		_draw_fail()
	elif _menu_kind == "pause":
		_draw_pause()
	elif _menu_kind == "choice":
		_draw_choice()


func _draw_vitals(p: Player) -> void:
	var hpf := p.hp / p.max_hp
	var hc := G.C_TEAL
	if hpf < 0.3:
		hc = G.C_RED if fmod(_t, 0.5) < 0.3 else G.C_RED.darkened(0.4)
	elif hpf < 0.6:
		hc = G.C_AMBER
	var cyber: bool = p.kit["camo"] or p.kit["dive"]
	c.draw_rect(Rect2(4, 3, 150, 31 if cyber else 16), Color(G.C_BG, 0.72))
	G.draw_text(c, Vector2(8, 4), "SHELL", G.C_DIM)
	_bar(58, 9, 90, 7, hpf, hc)
	if cyber:
		G.draw_text(c, Vector2(8, 18), "CYBER", G.C_DIM)
		var ec := Color("d9d9d9")
		if p.camo:
			ec = Color("ffffff") if fmod(_t, 0.3) < 0.15 else Color("d9d9d9")
		elif p.energy < Player.CAMO_MIN:
			ec = G.C_DIM
		_bar(58, 23, 90, 5, p.energy / 100.0, ec)
		if p.hold_kind == "dive":
			c.draw_rect(Rect2(58, 30, 90 * p.hold, 2), G.C_AMBER)


func _draw_weapon(p: Player) -> void:
	var r := Rect2(316, 228, 156, 36)
	G.draw_panel(c, r)
	var ac := G.C_TEXT
	if p.ammo <= 0:
		ac = G.C_RED
	if _ammo_pulse > 0.0:
		ac = ac.lerp(Color.WHITE, _ammo_pulse)
	if p.kit["gun"]:
		G.draw_text(c, Vector2(323, 229), "TRANQ", G.C_TEAL)
		G.draw_text(c, Vector2(466, 229), "%02d" % p.ammo, ac, 2)
		# pip row
		for i in mini(p.ammo, 12):
			c.draw_rect(Rect2(398 + i * 4, 235, 2, 6), G.C_AMBER)
	else:
		G.draw_text(c, Vector2(323, 229), "UNARMED", G.C_DIM)
	G.draw_text(c, Vector2(323, 245), "GEL %d" % p.gel, G.C_GREEN if p.gel > 0 else G.C_DIM)
	# suit pattern and how well it is working here
	var idx := int(round((1.0 - p.suit_k) * 100.0))
	var sc := G.C_TEAL if idx > 10 else (G.C_RED if idx < -10 else G.C_DIM)
	if p.suit != 0:
		G.draw_text(c, Vector2(468, 208), "%s %+d%%" % [String(Player.SUITS[p.suit]["name"]), idx], sc, 2)
	if p.kit["camo"]:
		G.draw_text(c, Vector2(384, 245), "HAZE", Color.WHITE if p.camo else (G.C_TEAL if p.energy >= Player.CAMO_MIN else G.C_DIM))
	if p.kit["dive"]:
		G.draw_text(c, Vector2(424, 245), "DIVE", G.C_TEAL if p.energy >= Player.DIVE_COST else G.C_DIM)


func _draw_phase() -> void:
	var ph := stage.phase
	var y := 6.0
	if ph != Stage.Phase.CLEAR:
		var names := ["", "TENSE", "SWEEP", "CONTACT"]
		var cols := [G.C_TEAL, Color("c8c8c8"), G.C_AMBER, G.C_RED]
		var col: Color = cols[ph]
		var r := Rect2(372, y, 100, 20)
		var blink := ph == Stage.Phase.CONTACT and fmod(_t, 0.5) < 0.25
		c.draw_rect(r, Color(col, 0.85) if blink else Color(G.C_BG, 0.88))
		c.draw_rect(Rect2(r.position + Vector2(0.5, 0.5), r.size - Vector2(1, 1)), col, false, 1.0)
		var label: String = names[ph]
		if ph != Stage.Phase.CONTACT:
			label += " %02d" % int(ceil(stage.phase_t))
			var frac := stage.phase_t / (Stage.SWEEP_TIME if ph == Stage.Phase.SWEEP else Stage.TENSE_TIME)
			c.draw_rect(Rect2(r.position.x + 2, r.end.y - 3, (r.size.x - 4) * clampf(frac, 0.0, 1.0), 2), col)
		G.draw_text(c, Vector2(r.position.x + r.size.x * 0.5, r.position.y + 2), label, G.C_BG if blink else col, 1)
		if _phase_pulse > 0.0:
			var g := _phase_pulse * 6.0
			c.draw_rect(r.grow(g), Color(col, _phase_pulse * 0.6), false, 1.0)
		y += 24
	if stage.timer >= 0.0:
		var r2 := Rect2(372, y, 100, 20)
		var col2 := G.C_RED if stage.timer < 20.0 and fmod(_t, 0.5) < 0.25 else G.C_AMBER
		G.draw_panel(c, r2, G.C_PANEL, col2)
		G.draw_text(c, Vector2(378, y + 2), stage.timer_label, G.C_DIM)
		G.draw_text(c, Vector2(466, y + 2), G.fmt_time(stage.timer).substr(0, 5), col2, 2)


func _draw_objective() -> void:
	if _obj_t <= 0.0:
		return
	var o := stage.current_objective()
	if o.is_empty():
		return
	var a := clampf(_obj_t / 0.5, 0.0, 1.0)
	var lines := G.wrap(String(o["text"]), 330.0)
	var hh := 4.0 + lines.size() * 16.0
	var wmax := 0.0
	for l in lines:
		wmax = maxf(wmax, G.text_w(l))
	c.draw_rect(Rect2(8, 38, wmax + 18, hh), Color(G.C_BG, 0.82 * a))
	c.draw_rect(Rect2(8, 38, 2, hh), Color(G.C_AMBER, a))
	for i in lines.size():
		G.draw_text(c, Vector2(16, 39 + i * 16), lines[i], Color(G.C_AMBER if _obj_new else G.C_TEXT, a))


## Reticle for over-the-shoulder aiming, placed where the shot will land.
func _draw_reticle(p: Player) -> void:
	if stage.tp_k < 0.6 or stage.mode != "play":
		return
	var d := Vector2(cos(p.aim_ang), sin(p.aim_ang))
	var reach := minf(stage.level.ray(p.pos, d, 18.0, Level.R_BULLET), 18.0)
	var col := G.C_TEXT
	if p.auto_target:
		reach = p.pos.distance_to(p.auto_target.pos)
		d = (p.auto_target.pos - p.pos).normalized()
		col = G.C_RED
	var w := p.pos + d * maxf(reach, 1.5)
	var world := Vector3(w.x, 1.15, w.y)
	if stage.cam.is_position_behind(world):
		return
	var s := stage.cam.unproject_position(world).round()
	for o in [Vector2(-6, 0), Vector2(3, 0), Vector2(0, -6), Vector2(0, 3)]:
		var sz := Vector2(4, 1) if o.y == 0 else Vector2(1, 4)
		c.draw_rect(Rect2(s + o, sz), col)
	c.draw_rect(Rect2(s, Vector2(1, 1)), col)


## Time dilation: the world goes blue and slow while she picks who to go through.
func _draw_dash(p: Player) -> void:
	if p.dash_mode:
		c.draw_rect(Rect2(0, 0, W, H), Color(0.25, 0.7, 1.0, 0.10))
		var a := stage.to_screen(p.pos, 1.1)
		var b := stage.to_screen(p.pos + p.dash_dir * Player.DASH_RANGE, 1.1)
		c.draw_line(a, b, Color(0.55, 0.9, 1.0, 0.55), 1.0)
		G.draw_text(c, Vector2(240, 40), "TIME DILATION  %d / %d" % [p.dash_marks.size(), p.dash_max()], Color(0.7, 0.95, 1.0), 1, 12)
	var n := 1
	var prev := stage.to_screen(p.pos, 1.1)
	for g in p.dash_marks:
		if not is_instance_valid(g):
			continue
		var sp := stage.to_screen(g.pos, 1.2)
		c.draw_line(prev, sp, Color(0.55, 0.9, 1.0, 0.8), 1.0)
		_diamond(sp, 6.0, Color(0.55, 0.9, 1.0), 1.0)
		G.draw_text(c, sp + Vector2(8, -8), str(n), Color.WHITE, 0, 12)
		prev = sp
		n += 1


## The VR bench: camera mode, a live readout, and every movement number.
func _draw_sandbox(p: Player) -> void:
	var x := 6.0
	var y := 44.0
	var w := 150.0
	var rows: Array = Player.TUNE
	var lh := 11.0
	c.draw_rect(Rect2(x, y, w, 40 + (rows.size() + 1) * lh + 30), Color(0, 0, 0, 0.88))
	G.draw_text(c, Vector2(x + 5, y + 3), "SANDBOX", Color.WHITE, 0, 12)
	G.draw_text(c, Vector2(x + w - 5, y + 3), "CAM " + String(stage.SANDBOX_NAMES[stage.sandbox]), Color.WHITE, 2, 12)
	var st := "ROLL" if p.rolling else ("WALL" if p.wall_press else ("CROUCH" if p.crouched else ("SPRINT" if p.running else ("JOG" if p.vel.length() > Player.WALK_SPEED + 0.5 else ("WALK" if p.vel.length() > 0.2 else "IDLE")))))
	G.draw_text(c, Vector2(x + 5, y + 15), "%s  %.1f m/s" % [st, p.vel.length()], G.C_DIM, 0, 12)
	c.draw_rect(Rect2(x + 5, y + 29, w - 10, 1), G.C_LINE)
	var ry := y + 33.0
	for i in rows.size() + 1:
		var sel: bool = i == stage.sb_sel
		if sel:
			c.draw_rect(Rect2(x + 2, ry, w - 4, lh), Color.WHITE)
		var col := Color.BLACK if sel else G.C_TEXT
		if i < rows.size():
			G.draw_text(c, Vector2(x + 5, ry - 1), String(rows[i][1]), col, 0, 12)
			G.draw_text(c, Vector2(x + w - 5, ry - 1), "%.2f" % Player.tune_get(rows[i][0]), col, 2, 12)
		else:
			G.draw_text(c, Vector2(x + 5, ry - 1), "RESET ALL", col, 0, 12)
		ry += lh
	c.draw_rect(Rect2(x + 5, ry + 3, w - 10, 1), G.C_LINE)
	var keys := "D-PAD TUNE  SHARE CAMERA" if G.pad else "[ ] SELECT  - = TUNE  F1 CAM"
	G.draw_text(c, Vector2(x + 5, ry + 6), keys, G.C_DIM, 0, 11)
	var cam := "R-STICK ORBIT  L2/R2 ZOOM" if G.pad else "MIDDLE-DRAG ORBIT"
	if stage.sandbox == 2:
		cam = "STICKS FLY  L2/R2 HEIGHT" if G.pad else "WASD FLY  MIDDLE-DRAG LOOK"
	G.draw_text(c, Vector2(x + 5, ry + 17), cam, G.C_DIM, 0, 11)


func _draw_prompt(p: Player) -> void:
	if stage.mode != "play" or p.prompt.is_empty():
		return
	var label: String = p.prompt["text"]
	if p.prompt.get("hold", false):
		label = "HOLD " + label
	var sp := stage.to_screen(p.pos, 2.2)
	G.draw_pill(c, Vector2(clampf(sp.x, 50, W - 50), clampf(sp.y - 24, 40, 200)), G.glyph(p.prompt["action"]), label, p.hold if p.hold_kind != "" else -1.0)


func _draw_radio() -> void:
	if _radio_t <= 0.0 or _radio.is_empty():
		return
	var line: Array = _radio[0]
	var sp: Dictionary = Story.SPEAKERS.get(line[0], {})
	var full := Story.glyphs(String(line[1]))
	var tx := 14.0
	if sp.get("look", "") != "":
		tx = 48.0
	var lines := G.wrap(full, 304 - tx - 4)
	var rows := clampi(lines.size(), 2, 3)
	var hh := 10.0 + rows * 16.0
	var r := Rect2(8, 264 - hh, 304, hh)
	G.draw_panel(c, r)
	if sp.get("look", "") != "":
		var pr := Rect2(11, r.position.y + 3, 32, 36)
		c.draw_texture_rect_region(_radio_portrait.get_texture(), pr, Portrait.src(Rect2(8, 4, 44, 50)))
		c.draw_rect(pr, G.C_LINE, false, 1.0)
		for yy in range(0, 36, 2):
			c.draw_rect(Rect2(11, pr.position.y + yy, 32, 1), Color(0, 0, 0, 0.22))
	var shown := int((_radio_len - _radio_t) * 60.0)
	var col: Color = sp.get("color", G.C_TEXT)
	var count := 0
	for i in mini(lines.size(), 3):
		var seg := lines[i]
		var take := clampi(shown - count, 0, seg.length())
		G.draw_text(c, Vector2(tx, r.position.y + 4 + i * 16), seg.substr(0, take), col)
		count += seg.length() + 1


func _draw_hint() -> void:
	# one message at a time: a hint waits for the radio to finish
	if _hint_t <= 0.0 or _hint == "" or (_radio_t > 0.0 and not _radio.is_empty()) or ghost.active:
		return
	var a := clampf(_hint_t / 0.6, 0.0, 1.0)
	var lines := G.wrap(_hint, 330.0)
	var hh := 8.0 + lines.size() * 16.0
	var y0 := 222.0 - hh
	var r := Rect2(70, y0, 340, hh)
	c.draw_rect(r, Color(G.C_BG, 0.86 * a))
	c.draw_rect(Rect2(r.position + Vector2(0.5, 0.5), r.size - Vector2(1, 1)), Color(G.C_TEAL, a), false, 1.0)
	for i in lines.size():
		G.draw_text(c, Vector2(240, y0 + 3 + i * 16), lines[i], Color(G.C_TEXT, a), 1)


func _draw_toasts() -> void:
	var y := 60.0
	if stage.timer >= 0.0:
		y += 24
	for t in _toasts:
		var a := clampf(float(t["t"]) / 0.4, 0.0, 1.0)
		var w := G.text_w(t["text"]) + 12
		c.draw_rect(Rect2(W - 8 - w, y, w, 17), Color(G.C_BG, 0.8 * a))
		c.draw_rect(Rect2(W - 10, y, 2, 17), Color(G.C_TEAL, a))
		G.draw_text(c, Vector2(W - 14, y), t["text"], Color(G.C_TEXT, a), 2)
		y += 19
	if _shard_t > 0.0 and not _shard.is_empty():
		var a2 := clampf(_shard_t / 0.6, 0.0, 1.0)
		var lines := G.wrap(String(_shard.get("text", "")), 300.0)
		var hh := 26.0 + mini(lines.size(), 6) * 16.0
		var r := Rect2(90, 96, 312, hh)
		c.draw_rect(r, Color(G.C_BG, 0.9 * a2))
		c.draw_rect(Rect2(r.position + Vector2(0.5, 0.5), r.size - Vector2(1, 1)), Color("5aa0d0", a2), false, 1.0)
		G.draw_text(c, Vector2(96, 98), "SHARD // " + String(_shard.get("title", "")), Color("8fc4ea", a2))
		for i in mini(lines.size(), 6):
			G.draw_text(c, Vector2(96, 118 + i * 16), lines[i], Color(G.C_TEXT, a2))


func _diamond(pos: Vector2, r: float, col: Color, fill := 1.0) -> void:
	var pts := PackedVector2Array([pos + Vector2(0, -r), pos + Vector2(r, 0), pos + Vector2(0, r), pos + Vector2(-r, 0)])
	c.draw_colored_polygon(pts, Color(G.C_BG, 0.85))
	if fill > 0.0:
		var f := r * clampf(fill, 0.0, 1.0)
		var inner := PackedVector2Array([pos + Vector2(0, -f), pos + Vector2(f, 0), pos + Vector2(0, f), pos + Vector2(-f, 0)])
		c.draw_colored_polygon(inner, col)
	pts.append(pts[0])
	c.draw_polyline(pts, col, 1.0)


func _edge_arrow(target: Vector2, col: Color, size := 5.0) -> void:
	var center := Vector2(W, H) * 0.5
	var d := target - center
	if d.length() < 1.0:
		return
	var half := Vector2(W * 0.5 - 14, H * 0.5 - 14)
	var k := minf(half.x / maxf(absf(d.x), 0.001), half.y / maxf(absf(d.y), 0.001))
	var pos := center + d * k
	var n := d.normalized()
	var side := Vector2(-n.y, n.x)
	c.draw_colored_polygon(PackedVector2Array([pos + n * size, pos - n * size + side * size, pos - n * size - side * size]), col)


func _on_screen(sp: Vector2, margin := 6.0) -> bool:
	return sp.x > margin and sp.y > margin and sp.x < W - margin and sp.y < H - margin


func _draw_world_markers(p: Player) -> void:
	# objective pointer
	var op: Variant = stage.objective_pos()
	if op != null and stage.mode == "play":
		var sp := stage.to_screen(op, 1.0)
		if _on_screen(sp, 10.0):
			var bob := sin(_t * 4.0) * 2.0
			_diamond(sp + Vector2(0, -16 + bob), 4.0, G.C_AMBER, 0.5)
		else:
			_edge_arrow(sp, G.C_AMBER)
	# awareness markers above every viewer that is noticing the player
	var viewers: Array = stage.guards.duplicate()
	viewers.append_array(stage.devices)
	for g in viewers:
		if g.is_down():
			continue
		var lvl := 0
		var aware: float = g.aware
		if g is Guard:
			lvl = g.alert_level()
		elif aware >= 1.0:
			lvl = 3
		if aware < 0.04 and lvl == 0:
			continue
		var hgt := 2.2 if g is Guard else 2.9
		var sp2 := stage.to_screen(g.pos, hgt)
		var col := G.C_AMBER
		if lvl >= 3:
			col = G.C_RED
		elif lvl == 2:
			col = Color("e8742a")
		if _on_screen(sp2):
			var size := 5.0 if lvl < 3 else 5.0 + sin(_t * 14.0) * 1.0
			_diamond(sp2 + Vector2(0, -6), size, col, 1.0 if lvl >= 2 else maxf(aware, 0.15))
			if g is Guard and g.bark_t > 0.0 and g.bark != "":
				var tw := G.text_w(g.bark)
				var bx := clampf(sp2.x - tw * 0.5, 4, W - tw - 4)
				c.draw_rect(Rect2(bx - 3, sp2.y - 32, tw + 6, 17), Color(G.C_BG, 0.75))
				G.draw_text(c, Vector2(bx, sp2.y - 32), g.bark, col)
		elif g.sees or lvl >= 3:
			_edge_arrow(sp2, col, 4.0 + (2.0 * aware))
	# the sleeping: z Z Z drifting up off anyone who is out
	var sleepers: Array = []
	for g in stage.guards:
		if g.state == Guard.St.DOWN and not g.dead and not g.hidden:
			sleepers.append(g)
	for cv in stage.civs:
		if cv.dead:
			sleepers.append(cv)
	for sl in sleepers:
		var zp := stage.to_screen(sl.pos, 0.9)
		if not _on_screen(zp):
			continue
		var ph0 := float(sl.get_instance_id() % 97) * 0.1
		for k in 3:
			var f := fmod(_t * 0.45 + ph0 + k / 3.0, 1.0)
			var zq := zp + Vector2(5.0 + f * 12.0 + sin((f + k) * 5.0) * 2.5, -4.0 - f * 24.0)
			var za := minf(sin(f * PI) * 1.8, 1.0)
			var zs := 11 + int(f * 12.0)
			G.draw_text(c, zq + Vector2(1, 1), "z" if f < 0.33 else "Z", Color(0, 0, 0, za * 0.8), 0, zs)
			G.draw_text(c, zq, "z" if f < 0.33 else "Z", Color(1, 1, 1, za), 0, zs)
	# dive target reticle
	if p.dive_target != null and stage.mode == "play":
		var dt_node: Node = p.dive_target
		var sp3 := stage.to_screen(dt_node.pos, 2.2 if dt_node is Guard else 2.6)
		var rr := 9.0 - 3.0 * p.hold if p.hold_kind == "dive" else 8.0 + sin(_t * 5.0)
		var col3 := G.C_TEAL if p.energy >= Player.DIVE_COST else G.C_DIM
		for k in 4:
			var a := k * PI * 0.5 + _t * 1.5
			var v := Vector2(cos(a), sin(a))
			c.draw_line(sp3 + v * rr, sp3 + v * (rr + 4), col3, 1.0)
		if p.hold_kind == "dive":
			c.draw_arc(sp3, rr, -PI * 0.5, -PI * 0.5 + TAU * p.hold, 16, G.C_AMBER, 1.0)


func _draw_crosshair(p: Player) -> void:
	if stage.mode != "play" or G.pad or not G.mouse_active or not p.kit["gun"]:
		return
	var m := G.mouse_pos.round()
	var col := G.C_TEXT if not p.aiming else G.C_AMBER
	if p.auto_target != null:
		col = G.C_RED
		m = stage.to_screen(p.auto_target.pos, 1.3).round()
	for v in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
		c.draw_line(m + v * 3, m + v * 7, col, 1.0)
	c.draw_rect(Rect2(m.x, m.y, 1, 1), col)


func _draw_boss() -> void:
	var b: Guard = stage.active_boss()
	if b == null:
		return
	var w := 180.0
	var x := (W - w) * 0.5
	G.draw_text(c, Vector2(W * 0.5, 2), b.boss_name, G.C_RED, 1)
	_bar(x, 20, w, 5, float(b.hp) / float(b.max_hp), G.C_RED, b.max_hp)


func _draw_intro() -> void:
	var t := _intro_t
	var code: String = _intro["code"]
	var place: String = _intro["place"]
	var n1 := int(clampf((t - 0.3) * 18.0, 0, code.length()))
	var n2 := int(clampf((t - 1.1) * 30.0, 0, place.length()))
	G.draw_text(c, Vector2(24, 196), "OPERATION", G.C_DIM)
	G.draw_text(c, Vector2(24, 208), code.substr(0, n1), G.C_TEXT, 0, 32)
	if n1 < code.length() and fmod(t, 0.2) < 0.1:
		c.draw_rect(Rect2(24 + G.text_w(code.substr(0, n1), 32) + 2, 214, 8, 22), G.C_AMBER)
	G.draw_text(c, Vector2(24, 247), place.substr(0, n2), G.C_AMBER)
	if t > 2.0:
		G.draw_text(c, Vector2(456, 247), String(_intro["time"]) + " JST", G.C_DIM, 2)
	c.draw_rect(Rect2(24, 242, minf(t * 300.0, 432.0), 1), G.C_LINE)


func _draw_clear() -> void:
	var a := clampf(_clear_t / 0.4, 0.0, 1.0)
	c.draw_rect(Rect2(0, 108, W, 54), Color(G.C_BG, 0.85 * a))
	c.draw_rect(Rect2(0, 108, W * a, 1), G.C_TEAL)
	c.draw_rect(Rect2(W * (1.0 - a), 161, W * a, 1), G.C_TEAL)
	G.draw_text(c, Vector2(240, 116), "EXTRACTION CONFIRMED", Color(G.C_TEXT, a), 1, 32)


func _draw_fail() -> void:
	c.draw_rect(Rect2(0, 0, W, H), Color(0.12, 0.0, 0.0, 0.55))
	c.draw_rect(Rect2(0, 60, W, 44), Color(G.C_BG, 0.9))
	G.draw_text(c, Vector2(240, 64), "SIGNAL LOST", G.C_RED, 1, 32)
	G.draw_text(c, Vector2(240, 108), _fail_reason if _fail_reason != "" else "Operative down. Mission failed.", G.C_DIM, 1)
	var r := Rect2(140, 140, 200, 70)
	G.draw_panel(c, r)
	_menu.draw(c, Vector2(156, 148), 170)


func _draw_pause() -> void:
	c.draw_rect(Rect2(0, 0, W, H), Color(G.C_BG, 0.72))
	if _options:
		var r := Rect2(90, 22, 300, 228)
		G.draw_panel(c, r)
		_options.draw(c, Vector2(108, 30), 264, 17, 11)
		return
	var r2 := Rect2(40, 40, 190, 150)
	G.draw_panel(c, r2)
	_menu.draw(c, Vector2(58, 50), 156)
	# mission card and controls on the right
	var x := 250.0
	G.draw_text(c, Vector2(x, 40), "OPERATION " + String(stage.data.get("code", "")), G.C_AMBER)
	G.draw_text(c, Vector2(x, 58), "TIME  " + G.fmt_time(stage.time), G.C_DIM)
	var y := 82.0
	for o in stage.objectives:
		var done: bool = o["done"]
		var lines := G.wrap(("[x] " if done else "[ ] ") + String(o["text"]), 220.0)
		for l in lines:
			G.draw_text(c, Vector2(x, y), l, G.C_DIM if done else G.C_TEXT)
			y += 16
		y += 2
	y = maxf(y + 6, 150)
	var rows := [["move", "MOVE"], ["sneak", "WALK"], ["crouch", "CROUCH"], ["roll", "ROLL / HOLD: SPRINT"], ["interact", "USE / TAKEDOWN"], ["knock", "KNOCK"], ["aim", "AIM"], ["fire", "FIRE"]]
	if stage.player.kit["camo"]:
		rows.append(["camo", "OPTICAL CAMO"])
	if stage.player.kit["dive"]:
		rows.append(["hack", "PLUG IN"])
	rows.append(["heal", "REPAIR GEL"])
	for i in rows.size():
		var cx := x + (i % 2) * 112.0
		var cy := y + (i / 2) * 15.0
		G.draw_text(c, Vector2(cx, cy), G.glyph(rows[i][0]), G.C_TEAL)
		G.draw_text(c, Vector2(cx + 52, cy), rows[i][1], G.C_DIM)


func _draw_choice() -> void:
	c.draw_rect(Rect2(0, 0, W, H), Color(G.C_BG, 0.8))
	var lines := G.wrap(String(_choice.get("prompt", "")), 380.0)
	for i in lines.size():
		G.draw_text(c, Vector2(240, 60 + i * 18), lines[i], G.C_TEXT, 1)
	var r := Rect2(100, 130, 280, 26 + _menu.items.size() * 20.0)
	G.draw_panel(c, r, G.C_PANEL, G.C_AMBER)
	_menu.draw(c, Vector2(120, 142), 240, 20)
