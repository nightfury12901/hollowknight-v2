extends RefCounted
## Outdoor landmark pieces shared by both regions (tools/blender/build_region_landmarks.py) and
## batched crags for steep ground. `--legacy-look`, `--no-interior-kit` or `--no-landmarks` = off.

const Interior := preload("res://scripts/world/interior_art.gd")
const DIR := "res://assets/environments/region_landmarks/"
const CRAGS := ["rl_crag", "rl_crag_b", "rl_crag_c"]

static var _on := -1

static func on() -> bool:
	if _on < 0:
		_on = 1 if Interior.on() and ResourceLoader.exists(DIR + "rl_crag.glb") and not OS.get_cmdline_user_args().has("--no-landmarks") else 0
	return _on == 1

static func put(parent: Node, kind: String, pos: Vector3, yaw := 0.0, s := Vector3.ONE, theme := "sanctuary", vis := 0.0) -> Node3D:
	if theme == "vareth":
		var Va = load("res://scripts/world/vareth/vareth_art.gd")
		if Va.cut() and Va.CUT.has(kind):
			return Va.piece(parent, kind, pos, yaw, s.x, vis)
	var Cut = load("res://scripts/world/sanctuary/sanctuary_stone.gd")
	if Cut.has(kind):
		return Cut.piece(parent, Cut.SWAP[kind], pos, yaw, s.x, vis)
	var n := Interior.piece(parent, kind, pos, yaw, s, theme, true)
	if n != null and vis > 0.0:
		for m in n.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).visibility_range_end = vis
	return n

## Yaw that turns a piece's front (local -Z) toward `dir`.
static func facing(dir: Vector3) -> float:
	return rad_to_deg(atan2(-dir.x, -dir.z))

static func hide(root: Node, but: Array = []) -> void:
	for m in root.find_children("*", "MeshInstance3D", true, false):
		var keep := false
		for b: String in but:
			keep = keep or String(m.name).begins_with(b)
		if not keep:
			(m as MeshInstance3D).visible = false

## Rock breaking out of ground too steep to walk on. rects: [Rect2 in x/z, tries]; no colliders are
## needed because the slope itself stops Kael. `blocked` (x, z) -> bool keeps places open.
static func crags(parent: Node3D, height: Callable, rects: Array, theme: String, rng_seed: int, blocked := Callable(), smin := 0.55, smax := 1.35) -> int:
	var rng := RandomNumberGenerator.new()
	rng.seed = rng_seed
	var sets := {}
	var made: Array[Vector3] = []
	for e in rects:
		var rc: Rect2 = e[0]
		for i in range(int(e[1])):
			var x := rng.randf_range(rc.position.x, rc.end.x)
			var z := rng.randf_range(rc.position.y, rc.end.y)
			var gx: float = (height.call(x + 1.5, z) - height.call(x - 1.5, z)) / 3.0
			var gz: float = (height.call(x, z + 1.5) - height.call(x, z - 1.5)) / 3.0
			var grade := Vector2(gx, gz).length()
			if grade < 0.95 or grade > 4.0 or (blocked.is_valid() and blocked.call(x, z)):
				continue
			var s := smin + (smax - smin) * pow(rng.randf(), 1.8)
			# Outcrops, not a scatter: rocks lean on each other in groups with bare ground between.
			var nearest := INF
			for q in made:
				nearest = minf(nearest, Vector2(q.x - x, q.y - z).length() / (q.z + s))
			if nearest < 0.75 or (nearest > 1.5 and nearest < 4.0):
				continue
			made.append(Vector3(x, z, s))
			var pick: int = [1, 0, 1, 2][rng.randi() % 4]
			var y: float = height.call(x, z) - s * ([4.5, 2.7, 5.1][pick] as float) * rng.randf_range(0.42, 0.62)
			var yaw := atan2(gx, gz) + rng.randf_range(-0.6, 0.6) + (PI if rng.randf() < 0.5 else 0.0)
			var b := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, rng.randf_range(-0.2, 0.2)) * Basis(Vector3.BACK, rng.randf_range(-0.14, 0.14))
			var key := Vector3i(pick, floori(x / 40.0), floori(z / 40.0))
			if not sets.has(key):
				sets[key] = []
			sets[key].append(Transform3D(b.scaled_local(Vector3(s, s * rng.randf_range(0.8, 1.25), s)), Vector3(x, y, z)))
	var meshes := []
	for kind: String in CRAGS:
		var src := (load(DIR + kind + ".glb") as PackedScene).instantiate()
		meshes.append((src.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh)
		src.free()
	for key: Vector3i in sets:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = meshes[key.x]
		mm.instance_count = sets[key].size()
		for i in range(mm.instance_count):
			mm.set_instance_transform(i, sets[key][i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Interior.mat("ik_rock", theme)
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mi.visibility_range_end = 190.0
		mi.visibility_range_end_margin = 15.0
		parent.add_child(mi)
	print("CRAGS ", theme, " ", made.size())
	return made.size()
