extends Control
## Root node. Owns the fixed 480x270 game viewport, scales it to the window
## with a sharp-bilinear analog filter, and swaps game scenes with a fade.

var vp: SubViewport
var blit: TextureRect
var blit_mat: ShaderMaterial
var ui_vp: SubViewport
var ui_blit: TextureRect
var ui_scale := 1.0
var scene: Node = null
var _fade_rect: ColorRect
var _post_layer: CanvasLayer
var _post_mat: ShaderMaterial
var _next: Node = null
var _fade_t := 0.0
var _fade_len := 0.3
var _fade_state := 0  # 0 idle, 1 fading out, 2 fading in
var _mouse_idle := 0.0
var _frame := 0


func _ready() -> void:
	G.main = self
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var bg := ColorRect.new()
	bg.color = Color.BLACK
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	vp = SubViewport.new()
	vp.size = G.SCREEN
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_DISABLED
	vp.snap_2d_transforms_to_pixel = true
	vp.snap_2d_vertices_to_pixel = true
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	vp.audio_listener_enable_2d = false
	vp.audio_listener_enable_3d = false
	vp.handle_input_locally = false
	vp.gui_disable_input = true
	add_child(vp)

	# In-viewport post process (15-bit colour + ordered dither), under the UI.
	_post_layer = CanvasLayer.new()
	_post_layer.layer = -5
	vp.add_child(_post_layer)
	var post := ColorRect.new()
	post.size = Vector2(G.SCREEN)
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_post_mat = ShaderMaterial.new()
	_post_mat.shader = load("res://shaders/post.gdshader")
	post.material = _post_mat
	_post_layer.add_child(post)

	blit = TextureRect.new()
	blit.texture = vp.get_texture()
	blit.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	blit.stretch_mode = TextureRect.STRETCH_SCALE
	blit.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	blit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blit_mat = ShaderMaterial.new()
	blit_mat.shader = load("res://shaders/blit.gdshader")
	blit.material = blit_mat
	add_child(blit)

	# The interface is drawn at the window's own resolution, on top of the
	# low-res world, so text and line work stay sharp at any size.
	ui_vp = SubViewport.new()
	ui_vp.size = G.SCREEN
	ui_vp.transparent_bg = true
	ui_vp.disable_3d = true
	ui_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	ui_vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	ui_vp.handle_input_locally = false
	ui_vp.gui_disable_input = true
	add_child(ui_vp)
	ui_blit = TextureRect.new()
	ui_blit.texture = ui_vp.get_texture()
	ui_blit.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ui_blit.stretch_mode = TextureRect.STRETCH_SCALE
	ui_blit.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	ui_blit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ui_blit)

	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0, 0, 0, 1)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_rect)

	get_window().min_size = Vector2i(640, 360)
	get_window().title = "Phantom Protocol"
	apply_settings()
	_layout()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	_boot()


func _boot() -> void:
	Tex.build()
	if G.debug.has("stage"):
		G.flow = {"stage": int(G.debug["stage"]), "story": false}
		G.to_stage(int(G.debug["stage"]))
	elif G.debug.has("scene"):
		var s: Node = load("res://src/ui/%s.gd" % G.debug["scene"]).new()
		if G.debug.has("arg") and s.has_method("setup"):
			var a: String = G.debug["arg"]
			if a.is_valid_int():
				s.setup(int(a))
			else:
				s.setup(a, func() -> void: G.to_title())
		change_scene(s, 0.0)
	else:
		G.to_title()


func apply_settings() -> void:
	if not G.debug.has("windowed") and DisplayServer.get_name() != "headless":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if G.settings["fullscreen"] else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != want:
			DisplayServer.window_set_mode(want)
	blit_mat.set_shader_parameter("mode", int(G.settings["filter"]))
	_post_mat.set_shader_parameter("dither", 1.0)
	RenderingServer.global_shader_parameter_set("ps1_wobble", 1.0 if G.settings["wobble"] else 0.0)


func set_post_enabled(on: bool) -> void:
	_post_layer.visible = on


func _layout() -> void:
	var win := Vector2(get_window().size)
	var sc: float = minf(win.x / G.SCREEN.x, win.y / G.SCREEN.y)
	if sc >= 1.0 and absf(sc - roundf(sc)) < 0.04:
		sc = roundf(sc)
	var sz := Vector2(G.SCREEN) * sc
	blit.position = ((win - sz) * 0.5).floor()
	blit.size = sz
	blit_mat.set_shader_parameter("scale", sc)
	_fade_rect.position = blit.position
	_fade_rect.size = sz
	ui_blit.position = blit.position
	ui_blit.size = sz
	var px := Vector2i(sz.round())
	if ui_vp.size != px or not is_equal_approx(ui_scale, sc):
		ui_scale = sc
		ui_vp.size = px
		ui_vp.oversampling_override = sc
	for l in get_tree().get_nodes_in_group("ui_layer"):
		(l as CanvasLayer).scale = Vector2(sc, sc)


## Route a scene's interface layer to the sharp full-resolution canvas.
func ui(layer: CanvasLayer) -> void:
	layer.custom_viewport = ui_vp
	layer.scale = Vector2(ui_scale, ui_scale)
	layer.add_to_group("ui_layer")


func _input(event: InputEvent) -> void:
	if Rebind.feed(event):
		get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		G.pad = true
		G.mouse_active = false
	elif event is InputEventKey:
		G.pad = false
		if event.pressed and not event.echo:
			if event.physical_keycode == KEY_F11 or (event.physical_keycode == KEY_ENTER and event.alt_pressed):
				G.settings["fullscreen"] = not G.settings["fullscreen"]
				apply_settings()
				G.save_all()
			elif event.physical_keycode == KEY_F12:
				_screenshot("user://shot_%d.png" % Time.get_ticks_msec())
	elif event is InputEventMouseMotion:
		G.mouse_rel += event.relative
		if event.relative.length() > 1.5:
			G.pad = false
			G.mouse_active = true
			_mouse_idle = 0.0
	elif event is InputEventMouseButton:
		G.pad = false
		G.mouse_active = true


func _process(delta: float) -> void:
	_frame += 1
	_layout()
	var m := get_window().get_mouse_position()
	G.mouse_pos = (m - blit.position) / maxf(blit.size.x / G.SCREEN.x, 0.001)
	blit_mat.set_shader_parameter("time", fmod(Time.get_ticks_msec() / 1000.0, 1000.0))
	# scene fade
	if _fade_state == 1:
		_fade_t += delta
		_fade_rect.color.a = clampf(_fade_t / _fade_len, 0.0, 1.0)
		if _fade_t >= _fade_len:
			_swap()
	elif _fade_state == 2:
		_fade_t += delta
		_fade_rect.color.a = 1.0 - clampf(_fade_t / _fade_len, 0.0, 1.0)
		if _fade_t >= _fade_len:
			_fade_state = 0
	_debug_tick()


func change_scene(node: Node, fade := 0.35) -> void:
	if _next and _next != node and is_instance_valid(_next):
		_next.queue_free()
	_next = node
	if fade <= 0.0 or scene == null:
		_fade_len = maxf(fade, 0.2)
		_swap()
	else:
		_fade_len = fade
		_fade_t = 0.0
		_fade_state = 1


## Swap scenes on the spot, with no fade (the two share what is on screen).
func cut_to(node: Node) -> void:
	if _next and _next != node and is_instance_valid(_next):
		_next.queue_free()
	_next = node
	_swap()
	_fade_state = 0
	_fade_rect.color.a = 0.0


func _swap() -> void:
	if scene and is_instance_valid(scene):
		scene.queue_free()
	scene = _next
	_next = null
	get_tree().paused = false
	vp.add_child(scene)
	_fade_t = 0.0
	_fade_state = 2
	_fade_rect.color.a = 1.0


func is_fading() -> bool:
	return _fade_state != 0


func _screenshot(path: String, final := false) -> void:
	var img: Image
	img = get_viewport().get_texture().get_image()
	img.save_png(path)


# Automation hooks used by tools/ scripts: --shot=frame:path[,frame:path] --quit=frame
func _debug_tick() -> void:
	if G.debug.has("shot"):
		for part in String(G.debug["shot"]).split(","):
			var kv := part.split(":", true, 1)
			if kv.size() == 2 and int(kv[0]) == _frame:
				_screenshot(kv[1], G.debug.has("final"))
	if G.debug.has("noui"):
		# clean plates for art review
		for l in get_tree().get_nodes_in_group("ui_layer"):
			l.visible = false
	if G.debug.has("aim") and _frame == 30:
		Input.action_press("aim")
	if G.debug.has("campaign"):
		# tap Confirm through every menu, briefing and cutscene
		Input.action_release("menu_ok")
		if _frame == 10:
			G.new_game()
		elif _frame % 8 == 0 and not (scene is Stage):
			Input.action_press("menu_ok")
	if G.debug.has("quit") and _frame >= int(G.debug["quit"]):
		get_tree().quit()
