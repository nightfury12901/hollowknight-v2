extends Node3D
## H. The Astral Crown: the open astrolabe where the Warden kept the sky. Environment only; nothing fights here yet.

var r
var k
var g
var a

const C := Vector3(544, 128.0, -10)
var rings: Array[Node3D] = []
var floor_mat: ShaderMaterial

func build() -> void:
	r.add_zone("The Astral Crown", Vector3(494, 116, -64), Vector3(600, 260, 44), "zone.aetherion.crown")
	# One clear, level floor thirty metres to the edge. Its rings are cut stone, readable from any side.
	floor_mat = a.star_floor(30.0, {"gloss": 0.4, "rays": 24.0, "worn_amt": 0.6, "calm": 1.0, "stone_a": Color("#5a606d"), "stone_b": Color("#8d8576"), "gold": Color("#b58a45")})
	a.disc(self, C + Vector3(0, 0.1, 0), 30.0, 0.8, floor_mat, 5.0, 96)
	_gallery()
	_ribs()
	_machine()
	_cradle()

func _gallery() -> void:
	# A raised walk on three sides, a step up from the floor, with stairs between its broken lengths.
	var y := C.y + 2.2
	for q in [[20.0, 100.0], [140.0, 220.0], [260.0, 340.0]]:
		var n := 8
		for i in range(n):
			var a0 := deg_to_rad(lerpf(q[0], q[1], float(i) / n))
			var a1 := deg_to_rad(lerpf(q[0], q[1], (i + 1.0) / n))
			var m := (a0 + a1) * 0.5
			var d := Vector3(-sin(m), 0, -cos(m))
			var yaw := rad_to_deg(m)
			a.slab(self, C + d * 32.2 + Vector3(0, 2.2, 0), Vector3(5.9, 4.4, 5.0), "ae_pave", yaw)
			if i in [0, n - 1]:
				continue
			a.rail(self, C + Vector3(-sin(a0), 0, -cos(a0)) * 34.4 + Vector3(0, 2.2, 0), C + Vector3(-sin(a1), 0, -cos(a1)) * 34.4 + Vector3(0, 2.2, 0), 0.3)
		for e in [[q[0], -1.0], [q[1], 1.0]]:
			var t := deg_to_rad(e[0] + 8.6 * e[1])
			var t1 := deg_to_rad(e[0])
			a.flight(self, C + Vector3(-sin(t), 0, -cos(t)) * 32.2 + Vector3(0, 0.12, 0), C + Vector3(-sin(t1), 0, -cos(t1)) * 32.2 + Vector3(0, 2.2, 0), 4.4, true)
	for t in [0.0, 120.0, 240.0]:       # open bays between galleries, railed at the lip
		var m := deg_to_rad(t)
		var d := Vector3(-sin(m), 0, -cos(m))
		var side := Vector3(-d.z, 0, d.x)
		a.slab(self, C + d * 31.8 + Vector3(0, 0.08, 0), Vector3(17.0, 3.0, 5.4), "ae_pave", t)
		a.rail(self, C + d * 34.2 - side * 6.0, C + d * 34.2 + side * 6.0, 0.2)
	r.record(self, C + Vector3(-31.0, 2.2, 6.0), "a_crown_floor", "note", 270.0)
	a.cache(self, C + Vector3(20.6, 2.2, 24.6), 215.0, "crown_gallery", {"consumable.ember_draught": 2, "quest.a_brass_lens": 1}, 160)

func _ribs() -> void:
	# Twelve horns lean over the floor: the hours. Two have fallen.
	for i in range(12):
		var yaw := 15.0 + 30.0 * i
		var d := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, 0, -1)
		if i == 4:
			a.piece(self, "ae_rib", C + d * 40.0 + Vector3(0, -6.0, 0), yaw + 180.0, {"s": Vector3(1.1, 0.7, 1.1), "solid": false})
			a.debris(self, C + d * 31.8, 2.4, 6, 90 + i, C.y + 2.2)
			continue
		if i == 9:
			a.piece(self, "ae_rib", C + d * 44.0 + Vector3(0, -8.0, 0), yaw + 150.0, {"s": Vector3(1.1, 0.8, 1.1), "tilt": Vector3(-28, 0, 14), "solid": false})
			continue
		a.piece(self, "ae_rib", C + d * 37.6 + Vector3(0, -3.0, 0), yaw + 180.0, {"s": Vector3(1.25, 1.25, 1.25)})
		if i % 3 == 0:
			a.light(self, C + d * 30.0 + Vector3(0, 6.0, 0), Color("#a58cff"), 1.4, 14.0, 110.0)

func _machine() -> void:
	# The sky's own instrument, tipped off its bearings and sunk into the eastern rock.
	for i in range(3):
		var p := Node3D.new()
		p.position = C + Vector3(49.0, 17.0, 0)
		p.rotation_degrees = [Vector3(78, 74, 0), Vector3(60, 118, 0), Vector3(96, 40, 0)][i]
		add_child(p)
		a.piece(p, "ae_ring_%d" % i, Vector3.ZERO, 0.0, {"s": [5.0, 4.6, 4.2][i], "solid": false})
		rings.append(p)
	a.piece(self, "ae_core", C + Vector3(49.0, 17.0, 0), 0.0, {"s": 2.4, "solid": false, "swap": {"ae_lens": "ae_violet"}})
	a.light(self, C + Vector3(44.0, 16.0, 0), Color("#8c6bff"), 3.0, 34.0, 200.0)
	for e in [[Vector3(31.0, 2.2, -13.0), Vector3(47, 30, -12)], [Vector3(31.0, 2.2, 13.0), Vector3(47, 30, 12)]]:
		a.piece(self, "ae_anchor", C + (e[0] as Vector3) + Vector3(1.4, -0.2, 0), 0.0, {"s": 0.6})
		a.chain(self, C + (e[0] as Vector3) + Vector3(1.4, 2.0, 0), C + (e[1] as Vector3), 3.0, 1.8)
	for e in [[23.0, 48.0, 1.2, 0.0], [-20.0, 44.0, 1.0, 40.0], [38.0, -38.0, 1.3, 90.0]]:
		a.shards(self, Vector3(C.x + e[0], r.terrain.height_at(C.x + e[0], C.z + e[1]) - 0.3, C.z + e[1]), 2.4 * e[2], true, e[3])
	a.shards(self, C + Vector3(27.4, 0.1, -3.4), 1.2, true, 10.0)
	a.shards(self, C + Vector3(26.6, 0.1, 4.4), 1.0)

func _cradle() -> void:
	# Where it stood: four sockets worn by four feet, the tethers cut from the inside.
	var c := C + Vector3(20.0, 0.12, 0)
	a.disc(self, c + Vector3(0, 0.35, 0), 5.4, 0.5, a.mat("ae_floor_dark"), 0.0, 36)
	for e in [[-3.2, -3.2], [-3.2, 3.2], [3.2, -3.2], [3.2, 3.2]]:
		a.disc(self, c + Vector3(e[0], 0.55, e[1]), 1.1, 0.3, a.mat("ae_metal_plain"), 0.7, 20)
		a.chain(self, c + Vector3(e[0], 0.7, e[1]), c + Vector3(e[0] * 1.9, 0.42, e[1] * 1.7), 0.1, 0.55)
	# Ramps so the dais never trips a dodge.
	for t in range(12):
		var d := Vector3(cos(TAU * t / 12.0), 0, sin(TAU * t / 12.0))
		a.ramp(self, c + d * 6.8 + Vector3(0, -0.02, 0), c + d * 5.2 + Vector3(0, 0.35, 0), 3.4, 0.3)
	r.record(self, C + Vector3(17.6, 0.12, 9.4), "a_empty_cradle", "note", 120.0)

func refresh() -> void:
	floor_mat.set_shader_parameter("live", 0.4 if GameState.has_flag("puzzle.a_crown.solved") else 0.0)

func tick(delta: float) -> void:
	for i in range(rings.size()):
		rings[i].rotate_object_local(Vector3.UP, delta * [0.012, -0.018, 0.026][i])
