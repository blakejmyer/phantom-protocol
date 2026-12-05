class_name Searchlight
extends Node3D
## A pool of light that walks a route. Standing in it fills a meter fast.
## Optical camo hides you from it unless you run.

var stage: Node
var level: Level
var pos := Vector2.ZERO
var route := PackedVector2Array()
var route_i := 0
var speed := 2.6
var radius := 2.6
var loop := true
var step := 1
var aware := 0.0
var sees := false
var off_t := 0.0
var group := "light"
var _disc: MeshInstance3D
var _dyn := {}
var _wait := 0.0
var pause := 0.6


func init(s: Node, lv: Level, def: Dictionary) -> void:
	stage = s
	level = lv
	var r: Variant = def["route"]
	if r is String:
		for ch in String(r):
			route.append(lv.mpos(ch))
	else:
		for p in r:
			route.append(lv._at(p))
	speed = def.get("speed", 2.6)
	radius = def.get("radius", 2.6)
	loop = def.get("loop", false)
	pause = def.get("pause", 0.6)
	group = def.get("group", "light")
	pos = route[0]
	_disc = Fx.disc(radius, Color(0.95, 0.95, 0.75, 0.16), Color(0.95, 0.95, 0.75, 0.10), false, 20, 0.08)
	add_child(_disc)
	var rim := MeshInstance3D.new()
	rim.mesh = Fx.ring_mesh(radius - 0.12, radius, Color(1.0, 1.0, 0.8, 0.5), 24, 0.09)
	rim.material_override = Fx.overlay_mat(false)
	_disc.add_child(rim)
	_dyn = lv.add_dyn(Vector3(pos.x, 3.5, pos.y), Color(0.9, 0.9, 0.7), radius * 2.3)


func is_down() -> bool:
	return false


func tick(dt: float) -> void:
	if off_t > 0.0:
		off_t -= dt
		_disc.visible = false
		_dyn["r"] = 0.0
		sees = false
		aware = 0.0
		return
	_disc.visible = true
	_dyn["r"] = radius * 2.3
	var p: Player = stage.player
	if _wait > 0.0:
		_wait -= dt
	elif route.size() > 1:
		var goal := route[route_i]
		var to := goal - pos
		var d := to.length()
		var mv := speed * dt * (0.35 if sees else 1.0)
		if d <= mv:
			pos = goal
			_wait = pause
			if loop:
				route_i = (route_i + 1) % route.size()
			else:
				if route_i + step < 0 or route_i + step >= route.size():
					step = -step
				route_i += step
		else:
			pos += to / d * mv
	position = Vector3(pos.x, 0, pos.y)
	_dyn["p"] = Vector3(pos.x, 3.5, pos.y)
	sees = false
	if not p.dead and p.pos.distance_to(pos) < radius - 0.25:
		if not (p.camo and not p.running):
			sees = true
	if sees:
		aware = minf(aware + 2.2 * dt * [0.75, 1.0, 1.3][G.difficulty()], 1.0)
		if aware >= 1.0:
			stage.raise_alert(p.pos, self)
	else:
		aware = maxf(aware - 0.8 * dt, 0.0)
	var c := Color(0.9, 0.9, 0.7).lerp(Color(1.0, 0.3, 0.2), aware)
	_dyn["c"] = c


func disable(seconds: float) -> void:
	off_t = maxf(off_t, seconds)


func dive_ok() -> bool:
	return false
