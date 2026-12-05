extends Node
## End credits over the rain. Any confirm press (after a moment) returns to title.

const W := 480.0
const H := 270.0

var _dio: Diorama
var _c: Control
var _t := 0.0


func _ready() -> void:
	_dio = Diorama.new()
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
	_dio.play_shot({"stage": 1, "from": [4, 13], "to": [34, 13], "time": 60.0, "dist": 17.0, "pitch": 0.5})
	Snd.ambience("rain", 0.3)
	Snd.music("ending", "", "")
	if G.debug.has("campaign"):
		print("CAMPAIGN OK endings=", G.save["endings"])
		get_tree().quit(0)


func _exit_tree() -> void:
	Snd.stop_ambience()


func _process(delta: float) -> void:
	_t += delta
	_c.queue_redraw()
	if G.main.is_fading():
		return
	var total := Story.CREDITS.size() * 30.0 + 320.0
	if _t * 22.0 > total or (_t > 2.0 and (Input.is_action_just_pressed("menu_ok") or Input.is_action_just_pressed("pause"))):
		set_process(false)
		G.to_title()


func _draw() -> void:
	_c.draw_rect(Rect2(0, 0, W, H), Color(0.01, 0.03, 0.03, 0.62))
	var y := H + 10.0 - _t * 22.0
	for row in Story.CREDITS:
		if y > -40.0 and y < H + 10.0:
			if String(row[1]) == "":
				var big: bool = String(row[0]) == "PHANTOM PROTOCOL"
				G.draw_text(_c, Vector2(240, y), String(row[0]), G.C_TEXT if big else G.C_DIM, 1, 32 if big else 16)
			else:
				G.draw_text(_c, Vector2(240, y), String(row[0]), G.C_DIM, 1)
				G.draw_text(_c, Vector2(240, y + 15), String(row[1]), G.C_TEXT, 1)
		y += 44.0 if String(row[0]) == "PHANTOM PROTOCOL" else 34.0
	var endings: Array = G.save["endings"]
	G.draw_text(_c, Vector2(W - 8, H - 18), "ENDINGS SEEN %d / 3" % endings.size(), Color(G.C_DIM, 0.8), 2)
