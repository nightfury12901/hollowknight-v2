extends RefCounted
## Who stands where in the Drowned Kingdom. Same shape as combat_director.gd's SQUADS. (The nave, the tree and the queen's court bring their own.)

static func squads(r) -> Dictionary:
	var q := func(name_: String, x: float, y: float, z: float, wake: float, foes: Array) -> Dictionary:
		var out := []
		for f in foes:
			var e: Dictionary = (f[4] as Dictionary).duplicate() if f.size() > 4 else {}
			out.append([f[0], Vector2(f[1], f[2] + r.Z0), f[3], e])
		return {"region": "drowned", "name": name_, "center": r.at(x, y, z), "trigger": wake, "leash": 30.0, "own_y": true, "foes": out}
	return {
		"d_quay": q.call("THE GATE WATCH", 0, 13.2, 56, 24.0, [["drowned_guard", -7, 56, 0], ["drowned_guard", 4, 60, 0]]),
		"d_salt": q.call("THE HARBOUR WATCH", -52, 11.7, 184, 20.0, [["drowned_guard", -54, 187, 330], ["drowned_guard", -47, 188, 20], ["hollow_diver", -50, 191, 0]]),
		"d_cradle": q.call("THE LAST GUESTS", 52, 11.7, 184, 19.0, [["sea_dancer", 49, 184, 60], ["sea_dancer", 55, 187, 20], ["sea_dancer", 52, 190, 0]]),
		"d_garden": q.call("WHAT THE LAMPS DRAW", 118, 13, 268, 18.0, [["abyssal_stalker", 121, 264, 30], ["abyssal_stalker", 115, 272, 60], ["abyssal_stalker", 122, 272, 60]]),
		"d_yard": q.call("THE WHEELWRIGHTS", 0, 13, 272, 24.0, [["drowned_guard", -7, 275, 0], ["drowned_guard", 7, 275, 0], ["hollow_diver", 0, 280, 0]]),
		"d_stair": q.call("THE QUEEN'S STAIR", 0, 14.4, 332, 22.0, [["royal_guardian", -5, 335, 0], ["drowned_guard", 6, 333, 0]]),
		"d_hall": q.call("THE HOUSEHOLD", 0, 14.4, 376, 20.0, [["royal_guardian", 5, 378, 0], ["sea_dancer", -5, 376, 0], ["sea_dancer", 0, 382, 0]]),
	}
