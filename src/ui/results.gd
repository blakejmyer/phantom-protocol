extends Node
## Debrief: the score sheet after a stage, with rank and best-run tracking.

const W := 480.0
const H := 270.0

var _c: Control
var _t := 0.0
var _r := {}
var _menu: MenuList


func _ready() -> void:
	_r = G.last_result
	if _r.is_empty():
		# opened directly with --scene=results: show a representative sheet
		_r = {"stage": 3, "time": 412.0, "score": 8450, "rank": "A", "ghost": false, "par": 480.0, "ending": "",
			"difficulty": 1, "alerts": 1, "takedowns": 4, "kills": 1, "target": "alive", "shot_down": 0, "shots": 2, "damage": 18.0, "bodies": 0,
			"noises": 2, "dives": 3, "shards": 2, "shards_total": 3, "new_best": true, "retries": 0}
	var layer := CanvasLayer.new()
	G.main.ui(layer)
	add_child(layer)
	_c = Control.new()
	_c.size = Vector2(W, H)
	_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_c)
	_c.draw.connect(_draw)
	Snd.stop_ambience()
	Snd.music("briefing", "", "")
	_menu = MenuList.new()
	_menu.add("CONTINUE", func() -> void: G.after_stage(int(_r.get("stage", 1))))
	_menu.add("REPLAY STAGE", func() -> void: G.to_stage(int(_r.get("stage", 1))))
	_menu.add("TITLE", func() -> void: G.to_title())


func _process(delta: float) -> void:
	_t += delta
	_c.queue_redraw()
	if G.main.is_fading():
		return
	if _t > 2.2:
		_menu.update(delta)
	elif Input.is_action_just_pressed("menu_ok"):
		_t = 2.2


func _row(i: int, label: String, value: String, col := G.C_TEXT) -> void:
	if _t < 0.3 + i * 0.16:
		return
	var y := 62.0 + i * 17.0
	G.draw_text(_c, Vector2(28, y), label, G.C_DIM)
	G.draw_text(_c, Vector2(280, y), value, col, 2)


func _draw() -> void:
	_c.draw_rect(Rect2(0, 0, W, H), G.C_BG)
	for y in range(0, int(H), 16):
		_c.draw_rect(Rect2(0, y, W, 1), Color(G.C_LINE, 0.10))
	var id := int(_r.get("stage", 1))
	G.draw_text(_c, Vector2(28, 10), "DEBRIEF", G.C_DIM)
	G.draw_text(_c, Vector2(28, 26), "OPERATION " + String(Stages.TITLES[id]), G.C_AMBER, 0, 32 if String(Stages.TITLES[id]).length() < 14 else 16)
	_c.draw_rect(Rect2(28, 58, 424, 1), G.C_LINE)
	var par := float(_r.get("par", 0.0))
	var time := float(_r.get("time", 0.0))
	_row(0, "TIME / PAR", "%s / %s" % [G.fmt_time(time), G.fmt_time(par)], G.C_TEXT if time <= par else G.C_AMBER)
	var tg := String(_r.get("target", ""))
	var tname := String(Stages.get_data(id).get("target", {}).get("name", "TARGET")).to_upper()
	if tg == "alive":
		_row(1, tname, "READ ALIVE  +800", G.C_TEAL)
	elif tg == "dead":
		_row(1, tname, "READ SEDATED  -1500", G.C_RED)
	else:
		_row(1, "TARGET", "-", G.C_DIM)
	_row(2, "ALERTS", str(int(_r.get("alerts", 0))), G.C_TEXT if int(_r.get("alerts", 0)) == 0 else G.C_RED)
	var darted := int(_r.get("shot_down", 0))
	_row(3, "TAKEDOWNS / DARTED", "%d / %d" % [int(_r.get("takedowns", 0)), darted], G.C_TEXT if darted == 0 else G.C_AMBER)
	_row(4, "SHOTS FIRED", str(int(_r.get("shots", 0))))
	_row(5, "DAMAGE TAKEN", str(int(_r.get("damage", 0.0))))
	_row(6, "RETRIES", str(int(_r.get("deaths", 0))))
	_row(7, "SHARDS", "%d / %d" % [int(_r.get("shards", 0)), int(_r.get("shards_total", 0))], Color("8fc4ea"))
	_row(8, "DIFFICULTY", G.DIFF_NAMES[int(_r.get("difficulty", 1))], G.C_DIM)
	if _t > 1.9:
		_c.draw_rect(Rect2(28, 218, 252, 1), G.C_LINE)
		G.draw_text(_c, Vector2(28, 222), "SCORE", G.C_DIM)
		G.draw_text(_c, Vector2(280, 222), str(int(_r.get("score", 0))), G.C_TEXT, 2)
		if _r.get("ghost", false):
			G.draw_text(_c, Vector2(28, 240), "GHOST: NEVER SEEN, NO ONE TOUCHED", G.C_TEAL)
		elif int(_r.get("alerts", 0)) == 0:
			G.draw_text(_c, Vector2(28, 240), "CLEAN: NO ALERTS", G.C_TEAL)
	if _t > 2.2:
		var rank: String = _r.get("rank", "D")
		var rc: Color = {"S": G.C_AMBER, "A": G.C_TEAL, "B": G.C_GREEN, "C": G.C_TEXT, "D": G.C_DIM}.get(rank, G.C_TEXT)
		var pulse := maxf(0.0, 1.0 - (_t - 2.2) * 3.0)
		var r := Rect2(312, 64, 140, 92).grow(pulse * 8.0)
		G.draw_panel(_c, r, G.C_PANEL, rc)
		G.draw_text(_c, Vector2(382, 66), "RANK", G.C_DIM, 1)
		G.draw_text(_c, Vector2(382, 84), rank, rc, 1, 64)
		if _r.get("new_best", false):
			G.draw_text(_c, Vector2(382, 160), "NEW BEST", G.C_AMBER, 1)
		_menu.draw(_c, Vector2(328, 186), 120)
