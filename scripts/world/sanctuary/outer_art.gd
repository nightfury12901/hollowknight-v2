extends Node3D
## The Last Sanctuary beyond its courtyard, in the painted look (2026-12 finish pass): the Archive
## Court on the south road (a paired colonnade leading to a fountain and the Archive's front), the
## Pilgrims' Round east of the courtyard, valley trees and a wider meadow. Uses courtyard_art.gd's kit.

const Court := preload("res://scripts/world/sanctuary/courtyard_art.gd")
const GoldenLook := preload("res://scripts/visual/golden_look.gd")
const Hero := preload("res://scripts/world/hero_set.gd")
const FOUNTAIN := Vector3(0.0, 0.0, 75.0)
const WATER := "puzzle.aqueduct.solved"
var _wet := []
var _ice: Node3D
const ROUND := Vector3(46.0, 0.0, -4.0)

var k
var rng := RandomNumberGenerator.new()

static func ready() -> bool:
	return Court.on() and ResourceLoader.exists(Court.DIR + "hc_fountain.glb")

func build(kit) -> void:
	k = kit
	rng.seed = 611
	if not ready():
		return
	_archive_court()
	_pilgrims_round()
	_meadow()
	var Land = load("res://scripts/world/region_landmarks.gd")
	if Land.on():
		var stood: Array[Vector3] = []
		for n in get_tree().get_nodes_in_group("interactables"):
			if n is Node3D:
				stood.append((n as Node3D).global_position)
		var blocked := func(x: float, z: float) -> bool:
			for q in stood:
				if Vector2(q.x - x, q.z - z).length() < 4.0:
					return true
			return absf(x) < 5.5 and z > -120.0 and z < 100.0
		Land.crags(self, func(x: float, z: float) -> float: return k.gy(x, z), [
			[Rect2(-30, -128, 60, 86), 260], [Rect2(-122, -30, 26, 40), 140], [Rect2(56, -34, 42, 40), 150],
			[Rect2(-104, -66, 40, 60), 120], [Rect2(-110, 6, 34, 60), 90], [Rect2(58, 8, 46, 80), 110]], "sanctuary", 71, blocked)

func _top(pts: Array) -> float:
	var y := -INF
	for p in pts:
		y = maxf(y, k.gy(p.x, p.y))
	return y

# ================================================================== Archive Court
func _archive_court() -> void:
	var bays := 6
	for side: float in [-1.0, 1.0]:
		var x := side * 9.0
		for i in range(bays):
			var z := 62.0 + i * 5.0
			var y := _top([Vector2(x, z - 2.5), Vector2(x, z + 2.5), Vector2(x, z)]) + 0.05
			var gone := (side > 0.0 and i == 1) or (side < 0.0 and i == 4)
			if not gone:
				Court.piece(self, "hc_colonnade", Vector3(x, y + 0.3, z), 90.0)
				k.collider(self, Vector3(1.2, 4.4, 1.9), Vector3(x, y + 2.2, z + 2.5))
				Court.piece(self, "hc_ivy_curtain", Vector3(x - side * 0.5, y + 7.3, z + 2.3), 90.0 * side, 1.15)
				var bloom := Court.piece(self, "hc_ivy_curtain", Vector3(x - side * 0.62, y + 6.9, z + 2.6), 90.0 * side, 1.0)
				_tint(bloom, "hc_bloom")
				if i % 2 == 0:
					_tint(Court.piece(self, "hc_ivy_tress", Vector3(x - side * 0.6, y + 5.2, z + 2.5), 90.0 * side, 1.0), "hc_bloom")
			else:
				for j in range(4):
					Court.piece(self, ["hc_frag_drum", "hc_frag_cap", "hc_frag_block", "hc_frag_arch"][j], k.seat(Vector3(x + rng.randf_range(-1.6, 1.6), 0.0, z + rng.randf_range(-2.0, 2.0)), -0.12), rng.randf() * 360.0, rng.randf_range(0.8, 1.15))
			k.box(self, Vector3(1.9, 2.4, 5.0), Vector3(x, y - 0.95, z), Court.mat("hc_plain"))
			var shrub := Vector3(x - side * 1.9, 0.0, z)
			Court.piece(self, "hc_shrub_0", k.seat(shrub, -0.05), rng.randf() * 360.0, rng.randf_range(0.8, 1.1))
	# Paving down the middle, parting round the fountain.
	var st := MultiMesh.new()
	st.transform_format = MultiMesh.TRANSFORM_3D
	var xf: Array[Transform3D] = []
	var z := 46.0
	while z < 97.0:
		var half := 2.1 if z < 58.0 or z > 90.0 else 6.4
		var x := -half
		while x < half:
			var w := rng.randf_range(0.9, 1.5)
			var c := Vector2(x + w * 0.5, z)
			x += w + 0.07
			var rr := Vector2(c.x - FOUNTAIN.x, c.y - FOUNTAIN.z).length()
			if rr < 4.6 or rng.randf() < 0.12 + 0.03 * absf(c.x):
				continue
			var h: float = k.gy(c.x, c.y)
			var n := Vector3(k.gy(c.x - 0.6, c.y) - k.gy(c.x + 0.6, c.y), 1.2, k.gy(c.x, c.y - 0.6) - k.gy(c.x, c.y + 0.6)).normalized()
			var b := Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, rng.randf_range(-0.05, 0.05))
			xf.append(Transform3D(b.scaled_local(Vector3(w, 0.16, 0.98)), Vector3(c.x, h - 0.02, c.y)))
		z += 1.06
	st.mesh = _slab_mesh()
	st.instance_count = xf.size()
	for i in range(xf.size()):
		st.set_instance_transform(i, xf[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = st
	mi.material_override = Court.mat("hc_paving")
	add_child(mi)
	_fountain()
	for s: float in [-1.0, 1.0]:
		Court.brazier(k, self, k.seat(Vector3(s * 3.6, 0.0, 57.5)), 1.0)
		Court.knight(k, self, k.seat(Vector3(s * 5.8, 0.0, 56.0)), 0.0, 0.5)

func _slab_mesh() -> ArrayMesh:
	# A unit flagstone with softened arrises and painted edge wear.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var ring := func(h: float, inset: float) -> Array:
		return [Vector3(-0.5 + inset, h, -0.5 + inset), Vector3(0.5 - inset, h, -0.5 + inset), Vector3(0.5 - inset, h, 0.5 - inset), Vector3(-0.5 + inset, h, 0.5 - inset)]
	var levels := [ring.call(-0.5, 0.0), ring.call(0.2, 0.0), ring.call(0.5, 0.05)]
	var cols := [Color(0.4, 0.0, 0.5), Color(0.75, 0.5, 0.2), Color(0.95, 0.25, 0.0)]
	for l in range(2):
		for i in range(4):
			var j := (i + 1) % 4
			var q := [levels[l][i], levels[l][j], levels[l + 1][j], levels[l + 1][i]]
			var c := [cols[l], cols[l], cols[l + 1], cols[l + 1]]
			for t in [0, 1, 2, 0, 2, 3]:
				st.set_color(c[t])
				st.add_vertex(q[t])
	for t in [0, 1, 2, 0, 2, 3]:
		st.set_color(cols[2])
		st.add_vertex(levels[2][t])
	st.generate_normals()
	return st.commit()

func _tint(n: Node3D, id: String) -> void:
	if n == null:
		return
	for c in n.find_children("*", "MeshInstance3D", true, false):
		(c as MeshInstance3D).material_override = Court.mat(id)

func _fountain() -> void:
	var y := _top([Vector2(0, 71), Vector2(0, 79), Vector2(-4, 75), Vector2(4, 75), Vector2(0, 75)])
	var c := Vector3(FOUNTAIN.x, y + 0.1, FOUNTAIN.z)
	Court.piece(self, "hc_fountain", c)
	k.cyl(self, 4.7, 5.0, 2.0, c + Vector3(0.0, -1.1, 0.0), Court.mat("hc_plain"), false, 40)
	for i in range(12):
		var a := TAU * i / 12.0
		k.collider(self, Vector3(0.8, 1.7, 2.3), c + Vector3(cos(a) * 3.9, 0.6, sin(a) * 3.9), Vector3(0.0, -rad_to_deg(a), 0.0))
	_wet = [Court.pool(self, c + Vector3(0, 1.12, 0), 3.55, "#7fe6dc", "#2a9aa6", 0.6),
		Court.pool(self, c + Vector3(0, 2.8, 0), 1.75, "#a8f0ea", "#4ab8c0", 0.4),
		Court.pool(self, c + Vector3(0, 4.3, 0), 1.0, "#a8f0ea", "#4ab8c0", 0.4)]
	for i in 3:
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/basin_water.gdshader")
		m.set_shader_parameter("land", [2.75, 1.65, 0.2][i])
		m.set_shader_parameter("falls", [9.0, 7.0, 1.0][i])
		(_wet[i] as MeshInstance3D).material_override = m
	_frozen(c)
	for tier in [[4.36, 1.14, 2.8, 1.65, 7, 0.34], [2.9, 2.0, 1.12, 2.75, 9, 0.5]]:
		for i in range(int(tier[4])):
			var a := TAU * i / float(tier[4])
			var d := Vector3(cos(a), 0.0, sin(a))
			var path := PackedVector3Array()
			for j in range(9):
				var t := j / 8.0
				path.append(c + d * lerpf(tier[1], tier[3], sqrt(t)) + Vector3.UP * lerpf(tier[0], tier[2], t * t))
			_wet.append(Court.fall(self, path, tier[5]))
	_run(GameState.has_flag(WATER))
	GameState.flag_changed.connect(func(id: String, v: Variant) -> void:
		if id == WATER: _run(v == true))

## The aqueduct feeds it. Until the wheel turns there is only last winter's ice in it, and icicles where the water fell.
func _frozen(c: Vector3) -> void:
	_ice = Node3D.new()
	add_child(_ice)
	for t in [[1.02, 3.55], [2.74, 1.75], [4.24, 1.0]]:
		k.cyl(_ice, t[1], t[1], 0.06, c + Vector3(0, t[0], 0), k.m("ice"), false, 32)
	var r := RandomNumberGenerator.new()
	r.seed = 41
	for t in [[4.24, 1.16, 26], [2.74, 2.02, 40]]:
		for i in int(t[2]):
			var a := TAU * i / float(t[2]) + r.randf_range(-0.06, 0.06)
			var l := r.randf_range(0.18, 0.85)
			k.cyl(_ice, r.randf_range(0.03, 0.06), 0.004, l, c + Vector3(cos(a) * t[1], t[0] - l * 0.5, sin(a) * t[1]), k.m("ice"), false, 6)

func _run(on: bool) -> void:
	for w in _wet:
		if is_instance_valid(w):
			(w as Node3D).visible = on
	if _ice != null:
		_ice.visible = not on

## The water coming down tier by tier, for the scene (0 = still ice, 1 = running).
func pour(k_: float) -> void:
	var n := _wet.size()
	for i in n:
		var at: float = [0.62, 0.3, 0.0][i] if i < 3 else 0.12 if i < 10 else 0.42
		(_wet[i] as Node3D).visible = k_ > at
	_ice.visible = k_ < 0.62

# ================================================================== the Pilgrims' Round
## A stepped round where the pilgrim roads met: seen through the broken gate from the courtyard side.
func _pilgrims_round() -> void:
	var y := _top([Vector2(ROUND.x, ROUND.z), Vector2(ROUND.x - 5, ROUND.z), Vector2(ROUND.x + 5, ROUND.z), Vector2(ROUND.x, ROUND.z - 5), Vector2(ROUND.x, ROUND.z + 5)])
	var c := Vector3(ROUND.x, y, ROUND.z)
	if Hero.on():
		Hero.pilgrims_round(k, self, c)
	else:
		_round_plain(c)
	var t := 0
	for s in ([[Vector2(37.5, 9.5), 1, "hc_leaf_dun"], [Vector2(58.5, 7.5), 0, "hc_leaf_gold"], [Vector2(57.5, -15.5), 2, "hc_leaf_pale"]] if Hero.on() else [[Vector2(41.0, 6.5), 1, "hc_leaf_gold"], [Vector2(53.5, 5.5), 0, "hc_leaf_gold"], [Vector2(40.5, -14.5), 2, "hc_leaf"]]):
		var p: Vector2 = s[0]
		var tr := Court.piece(self, "hc_redtree_%d" % s[1], k.seat(Vector3(p.x, 0.0, p.y), -0.1), rng.randf() * 360.0, 1.05)
		_leaves(tr, s[2])
		k.collider(self, Vector3(0.9, 4.0, 0.9), k.seat(Vector3(p.x, 0.0, p.y), 2.0))
		t += 1

func _round_plain(c: Vector3) -> void:
	for i in range(3):
		k.cyl(self, 6.4 - i * 1.3, 6.5 - i * 1.3, 1.4, c + Vector3(0.0, -0.62 + i * 0.16, 0.0), Court.mat("hc_plain" if i % 2 == 0 else "hc_plain_dark"), false, 36)
	# One smooth ramp under the steps, so Kael walks up from any side.
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var hull := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for i in range(24):
		var a := TAU * i / 24.0
		pts.append(Vector3(cos(a) * 3.6, 0.4, sin(a) * 3.6))
		pts.append(Vector3(cos(a) * 8.4, -1.0, sin(a) * 8.4))
	hull.points = pts
	cs.shape = hull
	body.add_child(cs)
	body.position = c
	add_child(body)
	Court.piece(self, "hc_armillary", c + Vector3(0.0, 3.6, 0.0), 0.0, 0.85)
	k.collider(self, Vector3(1.6, 4.0, 1.6), c + Vector3(0.0, 2.0, 0.0))
	for i in range(7):
		var a := TAU * (i + 0.5) / 7.0
		var p: Vector3 = k.seat(c + Vector3(cos(a) * 8.2, 0.0, sin(a) * 8.2), -0.1)
		if absf(sin(a)) < 0.45:
			continue
		Court.piece(self, "hc_pier", p, rng.randf() * 90.0, 0.9)
		k.collider(self, Vector3(1.5, 4.0, 1.5), p + Vector3(0.0, 2.0, 0.0))
		Court.piece(self, "hc_ivy_tress", p + Vector3(0.0, 4.0, 0.0), rad_to_deg(-a) + 90.0, 1.0)

func _leaves(n: Node3D, id: String) -> void:
	if n == null:
		return
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var sm := mi.mesh.surface_get_material(i)
			if sm != null and sm.resource_name == "hc_leaf":
				mi.set_surface_override_material(i, Court.mat(id))

# ================================================================== trees and meadow
## Trunk and limbs of each tree model as capsules [from x,y,z, to x,y,z, radius], fitted to the mesh. Only
## the camera sees them (physics layer 4), so it never ends up inside a tree; Kael and foes keep the old trunks.
const LIMBS := {"0": [[-0.92, 1.7, 0.64, 0.56, 2.28, 0.0, 0.35], [-0.53, 3.61, 1.59, 1.06, 4.67, 1.93, 0.26], [-1.96, 3.73, 0.11, -2.65, 3.81, 1.59, 0.5], [-1.6, 3.48, 0.46, -0.5, 2.8, 0.96, 0.54], [-0.71, 4.4, 2.98, 0.18, 4.51, 2.08, 0.3], [0.83, 2.52, -0.33, 2.33, 3.41, -0.77, 0.43], [-2.06, 4.62, 1.26, -0.93, 4.36, 0.99, 0.39], [-1.95, 4.55, -0.57, -0.13, 4.6, -0.34, 0.43], [-0.35, 0.84, 0.63, 0.24, 0.6, -0.53, 0.5]], "1": [[-0.53, 0.74, -0.31, 0.52, 0.65, 0.4, 0.47], [0.95, 2.28, 0.42, 2.24, 3.19, 0.6, 0.41], [-0.68, 4.84, -0.4, -0.39, 3.96, 0.33, 0.29], [-0.15, 3.38, 0.88, -0.11, 4.04, 1.41, 0.13], [-0.39, 2.86, 0.54, 0.27, 3.48, 0.02, 0.39], [-1.02, 2.99, -1.74, 0.33, 2.51, -1.38, 0.39], [-1.11, 4.73, 0.4, -0.94, 3.39, 0.53, 0.16], [-0.48, 1.88, -0.7, 0.57, 1.94, 0.3, 0.41], [1.0, 4.0, 0.75, 0.88, 4.07, -0.72, 0.31]], "2": [[0.42, 3.35, 0.18, 1.18, 2.53, 1.12, 0.43], [1.07, 3.07, 1.85, 2.6, 4.19, 1.76, 0.33], [0.56, 3.79, 3.46, 3.03, 4.54, 1.94, 0.42], [0.4, 0.86, -0.46, -0.31, 0.61, 0.51, 0.56], [-2.15, 3.56, -0.76, -0.79, 2.76, -0.13, 0.22], [-0.46, 2.71, 0.03, 0.83, 1.54, 0.16, 0.44], [0.71, 4.71, -1.22, 0.35, 4.22, 0.78, 0.54], [-3.19, 4.3, 0.55, -2.26, 3.44, -0.23, 0.12], [-2.83, 4.04, -1.07, -1.39, 3.87, -1.84, 0.55]]}
## Where fights happen under trees: centre x, z, radius.
const FIGHT_GROUNDS := [[-48.0, -2.0, 34.0], [-80.0, -16.0, 24.0], [4.0, -90.0, 28.0], [-14.0, -62.0, 26.0], [78.0, -12.0, 28.0]]

static func _limbs_for_camera(parent: Node, variant: String, list: Array) -> void:
	if not LIMBS.has(variant):
		return
	for t: Transform3D in list:
		if not FIGHT_GROUNDS.any(func(f): return Vector2(t.origin.x - f[0], t.origin.z - f[1]).length() < f[2]):
			continue
		var body := StaticBody3D.new()
		body.collision_layer = 8
		body.collision_mask = 0
		parent.add_child(body)
		for c in LIMBS[variant]:
			var p := t * Vector3(c[0], c[1], c[2])
			var q := t * Vector3(c[3], c[4], c[5])
			var sh := CapsuleShape3D.new()
			sh.radius = float(c[6]) * t.basis.get_scale().x
			sh.height = p.distance_to(q) + sh.radius * 2.0
			var cs := CollisionShape3D.new()
			cs.shape = sh
			var up := (q - p).normalized()
			var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
			cs.transform = Transform3D(Basis(side, up, side.cross(up)), (p + q) * 0.5)
			body.add_child(cs)

const NEAR_LEAVES := 45.0      # metres to the middle of a 28 m square of trees
## Tree-for-tree stand-ins for the old firs below the snow line ("variant|leaf material" -> transforms).
static func valley_trees(parent: Node, groups: Dictionary) -> void:
	var total := 0
	for key: String in groups:
		var src := (load(Court.DIR + "hc_redtree_%s.glb" % key.get_slice("|", 0)) as PackedScene).instantiate()
		var chunks := {}
		for t: Transform3D in groups[key]:
			var ck := Vector2i(floori(t.origin.x / 28.0), floori(t.origin.z / 28.0))
			if not chunks.has(ck):
				chunks[ck] = []
			chunks[ck].append(t)
			total += 1
		for n in src.find_children("*", "MeshInstance3D", true, false):
			var m := n as MeshInstance3D
			var leafy := false
			var mesh: Mesh = m.mesh.duplicate()
			for i in mesh.get_surface_count():
				var id := String(mesh.surface_get_material(i).resource_name)
				if id == "hc_leaf":
					leafy = true
					id = key.get_slice("|", 1)
				mesh.surface_set_material(i, Court.mat(id))
			var far: Mesh = null
			var fp: String = Court.DIR + "hc_redtree_%s_far.res" % key.get_slice("|", 0)
			if leafy and mesh.get_surface_count() == 1 and ResourceLoader.exists(fp) and not OS.get_cmdline_user_args().has("--old-leaves"):
				far = (load(fp) as Mesh).duplicate()
				far.surface_set_material(0, mesh.surface_get_material(0))
			for ck in chunks:
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = mesh
				mm.instance_count = chunks[ck].size()
				for i in range(mm.instance_count):
					mm.set_instance_transform(i, (chunks[ck][i] as Transform3D) * m.transform)
				var mi := MultiMeshInstance3D.new()
				mi.multimesh = mm
				mi.visibility_range_end = 170.0
				mi.visibility_range_end_margin = 12.0
				if far != null:      # every leaf near by; beyond that one in four, grown to fill the same crown
					var fm := MultiMesh.new()
					fm.transform_format = MultiMesh.TRANSFORM_3D
					fm.mesh = far
					fm.instance_count = mm.instance_count
					for i in range(mm.instance_count):
						fm.set_instance_transform(i, (chunks[ck][i] as Transform3D) * m.transform)
					var fi := MultiMeshInstance3D.new()
					fi.multimesh = fm
					fi.visibility_range_begin = NEAR_LEAVES
					fi.visibility_range_begin_margin = 0.0
					fi.visibility_range_end = 170.0
					fi.visibility_range_end_margin = 12.0
					fi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
					parent.add_child(fi)
					mi.visibility_range_end = NEAR_LEAVES
					mi.visibility_range_end_margin = 0.0
				if leafy:
					mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
				parent.add_child(mi)
		src.free()
		_limbs_for_camera(parent, key.get_slice("|", 0), groups[key])
	print("VALLEY_TREES ", total)

## Grass and flowers over the valley beyond the courtyard (its own meadow covers |x| < 36, z < 34).
func _meadow() -> void:
	var art := Court.new()
	art.rng.seed = 97
	var meshes := [art._tuft_mesh(11, 0.36, 0.24), art._tuft_mesh(9, 0.27, 0.3)]
	var bloom := [art._flower_mesh()]
	art.free()
	var nz := FastNoiseLite.new()
	nz.seed = 12
	nz.frequency = 0.05
	preload("res://scripts/world/wild.gd").sanctuary(k, self, Rect2(-106, -56, 210, 154), 9000, func(x: float, z: float) -> float:
		if absf(x) < 36.0 and z < 34.0 or absf(x) < 4.2 and z > 34.0 or Vector2(x - ROUND.x, z - ROUND.z).length() < 10.0 or Vector2(x, z - FOUNTAIN.z).length() < 6.5:
			return NAN
		var y: float = k.gy(x, z)
		return NAN if y > 14.0 or y < -5.0 or absf(k.gy(x + 1.0, z) - y) + absf(k.gy(x, z + 1.0) - y) > 0.9 or nz.get_noise_2d(x, z) < -0.1 else y, 62)
	var buckets := {}
	for i in range(30000):
		var x := rng.randf_range(-106.0, 104.0)
		var z := rng.randf_range(-56.0, 98.0)
		if absf(x) < 36.0 and z < 34.0:
			continue
		var d := nz.get_noise_2d(x, z)
		if d < -0.2 or absf(x) < 2.4 and z > 34.0 or Vector2(x - ROUND.x, z - ROUND.z).length() < 8.6 or Vector2(x, z - FOUNTAIN.z).length() < 5.2:
			continue
		var y: float = k.gy(x, z)
		if y > 14.0 or y < -5.0 or absf(k.gy(x + 1.0, z) - y) + absf(k.gy(x, z + 1.0) - y) > 1.0:
			continue
		var kind := 0
		if d > 0.12 and rng.randf() < 0.22:
			kind = 1 + rng.randi() % 3
		var key := Vector4i(kind, rng.randi() % 2 if kind == 0 else 0, floori(x / 16.0), floori(z / 16.0))
		if not buckets.has(key):
			buckets[key] = []
		var s := rng.randf_range(0.8, 1.5)
		buckets[key].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s), Vector3(x, y - 0.03, z)))
	for key: Vector4i in buckets:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = meshes[key.y] if key.x == 0 else bloom[0]
		mm.instance_count = buckets[key].size()
		for i in range(mm.instance_count):
			mm.set_instance_transform(i, buckets[key][i])
		mm.visible_instance_count = int(mm.instance_count * GoldenLook.density())
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.material_override = Court.mat(["grass", "petal_white", "petal_gold", "petal_blue"][key.x])
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mi.visibility_range_end = 50.0
		mi.visibility_range_end_margin = 6.0
		mi.add_to_group("density_scaled")
		add_child(mi)
