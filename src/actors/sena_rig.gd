class_name SenaRig
extends Node3D
## Sena as a skinned mesh on Mixamo's skeleton. The rigged figure comes from
## mixamo/idle.fbx (the one clip exported with skin); every other FBX in that
## folder contributes its animation under the file's name.
## Faces +X like the box figures, so it can stand in for a Humanoid.

const DIR := "res://assets/characters/sena/mixamo/"
const SKIN := "idle"
# Clips that should stay on the spot: sideways and forward drift of the hips is
# removed so the game moves her, not the animation.
const LOOPS := ["idle", "walking", "fast_run", "crouching_idle", "crouching_walk", "pistol_aim_idle",
	"pistol_walk", "carrying_idle", "walking_carrying", "wall_idle", "firing_rifle", "being_carried"]

static var _library: AnimationLibrary
static var pin_everything := false   # previews: loop and pin every clip

var skeleton: Skeleton3D
var player: AnimationPlayer
var mesh: MeshInstance3D
var material: ShaderMaterial


static func make() -> SenaRig:
	var r := SenaRig.new()
	r._build()
	return r


func _build() -> void:
	var scene: Node3D = (load(DIR + SKIN + ".fbx") as PackedScene).instantiate()
	# Mixamo read the metre-scale OBJ as centimetres; the FBX faces +Z
	scene.scale = Vector3.ONE * 100.0
	scene.rotation.y = PI * 0.5
	add_child(scene)
	skeleton = scene.find_child("Skeleton3D", true, false)
	player = scene.find_child("AnimationPlayer", true, false)
	mesh = scene.find_children("*", "MeshInstance3D", true, false)[0]
	material = ShaderMaterial.new()
	material.shader = load("res://shaders/toon.gdshader")
	material.set_shader_parameter("tex", load("res://assets/characters/sena/sena.png"))
	material.set_shader_parameter("light_dir", Vector3(0.75, 0.8, 0.45))
	material.set_shader_parameter("tint", Vector3(1.12, 1.12, 1.12))
	# hair sways from the tips of the lock strip of the atlas (units are the FBX's centimetres)
	material.set_shader_parameter("sway", 0.0005)
	material.set_shader_parameter("sway_rect", Vector4(160.0 / 256.0, 0.0, 192.0 / 256.0, 64.0 / 256.0))
	for i in mesh.mesh.get_surface_count():
		mesh.set_surface_override_material(i, material)
	if _library == null:
		_library = _load_library()
	for lib in player.get_animation_library_list():
		player.remove_animation_library(lib)
	player.add_animation_library("", _library)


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
				_pin_hips(anim)
			lib.add_animation(clip, anim)
		src.free()
	return lib


## Hold the hips over the origin in the ground plane (keeps the bob).
static func _pin_hips(anim: Animation) -> void:
	for t in anim.get_track_count():
		if anim.track_get_type(t) == Animation.TYPE_POSITION_3D and String(anim.track_get_path(t)).ends_with("Hips"):
			var first: Vector3 = anim.track_get_key_value(t, 0)
			if pin_everything:
				first = Vector3(0.0, first.y, 0.0)   # paired clips start off-centre
			for k in anim.track_get_key_count(t):
				var v: Vector3 = anim.track_get_key_value(t, k)
				anim.track_set_key_value(t, k, Vector3(first.x, v.y, first.z))


func clips() -> PackedStringArray:
	return player.get_animation_list()


func play(clip: String, blend := 0.15) -> void:
	if player.has_animation(clip) and player.current_animation != clip:
		player.play(clip, blend)


## Local-space push on the hair (movement, wind), in metres.
func set_wind(v: Vector3) -> void:
	material.set_shader_parameter("wind", v * 0.01)
