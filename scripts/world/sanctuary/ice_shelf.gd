extends RefCounted
## The imported river ice is a sheet that stops short of the banks, which leaves a slot along both
## sides deep enough to swallow a man and too tight to climb out of. This carries the ice outward,
## level, until the bank rises through it. Surface and collision together.

const STEP := 0.25
const FAR := 4.0

static func close(parent: Node3D, sheet: MeshInstance3D, ground: Callable, mat: Material) -> int:
	var faces := sheet.mesh.get_faces()
	var pts := {}          # key -> world position
	var edges := {}        # "a|b" -> [a, b, opposite, uses]
	for t in range(0, faces.size(), 3):
		var ks := []
		for j in 3:
			var p := sheet.global_transform * faces[t + j]
			var key := p.snapped(Vector3.ONE * 0.02)
			pts[key] = p
			ks.append(key)
		for j in 3:
			var a: Vector3 = ks[j]
			var b: Vector3 = ks[(j + 1) % 3]
			var id: String = str(a) + str(b) if a < b else str(b) + str(a)
			if edges.has(id): edges[id][3] += 1
			else: edges[id] = [a, b, ks[(j + 2) % 3], 1]
	# The long sides of the sheet: edges with one triangle, except the cuts across the river at the falls.
	var out := {}
	var rim := []
	for e in edges.values():
		if e[3] != 1: continue
		var a: Vector3 = pts[e[0]]
		var b: Vector3 = pts[e[1]]
		var along := Vector3(b.x - a.x, 0.0, b.z - a.z)
		if along.length() > 3.0 or along.length() < 0.01: continue
		var n := Vector3(-along.z, 0.0, along.x).normalized()
		if n.dot((pts[e[2]] as Vector3) - a) > 0.0: n = -n
		rim.append([e[0], e[1]])
		for k in [e[0], e[1]]: out[k] = (out.get(k, Vector3.ZERO) as Vector3) + n
	var reach := {}
	for k in out:
		var p: Vector3 = pts[k]
		var n := (out[k] as Vector3).normalized()
		var d := STEP
		while d < FAR and float(ground.call(p.x + n.x * d, p.z + n.z * d)) < p.y + 0.15: d += STEP
		reach[k] = p + n * (d + STEP)
	var verts := PackedVector3Array()
	for r in rim:
		var q := [pts[r[0]], pts[r[1]], reach[r[1]], reach[r[0]]]
		var up: bool = ((q[1] - q[0]) as Vector3).cross(q[2] - q[0]).y < 0.0      # clockwise seen from above
		for i in ([0, 1, 2, 0, 2, 3] if up else [0, 2, 1, 0, 3, 2]): verts.append(q[i])
	if verts.is_empty(): return 0
	var normals := PackedVector3Array()
	normals.resize(verts.size())
	normals.fill(Vector3.UP)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.name = "IceShelf"
	mi.mesh = mesh
	mi.material_override = mat
	mi.top_level = true
	parent.add_child(mi)
	mi.global_transform = Transform3D.IDENTITY
	var body := StaticBody3D.new()
	body.name = "Collision_IceShelf"
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(verts)
	cs.shape = shape
	body.add_child(cs)
	mi.add_child(body)
	return rim.size()
