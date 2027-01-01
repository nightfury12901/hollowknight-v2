extends "res://scripts/story/chapter.gd"
## Chapter 6: The Frostbound Expanse (docs/story/CHAPTER_6_FROSTBOUND.md).

const SCENES := ["night_one", "wrong_road", "night_two", "meet_memory_warden", "night_three", "aera_lake", "her_name", "echo_given"]
const Z := 2300.0
const LAND := Vector3(0, 63.0, 2306.0)
const A := "AERA"
const HK := "HOLLOW KING"
const S := "SUNNA"
const OLD := {"drain": 0.42, "corner": 0.6, "keep": 0.8, "paper": 0.06}
const Actor := preload("res://scripts/story/actor.gd")
const AsAera := preload("res://scripts/story/as_aera.gd")

static func w(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z + Z)
func here() -> bool: return g.far != null and g.far.ID == "frost"

func places() -> Array:
	return [
		{"id": "c6.arrive", "at": w(0, 62, 14), "r": 10.0, "dy": 6.0, "wait": 1.6, "say": [[K, "They're all standing up."], [V, "Don't touch them."], [K, "Are they dead?"], [V, "They're... I'd have to look. Keep to the road."]]},
		{"id": "c6.wait", "at": w(-18, 57, 45), "r": 6.0, "dy": 5.0, "wait": 1.0, "say": [[V, "Osric, wait"], [K, "What?"], [V, "What?"]]},
		{"id": "c6.gap", "at": w(-4, 42, 99), "r": 7.0, "dy": 5.0, "not": ["ability.echo"], "wait": 1.0, "say": [[K, "There was a bridge."], [V, "There's a light over there. No. Never mind the light."]]},
		{"id": "c6.left", "at": w(12, 20, 178), "r": 9.0, "dy": 4.0, "not": ["frost.lied"], "wait": 0.4, "say": [[V, "The left-hand way is safe."]]},
		{"id": "c6.city", "at": w(0, 34, 268), "r": 10.0, "dy": 6.0, "wait": 1.4, "say": [[K, "It isn't ruined."], [V, "No."], [K, "They just stopped."]]},
		{"id": "c6.door", "at": w(0, 72, 416), "r": 8.0, "dy": 5.0, "not": ["palace.open"], "wait": 0.8, "say": [[V, "I'd rather you didn't."], [K, "You've never said that."], [V, "I've never minded before."]]},
		{"id": "c6.edge", "at": w(124, 41, 440), "r": 9.0, "dy": 7.0, "need": ["boss.memory_warden.defeated"], "wait": 0.6, "say": [[V, "Kael. Not that way."], [V, "There's nothing on that lake."]]},
		{"id": "c6.home", "at": w(0, 72, 448), "r": 9.0, "dy": 5.0, "need": ["powers.taken"], "run": _caught_up},
		{"id": "c6.dog", "at": w(0, 54, 356), "r": 16.0, "dy": 6.0, "need": ["echo.hers"], "wait": 1.0, "say": [[A, "Tell me about the dog."], [K, "He had a limp."], [A, "Which leg?"], [K, "He'd lean on you. So you'd fall over."], [A, "What was he called?"], ["", "Kael tells her. She stops in the snow and writes it down."]]},
		{"id": "c6.snow", "at": w(0, 34, 280), "r": 16.0, "dy": 6.0, "need": ["echo.hers"], "wait": 1.0, "say": [[K, "Why did you never tell me?"], [A, "I did. Twice. You went very quiet and then you were *kind* about it. It was awful."]]},
	]

func glimpses() -> Array:
	return [
		{"id": "c6.g_road", "at": w(10, 50, 78), "yaw": 200.0, "from": 40.0, "to": 12.0, "dy": 14.0, "clip": "Idle_Loop", "say": [[K, "He looked frightened."], [V, "Who did?"]]},
		{"id": "c6.g_lake", "at": w(4, 20.2, 236), "yaw": 180.0, "from": 46.0, "to": 13.0, "dy": 8.0, "clip": "Idle_FoldArms_Loop", "not": ["powers.taken"], "say": [[K, "He was looking back the way we came."]]},
	]

func meets() -> Array: return ["memory_warden"]

## From the lake on there is nobody in the sword.
func hushes(_kael: Vector3) -> bool: return GameState.has_flag("powers.taken")

func flag(id: String) -> void:
	match id:
		"frost.lied": s.talk("c6.lied", [[K, "You said it was safe."], [V, "Did I?"], [V, "It's this place. It gets into things."], [V, "Go back, Kael. We don't need this one."]], 1.5)
		"ability.echo": s.talk("c6.jar", [[V, "What did she give you?"], [K, "Soup."]], 3.0)
		"echo.bridge": s.talk("c6.bridge", [[K, "Did *you* do that?"], [V, "No. That wasn't me."]], 3.0)
		"sanctum.voice_0": s.talk("c6.sing", [[K, "I know who that is."], [V, "You don't, though."]], 5.5)
		"echo.register": s.talk("c6.register", [[V, "Names. What a lot of names."]], 4.0)
		"winter.done": s.talk("c6.winter", [[K, "They'd laid the table."], [V, "I know. I know they had."]], 2.5)
		"city.open": pass

## It says that a thing is dead, and it gets up.
func fight_over() -> void:
	if not here() or s.did("c6.up") or GameState.has_flag("powers.taken") or not GameState.has_flag("ability.echo"):
		return
	var p: Vector3 = s.kael()
	if p.z - Z < 150.0 or p.z - Z > 240.0 or p.y > 34.0:
		return
	s.mark("c6.up")
	s.after(1.0, func():
		g.subs.say(V, "That's the last of them.", 2.2)
		s.after(2.6, func():
			if g.combat_dir != null and not s.fighting():
				var q: Vector3 = s.kael() - s.ahead() * 6.0
				g.combat_dir.spawn_single("memory_shade", Vector2(q.x, q.z), 0.0)
				s.after(4.0, func(): s.talk("", [[K, "You said that was the last."], [V, "I counted. I'm sure I counted."]], 1.0))))

var _with
var _t := 0.0
func tick(_p: Vector3) -> void:
	if not here():
		if _with != null and not _keeps_her():
			_with.queue_free()
			_with = null
		return
	if g.has_meta("as_aera") or c.active:
		return
	# a game saved in the middle of her walk: begin it again
	var l: Vector3 = g.player.global_position - Vector3(0, 0, Z)
	if l.x < -136.0 and l.z > 366.0 and l.z < 510.0 and l.y > 40.0:
		_wrong(func(): s.scene("night_two", func(): g.save_now("")), w(-122, 5.4, 322))
		return
	if GameState.has_flag("boss.memory_warden.defeated") and not GameState.has_flag("powers.taken") and g.current_encounter == "" and g.can_travel():
		_lake(l)
	if _keeps_her() and (_with == null or not is_instance_valid(_with)):
		_walk_with(s.kael() + g.player.global_transform.basis.z * 2.6)

func _keeps_her() -> bool: return GameState.has_flag("echo.hers") and not GameState.has_flag("depths.begun")
func _walk_with(at: Vector3) -> void:
	_with = preload("res://scripts/story/walks_with.gd").new()
	g.world_root.add_child(_with)
	_with.begin(g, "aera", s.floor_(at))

# ------------------------------------------------------------------------------------ helpers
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
func _who(kind: String, p: Vector3, yaw: float, clip := "Idle", size := 1.0):      # c.actor("aera") is the hooded one
	var n = Actor.new()
	g.world_root.add_child(n)
	n.process_mode = Node.PROCESS_MODE_ALWAYS
	if not n.setup(kind, "", size):
		n.queue_free()
		return null
	n.at(p, yaw)
	n.play(clip, 0.0)
	c.actors.append(n)
	return n
func _her(n, clip := "", mood := {}, tears := 0.0, loop := true, rate := 0.7) -> void:      # what Aera does and what it does to her face
	if n == null or not is_instance_valid(n): return
	if clip != "" and n.has(clip): n.play(clip, 0.5, 1.0, loop)
	n.feel(mood, rate)
	n.weep(tears)
func _blink(t: float, at: float) -> float: return smoothstep(at, at + 0.1, t) * (1.0 - smoothstep(at + 0.16, at + 0.32, t))
func _says(t: float, a: float, b: float) -> float: return 0.5 * smoothstep(a, a + 0.1, t) * (1.0 - smoothstep(b - 0.2, b, t))

func shots(id: String) -> Array:
	if not here():
		return []
	match id:
		"night_one": return _night_one()
		"wrong_road": return _wrong_road()
		"night_two": return _night_two()
		"meet_memory_warden": return _meet()
		"night_three": return _night_three()
		"aera_lake": return _aera_lake()
		"her_name": return _her_name()
		"echo_given": return _echo_given()
	return []

# ------------------------------------------------------------------------------------ the last night
const DOOR := Vector3(0, 0, -1)      # the way to the doors
const SIX := ["ae_scholar_c", "ae_seamstress", "ae_scholar_a", "ae_crew", "vh_wood", "ae_keeper"]

## The hall, the ring, the King and the brother. Returns what the shots need.
func _hall(st: Dictionary, kneeling := false) -> void:
	var n = g.far.location("Night")
	n.show_(true)
	n.gape(0.0)
	n.orb.visible = true
	n.core.light_energy = 1.5
	n.core.light_color = Color("#ffe6b0")
	var back: Vector3 = g.player.global_position
	var yaw: float = g.player.rotation.y
	c.after.append(func():
		n.show_(false)
		g.player.visible = true
		g._place_player(back, yaw)
		g._update_zone(4.0))
	c.put_kael(n.c + Vector3(-3.4, 0.05, -14.5), _yaw(-DOOR))
	c.kael("Idle_Loop", true, 0.8, 0.0, "cut")
	g._update_zone(4.0)
	for i in 6:
		var p: Vector3 = n.seat(i) + Vector3.UP * 0.14
		var a = _who(SIX[i], p, toward(p, n.c), "Idle")
		if a != null: a.play("Idle", 0.0, 0.8 + 0.07 * i, true, 0.17 * i)
		st["b%d" % i] = a
		var sw := _node(p + (n.c - p).normalized() * 0.55)
		g.kit.sword_in_ground(sw, Vector3.ZERO, 0.0, 0.0) if false else null
	st["king"] = _who("hollow_king", n.c + Vector3(-0.55, 0.1, 0.35), _yaw(-DOOR), "Idle", 0.84)
	st["bro"] = _who("kael", n.c + Vector3(0.50, 0.1, 0.10), _yaw(-DOOR), "Idle_Loop")
	AsAera._red(st["bro"])
	if kneeling and st["bro"] != null:
		st["bro"].at(n.c + Vector3(0.05, 0.1, -0.5), _yaw(DOOR))
		st["bro"].hold("Fixing_Kneeling", 0.12)
		if st["king"] != null: st["king"].at(n.c + Vector3(-0.1, 0.1, 0.95), _yaw(DOOR))
		if st["king"] != null: st["king"].play("Cast", 0.0, 0.12)

func _night_one() -> Array:
	var st := {}
	var n = g.far.location("Night")
	var C: Vector3 = n.c
	var up := Vector3.UP
	var flick := func(_t: float, _k: float, _d: float): n.flicker()
	return [
		{"dur": 7.5, "fade": [1.2, 0.0], "fov": [56.0, 48.0], "hand": 0.5, "ink": OLD,
			"start": func():
				_hall(st)
				c.put_kael(C + Vector3(-1.2, 0.05, -17.0), _yaw(-DOOR))
				c.kael("Walk_Loop", true, 0.7, 0.0, "cut"),
			"tick": func(t: float, _k: float, dt: float):
				n.flicker()
				c.step_kael(C + Vector3(-1.2, 0.05, lerpf(-17.0, -12.4, clampf(t / 6.0, 0.0, 1.0))), dt)
				if t > 6.0 and not st.has("still"):
					st["still"] = true
					c.kael("Idle_Loop", true, 0.8),
			"cues": [[0.2, func(): c.sound("wind", C, 2.0, 0.6)], [2.4, func(): c.sound("hit_wood", C + Vector3(8, 6, 0), 0.0, 0.5)]],
			"from": [C + Vector3(2.6, 2.6, -19.0), C + Vector3(0, 2.6, 4)], "to": [C + Vector3(1.6, 2.1, -15.4), C + Vector3(0, 2.0, 4)]},
		{"dur": 6.0, "fov": 38.0, "hand": 0.4, "ink": OLD, "blur": [7.0, 0.05],      # round the ring; the tall one keeps his back to us
			"tick": flick,
			"look": func(_t: float, k: float) -> Array:
				var an := lerpf(-0.62, 0.10, k)
				return [C + Vector3(sin(an) * 8.4, 1.7, -cos(an) * 8.4), C + Vector3(0, 1.75, 0.2)]},
		{"dur": 4.6, "fov": 28.0, "hand": 0.3, "ink": OLD, "blur": [2.4, 0.08],      # the hand on the arm
			"tick": flick,
			"from": [C + Vector3(3.4, 1.35, -0.9), C + Vector3(0.0, 1.45, 0.2)], "to": [C + Vector3(2.9, 1.40, -0.6), C + Vector3(0.0, 1.55, 0.2)]},
		{"dur": 5.0, "fov": [30.0, 26.0], "hand": 0.4, "ink": OLD, "blur": [2.2, 0.08],      # whose it is, and that he is sure
			"start": func(): if st["bro"] != null: st["bro"].turn(_yaw((-DOOR + Vector3(-0.7, 0, 0)).normalized()), 1.4),
			"tick": flick,
			"look": func(_t: float, k: float) -> Array: return _on(st["bro"], Vector3(0.35, 0, 1).normalized(), lerpf(1.5, 1.2, k), 20.0, 0.02)},
		{"dur": 3.8, "fov": 27.0, "hand": 0.9, "ink": OLD, "blur": [1.8, 0.09],
			"start": func(): c.put_kael(C + Vector3(-1.2, 0.05, -10.4), _yaw(-DOOR)); c.kael("Idle_Loop", true, 0.8, 0.0, "cut"),
			"tick": func(t: float, _k: float, _d: float):
				n.flicker()
				c.face({"stern": 0.5, "grief": 0.3, "talk": _says(t, 1.4, 2.5)}),
			"lines": [[1.4, K, "That's false.", 1.6]],
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.25, 1.1, k), 22.0, -0.02)},
		{"dur": 6.4, "fade": [0.0, 1.4], "fov": [40.0, 36.0], "hand": 0.4, "ink": OLD,      # it has never agreed with him so fast
			"tick": flick,
			"lines": [[0.4, V, "Yes. Yes. It's false.", 1.9], [2.8, V, "Come away.", 1.6]],
			"cues": [[3.6, func(): if st["king"] != null: st["king"].turn(st["king"].global_rotation.y + 0.9, 2.6)]],
			"from": [C + Vector3(-2.1, 1.75, -12.0), C + Vector3(-0.1, 1.8, 0.2)], "to": [C + Vector3(-2.3, 1.8, -12.8), C + Vector3(-0.1, 1.8, 0.2)]},
	]

func _night_two() -> Array:
	var st := {}
	var n = g.far.location("Night")
	var C: Vector3 = n.c
	var flick := func(_t: float, _k: float, _d: float): n.flicker()
	var bro := Vector3(0.3, 0, 1).normalized()
	return [
		{"dur": 6.6, "fade": [1.2, 0.0], "fov": [40.0, 34.0], "hand": 0.4, "ink": OLD, "blur": [5.0, 0.05],
			"start": func():
				_hall(st)
				c.put_kael(C + Vector3(-2.2, 0.05, -6.8), _yaw(-DOOR))
				if st["bro"] != null: st["bro"].face(C + Vector3(-0.55, 0, 0.35)); st["bro"].voice("KAEL_THEN")
				if st["king"] != null: st["king"].face(C + Vector3(0.5, 0, 0.1)),
			"tick": flick,
			"cues": [[0.2, func(): c.sound("wind", C, 2.0, 0.6)]],
			"lines": [[2.6, HK, "It was to be your sister.", 2.8]],
			"from": [C + Vector3(0.9, 1.7, -4.6), C + Vector3(0, 1.75, 0.2)], "to": [C + Vector3(0.7, 1.7, -3.7), C + Vector3(0, 1.75, 0.2)]},
		{"dur": 4.6, "fov": 28.0, "hand": 0.4, "ink": OLD, "blur": [2.2, 0.08],
			"tick": flick,
			"lines": [[0.8, K, "I know. Take me.", 2.2]],
			"look": func(_t: float, k: float) -> Array: return _on(st["bro"], Vector3(-0.9, 0, -0.35).normalized(), lerpf(1.45, 1.3, k), -14.0, 0.02)},
		{"dur": 6.0, "fov": 30.0, "hand": 0.3, "ink": OLD, "blur": [2.6, 0.07],      # past Kael's shoulder; the light is behind the crown
			"tick": flick,
			"lines": [[1.0, HK, "You understand that you won't come back.", 3.6]],
			"from": [C + Vector3(1.55, 1.72, -0.55), C + Vector3(-0.5, 2.02, 0.35)], "to": [C + Vector3(1.4, 1.74, -0.45), C + Vector3(-0.5, 2.04, 0.35)]},
		{"dur": 4.8, "fov": 27.0, "hand": 0.4, "ink": OLD, "blur": [2.0, 0.09],
			"tick": flick,
			"lines": [[1.0, K, "I told her I would.", 2.2]],
			"look": func(_t: float, k: float) -> Array: return _on(st["bro"], Vector3(-0.9, 0, -0.35).normalized(), lerpf(1.3, 1.15, k), -14.0, 0.02)},
		{"dur": 4.2, "fov": [34.0, 28.0], "hand": 0.3, "ink": OLD,      # he looks at the door
			"start": func(): if st["bro"] != null: st["bro"].turn(_yaw(DOOR), 0.8),
			"tick": flick,
			"from": [C + Vector3(1.5, 1.55, 1.9), C + Vector3(-0.4, 2.3, -20)], "to": [C + Vector3(1.3, 1.6, 1.4), C + Vector3(-0.3, 2.5, -20)]},
		{"dur": 5.0, "fov": 27.0, "hand": 0.4, "ink": OLD, "blur": [2.0, 0.09],
			"tick": flick,
			"lines": [[1.0, K, "Do it before she gets here.", 2.8]],
			"look": func(_t: float, k: float) -> Array: return _on(st["bro"], DOOR, lerpf(1.35, 1.2, k), 22.0, 0.02)},
		# In his own time he tries to say something. There is no sound.
		{"dur": 8.4, "fade": [0.0, 1.6], "fov": [28.0, 24.0], "hand": 1.0, "ink": OLD, "blur": [1.8, 0.09],
			"start": func(): c.kael("Idle_Loop", true, 0.8, 0.0, "cut"),
			"tick": func(t: float, _k: float, _d: float):
				n.flicker()
				c.face({"grief": 0.9, "talk": 0.55 * smoothstep(0.8, 1.2, t) * (1.0 - smoothstep(2.2, 2.6, t)) * (0.6 + 0.4 * sin(t * 13.0)), "blink": _blink(t, 3.4)}),
			"cues": [[0.8, func(): c.sound("silence", s.kael(), 2.0, 0.6)]],
			"lines": [[3.6, V, "Don't.", 1.0], [5.0, V, "Kael, don't, please.", 2.2]],
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.2, 1.0, k), 20.0, -0.02)},
	]

func _night_three() -> Array:
	var st := {}
	var n = g.far.location("Night")
	var C: Vector3 = n.c
	var flick := func(_t: float, _k: float, _d: float): n.flicker()
	var all := func(f: Callable):
		for i in 6:
			if st.get("b%d" % i) != null: f.call(st["b%d" % i], i)
	return [
		{"dur": 7.0, "fade": [1.2, 0.0], "fov": [50.0, 44.0], "hand": 0.3, "ink": OLD,      # the rite
			"start": func():
				_hall(st, true)
				g.player.visible = false
				c.put_kael(C + Vector3(-5.5, 0.05, 11.5), _yaw(DOOR))
				all.call(func(b, _i): b.bow(0.35))
				if st["bro"] != null: st["bro"].bow(-0.55),
			"tick": func(t: float, _k: float, _d: float):
				n.flicker()
				n.core.light_energy = lerpf(3.0, 7.0, smoothstep(0.0, 7.0, t))
				n.orb.scale = Vector3.ONE * lerpf(1.0, 2.0, smoothstep(0.0, 7.0, t)),
			"cues": [[0.3, func(): c.sound("spirit", C, 2.0, 0.4)]],
			"from": [C + Vector3(6.5, 5.2, -9.0), C + Vector3(0, 1.4, 0)], "to": [C + Vector3(4.6, 3.6, -8.0), C + Vector3(0, 1.4, 0)]},
		{"dur": 5.6, "fov": [30.0, 26.0], "hand": 0.3, "ink": OLD, "blur": [2.2, 0.08],      # eyes shut, smiling a little, nearly through it
			"tick": flick,
			"look": func(_t: float, k: float) -> Array: return _on(st["bro"], DOOR, lerpf(1.5, 1.2, k), 18.0, -0.62)},
		{"dur": 3.4, "fov": 40.0, "hand": 0.9, "ink": OLD,      # the doors go
			"start": func(): st["she"] = _who("aera_armed", C + Vector3(0, 0.05, -22.5), _yaw(-DOOR), "Sprint_Loop"),
			"tick": func(t: float, _k: float, dt: float):
				n.flicker()
				n.gape(clampf((t - 0.4) / 0.35, 0.0, 1.0))
				if st["she"] != null: st["she"].global_position += -DOOR * dt * (0.0 if t < 0.5 else 4.6),
			"cues": [[0.4, func(): c.sound("gate_bang", C + Vector3(0, 3, -20), 4.0, 0.8); c.sound("slam", C + Vector3(0, 3, -20), 2.0, 0.9)]],
			"lines": [[0.9, A, "Kael!", 1.4]],
			"from": [C + Vector3(1.4, 1.5, -12.0), C + Vector3(0, 2.0, -20)], "to": [C + Vector3(1.4, 1.5, -11.0), C + Vector3(0, 1.6, -18)]},
		{"dur": 3.4, "fov": 34.0, "hand": 0.9, "ink": OLD, "blur": [3.4, 0.06],
			"start": func(): all.call(func(b, i): b.bow(0.0); b.turn(_yaw(DOOR), 0.35 + 0.05 * i)),
			"tick": flick,
			"lines": [[0.4, "THE BLADES", "Don't break the ring!", 2.2]],
			"look": func(_t: float, k: float) -> Array: return _on(st["b0"], DOOR, lerpf(2.2, 1.9, k), 30.0, 0.0)},
		{"dur": 3.2, "fov": 44.0, "hand": 1.0, "ink": OLD,      # she does not slow down
			"start": func(): if st["she"] != null: st["she"].at(C + Vector3(0.0, 0.05, -10.5), _yaw(-DOOR)); st["she"].play("Sprint_Loop", 0.0, 1.1),
			"tick": func(t: float, _k: float, dt: float):
				n.flicker()
				if st["she"] != null and t < 2.1: st["she"].global_position += -DOOR * dt * 4.4
				n.core.light_energy = 7.0 + 30.0 * smoothstep(1.7, 3.0, t)
				n.core.omni_range = 14.0 + 22.0 * smoothstep(1.7, 3.0, t)
				n.core.light_color = Color("#ffe6b0").lerp(Color("#bcd8ff"), smoothstep(1.7, 2.4, t))
				n.orb.scale = Vector3.ONE * (2.0 + 26.0 * pow(smoothstep(1.8, 3.2, t), 3.0)),
			"cues": [[1.7, func(): c.sound("void", C, 6.0, 0.4)], [2.3, func(): c.sound("slam", C, 6.0, 0.5); g.combat.fx.flash(C + Vector3.UP * 2.0, Color("#e8f0ff"), 14.0, 30.0)]],
			"from": [C + Vector3(-4.2, 1.5, 2.2), C + Vector3(0, 1.4, -6)], "to": [C + Vector3(-3.6, 1.5, 2.6), C + Vector3(0, 1.4, -0.8)]},
		{"dur": 7.4, "fade": [0.5, 0.0], "fov": [46.0, 40.0], "hand": 0.3, "ink": {"drain": 0.62, "corner": 0.7, "keep": 0.8, "paper": 0.05},
			"start": func():      # when it clears
				n.orb.visible = false
				n.core.light_energy = 1.1
				n.core.omni_range = 14.0
				n.core.light_color = Color("#d8b888")
				if st["king"] != null: st["king"].visible = false
				all.call(func(b, i):
					b.at((b.global_position as Vector3).lerp(C, -0.12), b.global_rotation.y + 0.4 * sin(i * 2.0))
					b.hold("Death01", 0.98))
				if st["bro"] != null:
					st["bro"].at(C + Vector3(0.35, 0.12, -0.4), _yaw(Vector3(1, 0, 0.1)))
					st["bro"].hold("Death01", 0.98)
				if st["she"] != null:
					st["she"].visible = false      # the sword went out of her hand
				st["she"] = _who("aera", C + Vector3(0.1, 0.1, -1.05), _yaw(-DOOR), "AMourn")
				_her(st["she"], "", {"grief": 0.9}, 0.6),
			"tick": flick,
			"cues": [[0.4, func(): c.sound("silence", C, 2.0, 0.5)]],
			"from": [C + Vector3(3.4, 3.8, -7.6), C + Vector3(0, 0.6, -0.2)], "to": [C + Vector3(2.4, 2.2, -5.4), C + Vector3(0, 0.7, -0.4)]},
		{"dur": 6.0, "fov": 28.0, "hand": 0.5, "ink": OLD, "blur": [2.0, 0.08],      # she does not scream any more
			"start": func(): _her(st["she"], "AKneelWeep", {"cry": 0.75, "grief": 0.4}, 1.0); if st["she"] != null: st["she"].bow(-0.45),
			"tick": flick,
			"look": func(_t: float, k: float) -> Array: return _on(st["she"], -DOOR, lerpf(1.6, 1.4, k), 26.0, -0.10)},
		{"dur": 7.0, "fov": [32.0, 28.0], "hand": 0.4, "ink": OLD, "blur": [2.2, 0.07],      # the broken lights, all over the floor
			"start": func():
				st["bits"] = []
				for i in 7:
					var p := C + Vector3([0.9, -1.3, 1.9, -2.2, 0.2, 2.8, -0.7][i], 0.22, [-1.8, -2.2, -0.4, -0.6, -3.2, -2.4, 1.3][i])
					var b := _node(p)
					var sm := SphereMesh.new()
					sm.radius = 0.05
					sm.height = 0.10
					thing(b, sm, Transform3D.IDENTITY, [Color("#d8b070"), Color("#a86cff"), Color("#7fe0d0"), Color("#ff8a40"), Color("#c8b48c"), Color("#90b8ff"), Color("#b8d070")][i], 0.4, 0.0, 3.0)
					_lamp(p + Vector3.UP * 0.1, [Color("#d8b070"), Color("#a86cff"), Color("#7fe0d0"), Color("#ff8a40"), Color("#c8b48c"), Color("#90b8ff"), Color("#b8d070")][i], 0.7, 1.8)
					st["bits"].append(b),
			"tick": func(t: float, _k: float, _d: float):
				n.flicker()
				if t > 2.6 and st["she"] != null:      # one of them is the colour of old photographs
					(st["bits"][4] as Node3D).global_position = (C + Vector3(0.2, 0.22, -3.2)).lerp(st["she"].bone_at("hand_l") + Vector3.UP * 0.08, smoothstep(2.6, 4.4, t)),
			"look": func(_t: float, k: float) -> Array: return [C + Vector3(-1.0, 0.9, -4.6).lerp(Vector3(-0.8, 1.0, -3.6), k), (st["bits"][4] as Node3D).global_position]},
		{"dur": 8.0, "fade": [0.0, 2.2], "fov": [27.0, 23.0], "hand": 0.4, "ink": OLD, "blur": [1.9, 0.09],
			"start": func(): if st["she"] != null: st["she"].hold("AKneel", 0.95); st["she"].bow(-0.15); _her(st["she"], "", {"grief": 0.8}, 1.0),
			"tick": flick,
			"cues": [[1.4, func(): c.sound("spirit", C, 0.0, 0.5)]],
			"lines": [[2.2, "A KIND VOICE", "I can help with that.", 3.0]],
			"look": func(_t: float, k: float) -> Array: return _on(st["she"], -DOOR, lerpf(1.45, 1.15, k), 22.0, -0.06)},
	]

# ------------------------------------------------------------------------------------ the opening, again
func begin_wrong(done: Callable) -> void:      # sanctum.gd, when all three crystals are awake
	_wrong(done, Vector3.INF)

func _wrong(done: Callable, back: Vector3) -> void:
	if g.has_meta("as_aera"):
		return
	g.set_meta("as_aera", true)
	g.motion_lock = true
	g.fade_transition(func():
		if back != Vector3.INF:
			g._place_player(back, PI)
		g.motion_lock = false
		g.remove_meta("as_aera")
		var go := func():
			var n = AsAera.new()
			s.add_child(n)
			n.begin(s, g.far.location("Wrong"), done)
		if not s.scene("wrong_road", go, false):
			pass)

func _wrong_road() -> Array:
	var wr = g.far.location("Wrong")
	var p: Vector3 = wr.r.on(wr.START.x, wr.START.z)
	var ridge: Vector3 = wr.r.on(wr.START.x - 9.0, wr.START.z - 5.0)
	var st := {}
	var back: Vector3 = g.player.global_position
	var yaw: float = g.player.rotation.y
	return [
		{"dur": 5.0, "fade": [1.6, 0.0], "fov": 26.0, "hand": 0.4, "blur": [1.6, 0.08],      # a glove in the snow. We have been here
			"start": func():
				c.put_kael(p + Vector3(0, -8, 0), 0.0)
				g.player.visible = false
				g._update_zone(4.0)
				st["bro"] = _who("kael", p + Vector3.UP * 0.03, PI, "Idle_Loop")
				AsAera._red(st["bro"])
				if st["bro"] != null: st["bro"].hold("LayToIdle", 0.02)
				c.after.append(func():
					g.player.visible = true
					g._place_player(back, yaw)),
			"cues": [[0.2, func(): c.sound("wind", p, 4.0, 0.8)], [2.0, func(): c.sound("oath_breath", p, 0.0, 1.0)]],
			"look": func(_t: float, k: float) -> Array:
				var h: Vector3 = st["bro"].bone_at("hand_r") if st.get("bro") != null else p
				var out: Vector3 = ((h - (st["bro"].bone_at("spine_03") if st.get("bro") != null else p + Vector3(0.5, 0, 0))) * Vector3(1, 0, 1)).normalized()      # from the open side, not through him
				var up_: Vector3 = Vector3.UP * lerpf(0.34, 0.28, k)
				return [h + out.rotated(Vector3.UP, 0.5) * lerpf(0.95, 0.80, k) + up_, h + Vector3.UP * 0.02]},
		{"dur": 7.5, "fade": [0.0, 0.8], "fov": [38.0, 44.0], "hand": 0.8,      # but the lens is a long way off, and it is somebody else's breath
			"start": func():
				st["she"] = _who("aera", ridge, toward(ridge, p), "Crouch_Idle_Loop"),
			"cues": [[0.5, func(): c.sound("oath_breath", ridge, 2.0, 1.3)], [3.0, func(): if st["bro"] != null: st["bro"].play("LayToIdle", 0.0, 0.6, false)], [3.6, func(): c.sound("oath_breath", ridge, 2.0, 1.25)]],
			"look": func(_t: float, k: float) -> Array:
				var f := (p - ridge).normalized()
				var sd := f.cross(Vector3.UP).normalized()
				return [ridge - f * lerpf(1.0, 1.7, k) + sd * 0.55 + Vector3.UP * 1.55, p + Vector3.UP * 0.5]},
	]

# ------------------------------------------------------------------------------------ what keeps it
func _meet() -> Array:
	var m := w(0, 72.14, 494.0)
	var k0 := w(0, 72.14, 468.0)
	var d := Vector3(0, 0, 1)
	var st := {}
	var boss := func(clip: String, speed := 1.0):
		if st.get("w") != null: st["w"].play(clip, 0.4, speed, clip == "Idle" or clip == "Walk")
	c.after.append(func(): g._place_player(k0 + d * 3.0 + Vector3.UP * 0.95, _yaw(d)))
	return [
		{"dur": 6.4, "fade": [0.8, 0.0], "fov": [58.0, 48.0], "hand": 0.4,
			"start": func():
				c.put_kael(k0 - d * 5.0, _yaw(d))
				c.kael("Walk_Loop", true, 0.9, 0.0, "cut")
				st["w"] = _who("memory_warden", m, _yaw(d), "Idle")
				var mx := "res://assets/characters/mixamo/duelist.glb"      # stands as it does in the fight, when that is here
				if st["w"] != null and ResourceLoader.exists(mx):
					preload("res://scripts/combat/lent_moves.gd").lend(st["w"].model, st["w"].ap, mx, {"DxIdle": "DxIdle"})
					if st["w"].has("DxIdle"): st["w"].play("DxIdle", 0.0),
			"tick": func(t: float, _k: float, dt: float): c.step_kael((k0 - d * 5.0).lerp(k0, clampf(t / 5.6, 0.0, 1.0)), dt),
			"cues": [[0.4, func(): c.sound("wind", m, 0.0, 0.7)]],
			"from": [k0 - d * 8.6 + Vector3(2.4, 1.5, 0), m + Vector3.UP * 5.0], "to": [k0 - d * 3.4 + Vector3(1.9, 1.7, 0), m + Vector3.UP * 2.2]},
		{"dur": 5.2, "fov": 34.0, "hand": 0.3, "blur": [4.0, 0.05],      # it is putting something straight
			"start": func(): c.kael("Idle_Loop", true, 0.8, 0.0, "cut"),
			"cues": [[0.8, func(): c.sound("hit_metal", m, -8.0, 1.8)], [2.8, func(): if st["w"] != null: st["w"].turn(_yaw(-d), 2.0)], [3.0, func(): c.sound("giant_step", m, -4.0, 0.8)]],
			"from": [m + Vector3(2.4, 1.2, -4.2), m + Vector3.UP * 1.9], "to": [m + Vector3(1.6, 1.4, -3.7), m + Vector3.UP * 2.2]},
		{"dur": 4.6, "fov": [30.0, 26.0], "hand": 0.3, "blur": [2.6, 0.06],      # whoever looks at it is what it looks like
			"cues": [[1.4, func(): c.sound("spirit", m, 0.0, 0.7)]],
			"look": func(_t: float, k: float) -> Array: return _on(st["w"], -d, lerpf(2.9, 2.2, k), 16.0, -0.22)},
		{"dur": 5.4, "fov": 27.0, "hand": 0.7, "blur": [1.8, 0.09],
			"tick": func(t: float, _k: float, _d: float): c.face({"stern": 0.5, "talk": _says(t, 0.8, 2.1)}),
			"lines": [[0.8, K, "I only want to see how it ends.", 2.4], [3.6, V, "It won't let you. Good.", 1.7]],
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.3, 1.14, k), -22.0, -0.02)},
		{"dur": 3.4, "fade": [0.0, 0.5], "fov": 44.0, "hand": 0.5,
			"cues": [[0.3, func(): boss.call("Block")], [0.9, func(): c.sound("sword_draw", m, 2.0, 0.6)], [1.5, func(): c.sound("slam", m, 0.0, 1.2)]],
			"from": [m + Vector3(-2.2, 0.7, -5.6), m + Vector3.UP * 1.8], "to": [m + Vector3(-2.6, 0.7, -6.8), m + Vector3.UP * 2.0]},
	]

# ------------------------------------------------------------------------------------ the lake
const LAKE := Vector3(156, 40.05, 428)
var _aera_n
func _lake(l: Vector3) -> void:
	if _aera_n == null or not is_instance_valid(_aera_n):
		_aera_n = preload("res://scripts/story/aera.gd").new()
		g.world_root.add_child(_aera_n)
		_aera_n.wear()
		_aera_n.at(s.floor_(w(LAKE.x, LAKE.y, LAKE.z)), _yaw(Vector3(1, 0, 0.2)))
		_aera_n.play("Idle", 0.0)
	if Vector2(l.x - LAKE.x, l.z - LAKE.z).length() < 9.0 and l.y < 46.0:
		var go := func():
			if _aera_n != null and is_instance_valid(_aera_n):
				_aera_n.queue_free()
				_aera_n = null
			g.start_encounter("aera")
		if GameState.has_flag("cine.aera_lake.seen"):
			go.call()
		else:
			s.scene("aera_lake", go)

func _aera_lake() -> Array:
	var p: Vector3 = s.floor_(w(LAKE.x, LAKE.y, LAKE.z))
	var k0: Vector3 = s.floor_(w(LAKE.x - 3.4, LAKE.y, LAKE.z - 0.7))
	var d := ((p - k0) * Vector3(1, 0, 1)).normalized()      # from him to her
	var r := d.cross(Vector3.UP)
	var st := {}
	c.after.append(func():
		GameState.set_flag("ledger.clear")      # she has given it to him, seen or skipped
		g.player.visible = true
		g._place_player(k0 - d * 1.5 + Vector3.UP * 0.95, _yaw(d)))
	if _aera_n != null and is_instance_valid(_aera_n):
		_aera_n.visible = false
	var her := func(t0: float, dist: float, dist2: float, a := 22.0, up := 0.0) -> Callable:
		return func(_t: float, k: float) -> Array: return _on(st["she"], -d, lerpf(dist, dist2, k), a, up + t0)
	return [
		{"dur": 7.0, "fade": [1.0, 0.0], "fov": [40.0, 46.0], "hand": 0.3,      # wide, white, still
			"start": func():
				c.put_kael(k0 - d * 5.0, _yaw(d))
				c.kael("Walk_Loop", true, 0.8, 0.0, "cut")
				st["hood"] = c.actor("aera", p, _yaw(d), "Idle"),
			"tick": func(t: float, _k: float, dt: float):
				c.step_kael((k0 - d * 5.0).lerp(k0, clampf(t / 6.4, 0.0, 1.0)), dt),
			"cues": [[0.3, func(): c.sound("wind", p, 0.0, 0.9)]],
			"from": [p - d * 14.0 + r * 9.0 + Vector3.UP * 3.0, p - d * 1.0 + Vector3.UP * 1.0], "to": [p - d * 11.0 + r * 8.0 + Vector3.UP * 2.2, p - d * 1.0 + Vector3.UP * 1.0]},
		{"dur": 4.4, "fov": 32.0, "hand": 0.4, "blur": [2.6, 0.06],
			"start": func(): c.kael("Idle_Loop", true, 0.8, 0.0, "cut"); if st["hood"] != null: st["hood"].turn(_yaw(-d), 2.0),
			"cues": [[2.6, func(): if st["hood"] != null: st["hood"].play("Consume", 0.5, 0.7, false)]],
			"look": func(_t: float, k: float) -> Array: return _on(st["hood"], -d, lerpf(2.4, 2.0, k), 22.0, 0.0)},
		{"dur": 5.6, "fov": [28.0, 25.0], "hand": 0.4, "blur": [1.9, 0.09],      # she takes the hood down. She has his eyes
			"start": func():
				if st["hood"] != null: st["hood"].visible = false
				st["she"] = _who("aera", p, _yaw(-d), "Idle")
				if st["she"] != null: st["she"].bow(0.35); _her(st["she"], "", {"grief": 0.35, "stern": 0.2}, 0.0, true, 9.0)
				_lamp(p - d * 1.1 + r * 0.9 + Vector3.UP * 2.1, Color("#ffeedd"), 0.9, 4.0),
			"cues": [[1.0, func(): if st["she"] != null: st["she"].bow(-0.05)], [2.6, func(): _her(st["she"], "", {"grief": 0.55, "smile": 0.25})]],
			"look": her.call(0.0, 1.35, 1.2)},
		{"dur": 9.4, "fov": 28.0, "hand": 0.4, "blur": [2.0, 0.08],
			"start": func(): _her(st["she"], "ASpeak", {"smile": 0.25, "grief": 0.45}),
			"lines": [[0.4, A, "You weren't meant to see it here. I was going to tell you.", 3.6], [4.4, A, "I had it all worked out what I'd say.", 2.4], [7.2, A, "I wrote it down somewhere.", 2.0]],
			"cues": [[6.4, func(): if st["she"] != null: st["she"].play("Read", 0.4); st["she"].bow(0.4)]],
			"look": her.call(0.0, 1.55, 1.4, 26.0)},
		{"dur": 3.4, "fov": 26.0, "hand": 0.7, "blur": [1.8, 0.09],
			"tick": func(t: float, _k: float, _d: float): c.face({"grief": 0.5, "talk": _says(t, 0.9, 1.9)}),
			"lines": [[0.9, K, "How many times?", 1.6]],
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.25, 1.12, k), 22.0, -0.02)},
		{"dur": 11.0, "fov": [28.0, 25.0], "hand": 0.4, "blur": [2.0, 0.08],
			"start": func(): if st["she"] != null: st["she"].bow(0.0); _her(st["she"], "AIdle", {"grief": 0.3}),
			"cues": [[3.6, func(): _her(st["she"], "", {"smile": 0.35, "grief": 0.2})], [8.4, func(): _her(st["she"], "", {"smile": 0.6, "grief": 0.45})]],
			"lines": [[0.5, A, "This is the twelfth. From the snow, I mean.", 2.8], [3.6, A, "The little ones I don't count.", 2.0], [5.8, A, "You trip on a stair. You miss a parry.", 2.4], [8.6, A, "You always hold it too tight.", 2.0]],
			"look": her.call(0.0, 1.4, 1.15, 20.0)},
		{"dur": 11.5, "fov": [34.0, 28.0], "hand": 0.3, "blur": [1.2, 0.06],      # the ledger comes into focus
			"start": func(): st["page"] = _page(k0 + d * 0.62 + Vector3.UP * 1.28, -d); g.player.visible = false,
			"tick": func(t: float, _k: float, _d: float):
				for l in (st["page"] as Node3D).get_children():
					if l is Label3D: l.modulate.a = smoothstep(0.4 + 0.9 * int(l.get_meta("i", 0)), 1.6 + 0.9 * int(l.get_meta("i", 0)), t),
			"look": func(_t: float, k: float) -> Array:
				var q: Vector3 = (st["page"] as Node3D).global_position
				return [q - d * lerpf(0.62, 0.52, k) + Vector3.UP * lerpf(0.42, 0.36, k), q]},
		{"dur": 3.6, "fov": 26.0, "hand": 0.8, "blur": [1.8, 0.09],
			"start": func(): (st["page"] as Node3D).visible = false; g.player.visible = true,
			"tick": func(t: float, _k: float, _d: float): c.face({"grief": 0.85, "talk": _says(t, 0.8, 1.9), "blink": _blink(t, 2.4)}),
			"lines": [[0.8, K, "You remember these.", 1.8]],
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.15, 1.05, k), -20.0, -0.02)},
		{"dur": 4.8, "fov": 26.0, "hand": 0.4, "blur": [1.9, 0.09],
			"start": func(): _her(st["she"], "", {"grief": 0.85}, 0.8, true, 9.0),
			"lines": [[1.4, A, "I remember writing them.", 2.6]],
			"look": her.call(0.0, 1.25, 1.12, -20.0)},
		{"dur": 5.0, "fov": 40.0, "hand": 0.4,      # a plain steel sword. He gave it to a statue
			"start": func():
				if st["she"] != null: st["she"].visible = false
				st["she"] = _who("aera_armed", p, _yaw(-d), "Idle")
				if st["she"] != null: st["she"].walk(p + d * 1.8, 1.8); st["she"].global_rotation.y = _yaw(-d),
			"cues": [[1.9, func(): c.sound("sword_draw", p, 2.0, 1.1); if st["she"] != null: st["she"].play("Block", 0.4, 0.8)]],
			"from": [k0 - d * 1.1 + r * 0.8 + Vector3.UP * 1.65, p + Vector3.UP * 1.1], "to": [k0 - d * 1.5 + r * 0.9 + Vector3.UP * 1.65, p + d * 1.8 + Vector3.UP * 1.1]},
		{"dur": 7.0, "fade": [0.0, 0.5], "fov": [27.0, 24.0], "hand": 0.5, "blur": [1.9, 0.09],
			"start": func(): _her(st["she"], "", {"stern": 0.6, "grief": 0.4}, 0.8, true, 9.0),
			"cues": [[3.6, func(): _her(st["she"], "", {"stern": 0.3, "grief": 0.9}, 1.0)]],
			"lines": [[0.6, A, "There's something in you that isn't my brother.", 2.8], [3.8, A, "I have to know if there's anything in there that is.", 3.0]],
			"look": her.call(0.0, 1.4, 1.2, 20.0)},
	]

## One line for each. Her hand, getting less sure of itself.
func _page(at: Vector3, n: Vector3) -> Node3D:
	var h := _node(at)
	var up := (Vector3.UP + n * 0.0 - n * -0.9).normalized()
	h.global_basis = Basis.looking_at(-(n * 0.55 + Vector3.UP * 0.6).normalized(), Vector3.UP)
	var q := BoxMesh.new()
	q.size = Vector3(0.42, 0.30, 0.012)
	thing(h, q, Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.012)), Color("#cdbf9c"), 0.95)
	var b := BoxMesh.new()
	b.size = Vector3(0.46, 0.33, 0.016)
	thing(h, b, Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.028)), Color("#3e2216"), 0.8)
	var lines := ["His laugh.", "The song.", "He hated the cold.", "Our mother's kitchen.", "What he looked like asleep.", "The name of the dog."]
	for i in lines.size():
		var l := Label3D.new()
		l.text = lines[i]
		l.font = preload("res://scripts/ui/hud.gd").font()
		l.font_size = 64
		l.pixel_size = 0.00042
		l.modulate = Color(0.10, 0.07, 0.05, 0.0)
		l.outline_size = 0
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.shaded = false
		l.double_sided = true
		l.set_meta("i", i)
		h.add_child(l)
		l.position = Vector3(-0.185 + 0.012 * sin(i * 2.7) * i * 0.4, 0.115 - 0.043 * i, 0.002)
		l.rotation.z = 0.012 * i * sin(i * 1.9)
		l.offset = Vector2(0, 0)
	return h

# ------------------------------------------------------------------------------------ her name
const LENT := [[Color("#ff2a3a"), 1.10], [Color("#a86cff"), 1.0], [Color("#9ab8ff"), 0.92], [Color("#ff8a3c"), 0.84], [Color("#7fe6d8"), 0.76]]
func _her_name() -> Array:
	var p: Vector3 = s.floor_(w(LAKE.x, LAKE.y, LAKE.z))
	var d := Vector3(1, 0, 0.2).normalized()
	var k0 := p - d * 1.75
	var r := d.cross(Vector3.UP)
	var st := {}
	c.after.append(func():
		g.player_health = 100.0
		g._place_player(k0 + Vector3.UP * 0.95, _yaw(d)))
	if _aera_n != null and is_instance_valid(_aera_n):
		_aera_n.visible = false
	var on_her := func(dist: float, dist2: float, a := 22.0) -> Callable:
		return func(_t: float, k: float) -> Array: return _on(st["she"], -d, lerpf(dist, dist2, k), a, 0.0)
	return [
		{"dur": 5.4, "fade": [0.5, 0.0], "fov": [38.0, 34.0], "hand": 0.5,      # his goes away over the ice; hers is at his throat
			"start": func():
				g.player_health = 100.0
				c.put_kael(k0, _yaw(d))
				c.kael("Fixing_Kneeling", false, 0.0, 0.12, "cut")
				st["she"] = _who("aera_armed", p + d * 0.1, _yaw(-d), "Idle")
				if st["she"] != null: st["she"].hold("Sword_Block", 0.5) if st["she"].has("Sword_Block") else null
				_lamp(p - d * 0.6 + r * 1.3 + Vector3.UP * 2.0, Color("#ffeedd"), 0.8, 4.0),
			"cues": [[0.1, func(): c.sound("hit_metal", k0 - r * 4.0, 0.0, 1.3)], [0.9, func(): c.sound("hit_metal", k0 - r * 7.0, -8.0, 1.5)]],
			"from": [k0 - d * 1.6 + r * 2.4 + Vector3.UP * 1.0, p - d * 0.7 + Vector3.UP * 1.1], "to": [k0 - d * 1.2 + r * 2.0 + Vector3.UP * 1.1, p - d * 0.6 + Vector3.UP * 1.15]},
		{"dur": 4.0, "fov": 24.0, "hand": 0.3, "blur": [1.4, 0.08],      # her hand is shaking. We have seen that hand before
			"look": func(t: float, _k: float) -> Array:
				var h: Vector3 = st["she"].bone_at("hand_r") if st["she"] != null else p + Vector3.UP
				var q := Vector3(sin(t * 37.0), sin(t * 41.0 + 1.0), 0) * 0.0035
				return [h - d * 0.55 + r * 0.75 + Vector3.UP * 0.12 + q, h + q * 3.0]},
		{"dur": 5.0, "fov": [27.0, 24.0], "hand": 0.6, "blur": [1.9, 0.09],
			"start": func(): _her(st["she"], "", {"grief": 0.8, "stern": 0.3}, 1.0, true, 9.0),
			"cues": [[1.3, func(): _her(st["she"], "", {"cry": 0.5, "grief": 0.6}, 1.0)]],
			"lines": [[1.6, A, "I can never do it.", 2.2]],
			"look": on_her.call(1.35, 1.15)},
		{"dur": 7.4, "fov": [27.0, 22.0], "hand": 0.8, "blur": [1.8, 0.09],      # we have seen this four times
			"tick": func(t: float, _k: float, _d: float):
				c.face({"grief": 0.8, "talk": 0.35 * smoothstep(0.8, 1.2, t) * (1.0 - smoothstep(3.6, 3.8, t)) + _says(t, 5.0, 6.0)}),
			"lines": [[0.8, V, "No. No, no, Kael, listen to me", 2.6], [5.0, K, "Aera.", 1.8]],
			"cues": [[3.7, func(): g.subs.clear(); c.sound("silence", k0, 4.0, 0.6)]],
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.3, 1.02, k), 20.0, 0.02)},
		{"dur": 5.4, "fov": 28.0, "hand": 0.4, "blur": [2.0, 0.08],      # she drops the sword
			"cues": [[0.7, func():
				if st["she"] != null:
					st["she"].visible = false
					st["she"] = _who("aera", p + d * 0.1, _yaw(-d), "Idle")
					_her(st["she"], "AFlinch", {"wide": 0.35, "grief": 0.7}, 1.0, false, 3.0)
				c.sound("hit_metal", p, 2.0, 1.1)], [1.1, func(): c.sound("hit_metal", p, -6.0, 1.4)], [2.8, func(): _her(st["she"], "AReach", {"grief": 0.7, "smile": 0.35}, 1.0, false)]],
			"look": on_her.call(1.4, 1.1, 18.0)},
		{"dur": 7.0, "fov": [44.0, 40.0], "hand": 0.2,      # it is not angry. That is worse
			"lines": [[0.8, V, "Well. That's that, then.", 2.2], [3.4, V, "I had hoped we'd get there as friends.", 3.0]],
			"from": [p + r * 6.0 - d * 0.8 + Vector3.UP * 1.3, p - d * 0.8 + Vector3.UP * 1.0], "to": [p + r * 5.0 - d * 0.8 + Vector3.UP * 1.3, p - d * 0.8 + Vector3.UP * 1.0]},
		{"dur": 3.2, "fov": 25.0, "hand": 0.6, "blur": [1.8, 0.09],
			"tick": func(t: float, _k: float, _d: float): c.face({"grief": 0.6, "stern": 0.4, "talk": _says(t, 0.8, 1.7)}),
			"lines": [[0.8, K, "You're him.", 1.6]],
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.15, 1.05, k), -20.0, 0.0)},
		{"dur": 11.4, "fov": [36.0, 32.0], "hand": 0.2, "blur": [3.4, 0.05],
			"lines": [[0.5, V, "I was a man who couldn't bear it. So was she. So were you.", 4.0], [5.0, V, "I've only ever helped people do what they were already going to do.", 4.2]],
			"from": [k0 - d * 2.6 + r * 0.7 + Vector3.UP * 1.5, p + Vector3.UP * 1.3], "to": [k0 - d * 2.1 + r * 0.6 + Vector3.UP * 1.4, p + Vector3.UP * 1.3]},
		{"dur": 7.6, "fov": 30.0, "hand": 0.3, "blur": [2.2, 0.07],
			"lines": [[0.6, V, "Come down when you're ready. You know the way.", 3.0], [4.2, V, "You've been sleeping on top of it.", 2.6]],
			"tick": func(t: float, _k: float, _d: float): c.face({"grief": 0.7, "blink": _blink(t, 4.6)}),
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.5, 1.35, k), 26.0, 0.06)},
		# what it lent, one after another
		{"dur": 9.0, "fov": [46.0, 40.0], "hand": 0.4,
			"start": func():
				st["l"] = []
				for i in LENT.size():
					var b := _node(k0 + Vector3.UP)
					var sm := SphereMesh.new()
					sm.radius = 0.045
					sm.height = 0.09
					thing(b, sm, Transform3D.IDENTITY, LENT[i][0], 0.4, 0.0, 5.0)
					var l := _lamp(k0, LENT[i][0], 0.0, 4.0)
					st["l"].append([b, l]),
			"tick": func(t: float, _k: float, _d: float):
				for i in LENT.size():
					var u := clampf((t - 0.8 - 1.2 * i) / 1.5, 0.0, 1.0)
					var o: Vector3 = k0 + d * 0.2 + Vector3.UP * 0.9 + (r * sin(u * 5.0 + i) * 0.5 + Vector3.UP * 2.6 * u - d * 1.4 * u) * u
					(st["l"][i][0] as Node3D).global_position = o
					(st["l"][i][0] as Node3D).visible = u > 0.0 and u < 1.0
					(st["l"][i][1] as OmniLight3D).global_position = o
					(st["l"][i][1] as OmniLight3D).light_energy = 3.2 * sin(u * PI),
			"cues": range(5).map(func(i): return [0.8 + 1.2 * i, func(): c.sound("spirit", k0, 0.0, LENT[i][1]); g.play_rumble()]),
			"from": [p + d * 1.8 + r * 1.5 + Vector3.UP * 1.3, k0 + Vector3.UP * 0.9], "to": [p + d * 1.2 + r * 1.2 + Vector3.UP * 1.2, k0 + Vector3.UP * 0.8]},
		{"dur": 8.5, "fade": [0.0, 2.0], "fov": [48.0, 58.0], "hand": 0.1, "ink": {"drain": 0.6, "corner": 0.5, "keep": 0.7},      # and then you can hear the wind
			"start": func():
				c.kael("Death01", false, 0.0, 0.94, "cut")
				if st["she"] != null: st["she"].at(k0 + r * 0.75, _yaw(-r)); _her(st["she"], "AMourn", {"grief": 0.9}, 1.0),
			"cues": [[0.2, func(): c.sound("silence", k0, 4.0, 0.5)], [2.4, func(): c.sound("wind", k0, 4.0, 1.0)]],
			"from": [k0 + Vector3(0.6, 5.0, 0.4), k0], "to": [k0 + Vector3(1.6, 13.0, 1.0), k0]},
	]

# ------------------------------------------------------------------------------------ the hour alone
func _caught_up() -> void:
	g.combat_dir.clear_all() if g.combat_dir != null and g.combat_dir.has_method("clear_all") else null
	s.scene("echo_given", func():
		GameState.set_flag("ability.echo")
		GameState.set_flag("echo.hers")
		GameState.set_flag("story.aera_met")
		Quests.evaluate()
		g.save_now(""))

func _echo_given() -> Array:
	var k0: Vector3 = s.floor_(w(0, 72, 447))
	var d := Vector3(0, 0, -1)      # he is on his way home
	var r := d.cross(Vector3.UP)
	var st := {}
	var foe := k0 + d * 2.3
	c.after.append(func(): g._place_player(k0 + Vector3.UP * 0.95, _yaw(d)))
	return [
		{"dur": 3.0, "fade": [0.5, 0.0], "fov": 42.0, "hand": 0.8,
			"start": func():
				c.put_kael(k0, _yaw(d))
				c.kael("Sword_Idle", true, 0.8, 0.0, "cut")
				st["foe"] = _who("forgotten_knight", foe + d * 1.6, _yaw(-d), "Run")
				if st["foe"] != null: st["foe"].play("Run", 0.0, 1.0),
			"tick": func(t: float, _k: float, _dt: float):
				if st["foe"] != null: st["foe"].global_position = (foe + d * 5.0).lerp(foe, clampf(t / 1.3, 0.0, 1.0))
				if t > 1.3 and not st.has("sw"): st["sw"] = true; if st["foe"] != null: st["foe"].play("Attack2", 0.2, 0.8, false),
			"cues": [[0.2, func(): c.sound("giant_step", foe, 0.0, 1.2)], [1.4, func(): c.sound("tell_red", foe, 0.0, 1.0)]],
			"from": [k0 - d * 2.4 + r * 1.2 + Vector3.UP * 1.7, foe + Vector3.UP * 1.3], "to": [k0 - d * 1.9 + r * 1.1 + Vector3.UP * 1.6, foe + Vector3.UP * 1.5]},
		{"dur": 3.4, "fov": 38.0, "hand": 0.6,      # somebody else's stroke meets it, and it is his own
			"start": func():
				st["late"] = _who("kael", k0 + r * 0.7 + d * 0.3, _yaw(d), "Idle_Loop")
				if st["late"] != null:
					for x in st["late"].find_children("*", "GeometryInstance3D", true, false):
						var m := ShaderMaterial.new()
						m.shader = load("res://assets/shaders/recall_shape.gdshader")
						m.set_shader_parameter("col", Color("#e8d8a8"))
						m.set_shader_parameter("k", 1.5)
						(x as GeometryInstance3D).material_override = m
					st["late"].play("Sword_Regular_A", 0.0, 1.0, false) if st["late"].has("Sword_Regular_A") else st["late"].play("Sword_Attack", 0.0, 1.2, false),
			"cues": [[0.45, func(): c.sound("parry", k0 + d, 4.0, 1.0); g.combat.fx.burst("spark", k0 + d * 1.2 + Vector3.UP * 1.4, Vector3.UP, 2.2); if st["foe"] != null: st["foe"].play("Stagger", 0.08, 1.0, false)],
				[1.5, func(): if st["foe"] != null: st["foe"].play("Death", 0.15, 1.2, false)], [2.6, func(): if st["late"] != null: st["late"].fade(0.0, 0.6)]],
			"from": [k0 + r * 3.0 + d * 0.8 + Vector3.UP * 1.4, k0 + d * 0.9 + Vector3.UP * 1.2], "to": [k0 + r * 2.6 + d * 0.4 + Vector3.UP * 1.4, k0 + d * 0.9 + Vector3.UP * 1.2]},
		{"dur": 9.6, "fov": [34.0, 30.0], "hand": 0.4, "blur": [3.0, 0.06],
			"start": func():
				c.put_kael(k0, _yaw(-d))
				c.kael("Idle_Loop", true, 0.8, 0.0, "cut")
				st["she"] = _who("aera", k0 - d * 4.6 - r * 0.5, _yaw(d), "Idle")
				if st["she"] != null: st["she"].walk(k0 - d * 1.5 - r * 0.2, 2.6, "Jog_Fwd_Loop"),
			"cues": [[0.3, func(): c.sound("oath_breath", k0 - d * 3.0, 0.0, 1.4)], [2.7, func(): if st["she"] != null: st["she"].bow(0.4)], [3.6, func(): if st["she"] != null: st["she"].bow(0.0); _her(st["she"], "ASpeak", {"smile": 0.55, "grief": 0.2})]],
			"lines": [[3.4, A, "That one's not his. That one's mine.", 2.8], [6.6, A, "I had a bit left over.", 2.4]],
			"look": func(_t: float, k: float) -> Array: return _on(st["she"], d, lerpf(2.2, 1.45, k), -24.0, 0.02)},
		{"dur": 4.8, "fade": [0.0, 0.9], "fov": 44.0, "hand": 0.3,
			"start": func(): if st["she"] != null: st["she"].play("Idle", 0.4),
			"from": [k0 + d * 2.6 + r * 1.6 + Vector3.UP * 1.5, k0 - d * 0.8 + Vector3.UP * 1.3], "to": [k0 + d * 3.4 + r * 1.9 + Vector3.UP * 1.6, k0 - d * 0.8 + Vector3.UP * 1.3]},
	]
