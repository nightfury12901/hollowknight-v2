extends Node3D
## Vareth's landmarks in the painted look (2026-12 finish pass): the road bridge over the falls
## stream, the Forgotten Grove's arcade, pool and falls, the tree-houses and walkways of Hearthward,
## the Rootbound tower over the Sanctum's door, and road markers between them.
## Kit: tools/blender/build_vareth_overhaul.py, placed through vareth_art.gd. Built last, so every
## earlier location (and its colliders and interactions) stands exactly where it did.

const Art := preload("res://scripts/world/vareth/vareth_art.gd")
const Court := preload("res://scripts/world/sanctuary/courtyard_art.gd")

var r
var k
var g
var v
var rng := RandomNumberGenerator.new()

func build() -> void:
	if not Art.has("vk_bridge"):
		return
	rng.seed = 4242
	_road_bridge()
	_grove()
	_hearthward()
	_sanctum_tower()
	_road_markers()

func _gy(x: float, z: float) -> float:
	return v.terrain.height_at(x, z)

func _seat(x: float, z: float, sink: float = 0.15) -> Vector3:
	return Vector3(x, _gy(x, z) - sink, z)

static func _yaw(dir: Vector3) -> float:   # local -Z looks along dir
	return rad_to_deg(atan2(-dir.x, -dir.z))

func _rocks(c: Vector3, r0: float, r1: float, n: int, s0: float, s1: float, skip_dir := Vector3.ZERO) -> void:
	for i in range(n):
		var a := TAU * (i + rng.randf_range(-0.3, 0.3)) / n
		var d := Vector3(cos(a), 0.0, sin(a))
		if skip_dir != Vector3.ZERO and d.dot(skip_dir) > 0.8:
			continue
		var p := c + d * rng.randf_range(r0, r1)
		Art.piece(self, "hc_rock_%d" % (rng.randi() % 4), _seat(p.x, p.z, 0.1), rng.randf() * 360.0, rng.randf_range(s0, s1), 120.0)

func _ivy(p: Vector3, yaw: float, s: float = 1.0, kind: String = "hc_ivy_curtain") -> void:
	Art.piece(self, kind, p, yaw, s, 90.0)

# ================================================================== the road bridge
## Over the stream south of the gate road, in sight of it: a way across to the toll-keeper's bank,
## with the old waterworks wall behind. (Not on the gorge road: the rockfall there is a lesson.)
func _road_bridge() -> void:
	var c := Vector3(-213.4, 2.75, 40.0)
	v.clear(Vector2(c.x, c.z), 11.0)
	v.clear(Vector2(-216.0, 54.0), 9.0)
	_deck_body(Art.piece(self, "vk_bridge", c, -11.5))
	_rocks(c + Vector3(0.6, 0.0, 6.5), 1.5, 4.5, 9, 0.6, 1.3)
	_rocks(c + Vector3(-0.6, 0.0, -6.5), 1.5, 4.0, 8, 0.5, 1.2)
	for e in [] if Art.has("vk_colossus") else [["hc_aqueduct", -224.0], ["hc_aqueduct", -216.0], ["hc_aqueduct_broken", -208.0]]:
		Art.piece(self, e[0], Vector3(e[1], 1.7, 55.0), 180.0)
	for x in [] if Art.has("vk_colossus") else [-228.0, -220.0, -212.0]:
		k.collider(self, Vector3(2.4, 7.0, 2.8), Vector3(x, 4.5, 55.0))
	for i in range(0 if Art.has("vk_colossus") else 8):
		_ivy(Vector3(-227.0 + i * 2.6, 10.7 + sin(i * 2.0) * 0.5, 53.3), 0.0, rng.randf_range(1.1, 1.7))
	if not Art.has("vk_colossus"):
		Art.piece(self, "vk_root_drape", Vector3(-221.0, 2.0, 53.6), 0.0, 1.1)
	var far := _seat(-203.6, 43.6, 0.0)
	v.cache(self, far, 80.0, "v_toll_bank", {"material.root_resin": 1}, 20, "the toll-keeper's box")

## The deck as one smooth strip (the carved slabs snag a capsule) between two parapets.
const DECK := [Vector2(-9.8, -0.75), Vector2(-8.0, 0.08), Vector2(-6.0, 0.94), Vector2(-4.0, 1.81), Vector2(-2.0, 2.42), Vector2(0.0, 2.6), Vector2(2.0, 2.42), Vector2(4.0, 1.81), Vector2(6.0, 0.94), Vector2(8.0, 0.08), Vector2(9.8, -0.75)]

func _deck_body(n: Node3D) -> void:
	if n == null:
		return
	var body := StaticBody3D.new()
	n.add_child(body)
	for i in range(DECK.size() - 1):
		var a: Vector2 = DECK[i]
		var b: Vector2 = DECK[i + 1]
		for strip in [[-1.75, 1.75, 0.0], [-2.3, -1.75, 1.0], [1.75, 2.3, 1.0]]:
			if float(strip[2]) > 0.0 and (i == 0 or i == DECK.size() - 2):
				continue
			var pts := PackedVector3Array()
			for z in [strip[0], strip[1]]:
				for q in [a, b]:
					pts.append(Vector3(q.x, q.y + float(strip[2]), z))
					pts.append(Vector3(q.x, q.y - 0.5, z))
			var hull := ConvexPolygonShape3D.new()
			hull.points = pts
			var cs := CollisionShape3D.new()
			cs.shape = hull
			body.add_child(cs)

# ================================================================== the Forgotten Grove
func _grove() -> void:
	var c := Vector3(-415.0, 4.9, -120.0)
	var into := Vector3(-0.6, 0.0, -0.8)            # the way in, from the south-east
	var right := Vector3(0.8, 0.0, -0.6)
	# The warden arcade runs along the right of the clearing.
	var face := _yaw(-right)
	var city := Art.has("vk_colossus")   # civilisation.gd builds the great arches and falls beyond
	for i in range(4 if city else 5):
		var p := c + right * 15.5 + into * (-11.0 + i * 6.0)
		p.y = _gy(p.x, p.z) - 0.2
		var broken := i == 0 or i == 3
		Art.piece(self, "vk_arcade_broken" if broken else "vk_arcade", p, face)
		for sx in [-3.0, 3.0]:
			k.collider(self, Vector3(1.6, 5.0, 1.8), p + Vector3(sx, 2.5, 0.0).rotated(Vector3.UP, deg_to_rad(face)), Vector3(0.0, face, 0.0))
		if i in [1, 2, 4]:
			Court.piece(self, "hc_plinth", p + right * 0.4, face, 0.42)
			var st := Art.piece(self, "hc_statue", p + right * 0.4 + Vector3(0, 0.9, 0), face, 0.58)
			if st != null:
				for m in st.find_children("*", "MeshInstance3D", true, false):
					(m as MeshInstance3D).material_override = Art.mat("vk_stone")
		var edge := p - right * 0.55
		for j in range(2):
			_ivy(edge + into * (j * 2.6 - 1.4) + Vector3(0, (6.4 if broken else 10.2) + j * 0.1, 0), face, rng.randf_range(1.1, 1.7))
	# Pale roots pour over it from the forest behind.
	for e in [[-5.0, 1.12, false], [13.0, 1.12, true]]:
		var p := c + right * 15.6 + into * float(e[0])
		var n := Art.piece(self, "vk_root_drape", Vector3(p.x, _gy(p.x, p.z) - 0.3, p.z), face, e[1])
		if n != null and e[2]:
			n.scale.x *= -1.0
		if n != null and city:
			for m in n.find_children("*", "MeshInstance3D", true, false):
				(m as MeshInstance3D).material_override = Art.mat("vk_root_pale")
	if city:
		return
	var ra := c + into * 13.0 + right * 6.0
	Art.piece(self, "vk_root_arch", Vector3(ra.x, _gy(ra.x, ra.z) - 0.3, ra.z), face + 70.0, 1.5)
	var rc := c + right * 11.0 - into * 13.0
	Art.piece(self, "vk_root_crawl", Vector3(rc.x, _gy(rc.x, rc.z) - 0.2, rc.z), face + 25.0, 1.1)
	# Left: the falls come down the cliff behind a great ivied arch, into a still pool.
	var fz := -121.0
	var path := PackedVector3Array()
	for i in range(18):
		var t := i / 17.0
		var x := lerpf(-441.0, -431.0, t)
		path.append(Vector3(x, maxf(_gy(x, fz) + 0.45, 5.05 + 15.5 * (1.0 - smoothstep(0.35, 0.95, t))), fz))
	Court.fall(self, path, 4.2)
	var pool_c := Vector3(-427.6, 5.02, fz)
	Court.pool(self, pool_c, 5.0, "#4fae90", "#14564e", 0.9)
	k.mist_sheet(self, pool_c + Vector3(-2.6, 0.9, 0.0), Vector2(5.0, 6.0), 0.2, Color("#e4f4ea"))
	_rocks(pool_c, 4.6, 5.6, 15, 0.5, 1.2, Vector3(1, 0, 0))
	for e in [[-434.0, -125.5, 2.6], [-434.5, -116.5, 2.8], [-437.5, -124.5, 2.2], [-437.0, -117.0, 2.4]]:
		Art.piece(self, "hc_rock_%d" % (rng.randi() % 4), _seat(e[0], e[1], 0.6), rng.randf() * 360.0, e[2])
	var arch := Vector3(-424.4, 4.7, fz)
	var ruin := Art.piece(self, "hc_ruin_arch", arch, -90.0)
	if ruin != null and not ruin.has_meta("cut"):
		for m in ruin.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).material_override = Art.mat("vk_stone")
	for s: float in [-1.0, 1.0]:
		k.collider(self, Vector3(2.2, 6.0, 2.2), arch + Vector3(0.0, 3.0, s * 3.9))
	for i in range(8):
		_ivy(arch + Vector3(1.0, 11.0 - absf(i - 3.0) * 0.5, -4.6 + i * 1.1), -90.0, rng.randf_range(1.2, 1.9), "hc_ivy_curtain" if i % 3 else "hc_ivy_tress")
	k.light(self, c + Vector3(0.0, 5.0, 0.0), Color("#d8f0c0"), 0.8, 16.0)

# ================================================================== Hearthward in the trees
## trunk (x, z), hut offset angle (deg), floor height above ground (NAN = level with that trunk's deck)
const HOMES := [
	[Vector2(-309.0, 34.0), 12.0, 3.98, 0.0], [Vector2(-334.0, 38.0), 150.0, 4.55, 0.0],
	[Vector2(-350.5, 19.0), 40.0, 8.4, 1.0], [Vector2(-292.0, 33.0), 200.0, 7.6, 1.0], [Vector2(-333.0, -30.0), -60.0, 7.0, 1.0],
]

func _hearthward() -> void:
	var tops: Array[Vector3] = []
	var city := Art.has("vk_colossus")
	for h in HOMES.slice(0, 2) if city else HOMES:
		var t: Vector2 = h[0]
		if float(h[3]) > 0.0:
			v.clear(t, 6.0)
			v.tree("broadleaf_giant_b", t.x, t.y, 1.05, rng.randf() * TAU)
		var a := deg_to_rad(float(h[1]))
		var off := Vector3(cos(a), 0.0, sin(a)) * 5.0
		var y: float = _gy(t.x, t.y) + float(h[2])
		var p := Vector3(t.x + off.x, y, t.y + off.z)
		var yaw := _yaw(-off.normalized())
		Art.piece(self, "vk_treehouse", p, yaw, 1.0)
		k.light(self, p + Vector3(0.0, 1.6, 0.0) - off.normalized() * 2.7, Color("#ffb060"), 0.9, 8.0)
		var body := StaticBody3D.new()
		body.position = p
		add_child(body)
		for s in [[3.5, 0.3, -0.13], [2.15, 3.0, 1.5]]:
			var cs := CollisionShape3D.new()
			var cy := CylinderShape3D.new()
			cy.radius = s[0]
			cy.height = s[1]
			cs.shape = cy
			cs.position.y = s[2]
			body.add_child(cs)
		tops.append(p)
	# Rope bridges between the homes and the beacon tower's gallery (out of reach: scenery).
	var hub := Vector3(-320.0, _gy(-320.0, 10.0) + 8.6, 10.0)
	for e in [] if city else [[1, 2], [0, 3], [4, -1]]:
		var a: Vector3 = tops[e[0]]
		var b: Vector3 = tops[e[1]] if int(e[1]) >= 0 else hub
		var d := (b - a)
		d.y = 0.0
		d = d.normalized()
		v.span_piece(self, "vr_rope_bridge", a + d * 3.4, b - d * 3.4, 10.0)
	# A hoard for those who climb to the hut by the south platform.
	var hut: Vector3 = tops[0]
	v.cache(self, hut + Vector3(2.7, 0.0, 0.6), -90.0, "v_hearth_treehut", {"material.root_resin": 1}, 15, "a roof-mender's box")
	# Planters and vines at the foot of the older houses.
	for e in [[-313.0, 19.0], [-327.5, 5.0], [-303.0, 3.0], [-338.0, 14.0], [-316.0, -9.0]]:
		Art.piece(self, "hc_shrub_%d" % (rng.randi() % 2 * 0), _seat(e[0], e[1], 0.05), rng.randf() * 360.0, rng.randf_range(0.7, 1.0), 90.0)

# ================================================================== the Rootbound tower
func _sanctum_tower() -> void:
	var door := Vector3(-423.0, -4.0, 30.0)
	var tower := Vector3(door.x - 7.6, -4.3, door.z)
	Art.piece(self, "vk_temple", tower, -90.0, 1.3)
	# Corrupted roots close over its shoulders: the first sign of what lies below.
	for e in [["vk_root_drape", Vector3(-421.0, 1.0, 21.5), -75.0, 1.1, "vk_corrupt"], ["vk_root_arch", Vector3(-424.0, minf(_gy(-424.0, 19.8), _gy(-424.0, 40.2)) - 1.2, 30.0), 90.0, 1.7, "vk_corrupt"], ["vk_root_drape", Vector3(-429.0, 11.5, 37.5), -110.0, 1.3, "vk_root"]]:
		var n := Art.piece(self, e[0], e[1], e[2], e[3])
		if n != null:
			for m in n.find_children("*", "MeshInstance3D", true, false):
				(m as MeshInstance3D).material_override = Art.mat(e[4])
	for e in [[0.0, 0.0], [2.2, 0.7], [-2.4, 0.4], [4.6, 1.6], [-4.4, 1.9]]:
		_ivy(Vector3(-422.0 + float(e[1]) * 0.2, 4.6 - float(e[1]), 30.0 + float(e[0])), -90.0, 1.3)
	k.light(self, Vector3(-418.0, 1.5, 30.0), Color("#ffc070"), 1.6, 13.0)
	# Carved pillars line the way down; the falls spill beside it.
	for i in range(4):
		var x := -379.0 - i * 9.0
		for s: float in [-1.0, 1.0]:
			var z := 30.0 + s * 8.6
			var p := _seat(x, z, 0.3)
			for q in [Vector2(1.1, 1.1), Vector2(-1.1, 1.1), Vector2(1.1, -1.1), Vector2(-1.1, -1.1)]:   # reach the low side of the slope
				p.y = minf(p.y, _gy(x + q.x, z + q.y) - 0.1)
			Art.piece(self, "vk_column" if Art.has("vk_column") else "vk_pillar", p, rng.randf() * 360.0, rng.randf_range(0.9, 1.15))
			k.collider(self, Vector3(1.6, 6.0, 1.6), p + Vector3(0, 3.0, 0))
			for j in range(3):
				_ivy(p + Vector3(0, 6.9, 0), j * 120.0 + i * 40.0, 1.1, "hc_ivy_tress")
	var path := PackedVector3Array()
	for i in range(14):
		var t := i / 13.0
		var z := lerpf(45.0, 34.6, t)
		path.append(Vector3(-414.0, maxf(_gy(-414.0, z) + 0.35, lerpf(10.4, -1.9, smoothstep(0.35, 1.0, t))), z))
	Court.fall(self, path, 2.6)
	_rocks(Vector3(-414.0, 0.0, 40.0), 2.4, 3.6, 7, 0.9, 1.7)
	var keep := rng.state
	_rocks(Vector3(-414.0, 0.0, 34.6), 0.3, 1.7, 8, 0.45, 0.8)      # the foot breaks on stones, not a cut edge
	rng.state = keep      # later scatter stays where it was
	k.mist_sheet(self, Vector3(-414.0, _gy(-414.0, 34.6) + 0.6, 34.6), Vector2(4.0, 2.2), 0.2, Color("#e4f4ea"))

# ================================================================== along the roads
func _road_markers() -> void:
	# Fallen gate posts of the old civic road: something to walk between, never across the way.
	for e in [[-211.0, -5.0, 5.2], [-247.0, -6.5, 5.6], [-356.0, -34.0, 5.4], [-377.0, -63.0, 5.4], [-344.0, 37.0, 5.0]]:
		var best := Vector2(e[0], e[1])
		var dir := Vector2.RIGHT
		for road in v.terrain.ROADS:
			for i in range(road.size() - 1):
				var q := Geometry2D.get_closest_point_to_segment(Vector2(e[0], e[1]), road[i], road[i + 1])
				if q.distance_to(Vector2(e[0], e[1])) < 6.0:
					best = q
					dir = ((road[i + 1] as Vector2) - (road[i] as Vector2)).normalized()
		var side := Vector2(-dir.y, dir.x)
		for s: float in [-1.0, 1.0]:
			var q := best + side * s * float(e[2])
			var p := _seat(q.x, q.y, 0.3)
			v.clear(q, 2.5)
			Art.piece(self, "vk_column" if Art.has("vk_column") else "vk_pillar", p, rng.randf() * 360.0, 0.72 if s > 0.0 else 0.6)
			k.collider(self, Vector3(1.2, 4.0, 1.2), p + Vector3(0, 2.0, 0))
			_ivy(p + Vector3(0, 4.6 if s > 0.0 else 3.9, 0), rng.randf() * 360.0, 0.9, "hc_ivy_tress")
	# Terrace arcades above the river, and a great root over the canopy path.
	for e in [] if Art.has("vk_colossus") else [[-330.0, 96.0, 12.0], [-324.2, 95.0, 9.0]]:
		Art.piece(self, "vk_arcade_broken", _seat(e[0], e[1], 0.4), e[2] + 180.0)
		k.collider(self, Vector3(6.4, 4.0, 1.0), _seat(e[0], e[1], -2.0), Vector3(0, e[2], 0))
	for e in [["vk_root_arch", -226.0, -66.0, 0.0, 1.5], ["vk_root_crawl", -240.0, -78.0, 50.0, 1.2], ["vk_root_crawl", -212.0, -86.0, 130.0, 1.1], ["vk_root_arch", -232.0, 14.0, 70.0, 1.3]]:
		Art.piece(self, e[0], _seat(e[1], e[2], 0.3), e[3], e[4])
