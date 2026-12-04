class_name Fx
extends Node3D
## Transient world effects: tracers, noise rings, sparks, dive arcs, plus a
## few shared helpers (blob shadows, overlay materials).

static var _overlay: ShaderMaterial
static var _overlay_flat: ShaderMaterial
static var _emit_add: ShaderMaterial

var _items: Array = []


static func overlay_mat(bands := true) -> ShaderMaterial:
	if _overlay == null:
		_overlay = ShaderMaterial.new()
		_overlay.shader = load("res://shaders/overlay.gdshader")
		_overlay.set_shader_parameter("bands", 1.0)
		_overlay.render_priority = 2
		_overlay_flat = ShaderMaterial.new()
		_overlay_flat.shader = load("res://shaders/overlay.gdshader")
		_overlay_flat.set_shader_parameter("bands", 0.0)
		_overlay_flat.render_priority = 1
	return _overlay if bands else _overlay_flat


static func emit_mat(c: Color, pulse := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/emit.gdshader")
	m.set_shader_parameter("color", c)
	m.set_shader_parameter("pulse", pulse)
	return m


static func _arrays_mesh(v: PackedVector3Array, c: PackedColorArray, uv: PackedVector2Array) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = uv
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


## Flat disc on the ground. Vertex colour fades from centre to rim.
static func disc(radius: float, center_c: Color, rim_c: Color, bands := false, segs := 12, y := 0.04) -> MeshInstance3D:
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		v.append(Vector3(0, y, 0))
		v.append(Vector3(cos(a0) * radius, y, sin(a0) * radius))
		v.append(Vector3(cos(a1) * radius, y, sin(a1) * radius))
		c.append(center_c)
		c.append(rim_c)
		c.append(rim_c)
		uv.append(Vector2(0, 0))
		uv.append(Vector2(radius, 0))
		uv.append(Vector2(radius, 0))
	var mi := MeshInstance3D.new()
	mi.mesh = _arrays_mesh(v, c, uv)
	mi.material_override = overlay_mat(bands)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func blob_shadow(radius := 0.42) -> MeshInstance3D:
	return disc(radius, Color(0, 0, 0, 0.5), Color(0, 0, 0, 0.0), false, 10, 0.03)


## Flat ring (annulus) on the ground.
static func ring_mesh(r0: float, r1: float, col: Color, segs := 24, y := 0.06) -> ArrayMesh:
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var inner := Color(col.r, col.g, col.b, 0.0)
	for i in segs:
		var a0 := TAU * i / segs
		var a1 := TAU * (i + 1) / segs
		var p0 := Vector3(cos(a0) * r0, y, sin(a0) * r0)
		var p1 := Vector3(cos(a1) * r0, y, sin(a1) * r0)
		var q0 := Vector3(cos(a0) * r1, y, sin(a0) * r1)
		var q1 := Vector3(cos(a1) * r1, y, sin(a1) * r1)
		for p in [p0, q0, q1, p0, q1, p1]:
			v.append(p)
			uv.append(Vector2(0, 0))
		for k in [inner, col, col, inner, col, inner]:
			c.append(k)
	return _arrays_mesh(v, c, uv)


static func quad_between(a: Vector3, b: Vector3, width: float, col: Color) -> ArrayMesh:
	var d := b - a
	var side := Vector3(-d.z, 0, d.x).normalized() * width * 0.5
	var up := Vector3(0, width * 0.5, 0)
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	for s in [side, up]:
		for p in [a - s, b - s, b + s, a - s, b + s, a + s]:
			v.append(p)
			c.append(col)
			uv.append(Vector2.ZERO)
	return _arrays_mesh(v, c, uv)


## Rebuild a vision-cone mesh in world space, clipped by level geometry.
## fill (0..1) draws the inner "awareness" wedge that grows as a viewer notices you.
static func build_cone(mesh: ArrayMesh, level: Level, pos: Vector2, ang: float, half_fov: float, rng: float, low_blocks: bool, col: Color, fill := 0.0, n := 14) -> void:
	var y := 0.07
	var v := PackedVector3Array()
	var c := PackedColorArray()
	var uv := PackedVector2Array()
	var origin := Vector3(pos.x, y, pos.y)
	var c0 := Color(col.r, col.g, col.b, 0.30)
	var fc := Color(1.0, 0.55, 0.15, 0.42)
	var prev := Vector3.ZERO
	var prev_len := 0.0
	var lift := Vector3(0, 0.01, 0)
	for i in n + 1:
		var a := ang - half_fov + 2.0 * half_fov * float(i) / n
		var d := Vector2(cos(a), sin(a))
		var l := level.ray(pos, d, rng, Level.R_VISION, low_blocks)
		var p := Vector3(pos.x + d.x * l, y, pos.y + d.y * l)
		if i > 0:
			v.append(origin)
			v.append(prev)
			v.append(p)
			c.append(c0)
			c.append(Color(col.r, col.g, col.b, 0.30 - 0.24 * prev_len / rng))
			c.append(Color(col.r, col.g, col.b, 0.30 - 0.24 * l / rng))
			uv.append(Vector2(0, 0))
			uv.append(Vector2(prev_len, 0))
			uv.append(Vector2(l, 0))
			if fill > 0.02:
				v.append(origin + lift)
				v.append(origin.lerp(prev, fill) + lift)
				v.append(origin.lerp(p, fill) + lift)
				c.append(fc)
				c.append(fc)
				c.append(fc)
				uv.append(Vector2.ZERO)
				uv.append(Vector2.ZERO)
				uv.append(Vector2.ZERO)
		prev = p
		prev_len = l
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = uv
	mesh.clear_surfaces()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)


func _add(mi: MeshInstance3D, life: float, kind: String, col: Color, extra := {}) -> void:
	mi.material_override = emit_mat(col)
	add_child(mi)
	_items.append({"node": mi, "life": life, "max": life, "kind": kind, "col": col, "x": extra})


func tracer(a: Vector2, b: Vector2, col := Color(1.0, 0.86, 0.55, 0.9), h := 1.25) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = quad_between(Vector3(a.x, h, a.y), Vector3(b.x, h, b.y), 0.05, Color.WHITE)
	_add(mi, 0.08, "fade", col)


func spark(p: Vector2, col := Color(1.0, 0.85, 0.5, 1.0), h := 1.2) -> void:
	var mi := MeshInstance3D.new()
	var c := Vector3(p.x, h, p.y)
	var mb := MeshBuf.new()
	var r := Tex.uv("white")
	mb.cube(c, Vector3(0.14, 0.03, 0.03), Color.WHITE, r)
	mb.cube(c, Vector3(0.03, 0.14, 0.03), Color.WHITE, r)
	mb.cube(c, Vector3(0.03, 0.03, 0.14), Color.WHITE, r)
	mi.mesh = mb.commit()
	_add(mi, 0.12, "fade", col)


## Blue arc left hanging in the air by the laser knife.
func slash(p: Vector2, ang: float) -> void:
	var mi := MeshInstance3D.new()
	var mb := MeshBuf.new()
	var r := Tex.uv("white")
	var segs := 7
	for i in segs:
		var a0 := ang + lerpf(0.95, -0.95, float(i) / segs)
		var a1 := ang + lerpf(0.95, -0.95, float(i + 1) / segs)
		var w := 0.10 * sin(PI * (i + 0.5) / segs) + 0.015
		var o0 := Vector3(p.x + cos(a0) * 0.95, 1.22 - 0.25 * float(i) / segs, p.y + sin(a0) * 0.95)
		var o1 := Vector3(p.x + cos(a1) * 0.95, 1.22 - 0.25 * float(i + 1) / segs, p.y + sin(a1) * 0.95)
		var up := Vector3(0, w, 0)
		mb.quad(o0 + up, o1 + up, o1 - up, o0 - up, r, Vector3.UP)
		mb.quad(o1 + up, o0 + up, o0 - up, o1 - up, r, Vector3.UP)
	mi.mesh = mb.commit()
	_add(mi, 0.22, "fade", Color(0.45, 0.75, 1.0, 1.0))


func ring(p: Vector2, radius: float, col := Color(0.75, 0.9, 0.85, 0.5)) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = ring_mesh(0.82, 1.0, Color.WHITE)
	mi.position = Vector3(p.x, 0.0, p.y)
	mi.scale = Vector3(0.2, 1, 0.2)
	_add(mi, 0.5, "ring", col, {"r": radius})


func dive_arc(a: Vector2, b: Vector2) -> void:
	var segs := 7
	var prev := Vector3(a.x, 1.3, a.y)
	var end := Vector3(b.x, 1.6, b.y)
	var side := Vector3(-(b.y - a.y), 0, b.x - a.x).normalized()
	for i in range(1, segs + 1):
		var f := float(i) / segs
		var p := Vector3(a.x, 1.3, a.y).lerp(end, f)
		if i < segs:
			p += side * randf_range(-0.35, 0.35) + Vector3(0, randf_range(-0.2, 0.3), 0)
		var mi := MeshInstance3D.new()
		mi.mesh = quad_between(prev, p, 0.05, Color.WHITE)
		_add(mi, 0.22 + f * 0.1, "fade", Color(0.45, 1.0, 0.85, 1.0))
		prev = p


func _process(delta: float) -> void:
	var i := _items.size() - 1
	while i >= 0:
		var it: Dictionary = _items[i]
		it["life"] -= delta
		var node: MeshInstance3D = it["node"]
		var k: float = clampf(it["life"] / it["max"], 0.0, 1.0)
		if it["life"] <= 0.0:
			node.queue_free()
			_items.remove_at(i)
		else:
			var c: Color = it["col"]
			var m: ShaderMaterial = node.material_override
			m.set_shader_parameter("color", Color(c.r, c.g, c.b, c.a * k))
			if it["kind"] == "ring":
				var r: float = lerpf(it["x"]["r"], 0.3, k * k)
				node.scale = Vector3(r, 1.0, r)
		i -= 1
