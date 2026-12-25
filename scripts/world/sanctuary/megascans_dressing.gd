extends Node3D
## Megascans set dressing for the Last Sanctuary (assets/megascans/sanctuary/*.glb).
##
## Placement is found by raycasting the real level after it is built, so dressing follows the
## terrain and hugs existing walls instead of relying on hand-typed coordinates. Rules:
##  - nothing has collision: dressing can never block a path, a puzzle or the camera;
##  - nothing inside a region CLEAR_ZONE (monuments, gates, puzzle plazas) or within
##    INTERACT_CLEAR m of an interactable, and nothing below OUTDOOR_MIN_Y (archive/sanctum interiors);
##  - "edge" pieces (snow piles, wall fragments, ivy, lichen rocks, moss, roots) go only where a wall
##    stands within EDGE_DIST m, set against it; "open" scatter (small rocks, moss, roots) only on
##    terrain, never on paving; cliffs ring the map rim as backdrop.
## Each asset is one MultiMeshInstance3D with a visibility range, so the cost is a few draw calls.
## Disable with the user arg --no-dressing.

const GoldenLook := preload("res://scripts/visual/golden_look.gd")
const OuterArt := preload("res://scripts/world/sanctuary/outer_art.gd")
const DIR := "res://assets/megascans/sanctuary/"
const OUTDOOR_MIN_Y := -4.0
const INTERACT_CLEAR := 4.5
const EDGE_DIST := 2.6
const SEED := 1207

# id: [role, count, scale min, scale max, visibility range (m)]
const ASSETS := {
	"rocky_snow_pile": ["edge", 35, 0.55, 0.9, 120.0],
	"snow_embankment": ["edge", 45, 0.7, 1.1, 110.0],
	"lichen_rock": ["edge", 55, 0.8, 1.5, 70.0],
	"nordic_forest_cluster_rock_small": ["edge", 45, 0.8, 1.4, 70.0],
	"icelandic_moss_clusters": ["edge", 60, 0.5, 0.8, 40.0],
	"nordic_forest_ground_patch_root": ["edge", 60, 0.9, 1.4, 35.0],
	"damaged_castle_wall": ["wallfrag", 26, 0.9, 1.2, 140.0],
	"mossy_stone_wall": ["wallfrag", 26, 0.9, 1.2, 140.0],
	"english_ivy": ["ivy", 14, 1.2, 1.8, 40.0],
	"small_granite_rock": ["open", 60, 0.6, 1.6, 60.0],
	# Carved Order frontage set flush on flat kit walls (blind arcades, doorways, columns, statues)
	"ruin_arch_01": ["facade", 8, 1.6, 2.2, 150.0],
	"ruin_arch_02": ["facade", 8, 1.6, 2.2, 150.0],
	"ruin_arch_04": ["facade", 6, 1.6, 2.2, 150.0],
	"ruin_door_01": ["facade", 6, 1.4, 1.8, 120.0],
	"door_frame_weathered": ["facade", 4, 1.2, 1.5, 90.0],
	"iron_gate_fence": ["facade", 5, 1.0, 1.3, 80.0],
	"modular_stone_wall": ["wallfrag", 18, 1.0, 1.4, 140.0],
	"castle_wall": ["wallfrag", 14, 1.0, 1.3, 140.0],
	"ruin_column_01": ["facade", 10, 1.8, 2.6, 120.0],
	"chapel_pillar": ["facade", 10, 1.4, 2.0, 120.0],
	"decorative_statue_pillar": ["facade", 6, 1.2, 1.6, 120.0],
	"roman_statue": ["facade", 5, 1.6, 2.0, 100.0],
	# Woods: dead wood and stumps among the firs
	"spruce_trunk": ["woods", 22, 1.0, 1.6, 90.0],
	"dead_tree": ["woods", 14, 1.0, 1.5, 110.0],
	"pine_stump": ["woods", 24, 0.8, 1.3, 60.0],
	"fallen_pine": ["woods", 10, 0.9, 1.3, 80.0],
	"granite_cliff": ["rim", 10, 0.9, 1.4, 0.0],
	"massive_nordic_coastal_cliff": ["rim", 9, 0.9, 1.3, 0.0],
	"large_coastal_cliff": ["rim", 10, 3.5, 5.0, 0.0],
	"coastal_cliff_pillar": ["rim", 8, 3.0, 4.5, 0.0],
}

var region: Node3D
var space: PhysicsDirectSpaceState3D
var terrain_root: Node
var clear_zones: Array = []
var interact_points: Array[Vector3] = []
var rng := RandomNumberGenerator.new()
var placed := {}
var _last_open: Array[Vector3] = []
var _facades: Array[Vector3] = []

static func disabled() -> bool:
	return OS.get_cmdline_user_args().has("--no-dressing")

func setup(r: Node3D, terrain: Node, zones: Array) -> void:
	region = r
	terrain_root = terrain
	clear_zones = zones

func _ready() -> void:
	if disabled():
		print("MEGASCANS_DRESSING disabled")
		return
	# Static bodies only become queryable after the physics server has stepped.
	await get_tree().physics_frame
	await get_tree().physics_frame
	space = get_world_3d().direct_space_state
	for n in get_tree().get_nodes_in_group("interactables"):
		if n is Node3D:
			interact_points.append((n as Node3D).global_position)
	rng.seed = SEED
	var total := 0
	for id in ASSETS:
		var spec: Array = ASSETS[id]
		var xf := _transforms(String(spec[0]), int(spec[1]), float(spec[2]), float(spec[3]))
		total += xf.size()
		_build(id, xf, float(spec[4]))
	total += _replace_pines()
	total += _wall_feet()
	print("MEGASCANS_DRESSING instances=", total, " ", placed)

## Wall feet: every kit wall (a colliding BoxMesh at least 2 m long and 1.6 m tall) is dressed
## along the base of both faces, where masonry meets ground: snow banks and snow-capped rubble
## outdoors; lichen rock, moss and roots on interior floors (Sanctum, archive, Ancient Way).
## Ivy hangs from the tops of tall outdoor walls. Pieces hug the face (no collision, < 0.7 m
## proud), skip door jambs, interactables and puzzle clear zones, and need floor under them.
const FOOT_OUT := [["snow_embankment", 0.55, 0.85, 0.32], ["rocky_snow_pile", 0.45, 0.7, 0.28], ["lichen_rock", 0.45, 0.75, 0.2], ["icelandic_moss_clusters", 0.5, 0.8, 0.2]]
const FOOT_IN := [["lichen_rock", 0.4, 0.65, 0.3], ["nordic_forest_cluster_rock_small", 0.45, 0.7, 0.25], ["icelandic_moss_clusters", 0.45, 0.7, 0.25], ["nordic_forest_ground_patch_root", 0.6, 0.9, 0.2]]
const FOOT_STEP := 3.4

var _sanctum_v3 := false

func _wall_feet() -> int:
	_sanctum_v3 = preload("res://scripts/world/sanctuary/locations/sanctum.gd").V3()
	var out := {}
	var n := 0
	for mi in region.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if not (m.mesh is BoxMesh) or not (m.get_parent() is StaticBody3D) or not m.is_visible_in_tree():
			continue
		var size: Vector3 = (m.mesh as BoxMesh).size
		var xf := m.global_transform
		var sc := xf.basis.get_scale()
		size *= sc
		var along_x := size.x >= size.z
		var length := size.x if along_x else size.z
		var thick := size.z if along_x else size.x
		if length < 2.0 or size.y < 1.6 or thick > 3.5:
			continue
		var b := xf.basis.orthonormalized()
		var axis: Vector3 = (b.x if along_x else b.z)
		var nrm: Vector3 = (b.z if along_x else b.x)
		if absf(axis.y) > 0.2 or absf(nrm.y) > 0.2:
			continue   # sloped / rotated pieces (stairs, fallen slabs)
		var bottom := xf.origin.y - size.y * 0.5
		var indoor := bottom < OUTDOOR_MIN_Y
		var set_: Array = FOOT_IN if indoor else FOOT_OUT
		var steps := int(floor((length - 1.6) / FOOT_STEP))
		for side: float in [-1.0, 1.0]:
			for i in range(steps + 1):
				if rng.randf() < 0.35:
					continue   # rhythm, not a fence
				var t := -length * 0.5 + 0.8 + (float(i) + rng.randf_range(0.1, 0.9)) * ((length - 1.6) / float(steps + 1))
				var face: Vector3 = xf.origin + axis * t + nrm * side * (thick * 0.5)
				var probe: Vector3 = face + nrm * side * 0.45
				# Kit walls often sink below the floor: probe down from 2.6 m above the wall's base
				# and accept the first floor within the lower 3 m of the face.
				var hit := _down(Vector3(probe.x, bottom + 2.6, probe.z))
				if hit.is_empty():
					continue
				var gy: float = hit["position"].y
				if gy < bottom - 0.5 or gy > bottom + 2.4 or _protected_near(Vector3(probe.x, gy, probe.z)):
					continue
				if _sanctum_v3 and absf(probe.x) < 16.0 and probe.z > -22.0 and probe.z < 20.0 and gy > -25.0 and gy < -3.0:
					continue   # the v3 Sanctum hall has its own designed floor and root breach
				var pick: Array = set_[rng.randi() % set_.size()]
				var s := rng.randf_range(float(pick[1]), float(pick[2]))
				var basis: Basis = Basis(Vector3.UP, atan2(nrm.x * side, nrm.z * side) + rng.randf_range(-0.5, 0.5)).scaled(Vector3.ONE * s)
				var pos: Vector3 = Vector3(face.x, gy - 0.05, face.z) + nrm * side * float(pick[3]) * s
				var id: String = pick[0]
				if not out.has(id):
					out[id] = [] as Array[Transform3D]
				(out[id] as Array).append(Transform3D(basis, pos))
				n += 1
			# Ivy curtains from the tops of tall outdoor walls.
			if not indoor and size.y >= 3.2 and rng.randf() < 0.45:
				var t2 := rng.randf_range(-length * 0.3, length * 0.3)
				var top: Vector3 = xf.origin + axis * t2 + nrm * side * (thick * 0.5 + 0.05) + Vector3.UP * (size.y * 0.5 - 0.1)
				if not _protected_near(top - Vector3.UP * size.y * 0.5):
					var sI := rng.randf_range(1.1, 1.6)
					var bI: Basis = Basis(Vector3.UP, atan2(nrm.x * side, nrm.z * side)).scaled(Vector3.ONE * sI)
					if not out.has("english_ivy"):
						out["english_ivy"] = [] as Array[Transform3D]
					(out["english_ivy"] as Array).append(Transform3D(bI, top - Vector3.UP * 1.2 * sI))
					n += 1
	for id in out:
		_build(id, out[id], 45.0 if id in ["icelandic_moss_clusters", "nordic_forest_ground_patch_root", "english_ivy"] else 80.0)
		placed[id + "_wallfoot"] = (out[id] as Array).size()
	return n

func _protected_near(p: Vector3) -> bool:
	for c in clear_zones:
		var cz: Vector3 = c
		if Vector2(p.x - cz.x, p.z - cz.y).length() < cz.z + 0.5:
			return true
	for q in interact_points:
		if p.distance_to(q) < 2.4:
			return true
	return false

const FIRS := ["fir_large_tree_1", "fir_large_tree_2", "fir_large_tree_3", "fir_medium_tree_1", "fir_medium_tree_2", "fir_medium_tree_3"]
const FIR_H := {"fir_large_tree_1": 9.29, "fir_large_tree_2": 9.23, "fir_large_tree_3": 8.03, "fir_medium_tree_1": 4.42, "fir_medium_tree_2": 4.16, "fir_medium_tree_3": 6.59}

## Swaps the environment's low-poly cone pines for the scanned fir pack, tree for tree: same
## position and height, so the trunk colliders and camera columns built for the pines still fit.
func _replace_pines() -> int:
	if terrain_root == null or not ResourceLoader.exists("res://assets/megascans/trees/fir_large_tree_1.glb"):
		return 0
	var env := terrain_root.get_parent()
	var per := {}
	for f in FIRS:
		per[f] = [] as Array[Transform3D]
	var n := 0
	var broadleaf := GoldenLook.on() and OuterArt.ready()
	var valley := {}
	for mmi in env.find_children("Batched_*", "MultiMeshInstance3D", true, false):
		var mm: MultiMesh = (mmi as MultiMeshInstance3D).multimesh
		if broadleaf and mm != null and mm.mesh != null and _has_mat(mm.mesh, "Env_Grass"):
			(mmi as Node3D).visible = false   # the pack's near-black blades; the painted meadow replaces them
			continue
		if mm == null or mm.mesh == null or not _is_pine(mm.mesh):
			continue
		var h := mm.mesh.get_aabb().size.y
		var base := (mmi as Node3D).global_transform
		for i in mm.instance_count:
			var t := base * mm.get_instance_transform(i)
			var old_h := h * t.basis.get_scale().y
			if broadleaf and absf(t.origin.x) < 8.0 and t.origin.z < -56.0:
				continue   # the pass keeps its view of the gate and the keep beyond
			var pick: String
			if old_h > 7.0:
				pick = FIRS[(i + n) % 3]          # large firs
			elif old_h < 5.0:
				pick = FIRS[3 + (i % 2)]          # medium 1/2 (about 4.3 m)
			else:
				pick = FIRS[(i + n) % FIRS.size()]
			var sc := clampf(old_h / float(FIR_H[pick]), 0.6, 1.8)
			var yaw := Basis(Vector3.UP, rng.randf() * TAU)
			if broadleaf and t.origin.z > -50.0 and t.origin.y < 9.0:
				# Below the snow line the valley's trees are broadleaf, green to gold, a few oath maples.
				var kind := (i + n) % 3
				var tint: String = ["hc_leaf_green", "hc_leaf_green", "hc_leaf_gold", "hc_leaf_green", "hc_leaf_gold", "hc_leaf"][(i * 5 + n) % 6]
				var key := "%d|%s" % [kind, tint]
				if not valley.has(key):
					valley[key] = []
				var grow := clampf(old_h / 6.2, 1.05, 1.7)
				if t.origin.x < -62.0 and t.origin.z < -8.0:
					# The Whispering Woods are old and open: tall crowns, clear paths, room round the shrine.
					grow = 1.5 + 0.35 * absf(sin(t.origin.x * 3.7))
					var at := Vector2(t.origin.x, t.origin.z)
					if _near_line(at, WOOD_PATH) < 5.5 or at.distance_to(Vector2(-85.0, -39.0)) < 13.0:
						n += 1
						continue
				valley[key].append(Transform3D(yaw.scaled(Vector3.ONE * grow), t.origin - Vector3(0, 0.1, 0)))
				n += 1
				continue
			(per[pick] as Array[Transform3D]).append(Transform3D(yaw.scaled(Vector3.ONE * sc), t.origin))
			n += 1
		(mmi as Node3D).visible = false
	for f in FIRS:
		_build_tree(f, per[f])
	OuterArt.valley_trees(self, valley)
	placed["firs_replacing_pines"] = n
	return n

## The walk through the Whispering Woods: courtyard side, hermitage, shrine door, West Gate.
const WOOD_PATH := [Vector2(-60, -8), Vector2(-74, -20), Vector2(-72, -34), Vector2(-75, -39), Vector2(-74, -20), Vector2(-86, -10), Vector2(-100, -4.5)]

static func _near_line(p: Vector2, line: Array) -> float:
	var d := INF
	for i in range(line.size() - 1):
		d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, line[i], line[i + 1])))
	return d

func _has_mat(mesh: Mesh, part: String) -> bool:
	for i in mesh.get_surface_count():
		var m := mesh.surface_get_material(i)
		if m != null and String(m.resource_name).contains(part):
			return true
	return false

func _is_pine(mesh: Mesh) -> bool:
	for i in mesh.get_surface_count():
		var m := mesh.surface_get_material(i)
		if m != null and String(m.resource_name).contains("Vegetation"):
			return true
	return false

func _build_tree(id: String, xf: Array[Transform3D]) -> void:
	if xf.is_empty():
		return
	var path := "res://assets/megascans/trees/" + id + ".glb"
	if ResourceLoader.exists(path):
		_build_from(path, id, xf, 160.0)

# ------------------------------------------------------------------ placement

func _transforms(role: String, count: int, smin: float, smax: float) -> Array[Transform3D]:
	var out: Array[Transform3D] = []
	var tries := count * 60
	while out.size() < count and tries > 0:
		tries -= 1
		var t = _candidate(role, rng.randf_range(smin, smax))
		if t != null:
			out.append(t)
	return out

func _candidate(role: String, s: float):
	if role == "rim":
		return _rim(s)
	var xz := _zone_point(["The Whispering Woods", "The Woodland Shrine", "The Root-Cut Gorge"] if role == "woods" else [])
	if role == "open" and not _last_open.is_empty() and rng.randf() < 0.7:
		# grow natural clusters instead of an even speckle across the paving
		var c: Vector3 = _last_open[rng.randi() % _last_open.size()]
		xz = Vector2(c.x, c.z) + Vector2(rng.randf_range(-1.8, 1.8), rng.randf_range(-1.8, 1.8))
	if role == "woods" and GoldenLook.on() and _near_line(xz, WOOD_PATH) < 5.0:
		return null   # bare branches at head height filled the camera
	var x := xz.x
	var z := xz.y
	var hit := _down(Vector3(x, 90.0, z))
	if hit.is_empty() or hit.normal.y < 0.82 or hit.position.y < OUTDOOR_MIN_Y:
		return null
	var p: Vector3 = hit.position
	if _protected(p) or not _solid_footing(p):
		return null
	var on_terrain := _is_terrain(hit.collider)
	var basis := Basis(Vector3.UP, rng.randf() * TAU)
	match role:
		"open":
			if not on_terrain:
				return null
			_last_open.append(p)
			return Transform3D(_tilt(basis, hit.normal).scaled(Vector3.ONE * s), p + Vector3(0, -0.06 * s, 0))
		"woods":
			return Transform3D(_tilt(basis, hit.normal).scaled(Vector3.ONE * s), p + Vector3(0, -0.1 * s, 0))
		"facade":
			var w := _nearest_wall(p)
			if w.is_empty():
				return null
			var fn: Vector3 = w.normal
			fn.y = 0.0
			if fn.length() < 0.5:
				return null
			fn = fn.normalized()
			var wp2: Vector3 = w.position
			# the wall must stand at least as tall as the piece, or it would poke above the parapet
			var probe_h := minf(3.0 * s, 5.0)
			var tall := PhysicsRayQueryParameters3D.create(p + Vector3(0, probe_h, 0) + fn * 1.0, Vector3(wp2.x, p.y + probe_h, wp2.z) - fn * 0.5)
			tall.collision_mask = 1
			if space.intersect_ray(tall).is_empty():
				return null
			for q in _facades:
				if q.distance_to(wp2) < 7.0:
					return null
			_facades.append(wp2)
			return Transform3D(Basis.looking_at(-fn, Vector3.UP).scaled(Vector3.ONE * s), Vector3(wp2.x, p.y - 0.05, wp2.z) + fn * 0.12)
		"edge", "wallfrag", "ivy":
			var wall := _nearest_wall(p)
			if wall.is_empty():
				return null
			var n: Vector3 = wall.normal
			n.y = 0.0
			if n.length() < 0.5:
				return null
			n = n.normalized()
			var face := Basis.looking_at(-n, Vector3.UP)   # local -Z faces away from the wall
			var wp: Vector3 = wall.position
			if role == "edge":
				var q := Vector3(wp.x, p.y, wp.z) + n * rng.randf_range(0.2, 0.9) * s
				return Transform3D(face.rotated(Vector3.UP, rng.randf_range(-0.6, 0.6)).scaled(Vector3.ONE * s), q + Vector3(0, -0.05, 0))
			if role == "wallfrag":
				# ruined wall course laid along the foot of the wall, half buried
				var q2 := Vector3(wp.x, p.y, wp.z) + n * 0.55 * s
				return Transform3D(Basis.looking_at(n.cross(Vector3.UP), Vector3.UP).scaled(Vector3.ONE * s), q2 + Vector3(0, -0.25 * s, 0))
			# ivy: the scan is a flat mat; stand it up against the wall face
			var up := face * Basis(Vector3.RIGHT, -PI * 0.5)
			var q3 := Vector3(wp.x, p.y + rng.randf_range(0.0, 1.2), wp.z) + n * 0.08
			return Transform3D(up.scaled(Vector3.ONE * s), q3)
	return null

const OUTDOOR_ZONES := ["The Broken Approach", "The Northern Watchtower", "The Ruined Courtyard",
	"The Western Bastion", "The Whispering Woods", "The Woodland Shrine", "The Root-Cut Gorge",
	"The Eastern Hospice", "The Frozen Aqueduct", "The Ancient Way"]
var _zone_boxes: Array[AABB] = []
var _zone_weights: Array[float] = []

## Random XZ inside the walkable outdoor zones, weighted by area (so dressing lands where the
## player actually is, not on unreachable slopes).
func _zone_point(only: Array = []) -> Vector2:
	if not only.is_empty():
		var picks: Array[AABB] = []
		for z in region.get("zones"):
			if only.has(String(z["name"])):
				picks.append(z["aabb"])
		if not picks.is_empty():
			var b0: AABB = picks[rng.randi() % picks.size()]
			return Vector2(rng.randf_range(b0.position.x, b0.end.x), rng.randf_range(b0.position.z, b0.end.z))
	if _zone_boxes.is_empty():
		var acc := 0.0
		for z in region.get("zones"):
			if OUTDOOR_ZONES.has(String(z["name"])):
				var b: AABB = z["aabb"]
				_zone_boxes.append(b)
				acc += b.size.x * b.size.z
				_zone_weights.append(acc)
	if _zone_boxes.is_empty():
		return Vector2(rng.randf_range(-126.0, 126.0), rng.randf_range(-126.0, 126.0))
	var r := rng.randf() * _zone_weights[_zone_weights.size() - 1]
	for i in _zone_boxes.size():
		if r <= _zone_weights[i]:
			var b := _zone_boxes[i]
			return Vector2(rng.randf_range(b.position.x, b.end.x), rng.randf_range(b.position.z, b.end.z))
	return Vector2.ZERO

func _rim(s: float):
	# Backdrop cliffs just inside the invisible map walls, facing the valley.
	var side := rng.randi() % 4
	var a := rng.randf_range(-118.0, 118.0)
	var d := rng.randf_range(112.0, 126.0)
	var p := Vector3(a, 0, -d) if side == 0 else (Vector3(a, 0, d) if side == 1 else (Vector3(-d, 0, a) if side == 2 else Vector3(d, 0, a)))
	var hit := _down(Vector3(p.x, 120.0, p.z))
	if hit.is_empty():
		return null
	# Seat the piece on the lowest ground under its foot, or it hangs off the ridge in mid-air.
	var low := float(hit.position.y)
	for i in range(8):
		var u := Vector3(cos(TAU * i / 8.0), 0.0, sin(TAU * i / 8.0)) * s * 1.1
		var under := _down(Vector3(p.x, 120.0, p.z) + u)
		if not under.is_empty():
			low = minf(low, maxf(float(under.position.y), float(hit.position.y) - 9.0))
	p.y = low - minf(2.0 * s, 2.6)
	if _protected(p):
		return null
	var to_centre := Vector3(-p.x, 0, -p.z).normalized()
	var b := Basis.looking_at(to_centre, Vector3.UP).rotated(Vector3.UP, rng.randf_range(-0.5, 0.5))
	# The pass east of the Silverspine Lift stays open: Aetherion's causeway crosses there.
	if p.x > 92.0 and absf(p.z + 4.0) < 26.0 and preload("res://scripts/world/aetherion/aetherion_region.gd").wanted():
		return null
	return Transform3D(b.scaled(Vector3.ONE * s), p)

func _protected(p: Vector3) -> bool:
	for c in clear_zones:
		var cz: Vector3 = c
		if Vector2(p.x - cz.x, p.z - cz.y).length() < cz.z + 2.0:
			return true
	for q in interact_points:
		if p.distance_to(q) < INTERACT_CLEAR:
			return true
	return false

## Rejects wall tops and ledges: the ground must continue at the same height all around,
## otherwise a pile would hang over the edge in mid-air.
func _solid_footing(p: Vector3) -> bool:
	for d in [Vector3(1.3, 0, 0), Vector3(-1.3, 0, 0), Vector3(0, 0, 1.3), Vector3(0, 0, -1.3)]:
		var h := _down(p + d + Vector3(0, 3.0, 0))
		if h.is_empty() or absf(float(h.position.y) - p.y) > 0.6:
			return false
	return true

## 3D presentation only: swap the flat kit paving shader for the scanned granite tiles
static func retexture_for_3d(root: Node, kit_mats: Dictionary) -> int:
	var tiles_path := "res://assets/megascans/surfaces/granite_floor_tiles.tres"
	if not ResourceLoader.exists(tiles_path) or not kit_mats.has("paving"):
		return 0
	var tiles := (load(tiles_path) as StandardMaterial3D).duplicate() as StandardMaterial3D
	tiles.albedo_color = Color(0.82, 0.86, 0.95)
	tiles.uv1_scale = Vector3(0.35, 0.35, 0.35)
	var swap := {kit_mats["paving"]: tiles}
	var n := 0
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if swap.has(m.material_override):
			m.material_override = swap[m.material_override]
			n += 1
		elif m.mesh != null:
			for i in m.mesh.get_surface_count():
				var sm := m.get_surface_override_material(i)
				if sm == null:
					sm = m.mesh.surface_get_material(i)
				if swap.has(sm):
					m.set_surface_override_material(i, swap[sm])
					n += 1
	return n

func _down(from: Vector3) -> Dictionary:
	var q := PhysicsRayQueryParameters3D.create(from, from + Vector3(0, -160.0, 0))
	q.collision_mask = 1
	return space.intersect_ray(q)

func _nearest_wall(p: Vector3) -> Dictionary:
	var best: Dictionary = {}
	var bd := INF
	var o := p + Vector3(0, 0.8, 0)
	for i in 8:
		var dir := Vector3(cos(i * TAU / 8.0), 0, sin(i * TAU / 8.0))
		var q := PhysicsRayQueryParameters3D.create(o, o + dir * EDGE_DIST)
		q.collision_mask = 1
		var h := space.intersect_ray(q)
		if not h.is_empty() and absf(h.normal.y) < 0.4:
			var d: float = o.distance_to(h.position)
			if d < bd:
				bd = d
				best = h
	return best

func _is_terrain(c: Object) -> bool:
	if terrain_root == null or not (c is Node):
		return false
	return terrain_root.is_ancestor_of(c as Node) or c == terrain_root

func _tilt(b: Basis, normal: Vector3) -> Basis:
	var axis := Vector3.UP.cross(normal)
	if axis.length() < 0.001:
		return b
	return Basis(axis.normalized(), Vector3.UP.angle_to(normal) * 0.7) * b

# ------------------------------------------------------------------ rendering

const CHUNK := 24.0   # metres; per-chunk MultiMeshes so culling, mesh LOD and fade work locally

func _build(id: String, xf: Array[Transform3D], vis_end: float) -> void:
	if GoldenLook.on():
		xf = xf.filter(func(t: Transform3D): return GoldenLook.keep_scan(id, t.origin))
	placed[id] = xf.size()
	if xf.is_empty() or not ResourceLoader.exists(DIR + id + ".glb"):
		return
	_build_from(DIR + id + ".glb", id, xf, vis_end, ASSETS[id][0] in ["open", "edge", "ivy"] and id != "rocky_snow_pile")

## Godot picks LOD and visibility range per MultiMeshInstance (its whole AABB), so one map-wide
## MultiMesh would draw every instance at LOD0 everywhere: instances are bucketed into chunks.
func _build_from(path: String, id: String, xf: Array[Transform3D], vis_end: float, no_shadow: bool = false) -> void:
	var buckets := {}
	for t in xf:
		var key := Vector2i(floori(t.origin.x / CHUNK), floori(t.origin.z / CHUNK))
		if not buckets.has(key):
			buckets[key] = []
		buckets[key].append(t)
	var src := (load(path) as PackedScene).instantiate()
	for mi in src.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		var local := m.transform   # meshes sit at the GLB root after megascans_prepare.py
		# Keep every surface's own material (firs = bark + branches); foliage gets two-sided
		# alpha-scissor copies baked into a duplicated mesh.
		var mesh: Mesh = m.mesh
		if id == "english_ivy" or id.begins_with("fir_"):
			mesh = mesh.duplicate()
			for si in mesh.get_surface_count():
				var sm := m.get_active_material(si)
				if sm is BaseMaterial3D and sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
					sm = sm.duplicate()
					sm.cull_mode = BaseMaterial3D.CULL_DISABLED
					sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					sm.alpha_scissor_threshold = 0.45
					# Needles near the lens thin out, so a branch never hides Kael (the painted leaves do the same).
					sm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
					sm.distance_fade_min_distance = 2.6
					sm.distance_fade_max_distance = 5.2
					mesh.surface_set_material(si, sm)
				elif sm is BaseMaterial3D and id.begins_with("fir_"):
					sm = sm.duplicate()      # and the wood with them, or black twigs are left across the lens
					sm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
					sm.distance_fade_min_distance = 2.2
					sm.distance_fade_max_distance = 4.6
					mesh.surface_set_material(si, sm)
		for key in buckets:
			var list: Array = buckets[key]
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = mesh
			mm.instance_count = list.size()
			for i in list.size():
				mm.set_instance_transform(i, (list[i] as Transform3D) * local)
			var mmi := MultiMeshInstance3D.new()
			mmi.name = "%s_%d_%d" % [id, key.x, key.y]
			mmi.multimesh = mm
			if vis_end > 0.0:
				mmi.visibility_range_end = vis_end
				mmi.visibility_range_end_margin = 8.0
				mmi.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_SELF
			if no_shadow:
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mmi)
	src.free()
