extends Node3D
## Vareth as a civilisation that grew with its forest (2026-12). Colossal trees carry Hearthward's
## homes and walkways; the Forgotten Grove keeps the drowned city's great arches, terraces and pool;
## the aqueduct is one engineered work; the old road runs through living trees.
## Kit: tools/blender/build_vareth_civilisation.py. Built after every other location, so quests,
## puzzles and interactions stand exactly where they did.

const Art := preload("res://scripts/world/vareth/vareth_art.gd")
const Court := preload("res://scripts/world/sanctuary/courtyard_art.gd")

var r
var k
var g
var v
var rng := RandomNumberGenerator.new()

# ---- the Grove's axis: from the shrine toward the great arches
const GC := Vector3(-415.0, 4.9, -120.0)
const INTO := Vector3(-0.6, 0.0, -0.8)
const RIGHT := Vector3(0.8, 0.0, -0.6)

static func ready_kit() -> bool:
	return Art.has("vk_colossus")

func shape_terrain(t) -> void:
	if not ready_kit():
		return
	for lat in [-20.0, -14.0, -7.0, 0.0, 7.0, 14.0, 20.0]:
		for d in [17.0, 23.0, 28.0]:
			var p: Vector3 = GC + INTO * d + RIGHT * lat
			t.flatten(Vector2(p.x, p.z), 5.5, 4.9, 4.0)
	# Level ground over the hollow stump, so its hidden chamber stays hidden.
	t.flatten(Vector2(-435.0, -109.0), 6.5, 6.0, 4.0)
	# The cliff the falls come over.
	for lat in [-7.0, 0.0, 7.0]:
		var p: Vector3 = GC + INTO * 41.0 + RIGHT * lat
		t.flatten(Vector2(p.x, p.z), 5.0, 21.5, 5.0)

func build() -> void:
	if not ready_kit():
		return
	rng.seed = 7117
	# Old roads keep an open sky: no low boughs across the way.
	for road in v.terrain.ROADS:
		for i in range(road.size() - 1):
			var n := ceili((road[i] as Vector2).distance_to(road[i + 1]) / 8.0)
			for j in range(n):
				v.clear((road[i] as Vector2).lerp(road[i + 1], float(j) / n), 8.0)
	_hearthward()
	_grove()
	_aqueduct()
	_toll_wall()
	_living_road()
	for q in [Vector3(-404, 30, 12), Vector3(-414, 30, 11), Vector3(-386, 27, 9)]:
		v.clear(Vector2(q.x, q.y), q.z)
	_civic_arch()
	_sanctum()
	_wild_colossi()
	_dress_walls()

# ================================================================== helpers
func _gy(x: float, z: float) -> float:
	return v.terrain.height_at(x, z)

static func _yaw(dir: Vector3) -> float:   # local -Z looks along dir
	return rad_to_deg(atan2(-dir.x, -dir.z))

static func _dir(deg: float) -> Vector3:
	return Vector3(cos(deg_to_rad(deg)), 0.0, sin(deg_to_rad(deg)))

func _tint(n: Node3D, id: String) -> void:
	if n == null or n.has_meta("cut"):
		return
	for m in n.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_override = Art.mat(id)

func _pillar_body(p: Vector3, radius: float, h: float) -> void:
	var body := StaticBody3D.new()
	body.position = p + Vector3(0.0, h * 0.5, 0.0)
	var cs := CollisionShape3D.new()
	var cy := CylinderShape3D.new()
	cy.radius = radius
	cy.height = h
	cs.shape = cy
	body.add_child(cs)
	add_child(body)

func _ivy(p: Vector3, yaw: float, s: float = 1.3, kind: String = "hc_ivy_curtain") -> void:
	Art.piece(self, kind, p, yaw, s, 95.0)

func _rock(x: float, z: float, s: float, sink: float = 0.2) -> void:
	Art.piece(self, "hc_rock_%d" % (rng.randi() % 4), Vector3(x, _gy(x, z) - sink, z), rng.randf() * 360.0, s, 130.0)

## Sunbeams: leaning sheets in the sun's direction, falling on c from the canopy.
func _beams(c: Vector3, n: int, spread: float, h: float = 24.0, strength: float = 0.15) -> void:
	for i in range(n):
		var mi := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(rng.randf_range(2.2, 5.0), h)
		mi.mesh = q
		var m := ShaderMaterial.new()
		m.shader = load("res://assets/shaders/vareth_shaft.gdshader")
		m.set_shader_parameter("strength", 1.7 * strength * rng.randf_range(0.6, 1.2))
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mi.position = c + Vector3(rng.randf_range(-spread, spread), h * 0.38, rng.randf_range(-spread, spread))
		mi.rotation_degrees = Vector3(0.0, rng.randf_range(-70.0, 70.0), rng.randf_range(20.0, 28.0))
		mi.visibility_range_end = 100.0
		add_child(mi)

## A colossal tree standing on the ground, with its trunk collider.
func _tree(kind: String, x: float, z: float, s: float, yaw: float, trunk: float) -> Node3D:
	v.clear(Vector2(x, z), trunk * s * 2.0)
	var y := _gy(x, z)
	for a in range(4):      # sit on the lowest ground under the roots
		y = minf(y, _gy(x + cos(a * 1.57) * trunk, z + sin(a * 1.57) * trunk) + 0.4)
	var n := Art.piece(self, kind, Vector3(x, y - 0.1, z), yaw, s)
	_pillar_body(Vector3(x, y - 1.0, z), trunk * s * 1.08, 20.0)
	return n

# ================================================================== Hearthward
const T0 := Vector2(-322.8, 13.2)
const RING_YAW := -56.0          # rail gaps toward the south platform, the plaza stair and back
const L1 := 5.0

func _hearthward() -> void:
	var gy := _gy(T0.x, T0.y)
	var c := Vector3(T0.x, gy, T0.y)
	_tree("vk_colossus", T0.x, T0.y, 1.0, 0.0, 4.3)
	# First walkway: walkable, reached by the plaza stair, linked to the south platform.
	Art.piece(self, "vk_ring_deck", c + Vector3(0, L1, 0), RING_YAW)
	_ring_body(c + Vector3(0, L1, 0))
	var sd := _dir(236.0)
	var head := c + sd * 6.95 + Vector3(0, L1, 0)
	Art.piece(self, "vk_stair", head, _yaw(-sd))
	var foot := head + sd * 7.0
	var drop := _gy(foot.x, foot.z) - (gy + L1)
	_ramp(head + sd * 0.35 + Vector3(0, 0.05, 0), head + sd * 7.4 + Vector3(0, drop - 0.05, 0), 1.9)
	var to := Vector3(-309.0, _gy(-309.0, 34.0) + 4.0, 34.0)
	var d := to - c
	d.y = 0.0
	d = d.normalized()
	v.walk_span(self, c + d * 6.8 + Vector3(0, L1, 0), to - d * 3.2, 1.7)
	v.cache(self, c + _dir(146.0) * 6.0 + Vector3(0, L1, 0), _yaw(_dir(146.0)), "v_hearth_ring", {"material.root_resin": 1}, 15, "a lamp-lighter's basket")
	# The homes hang on the trunk above, clear of the beacon tower on the north-east side.
	Art.piece(self, "vk_ring_deck", c + Vector3(0, 10.6, 0), -20.0, 0.94)
	_homes(c, [["vk_home_long", 8.0, 10.6, 7.3], ["vk_home_small", 62.0, 10.2, 6.6], ["vk_home_tall", 128.0, 10.6, 6.9], ["vk_home_long", 196.0, 10.6, 7.3], ["vk_home_small", 262.0, 10.2, 6.6],
		["vk_home_tall", 28.0, 17.6, 6.0], ["vk_home_small", 100.0, 17.2, 5.7], ["vk_home_long", 172.0, 17.6, 6.3], ["vk_home_small", 240.0, 17.6, 5.7]])
	Art.piece(self, "vk_ring_deck", c + Vector3(0, 17.6, 0), 10.0, 0.8)
	# Hanging lanterns and leaf-beards under the walkways.
	for i in range(14):
		var a := i * 25.7 + 10.0
		var lp := c + _dir(a) * (6.6 if i % 2 else 5.2) + Vector3(0, (L1 if i % 2 else 10.6) - 0.35, 0)
		_ivy(lp, a, rng.randf_range(0.6, 1.0), "hc_ivy_tress")
	for e in [[290.0, 7.9, 6.4], [20.0, 13.6, 10.0], [200.0, 13.6, 10.0], [110.0, 3.8, 6.0]]:
		k.light(self, c + _dir(e[0]) * float(e[2]) + Vector3(0, e[1], 0), Color("#ffac58"), 1.5, 11.0)
	# The neighbours: three lesser giants with their own homes, roped to the great tree.
	var near := [
		[Vector2(-292.0, 33.0), 200.0, [["vk_home_tall", 205.0, 9.4, 5.9], ["vk_home_small", 285.0, 9.0, 5.7], ["vk_home_small", 130.0, 14.8, 5.1]]],
		[Vector2(-353.0, -11.0), 60.0, [["vk_home_long", 40.0, 9.6, 6.2], ["vk_home_tall", -35.0, 9.6, 5.9], ["vk_home_small", 90.0, 15.2, 5.1]]],
		[Vector2(-331.0, -41.0), 150.0, [["vk_home_long", 75.0, 9.4, 6.2], ["vk_home_small", 0.0, 9.0, 5.7], ["vk_home_tall", 60.0, 15.4, 5.2]]],
	]
	for e in near:
		var t: Vector2 = e[0]
		_tree("vk_colossus_b", t.x, t.y, 1.0, e[1], 3.5)
		var b := Vector3(t.x, _gy(t.x, t.y), t.y)
		Art.piece(self, "vk_ring_deck", b + Vector3(0, 9.4, 0), float(e[1]), 0.8)
		_homes(b, e[2])
		var w := b - c
		w.y = 0.0
		var u := w.normalized()
		v.span_piece(self, "vr_rope_bridge", c + u * 6.6 + Vector3(0, 10.7, 0), b - u * 5.4 + Vector3(0, 9.5, 0), 10.0)
		k.light(self, b - u * 7.0 + Vector3(0, 11.0, 0), Color("#ffac58"), 1.2, 11.0)
	_beams(c + Vector3(9.0, 0.0, -10.0), 6, 11.0)

func _homes(c: Vector3, list: Array) -> void:
	for h in list:
		var u := _dir(float(h[1]))
		var n := Art.piece(self, h[0], c + u * float(h[3]) + Vector3(0, h[2], 0), _yaw(u), 0.92)
		_soft_far(n)

func _soft_far(n: Node3D) -> void:   # high homes need no shadow detail in the global light volume
	if n != null:
		for m in n.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).gi_mode = GeometryInstance3D.GI_MODE_DISABLED

func _ring_body(c: Vector3) -> void:
	var body := StaticBody3D.new()
	body.position = c
	add_child(body)
	for i in range(24):
		var a := i * 15.0
		var u := _dir(a)
		var gap := false
		for q in [56.0, 236.0]:
			gap = gap or absf(angle_difference(deg_to_rad(a), deg_to_rad(q))) < deg_to_rad(17.0)
		for s in [[Vector3(1.86, 0.2, 3.4), 5.35, -0.1], [Vector3(1.8, 1.2, 0.14), 6.9, 0.6]]:
			if gap and float(s[1]) > 6.0:
				continue
			var cs := CollisionShape3D.new()
			var b := BoxShape3D.new()
			b.size = s[0]
			cs.shape = b
			cs.position = u * float(s[1]) + Vector3(0, s[2], 0)
			cs.rotation_degrees.y = _yaw(u)
			body.add_child(cs)

func _ramp(top: Vector3, foot: Vector3, width: float) -> void:
	var d := foot - top
	var flat := Vector3(d.x, 0, d.z).normalized()
	var across := flat.cross(Vector3.UP) * width * 0.5
	var body := StaticBody3D.new()
	add_child(body)
	var strips := [[-1.0, 1.0, 0.0], [-1.12, -1.0, 1.0], [1.0, 1.12, 1.0]]
	for s in strips:
		var pts := PackedVector3Array()
		for w: float in [s[0], s[1]]:
			for e: Vector3 in [top, foot]:
				pts.append(e + across * w + Vector3(0, float(s[2]), 0))
				pts.append(e + across * w - Vector3(0, 0.35, 0))
		var cs := CollisionShape3D.new()
		var hull := ConvexPolygonShape3D.new()
		hull.points = pts
		cs.shape = hull
		body.add_child(cs)

# ================================================================== the Forgotten Grove
func _at(d: float, lat: float, y: float = 0.0) -> Vector3:
	return GC + INTO * d + RIGHT * lat + Vector3(0, y, 0)

func _grove() -> void:
	var face := _yaw(-INTO)
	for lat in [-18.0, 0.0, 18.0]:
		var q := _at(26.0, lat)
		v.clear(Vector2(q.x, q.z), 13.0)
	# Terraces: five bays, stairs up to the outer two, water over the middle one.
	for i in range(5):
		var lat := (i - 2) * 8.0
		Art.piece(self, "vk_terrace" if i in [1, 3] else "vk_terrace_open", _at(25.5, lat, -0.15), face)
		k.collider(self, Vector3(8.0, 4.4, 4.9), _at(25.6, lat, 2.1), Vector3(0, face, 0))
		if i in [1, 3]:
			k.collider(self, Vector3(8.0, 1.2, 0.4), _at(23.2, lat, 4.9), Vector3(0, face, 0))
			for j in range(3):
				_ivy(_at(22.75, lat - 2.7 + j * 2.7, 4.2 + rng.randf() * 0.3), face, rng.randf_range(1.0, 1.5))
	for lat: float in [-16.0, 16.0]:
		Art.piece(self, "vk_grand_steps", _at(23.1, lat, -0.15), face)
		_ramp(_at(23.0, lat, 4.36), _at(15.4, lat, 0.0), 5.8)
	# The great arches of the drowned city stand along the back of the terrace.
	for i in range(5):
		var lat := (i - 2) * 9.0
		var broken := i in [0, 3]
		Art.piece(self, "vk_great_arch_broken" if broken else "vk_great_arch", _at(29.0, lat, 3.9), face)
		for s: float in [-4.5, 4.5]:
			k.collider(self, Vector3(3.0, 9.0, 3.0), _at(29.0, lat + s, 8.4), Vector3(0, face, 0))
		if i in [1, 3, 4]:
			Court.piece(self, "hc_plinth", _at(28.3, lat, 4.35), face, 0.5)
			_tint(Art.piece(self, "hc_statue", _at(28.3, lat, 5.4), face, 0.72), "vk_stone")
			k.camera_blocker(self, Vector3(3.6, 6.0, 3.6), _at(28.3, lat, 7.4))
		for j in range(4):
			_ivy(_at(27.3, lat - 3.6 + j * 2.4, (13.0 if broken else 17.0) + rng.randf_range(-0.6, 0.6)), face, rng.randf_range(1.6, 2.6), "hc_ivy_curtain" if j % 2 else "hc_ivy_tress")
	k.collider(self, Vector3(46.0, 9.0, 0.6), _at(30.4, 0.0, 8.4), Vector3(0, face, 0))
	# The falls: over the cliff, through the middle arch, across the terrace, into the pool.
	var hi := PackedVector3Array()
	for i in range(15):
		var t := i / 14.0
		var d := lerpf(39.0, 30.5, t)
		hi.append(_at(d, 0.0, lerpf(17.6, 4.7, smoothstep(0.25, 1.0, t))))
	Court.fall(self, hi, 4.6)
	v.water_plane(self, _at(26.8, 0.0, 4.55), Vector2(5.4, 7.6), Vector2(0.0, -1.0), 1.4, face)
	for s: float in [-3.1, 3.1]:
		k.box(self, Vector3(0.7, 0.7, 4.8), _at(25.4, s, 4.65), v.m("civic"), true, Vector3(0, face, 0))
	var lo := PackedVector3Array()
	for i in range(9):
		var t := i / 8.0
		lo.append(_at(lerpf(23.4, 21.6, t), 0.0, lerpf(4.62, 0.12, t * t)))
	Court.fall(self, lo, 4.8)
	Court.pool(self, _at(15.2, 0.0, 0.14), 7.4, "#3fb09a", "#0f4a4c", 0.8)
	k.mist_sheet(self, _at(20.6, 0.0, 0.9), Vector2(7.0, 4.0), 0.2, Color("#e4f4ea"))
	for i in range(20):
		var a := TAU * i / 20.0
		var q := _at(15.2 + cos(a) * 7.4, sin(a) * 7.4)
		if cos(a) < 0.72:
			_rock(q.x, q.z, rng.randf_range(0.35, 1.0) * (1.4 if i % 5 == 0 else 1.0))
	# Pale roots reclaim the masonry from the forest behind.
	for e in [["vk_root_drape", 25.8, 9.5, -0.3, 0.0, 1.25], ["vk_root_drape", 31.4, -12.0, 4.0, 0.0, 1.5], ["vk_root_drape", 31.2, 23.0, 4.0, 0.0, 1.55]]:
		_tint(Art.piece(self, e[0], _at(e[1], e[2], e[3]), face + float(e[4]), e[5]), "vk_root_pale")
	for e in [[26.0, -20.5, 1.9], [26.0, 21.5, 2.1], [32.0, -24.0, 2.8], [33.0, 24.0, 3.0], [36.0, -8.0, 2.6], [36.0, 8.5, 2.8], [31.5, -5.0, 1.5], [31.5, 5.0, 1.6]]:
		var q := _at(e[0], e[1])
		_rock(q.x, q.z, e[2], 0.6)
	# A ruined hall wall holds back the western slope.
	for e in [["vk_great_arch_broken", 12.0], ["vk_great_arch", 21.0]]:
		Art.piece(self, e[0], _at(e[1], -23.0, -0.4), _yaw(RIGHT))
		k.collider(self, Vector3(9.0, 9.0, 2.6), _at(e[1], -23.4, 4.0), Vector3(0, _yaw(RIGHT), 0))
		for j in range(5):
			_ivy(_at(float(e[1]) - 3.8 + j * 1.9, -21.4, 12.4 + rng.randf_range(-1.5, 1.0)), _yaw(RIGHT), rng.randf_range(1.6, 2.6), "hc_ivy_curtain" if j % 2 else "hc_ivy_tress")
	# Broken crags and ferny ledges in place of the bare western slope.
	for i in range(26):
		var d := lerpf(-10.0, 30.0, (i % 13) / 12.0) + rng.randf_range(-1.5, 1.5)
		var q := _at(d, -21.5 - (i / 13) * 5.0 + rng.randf_range(-1.5, 1.5))
		if not v._on_road(q.x, q.z, 4.0) and Vector2(q.x + 435.0, q.z + 109.0).length() > 5.0:
			_rock(q.x, q.z, rng.randf_range(1.3, 2.4), 1.5)
	# Towers of the old city stand in the mist beyond.
	for e in [[56.0, -21.0, 1.0, 20.0], [70.0, 5.0, 1.15, 70.0], [52.0, 27.0, 0.85, 130.0]]:
		var q := _at(e[0], e[1])
		Art.piece(self, "vk_spire", Vector3(q.x, _gy(q.x, q.z) - 4.0, q.z), e[3], e[2])
		v.clear(Vector2(q.x, q.z), 6.0)
	v.cache(self, _at(25.6, -17.0, 4.42), face, "v_grove_terrace", {"material.root_resin": 1}, 25, "a warden's reliquary, long opened by roots")
	k.light(self, _at(20.0, 0.0, 6.5), Color("#cdeedd"), 1.3, 18.0)
	# Three gnarled gold trees lean over the water.
	for e in [[15.0, -13.5, 1.1, 0], [26.5, 8.5, 0.6, 1]]:
		var q := _at(e[0], e[1])
		var t := Art.piece(self, "hc_redtree_%d" % int(e[3]), Vector3(q.x, (_gy(q.x, q.z) if float(e[0]) < 20.0 else 9.2) - 0.1, q.z), rng.randf() * 360.0, e[2])
		if t != null:
			for m in t.find_children("Leaves*", "MeshInstance3D", true, false):
				(m as MeshInstance3D).material_override = Art.mat("vk_leaf_gold" if int(e[3]) == 1 else "vk_leaf")
	_beams(_at(13.0, 4.0), 7, 11.0, 26.0, 0.17)

# ================================================================== the Overgrown Aqueduct
func _aqueduct() -> void:
	var A = null
	for loc in r.locations:
		if String(loc.get_script().resource_path).ends_with("aqueduct.gd"):
			A = loc
	if A == null:
		return
	# The new bay replaces the look of the old pieces; their colliders stay, so the walk along the
	# channel, the ladder and the puzzle are untouched.
	for n in A.get_children():
		var f := String((n as Node).scene_file_path).get_file().get_basename()
		if f == "pier_footing" and _gy(A.AX, (n as Node3D).position.z) < 1.0:
			continue   # the river piers keep their footings under water
		if f == "aqueduct_bay" or (f.begins_with("vr_aq_") and f != "vr_aq_wreck") or f == "pier_footing":
			for m in n.find_children("*", "MeshInstance3D", true, false):
				(m as MeshInstance3D).visible = false
	for i in range(A.BAYS):
		var z: float = A._bay_z(i)
		if i != A.BROKEN:
			Art.piece(self, "vk_aqueduct", Vector3(A.AX, A.DECK_BASE, z), 90.0)
		for s: float in [-6.0, 6.0]:
			var gy := _gy(A.AX, z + s)
			if i == 0 or s > 0.0:
				k.collider(self, Vector3(5.8, 6.0, 2.8), Vector3(A.AX, gy + 2.6, z + s))
		if i == A.BROKEN:
			continue
		var side := 1.0 if i % 2 else -1.0
		for j in range(5):
			_ivy(Vector3(A.AX + 2.35 * (1.0 if j % 2 else -1.0), A.DECK_BASE + (17.4 if j < 3 else 14.2), z - 5.0 + j * 2.4), 90.0 if j % 2 == 0 else -90.0, rng.randf_range(1.5, 2.6), "hc_ivy_curtain" if j % 3 else "hc_ivy_tress")
		if i in [1, 3, 7, 9]:
			_tint(Art.piece(self, "vk_root_drape", Vector3(A.AX + side * 2.9, _gy(A.AX + side * 3.6, z - 5.6) - 0.4, z - 5.6), -90.0 * side, 1.35), "vk_root_pale" if i != 3 else "vk_root")
	# The stagnant south reach leaks through its wall: a thin fall into a flooded hollow.
	for e in [[7, 1.0], [9, 1.0]]:
		var z: float = A._bay_z(e[0]) + 2.0
		var x: float = A.AX + 2.4
		var gy := _gy(x + 1.6, z)
		var path := PackedVector3Array()
		for i in range(12):
			var t := i / 11.0
			path.append(Vector3(x + 1.7 * sqrt(t), lerpf(A.DECK_BASE + 16.7, gy + 0.1, t * t), z))
		Court.fall(self, path, 1.3)
		Court.pool(self, Vector3(x + 2.4, gy + 0.22, z), 2.9, "#3a9c88", "#123f40", 0.8)
		for q in range(9):
			var a := TAU * q / 9.0
			_rock(x + 2.4 + cos(a) * 3.0, z + sin(a) * 3.0, rng.randf_range(0.4, 0.9))
	# Keep the eastern face open to view from the river terraces.
	for i in range(12):
		v.clear(Vector2(A.AX + 10.0, 50.0 + i * 11.0), 9.0)
	for z in [58.0, 86.0, 122.0, 150.0]:
		_beams(Vector3(A.AX + 9.0, _gy(A.AX + 9.0, z), z), 3, 7.0)

# ================================================================== the toll bridge's old waterworks
func _toll_wall() -> void:
	for e in [["vk_great_arch", -226.5], ["vk_great_arch", -218.4], ["vk_great_arch_broken", -210.3]]:
		var x: float = e[1]
		Art.piece(self, e[0], Vector3(x, minf(_gy(x, 57.0), 2.0) - 0.4, 57.0), 0.0, 0.9)
		for s: float in [-4.05, 4.05]:
			k.collider(self, Vector3(2.6, 9.0, 3.0), Vector3(x + s, 5.0, 57.0))
		for j in range(4):
			_ivy(Vector3(x - 3.2 + j * 2.1, 15.0 + rng.randf_range(-1.5, 1.0), 55.2), 0.0, rng.randf_range(1.6, 2.5))
	_tint(Art.piece(self, "vk_root_drape", Vector3(-222.4, 1.8, 55.6), 0.0, 1.5), "vk_root_pale")
	# The stream steps down between boulders under the arch.
	for i in range(18):
		var t := i / 17.0
		var z := lerpf(27.0, 53.0, t)
		var x := lerpf(-209.4, -216.2, t)
		for s: float in [-1.0, 1.0]:
			var off := rng.randf_range(2.0, 4.6)
			if absf(z - 40.0) < 2.6 and off > 3.0:
				continue
			_rock(x + s * off, z, rng.randf_range(0.35, 1.15), 0.25)
	_beams(Vector3(-214.0, 1.5, 44.0), 5, 8.0)

# ================================================================== roads through living trees
func _living_road() -> void:
	for e in [[Vector2(-370.0, -54.0), Vector2(-36.0, -48.0), 1.0], [Vector2(-224.0, -6.25), Vector2(-32.0, -3.0), 0.95]]:
		var p: Vector2 = e[0]
		var d: Vector2 = (e[1] as Vector2).normalized()
		var s: float = e[2]
		var yaw := _yaw(Vector3(d.x, 0, d.y))
		v.clear(p, 10.0)
		if p.x > -230.0 and Art.cut():
			continue        # the wardens' banner towers and gate stand here now (city.gd)
		var y := _gy(p.x, p.y)
		Art.piece(self, "vk_tree_gate", Vector3(p.x, y - 0.25, p.y), yaw, s)
		for q: float in [-1.0, 1.0]:
			for w: float in [-2.2, 0.8, 3.0]:
				var side := Vector2(-d.y, d.x) * q * 4.9 * s
				k.collider(self, Vector3(2.4, 8.0, 2.8) * s, Vector3(p.x + side.x + d.x * (w - 0.6), y + 3.0, p.y + side.y + d.y * (w - 0.6)), Vector3(0, yaw, 0))
		k.light(self, Vector3(p.x, y + 4.4, p.y), Color("#ffc27a"), 0.9, 8.0)
		_beams(Vector3(p.x + d.x * 10.0, y, p.y + d.y * 10.0), 3, 5.0)

## The old civic arch before the Rootbound Gate (approach.gd leaves its place to this one).
func _civic_arch() -> void:
	var p := Vector3(-238.0, _gy(-238.0, -6.0) - 0.4, -6.0)
	_tint(Art.piece(self, "hc_ruin_arch", p, 90.0), "vk_stone")
	for s: float in [-3.9, 3.9]:
		k.collider(self, Vector3(2.2, 7.0, 2.2), p + Vector3(0, 3.5, s))
	for i in range(7):
		_ivy(p + Vector3(1.0, 10.8 - absf(i - 3.0) * 0.5, -4.4 + i * 1.3), -90.0, rng.randf_range(1.2, 1.9), "hc_ivy_curtain" if i % 3 else "hc_ivy_tress")

# ================================================================== over the Rootbound Sanctum
func _sanctum() -> void:
	# One dead colossus stands on the hill above the tower: where growth turned on itself.
	var p := Vector2(-449.0, 44.0)
	v.clear(p, 9.0)
	var n := Art.piece(self, "vk_colossus_b", Vector3(p.x, _gy(p.x, p.y) - 1.5, p.y), 40.0, 1.25)
	if n != null:
		for m in n.find_children("*", "MeshInstance3D", true, false):
			if String(m.name).begins_with("Leaves"):
				(m as MeshInstance3D).visible = false
			else:
				(m as MeshInstance3D).material_override = Art.mat("vk_corrupt")
	for e in [[-437.0, 41.0, 200.0, 1.9], [-436.0, 17.0, 160.0, 1.7]]:
		_tint(Art.piece(self, "vk_root_crawl", Vector3(e[0], _gy(e[0], e[1]) + 0.2, e[1]), e[2], e[3]), "vk_corrupt")

# ================================================================== giants of the deep forest
func _wild_colossi() -> void:
	var made: Array[Vector2] = [T0, Vector2(-292, 33), Vector2(-353, -11), Vector2(-331, -41), Vector2(-370, -54), Vector2(-224, -6), Vector2(-420, -130)]
	var tries := 0
	while made.size() < 17 and tries < 900:
		tries += 1
		var p := Vector2(rng.randf_range(-455.0, -205.0), rng.randf_range(-175.0, 178.0))
		if not v.is_clear(p.x, p.y, 9.0) or v._on_road(p.x, p.y, 10.0) or v._in_water(p.x, p.y) or v.terrain.poly(p, v.terrain.RIVER).x < 20.0:
			continue
		if p.distance_to(Vector2(-440, -40)) < 52.0 or p.distance_to(Vector2(-425, 25)) < 38.0:
			continue
		var h0 := _gy(p.x, p.y)
		if absf(_gy(p.x + 5, p.y) - h0) > 2.0 or absf(_gy(p.x, p.y + 5) - h0) > 2.0 or absf(_gy(p.x - 5, p.y) - h0) > 2.0:
			continue
		var ok := true
		for q in made:
			ok = ok and p.distance_to(q) > 40.0
		if not ok:
			continue
		made.append(p)
		_tree("vk_colossus_b" if made.size() % 2 else "vk_colossus", p.x, p.y, rng.randf_range(0.85, 1.05), rng.randf() * 360.0, 3.5 if made.size() % 2 else 4.3)
		_beams(Vector3(p.x + 8.0, h0, p.y), 3, 7.0)
	print("VARETH_COLOSSI ", made)

# ================================================================== dressed masonry on plain walls
## Large static civic boxes in the older locations get carved relief faces on their four sides.
func _dress_walls() -> void:
	var mats := [v.m("civic"), v.m("slate")]
	var n := 0
	for loc in r.locations:
		var file := String(loc.get_script().resource_path).get_file()
		if not file in ["gorge.gd", "approach.gd", "river.gd", "aqueduct.gd", "river_road.gd", "canopy.gd"]:
			continue
		for c in loc.get_children():
			var mi := c as MeshInstance3D
			if mi == null or mi.mesh == null or not mi.visible or not mi.material_override in mats:
				continue
			var bb := mi.mesh.get_aabb()
			var sz := bb.size
			if sz.y < 1.3:
				continue
			for f in range(4):
				var along_x := f < 2
				var ln := sz.x if along_x else sz.z
				var th := sz.z if along_x else sz.x
				if ln < 1.6 or ln < th * 0.35:
					continue
				var s := 1.0 if f % 2 == 0 else -1.0
				var out := Vector3(0, 0, s) if along_x else Vector3(s, 0, 0)
				var cols := maxi(1, roundi(ln / 4.0))
				var rows := maxi(1, roundi(sz.y / 3.0))
				var cell := Vector2(ln / cols, sz.y / rows)
				var basis := Basis(Vector3.UP, deg_to_rad(_yaw(out)))
				for i in range(cols):
					for j in range(rows):
						var u := -ln * 0.5 + (i + 0.5) * cell.x
						var pos := bb.get_center() + out * (th * 0.5 - 0.06) + basis.x * u + Vector3(0, -sz.y * 0.5 + j * cell.y, 0)
						v.add(Art.DIR + "vk_wall_face.glb", mi.transform * Transform3D(basis * Basis.from_scale(Vector3(cell.x / 4.0, cell.y / 3.0, 0.8)), pos), 110.0, false)
						n += 1
	print("VARETH_WALL_FACES ", n)
