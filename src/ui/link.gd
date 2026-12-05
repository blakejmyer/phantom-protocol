class_name Link
extends CanvasLayer
## SUBVOX link: the blocking, portrait-and-text conversation overlay used for
## briefings and story beats. Text types out; Confirm advances; Pause skips.

const W := 480.0
const H := 270.0

var active := false
var top_layout := false     # draw near the top (used over briefing maps)
var _lines: Array = []
var _i := 0
var _chars := 0.0
var _done := Callable()
var _portrait: Portrait
var c: Control
var _t := 0.0
var _blip := 0
var _wave := PackedFloat32Array()
var _skip_hold := 0.0


func _init() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	G.main.ui(self)
	c = Control.new()
	c.size = Vector2(W, H)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	c.draw.connect(_draw_link)
	_portrait = Portrait.new()
	add_child(_portrait)
	_wave.resize(48)


func start(lines: Array, done: Callable) -> void:
	_lines = lines
	_done = done
	_i = 0
	_chars = 0.0
	_skip_hold = 0.0
	if lines.is_empty():
		active = false
		if done.is_valid():
			done.call()
		return
	active = true
	Snd.play("link_open", -5.0)
	Snd.duck(0.7)
	_set_speaker()


func _speaker() -> Dictionary:
	return Story.SPEAKERS.get(_lines[_i][0], {})


func _set_speaker() -> void:
	_portrait.set_look(_speaker().get("look", ""))


func _finish() -> void:
	active = false
	Snd.duck(0.0)
	Snd.play("link_close", -7.0)
	c.queue_redraw()
	if _done.is_valid():
		_done.call()


func _process(delta: float) -> void:
	if not active:
		return
	_t += delta
	var text: String = _lines[_i][1]
	var typing := _chars < text.length()
	if typing:
		_chars += delta * 46.0
		if int(_chars) / 3 != _blip:
			_blip = int(_chars) / 3
			Snd.play("blip", -14.0, 1.0 + (hash(String(_lines[_i][0])) % 5) * 0.06)
	_portrait.talking = typing
	for k in _wave.size():
		_wave[k] = lerpf(_wave[k], (randf() if typing else 0.04), delta * 14.0)
	if G.main and G.main.is_fading():
		c.queue_redraw()
		return
	if Input.is_action_pressed("pause"):
		_skip_hold += delta
		if _skip_hold > 0.6:
			_finish()
			return
	else:
		_skip_hold = 0.0
	if Input.is_action_just_pressed("menu_ok") or Input.is_action_just_pressed("fire"):
		if typing:
			_chars = text.length()
		else:
			_i += 1
			_chars = 0.0
			if _i >= _lines.size():
				_finish()
				return
			_set_speaker()
			Snd.play("ui_move", -12.0)
	c.queue_redraw()


func _draw_link() -> void:
	if not active:
		return
	var sp := _speaker()
	var y0 := 12.0 if top_layout else 166.0
	var r := Rect2(8, y0, 464, 84)
	G.draw_panel(c, r, G.C_PANEL, G.C_LINE, 0.94)
	# header strip
	c.draw_rect(Rect2(9, y0 + 1, 462, 13), Color(G.C_LINE, 0.25))
	G.draw_text(c, Vector2(84, y0 - 1), "SUBVOX", G.C_DIM)
	var col: Color = sp.get("color", G.C_TEXT)
	G.draw_text(c, Vector2(140, y0 - 1), String(sp.get("name", "")), col)
	for k in _wave.size():
		var hh := 1.0 + roundf(_wave[k] * 9.0)
		c.draw_rect(Rect2(360 + k * 2, y0 + 12 - hh, 1, hh), Color(col, 0.8))
	# portrait
	var pr := Rect2(14, y0 + 8, Portrait.W, Portrait.H)
	if sp.get("look", "") != "":
		c.draw_texture_rect(_portrait.get_texture(), pr, false)
	else:
		c.draw_rect(pr, G.C_BG)
		G.draw_text(c, pr.position + Vector2(pr.size.x * 0.5, 24), "NO", G.C_DIM, 1)
		G.draw_text(c, pr.position + Vector2(pr.size.x * 0.5, 38), "VISUAL", G.C_DIM, 1)
	for yy in range(0, Portrait.H, 2):
		c.draw_rect(Rect2(pr.position.x, pr.position.y + yy, pr.size.x, 1), Color(0, 0, 0, 0.2))
	var scan := fmod(_t * 40.0, Portrait.H + 20.0)
	if scan < Portrait.H:
		c.draw_rect(Rect2(pr.position.x, pr.position.y + scan, pr.size.x, 2), Color(1, 1, 1, 0.06))
	c.draw_rect(pr, col.darkened(0.2), false, 1.0)
	# text
	var text: String = _lines[_i][1]
	var lines := G.wrap(text, 382.0)
	var shown := int(_chars)
	var count := 0
	for i in mini(lines.size(), 4):
		var seg := lines[i]
		var take := clampi(shown - count, 0, seg.length())
		G.draw_text(c, Vector2(84, y0 + 16 + i * 16), seg.substr(0, take), G.C_TEXT)
		count += seg.length() + 1
	if _chars >= text.length() and fmod(_t, 0.8) < 0.5:
		c.draw_colored_polygon(PackedVector2Array([Vector2(456, y0 + 72), Vector2(464, y0 + 72), Vector2(460, y0 + 78)]), G.C_AMBER)
	G.draw_text(c, Vector2(470, y0 + 86), "%s NEXT   HOLD %s SKIP" % [G.glyph("menu_ok"), G.glyph("pause")], Color(G.C_DIM, 0.8), 2)
