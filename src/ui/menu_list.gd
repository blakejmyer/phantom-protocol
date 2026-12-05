class_name MenuList
extends RefCounted
## A vertical menu driven by the menu_* actions, drawn by its owner.
## Items can be plain actions or settings with a value and left/right adjust.

var items: Array = []
var sel := 0
var title := ""
var on_back := Callable()
var _repeat := 0.0


func add(label: String, ok := Callable(), value := Callable(), adjust := Callable()) -> Dictionary:
	var it := {"label": label, "ok": ok, "value": value, "adjust": adjust, "enabled": true, "note": ""}
	items.append(it)
	return it


func clear() -> void:
	items.clear()
	sel = 0


func _move(d: int) -> void:
	if items.is_empty():
		return
	for _i in items.size():
		sel = posmod(sel + d, items.size())
		if items[sel]["enabled"]:
			break
	Snd.play("ui_move", -10.0)


func update(delta: float) -> void:
	if items.is_empty():
		return
	if not items[sel]["enabled"]:
		_move(1)
	var dir := 0
	if Input.is_action_just_pressed("menu_down"):
		dir = 1
		_repeat = 0.35
	elif Input.is_action_just_pressed("menu_up"):
		dir = -1
		_repeat = 0.35
	elif Input.is_action_pressed("menu_down") or Input.is_action_pressed("menu_up"):
		_repeat -= delta
		if _repeat <= 0.0:
			_repeat = 0.11
			dir = 1 if Input.is_action_pressed("menu_down") else -1
	if dir != 0:
		_move(dir)
	var it: Dictionary = items[sel]
	if it["adjust"].is_valid():
		if Input.is_action_just_pressed("menu_left"):
			it["adjust"].call(-1)
			Snd.play("ui_move", -10.0)
		elif Input.is_action_just_pressed("menu_right"):
			it["adjust"].call(1)
			Snd.play("ui_move", -10.0)
	if Input.is_action_just_pressed("menu_ok"):
		if it["ok"].is_valid():
			Snd.play("ui_ok", -6.0)
			it["ok"].call()
		elif it["adjust"].is_valid():
			it["adjust"].call(1)
			Snd.play("ui_move", -10.0)
	elif Input.is_action_just_pressed("menu_back") and on_back.is_valid():
		Snd.play("ui_back", -6.0)
		on_back.call()


var font_size := 16


func draw(ci: CanvasItem, pos: Vector2, width: float, line_h := 18.0, max_rows := 12) -> void:
	var y := pos.y
	if title != "":
		G.draw_text(ci, Vector2(pos.x, y), title, G.C_DIM)
		ci.draw_rect(Rect2(pos.x, y + 18, width, 1), G.C_LINE)
		y += 24
	var first := clampi(sel - max_rows + 3, 0, maxi(items.size() - max_rows, 0))
	var t := Time.get_ticks_msec() / 1000.0
	for i in range(first, mini(items.size(), first + max_rows)):
		var it: Dictionary = items[i]
		var col := G.C_TEXT
		if not it["enabled"]:
			col = Color(G.C_DIM, 0.5)
		if i == sel:
			col = G.C_AMBER
			ci.draw_rect(Rect2(pos.x - 4, y, width + 8, line_h - 1), Color(G.C_LINE, 0.28))
			var bx := pos.x - 10 + sin(t * 6.0) * 1.5
			ci.draw_rect(Rect2(bx, y + line_h * 0.5 - 2.5, 3, 3), G.C_AMBER)
		G.draw_text(ci, Vector2(pos.x, y), it["label"], col, 0, font_size)
		if it["value"].is_valid():
			var v: String = it["value"].call()
			if i == sel and it["adjust"].is_valid():
				v = "< " + v + " >"
			G.draw_text(ci, Vector2(pos.x + width, y), v, col, 2, font_size)
		y += line_h
	if first > 0:
		G.draw_text(ci, Vector2(pos.x + width * 0.5, pos.y + (24 if title != "" else 0) - 12), "^", G.C_DIM, 1)
	if first + max_rows < items.size():
		G.draw_text(ci, Vector2(pos.x + width * 0.5, y - 4), "v", G.C_DIM, 1)
