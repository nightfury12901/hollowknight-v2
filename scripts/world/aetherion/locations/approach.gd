extends Node3D
## A. The Ascendant Approach: the road out of the Sanctuary's ridge, the astronomers' stair and the gate.

var r
var k
var g
var a

const AX := -4.0       # the road's axis, z

func build() -> void:
	r.add_zone("The Ascendant Approach", Vector3(100, 44, -70), Vector3(236, 200, 70), "zone.aetherion.approach")
	_arrival()
	_stair()
	_gate()

func _h(x: float, z: float) -> float:
	return r.terrain.height_at(x, z)

func _arrival() -> void:
	r.waystone(self, Vector3(152, 52.0, -13), 205.0, "The Ascendant Approach")
	# A forecourt laid out as a dial: the road is its noon line.
	a.disc(self, Vector3(163, 52.12, AX), 9.0, 0.5, a.star_floor(9.0, {"stone_a": Color("#6b6f78"), "gloss": 0.15, "worn_amt": 1.0}))
	for z in [AX - 7.5, AX + 7.5]:
		a.lamp(self, Vector3(147, 52, z))
		a.lamp(self, Vector3(173, 52, z), z < AX)
	a.rail(self, Vector3(146, 52, 13.5), Vector3(178, 52, 13.5), 0.3)
	a.rail(self, Vector3(162, 52, -23.0), Vector3(178, 52, -23.0), 0.4)
	# The old north viaduct, gone after one arch.
	a.piece(self, "ae_bridge_b", Vector3(156, 51.95, -31.0), 90.0, {"solid": false})
	k.collider(self, Vector3(6.4, 1.0, 9.0), Vector3(156, 51.45, -27.6))
	a.piece(self, "ae_pier", Vector3(156, 30, -24.5), 90.0, {"s": Vector3(0.8, 1.1, 0.9), "solid": false})
	k.collider(self, Vector3(6.4, 3.0, 0.4), Vector3(156, 53.2, -32.4))
	for s in [-1, 1]:
		k.collider(self, Vector3(0.4, 3.0, 9.0), Vector3(156 + 3.1 * s, 53.2, -28.0))
	r.record(self, Vector3(153.6, 52, -26.0), "a_viaduct_tally", "note", 200.0)
	for c in [[150.0, 9.0, 1.15, 0], [170.0, -17.0, 1.0, 1], [139.5, -19.0, 0.9, 2]]:
		a.tree(self, Vector3(c[0], _h(c[0], c[1]) - 0.1, c[1]), c[2], c[3])
	a.debris(self, Vector3(172, 52, 8), 5.0, 9, 11)
	a.debris(self, Vector3(158, 52, -18), 5.0, 7, 12)
	# People left in a hurry, carrying the wrong things.
	a.Interior.bunch(k, self, [["ik_crate", Vector3(144.5, 52, 8.6), 20.0, 1.1], ["ik_crate", Vector3(145.7, 52, 9.3), 64.0, 0.8], ["ik_sacks", Vector3(143.2, 52, 9.4), 0.0], ["ik_barrel", Vector3(143.6, 52, 7.4)]])
	a.piece(self, "ae_globe", Vector3(147.2, 52.05, 11.2), 30.0, {"tilt": Vector3(0, 0, 74), "solid": false})
	r.record(self, Vector3(145.2, 52, 10.8), "a_evacuation", "note", 30.0)

	a.stoa(self, Vector3(148.4, 51.9, -20.4), 270.0, true)
	a.waymark(self, Vector3(209, 66.0, 20))
	# the causeway's flanks: living rock where the Sanctuary's ridge ends
	for e in [[135.0, 9.5, 20.0, 0.55], [130.0, -17.0, 200.0, 0.6], [141.0, 21.0, -10.0, 0.7]]:
		var s: float = e[3]
		a.crag(self, Vector3(e[0], 50.9 - 14.6 * s, e[1]), e[2], Vector3(s, s, s))

func _stair() -> void:
	a.flight(self, Vector3(178.8, 52.05, AX), Vector3(216.4, 66.06, AX), 12.4)
	# Eight astronomers were set to watch the road. They look down it, not up.
	var set_ := [[185.0, -1, "ae_colossus"], [185.0, 1, "ae_colossus"], [209.0, -1, "ae_statue"], [209.0, 1, "ae_statue_r"]]
	for e in set_:
		var big: bool = e[2] == "ae_colossus"      # the two that made strangers stop walking
		var z: float = AX + (12.8 if big else 11.4) * float(e[1])
		var top := lerpf(52.0, 66.0, clampf((float(e[0]) - 178.8) / 37.6, 0.0, 1.0)) - 0.6
		var low := minf(_h(e[0], z), minf(_h(e[0], z + 3.0 * e[1]), _h(e[0] - 3.0, z)))
		if top - 1.4 > low - 1.0:
			a.piece(self, "ae_pier", Vector3(e[0], low - 2.0, z), 0.0, {"s": Vector3(1.1, 1, 0.9) * (1.4 if big else 1.0) * Vector3(1, 0, 1) + Vector3(0, (top - 1.2 - low + 2.0) / 12.0, 0)})
		a.piece(self, "ae_plinth", Vector3(e[0], top, z), 90.0, {"s": 1.4 if big else 1.0})
		a.piece(self, String(e[2]), Vector3(e[0], top + (6.93 if big else 4.95), z), 90.0 + 8.0 * float(e[1]), {"s": 2.35 if big else 1.0})
	a.piece(self, "ae_fallen_head", Vector3(176.6, 52.1, 10.2), 140.0)
	a.piece(self, "ae_frag_b", Vector3(174.4, 52, 5.6), 30.0, {"s": 1.4})
	a.ivy(self, Vector3(180.1, 56.3, AX - 11.4), 90.0, 1.1)
	a.ivy(self, Vector3(180.1, 56.3, AX + 12.2), 90.0, 1.2)
	k.inscription(self, Vector3(180.7, 54.4, AX - 12.8), -90.0, "WE LOOKED UP\nSO THAT THE ROAD\nWOULD BE KEPT", Vector2(3.0, 1.7), 38, Color("#f0dcae"), a.mat("ae_metal_plain"))

func _gate() -> void:
	a.piece(self, "ae_gate", Vector3(221.5, 66.0, AX), 90.0)
	for s in [-1.0, 1.0]:
		a.banner(self, Vector3(216.7, 85.0, AX + 11.3 * s), 90.0, 3.2, 14.0, a.NAVY if s < 0.0 else a.CRIMSON)
		a.banner(self, Vector3(225.6, 83.6, AX + 11.4 * s), 270.0, 3.0, 11.0, a.CRIMSON)
	a.bays(self, Vector3(221.5, 66, AX - 15.2), Vector3(221.5, 66, AX - 27.2), ["blind", "window"], 9.0)
	a.bays(self, Vector3(221.5, 66, AX + 15.2), Vector3(221.5, 66, AX + 27.2), ["window", "blind"], 9.0)
	for z in [AX - 28.6, AX + 28.6]:
		a.piece(self, "ae_tower_b", Vector3(221.5, _h(221.5, z) - 1.0, z), 40.0, {"s": 0.8})
	for z in [AX - 8.0, AX + 8.0]:
		a.lamp(self, Vector3(212.5 + 3.0, 66, z), z > AX, 1.8, 12.0)
	# The porter's stop: a stall of returned instruments, tagged and never collected.
	a.Interior.bunch(k, self, [["ik_table_med", Vector3(229.4, 66, 6.2), 90.0], ["ik_rack", Vector3(228.2, 66, 9.8), 180.0], ["ik_crate", Vector3(231.2, 66, 8.8), 30.0]])
	a.piece(self, "ae_scope", Vector3(232.6, 66, 4.6), 200.0, {"s": 0.5})
	a.piece(self, "ae_scope", Vector3(233.4, 66, 6.4), 150.0, {"s": 0.45, "tilt": Vector3(0, 0, 68), "solid": false})
	r.record(self, Vector3(228.2, 66, 3.6), "a_gate_ledger", "lectern", 90.0)
	a.tree(self, Vector3(229.0, 65.2, -21.0), 1.2, 1)
	a.debris(self, Vector3(228.5, 66, 15.5), 3.0, 5, 21)
	a.shards(self, Vector3(230.5, 65.9, 17.5), 0.9)
