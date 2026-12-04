class_name Humanoid
extends Node3D
## Segmented low-poly figure built from boxes, animated procedurally.
## Faces +X. One instance per character; "look" picks colours and gear.

const HIP_Y := 0.95

const LOOKS := {
	"sena": {
		"skin": Color(0.86, 0.72, 0.62), "hair": Color(0.80, 0.82, 0.77), "hair_style": "swept",
		"top": Color(0.19, 0.29, 0.30), "top2": Color(0.86, 0.58, 0.20), "legs": Color(0.13, 0.16, 0.17),
		"boots": Color(0.07, 0.08, 0.09), "arm_r": Color(0.09, 0.10, 0.11), "collar": true, "gun": "pistol",
		"stripe": true,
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
	"oyama": {
		"skin": Color(0.76, 0.64, 0.54), "hair": Color(0.56, 0.58, 0.57), "hair_style": "crop",
		"top": Color(0.28, 0.30, 0.31), "top2": Color(0.74, 0.76, 0.70), "legs": Color(0.22, 0.24, 0.25),
		"boots": Color(0.06, 0.06, 0.07), "tie": true, "glasses": true,
	},
	"moth": {
		"skin": Color(0.88, 0.78, 0.70), "hair": Color(0.12, 0.13, 0.16), "hair_style": "messy",
		"top": Color(0.30, 0.44, 0.36), "top2": Color(0.20, 0.30, 0.25), "legs": Color(0.16, 0.17, 0.20),
		"boots": Color(0.50, 0.48, 0.40), "phones": true, "coat": true,
	},
	"kurobe": {
		"skin": Color(0.80, 0.70, 0.62), "hair": Color(0.06, 0.06, 0.07), "hair_style": "slick",
		"top": Color(0.07, 0.08, 0.09), "top2": Color(0.80, 0.80, 0.76), "legs": Color(0.07, 0.08, 0.09),
		"boots": Color(0.04, 0.04, 0.05), "tie": true,
	},
	"ishimine": {
		"skin": Color(0.82, 0.72, 0.64), "hair": Color(0.30, 0.28, 0.27), "hair_style": "bun",
		"top": Color(0.78, 0.82, 0.76), "top2": Color(0.30, 0.52, 0.48), "legs": Color(0.24, 0.27, 0.28),
		"boots": Color(0.10, 0.10, 0.10), "coat": true, "glasses": true,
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


static func make(look_name: String, material: Material) -> Humanoid:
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
		var top_c: Color = b[3] if b.size() > 3 else Color(-1, 0, 0)
		mb.cube(b[0], b[1], b[2], _white, top_c)
	var mi := mb.instance(mat)
	node.add_child(mi)
	return node


func _build() -> void:
	_white = Tex.uv("white")
	_down_seed = randf()
	var bulk: float = look.get("bulk", 1.0)
	scale = Vector3.ONE * 1.2 * (1.06 if bulk > 1.0 else 1.0)
	var skin := _c("skin")
	var hair := _c("hair")
	var top := _c("top")
	var top2 := _c("top2")
	var legs := _c("legs")
	var boots := _c("boots")
	var dark := Color(0.04, 0.045, 0.05)

	hips = _part(self, Vector3(0, HIP_Y, 0), [[Vector3(0, 0, 0), Vector3(0.11, 0.10, 0.165 * bulk), legs]])
	if look.get("coat", false):
		# coat skirt hanging below the waist
		_part(hips, Vector3.ZERO, [[Vector3(-0.02, -0.16, 0), Vector3(0.12, 0.18, 0.18 * bulk), top]])

	var tb: Array = [
		[Vector3(0, 0.22, 0), Vector3(0.125 * bulk, 0.22, 0.19 * bulk), top],
		[Vector3(0, 0.41, 0), Vector3(0.135 * bulk, 0.065, 0.25 * bulk), top],
	]
	if look.get("vest", false):
		tb.append([Vector3(0.01, 0.24, 0), Vector3(0.14 * bulk, 0.17, 0.20 * bulk), top2])
	if look.get("tie", false):
		tb.append([Vector3(0.128, 0.30, 0), Vector3(0.006, 0.13, 0.05), top2])
		tb.append([Vector3(0.132, 0.28, 0), Vector3(0.006, 0.12, 0.018), dark])
	if look.get("collar", false):
		tb.append([Vector3(-0.01, 0.50, 0), Vector3(0.10, 0.045, 0.13), top.darkened(0.25)])
	if look.get("stripe", false):
		tb.append([Vector3(0.0, 0.415, -0.2), Vector3(0.138, 0.068, 0.045), top2])
	if look.get("pads", false):
		tb.append([Vector3(0, 0.46, -0.27 * bulk), Vector3(0.10, 0.05, 0.08), top2])
		tb.append([Vector3(0, 0.46, 0.27 * bulk), Vector3(0.10, 0.05, 0.08), top2])
	torso = _part(hips, Vector3(0, 0.10, 0), tb)

	# ---- head
	var hb: Array = [[Vector3(0.005, 0.13, 0), Vector3(0.105, 0.12, 0.098), skin]]
	var style: String = look.get("hair_style", "none")
	match style:
		"swept":
			hb.append([Vector3(-0.02, 0.235, 0.01), Vector3(0.125, 0.04, 0.112), hair])
			hb.append([Vector3(-0.10, 0.15, 0.0), Vector3(0.035, 0.10, 0.108), hair])
			hb.append([Vector3(0.03, 0.20, 0.085), Vector3(0.09, 0.055, 0.03), hair])       # long side, swept right
			hb.append([Vector3(0.06, 0.215, -0.01), Vector3(0.06, 0.03, 0.09), hair.lightened(0.1)])
			hb.append([Vector3(-0.02, 0.13, -0.10), Vector3(0.07, 0.07, 0.006), hair.darkened(0.55)])  # undercut
		"crop":
			hb.append([Vector3(-0.015, 0.24, 0), Vector3(0.115, 0.03, 0.105), hair])
			hb.append([Vector3(-0.095, 0.16, 0), Vector3(0.025, 0.09, 0.103), hair])
		"slick":
			hb.append([Vector3(-0.02, 0.24, 0), Vector3(0.12, 0.028, 0.105), hair])
			hb.append([Vector3(-0.10, 0.13, 0), Vector3(0.03, 0.12, 0.103), hair])
		"messy":
			hb.append([Vector3(-0.01, 0.245, 0), Vector3(0.13, 0.05, 0.125), hair])
			hb.append([Vector3(-0.10, 0.12, 0), Vector3(0.045, 0.14, 0.12), hair])
			hb.append([Vector3(0.07, 0.20, 0.06), Vector3(0.05, 0.05, 0.06), hair])
			hb.append([Vector3(0.07, 0.19, -0.07), Vector3(0.05, 0.04, 0.05), hair])
		"bun":
			hb.append([Vector3(-0.015, 0.24, 0), Vector3(0.115, 0.03, 0.105), hair])
			hb.append([Vector3(-0.10, 0.15, 0), Vector3(0.03, 0.10, 0.103), hair])
			hb.append([Vector3(-0.14, 0.24, 0), Vector3(0.05, 0.05, 0.05), hair])
	if look.has("helmet"):
		var hc := _c("helmet")
		hb.append([Vector3(-0.01, 0.20, 0), Vector3(0.13, 0.075, 0.122), hc])
		hb.append([Vector3(-0.09, 0.11, 0), Vector3(0.05, 0.10, 0.12), hc.darkened(0.15)])
	if look.get("mask", false):
		hb.append([Vector3(0.10, 0.11, 0), Vector3(0.02, 0.10, 0.09), _c("helmet")])
	if look.get("phones", false):
		hb.append([Vector3(0.0, 0.13, 0.115), Vector3(0.05, 0.06, 0.02), dark])
		hb.append([Vector3(0.0, 0.13, -0.115), Vector3(0.05, 0.06, 0.02), dark])
		hb.append([Vector3(0.0, 0.265, 0), Vector3(0.02, 0.015, 0.12), dark])
	if not look.get("faceless", false) and not look.get("mask", false):
		if not look.get("visor", false):
			hb.append([Vector3(0.108, 0.145, 0.045), Vector3(0.004, 0.012, 0.022), dark])
			hb.append([Vector3(0.108, 0.145, -0.045), Vector3(0.004, 0.012, 0.022), dark])
			hb.append([Vector3(0.108, 0.175, 0.045), Vector3(0.004, 0.005, 0.028), hair.darkened(0.3)])
			hb.append([Vector3(0.108, 0.175, -0.045), Vector3(0.004, 0.005, 0.028), hair.darkened(0.3)])
		hb.append([Vector3(0.108, 0.058, 0), Vector3(0.004, 0.005, 0.03), skin.darkened(0.45)])
	if look.get("glasses", false):
		hb.append([Vector3(0.112, 0.145, 0), Vector3(0.004, 0.02, 0.085), Color(0.25, 0.32, 0.32)])
	head = _part(torso, Vector3(0, 0.49, 0), hb)
	if look.get("visor", false) or look.get("faceless", false):
		visor_mat = ShaderMaterial.new()
		visor_mat.shader = load("res://shaders/emit.gdshader")
		visor_mat.set_shader_parameter("color", Color(0.45, 0.95, 0.85))
		var vb := MeshBuf.new()
		if look.get("faceless", false):
			vb.cube(Vector3(0.108, 0.13, 0), Vector3(0.005, 0.03, 0.03), Color.WHITE, _white)
		else:
			vb.cube(Vector3(0.108, 0.145, 0), Vector3(0.012, 0.022, 0.088), Color.WHITE, _white)
		head.add_child(vb.instance(visor_mat))

	# ---- arms
	var arm_c := top
	var arm_r_c := _c("arm_r") if look.has("arm_r") else top
	var hand_l := skin
	var hand_r := _c("arm_r") if look.has("arm_r") else skin
	var az := 0.255 * bulk
	arm_l = _part(torso, Vector3(0, 0.42, -az), [[Vector3(0, -0.15, 0), Vector3(0.055 * bulk, 0.16, 0.055 * bulk), arm_c]])
	arm_r = _part(torso, Vector3(0, 0.42, az), [[Vector3(0, -0.15, 0), Vector3(0.055 * bulk, 0.16, 0.055 * bulk), arm_r_c]])
	fore_l = _part(arm_l, Vector3(0, -0.30, 0), [[Vector3(0, -0.11, 0), Vector3(0.048 * bulk, 0.12, 0.048 * bulk), arm_c], [Vector3(0, -0.26, 0), Vector3(0.042, 0.04, 0.042), hand_l]])
	var fr: Array = [[Vector3(0, -0.11, 0), Vector3(0.048 * bulk, 0.12, 0.048 * bulk), arm_r_c], [Vector3(0, -0.26, 0), Vector3(0.042, 0.04, 0.042), hand_r]]
	if look.has("arm_r"):
		fr.append([Vector3(0, -0.02, 0), Vector3(0.052, 0.012, 0.052), top2])
	fore_r = _part(arm_r, Vector3(0, -0.30, 0), fr)
	var g: String = look.get("gun", "")
	if g != "":
		var gb: Array
		if g == "pistol":
			gb = [[Vector3(0.07, 0.0, 0), Vector3(0.10, 0.028, 0.02), dark], [Vector3(0.20, 0.0, 0), Vector3(0.05, 0.02, 0.016), Color(0.10, 0.11, 0.12)]]
		else:
			gb = [[Vector3(0.12, 0.0, 0), Vector3(0.20, 0.035, 0.028), dark], [Vector3(0.06, -0.07, 0), Vector3(0.025, 0.05, 0.02), dark]]
		gun = _part(fore_r, Vector3(0, -0.27, 0), gb)
		gun.rotation.z = -PI * 0.5

	# ---- legs
	var lz := 0.088 * bulk
	leg_l = _part(hips, Vector3(0, -0.08, -lz), [[Vector3(0, -0.21, 0), Vector3(0.075 * bulk, 0.22, 0.075 * bulk), legs]])
	leg_r = _part(hips, Vector3(0, -0.08, lz), [[Vector3(0, -0.21, 0), Vector3(0.075 * bulk, 0.22, 0.075 * bulk), legs]])
	shin_l = _part(leg_l, Vector3(0, -0.43, 0), [[Vector3(0, -0.19, 0), Vector3(0.065 * bulk, 0.20, 0.065 * bulk), legs.darkened(0.1)], [Vector3(0.035, -0.40, 0), Vector3(0.11, 0.04, 0.068), boots]])
	shin_r = _part(leg_r, Vector3(0, -0.43, 0), [[Vector3(0, -0.19, 0), Vector3(0.065 * bulk, 0.20, 0.065 * bulk), legs.darkened(0.1)], [Vector3(0.035, -0.40, 0), Vector3(0.11, 0.04, 0.068), boots]])


func set_visor(c: Color, pulse := 0.0) -> void:
	if visor_mat:
		visor_mat.set_shader_parameter("color", c)
		visor_mat.set_shader_parameter("pulse", pulse)


func play(p: String) -> void:
	pose = p
	pose_t = 0.0


func animate(dt: float) -> void:
	pose_t += dt
	_crouch_k = move_toward(_crouch_k, crouch, dt * 7.0)
	_aim_k = move_toward(_aim_k, aim, dt * 11.0)
	_down_k = move_toward(_down_k, 1.0 if pose == "down" else 0.0, dt * 3.6)
	var s := sin(phase)
	var c := cos(phase)
	var m := clampf(move, 0.0, 1.3)
	var ck := _crouch_k
	var ak := _aim_k
	var rk := gun_ready * (1.0 - ak)

	var swing := 0.78 * m * (1.0 - 0.45 * ck)
	var thigh := 1.18 * ck
	var shin := -1.95 * ck
	leg_l.rotation.z = thigh + s * swing
	leg_r.rotation.z = thigh - s * swing
	shin_l.rotation.z = shin - maxf(0.0, cos(phase + 0.6)) * 1.0 * m * (1.0 - 0.5 * ck)
	shin_r.rotation.z = shin - maxf(0.0, -cos(phase + 0.6)) * 1.0 * m * (1.0 - 0.5 * ck)
	hips.position.y = HIP_Y - 0.40 * ck + absf(c) * 0.035 * m + sin(pose_t * 2.0) * 0.004
	var lean := -0.10 * m - 0.42 * ck
	var arm_sw := 0.62 * m
	var al := -s * arm_sw * (1.0 - ak) + 0.30 * ck
	var ar := s * arm_sw * (1.0 - ak) * (1.0 - rk) + 0.30 * ck
	var fl := (0.22 + 0.35 * m)
	var fr := (0.22 + 0.35 * m)
	var ay_l := 0.0
	var ay_r := 0.0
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
	var head_tilt := 0.28 * ck

	match pose:
		"strike":
			var k := clampf(1.0 - absf(pose_t - 0.16) / 0.26, 0.0, 1.0)
			lean -= 0.5 * k
			al = lerpf(al, 1.5, k)
			ar = lerpf(ar, 1.3, k)
			fl = lerpf(fl, 0.5, k)
			fr = lerpf(fr, 0.2, k)
			if pose_t > 0.5:
				pose = ""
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
	else:
		rotation.z = 0.0
		rotation.x = 0.0
		position.y = 0.0
		position.x = 0.0

	torso.rotation.z = lean
	head.rotation.z = head_tilt
	arm_l.rotation = Vector3(0, ay_l, al)
	arm_r.rotation = Vector3(0, ay_r, ar)
	fore_l.rotation.z = fl
	fore_r.rotation.z = fr
