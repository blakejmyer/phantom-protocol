class_name Humanoid
extends Node3D
## Segmented low-poly figure built from boxes, animated procedurally.
## Faces +X. One instance per character; "look" picks colours and gear.

const HIP_Y := 0.95

const LOOKS := {
	"sena": {
		"skin": Color(0.86, 0.72, 0.62), "hair": Color(0.80, 0.82, 0.77), "hair_style": "swept",
		"top": Color(0.96, 0.40, 0.08), "top2": Color(0.99, 0.78, 0.30), "legs": Color(0.82, 0.31, 0.07),
		"boots": Color(0.07, 0.08, 0.09), "arm_r": Color(0.09, 0.10, 0.11), "collar": true, "gun": "pistol",
		"stripe": true, "fem": true, "under": Color(0.10, 0.13, 0.14),
	},
	# her suit can be re-patterned in the field (see Player.SUITS)
	"sena_light": {
		"skin": Color(0.86, 0.72, 0.62), "hair": Color(0.80, 0.82, 0.77), "hair_style": "swept",
		"top": Color(0.80, 0.82, 0.78), "top2": Color(0.58, 0.62, 0.60), "legs": Color(0.68, 0.70, 0.67),
		"boots": Color(0.42, 0.44, 0.43), "arm_r": Color(0.55, 0.57, 0.56), "collar": true, "gun": "pistol",
		"stripe": true, "fem": true, "under": Color(0.60, 0.63, 0.61),
	},
	"sena_dark": {
		"skin": Color(0.86, 0.72, 0.62), "hair": Color(0.80, 0.82, 0.77), "hair_style": "swept",
		"top": Color(0.08, 0.10, 0.11), "top2": Color(0.16, 0.26, 0.27), "legs": Color(0.06, 0.07, 0.08),
		"boots": Color(0.04, 0.04, 0.05), "arm_r": Color(0.05, 0.06, 0.06), "collar": true, "gun": "pistol",
		"stripe": true, "fem": true, "under": Color(0.05, 0.06, 0.07),
	},
	"sena_camo": {
		"skin": Color(0.86, 0.72, 0.62), "hair": Color(0.80, 0.82, 0.77), "hair_style": "swept",
		"top": Color(0.30, 0.37, 0.24), "top2": Color(0.52, 0.46, 0.28), "legs": Color(0.40, 0.36, 0.22),
		"boots": Color(0.14, 0.15, 0.11), "arm_r": Color(0.20, 0.25, 0.16), "collar": true, "gun": "pistol",
		"stripe": true, "fem": true, "under": Color(0.44, 0.40, 0.26),
	},
	"patrol": {
		"skin": Color(0.78, 0.66, 0.56), "hair": Color(0.10, 0.10, 0.10), "hair_style": "none",
		"top": Color(0.33, 0.38, 0.31), "top2": Color(0.20, 0.24, 0.20), "legs": Color(0.20, 0.23, 0.21),
		"boots": Color(0.08, 0.09, 0.09), "helmet": Color(0.17, 0.20, 0.19), "visor": true, "gun": "smg",
		"coat": true,
	},
	"corp": {
		"skin": Color(0.80, 0.68, 0.58), "hair": Color(0.09, 0.09, 0.10), "hair_style": "crop",
		"top": Color(0.15, 0.19, 0.28), "top2": Color(0.78, 0.80, 0.74), "legs": Color(0.12, 0.15, 0.21),
		"boots": Color(0.06, 0.06, 0.07), "visor": true, "gun": "smg", "tie": true,
	},
	"dock": {
		"skin": Color(0.74, 0.62, 0.52), "hair": Color(0.10, 0.10, 0.10), "hair_style": "none",
		"top": Color(0.22, 0.27, 0.30), "top2": Color(0.80, 0.50, 0.18), "legs": Color(0.17, 0.20, 0.23),
		"boots": Color(0.08, 0.08, 0.08), "helmet": Color(0.66, 0.54, 0.20), "visor": true, "gun": "smg",
		"vest": true,
	},
	"lab": {
		"skin": Color(0.80, 0.70, 0.62), "hair": Color(0.10, 0.10, 0.10), "hair_style": "none",
		"top": Color(0.66, 0.72, 0.66), "top2": Color(0.30, 0.52, 0.48), "legs": Color(0.56, 0.62, 0.57),
		"boots": Color(0.20, 0.24, 0.23), "helmet": Color(0.70, 0.76, 0.70), "visor": true, "gun": "smg",
	},
	"ministry": {
		"skin": Color(0.76, 0.66, 0.58), "hair": Color(0.08, 0.08, 0.08), "hair_style": "none",
		"top": Color(0.10, 0.12, 0.13), "top2": Color(0.20, 0.42, 0.40), "legs": Color(0.09, 0.10, 0.11),
		"boots": Color(0.05, 0.05, 0.06), "helmet": Color(0.08, 0.09, 0.10), "visor": true, "gun": "smg",
		"vest": true, "pads": true,
	},
	"heavy": {
		"skin": Color(0.72, 0.62, 0.54), "hair": Color(0.08, 0.08, 0.08), "hair_style": "none",
		"top": Color(0.16, 0.18, 0.17), "top2": Color(0.62, 0.50, 0.18), "legs": Color(0.13, 0.15, 0.14),
		"boots": Color(0.05, 0.05, 0.06), "helmet": Color(0.14, 0.16, 0.15), "visor": true, "gun": "smg",
		"vest": true, "pads": true, "bulk": 1.22,
	},
	"seeker": {
		"skin": Color(0.84, 0.86, 0.82), "hair": Color(0.08, 0.08, 0.08), "hair_style": "none",
		"top": Color(0.26, 0.28, 0.29), "top2": Color(0.84, 0.86, 0.80), "legs": Color(0.18, 0.20, 0.21),
		"boots": Color(0.80, 0.82, 0.78), "helmet": Color(0.84, 0.86, 0.80), "visor": true, "gun": "smg",
		"pads": true, "mask": true,
	},
	# ---- the public
	"civ_suit": {
		"skin": Color(0.80, 0.68, 0.58), "hair": Color(0.10, 0.10, 0.11), "hair_style": "crop",
		"top": Color(0.20, 0.22, 0.27), "top2": Color(0.82, 0.82, 0.78), "legs": Color(0.17, 0.18, 0.22),
		"boots": Color(0.07, 0.07, 0.08), "tie": true,
	},
	"civ_office": {
		"skin": Color(0.88, 0.76, 0.68), "hair": Color(0.16, 0.12, 0.11), "hair_style": "long", "fem": true,
		"top": Color(0.80, 0.80, 0.74), "under": Color(0.24, 0.26, 0.32), "top2": Color(0.3, 0.3, 0.3), "legs": Color(0.24, 0.26, 0.32),
		"boots": Color(0.10, 0.09, 0.09),
	},
	"civ_coat": {
		"skin": Color(0.84, 0.72, 0.64), "hair": Color(0.30, 0.22, 0.16), "hair_style": "bun", "fem": true,
		"top": Color(0.62, 0.52, 0.40), "top2": Color(0.4, 0.3, 0.2), "legs": Color(0.20, 0.20, 0.22),
		"boots": Color(0.16, 0.12, 0.10), "coat": true,
	},
	"civ_casual": {
		"skin": Color(0.78, 0.66, 0.56), "hair": Color(0.12, 0.11, 0.10), "hair_style": "messy",
		"top": Color(0.48, 0.30, 0.26), "top2": Color(0.3, 0.3, 0.3), "legs": Color(0.26, 0.32, 0.40),
		"boots": Color(0.74, 0.74, 0.70),
	},
	"civ_elder": {
		"skin": Color(0.80, 0.70, 0.62), "hair": Color(0.72, 0.72, 0.70), "hair_style": "crop",
		"top": Color(0.42, 0.44, 0.36), "top2": Color(0.3, 0.3, 0.3), "legs": Color(0.30, 0.28, 0.24),
		"boots": Color(0.14, 0.12, 0.10), "coat": true, "scale": 0.94,
	},
	"civ_teen": {
		"skin": Color(0.86, 0.74, 0.66), "hair": Color(0.14, 0.13, 0.15), "hair_style": "swept", "fem": true,
		"top": Color(0.30, 0.42, 0.52), "under": Color(0.78, 0.78, 0.74), "top2": Color(0.3, 0.3, 0.3), "legs": Color(0.16, 0.17, 0.20),
		"boots": Color(0.78, 0.78, 0.74), "phones": true, "scale": 0.93,
	},
	"civ_worker": {
		"skin": Color(0.74, 0.62, 0.52), "hair": Color(0.10, 0.10, 0.10), "hair_style": "none",
		"top": Color(0.34, 0.42, 0.50), "top2": Color(0.86, 0.62, 0.20), "legs": Color(0.28, 0.34, 0.42),
		"boots": Color(0.12, 0.11, 0.10), "helmet": Color(0.82, 0.70, 0.24), "vest": true,
	},
	"civ_vendor": {
		"skin": Color(0.78, 0.66, 0.56), "hair": Color(0.18, 0.16, 0.15), "hair_style": "crop",
		"top": Color(0.84, 0.84, 0.80), "top2": Color(0.22, 0.34, 0.44), "legs": Color(0.22, 0.22, 0.24),
		"boots": Color(0.10, 0.10, 0.10), "vest": true,
	},
	"civ_child": {
		"skin": Color(0.90, 0.78, 0.70), "hair": Color(0.12, 0.11, 0.10), "hair_style": "messy",
		"top": Color(0.84, 0.70, 0.26), "top2": Color(0.3, 0.3, 0.3), "legs": Color(0.22, 0.26, 0.36),
		"boots": Color(0.80, 0.30, 0.26), "scale": 0.68, "big_head": true,
	},
	"ceo": {
		"skin": Color(0.82, 0.70, 0.60), "hair": Color(0.44, 0.44, 0.45), "hair_style": "slick",
		"top": Color(0.16, 0.17, 0.20), "top2": Color(0.86, 0.86, 0.82), "legs": Color(0.14, 0.15, 0.18),
		"boots": Color(0.05, 0.05, 0.06), "tie": true, "glasses": true, "bulk": 1.1,
	},
	"oyama": {
		"skin": Color(0.76, 0.64, 0.54), "hair": Color(0.56, 0.58, 0.57), "hair_style": "long", "fem": true,
		"top": Color(0.28, 0.30, 0.31), "top2": Color(0.74, 0.76, 0.70), "legs": Color(0.22, 0.24, 0.25),
		"boots": Color(0.06, 0.06, 0.07), "tie": true, "glasses": true,
	},
	"moth": {
		"skin": Color(0.80, 0.68, 0.58), "hair": Color(0.12, 0.13, 0.15), "hair_style": "crop",
		"top": Color(0.30, 0.44, 0.36), "top2": Color(0.20, 0.30, 0.25), "legs": Color(0.16, 0.17, 0.20),
		"boots": Color(0.20, 0.20, 0.19), "coat": true, "optics": true, "bulk": 1.08,
	},
	"kurobe": {
		"skin": Color(0.80, 0.70, 0.62), "hair": Color(0.06, 0.06, 0.07), "hair_style": "slick",
		"top": Color(0.07, 0.08, 0.09), "top2": Color(0.80, 0.80, 0.76), "legs": Color(0.07, 0.08, 0.09),
		"boots": Color(0.04, 0.04, 0.05), "tie": true,
	},
	"ishimine": {
		"skin": Color(0.82, 0.72, 0.64), "hair": Color(0.30, 0.28, 0.27), "hair_style": "bun",
		"top": Color(0.78, 0.82, 0.76), "top2": Color(0.30, 0.52, 0.48), "legs": Color(0.24, 0.27, 0.28),
		"boots": Color(0.10, 0.10, 0.10), "coat": true, "glasses": true, "fem": true,
	},
	"kagami": {
		"skin": Color(0.78, 0.92, 0.84), "hair": Color(0.78, 0.92, 0.84), "hair_style": "none",
		"top": Color(0.70, 0.86, 0.78), "top2": Color(0.40, 0.90, 0.70), "legs": Color(0.66, 0.82, 0.74),
		"boots": Color(0.60, 0.78, 0.70), "faceless": true,
	},
}

var look := {}
var mat: Material
var hips: Node3D
var torso: Node3D
var head: Node3D
var arm_l: Node3D
var arm_r: Node3D
var fore_l: Node3D
var fore_r: Node3D
var leg_l: Node3D
var leg_r: Node3D
var shin_l: Node3D
var shin_r: Node3D
var visor_mat: ShaderMaterial
var gun: Node3D

# animation inputs, set by the owner each frame
var move := 0.0
var phase := 0.0
var crouch := 0.0
var aim := 0.0
var gun_ready := 0.0     # weapon held low at the gun_ready (guards)
var pose := ""       # "", "down", "strike", "hack", "hit", "knock", "confused"
var pose_t := 0.0

var _crouch_k := 0.0
var _aim_k := 0.0
var _down_k := 0.0
var _pose_k := 0.0
var _white := Rect2()
var _down_seed := 0.0
var _move_k := 0.0
var _idle_t := 0.0
var _sup: Node3D
var _knife: Node3D
var show_knife := true
var roll_k := 0.0        # 0..1 progress of a roll, set by the owner


static func make(look_name: String, material: Material) -> Humanoid:
	# anyone with a skinned mesh is drawn as one, on Sena's skeleton (see CastRig)
	var rig: GDScript = load("res://src/actors/cast_rig.gd")
	if rig.has(look_name) and not G.debug.has("boxes"):
		return rig.make_cast(look_name, material)
	var hm := Humanoid.new()
	hm.look = LOOKS.get(look_name, LOOKS["patrol"])
	hm.mat = material
	hm._build()
	return hm


func _c(key: String, fallback := Color(0.5, 0.5, 0.5)) -> Color:
	var c: Color = look.get(key, fallback)
	return Color(c.r * 0.5, c.g * 0.5, c.b * 0.5, 1.0)


func _part(parent: Node3D, at: Vector3, boxes: Array) -> Node3D:
	var node := Node3D.new()
	node.position = at
	parent.add_child(node)
	var mb := MeshBuf.new()
	for b in boxes:
		if b[0] is String:
			# ["p", centre, half bottom, half top, half height, colour, sides, top colour, top shift]
			var sides: int = b[6] if b.size() > 6 else 8
			var tc: Color = b[7] if b.size() > 7 else Color(-1, 0, 0)
			var sh: Vector2 = b[8] if b.size() > 8 else Vector2.ZERO
			mb.prism(b[1], b[2], b[3], b[4], b[5], _white, sides, tc, sh)
		else:
			var top_c: Color = b[3] if b.size() > 3 else Color(-1, 0, 0)
			mb.cube(b[0], b[1], b[2], _white, top_c)
	var mi := mb.instance(mat)
	node.add_child(mi)
	return node


func _build() -> void:
	_white = Tex.uv("white")
	_down_seed = randf()
	var bulk: float = look.get("bulk", 1.0)
	var fem: bool = look.get("fem", false)
	scale = Vector3.ONE * 1.2 * (1.06 if bulk > 1.0 else 1.0) * float(look.get("scale", 1.0))
	var skin := _c("skin")
	var hair := _c("hair")
	var top := _c("top")
	var top2 := _c("top2")
	var legs := _c("legs")
	var boots := _c("boots")
	var dark := Color(0.04, 0.045, 0.05)
	var under := _c("under") if look.has("under") else top

	# Body proportions. x is depth (front to back), z is width.
	var hip_w := (0.158 if fem else 0.155) * bulk
	var waist_w := (0.094 if fem else 0.150) * bulk
	var chest_w := (0.150 if fem else 0.205) * bulk
	var sh_w := (0.170 if fem else 0.245) * bulk
	var hip_d := (0.100 if fem else 0.105) * bulk
	var waist_d := (0.070 if fem else 0.100) * bulk
	var chest_d := (0.105 if fem else 0.125) * bulk

	hips = _part(self, Vector3(0, HIP_Y, 0), [["p", Vector3(0, 0, 0), Vector2(hip_d, hip_w), Vector2(waist_d, waist_w), 0.10, legs]])
	if look.get("coat", false):
		# coat skirt hanging below the waist, flaring out
		_part(hips, Vector3.ZERO, [["p", Vector3(-0.01, -0.13, 0), Vector2(0.145, hip_w + 0.05), Vector2(hip_d + 0.012, hip_w + 0.012), 0.21, top]])

	var tb: Array = [
		["p", Vector3(0, 0.09, 0), Vector2(waist_d, waist_w), Vector2(lerpf(waist_d, chest_d, 0.5), lerpf(waist_w, chest_w, 0.5)), 0.09, under],
		["p", Vector3(0, 0.26, 0), Vector2(lerpf(waist_d, chest_d, 0.5), lerpf(waist_w, chest_w, 0.5)), Vector2(chest_d, chest_w), 0.08, top],
		["p", Vector3(0, 0.40, 0), Vector2(chest_d, chest_w), Vector2(chest_d * 0.72, sh_w), 0.06, top],
		["p", Vector3(0, 0.495, 0), Vector2(0.042, 0.042), Vector2(0.038, 0.038), 0.04, skin, 6],
	]
	if fem:
		tb.append(["p", Vector3(0.058, 0.30, 0), Vector2(0.040, 0.100), Vector2(0.058, 0.122), 0.055, top, 6])
	if look.get("vest", false):
		tb.append(["p", Vector3(0.008, 0.24, 0), Vector2(waist_d + 0.03, waist_w + 0.025), Vector2(chest_d + 0.02, chest_w + 0.012), 0.16, top2])
	if look.get("tie", false):
		tb.append([Vector3(chest_d + 0.003, 0.30, 0), Vector3(0.006, 0.12, 0.05), top2])
		tb.append([Vector3(chest_d + 0.008, 0.28, 0), Vector3(0.006, 0.11, 0.018), dark])
	if look.get("collar", false):
		tb.append(["p", Vector3(-0.012, 0.485, 0), Vector2(0.075, 0.10), Vector2(0.085, 0.115), 0.035, top.darkened(0.25), 6])
	if look.get("stripe", false):
		tb.append([Vector3(0.0, 0.405, -sh_w + 0.03), Vector3(chest_d * 0.8, 0.062, 0.04), top2])
	if look.get("pads", false):
		tb.append(["p", Vector3(0, 0.455, -sh_w - 0.02), Vector2(0.09, 0.075), Vector2(0.06, 0.05), 0.05, top2, 6])
		tb.append(["p", Vector3(0, 0.455, sh_w + 0.02), Vector2(0.09, 0.075), Vector2(0.06, 0.05), 0.05, top2, 6])
	torso = _part(hips, Vector3(0, 0.10, 0), tb)

	# ---- head: jaw tapering to a chin, rounded cranium
	var hs := 0.94 if fem else 1.0
	if look.get("big_head", false):
		hs = 1.22
	var hb: Array = [
		["p", Vector3(0.012, 0.065, 0), Vector2(0.060, 0.050) * hs, Vector2(0.100, 0.094) * hs, 0.055, skin],
		["p", Vector3(0.005, 0.175, 0), Vector2(0.104, 0.097) * hs, Vector2(0.086, 0.080) * hs, 0.055, skin],
	]
	var style: String = look.get("hair_style", "none")
	match style:
		"swept":
			# asymmetric bob: cropped close on the left, long sweep to the right jaw
			hb.append(["p", Vector3(-0.012, 0.215, 0.004), Vector2(0.118, 0.110), Vector2(0.080, 0.074), 0.05, hair, 8, hair.lightened(0.12)])
			hb.append(["p", Vector3(-0.072, 0.105, 0.0), Vector2(0.040, 0.092), Vector2(0.052, 0.108), 0.085, hair])                 # back, to the nape
			hb.append(["p", Vector3(0.012, 0.085, 0.098), Vector2(0.055, 0.016), Vector2(0.085, 0.026), 0.105, hair, 6])            # long right side
			hb.append(["p", Vector3(-0.005, 0.150, -0.098), Vector2(0.060, 0.014), Vector2(0.075, 0.020), 0.045, hair.darkened(0.35), 6])  # cropped left
			hb.append(["p", Vector3(0.088, 0.205, 0.030), Vector2(0.022, 0.060), Vector2(0.030, 0.070), 0.032, hair.lightened(0.08), 6, Color(-1, 0, 0), Vector2(-0.02, -0.02)])  # fringe
		"crop":
			hb.append(["p", Vector3(-0.012, 0.225, 0), Vector2(0.112, 0.103), Vector2(0.084, 0.078), 0.032, hair])
			hb.append(["p", Vector3(-0.085, 0.15, 0), Vector2(0.026, 0.085), Vector2(0.032, 0.100), 0.07, hair])
		"slick":
			hb.append(["p", Vector3(-0.018, 0.225, 0), Vector2(0.115, 0.102), Vector2(0.088, 0.076), 0.03, hair, 8, hair.lightened(0.15)])
			hb.append(["p", Vector3(-0.09, 0.13, 0), Vector2(0.026, 0.085), Vector2(0.034, 0.100), 0.10, hair])
		"messy":
			hb.append(["p", Vector3(-0.008, 0.23, 0), Vector2(0.125, 0.120), Vector2(0.085, 0.085), 0.05, hair])
			hb.append(["p", Vector3(-0.09, 0.12, 0), Vector2(0.040, 0.100), Vector2(0.050, 0.118), 0.12, hair])
			hb.append(["p", Vector3(0.075, 0.205, 0.055), Vector2(0.03, 0.05), Vector2(0.05, 0.06), 0.045, hair, 6])
			hb.append(["p", Vector3(0.075, 0.195, -0.065), Vector2(0.03, 0.04), Vector2(0.05, 0.05), 0.04, hair, 6])
		"bun":
			hb.append(["p", Vector3(-0.012, 0.225, 0), Vector2(0.112, 0.103), Vector2(0.084, 0.078), 0.032, hair])
			hb.append(["p", Vector3(-0.088, 0.15, 0), Vector2(0.028, 0.088), Vector2(0.034, 0.100), 0.085, hair])
			hb.append(["p", Vector3(-0.135, 0.235, 0), Vector2(0.045, 0.045), Vector2(0.035, 0.035), 0.045, hair])
		"long":
			# straight shoulder-length cut with a centre part
			hb.append(["p", Vector3(-0.012, 0.22, 0), Vector2(0.116, 0.108), Vector2(0.082, 0.076), 0.04, hair, 8, hair.lightened(0.1)])
			hb.append(["p", Vector3(-0.07, 0.07, 0), Vector2(0.042, 0.10), Vector2(0.052, 0.108), 0.12, hair])
			hb.append(["p", Vector3(0.0, 0.07, 0.098), Vector2(0.05, 0.014), Vector2(0.075, 0.022), 0.11, hair, 6])
			hb.append(["p", Vector3(0.0, 0.07, -0.098), Vector2(0.05, 0.014), Vector2(0.075, 0.022), 0.11, hair, 6])
	if look.has("helmet"):
		var hc := _c("helmet")
		hb.append(["p", Vector3(-0.008, 0.205, 0), Vector2(0.128, 0.120), Vector2(0.080, 0.075), 0.07, hc, 8, hc.lightened(0.08)])
		hb.append(["p", Vector3(-0.075, 0.105, 0), Vector2(0.045, 0.100), Vector2(0.058, 0.118), 0.075, hc.darkened(0.15)])
	if look.get("mask", false):
		hb.append(["p", Vector3(0.085, 0.10, 0), Vector2(0.025, 0.05), Vector2(0.03, 0.085), 0.09, _c("helmet"), 6])
	if look.get("phones", false):
		hb.append([Vector3(0.0, 0.13, 0.108), Vector3(0.05, 0.06, 0.02), dark])
		hb.append([Vector3(0.0, 0.13, -0.108), Vector3(0.05, 0.06, 0.02), dark])
		hb.append([Vector3(0.0, 0.275, 0), Vector3(0.02, 0.015, 0.115), dark])
	var fx := 0.107 * hs
	if not look.get("faceless", false) and not look.get("mask", false):
		if not look.get("visor", false):
			hb.append([Vector3(fx, 0.150, 0.042), Vector3(0.004, 0.011 if fem else 0.010, 0.022), dark])
			hb.append([Vector3(fx, 0.150, -0.042), Vector3(0.004, 0.011 if fem else 0.010, 0.022), dark])
			hb.append([Vector3(fx, 0.176, 0.042), Vector3(0.004, 0.004, 0.027), hair.darkened(0.3)])
			hb.append([Vector3(fx, 0.176, -0.042), Vector3(0.004, 0.004, 0.027), hair.darkened(0.3)])
		hb.append([Vector3(0.082 * hs, 0.062, 0), Vector3(0.004, 0.004, 0.024), Color(0.30, 0.13, 0.12) if fem else skin.darkened(0.45)])
	if look.get("optics", false):
		# implant optics: a matte housing across both eyes with amber apertures
		hb.append([Vector3(fx + 0.004, 0.150, 0), Vector3(0.008, 0.020, 0.090), Color(0.05, 0.055, 0.06)])
		hb.append([Vector3(fx + 0.012, 0.150, 0.042), Vector3(0.003, 0.008, 0.012), Color(1.0, 0.72, 0.25)])
		hb.append([Vector3(fx + 0.012, 0.150, -0.042), Vector3(0.003, 0.008, 0.012), Color(1.0, 0.72, 0.25)])
	if look.get("glasses", false):
		hb.append([Vector3(fx + 0.004, 0.150, 0), Vector3(0.004, 0.018, 0.082), Color(0.25, 0.32, 0.32)])
	head = _part(torso, Vector3(0, 0.525, 0), hb)
	if look.get("visor", false) or look.get("faceless", false):
		visor_mat = ShaderMaterial.new()
		visor_mat.shader = load("res://shaders/emit.gdshader")
		visor_mat.set_shader_parameter("color", Color(0.45, 0.95, 0.85))
		var vb := MeshBuf.new()
		if look.get("faceless", false):
			vb.cube(Vector3(0.108, 0.15, 0), Vector3(0.005, 0.03, 0.03), Color.WHITE, _white)
		else:
			vb.cube(Vector3(0.104, 0.150, 0), Vector3(0.012, 0.022, 0.086), Color.WHITE, _white)
		head.add_child(vb.solid().instance(visor_mat))

	# ---- arms: tapered from shoulder to wrist
	var arm_c := top
	var arm_r_c := _c("arm_r") if look.has("arm_r") else top
	var hand_l := skin
	var hand_r := _c("arm_r") if look.has("arm_r") else skin
	var ar_s := (0.043 if fem else 0.056) * bulk     # shoulder
	var ar_e := (0.035 if fem else 0.046) * bulk     # elbow
	var ar_w := (0.028 if fem else 0.038) * bulk     # wrist
	var az := sh_w + ar_s * 0.75
	arm_l = _part(torso, Vector3(0, 0.42, -az), [["p", Vector3(0, -0.15, 0), Vector2(ar_e, ar_e), Vector2(ar_s, ar_s), 0.16, arm_c, 6]])
	arm_r = _part(torso, Vector3(0, 0.42, az), [["p", Vector3(0, -0.15, 0), Vector2(ar_e, ar_e), Vector2(ar_s, ar_s), 0.16, arm_r_c, 6]])
	fore_l = _part(arm_l, Vector3(0, -0.30, 0), [["p", Vector3(0, -0.11, 0), Vector2(ar_w, ar_w), Vector2(ar_e, ar_e), 0.12, arm_c, 6], [Vector3(0, -0.255, 0), Vector3(0.034, 0.036, 0.03), hand_l]])
	var fr: Array = [["p", Vector3(0, -0.11, 0), Vector2(ar_w, ar_w), Vector2(ar_e, ar_e), 0.12, arm_r_c, 6], [Vector3(0, -0.255, 0), Vector3(0.034, 0.036, 0.03), hand_r]]
	if look.has("arm_r"):
		fr.append(["p", Vector3(0, -0.02, 0), Vector2(ar_e + 0.006, ar_e + 0.006), Vector2(ar_e + 0.006, ar_e + 0.006), 0.012, top2, 6])
	fore_r = _part(arm_r, Vector3(0, -0.30, 0), fr)
	if look.get("knife", false):
		# laser combat knife in the off hand: dark grip, blue emissive blade
		_knife = _part(fore_l, Vector3(0, -0.27, 0), [[Vector3(0.0, 0.0, 0), Vector3(0.045, 0.018, 0.016), dark]])
		_knife.rotation.z = -PI * 0.5
		var kb := MeshBuf.new()
		kb.prism(Vector3(0.0, 0.0, 0.0), Vector2(0.022, 0.008), Vector2(0.003, 0.003), 0.21, Color.WHITE, _white, 4)
		var km := ShaderMaterial.new()
		km.shader = load("res://shaders/emit.gdshader")
		km.set_shader_parameter("color", Color(0.35, 0.65, 1.0) * 1.6)
		var blade := kb.solid().instance(km)
		blade.rotation.z = -PI * 0.5
		blade.position = Vector3(0.26, 0, 0)
		_knife.add_child(blade)
		_knife.visible = false
	var g: String = look.get("gun", "")
	if g != "":
		var gb: Array
		if g == "pistol":
			gb = [[Vector3(0.07, 0.0, 0), Vector3(0.10, 0.028, 0.02), dark], [Vector3(0.20, 0.0, 0), Vector3(0.05, 0.02, 0.016), Color(0.10, 0.11, 0.12)]]
		else:
			gb = [[Vector3(0.12, 0.0, 0), Vector3(0.20, 0.035, 0.028), dark], [Vector3(0.06, -0.07, 0), Vector3(0.025, 0.05, 0.02), dark]]
		gun = _part(fore_r, Vector3(0, -0.27, 0), gb)
		gun.rotation.z = -PI * 0.5
		if g == "pistol":
			# screw-on silencer, hidden until fitted
			_sup = _part(gun, Vector3(0.335, 0.0, 0), [["p", Vector3.ZERO, Vector2(0.024, 0.024), Vector2(0.024, 0.024), 0.085, Color(0.05, 0.055, 0.06), 6]])
			_sup.rotation.z = -PI * 0.5
			_sup.visible = false

	# ---- legs: thigh tapering to the knee, calf to the ankle
	var th_t := (0.070 if fem else 0.078) * bulk
	var th_k := (0.050 if fem else 0.060) * bulk
	var sh_a := (0.036 if fem else 0.048) * bulk
	var lz := (0.076 if fem else 0.086) * bulk
	for side in 2:
		var z := -lz if side == 0 else lz
		var leg := _part(hips, Vector3(0, -0.08, z), [["p", Vector3(0, -0.21, 0), Vector2(th_k, th_k), Vector2(th_t, th_t), 0.22, legs, 6]])
		var shin := _part(leg, Vector3(0, -0.43, 0), [
			["p", Vector3(0, -0.19, 0), Vector2(sh_a, sh_a), Vector2(th_k, th_k), 0.20, legs.darkened(0.1), 6],
			["p", Vector3(0.03, -0.395, 0), Vector2(0.10, 0.058), Vector2(0.07, 0.046), 0.045, boots, 6],
		])
		if side == 0:
			leg_l = leg
			shin_l = shin
		else:
			leg_r = leg
			shin_r = shin


func set_visor(c: Color, pulse := 0.0) -> void:
	if visor_mat:
		visor_mat.set_shader_parameter("color", c)
		visor_mat.set_shader_parameter("pulse", pulse)


func play(p: String) -> void:
	pose = p
	pose_t = 0.0


var _rifle: Node3D = null


## Swap the sidearm for the bullpup automatic she uses from the van.
func set_rifle(on: bool) -> void:
	if gun == null or (_rifle != null) == on and (_rifle == null or _rifle.visible == on):
		return
	if on and _rifle == null:
		var body := Color(0.075, 0.08, 0.085)
		var poly := Color(0.13, 0.14, 0.15)
		_rifle = _part(fore_r, Vector3(0, -0.27, 0), [
			[Vector3(0.05, 0.012, 0), Vector3(0.27, 0.042, 0.028), body],          # receiver, running back past the grip
			[Vector3(-0.14, 0.022, 0), Vector3(0.09, 0.058, 0.032), poly],         # the heavy rear housing
			[Vector3(-0.235, -0.01, 0), Vector3(0.012, 0.055, 0.03), body],        # butt plate
			[Vector3(-0.11, -0.115, 0), Vector3(0.028, 0.075, 0.02), body],        # magazine, behind the grip
			[Vector3(-0.095, -0.19, 0), Vector3(0.03, 0.012, 0.021), poly],
			[Vector3(0.02, -0.065, 0), Vector3(0.02, 0.042, 0.018), poly],         # pistol grip
			[Vector3(0.20, -0.028, 0), Vector3(0.10, 0.03, 0.033), poly],          # slab handguard
			[Vector3(0.375, 0.012, 0), Vector3(0.06, 0.013, 0.013), Color(0.04, 0.04, 0.045)],   # barrel
			[Vector3(0.44, 0.012, 0), Vector3(0.018, 0.02, 0.02), Color(0.04, 0.04, 0.045)],     # brake
			[Vector3(0.08, 0.066, 0), Vector3(0.16, 0.008, 0.012), body],          # top rail
			[Vector3(0.06, 0.095, 0), Vector3(0.04, 0.022, 0.016), poly],          # sight housing
			[Vector3(-0.05, 0.03, 0.031), Vector3(0.035, 0.012, 0.003), Color(0.02, 0.02, 0.02)],  # ejection port
		])
		_rifle.rotation.z = -PI * 0.5
	if _rifle:
		_rifle.visible = on
	gun.visible = not on


func set_silencer(on: bool) -> void:
	if _sup:
		_sup.visible = on


func animate(dt: float) -> void:
	pose_t += dt
	_idle_t += dt
	_crouch_k = move_toward(_crouch_k, crouch, dt * 7.0)
	_aim_k = move_toward(_aim_k, aim, dt * 11.0)
	_down_k = move_toward(_down_k, 1.0 if pose == "down" else 0.0, dt * 3.6)
	# ease in and out of motion instead of snapping between idle and stride
	_move_k = move_toward(_move_k, clampf(move, 0.0, 1.3), dt * 6.5)
	var s := sin(phase)
	var c := cos(phase)
	var m := _move_k
	var act := clampf(m * 2.5, 0.0, 1.0)            # 0 standing .. 1 in stride
	var rf := smoothstep(0.62, 1.0, m)              # 0 walk .. 1 run
	var ck := _crouch_k
	var ak := _aim_k
	var rk := gun_ready * (1.0 - ak)
	var idle := 1.0 - act

	# ---- legs: the thigh leads, the knee folds as the foot comes through,
	# then straightens to reach for the next step
	var swing := lerpf(0.46, 0.92, rf) * act * (1.0 - 0.45 * ck)
	var thigh := 1.18 * ck + 0.10 * rf * act
	var shin := -1.95 * ck
	var fold := lerpf(0.75, 1.55, rf) * act * (1.0 - 0.5 * ck)
	leg_l.rotation.z = thigh + s * swing
	leg_r.rotation.z = thigh - s * swing
	shin_l.rotation.z = shin - maxf(0.0, cos(phase + 0.55)) * fold - 0.06 * act
	shin_r.rotation.z = shin - maxf(0.0, -cos(phase + 0.55)) * fold - 0.06 * act
	# idle: weight settles onto one leg
	var shift := sin(_idle_t * 0.55 + _down_seed * 6.0) * idle * (1.0 - ck)
	leg_l.rotation.x = 0.045 * shift * idle
	leg_r.rotation.x = 0.045 * shift * idle
	# ---- pelvis and spine: hips follow the legs, shoulders counter them
	var bob := absf(c) * lerpf(0.022, 0.06, rf) * act
	var breath := sin(_idle_t * 1.7 + _down_seed * 4.0)
	hips.position.y = HIP_Y - 0.40 * ck + bob - 0.012 * rf * act + breath * 0.004
	hips.position.z = 0.02 * shift
	hips.rotation.y = s * lerpf(0.10, 0.16, rf) * act
	hips.rotation.x = c * 0.035 * act - 0.03 * shift
	torso.rotation.y = -s * lerpf(0.20, 0.34, rf) * act * (1.0 - ak) + 0.03 * shift
	torso.rotation.x = -c * 0.03 * act + 0.035 * shift
	var lean := -lerpf(0.05, 0.24, rf) * act - 0.42 * ck - 0.012 * breath * idle
	# ---- arms swing from the shoulder; elbows bend more the faster she moves
	var arm_sw := lerpf(0.42, 0.85, rf) * act
	var al := -s * arm_sw * (1.0 - ak) + 0.30 * ck + 0.03 * breath * idle
	var ar := s * arm_sw * (1.0 - ak) * (1.0 - rk) + 0.30 * ck + 0.03 * breath * idle
	var bend := lerpf(0.30, 1.30, rf) * act + 0.16 * idle
	var fl := bend + maxf(0.0, -s) * 0.35 * act
	var fr := bend + maxf(0.0, s) * 0.35 * act
	var ay_l := 0.0
	var ay_r := 0.0
	var ax := 0.07 * idle + 0.05          # arms hang slightly off the body
	# weapon gun_ready (low, two-handed)
	al = lerpf(al, 0.55, rk)
	ar = lerpf(ar, 0.35, rk)
	fl = lerpf(fl, 1.05, rk)
	fr = lerpf(fr, 1.0, rk)
	ay_l = lerpf(ay_l, -0.55, rk)
	ay_r = lerpf(ay_r, 0.25, rk)
	# aiming (arms straight out)
	al = lerpf(al, 1.40 + 0.42 * ck, ak)
	ar = lerpf(ar, 1.50 + 0.42 * ck, ak)
	fl = lerpf(fl, 0.12, ak)
	fr = lerpf(fr, 0.05, ak)
	ay_l = lerpf(ay_l, -0.50, ak)
	ay_r = lerpf(ay_r, 0.12, ak)
	# the head stays level and looks where she is going
	var head_tilt := 0.28 * ck + lerpf(0.04, 0.20, rf) * act
	var head_yaw := s * lerpf(0.12, 0.20, rf) * act * (1.0 - ak) + sin(_idle_t * 0.37 + _down_seed * 9.0) * 0.16 * idle * (1.0 - ak)

	match pose:
		"strike":
			# knife slash: the off hand draws back across the body, then cuts
			# through in one sweep while the torso follows
			var wind := clampf(1.0 - absf(pose_t - 0.06) / 0.10, 0.0, 1.0)
			var cut := smoothstep(0.08, 0.24, pose_t)
			var hold_k := clampf(1.0 - maxf(pose_t - 0.30, 0.0) / 0.2, 0.0, 1.0)
			var k := maxf(wind, cut * hold_k)
			lean -= 0.42 * cut * hold_k
			al = lerpf(al, 1.45, k)
			fl = lerpf(fl, 0.25 + 0.9 * wind, k)
			ay_l = lerpf(ay_l, lerpf(0.95, -1.15, cut), k)
			ar = lerpf(ar, 0.5, k)
			fr = lerpf(fr, 1.1, k)
			torso.rotation.y += lerpf(0.55, -0.6, cut) * k
			if _knife:
				_knife.visible = pose_t < 0.46 and show_knife
			if pose_t > 0.5:
				pose = ""
				if _knife:
					_knife.visible = false
		"hack":
			ar = lerpf(ar, 1.35, 0.9)
			fr = 0.15
			head_tilt -= 0.1
		"knock":
			var k := clampf(1.0 - absf(pose_t - 0.1) / 0.18, 0.0, 1.0)
			ar = lerpf(ar, 1.2, k)
			fr = lerpf(fr, 0.9, k)
			ay_r = lerpf(ay_r, -0.9, k)
			if pose_t > 0.35:
				pose = ""
		"hit":
			var k := clampf(1.0 - pose_t / 0.3, 0.0, 1.0)
			lean += 0.35 * k
			head_tilt += 0.3 * k
			if pose_t > 0.3:
				pose = ""
		"roll":
			# tucked forward tumble; the owner drives roll_k from 0 to 1
			al = 1.9
			ar = 1.9
			fl = 1.7
			fr = 1.7
			lean = -0.75
			head_tilt = -0.5
			leg_l.rotation.z = 1.75
			leg_r.rotation.z = 1.75
			shin_l.rotation.z = -2.2
			shin_r.rotation.z = -2.2
			torso.rotation.y = 0.0
			hips.rotation.y = 0.0
			hips.position.y = HIP_Y - 0.42
		"confused":
			al = 2.4
			ar = 2.4
			fl = 1.8
			fr = 1.8
			ay_l = -0.5
			ay_r = 0.5
			lean -= 0.2 + sin(pose_t * 6.0) * 0.06
			head_tilt = sin(pose_t * 9.0) * 0.25

	var dk := _down_k
	if dk > 0.0:
		var e := dk * dk * (3.0 - 2.0 * dk)
		rotation.z = -PI * 0.5 * e
		rotation.x = (_down_seed - 0.5) * 0.5 * e
		position.y = 0.16 * e
		position.x = 0.5 * e
		al = lerpf(al, 2.7 + _down_seed * 0.4, e)
		ar = lerpf(ar, 0.4 + _down_seed, e)
		ay_l = lerpf(ay_l, -0.7, e)
		ay_r = lerpf(ay_r, 0.9, e)
		leg_l.rotation.z = lerpf(leg_l.rotation.z, 0.5 * _down_seed, e)
		leg_r.rotation.z = lerpf(leg_r.rotation.z, -0.2, e)
		shin_l.rotation.z = lerpf(shin_l.rotation.z, -0.9 * _down_seed, e)
		shin_r.rotation.z = lerpf(shin_r.rotation.z, -0.1, e)
		lean = lerpf(lean, 0.0, e)
		hips.position.y = lerpf(hips.position.y, HIP_Y, e)
	elif roll_k > 0.0 and pose == "roll":
		var th := -TAU * (roll_k * roll_k * (3.0 - 2.0 * roll_k))
		var hgt := 0.5 * scale.y
		rotation.z = th
		rotation.x = 0.0
		position.x = hgt * sin(th)
		position.y = hgt - hgt * cos(th)
	else:
		rotation.z = 0.0
		rotation.x = 0.0
		position.y = 0.0
		position.x = 0.0

	torso.rotation.z = lean
	head.rotation.z = head_tilt
	head.rotation.y = head_yaw
	arm_l.rotation = Vector3(-ax, ay_l, al)
	arm_r.rotation = Vector3(ax, ay_r, ar)
	fore_l.rotation.z = fl
	fore_r.rotation.z = fr
