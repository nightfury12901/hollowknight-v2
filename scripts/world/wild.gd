extends RefCounted
## Scanned plants, stones and village goods (assets/props) set out through Vareth and the Sanctuary, over the
## painted grass and ferns that were already there. Plants never stop anyone; stones do, and stand clear of every
## road, doorway and cleared place. `--no-props` leaves it all out.

const Props := preload("res://scripts/world/props.gd")
const CELL := 26.0

## Sorts a crowd into squares of ground, so that what is out of sight costs nothing.
static func _sow(parent: Node, id: String, xf: Array, vis: float, shadow := false) -> void:
	var by := {}
	for x: Transform3D in xf:
		var key := Vector2i(floori(x.origin.x / CELL), floori(x.origin.z / CELL))
		if not by.has(key):
			by[key] = []
		by[key].append(x)
	for key in by:
		Props.scatter(parent, id, by[key], vis, shadow)

static func _at(rng: RandomNumberGenerator, p: Vector3, lo: float, hi: float) -> Transform3D:
	var s := rng.randf_range(lo, hi)
	return Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(s, s * rng.randf_range(0.9, 1.15), s)), p)

static func vareth(v, region: Node3D) -> void:
	if not Props.on():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = 4417
	var t = v.terrain
	var root := Node3D.new()
	root.name = "VarethWild"
	region.add_child(root)
	var damp := FastNoiseLite.new()
	damp.seed = 31
	damp.frequency = 0.03
	var lots := {"nettle": [], "weed": [], "grass_a": [], "shrub_a": [], "shrub_b": [], "shrub_c": [], "twigs": [], "moss_rock_a": [], "moss_rock_b": []}
	for i in 26000:
		var x := rng.randf_range(t.X0 + 8.0, t.X1 - 2.0)
		var z := rng.randf_range(t.Z0 + 8.0, t.Z1 - 8.0)
		if not t.contains(x, z) or v._in_water(x, z) or v._on_road(x, z, 1.9):
			continue
		var y: float = t.height_at(x, z)
		var slope := absf(t.height_at(x + 1.0, z) - y) + absf(t.height_at(x, z + 1.0) - y)
		if y < -9.0 or slope > 1.2:
			continue
		var clear: bool = v.is_clear(x, z, 0.8)
		var edge: bool = v._on_road(x, z, 4.6)
		var d := damp.get_noise_2d(x, z)
		var r := rng.randf()
		if rng.randf() < v.corruption_at(x, z) * 0.9:
			if r < 0.12 and clear:
				lots["twigs"].append(_at(rng, Vector3(x, y - 0.01, z), 0.8, 1.4))
			continue
		var p := Vector3(x, y - 0.03, z)
		if not clear:      # trodden ground: a weed here and there
			if r < 0.10:
				lots["weed"].append(_at(rng, p, 0.8, 1.3))
			continue
		if edge:
			if r < 0.16: lots["weed"].append(_at(rng, p, 0.9, 1.5))
			elif r < 0.34: lots["grass_a"].append(_at(rng, p, 1.0, 1.6))
			elif r < 0.40 and not v._on_road(x, z, 3.0): lots["shrub_a"].append(_at(rng, p, 0.6, 1.0))
		elif d > 0.1:
			if r < 0.22: lots["nettle"].append(_at(rng, p, 0.9, 1.5))
			elif r < 0.30: lots["shrub_b"].append(_at(rng, p, 0.8, 1.3))
			elif r < 0.32: lots["moss_rock_a"].append(_at(rng, p - Vector3(0, 0.1, 0), 0.8, 1.7))
		else:
			if r < 0.24: lots["grass_a"].append(_at(rng, p, 1.0, 1.7))
			elif r < 0.27: lots["shrub_c"].append(_at(rng, p, 0.8, 1.3))
			elif r < 0.30: lots["twigs"].append(_at(rng, p + Vector3(0, 0.02, 0), 0.8, 1.5))
			elif r < 0.31: lots["moss_rock_b"].append(_at(rng, p - Vector3(0, 0.1, 0), 0.8, 1.6))
	var n := 0
	for id in lots:
		var bush: bool = id.begins_with("shrub") or id.begins_with("moss")
		if id.begins_with("moss"):      # stones are sown whole, so that each one's body matches its shape
			_stones(v.kit, root, id, lots[id])
		else:
			_sow(root, id, lots[id], 60.0 if bush else 42.0, bush)
		n += (lots[id] as Array).size()
	print("VARETH_WILD ", n)

static func _stones(k, root: Node, id: String, xf: Array) -> void:
	var ms: Array = Props.meshes(id)
	if ms.is_empty():
		return
	for i in xf.size():
		var x: Transform3D = xf[i]
		var mi := MeshInstance3D.new()
		mi.mesh = ms[i % ms.size()]
		mi.transform = x
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mi.visibility_range_end = 75.0
		root.add_child(mi)
		var b: AABB = mi.mesh.get_aabb()
		var sz := b.size * x.basis.get_scale()
		if sz.y > 0.45 and k != null:
			var body: Node3D = k.collider(root, sz * Vector3(0.72, 0.85, 0.72), x * (b.position + b.size * Vector3(0.5, 0.42, 0.5)))
			body.basis = x.basis.orthonormalized()

## Hearthward lives: what each household keeps by its own wall.
static func hearthward(k, parent: Node, spots: Array, face: Callable, gy: Callable) -> void:
	if not Props.on():
		return
	var goods := {
		"herbalist_hut": [["basket", 3.1, 0.2, 1.0], ["basket", 3.6, 0.7, 0.8], ["bucket", -3.2, 0.3, 1.0]],
		"workshop": [["crate", 3.2, 0.2, 1.2], ["crate", 3.5, 1.2, 1.0], ["bucket", -3.0, 0.4, 1.0], ["barrel", -3.6, -0.3, 1.0]],
		"house_long": [["barrel", 3.6, 0.0, 1.1], ["barrel", 4.4, 0.3, 1.0], ["basket", -3.4, 0.4, 1.1]],
		"house_two_storey": [["wheel", 3.2, 0.6, 1.0], ["basket", 4.2, 0.9, 1.0], ["bucket", -3.1, 0.3, 1.0]],
		"storehouse": [["crate", 3.3, 0.1, 1.2], ["barrel", 4.2, 0.0, 1.1], ["basket", 3.8, 1.0, 1.0], ["crate", -3.4, 0.1, 1.3]],
	}
	for s in spots:
		var p: Vector3 = s[1]
		var yaw: float = face.call(p)
		var b := Basis(Vector3.UP, deg_to_rad(yaw))
		for e in goods.get(String(s[0]), []):
			var q := p + b * Vector3(e[1], 0.0, -4.7 - float(e[2]))
			q.y = gy.call(q.x, q.z) - 0.02
			Props.put(k, parent, e[0], q, yaw + float(e[1]) * 23.0, {"s": e[3]})
		for sx in [-1.0, 1.0]:      # a lantern set down each side of the step
			var l := p + b * Vector3(sx * 1.55, 0.0, -5.0)
			l.y = gy.call(l.x, l.z)
			Props.put(null, parent, "lantern_wood", l, yaw + sx * 20.0, {"solid": false, "s": 1.15, "vis": 60.0})

## `ground` gives the height where something may grow, or NAN.
static func sanctuary(k, parent: Node, area: Rect2, tries: int, ground: Callable, sd: int) -> void:
	if not Props.on():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = sd
	var nz := FastNoiseLite.new()
	nz.seed = sd
	nz.frequency = 0.05
	var lots := {"grass_b": [], "weed": [], "nettle": [], "shrub_a": [], "shrub_b": []}
	for i in tries:
		var x := rng.randf_range(area.position.x, area.end.x)
		var z := rng.randf_range(area.position.y, area.end.y)
		var y: float = ground.call(x, z)
		if is_nan(y):
			continue
		var p := Vector3(x, y - 0.03, z)
		var r := rng.randf()
		if nz.get_noise_2d(x, z) > 0.12:
			if r < 0.30: lots["nettle"].append(_at(rng, p, 0.7, 1.2))
			elif r < 0.40: lots["shrub_b"].append(_at(rng, p, 0.5, 0.9))
			elif r < 0.46: lots["shrub_a"].append(_at(rng, p, 0.5, 0.8))
		elif r < 0.45: lots["grass_b"].append(_at(rng, p, 0.9, 1.5))
		elif r < 0.60: lots["weed"].append(_at(rng, p, 0.7, 1.2))
	var n := 0
	for id in lots:
		_sow(parent, id, lots[id], 60.0 if id.begins_with("shrub") else 40.0, id.begins_with("shrub"))
		n += (lots[id] as Array).size()
	print("SANCTUARY_WILD ", n)
