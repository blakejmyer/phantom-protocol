class_name Terminal
extends Node3D
## Wall-mounted console. Stand in front of it and hold Interact to hack.
## What it does is data: a list of stage actions plus an optional objective.

var stage: Node
var level: Level
var id := ""
var label := "TERMINAL"
var hold_time := 1.4
var enabled := true
var used := false
var pos := Vector2.ZERO
var use_range := 1.45
var actions: Array = []
var objective := ""
var _screen: MeshInstance3D
var _tile := Vector2i.ZERO
var _dir := 2


func init(s: Node, lv: Level, def: Dictionary) -> void:
	stage = s
	level = lv
	id = def.get("id", "")
	label = def.get("label", "TERMINAL")
	hold_time = def.get("hold", 1.4)
	actions = def.get("do", [])
	objective = def.get("objective", "")
	_tile = lv.tile(lv._at(def["at"]))
	_dir = lv._face_dir(_tile.x, _tile.y)
	var dv := Vector2(Level.DIRS[_dir])
	pos = lv.center(_tile) + dv * (Level.T * 0.5 + 0.55)
	_build()


func _build() -> void:
	if _screen:
		_screen.queue_free()
	var mb := MeshBuf.new()
	var dv := Vector3(Level.DIRS[_dir].x, 0, Level.DIRS[_dir].y)
	var right := Vector3.UP.cross(dv)
	var c := Vector3((_tile.x + 0.5) * Level.T, 0, (_tile.y + 0.5) * Level.T) + dv * (Level.T * 0.5 + 0.02)
	var tex := Tex.uv("terminal_off" if used else "terminal")
	var a := c - right * 0.55 + Vector3(0, 1.95, 0)
	var b := c + right * 0.55 + Vector3(0, 1.95, 0)
	mb.quad(a + dv * 0.1, b + dv * 0.1, b + dv * 0.1 - Vector3(0, 1.1, 0), a + dv * 0.1 - Vector3(0, 1.1, 0), tex, dv)
	# housing
	var steel := Tex.uv("steel_box")
	var mn := c - right * 0.6 + Vector3(0, 0.0, 0)
	var mx := c + right * 0.6 + dv * 0.1 + Vector3(0, 0.85, 0)
	var lo := Vector3(minf(mn.x, mx.x), 0, minf(mn.z, mx.z))
	var hi := Vector3(maxf(mn.x, mx.x), 0.85, maxf(mn.z, mx.z))
	if hi.x - lo.x < 0.2:
		hi.x += 0.2 * maxf(dv.x, 0.0)
		lo.x += 0.2 * minf(dv.x, 0.0)
	if hi.z - lo.z < 0.2:
		hi.z += 0.2 * maxf(dv.z, 0.0)
		lo.z += 0.2 * minf(dv.z, 0.0)
	mb.box(lo, hi, steel, steel)
	level.bake(mb)
	_screen = mb.instance(level.world_mat)
	add_child(_screen)


func can_use(p: Player) -> bool:
	return enabled and not used and p.pos.distance_to(pos) < use_range


func prompt_text() -> String:
	return "HACK " + label


func activate(_p: Player) -> void:
	if used:
		return
	used = true
	Snd.play("hack_done", -3.0)
	_build()
	stage.on_terminal(self)


## Restore after a checkpoint reload.
func mark_used() -> void:
	used = true
	_build()
