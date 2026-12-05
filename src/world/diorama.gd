class_name Diorama
extends Node3D
## A stage map used as a film set: no gameplay, just the level, optional
## posed characters and a camera gliding between two points. Used behind the
## title screen, cutscenes and credits.

var level: Level = null
var cam: Camera3D
var stage_id := -1
var _from := Vector2.ZERO
var _to := Vector2.ZERO
var _time := 10.0
var _t := 0.0
var _dist := 16.0
var _pitch := 0.6
var _actors: Array = []
var _yaw := 0.0


func _ready() -> void:
	cam = Camera3D.new()
	cam.fov = 34.0
	cam.near = 0.5
	cam.far = 140.0
	add_child(cam)
	cam.current = true


func show_stage(id: int) -> void:
	if id == stage_id and level:
		return
	stage_id = id
	if level:
		level.queue_free()
	level = Level.new()
	add_child(level)
	var data: Dictionary = Stages.get_data(id).duplicate()
	data.erase("backdrop")
	level.build(data)


## shot keys: stage, from, to, time, dist, pitch, yaw, actors
func play_shot(shot: Dictionary) -> void:
	show_stage(int(shot.get("stage", 1)))
	_from = level._at(shot.get("from", [4, 4]))
	_to = level._at(shot.get("to", shot.get("from", [4, 4])))
	_time = float(shot.get("time", 12.0))
	_dist = float(shot.get("dist", 16.0))
	_pitch = float(shot.get("pitch", 0.6))
	_yaw = deg_to_rad(float(shot.get("yaw", 0.0)))
	_t = 0.0
	for a in _actors:
		a.queue_free()
	_actors.clear()
	for def in shot.get("actors", []):
		var holder := Node3D.new()
		var mat := level.make_actor_mat()
		var model := Humanoid.make(String(def[0]), mat)
		holder.add_child(model)
		holder.add_child(Fx.blob_shadow())
		var p: Vector2 = level._at([def[1], def[2]])
		holder.position = Vector3(p.x, 0, p.y)
		holder.rotation.y = -deg_to_rad(float(def[3]))
		var l := level.light_at(p)
		mat.set_shader_parameter("tint", Vector3(maxf(l.r, 0.5), maxf(l.g, 0.55), maxf(l.b, 0.55)) * 1.15)
		if def.size() > 4 and String(def[4]) != "":
			model.play(String(def[4]))
		add_child(holder)
		holder.set_meta("model", model)
		_actors.append(holder)
	_place()


func _process(delta: float) -> void:
	if level == null:
		return
	_t += delta
	for a in _actors:
		a.get_meta("model").animate(delta)
	_place()


func _place() -> void:
	var k := clampf(_t / maxf(_time, 0.01), 0.0, 1.0)
	# ease in and out so shots never start or stop dead
	k = k * k * (3.0 - 2.0 * k)
	var p := _from.lerp(_to, k)
	var focus := Vector3(p.x, 1.0, p.y)
	var off := Vector3(0, sin(_pitch) * _dist, cos(_pitch) * _dist).rotated(Vector3.UP, _yaw)
	cam.position = focus + off
	cam.look_at(focus)
	level.focus = focus
