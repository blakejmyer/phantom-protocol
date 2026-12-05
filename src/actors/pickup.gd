class_name Pickup
extends Node3D
## Floating collectible: ammunition, repair gel, a memory shard (lore) or a
## mission item. Walk over it to take it.

const COLORS := {
	"ammo": Color(0.85, 0.66, 0.30),
	"gel": Color(0.45, 0.95, 0.70),
	"shard": Color(0.55, 0.85, 1.0),
	"item": Color(1.0, 0.72, 0.25),
	"gear": Color(0.55, 1.0, 0.9),
	"key": Color(1.0, 0.45, 0.35),
}

var stage: Node
var level: Level
var kind := "ammo"
var id := ""
var pos := Vector2.ZERO
var taken := false
var actions: Array = []
var objective := ""
var label := ""
var _body: MeshInstance3D
var _glow: MeshInstance3D
var _t := 0.0


func init(s: Node, lv: Level, def: Dictionary) -> void:
	stage = s
	level = lv
	kind = def.get("kind", "ammo")
	id = def.get("id", "%s@%s" % [kind, str(def["at"])])
	actions = def.get("do", [])
	objective = def.get("objective", "")
	label = def.get("label", "")
	pos = lv._at(def["at"])
	position = Vector3(pos.x, 0, pos.y)
	var col: Color = COLORS.get(kind, Color.WHITE)
	var mb := MeshBuf.new()
	var w := Tex.uv("white")
	match kind:
		"ammo":
			mb.cube(Vector3.ZERO, Vector3(0.16, 0.09, 0.11), Color.WHITE, w)
			mb.cube(Vector3(0, 0.11, 0), Vector3(0.12, 0.02, 0.08), Color(0.5, 0.5, 0.5), w)
		"gel":
			mb.cube(Vector3.ZERO, Vector3(0.08, 0.16, 0.08), Color.WHITE, w)
			mb.cube(Vector3(0, 0.19, 0), Vector3(0.05, 0.03, 0.05), Color(0.5, 0.5, 0.5), w)
		"gear":
			# a sealed kit case
			mb.cube(Vector3.ZERO, Vector3(0.22, 0.12, 0.15), Color.WHITE, w)
			mb.cube(Vector3(0, 0.14, 0), Vector3(0.08, 0.02, 0.03), Color(0.5, 0.5, 0.5), w)
		_:
			# a flat data wafer standing on edge
			mb.cube(Vector3.ZERO, Vector3(0.14, 0.18, 0.02), Color.WHITE, w)
			mb.cube(Vector3(0, 0, 0), Vector3(0.07, 0.09, 0.03), Color(0.4, 0.4, 0.4), w)
	_body = MeshInstance3D.new()
	_body.mesh = mb.commit()
	_body.material_override = Fx.emit_mat(col)
	_body.position.y = 0.7
	add_child(_body)
	_glow = Fx.disc(0.55, Color(col.r, col.g, col.b, 0.35), Color(col.r, col.g, col.b, 0.0), false, 10, 0.05)
	add_child(_glow)
	_t = randf() * 6.0


func tick(dt: float) -> void:
	if taken:
		return
	_t += dt
	_body.rotation.y = _t * 2.2
	_body.position.y = 0.7 + sin(_t * 2.6) * 0.07
	var p: Player = stage.player
	if not p.dead and p.pos.distance_to(pos) < 0.95:
		take()


func take(silent := false) -> void:
	taken = true
	visible = false
	if not silent:
		stage.on_pickup(self)
