extends Node3D
## Aetherion's rock: a 1 m height map authored by tools/aetherion/build_terrain.py
## (assets/environments/aetherion/aeth_height.png and aeth_mask.png). Same interface as vareth_terrain.gd.

const DIR := "res://assets/environments/aetherion/"
const X0 := 128
const Z0 := -210
const NX := 485
const NZ := 421
const CELL := 44
## Openings through the sheet (x, z, width, depth in whole metres), each faced by its location.
const OPENINGS := [
	Rect2i(472, -15, 7, 10),      # the Sanctum's front doors
	Rect2i(539, -15, 10, 10),     # the Crown lift's shaft up to the arena
	Rect2i(365, -141, 18, 18),    # the Observatory's well
	Rect2i(320, 17, 6, 6),        # the grotto behind the Orison fall
	Rect2i(299, -112, 6, 8),      # the stair down to the aqueduct's maintenance passage
	Rect2i(481, 59, 6, 6),        # the Silverspine shaft
]

var heights := PackedFloat32Array()
var masks: Image
var _safe: Image
var mesh_instances: Array[MeshInstance3D] = []

func _init() -> void:
	var t: Texture2D = load(DIR + "aeth_height.png")
	var img := t.get_image()
	img.convert(Image.FORMAT_RGB8)
	var d := img.get_data()
	heights.resize(NX * NZ)
	for i in range(NX * NZ):
		heights[i] = -40.0 + float(d[i * 3] * 256 + d[i * 3 + 1]) / 65535.0 * 280.0
	masks = Image.create(NX, NZ, false, Image.FORMAT_RGBA8)
	var m := (load(DIR + "aeth_mask.png") as Texture2D).get_image()
	m.convert(Image.FORMAT_RGB8)
	var md := m.get_data()
	var od := PackedByteArray()
	od.resize(NX * NZ * 4)
	for i in range(NX * NZ):
		od[i * 4] = d[i * 3 + 2]          # paving
		od[i * 4 + 1] = md[i * 3]         # wet
		od[i * 4 + 2] = md[i * 3 + 1]     # corruption
		od[i * 4 + 3] = md[i * 3 + 2]     # turf
	masks.set_data(NX, NZ, false, Image.FORMAT_RGBA8, od)
	_safe = (load(DIR + "aeth_safe.png") as Texture2D).get_image()

func contains(x: float, z: float) -> bool:
	return x >= X0 and x <= X0 + NX - 1 and z >= Z0 and z <= Z0 + NZ - 1

func height_at(x: float, z: float) -> float:
	var fx := clampf(x - X0, 0.0, NX - 1.001)
	var fz := clampf(z - Z0, 0.0, NZ - 1.001)
	var i := int(fz) * NX + int(fx)
	var tx := fx - floorf(fx)
	return lerpf(lerpf(heights[i], heights[i + 1], tx), lerpf(heights[i + NX], heights[i + NX + 1], tx), fz - floorf(fz))

## False on ledges and chasm floors with no way back up on foot.
func returns(x: float, z: float) -> bool:
	return not contains(x, z) or _safe.get_pixel(int(x) - X0, int(z) - Z0).r > 0.5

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

## The visible rock comes from build_terrain_mesh.py when it is there; `--plain-rock` (or a missing file)
## falls back to the bare height map. Collision is the height map either way.
func _shaped(material: Material) -> bool:
	if OS.get_cmdline_user_args().has("--plain-rock") or not ResourceLoader.exists(DIR + "aeth_terrain.glb"):
		return false
	var root := (load(DIR + "aeth_terrain.glb") as PackedScene).instantiate()
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		mi.owner = null
		mi.get_parent().remove_child(mi)
		mi.material_override = material
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		add_child(mi)
		mesh_instances.append(mi)
	root.free()
	return true

func build(material: Material) -> void:
	var shaped := _shaped(material)
	if not shaped and material is ShaderMaterial:
		(material as ShaderMaterial).set_shader_parameter("shaped", 0.0)
	for cz in range(0, 0 if shaped else NZ - 1, CELL):
		for cx in range(0, NX - 1, CELL):
			_chunk(cx, cz, mini(cx + CELL, NX - 1), mini(cz + CELL, NZ - 1), material)
	var body := StaticBody3D.new()
	body.name = "AetherionTerrainCollision"
	var panels: Array[Rect2i] = [Rect2i(0, 0, NX - 1, NZ - 1)]
	for o: Rect2i in OPENINGS:
		var h := Rect2i(o.position - Vector2i(X0, Z0), o.size)
		var next: Array[Rect2i] = []
		for p in panels:
			if not p.intersects(h):
				next.append(p)
				continue
			var top := maxi(p.position.y, h.position.y)
			var bot := mini(p.end.y, h.end.y)
			for q: Rect2i in [Rect2i(p.position, Vector2i(p.size.x, top - p.position.y)), Rect2i(p.position.x, bot, p.size.x, p.end.y - bot),
					Rect2i(p.position.x, top, h.position.x - p.position.x, bot - top), Rect2i(h.end.x, top, p.end.x - h.end.x, bot - top)]:
				if q.size.x > 0 and q.size.y > 0:
					next.append(q)
		panels = next
	var holes: Array = OPENINGS.map(func(o: Rect2i) -> Rect2i: return Rect2i(o.position - Vector2i(X0, Z0), o.size))
	panels.append_array(preload("res://scripts/world/ground_seams.gd").strips(panels, holes, Rect2i(0, 0, NX - 1, NZ - 1)))
	for p in panels:
		var data := PackedFloat32Array()
		for iz in range(p.position.y, p.end.y + 1):
			data.append_array(heights.slice(iz * NX + p.position.x, iz * NX + p.end.x + 1))
		var shape := HeightMapShape3D.new()
		shape.map_width = p.size.x + 1
		shape.map_depth = p.size.y + 1
		shape.map_data = data
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.position = Vector3(X0 + p.position.x + p.size.x * 0.5, 0.0, Z0 + p.position.y + p.size.y * 0.5)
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
			n.append(Vector3(heights[i - (1 if jx > 0 else 0)] - heights[i + (1 if jx < NX - 1 else 0)], 2.0,
				heights[i - (NX if iz > 0 else 0)] - heights[i + (NX if iz < NZ - 1 else 0)]).normalized())
			c.append(masks.get_pixel(jx, iz))
	for iz in range(az, bz):
		for jx in range(ax, bx):
			var cell := Vector2i(X0 + jx, Z0 + iz)
			var open := false
			for o: Rect2i in OPENINGS:
				if o.has_point(cell):
					open = true
			if open:
				continue
			var a := (iz - az) * w + jx - ax
			ix.append_array([a, a + 1, a + w, a + 1, a + w + 1, a + w])
	if ix.is_empty():
		return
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
