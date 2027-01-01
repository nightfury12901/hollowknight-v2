extends "res://scripts/story/late_chapter.gd"
## Chapter 7: The Hollow Depths (docs/story/CHAPTER_7_HOLLOW_DEPTHS.md). The people at the stair, the walk, the seven lights, the King.

const SCENES := ["going_down", "seven_lights", "meet_hollow_king", "empty_seat"]
const LANDS := {"going_down": Vector3(0, -23.0, 8.0)}
const SEAL := Vector3(0, -24.0, 0.0)

func places() -> Array:
	return [
		{"id": "c7.stair", "at": w(0, 46, 12), "r": 9.0, "dy": 6.0, "wait": 2.4, "say": [[K, "It's quiet."], [K, "I keep waiting for somebody to say something."]]},
		{"id": "c7.hollows", "at": w(34, 41, 44), "r": 9.0, "dy": 5.0, "wait": 2.0, "say": [[K, "Eleven."], [K, "...And me."]]},
		{"id": "c7.boots", "at": w(84, 14, 104), "r": 12.0, "dy": 7.0, "wait": 1.4, "say": [[K, "Forty went down."], [K, "The boots are still warm."]]},
		{"id": "c7.city", "at": w(0, 21, 170), "r": 26.0, "dy": 9.0, "wait": 1.6, "say": [[K, "It goes on for ever."], [K, "And nobody in it ever left."]]},
		{"id": "c7.seven", "at": w(-59, 29, 310), "r": 9.0, "dy": 5.0, "need": ["archive.open"], "wait": 1.6, "say": [[K, "They look sorry."], [K, "Good."]]},
		{"id": "c7.hall", "at": w(0, 32, 386), "r": 7.0, "dy": 5.0, "need": ["depths.walked"], "not": ["powers.back"], "wait": 0.8, "say": [[K, "He's hung them up."], [K, "Like lamps in a house."]]},
	]

func meets() -> Array: return ["hollow_king"]

func flag(id: String) -> void:
	match id:
		"depths.cups": s.talk("c7.cups", [[K, "This one's still wet."]], 1.6)
		"mine.open": s.talk("c7.tally", [[K, "Thirty-one. That's how many of them came home."], [K, "Somebody ought to have said so."]], 2.0)
		"lore.d_name": s.talk("c7.name", [[K, "Osric."], [K, "\"Osric, wait.\" He *said* it."]], 6.0)
		"walk.answered": s.after(1.0, _answered)
		"powers.back": pass

func _answered() -> void:      # when they have finished talking
	if g.ui_open() or not g.can_travel():
		s.after(0.5, _answered)
		return
	GameState.set_flag("depths.walked")
	Quests.evaluate()
	if g.far != null: g.far.refresh_from_state()      # the door up to the last hall
	g.save_now("")

# ------------------------------------------------------------------------------------ the people at the stair
const AT_STAIR := {
	"SEFA": ["Sefa Rook", ""], "JORIC": ["Joric", "Twelve pairs. Same size. Sign for these ones yourself."],
	"BEXA": ["Bexa", "Hold still. Who's been hitting stone with this? You have. It's a *disgrace.*"],
	"KETTER": ["Ketter", "I lit it before I came down. You'll see it from the top step, when you're back."], "AMA": ["Ama", "Granny says you've to eat something first."],
	"TOBIN": ["Tobin", "We brought what was left. It's mostly turnip."], "NERA": ["Nera", "If there's anything alive down there, be polite to it."],
	"WREN": ["Wren", "I left the bottom of the map blank. You can tell me what goes there."], "PERRIN": ["Perrin", "I've got the list with me. There's room at the end. I don't want to use it."],
	"CASS": ["Cass Renn", "I've checked the rope. Twice. Don't say anything."], "ORIN": ["Orin Pell", "I keep looking down it. I can't see the bottom. I don't like that."],
	"SORN": ["Hadric Sorn", "I'd come. I'd be no use to you. I'd want to mend it."], "TAM": ["A Boy from the Hearth", "Is it dark?"],
	"RUNA": ["Runa", "I brought the window with me. I couldn't leave it."], "IONE": ["Ione", "I've counted everyone here. I got the same number twice."], "YLVA": ["Ylva", "I remembered another verse."]}
var crowd: Array = []
var _root: Node3D

func gathered() -> bool: return has("echo.hers")

func _gather() -> void:
	_root = Node3D.new()
	_root.name = "PeopleAtTheStair"
	g.world_root.add_child(_root)
	var all := Helped.names()
	for i in all.size():
		var e: Array = all[i]
		var side := -1.0 if i % 2 == 0 else 1.0
		var row := i / 2
		var a := deg_to_rad(34.0 + 19.0 * (row % 6)) * side      # a horseshoe, open to the north where she stands
		var d := 5.0 + 1.9 * float(row / 6) + 0.5 * float(i % 3)
		var p: Vector3 = s.floor_(SEAL + Vector3(sin(a) * d, 0.6, cos(a) * d), 1.6, 3.0)
		var n = Actor.new()
		_root.add_child(n)
		if not n.setup(e[3]):
			n.queue_free()
			continue
		n.at(p, toward(p, SEAL))
		n.play("Sit" if i % 5 == 4 else "Idle", 0.0, 1.0, true, fmod(i * 0.37, 1.0))
		n.set_meta("who", e[0])
		crowd.append(n)
		var say: String = AT_STAIR[e[0]][1]
		if e[0] == "SEFA": say = "You said you'd come back." if has("story.sefa.promised") else "I didn't cover your watch. I just left it."
		if e[0] == "JORIC" and not Helped.enough(): say += " ...Thin page, this. There's still time."
		var who := String(e[0]) if e[0] != "TAM" else "A BOY"
		g.region.interact(n, Vector3(0, 0, -0.9), "Speak with", AT_STAIR[e[0]][0], func(_gm): s.g.subs.now(who, say), {"id": "stair:" + String(e[0]).to_lower(), "radius": 1.9, "color": Color("#ffcf8a")})
	for x in [-1.0, 1.0]:      # fires, and something to sit by
		var f: Vector3 = s.floor_(SEAL + Vector3(x * 7.6, 0.6, 7.4), 1.6, 3.0)
		var l := OmniLight3D.new()
		l.light_color = Color("#ffa050")
		l.light_energy = 2.6
		l.omni_range = 11.0
		_root.add_child(l)
		l.global_position = f + UP * 0.9
		var fire = preload("res://scripts/world/far/flame.gd").new()
		_root.add_child(fire)
		fire.setup(0.8)
		fire.global_position = f + UP * 0.05
		for q in 7: g.kit.sphere(_root, 0.13, f + Vector3(cos(TAU * q / 7.0), 0.05, sin(TAU * q / 7.0)) * 0.42, g.kit.m("rubble"))
	g.region.interact(_root, SEAL + Vector3(0, 0, 1.0), "Go down", "the stair under the seal", func(_gm): _down(), {"id": "route:depths_down", "radius": 2.6, "color": Color("#e8d0a0")})

func _down() -> void:
	var go := func():
		GameState.set_flag("depths.begun")
		GameState.set_flag("depths.open")
		Quests.evaluate()
		g.go_far("depths")
	if has("depths.begun"):
		g.go_far("depths")
	else:
		s.scene("going_down", go)

func tick(p: Vector3) -> void:
	var near: bool = p.y < -14.0 and p.z < 60.0 and absf(p.x) < 50.0 and p.y > -40.0
	if near and gathered() and _root == null:
		_gather()
	elif _root != null and (p.y > 0.0 or p.z > 600.0):
		_root.queue_free()
		_root = null
		crowd.clear()
	if near and gathered() and not has("depths.begun"):
		s.talk("c7.home", [[K, "They're all here."], ["SEFA", "Somebody lit fires. So we stayed."]], 1.6)
	if not here(): return
	var l := p - Vector3(0, 0, Z)
	if has("powers.back") and not has("boss.hollow_king.defeated") and g.current_encounter == "" and l.z > 434.0 and l.z < 492.0 and absf(l.x) < 30.0 and l.y > 28.0 and g.can_travel() and not c.active:
		s.scene("meet_hollow_king", func(): if g.current_encounter.is_empty(): g.start_encounter("hollow_king"))

func shots(id: String) -> Array:
	match id:
		"going_down": return _going_down() if not here() else []
		"seven_lights": return _seven_lights() if here() else []
		"meet_hollow_king": return _meet() if here() else []
		"empty_seat": return _empty() if here() else []
	return []

func _going_down() -> Array:
	var o := SEAL + Vector3(0, 0.05, 0)
	var st := {}
	if _root == null: _gather()
	for n in crowd: n.process_mode = Node.PROCESS_MODE_ALWAYS
	c.after.append(func():
		for n in crowd:
			if is_instance_valid(n):
				n.visible = true
				n.process_mode = Node.PROCESS_MODE_INHERIT)
	var hide := func(names: Array, on: bool):
		for n in crowd:
			if is_instance_valid(n) and String(n.get_meta("who", "")) in names: n.visible = on
	var k0 := o + Vector3(0, 0, 1.2)
	var sefa := o + Vector3(-1.5, 0, 0.6)
	var real = g.region.npc_here("ilyra")      # she has come down off her dais
	if real != null:
		real.visible = false
		c.after.append(func(): if is_instance_valid(real): real.visible = true)
	return [
		{"dur": 7.0, "fade": [1.0, 0.0], "fov": [50.0, 42.0], "hand": 0.4,
			"start": func():
				c.put_kael(k0, 0.0)
				c.kael("Idle_Loop", true, 0.8, 0.0, "cut")
				hide.call(["SEFA", "JORIC"], false)
				st["she"] = _who("aera", o + Vector3(1.1, 0, 0.5), _yaw(Vector3(-0.6, 0, 0.4)), "Idle")
				st["ily"] = _who("ilyra", o + Vector3(0.2, 0, -2.4), PI, "Idle")
				st["sefa"] = _who("sefa", sefa, toward(sefa, k0), "Idle")
				st["jor"] = _who("joric", o + Vector3(-0.7, 0, 2.9), 0.0, "Read"),
			"cues": [[0.3, func(): c.sound("wind", o, -6.0, 0.6)]],
			"from": [o + Vector3(3.2, 3.4, 10.4), o + Vector3(0, 1.2, 0)], "to": [o + Vector3(2.6, 2.4, 8.0), o + Vector3(0, 1.2, 0)]},
		{"dur": 5.0, "fov": 30.0, "hand": 0.5, "blur": [2.4, 0.07],
			"start": func(): if st["sefa"] != null: st["sefa"].play("Talk", 0.3),
			"lines": [[0.5, "SEFA", "You said you'd come back.", 2.6] if has("story.sefa.promised") else [0.5, "SEFA", "I didn't cover your watch. I just left it.", 2.8]],
			"look": func(_t: float, k: float) -> Array: return _on(st["sefa"], (k0 - sefa).normalized(), lerpf(1.7, 1.5, k), 22.0, 0.02)},
		{"dur": 7.4, "fov": 32.0, "hand": 0.4, "blur": [2.6, 0.06],      # the book, turned round, and the pencil
			"start": func(): if st["jor"] != null: st["jor"].at(k0 + Vector3(0.1, 0, 1.35), 0.0); c.put_kael(k0, PI),
			"lines": [[0.6, "JORIC", "Twelve pairs. Same size.", 2.4], [4.0, "JORIC", "Sign for these ones yourself.", 2.6]],
			"cues": [[3.4, func(): c.kael("Interact", false, 0.8)]],
			"look": func(_t: float, k: float) -> Array: return _on(st["jor"], Vector3(0, 0, -1), lerpf(1.9, 1.6, k), -26.0, 0.04)},
		{"dur": 4.4, "fov": 30.0, "hand": 0.4, "blur": [2.4, 0.07],
			"start": func():
				c.kael("Idle_Loop", true, 0.8, 0.0, "cut")
				c.put_kael(k0, 0.0)
				if st["jor"] != null: st["jor"].at(o + Vector3(-2.6, 0, 3.0), toward(o + Vector3(-2.6, 0, 3.0), k0))
				if st["ily"] != null: st["ily"].at(o + Vector3(0.1, 0, -0.9), PI),
			"lines": [[0.7, "ILYRA", "I asked you a question.", 2.4]],
			"look": func(_t: float, k: float) -> Array: return _on(st["ily"], Vector3(0, 0, 1), lerpf(1.8, 1.6, k), 20.0, 0.02)},
		{"dur": 4.0, "fov": 27.0, "hand": 0.6, "blur": [1.8, 0.09],
			"tick": func(t: float, _k: float, _d: float): c.face({"grief": 0.3, "talk": _says(t, 0.9, 2.3), "blink": _blink(t, 2.8)}),
			"lines": [[0.9, K, "\"I'll come home.\"", 2.2]],
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.25, 1.1, k), 24.0, -0.02)},
		{"dur": 7.0, "fov": [28.0, 25.0], "hand": 0.3, "blur": [2.0, 0.08],
			"start": func(): if st["ily"] != null: st["ily"].feel({"grief": 0.5}),
			"lines": [[2.2, "ILYRA", "Well. You did, you know.", 2.2], [4.8, "ILYRA", "Every time.", 1.7]],
			"look": func(_t: float, k: float) -> Array: return _on(st["ily"], Vector3(0, 0, 1), lerpf(1.5, 1.25, k), 20.0, 0.02)},
		{"dur": 8.0, "fov": [30.0, 26.0], "hand": 0.4, "blur": [2.0, 0.08],
			"start": func():
				if st["ily"] != null: st["ily"].at(o + Vector3(0.6, 0, -3.4), PI)
				if st["she"] != null: st["she"].at(k0 + Vector3(0.95, 0, -0.75), toward(k0 + Vector3(0.95, 0, -0.75), k0))
				_her(st["she"], "ASpeak", {"grief": 0.45, "smile": 0.15}),
			"lines": [[0.8, A, "If you come up and I don't know you...", 3.0], [5.0, K, "I'll introduce myself.", 2.0]],
			"cues": [[5.6, func(): _her(st["she"], "", {"smile": 0.7, "grief": 0.4}, 0.6)]],
			"look": func(_t: float, k: float) -> Array: return _on(st["she"], (k0 - (k0 + Vector3(0.95, 0, -0.75))).normalized(), lerpf(1.6, 1.3, k), -22.0, 0.02)},
		{"dur": 7.0, "fade": [0.0, 1.6], "fov": [36.0, 46.0], "hand": 0.3,      # as far as the first door
			"start": func():
				st["glow"] = _lamp(o + UP * 0.2, Color("#ffcf8a"), 0.0, 9.0)
				c.kael("Walk_Loop", true, 0.7),
			"tick": func(t: float, _k: float, dt: float):
				(st["glow"] as OmniLight3D).light_energy = 5.0 * smoothstep(0.2, 2.4, t)
				c.step_kael(k0.lerp(o + Vector3(0, 0, -0.4), clampf(t / 2.4, 0.0, 1.0)) - UP * 2.6 * smoothstep(2.4, 6.4, t), dt),
			"cues": [[0.2, func(): g.play_rumble(); c.sound("gate_bang", o, -4.0, 0.5)], [2.2, func(): _her(st["she"], "", {"grief": 0.9}, 0.9)]],
			"from": [o + Vector3(2.7, 1.9, 4.6), o + Vector3(0, 0.9, 0)], "to": [o + Vector3(3.4, 2.7, 6.4), o + Vector3(0, 0.6, 0)]},
	]

# ------------------------------------------------------------------------------------ the walk
const SAID := {
	"wait": [[HK, "You must be freezing. This way."]],
	"sanctuary": [[HK, "I remember this going up. The mason had a donkey."], [HK, "Bishop. He bit everybody but the cook."], [K, "You remember the donkey."], [HK, "I remember all of it. That's what I'm for."]],
	"vareth": [[HK, "I told them it would grow too much."], [HK, "They said, \"better that than too little.\""], [HK, "I still think about that. It's a good answer."]],
	"aetherion": [[HK, "They asked me for clear skies. I said, where shall I put the rain?"], [HK, "Nobody ever asked me that back."]],
	"ashen": [[HK, "Oda. Bram. The boy."], [HK, "Hal. Eske. Marn. Til."], [HK, "Jorun. Widow Kell. Pier."], [HK, "Ann. And the other Ann."], [HK, "Dov's father. He was very proud of Dov."], [K, "You know them all."], [HK, "Somebody ought to."]],
	"drowned": [["", "There is music, a long way under the floor."], [HK, "Go on. Tell me that was cruel."]],
	"frost": [["", "Her sword is lying on the ice."], [HK, "You weren't my prisoner, Kael. You came to me."], [HK, "I'd been alone for nine hundred years, and a boy walked up and took my arm."], ["", "He laughs a little."], [HK, "I'd have let you go, you know. If the girl hadn't come in. I had only wanted to be carried up to see the sun."]],
	"lied": [[K, "You lied to me."], [HK, "I never lied to you. I only waited for you to be tired."], [K, "You said you'd have let me go. Is that true?"], ["", "He walks on for a bit."], [HK, "I don't know any more."]],
	"door": [[HK, "Here we are, then."]]}

## What he says when they get to a place; how long he stands there (depths/osric.gd).
func walk_says(id: String) -> float:
	if id == "wait":
		GameState.set_flag("walk.met")
		Quests.evaluate()
	if not SAID.has(id): return 0.6
	var secs := 0.6
	for l in SAID[id]:
		g.subs.say(l[0], l[1])
		secs += g.subs.length(l[1]) + 0.14
	if id == "door" and not has("walk.answered"):
		s.after(secs, _ask)
		return secs + 9999.0
	return secs

func _ask() -> void:
	if has("walk.answered") or not here(): return
	if g.ui_open() or not g.can_travel():
		s.after(0.6, _ask)
		return
	g.start_dialogue("osric")
	s.after(3.0, _ask)      # he will ask again, if it was put off

# ------------------------------------------------------------------------------------ the seven lights
func _seven_lights() -> Array:
	var h = g.far.location("Throne")
	var C: Vector3 = w(0, 32.24, 402)
	var k0 := C + Vector3(0, 0, -1.0)
	var home := []
	for l in h.lamps: home.append(l.global_position)
	var st := {}
	var loose := func(on: bool):      # they come off their chains
		for l in h.lamps:
			for q in l.get_children():
				if not q is OmniLight3D and q.get_meta("chain", false): q.visible = not on
				if q is OmniLight3D: q.omni_range = 2.6 if on else 11.0
	var reach := func(i: int, r_: float):
		for q in h.lamps[i].get_children(): if q is OmniLight3D: q.omni_range = r_
	c.after.append(func():
		loose.call(false)
		for i in h.lamps.size():
			h.lamps[i].global_position = home[i]
			h.lamps[i].scale = Vector3.ONE
			h.lamps[i].visible = true
		h.refresh())
	_return_to(k0 + UP * 0.95, PI)
	var cols := [Color("#8a7cff"), Color("#8fd07a"), Color("#cfe0ff"), Color("#ff8a48"), Color("#58d0c4"), Color("#a8d8ff"), Color("#ff3a30")]
	return [
		{"dur": 6.0, "fade": [0.8, 0.0], "fov": [54.0, 46.0], "hand": 0.4,
			"start": func():
				c.put_kael(k0, PI)
				c.kael("Idle_Loop", true, 0.8, 0.0, "cut"),
			"from": [C + Vector3(3.2, 1.0, -9.5), C + Vector3(0, 2.6, 4)], "to": [C + Vector3(2.2, 1.2, -6.4), C + Vector3(0, 2.4, 4)]},
		{"dur": 7.0, "fov": [40.0, 34.0], "hand": 0.4,      # the way a dog does
			"start": func(): c.kael("Interact", false, 0.35); loose.call(true),
			"tick": func(t: float, _k: float, _d: float):
				for i in 6:
					var u := smoothstep(0.7 + 0.55 * i, 3.0 + 0.55 * i, t)
					var a := TAU * i / 6.0 + t * 0.9
					var to: Vector3 = s.kael() + Vector3(cos(a) * 0.85, 1.25 + 0.25 * sin(t * 1.7 + i), sin(a) * 0.85)
					h.lamps[i].global_position = (home[i] as Vector3).lerp(to, u)
					h.lamps[i].scale = Vector3.ONE * lerpf(1.0, 0.35, u)
					reach.call(i, lerpf(2.6, 0.95, u)),
			"cues": [[0.7, func(): c.sound("spirit", C, 0.0, 1.5)], [1.8, func(): c.sound("spirit", C, 0.0, 1.7)], [2.9, func(): c.sound("spirit", C, 0.0, 1.9)]],
			"from": [k0 + Vector3(2.3, 1.6, 3.2), k0 + UP * 1.3], "to": [k0 + Vector3(1.7, 1.55, 2.5), k0 + UP * 1.35]},
		{"dur": 4.6, "fov": 28.0, "hand": 0.5, "blur": [2.0, 0.08],
			"start": func():
				c.kael("Idle_Loop", true, 0.8, 0.0, "cut")
				st["l"] = _lamp(k0 + Vector3(0.4, 1.3, 0.7), Color("#ff6a50"), 0.0, 4.0),
			"tick": func(t: float, _k: float, _d: float):
				var u := smoothstep(0.3, 2.2, t)
				(st["l"] as OmniLight3D).light_energy = 0.3 * u
				c.face({"smile": 0.25 * u, "grief": 0.2, "blink": _blink(t, 1.2)})
				for i in 6:
					var a := TAU * i / 6.0 + 6.3 + t * 0.9
					h.lamps[i].global_position = s.kael() + Vector3(cos(a) * lerpf(0.85, 0.05, u), 1.25, sin(a) * lerpf(0.85, 0.05, u))
					h.lamps[i].scale = Vector3.ONE * lerpf(0.35, 0.01, u)
					reach.call(i, lerpf(0.95, 0.02, u)),
			"cues": [[2.0, func(): c.sound("parry", k0, -4.0, 0.7); g.combat.fx.flash(k0 + UP * 1.3, Color("#ff5a44"), 1.6, 4.0); g.combat.fx.burst("ember", k0 + UP * 1.2, UP, 1.6)]],
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.5, 1.2, k), 26.0, 0.0)},
		{"dur": 4.4, "fov": [34.0, 28.0], "hand": 0.3, "blur": [2.4, 0.07],      # the seventh is small and dark
			"start": func(): c.kael("Interact", false, 0.3, 0.15),
			"tick": func(t: float, _k: float, _d: float):
				h.lamps[6].global_position = (home[6] as Vector3).lerp(bone("hand_l").origin + UP * 0.12 + Vector3(0, 0, 0.06), smoothstep(0.2, 1.8, t))
				h.lamps[6].scale = Vector3.ONE * lerpf(1.0, 0.17, smoothstep(0.3, 1.9, t))
				reach.call(6, lerpf(2.6, 0.7, smoothstep(0.3, 1.9, t))),
			"cues": [[2.8, func(): c.sound("void", k0, 0.0, 0.6)]],
			"look": func(_t: float, k: float) -> Array: return [bone("hand_l").origin + Vector3(0.85, 0.22, 0.75).lerp(Vector3(0.65, 0.18, 0.6), k), bone("hand_l").origin + UP * 0.06]},
		{"dur": 6.6, "fade": [0.0, 0.7], "fov": [52.0, 60.0], "hand": 0.3, "ink": {"drain": 0.6, "corner": 0.6, "keep": 0.8},      # everything is joined to everything
			"start": func():
				h.lamps[6].visible = false
				c.kael("Sword_Idle", true, 0.7, 0.0, "cut")
				st["t"] = []
				for q in [[k0 + UP * 1.2, 18, 1], [C + Vector3(-9, 6, 8), 9, 5], [C + Vector3(9, 5, 14), 9, 8], [C + Vector3(0, 12, 18), 12, 11]]:
					for m in threads(q[0], q[1], 24.0, q[2]): c.actors.append(m); st["t"].append(m),
			"tick": func(t: float, _k: float, _d: float):
				for i in st["t"].size():
					(st["t"][i].material_override as StandardMaterial3D).albedo_color.a = smoothstep(0.2 + 0.03 * i, 1.0 + 0.03 * i, t) * (1.0 - smoothstep(5.0, 6.2, t)) * (0.55 + 0.45 * sin(t * 2.0 + i)),
			"cues": [[0.2, func(): c.sound("silence", k0, 3.0, 0.8)], [0.6, func(): c.sound("sword_draw", k0, -2.0, 1.6)]],
			"lines": [[3.0, K, "Oh. It's a *knife.*", 2.0]],
			"from": [k0 + Vector3(-1.6, 1.3, -3.6), k0 + Vector3(0, 1.6, 4)], "to": [k0 + Vector3(-2.2, 1.7, -5.6), k0 + Vector3(0, 2.2, 4)]},
	]

# ------------------------------------------------------------------------------------ the King
func _meet() -> Array:
	var h = g.far.location("Throne")
	var m := w(0, 32.2, 468)
	var k0 := w(0, 32.2, 446)
	var d := Vector3(0, 0, 1)
	var st := {}
	_return_to(k0 + d * 5.0 + UP * 0.95, PI)
	return [
		{"dur": 8.0, "fade": [1.0, 0.0], "fov": [58.0, 46.0], "hand": 0.3,      # the room, and a chair in it
			"start": func():
				c.put_kael(k0 - d * 9.0, PI)
				c.kael("Walk_Loop", true, 0.8, 0.0, "cut")
				st["os"] = _who("osric", w(1.7, 33.2, 480.4), _yaw(d), "Idle"),
			"tick": func(t: float, _k: float, dt: float): c.step_kael((k0 - d * 9.0).lerp(k0, clampf(t / 7.4, 0.0, 1.0)), dt),
			"cues": [[0.4, func(): c.sound("wind", m, -4.0, 0.5)]],
			"from": [w(2.0, 34.4, 431), w(0, 37.5, 487)], "to": [w(1.3, 34.0, 439), w(0, 36.0, 487)]},
		{"dur": 5.6, "fov": [36.0, 30.0], "hand": 0.3, "blur": [4.0, 0.05],      # he is looking at it, with his back to us
			"start": func(): c.kael("Idle_Loop", true, 0.8, 0.0, "cut"),
			"cues": [[2.4, func(): if st["os"] != null: st["os"].turn(PI, 1.6)]],
			"from": [w(-1.6, 34.7, 474.5), w(0.8, 34.5, 484)], "to": [w(-1.1, 34.8, 475.6), w(1.0, 34.6, 483)]},
		{"dur": 5.4, "fov": [28.0, 25.0], "hand": 0.3, "blur": [2.0, 0.08],
			"start": func(): if st["os"] != null: st["os"].at(w(1.7, 33.2, 480.4), 0.0); st["os"].play("Idle", 0.0); st["os"].feel({"smile": 0.3, "grief": 0.4}),
			"lines": [[1.0, HK, "I did hope you'd be tired.", 2.8]],
			"look": func(_t: float, k: float) -> Array: return _on(st["os"], Vector3(0, 0, -1), lerpf(1.5, 1.25, k), 20.0, 0.0)},
		{"dur": 6.4, "fov": [40.0, 44.0], "hand": 0.4,      # like a coat somebody else has left
			"start": func():
				st["pc"] = []
				for i in 7:
					var n := _node(w(0, 34.7, 487))
					var one := Node3D.new()
					n.add_child(one)
					Crown.build(one, 3.2)
					for j in one.get_child_count():
						if j != i: one.get_child(j).queue_free()
					st["pc"].append(n)
				if st["os"] != null: st["os"].bow(0.3),
			"tick": func(t: float, _k: float, _d: float):
				var o: Vector3 = st["os"].global_position if st["os"] != null else m
				for i in 7:
					var a := TAU * i / 7.0 + t * 1.4
					var u := smoothstep(0.3 + 0.3 * i, 2.4 + 0.3 * i, t)
					(st["pc"][i] as Node3D).global_position = w(0, 34.7, 487).lerp(o + Vector3(cos(a) * (1.6 - 1.2 * smoothstep(3.6, 5.4, t)), 1.0 + 0.16 * i, sin(a) * (1.6 - 1.2 * smoothstep(3.6, 5.4, t))), u)
					(st["pc"][i] as Node3D).rotation = Vector3(t + i, t * 1.3, i),
			"cues": [[0.3, func(): c.sound("spirit", m, 2.0, 0.6)], [2.2, func(): c.sound("hit_metal", m, -2.0, 0.6)], [3.6, func(): c.sound("hit_metal", m, 0.0, 0.5)],
				[5.5, func(): c.sound("slam", m, 4.0, 0.6); g.combat.fx.flash(w(1.7, 35.0, 480.0), Color("#ffce80"), 12.0, 26.0); g.cam_shake = 0.4]],
			"from": [w(-2.2, 33.9, 473.6), w(1.4, 34.8, 481)], "to": [w(-2.8, 33.6, 471.6), w(1.2, 35.2, 481)]},
		{"dur": 5.6, "fov": [44.0, 38.0], "hand": 0.4,
			"start": func():
				for n in st["pc"]: n.visible = false
				if st["os"] != null: st["os"].visible = false
				st["king"] = _who("hollow_king", w(0.6, 33.2, 480.0), 0.0, "Idle")
				if st["king"] != null: st["king"].walk(m, 4.2)
				_lamp(w(0.4, 38, 474), Color("#ffc070"), 3.0, 16.0),
			"cues": [[0.9, func(): c.sound("giant_step", m, 0.0, 0.8)], [2.0, func(): c.sound("giant_step", m, 0.0, 0.75)], [3.1, func(): c.sound("giant_step", m, 0.0, 0.8)], [4.2, func(): c.sound("giant_step", m, 1.0, 0.7)]],
			"from": [w(-1.9, 32.8, 460.5), w(0.2, 35.4, 478)], "to": [w(-1.5, 32.7, 461.4), w(0, 34.9, 469)]},
		{"dur": 3.0, "fov": 27.0, "hand": 0.7, "blur": [1.8, 0.09],
			"start": func(): c.kael("Idle_Loop", true, 0.8, 0.0, "cut"),
			"tick": func(_t: float, k: float, _d: float): c.face({"stern": 0.4 + 0.3 * k}),
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.4, 1.2, k), 24.0, -0.10)},
		{"dur": 2.6, "fade": [0.0, 0.4], "fov": [34.0, 30.0], "hand": 0.4,
			"cues": [[0.2, func(): if st["king"] != null: st["king"].play("Block", 0.3, 0.9, false); c.sound("sword_draw", m, 3.0, 0.5)]],
			"look": func(_t: float, k: float) -> Array: return _on(st["king"], Vector3(0, 0, -1), lerpf(3.4, 2.8, k), 14.0, -0.5)},
	]

# ------------------------------------------------------------------------------------ the empty seat
func _empty() -> Array:
	var h = g.far.location("Throne")
	h.refresh()
	h.crown.visible = true
	var seat := w(0, 33.9, 487)
	var k0 := w(0.5, 33.92, 484.4)
	var d := Vector3(0, 0, 1)
	var st := {}
	c.after.append(func(): thin(0.72))
	c.after.append(func(): g._place_player(w(0, 32.24, 474.0) + UP * 0.95, PI))
	return [
		{"dur": 7.0, "fade": [1.4, 0.0], "fov": [30.0, 26.0], "hand": 0.2, "blur": [2.2, 0.06],      # whole, but for the last join
			"start": func():
				c.put_kael(k0 - d * 3.4 - UP * 1.2, PI)
				c.kael("Idle_Loop", true, 0.7, 0.0, "cut"),
			"cues": [[0.4, func(): c.sound("silence", seat, 2.0, 0.6)]],
			"from": [seat + Vector3(1.0, 1.35, -1.6), seat + UP * 0.72], "to": [seat + Vector3(0.75, 1.2, -1.3), seat + UP * 0.74]},
		{"dur": 5.0, "fov": [44.0, 40.0], "hand": 0.3,
			"start": func(): c.kael("Walk_Loop", true, 0.7, 0.0, "cut"),
			"tick": func(t: float, _k: float, dt: float): c.step_kael((k0 - d * 3.4 - UP * 1.2).lerp(k0, clampf(t / 4.4, 0.0, 1.0)), dt),
			"from": [w(-3.6, 35.6, 489), w(0.4, 34.6, 483)], "to": [w(-3.0, 35.4, 488.4), w(0.5, 34.9, 484.4)]},
		{"dur": 7.4, "fov": [30.0, 24.0], "hand": 0.4, "blur": [1.4, 0.08],      # he can see the floor through it
			"start": func(): c.kael("Interact", false, 0.10, 0.28, "cut"),
			"tick": func(t: float, _k: float, _d: float): thin(lerpf(1.0, 0.24, smoothstep(0.8, 4.0, t))),
			"cues": [[1.0, func(): c.sound("spirit", k0, -6.0, 0.5)]],
			"look": func(_t: float, k: float) -> Array: return [bone("hand_l").origin + Vector3(0.40, 0.42, -0.42).lerp(Vector3(0.30, 0.34, -0.34), k), bone("hand_l").origin]},
		{"dur": 9.6, "fov": [28.0, 24.0], "hand": 0.4, "blur": [1.8, 0.08],
			"start": func(): c.kael("Idle_Loop", true, 0.7, 0.0, "cut"),
			"tick": func(t: float, _k: float, _d: float):
				thin(0.6)
				c.face({"grief": 0.45, "blink": _blink(t, 3.0) + _blink(t, 7.4)}),
			"lines": [[0.8, V, "You were held together by her, and by me.", 3.0], [4.4, V, "I'm going now.", 1.8], [6.8, V, "Sit, and you'll stay.", 2.2]],
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.35, 1.1, k), 24.0, -0.02)},
		{"dur": 6.0, "fade": [0.0, 1.0], "fov": [46.0, 52.0], "hand": 0.2,
			"tick": func(_t: float, _k: float, _d: float): thin(0.65),
			"lines": [[0.6, V, "I'd want you to. For what that's worth.", 3.2]],
			"from": [w(1.9, 35.6, 478.6), w(0, 35.0, 487)], "to": [w(2.3, 35.8, 476.4), w(0, 35.2, 487)]},
	]
