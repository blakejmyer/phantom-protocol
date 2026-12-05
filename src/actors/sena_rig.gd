class_name SenaRig
extends Humanoid
## Sena as a skinned mesh on Mixamo's skeleton, driven through the same
## controls as the box figures (move, crouch, aim, pose, roll_k), so anything
## that owns a Humanoid can own her instead.
##
## The rigged figure comes from mixamo/idle.fbx (the one clip exported with
## skin); every other FBX in that folder contributes its animation under the
## file's name. Faces +X like the box figures.

const DIR := "res://assets/characters/sena/mixamo/"
const SKIN := "idle"
# Clips that loop on the spot: drift of the hips over the ground is removed so
# the game moves her, not the animation.
const LOOPS := ["idle", "walking", "fast_run", "crouching_idle", "crouching_walk", "pistol_aim_idle",
	"pistol_walk", "carrying_idle", "walking_carrying", "wall_idle", "firing_rifle", "being_carried",
	"kneeling_inspecting", "talking_on_phone", "strangling", "being_strangled"]
# One-shots that are pinned too, because their owner moves her through them.
const PINNED := ["stand_to_roll", "hit_reaction", "petting"]
# Jacket colour for each suit pattern (multiplies the grey of the texture).
const SUIT_TINT := {
	"sena": Color(1.0, 1.0, 1.0), "sena_light": Color(1.45, 1.45, 1.42),
	"sena_dark": Color(0.36, 0.37, 0.40), "sena_camo": Color(0.66, 0.74, 0.46),
}
const PARAMS := ["tint", "flash", "camo", "shimmer", "dash", "fade", "fog_color", "fog_near", "fog_far"]

static var _library: AnimationLibrary
static var pin_everything := false   # previews: loop and pin every clip

var skeleton: Skeleton3D
var player: AnimationPlayer
var mesh: MeshInstance3D
var material: ShaderMaterial
var carrying := false
var on_call := false
var wall := false
static var roll_track := PackedVector2Array()    # (time, forward travel) of the roll clip, before pinning
const ROLL_T0 := 0.22
const ROLL_T1 := 1.45
const ROLL_T1_LOW := 1.22
var _src: ShaderMaterial          # the owner's actor material, mirrored every frame
var _pistol: Node3D
var _clip := ""
var _last_pos := Vector3.ZERO


## material: the owner's actor material, if any. Its light, camo, flash and
## fade are copied onto her every frame, and her weapons are drawn with it.
static func make_rig(look_name := "sena", owner_mat: ShaderMaterial = null) -> SenaRig:
	var r := SenaRig.new()
	r.look = LOOKS.get(look_name, LOOKS["sena"])
	r.mat = owner_mat
	r._src = owner_mat
	r._build_rig(look_name)
	return r


func _build_rig(look_name: String) -> void:
	var scene: Node3D = (load(DIR + SKIN + ".fbx") as PackedScene).instantiate()
	# Mixamo read the metre-scale OBJ as centimetres; the FBX faces +Z
	scene.scale = Vector3.ONE * 100.0
	scene.rotation.y = PI * 0.5
	add_child(scene)
	skeleton = scene.find_child("Skeleton3D", true, false)
	player = scene.find_child("AnimationPlayer", true, false)
	mesh = scene.find_children("*", "MeshInstance3D", true, false)[0]
	# skinned bounds are tiny at the FBX's scale; never cull her by them
	mesh.extra_cull_margin = 4.0
	material = ShaderMaterial.new()
	material.shader = load("res://shaders/toon.gdshader")
	material.set_shader_parameter("tex", load("res://assets/characters/sena/sena.png"))
	material.set_shader_parameter("light_dir", Vector3(-0.3, 0.85, 0.42))
	material.set_shader_parameter("tint", Vector3(1.12, 1.12, 1.12))
	var st: Color = SUIT_TINT.get(look_name, Color.WHITE)
	material.set_shader_parameter("suit", Vector3(st.r, st.g, st.b))
	if _src and _src.next_pass:
		material.next_pass = _src.next_pass       # the see-through-walls outline
	for i in mesh.mesh.get_surface_count():
		mesh.set_surface_override_material(i, material)
	if _library == null:
		_library = _load_library()
	for lib in player.get_animation_library_list():
		player.remove_animation_library(lib)
	player.add_animation_library("", _library)
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_build_weapons()
	_set_clip("idle", 0.0)


static func _load_library() -> AnimationLibrary:
	var lib := AnimationLibrary.new()
	for f in DirAccess.get_files_at(DIR):
		# exported builds list the .import stubs rather than the source files
		f = f.trim_suffix(".import")
		if not f.ends_with(".fbx") or lib.has_animation(f.get_basename()):
			continue
		var src: Node = (load(DIR + f) as PackedScene).instantiate()
		var ap: AnimationPlayer = src.find_child("AnimationPlayer", true, false)
		if ap and ap.get_animation_list().size() > 0:
			var anim: Animation = ap.get_animation(ap.get_animation_list()[0]).duplicate()
			var clip := f.get_basename()
			if clip in LOOPS or pin_everything:
				anim.loop_mode = Animation.LOOP_LINEAR
			if clip == "stand_to_roll":
				_read_roll(anim)
			if clip in LOOPS or clip in PINNED or pin_everything:
				_pin_hips(anim)
			lib.add_animation(clip, anim)
		src.free()
	return lib


static func _read_roll(anim: Animation) -> void:
	roll_track = PackedVector2Array()
	for t in anim.get_track_count():
		if anim.track_get_type(t) == Animation.TYPE_POSITION_3D and String(anim.track_get_path(t)).ends_with("Hips"):
			for k in anim.track_get_key_count(t):
				var v: Vector3 = anim.track_get_key_value(t, k)
				roll_track.append(Vector2(anim.track_get_key_time(t, k), v.z))


static func _roll_z(time: float) -> float:
	for i in range(1, roll_track.size()):
		if roll_track[i].x >= time:
			var a := roll_track[i - 1]
			var b := roll_track[i]
			return lerpf(a.y, b.y, clampf((time - a.x) / maxf(b.x - a.x, 0.0001), 0.0, 1.0))
	return roll_track[roll_track.size() - 1].y if roll_track.size() > 0 else 0.0


## How far through its travel the roll clip is at k (0..1 of the roll).
static func roll_frac(k: float) -> float:
	if roll_track.size() < 2:
		return k
	var z0 := _roll_z(ROLL_T0)
	var z1 := _roll_z(ROLL_T1)
	return clampf((_roll_z(lerpf(ROLL_T0, ROLL_T1, k)) - z0) / maxf(z1 - z0, 0.00001), 0.0, 1.0)


## Hold the hips over the origin in the ground plane (keeps the bob).
static func _pin_hips(anim: Animation) -> void:
	for t in anim.get_track_count():
		if anim.track_get_type(t) == Animation.TYPE_POSITION_3D and String(anim.track_get_path(t)).ends_with("Hips"):
			for k in anim.track_get_key_count(t):
				var v: Vector3 = anim.track_get_key_value(t, k)
				anim.track_set_key_value(t, k, Vector3(0.0, v.y, 0.0))


## Sidearm (with its suppressor) and the van rifle, carried on the right hand
## bone and drawn with the owner's material like every other prop.
func _build_weapons() -> void:
	var hand := BoneAttachment3D.new()
	hand.bone_name = "mixamorig_RightHand"
	skeleton.add_child(hand)
	var grip := Node3D.new()
	hand.add_child(grip)
	# In the T-pose the right hand's fingers point along -X with the thumb forward (+Z).
	# A weapon is modelled barrel +X, top +Y: barrel along the fingers, top to the thumb.
	var rest := skeleton.get_bone_global_rest(skeleton.find_bone("mixamorig_RightHand")).basis.orthonormalized()
	var want := Basis(Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0))
	grip.basis = (rest.inverse() * want).scaled(Vector3.ONE * 0.01)
	grip.position = rest.inverse() * Vector3(-0.0009, -0.0002, 0.0003)
	var wmat: Material = _src
	if wmat == null:
		# no owner (previews): weapons still want the prop atlas, not her texture
		var am := ShaderMaterial.new()
		am.shader = load("res://shaders/actor.gdshader")
		am.set_shader_parameter("atlas", Tex.texture)
		am.set_shader_parameter("tint", Vector3(1.2, 1.2, 1.2))
		am.set_shader_parameter("fog_near", 90.0)
		am.set_shader_parameter("fog_far", 100.0)
		wmat = am
	var white := Tex.uv("white")
	var dark := Color(0.06, 0.065, 0.07)
	var mb := MeshBuf.new()
	mb.cube(Vector3(0.07, 0.0, 0), Vector3(0.10, 0.028, 0.02), dark, white)
	mb.cube(Vector3(0.20, 0.0, 0), Vector3(0.05, 0.02, 0.016), Color(0.10, 0.11, 0.12), white)
	mb.cube(Vector3(0.0, -0.06, 0), Vector3(0.022, 0.05, 0.018), dark, white)
	_pistol = Node3D.new()
	_pistol.add_child(mb.instance(wmat))
	grip.add_child(_pistol)
	gun = _pistol
	var sb := MeshBuf.new()
	sb.cube(Vector3(0.335, 0.0, 0), Vector3(0.085, 0.022, 0.022), Color(0.05, 0.055, 0.06), white)
	_sup = Node3D.new()
	_sup.add_child(sb.instance(wmat))
	_sup.visible = false
	_pistol.add_child(_sup)
	var body := Color(0.075, 0.08, 0.085)
	var poly := Color(0.13, 0.14, 0.15)
	var rb := MeshBuf.new()
	for b in [
		[Vector3(0.05, 0.012, 0), Vector3(0.27, 0.042, 0.028), body],
		[Vector3(-0.14, 0.022, 0), Vector3(0.09, 0.058, 0.032), poly],
		[Vector3(-0.235, -0.01, 0), Vector3(0.012, 0.055, 0.03), body],
		[Vector3(-0.11, -0.115, 0), Vector3(0.028, 0.075, 0.02), body],
		[Vector3(0.02, -0.065, 0), Vector3(0.02, 0.042, 0.018), poly],
		[Vector3(0.20, -0.028, 0), Vector3(0.10, 0.03, 0.033), poly],
		[Vector3(0.375, 0.012, 0), Vector3(0.06, 0.013, 0.013), Color(0.04, 0.04, 0.045)],
		[Vector3(0.44, 0.012, 0), Vector3(0.018, 0.02, 0.02), Color(0.04, 0.04, 0.045)],
		[Vector3(0.08, 0.066, 0), Vector3(0.16, 0.008, 0.012), body],
		[Vector3(0.06, 0.095, 0), Vector3(0.04, 0.022, 0.016), poly],
	]:
		rb.cube(b[0], b[1], b[2], white)
	_rifle = Node3D.new()
	_rifle.add_child(rb.instance(wmat))
	_rifle.visible = false
	grip.add_child(_rifle)


func set_rifle(on: bool) -> void:
	_rifle.visible = on
	_pistol.visible = not on


func set_silencer(on: bool) -> void:
	_sup.visible = on


func set_visor(_c: Color, _pulse := 0.0) -> void:
	pass


func clips() -> PackedStringArray:
	return player.get_animation_list()


func _set_clip(clip: String, blend := 0.14) -> void:
	if clip == _clip or not player.has_animation(clip):
		return
	_clip = clip
	player.play(clip, blend)


## Preview helper: loop one clip regardless of the controls.
func force_clip(clip: String) -> void:
	pose = "clip:" + clip


func animate(dt: float) -> void:
	pose_t += dt
	var speed := 1.0
	var seek := -1.0
	var hold_gun := false
	if pose.begins_with("clip:"):
		_set_clip(pose.trim_prefix("clip:"))
	elif pose == "down":
		_set_clip("standing_react_death_right", 0.08)
	elif pose == "roll":
		# the owner drives the tumble from 0 to 1
		_set_clip("stand_to_roll", 0.06)
		seek = lerpf(ROLL_T0, ROLL_T1, clampf(roll_k, 0.0, 1.0))
	elif pose == "choke":
		# the hold, standing, for as long as it lasts
		_set_clip("strangling", 0.12)
	elif pose == "strike":
		_set_clip("strangling", 0.08)
		speed = 1.5
		if pose_t > 0.6:
			pose = ""
	elif pose == "knock":
		_set_clip("petting", 0.08)
		speed = 2.2
		if pose_t > 0.45:
			pose = ""
	elif pose == "hit":
		_set_clip("hit_reaction", 0.05)
		speed = 1.6
		if pose_t > 0.35:
			pose = ""
	elif pose == "hack":
		_set_clip("kneeling_inspecting")
	elif wall and not carrying and aim < 0.5:
		_set_clip("wall_idle", 0.15)
	elif on_call:
		_set_clip("talking_on_phone", 0.25)
	else:
		var moving := move > 0.08
		if _rifle.visible and aim > 0.5:
			_set_clip("firing_rifle")
			hold_gun = true
		elif carrying:
			_set_clip("walking_carrying" if moving else "carrying_idle")
			speed = clampf(move * 2.2, 0.6, 1.6) if moving else 1.0
		elif aim > 0.5:
			_set_clip("pistol_walk" if moving else "pistol_aim_idle")
			speed = clampf(move * 2.4, 0.6, 1.5) if moving else 1.0
			hold_gun = true
		elif crouch > 0.5:
			_set_clip("crouching_walk" if moving else "crouching_idle")
			speed = clampf(move * 1.6, 0.5, 1.6) if moving else 1.0
		elif move > 0.72:
			_set_clip("fast_run")
			speed = clampf(move * 0.95, 0.8, 1.3)
		elif moving:
			_set_clip("walking")
			speed = clampf(move * 2.1, 0.6, 1.5)
		else:
			_set_clip("idle", 0.2)
	if seek >= 0.0:
		# let the cross-fade into the clip run, then put it where the owner wants it
		player.advance(dt)
		player.seek(seek, true)
	else:
		player.advance(dt * speed)
	# the sidearm stays holstered (hidden) unless it is up, as with the box figure's low carry
	_pistol.visible = not _rifle.visible and hold_gun
	_secondary(dt)
	if _src:
		for p in PARAMS:
			var v: Variant = _src.get_shader_parameter(p)
			if v != null:
				material.set_shader_parameter(p, v)


## World-space wind on her hair and jacket, roughly metres per second
## (an open van door at speed is about 12).
var wind := Vector3.ZERO
var _hair := Vector3.ZERO      # where each spring has swung to, in her own frame, metres
var _hair_v := Vector3.ZERO
var _cloth := Vector3.ZERO
var _cloth_v := Vector3.ZERO
var _last_yaw := 0.0
var _last_vel := Vector3.ZERO


## Hair and jacket as two damped springs. Each is dragged behind her when she
## moves, thrown outward when she turns, kicked when she stops or starts, and
## leant on by the wind; the shader bends the mesh to follow.
func _secondary(dt: float) -> void:
	dt = minf(dt, 0.05)
	var here := global_position
	var vel := (here - _last_pos) / maxf(dt, 0.001)
	_last_pos = here
	if vel.length() > 40.0:
		vel = Vector3.ZERO            # a teleport, not a gust
	var inv := global_transform.basis.orthonormalized().inverse()
	var yaw := global_rotation.y
	var spin := angle_difference(_last_yaw, yaw) / maxf(dt, 0.001)
	_last_yaw = yaw
	var accel := ((vel - _last_vel) / maxf(dt, 0.001)).limit_length(60.0)
	_last_vel = vel
	# the air she feels: wind, less her own motion
	var air := inv * (wind - vel)
	var kick := inv * (-accel)
	var swing := Vector3(0, 0, clampf(spin, -12.0, 12.0))      # turning throws things sideways
	var hair_goal := (air * 0.011 + swing * 0.006).limit_length(0.13)
	var cloth_goal := (air * 0.007 + swing * 0.004).limit_length(0.09)
	_hair_v += ((hair_goal - _hair) * 120.0 - _hair_v * 7.0 + kick * 0.010) * dt
	_hair += _hair_v * dt
	_cloth_v += ((cloth_goal - _cloth) * 80.0 - _cloth_v * 6.0 + kick * 0.006) * dt
	_cloth += _cloth_v * dt
	_hair = _hair.limit_length(0.18)
	_cloth = _cloth.limit_length(0.12)
	# her frame faces +X; the mesh's own frame faces +Z, in the FBX's centimetres
	material.set_shader_parameter("hair_push", Vector3(-_hair.z, _hair.y, _hair.x) * 0.01)
	material.set_shader_parameter("cloth_push", Vector3(-_cloth.z, _cloth.y, _cloth.x) * 0.01)
	material.set_shader_parameter("flutter", clampf(air.length() / 12.0, 0.0, 1.0))
