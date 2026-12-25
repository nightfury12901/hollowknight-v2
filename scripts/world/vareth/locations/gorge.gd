extends Node3D
## 1. The Root-Cut Gorge: Lower Falls. The Ancient Way's far door opens onto a wet gorge floor;
## the old road descends west between root-split walls to the Verdant Approach.
## Teaches route-reading: climbable roots carry pale bark scars; a rockfall blocks the road and
## the way round is up a scarred root, along a ledge and down a fallen trunk.

const Monuments := preload("res://scripts/world/sanctuary/monuments.gd")

var r
var k
var g
var v

const EXIT := Vector2(-151.0, -12.0)
var floor_y := 3.6
var threshold_ring: Node3D

func shape_terrain(t) -> void:
	# Match the tunnel floor exactly, so the far door opens onto level ground.
	var west = g.region.location("West") if g.region != null else null
	if west != null:
		floor_y = float(west.get("way_top")) - float(west.get("WAY_DROP"))
	t.flatten(Vector2(-154.0, -12.0), 5.0, floor_y, 5.0)
	# H1: a slot cut into the north wall behind the falls, for the hidden cave.
	cave_y = t.height_at(-171.5, -27.6)
	# The pool shelf, levelled out to a sheer step above the road: a scarred root climbs it (H1 route).
	for z in [-21.6, -23.6, -25.4, -27.2, -29.0]:
		t.flatten(Vector2(-171.4, z), 2.4 if z < -23.0 else 1.0, cave_y, 0.5)
	for z in [-31.6, -33.6, -35.4]:
		t.flatten(Vector2(-171.0, z), 2.0, cave_y, 0.8)

var cave_y := 0.0

func build() -> void:
	r.add_zone("The Root-Cut Gorge: Lower Falls", Vector3(-200, -20, -40), Vector3(-150, 60, 16), "zone.vareth.gorge")
	_exit_pad()
	_walls()
	_falls()
	_falls_cave()
	_road_and_rockfall()
	_bridge_remains()
	_markers_and_equipment()
	_threshold_marker()
	v.forest(Vector2(-205, -40), Vector2(-150, -30), 9.0, {"broadleaf_mid_a": 2, "broadleaf_young": 2, "broadleaf_mid_b": 1})
	v.forest(Vector2(-205, 6), Vector2(-150, 18), 9.0, {"broadleaf_mid_a": 2, "broadleaf_young": 2, "broadleaf_mid_b": 1})
	v.cover(Vector2(-200, -26), Vector2(-156, 4), 7.0, {"lady_fern": 5, "icelandic_moss_clusters": 3, "nordic_forest_ground_patch_root": 2, "lichen_rock": 2, "small_granite_rock": 2})

func _exit_pad() -> void:
	var p := Vector3(EXIT.x, floor_y, EXIT.y)
	v.clear(Vector2(-155, -12), 6.0)
	k.box(self, Vector3(6.0, 1.0, 7.0), p + Vector3(-1.5, -0.5, 0.0), k.m("paving"))
	# The far door's outer frame: Order stone swallowed by roots, the first sight of Vareth.
	var frame: Array = []
	for side in [-1.0, 1.0]:
		frame.append(k.box(self, Vector3(1.6, 9.0, 1.6), p + Vector3(0.4, 4.5, side * 3.3), k.m("granite_dark")))
		v.root(self, "tangle", p + Vector3(-0.6, 0.0, side * 3.6), side * 40.0, 0.7)
	frame.append(k.box(self, Vector3(1.8, 1.6, 8.4), p + Vector3(0.4, 9.4, 0.0), k.m("granite_dark")))
	# Region pass 4: the frame is the Order's carved gate arch (the boxes stay as colliders).
	if v.has_region_piece("vr_abut_pier") and Monuments.SR("arch"):
		if Monuments.place(self, "arch", p + Vector3(0.4, 0.0, 0.0), 90.0, 0.82) != null:
			for f in frame:
				(f as MeshInstance3D).visible = false
	if not load("res://scripts/world/region_landmarks.gd").on():   # flat scan cards: they hung in the open doorway as brown panels
		v.mega(self, "ancient_temple_jungle_roots", p + Vector3(-0.4, 4.0, -3.4), 90.0, 3.4, Vector3(-90.0, 0.0, 0.0))
		v.mega(self, "ancient_temple_jungle_roots", p + Vector3(-0.4, 6.5, 2.6), -80.0, 3.0, Vector3(-90.0, 0.0, 0.0))
	r.waystone(self, p + Vector3(-5.0, 0.0, 4.0), 120.0, "The Lower Falls")

func _walls() -> void:
	# Scanned outcrops and cliff faces dress the terrain walls (no extra collision: terrain owns it).
	var spots := [
		[Vector3(-160, 0, -26), 30.0, 4.5], [Vector3(-168, 0, 3), -160.0, 5.0], [Vector3(-180, 0, -24), 10.0, 5.5],
		[Vector3(-186, 0, 6), 190.0, 4.0], [Vector3(-195, 0, -20), 60.0, 4.8], [Vector3(-157, 0, 2), -120.0, 3.6],
	]
	for s in spots:
		var pos: Vector3 = s[0]
		pos.y = v.terrain.height_at(pos.x, pos.z) - 1.5
		v.scan_static("mossy_rock_formation", pos, s[1], s[2])
	for c in [[Vector3(-172, 0, -32), 10.0, 1.4], [Vector3(-190, 0, 12), 200.0, 1.3], [Vector3(-162, 0, 14), 160.0, 1.1]]:
		var cp: Vector3 = c[0]
		cp.y = v.terrain.height_at(cp.x, cp.z) - 4.0
		v.scan_static("massive_nordic_coastal_cliff", cp, c[1], c[2], 260.0)
	# Roots pouring down the walls, split stone pushed apart from inside.
	for rp in [[Vector3(-163, 0, -21), 20.0], [Vector3(-183, 0, -18), -10.0], [Vector3(-176, 0, 1), 180.0]]:
		var q: Vector3 = rp[0]
		q.y = v.terrain.height_at(q.x, q.z)
		v.root(self, "tangle", q, rp[1], 1.3)
	# The great root arch across the gorge: the first thing that makes Kael feel small.
	var ap := Vector3(-168.0, v.terrain.height_at(-168.0, -12.5) - 0.5, -12.5)
	v.root(self, "arch", ap, 90.0 + 8.0, 1.9)
	v.tree("elder_beech", -170.0, -27.5, 0.55, 0.3)
	v.tree("broadleaf_giant_a", -184.0, 4.5, 0.7)

func _falls() -> void:
	# The falls drop from a notch in the north wall into a pool, then run down the gorge as the stream.
	var top := Vector3(-171.0, v.terrain.height_at(-171.0, -33.0) + 0.2, -30.5)
	var pool_y: float = v.terrain.height_at(-172.0, -26.0)
	v.waterfall(self, top, pool_y, 3.2, 0.0)
	v.water_plane(self, Vector3(-171.5, pool_y + 0.45, -25.0), Vector2(7.0, 5.0), Vector2(0.0, 1.0), 0.4)
	k.light(self, Vector3(-171.0, pool_y + 3.0, -23.0), Color("#a8e0d0"), 0.5, 10.0)
	for i in range(5):
		if i == 2:
			continue          # the gap: the way into the pool and behind the falls
		var sp := Vector3(-168.0 - i * 1.6, 0.0, -24.0 + i * 0.8)
		sp.y = v.terrain.height_at(sp.x, sp.z)
		v.scan_static("lichen_rock", sp, i * 47.0, 1.1)
	# The stream crosses the road on old stepping slabs.
	for i in range(4):
		var sz := -16.6 + i * 1.3
		var sx := -176.4 + i * 0.25
		k.box(self, Vector3(1.3, 0.5, 1.0), Vector3(sx, v.terrain.height_at(sx, sz) + 0.2, sz), k.m("paving"), true, Vector3(0, i * 13.0, 0))

## H1 (hidden area): a dry chamber behind the falls. The falls hide the mouth; a pale scar on the
## stepping stone at the pool's edge and the falls' gap at its east side are the tells.
func _falls_cave() -> void:
	var c := Vector3(-171.0, cave_y, -34.4)
	k.room(self, c, Vector3(5.0, 3.4, 6.0), v.m("wet_stone"), k.m("rubble"), [{"side": "s", "center": 0.0, "width": 3.2, "height": 2.8}], true, 1.2, v.m("wet_stone"))
	# Cap the slot above the room so it reads as rock from inside and above.
	k.box(self, Vector3(7.4, 8.0, 8.0), c + Vector3(0.0, 3.4 + 4.0 + 1.2, 0.0), v.m("wet_stone"))
	k.box(self, Vector3(1.4, 0.3, 1.1), Vector3(-169.2, cave_y + 0.1, -29.2), v.m("v_scar"), true, Vector3(0, 20, 0))
	v.root(self, "climb", c + Vector3(-2.0, 0.0, -2.4), 40.0, 0.6)
	# The way up: a pale-scarred root from the road to the pool shelf (the gorge's own rule).
	var rb := Vector3(-171.4, 0.0, -19.9)
	rb.y = v.terrain.height_at(rb.x, rb.z)
	v.climb_root(self, rb, cave_y, Vector3(0.0, 0.0, -1.0), "the scarred root by the falls")
	v.cache(self, c + Vector3(1.2, 0.0, -2.0), 200.0, "v_falls_cave", {"material.root_resin": 2, "consumable.ember_draught": 1}, 50, "a warden's oilskin bundle")
	k.light(self, c + Vector3(0.0, 2.4, 0.0), Color("#a8e0d0"), 0.6, 7.0)
	r.add_zone("The Root-Cut Gorge: Lower Falls / cave", c + Vector3(-2.5, -1, -3), c + Vector3(2.5, 3.5, 3), "vareth.secret.falls_cave")

func _road_and_rockfall() -> void:
	# A rockfall chokes the road at x -186; the way round is up the scarred root on the south wall.
	var rf := Vector3(-187.0, v.terrain.height_at(-187.0, -7.0), -7.0)
	k.rockfall(self, rf, 11.0, 6.0, 4.0, 80.0, k.m("rubble"), 17)
	k.collider(self, Vector3(4.0, 6.0, 12.0), rf + Vector3(0.0, 3.0, 0.0), Vector3(0, -10.0, 0))
	for i in range(4):
		v.scan_static("mossy_rock_formation", rf + Vector3(randf_range(-2, 2), -0.6, -5.0 + i * 3.2), i * 70.0, 1.8)
	# Ledge along the south wall: up the climbing root, along, then down a fallen trunk.
	var base := Vector3(-181.0, v.terrain.height_at(-181.0, -1.5), -1.5)
	var ledge_y := base.y + 4.6
	v.climb_root(self, base, ledge_y, Vector3(0, 0, 1), "the scarred root")
	k.box(self, Vector3(12.0, 1.2, 3.2), Vector3(-187.0, ledge_y - 0.6, 0.6), k.m("granite_dark"))
	v.scan_static("mossy_rock_formation", Vector3(-187.0, ledge_y - 3.4, 1.4), 92.0, 2.6)
	var drop := Vector3(-193.5, v.terrain.height_at(-193.5, -0.5), -0.5)
	v.mega(self, "large_fallen_tree", Vector3(-194.0, drop.y + 1.6, -0.2), 100.0, 1.2, Vector3(0, 0, -22.0))
	k.collider(self, Vector3(1.6, 0.8, 6.8), Vector3(-194.0, drop.y + 2.3, -0.2), Vector3(0, 100.0, -22.0))
	r.mantle(self, Vector3(-192.0, ledge_y, 0.4), Vector3(-194.0, ledge_y - 0.5, 0.0), drop, "down the fallen trunk")
	r.add_zone("The Root-Cut Gorge: Lower Falls / ledge", Vector3(-194, ledge_y - 2, -2), Vector3(-180, ledge_y + 4, 3), "vareth.gorge.ledge")

func _bridge_remains() -> void:
	# An ancient span once crossed the gorge high above the road; both abutments stand, the middle fell.
	var y_n: float = v.terrain.height_at(-176.0, -26.0)
	var y_s: float = v.terrain.height_at(-176.0, 2.0)
	var deck := maxf(y_n, y_s) + 1.0
	for z in [-24.0, 0.0]:
		var gy: float = v.terrain.height_at(-176.0, z)
		var pier: MeshInstance3D = k.box(self, Vector3(4.0, deck - gy + 2.0, 4.0), Vector3(-176.0, (deck + gy) * 0.5 - 1.0, z), k.m("granite_pale"))
		var slab: MeshInstance3D = k.box(self, Vector3(4.6, 1.2, 9.0), Vector3(-176.0, deck + 0.6, z + (4.0 if z < -10 else -4.0)), k.m("granite_pale"))
		# Region pass 4: carved abutments with cutwaters, the deck's broken end and arch springer.
		if v.has_region_piece("vr_abut_pier"):
			var s := (deck - gy + 2.0) / 10.5
			var pi: Node3D = v.arch(self, "vr_abut_pier", Vector3(-176.0, gy - 1.0 + 0.5 * s, z), 0.0, 1.0, "")
			if pi != null:
				pi.scale = Vector3(1.0, s, 1.0)
				pier.visible = false
			if v.arch(self, "vr_abut_deck", Vector3(-176.0, deck, z), 180.0 if z < -10 else 0.0, 1.0, "") != null:
				slab.visible = false
		v.root(self, "tangle", Vector3(-176.0, deck + 1.2, z), 30.0, 0.8)
	# the fallen middle, a broken arch segment lying on the gorge floor
	var fy: float = v.terrain.height_at(-178.0, -12.0)
	k.box(self, Vector3(4.0, 1.6, 7.0), Vector3(-179.0, fy + 0.5, -16.0), k.m("granite_pale"), true, Vector3(12.0, 30.0, -8.0))
	k.box(self, Vector3(3.6, 1.4, 5.0), Vector3(-173.0, fy + 0.4, -8.5), k.m("granite_pale"), true, Vector3(-6.0, -20.0, 14.0))

func _markers_and_equipment() -> void:
	# Old Order route markers, the seven-blade sign half buried in moss (a deliberate story link).
	for mp in [Vector3(-158, 0, -15), Vector3(-174, 0, -4.5), Vector3(-196, 0, -8)]:
		var q: Vector3 = mp
		q.y = v.terrain.height_at(q.x, q.z)
		k.box(self, Vector3(0.7, 1.8, 0.45), q + Vector3(0, 0.8, 0), k.m("granite_pale"), true, Vector3(0, randf() * 40.0, 6.0))
		k.box(self, Vector3(0.36, 0.36, 0.06), q + Vector3(0, 1.4, -0.25), k.m("bronze"), false, Vector3(0, 0, 45.0))
	# Abandoned equipment: an Order supply cart on its side, packs, a blade grown into a trunk.
	var cart := Vector3(-163.0, v.terrain.height_at(-163.0, -5.5), -5.5)
	k.box(self, Vector3(2.4, 0.9, 1.4), cart + Vector3(0, 0.5, 0), v.m("timber_dark"), true, Vector3(0, 20.0, 72.0))
	k.cyl(self, 0.55, 0.55, 0.12, cart + Vector3(0.6, 1.3, 0.7), v.m("timber_dark"), false, 10, Vector3(90.0, 20.0, 0.0))
	k.box(self, Vector3(0.6, 0.5, 0.5), cart + Vector3(-1.3, 0.25, -0.6), v.m("v_cloth"), true)
	k.box(self, Vector3(0.5, 0.4, 0.6), cart + Vector3(-1.0, 0.2, 0.7), v.m("v_cloth"), true, Vector3(0, 30, 0))
	r.record(self, cart + Vector3(-2.2, 0.0, 0.6), "v_gorge_quartermaster", "note", 0.0, "Read")
	var trunk_p := Vector2(-189.0, 9.0)
	v.tree("broadleaf_mid_a", trunk_p.x, trunk_p.y, 1.0, 0.0)
	k.box(self, Vector3(0.08, 1.5, 0.16), Vector3(trunk_p.x + 0.5, v.terrain.height_at(trunk_p.x, trunk_p.y) + 2.2, trunk_p.y - 0.4), k.m("iron"), false, Vector3(0, 0, -80.0))
	r.record(self, Vector3(trunk_p.x + 1.4, v.terrain.height_at(trunk_p.x + 1.4, trunk_p.y - 1.4), trunk_p.y - 1.4), "v_outward_blades", "note", 0.0, "Look at")

func _threshold_marker() -> void:
	# A Crown threshold marker: a carved ring on a plinth, wrapped by roots that grow upward
	# against gravity and curl into the Crown's sigil. The first sign that the forest responds.
	var c := Vector3(-160.0, 0.0, -20.5)
	c.y = v.terrain.height_at(c.x, c.z)
	v.clear(Vector2(c.x, c.z), 4.0)
	k.box(self, Vector3(3.0, 0.8, 3.0), c + Vector3(0, 0.3, 0), k.m("granite_dark"))
	threshold_ring = Node3D.new()
	threshold_ring.position = c + Vector3(0, 3.2, 0)
	add_child(threshold_ring)
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.5
	tm.outer_radius = 2.0
	tm.rings = 24
	ring.mesh = tm
	ring.material_override = v.m("copper")
	ring.rotation_degrees = Vector3(90, 0, 0)
	threshold_ring.add_child(ring)
	var core := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.32
	sm.height = 0.64
	core.mesh = sm
	core.material_override = v.m("v_glow_violet")
	threshold_ring.add_child(core)
	v.root(self, "sigil", c + Vector3(0, 0.4, 0), 0.0, 0.8)
	k.light(self, c + Vector3(0, 3.0, -1.0), Color("#b080ff"), 0.6, 7.0)
	r.record(self, c + Vector3(0.0, 0.0, 2.6), "v_threshold_marker", "stone", 180.0, "Examine")

func tick(delta: float) -> void:
	if threshold_ring != null and threshold_ring.visible:
		threshold_ring.rotation.y += delta * 0.15
