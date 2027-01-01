extends RefCounted
## Who is still down here. Few, and none of them is angry: the Even, all in step, and the Undone, who sit until somebody comes near.

static func squads(r) -> Dictionary:
	var q := func(name_: String, x: float, y: float, z: float, wake: float, foes: Array) -> Dictionary:
		var out := []
		for f in foes:
			var e: Dictionary = (f[4] as Dictionary).duplicate() if f.size() > 4 else {}
			out.append([f[0], Vector2(f[1], f[2] + r.Z0), f[3], e])
		return {"region": "depths", "name": name_, "center": r.at(x, y, z), "trigger": wake, "leash": 30.0, "own_y": true, "foes": out}
	return {
		"d_shift": q.call("THE MORNING SHIFT", 92, 14, 107, 13.0, [["the_even", 90, 105, 0], ["the_even", 93, 105, 0], ["the_even", 96, 105, 0]]),
		"d_forty": q.call("FORTY UP", 95, 14, 125, 12.0, [["the_even", 89, 125, 0], ["the_even", 92, 125, 0], ["the_even", 95, 125, 0], ["the_even", 98, 125, 0]]),
		"d_quay": q.call("THE ONES WHO DIDN'T TAKE", 44, 6, 172, 11.0, [["the_undone", 46, 175, 0], ["the_undone", 38, 173, 30]]),
		"d_square": q.call("THE SQUARE", 62, 8, 216, 13.0, [["the_undone", 57, 215, 0], ["the_undone", 67, 215, 0], ["the_undone", 62, 211, 0]]),
		"d_court": q.call("THE DEAD KING'S GUESTS", -86, 8, 228, 13.0, [["the_undone", -90, 227, 0], ["the_undone", -82, 227, 0], ["the_even", -88, 234, 0], ["the_even", -84, 234, 0]]),
		"d_root": q.call("THE ROOT", 14, 20, 336, 11.0, [["the_undone", 15, 339, 0], ["the_undone", 20, 333, 0], ["the_undone", 12, 343, 0]]),
	}
