extends Node
## Story sequences: letterboxed camera moves over the stage sets with typed
## narration and dialogue. Confirm advances, hold Pause to skip.

const W := 480.0
const H := 270.0

var _id := ""
var _done := Callable()
var _shots: Array = []
var _shot := -1
var _line := 0
var _chars := 0.0
var _hold := 0.0
var _t := 0.0
var _skip := 0.0
var _dio: CityFlyover
var _c: Control
var _portrait: Portrait
var _finished := false
var _music := "briefing"


func has_scene(id: String) -> bool:
	return Story.CUTSCENES.has(id)


func setup(id: String, done: Callable) -> void:
	_id = id
	_done = done
	_shots = Story.CUTSCENES.get(id, [])
	if id.begins_with("ending"):
		_music = "ending"
	elif id == "prologue":
		_music = "title"


func _ready() -> void:
	_dio = CityFlyover.new()   # the van on the expressway, a new angle per beat
	add_child(_dio)
	var layer := CanvasLayer.new()
	layer.layer = 10
	G.main.ui(layer)
	add_child(layer)
	_c = Control.new()
	_c.size = Vector2(W, H)
	_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_c)
	_c.draw.connect(_draw)
	_portrait = Portrait.new()
	add_child(_portrait)
	Snd.stop_ambience()
	Snd.music(_music, "", "")
	_next_shot()


func _next_shot() -> void:
	_shot += 1
	if _shot >= _shots.size():
		_finish()
		return
	_line = 0
	_chars = 0.0
	_hold = 0.0
	if _shot > 0:
		_dio._next_shot()
	_set_speaker()


func _lines() -> Array:
	return _shots[_shot].get("lines", [])


func _set_speaker() -> void:
	var ls := _lines()
	if _line < ls.size():
		_portrait.set_look(Story.SPEAKERS.get(ls[_line][0], {}).get("look", ""))


func _finish() -> void:
	if _finished:
		return
	_finished = true
	if _done.is_valid():
		_done.call()


func _process(delta: float) -> void:
	_t += delta
	_c.queue_redraw()
	if _finished or _shot < 0 or _shot >= _shots.size() or G.main.is_fading():
		return
	if Input.is_action_pressed("pause"):
		_skip += delta
		if _skip > 0.7:
			_finish()
			return
	else:
		_skip = 0.0
	var ls := _lines()
	if _line >= ls.size():
		_next_shot()
		return
	var text: String = ls[_line][1]
	var typing := _chars < text.length()
	_portrait.talking = typing and String(ls[_line][0]) != "nar"
	if typing:
		var before := int(_chars)
		_chars += delta * 38.0
		if int(_chars) / 3 != before / 3:
			Snd.play("blip", -18.0, 0.9)
	else:
		_hold += delta
	var ok := Input.is_action_just_pressed("menu_ok") or Input.is_action_just_pressed("fire")
	if ok and typing:
		_chars = text.length()
	elif ok or _hold > 2.6 + text.length() * 0.035:
		_line += 1
		_chars = 0.0
		_hold = 0.0
		_set_speaker()


func _draw() -> void:
	_c.draw_rect(Rect2(0, 0, W, 34), Color.BLACK)
	_c.draw_rect(Rect2(0, H - 74, W, 74), Color.BLACK)
	if _finished or _shot < 0 or _shot >= _shots.size():
		return
	var ls := _lines()
	if _line < ls.size():
		var who: String = ls[_line][0]
		var sp: Dictionary = Story.SPEAKERS.get(who, {})
		var text: String = ls[_line][1]
		var x := 30.0
		var width := 420.0
		var col: Color = sp.get("color", G.C_TEXT)
		if sp.get("look", "") != "":
			var pr := Rect2(24, H - 70, 52, 60)
			_c.draw_texture_rect_region(_portrait.get_texture(), pr, Portrait.src(Rect2(4, 4, 52, 60)))
			for yy in range(0, 60, 2):
				_c.draw_rect(Rect2(pr.position.x, pr.position.y + yy, pr.size.x, 1), Color(0, 0, 0, 0.22))
			_c.draw_rect(pr, col.darkened(0.3), false, 1.0)
			x = 86.0
			width = 370.0
			G.draw_text(_c, Vector2(x, H - 72), String(sp.get("name", "")), col)
		var lines := G.wrap(text, width)
		var shown := int(_chars)
		var count := 0
		var y0 := H - 56.0 if sp.get("look", "") != "" else H - 64.0
		for i in mini(lines.size(), 4):
			var seg := lines[i]
			var take := clampi(shown - count, 0, seg.length())
			var tc := G.C_TEXT if who != "nar" else Color("d9dccf")
			if sp.get("look", "") == "":
				G.draw_text(_c, Vector2(W * 0.5 - G.text_w(seg) * 0.5, y0 + i * 16), seg.substr(0, take), tc)
			else:
				G.draw_text(_c, Vector2(x, y0 + i * 16), seg.substr(0, take), tc)
			count += seg.length() + 1
	G.draw_text(_c, Vector2(W - 8, 16), "HOLD %s TO SKIP" % G.glyph("pause"), Color(G.C_DIM, 0.6), 2)
	if _skip > 0.0:
		_c.draw_rect(Rect2(W - 108, 32, 100.0 * clampf(_skip / 0.7, 0.0, 1.0), 1), G.C_AMBER)
