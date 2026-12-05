extends Node
## Title screen: the city in the rain behind the logo, and the main menu with
## stage select, the shard archive and options.

const W := 480.0
const H := 270.0

var _ride: CityFlyover
var _c: Control
var _menu: MenuList
var _sub: MenuList = null
var _mode := "main"     # main | stages | archive | options | confirm
var _t := 0.0
var _zoom_t := 0.0
var _zoom_then := Callable()
var _shot := 0
var _shot_t := 0.0
var _archive_sel := 0
var _shots := [
	{"stage": 1, "from": [4, 13], "to": [32, 13], "time": 40.0, "dist": 15.0, "pitch": 0.55},
	{"stage": 1, "from": [36, 4], "to": [36, 19], "time": 30.0, "dist": 13.0, "pitch": 0.6},
	{"stage": 1, "from": [24, 6], "to": [14, 6], "time": 30.0, "dist": 13.0, "pitch": 0.6},
]


func _ready() -> void:
	_ride = CityFlyover.new()
	add_child(_ride)
	var layer := CanvasLayer.new()
	layer.layer = 10
	G.main.ui(layer)
	add_child(layer)
	_c = Control.new()
	_c.size = Vector2(W, H)
	_c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_c)
	_c.draw.connect(_draw)
	Snd.stop_ambience()
	Snd.ambience("city", 0.45)
	Snd.ambience("train", 0.16)
	Snd.music("title", "", "")
	_build_main()


func _exit_tree() -> void:
	Snd.stop_ambience()


func _has_progress() -> bool:
	return int(G.save["unlocked"]) > 1 or not G.save["best"].is_empty()


func _build_main() -> void:
	_mode = "main"
	_sub = null
	_menu = MenuList.new()
	if _has_progress():
		_menu.add("CONTINUE", func() -> void:
			_zoom(func() -> void:
				G.flow = {"stage": int(G.save["unlocked"]), "story": true}
				G.to_hub(int(G.save["unlocked"]), false, _take_city())))
	_menu.add("NEW GAME", func() -> void:
		if _has_progress():
			_confirm_new()
		else:
			_zoom(func() -> void: G.new_game(_take_city())))
	if _has_progress():
		_menu.add("STAGE SELECT", _open_stages)
	_menu.add("VR MISSIONS", _open_vr)
	_menu.add("ARCHIVE", func() -> void:
		_mode = "archive"
		_archive_sel = 0)
	_menu.add("OPTIONS", func() -> void:
		_mode = "options"
		_sub = Options.build(_build_main))
	_menu.add("QUIT", func() -> void: get_tree().quit())


func _confirm_new() -> void:
	_mode = "confirm"
	_sub = MenuList.new()
	_sub.title = "START OVER? STAGE RECORDS ARE KEPT."
	_sub.add("BEGIN A NEW GAME", func() -> void: _zoom(func() -> void: G.new_game(_take_city())))
	_sub.add("CANCEL", _build_main)
	_sub.on_back = _build_main


## Push in on the van, then run `then` (which swaps to the hub without a cut).
func _zoom(then: Callable) -> void:
	_mode = "zoom"
	_sub = null
	_zoom_t = 0.0
	_zoom_then = then
	_ride.close = true
	Snd.play("ui_ok", -4.0)


func _take_city() -> Node:
	var c := _ride
	remove_child(c)
	_ride = null
	return c


func _open_vr() -> void:
	_mode = "confirm"
	_sub = MenuList.new()
	_sub.title = "VR MISSIONS"
	_sub.add("TRAINING DECK", func() -> void:
		G.flow = {"stage": 0, "story": false}
		G.to_stage(0))
	_sub.add("PURSUIT DRILL", func() -> void:
		G.flow = {"stage": 0, "story": false}
		G.to_hub(0, true))
	_sub.add("BACK", _build_main)
	_sub.on_back = _build_main


func _open_stages() -> void:
	_mode = "stages"
	_sub = MenuList.new()
	_sub.title = "STAGE SELECT"
	for i in range(1, G.STAGE_COUNT + 1):
		var id := i
		var open := i <= int(G.save["unlocked"])
		var it := _sub.add("%d  %s" % [i, Stages.TITLES[i] if open else "- - - - - -"], func() -> void:
			G.flow = {"stage": id, "story": false}
			G.to_hub(id), func() -> String:
				var b: Dictionary = G.save["best"].get(str(id), {})
				return ("RANK %s" % b.get("rank", "-")) if not b.is_empty() else "")
		it["enabled"] = open
	_sub.add("BACK", _build_main)
	_sub.on_back = _build_main


func _process(delta: float) -> void:
	_t += delta
	_shot_t += delta
	_c.queue_redraw()
	if G.main.is_fading():
		return
	if G.debug.has("newgame") and _mode == "main" and _t > 2.0:
		_zoom(func() -> void: G.new_game(_take_city()))    # debug: exercise the push-in
	if _mode == "zoom":
		_zoom_t += delta
		if _zoom_t > (0.3 if G.debug.has("campaign") else 2.6) and _zoom_then.is_valid():
			var f := _zoom_then
			_zoom_then = Callable()
			f.call()
		return
	if _mode == "archive":
		var ids := Story.SHARDS.keys()
		if Input.is_action_just_pressed("menu_down"):
			_archive_sel = posmod(_archive_sel + 1, ids.size())
			Snd.play("ui_move", -10.0)
		elif Input.is_action_just_pressed("menu_up"):
			_archive_sel = posmod(_archive_sel - 1, ids.size())
			Snd.play("ui_move", -10.0)
		elif Input.is_action_just_pressed("menu_back") or Input.is_action_just_pressed("menu_ok"):
			Snd.play("ui_back", -6.0)
			_build_main()
	elif _sub:
		_sub.update(delta)
	else:
		_menu.update(delta)


func _draw() -> void:
	if _mode == "zoom":
		# everything slides away as the camera goes in
		var a := clampf(1.0 - _zoom_t / 0.6, 0.0, 1.0)
		_c.draw_rect(Rect2(0, 0, W, 22), Color(0, 0, 0, 0.55 * a))
		_c.draw_rect(Rect2(0, H - 24, W, 24), Color(0, 0, 0, 0.55 * a))
		return
	# vignette bands so text always reads over the scene
	_c.draw_rect(Rect2(0, 0, W, 22), Color(0, 0, 0, 0.55))
	_c.draw_rect(Rect2(0, H - 24, W, 24), Color(0, 0, 0, 0.55))
	if _mode == "main" or _mode == "confirm":
		# a soft plate behind the logo so it reads over a bright sky
		_c.draw_rect(Rect2(18, 44, 220, 100), Color(0.02, 0.05, 0.06, 0.55))
	if _mode == "main" or _mode == "confirm":
		_draw_logo()
	match _mode:
		"main":
			G.draw_panel(_c, Rect2(26, 150, 150, 14 + _menu.items.size() * 18.0), G.C_PANEL, G.C_LINE, 0.8)
			_menu.draw(_c, Vector2(44, 156), 118)
		"confirm":
			G.draw_panel(_c, Rect2(26, 150, 300, 80), G.C_PANEL, G.C_AMBER, 0.9)
			_sub.draw(_c, Vector2(44, 156), 264)
		"stages":
			G.draw_panel(_c, Rect2(60, 34, 360, 208), G.C_PANEL, G.C_LINE, 0.9)
			_sub.draw(_c, Vector2(80, 42), 320, 18, 10)
		"options":
			G.draw_panel(_c, Rect2(90, 22, 300, 228), G.C_PANEL, G.C_LINE, 0.92)
			_sub.draw(_c, Vector2(108, 30), 264, 17, 11)
		"archive":
			_draw_archive()
	G.draw_text(_c, Vector2(8, H - 20), "%s SELECT   %s BACK" % [G.glyph("menu_ok"), G.glyph("menu_back")], G.C_DIM)
	G.draw_text(_c, Vector2(W - 8, H - 20), "v1.0", Color(G.C_DIM, 0.7), 2)


func _draw_logo() -> void:
	var y := 54.0
	# ghosted second strike, like a misregistered print
	var gl := sin(_t * 0.9) * 1.5
	G.draw_text(_c, Vector2(28 + gl, y + 1), "PHANTOM", Color(G.C_TEAL, 0.35), 0, 32)
	G.draw_text(_c, Vector2(28, y), "PHANTOM", G.C_TEXT, 0, 32)
	G.draw_text(_c, Vector2(28 - gl, y + 31), "PROTOCOL", Color(G.C_AMBER, 0.3), 0, 32)
	G.draw_text(_c, Vector2(28, y + 30), "PROTOCOL", G.C_TEXT, 0, 32)
	_c.draw_rect(Rect2(28, y + 66, 196, 1), G.C_AMBER)
	G.draw_text(_c, Vector2(28, y + 70), "ファントム・プロトコル", G.C_DIM)
	G.draw_text(_c, Vector2(W - 10, 3), "TACTICAL STEALTH OPERATION", Color(G.C_TEXT, 0.8), 2)


func _draw_archive() -> void:
	G.draw_panel(_c, Rect2(20, 30, 440, 214), G.C_PANEL, G.C_LINE, 0.92)
	var ids := Story.SHARDS.keys()
	var have: Array = G.save["shards"]
	G.draw_text(_c, Vector2(32, 34), "ARCHIVE - MEMORY SHARDS  %d / %d" % [have.size(), ids.size()], G.C_DIM)
	var endings: Array = G.save["endings"]
	G.draw_text(_c, Vector2(448, 34), "ENDINGS %d / 3" % endings.size(), G.C_DIM, 2)
	_c.draw_rect(Rect2(32, 52, 416, 1), G.C_LINE)
	var first := clampi(_archive_sel - 4, 0, maxi(ids.size() - 10, 0))
	for i in range(first, mini(ids.size(), first + 10)):
		var id: String = ids[i]
		var got := have.has(id)
		var y := 58.0 + (i - first) * 18.0
		var col := G.C_AMBER if i == _archive_sel else (G.C_TEXT if got else Color(G.C_DIM, 0.6))
		if i == _archive_sel:
			_c.draw_rect(Rect2(28, y, 170, 17), Color(G.C_LINE, 0.28))
		G.draw_text(_c, Vector2(32, y), "%s  %s" % [id.to_upper(), String(Story.SHARDS[id]["title"]) if got else "- - -"], col)
	_c.draw_rect(Rect2(204, 58, 1, 178), G.C_LINE)
	var sid: String = ids[_archive_sel]
	if have.has(sid):
		var sh: Dictionary = Story.SHARDS[sid]
		G.draw_text(_c, Vector2(214, 58), String(sh["title"]), Color("8fc4ea"))
		var lines := G.wrap(String(sh["text"]), 232.0)
		for i in mini(lines.size(), 9):
			G.draw_text(_c, Vector2(214, 80 + i * 16), lines[i], G.C_TEXT)
	else:
		G.draw_text(_c, Vector2(214, 58), "NOT RECOVERED", G.C_DIM)
		G.draw_text(_c, Vector2(214, 80), "Stage %s" % sid.substr(0, 1), G.C_DIM)
