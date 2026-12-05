extends SceneTree
## Skins the cast's T-pose meshes onto Sena's Mixamo skeleton, so her clips
## drive them with no trip through the auto-rigger:
##
##   godot --headless --path . --script tools/bake_cast.gd [-- name ...]
##     -> assets/characters/<name>/<name>_skin.res
##
## Every figure from tools/make_cast.py shares Sena's joint landmarks, so each
## vertex borrows the bone weights of the nearest points on her rigged mesh
## (mixamo/idle.fbx). Hair goes wholly to the head. Wider figures are drawn in
## to her girth before the lookup, so a broad chest does not pick up her arms.

const SENA := "res://assets/characters/sena/mixamo/idle.fbx"
const CELL := 0.04

var _pts := PackedVector3Array()
var _bones := PackedInt32Array()      # 8 per point
var _weights := PackedFloat32Array()
var _grid := {}
var _head := 0


func _init() -> void:
	var sc: Node3D = (load(SENA) as PackedScene).instantiate()
	var mi: MeshInstance3D = sc.find_children("*", "MeshInstance3D", true, false)[0]
	var a := mi.mesh.surface_get_arrays(0)
	for v: Vector3 in a[Mesh.ARRAY_VERTEX]:
		_pts.append(v * 100.0)        # the FBX is in centimetres
	_bones = a[Mesh.ARRAY_BONES]
	_weights = a[Mesh.ARRAY_WEIGHTS]
	for i in mi.skin.get_bind_count():
		if String(mi.skin.get_bind_name(i)).ends_with("Head"):
			_head = i
	for i in _pts.size():
		var k := _key(_pts[i])
		if not _grid.has(k):
			_grid[k] = PackedInt32Array()
		_grid[k].append(i)
	var meta: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/characters/cast.json"))
	var names: Array = Array(OS.get_cmdline_user_args())
	if names.is_empty():
		names = meta.keys()
	for n: String in names:
		_bake(n, float(meta[n]["girth"]))
	sc.free()
	quit()


func _key(p: Vector3) -> Vector3i:
	return Vector3i(floori(p.x / CELL), floori(p.y / CELL), floori(p.z / CELL))


## The three nearest of Sena's vertices, searching outward shell by shell.
func _nearest(p: Vector3) -> Array:
	var best: Array = []      # [d2, index]
	var c := _key(p)
	for r in range(0, 12):
		for x in range(c.x - r, c.x + r + 1):
			for y in range(c.y - r, c.y + r + 1):
				for z in range(c.z - r, c.z + r + 1):
					if maxi(maxi(absi(x - c.x), absi(y - c.y)), absi(z - c.z)) != r:
						continue
					var cell: Variant = _grid.get(Vector3i(x, y, z))
					if cell == null:
						continue
					for i: int in cell:
						best.append([p.distance_squared_to(_pts[i]), i])
		if best.size() >= 3:
			best.sort_custom(func(u: Array, v: Array) -> bool: return u[0] < v[0])
			best.resize(3)
			# anything nearer could only be in the next shell
			if best[2][0] <= pow(r * CELL, 2.0):
				break
	return best


func _bake(n: String, girth: float) -> void:
	var src: Mesh = load("res://assets/characters/%s/%s_tpose.obj" % [n, n])
	var out := ArrayMesh.new()
	for s in src.get_surface_count():
		var a := src.surface_get_arrays(s)
		var mat_name := String(src.surface_get_material(s).resource_name)
		var hair := mat_name.ends_with("_hair")
		var verts: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var bones := PackedInt32Array()
		var weights := PackedFloat32Array()
		bones.resize(verts.size() * 8)
		weights.resize(verts.size() * 8)
		var scaled := PackedVector3Array()
		for vi in verts.size():
			var p := verts[vi]
			scaled.append(p * 0.01)
			var acc := {}
			if hair or p.y > 1.60:
				acc[_head] = 1.0
			else:
				var q := p
				if girth > 1.0 and p.y > 0.80 and p.y < 1.50 and absf(p.x) < 0.24 * girth:
					q.x /= girth
					q.z /= girth
				for hit: Array in _nearest(q):
					var w := 1.0 / (sqrt(hit[0]) + 0.004)
					for k in 8:
						var bw := _weights[hit[1] * 8 + k]
						if bw > 0.0:
							var b := _bones[hit[1] * 8 + k]
							acc[b] = acc.get(b, 0.0) + bw * w
			var ks := acc.keys()
			ks.sort_custom(func(u: int, v: int) -> bool: return acc[u] > acc[v])
			ks.resize(mini(ks.size(), 8))
			var sum := 0.0
			for b: int in ks:
				sum += acc[b]
			for k in 8:
				bones[vi * 8 + k] = ks[k] if k < ks.size() else 0
				weights[vi * 8 + k] = acc[ks[k]] / sum if k < ks.size() else 0.0
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = scaled
		arr[Mesh.ARRAY_NORMAL] = a[Mesh.ARRAY_NORMAL]
		arr[Mesh.ARRAY_TEX_UV] = a[Mesh.ARRAY_TEX_UV]
		arr[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
		arr[Mesh.ARRAY_BONES] = bones
		arr[Mesh.ARRAY_WEIGHTS] = weights
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr, [], {}, Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
		out.surface_set_name(out.get_surface_count() - 1, mat_name.trim_prefix(n + "_"))
	ResourceSaver.save(out, "res://assets/characters/%s/%s_skin.res" % [n, n])
	print("skinned ", n)
