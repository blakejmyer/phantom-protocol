extends Node
## Mission briefing: a tactical plot of the stage map with the intel card,
## and the SUBVOX conversation that sets the mission up.

const W := 480.0
const H := 270.0

var id := 1
var _data := {}
var _c: Control
var _link: Link
var _t := 0.0
var _ready_go := false
var _map_tex: ImageTexture
var _map_size := Vector2.ZERO
var _marks: Array = []


func setup(stage_id: int) -> void:
	id = stage_id


func _ready() -> void:
	_data = Stages.get_data(id)
	var layer := CanvasLayer.new()
	layer.layer = 5
	G.main.ui(layer)
	add_child(layer)
	_c = Control.new()
	_c.size = Vector2(W, H)
	_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_c)
	_c.draw.connect(_draw)
	_build_map()
	_link = Link.new()
	add_child(_link)
	Snd.stop_ambience()
	Snd.music("briefing", "", "")
	var b: Dictionary = Story.BRIEFINGS.get(id, {})
	_link.start.call_deferred(b.get("lines", []), func() -> void: _ready_go = true)


## Plot the tile map as a small schematic image.
func _build_map() -> void:
	var rows: Array = _data["map"]
	var h := rows.size()
	var w := 0
	for r in rows:
		w = maxi(w, (String(r).length() + 1) / 2)
	var s := clampi(mini(int(226.0 / w), int(118.0 / h)), 2, 6)
	var img := Image.create(w * s, h * s, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in h:
		var row := String(rows[y]).rpad(w * 2)
		for x in w:
			var cls := Level._class_of(row[x * 2])
			var col := Color(0, 0, 0, 0)
			match cls:
				Level.C_WALL:
					col = Color(G.C_TEAL, 0.55)
				Level.C_OPEN, Level.C_DOOR, Level.C_VENT:
					col = Color(G.C_TEAL, 0.10)
				Level.C_LOW:
					col = Color(G.C_TEAL, 0.28)
				Level.C_GLASS:
					col = Color(0.6, 0.9, 1.0, 0.4)
				Level.C_PIT:
					col = Color(0.2, 0.4, 0.6, 0.25)
			if col.a > 0.0:
				img.fill_rect(Rect2i(x * s, y * s, s, s), col)
				if cls == Level.C_WALL and s >= 3:
					img.fill_rect(Rect2i(x * s, y * s, s - 1, s - 1), Color(G.C_TEAL, 0.38))
	_map_tex = ImageTexture.create_from_image(img)
	_map_size = Vector2(w * s, h * s)
	var pts: Dictionary = _data.get("points", {})
	for o in _data.get("objectives", []):
		var at: Variant = o.get("at", null)
		var p := Vector2.ZERO
		if at is String and pts.has(at):
			p = Vector2(pts[at][0], pts[at][1])
		elif at is Array:
			p = Vector2(at[0], at[1])
		else:
			continue
		_marks.append({"p": (p + Vector2(0.5, 0.5)) * s, "exit": o.get("kind", "") == "exit"})
	var st: Variant = _data.get("start", null)
	if st is String and pts.has(st):
		_marks.append({"p": (Vector2(pts[st][0], pts[st][1]) + Vector2(0.5, 0.5)) * s, "start": true})


func _process(delta: float) -> void:
	_t += delta
	_c.queue_redraw()
	if G.main.is_fading() or not _ready_go:
		return
	if Input.is_action_just_pressed("menu_ok"):
		Snd.play("ui_ok", -4.0)
		_ready_go = false
		G.to_stage(id)
	elif Input.is_action_just_pressed("menu_back"):
		Snd.play("ui_back", -6.0)
		_ready_go = false
		G.to_title()


func _draw() -> void:
	_c.draw_rect(Rect2(0, 0, W, H), G.C_BG)
	# faint grid
	for x in range(0, int(W), 16):
		_c.draw_rect(Rect2(x, 0, 1, H), Color(G.C_LINE, 0.10))
	for y in range(0, int(H), 16):
		_c.draw_rect(Rect2(0, y, W, 1), Color(G.C_LINE, 0.10))
	G.draw_text(_c, Vector2(12, 6), "OPERATION", G.C_DIM)
	G.draw_text(_c, Vector2(92, 6), String(_data.get("code", "")), G.C_AMBER)
	G.draw_text(_c, Vector2(W - 12, 6), "STAGE %d / %d" % [id, G.STAGE_COUNT], G.C_DIM, 2)
	_c.draw_rect(Rect2(12, 25, W - 24, 1), G.C_LINE)
	G.draw_text(_c, Vector2(12, 28), String(_data.get("place", "")), G.C_TEXT)
	G.draw_text(_c, Vector2(W - 12, 28), String(_data.get("time", "")) + " JST", G.C_DIM, 2)
	# map plot
	var area := Rect2(12, 48, 234, 124)
	G.draw_panel(_c, area, Color(G.C_PANEL, 1.0), G.C_LINE, 0.7)
	var org := (area.position + (area.size - _map_size) * 0.5).round()
	var reveal := clampf(_t / 1.2, 0.0, 1.0)
	_c.draw_texture_rect_region(_map_tex, Rect2(org, Vector2(_map_size.x, _map_size.y * reveal)), Rect2(0, 0, _map_size.x, _map_size.y * reveal))
	var sweep := fmod(_t * 60.0, _map_size.x + 60.0)
	if sweep < _map_size.x:
		_c.draw_rect(Rect2(org.x + sweep, org.y, 1, _map_size.y), Color(G.C_TEAL, 0.35))
	if reveal >= 1.0:
		for mk in _marks:
			var p: Vector2 = org + mk["p"]
			if mk.get("start", false):
				_c.draw_rect(Rect2(p.x - 2, p.y - 2, 5, 5), G.C_GREEN)
				G.draw_text(_c, p + Vector2(5, -8), "IN", G.C_GREEN)
			else:
				var col := G.C_GREEN if mk.get("exit", false) else G.C_AMBER
				if fmod(_t, 0.8) < 0.5:
					_c.draw_rect(Rect2(p.x - 2, p.y - 2, 5, 5), col)
				_c.draw_rect(Rect2(p.x - 4, p.y - 4, 9, 9), col, false, 1.0)
	# intel card
	var b: Dictionary = Story.BRIEFINGS.get(id, {})
	G.draw_text(_c, Vector2(256, 46), "INTEL", G.C_DIM)
	_c.draw_rect(Rect2(256, 63, 212, 1), G.C_LINE)
	var y := 66.0
	for line in b.get("intel", []):
		_c.draw_rect(Rect2(257, y + 6, 3, 3), G.C_AMBER)
		for l in G.wrap(String(line), 200.0):
			G.draw_text(_c, Vector2(266, y), l, G.C_TEXT)
			y += 14
		y += 2
	if _ready_go:
		var r := Rect2(100, 196, 280, 48)
		G.draw_panel(_c, r, G.C_PANEL, G.C_AMBER)
		if fmod(_t, 1.0) < 0.7:
			G.draw_text(_c, Vector2(240, 200), "%s  BEGIN MISSION" % G.glyph("menu_ok"), G.C_AMBER, 1)
		G.draw_text(_c, Vector2(240, 220), "%s  ABORT TO TITLE" % G.glyph("menu_back"), G.C_DIM, 1)
