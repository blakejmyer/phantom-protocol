class_name GhostDive
extends Node
## The ghost-hack set piece. Diving a person stops the world and drops Sena
## into their cyberbrain: three barriers, each a combo of directions to enter cleanly, a trace
## that fills while she is in there, then the memories going past.
## Drawn by the Hud on its 480x270 canvas.

const W := 480.0
const H := 270.0
const C := Vector2(240, 118)
const RADII := [92.0, 77.0, 62.0]
const MARK := -PI * 0.5
const DIRS := ["menu_up", "menu_right", "menu_down", "menu_left"]
const COMBO_LEN := [4, 5, 6]

var active := false
var state := ""
var _t := 0.0
var _st := 0.0
var _layer := 0
var _lock := [0.0, 0.0, 0.0]         # 0 open, >0 time since it locked
var _trace := 0.0
var _jolt := 0.0
var _flash := 0.0
var _name := ""
var _dead := false
var _mem: Array = []
var _mem_i := -1
var _done := Callable()
var _face: Portrait
var _rng := RandomNumberGenerator.new()
var _combo: Array = []               # the inputs this barrier wants, as indices into DIRS
var _step := 0
var _wrong := 0.0


func _ready() -> void:
	_face = Portrait.new()
	add_child(_face)


func start(target_name: String, look: String, memories: Array, dead: bool, done: Callable) -> void:
	active = true
	_name = target_name.to_upper()
	_dead = dead
	_mem = memories
	_done = done
	_face.set_look(look)
	_t = 0.0
	_layer = 0
	_trace = 0.0
	_jolt = 0.0
	_flash = 1.0
	_mem_i = -1
	for i in 3:
		_lock[i] = 0.0
	_new_combo()
	_go("fall")
	Snd.play("ghost_in", -2.0)
	Snd.duck(0.85)
	G.rumble(0.3, 0.7, 0.5)


func _new_combo() -> void:
	_combo.clear()
	_step = 0
	_rng.randomize()
	for i in COMBO_LEN[mini(_layer, 2)]:
		var d := _rng.randi() % 4
		while i > 0 and d == int(_combo[i - 1]):
			d = _rng.randi() % 4
		_combo.append(d)


func _arrow(c: CanvasItem, at: Vector2, dir: int, r: float, col: Color) -> void:
	var a := dir * PI * 0.5 - PI * 0.5
	var f := Vector2(cos(a), sin(a))
	var sd := Vector2(-f.y, f.x)
	c.draw_colored_polygon(PackedVector2Array([at + f * r, at - f * r * 0.7 + sd * r * 0.9, at - f * r * 0.7 - sd * r * 0.9]), col)


func _go(s: String) -> void:
	state = s
	_st = 0.0


func update(dt: float) -> void:
	if not active:
		return
	_t += dt
	_st += dt
	_jolt = maxf(_jolt - dt * 2.5, 0.0)
	_flash = maxf(_flash - dt * 1.6, 0.0)
	for i in 3:
		if _lock[i] > 0.0:
			_lock[i] += dt
	match state:
		"fall":
			if _st > 1.5:
				_go("dead" if _dead else "breach")
		"breach":
			_trace += dt * 0.032
			_wrong = maxf(_wrong - dt * 3.0, 0.0)
			var dir := -1
			for k in 4:
				if Input.is_action_just_pressed(DIRS[k]):
					dir = k
			if G.debug.has("ghost") and fmod(_st, 0.35) < dt:   # automation: --ghost plays it right, --ghost=miss fumbles
				dir = int(_combo[_step]) if G.debug["ghost"] != "miss" else (int(_combo[_step]) + 1) % 4
			if dir >= 0:
				if dir == int(_combo[_step]):
					_step += 1
					Snd.play("ghost_mem", -8.0, 0.8 + 0.07 * _step)
					if _step >= _combo.size():
						_lock[_layer] = 0.001
						_flash = 0.55
						Snd.play("ghost_lock", -3.0, 1.0 + _layer * 0.12)
						G.rumble(0.5, 0.3, 0.12)
						_layer += 1
						if _layer >= 3:
							_go("open")
						else:
							_new_combo()
				else:
					# one slip and the barrier re-keys from the top
					_step = 0
					_wrong = 1.0
					_trace += 0.22
					_jolt = 1.0
					Snd.play("ghost_miss", -4.0)
					G.rumble(0.2, 0.9, 0.25)
			if _trace >= 1.0 and state == "breach":
				_go("eject")
				_jolt = 1.0
				Snd.play("ghost_miss", -2.0, 0.7)
				Snd.play("alert_soft", -6.0)
		"open":
			if _st > 0.45:
				_go("read")
				_flash = 1.0
				Snd.play("ghost_done", -2.0)
				G.rumble(0.6, 0.6, 0.4)
		"dead":
			if _st > 0.5 and _mem_i < 0:
				_mem_i = 0
				Snd.play("ghost_miss", -8.0, 1.6)
			if _st > 2.4:
				_end(true)
		"read":
			var want := mini(int(_st / 0.55), _mem.size() - 1)
			if want > _mem_i and _st < 0.55 * _mem.size():
				_mem_i = want
				Snd.play("ghost_mem", -7.0, 0.9 + 0.08 * want)
			if _st > 0.55 * _mem.size() + 1.5:
				_end(true)
		"eject":
			if _st > 1.3:
				_end(false)


func _end(ok: bool) -> void:
	active = false
	Snd.duck(0.0)
	var d := _done
	_done = Callable()
	if d.is_valid():
		d.call(ok)


func _ring(c: CanvasItem, r: float, a0: float, a1: float, col: Color, w: float) -> void:
	c.draw_arc(C, r, a0, a1, maxi(8, int(absf(a1 - a0) * r * 0.5)), col, w, true)


func draw(c: CanvasItem) -> void:
	if not active:
		return
	var k := clampf(_t / 0.35, 0.0, 1.0)
	var teal := G.C_TEAL
	var hot := G.C_RED if state == "eject" else G.C_AMBER
	var shake := Vector2.ZERO
	if _jolt > 0.0:
		shake = Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * _jolt * 4.0
	c.draw_set_transform(shake, 0.0, Vector2.ONE)
	c.draw_rect(Rect2(-8, -8, W + 16, H + 16), Color(0.0, 0.035, 0.045, 0.9 * k))
	# the tunnel: rings falling away into the centre
	for i in 10:
		var f := fmod(_t * 0.55 + i / 10.0, 1.0)
		var r := lerpf(330.0, 100.0, f * f) if state != "read" else lerpf(100.0, 360.0, fmod(_t * 0.9 + i / 10.0, 1.0))
		_ring(c, r, 0.0, TAU, Color(teal, 0.05 + 0.10 * f * k), 1.0)
	for i in 28:
		var a := i * TAU / 28.0 + _t * 0.05
		var d := Vector2(cos(a), sin(a))
		var f2 := fmod(_t * (0.7 + (i % 5) * 0.12) + i * 0.37, 1.0)
		c.draw_line(C + d * lerpf(340.0, 120.0, f2), C + d * lerpf(340.0, 120.0, minf(f2 + 0.08, 1.0)), Color(teal, 0.22 * k), 1.0, true)
	# the face of whoever she is inside
	var fall := clampf(_st / 1.2, 0.0, 1.0) if state == "fall" else 1.0
	var sz := Vector2(84, 78) * lerpf(0.3, 1.0, ease(fall, 0.3))
	var pr := Rect2(C - sz * 0.5, sz)
	var tint := Color(0.6, 1.0, 0.9, fall)
	if state == "eject":
		tint = Color(1.0, 0.45, 0.4, 1.0)
	elif _dead:
		tint = Color(0.55, 0.6, 0.62, fall)
	c.draw_texture_rect_region(_face.get_texture(), pr, Rect2(3, 2, 54, 50), tint)
	# signal tear across the face, worse when she slips or the mind is dead
	var tear := 2 + int(_jolt * 6.0) + (5 if _dead else 0) + (4 if state == "fall" else 0)
	for i in tear:
		var yy := pr.position.y + _rng.randf() * pr.size.y
		var hh := 1.0 + _rng.randf() * 3.0
		c.draw_rect(Rect2(pr.position.x - 6 + _rng.randf_range(-6, 6), yy, pr.size.x + 12, hh), Color(teal if i % 2 == 0 else Color.BLACK, 0.35))
	for y in range(0, int(pr.size.y), 3):
		c.draw_rect(Rect2(pr.position.x, pr.position.y + y, pr.size.x, 1), Color(0, 0, 0, 0.16))
	c.draw_rect(pr, Color(teal, 0.8 * fall), false, 1.0)
	# barrier rings
	if not _dead and state != "fall":
		for i in 3:
			var r: float = RADII[i]
			var locked: bool = _lock[i] > 0.0
			var burst := 0.0
			if state == "read" or state == "open":
				burst = _st + (0.45 if state == "read" else 0.0)
			var rr := r + burst * burst * 420.0
			var fade := clampf(1.0 - burst * 1.6, 0.0, 1.0)
			if fade <= 0.0:
				continue
			if locked:
				var pop: float = clampf(1.0 - _lock[i] * 3.0, 0.0, 1.0)
				_ring(c, rr, 0.0, TAU, Color(teal.lerp(Color.WHITE, pop), 0.9 * fade), 2.0 + pop * 3.0)
			else:
				var live := i == _layer and state == "breach"
				_ring(c, rr, 0.0, TAU, Color(G.C_LINE, (0.9 if live else 0.4) * fade), 1.5)
				if live and _combo.size() > 0:
					# the ring fills as the combo goes in
					_ring(c, rr, MARK, MARK + TAU * float(_step) / _combo.size(), hot, 4.0)
				elif state == "eject":
					_ring(c, rr, 0.0, TAU, Color(hot, 0.7), 2.0)
		if state == "breach":
			# the combo for this barrier, left to right
			var n := _combo.size()
			var x0 := 240.0 - (n - 1) * 15.0
			for i in n:
				var at := Vector2(x0 + i * 30.0, 236)
				var box := Rect2(at - Vector2(12, 12), Vector2(24, 24))
				var done := i < _step
				var cur := i == _step
				var col := teal if done else (G.C_AMBER if cur else G.C_TEXT)
				if _wrong > 0.0:
					col = col.lerp(G.C_RED, _wrong)
				c.draw_rect(box, Color(G.C_BG, 0.9))
				if done:
					c.draw_rect(box, Color(teal, 0.25))
				c.draw_rect(box, Color(col, 1.0 if cur or done else 0.5), false, 2.0 if cur else 1.0)
				_arrow(c, at, int(_combo[i]), 7.0 + (1.5 * sin(_t * 10.0) if cur else 0.0), col)
	if _flash > 0.0:
		c.draw_rect(Rect2(-8, -8, W + 16, H + 16), Color(0.8, 1.0, 0.95, _flash * 0.5))
	# words
	G.draw_text(c, Vector2(16, 10), "GHOST LINE", G.C_DIM)
	G.draw_text(c, Vector2(16, 24), _name.substr(0, int(_t * 22.0)), G.C_TEXT)
	match state:
		"fall":
			G.draw_text(c, Vector2(240, 236), "ENTERING CYBERBRAIN", Color(teal, 0.6 + 0.4 * sin(_t * 14.0)), 1)
		"breach", "open":
			G.draw_text(c, Vector2(464, 10), "TRACE", G.C_DIM, 2)
			c.draw_rect(Rect2(363, 30, 102, 7), Color(0, 0, 0, 0.6))
			c.draw_rect(Rect2(364, 31, 100.0 * clampf(_trace, 0.0, 1.0), 5), G.C_RED if _trace > 0.6 else G.C_AMBER)
			G.draw_text(c, Vector2(240, 4), "BARRIER %d / 3" % mini(_layer + 1, 3), teal, 1)
			G.draw_text(c, Vector2(240, 252), "Enter the combo. A slip resets it.", G.C_DIM, 1)
		"read":
			# what was in there, one memory at a time
			for i in range(maxi(_mem_i - 2, 0), _mem_i + 1):
				var age := _st - 0.55 * i
				var a := clampf(age / 0.12, 0.0, 1.0) * clampf(1.6 - age * 0.7, 0.25, 1.0)
				var side := -1.0 if i % 2 == 0 else 1.0
				var last := i == _mem.size() - 1
				var pos := Vector2(20.0 if side < 0.0 else 460.0, 58 + (i % 4) * 46)
				if last:
					pos = Vector2(240, 184)
				G.draw_text(c, pos, String(_mem[i]).substr(0, int(age * 60.0)), Color(G.C_AMBER if last else G.C_TEXT, a), 1 if last else (0 if side < 0.0 else 2))
			if _st > 0.55 * _mem.size():
				c.draw_rect(Rect2(0, 204, W, 44), Color(0, 0, 0, 0.55))
				G.draw_text(c, Vector2(240, 208), "GHOST READ COMPLETE", teal, 1, 32)
		"dead":
			G.draw_text(c, Vector2(240, 208), "NO PULSE", G.C_RED, 1, 32)
			G.draw_text(c, Vector2(240, 244), "Residual memory only. Partial read.", G.C_DIM, 1)
		"eject":
			c.draw_rect(Rect2(0, 204, W, 44), Color(0.25, 0.0, 0.0, 0.6))
			G.draw_text(c, Vector2(240, 208), "EJECTED", G.C_RED, 1, 32)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
