extends Node3D
## The Broken Approach (north pass, where Kael wakes), the sealed Dreadspire pass to Frostbound,
## the collapsed viaduct, and the Northern Watchtower above the road.

const Hero := preload("res://scripts/world/hero_set.gd")
const RegionScript := preload("res://scripts/world/sanctuary/sanctuary_region.gd")
const KitScript := preload("res://scripts/world/sanctuary/kit.gd")
const Land := preload("res://scripts/world/region_landmarks.gd")
const Court := preload("res://scripts/world/sanctuary/courtyard_art.gd")
const Monuments := preload("res://scripts/world/sanctuary/monuments.gd")
const RegionDress := preload("res://scripts/world/sanctuary/region_dress.gd")
const Giant := preload("res://scripts/world/sanctuary/giant.gd")

var r: RegionScript
var k: KitScript
var g   # game

func build() -> void:
	r.add_zone("The Broken Approach", Vector3(-30, -10, -132), Vector3(30, 80, -86))
	r.add_zone("The Northern Watchtower", Vector3(-24, -10, -72), Vector3(-4, 40, -52))
	_build_waking_shrine()
	_build_dreadspire_seal()
	_build_viaduct()
	_build_arrival_gate()
	_build_overlook()
	_build_road_markers()
	_build_watchtower()
	_region_ramparts()

func _build_waking_shrine() -> void:
	# A ring of broken pillars around a waystone at the head of the pass.
	var c := k.seat(Vector3(-2.5, 0.0, -119.0))
	r.waystone(self, c, 180.0, "The Broken Approach")
	for i in range(5):
		var a := deg_to_rad(200.0 + i * 36.0)
		var p := k.seat(Vector3(-2.5 + cos(a) * 3.6, 0.0, -119.0 + sin(a) * 3.6), -0.3)
		k.pillar(self, p, 3.2, 0.32, k.m("granite_pale"), i % 2 == 1)
	k.rubble(self, Vector3(-1.0, 0.0, -116.0), 3.0, 9, k.m("rubble"), 11)
	k.sword_in_ground(self, k.seat(Vector3(2.4, 0.0, -115.5)), 30.0, 14.0)
	k.sword_in_ground(self, k.seat(Vector3(3.2, 0.0, -117.0)), -20.0, 8.0)
	r.record(self, k.seat(Vector3(2.8, 0.0, -119.5)), "approach_waystone", "stone", 200.0)

func _build_dreadspire_seal() -> void:
	# The pass continues north toward the Dreadspire and Frostbound. An avalanche of old ice fills it.
	var z := -126.5
	var holder := Node3D.new()
	add_child(holder)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	if not _avalanche_scans(holder, z, rng):
		for i in range(22):
			var x := rng.randf_range(-9.0, 9.0)
			var p := k.seat(Vector3(x, 0.0, z + rng.randf_range(-1.5, 1.5)))
			var s := Vector3(rng.randf_range(1.5, 3.5), rng.randf_range(2.0, 6.0), rng.randf_range(1.5, 3.0))
			k.box(holder, s, p + Vector3(0.0, s.y * 0.4, 0.0), k.m("ice"), false, Vector3(rng.randf_range(-20, 20), rng.randf() * 360.0, rng.randf_range(-20, 20)))
	k.collider(holder, Vector3(26.0, 30.0, 4.0), Vector3(0.0, k.gy(0.0, z) + 14.0, z))
	k.light(holder, Vector3(0.0, k.gy(0.0, z) + 3.0, z + 3.0), Color("#8fc8ff"), 0.5, 8.0)
	k.sign_text(holder, Vector3(0.0, k.gy(0.0, z + 3.2) + 3.2, z + 2.6), 0.0, "DREADSPIRE PASS", 56, Color("#bcd8ec"))
	r.interact(holder, k.seat(Vector3(0.5, 0.0, z + 2.6)), "Examine", "the avalanche ice", func(gm):
		gm.show_record("dreadspire_seal"), {"id": "route:frostbound", "color": Color("#9fd0ff")})

## The avalanche as snow and rock: scanned snow piles and embankments heaped across the pass, with
## blue ice shards breaking through (plain boxes read as floating cubes from the road).
func _avalanche_scans(holder: Node3D, z: float, rng: RandomNumberGenerator) -> bool:
	var piles: Array = []
	for path in ["res://assets/megascans/sanctuary/rocky_snow_pile.glb", "res://assets/megascans/sanctuary/snow_embankment.glb"]:
		if ResourceLoader.exists(path):
			var ps := load(path) as PackedScene
			if ps != null:
				piles.append(ps)
	if piles.is_empty():
		return false
	# Two staggered rows; the back row larger so the heap climbs toward the pass.
	for row in range(2):
		var count := 6 if row == 0 else 5
		for i in range(count):
			var x := -10.5 + (21.0 / float(count - 1)) * float(i) + rng.randf_range(-1.0, 1.0)
			var zz := z + (1.2 if row == 0 else -1.6) + rng.randf_range(-0.6, 0.6)
			var inst := (piles[(i + row) % piles.size()] as PackedScene).instantiate() as Node3D
			var sc := rng.randf_range(1.5, 2.1) if row == 0 else rng.randf_range(2.2, 3.0)
			inst.scale = Vector3(sc, sc * rng.randf_range(0.9, 1.3), sc)
			inst.rotation_degrees.y = rng.randf() * 360.0
			inst.position = k.seat(Vector3(x, 0.0, zz), -0.4 + row * 0.8)
			holder.add_child(inst)
	# Ice shards: tapered five-sided prisms leaning out of the heap.
	var ice := k.m("ice")
	for i in range(11):
		var cm := CylinderMesh.new()
		cm.radial_segments = 5
		cm.rings = 1
		var h := rng.randf_range(1.6, 4.2)
		cm.height = h
		cm.bottom_radius = rng.randf_range(0.35, 0.7)
		cm.top_radius = cm.bottom_radius * rng.randf_range(0.05, 0.25)
		var mi := MeshInstance3D.new()
		mi.mesh = cm
		mi.material_override = ice
		var x := rng.randf_range(-9.0, 9.0)
		mi.position = k.seat(Vector3(x, 0.0, z + rng.randf_range(-1.2, 1.2)), h * 0.25 + 0.6)
		mi.rotation_degrees = Vector3(rng.randf_range(-28, 28), rng.randf() * 360.0, rng.randf_range(-28, 28))
		holder.add_child(mi)
	return true

func _build_viaduct() -> void:
	# The Order's viaduct once crossed the pass at z = -104. One pier stands on each wall; the
	# fallen span lies across the road, a low barrier Kael must jump (or climb) over.
	var z := -104.0
	for x in [-9.5, 9.0]:
		var base := k.seat(Vector3(x, 0.0, z), -1.0)
		var pb := k.box(self, Vector3(3.0, 14.0, 3.4), base + Vector3(0.0, 7.0, 0.0), k.m("granite"))
		var pc := k.box(self, Vector3(4.2, 1.0, 4.0), base + Vector3(0.0, 14.4, 0.0), k.m("granite_pale"), false)
		if Land.on():
			pb.visible = false
			pc.visible = false
		elif Monuments.SR("sr_via_pier"):
			pb.visible = false
			pc.visible = false
			Monuments.place(self, "sr_via_pier", base, 0.0, 1.0)
	# Stubs of the arch still cantilever from each pier.
	if Land.on():
		# The Order's aqueduct arches, broken off over the road and running back into the cliffs.
		for s: float in [-1.0, 1.0]:
			var y: float = minf(k.gy(s * 7.6, z - 1.2), k.gy(s * 7.6, z + 1.2)) - 0.5
			if Hero.on():      # rock grips the broken end; the bare cut face showed streaks from the road
				Land.put(self, "rl_crag", Vector3(s * 9.6, y - 0.4, z), 90.0 - s * 70.0, Vector3(1.0, 1.25, 1.0), "pass")
			else:
				Court.piece(self, "hc_aqueduct_broken", Vector3(s * 11.4, y, z), 0.0 if s < 0.0 else 180.0)
			Court.piece(self, "hc_aqueduct", Vector3(s * 19.4, y, z), 0.0)
			k.collider(self, Vector3(2.4, 9.0, 3.4), Vector3(s * 7.6, y + 4.4, z))
	else:
		k.box(self, Vector3(4.0, 1.6, 3.4), Vector3(-6.0, k.gy(-9.5, z) + 12.4, z), k.m("granite"), false, Vector3(0, 0, -8))
		k.box(self, Vector3(3.0, 1.6, 3.4), Vector3(6.2, k.gy(9.0, z) + 11.8, z), k.m("granite"), false, Vector3(0, 0, 12))
	# Fallen span: top ~0.85 m above the road. Jumpable (max jump ~1.1 m).
	var y0 := k.gy(0.0, z)
	var span_mat: Material = load("res://scripts/world/interior_art.gd").mat("ik_stone", "pass") if Hero.on() else k.m("granite")
	k.box(self, Vector3(16.0, 1.7, 3.0), Vector3(-0.5, y0 - 0.0, z), span_mat, true, Vector3(0, 6, 3))
	k.box(self, Vector3(5.0, 1.2, 2.6), Vector3(-6.5, y0 + 1.0, z + 0.6), span_mat, true, Vector3(10, -20, 14))
	k.rubble(self, Vector3(0.0, 0.0, z + 3.0), 4.0, 10, k.m("rubble"), 21)
	k.rubble(self, Vector3(0.0, 0.0, z - 3.0), 4.0, 8, k.m("rubble"), 22)
	# Walls of the pass are steep, but close any gaps around the span so it is the only way down.
	for x in [-11.5, 11.5]:
		k.collider(self, Vector3(6.0, 20.0, 4.0), Vector3(x, y0 + 8.0, z))
	r.mantle(self, k.seat(Vector3(1.5, 0.0, z - 2.4)), Vector3(1.5, y0 + 0.9, z), k.seat(Vector3(1.5, 0.0, z + 2.6)), "the fallen span")
	r.mantle(self, k.seat(Vector3(-1.5, 0.0, z + 2.4)), Vector3(-1.5, y0 + 0.9, z), k.seat(Vector3(-1.5, 0.0, z - 2.6)), "the fallen span")
	if not Land.on():   # the climb prompt already teaches this
		k.sign_text(self, Vector3(0.0, y0 + 2.2, z - 2.0), 180.0, "SPACE: JUMP", 40, Color("#ffe2a8"))

func _build_road_markers() -> void:
	# Lantern posts and broken markers down the switchbacks to the courtyard.
	for p in [Vector3(3.5, 0, -110), Vector3(-4.0, 0, -96), Vector3(5.0, 0, -86), Vector3(-6.0, 0, -74), Vector3(4.0, 0, -50), Vector3(-3.5, 0, -40)]:
		k.lantern_post(self, k.seat(p), 0.75)
	for p in [Vector3(-2.0, 0, -92), Vector3(3.0, 0, -80), Vector3(-1.0, 0, -66)]:
		k.box(self, Vector3(0.6, 1.4, 0.4), k.seat(p, 0.6), k.m("granite_pale"), true, Vector3(0, 0, 6))

func _build_watchtower() -> void:
	var c := k.seat(Vector3(-14.0, 0.0, -62.0), -0.2)
	var half := 3.2
	var h := 13.0
	k.tower(self, c, half, h, k.m("granite"), "e", [], not Hero.on())
	# Region kit: buttresses, string courses, slits, a machicolated parapet and a broken spire.
	if Hero.on():
		Hero.watchtower(k, self, c)
	elif Land.on():
		var w := half * 2.0 + 0.5
		for e in [["n", 0.0, Vector3(0, 0, -1)], ["s", 180.0, Vector3(0, 0, 1)], ["w", 90.0, Vector3(-1, 0, 0)]]:
			Land.put(self, "rl_tower_bay", c + (e[2] as Vector3) * (half + 0.12), e[1], Vector3(w / 4.0, h / 8.0, 1.35))
		# The door side: the same work above a pointed doorway.
		Land.put(self, "rl_tower_bay", c + Vector3(half + 0.12, 4.4, 0.0), -90.0, Vector3(w / 4.0, (h - 4.4) / 8.0, 1.2))
	elif Monuments.SR("sr_watch_dress"):
		Monuments.place(self, "sr_watch_dress", c, 0.0, 1.0)
	# Top platform (stone) and a mid landing; the ladder climbs the west inner wall.
	k.box(self, Vector3(half * 2.0, 0.5, half * 2.0), c + Vector3(0.0, h - 0.25, 0.0), k.m("granite_pale"))
	k.box(self, Vector3(half * 2.0 + 2.2, 0.6, 1.0), c + Vector3(0.0, h + 0.3, -half - 0.6), k.m("granite"), true)
	k.box(self, Vector3(half * 2.0 + 2.2, 0.6, 1.0), c + Vector3(0.0, h + 0.3, half + 0.6), k.m("granite"), true)
	k.box(self, Vector3(1.0, 0.6, half * 2.0), c + Vector3(-half - 0.6, h + 0.3, 0.0), k.m("granite"), true)
	k.box(self, Vector3(1.0, 0.6, half * 2.0), c + Vector3(half + 0.6, h + 0.3, 0.0), k.m("granite"), true)
	# The platform floor needs a hatch the ladder comes through: leave it visual only at the ladder.
	r.ladder(self, c + Vector3(-half + 0.45, 0.0, 1.2), c + Vector3(-half + 1.6, h, 1.2), Vector3(-1, 0, 0), "the watchtower ladder")
	k.brazier(self, c + Vector3(1.5, h, -1.5), true, false, 1.3)
	if not Hero.on():
		k.banner(self, c + Vector3(half + 0.15, h - 1.0, 0.0), 90.0, 4.0, 1.4, k.m("cloth_red"))
	r.record(self, c + Vector3(1.6, h, 1.6), "maren_2", "note", 30.0)
	r.interact(self, c + Vector3(-1.2, h, -2.0), "Look out", "from the watchtower", func(gm):
		gm.show_record("watchtower_view"), {"id": "watchtower_view", "color": Color("#d8c8a8")})
	r.record(self, c + Vector3(half + 2.2, 0.0, 2.5), "watchtower_orders", "plaque", -90.0)
	# Region pass 4: the watch post's garrison quarters lie in ruins around the tower.
	if RegionDress.on():
		RegionDress.ruin_house(self, k, 0, k.seat(Vector3(-27.0, 0.0, -66.0), -0.25), 60.0)
		RegionDress.ruin_house(self, k, 1, k.seat(Vector3(-9.0, 0.0, -77.0), -0.25), -20.0)
		RegionDress.wayshrine(self, k, k.seat(Vector3(-5.5, 0.0, -104.0), -0.1), -90.0)
		if not Land.on():   # on the cliff face its footing showed as a bare 12 m slab beside the gate
			RegionDress.ruin_house(self, k, 1, k.seat(Vector3(14.0, 0.0, -100.0), -0.25), -70.0)
		# Region pass 5: the fallen founder colossus, the first landmark on the way down.
		if Monuments.SR("sr_colossus"):
			var col := Node3D.new()
			col.position = k.seat(Vector3(-14.0, 0.0, -104.0), -0.4)
			col.rotation_degrees.y = 35.0
			add_child(col)
			Monuments.place(col, "sr_colossus", Vector3.ZERO, 0.0, 1.0)
			k.collider(col, Vector3(4.0, 3.0, 4.0), Vector3(-3.5, 1.3, -0.5))
			k.collider(col, Vector3(3.4, 1.4, 1.6), Vector3(1.6, 0.6, -4.4), Vector3(0, 25, 0))

## The Gate of Arrival: the first monument a traveller meets. A great pointed arch spans the road,
## two founders in salute stand either side facing the north road, and the Order's welcome is cut
## into the lintel. Through the arch the road opens onto the ruined stronghold below.
func _build_arrival_gate() -> void:
	var gz := -90.0
	var base := k.seat(Vector3(1.5, 0.0, gz), -0.1)
	var hero: bool = Hero.on()
	if hero:
		Hero.pass_gate(k, self, base)
	elif Monuments.place(self, "arch", base, 0.0, 1.55) == null:
		k.arch(self, base, 0.0, 8.0, 9.0, 2.0, k.m("granite_pale"), 1.6)
	if hero:   # the lintel fell; the words are cut in the two plinths
		k.inscription(self, base + Vector3(-9.5, 1.0, -3.4), 180.0, "ENTER AS ONE", Vector2(4.0, 0.7), 70)
		k.inscription(self, base + Vector3(9.5, 1.0, -3.4), 180.0, "WHO KEEPS", Vector2(4.0, 0.7), 70)
	else:
		k.inscription(self, base + Vector3(0.0, 15.6, -1.6), 180.0, "ENTER AS ONE WHO KEEPS", Vector2(7.6, 0.9), 84)
	for side in [-1.0, 1.0]:
		var p := k.seat(Vector3(1.5 + side * 8.2, 0.0, gz - (7.5 if hero else 2.0)), -0.2)
		Monuments.place(self, "pedestal", p, 0.0, 1.0)
		if Monuments.place(self, "founder_salute", p + Vector3(0.0, 1.95, 0.0), side * -8.0, 1.0) == null:
			k.statue(self, p, 0.0, "raised", k.m("granite_pale"), 2.0)
		k.light(self, p + Vector3(-side * 1.5, 1.2, -3.2), Color("#ffc890"), 0.9, 10.0)
		if not hero:
			k.banner(self, base + Vector3(side * 6.2, 9.5, -0.9), 0.0, 5.0, 1.5, k.m("cloth_red"))

## What the opening frames show: the Fallen Citadel on the far (south) ridge over the courtyard,
## the broken viaduct, founders toppled and half-buried in the snow of the pass, ruined outworks
## on the slopes at different heights, drifts and ground mist. (WORLD_MAP: "Fallen citadel and
## Crown beacon, visible from the approach".)
func _build_overlook() -> void:
	# The Fallen Citadel: front faces north up the valley, base on the south ridge above the archive.
	var cz := 190.0
	var ridge := maxf(k.gy(0.0, 112.0), k.gy(0.0, 120.0))
	var cit: Node3D = null
	if Court.on() and Giant.on():
		add_child(Giant.new())
	elif Court.on():
		Court.cathedral(self, ridge)
	else:
		cit = Monuments.place(self, "citadel", Vector3(0.0, ridge - 10.0, cz), 0.0, 1.55)
	if cit != null:
		_haze_silhouette(cit, Color("#3e4a5c"), 0.35)
		k.light(self, Vector3(0.0, ridge + 36.0, cz - 70.0), Color("#ffb060"), 1.2, 50.0)
		k.light(self, Vector3(0.0, ridge + 110.0, cz), Color("#c890ff"), 2.0, 60.0)
	# Viaduct: arch remnants spring from both piers toward the gap.
	var vz := -104.0
	for side in [-1.0, 1.0]:
		var px := -9.5 if side < 0.0 else 9.0
		var top := k.gy(px, vz) - 1.0 + 14.9
		if not Land.on():
			Monuments.place(self, "arch_span_broken", Vector3(px + side * -3.8, top, vz), 0.0 if side < 0.0 else 180.0, 1.0)
		Monuments.place(self, "pillar_c", k.seat(Vector3(px + side * 7.0, 0.0, vz), -0.6), side * 20.0, 0.9)
	# Founders of the pass: one toppled across the slope, one buried to the waist, one standing
	# guard above the road on the east shoulder (silhouette against the sky on the walk down).
	var t1 := Monuments.place(self, "founder_planted", k.seat(Vector3(-13.5, 0.0, -97.0), -1.2), 0.0, 0.8)
	if t1 != null:
		t1.rotation_degrees = Vector3(-78.0, 35.0, 8.0)
	k.snow_drift(self, k.seat(Vector3(-12.5, 0.0, -95.5), -0.3), Vector3(3.6, 1.2, 2.6), 30.0)
	k.snow_drift(self, k.seat(Vector3(-15.0, 0.0, -99.5), -0.2), Vector3(2.8, 1.0, 2.0), -10.0)
	var t2 := Monuments.place(self, "founder_kneel", k.seat(Vector3(13.0, 0.0, -113.0), -2.6), 210.0, 0.75)
	if t2 != null:
		t2.rotation_degrees.z = 9.0
	k.snow_drift(self, k.seat(Vector3(13.0, 0.0, -113.0), -0.4), Vector3(4.2, 1.4, 3.6), 0.0)
	Monuments.place(self, "pedestal", k.seat(Vector3(16.0, 0.0, -86.0), -0.3), 200.0, 1.0)
	Monuments.place(self, "founder_planted", k.seat(Vector3(16.0, 0.0, -86.0), -0.3) + Vector3(0, 1.95, 0), 200.0, 0.85)
	# Ruined outworks on the slopes: a broken tower and an arcade fragment at two heights.
	var ot := k.seat(Vector3(-22.0, 0.0, -88.0), -1.0)
	var ob := k.box(self, Vector3(6.0, 12.0, 6.0), ot + Vector3(0.0, 6.0, 0.0), k.m("granite"))
	var oc := k.box(self, Vector3(6.6, 0.8, 6.6), ot + Vector3(0.0, 9.0, 0.0), k.m("granite_dark"), false)
	var otop := k.box(self, Vector3(3.0, 3.2, 3.0), ot + Vector3(1.4, 13.4, 1.2), k.m("granite"), false, Vector3(0, 12, 6))
	if Monuments.SR("sr_tower_6x12b"):
		for n in [ob, oc, otop]:
			(n as Node3D).visible = false
		Monuments.place(self, "sr_tower_6x12b", ot, 0.0, 1.0)
	k.box(self, Vector3(1.2, 2.4, 0.3), ot + Vector3(0.0, 7.0, 3.05), k.m("glow_warm"), false)   # a lit window
	k.light(self, ot + Vector3(0.0, 7.0, 4.0), Color("#ffb060"), 0.8, 8.0)
	var oa := k.seat(Vector3(24.0, 0.0, -78.0), -0.8)
	Monuments.place(self, "pillar_a", oa, 10.0, 0.6)
	Monuments.place(self, "pillar_c", oa + Vector3(4.6, -0.3, 1.2), 30.0, 0.6)
	Monuments.place(self, "arch_span_broken", oa + Vector3(0.6, 8.4, 0.4), 190.0, 0.6)
	# Snow drifts against walls and rocks along the road, and mist pooled in the valley floor.
	var rng := RandomNumberGenerator.new()
	rng.seed = 404
	for i in range(14):
		var x := rng.randf_range(-12.0, 12.0)
		if absf(x) < 3.5:
			x += 5.0 * signf(x + 0.01)
		var z := rng.randf_range(-118.0, -70.0)
		k.snow_drift(self, k.seat(Vector3(x, 0.0, z), -0.35), Vector3(rng.randf_range(1.5, 3.2), rng.randf_range(0.5, 0.9), rng.randf_range(1.2, 2.4)), rng.randf() * 360.0)
	for z in [-82.0, -66.0, -50.0]:
		k.mist_sheet(self, Vector3(0.0, k.gy(0.0, z) + 0.6, z), Vector2(40.0, 14.0), 0.07)

## Skyline landmarks survive fog (art bible): skip scene fog on this silhouette and bake a fixed
## haze toward the horizon colour instead, so it reads as distant but never disappears.
func _haze_silhouette(root: Node, haze: Color, amount: float) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.mesh == null:
			continue
		for i in m.mesh.get_surface_count():
			var src := m.mesh.surface_get_material(i) as BaseMaterial3D
			if src == null:
				continue
			var mat := src.duplicate() as BaseMaterial3D
			mat.disable_fog = true
			if mat.emission_enabled:
				m.set_surface_override_material(i, mat)
				continue   # lit windows and the beacon keep their colour
			mat.albedo_color = mat.albedo_color.lerp(haze, amount)
			m.set_surface_override_material(i, mat)

## Region pass: the Order's ramparts once lined the pass. Runs of them survive on both slopes,
## breached and banked with snow; a collider per run keeps them solid.
func _region_ramparts() -> void:
	if not RegionDress.on():
		return
	for run in [[Vector3(-13.5, 0, -99.0), Vector3(-13.0, 0, -86.0), Vector3(-1, 0, 0)], [Vector3(12.5, 0, -82.0), Vector3(13.5, 0, -66.0), Vector3(1, 0, 0)],
			[Vector3(12.0, 0, -57.0), Vector3(12.5, 0, -45.0), Vector3(1, 0, 0)]]:
		var a: Vector3 = run[0]
		var b: Vector3 = run[1]
		RegionDress.curtain_run(self, a, b, 4.6, run[2], func(x, z): return k.gy(x, z), int(a.z))
		var mid := (a + b) * 0.5
		mid.y = k.gy(mid.x, mid.z)
		k.collider(self, Vector3(1.3, 4.6, a.distance_to(b)), mid + Vector3(0.0, 2.0, 0.0), Vector3(0.0, rad_to_deg(atan2(b.x - a.x, b.z - a.z)), 0.0))
