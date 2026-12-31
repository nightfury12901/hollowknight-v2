extends RefCounted
## Who stands where in Ashen Reach. Same shape as combat_director.gd's SQUADS.

static func squads(r) -> Dictionary:
	var q := func(name_: String, x: float, y: float, z: float, wake: float, foes: Array) -> Dictionary:
		var out := []
		for f in foes:
			var e: Dictionary = (f[4] as Dictionary).duplicate() if f.size() > 4 else {}
			out.append([f[0], Vector2(f[1], f[2] + r.Z0), f[3], e])
		return {"region": "ashen", "name": name_, "center": r.at(x, y, z), "trigger": wake, "leash": 34.0, "own_y": true, "foes": out}
	return {
		"s_farm": q.call("THE FARM HOUNDS", -36, 32, 50, 30.0, [["slag_hound", -40, 44, 150], ["slag_hound", -30, 58, 200], ["slag_hound", -46, 58, 120]]),
		"s_wagons": q.call("THE ROAD WATCH", 20, 30, 84, 30.0, [["ash_soldier", 16, 88, 0], ["ash_soldier", 24, 90, 340], ["ash_bellows", 30, 94, 330]]),
		"s_cairn": q.call("WHAT SLEEPS IN CAIRN", 88, 20, 184, 26.0, [["slag_hound", 90, 176, 90], ["slag_hound", 94, 188, 120], ["ash_bellows", 98, 182, 90]]),
		"s_anvil": q.call("THE ANVIL GUARD", 128, 31, 280, 32.0, [["ash_soldier", 122, 280, 60], ["ash_soldier", 132, 278, 60], ["slag_hound", 128, 288, 0]]),
		"s_depths": q.call("THE PIT CREW", 0, -38, 412, 22.0, [["slag_hound", -3, 412, 0], ["slag_hound", 4, 410, 0], ["ash_bellows", 1, 419, 0]]),
		"s_deep": q.call("THE LAST SHIFT", -8, -36, 482, 24.0, [["ash_soldier", -10, 480, 40], ["ash_soldier", -4, 485, 40], ["ash_bellows", -14, 485, 60]]),
		"s_court": q.call("THE CITADEL COURT", 0, 30, 376, 30.0, [["ash_soldier", -5, 376, 0], ["ash_soldier", 5, 376, 0], ["ash_soldier", 0, 379, 0], ["ash_bellows", -13, 383, 340], ["ash_bellows", 13, 383, 20]]),
		"s_halls": q.call("THE TYRANT'S OWN", 0, 36, 428, 22.0, [["ash_soldier", -5, 428, 0], ["ash_soldier", 5, 428, 0], ["slag_hound", 0, 434, 0]]),
	}
