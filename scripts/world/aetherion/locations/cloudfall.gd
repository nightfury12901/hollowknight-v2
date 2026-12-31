extends Node3D
## B. Cloudfall Expanse: ledges over the cloud sea, the great arches, the broken lower crossing, the
## overlook that names the three horizons, and the cistern behind the Orison fall.

var r
var k
var g
var a

func build() -> void:
	r.add_zone("Cloudfall Expanse", Vector3(236, 25, -122), Vector3(324, 180, 125), "zone.aetherion.cloudfall")
	r.add_zone("The Hidden Cistern", Vector3(325.4, 64, 10), Vector3(340, 73, 26), "zone.aetherion.cistern")
	_great_bridge()
	_lower_crossing()
	_overlook()
	_east_shelf()
	_cistern()

func _h(x: float, z: float) -> float:
	return r.terrain.height_at(x, z)

func _great_bridge() -> void:
	for x in [256.5, 272.5]:
		a.piece(self, "ae_bridge", Vector3(x, 66.08, -4), 0.0, {"solid": false})
	k.collider(self, Vector3(32.4, 1.0, 6.4), Vector3(264.5, 65.58, -4))
	for s in [-1.0, 1.0]:
		k.collider(self, Vector3(32.0, 2.6, 0.5), Vector3(264.5, 67.1, -4 + 3.05 * s))
	for e in [[264.5, 57.2], [249.4, 57.2], [279.6, 57.2]]:
		var y := float(e[1])
		while y > _h(e[0], -4.0) - 3.0:
			y -= 12.0
			a.piece(self, "ae_pier", Vector3(e[0], y, -4), 0.0, {"s": Vector3(0.95, 1.0, 1.0)})
	for x in [246.5, 282.5]:
		for z in [-8.4, 0.4]:
			a.piece(self, "ae_turret", Vector3(x, 65.6, z), 0.0, {"s": 0.8})
	a.banner(self, Vector3(281.2, 70.2, -8.4), 90.0, 1.1, 3.4)
	a.banner(self, Vector3(281.2, 70.2, 0.4), 90.0, 1.1, 3.4)

func _lower_crossing() -> void:
	# The lower crossing broke long before the city did. It can still be jumped.
	a.piece(self, "ae_bridge_b", Vector3(265.4, 55.5, 84), 0.0, {"solid": false})
	a.piece(self, "ae_bridge_b", Vector3(274.6, 55.5, 84), 180.0, {"solid": false})
	k.collider(self, Vector3(11.0, 1.0, 6.4), Vector3(262.9, 55.0, 84))
	k.collider(self, Vector3(11.0, 1.0, 6.4), Vector3(277.1, 55.0, 84))
	for s in [-1.0, 1.0]:
		k.collider(self, Vector3(10.0, 1.4, 0.5), Vector3(262.4, 56.1, 84 + 3.05 * s))
		k.collider(self, Vector3(4.0, 1.4, 0.5), Vector3(273.8, 56.1, 84 + 3.05 * s))
	a.flight(self, Vector3(252.6, 54.0, 84), Vector3(257.6, 55.5, 84), 6.0)
	a.flight(self, Vector3(274.6, 55.5, 84), Vector3(280.6, 57.12, 84), 6.0)
	for e in [[259.0, 46.0], [281.0, 46.0]]:
		a.piece(self, "ae_pier", Vector3(e[0], 34.2, 84), 0.0, {"s": Vector3(0.9, 1.0, 1.0)})
	# West ledge: where the road crews camped.
	a.Interior.bunch(k, self, [["ik_crate", Vector3(236, 53.6, 92), 10.0, 1.1], ["ik_barrel", Vector3(234.6, 53.7, 90.6)], ["ik_table_med", Vector3(239, 53.75, 95), 20.0]])
	a.piece(self, "ae_crane", Vector3(249.5, 54.0, 92.5), 270.0)
	a.piece(self, "ae_tent", Vector3(231.4, _h(231.4, 97.0) - 0.05, 97.0), 24.0, {"solid": false, "vis": 160.0})
	a.piece(self, "ae_tent", Vector3(243.6, _h(243.6, 99.4) - 0.05, 99.4), 158.0, {"solid": false, "vis": 160.0})
	for e in [[231.4, 97.0, 24.0], [243.6, 99.4, 158.0]]:
		k.collider(self, Vector3(4.0, 2.0, 2.6), Vector3(e[0], _h(e[0], e[1]) + 1.0, e[1]), Vector3(0, e[2], 0))
	a.Interior.bunch(k, self, [["ik_sacks", Vector3(234.8, _h(234.8, 99.0), 99.0), 40.0], ["ik_barrel", Vector3(240.2, _h(240.2, 100.6), 100.6)], ["ik_crate", Vector3(247.0, _h(247.0, 98.0), 98.0), 33.0]])
	for i in range(9):       # their fire ring, long cold
		var t := TAU * i / 9.0
		a.piece(self, "ae_frag_b", Vector3(237.6 + cos(t) * 0.8, _h(237.6, 98.6) - 0.08, 98.6 + sin(t) * 0.8), i * 53.0, {"s": 0.16, "solid": false, "shadow": false, "vis": 60.0})
	a.waymark(self, Vector3(299, 57.0, 74), 12.0)
	r.record(self, Vector3(241.4, 54.0, 94.0), "a_road_crew", "note", 160.0)
	a.tree(self, Vector3(230, _h(230, 78) - 0.1, 78), 1.0, 2)
	a.lamp(self, Vector3(250.5, 54.0, 79.6), true, 1.2, 9.0)
	# The south isle: a ring of columns round a star table nobody took.
	var c := Vector3(293, 57.0, 86)
	a.disc(self, c + Vector3(0, 0.12, 0), 6.4, 0.6, a.star_floor(6.4, {"stone_a": Color("#6b6f78"), "gloss": 0.15, "worn_amt": 1.0}))
	for i in range(8):
		var d := Vector3(cos(TAU * i / 8.0 + 0.39), 0, sin(TAU * i / 8.0 + 0.39)) * 7.2
		a.piece(self, "ae_column_b" if i in [1, 4, 6] else "ae_column", c + d, i * 45.0, {"s": 0.8 if not i in [4] else 0.55})
	a.piece(self, "ae_star_table", c + Vector3(0, 0.12, 0), 20.0)
	a.cache(self, c + Vector3(3.4, 0.12, 2.2), 230.0, "south_isle", {"quest.a_brass_lens": 1, "consumable.ember_draught": 1}, 60)
	r.record(self, c + Vector3(-3.2, 0.12, -1.6), "a_star_table", "note", 60.0)
	a.tree(self, Vector3(303, 56.9, 95), 1.3, 0)
	a.tree(self, Vector3(284, 56.9, 97), 0.9, 1)
	a.rail(self, Vector3(281, 57, 100.6), Vector3(301, 57, 100.6), 0.35)

func _overlook() -> void:
	var c := Vector3(232, 84.0, -104)
	a.disc(self, c + Vector3(0, 0.12, 0), 8.0, 0.8, a.star_floor(8.0, {"stone_a": Color("#6b6f78"), "gloss": 0.15, "rays": 16.0, "worn_amt": 1.0}))
	for i in range(14):
		var t := TAU * i / 14.0
		if i in [2, 3, 4]:
			continue     # the path comes up from the south-east
		var d0 := Vector3(cos(t), 0, sin(t)) * 11.0
		var d1 := Vector3(cos(t + TAU / 14.0), 0, sin(t + TAU / 14.0)) * 11.0
		a.rail(self, c + d0, c + d1, 0.25)
	a.piece(self, "ae_scope", c + Vector3(3.6, 0.12, -1.0), 262.0)
	a.piece(self, "ae_quadrant", c + Vector3(-5.6, 0.12, 0.6), 90.0)
	a.piece(self, "ae_bench", c + Vector3(-1.0, 0.12, 5.4), 0.0)
	a.piece(self, "ae_dial", c + Vector3(0, 0.12, 0), 0.0)
	# Three sight-lines cut in the kerb, each toward the thing it names: gate, aqueduct mouth, crown.
	for e in [[163.0, "THE ROAD\nWE CAME BY"], [300.0, "THE MOUNTAIN THAT\nGIVES THE WATER"], [253.0, "THE SEAT\nNEVER FILLED"]]:
		var d := Basis(Vector3.UP, deg_to_rad(e[0])) * Vector3(0, 0, -1)
		k.inscription(self, c + d * 6.4 + Vector3(0, 0.95, 0), float(e[0]), String(e[1]), Vector2(2.0, 1.0), 34, Color("#f0dcae"), a.mat("ae_metal_plain"))
		a.block(self, c + d * 6.75 + Vector3(0, 0.1, 0), Vector3(2.2, 0.5, 0.5), "ae_ashlar", float(e[0]))
	r.record(self, c + Vector3(1.8, 0.12, 3.6), "a_three_horizons", "lectern", 160.0)
	a.tree(self, c + Vector3(-7.4, -0.1, -5.6), 1.0, 1)
	a.lamp(self, c + Vector3(6.6, 0, 5.2), true, 1.2, 9.0)

func _east_shelf() -> void:
	a.piece(self, "ae_tower_b", Vector3(226.5, 65.0, -46), 25.0)     # west shelf ruin
	a.debris(self, Vector3(229, 66, -38), 5.0, 10, 31)
	a.piece(self, "ae_tower", Vector3(310, 65.0, 33), 0.0, {"s": 0.85})
	a.debris(self, Vector3(291, 66, 33), 5.0, 7, 32)
	# The Meridian: every noon in Aetherion was struck from this shelf.
	a.piece(self, "ae_meridian", Vector3(231.0, 66.0, -63.0), 90.0, {"solid": false})
	for s in [-1.0, 1.0]:
		k.collider(self, Vector3(4.4, 7.0, 5.2), Vector3(231.0, 69.0, -63.0 + 7.3 * s))
	k.collider(self, Vector3(1.4, 7.0, 1.4), Vector3(231.0, 69.0, -63.0))
	a.waymark(self, Vector3(240, 66.1, -20))
	a.waymark(self, Vector3(302, 66.1, 10), 45.0)
	a.stoa(self, Vector3(286, 66.1, 26), 0.0, true)
	# A line of standing arches where a covered street ran out to the edge.
	a.bays(self, Vector3(282, 66, -24), Vector3(306, 66, -24), ["arch", "arch", "", "arch"], 8.0)
	a.bays(self, Vector3(282, 66, -33), Vector3(300, 66, -33), ["window", "arch", "blind"], 8.0)
	a.piece(self, "ae_column_b", Vector3(303, 66, -33), 10.0)
	a.shards(self, Vector3(309.5, 65.9, -36), 1.0, true, 60.0)
	a.cache(self, Vector3(290.5, 66.0, -30.4), 180.0, "covered_street", {"consumable.ember_draught": 1}, 40)
	for e in [[289.0, 14.0, 1.2, 0], [309.0, -20.0, 1.0, 2], [283.0, 30.0, 0.9, 1], [241.0, 22.0, 1.1, 0], [244.0, -56.0, 1.0, 1]]:
		a.tree(self, Vector3(e[0], _h(e[0], e[1]) - 0.1, e[1]), e[2], e[3])
	for x in [290.0, 306.0]:
		a.lamp(self, Vector3(x, _h(x, -12.6) - 0.06, -12.6), x < 300.0)
		a.lamp(self, Vector3(x, _h(x, 3.6) - 0.06, 3.6))
	a.rail(self, Vector3(286, 66, 44.5), Vector3(298, 66, 44.5), 0.4)

## The Orison canal leaves the city here: over the lip, past a door nobody painted on a plan.
func _cistern() -> void:
	var z := 20.0
	# lip and rock round the hole in the cliff
	a.slab(self, Vector3(323.6, 78.1, z), Vector3(7.0, 1.3, 8.6))
	for e in [[Vector3(324.2, 65, z - 4.6), Vector3(3.4, 12.2, 5.6)], [Vector3(324.2, 65, z + 4.4), Vector3(3.4, 12.2, 5.2)], [Vector3(324.2, 70.2, z), Vector3(3.4, 7.0, 4.4)]]:
		a.block(self, e[0], e[1], "ae_ashlar")
	# the threshold: the ground is cut away here for the room behind, and there was nothing to stand on under the fall
	a.slab(self, Vector3(322.0, 65.98, z), Vector3(6.8, 1.1, 9.4), "ae_floor_dark")
	a.piece(self, "ae_cliff_c", Vector3(322.6, 63.5, z - 8.4), 90.0, {"s": 0.72})
	a.piece(self, "ae_cliff_a", Vector3(323.4, 63.0, z + 7.0), 100.0, {"s": Vector3(0.45, 0.95, 0.6)})
	a.fall(self, Vector3(320.4, 78.2, z), 66.3, Vector3(-1, 0, 0), 3.6)
	a.water(self, Vector3(317.4, 66.16, z), Vector2(7.6, 7.6), Vector2(0, 1), 0.5, true)
	a.water(self, Vector3(317.0, 66.13, z + 13.5), Vector2(2.6, 24.0), Vector2(0, 1), 0.9)
	a.fall(self, Vector3(317.0, 66.2, z + 25.4), 28.0, Vector3(0, 0, 1), 2.6)
	# the cistern
	var c := Vector3(332.4, 65.9, 18.6)
	a.room(self, c, Vector3(13.4, 5.4, 9.6), [{"side": "w", "center": z - 18.6, "width": 3.2, "height": 4.2}], "ae_ashlar_dark", "ae_floor_dark", true, 0.8, "ae_room_cistern")
	a.water(self, c + Vector3(2.2, 0.1, -1.2), Vector2(6.4, 5.4))
	for e in [Vector3(-1.6, 0, -4.0), Vector3(5.6, 0, -4.0), Vector3(-1.6, 0, 2.2), Vector3(5.6, 0, 2.2)]:
		a.piece(self, "ae_column", c + e, 0.0, {"s": 0.68})
	a.light(self, c + Vector3(2.0, 2.6, -1.0), Color("#8fc4ff"), 1.5, 9.0)
	a.lamp(self, c + Vector3(-4.6, 0, 3.4), true, 0.9, 7.0)
	a.cache(self, c + Vector3(5.6, 0, 3.8), 90.0, "cistern", {"quest.a_brass_lens": 1, "consumable.ember_draught": 1}, 80)
	r.record(self, c + Vector3(1.6, 0, 3.4), "a_cistern", "note", 0.0)
