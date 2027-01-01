extends "res://scripts/story/chapter.gd"
## Chapter 5: The Drowned Kingdom (docs/story/CHAPTER_5_DROWNED_KINGDOM.md).

const SCENES := ["lantern_night", "second_time", "queens_mercy", "bargain", "meet_maris", "maris_end", "undertow"]
const Z := 1500.0
const LAND := Vector3(0, 25.0, 1512.0)
const I := "IONE"
const L := "LINNET"
const M := "MARIS"
const INK := {"drain": 0.55, "corner": 0.7, "keep": 0.7, "paper": 0.12}

static func w(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z + Z)

func places() -> Array:
	return [
		{"id": "c5.arrive", "at": w(0, 24, 16), "r": 10.0, "dy": 6.0, "wait": 1.6, "say": [[K, "There's a city in it."], [V, "There was."], [K, "You know this place."], [V, "Mind the steps. They're wet."]]},
		{"id": "c5.quay", "at": w(4, 13, 56), "r": 9.0, "dy": 5.0, "wait": 1.2, "say": [[K, "Who rings a bell at the sea?"], [V, "Somebody it used to listen to."]]},
		{"id": "c5.low", "at": w(0, 3.5, 80), "r": 9.0, "dy": 4.0, "wait": 1.0, "say": [[K, "They shut it from the inside."], [V, "Turn the wheel, Kael."]]},
		{"id": "c5.salt", "at": w(-47, 11.7, 136), "r": 12.0, "dy": 5.0, "wait": 1.5, "say": [[K, "People *live* here?"], [V, "Seven. It's more than I'd have thought."]]},
		{"id": "c5.cath", "at": w(-104, 13.2, 192), "r": 12.0, "dy": 6.0, "wait": 1.0, "say": [[K, "It's full to the door."], [V, "Then the way in is down."]]},
		{"id": "c5.garden", "at": w(84, 13, 200), "r": 9.0, "dy": 6.0, "wait": 1.2, "say": [[K, "Something's humming."], [V, "Is it? I'd stopped hearing it."]]},
		{"id": "c5.yard", "at": w(0, 13, 254), "r": 10.0, "dy": 6.0, "wait": 1.2, "say": [[K, "All this to move some water."], [V, "All this to be the one who tells it where to go."]]},
		{"id": "c5.terrace", "at": w(0, 14.4, 326), "r": 12.0, "dy": 6.0, "need": ["c5.bargain"], "wait": 1.0, "say": [[K, "What happens to them? If it stops."], [V, "What happens to anybody."]]},
	]

func glimpses() -> Array:
	return [
		{"id": "c5.g_mile", "at": w(0, 11.7, 188), "yaw": 0.0, "from": 44.0, "to": 14.0, "dy": 7.0, "clip": "Idle", "need": ["lantern.low"], "say": [[K, "He's not dancing."], [V, "No. He never could."]]},
		{"id": "c5.g_cath", "at": w(-130, 13.3, 197), "yaw": 180.0, "from": 34.0, "to": 12.0, "dy": 8.0, "clip": "Idle_FoldArms_Loop", "not": ["nave.crank"], "say": [[K, "Why does he only watch?"], [V, "Ask him. Go on."]]},
	]

func meets() -> Array: return ["sovereign"]

func flag(id: String) -> void:
	match id:
		"gate.open": s.talk("c5.gate", [[V, "Hold your breath. I'll count, if you like."]], 1.5)
		"nave.1": s.talk("c5.nave", [[K, "It's going down."], [V, "It was always going to. It only needed asking."]], 3.0)
		"garden.awake": s.talk("c5.tree", [[K, "I know that tune."], [V, "Yes. I taught... yes. You do."]], 4.0)
		"kept.done": s.talk("c5.ring", [[V, "She'd have been ninety-eight."], [K, "How do you know that?"], [V, "I'm good with dates."]], 3.0)
		"bell.rung": s.talk("c5.bell", [[V, "That's a horrible sound."], [K, "It's just a bell."], [V, "I know what it is."]], 2.5)
		"aqueduct.wheel": s.talk("c5.wheel", [[K, "Ione should be here for this."], [V, "She's on the east side. By the second bridge. She's nearly found it."]], 6.0)

func shots(id: String) -> Array:
	if g.far == null or not g.far.has_method("location") or g.far.location("Palace") == null:
		return []
	match id:
		"lantern_night": return _lanterns(false)
		"second_time": return _lanterns(true)
		"queens_mercy": return _mercy()
		"bargain": return _bargain()
		"meet_maris": return _meet()
		"maris_end": return _end()
		"undertow": return _undertow()
	return []

func _yaw(d: Vector3) -> float: return atan2(-d.x, -d.z)
func _on(who, d: Vector3, dist: float, a := 24.0, up := 0.0) -> Array:
	var p: Vector3 = who.bone_at("head") + Vector3.UP * 0.09 if is_instance_valid(who) else s.kael() + Vector3.UP * 1.7
	return [p + d.rotated(Vector3.UP, deg_to_rad(a)) * dist + Vector3.UP * up, p]
func _lamp(p: Vector3, col: Color, energy: float, reach := 7.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach
	g.world_root.add_child(l)
	l.global_position = p
	c.actors.append(l)
	return l
func _node(p: Vector3) -> Node3D:
	var n := Node3D.new()
	g.world_root.add_child(n)
	n.global_position = p
	c.actors.append(n)
	return n
func _hide(n, on := true) -> void:
	if is_instance_valid(n):
		var was: bool = n.visible
		n.visible = not on
		c.after.append(func(): if is_instance_valid(n): n.visible = was)
func _blink(t: float, at: float) -> float: return smoothstep(at, at + 0.1, t) * (1.0 - smoothstep(at + 0.16, at + 0.32, t))
func _says(t: float, a: float, b: float) -> float: return 0.5 * smoothstep(a, a + 0.1, t) * (1.0 - smoothstep(b - 0.2, b, t))

func _basket(p: Vector3, full: bool) -> Dictionary:
	var n := _node(p)
	thing(n, lathe(PackedVector2Array([Vector2(0.0, 0.0), Vector2(0.13, 0.0), Vector2(0.19, 0.20), Vector2(0.175, 0.20), Vector2(0.12, 0.02), Vector2(0.0, 0.02)])), Transform3D.IDENTITY, Color("#8a6238") if full else Color("#3a3830"), 0.95)
	var fruit := []
	for i in 7:
		var b := SphereMesh.new()
		b.radius = 0.042
		b.height = 0.080
		var f := _node(p)
		thing(f, b, Transform3D.IDENTITY, [Color("#c8642e"), Color("#d8a038"), Color("#b04030")][i % 3], 0.5)
		f.visible = full
		fruit.append(f)
	return {"n": n, "fruit": fruit}

## Falls out of her hands at `t` 0 and goes over; what was in it runs about the street.
func _spill(b: Dictionary, from: Vector3, t: float, water: float) -> void:
	var u := clampf(t / 0.42, 0.0, 1.0)
	var y := lerpf(from.y, water, u * u)
	(b["n"] as Node3D).global_transform = Transform3D(Basis(Vector3.RIGHT, -1.5 * smoothstep(0.2, 0.6, t)) if t > 0.0 else Basis.IDENTITY, Vector3(from.x, y + 0.02, from.z))
	for i in 7:
		var f: Node3D = b["fruit"][i]
		var a := i * 0.9 + 0.3
		var run := 1.0 - exp(-maxf(0.0, t - 0.35) * 1.6)
		f.global_position = Vector3(from.x, y + 0.16 * (1.0 - u) + 0.05, from.z) + Vector3(cos(a), 0, sin(a)) * (0.07 + (0.35 + 0.12 * (i % 3)) * run) + Vector3.UP * 0.03 * sin(t * 4.0 + i) * run

# ------------------------------------------------------------------------------------ the same evening
func _lanterns(low: bool) -> Array:
	var dis = g.far.location("District")
	var y0 := 11.7
	var wy := y0 if low else 12.0
	var k0 := w(0.6, y0, 133.0)
	var d := Vector3(0, 0, 1)
	var r := Vector3(-1, 0, 0)
	var st := {}
	var warm := _lamp(w(0.5, y0 + 3.2, 136.5), Color("#ffb46a"), 0.0 if low else 3.2, 13.0)
	var warm2 := _lamp(w(-1.5, y0 + 2.4, 131.0), Color("#ffc890"), 0.0 if low else 1.6, 8.0)
	var lady0 := w(-2.6, y0, 139.0)
	var drop := lady0 + Vector3(0.12, 1.0, -0.42)
	var bk := _basket(drop, not low)
	var dye := Vector3(0.22, 0.25, 0.23) if low else Vector3(1.1, 1.0, 0.92)
	var paint := func(n) -> void:
		if n == null: return
		for mi in n.find_children("*", "GeometryInstance3D", true, false):
			(mi as GeometryInstance3D).set_instance_shader_parameter("dye", dye)
	var lin0 := w(3.6, y0, 143.0)
	var lin1 := k0 + d * 1.75 - r * 0.25
	var kinds := ["sea_guest", "sea_dancer", "sea_guest_b"]
	var crowd := func():
		for i in 5:
			var p := w([-5.2, 4.6, -4.4, 5.6, 1.2][i], y0, [143.0, 141.0, 135.6, 147.0, 151.0][i])
			var h := _node(p)
			for q in [-1.0, 1.0]:
				var n = c.actor(kinds[(i + int(q > 0)) % 3], p + Vector3(q * 0.46, 0, 0), PI * 0.5 * q, "Walk")
				if n != null:
					n.reparent(h)
					n.play("Walk", 0.0, 0.5 if not low else 0.3)
					paint.call(n)
			st["h%d" % i] = h
	var turning := func(dt: float):
		for i in 5:
			if is_instance_valid(st.get("h%d" % i)):
				(st["h%d" % i] as Node3D).rotate_y(dt * (1.0 if not low else 0.55) * (1.0 if i % 2 else -1.0))
	for p in dis.pairs:
		_hide(p["n"])
	if low:
		return [
			# the same place to stand, the same street
			{"dur": 7.0, "fade": [0.9, 0.0], "fov": [46.0, 40.0], "hand": 0.4,
				"start": func():
					c.put_kael(k0 - d * 2.4, _yaw(d))
					c.kael("Walk_Loop", true, 0.8, 0.0, "cut")
					crowd.call()
					st["lady"] = c.actor("sea_guest_b", lady0, _yaw(-d), "Idle")
					paint.call(st["lady"]),
				"tick": func(t: float, _k: float, dt: float):
					c.step_kael((k0 - d * 2.4).lerp(k0, clampf(t / 4.0, 0.0, 1.0)), dt)
					if t > 4.0 and not st.has("still"):
						st["still"] = true
						c.kael("Idle_Loop", true, 0.8)
					turning.call(dt)
					_spill(bk, drop, 0.0, wy),
				"cues": [[1.0, func(): c.sound("wind", k0, -4.0, 0.7)]],
				"from": [k0 - d * 5.0 + r * 1.3 + Vector3.UP * 1.9, k0 + d * 6.0 + Vector3.UP * 1.2], "to": [k0 - d * 2.7 + r * 1.1 + Vector3.UP * 1.65, k0 + d * 6.0 + Vector3.UP * 1.1]},
			{"dur": 5.4, "fov": 34.0, "hand": 0.4, "blur": [3.6, 0.05],      # the same basket. There is nothing in it.
				"tick": func(t: float, _k: float, dt: float):
					turning.call(dt)
					_spill(bk, drop, t - 1.6, wy),
				"cues": [[2.05, func(): c.sound("hit_wood", drop, -4.0, 1.3)]],
				"from": [drop - d * 2.8 + r * 0.8 - Vector3.UP * 0.1, drop - Vector3.UP * 0.15], "to": [drop - d * 2.3 + r * 0.6 - Vector3.UP * 0.45, drop - Vector3.UP * 0.75]},
			{"dur": 5.0, "fov": 28.0, "hand": 0.7, "blur": [2.0, 0.09],
				"start": func(): c.put_kael(k0, _yaw(d)); c.kael("Idle_Loop", true, 0.8, 0.0, "cut"),
				"tick": func(t: float, _k: float, dt: float):
					turning.call(dt)
					c.face({"grief": 0.6 * smoothstep(0.0, 2.5, t), "stern": 0.2, "talk": _says(t, 1.6, 3.4)}),
				"lines": [[1.6, K, "They're still dancing.", 2.4]],
				"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.3, 1.12, k), 22.0, -0.02)},
			# and a long way off a bell, and for as long as it sounds it is just as beautiful as it was
			{"dur": 8.0, "fade": [0.0, 1.0], "fov": [44.0, 48.0], "hand": 0.4,
				"tick": func(t: float, _k: float, dt: float):
					turning.call(dt)
					var up := smoothstep(1.4, 2.6, t) * (1.0 - smoothstep(4.4, 6.4, t))
					warm.light_energy = 5.0 * up
					warm2.light_energy = 2.6 * up
					dis.lit.visible = up > 0.05
					(dis._bulb_m as StandardMaterial3D).emission_energy_multiplier = 2.6 * up
					(dis._bulb_m as StandardMaterial3D).albedo_color = Color("#3a3c34").lerp(Color("#ffcf8e"), up)
					var dy := Vector3(0.22, 0.25, 0.23).lerp(Vector3(1.1, 1.0, 0.92), up)
					for i in 5:
						for mi in (st["h%d" % i] as Node).find_children("*", "GeometryInstance3D", true, false):
							(mi as GeometryInstance3D).set_instance_shader_parameter("dye", dy),
				"cues": [[1.2, func(): c.sound("parry", w(0, 14, 190), 4.0, 0.40)], [1.3, func(): c.sound("hit_metal_heavy", w(0, 14, 190), -2.0, 0.4)], [6.8, func(): dis.on_tide(true)]],
				"lines": [[5.0, V, "It was a very good party.", 2.4]],
				"from": [k0 - d * 2.4 - r * 1.2 + Vector3.UP * 1.7, k0 + d * 6.0 + Vector3.UP * 1.4], "to": [k0 - d * 3.4 - r * 1.5 + Vector3.UP * 2.1, k0 + d * 6.0 + Vector3.UP * 1.5]},
		]
	var wide_from := [k0 - d * 5.0 + r * 1.3 + Vector3.UP * 1.9, k0 + d * 6.0 + Vector3.UP * 1.6]
	var wide_to := [k0 - d * 2.7 + r * 1.1 + Vector3.UP * 1.65, k0 + d * 6.0 + Vector3.UP * 1.1]
	return [
		{"dur": 7.2, "fade": [0.9, 0.0], "fov": [46.0, 40.0], "hand": 0.4,
			"start": func():
				c.put_kael(k0 - d * 2.4, _yaw(d))
				c.kael("Walk_Loop", true, 0.8, 0.0, "cut")
				crowd.call()
				st["lady"] = c.actor("sea_guest_b", lady0, _yaw(-d), "Idle")
				st["lin"] = c.actor("linnet", lin0, _yaw(-d), "Idle"),
			"tick": func(t: float, _k: float, dt: float):
				c.step_kael((k0 - d * 2.4).lerp(k0, clampf(t / 4.6, 0.0, 1.0)), dt)
				if t > 4.6 and not st.has("still"):
					st["still"] = true
					c.kael("Idle_Loop", true, 0.8)
				turning.call(dt)
				_spill(bk, drop, t - 3.2, wy),
			"cues": [[0.4, func(): c.sound("birdsong", k0, -8.0, 0.7)], [3.6, func(): c.sound("hit_wood", drop, -5.0, 1.3)], [4.4, func(): if st["lin"] != null: st["lin"].walk(lin1, 2.7, "Jog_Fwd_Loop" if st["lin"].has("Jog_Fwd_Loop") else "Walk_Loop")]],
			"from": wide_from, "to": wide_to},
		{"dur": 5.2, "fov": 34.0, "hand": 0.5, "blur": [2.2, 0.07],
			"start": func(): if st["lin"] != null: st["lin"].at(lin1, _yaw(-d)); st["lin"].play("Talk", 0.0); st["lin"].bow(-0.6),
			"tick": func(_t: float, _k: float, dt: float): turning.call(dt),
			"lines": [[0.8, L, "You came again! Where's the lady?", 3.0]],
			"look": func(_t: float, k: float) -> Array: return _on(st["lin"], -d, lerpf(1.35, 1.2, k), -20.0, 0.16)},
		{"dur": 3.2, "fov": 28.0, "hand": 0.7, "blur": [2.0, 0.09],
			"tick": func(t: float, _k: float, dt: float):
				turning.call(dt)
				c.face({"stern": 0.2, "talk": _says(t, 0.9, 1.9)}),
			"lines": [[0.9, K, "What lady?", 1.4]],
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.25, 1.15, k), 24.0, -0.10)},
		{"dur": 6.6, "fov": 32.0, "hand": 0.5, "blur": [2.2, 0.07],
			"tick": func(_t: float, _k: float, dt: float): turning.call(dt),
			"lines": [[0.5, L, "*Your* lady. She does your voice when you're being cross.", 3.8]],
			"cues": [[4.7, func(): if st["lin"] != null: st["lin"].bow(0.0); st["lin"].walk(w(-3.4, y0, 141.6), 2.4)]],
			"look": func(t: float, k: float) -> Array:
				return _on(st["lin"], -d, 1.25, -20.0, 0.16) if t < 4.7 else [k0 + d * 0.55 - r * 0.45 + Vector3.UP * 1.25, st["lin"].bone_at("head") if st["lin"] != null else lin1]},
		# The bell. Everybody stops, and goes back to where they were standing.
		{"dur": 5.0, "fov": 44.0, "hand": 0.2,
			"cues": [[0.6, func():
					c.sound("parry", w(0, 14, 190), 5.0, 0.36)
					c.sound("hit_metal_heavy", w(0, 14, 190), 0.0, 0.36)
					for i in 5:
						for n in (st["h%d" % i] as Node).get_children():
							if n.has_method("play") and n.get("ap") != null: n.ap.speed_scale = 0.0
					if st["lin"] != null: st["lin"].at(st["lin"].global_position, st["lin"].global_rotation.y); st["lin"].set("_walk", []); st["lin"].play("Idle", 0.1, 0.0)],
				[2.6, func(): c.sound("silence", k0, 0.0, 0.5)]],
			"tick": func(t: float, _k: float, dt: float):
				if t < 0.6: turning.call(dt)
				elif t > 2.4: turning.call(-dt * 3.4)
				var u := smoothstep(2.4, 4.6, t)
				if st["lin"] != null: st["lin"].global_position = (st["lin"].global_position as Vector3).lerp(lin0, u * 0.2)
				_spill(bk, drop, lerpf(4.0, 0.0, u), wy)
				warm.light_energy = 3.2 * (1.0 - 0.75 * smoothstep(0.6, 1.2, t) * (1.0 - smoothstep(3.6, 4.8, t))),
			"from": wide_to, "to": wide_to},
		{"dur": 4.6, "fov": 34.0, "hand": 0.4, "blur": [3.6, 0.05],
			"start": func():
				for i in 5:
					for n in (st["h%d" % i] as Node).get_children():
						if n.has_method("play") and n.get("ap") != null: n.ap.speed_scale = 1.0
				if st["lin"] != null: st["lin"].at(lin0, _yaw(-d)),
			"tick": func(t: float, _k: float, dt: float):
				turning.call(dt)
				_spill(bk, drop, t - 1.5, wy),
			"cues": [[1.9, func(): c.sound("hit_wood", drop, -5.0, 1.3)], [2.2, func(): if st["lin"] != null: st["lin"].walk(lin1, 2.2)]],
			"from": [drop - d * 2.8 + r * 0.8 - Vector3.UP * 0.1, drop - Vector3.UP * 0.15], "to": [drop - d * 2.3 + r * 0.6 - Vector3.UP * 0.35, drop - Vector3.UP * 0.65]},
		{"dur": 4.4, "fov": 34.0, "hand": 0.5, "blur": [2.2, 0.07],
			"start": func(): if st["lin"] != null: st["lin"].at(lin1, _yaw(-d)); st["lin"].play("Talk", 0.0); st["lin"].bow(-0.6),
			"tick": func(_t: float, _k: float, dt: float): turning.call(dt),
			"lines": [[0.8, L, "You came again! Where's the lady?", 3.0]],
			"look": func(_t: float, k: float) -> Array: return _on(st["lin"], -d, lerpf(1.35, 1.2, k), -20.0, 0.16)},
		{"dur": 4.0, "fade": [0.0, 0.8], "fov": [28.0, 25.0], "hand": 0.8, "blur": [2.0, 0.09],
			"tick": func(t: float, _k: float, dt: float):
				turning.call(dt)
				c.face({"grief": 0.6 * smoothstep(0.2, 2.4, t), "blink": _blink(t, 1.4)}),
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.2, 1.02, k), 20.0, -0.03)},
	]

# ------------------------------------------------------------------------------------ the queen's mercy
func _mercy() -> Array:
	var h = g.combat.ink.shadow
	var q := w(0, 14.4, 338.0)
	var d := Vector3(0, 0, -1)       # what she looks at: her people, below the rail
	var r := d.cross(Vector3.UP)
	var man := q + r * 0.95 - d * 0.15
	var wy := 14.88
	var st := {}
	var back: Vector3 = g.player.global_position
	var byaw: float = g.player.rotation.y
	c.after.append(func():
		g._place_player(back, byaw)
		if h != null: h.go(0.3))
	var sea := _node(Vector3.ZERO)
	g.far.art.sheet(sea, w(0, wy, 330.0), Vector2(60, 60), "tide", {"clear": 0.5})
	var rail := _node(Vector3.ZERO)
	g.far.art.rail(rail, w(-6, 14.4, 336.6), w(6, 14.4, 336.6), 0.0)
	_lamp(q + d * 1.6 + Vector3.UP * 2.4, Color("#ffcf96"), 2.4, 8.0)
	_lamp(q + d * 7.0 + Vector3.UP * 3.0, Color("#9ab8d8"), 3.0, 14.0)
	var people := func():
		for i in 12:
			var p := q + d * (5.0 + 1.7 * (i / 4)) + r * (-4.2 + 2.6 * (i % 4) + 0.6 * sin(i * 2.0)) - Vector3.UP * 0.35
			var n = c.actor(["sea_guest", "sea_dancer", "sea_guest_b", "vh_weaver_b"][i % 4], p, _yaw(-d) + sin(i * 3.1) * 0.7, "Talk")
			if n != null: n.play("Talk", 0.0, 2.4 + 0.3 * (i % 3), true, i * 0.3)
			st["p%d" % i] = n
		st["lin"] = c.actor("linnet", q + d * 4.2 + r * 0.5 - Vector3.UP * 0.30, _yaw(-d), "Idle")
	var scream := func(t: float):
		if int(t * 2.2) != int(st.get("sc", -1)):
			st["sc"] = int(t * 2.2)
			c.sound(["oath_breath", "oath_breath", "wind"][int(t * 2.2) % 3], q + d * 6.0, 2.0, 1.5 + 0.3 * sin(t * 5.0))
	return [
		{"dur": 6.4, "fade": [0.8, 0.0], "fov": [44.0, 38.0], "hand": 0.9, "ink": INK,
			"start": func():
				c.put_kael(q - d * 40.0, 0.0)
				g.player.visible = false
				c.after.append(func(): g.player.visible = true)
				st["maris"] = c.actor("maris", q, _yaw(d), "Idle")
				people.call()
				if h != null:
					h.uncrowned()
					h.stand(man, _yaw(d), "Idle_Loop", 0.8)
					h.edges(false),
			"tick": func(t: float, _k: float, _d: float): scream.call(t),
			"from": [q - d * 4.4 - r * 0.6 + Vector3.UP * 2.2, q + d * 5.0 + Vector3.UP * 0.8], "to": [q - d * 3.0 - r * 0.2 + Vector3.UP * 2.0, q + d * 5.0 + Vector3.UP * 0.7]},
		{"dur": 9.4, "fov": 32.0, "hand": 0.6, "ink": INK, "blur": [2.6, 0.06],
			"tick": func(t: float, _k: float, _d: float): scream.call(t),
			"lines": [[0.8, "THE MAN", "I can stop it here. This minute, if you like.", 3.6], [5.0, "THE MAN", "Or an hour ago, when they were dancing.", 3.2]],
			"from": [man - d * 1.5 + r * 0.9 + Vector3.UP * 1.75, q + Vector3.UP * 1.62], "to": [man - d * 1.25 + r * 0.65 + Vector3.UP * 1.72, q + Vector3.UP * 1.62]},
		{"dur": 4.4, "fov": 30.0, "hand": 0.5, "ink": INK, "blur": [2.4, 0.08],
			"tick": func(t: float, _k: float, _d: float): scream.call(t),
			"lines": [[1.0, M, "What will it cost?", 2.2]],
			"look": func(_t: float, k: float) -> Array: return _on(st["maris"], d, lerpf(1.9, 1.6, k), 30.0, 0.02)},
		{"dur": 4.0, "fov": 30.0, "hand": 0.4, "ink": INK, "blur": [2.6, 0.06],
			"tick": func(t: float, _k: float, _d: float): scream.call(t),
			"lines": [[1.2, "THE MAN", "Tomorrow.", 1.8]],
			"from": [man - d * 1.7 - r * 0.2 + Vector3.UP * 1.7, man + Vector3.UP * 1.6], "to": [man - d * 1.5 - r * 0.2 + Vector3.UP * 1.7, man + Vector3.UP * 1.6]},
		{"dur": 4.6, "fov": [30.0, 26.0], "hand": 0.4, "ink": INK, "blur": [2.6, 0.07],      # one child, for a long time
			"tick": func(t: float, _k: float, _d: float): scream.call(t),
			"look": func(_t: float, k: float) -> Array: return _on(st["lin"], -d, lerpf(2.6, 2.1, k), 8.0, 0.35)},
		{"dur": 5.4, "fov": 28.0, "hand": 0.4, "ink": INK, "blur": [2.2, 0.08],
			"tick": func(t: float, _k: float, _d: float): if t < 2.6: scream.call(t),
			"cues": [[1.7, func(): if st["maris"] != null: st["maris"].bow(0.42)], [2.5, func(): if st["maris"] != null: st["maris"].bow(0.0)],
				[2.6, func():      # as if a door had been shut
					c.sound("gate_bang", q, -2.0, 1.4)
					for i in 12:
						if st["p%d" % i] != null: st["p%d" % i].play("Walk", 0.6, 0.5)]],
			"look": func(_t: float, k: float) -> Array: return _on(st["maris"], d, lerpf(1.6, 1.4, k), -24.0, 0.02)},
		{"dur": 5.6, "fade": [0.0, 1.0], "fov": 42.0, "hand": 0.3, "ink": {"drain": 0.0, "corner": 0.6, "keep": 1.0, "paper": 0.05},
			"start": func():
				for i in 12:
					if st["p%d" % i] != null: st["p%d" % i].global_rotation.y = i * 1.3,
			"tick": func(_t: float, _k: float, dt: float):
				for i in 12:
					if st["p%d" % i] != null: st["p%d" % i].rotate_y(dt * 0.9 * (1.0 if i % 2 else -1.0)),
			"cues": [[0.3, func(): c.sound("birdsong", q, 0.0, 0.6)]],
			"from": [q - d * 3.0 - r * 1.4 + Vector3.UP * 2.0, q + d * 5.0 + Vector3.UP * 0.8], "to": [q - d * 3.8 - r * 1.8 + Vector3.UP * 2.4, q + d * 5.0 + Vector3.UP * 0.8]},
	]

# ------------------------------------------------------------------------------------ what she gave for it
func _bargain() -> Array:
	var dis = g.far.location("District")
	var y0 := 11.7
	var step := w(48.93, y0 + 0.18, 136.4)
	var d := Vector3(1, 0, 0)             # from Ione to the step
	var r := d.cross(Vector3.UP)
	var i0 := w(47.85, y0, 136.4)
	var k0 := w(45.4, y0, 138.2)
	var kd := (i0 - k0).normalized()
	var st := {}
	_hide(dis.child)
	_hide(dis.ione)
	_lamp(step + Vector3(-1.0, 2.5, 0.4), Color("#ffc890"), 2.4, 7.0)
	var cold := _lamp(i0 + Vector3(-0.6, 2.2, 1.0), Color("#8ab4d8"), 0.8, 6.0)
	var pages := _node(i0)
	var leaves: Array[MeshInstance3D] = []
	for i in 7:
		var b := BoxMesh.new()
		b.size = Vector3(0.15, 0.002, 0.21)
		leaves.append(thing(pages, b, Transform3D(Basis(Vector3.UP, 0.22 * (i - 3)), Vector3(0.035 * (i - 3), 0.007 * i, 0)), Color("#e8dcc0"), 0.9))
	pages.visible = false
	var hold := func():
		if is_instance_valid(st.get("ione")):
			pages.global_position = (st["ione"].bone_at("hand_l") + st["ione"].bone_at("hand_r")) * 0.5 + d * 0.10 + Vector3.UP * 0.05
			pages.global_rotation = Vector3(0, _yaw(d), 0)
	return [
		{"dur": 6.4, "fade": [0.9, 0.0], "fov": [42.0, 37.0], "hand": 0.4,
			"start": func():
				c.put_kael(k0, _yaw(kd))
				c.kael("Idle_Loop", true, 0.8, 0.0, "cut")
				st["lin"] = c.actor("linnet", step, _yaw(-d), "Sit")
				st["ione"] = c.actor("ione", i0, _yaw(d), "Idle")
				if st["ione"] != null: st["ione"].kneel(),
			"cues": [[0.6, func(): c.sound("wind", k0, -8.0, 0.9)]],
			"from": [k0 - kd * 2.0 + r * 0.9 + Vector3.UP * 1.9, step + Vector3.UP * 0.8], "to": [k0 - kd * 0.6 + r * 0.8 + Vector3.UP * 1.6, step + Vector3.UP * 0.7]},
		{"dur": 3.8, "fov": 32.0, "hand": 0.4, "blur": [2.2, 0.08],
			"lines": [[1.0, L, "Are you lost?", 1.8]],
			"look": func(_t: float, k: float) -> Array: return _on(st["lin"], -d, lerpf(1.45, 1.3, k), -28.0, 0.02)},
		{"dur": 3.8, "fov": 30.0, "hand": 0.5, "blur": [2.0, 0.09],
			"start": func(): if st["ione"] != null: st["ione"].bow(-0.3),
			"lines": [[1.3, I, "Yes.", 1.4]],
			"look": func(_t: float, k: float) -> Array: return _on(st["ione"], d, lerpf(1.35, 1.22, k), 26.0, 0.03)},
		{"dur": 5.4, "fov": 32.0, "hand": 0.4, "blur": [2.2, 0.08],
			"lines": [[0.6, L, "You can wait here till someone comes.", 2.4], [3.2, L, "That's what I'm doing.", 1.8]],
			"look": func(_t: float, k: float) -> Array: return _on(st["lin"], -d, lerpf(1.35, 1.25, k), -26.0, 0.02)},
		# It speaks, and she lifts her head. She can hear it too.
		{"dur": 9.6, "fov": [31.0, 27.0], "hand": 0.5, "blur": [2.0, 0.09],
			"cues": [[0.4, func(): c.sound("void", i0, -4.0, 0.5)], [1.2, func(): if st["ione"] != null: st["ione"].bow(-0.85)]],
			"tick": func(t: float, _k: float, _d: float): cold.light_energy = 0.8 + 2.2 * smoothstep(0.4, 3.0, t),
			"lines": [[0.6, V, "She could know you.", 1.8], [2.8, V, "She could be dry, and warm, and know you.", 3.0], [6.6, V, "Give me the pages.", 2.0]],
			"look": func(_t: float, k: float) -> Array: return _on(st["ione"], d, lerpf(1.35, 1.1, k), 30.0, 0.0)},
		{"dur": 4.8, "fov": 27.0, "hand": 0.9, "blur": [1.8, 0.09],      # he looks at his own sword as if it had bitten him
			"cues": [[0.2, func(): c.sound("oath_breath", k0, -4.0, 0.5)]],
			"tick": func(t: float, _k: float, _d: float): c.face({"grief": 0.7, "stern": 0.3, "talk": _says(t, 1.6, 2.9)}),
			"lines": [[1.6, K, "Ione. Don't.", 1.8]],
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.2, 1.08, k), 24.0, -0.03)},
		{"dur": 5.0, "fov": 34.0, "hand": 0.4, "blur": [3.0, 0.06],
			"start": func(): if st["ione"] != null: st["ione"].bow(0.0),
			"lines": [[1.2, I, "Tell me you wouldn't.", 2.4]],
			"from": [i0 - d * 2.1 + r * 0.5 + Vector3.UP * 1.25, i0 + Vector3.UP * 1.0], "to": [i0 - d * 1.8 + r * 0.45 + Vector3.UP * 1.2, i0 + Vector3.UP * 1.0]},
		{"dur": 3.4, "fov": 25.0, "hand": 0.9, "blur": [1.8, 0.09],      # he can't
			"tick": func(t: float, _k: float, _d: float): c.face({"grief": 0.9, "blink": _blink(t, 1.6)}),
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.08, 1.0, k), 18.0, -0.02)},
		{"dur": 8.6, "fov": 26.0, "hand": 0.4, "blur": [1.2, 0.06],      # the pages, one by one
			"start": func():
				pages.visible = true
				if st["ione"] != null: st["ione"].bow(0.5),
			"tick": func(t: float, _k: float, _d: float):
				hold.call()
				for i in 7:
					var u := smoothstep(1.0 + i * 0.95, 1.8 + i * 0.95, t)
					(leaves[6 - i].material_override as StandardMaterial3D).albedo_color = Color("#e8dcc0").lerp(Color("#070609"), u),
			"cues": range(7).map(func(i): return [1.0 + i * 0.95, func(): c.sound("silence", i0, -5.0 + i * 0.5, 1.5 - i * 0.09)]),
			"look": func(_t: float, k: float) -> Array:
				var p := pages.global_position
				return [p + Vector3.UP * lerpf(0.62, 0.5, k) + r * 0.42 + d * 0.28, p]},
		{"dur": 6.6, "fov": [31.0, 27.0], "hand": 0.4, "blur": [2.0, 0.08],
			"start": func(): pages.visible = false,
			"cues": [[0.8, func(): c.sound("birdsong", step, -6.0, 0.8)], [2.0, func(): if st["lin"] != null: st["lin"].play("Talk", 0.5)]],
			"lines": [[2.4, L, "Mama!", 1.3], [4.0, L, "You took *ages.*", 2.0]],
			"look": func(_t: float, k: float) -> Array: return _on(st["lin"], -d, lerpf(1.4, 1.15, k), -20.0, 0.02)},
		# Ten seconds. Nobody who sees it should be able to say that she was wrong.
		{"dur": 11.0, "fade": [0.0, 1.4], "fov": [29.0, 24.0], "hand": 0.3, "blur": [1.7, 0.10],
			"start": func():
				if st["lin"] != null:      # in her arms: the small dark head against her shoulder
					st["lin"].at(i0 + d * 0.30 + r * 0.17 - Vector3.UP * 0.10, _yaw(-d) - 0.35)
					st["lin"].play("Idle", 0.0, 0.5)
					st["lin"].bow(0.55)
				if st["ione"] != null: st["ione"].bow(-0.12),
			"cues": [[0.8, func(): c.sound("oath_breath", i0, -4.0, 1.3)], [4.6, func(): c.sound("oath_breath", i0, -6.0, 1.25)]],
			"look": func(_t: float, k: float) -> Array: return _on(st["ione"], d, lerpf(1.7, 1.4, k), 34.0, 0.0).map(func(q): return q - Vector3.UP * 0.13)},
	]

# ------------------------------------------------------------------------------------ Queen Maris
func _meet() -> Array:
	var m := w(0, 13.6, 446.0)
	var k0 := w(0, 13.6, 424.0)
	var d := Vector3(0, 0, 1)
	var r := Vector3(-1, 0, 0)
	var st := {}
	_lamp(m + Vector3(1.5, 3.0, -2.0), Color("#ffd8a4"), 2.6, 9.0)
	c.after.append(func(): g._place_player(k0 + Vector3.UP * 0.95, _yaw(d)))
	return [
		{"dur": 7.2, "fade": [0.8, 0.0], "fov": [62.0, 50.0], "hand": 0.4,      # the sea, standing up
			"start": func():
				c.put_kael(k0 - d * 9.0, _yaw(d))
				c.kael("Walk_Loop", true, 1.0, 0.0, "cut")
				st["maris"] = c.actor("maris", m, _yaw(d), "Idle")
				for i in 14:
					var p := m + d * (3.0 + 1.6 * (i % 3)) + r * (-8.4 + 1.3 * i)
					var n = c.actor(["sea_guest", "sea_dancer", "sea_guest_b"][i % 3], p, _yaw(-d) + 0.4 * sin(i * 1.7), "Idle")
					if n != null: n.play("Idle", 0.0, 0.9, true, i * 0.37)
					st["g%d" % i] = n,
			"tick": func(t: float, _k: float, dt: float): c.step_kael((k0 - d * 9.0).lerp(k0, clampf(t / 7.0, 0.0, 1.0)), dt),
			"cues": [[0.4, func(): c.sound("giant_step", m, -2.0, 0.45)], [2.0, func(): c.sound("wind", m, -2.0, 0.6)]],
			"from": [k0 - d * 12.0 + r * 3.0 + Vector3.UP * 1.2, k0 + d * 14.0 + Vector3.UP * 9.0], "to": [k0 - d * 4.0 + r * 2.2 + Vector3.UP * 1.7, m + Vector3.UP * 2.4]},
		{"dur": 5.0, "fov": [36.0, 32.0], "hand": 0.4, "blur": [4.0, 0.04],
			"start": func():
				c.put_kael(k0, _yaw(d))
				c.kael("Idle_Loop", true, 0.8, 0.0, "cut"),
			"cues": [[1.6, func(): if st["maris"] != null: st["maris"].turn(_yaw(-d), 2.2)], [1.8, func():
				for i in 14:
					if st["g%d" % i] != null: st["g%d" % i].bow(0.0)
				c.sound("silence", m, -2.0, 0.7)]],
			"from": [m - d * 4.6 + r * 1.2 + Vector3.UP * 1.5, m + Vector3.UP * 1.45], "to": [m - d * 3.6 + r * 0.9 + Vector3.UP * 1.5, m + Vector3.UP * 1.5]},
		{"dur": 4.4, "fov": 34.0, "hand": 0.4, "blur": [2.4, 0.05],      # what he has brought in on his boots
			"from": [k0 + d * 1.7 + r * 0.5 + Vector3.UP * 0.35, k0 + Vector3.UP * 0.12], "to": [k0 + d * 1.5 + r * 0.4 + Vector3.UP * 0.75, k0 + Vector3.UP * 0.7]},
		{"dur": 6.2, "fov": [30.0, 27.0], "hand": 0.4, "blur": [2.4, 0.07],
			"start": func(): if st["maris"] != null: st["maris"].bow(0.35),
			"cues": [[1.0, func(): if st["maris"] != null: st["maris"].bow(0.0)]],
			"lines": [[1.4, M, "You're tracking tomorrow all over my floor.", 3.6]],
			"look": func(_t: float, k: float) -> Array: return _on(st["maris"], -d, lerpf(2.0, 1.6, k), 22.0, -0.02)},
		{"dur": 4.6, "fade": [0.0, 0.5], "fov": 40.0, "hand": 0.4,
			"cues": [[0.8, func(): if st["maris"] != null: st["maris"].play("Block", 0.5)], [1.2, func(): c.sound("sword_draw", m, 1.0, 0.7)], [2.4, func(): c.sound("parry", m, 2.0, 0.45)],
				[2.4, func():
					for i in 14:
						if st["g%d" % i] != null: st["g%d" % i].play("Walk", 0.5, 0.6)]],
			"tick": func(t: float, _k: float, dt: float):
				if t > 2.4:
					for i in 14:
						if st["g%d" % i] != null: st["g%d" % i].rotate_y(dt * 1.4),
			"from": [m - d * 5.4 - r * 1.4 + Vector3.UP * 1.0, m + Vector3.UP * 1.6], "to": [m - d * 6.6 - r * 1.7 + Vector3.UP * 0.9, m + Vector3.UP * 1.7]},
	]

func _end() -> Array:
	var pal = g.far.location("Palace")
	var at: Array = GameState.flags.get("maris.at", [0.0, 13.6, 1941.0, 0.0, -1.0])
	var m := w(0, 13.6, 441.0)      # said in the middle, wherever it was that she stopped
	if at.size() > 2: m = w(clampf(float(at[0]), -6.0, 6.0), 13.6, clampf(float(at[2]) - Z, 434.0, 446.0))
	var d := Vector3(0, 0, 1)
	var r := Vector3(-1, 0, 0)
	var k0 := m - d * 3.0 + r * 1.4
	var i0 := m - d * 1.6 - r * 3.4
	var idr := Vector3(0.35, 0, -1).normalized()      # Ione looks away from the queen
	var st := {}
	c.after.append(func(): g._place_player(k0 + Vector3.UP * 0.95, _yaw(d)))
	var mlamp := _lamp(m + Vector3(0.6, 2.8, -1.6), Color("#ffd8a4"), 2.0, 9.0)
	var ilamp := _lamp(i0 + idr * 1.2 + Vector3(0, 2.0, 0), Color("#ffe0b8"), 1.6, 6.0)
	var seat := m + d * 1.5
	var stone := _node(Vector3.ZERO)
	g.far.art.slab(stone, seat + Vector3.UP * 0.42, Vector3(2.2, 0.42, 0.9), "ae_ashlar", 0.0, false)
	var crown := _node(seat + Vector3(0.75, 0.42, -0.1))      # she has taken it off
	var tine := func(at_: Vector3, way: Vector3, len_: float, r0: float, r1: float):
		var cy := CylinderMesh.new()
		cy.bottom_radius = r0
		cy.top_radius = r1
		cy.height = len_
		cy.radial_segments = 7
		var u := way.normalized()
		var x := u.cross(Vector3(0.3, 0.1, 0.9)).normalized()
		thing(crown, cy, Transform3D(Basis(x, u, x.cross(u)), at_ + u * len_ * 0.5), Color("#8a6a3e"), 0.38, 0.85)
	for i in 9:      # the same branches she wore: a stem, and two tines off it
		var a := TAU * i / 9.0
		var o := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a))
		var h := 0.15 + 0.05 * sin(i * 2.0)
		var foot := o * 0.115 + Vector3.UP * 0.02
		var way := (Vector3.UP + o * 0.32).normalized()
		tine.call(foot, way, h, 0.012, 0.007)
		tine.call(foot + way * h, way + side * 0.55, h * 0.62, 0.007, 0.002)
		tine.call(foot + way * h, way - side * 0.45 + o * 0.2, h * 0.74, 0.007, 0.002)
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.10
	hoop.outer_radius = 0.125
	thing(crown, hoop, Transform3D(Basis.IDENTITY, Vector3(0, 0.02, 0)), Color("#c9a050"), 0.3, 0.95)
	crown.visible = false
	var own_face: bool = preload("res://scripts/character/cast_look.gd").newest("res://assets/characters/cast/maris.glb").ends_with("_v4.glb")      # her last body has a face of its own: no stand-in, and no mask to take off
	var out := func(i: int):      # like a lamp
		var n = st.get("p%d" % i)
		if is_instance_valid(n):
			n.fade(0.0, 0.55)
			g.combat.fx.burst("spirit", n.global_position + Vector3.UP * 1.1, Vector3.UP, 0.5)
			c.sound("silence", n.global_position, -8.0, 1.3 + 0.05 * i)
	return [
		{"dur": 7.0, "fade": [0.6, 0.0], "fov": [46.0, 40.0], "hand": 0.3,      # half way through a bar
			"start": func():
				c.put_kael(k0, _yaw((m - k0).normalized()))
				c.kael("Idle_Loop", true, 0.8, 0.0, "cut")
				st["maris"] = c.actor("maris", m, _yaw(-d), "Idle")
				if st["maris"] != null:
					st["maris"].kneel()
					st["maris"].bow(0.5)
				for i in 12:
					var a := PI * (0.10 + 0.80 * i / 11.0)
					var p := m + Vector3(cos(a), 0, sin(a)) * (5.0 + 1.5 * (i % 3))
					var n = c.actor(["sea_guest", "sea_dancer", "sea_guest_b", "drowned_guard"][i % 4], p, _yaw((m - p).normalized()) + 0.5 * sin(i * 2.0), "Idle")
					if n != null: n.play("Idle", 0.0, 0.8, true, i * 0.4)
					st["p%d" % i] = n
				st["ione"] = c.actor("ione", i0, _yaw(idr), "Idle")
				if st["ione"] != null: st["ione"].kneel(); st["ione"].bow(0.0)
				st["lin"] = c.actor("linnet", i0 + idr * 0.34 + idr.cross(Vector3.UP) * 0.19 - Vector3.UP * 0.08, _yaw(-idr) - 0.35, "Idle")
				if st["lin"] != null: st["lin"].bow(0.15),
			"cues": [[2.2, func():      # as if they had heard their names called
				for i in 12:
					if st["p%d" % i] != null: st["p%d" % i].bow(-0.7)]],
			"from": [m - d * 6.4 + r * 2.4 + Vector3.UP * 2.0, m + d * 3.0 + Vector3.UP * 1.3], "to": [m - d * 5.0 + r * 1.8 + Vector3.UP * 1.8, m + d * 3.0 + Vector3.UP * 1.3]},
		{"dur": 6.0, "fov": 34.0, "hand": 0.4, "blur": [4.0, 0.05],
			"start": func(): if st["p5"] != null: st["p5"].voice("A GUEST"),
			"cues": [[2.6, func(): out.call(5)], [3.6, func(): out.call(4)], [4.8, func(): out.call(7)]],
			"lines": [[0.8, "A GUEST", "Is it late?", 1.6]],
			"look": func(_t: float, k: float) -> Array: return _on(st["p5"], ((m - (st["p5"].global_position if st["p5"] != null else m + d)) * Vector3(1, 0, 1)).normalized(), lerpf(3.0, 2.6, k), 20.0, 0.0)},
		{"dur": 6.0, "fov": 34.0, "hand": 0.4, "blur": [4.0, 0.05],
			"start": func():
				if st["p5"] != null: st["p5"].voice("nobody")
				if st["p8"] != null: st["p8"].voice("A GUEST"),
			"cues": [[2.8, func(): out.call(8)], [3.4, func(): out.call(9)], [4.0, func(): out.call(6)], [4.6, func(): out.call(10)]],
			"lines": [[0.8, "A GUEST", "Did you lock the door?", 1.9]],
			"look": func(_t: float, k: float) -> Array: return _on(st["p8"], ((m - (st["p8"].global_position if st["p8"] != null else m + d)) * Vector3(1, 0, 1)).normalized(), lerpf(3.0, 2.6, k), -20.0, 0.0)},
		{"dur": 5.0, "fov": 31.0, "hand": 0.4, "blur": [2.0, 0.08],
			"cues": [[0.8, func(): out.call(11)], [1.6, func(): out.call(3)], [2.2, func(): out.call(2)]],
			"lines": [[1.6, L, "Mama, I'm tired.", 2.2]],
			"look": func(_t: float, k: float) -> Array: return _on(st["lin"], -idr, lerpf(1.35, 1.2, k), -88.0, 0.04)},
		{"dur": 5.0, "fov": 30.0, "hand": 0.4, "blur": [2.0, 0.08],
			"lines": [[1.0, I, "I know. You can go to sleep.", 3.0]],
			"look": func(_t: float, k: float) -> Array: return _on(st["ione"], idr, lerpf(1.35, 1.25, k), 34.0, 0.02)},
		{"dur": 4.0, "fov": 30.0, "hand": 0.4, "blur": [2.0, 0.08],
			"lines": [[0.9, L, "Will you be here?", 2.0]],
			"look": func(_t: float, k: float) -> Array: return _on(st["lin"], -idr, lerpf(1.2, 1.1, k), -88.0, 0.02)},
		{"dur": 6.4, "fov": [29.0, 27.0], "hand": 0.3, "blur": [2.0, 0.08],
			"lines": [[2.6, I, "I'll be right here.", 2.4]],
			"cues": [[4.9, func():
				if st["lin"] != null: st["lin"].fade(0.0, 0.7)
				g.combat.fx.burst("spirit", i0 + idr * 0.36 + Vector3.UP * 0.8, Vector3.UP, 0.5)]],
			"look": func(_t: float, k: float) -> Array: return _on(st["ione"], idr, lerpf(1.3, 1.15, k), 32.0, 0.02)},
		# Her arms close on nothing. She stays like that.
		{"dur": 7.0, "fov": [34.0, 38.0], "hand": 0.3, "blur": [3.0, 0.05],
			"start": func():
				if st["ione"] != null: st["ione"].bow(0.75)
				for i in [0, 1]: out.call(i),
			"tick": func(t: float, _k: float, _d: float): ilamp.light_energy = 1.6 * (1.0 - 0.7 * smoothstep(0.0, 4.0, t)),
			"cues": [[2.0, func(): c.sound("oath_breath", i0, -4.0, 1.25)]],
			"from": [i0 + idr * 2.2 + idr.cross(Vector3.UP) * 0.8 + Vector3.UP * 0.9, i0 + Vector3.UP * 0.75], "to": [i0 + idr * 3.6 + idr.cross(Vector3.UP) * 1.4 + Vector3.UP * 1.2, i0 + Vector3.UP * 0.8]},
		# only a woman in a wet dress, sitting on a step
		{"dur": 8.0, "fov": [32.0, 29.0], "hand": 0.3, "blur": [2.6, 0.06],
			"start": func():
				if st["maris"] != null: st["maris"].visible = false
				if own_face:
					st["she"] = c.actor("maris", seat + Vector3(0, 0, -1.05), _yaw(-d), "Idle")
				else:
					st["she"] = c.actor("sea_guest_b", seat + Vector3(0, -0.02, -0.56), _yaw(-d), "Sit")
				if st["she"] != null:
					st["she"].voice(M)
					if own_face:
						st["she"].kneel()
						for mi in st["she"].find_children("weapon*", "MeshInstance3D", true, false): mi.visible = false      # she has put it down
					for mi in [] if own_face else st["she"].find_children("*", "GeometryInstance3D", true, false):
						(mi as GeometryInstance3D).set_instance_shader_parameter("dye", Vector3(0.42, 0.56, 0.60))
					st["she"].bow(0.3)
				crown.visible = not own_face
				mlamp.light_energy = 0.7,
			"lines": [[2.0, M, "It was a lovely party.", 2.8]],
			"cues": [[1.4, func(): if st["she"] != null: st["she"].bow(-0.1)], [5.6, func(): if st["she"] != null: st["she"].fade(0.0, 0.8)]],
			"look": func(_t: float, k: float) -> Array: return _on(st["she"], -d, lerpf(1.75, 1.45, k), 24.0, 0.0) if own_face else _on(st["she"], -d, lerpf(2.7, 2.2, k), 24.0, -0.22)},
		{"dur": 9.0, "fade": [0.0, 1.8], "fov": 58.0, "hand": 0.3,      # and it is only the sea
			"start": func(): pal.let_go(),
			"cues": [[0.3, func(): c.sound("wind", m, 2.0, 0.6)], [1.0, func(): c.sound("giant_step", m, 2.0, 0.4)]],
			"from": [k0 - d * 5.0 + r * 1.0 + Vector3.UP * 1.6, k0 + d * 10.0 + Vector3.UP * 7.0], "to": [k0 - d * 6.0 + r * 1.2 + Vector3.UP * 2.0, k0 + d * 10.0 + Vector3.UP * 4.0]},
	]

# ------------------------------------------------------------------------------------ three seconds
func _undertow() -> Array:
	var b = g.far.location("Beach")
	var p0: Vector3 = b.ione.global_position
	var d: Vector3 = -b.ione.global_transform.basis.z      # the way she looks
	var r := d.cross(Vector3.UP)
	var k0: Vector3 = s.floor_(p0 + d * 6.5 + Vector3.UP * 2.0, 1.0, 8.0)
	var k1: Vector3 = s.floor_(p0 + d * 1.9 + r * 0.5 + Vector3.UP * 2.0, 1.0, 8.0)
	var st := {}
	_hide(b.ione)
	var glow := _lamp(p0 + d * 0.5 + Vector3.UP * 1.0, Color("#a8f0e4"), 0.0, 6.0)
	var hand := _lamp(k0 + Vector3.UP, Color("#8ff0e4"), 0.0, 4.0)
	return [
		{"dur": 6.0, "fade": [0.8, 0.0], "fov": 36.0, "hand": 0.4, "blur": [2.6, 0.06],      # a wave comes in, and he closes his hand, and it goes out again
			"start": func():
				c.put_kael(k0, _yaw(d))
				c.kael("Fixing_Kneeling", false, 0.0, 0.4, "cut")
				st["ione"] = c.actor("ione", p0, _yaw(d), "Sit")
				if st["ione"] != null: st["ione"].bow(0.6),
			"tick": func(t: float, _k: float, _d: float):
				hand.global_position = bone("hand_l").origin
				hand.light_energy = 2.6 * smoothstep(2.0, 3.2, t),
			"cues": [[2.0, func():
				c.sound("spirit", k0, 0.0, 0.5)
				g.combat.powers._ring(k0 + Vector3.UP * 0.02, 5.0)]],
			"from": [k0 + d * 2.0 + r * 1.4 + Vector3.UP * 0.7, k0 + Vector3.UP * 0.7], "to": [k0 + d * 1.7 + r * 1.2 + Vector3.UP * 0.8, k0 + Vector3.UP * 0.75]},
		{"dur": 3.6, "fov": 27.0, "hand": 0.8, "blur": [1.8, 0.09],      # it takes him about a second to think of it
			"start": func(): c.kael("Idle_Loop", true, 1.0, 0.0, "cut"),
			"tick": func(t: float, _k: float, _d: float): c.face({"grief": 0.5 * smoothstep(0.6, 1.8, t), "stern": 0.2}),
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.25, 1.08, k), 22.0, -0.02)},
		{"dur": 3.4, "fov": 42.0, "hand": 0.9,
			"start": func():
				c.put_kael(k0, _yaw(-d))
				c.kael("Sprint_Loop", true, 1.0, 0.0, "cut"),
			"tick": func(t: float, _k: float, dt: float): c.step_kael(k0.lerp(k1, clampf(t / 1.6, 0.0, 1.0)), dt); if t > 1.6 and not st.has("st"): st["st"] = true; c.kael("Spell_Simple_Shoot", false, 0.6),
			"cues": [[2.6, func():
				c.sound("spirit", p0, 4.0, 0.55)
				c.sound("slam", p0, -4.0, 0.6)
				g.combat.powers._ring(p0 + Vector3.UP * 0.03, 6.0)]],
			"from": [k0 + d * 1.2 - r * 1.9 + Vector3.UP * 1.5, p0 + Vector3.UP * 0.9], "to": [k1 + d * 1.3 - r * 2.0 + Vector3.UP * 1.5, p0 + Vector3.UP * 0.8]},
		{"dur": 6.6, "fov": 32.0, "hand": 0.3, "blur": [2.4, 0.07],      # it works
			"start": func():
				c.put_kael(k1 + r * 1.6, _yaw(-d))
				c.kael("Idle_Loop", true, 0.6, 0.0, "cut")
				st["lin"] = c.actor("linnet", p0 + d * 0.40, _yaw(-d), "Idle")
				if st["lin"] != null: st["lin"].bow(0.45)
				if st["ione"] != null: st["ione"].bow(0.15),
			"tick": func(t: float, _k: float, _d: float): glow.light_energy = 3.0 * smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(3.0, 3.6, t)),
			"cues": [[3.0, func(): if st["lin"] != null: st["lin"].fade(0.0, 0.5)], [3.1, func(): c.sound("silence", p0, 0.0, 0.7)], [4.0, func(): if st["ione"] != null: st["ione"].bow(0.7)]],
			"look": func(_t: float, k: float) -> Array: return _on(st["ione"], d, lerpf(2.0, 1.85, k), 34.0, 0.02)},
		{"dur": 7.0, "fade": [0.0, 1.2], "fov": [27.0, 24.0], "hand": 0.7, "blur": [1.8, 0.09],
			"tick": func(t: float, _k: float, _d: float): c.face({"grief": 0.95, "blink": _blink(t, 1.2)}),
			"lines": [[1.8, V, "You see?", 1.4], [3.8, V, "You do understand.", 2.2]],
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.2, 1.02, k), 24.0, -0.03)},
	]
