extends Node3D
## Vareth's outdoor landmarks and rockwork (2026-12 completion pass), built after every other
## location: the living trunks of the Rootbound Gate, the Weeping Keeper over the Lower Falls,
## the Canopy's whispering stones, the hollow giant, the aqueduct's water gates, crags on every
## bank too steep to walk. Pieces: scripts/world/region_landmarks.gd.

const Land := preload("res://scripts/world/region_landmarks.gd")
const Art := preload("res://scripts/world/vareth/vareth_art.gd")
const Court := preload("res://scripts/world/sanctuary/courtyard_art.gd")
const T := "vareth"

var r
var k
var g
var v
var rng := RandomNumberGenerator.new()

func _gy(x: float, z: float) -> float:
	return v.terrain.height_at(x, z)

func _low(x: float, z: float, d: float) -> float:
	return minf(minf(_gy(x - d, z), _gy(x + d, z)), minf(_gy(x, z - d), _gy(x, z + d)))

func build() -> void:
	if not Land.on():
		return
	rng.seed = 9090
	_root_gate()
	_weeping_keeper()
	_stream_drop()
	_whispering_ring()
	_hollow_giant()
	_water_gates()
	_basin()
	_crags()

# ================================================================== the Rootbound Gate
func _root_gate() -> void:
	var p := Vector3(-264.0, _gy(-264.0, -5.0) - 0.6, -5.0)
	Land.put(self, "rl_root_gate", p, -90.0, Vector3.ONE, T)
	for s: float in [-1.0, 1.0]:
		k.collider(self, Vector3(5.0, 14.0, 4.6), p + Vector3(0.0, 7.0, s * 11.6))
	v.clear(Vector2(-264.0, -17.0), 7.0)
	v.clear(Vector2(-264.0, 7.0), 7.0)
	for i in range(8):
		if i in [2, 3, 4, 5] and load("res://scripts/world/hero_set.gd").on():
			continue   # the carved sign over the door stays clear
		var z := -5.0 + (i - 3.5) * 2.1
		Art.piece(self, "hc_ivy_tress" if i % 2 else "hc_ivy_curtain", p + Vector3(2.9, 12.0 + 1.6 * cos((i - 3.5) * 0.45), z + 5.0 - 5.0), -90.0, rng.randf_range(1.2, 1.9), 95.0)

# ================================================================== the Lower Falls
## A keeper's face worn into the north wall, the first thing Vareth shows Kael outside the tunnel.
## Two thin streams run from its eyes into a pool at its foot.
func _weeping_keeper() -> void:
	var x := -160.5
	var road := _gy(x, -13.0)
	var z := -24.5   # behind the threshold ring, which stands before it like an altar
	while z > -34.0 and _gy(x, z) < road + 4.5:
		z -= 0.5
	var foot := minf(_gy(x, z + 3.0), minf(_gy(x - 3.0, z + 3.0), _gy(x + 3.0, z + 3.0)))
	print("KEEPER road ", road, " z ", z, " foot ", foot, " above ", _gy(x, z - 3.0))
	v.clear(Vector2(x, z + 4.0), 8.0)
	var base := Vector3(x, foot + 0.2, z)
	Land.put(self, "rl_face", base, 180.0, Vector3.ONE, T)
	k.collider(self, Vector3(8.6, 9.0, 3.0), base + Vector3(0.0, 4.5, -0.4))
	var pool_c := Vector3(x, foot + 0.14, z + 2.8)
	for s: float in [-1.0, 1.0]:
		var tear := PackedVector3Array()
		for i in range(12):
			var t := i / 11.0
			tear.append(Vector3(x + s * lerpf(1.0, 1.5, t), lerpf(base.y + 5.15, pool_c.y, t), z + 1.98 + 0.7 * t * t))
		Court.fall(self, tear, 0.42)
	Court.pool(self, pool_c, 1.5, "#4fae90", "#14564e", 0.9)
	k.mist_sheet(self, pool_c + Vector3(0.0, 0.7, -0.6), Vector2(5.0, 3.0), 0.16, Color("#e4f4ea"))
	for i in range(11):
		var a := TAU * i / 11.0
		var q := Vector2(pool_c.x + cos(a) * 1.7, pool_c.z + sin(a) * 1.7)
		Art.piece(self, "hc_rock_%d" % (i % 4), Vector3(q.x, _gy(q.x, q.y) - 0.2, q.y), i * 71.0, rng.randf_range(0.25, 0.5), 120.0)
	k.light(self, base + Vector3(0.0, 4.5, 5.5), Color("#c8f0dc"), 1.1, 9.0)

## The stream's first drop, from the falls' shelf down the bank to the road.
func _stream_drop() -> void:
	var a: Vector2 = v.terrain.STREAM[0]
	var b: Vector2 = v.terrain.STREAM[1]
	var path := PackedVector3Array()
	var y := INF
	for i in range(23):
		var q := a.lerp(b, i / 20.0)
		y = minf(y, _gy(q.x, q.y) + 0.32)
		path.append(Vector3(q.x, y, q.y))
	Court.fall(self, path, 2.3)
	k.mist_sheet(self, path[18] + Vector3(0.0, 0.7, 0.0), Vector2(4.0, 3.0), 0.16, Color("#e4f4ea"))
	for i in range(12):
		var q := a.lerp(b, 0.25 + 0.75 * floorf(i / 2.0) / 5.0) + (b - a).normalized().orthogonal() * (1.9 + rng.randf() * 0.5) * (1.0 if i % 2 else -1.0)
		Art.piece(self, "hc_rock_%d" % (i % 4), Vector3(q.x, _gy(q.x, q.y) - 0.3, q.y), i * 53.0, rng.randf_range(0.4, 0.95), 120.0)

# ================================================================== the Whispering Canopy
func _whispering_ring() -> void:
	var c := Vector2(-240.0, -92.0)
	v.clear(c, 8.0)
	for i in range(7):
		var a := TAU * i / 7.0 + 0.3
		var p := Vector3(c.x + cos(a) * 6.2, 0.0, c.y + sin(a) * 6.2)
		if v._on_road(p.x, p.z, 2.5):
			continue
		p.y = _low(p.x, p.z, 0.8) - 0.3
		var fallen := i == 4
		var n: Node3D = Land.put(self, "rl_whisper", p, Land.facing(Vector3(c.x - p.x, 0, c.y - p.z)), Vector3.ONE * rng.randf_range(1.15, 1.5), T)
		if fallen and n != null:
			n.rotation_degrees.x = -72.0
			n.position.y -= 0.1
		k.collider(self, Vector3(1.4, 4.6 if not fallen else 1.2, 1.4), p + Vector3(0.0, 2.3 if not fallen else 0.5, 0.0))
	k.light(self, Vector3(c.x, _gy(c.x, c.y) + 2.4, c.y), Color("#8ff0d0"), 0.9, 9.0)

## Canopy Deep: a fallen elder, hollow from end to end, that the path can run through.
func _hollow_giant() -> void:
	# Lies on the most level ground near the path, so both ends open at walking height.
	var best := [INF, Vector2.ZERO, 0.0, 0.0]
	for ix in range(-7, 8):
		for iz in range(-7, 8):
			for a in [0.0, 30.0, 60.0, 90.0, 120.0, 150.0]:
				var q := Vector2(-232.0 + ix * 3.0, -134.0 + iz * 3.0)
				if v._on_road(q.x, q.y, 9.0) or q.distance_to(Vector2(-226.0, -130.0)) < 17.0:
					continue
				var lo := INF
				var hi := -INF
				var bb := Basis(Vector3.UP, deg_to_rad(a))
				for d in [-9.0, -6.0, -3.0, 0.0, 3.0, 6.0, 9.0]:
					for w in [-2.4, 0.0, 2.4]:
						var o := bb * Vector3(d, 0.0, w)
						var h := _gy(q.x + o.x, q.y + o.z)
						lo = minf(lo, h)
						hi = maxf(hi, h)
				if hi - lo < float(best[0]):
					best = [hi - lo, q, a, lo]
	print("HOLLOW_GIANT ", best)
	var c: Vector2 = best[1]
	v.clear(c, 10.0)
	var yaw: float = best[2]
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	var p := Vector3(c.x, float(best[3]) + 0.05, c.y)
	Land.put(self, "rl_hollow_log", p, yaw, Vector3(1.15, 1.15, 1.15), T)
	for s: float in [-1.0, 1.0]:
		k.collider(self, Vector3(15.0, 4.4, 0.9), p + b * Vector3(0.0, 2.2, s * 2.75), Vector3(0.0, yaw, 0.0))
	k.collider(self, Vector3(15.0, 0.8, 4.4), p + Vector3(0.0, 5.3, 0.0), Vector3(0.0, yaw, 0.0))
	k.light(self, p + Vector3(0.0, 2.6, 0.0), Color("#ffcf8a"), 0.8, 8.0)

# ================================================================== the aqueduct and the river
func _water_gates() -> void:
	var A: Node3D = r.location("Aqueduct")
	if A == null:
		return
	# Raised gates across the channel: the reach can be shut bay by bay for repair.
	for i in [1, 4, 8]:
		Land.put(self, "rl_sluice_up", Vector3(A.AX, A.floor_y - 0.1, A._bay_z(i) + 6.0), 0.0, Vector3(1.0, 1.0, 0.8), T)
	# Shut gates where old feeders met the river bank.
	for e in [[-338.0, 109.0, 12.0], [-404.0, 122.0, -8.0]]:
		var q := Vector3(e[0], 0.0, e[1])
		q.y = _low(q.x, q.z, 1.6) - 0.3
		v.clear(Vector2(q.x, q.z), 4.0)
		Land.put(self, "rl_sluice", q, e[2], Vector3.ONE * 1.25, T)
		k.collider(self, Vector3(5.6, 5.0, 1.2), q + Vector3(0.0, 2.4, 0.0), Vector3(0.0, e[2], 0.0))

# ================================================================== the Heartwood Basin
## Great arching roots tie the ring of the clearing together, sick toward the Monarch's trunk.
func _basin() -> void:
	var S: Node3D = r.location("Sanctum")
	if S == null:
		return
	var c: Vector3 = S.arena_center()
	for i in range(9):
		var a := TAU * (i + 0.5) / 9.0 + 0.2
		var p := c + Vector3(cos(a) * 24.0, 0.0, sin(a) * 24.0)
		if p.distance_to(S.EXIT) < 8.0 or p.distance_to(S.TRUNK) < 7.0:
			continue
		p.y = c.y - 0.6
		var n := Art.piece(self, "vk_root_arch", p, rad_to_deg(-a) + 90.0, rng.randf_range(1.15, 1.5), 140.0)
		if n == null:
			continue
		var sick := p.distance_to(S.TRUNK) < 24.0
		for m in n.find_children("*", "MeshInstance3D", true, false):
			(m as MeshInstance3D).material_override = Art.mat("vk_corrupt" if sick else "vk_root")

# ================================================================== banks and cliffs
func _crags() -> void:
	var stood: Array[Vector3] = []
	for n in get_tree().get_nodes_in_group("interactables"):
		if n is Node3D:
			stood.append((n as Node3D).global_position)
	var gate_clear: bool = load("res://scripts/world/hero_set.gd").on()
	var blocked := func(x: float, z: float) -> bool:
		if v._on_road(x, z, 4.5) or v._in_water(x, z):
			return true
		if gate_clear and absf(x + 264.0) < 11.0 and absf(z + 5.0) < 17.0:
			return true   # the Rootbound Gate's hangings and roots stand clear of rock
		for q in stood:
			if Vector2(q.x - x, q.z - z).length() < 4.5:
				return true
		return false
	Land.crags(self, _gy, [
		[Rect2(-204, -42, 54, 62), 170], [Rect2(-284, -34, 32, 60), 170], [Rect2(-262, -160, 66, 100), 150],
		[Rect2(-346, 88, 70, 26), 130], [Rect2(-442, 136, 60, 60), 130], [Rect2(-446, -160, 52, 70), 130],
		[Rect2(-420, 6, 40, 46), 90], [Rect2(-380, -70, 60, 50), 60]], T, 72, blocked, 0.5, 1.25)

func refresh() -> void:
	pass

func tick(_delta: float) -> void:
	pass
