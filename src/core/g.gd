extends Node
## Global game state: settings, save data, input map, scene flow.
## Registered as the autoload "G".

const SCREEN := Vector2i(480, 270)
const TILE := 2.0
const SAVE_PATH := "user://save.json"
const VERSION := "0.1.0"
const STAGE_COUNT := 8

# Palette shared by UI code.
# Minimal technical readout: white on black, greys for rank, red only for danger.
const C_BG := Color("000000")
const C_PANEL := Color("000000")
const C_LINE := Color("5c5c5c")
const C_TEXT := Color("dcdcdc")
const C_DIM := Color("8c8c8c")
const C_TEAL := Color("f2f2f2")
const C_AMBER := Color("ffffff")
const C_RED := Color("ff4a3d")
const C_GREEN := Color("c8c8c8")

var main: Node = null
var font: FontFile = null       # bitmap face, for signs in the 3D world
var ui_font: FontVariation = null
var ui_bold: FontVariation = null
var mouse_pos := Vector2(240, 135)
var mouse_rel := Vector2.ZERO   # motion since the player last consumed it
var mouse_active := false
var pad := false
var rng := RandomNumberGenerator.new()
var debug := {}

var settings := {
	"master": 8, "music": 7, "sfx": 8,
	"fullscreen": true,
	"filter": 1,          # 0 off, 1 soft analog, 2 CRT
	"link_tint": 0,       # colour of the link portraits (Portrait.TINTS)
	"wobble": true,       # PS1 vertex snapping
	"shake": true,
	"vibration": true,
	"difficulty": 1,      # 0 easy, 1 normal, 2 hard
	"hints": true,
	"zoom": 2,            # camera closeness in levels: index into ZOOMS
	"tilt": 1,            # camera pitch in levels: index into TILTS
	"aim_view": 0,        # 0 top-down, 1 over the shoulder while aiming
	"binds": {},          # action -> {"key": keycode, "pad": button}
}

var save := {
	"unlocked": 1,
	"best": {},           # stage id (string) -> result dict
	"shards": [],         # collected lore shard ids
	"endings": [],
	"seen_intro": false,
}

# Flow: which stage is being played and whether story scenes are shown.
var flow := {"stage": 1, "story": true}
var suit := 0               # suit pattern carried between stages
var ambushed := {}          # stages whose pursuit has already been played this session
# State carried between a stage and its results screen.
var last_result := {}
var play_intro := false     # the next hub opens with the opening crawl

const ZOOMS := [1.0, 1.15, 1.3, 1.5, 1.75]
const TILTS := [1.10, 0.92, 0.78]
const TILT_NAMES := ["TOP-DOWN", "TILTED", "LOW"]
const DIFF_NAMES := ["RECRUIT", "OPERATIVE", "PHANTOM"]


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	rng.randomize()
	_parse_args()
	_setup_input()
	load_all()
	_apply_binds()
	# pixel-exact bitmap bake of DotGothic16 (see tools/make_font.py)
	font = load("res://assets/fonts/dotgothic16.fnt")
	font.fixed_size_scale_mode = TextServer.FIXED_SIZE_SCALE_INTEGER_ONLY
	# interface text: an outline face, rasterised at the window's resolution
	var jp: FontFile = load("res://assets/fonts/DotGothic16-Regular.ttf")
	ui_font = _face("res://assets/fonts/IBMPlexMono-Regular.ttf", jp)
	ui_bold = _face("res://assets/fonts/IBMPlexMono-Medium.ttf", jp)


func _face(path: String, fallback: FontFile) -> FontVariation:
	var f: FontFile = load(path)
	f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	f.hinting = TextServer.HINTING_NONE
	f.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_DISABLED
	f.fallbacks = [fallback]
	var v := FontVariation.new()
	v.base_font = f
	return v


## Interface text is set a little smaller than its nominal size so the
## outline face keeps the line widths the layouts were built around.
func _fs(size: int) -> int:
	return int(round(size * 0.72))


func _parse_args() -> void:
	for a in OS.get_cmdline_user_args():
		var s := String(a).trim_prefix("--")
		var kv := s.split("=", true, 1)
		debug[kv[0]] = kv[1] if kv.size() > 1 else "1"
	if debug.has("campaign"):
		# automated end-to-end run of the whole story (tools/validate.sh)
		for k in ["bot", "god", "botstay", "nosave"]:
			debug[k] = "1"


# ---------------------------------------------------------------- input ----

const ACTIONS := {
	# name: [label, default key, default pad button (or -1)]
	"interact": ["Interact / Takedown", KEY_E, JOY_BUTTON_A],
	"crouch": ["Crouch", KEY_C, JOY_BUTTON_RIGHT_STICK],
	"roll": ["Roll / hold to sprint", KEY_V, JOY_BUTTON_B],
	"knock": ["Knock on wall (lure)", KEY_Q, JOY_BUTTON_X],
	"camo": ["Optical camo", KEY_SPACE, JOY_BUTTON_Y],
	"hack": ["Plug in / hack", KEY_F, JOY_BUTTON_RIGHT_SHOULDER],
	"heal": ["Repair gel", KEY_R, JOY_BUTTON_LEFT_STICK],
	"dash": ["Time dash (hold to mark)", KEY_X, JOY_BUTTON_LEFT_SHOULDER],
	"sneak": ["Walk (hold)", KEY_SHIFT, -1],
	"pause": ["Pause", KEY_ESCAPE, JOY_BUTTON_START],
	"intel": ["Objectives", KEY_TAB, JOY_BUTTON_BACK],
}


func _key(code: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.physical_keycode = code as Key
	return e


func _btn(b: int) -> InputEventJoypadButton:
	var e := InputEventJoypadButton.new()
	e.button_index = b as JoyButton
	return e


func _axis(a: int, v: float) -> InputEventJoypadMotion:
	var e := InputEventJoypadMotion.new()
	e.axis = a as JoyAxis
	e.axis_value = v
	return e


func _mouse(b: int) -> InputEventMouseButton:
	var e := InputEventMouseButton.new()
	e.button_index = b as MouseButton
	return e


func _act(name: String, events: Array, deadzone := 0.3) -> void:
	if InputMap.has_action(name):
		InputMap.erase_action(name)
	InputMap.add_action(name, deadzone)
	for e in events:
		InputMap.action_add_event(name, e)


func _setup_input() -> void:
	_act("move_left", [_key(KEY_A), _key(KEY_LEFT), _axis(JOY_AXIS_LEFT_X, -1.0)], 0.18)
	_act("move_right", [_key(KEY_D), _key(KEY_RIGHT), _axis(JOY_AXIS_LEFT_X, 1.0)], 0.18)
	_act("move_up", [_key(KEY_W), _key(KEY_UP), _axis(JOY_AXIS_LEFT_Y, -1.0)], 0.18)
	_act("move_down", [_key(KEY_S), _key(KEY_DOWN), _axis(JOY_AXIS_LEFT_Y, 1.0)], 0.18)
	_act("aim_left", [_axis(JOY_AXIS_RIGHT_X, -1.0)], 0.25)
	_act("aim_right", [_axis(JOY_AXIS_RIGHT_X, 1.0)], 0.25)
	_act("aim_up", [_axis(JOY_AXIS_RIGHT_Y, -1.0)], 0.25)
	_act("aim_down", [_axis(JOY_AXIS_RIGHT_Y, 1.0)], 0.25)
	_act("aim", [_mouse(MOUSE_BUTTON_RIGHT), _key(KEY_K), _axis(JOY_AXIS_TRIGGER_LEFT, 1.0)], 0.4)
	_act("fire", [_mouse(MOUSE_BUTTON_LEFT), _key(KEY_J), _axis(JOY_AXIS_TRIGGER_RIGHT, 1.0)], 0.4)
	for a in ACTIONS:
		_act(a, [_key(ACTIONS[a][1])] + ([_btn(ACTIONS[a][2])] if int(ACTIONS[a][2]) >= 0 else []))
	InputMap.action_add_event("crouch", _key(KEY_CTRL))
	_act("menu_up", [_key(KEY_W), _key(KEY_UP), _axis(JOY_AXIS_LEFT_Y, -1.0), _btn(JOY_BUTTON_DPAD_UP)], 0.5)
	_act("menu_down", [_key(KEY_S), _key(KEY_DOWN), _axis(JOY_AXIS_LEFT_Y, 1.0), _btn(JOY_BUTTON_DPAD_DOWN)], 0.5)
	_act("menu_left", [_key(KEY_A), _key(KEY_LEFT), _axis(JOY_AXIS_LEFT_X, -1.0), _btn(JOY_BUTTON_DPAD_LEFT)], 0.5)
	_act("menu_right", [_key(KEY_D), _key(KEY_RIGHT), _axis(JOY_AXIS_LEFT_X, 1.0), _btn(JOY_BUTTON_DPAD_RIGHT)], 0.5)
	_act("menu_ok", [_key(KEY_ENTER), _key(KEY_KP_ENTER), _key(KEY_SPACE), _key(KEY_E), _btn(JOY_BUTTON_A)])
	_act("menu_back", [_key(KEY_ESCAPE), _key(KEY_BACKSPACE), _btn(JOY_BUTTON_B)])
	_act("menu_alt", [_key(KEY_TAB), _btn(JOY_BUTTON_Y)])
	# VR sandbox: camera mode and the movement tuning panel
	_act("sandbox", [_key(KEY_F1), _btn(JOY_BUTTON_BACK)])
	_act("tune_prev", [_key(KEY_BRACKETLEFT), _btn(JOY_BUTTON_DPAD_UP)])
	_act("tune_next", [_key(KEY_BRACKETRIGHT), _btn(JOY_BUTTON_DPAD_DOWN)])
	_act("tune_dec", [_key(KEY_MINUS), _btn(JOY_BUTTON_DPAD_LEFT)])
	_act("tune_inc", [_key(KEY_EQUAL), _btn(JOY_BUTTON_DPAD_RIGHT)])


func _apply_binds() -> void:
	var binds: Dictionary = settings.get("binds", {})
	for a in binds:
		if not ACTIONS.has(a):
			continue
		var b: Dictionary = binds[a]
		var evs: Array = []
		evs.append(_key(int(b.get("key", ACTIONS[a][1]))))
		if int(b.get("pad", ACTIONS[a][2])) >= 0:
			evs.append(_btn(int(b.get("pad", ACTIONS[a][2]))))
		_act(a, evs)
		if a == "crouch" and int(b.get("key", KEY_C)) == KEY_C:
			InputMap.action_add_event("crouch", _key(KEY_CTRL))


func rebind(action: String, kind: String, code: int) -> void:
	var binds: Dictionary = settings["binds"]
	if not binds.has(action):
		binds[action] = {"key": ACTIONS[action][1], "pad": ACTIONS[action][2]}
	binds[action][kind] = code
	_apply_binds()
	save_all()


func reset_binds() -> void:
	settings["binds"] = {}
	_setup_input()
	save_all()


func bind_code(action: String, kind: String) -> int:
	var binds: Dictionary = settings.get("binds", {})
	if binds.has(action) and binds[action].has(kind):
		return int(binds[action][kind])
	return int(ACTIONS[action][1 if kind == "key" else 2])


const PAD_NAMES := {
	JOY_BUTTON_A: "(A)", JOY_BUTTON_B: "(B)", JOY_BUTTON_X: "(X)", JOY_BUTTON_Y: "(Y)",
	JOY_BUTTON_LEFT_SHOULDER: "LB", JOY_BUTTON_RIGHT_SHOULDER: "RB",
	JOY_BUTTON_START: "START", JOY_BUTTON_BACK: "SELECT",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_DPAD_UP: "D-UP", JOY_BUTTON_DPAD_DOWN: "D-DOWN",
	JOY_BUTTON_DPAD_LEFT: "D-LEFT", JOY_BUTTON_DPAD_RIGHT: "D-RIGHT",
}
# PlayStation naming is the reference layout: it is used for Sony pads and for
# any pad the game cannot identify. Only pads that report as Xbox show ABXY.
const PS_NAMES := {
	JOY_BUTTON_A: "×", JOY_BUTTON_B: "○", JOY_BUTTON_X: "□", JOY_BUTTON_Y: "△",
	JOY_BUTTON_LEFT_SHOULDER: "L1", JOY_BUTTON_RIGHT_SHOULDER: "R1",
	JOY_BUTTON_START: "OPTIONS", JOY_BUTTON_BACK: "SHARE",
	JOY_BUTTON_LEFT_STICK: "L3", JOY_BUTTON_RIGHT_STICK: "R3",
	JOY_BUTTON_DPAD_UP: "D-UP", JOY_BUTTON_DPAD_DOWN: "D-DOWN",
	JOY_BUTTON_DPAD_LEFT: "D-LEFT", JOY_BUTTON_DPAD_RIGHT: "D-RIGHT",
}


## True unless the connected pad identifies itself as an Xbox-style controller.
func ps_pad() -> bool:
	for id in Input.get_connected_joypads():
		var n := Input.get_joy_name(id).to_lower()
		if n.contains("xbox") or n.contains("xinput") or n.contains("x-box") or n.contains("microsoft"):
			return false
		break
	return true


## Short on-screen label for an action on the device currently in use.
func glyph(action: String) -> String:
	var ps := ps_pad()
	match action:
		"fire":
			return ("R2" if ps else "RT") if pad else "LMB"
		"aim":
			return ("L2" if ps else "LT") if pad else "RMB"
		"move":
			return "L-STICK" if pad else "WASD"
		"menu_ok":
			return ("×" if ps else "(A)") if pad else "ENTER"
		"menu_back":
			return ("○" if ps else "(B)") if pad else "ESC"
	if not ACTIONS.has(action):
		return "?"
	if pad:
		return pad_name(bind_code(action, "pad"))
	return key_name(bind_code(action, "key"))


func pad_name(code: int) -> String:
	return (PS_NAMES if ps_pad() else PAD_NAMES).get(code, "PAD")


func key_name(code: int) -> String:
	var s := OS.get_keycode_string(code as Key).to_upper()
	match s:
		"ESCAPE":
			return "ESC"
		"CONTROL":
			return "CTRL"
	return s


## The D-pad as a direction, from any connected pad.
func dpad() -> Vector2:
	var v := Vector2.ZERO
	for id in Input.get_connected_joypads():
		v.x += float(Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_RIGHT)) - float(Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_LEFT))
		v.y += float(Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_DOWN)) - float(Input.is_joy_button_pressed(id, JOY_BUTTON_DPAD_UP))
	return v


func rumble(weak: float, strong: float, time: float) -> void:
	if settings["vibration"] and pad:
		for id in Input.get_connected_joypads():
			Input.start_joy_vibration(id, weak, strong, time)


# ----------------------------------------------------------- save/load ----

func load_all() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var data: Variant = JSON.parse_string(f.get_as_text())
	if typeof(data) != TYPE_DICTIONARY:
		return
	if typeof(data.get("settings")) == TYPE_DICTIONARY:
		for k in data["settings"]:
			if settings.has(k):
				settings[k] = data["settings"][k]
	if typeof(data.get("save")) == TYPE_DICTIONARY:
		for k in data["save"]:
			if save.has(k):
				save[k] = data["save"][k]
	for k in ["master", "music", "sfx", "filter", "difficulty", "link_tint"]:
		settings[k] = int(settings[k])
	save["unlocked"] = clampi(int(save["unlocked"]), 1, STAGE_COUNT)


func save_all() -> void:
	if debug.has("nosave"):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify({"settings": settings, "save": save}, "\t"))


func apply_settings() -> void:
	if main:
		main.apply_settings()
	Snd.apply_volumes()


func difficulty() -> int:
	return int(settings["difficulty"])


## Record a finished stage. Returns true when it is a new best.
func record_result(stage_id: int, res: Dictionary) -> bool:
	var key := str(stage_id)
	var best: Dictionary = save["best"]
	var better := true
	if best.has(key):
		better = int(res["score"]) > int(best[key].get("score", 0))
	if better:
		best[key] = res
	save["unlocked"] = clampi(maxi(int(save["unlocked"]), stage_id + 1), 1, STAGE_COUNT)
	save_all()
	return better


func add_shard(id: String) -> void:
	if not save["shards"].has(id):
		save["shards"].append(id)
		save_all()


# ----------------------------------------------------------- scene flow ----

func goto(node: Node, fade := 0.35) -> void:
	main.change_scene(node, fade)


func to_title() -> void:
	goto(load("res://src/ui/title.gd").new())


func new_game(city: Node = null) -> void:
	flow = {"stage": 1, "story": true, "vr": true}
	save["seen_intro"] = true
	save_all()
	play_intro = true
	to_hub(1, false, city)


## The van between missions. `drill` runs the pursuit as a stand-alone exercise.
func to_hub(stage_id: int, drill := false, city: Node = null) -> void:
	flow["stage"] = stage_id
	var h: Node = load("res://src/ui/hub.gd").new()
	h.setup(stage_id, drill)
	if city:
		# the title hands its skyline over so the camera never cuts
		h.adopt(city)
		main.cut_to(h)
	else:
		goto(h)


func to_briefing(stage_id: int) -> void:
	flow["stage"] = stage_id
	var b: Node = load("res://src/ui/briefing.gd").new()
	b.setup(stage_id)
	goto(b)


func to_stage(stage_id: int, resume := {}) -> void:
	flow["stage"] = stage_id
	var s: Node = load("res://src/stage/stage.gd").new()
	s.setup(stage_id, resume)
	goto(s)


func to_results() -> void:
	goto(load("res://src/ui/results.gd").new())


## Called by the results screen: continue the campaign.
func after_stage(stage_id: int) -> void:
	var final := stage_id >= STAGE_COUNT
	if final:
		var e := String(last_result.get("ending", "silence"))
		if e != "" and not save["endings"].has(e):
			save["endings"].append(e)
			save_all()
	if not flow.get("story", true) and not final:
		to_title()
		return
	var next_fn := func() -> void:
		if final:
			goto(load("res://src/ui/credits.gd").new(), 0.8)
		else:
			to_hub(stage_id + 1)
	var cs: Node = load("res://src/ui/cutscene.gd").new()
	var id := "post%d" % stage_id
	if final:
		id = "ending_" + String(last_result.get("ending", "silence"))
	if cs.has_scene(id):
		cs.setup(id, next_fn)
		goto(cs)
	else:
		cs.free()
		next_fn.call()


# -------------------------------------------------------------- helpers ----

func fmt_time(t: float) -> String:
	var s := int(t)
	return "%02d:%02d.%d" % [s / 60, s % 60, int(fmod(t, 1.0) * 10.0)]


func draw_text(ci: CanvasItem, pos: Vector2, text: String, col := C_TEXT, align := 0, size := 16) -> void:
	# pos is the top-left of the text line. align: 0 left, 1 center, 2 right.
	var f: Font = ui_bold if size > 16 else ui_font
	var fs := _fs(size)
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var x := pos.x
	if align == 1:
		x -= w * 0.5
	elif align == 2:
		x -= w
	var y := pos.y + 12.0 * (size / 16.0)
	# a soft dark edge keeps text readable over bright daytime scenes
	ci.draw_string_outline(f, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, maxi(2, size / 8), Color(0.0, 0.01, 0.02, 0.55 * col.a))
	ci.draw_string(f, Vector2(x, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


func text_w(text: String, size := 16) -> float:
	var f: Font = ui_bold if size > 16 else ui_font
	return f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _fs(size)).x


func draw_panel(ci: CanvasItem, r: Rect2, col := C_PANEL, line := C_LINE, alpha := 0.93) -> void:
	ci.draw_rect(r, Color(col, alpha), true)
	ci.draw_rect(Rect2(r.position + Vector2(0.5, 0.5), r.size - Vector2(1, 1)), line, false, 1.0)
	# clipped corner ticks give the panels a machined, analog-instrument look
	var p := r.position
	var e := r.end
	ci.draw_rect(Rect2(p.x, p.y, 3, 1), C_TEXT)
	ci.draw_rect(Rect2(p.x, p.y, 1, 3), C_TEXT)
	ci.draw_rect(Rect2(e.x - 3, e.y - 1, 3, 1), C_TEXT)
	ci.draw_rect(Rect2(e.x - 1, e.y - 3, 1, 3), C_TEXT)


## A button cue: black, fully rounded, white key icon and white label with equal
## gaps all round. `at` is the centre-top. `fill` 0..1 shows a hold filling up.
var _pill_box: StyleBoxFlat = null
func draw_pill(ci: CanvasItem, at: Vector2, key: String, label: String, fill := -1.0, size := 14) -> Rect2:
	if _pill_box == null:
		_pill_box = StyleBoxFlat.new()
		_pill_box.anti_aliasing = true
	var pad := 5.0
	var h := 16.0
	var kw := maxf(text_w(key, size) + 6.0, h - 6.0)
	var w := pad + kw + pad + text_w(label, size) + pad + 2.0
	var r := Rect2(roundf(at.x - w * 0.5), roundf(at.y), w, h)
	_pill_box.bg_color = Color(0, 0, 0, 0.92)
	_pill_box.set_corner_radius_all(int(h * 0.5))
	_pill_box.set_border_width_all(0)
	ci.draw_style_box(_pill_box, r)
	if fill >= 0.0:
		_pill_box.bg_color = Color(1, 1, 1, 0.28)
		ci.draw_style_box(_pill_box, Rect2(r.position, Vector2(maxf(h, w * clampf(fill, 0.0, 1.0)), h)))
	# the key sits in its own white-outlined capsule
	var kr := Rect2(r.position.x + pad, r.position.y + 3.0, kw, h - 6.0)
	_pill_box.bg_color = Color(0, 0, 0, 0)
	_pill_box.set_corner_radius_all(int(kr.size.y * 0.5))
	_pill_box.set_border_width_all(1)
	_pill_box.border_color = Color.WHITE
	ci.draw_style_box(_pill_box, kr)
	draw_text(ci, Vector2(kr.position.x + kw * 0.5, r.position.y + 2.0), key, Color.WHITE, 1, size - 2)
	draw_text(ci, Vector2(kr.end.x + pad, r.position.y + 1.0), label, Color.WHITE, 0, size)
	return r


## Word-wrap text to a pixel width. Returns lines.
func wrap(text: String, width: float, size := 16) -> PackedStringArray:
	var out := PackedStringArray()
	for para in text.split("\n"):
		var line := ""
		for word in para.split(" "):
			var test := word if line == "" else line + " " + word
			if text_w(test, size) > width and line != "":
				out.append(line)
				line = word
			else:
				line = test
		out.append(line)
	return out
