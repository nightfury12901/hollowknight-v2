extends RefCounted
## Region pass helpers (docs/REGION_ART_STANDARDS.md): swap primitive walls for the curtain-wall
## modules, bank snow against them, dress interiors with pilasters and ribs. The primitive meshes
## are only hidden: their colliders stay, so navigation is unchanged. --no-region-kit disables.

const Monuments := preload("res://scripts/world/sanctuary/monuments.gd")

static func on() -> bool:
	return Monuments.SR("sr_curtain")

## Hides every mesh under the parent's children added since `from` (k.wall / k.box / k.arch
## visuals); their static bodies keep colliding.
static func hide_new(parent: Node, from: int) -> void:
	for i in range(from, parent.get_child_count()):
		var c := parent.get_child(i)
		if c is MeshInstance3D:
			(c as MeshInstance3D).visible = false
		for n in c.find_children("*", "MeshInstance3D", true, false):
			(n as MeshInstance3D).visible = false

## Curtain modules (6 m, 5 m high at scale 1) from a to b. y_at(x, z) gives the foot height.
## `outward` points to the wall's outside (the buttress side). Every few modules is breached.
static func curtain_run(parent: Node, a: Vector3, b: Vector3, height: float, outward: Vector3, y_at: Callable, seed_value: int, drifts := true) -> void:
	var d := Vector3(b.x - a.x, 0.0, b.z - a.z)
	var length := d.length()
	if length < 1.0:
		return
	var dir := d / length
	var n := maxi(1, int(round(length / 6.0)))
	var sx := length / (6.0 * float(n))
	var yaw := atan2(-dir.z, dir.x)
	# Module -Y (Blender) = Godot local +Z: point it outward.
	var plus_z := Vector3(sin(yaw), 0.0, cos(yaw))
	if plus_z.dot(outward) < 0.0:
		yaw += PI
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	for i in range(n):
		var p := a + dir * (length * (float(i) + 0.5) / float(n))
		p.y = float(y_at.call(p.x, p.z)) - 0.3
		var kind := "sr_curtain_broken" if rng.randf() < 0.22 else "sr_curtain"
		var inst: Node3D = null
		if Monuments.Cut.on() and kind == "sr_curtain" and i % 3 == 1:     # a watcher in every third bay
			inst = Monuments.Cut.piece(parent, "sn_curtain_b", p, rad_to_deg(yaw))
		else:
			inst = Monuments.place(parent, kind, p, rad_to_deg(yaw), 1.0)
		if inst != null:
			inst.scale = Vector3(sx, height / 5.0, 1.0)
		if drifts and rng.randf() < 0.55:
			var inner := -outward.normalized() * rng.randf_range(1.0, 1.6)
			var q := p + dir * rng.randf_range(-1.8, 1.8) + inner
			q.y = float(y_at.call(q.x, q.z)) - 0.1
			Monuments.place(parent, "sr_drift_a" if rng.randf() < 0.6 else "sr_drift_b", q, rad_to_deg(yaw) + rng.randf_range(-12.0, 12.0), rng.randf_range(0.8, 1.2))

## Pilasters along every wall clear of doorways, and pointed ribs across the short span.
static func dress_room(parent: Node, c: Vector3, size: Vector3, gaps: Array) -> void:
	if not Monuments.SR("sr_pilaster"):
		return
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var walls := {"n": [hz, size.x, 180.0], "s": [hz, size.x, 0.0], "w": [hx, size.z, -90.0], "e": [hx, size.z, 90.0]}
	var along_x := size.x >= size.z
	var long_len := size.x if along_x else size.z
	var n := maxi(2, int(long_len / 4.0) + 1)
	var ts: Array = []
	for i in range(n):
		ts.append(-long_len * 0.5 + 0.8 + (long_len - 1.6) * float(i) / float(n - 1))
	var ps := size.y / 8.0
	var long_sides := ["n", "s"] if along_x else ["w", "e"]
	for side in walls:
		var info: Array = walls[side]
		var positions: Array = ts if side in long_sides else [-float(info[1]) * 0.25, float(info[1]) * 0.25]
		for t in positions:
			if _in_gap(gaps, side, t, 1.0):
				continue
			var inst := Monuments.place(parent, "sr_pilaster", c + _wall_point(side, t, info[0]), float(info[2]), 1.0)
			if inst != null:
				inst.scale = Vector3(1.0, ps, 1.0)
	# Ribs: spring from the pilaster capitals, rise about 2 m (pointed), across the short span.
	var span := (size.z if along_x else size.x)
	var rise := minf(2.4, size.y * 0.28)
	for t in ts:
		var pos := c + (Vector3(t, size.y - rise - 0.05, 0.0) if along_x else Vector3(0.0, size.y - rise - 0.05, t))
		var inst := Monuments.place(parent, "sr_rib", pos, 90.0 if along_x else 0.0, 1.0)
		if inst != null:
			inst.scale = Vector3(span * 0.5, rise / 1.265, 1.0)

## Region pass 4: carved cornice and end pilasters on a bookcase row (visual only).
static func dress_case(parent: Node, x0: float, x1: float, z: float, floor_y: float, height: float, depth: float) -> void:
	if not Monuments.SR("sr_case_crown"):
		return
	var cr := Monuments.place(parent, "sr_case_crown", Vector3((x0 + x1) * 0.5, floor_y + height, z), 0.0, 1.0)
	if cr != null:
		cr.scale = Vector3(x1 - x0 + 0.3, 1.0, depth / 1.1)
	for x in [x0 - 0.05, x1 + 0.05]:
		var e := Monuments.place(parent, "sr_case_end", Vector3(x, floor_y, z), 0.0, 1.0)
		if e != null:
			e.scale = Vector3(1.0, height / 4.2, depth / 1.2)

## Region pass 4: a roofless ruined cottage with colliders on its standing walls.
static func ruin_house(parent: Node, k, variant: int, pos: Vector3, yaw: float) -> Node3D:
	var kind := "sr_ruin_house_a" if variant == 0 else "sr_ruin_house_b"
	if not Monuments.SR(kind):
		return null
	var h := Node3D.new()
	h.position = pos
	h.rotation_degrees.y = yaw
	parent.add_child(h)
	Monuments.place(h, kind, Vector3.ZERO, 0.0, 1.0)
	var cols: Array = []
	if variant == 0:
		cols = [[Vector3(6.0, 3.4, 0.7), Vector3(0, 1.7, -4.0)], [Vector3(2.2, 1.6, 0.7), Vector3(-1.9, 0.8, 4.0)], [Vector3(2.2, 1.6, 0.7), Vector3(1.9, 0.8, 4.0)],
			[Vector3(0.7, 2.4, 8.0), Vector3(-3.0, 1.2, 0.0)], [Vector3(0.7, 1.8, 8.0), Vector3(3.0, 0.9, 0.0)]]
	else:
		cols = [[Vector3(6.0, 2.6, 0.7), Vector3(0, 1.3, 4.0)], [Vector3(0.7, 2.6, 8.0), Vector3(-3.0, 1.3, 0.0)], [Vector3(2.0, 1.2, 0.7), Vector3(2.4, 0.6, -4.0)]]
	for c in cols:
		k.collider(h, c[0], c[1])
	return h

## Region pass 4: a roadside shrine pillar (collider included).
static func wayshrine(parent: Node, k, pos: Vector3, yaw: float) -> void:
	if Monuments.place(parent, "sr_wayshrine", pos, yaw, 1.0) != null:
		k.collider(parent, Vector3(1.0, 3.6, 1.0), pos + Vector3(0, 1.8, 0))

static func _wall_point(side: String, t: float, half: float) -> Vector3:
	match side:
		"n": return Vector3(t, 0.0, -half)
		"s": return Vector3(t, 0.0, half)
		"w": return Vector3(-half, 0.0, t)
		_: return Vector3(half, 0.0, t)

static func _in_gap(gaps: Array, side: String, t: float, pad: float) -> bool:
	for g in gaps:
		if String(g.get("side", "")) == side and absf(t - float(g.get("center", 0.0))) < float(g.get("width", 0.0)) * 0.5 + pad:
			return true
	return false
