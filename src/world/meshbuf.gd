class_name MeshBuf
## Small helper for building indexed low-poly meshes by hand.
## Vertex colour carries a tint; Level.bake() multiplies in the baked light.

var v := PackedVector3Array()
var n := PackedVector3Array()
var uv := PackedVector2Array()
var col := PackedColorArray()
var idx := PackedInt32Array()


## a = top-left, b = top-right, c = bottom-right, d = bottom-left as seen from the front.
func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, r: Rect2, nrm: Vector3, tint := Color.WHITE, nx := 1, ny := 1, wet := false) -> void:
	var base := v.size()
	var alpha := 1.0 if wet else 0.0
	for j in ny + 1:
		var fy := float(j) / ny
		var l := a.lerp(d, fy)
		var rr := b.lerp(c, fy)
		for i in nx + 1:
			var fx := float(i) / nx
			v.append(l.lerp(rr, fx))
			n.append(nrm)
			uv.append(Vector2(r.position.x + r.size.x * fx, r.position.y + r.size.y * fy))
			col.append(Color(tint.r, tint.g, tint.b, alpha))
	for j in ny:
		for i in nx:
			var p := base + j * (nx + 1) + i
			idx.append(p)
			idx.append(p + 1)
			idx.append(p + nx + 2)
			idx.append(p)
			idx.append(p + nx + 2)
			idx.append(p + nx + 1)


## Vertical face of an axis-aligned box. dir: 0 north(-z) 1 east(+x) 2 south(+z) 3 west(-x).
func face(mn: Vector3, mx: Vector3, dir: int, r: Rect2, tint := Color.WHITE, nx := 1, ny := 1) -> void:
	match dir:
		0:
			quad(Vector3(mx.x, mx.y, mn.z), Vector3(mn.x, mx.y, mn.z), Vector3(mn.x, mn.y, mn.z), Vector3(mx.x, mn.y, mn.z), r, Vector3(0, 0, -1), tint, nx, ny)
		1:
			quad(Vector3(mx.x, mx.y, mx.z), Vector3(mx.x, mx.y, mn.z), Vector3(mx.x, mn.y, mn.z), Vector3(mx.x, mn.y, mx.z), r, Vector3(1, 0, 0), tint, nx, ny)
		2:
			quad(Vector3(mn.x, mx.y, mx.z), Vector3(mx.x, mx.y, mx.z), Vector3(mx.x, mn.y, mx.z), Vector3(mn.x, mn.y, mx.z), r, Vector3(0, 0, 1), tint, nx, ny)
		3:
			quad(Vector3(mn.x, mx.y, mn.z), Vector3(mn.x, mx.y, mx.z), Vector3(mn.x, mn.y, mx.z), Vector3(mn.x, mn.y, mn.z), r, Vector3(-1, 0, 0), tint, nx, ny)


func top(mn: Vector3, mx: Vector3, r: Rect2, tint := Color.WHITE, nx := 1, ny := 1, wet := false) -> void:
	quad(Vector3(mn.x, mx.y, mn.z), Vector3(mx.x, mx.y, mn.z), Vector3(mx.x, mx.y, mx.z), Vector3(mn.x, mx.y, mx.z), r, Vector3(0, 1, 0), tint, nx, ny, wet)


func bottom(mn: Vector3, mx: Vector3, r: Rect2, tint := Color.WHITE) -> void:
	quad(Vector3(mn.x, mn.y, mx.z), Vector3(mx.x, mn.y, mx.z), Vector3(mx.x, mn.y, mn.z), Vector3(mn.x, mn.y, mn.z), r, Vector3(0, -1, 0), tint)


## Box with four textured sides and a top. sides may be one Rect2 or an array of 4.
func box(mn: Vector3, mx: Vector3, sides: Variant, top_r: Rect2, tint := Color.WHITE, with_bottom := false) -> void:
	for d in 4:
		var r: Rect2 = sides[d] if sides is Array else sides
		face(mn, mx, d, r, tint)
	top(mn, mx, top_r, tint)
	if with_bottom:
		bottom(mn, mx, top_r, tint)


## Arbitrary oriented box (for actor limbs): centre, half extents, flat colour.
func cube(center: Vector3, half: Vector3, c: Color, r: Rect2, top_c := Color(-1, 0, 0), front_r := Rect2(-1, 0, 0, 0)) -> void:
	var mn := center - half
	var mx := center + half
	for d in 4:
		var rr := r
		if d == 1 and front_r.position.x >= 0.0:
			rr = front_r
		face(mn, mx, d, rr, c)
	top(mn, mx, r, top_c if top_c.r >= 0.0 else c)
	bottom(mn, mx, r, c.darkened(0.3))


## Vertex alpha doubles as the "wet" flag for world geometry. Emissive parts
## multiply it into their opacity, so they need it set to fully solid.
func solid() -> MeshBuf:
	for i in col.size():
		col[i].a = 1.0
	return self


func commit() -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_COLOR] = col
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	if v.size() > 0:
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


func instance(mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = commit()
	mi.material_override = mat
	return mi


## Upright tapered prism (for actor limbs and bodies): an n-sided frustum with
## elliptical ends. hb / ht are the half extents (x, z) at the bottom and top,
## shift moves the top centre sideways for slanted parts.
func prism(center: Vector3, hb: Vector2, ht: Vector2, hy: float, c: Color, r: Rect2, sides := 8, top_c := Color(-1, 0, 0), shift := Vector2.ZERO) -> void:
	var off := PI / sides
	var cb := center - Vector3(0, hy, 0)
	var ct := center + Vector3(shift.x, hy, shift.y)
	var pb: Array[Vector3] = []
	var pt: Array[Vector3] = []
	# circumscribe so flat faces sit at the stated half extents
	var k := 1.0 / cos(off)
	for i in sides:
		var a := off + TAU * i / sides
		pb.append(cb + Vector3(cos(a) * hb.x * k, 0, sin(a) * hb.y * k))
		pt.append(ct + Vector3(cos(a) * ht.x * k, 0, sin(a) * ht.y * k))
	var tc := top_c if top_c.r >= 0.0 else c
	for i in sides:
		var j := (i + 1) % sides
		var nrm := (pt[j] - pb[i]).cross(pt[i] - pb[j])
		if nrm.length() < 0.000001:
			nrm = Vector3(cos(off + TAU * (i + 0.5) / sides), 0, sin(off + TAU * (i + 0.5) / sides))
		nrm = nrm.normalized()
		var mid := (pb[i] + pb[j] + pt[i] + pt[j]) * 0.25 - (cb + ct) * 0.5
		if nrm.dot(Vector3(mid.x, 0, mid.z)) < 0.0:
			nrm = -nrm
		quad(pt[j], pt[i], pb[i], pb[j], r, nrm, c)
	# caps
	for cap in 2:
		var base := v.size()
		var cc := ct if cap == 0 else cb
		var ring := pt if cap == 0 else pb
		var col_c := tc if cap == 0 else c.darkened(0.3)
		v.append(cc)
		n.append(Vector3(0, 1 if cap == 0 else -1, 0))
		uv.append(r.position + r.size * 0.5)
		col.append(Color(col_c.r, col_c.g, col_c.b, 0.0))
		for i in sides:
			v.append(ring[i])
			n.append(Vector3(0, 1 if cap == 0 else -1, 0))
			uv.append(r.position + r.size * 0.5)
			col.append(Color(col_c.r, col_c.g, col_c.b, 0.0))
		for i in sides:
			var j := (i + 1) % sides
			idx.append(base)
			if cap == 0:
				idx.append(base + 1 + i)
				idx.append(base + 1 + j)
			else:
				idx.append(base + 1 + j)
				idx.append(base + 1 + i)
