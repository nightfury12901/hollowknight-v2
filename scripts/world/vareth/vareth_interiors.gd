extends RefCounted
## Furnishes Vareth's underground rooms with the interior kit, in its forest-stone theme: the
## Hollow Roots, the water-lock hall, the Growth regulator in the seal chamber, the Forgotten
## Archives and the Heartwood shaft. Visual pieces and plain prop colliders only.

const Art := preload("res://scripts/world/interior_art.gd")
const T := "vareth"
const LAMP := Color("#ffc880")

static func lock_hall(k, p: Node, c: Vector3) -> void:
	# The water main that worked the lock: twin pipes along the south wall, gears at their valve.
	for x in [-3.6, 0.4]:
		Art.prop(k, p, "ik_pipe", c + Vector3(x, 0.02, 4.45), 180.0, 0.95, T)
	Art.piece(p, "ik_gear", c + Vector3(3.6, 2.4, 4.4), 0.0, Vector3.ONE * 0.85, T, true)
	Art.piece(p, "ik_gear", c + Vector3(1.75, 3.55, 4.4), 0.0, Vector3.ONE * 0.6, T, true)
	Art.piece(p, "ik_medallion", c, 0.0, Vector3(0.62, 1.0, 0.62), T)
	Art.lantern(k, p, c + Vector3(0.0, 5.7, 2.6), 0.9, 8.0, T)

## The wall dial that kept the Growth at its threshold; three channels feed it.
static func regulator(k, p: Node, c: Vector3) -> Array:
	var wheels: Array = []
	Art.piece(p, "ik_regulator", c + Vector3(0.0, 4.15, -6.75), 180.0, Vector3(1.05, 1.05, 1.3), T, true)
	for e in [[Vector3(-3.55, 5.3, -6.45), 0.72, 1.0], [Vector3(3.55, 5.3, -6.45), 0.72, -1.0], [Vector3(-3.7, 2.9, -6.45), 0.6, -1.2], [Vector3(3.7, 2.9, -6.45), 0.6, 1.2]]:
		var g := Art.piece(p, "ik_gear", c + e[0], 180.0, Vector3.ONE * float(e[1]), T, true)
		if g != null:
			wheels.append([g, e[2]])
	for x in [-6.9, 6.9]:
		Art.piece(p, "ik_column_v", c + Vector3(x, 0.0, -6.0), x * 9.0, Vector3(1.1, 5.4 / 6.0, 1.1), T, true)
	k.light(p, c + Vector3(0.0, 4.2, -4.9), Color("#8ff0d0"), 1.2, 7.0)
	return wheels

static func _strip(k, p: Node, a: Vector3, b: Vector3) -> Node3D:
	var d := b - a
	var yaw := rad_to_deg(atan2(d.x, d.z))
	var mid := (a + b) * 0.5
	k.box(p, Vector3(0.5, 0.05, d.length()), mid + Vector3(0.0, 0.03, 0.0), Art.mat("ik_dark", T), false, Vector3(0.0, yaw, 0.0))
	for s in [-1.0, 1.0]:
		k.box(p, Vector3(0.07, 0.07, d.length()), mid + Vector3(0.0, 0.035, 0.0) + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(s * 0.24, 0.0, 0.0), Art.mat("ik_metal", T), false, Vector3(0.0, yaw, 0.0))
	return k.box(p, Vector3(0.2, 0.05, d.length()), mid + Vector3(0.0, 0.045, 0.0), Art.mat("ik_rune", T), false, Vector3(0.0, yaw, 0.0))

## Floor channels from a seal to its root and on to the regulator; returns the inlays that light.
static func seal_channel(k, p: Node, seal: Vector3, root: Vector3, dial: Vector3) -> Array:
	var out: Array = [_strip(k, p, seal, Vector3(root.x, seal.y, root.z))]
	if absf(seal.x - dial.x) > 0.5:
		out.append(_strip(k, p, seal, dial))
	return out

static func archives(k, p: Node, c: Vector3) -> void:
	Art.prop(k, p, "ik_desk", c + Vector3(-3.2, 0.02, 2.2), 90.0, 0.95, T)
	Art.prop(k, p, "ik_chair", c + Vector3(-2.4, 0.02, 2.2), -90.0, 1.0, T)
	Art.prop(k, p, "ik_desk_b", c + Vector3(1.0, 0.02, 2.55), 0.0, 0.95, T)
	var hero = load("res://scripts/world/hero_set.gd")
	if hero.on():
		hero.archives(k, p, c)
	else:
		Art.piece(p, "ik_tomb", c + Vector3(-3.6, 0.02, -2.3), 0.0, Vector3.ONE * 0.6, T, true)
		k.collider(p, Vector3(1.0, 0.8, 1.8), c + Vector3(-3.6, 0.4, -2.3))
	for e in [[Vector3(-1.6, 0, -3.02), 1.0], [Vector3(2.2, 0, 3.02), -1.0]]:
		var l := Art.piece(p, "ik_ladder", c + e[0], 0.0, Vector3(0.9, 0.85, 1.0), T, true)
		if l != null:
			l.rotation_degrees.x = -6.0 * float(e[1])
	Art.piece(p, "ik_medallion", c + Vector3(0.2, 0.0, -0.4), 0.0, Vector3(0.45, 1.0, 0.45), T)
	Art.candles(k, p, c + Vector3(4.3, 0.02, 3.9), 0.9, 6.0, T)
	Art.lantern(k, p, c + Vector3(0.0, 4.4, 0.6), 1.0, 7.5, T)

static func shaft(k, p: Node, c: Vector3) -> void:
	# A maintenance gallery round the shaft at mid height, held on living columns in the corners.
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Art.piece(p, "ik_column_v", c + Vector3(sx * 4.4, 0.0, sz * 4.4), sx * 40.0 + sz * 15.0, Vector3(1.0, 1.0, 1.0), T, true)
			Art.piece(p, "ik_column_v", c + Vector3(sx * 4.4, 6.0, sz * 4.4), sx * 20.0 + sz * 35.0, Vector3(0.9, 1.0, 0.9), T, true)
	var hero = load("res://scripts/world/hero_set.gd")
	if hero.on():
		hero.shaft(k, p, c)
	for i in range(0 if hero.on() else 2):
		for sg in [-1.0, 1.0]:
			var t := -2.2 + i * 4.4
			Art.piece(p, "ik_gallery", c + Vector3(t, 6.3, sg * 3.95), 0.0 if sg > 0.0 else 180.0, Vector3(1.1, 1.0, 1.0), T, true)
			Art.piece(p, "ik_gallery", c + Vector3(sg * 3.95, 6.3, t), 90.0 if sg > 0.0 else -90.0, Vector3(1.1, 1.0, 1.0), T, true)
	if not hero.on():
		Art.piece(p, "ik_medallion", c, 0.0, Vector3(0.75, 1.0, 0.75), T)
	for sg in [-1.0, 1.0]:
		Art.lantern(k, p, c + Vector3(sg * 3.7, 5.3, -3.2 * sg), 0.9, 7.0, T)

static func vault(k, p: Node, c: Vector3) -> void:
	# The drowned undercroft of the first settlers: their dead along the dry side, stores by the door.
	Art.prop(k, p, "ik_tomb", c + Vector3(-3.0, 0.02, 6.4), 90.0, 0.8, T)
	Art.prop(k, p, "ik_tomb", c + Vector3(0.6, 0.02, 6.4), 90.0, 0.8, T)
	Art.prop(k, p, "ik_barrel", c + Vector3(8.9, 0.02, 6.8), 0.0, 1.0, T)
	Art.prop(k, p, "ik_barrel", c + Vector3(8.0, 0.02, 7.0), 40.0, 0.9, T)
	Art.prop(k, p, "ik_crate", c + Vector3(8.8, 0.02, 5.6), 20.0, 1.0, T)
	for e in [[Vector3(-5.0, -0.25, -6.6), Vector3(12, 30, 80)], [Vector3(2.0, -0.3, -5.6), Vector3(70, 10, 20)]]:
		var n := Art.piece(p, "ik_tomb", c + e[0], 0.0, Vector3.ONE * 0.75, T, true)
		if n != null:
			n.rotation_degrees = Vector3(6, e[1].y, 5)
	Art.piece(p, "ik_medallion", c + Vector3(0.0, 0.0, 2.6), 0.0, Vector3(0.8, 1.0, 0.8), T)
	for x in [-7.6, 0.0, 7.6]:
		Art.lantern(k, p, c + Vector3(x, 5.6, 2.2), 0.9, 8.0, T)

static func wren(k, p: Node, c: Vector3) -> void:
	# Wren's camp: a bedroll bed, a map table and salvaged stores.
	Art.prop(k, p, "ik_bed_b", c + Vector3(3.2, 0.02, -3.6), 180.0, 0.95, T)
	Art.prop(k, p, "ik_desk_b", c + Vector3(-1.4, 0.02, -4.2), 180.0, 0.95, T)
	Art.prop(k, p, "ik_chair", c + Vector3(-1.4, 0.02, -3.3), 0.0, 1.0, T)
	Art.prop(k, p, "ik_rack", c + Vector3(-3.55, 0.02, 3.2), -90.0, 0.9, T)
	Art.prop(k, p, "ik_sacks", c + Vector3(3.3, 0.02, 4.1), 10.0, 0.9, T)
	Art.prop(k, p, "ik_chest", c + Vector3(-3.3, 0.02, -2.4), -90.0, 1.0, T)
	Art.lantern(k, p, c + Vector3(-0.8, 3.7, -2.6), 1.0, 7.0, T)
	Art.lantern(k, p, c + Vector3(0.8, 3.7, 2.4), 0.7, 6.0, T)
