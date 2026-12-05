class_name GhostDive
extends Node
## The ghost-hack. Diving a person opens a small overlay while the world
## keeps running around her: three barriers, each a combo of directions to enter cleanly, a trace
## that fills while she is in there, then the memories going past.
## Drawn by the Hud on its 480x270 canvas.

const W := 480.0
const H := 270.0
const BOX := Rect2(158, 6, 210, 92)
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
var hp0 := 0.0           # her health when she went in; a hit throws her out
var a_pos := Vector2.ZERO   # screen positions of her and the target, for the link line
var b_pos := Vector2.ZERO
var _rng := RandomNumberGenerator.new()
var _combo: Array = []               # the inputs this barrier wants, as indices into DIRS
var _step := 0
var _wrong := 0.0
var _layers := 3
var _device := false                 # a machine, not a head: no face, no memories


func _ready() -> void:
	_face = Portrait.new()
	add_child(_face)


## layers: 3 for a person (then their memories), 1 for a machine (done the moment it opens).
func start(target_name: String, look: String, memories: Array, dead: bool, done: Callable, layers := 3) -> void:
	active = true
	_layers = clampi(layers, 1, 3)
	_device = look == ""
	_name = target_name.to_upper()
	_dead = dead
	_mem = memories
	_done = done
	if not _device:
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
	Snd.duck(0.4)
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


## A whole D-pad with one arm lit: the direction this step wants.
func _dpad(c: CanvasItem, at: Vector2, dir: int, col: Color, lit: float) -> void:
	var arm := 8.0     # length of each arm beyond the hub
	var hw := 4.0      # half the width of an arm
	var body := Color(0.16, 0.22, 0.22, 0.95)
	c.draw_rect(Rect2(at - Vector2(hw + arm + 1, hw + 1), Vector2((hw + arm) * 2 + 2, hw * 2 + 2)), Color(0, 0, 0, 0.85))
	c.draw_rect(Rect2(at - Vector2(hw + 1, hw + arm + 1), Vector2(hw * 2 + 2, (hw + arm) * 2 + 2)), Color(0, 0, 0, 0.85))
	c.draw_rect(Rect2(at - Vector2(hw + arm, hw), Vector2((hw + arm) * 2, hw * 2)), body)
	c.draw_rect(Rect2(at - Vector2(hw, hw + arm), Vector2(hw * 2, (hw + arm) * 2)), body)
	var a := dir * PI * 0.5 - PI * 0.5
	var f := Vector2(cos(a), sin(a))
	var sd := Vector2(-f.y, f.x)
	var mid := at + f * (hw + arm * 0.5)
	var half := f.abs() * arm * 0.5 + sd.abs() * hw
	c.draw_rect(Rect2(mid - half, half * 2.0), Color(col, lit))
	var tip := at + f * (hw + arm - 1.5)
	c.draw_colored_polygon(PackedVector2Array([tip, tip - f * 4.0 + sd * 3.0, tip - f * 4.0 - sd * 3.0]), Color(G.C_BG, 0.9))
	c.draw_circle(at, 1.5, Color(0, 0, 0, 0.5))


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
			if _st > (0.6 if _layers > 1 else 0.3):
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
						if _layer >= _layers:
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
			if _st > 0.3 and (_device or _mem.is_empty()):
				Snd.play("ghost_done", -4.0)
				_end(true)
			elif _st > 0.45:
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


## Knocked out of the dive from outside: she was hit, or went down.
func abort() -> void:
	if active and state != "eject" and state != "read":
		_go("eject")
		_jolt = 1.0
		Snd.play("ghost_miss", -2.0, 0.7)


func _end(ok: bool) -> void:
	active = false
	Snd.duck(0.0)
	var d := _done
	_done = Callable()
	if d.is_valid():
		d.call(ok)


func draw(c: CanvasItem) -> void:
	if not active:
		return
	var teal := G.C_TEAL
	var bad := state == "eject"
	var edge := G.C_RED if bad else (G.C_AMBER if state == "breach" else teal)
	# the line between the two heads
	if state != "eject":
		var n := 14
		for i in n:
			var f := (i + fmod(_t * 3.0, 1.0)) / n
			var q := a_pos.lerp(b_pos, f) + Vector2(0, sin(f * PI) * -14.0)
			c.draw_rect(Rect2(q - Vector2(1, 1), Vector2(2, 2)), Color(teal, 0.35 + 0.5 * f))
		c.draw_arc(b_pos, 9.0 + 2.0 * sin(_t * 8.0), 0.0, TAU, 20, Color(edge, 0.9), 1.5, true)
	var slide := clampf(_t / 0.25, 0.0, 1.0)
	var off := Vector2(0, -90.0 * (1.0 - slide * slide * (3.0 - 2.0 * slide)))
	if _jolt > 0.0:
		off += Vector2(_rng.randf_range(-1, 1), _rng.randf_range(-1, 1)) * _jolt * 3.0
	c.draw_set_transform(off, 0.0, Vector2.ONE)
	var r := BOX
	G.draw_panel(c, r, G.C_PANEL, edge, 0.9)
	if _flash > 0.0:
		c.draw_rect(r, Color(0.8, 1.0, 0.95, _flash * 0.35))
	# whose head it is
	var pr := Rect2(r.position + Vector2(5, 5), Vector2(40, 38))
	var tint := Color(0.6, 1.0, 0.9)
	if bad:
		tint = Color(1.0, 0.45, 0.4)
	elif _dead:
		tint = Color(0.55, 0.6, 0.62)
	if _device:
		# a socket, not a face
		c.draw_rect(pr, Color(0, 0, 0, 0.9))
		var mid := pr.get_center()
		c.draw_rect(Rect2(mid - Vector2(9, 6), Vector2(18, 12)), tint, false, 1.5)
		for i in 4:
			c.draw_rect(Rect2(mid.x - 7 + i * 4, mid.y - 3, 2, 6), tint)
		c.draw_rect(Rect2(mid.x - 1, mid.y + 6, 2, 9), tint)
	else:
		c.draw_texture_rect_region(_face.get_texture(), pr, Portrait.src(Rect2(3, 2, 54, 50)), tint)
	for i in 1 + int(_jolt * 5.0) + (3 if _dead else 0):
		c.draw_rect(Rect2(pr.position.x, pr.position.y + _rng.randf() * pr.size.y, pr.size.x, 1.0 + _rng.randf() * 2.0), Color(teal if i % 2 == 0 else Color.BLACK, 0.35))
	c.draw_rect(pr, Color(edge, 0.9), false, 1.0)
	var tx := r.position.x + 51
	G.draw_text(c, Vector2(tx, r.position.y + 2), _name.substr(0, int(_t * 30.0)), G.C_TEXT)
	match state:
		"fall":
			G.draw_text(c, Vector2(tx, r.position.y + 17), "PLUGGED IN" if _device else "ENTERING CYBERBRAIN", Color(teal, 0.6 + 0.4 * sin(_t * 14.0)))
		"breach", "open":
			G.draw_text(c, Vector2(tx, r.position.y + 17), "BARRIER", G.C_DIM)
			for i in _layers:
				var done: bool = _lock[i] > 0.0
				var bx := Rect2(tx + 68 + i * 14, r.position.y + 21, 10, 8)
				c.draw_rect(bx, teal if done else Color(G.C_BG, 0.9))
				c.draw_rect(bx, teal if done else (G.C_AMBER if i == _layer else G.C_LINE), false, 1.0)
			G.draw_text(c, Vector2(tx, r.position.y + 31), "TRACE", G.C_DIM)
			c.draw_rect(Rect2(tx + 46, r.position.y + 36, 108, 6), Color(0, 0, 0, 0.6))
			c.draw_rect(Rect2(tx + 47, r.position.y + 37, 106.0 * clampf(_trace, 0.0, 1.0), 4), G.C_RED if _trace > 0.6 else G.C_AMBER)
			if state == "breach":
				# the combo for this barrier, left to right
				var n2 := _combo.size()
				var x0 := r.position.x + r.size.x * 0.5 - (n2 - 1) * 16.0
				for i in n2:
					var at := Vector2(x0 + i * 32.0, r.position.y + 68)
					var ok := i < _step
					var cur := i == _step
					var col := teal if ok else (G.C_AMBER if cur else G.C_TEXT)
					if _wrong > 0.0:
						col = col.lerp(G.C_RED, _wrong)
					if cur:
						c.draw_rect(Rect2(at - Vector2(15, 15), Vector2(30, 30)), Color(G.C_AMBER, 0.6 + 0.4 * sin(_t * 10.0)), false, 1.5)
					_dpad(c, at, int(_combo[i]), col, 1.0 if cur or ok else 0.75)
		"read":
			G.draw_text(c, Vector2(tx, r.position.y + 17), "READING", teal)
			if _mem_i >= 0:
				var age := _st - 0.55 * _mem_i
				var last := _mem_i == _mem.size() - 1
				G.draw_text(c, Vector2(r.position.x + r.size.x * 0.5, r.position.y + 60), String(_mem[_mem_i]).substr(0, int(age * 70.0)), G.C_AMBER if last else G.C_TEXT, 1)
		"dead":
			G.draw_text(c, Vector2(tx, r.position.y + 17), "NO PULSE", G.C_RED)
			G.draw_text(c, Vector2(r.position.x + r.size.x * 0.5, r.position.y + 60), "Residual memory. Partial read.", G.C_DIM, 1)
		"eject":
			G.draw_text(c, Vector2(tx, r.position.y + 17), "EJECTED", G.C_RED)
	c.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
