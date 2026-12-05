extends Node
## Automated playthrough used by tools/validate.sh:
##   godot --path . -- --stage=N --bot --god --nosave
## Walks the current objective chain with real input actions (so the same
## code paths run as for a human), skips dialogue, and reports whether the
## stage can be finished. Prints "BOT OK ..." or "BOT FAIL ...".

var stage: Node
var _path: PackedVector2Array = PackedVector2Array()
var _goal := Vector2.INF
var _repath := 0.0
var _stuck := 0.0
var _last := Vector2.ZERO
var _t := 0.0
var _tap := 0.0
var _done := false
var _plug_for := ""
var _plug_at := Vector2.ZERO
var _last_obj := ""
var _obj_t := 0.0
var _boss_t := 0.0
var limit := 420.0


func init(s: Node) -> void:
	stage = s
	process_priority = -10
	if G.debug.has("botlimit"):
		limit = float(G.debug["botlimit"])


func _release_all() -> void:
	for a in ["move_left", "move_right", "move_up", "move_down", "interact", "menu_ok", "crouch", "hack"]:
		Input.action_release(a)


func _process(dt: float) -> void:
	if _done:
		return
	_t += dt
	_tap -= dt
	if stage.mode == "done":
		_done = true
		_release_all()
		var r: Dictionary = G.last_result
		print("BOT OK stage=%d time=%.1f rank=%s score=%d alerts=%d" % [stage.id, stage.time, r.get("rank", "?"), r.get("score", 0), r.get("alerts", 0)])
		if not G.debug.has("botstay"):
			get_tree().quit(0)
		queue_free()
		return
	if _t > limit:
		_done = true
		var o: Dictionary = stage.current_objective()
		print("BOT FAIL stage=%d timeout mode=%s objective=%s pos=%s tile=%s" % [stage.id, stage.mode, o.get("id", "-"), stage.player.pos, stage.level.tile(stage.player.pos)])
		get_tree().quit(1)
		return
	_release_all()
	if stage.mode != "play":
		# tap through radio calls, cutscenes, choices and the intro
		if _tap <= 0.0:
			Input.action_press("menu_ok")
			_tap = 0.12
		return
	var o: Dictionary = stage.current_objective()
	if o.is_empty():
		return
	# the bot cannot duel: a boss simply loses after a few seconds near it
	var boss: Guard = stage.active_boss()
	if boss and boss.pos.distance_to(stage.player.pos) < 12.0:
		_boss_t += dt
		if _boss_t > 3.0:
			boss.on_shot(99, stage.player.pos)
	if o["id"] != _last_obj:
		_last_obj = o["id"]
		_obj_t = 0.0
		print("BOT objective -> %s (t=%.1f)" % [_last_obj, stage.time])
	_obj_t += dt
	var gp: Variant = stage.objective_pos()
	if gp == null:
		return
	var goal: Vector2 = gp
	var p: Vector2 = stage.player.pos
	var lv: Level = stage.level
	if o.has("dive"):
		# plug-in range only: walk to the floor beside the thing itself
		var dv: Vector2 = lv._at(o["dive"])
		var cands: Array = stage.devices.duplicate()
		cands.append_array(stage.civs)
		var nd := 2.5
		for c0 in cands:
			if c0.pos.distance_to(lv._at(o["dive"])) < nd:
				nd = c0.pos.distance_to(lv._at(o["dive"]))
				dv = c0.pos
		if p.distance_to(dv) < 2.2 and lv.los(p, dv):
			stage.player.ang = (dv - p).angle()
			stage.player.energy = 100.0
			Input.action_press("hack")
			return
		if _plug_for != String(o["id"]):
			_plug_for = String(o["id"])
			_plug_at = goal
			var bl := INF
			var t0: Vector2i = lv.tile(lv._at(o["dive"]))
			for off in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var t: Vector2i = t0 + off
				if not lv.walkable(t.x, t.y):
					continue
				var c: Vector2 = lv.center(t)
				if off != Vector2i(0, 0) and not lv.los(c, dv):
					continue
				if lv.player_path(p, c).is_empty():
					continue
				var l: float = lv.path_len(p, c)
				if l < bl:
					bl = l
					_plug_at = c
			print("BOT plug spot %s for %s" % [_plug_at, _plug_for])
		goal = _plug_at
	# vents need a crouch
	var want_crouch: bool = _cls(lv, p) == Level.C_VENT or _next_is_vent(lv)
	if want_crouch != stage.player.crouched and _tap <= 0.0:
		Input.action_press("crouch")
		_tap = 0.2
	_repath -= dt
	if _repath <= 0.0 or goal.distance_to(_goal) > 0.5:
		_goal = goal
		_repath = 1.0
		_path = lv.player_path(p, goal)
	while _path.size() > 1 and p.distance_to(_path[0]) < 0.5:
		_path.remove_at(0)
	var target := goal
	if _path.size() > 0:
		target = _path[0]
	var d := target - p
	var kind: String = o.get("kind", "")
	var close := p.distance_to(goal) < 1.5
	if close and (kind == "terminal" or kind == "use"):
		Input.action_press("interact")
		Input.action_press("hack")
	elif d.length() > 0.12:
		var n := d.normalized()
		if n.x > 0.05:
			Input.action_press("move_right", absf(n.x))
		elif n.x < -0.05:
			Input.action_press("move_left", absf(n.x))
		if n.y > 0.05:
			Input.action_press("move_down", absf(n.y))
		elif n.y < -0.05:
			Input.action_press("move_up", absf(n.y))
	if close and kind != "reach" and kind != "exit":
		Input.action_press("interact")
		Input.action_press("hack")
	# stuck detection
	if p.distance_to(_last) < 0.02:
		_stuck += dt
	else:
		_stuck = 0.0
	_last = p
	if _stuck > 6.0 and not close:
		print("BOT stuck at %s tile=%s heading to %s (objective %s)" % [p, lv.tile(p), target, o["id"]])
		_stuck = 0.0


func _next_is_vent(lv: Level) -> bool:
	for i in mini(_path.size(), 2):
		if _cls(lv, _path[i]) == Level.C_VENT:
			return true
	return false


func _cls(lv: Level, p: Vector2) -> int:
	var t := lv.tile(p)
	return lv.cls_at(t.x, t.y)
