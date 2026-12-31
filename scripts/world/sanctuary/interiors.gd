extends RefCounted
## Furnishes the Sanctuary's rooms with the interior kit: the hospice ward and its cellar store,
## the Archive's halls, and the Vault of the Seven. Called by the location scripts.

const Art := preload("res://scripts/world/interior_art.gd")
const Court := preload("res://scripts/world/sanctuary/courtyard_art.gd")
const WARM := Color("#ffc182")
const COOL := Color("#9cc4e0")

## Hides boxes the kit replaces; their collision stays.
static func skin(nodes: Array) -> void:
	for n in nodes:
		if n is VisualInstance3D:
			(n as VisualInstance3D).visible = false

static func water(parent: Node, pos: Vector3, size: Vector2, deep: Color, shallow: Color, murk := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = size
	pm.subdivide_width = 24
	pm.subdivide_depth = 24
	mi.mesh = pm
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/indoor_water.gdshader")
	m.set_shader_parameter("deep_col", deep)
	m.set_shader_parameter("shallow_col", shallow)
	m.set_shader_parameter("murk", murk)
	mi.material_override = m
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

# ================================================================== Hospice
static func ward(k, p: Node, c: Vector3) -> void:
	var s := "sanctuary"
	var hero: bool = load("res://scripts/world/hero_set.gd").on()
	for i in range(5):
		var x := -6.0 + i * 2.8
		if hero:   # each bed in its own curtained alcove
			Art.piece(p, "ik_alcove", c + Vector3(x, 0.02, -3.62), 180.0, Vector3(0.93, 1.0, 1.0), s, true)
		Art.prop(k, p, "ik_bed_b" if i in [1, 4] else "ik_bed", c + Vector3(x, 0.02, -3.35), 180.0)
		if i < 4 and not hero:
			Art.prop(k, p, "ik_crate", c + Vector3(x + 1.4, 0.02, -4.1), 0.0, 0.55)
	if hero:   # the common table before the hearth
		Art.piece(p, "ik_long_table", c + Vector3(2.9, 0.02, 0.6), 90.0, Vector3.ONE, s, true)
		k.collider(p, Vector3(1.9, 0.9, 3.2), c + Vector3(2.9, 0.45, 0.6))
	for x in ([] if hero else [-4.6, 3.8]):
		Art.prop(k, p, "ik_screen", c + Vector3(float(x), 0.02, -2.5), 90.0, 0.95)
	Art.prop(k, p, "ik_hearth", c + Vector3(7.05, 0.02, 0.2), 90.0, 0.95)
	Art.prop(k, p, "ik_cabinet", c + Vector3(-7.05, 0.02, 0.2), -90.0, 1.0)
	Art.prop(k, p, "ik_table_med", c + Vector3(-5.2, 0.02, 0.4), 90.0)
	Art.prop(k, p, "ik_rack", c + Vector3(-6.0, 0.02, 4.55), 0.0, 0.9)
	Art.prop(k, p, "ik_chair", c + Vector3(5.0, 0.02, -1.0), -60.0)
	Art.prop(k, p, "ik_chair", c + Vector3(4.9, 0.02, 2.0), -130.0)
	Art.prop(k, p, "ik_desk", c + Vector3(5.6, 0.02, 4.0), 0.0)
	Art.prop(k, p, "ik_barrel", c + Vector3(6.8, 0.02, 2.7), 20.0, 0.8)
	Art.piece(p, "ik_hanging", c + Vector3(-5.6, 3.75, 0.9), 90.0, Vector3.ONE, s)
	Art.piece(p, "ik_hanging", c + Vector3(4.4, 3.8, 3.2), 0.0, Vector3.ONE * 0.85, s)
	# Tie beams carry the ceiling and the lanterns.
	for x in [-5.0, -1.7, 1.7, 5.0]:
		k.box(p, Vector3(0.3, 0.34, 10.0), c + Vector3(x, 4.38, 0.0), Art.mat("ik_wood", s), false)
	for x in [-1.7, 5.0]:
		Art.lantern(k, p, c + Vector3(x, 4.2, -1.2), 0.9, 7.5)

static func cellar(k, p: Node, c: Vector3) -> void:
	# An undercroft with a purpose: winter stores along the walls, the still and the ledger.
	Art.prop(k, p, "ik_rack", c + Vector3(-3.4, 0.02, -3.55), 180.0)
	Art.prop(k, p, "ik_rack", c + Vector3(-0.5, 0.02, -3.55), 180.0)
	Art.prop(k, p, "ik_rack", c + Vector3(-4.55, 0.02, 1.4), -90.0)
	var hero = load("res://scripts/world/hero_set.gd")
	if hero.on():
		hero.undercroft(k, p, c)
	Art.prop(k, p, "ik_cabinet", c + Vector3(4.55, 0.02, 0.65 if hero.on() else -0.4), 90.0, 0.95)
	Art.prop(k, p, "ik_table_med", c + Vector3(3.6, 0.02, -3.0), 0.0, 0.9)
	var i := 0
	for e in [[Vector3(4.3, 0, 3.3), 1.0], [Vector3(3.45, 0, 3.45), 0.95], [Vector3(4.35, 0, 2.4), 0.9], [Vector3(-4.3, 0, 3.4), 1.0]]:
		Art.prop(k, p, "ik_barrel", c + e[0] + Vector3(0.0, 0.02, 0.0), i * 47.0, e[1])
		i += 1
	Art.prop(k, p, "ik_sacks", c + Vector3(-3.1, 0.02, 3.35), 12.0)
	Art.prop(k, p, "ik_sacks", c + Vector3(2.3, 0.02, 3.45), 190.0, 0.9)
	Art.prop(k, p, "ik_crate", c + Vector3(-2.0, 0.02, 2.4), 8.0, 0.95)
	Art.prop(k, p, "ik_chest", c + Vector3(-2.0, 0.78, 2.4), 188.0, 0.7)
	for z in [-1.6, 1.0]:
		Art.piece(p, "ik_hanging", c + Vector3(-0.6, 3.05, z), 0.0, Vector3.ONE * 0.8, "sanctuary")
	for x in [-3.4, 0.0, 3.4]:
		k.box(p, Vector3(0.36, 0.34, 8.0), c + Vector3(x, 3.44, 0.0), Art.mat("ik_wood", "sanctuary"), false)
	Art.lantern(k, p, c + Vector3(1.9, 3.5, -0.8), 1.0, 7.0)
	Art.lantern(k, p, c + Vector3(-3.0, 3.5, 0.2), 0.8, 6.0)

# ================================================================== Vault of the Seven
static func vault_of_seven(k, p: Node, c: Vector3) -> void:
	Art.piece(p, "ik_medallion", c + Vector3(0.6, 0.0, 0.0), 90.0, Vector3(0.8, 1.0, 0.8), "sanctuary")
	# Seven reliquaries: three along each wall, the Seventh alone at the head of the room.
	for i in range(3):
		for sz in [-1.0, 1.0]:
			Art.prop(k, p, "ik_tomb", c + Vector3(-2.1 + i * 2.35, 0.02, sz * 4.0), 90.0 if sz < 0.0 else -90.0, 0.68)
	Art.prop(k, p, "ik_tomb", c + Vector3(-3.0, 0.02, 0.0), 90.0, 0.8)
	Art.candles(k, p, c + Vector3(-5.1, 0.02, -3.9), 1.1, 7.0)
	Art.candles(k, p, c + Vector3(-5.1, 0.02, 3.9), 1.1, 7.0)
	Art.lantern(k, p, c + Vector3(2.4, 4.2, 0.0), 0.8, 7.0)

# ================================================================== Archive
static func hall(k, p: Node, f: float) -> void:
	var s := "sanctuary"
	# The landing the surface stair arrives on: faced and balustraded like the walls.
	for sx in [-1.0, 1.0]:
		Art.piece(p, "ik_bay", Vector3(sx * 4.0, f, 73.5), 90.0 if sx < 0.0 else -90.0, Vector3(1.25, 4.0 / 6.0, 0.8), s)
		Art.piece(p, "ik_bay", Vector3(sx * 3.05, f, 71.0), 0.0, Vector3(0.5, 4.0 / 6.0, 0.7), s)
		Art.piece(p, "ik_gallery", Vector3(sx * 3.95, f + 4.0, 73.5), 90.0 if sx < 0.0 else -90.0, Vector3(1.25, 1.0, 0.6), s, true)
		Art.prop(k, p, "ik_desk" if sx > 0.0 else "ik_desk_b", Vector3(sx * 6.2, f + 0.02, 70.6), 90.0 * sx)
		Art.prop(k, p, "ik_chair", Vector3(sx * 5.2, f + 0.02, 70.4), 90.0 * sx + 180.0)
		Art.prop(k, p, "ik_rack", Vector3(sx * 7.45, f + 0.02, 74.0), 90.0 * sx)
		Art.lantern(k, p, Vector3(sx * 5.4, f + 5.6, 70.0), 0.8, 7.5)
	Art.piece(p, "ik_medallion", Vector3(0.0, f, 62.6), 0.0, Vector3(0.62, 1.0, 0.62), s)
	Art.prop(k, p, "ik_crate", Vector3(6.6, f + 0.02, 65.6), 14.0, 0.9)

static func gallery(k, p: Node, f: float, water_root: Node) -> void:
	var s := "sanctuary"
	var fl := f - 1.5
	water(water_root, Vector3(22.7, f - 0.12, 67.0), Vector2(15.4, 13.9), Color("#06222a"), Color("#2f7f7c"))
	# What the flood took: fallen cases, jars, chests and the water main that failed.
	for e in [["ik_rack", Vector3(24.6, fl + 0.5, 64.4), Vector3(-72, 24, 0)], ["ik_rack", Vector3(20.6, fl + 0.05, 73.2), Vector3(-9, 0, 0)], ["ik_desk", Vector3(19.4, fl + 0.12, 66.4), Vector3(14, 70, 8)],
			["ik_chair", Vector3(21.8, fl + 0.3, 68.8), Vector3(86, 30, 0)], ["ik_chest", Vector3(24.8, fl, 69.6), Vector3(0, 40, 7)], ["ik_barrel", Vector3(22.6, f - 0.62, 65.2), Vector3(82, 15, 0)],
			["ik_crate", Vector3(18.6, f - 0.72, 62.4), Vector3(9, 32, 6)], ["ik_ladder", Vector3(23.6, fl + 0.1, 73.6), Vector3(16, 4, 0)]]:
		var n := Art.piece(p, e[0], e[1], 0.0, Vector3.ONE, s)
		if n != null:
			n.rotation_degrees = e[2]
	for x in [18.0, 22.0, 26.0]:
		Art.piece(p, "ik_pipe", Vector3(x, f + 1.0, 60.75), 0.0, Vector3(1.0, 0.8, 0.8), s)
	Art.piece(p, "ik_gear", Vector3(28.9, f + 2.6, 66.5), 90.0, Vector3.ONE * 0.8, s)
	for i in range(4):
		var pos := Vector3(18.0 + i * 3.5, fl, 63.0 + (i % 2) * 7.0)
		Art.piece(p, "ik_column", pos, 0.0, Vector3(1.25, 6.1 / 6.0, 1.25), s, true)
	for e in [[61.75, 0.875], [65.25, 0.875], [68.4, 0.7], [73.1, 0.45]]:      # open at the steps down
		Art.piece(p, "ik_gallery", Vector3(14.75, f, e[0]), -90.0, Vector3(e[1], 0.95, 0.7), s, true)
	Art.lantern(k, p, Vector3(12.2, f + 5.0, 70.4), 0.9, 8.0)
	k.light(p, Vector3(22.0, f + 1.4, 68.5), Color("#5fd0c8"), 0.9, 10.0)
	k.light(p, Vector3(27.0, f + 2.4, 71.5), WARM, 0.8, 6.0)

static func stacks(k, p: Node, f: float) -> void:
	var s := "sanctuary"
	# The gallery along the north wall, its ladders, and tall wall cases under and over it.
	for i in range(7):
		Art.piece(p, "ik_gallery", Vector3(-13.0 + i * 4.0, f + 4.0, 43.1), 180.0, Vector3(1.0, 1.0, 0.8), s, true)
	for x in [-9.5, 6.0]:
		var l := Art.piece(p, "ik_ladder", Vector3(x, f, 43.95 + 0.95), 0.0, Vector3.ONE, s, true)
		if l != null:
			l.rotation_degrees.x = -9.0
	for x in [-6.5, 11.0]:
		var l2 := Art.piece(p, "ik_ladder", Vector3(x, f, 52.0 + 0.98), 0.0, Vector3(1, 0.98, 1), s, true)
		if l2 != null:
			l2.rotation_degrees.x = -7.0
	var seed := 90
	for x0 in [-13.5, -7.0, 0.5, 7.0]:
		k.bookcase(p, x0, x0 + 5.0, 40.55, f + 4.0, 3.2, 0.55, seed)
		seed += 3
	# Reading room in the south-west and a chart table in the south-east.
	for e in [[Vector3(-8.4, 0, 55.2), 0.0], [Vector3(-11.4, 0, 55.2), 180.0]]:
		Art.prop(k, p, "ik_desk", Vector3(0, f + 0.02, 0) + e[0], e[1])
		Art.prop(k, p, "ik_chair", Vector3(0, f + 0.02, 0) + e[0] + Vector3(0, 0, 0.75), 0.0)
	Art.prop(k, p, "ik_desk_b", Vector3(7.0, f + 0.02, 55.4), 0.0, 1.1)
	Art.prop(k, p, "ik_chair", Vector3(7.2, f + 0.02, 56.3), 10.0)
	Art.prop(k, p, "ik_chest", Vector3(15.2, f + 0.02, 55.0), 90.0)
	Art.lantern(k, p, Vector3(-9.8, f + 5.2, 55.0), 1.1, 8.0)
	Art.lantern(k, p, Vector3(7.0, f + 5.2, 55.2), 1.1, 8.0)
	Art.lantern(k, p, Vector3(-4.5, f + 6.6, 41.9), 0.7, 7.0)
	Art.lantern(k, p, Vector3(8.5, f + 6.6, 41.9), 0.7, 7.0)
	Art.candles(k, p, Vector3(-3.6, f + 0.02, 56.6), 0.7, 6.0)

## The Counterweight engine: three great wheels on the north-east wall geared to the gate's chain.
static func engine(k, p: Node, f: float) -> Array:
	var s := "sanctuary"
	var wheels: Array = []
	for e in [[Vector3(-31.55, f + 3.7, 51.6), -90.0, 1.35, 1.0], [Vector3(-31.45, f + 5.3, 48.4), -90.0, 0.9, -1.5], [Vector3(-31.5, f + 1.85, 48.2), -90.0, 0.85, -1.6], [Vector3(-26.0, f + 6.2, 44.35), 180.0, 0.7, 1.0], [Vector3(-23.6, f + 6.4, 44.35), 180.0, 0.62, -1.13]]:
		var g := Art.piece(p, "ik_gear", e[0], e[1], Vector3.ONE * float(e[2]), s, true)
		if g != null:
			wheels.append([g, float(e[3])])
	Art.piece(p, "ik_cage", Vector3(-24.0, f + 0.5, 49.0), 0.0, Vector3(1.12, 1.0, 1.12), s, true)
	k.cyl(p, 0.05, 0.05, 3.0, Vector3(-24.0, f + 5.9, 49.0), Art.mat("ik_metal", s), false, 8)
	k.box(p, Vector3(14.0, 0.36, 0.36), Vector3(-25.0, f + 6.0, 49.0), Art.mat("ik_wood", s), false)
	Art.piece(p, "ik_medallion", Vector3(-24.0, f, 49.0), 0.0, Vector3(0.62, 1.0, 0.62), s)
	Art.prop(k, p, "ik_rack", Vector3(-19.2, f + 0.02, 54.4), 90.0, 0.9)
	Art.prop(k, p, "ik_chest", Vector3(-19.4, f + 0.02, 46.6), 90.0)
	Art.lantern(k, p, Vector3(-28.4, f + 5.6, 52.6), 1.0, 8.0)
	k.light(p, Vector3(-29.8, f + 3.6, 49.6), Color("#ffb060"), 1.0, 6.0)
	return wheels

static func records(k, p: Node, f: float) -> void:
	# The hidden room: the only shelves the Order meant nobody to read.
	k.bookcase(p, -55.4, -47.6, 24.6, f, 3.6, 0.8, 301)
	k.bookcase(p, -55.4, -47.6, 31.4, f, 3.6, 0.8, 317)
	Art.prop(k, p, "ik_cabinet", Vector3(-55.55, f + 0.02, 28.0), -90.0, 0.9)
	Art.prop(k, p, "ik_desk_b", Vector3(-52.4, f + 0.02, 30.1), 180.0, 0.85)
	Art.prop(k, p, "ik_chair", Vector3(-52.6, f + 0.02, 29.2), 0.0)
	Art.prop(k, p, "ik_chest", Vector3(-49.0, f + 0.02, 30.55), 0.0, 0.95)
	Art.piece(p, "ik_medallion", Vector3(-50.4, f, 28.0), 0.0, Vector3(0.42, 1.0, 0.42), "sanctuary")
	Art.candles(k, p, Vector3(-54.6, f + 0.02, 26.0), 1.1, 6.5)
	Art.lantern(k, p, Vector3(-49.6, f + 4.0, 28.0), 0.9, 7.0)

static func rest(k, p: Node, f: float) -> void:
	Art.prop(k, p, "ik_tomb", Vector3(-20.6, f + 0.02, 20.4), 0.0, 0.95)
	Art.prop(k, p, "ik_tomb", Vector3(-11.4, f + 0.02, 21.2), 0.0, 0.95)
	Art.candles(k, p, Vector3(-18.4, f + 0.02, 15.0), 0.9, 6.0)
	Art.candles(k, p, Vector3(-13.6, f + 0.02, 15.0), 0.9, 6.0)
	Art.piece(p, "ik_medallion", Vector3(-16.0, f, 21.0), 0.0, Vector3(0.9, 1.0, 0.9), "sanctuary")

static func bells(k, p: Node, f: float) -> void:
	for i in range(8):
		Art.piece(p, "ik_column", Vector3(-41.8 - 1.3 + i * 2.6, f, 21.2), 0.0, Vector3(0.8, 7.0 / 6.0, 0.8), "sanctuary", true)
	Art.candles(k, p, Vector3(-43.0, f + 0.02, 36.6), 0.8, 7.0)

## The Vigil tablet's frame: carved shafts at its sides, a gabled head and candles at its foot.
static func tablet(k, p: Node, base: Vector3, w: float, h: float) -> void:
	for sx in [-1.0, 1.0]:
		Art.piece(p, "ik_column", base + Vector3(sx * (w * 0.5 + 0.55), 0.0, -0.35), 0.0, Vector3(0.9, (h + 1.4) / 6.0, 0.9), "sanctuary", true)
		Art.candles(k, p, base + Vector3(sx * (w * 0.5 + 0.2), 0.02, -1.9), 0.9, 7.0)
	Art.piece(p, "ik_lunette", base + Vector3(0.0, h + 1.4, 0.0), 0.0, Vector3((w + 1.6) / 10.0, 0.85, 1.3), "sanctuary", true)

## A jagged branching crack, flat on the floor, w by d metres.
static func crack_mesh(w: float, d: float) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for branch in range(9):
		var at := Vector2(-w * 0.5, 0.0) if branch == 0 else Vector2(rng.randf_range(-w * 0.42, w * 0.38), rng.randf_range(-0.12, 0.12))
		var dir := Vector2(1.0, 0.0) if branch == 0 else Vector2(rng.randf_range(-0.7, 0.9), 1.0 if branch % 2 else -1.0).normalized()
		var steps := 16 if branch == 0 else 4
		var wide := 0.13 if branch == 0 else 0.07
		var prev_l := at
		var prev_r := at
		for i in range(1, steps + 1):
			var t := float(i) / float(steps)
			at += dir * (w / 16.0 if branch == 0 else d * 0.5 / 4.0)
			var c := at + Vector2(-dir.y, dir.x) * rng.randf_range(-0.16, 0.16)
			var hw := wide * sin(PI * t) if branch == 0 else wide * (1.0 - t)
			hw = maxf(hw * rng.randf_range(0.6, 1.4), 0.004)
			var n := Vector2(-dir.y, dir.x) * hw
			for q in [prev_l, prev_r, c + n, prev_r, c - n, c + n]:
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(q.x, 0.02, q.y))
			prev_l = c + n
			prev_r = c - n
	var mesh := st.commit()
	return mesh
