extends Node3D
## What time has put on Aetherion: wind-cropped turf, star-blue and white alpine flowers, heather, scree
## at the feet of cliffs, and scanned crags let into the high rock. Runs once the places stand, so
## nothing grows through a floor or a wall. Nothing here collides; `--no-growth` leaves it out.

const Court := preload("res://scripts/world/sanctuary/courtyard_art.gd")
const Vareth := preload("res://scripts/world/vareth/vareth_art.gd")
const Art := preload("res://scripts/world/aetherion/aetherion_art.gd")
const SCANS := "res://assets/megascans/sanctuary/"
const CELL := 14.0

var terrain
var kit_dir := "res://assets/environments/aetherion/"
var rng := RandomNumberGenerator.new()
var _space: PhysicsDirectSpaceState3D
var _batches := {}

func start(t) -> void:
	terrain = t
	if OS.get_cmdline_user_args().has("--no-growth"):
		return
	for i in range(3):
		await get_tree().physics_frame
	if not is_inside_tree():
		return
	_space = get_world_3d().direct_space_state
	rng.seed = 20261224
	var t0 := Time.get_ticks_msec()
	_field()
	_scree()
	_crags()
	_greenery()
	var n := 0
	for key in _batches:
		n += (_batches[key] as Array).size()
		_emit(key, _batches[key])
	print("AETHERION_GROWTH items=", n, " batches=", _batches.size(), " ms=", Time.get_ticks_msec() - t0)
	_batches.clear()

func _slope(x: float, z: float) -> Vector2:
	return Vector2(terrain.height_at(x + 0.7, z) - terrain.height_at(x - 0.7, z), terrain.height_at(x, z + 0.7) - terrain.height_at(x, z - 0.7)) / 1.4

## Open ground here? Anything solid standing on, or laid over, the rock says no.
func _open(x: float, y: float, z: float, up := 2.4) -> bool:
	var q := PhysicsRayQueryParameters3D.create(Vector3(x, y + up, z), Vector3(x, y - 0.6, z))
	q.hit_from_inside = true
	var hit := _space.intersect_ray(q)
	return hit.is_empty() or (hit["position"] as Vector3).y < y + 0.07

func _put(set_: String, x: float, y: float, z: float, s: float, stretch := 1.0, yaw := INF, tilt := Vector2.ZERO) -> void:
	for o: Rect2i in terrain.OPENINGS:          # the sheet is cut away here: nothing to stand on
		if o.grow(2).has_point(Vector2i(floori(x), floori(z))):
			return
	var key := [set_, floori(x / CELL), floori(z / CELL)]
	if SETS[set_].has("cell"):
		key = [set_, floori(x / float(SETS[set_]["cell"])), floori(z / float(SETS[set_]["cell"]))]
	if not _batches.has(key):
		_batches[key] = []
	var b := Basis(Vector3.UP, rng.randf() * TAU if yaw == INF else yaw)
	if tilt != Vector2.ZERO:
		b = Basis(Vector3(tilt.y, 0, -tilt.x).normalized(), -atan(tilt.length())) * b
	_batches[key].append(Transform3D(b.scaled_local(Vector3(s, s * stretch, s)), Vector3(x, y, z)))

const SETS := {
	"short": {"vis": 46.0, "dense": true}, "tall": {"vis": 58.0, "dense": true}, "dry": {"vis": 52.0, "dense": true},
	"star": {"vis": 40.0, "dense": true}, "white": {"vis": 40.0, "dense": true},
	"shrub_0": {"vis": 520.0, "near": 48.0, "cell": 44.0, "far": true}, "shrub_1": {"vis": 520.0, "near": 48.0, "cell": 44.0, "far": true}, "shrub_2": {"vis": 420.0, "near": 48.0, "cell": 44.0, "far": true},
	"heath_0": {"vis": 80.0}, "heath_1": {"vis": 80.0}, "heath_2": {"vis": 60.0},
	"small_granite_rock": {"vis": 90.0, "scan": true, "near": 26.0, "cell": 28.0}, "lichen_rock": {"vis": 90.0, "scan": true, "near": 22.0, "cell": 28.0},
	"nordic_forest_cluster_rock_small": {"vis": 80.0, "scan": true, "near": 24.0, "cell": 28.0},
	"massive_nordic_coastal_cliff": {"vis": 0.0, "scan": true, "near": 90.0, "cell": 120.0, "rock": true}, "granite_cliff": {"vis": 0.0, "scan": true, "near": 90.0, "cell": 120.0, "rock": true},
	"large_coastal_cliff": {"vis": 160.0, "scan": true, "near": 160.0, "cell": 60.0, "rock": true},
}

func _field() -> void:
	var drift := FastNoiseLite.new()
	drift.seed = 6
	drift.frequency = 0.045
	var bloom := FastNoiseLite.new()
	bloom.seed = 21
	bloom.frequency = 0.07
	for ix in range(terrain.NX - 2):
		for iz in range(terrain.NZ - 2):
			var x0: float = terrain.X0 + ix
			var z0: float = terrain.Z0 + iz
			if not terrain.returns(x0, z0):
				continue
			var m: Color = terrain.masks.get_pixel(ix, iz)
			if m.g > 0.35 or m.b > 0.45:
				continue
			var want := (1.0 - smoothstep(0.25, 0.6, m.r)) * lerpf(0.35, 1.0, m.a) * smoothstep(-0.42, 0.15, drift.get_noise_2d(x0, z0)) * 5.2
			want += 0.07
			while want > 0.0:
				if rng.randf() > want:
					break
				want -= 1.0
				var x := x0 + rng.randf()
				var z := z0 + rng.randf()
				var sl := _slope(x, z)
				if sl.length() > 0.8:
					continue
				var y: float = terrain.height_at(x, z)
				if not _open(x, y, z):
					continue
				var r := rng.randf()
				var b := bloom.get_noise_2d(x, z)
				if r < 0.012 and m.r < 0.3:
					_put("heath_%d" % (rng.randi() % 3), x, y - 0.04, z, rng.randf_range(0.6, 1.2), 1.0, INF, sl)
				elif b > 0.16 and r < 0.30:
					_put("star" if bloom.get_noise_2d(x + 300.0, z) > 0.0 else "white", x, y - 0.02, z, rng.randf_range(0.7, 1.2))
				elif r < 0.62:
					_put("short", x, y - 0.03, z, rng.randf_range(0.8, 1.4), rng.randf_range(0.7, 1.1))
				elif r < 0.84:
					_put("dry", x, y - 0.03, z, rng.randf_range(0.7, 1.3), rng.randf_range(0.8, 1.2))
				else:
					_put("tall", x, y - 0.03, z, rng.randf_range(0.7, 1.15), rng.randf_range(0.8, 1.2))

## Rubble gathers where a cliff meets a ledge.
func _scree() -> void:
	for i in range(7000):
		var x := rng.randf_range(terrain.X0 + 12, terrain.X0 + terrain.NX - 8)
		var z := rng.randf_range(terrain.Z0 + 6, terrain.Z0 + terrain.NZ - 8)
		if not terrain.returns(x, z) or terrain.masks.get_pixel(int(x) - terrain.X0, int(z) - terrain.Z0).r > 0.7:
			continue
		var y: float = terrain.height_at(x, z)
		var foot := Vector2.ZERO
		for q in range(8):
			var d := Vector2.from_angle(TAU * q / 8.0)
			if terrain.height_at(x + d.x * 2.4, z + d.y * 2.4) > y + 2.6:
				foot += d
		if foot == Vector2.ZERO:
			continue
		if not _open(x, y, z):
			continue
		for q in range(rng.randi_range(1, 4)):
			var px := x + foot.normalized().x * rng.randf_range(-0.5, 1.2) + rng.randf_range(-0.7, 0.7)
			var pz := z + foot.normalized().y * rng.randf_range(-0.5, 1.2) + rng.randf_range(-0.7, 0.7)
			var id: String = ["small_granite_rock", "lichen_rock", "nordic_forest_cluster_rock_small"][rng.randi() % 3]
			_put(id, px, terrain.height_at(px, pz) - 0.08, pz, rng.randf_range(0.45, 1.15), rng.randf_range(0.7, 1.1), INF, _slope(px, pz).limit_length(0.6))

## Whole scanned cliffs, half buried in the unwalkable heights, break the mountains' outline.
func _crags() -> void:
	var taken: Array[Vector2] = []
	for i in range(5000):
		if taken.size() > 95:
			break
		var x := rng.randf_range(terrain.X0 + 16, terrain.X0 + terrain.NX - 16)
		var z := rng.randf_range(terrain.Z0 + 14, terrain.Z0 + terrain.NZ - 14)
		var y: float = terrain.height_at(x, z)
		if y < 44.0 or terrain.returns(x, z):
			continue
		var g := Vector2(terrain.height_at(x + 3, z) - terrain.height_at(x - 3, z), terrain.height_at(x, z + 3) - terrain.height_at(x, z - 3)) / 6.0
		if g.length() < 0.7 or g.length() > 2.6:
			continue
		if taken.any(func(p): return p.distance_to(Vector2(x, z)) < 17.0):
			continue
		var clear := true
		for q in range(24):          # never over, or right beside, ground that is walked
			var d := Vector2.from_angle(TAU * q / 12.0) * (7.0 if q < 12 else 13.0)
			if terrain.returns(x + d.x, z + d.y):
				clear = false
				break
		if not clear or absf(x - 544.0) < 34.0 and absf(z + 10.0) < 34.0 or (x > 455.0 and x < 492.0 and absf(z + 10.0) < 26.0):
			continue
		taken.append(Vector2(x, z))
		var id := "massive_nordic_coastal_cliff" if rng.randf() < 0.6 else "granite_cliff"
		var s := rng.randf_range(0.7, 1.25)
		_put(id, x, y - 8.6 * s, z, s, rng.randf_range(0.95, 1.35), atan2(-g.x, -g.y) + rng.randf_range(-0.5, 0.5))

## Shrubs on every ledge that will hold one and creeper down the faces, thickest where water runs and
## near the city, thinning out toward the summits.
func _greenery() -> void:
	var damp := FastNoiseLite.new()
	damp.seed = 77
	damp.frequency = 0.022
	var hung := 0
	for i in range(26000):
		var x := rng.randf_range(terrain.X0 + 6, terrain.X0 + terrain.NX - 6)
		var z := rng.randf_range(terrain.Z0 + 6, terrain.Z0 + terrain.NZ - 6)
		if terrain.returns(x, z):
			continue
		var y: float = terrain.height_at(x, z)
		if y < 26.0 or rng.randf() > smoothstep(-0.35, 0.30, damp.get_noise_2d(x, z)) * (1.0 - smoothstep(125.0, 185.0, y)):
			continue
		var g := _slope(x, z)
		var st := g.length()
		if st > 0.15 and st < 1.7:
			var s := rng.randf_range(0.8, 2.3)
			_put("shrub_%d" % (rng.randi() % 2), x, y - 0.25 * s, z, s, rng.randf_range(0.75, 1.15), INF, g.limit_length(0.5))
		elif st > 2.2 and hung < 1100 and rng.randf() < 0.55:
			hung += 1
			var out := -g.normalized()
			var s := rng.randf_range(1.0, 2.4)
			_put("shrub_2", x + out.x * 0.8, y, z + out.y * 0.8, s, 1.0, atan2(out.x, out.y))

# ------------------------------------------------------------------ meshes and materials
static var _cache := {}

func _meshes(id: String) -> Array:
	if _cache.has(id):
		return _cache[id]
	var out := []
	var r2 := RandomNumberGenerator.new()
	r2.seed = hash(id)
	match id:
		"short": out = [Vareth._grass_mesh(r2, 15, 0.17, 0.30)]
		"dry": out = [Vareth._grass_mesh(r2, 12, 0.30, 0.22)]
		"tall": out = [Vareth._grass_mesh(r2, 13, 0.46, 0.18)]
		"star", "white":
			var c := Court.new()
			c.rng.seed = 3
			out = [c._flower_mesh()]
			c.free()
		"shrub_0", "shrub_1", "shrub_2":
			for q in ["", "_far"]:
				var rt := (load(kit_dir + "ae_" + id + q + ".glb") as PackedScene).instantiate()
				out.append((rt.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh)
				rt.free()
		_:
			var path: String = (SCANS + id if SETS[id].has("scan") else kit_dir + "ae_" + id) + ".glb"
			if ResourceLoader.exists(path):
				var root := (load(path) as PackedScene).instantiate()
				for n in root.find_children("*", "MeshInstance3D", true, false):
					out.append((n as MeshInstance3D).mesh)
				root.free()
				out.sort_custom(func(p, q): return _tris(p) > _tris(q))     # scans carry a lighter copy: used far off
	_cache[id] = out
	return out

static func _tris(m: Mesh) -> int:
	return (m as ArrayMesh).surface_get_array_index_len(0)

func _material(id: String, mesh: Mesh) -> Material:
	match id:
		"short": return Art.mat("ae_turf")
		"dry", "tall": return Art.mat("ae_turf_dry")
		"star": return Art.mat("ae_petal_blue")
		"white": return Art.mat("ae_petal_white")
		"heath_0", "heath_2": return Art.mat("ae_heath")
		"shrub_0", "shrub_1": return Art.mat("ae_shrub")
		"shrub_2": return Art.mat("ae_ivy")
		"heath_1": return Art.mat("ae_juniper")
	if SETS[id].has("rock"):
		return Art.mat("ae_crag")
	var key := "scan:" + id
	if not _cache.has(key):
		var m := mesh.surface_get_material(0)
		if m is BaseMaterial3D:       # same rock as the cliffs above it: pale, a little warm
			m = m.duplicate()
			(m as BaseMaterial3D).albedo_color = Color(1.5, 1.42, 1.28)
		_cache[key] = m
	return _cache[key]

func _emit(key: Array, xf: Array) -> void:
	var spec: Dictionary = SETS[key[0]]
	var meshes := _meshes(key[0])
	if meshes.is_empty():
		return
	var origin := Vector3.ZERO
	for t: Transform3D in xf:
		origin += t.origin / xf.size()
	var tiers := 2 if (spec.has("scan") or spec.has("far")) and meshes.size() > 1 and float(spec["near"]) != float(spec["vis"]) else 1
	for tier in range(tiers):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = meshes[tier]
		mm.instance_count = xf.size()
		for i in range(xf.size()):
			var t: Transform3D = xf[i]
			t.origin -= origin
			mm.set_instance_transform(i, t)
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.position = origin
		mi.material_override = _material(key[0], meshes[0])
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if (spec.has("scan") or spec.has("far")) and tier == 0 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = float(spec["vis"])
		if tiers == 2:
			if tier == 0:
				mi.visibility_range_end = float(spec["near"]) + float(spec.get("cell", CELL)) * 0.5
			else:
				mi.visibility_range_begin = float(spec["near"]) + float(spec.get("cell", CELL)) * 0.5
		if spec.has("dense"):
			mi.add_to_group("density_scaled")
			mm.visible_instance_count = int(xf.size() * Court.GoldenLook.density())
		add_child(mi)
