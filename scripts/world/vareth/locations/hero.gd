extends Node3D
## Vareth's hero scenery (environment overhaul 2, 2026-12; tools/blender/build_hero_vareth.py): the
## forest's odd giants, the heart of the Hollow Roots, the grove's moon gate, the Rootbound Gate's
## stone face, the toll arch, Hearthward's towers and moot hall, the aqueduct's great wheel.
## Built last. Only looks and new solid props are added: every quest, puzzle and route stands
## where it did. `--no-hero-set` leaves all of it out.

const Hero := preload("res://scripts/world/hero_set.gd")
const Land := preload("res://scripts/world/region_landmarks.gd")
const Interior := preload("res://scripts/world/interior_art.gd")
const Art := preload("res://scripts/world/vareth/vareth_art.gd")
const Court := preload("res://scripts/world/sanctuary/courtyard_art.gd")
const Interiors := preload("res://scripts/world/sanctuary/interiors.gd")
const T := "vareth"
const WAY: Array[Vector2] = [Vector2(-219, -58), Vector2(-222, -80), Vector2(-226, -95), Vector2(-226, -136), Vector2(-240, -146)]

var r
var k
var g
var v
var rng := RandomNumberGenerator.new()
var wheel: Node3D
var live: Array[Node] = []     # water that runs only once the aqueduct does
var stood: Array[Vector3] = []

func _gy(x: float, z: float) -> float:
	return v.terrain.height_at(x, z)

func _low(x: float, z: float, d: float) -> float:
	return minf(minf(_gy(x - d, z), _gy(x + d, z)), minf(_gy(x, z - d), _gy(x, z + d)))

func _civ() -> Node3D:
	return r.location("Civilisation")

func shape_terrain(t) -> void:
	if not Hero.on():
		return
	# The banks are cut back from the gate's shoulders, so its pylons and roots stand in the open.
	for x: float in [-254.5, -273.5]:
		var h: float = t.height_at(x, -5.0)
		for s: float in [-1.0, 1.0]:
			t.flatten(Vector2(x, -5.0 + s * 9.5), 4.2, h, 4.0)
			t.flatten(Vector2(x, -5.0 + s * 14.0), 3.4, h + 0.8, 4.0)

func build() -> void:
	if not Hero.on():
		return
	rng.seed = 4242
	for n in get_tree().get_nodes_in_group("interactables"):
		if n is Node3D:
			stood.append((n as Node3D).global_position)
	_canopy()
	_hollow_roots()
	_grove()
	_grove_road()
	_gate()
	_toll()
	_hearthward()
	_waterworks()
	_outpost()
	_ridge_watch()
	_river_road()
	_heartwood()
	_sickness()
	refresh()

# ================================================================== helpers
## Is this ground free for a solid thing of radius `rad`?
func _free(x: float, z: float, rad: float, level: float = 1.6) -> bool:
	if not v.terrain.contains(x, z) or v._on_road(x, z, rad + 2.6) or v._in_water(x, z) or not v.is_clear(x, z, rad * 0.6):
		return false
	for q in stood:
		if Vector2(q.x - x, q.z - z).length() < rad + 2.6:
			return false
	for i in range(WAY.size() - 1):      # the trodden way through the canopy stays open
		if Geometry2D.get_closest_point_to_segment(Vector2(x, z), WAY[i], WAY[i + 1]).distance_to(Vector2(x, z)) < rad + 2.2:
			return false
	var h := _gy(x, z)
	for d in [Vector2(rad, 0), Vector2(-rad, 0), Vector2(0, rad), Vector2(0, -rad)]:
		if absf(_gy(x + d.x, z + d.y) - h) > level:
			return false
	return h > -8.0

func _find(rect: Rect2, rad: float, level: float = 1.6) -> Vector2:
	for i in range(60):
		var p := Vector2(rng.randf_range(rect.position.x, rect.end.x), rng.randf_range(rect.position.y, rect.end.y))
		if _free(p.x, p.y, rad, level):
			return p
	return Vector2.INF

func _trunk(p: Vector3, radius: float, h: float) -> void:
	_civ()._pillar_body(p, radius, h)

func _tint(n: Node3D, id: String, only: String = "ik_bark") -> Node3D:
	if n != null:
		for m in n.find_children("*", "MeshInstance3D", true, false):
			if String(m.name).begins_with(only):
				(m as MeshInstance3D).material_override = Art.mat(id)
	return n

func _fungi(x: float, z: float, s: float) -> void:
	if absf(_gy(x + s, z) - _gy(x - s, z)) + absf(_gy(x, z + s) - _gy(x, z - s)) > 0.9 * s:
		return   # too steep: half the ring would be in the bank
	Land.put(self, "rl_fungi", Vector3(x, _gy(x, z) - 0.04, z), rng.randf() * 360.0, Vector3.ONE * s, T, 55.0)

func _web(x: float, z: float, s: float) -> void:
	Land.put(self, "rl_rootweb", Vector3(x, _gy(x, z) - 0.1, z), rng.randf() * 360.0, Vector3(s, s, s), T, 80.0)

func _snag(p: Vector2, s: float, sick := false) -> void:
	var y := _low(p.x, p.y, 1.8) - 0.1
	var n := Land.put(self, "rl_snag", Vector3(p.x, y, p.y), rng.randf() * 360.0, Vector3.ONE * s, T)
	if sick:
		_tint(n, "vk_corrupt")
	v.clear(p, 4.0 * s)
	_trunk(Vector3(p.x, y - 1.0, p.y), 2.0 * s, 13.0 * s)
	for i in range(4):
		var a := rng.randf() * TAU
		_fungi(p.x + cos(a) * 3.4 * s, p.y + sin(a) * 3.4 * s, rng.randf_range(0.35, 0.8))

## A strangler fig with its host's crown still riding on top.
func _fig(p: Vector2, s: float) -> void:
	var y := _low(p.x, p.y, 1.8) - 0.1
	v.clear(p, 3.6 * s)
	Land.put(self, "rl_fig", Vector3(p.x, y, p.y), rng.randf() * 360.0, Vector3(s, s * 0.82, s), T)
	v.add(v.TREES2 + "mid_b.glb", v.xf_at(Vector3(p.x, y - 0.4, p.y), rng.randf() * TAU, 1.35 * s), 160.0)
	_trunk(Vector3(p.x, y - 1.0, p.y), 1.7 * s, 11.0)
	for i in range(3):
		var a := rng.randf() * TAU
		Art.piece(self, "hc_ivy_tress", Vector3(p.x + cos(a) * 1.7 * s, y + 8.2 * s, p.y + sin(a) * 1.7 * s), rad_to_deg(-a) - 90.0, rng.randf_range(1.0, 1.6), 80.0)

## A crimson war-hanging with the gold Growth sign; `out` is the way it faces.
func _hang(p: Vector3, out: Vector3, s: float = 1.0) -> void:
	Land.put(self, "rl_hanging", p, Land.facing(out), Vector3(s, s, s), T, 170.0)

## Beds of violet spires, thick enough to read as colour from across a clearing.
func _violets(beds: Array) -> void:
	var xf: Array[Transform3D] = []
	for b in beds:
		var c: Vector3 = b
		for i in range(int(c.z * c.z * 17.0)):
			var a := rng.randf() * TAU
			var d := sqrt(rng.randf()) * c.z
			var q := Vector2(c.x + cos(a) * d, c.y + sin(a) * d)
			if v._on_road(q.x, q.y, 1.9):
				continue
			var s := rng.randf_range(0.55, 0.95)
			xf.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s, s)), Vector3(q.x, _gy(q.x, q.y) - 0.03, q.y)))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = Art._spire_mesh(rng, 5)
	mm.instance_count = xf.size()
	for i in range(xf.size()):
		mm.set_instance_transform(i, xf[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Art.mat("petal_violet")
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.visibility_range_end = 90.0
	add_child(mi)

func _watchtower(q: Vector2, s: float, face: Vector3) -> void:
	v.clear(q, 5.0 * s)
	var p := Vector3(q.x, _low(q.x, q.y, 2.4 * s) + 0.1, q.y)
	var yaw := Land.facing(face)
	Land.put(self, "rl_watch", p, yaw, Vector3.ONE * s, T)
	k.collider(self, Vector3(6.0, 14.0, 6.0) * s, p + Vector3(0, 6.0 * s, 0), Vector3(0, yaw, 0))
	var f := face.normalized()
	_hang(p + f * (3.4 if Art.cut() else 2.62) * s + Vector3(0, (12.3 if Art.cut() else 10.6) * s, 0), f, 0.95 * s)
	k.light(self, p + Vector3(0, 13.4 * s, 0) + f * 3.4 * s, Color("#ffb45c"), 1.3, 11.0)

# ================================================================== Whispering Canopy, Canopy Deep
func _canopy() -> void:
	# Four odd silhouettes among the straight trunks: broken giants, woven figs, and what they shed.
	var near := Rect2(-260, -122, 58, 60)
	var deep := Rect2(-260, -160, 58, 36)
	for i in range(3):
		var p := _find(near, 4.0)
		if p != Vector2.INF:
			_snag(p, rng.randf_range(0.85, 1.15))
	for i in range(4):
		var p := _find(near, 3.6)
		if p != Vector2.INF:
			_fig(p, rng.randf_range(0.9, 1.15))
	for i in range(2):
		var p := _find(deep, 3.8, 2.4)
		if p != Vector2.INF:
			_snag(p, rng.randf_range(1.0, 1.25), i == 1)
	for i in range(3):
		var p := _find(deep, 3.4, 2.4)
		if p != Vector2.INF:
			_fig(p, rng.randf_range(1.0, 1.25))
	for e in [[near, 13], [deep, 10]]:
		for i in range(int(e[1])):
			var p := _find(e[0], 2.6, 0.55)
			if p != Vector2.INF:
				_web(p.x, p.y, rng.randf_range(0.7, 1.05))
		for i in range(int(e[1])):
			var p := _find(e[0], 0.8)
			if p != Vector2.INF:
				_fungi(p.x, p.y, rng.randf_range(0.35, 0.9))
	# The deep wood keeps a cold light of its own where fungus grows thickest.
	for i in range(4):
		var p := _find(deep, 1.6)
		if p != Vector2.INF:
			for j in range(3):
				_fungi(p.x + rng.randf_range(-1.4, 1.4), p.y + rng.randf_range(-1.4, 1.4), rng.randf_range(0.5, 1.05))
			k.light(self, Vector3(p.x, _gy(p.x, p.y) + 1.3, p.y), Color("#6fe8c8"), 0.9, 7.0)
	# The round gate of the old wardens, half swallowed: the way on into the deep.
	var mg := _find(Rect2(-240, -156, 26, 22), 4.4, 1.6)
	if mg != Vector2.INF:
		v.clear(mg, 6.0)
		var my := Land.facing(Vector3(-226.0 - mg.x, 0, -128.0 - mg.y))
		Land.put(self, "rl_moongate", Vector3(mg.x, _low(mg.x, mg.y, 3.0) - 0.1, mg.y), my, Vector3.ONE, T)
		k.collider(self, Vector3(9.6, 1.6, 1.8), Vector3(mg.x, _gy(mg.x, mg.y) + 0.4, mg.y), Vector3(0, my, 0))
		k.light(self, Vector3(mg.x, _gy(mg.x, mg.y) + 4.0, mg.y), Color("#8ff0d0"), 1.2, 9.0)
	v.forest(Vector2(-262, -166), Vector2(-198, -126), 9.0, {"broadleaf_giant_a": 1, "broadleaf_mid_a": 3, "broadleaf_young": 2})
	v.cover(Vector2(-262, -166), Vector2(-198, -126), 5.0, {"lady_fern": 6, "lichen_rock": 2, "mossy_stump": 1})

# ================================================================== the Hollow Roots
func _hollow_roots() -> void:
	var L: Node3D = r.location("HollowRoots")
	if L == null or not Interior.on():
		return
	var c: Vector3 = L.VAULT
	# The heart: one root thick as a tower comes through the vault into the old settlers' well.
	Land.put(self, "rl_heart", c + Vector3(0.0, 0.0, -3.5), 180.0, Vector3(0.95, 1.0, 0.95), T, 60.0)
	_trunk(c + Vector3(0.0, -0.2, -3.5), 3.5, 1.4)
	_trunk(c + Vector3(0.0, 0.0, -3.5), 1.5, 8.0)
	k.light(self, c + Vector3(0.0, 2.8, -1.6), Color("#ffc062"), 2.2, 9.0)
	k.light(self, c + Vector3(0.0, 6.4, -3.5), Color("#9fe8c0"), 1.0, 9.0)
	# Water keeps to stone-lipped channels: round the well and along the drowned north aisle.
	var W := Color("#0a2a20")
	var W2 := Color("#4a9a78")
	Interiors.water(self, c + Vector3(0.0, 0.42, -3.5), Vector2(4.6, 4.6), W, W2, 2.0)
	# Roots burst through the walls and hang from the broken vault.
	for e in [[Vector3(-7.2, 0, -7.75), 180.0, 1.0], [Vector3(7.4, 0, -7.75), 180.0, 1.08], [Vector3(-9.75, 0, -1.6), -90.0, 0.95], [Vector3(9.75, 0, -4.6), 90.0, 1.0], [Vector3(-6.4, 0, 7.8), 0.0, 0.9]]:
		Land.put(self, "rl_burst", c + e[0], e[1], Vector3.ONE * float(e[2]), T, 50.0)
	for e in [[-3.2, 3.6, 0.9], [4.4, -6.4, 0.8], [-8.6, 5.6, 0.7], [7.6, 1.8, 0.45], [-7.8, -4.4, 0.8], [3.2, -7.0, 0.6]]:
		Land.put(self, "rl_fungi", c + Vector3(e[0], 0.0, e[1]), rng.randf() * 360.0, Vector3.ONE * float(e[2]), T, 45.0)
	for e in [[-7.8, -4.8], [5.2, -6.2]]:
		k.light(self, c + Vector3(e[0], 1.2, e[1]), Color("#ffb45a"), 0.9, 5.0)
	# The way in and the sinkhole's rim.
	Land.put(self, "rl_marker", Vector3(-241.6, _gy(-241.6, -36.8) - 0.2, -36.8), Land.facing(Vector3(1, 0, 0.4)), Vector3.ONE, T)
	for e in [[-251.5, -47.0], [-242.0, -47.6]]:
		_fungi(e[0], e[1], 0.7)

# ================================================================== the Forgotten Grove
func _grove() -> void:
	var C: Node3D = _civ()
	var L: Node3D = r.location("Grove")
	if C == null or L == null:
		return
	# The temple front stands before the pool: shrine, steps, arch and falls on one line.
	var D := 11.2
	var yaw: float = C._yaw(-C.INTO)
	Land.put(self, "rl_temple", C._at(D, 0.0, -0.1), yaw, Vector3.ONE, T)
	C._ramp(C._at(D - 0.9, 0.0, 1.52), C._at(D - 4.9, 0.0, -0.1), 7.6)
	k.collider(self, Vector3(7.8, 1.6, 2.4), C._at(D + 0.3, 0.0, 0.7), Vector3(0, yaw, 0))
	for s: float in [-1.0, 1.0]:
		k.collider(self, Vector3(1.9, 9.0, 2.6), C._at(D, s * 4.3, 4.5), Vector3(0, yaw, 0))
		k.collider(self, Vector3(8.4, 5.0, 1.8), C._at(D, s * 9.3, 2.4), Vector3(0, yaw, 0))
		var h: Vector3 = C._at(D - 5.4, s * 6.2)
		h.y = _gy(h.x, h.z) - 0.1
		Land.put(self, "rl_hooded", h, yaw + s * 14.0, Vector3.ONE * 1.12, T, 120.0)
		k.collider(self, Vector3(1.6, 3.6, 1.6), h + Vector3(0, 1.8, 0), Vector3(0, yaw, 0))
		for e: float in [3.05, 7.6, 11.2]:
			k.light(self, C._at(D - 1.3, s * e, 2.4), Color("#ffb45a"), 0.8, 4.5)
	for n in C.get_children():
		if String(n.scene_file_path).get_file().begins_with("hc_rock"):
			var o: Vector3 = (n as Node3D).position - C.GC
			if absf(o.dot(C.RIGHT)) < 14.0 and absf(o.dot(C.INTO) - D + 1.6) < 4.2:
				(n as Node3D).visible = false
	# A cold spirit flame in the arch.
	var fl: Vector3 = C._at(D + 1.0, 0.0, 1.5)
	k.cyl(self, 0.42, 0.6, 0.5, fl + Vector3(0, 0.25, 0), Interior.mat("ik_stone", T), false, 10)
	Court.flame(self, fl + Vector3(0, 0.6, 0), 1.5)
	for i in range(get_child_count() - 1, -1, -1):      # the same living flame, burning cold
		var fp := get_child(i) as CPUParticles3D
		if fp != null:
			var ramp := Gradient.new()
			ramp.offsets = PackedFloat32Array([0.0, 0.3, 0.7, 1.0])
			ramp.colors = PackedColorArray([Color(0.75, 1.0, 1.0, 0.9), Color(0.25, 0.8, 1.0, 0.75), Color(0.05, 0.4, 0.8, 0.4), Color(0.0, 0.1, 0.3, 0.0)])
			fp.color_ramp = ramp
			break
	k.light(self, fl + Vector3(0, 1.4, 0), Color("#5fd0ff"), 2.4, 10.0)
	var beds: Array = []
	for e in [[4.6, -9.6, 2.6], [4.4, 9.4, 2.8], [7.4, -12.4, 2.2], [7.6, 12.6, 2.2], [-2.0, 9.0, 2.0], [-3.0, -9.4, 2.0]]:
		var q: Vector3 = C._at(e[0], e[1])
		beds.append(Vector3(q.x, q.z, e[2]))
	_violets(beds)
	# Real cut stumps for the old foresters' ring.
	for n in L.find_children("*", "Node3D", true, false):
		if String(n.scene_file_path).ends_with("mossy_stump.glb"):
			var q: Vector3 = (n as Node3D).global_position
			(n as Node3D).visible = false
			Land.put(self, "rl_stump", Vector3(q.x, _low(q.x, q.z, 1.0) + 0.02, q.z), rng.randf() * 360.0, Vector3.ONE * rng.randf_range(1.15, 1.6), T, 130.0)
			for i in range(2):
				var a := rng.randf() * TAU
				_fungi(q.x + cos(a) * 2.5, q.z + sin(a) * 2.5, rng.randf_range(0.3, 0.7))
	for e in [[-404.5, -108.0], [-421.0, -108.5], [-404.0, -127.0], [-411.0, -106.0]]:
		if not v._on_road(e[0], e[1], 3.0):
			_web(e[0], e[1], 0.9)

func _grove_road() -> void:
	# Way-stones on alternate sides, one fallen; roots cross the verge between them.
	var road: Array = v.terrain.ROADS[2]
	var walked := 0.0
	var i := 0
	for s in range(road.size() - 1):
		var a: Vector2 = road[s]
		var b: Vector2 = road[s + 1]
		var d := (b - a).normalized()
		var t := 9.0 - fposmod(walked, 17.0)
		while t < a.distance_to(b):
			i += 1
			var side := 1.0 if i % 2 else -1.0
			var q := a + d * t + Vector2(-d.y, d.x) * side * 4.1
			t += 17.0
			var near := false
			for w in stood:
				near = near or Vector2(w.x, w.z).distance_to(q) < 3.0
			if near or q.distance_to(Vector2(-320, 10)) < 34.0:
				continue
			v.clear(q, 1.6)
			var n := Land.put(self, "rl_marker", Vector3(q.x, _low(q.x, q.y, 0.5) - 0.05, q.y), Land.facing(Vector3(-d.y, 0, d.x) * -side - Vector3(d.x, 0, d.y) * 0.8), Vector3.ONE * rng.randf_range(0.95, 1.2), T, 110.0)
			if n != null and i == 4:
				n.rotation_degrees.x = -78.0
				n.position.y += 0.35
			elif n != null:
				n.rotation_degrees.z = rng.randf_range(-9.0, 9.0)
				k.collider(self, Vector3(1.2, 3.0, 0.7), n.position + Vector3(0, 1.4, 0), Vector3(0, n.rotation_degrees.y, 0))
			var far := q + Vector2(-d.y, d.x) * side * 4.6
			if _free(far.x, far.y, 1.5):
				_web(far.x, far.y, rng.randf_range(0.7, 0.95))
		walked += a.distance_to(b)
	for e in [Rect2(-366, -62, 26, 26), Rect2(-398, -96, 26, 26)]:
		var p := _find(e, 3.6)
		if p != Vector2.INF:
			_snag(p, 0.95)
		p = _find(e, 3.4)
		if p != Vector2.INF:
			_fig(p, 1.0)

# ================================================================== the Rootbound Gate
func _gate() -> void:
	var A: Node3D = r.location("Approach")
	if A == null or A.gate_root == null:
		return
	var y: float = A.gate_root.position.y
	# Carved faces both ways; the working leaves, gears, cranks and weights keep their places.
	Land.put(self, "rl_rootface", Vector3(-262.1, y, -5.0), -90.0, Vector3.ONE, T)
	Land.put(self, "rl_rootface", Vector3(-265.9, y, -5.0), 90.0, Vector3.ONE, T)
	for s: float in [-1.0, 1.0]:
		k.collider(self, Vector3(6.2, 14.0, 4.6), Vector3(-264.0, y + 6.0, -5.0 + s * 10.6))
		for w: float in [-1.0, 1.0]:
			_hang(Vector3(-264.0 + w * 5.0, y + 11.8, -5.0 + s * 10.6), Vector3(w, 0, 0), 1.35)
			k.light(self, Vector3(-264.0 + w * 6.2, y + 2.2, -5.0 + s * 8.4), Color("#ffb45a"), 1.0, 6.0)
		Interior.lantern(k, self, Vector3(-259.4, y + 6.2, -5.0 + s * 3.9), 1.3, 9.0, T)
		Interior.lantern(k, self, Vector3(-268.6, y + 6.2, -5.0 + s * 3.9), 1.1, 9.0, T)
	# Roots thick as horses meet over the pediment and pour down both shoulders, front and back.
	Land.put(self, "rl_gateroots", Vector3(-262.0, y, -5.0), -90.0, Vector3.ONE, T)
	Land.put(self, "rl_gateroots", Vector3(-266.0, y, -5.0), 90.0, Vector3(0.96, 0.98, 1.0), T)
	for n in r.location("Approach").get_node("RootboundGate").get_children():
		if String(n.name).begins_with("root_wall"):
			(n as Node3D).visible = false      # the old scans poked through in front of the hangings; collision stays
	for n in r.location("Completion").get_children():
		if String(n.scene_file_path).ends_with("rl_root_gate.glb"):
			(n as Node3D).visible = false
	# Broken rock and gripping roots hold the cut on both sides, in place of smooth banks.
	for side: float in [-1.0, 1.0]:
		for i in range(26):
			var out := 5.0 + rng.randf() * 9.0
			var x := -264.0 + side * out
			var z := -5.0 + (1.0 if i % 2 else -1.0) * (14.5 + rng.randf() * 7.0)
			var near := v._on_road(x, z, 8.0) as bool
			for q in stood:
				near = near or Vector2(q.x - x, q.z - z).length() < 4.0
			if near:
				continue
			var h := _low(x, z, 1.4)
			if i % 3 == 0 and absf(z + 5.0) < 17.5:
				continue   # nothing tall in front of the hangings
			if i % 3 == 0:
				Land.put(self, "rl_crag", Vector3(x, h - 0.5, z), rng.randf() * 360.0, Vector3.ONE * rng.randf_range(0.6, 1.0), T, 140.0)
			else:
				Art.piece(self, "hc_rock_%d" % (i % 4), Vector3(x, h - 0.4, z), rng.randf() * 360.0, rng.randf_range(1.3, 2.5), 140.0)
	# The sickness has a source: black roots come out from under the shut leaves.
	for e in [[-259.8, -7.4, 200.0, 0.55], [-260.4, -2.2, 150.0, 0.5], [-258.4, -9.6, 230.0, 0.6]]:
		Interior.piece(self, "rl_rootweb", Vector3(e[0], _gy(e[0], e[1]) - 0.06, e[1]), e[2], Vector3.ONE * float(e[3]), T, true)
		_tint(get_child(get_child_count() - 1), "vk_corrupt")

# ================================================================== the Toll Bridge
## Trails that are not terrain roads: no trunk may grow on them, whatever the scatter does.
func _open_trails() -> void:
	for trail: Array in [WAY, [Vector2(-212, -5), Vector2(-223, 20), Vector2(-223.5, 38)]]:
		for i in range(trail.size() - 1):
			var a: Vector2 = trail[i]
			var b: Vector2 = trail[i + 1]
			var n := ceili(a.distance_to(b) / 2.0)
			for j in range(n + 1):
				v.clear(a.lerp(b, float(j) / n), 0.6)

func _toll() -> void:
	_open_trails()
	var c := Vector3(-213.4, 2.75, 40.0)
	var b := Basis(Vector3.UP, deg_to_rad(-11.5))
	for x: float in [-13.0, 13.0]:      # both ends stand in the open, banners showing
		var e := c + b * Vector3(x, 0, 0)
		v.clear(Vector2(e.x, e.z), 7.5)
		var far := c + b * Vector3(x * 1.55, 0, 0)
		v.clear(Vector2(far.x, far.z), 11.5)      # crowns reach ten metres
	for x: float in [-8.9, 8.9]:
		for s: float in [-1.0, 1.0]:
			var q := c + b * Vector3(x, 0.0, s * 3.15)
			q.y = maxf(_gy(q.x, q.z), c.y - 1.2) - 0.1
			Land.put(self, "rl_tollpost", q, -11.5, Vector3.ONE * 1.12, T)
			k.collider(self, Vector3(2.0, 5.6, 2.0), q + Vector3(0, 2.6, 0), Vector3(0, -11.5, 0))
			_hang(q + b * Vector3(signf(x) * 1.16, 4.5, 0.0), b * Vector3(signf(x), 0, 0), 0.72)
		k.light(self, c + b * Vector3(x, 5.6, 0.0), Color("#ffb868"), 1.4, 10.0)
	# Timber struts lean out of the stream under the arch.
	for s: float in [-1.0, 1.0]:
		for x: float in [-4.6, 4.6]:
			k.cyl(self, 0.17, 0.2, 5.4, c + b * Vector3(x, -0.6, s * 2.5), Interior.mat("ik_wood", T), false, 8, Vector3(s * 14.0, -11.5, x * 5.0))

# ================================================================== Hearthward
func _hearthward() -> void:
	var H: Node3D = r.location("Hearthward")
	var C: Node3D = _civ()
	if H == null or C == null:
		return
	# The moot hall takes the long house's plot: the square's own civic front.
	var hall: Node3D = null
	for n in H.get_children():
		if String(n.scene_file_path).ends_with("house_long.glb"):
			hall = n
	if hall != null:
		var yaw: float = hall.rotation_degrees.y
		var p: Vector3 = hall.position
		hall.queue_free()
		p.y = _low(p.x, p.z, 3.0) + 0.05
		Land.put(self, "rl_moot", p, yaw, Vector3.ONE, T)
		k.box(self, Vector3(9.6, 1.6, 7.0), p + Vector3(0, -0.85, 0), v.m("civic"), true, Vector3(0, yaw, 0))
		k.collider(self, Vector3(8.6, 9.0, 6.4), p + Vector3(0, 4.5, 0), Vector3(0, yaw, 0))
		var f := Basis(Vector3.UP, deg_to_rad(yaw))
		k.light(self, p + f * Vector3(0.4, 2.4, -4.6), Color("#ffb060"), 1.4, 9.0)
		_smoke(p + f * Vector3(-3.0, 11.6, 3.3))
	# A long arcaded lodge by the gate, and the beacon watch rebuilt in stone.
	for n in H.get_children():
		var f := String(n.scene_file_path).get_file()
		if f == "house_two_storey.glb":
			var lp: Vector3 = (n as Node3D).position
			var ly: float = (n as Node3D).rotation_degrees.y
			n.queue_free()
			lp.y = _low(lp.x, lp.z, 3.6) + 0.5
			Land.put(self, "rl_lodge", lp, ly, Vector3.ONE * 0.86, T)
			k.collider(self, Vector3(11.0, 7.0, 5.6), lp + Vector3(0, 3.0, 0), Vector3(0, ly, 0))
			var lb := Basis(Vector3.UP, deg_to_rad(ly))
			for s: float in [-1.0, 1.0]:
				k.light(self, lp + lb * Vector3(s * 3.0, 1.9, -3.2), Color("#ffae58"), 1.5, 7.0)
			for m in H.get_children():
				if String(m.scene_file_path).contains("/settlement/") and String(m.scene_file_path).get_file() in ["crate.glb", "barrel.glb", "weapon_rack.glb"]:
					var o := lb.inverse() * ((m as Node3D).position - lp)
					if absf(o.x) < 6.2 and absf(o.z) < 4.2:
						(m as Node3D).visible = false
		elif f == "watch_platform.glb":
			(n as Node3D).visible = false
			Land.put(self, "rl_watch", (n as Node3D).position, -90.0, Vector3.ONE * 0.86, T)
			k.collider(self, Vector3(5.2, 12.0, 5.2), (n as Node3D).position + Vector3(0, 5.6, 0))
			_hang((n as Node3D).position + (Vector3(2.95, 10.6, 0.0) if Art.cut() else Vector3(2.25, 9.2, 0.0)), Vector3.RIGHT, 0.85)
	# Hangings from the first walkway of the great tree.
	var gt := Vector3(C.T0.x, _gy(C.T0.x, C.T0.y) + C.L1 - 0.15, C.T0.y)
	for a: float in [-48.0, -12.0, 96.0]:
		_hang(gt + C._dir(a) * 7.0, C._dir(a), 0.82)
	# Gate towers in place of a bare lintel between two posts.
	var ge: Vector2 = H.GATE_E
	for s: float in [-1.0, 1.0]:
		var q := Vector3(ge.x - 0.6, 0.0, ge.y + s * 7.2)
		q.y = _low(q.x, q.z, 1.8) + 0.1
		v.clear(Vector2(q.x, q.z), 3.0)
		Land.put(self, "rl_gatetower", q, -90.0, Vector3.ONE, T)
		_hang(q + (Vector3(2.95, 8.4, 0.0) if Art.cut() else Vector3(2.5, 7.3, 0.0)), Vector3.RIGHT, 0.9)
		k.collider(self, Vector3(3.9, 7.4, 3.9), q + Vector3(0, 3.0, 0))
		k.light(self, q + Vector3(3.0, 4.8, 0.0), Color("#ffb060"), 1.2, 9.0)
		# Mossy retaining wall ties the tower's foot into the bank.
		for j in range(3):
			var w := Vector3(ge.x - 0.4, 0.0, ge.y + s * (10.4 + j * 2.2))
			w.y = _low(w.x, w.z, 1.0)
			Art.piece(self, "hc_rock_%d" % (j % 4), w - Vector3(0, 0.3, 0), rng.randf() * 360.0, rng.randf_range(0.9, 1.3), 120.0)
	# The upper walkway on short corbels: no long struts left in front of the camera.
	for n in C.get_children():
		if String(n.scene_file_path).ends_with("vk_ring_deck.glb"):
			var d := n as Node3D
			if d.position.distance_to(Vector3(C.T0.x, d.position.y, C.T0.y)) < 0.5 and d.position.y - _gy(C.T0.x, C.T0.y) > 8.0:
				d.visible = false
				Land.put(self, "rl_updeck", d.position + Vector3(0, 0.12, 0), d.rotation_degrees.y, d.scale, T)

func _smoke(p: Vector3) -> void:
	for n in r.location("Hearthward").find_children("*", "GPUParticles3D", true, false):
		if String(n.name).to_lower().contains("smoke"):
			var c := n.duplicate() as GPUParticles3D
			add_child(c)
			c.global_position = p
			return

# ================================================================== the Overgrown Aqueduct
func _waterworks() -> void:
	var A: Node3D = r.location("Aqueduct")
	if A == null:
		return
	# The great wheel: a spill from the live reach drives the old gate-works.
	var z: float = A._bay_z(1)
	var x: float = A.AX + 9.2
	v.clear(Vector2(x, z), 7.0)
	var y := _low(x, z, 3.0) - 0.1
	var s := clampf((A.DECK_BASE + 13.0 - y) / 12.0, 1.0, 1.25)
	var b := Vector3(x, y, z)
	Land.put(self, "rl_wheelhouse", b, -90.0, Vector3.ONE * s, T)
	k.collider(self, Vector3(4.8, 9.0, 8.6) * Vector3(s, 1.0, s), b + Vector3(0, 4.0, 0))
	# The wheel itself hangs outside the masonry, where the valley can see it turn.
	wheel = Node3D.new()
	wheel.position = b + Vector3(3.9 * s, 4.7, -6.2 * s)
	wheel.rotation_degrees.y = 90.0
	add_child(wheel)
	Land.put(wheel, "rl_wheel", Vector3.ZERO, 0.0, Vector3.ONE, T)
	for e: float in [-1.7]:
		var pw := wheel.position + Vector3(e, 0, 0)
		var pg := _gy(pw.x, pw.z) - 0.4
		k.box(self, Vector3(1.0, pw.y + 0.5 - pg, 1.7), Vector3(pw.x, (pw.y + 0.5 + pg) * 0.5, pw.z), Interior.mat("ik_stone", T))
	k.collider(self, Vector3(2.0, 9.0, 8.4), wheel.position)
	var top := Vector3(A.AX + 2.2, A.floor_y + 0.2, z)
	var chute := b + Vector3(-1.0 * s, 9.1 * s, 0.0)
	var path := PackedVector3Array()
	for i in range(14):
		var t := i / 13.0
		path.append(Vector3(lerpf(top.x, chute.x - 1.0, sqrt(t)), lerpf(top.y, chute.y, t * t), z))
	Court.fall(self, path, 0.55)      # a leak before the channel runs, the full race after
	Court.fall(self, path, 1.9)
	live.append(get_child(get_child_count() - 1))
	path = PackedVector3Array()
	for i in range(12):
		var t := i / 11.0
		path.append(Vector3(lerpf(chute.x + 1.5, b.x + 3.6 * s, sqrt(t)), lerpf(chute.y - 0.1, y + 0.4, t * t), z))
	Court.fall(self, path, 0.5)
	Court.fall(self, path, 1.6)
	live.append(get_child(get_child_count() - 1))
	v.water_plane(self, Vector3(A.AX, A.floor_y + 0.1, 74.0), Vector2(1.1, 59.0), Vector2(0.0, -1.0), 0.5)   # seep along the dry reach
	Court.pool(self, b + Vector3(3.4 * s, 0.35, 0.0), 4.4, "#3a9c88", "#123f40", 0.8)
	k.mist_sheet(self, b + Vector3(4.6 * s, 1.0, 0.0), Vector2(6.0, 3.0), 0.16, Color("#e4f4ea"))
	for i in range(15):
		var a := TAU * i / 15.0
		var q := Vector2(b.x + 3.4 * s + cos(a) * 4.6, b.z + sin(a) * 4.6)
		if cos(a) > -0.5:
			Art.piece(self, "hc_rock_%d" % (i % 4), Vector3(q.x, _gy(q.x, q.y) - 0.2, q.y), i * 77.0, rng.randf_range(0.4, 0.9), 120.0)
	# Lifting gates over the channel, with screw and hand-wheel.
	var old: Node3D = r.location("Completion")
	for n in old.get_children() if old != null else []:
		if String(n.scene_file_path).ends_with("rl_sluice_up.glb"):
			(n as Node3D).visible = false
			Land.put(self, "rl_aqgate", (n as Node3D).position, 0.0, Vector3.ONE, T)
	# A round gate of the old waterworks stands on the bank below the aqueduct.
	for e in [[-338.0, 100.0], [-362.0, 86.0]]:
		if _free(e[0], e[1], 2.0):
			Land.put(self, "rl_marker", Vector3(e[0], _low(e[0], e[1], 0.6), e[1]), rng.randf() * 360.0, Vector3.ONE * 1.3, T)

# ================================================================== the old outpost
func _outpost() -> void:
	# A warden post on the terraces between bridge and river: lodge, watch, hangings, a lit yard.
	var p := Vector2(-286.0, 50.0)
	if not _free(p.x, p.y, 7.5, 2.6):
		p = Vector2.INF
	for e in [Rect2(-300, 50, 56, 40), Rect2(-330, 44, 90, 50), Rect2(-250, 14, 34, 66)]:
		if p == Vector2.INF:
			p = _find(e, 7.5, 2.2)
	print("HERO_OUTPOST ", p)
	if p == Vector2.INF:
		return
	v.clear(p, 14.0)
	var face := Vector3(-0.92, 0, -0.38).normalized()      # toward the village: the bank is behind it
	v.clear(p + Vector2(face.x, face.z) * 14.0, 10.0)      # an open yard before it
	var yaw := Land.facing(face)
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	var c := Vector3(p.x, maxf(_gy(p.x, p.y), _gy(p.x + face.x * 6.0, p.y + face.z * 6.0)) + 0.7, p.y)
	Land.put(self, "rl_lodge", c, yaw, Vector3.ONE, T)
	k.box(self, Vector3(13.4, 4.6, 8.4), c + Vector3(0, -2.75, 0), Interior.mat("ik_dark", T), true, Vector3(0, yaw, 0))
	k.collider(self, Vector3(12.6, 8.0, 6.4), c + Vector3(0, 3.6, 0), Vector3(0, yaw, 0))
	for s: float in [-1.0, 1.0]:
		k.light(self, c + b * Vector3(s * 3.4, 2.0, -3.8), Color("#ffae58"), 1.6, 8.0)
		_hang(c + b * Vector3(s * 6.35, 3.5, -3.3), face, 0.62)
	var w := c + b * Vector3(9.6, 0, 1.0)
	if absf(_gy(w.x, w.z) - c.y) > 1.2:
		w = c + b * Vector3(-9.6, 0, 1.0)
	_watchtower(Vector2(w.x, w.z), 0.95, face)

## A lone watch on the ridge over the forest: seen from the village, the canopy and the river.
func _ridge_watch() -> void:
	var best := Vector3(0, -INF, 0)
	for i in range(24):
		for j in range(20):
			var q := Vector2(-288.0 + i * 2.2, -66.0 + j * 2.2)
			if not v.terrain.contains(q.x, q.y) or v._on_road(q.x, q.y, 14.0) or not v.is_clear(q.x, q.y, 3.0):
				continue
			var h := _low(q.x, q.y, 2.6)
			if h > best.y:
				best = Vector3(q.x, h, q.y)
	print("HERO_RIDGE_WATCH ", best)
	if best.y > 6.0:
		_watchtower(Vector2(best.x, best.z), 1.25, Vector3(-1, 0, 0.5))

# ================================================================== the River Road
func _river_road() -> void:
	var L: Node3D = r.location("RiverRoad")
	if L == null:
		return
	var p := Vector3(L.GATE.x, _gy(L.GATE.x, L.GATE.z) - 0.3, L.GATE.z)
	# Buttresses and breaching roots break the long wall; the shut gate stays the only way.
	for s: float in [-1.0, 1.0]:
		for e in [[9.6, "vk_great_arch" if s > 0.0 else "vk_great_arch_broken"], [18.6, "vk_great_arch_broken" if s > 0.0 else "vk_great_arch"], [27.4, "vk_great_arch"]]:
			var q := p + Vector3(1.2, 0.0, s * float(e[0]))
			q.y = minf(_gy(q.x + 1.0, q.z - 3.0), _gy(q.x + 1.0, q.z + 3.0)) - 0.5
			Art.piece(self, e[1], q, -90.0, 0.92)
			k.collider(self, Vector3(2.6, 9.0, 8.6), q + Vector3(0, 4.0, 0))
		var d := p + Vector3(1.7, 0.0, s * 14.2)
		d.y = _gy(d.x, d.z) - 0.3
		_civ()._tint(Art.piece(self, "vk_root_drape", d, -90.0, 1.35), "vk_root_pale")
		for i in range(7):
			Art.piece(self, "hc_ivy_curtain" if i % 2 else "hc_ivy_tress", p + Vector3(1.4, 9.6 + rng.randf_range(-0.8, 0.3), s * (6.5 + i * 3.4)), -90.0, rng.randf_range(1.6, 2.6), 100.0)

# ================================================================== the Heartwood Basin
func _heartwood() -> void:
	var S: Node3D = r.location("Sanctum")
	if S == null:
		return
	# The Monarch's trunk is split to the heartwood: amber sap, violet growth feeding on its lips.
	var c: Vector3 = S.arena_center()
	var d: Vector3 = c - S.TRUNK
	d.y = 0.0
	# Below the deck and to its side: at full size it stood over the deck and hid Kael while he cut the growth there.
	d = d.normalized().rotated(Vector3.UP, -0.35)
	var p: Vector3 = S.TRUNK + d * 5.0
	p.y = _low(p.x, p.z, 1.5) - 0.2
	_tint(Land.put(self, "rl_wound", p, Land.facing(d), Vector3.ONE * 0.64, T), "vk_root")
	k.light(self, p + d * 3.0 + Vector3(0, 3.6, 0), Color("#ffb04c"), 3.2, 16.0)

# ================================================================== where the corruption comes from
func _sickness() -> void:
	for e in v.terrain.CORRUPT:
		var cc: Vector3 = e
		var basin := cc.z > 20.0
		var made := 0
		for i in range(60):
			if made >= (9 if basin else 5):
				break
			var a := rng.randf() * TAU
			var d := cc.z * (rng.randf_range(0.78, 0.95) if basin else rng.randf_range(0.15, 0.8))
			var q := Vector2(cc.x + cos(a) * d, cc.y + sin(a) * d)
			var ok: bool = v.terrain.contains(q.x, q.y) and not v._on_road(q.x, q.y, 3.0) and not v._in_water(q.x, q.y)
			for w in stood:
				ok = ok and Vector2(w.x, w.z).distance_to(q) > 3.0
			var h := _gy(q.x, q.y)
			ok = ok and maxf(maxf(absf(_gy(q.x + 2.0, q.y) - h), absf(_gy(q.x - 2.0, q.y) - h)), maxf(absf(_gy(q.x, q.y + 2.0) - h), absf(_gy(q.x, q.y - 2.0) - h))) < 0.8
			if not ok:
				continue
			made += 1
			var s := rng.randf_range(0.7, 1.25) * (1.5 if basin else 1.0)
			_tint(Land.put(self, "rl_canker", Vector3(q.x, _low(q.x, q.y, 0.7) - 0.05, q.y), rng.randf() * 360.0, Vector3.ONE * s, T, 110.0), "vk_corrupt")
			if made == 1:
				k.light(self, Vector3(q.x, h + 1.0, q.y), Color("#8a58ff"), 0.8, 5.0)

func refresh() -> void:
	for n in live:
		(n as Node3D).visible = GameState.has_flag("puzzle.v_aqueduct.solved")

func tick(delta: float) -> void:
	if wheel != null:
		wheel.rotate_object_local(Vector3(0, 0, 1), delta * (0.45 if GameState.has_flag("puzzle.v_aqueduct.solved") else 0.06))
