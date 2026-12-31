extends RefCounted
## Ground height lookup for the generated Sanctuary terrain.
## Bins the terrain mesh's vertices into a 1 m grid (the generator's own resolution) and samples it
## bilinearly, so structures can be seated on the real ground without physics queries.

const SIZE := 260.0
const HALF := 130.0
const RES := 1.0
const N := 261

var heights := PackedFloat32Array()
var ready := false
var min_h := INF
var max_h := -INF

func build_from_scene(root: Node) -> void:
	heights.resize(N * N)
	heights.fill(-INF)
	var terrain: MeshInstance3D = null
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var lname := String(n.name).to_lower()
		if lname.begins_with("sanctuaryterrain") or lname.begins_with("terrain"):
			terrain = n as MeshInstance3D
			break
	if terrain == null:
		push_error("HeightField: no Terrain mesh found")
		return
	var xf := _scene_transform(terrain, root)
	_level(terrain, root, xf)
	for s in range(terrain.mesh.get_surface_count()):
		var arrays := terrain.mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		for v in verts:
			var p := xf * v
			var ix := roundi((p.x + HALF) / RES)
			var iz := roundi((p.z + HALF) / RES)
			if ix < 0 or iz < 0 or ix >= N or iz >= N:
				continue
			var idx := iz * N + ix
			heights[idx] = maxf(heights[idx], p.y)
	# Fill any holes from neighbours.
	for i in range(heights.size()):
		if heights[i] == -INF:
			heights[i] = 0.0
		min_h = minf(min_h, heights[i])
		max_h = maxf(max_h, heights[i])
	ready = true

## Rooms whose floor the hillside came up through: [x0, z0, x1, z1, no higher than this].
const ROOMS := [[38.0, -36.6, 54.0, -25.4, 2.02]]

func _level(terrain: MeshInstance3D, root: Node, xf: Transform3D) -> void:
	var inv := xf.affine_inverse()
	var out := ImporterMesh.new()
	var any := false
	for s in range(terrain.mesh.get_surface_count()):
		var arrays := terrain.mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		any = _press(verts, xf, inv) or any
		arrays[Mesh.ARRAY_VERTEX] = verts
		out.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays, [], {}, terrain.mesh.surface_get_material(s), terrain.mesh.surface_get_name(s))
	if not any:
		return
	out.generate_lods(25.0, 60.0, [])
	terrain.mesh = out.get_mesh()
	for n in root.find_children("*", "CollisionShape3D", true, false):
		var sh := (n as CollisionShape3D).shape as ConcavePolygonShape3D
		if sh != null:
			var cx := _scene_transform(n, root)
			var f := sh.get_faces()
			if _press(f, cx, cx.affine_inverse()):
				var own := sh.duplicate() as ConcavePolygonShape3D
				own.set_faces(f)
				(n as CollisionShape3D).shape = own

func _press(v: PackedVector3Array, xf: Transform3D, inv: Transform3D) -> bool:
	var any := false
	for i in v.size():
		var p := xf * v[i]
		for r in ROOMS:
			if p.y > r[4] and p.y < r[4] + 1.5 and p.x > r[0] and p.x < r[2] and p.z > r[1] and p.z < r[3]:
				p.y = r[4]
				v[i] = inv * p
				any = true
	return any

func _scene_transform(node: Node3D, root: Node) -> Transform3D:
	var xf := node.transform
	var p := node.get_parent()
	while p != null and p != root:
		if p is Node3D:
			xf = (p as Node3D).transform * xf
		p = p.get_parent()
	if root is Node3D:
		xf = (root as Node3D).transform * xf
	return xf

func height_at(x: float, z: float) -> float:
	if not ready:
		return 0.0
	var fx := clampf((x + HALF) / RES, 0.0, float(N - 1))
	var fz := clampf((z + HALF) / RES, 0.0, float(N - 1))
	var x0 := mini(int(fx), N - 2)
	var z0 := mini(int(fz), N - 2)
	var tx := fx - float(x0)
	var tz := fz - float(z0)
	var h00 := heights[z0 * N + x0]
	var h10 := heights[z0 * N + x0 + 1]
	var h01 := heights[(z0 + 1) * N + x0]
	var h11 := heights[(z0 + 1) * N + x0 + 1]
	return lerpf(lerpf(h00, h10, tx), lerpf(h01, h11, tx), tz)

## Lowest/highest ground under a rectangle footprint (for seating foundations).
func footprint_range(center: Vector3, half_x: float, half_z: float, yaw: float = 0.0) -> Vector2:
	var lo := INF
	var hi := -INF
	var basis := Basis(Vector3.UP, yaw)
	for ix in range(-2, 3):
		for iz in range(-2, 3):
			var local := Vector3(half_x * float(ix) / 2.0, 0.0, half_z * float(iz) / 2.0)
			var p := center + basis * local
			var h := height_at(p.x, p.z)
			lo = minf(lo, h)
			hi = maxf(hi, h)
	return Vector2(lo, hi)
