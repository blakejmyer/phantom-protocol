class_name CastRig
extends SenaRig
## Everyone who is not Sena, as a skinned mesh on her Mixamo skeleton: guards,
## civilians and the story's cast. The meshes come from tools/make_cast.py and
## are skinned by tools/bake_cast.gd; the clips are hers, plus a male idle,
## walk and run. Driven by the same controls as the box figures, so
## Humanoid.make() hands one out wherever a baked mesh exists for the look.

const CAST := "res://assets/characters/"
const MALE := "res://assets/characters/cast/mixamo/"
const VISOR_BASE := Color(0.45, 0.95, 0.85)     # the visor colour painted into the atlas

static var _male: AnimationLibrary
static var _meta: Dictionary = {}

var _fem := false
var _armed := false
var _visor: ShaderMaterial
var _seated := false
var sit := false            # in a chair: thighs level, shins down
var sit_drop := 0.43
var _sat := false


static func has(look_name: String) -> bool:
	return ResourceLoader.exists(CAST + "%s/%s_skin.res" % [look_name, look_name])


static func make_cast(look_name: String, owner_mat: Material = null) -> CastRig:
	var r := CastRig.new()
	r.look = LOOKS.get(look_name, LOOKS["patrol"])
	r.mat = owner_mat
	r._src = owner_mat as ShaderMaterial
	r._build_rig("sena")
	r._dress(look_name)
	return r


func _dress(n: String) -> void:
	if _meta.is_empty():
		_meta = JSON.parse_string(FileAccess.get_file_as_string(CAST + "cast.json"))
	var info: Dictionary = _meta.get(n, {})
	_fem = bool(info.get("fem", false))
	scale = Vector3.ONE * float(info.get("scale", 1.0))
	mesh.mesh = load(CAST + "%s/%s_skin.res" % [n, n])
	material.set_shader_parameter("tex", load(CAST + "%s/%s.png" % [n, n]))
	material.set_shader_parameter("suit", Vector3.ONE)
	for i in mesh.mesh.get_surface_count():
		if mesh.mesh.surface_get_name(i) == "visor":
			_visor = material.duplicate()
			_visor.next_pass = null
			_visor.set_shader_parameter("shadow", Vector3.ONE)
			mesh.set_surface_override_material(i, _visor)
			visor_mat = _visor
		else:
			mesh.set_surface_override_material(i, material)
	if _male == null:
		_male = AnimationLibrary.new()
		for clip: String in ["idle", "walking", "running"]:
			var src: Node = (load(MALE + clip + "_male.fbx") as PackedScene).instantiate()
			var ap: AnimationPlayer = src.find_child("AnimationPlayer", true, false)
			var anim: Animation = ap.get_animation(ap.get_animation_list()[0]).duplicate()
			anim.loop_mode = Animation.LOOP_LINEAR
			_pin_hips(anim)
			_male.add_animation(clip, anim)
			src.free()
	player.add_animation_library("m", _male)
	_armed = String(look.get("gun", "")) == "smg"
	_rifle.visible = _armed
	_pistol.visible = false
	# a few things reach for the box figure's head (the portrait bust)
	head = Node3D.new()
	add_child(head)
	_clip = ""
	_set_clip("idle" if _fem else "m/idle", 0.0)
	player.advance(randf() * 2.0)


## Where a carried body sits relative to whoever has it over their shoulder
## (both facing the same way, as the paired clips were made).
const CARRY_OFFSET := Vector3(-0.10, 0.95, 0.0)


static func seat_carried(body: Node3D) -> void:
	body.position = CARRY_OFFSET


func set_rifle(_on: bool) -> void:
	pass


func set_visor(c: Color, pulse := 0.0) -> void:
	if _visor:
		var k := 1.0 + pulse * 0.5 * sin(pose_t * 12.0)
		_visor.set_shader_parameter("tint", Vector3(c.r / VISOR_BASE.r, c.g / VISOR_BASE.g, c.b / VISOR_BASE.b) * 1.15 * k)


func animate(dt: float) -> void:
	pose_t += dt
	var speed := 1.0
	var who := get_parent()
	var moving := move > 0.08
	if pose.begins_with("clip:"):
		_set_clip(pose.trim_prefix("clip:"))
	elif who is Guard and (who as Guard).carried:
		_set_clip("being_carried", 0.1)
		# the player holds the guard's node side-on at shoulder height, as it
		# did the box figure; undo that so the paired clips line up
		rotation.y = -PI * 0.5
		position = Basis(Vector3.UP, -PI * 0.5) * CARRY_OFFSET - Vector3(0, who.position.y, 0)
		_seated = true
	elif pose == "down":
		_set_clip("standing_react_death_right", 0.08)
	elif pose == "hit":
		_set_clip("hit_reaction", 0.05)
		speed = 1.6
		if pose_t > 0.35:
			pose = ""
	elif pose == "confused" and who is Guard:
		# caught in a choke hold
		_set_clip("being_strangled", 0.12)
	elif pose == "confused" and move > 0.3:
		# a frightened bystander, running for it
		_set_clip("fast_run" if _fem else "m/running", 0.1)
		speed = clampf(move * 1.1, 0.9, 1.4)
	elif pose == "confused" and crouch > 0.5:
		_set_clip("crouching_idle", 0.15)      # cowering
		speed = 1.8
	elif pose == "confused":
		_set_clip("hit_reaction", 0.2)         # dazed: someone has just been in their head
		speed = 0.35
	elif pose == "hack":
		_set_clip("kneeling_inspecting")
	elif _armed and aim > 0.5:
		_set_clip("firing_rifle", 0.1)
	elif crouch > 0.5:
		_set_clip("crouching_walk" if moving else "crouching_idle")
		speed = clampf(move * 1.6, 0.5, 1.6) if moving else 1.0
	elif move > 0.72:
		_set_clip("fast_run" if _fem else "m/running")
		speed = clampf(move * 0.95, 0.8, 1.3)
	elif moving:
		_set_clip("walking" if _fem else "m/walking")
		speed = clampf(move * 2.1, 0.6, 1.5)
	else:
		_set_clip("idle" if _fem else "m/idle", 0.2)
	var held := who is Guard and (who as Guard).carried
	if _seated and not held:
		_seated = false
		rotation.y = 0.0
		position = Vector3.ZERO
	_rifle.visible = _armed and not held and _clip != "being_carried"
	player.advance(dt * speed)
	if sit and not held and pose != "down":
		_sat = true
		position.y = -sit_drop
		for side in ["Left", "Right"]:
			var up := skeleton.find_bone("mixamorig_%sUpLeg" % side)
			var lo := skeleton.find_bone("mixamorig_%sLeg" % side)
			if up >= 0 and lo >= 0:
				skeleton.set_bone_pose_rotation(up, skeleton.get_bone_rest(up).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, -PI * 0.5))
				skeleton.set_bone_pose_rotation(lo, skeleton.get_bone_rest(lo).basis.get_rotation_quaternion() * Quaternion(Vector3.RIGHT, PI * 0.5))
	elif _sat:
		_sat = false
		position.y = 0.0
	_secondary(dt)
	if _src:
		for p in PARAMS:
			var v: Variant = _src.get_shader_parameter(p)
			if v != null:
				material.set_shader_parameter(p, v)
				if _visor and p != "tint":
					_visor.set_shader_parameter(p, v)
