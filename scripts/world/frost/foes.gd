extends RefCounted
## Who stands where in the Frostbound Expanse (the shape of combat_director.gd's SQUADS). The road is empty on purpose, and so is the Edge.

static func squads(r) -> Dictionary:
	var q := func(name_: String, x: float, y: float, z: float, wake: float, foes: Array) -> Dictionary:
		var out := []
		for f in foes:
			var e: Dictionary = (f[4] as Dictionary).duplicate() if f.size() > 4 else {}
			out.append([f[0], Vector2(f[1], f[2] + r.Z0), f[3], e])
		return {"region": "frost", "name": name_, "center": r.at(x, y, z), "trigger": wake, "leash": 30.0, "own_y": true, "foes": out}
	return {
		"f_gap": q.call("THE FAR SIDE OF THE BRIDGE", -4, 36, 149, 17.0, [["frost_wraith", -10, 149, 0], ["memory_shade", 5, 149, 0]]),
		"f_lake": q.call("WHAT THE WIND KEPT", 4, 20, 214, 20.0, [["frost_wraith", 0, 218, 0], ["frost_wraith", 11, 214, 40], ["memory_shade", 4, 222, 0]]),
		"f_battle": q.call("THE SEVENTH MORNING", 68, 22.4, 200, 15.0, [["forgotten_knight", 66, 203, 0], ["frost_wraith", 74, 205, 0]]),
		"f_shore": q.call("OUT OF THE VILLAGE", -98, 21, 218, 16.0, [["memory_shade", -98, 221, 0], ["memory_shade", -91, 222, 0], ["memory_shade", -104, 217, 60]]),
		"f_spires": q.call("THE LAMPLIGHTERS", 112, 46, 256, 14.0, [["forgotten_knight", 114, 262, 0], ["memory_shade", 121, 258, 60]]),
		"f_choir": q.call("THE CUTTERS", -122, 4, 296, 17.0, [["crystalbound", -128, 300, 0], ["crystalbound", -114, 299, 0]]),
		"f_lower": q.call("THE LOWER STREET", 0, 34, 286, 15.0, [["frost_sentinel", -4, 290, 0], ["frost_sentinel", 4, 290, 0]]),
		"f_middle": q.call("THE SQUARE", 22, 44, 326, 15.0, [["forgotten_knight", 24, 329, 60], ["memory_shade", 18, 332, 0], ["frost_wraith", 28, 324, 60]]),
		"f_court": q.call("THE KING'S DOOR", 0, 72, 409, 17.0, [["frost_sentinel", -5, 414, 0], ["frost_sentinel", 5, 414, 0], ["crystalbound", 0, 417, 0]]),
		"f_home": q.call("ON THE WAY DOWN", 0, 54, 366, 15.0, [["memory_shade", -5, 362, 180], ["memory_shade", 6, 360, 180]]).merged({"needs": "echo.hers"}),
		"f_hall": q.call("THE HOUSEHOLD", 0, 72, 444, 13.0, [["forgotten_knight", -4, 449, 0], ["forgotten_knight", 4, 449, 0]]),
	}
