extends Node3D
## The land of a far region: a 1 m height map from tools/far/build_terrain.py, laid at the region's own z.
## Same interface as aetherion_terrain.gd.

const X0 := -200
const NX := 401
const NZ := 521
const CELL := 40
var Z0 := 700
var heights := PackedFloat32Array()
var masks: Image
var _safe := PackedByteArray()
var mesh_instances: Array[MeshInstance3D] = []

func _init(land: String, z0: int) -> void:
	Z0 = z0
	var dir := "res://assets/environments/%s/" % land
	var img := (load(dir + "height.png") as Texture2D).get_image()
	img.convert(Image.FORMAT_RGB8)
	var d := img.get_data()
	var mi := (load(dir + "mask.png") as Texture2D).get_image()
	mi.convert(Image.FORMAT_RGB8)
	var md := mi.get_data()
	heights.resize(NX * NZ)
	_safe.resize(NX * NZ)
	var od := PackedByteArray()
	od.resize(NX * NZ * 4)
	for i in range(NX * NZ):
		heights[i] = -40.0 + float(d[i * 3] * 256 + d[i * 3 + 1]) / 65535.0 * 280.0
		od[i * 4] = d[i * 3 + 2]
		od[i * 4 + 1] = md[i * 3]
		od[i * 4 + 2] = md[i * 3 + 1]
		od[i * 4 + 3] = 255
		_safe[i] = md[i * 3 + 2]
	masks = Image.create_from_data(NX, NZ, false, Image.FORMAT_RGBA8, od)

## The same heights for a shader: one float a metre.
var _dt: ImageTexture
func depth_tex() -> ImageTexture:
	if _dt == null:
		var im := Image.create_from_data(NX, NZ, false, Image.FORMAT_RF, heights.to_byte_array())
		im.convert(Image.FORMAT_RH)
		_dt = ImageTexture.create_from_image(im)
	return _dt

func height_at(x: float, z: float) -> float:
	var fx := clampf(x - X0, 0.0, NX - 1.001)
	var fz := clampf(z - Z0, 0.0, NZ - 1.001)
	var i := int(fz) * NX + int(fx)
	var tx := fx - floorf(fx)
	return lerpf(lerpf(heights[i], heights[i + 1], tx), lerpf(heights[i + NX], heights[i + NX + 1], tx), fz - floorf(fz))

## False where there is no way back on foot.
func returns(x: float, z: float) -> bool:
	return _safe[clampi(int(z) - Z0, 0, NZ - 1) * NX + clampi(int(x) - X0, 0, NX - 1)] > 127

func footprint_range(center: Vector3, half_x: float, half_z: float, yaw: float = 0.0) -> Vector2:
	var lo := INF
	var hi := -INF
	var b := Basis(Vector3.UP, yaw)
	for ix in range(-2, 3):
		for iz in range(-2, 3):
			var q := center + b * Vector3(half_x * ix * 0.5, 0.0, half_z * iz * 0.5)
			var hh := height_at(q.x, q.z)
			lo = minf(lo, hh)
			hi = maxf(hi, hh)
	return Vector2(lo, hi)

func build(material: Material) -> void:
	for cz in range(0, NZ - 1, CELL):
		for cx in range(0, NX - 1, CELL):
			_chunk(cx, cz, mini(cx + CELL, NX - 1), mini(cz + CELL, NZ - 1), material)
	var shape := HeightMapShape3D.new()
	shape.map_width = NX
	shape.map_depth = NZ
	shape.map_data = heights
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.position = Vector3(X0 + (NX - 1) * 0.5, 0.0, Z0 + (NZ - 1) * 0.5)
	var body := StaticBody3D.new()
	body.name = "Ground"
	body.add_child(cs)
	add_child(body)

func _chunk(ax: int, az: int, bx: int, bz: int, material: Material) -> void:
	var w := bx - ax + 1
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var ix := PackedInt32Array()
	for iz in range(az, bz + 1):
		for jx in range(ax, bx + 1):
			var i := iz * NX + jx
			v.append(Vector3(X0 + jx, heights[i], Z0 + iz))
			n.append(Vector3(heights[i - (1 if jx > 0 else 0)] - heights[i + (1 if jx < NX - 1 else 0)], 2.0, heights[i - (NX if iz > 0 else 0)] - heights[i + (NX if iz < NZ - 1 else 0)]).normalized())
			c.append(masks.get_pixel(jx, iz))
	for iz in range(bz - az):
		for jx in range(bx - ax):
			var a := iz * w + jx
			# split the square along the shorter diagonal, so ridges stay ridges
			if absf(v[a].y - v[a + w + 1].y) < absf(v[a + 1].y - v[a + w].y):
				ix.append_array([a, a + 1, a + w + 1, a, a + w + 1, a + w])
			else:
				ix.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_INDEX] = ix
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = material
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(mi)
	mesh_instances.append(mi)
