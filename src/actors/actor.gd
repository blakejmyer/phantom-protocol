class_name Actor
extends Node3D
## Base for everything that walks the stage. Gameplay is 2D on the XZ plane:
## `pos` is Vector2(x, z) and `ang` is the facing in radians (0 = east, +x).

var stage: Node = null
var level: Level = null
var pos := Vector2.ZERO
var ang := 0.0
var radius := 0.32
var alive := true
var model: Humanoid = null
var mat: ShaderMaterial = null
var _flash := 0.0


func dir() -> Vector2:
	return Vector2(cos(ang), sin(ang))


func opens_doors() -> bool:
	return alive


func blocks() -> bool:
	return alive


func place(p: Vector2, a := 0.0) -> void:
	pos = p
	ang = a
	sync()


func sync() -> void:
	position = Vector3(pos.x, 0.0, pos.y)
	rotation.y = -ang


func turn_toward(target: float, rate: float, dt: float) -> void:
	ang = rotate_toward(ang, target, rate * dt)


func update_material(dt: float) -> void:
	if mat == null:
		return
	var l := level.light_at(pos)
	# characters never sink fully into the dark: keep a readable floor
	mat.set_shader_parameter("tint", Vector3(maxf(l.r, 0.42), maxf(l.g, 0.46), maxf(l.b, 0.46)) * 1.15)
	if _flash > 0.0:
		_flash = maxf(_flash - dt * 5.0, 0.0)
	mat.set_shader_parameter("flash", _flash)


func hit_flash() -> void:
	_flash = 0.9
