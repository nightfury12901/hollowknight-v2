extends RefCounted
## Hero landmarks of the second environment overhaul (tools/blender/build_hero_set.py): the pieces
## that give each main location its own silhouette and focal point. Locations call these in place of
## the older centrepiece; interactions, puzzles and routes stay where they were.
## `--no-hero-set` (or any older rollback flag) brings the previous scenery back.

const Interior := preload("res://scripts/world/interior_art.gd")
const Land := preload("res://scripts/world/region_landmarks.gd")
const Court := preload("res://scripts/world/sanctuary/courtyard_art.gd")
const O := "order"

static var _on := -1

static func on() -> bool:
	if _on < 0:
		_on = 1 if Land.on() and ResourceLoader.exists(Land.DIR + "rl_dais.glb") and not OS.get_cmdline_user_args().has("--no-hero-set") else 0
	return _on == 1

## Convex walk surface under stepped rounds: rings of [radius, height].
static func mound(parent: Node, c: Vector3, rings: Array) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var hull := ConvexPolygonShape3D.new()
	var pts := PackedVector3Array()
	for e in rings:
		for i in range(28):
			var a := TAU * i / 28.0
			pts.append(Vector3(cos(a) * float(e[0]), float(e[1]), sin(a) * float(e[0])))
	hull.points = pts
	cs.shape = hull
	body.add_child(cs)
	body.position = c
	parent.add_child(body)

# ================================================================== Guardian's Sanctum
static func sanctum_floor(k, p: Node, c: Vector3) -> void:
	Land.put(p, "rl_dais", c, 180.0, Vector3.ONE, O, 60.0)
	mound(p, c, [[7.5, -0.4], [7.5, 0.0], [5.4, 0.45]])
	# The Order's crown hangs above the oath floor and holds the room's one sacred light.
	Land.put(p, "rl_crown", c + Vector3(0.0, 8.4, 0.0), 12.0, Vector3.ONE * 1.25, O, 60.0)
	for i in [0, 2, 5]:
		var a: float = TAU * i / 7.0 + deg_to_rad(12.0)
		k.cyl(p, 0.025, 0.025, 7.0, c + Vector3(sin(a) * 0.3, 15.4, -cos(a) * 0.3), Interior.mat("ik_iron", O), false, 5)
	k.light(p, c + Vector3(0.0, 8.2, 0.0), Color("#ffe2ae"), 2.0, 9.0)

static func founder_stone(k, p: Node, i: int, pos: Vector3, face: float) -> void:
	var stone := Land.put(p, "rl_blade_%d" % i, pos, face + 180.0, Vector3.ONE * 1.12, O, 60.0)
	if stone != null:      # the plinth's collider is waist high: without this the lens goes into the stone above it
		load("res://scripts/world/sanctuary/monuments.gd")._add_camera_hull(stone)
	var f := Basis(Vector3.UP, deg_to_rad(face))
	for sx in [-1.0, 1.0]:
		Interior.piece(p, "ik_candelabrum", pos + f * Vector3(sx * 1.75, 0.0, 0.35), sx * 20.0, Vector3.ONE * 0.8, "sanctuary")

# ================================================================== Ruined Courtyard
static func courtyard(k, p: Node, c: Vector3) -> void:
	# The seven-blade sun crowns the monument and faces the north gate.
	Land.put(p, "rl_sunburst", c + Vector3(0.0, 11.6, -0.2), 0.0, Vector3.ONE * 1.25, O)
	Land.put(p, "rl_ring_channel", c + Vector3(0.0, k.gy(c.x, c.z - 8.5) + 0.05, 0.0), 0.0, Vector3.ONE, O, 70.0)
	Court.pool(p, c + Vector3(0.0, k.gy(c.x, c.z - 8.5) + 0.13, 0.0), 9.1, "#8fc4c4", "#2f6f7c", 0.5)
	# Founders' stones: two stand at the shoulders of the court, the Seventh's lies broken.
	for e in [[1, Vector3(-19.5, 0, 9.5), 60.0], [4, Vector3(-27.0, 0, -8.5), 90.0]]:
		var q: Vector3 = k.seat(e[1], -0.25)
		Land.put(p, "rl_blade_%d" % e[0], q, e[2] + 180.0, Vector3.ONE * 0.95, O)
		k.collider(p, Vector3(2.4, 6.0, 2.0), q + Vector3(0, 3, 0), Vector3(0, e[2], 0))
	var fall := Land.put(p, "rl_blade_6", k.seat(Vector3(14.5, 0, -20.0), 0.55), 0.0, Vector3.ONE * 0.9, O)
	if fall != null:
		fall.rotation_degrees = Vector3(-86.0, 35.0, 4.0)
		k.collider(p, Vector3(1.6, 1.4, 6.0), k.seat(Vector3(14.5, 0, -20.0), 0.6) + Basis(Vector3.UP, deg_to_rad(35.0)) * Vector3(0, 0, -3.0), Vector3(0, 35.0, 0))

# ================================================================== the Broken Approach
static func pass_gate(k, p: Node, base: Vector3) -> void:
	Land.put(p, "rl_crown_gate", base, 0.0, Vector3.ONE * 1.22, "pass")
	for sx in [-1.0, 1.0]:
		k.collider(p, Vector3(6.6, 19.0, 6.0), base + Vector3(sx * 9.6, 9.0, 0.0))
		k.collider(p, Vector3(4.2, 11.0, 3.6), base + Vector3(sx * 14.6, 4.5, 0.0))
		k.light(p, base + Vector3(sx * 6.2, 3.4, -4.2), Color("#ffb468"), 1.5, 9.0)
	# What fell from the crown of the arch lies along the banks.
	for e in [["hc_frag_arch", Vector3(-4.4, 0, -5.2), 30.0, 1.3], ["hc_frag_block", Vector3(4.6, 0, -6.4), 70.0, 1.5], ["hc_frag_block", Vector3(5.2, 0, 4.4), 10.0, 1.3], ["hc_frag_drum", Vector3(-4.9, 0, 5.6), 80.0, 1.2], ["hc_frag_arch", Vector3(5.6, 0, 8.6), 200.0, 1.2]]:
		var q: Vector3 = base + e[1]
		q.y = k.gy(q.x, q.z) - 0.2
		Court.piece(p, e[0], q, e[2], e[3])
	for e in [[Vector3(-7.0, 0, -4.2), Vector3(5.0, 1.5, 2.4)], [Vector3(7.4, 0, -4.0), Vector3(4.6, 1.3, 2.2)], [Vector3(-5.4, 0, 3.8), Vector3(3.4, 1.0, 2.2)], [Vector3(6.2, 0, 3.6), Vector3(3.2, 1.1, 2.0)]]:
		var q: Vector3 = base + e[0]
		q.y = k.gy(q.x, q.z) - 0.3
		k.snow_drift(p, q, e[1], 0.0)

# ================================================================== the Woodland Shrine
## A gabled canopy behind the altar, and in it the Growth sign wrought as a tree of gold.
static func woodland_shrine(k, p: Node, alt: Vector3) -> void:
	Land.put(p, "rl_goldshrine", alt + Vector3(-1.0, -0.1, 0.0), -90.0, Vector3.ONE * 0.78, "sanctuary")
	Land.put(p, "rl_goldtree", alt + Vector3(-1.35, 0.75, 0.0), -90.0, Vector3.ONE * 0.72, "sanctuary")
	for s: float in [-1.0, 1.0]:
		k.collider(p, Vector3(1.4, 6.0, 0.9), alt + Vector3(-1.0, 3.0, s * 1.9))
		k.collider(p, Vector3(1.2, 5.0, 0.7), alt + Vector3(-1.0, 2.5, s * 4.05))
		Court.brazier(k, p, alt + Vector3(0.9, 0.0, s * 3.0), 1.0)
		Court.piece(p, "hc_redtree_%d" % (0 if s < 0.0 else 2), k.seat(alt + Vector3(-5.5, 0.0, s * 8.6), -0.2), s * 50.0, 1.15)
	# Closed behind the arches: the gap before the bank trapped Kael and the camera.
	k.collider(p, Vector3(1.4, 7.0, 11.0), alt + Vector3(-2.3, 3.5, 0.0))
	k.light(p, alt + Vector3(-0.2, 3.8, 0.0), Color("#ffc05a"), 2.4, 10.0)

# ================================================================== the Pilgrims' Round
static func pilgrims_round(k, p: Node, c: Vector3) -> void:
	k.cyl(p, 8.3, 8.6, 2.4, c + Vector3(0.0, -1.3, 0.0), Interior.mat("ik_dark", O), false, 40)
	Land.put(p, "rl_round_base", c, 180.0, Vector3.ONE, O)
	mound(p, c, [[9.6, -0.9], [8.5, 0.05], [5.9, 0.42], [1.9, 0.82]])
	var arm := Court.piece(p, "hc_armillary", c + Vector3(0.0, 5.9, 0.0), 0.0, 1.55)
	if arm != null:
		for m in arm.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			for i in mi.mesh.get_surface_count():
				if mi.mesh.surface_get_material(i).resource_name.contains("metal") or mi.mesh.surface_get_material(i).resource_name.contains("bronze") or mi.mesh.surface_get_material(i).resource_name.contains("gold"):
					mi.set_surface_override_material(i, Interior.mat("ik_bronze", O))
	k.collider(p, Vector3(2.4, 4.0, 2.4), c + Vector3(0.0, 2.8, 0.0))
	# Four piers carry the outer ring's bearings; the axis west to the courtyard stays open.
	for d in [48.0, 132.0, 228.0, 312.0]:
		var a := deg_to_rad(d)
		var dir := Vector3(cos(a), 0.0, sin(a))
		var q := c + dir * 7.9
		Land.put(p, "rl_pylon", q, Land.facing(-dir), Vector3.ONE, O)
		k.collider(p, Vector3(2.0, 6.0, 2.4), q + Vector3(0, 3, 0), Vector3(0, Land.facing(-dir), 0))
	# The drive: gear trains in their stone cases at the head of the north and south tracks.
	for d in [90.0, 270.0]:
		var a := deg_to_rad(d)
		var q := c + Vector3(cos(a), 0.0, sin(a)) * 6.9 + Vector3(0, 0.25, 0)
		Land.put(p, "rl_housing", q, 0.0, Vector3(1.0, 1.0, 0.9), O)
		k.collider(p, Vector3(3.4, 2.6, 1.8), q + Vector3(0, 1.2, 0))

# ================================================================== the Seal Chamber
static func seal_mount(k, p: Node, i: int, at: Vector3) -> void:
	Land.put(p, "rl_seal_housing", at, [0.0, 30.0, 0.0][i], Vector3.ONE * 1.2, "vareth", 60.0)
	# Each seal has its own works: a drive wheel, a carved collar, a counterweight.
	if i == 0:
		var g := Interior.piece(p, "ik_gear", at + Vector3(-1.75, 1.0, 1.1), 0.0, Vector3.ONE * 0.55, "vareth", true)
		if g != null:
			g.rotation_degrees = Vector3(90, 0, 0)
	elif i == 2:
		Interior.piece(p, "ik_weight", at + Vector3(1.9, 0.0, -1.5), 0.0, Vector3.ONE * 0.6, "vareth", true)

static func seal_wall(k, p: Node, c: Vector3) -> void:
	Land.put(p, "rl_dial_frame", c + Vector3(0.0, -0.62, -6.95), 180.0, Vector3.ONE * 1.15, "vareth", 60.0)
	Interior.piece(p, "ik_medallion", c + Vector3(0.0, 0.0, 1.6), 0.0, Vector3(0.95, 1.0, 0.95), "vareth")

# ================================================================== the Northern Watchtower
static func watchtower(k, p: Node, c: Vector3) -> void:
	Land.put(p, "rl_watchtower", c, 0.0, Vector3.ONE, "pass")
	k.collider(p, Vector3(3.2, 18.0, 3.2), c + Vector3(-4.75, 8.0, -4.75))
	for e in [Vector2(4.6, 4.6), Vector2(4.6, -4.6)]:
		k.collider(p, Vector3(1.7, 12.0, 1.7), c + Vector3(e.x, 5.0, e.y))
	for e in [[Vector3(0, 0, 4.45), Vector3(9.6, 13.0, 0.7)], [Vector3(0, 0, -4.45), Vector3(9.6, 13.0, 0.7)], [Vector3(-4.45, 0, 0), Vector3(0.7, 13.0, 9.6)]]:
		k.collider(p, e[1], c + e[0] + Vector3(0, 6.3, 0))      # the thick shell: the camera must not slip inside it
	# The outside stair on the south wall can be climbed to its walled-up door.
	var rise := 5.2
	var run := 7.4
	var ang := atan2(rise, run)
	k.collider(p, Vector3(sqrt(run * run + rise * rise), 0.4, 1.8), c + Vector3(0.9, rise * 0.5, 5.55) - Vector3(sin(ang), cos(ang), 0.0) * 0.2, Vector3(0.0, 0.0, -rad_to_deg(ang)))
	k.collider(p, Vector3(2.0, 5.2, 1.9), c + Vector3(-3.75, 2.6, 5.55))
	k.collider(p, Vector3(9.4, 0.9, 0.2), c + Vector3(0.4, 3.6, 6.45), Vector3(0.0, 0.0, -rad_to_deg(ang)))
	for sz in [-1.0, 1.0]:
		Court.banner(p, c + Vector3(6.05, 7.3, sz * 2.75), 90.0, 1.1, 4.2, sz * 3.0 + 5.0)
	k.light(p, c + Vector3(5.6, 3.2, 0.0), Color("#ffb468"), 1.3, 8.0)
	for e in [[Vector3(-5.0, 0, 2.0), Vector3(2.4, 1.1, 3.0)], [Vector3(1.5, 0, -5.6), Vector3(3.4, 1.0, 1.9)], [Vector3(-1.5, 0, 7.2), Vector3(3.0, 0.8, 1.7)]]:
		k.snow_drift(p, k.seat(c + e[0], -0.3), e[1], 0.0)
	for e in [["hc_frag_block", Vector3(7.4, 0, 5.8), 20.0], ["hc_frag_arch", Vector3(6.6, 0, 7.6), 130.0], ["hc_frag_drum", Vector3(8.6, 0, 4.2), 60.0]]:
		Court.piece(p, e[0], k.seat(c + e[1], -0.15), e[2], 1.1)

# ================================================================== Oathkeeper Terrace
static func terrace(k, p: Node, rc: Rect2, y: float) -> void:
	var cz := rc.position.y + rc.size.y * 0.5
	var up := y + 0.48
	for x in [18.2, 22.2, 26.2, 30.2]:
		for z in [rc.position.y + 0.1, rc.end.y - 0.1]:
			Land.put(p, "rl_balustrade", Vector3(x, up, z), 0.0, Vector3.ONE, O, 60.0)
	for sz in [-1.0, 1.0]:
		Land.put(p, "rl_balustrade", Vector3(rc.position.x + 0.1, up, cz + sz * 7.3), 90.0, Vector3.ONE, O, 60.0)
		Land.put(p, "rl_balustrade", Vector3(rc.position.x + 0.1, up, cz + sz * 4.2), 90.0, Vector3(0.55, 1.0, 1.0), O, 60.0)
		k.collider(p, Vector3(0.5, 1.6, 6.3), Vector3(rc.position.x + 0.1, y + 0.8, cz + sz * 6.3))
		k.collider(p, Vector3(rc.size.x, 1.6, 0.5), Vector3(rc.position.x + rc.size.x * 0.5, y + 0.8, cz + sz * (rc.size.y * 0.5 - 0.1)))
	# Seven blade spouts feed a ring basin round the Oathkeeper.
	var c := Vector3(24.0, y + 0.02, cz)
	Land.put(p, "rl_oath_fountain", c, 0.0, Vector3.ONE, O, 70.0)
	Court.pool(p, c + Vector3(0, 0.5, 0), 4.08, "#8fc4c4", "#2f6f7c", 0.5)
	for i in range(7):
		var a := TAU * i / 7.0
		var d := Vector3(sin(a), 0.0, -cos(a))
		var path := PackedVector3Array()
		for j in range(6):
			var t := j / 5.0
			path.append(c + d * lerpf(3.74, 3.98, sqrt(t)) + Vector3.UP * lerpf(1.02, 0.5, t * t))
		Court.fall(p, path, 0.16)
	for i in range(14):
		var a := TAU * i / 14.0
		k.collider(p, Vector3(0.7, 0.8, 1.95), c + Vector3(cos(a) * 4.3, 0.3, sin(a) * 4.3), Vector3(0.0, -rad_to_deg(a), 0.0))
	k.light(p, c + Vector3(-4.4, 1.4, 0.0), Color("#ffc27a"), 1.3, 8.0)
	for e in [[Vector3(20.2, y, rc.position.y + 1.25), 180.0], [Vector3(26.4, y, rc.position.y + 1.25), 180.0], [Vector3(20.2, y, rc.end.y - 1.25), 0.0], [Vector3(25.2, y, rc.end.y - 1.25), 0.0]]:
		Land.put(p, "rl_bench", e[0], e[1], Vector3.ONE, O, 45.0)
		k.collider(p, Vector3(2.2, 0.9, 0.7), (e[0] as Vector3) + Vector3(0, 0.45, 0))
	for sz in [-1.0, 1.0]:
		var q := Vector3(30.9, y, cz + sz * 6.0)
		Land.put(p, "rl_panel", q, 90.0, Vector3.ONE, O, 70.0)
		k.collider(p, Vector3(0.9, 4.0, 5.6), q + Vector3(0, 2, 0))
		var t := q + Vector3(-1.8, 0.0, 0.0)
		Land.put(p, "rl_offering", t, 90.0, Vector3.ONE, O, 45.0)
		k.collider(p, Vector3(1.2, 1.0, 2.2), t + Vector3(0, 0.5, 0))
		k.light(p, t + Vector3(-0.5, 1.7, 0.0), Color("#ffb868"), 0.9, 5.0)

# ================================================================== Hospice cellar
static func undercroft(k, p: Node, c: Vector3) -> void:
	Interior.piece(p, "ik_cellar_arch", c + Vector3(0.0, 0.0, -1.05), 0.0, Vector3(1.0, 0.86, 1.0), O, true)
	for x in [-1.75, 1.75]:
		k.collider(p, Vector3(0.75, 3.0, 0.75), c + Vector3(x, 1.5, -1.05))
	# A drain down the middle of the floor carries the damp to a grate by the north wall.
	k.box(p, Vector3(0.46, 0.03, 7.6), c + Vector3(0.0, 0.012, 0.0), Interior.mat("ik_dark", O), false)
	load("res://scripts/world/sanctuary/interiors.gd").water(p, c + Vector3(0.0, 0.036, 0.0), Vector2(0.4, 7.5), Color("#1d2a2c"), Color("#4a5c58"), 0.8)
	for sx in [-1.0, 1.0]:
		k.box(p, Vector3(0.14, 0.07, 7.6), c + Vector3(sx * 0.27, 0.03, 0.0), Interior.mat("ik_stone", O), false)

# ================================================================== the Forgotten Archives
static func archives(k, p: Node, c: Vector3) -> void:
	var t := "vareth"
	var q := c + Vector3(0.3, 0.02, -1.75)
	Interior.piece(p, "ik_reading_table", q, 0.0, Vector3.ONE * 0.86, t, true)
	k.collider(p, Vector3(2.3, 0.9, 2.3), q + Vector3(0, 0.45, 0))
	# The settlers' orrery turns above it: the room's one bright thing.
	Court.piece(p, "hc_armillary", c + Vector3(0.3, 3.5, -1.75), 20.0, 0.34)
	k.light(p, c + Vector3(0.3, 2.5, -1.7), Color("#ffce86"), 1.5, 5.0)
	for e in [[Vector3(1.6, 0.02, -3.85), 180.0], [Vector3(-2.3, 0.02, 3.85), 0.0], [Vector3(3.95, 0.02, 3.9), 0.0]]:
		Interior.piece(p, "ik_scroll_case", c + e[0], e[1], Vector3.ONE, t, true)
		k.collider(p, Vector3(1.8, 4.0, 0.8), c + e[0] + Vector3(0.0, 2.0, 0.35 if e[1] > 90.0 else -0.35))
	Interior.piece(p, "ik_case_fallen", c + Vector3(-3.3, 0.02, -1.9), 70.0, Vector3.ONE * 0.8, t, true)
	k.collider(p, Vector3(1.3, 0.7, 1.7), c + Vector3(-3.7, 0.35, -2.2))
	for e in [[Vector3(-3.95, 0, -3.95), 0.0], [Vector3(-3.95, 0, 3.95), 40.0], [Vector3(3.95, 0, -3.95), 80.0]]:
		Interior.piece(p, "ik_column_v", c + e[0], e[1], Vector3(0.85, 5.0 / 6.0, 0.85), t, true)
	# Stores on the upper shelf, out of the damp.
	for e in [["ik_crate", Vector3(-2.6, 3.62, -3.7), 0.6], ["ik_chest", Vector3(-0.9, 3.62, -3.7), 0.7], ["ik_crate", Vector3(0.4, 3.62, 3.7), 0.55], ["ik_chest", Vector3(2.0, 3.62, 3.7), 0.7], ["ik_sacks", Vector3(3.0, 3.62, -3.7), 0.6]]:
		Interior.piece(p, e[0], c + e[1], 180.0 if e[1].z < 0.0 else 0.0, Vector3.ONE * float(e[2]), t, true)
	# The far door, toward the chasm, is the lit one.
	for sz in [-1.0, 1.0]:
		Interior.piece(p, "ik_candelabrum", c + Vector3(4.4, 0.02, sz * 2.3), 0.0, Vector3.ONE * 0.9, t)
	k.light(p, c + Vector3(4.0, 2.4, 0.0), Color("#ffb868"), 1.3, 5.5)

# ================================================================== the Heartwood Shaft
static func shaft(k, p: Node, c: Vector3) -> void:
	var t := "vareth"
	for y in [6.5, 9.9]:
		Land.put(p, "rl_balcony_ring", c + Vector3(0.0, y, 0.0), 0.0 if y < 7.0 else 90.0, Vector3.ONE, t, 60.0)
	Land.put(p, "rl_shaft_well", c + Vector3(0, 0.01, 0), 0.0, Vector3.ONE, t, 60.0)
	mound(p, c, [[2.7, -0.2], [2.65, 0.0], [2.0, 0.24]])
	Court.pool(p, c + Vector3(0, 0.15, 0), 1.42, "#7fe8d0", "#1c8a80", 0.35)
	# Sap lines climb the corners from the basin to both balconies.
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var q := c + Vector3(sx * 4.0, 6.0, sz * 4.0)
			k.box(p, Vector3(0.2, 12.0, 0.2), q, Interior.mat("ik_metal", t), false, Vector3(0, 45, 0))
			k.box(p, Vector3(0.07, 11.6, 0.07), q - Vector3(sx, 0.0, sz) * 0.09, Interior.mat("ik_rune", t), false, Vector3(0, 45, 0))
	k.light(p, c + Vector3(0, 1.3, 0), Color("#5fe8c4"), 1.6, 7.0)
	k.light(p, c + Vector3(0, 8.2, 0), Color("#ffcf8a"), 1.6, 8.0)
