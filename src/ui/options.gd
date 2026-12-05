class_name Options
extends RefCounted
## Builds the options menu (shared by the title screen and the pause menu).

const FILTERS := ["CLEAN", "ANALOG", "CRT"]


static func _vol(key: String) -> Callable:
	return func() -> String:
		var v := int(G.settings[key])
		return "#".repeat(v) + "-".repeat(10 - v)


static func _vol_adj(key: String) -> Callable:
	return func(d: int) -> void:
		G.settings[key] = clampi(int(G.settings[key]) + d, 0, 10)
		G.apply_settings()
		G.save_all()
		if key == "sfx":
			Snd.play("ui_ok", -6.0)


static func _toggle(key: String) -> Callable:
	return func(_d: int) -> void:
		G.settings[key] = not G.settings[key]
		G.apply_settings()
		G.save_all()


static func _onoff(key: String) -> Callable:
	return func() -> String: return "ON" if G.settings[key] else "OFF"


static func build(on_back: Callable) -> MenuList:
	var m := MenuList.new()
	m.title = "OPTIONS"
	m.add("MASTER VOLUME", Callable(), _vol("master"), _vol_adj("master"))
	m.add("MUSIC VOLUME", Callable(), _vol("music"), _vol_adj("music"))
	m.add("EFFECTS VOLUME", Callable(), _vol("sfx"), _vol_adj("sfx"))
	m.add("DIFFICULTY", Callable(), func() -> String: return G.DIFF_NAMES[G.difficulty()],
		func(d: int) -> void:
			G.settings["difficulty"] = posmod(G.difficulty() + d, 3)
			G.save_all())
	m.add("DISPLAY", Callable(), func() -> String: return "FULLSCREEN" if G.settings["fullscreen"] else "WINDOW", _toggle("fullscreen"))
	m.add("SCREEN FILTER", Callable(), func() -> String: return FILTERS[int(G.settings["filter"])],
		func(d: int) -> void:
			G.settings["filter"] = posmod(int(G.settings["filter"]) + d, 3)
			G.apply_settings()
			G.save_all())
	m.add("LINK COLOUR", Callable(), func() -> String: return Portrait.TINTS[posmod(int(G.settings["link_tint"]), Portrait.TINTS.size())][0],
		func(d: int) -> void:
			G.settings["link_tint"] = posmod(int(G.settings["link_tint"]) + d, Portrait.TINTS.size())
			G.save_all())
	m.add("VERTEX WOBBLE", Callable(), _onoff("wobble"), _toggle("wobble"))
	m.add("SCREEN SHAKE", Callable(), _onoff("shake"), _toggle("shake"))
	m.add("VIBRATION", Callable(), _onoff("vibration"), _toggle("vibration"))
	m.add("CAMERA ZOOM", Callable(), func() -> String: return "%d%%" % int(round(G.ZOOMS[clampi(int(G.settings.get("zoom", 2)), 0, G.ZOOMS.size() - 1)] * 100.0)),
		func(d: int) -> void:
			G.settings["zoom"] = clampi(int(G.settings.get("zoom", 2)) + d, 0, G.ZOOMS.size() - 1)
			G.save_all())
	m.add("CAMERA TILT", Callable(), func() -> String: return String(G.TILT_NAMES[clampi(int(G.settings.get("tilt", 1)), 0, G.TILTS.size() - 1)]),
		func(d: int) -> void:
			G.settings["tilt"] = clampi(int(G.settings.get("tilt", 1)) + d, 0, G.TILTS.size() - 1)
			G.save_all())
	m.add("TUTORIAL HINTS", Callable(), _onoff("hints"), _toggle("hints"))
	m.add("CONTROLS", func() -> void:
		var parent := m
		var sub := controls(func() -> void: _restore(parent, on_back))
		_swap(m, sub))
	m.add("BACK", on_back)
	m.on_back = on_back
	return m


# The controls page replaces the option list in place, then swaps back.
static var _saved := {}


static func _swap(m: MenuList, sub: MenuList) -> void:
	_saved = {"items": m.items, "title": m.title, "sel": m.sel, "back": m.on_back}
	m.items = sub.items
	m.title = sub.title
	m.sel = 0
	m.on_back = sub.on_back


static func _restore(m: MenuList, _on_back: Callable) -> void:
	m.items = _saved["items"]
	m.title = _saved["title"]
	m.sel = _saved["sel"]
	m.on_back = _saved["back"]
	Rebind.cancel()


static func controls(on_back: Callable) -> MenuList:
	var m := MenuList.new()
	m.title = "CONTROLS  (ENTER: REBIND KEY   TAB/Y: REBIND PAD)"
	for a in G.ACTIONS:
		var act: String = a
		m.add(String(G.ACTIONS[a][0]).to_upper(), func() -> void: Rebind.begin(act, "key"),
			func() -> String:
				if Rebind.waiting == act:
					return "PRESS..."
				return "%s / %s" % [G.key_name(G.bind_code(act, "key")), G.pad_name(G.bind_code(act, "pad"))])
	m.add("MOVE", Callable(), func() -> String: return "WASD / L-STICK")
	m.add("AIM + FIRE", Callable(), func() -> String: return "RMB+LMB / LT+RT")
	m.add("RESET TO DEFAULTS", func() -> void: G.reset_binds())
	m.add("BACK", on_back)
	m.on_back = on_back
	return m
