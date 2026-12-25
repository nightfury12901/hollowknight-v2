extends Node3D
## What the last of the Order left behind: candles still burning before the watchers, arms racked or dropped
## where the line broke, stores that were never carried out. Looks only: no colliders, nothing to pick up.
const Cut := preload("res://scripts/world/sanctuary/sanctuary_stone.gd")
const SPOTS := [
	# kind, x, z, yaw, scale, fixed floor (NAN = the ground)
	["sn_candles", -3.2, -29.0, 0.0, 1.0, NAN], ["sn_candles", 3.4, -29.4, 80.0, 0.9, NAN], ["sn_candles", 21.4, 10.6, 30.0, 1.0, 2.12], ["sn_candles", 21.2, 17.0, 140.0, 0.9, 2.12],
	["sn_candles", 5.2, 85.0, 0.0, 1.0, NAN], ["sn_candles", -5.4, 85.2, 60.0, 1.0, NAN], ["sn_candles", -57.0, 24.2, 0.0, 0.9, -0.5], ["sn_candles", -46.6, 24.4, 200.0, 0.9, -0.5],
	["sn_candles", 40.6, -23.4, 0.0, 0.9, NAN], ["sn_candles", -7.0, -95.8, 0.0, 1.0, NAN], ["sn_candles", 10.0, -95.8, 90.0, 1.0, NAN],
	["sn_arms", -41.6, 37.5, 90.0, 1.0, -0.55], ["sn_arms", -62.8, 27.5, -90.0, 1.0, -0.55], ["sn_arms", 13.5, -30.4, 180.0, 1.0, NAN], ["sn_arms", -20.5, 29.2, 10.0, 1.0, NAN], ["sn_arms", -7.4, -55.6, 200.0, 1.0, NAN],
	["sn_arms", 30.4, -6.8, -80.0, 1.0, NAN], ["sn_arms", 6.6, -82.0, 40.0, 1.0, NAN],
	["sn_stores", 53.4, -23.0, 20.0, 1.0, NAN], ["sn_stores", 37.6, -36.0, 100.0, 1.0, NAN], ["sn_stores", -40.4, 41.0, 0.0, 1.0, -0.55], ["sn_stores", -7.6, -67.5, 160.0, 1.0, NAN], ["sn_stores", 58.4, -7.2, 30.0, 1.0, NAN], ["sn_stores", -29.8, -29.0, 60.0, 1.0, NAN],
]

func build(k) -> int:
	var stood: Array[Vector3] = []
	for n in get_tree().get_nodes_in_group("interactables"):
		if n is Node3D:
			stood.append((n as Node3D).global_position)
	var placed := 0
	for e in SPOTS:
		var p := Vector3(e[1], 0.0, e[2])
		p.y = k.gy(p.x, p.z) - 0.03 if is_nan(e[5]) else float(e[5])
		if stood.any(func(q): return Vector2(q.x - p.x, q.z - p.z).length() < 1.7 and absf(q.y - p.y) < 4.0):
			continue
		var inst := Cut.piece(self, e[0], p, e[3], e[4], 45.0)
		if inst == null:
			continue
		placed += 1
		if is_nan(e[5]) and e[0] != "sn_candles":        # lie with the slope
			var up := Vector3(k.gy(p.x - 0.8, p.z) - k.gy(p.x + 0.8, p.z), 1.6, k.gy(p.x, p.z - 0.8) - k.gy(p.x, p.z + 0.8)).normalized()
			inst.basis = Basis(Quaternion(Vector3.UP, up)) * inst.basis
		if e[0] == "sn_candles":
			k.light(self, p + Vector3(0, 0.55, 0), Color("#ffb45c"), 0.7, 4.5)
	return placed
