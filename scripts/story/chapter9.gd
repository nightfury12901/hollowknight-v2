extends "res://scripts/story/late_chapter.gd"
## Chapter 9: the endings (docs/story/CHAPTER_9_THE_ENDINGS.md, docs/ENDING_FLOW.md). The choice is made with the body: he sits down, or he
## brings the sword down on the Crown, or he cuts what the Crown is tied to. Dying, however often, changes nothing here.
## Whatever was chosen is kept ("ending.<id>"), and after the credits the save stands before the chair again.

const SCENES := ["end_guardian", "end_broken", "end_stair_empty", "end_hollow", "end_daylight", "end_last"]
const HOME := Vector3(-7.0, 0.0, -14.0)
const LANDS := {"end_stair_empty": HOME, "end_daylight": HOME, "end_last": HOME}
const SEAT := Vector3(0, 33.9, 487)
const FEW := 6

var _lines: Node3D
var ending := ""

func ready_() -> bool: return here() and has("boss.hollow_king.defeated") and has("cine.empty_seat.seen") and ending == ""

func flag(id: String) -> void:
	if id == "boss.hollow_king.defeated":
		s.after(1.2, func(): s.scene("empty_seat", func(): g.save_now("")))

func tick(p: Vector3) -> void:
	if not here():
		if _lines != null:
			_lines.queue_free()
			_lines = null
			thin(1.0)
		return
	if has("boss.hollow_king.defeated") and not has("cine.empty_seat.seen") and ending == "" and not c.active and g.current_encounter == "" and g.can_travel() and p.z - Z > 434.0:
		s.scene("empty_seat", func(): g.save_now(""))
	if ready_() and _lines == null and p.z - Z > 432.0:
		_lines = Lines.new()
		_lines.ch = self
		g.world_root.add_child(_lines)
		_lines.global_position = w(SEAT.x, SEAT.y + 0.75, SEAT.z)
		thin(0.72)
		g.far.interact(_lines, Vector3(0, 33.95 - SEAT.y - 0.75, 485.1 - SEAT.z), "Sit down", "the chair", func(_gm): choose("new_guardian"), {"id": "end:sit", "radius": 2.0, "color": Color("#cfd4e0"), "condition": func(): return ready_()})

func frame(_d: float) -> void:      # the sword comes down
	if ending != "" or _lines == null or not ready_() or c.active: return
	var a: String = g.combat.atk
	if a == "" or a in ["undertow", "ember", "grasp", "burst"] or g.combat.atk_t < 0.22: return
	var to: Vector3 = (w(SEAT.x, SEAT.y, SEAT.z) - s.kael()) * Vector3(1, 0, 1)
	if to.length() < 4.4 and s.ahead().dot(to.normalized()) > 0.5 and s.kael().y > w(0, 33.0, 0).y: choose("broken_crown")

## The lines that tie it to the world. They are there to be seen by anyone who has his hand on Sever.
class Lines extends Node3D:
	var ch
	var t: Array = []
	var k := 0.0
	func _ready() -> void:
		add_to_group("sever_things")
		set_meta("reach", 32.0)
	func can() -> bool: return ch.ready_()
	func cut() -> void: ch.choose("hollow_crown")
	func _process(delta: float) -> void:
		var g = ch.g
		k = move_toward(k, 1.0 if g.combat.guard and g.combat.powers.has("sever") and can() and not ch.c.active else 0.0, delta * 2.0)
		if k > 0.0 and t.is_empty():
			t = ch.threads(global_position, 34, 30.0, 4)
			for x in t: x.reparent(self)
		for i in t.size():
			t[i].visible = k > 0.0
			(t[i].material_override as StandardMaterial3D).albedo_color.a = k * (0.5 + 0.4 * sin(Time.get_ticks_msec() * 0.0021 + i))

## What it came to, whatever he meant: with too few to hold him, the third runs out into the second.
func came_to() -> String: return "broken_crown" if ending == "hollow_crown" and not Helped.enough() else ending

func choose(id: String) -> void:
	if ending != "" or c.active: return
	ending = id
	g.combat._end_attack()
	g.combat.guard = false
	g.motion_lock = true
	g.player_iframes = 9999.0
	var chain: Array = {"new_guardian": ["end_guardian"], "broken_crown": ["end_broken", "home", "end_stair_empty"],
		"hollow_crown": ["end_hollow", "home", "end_daylight", "end_last"] if Helped.enough() else ["end_hollow", "home", "end_stair_empty"]}[id]
	_run(chain + ["credits"] + (["depths", "washing_line"] if id == "hollow_crown" and Helped.enough() else []) + ["back"], 0)

func _black(on: bool) -> void: g.fade_rect.color.a = 1.0 if on else 0.0

func _run(chain: Array, i: int) -> void:
	if i >= chain.size(): return
	var next := func(): _run(chain, i + 1)
	g.motion_lock = true
	print("ENDING ", ending, " ", chain[i])
	match String(chain[i]):
		"home":      # up the stair
			_travel(Vector3(HOME.x, 1.5, HOME.z), next)
		"depths":
			_travel(w(0, 33.2, 474), next)
		"credits":
			GameState.set_flag("ending." + came_to())
			GameState.set_flag("ending.count", int(GameState.get_flag("ending.count", 0)) + 1)
			Quests.evaluate()
			_black(true)
			var cr = preload("res://scripts/ui/credits.gd").new()
			g.add_child(cr)
			if g.score != null: g.score.only = "long_road_ahead"
			cr.done.connect(func():
				if g.score != null: g.score.only = ""
				next.call())
		"back":
			_travel(w(0, 33.2, 474), _back)
		_:
			GameState.flags.erase("cine." + chain[i] + ".seen")      # an ending may be seen again
			if not s.scene(chain[i], next, false): pass

func _travel(p: Vector3, cb: Callable) -> void:
	_black(true)
	g.get_tree().create_timer(0.1).timeout.connect(func():
		g.open_far_at(p)
		g._place_player(p, PI if p.z > 600.0 else 0.0)
		g._update_zone(4.0)
		g.get_tree().create_timer(1.2).timeout.connect(func():
			_black(false)
			cb.call()))

## The chair is still empty.
func _back() -> void:
	var was := came_to()
	var few := was != ending
	ending = ""
	g.motion_lock = false
	g.player_iframes = 1.0
	g.player.visible = true
	thin(0.72)
	var fr: ColorRect = g.fade_rect
	fr.color.a = 1.0
	fr.create_tween().tween_property(fr, "color:a", 0.0, 1.2)
	g.far.refresh_from_state()
	g.save_now("")
	g.show_toast({"new_guardian": "THE NEW GUARDIAN", "broken_crown": "THE BROKEN CROWN", "hollow_crown": "THE HOLLOW CROWN"}[was] + (". The lines held for a moment. There were not enough of them." if few else ". The chair is still empty. There is more than one way to leave it."), Color("#e8d6b4"), 9.0)

func shots(id: String) -> Array:
	match id:
		"end_guardian": return _guardian() if here() else []
		"end_broken": return _broken() if here() else []
		"end_hollow": return _hollow() if here() else []
		"end_stair_empty": return _stair_empty() if not here() else []
		"end_daylight": return _daylight() if not here() else []
		"end_last": return _last() if not here() else []
	return []

func _wear_crown(st: Dictionary, on_head: bool) -> Node3D:
	var n := _node(w(SEAT.x, SEAT.y + 0.72, SEAT.z - 0.05))
	Crown.build(n)
	st["cr"] = n
	g.far.location("Throne").crown.visible = false
	c.after.append(func(): g.far.location("Throne").refresh() if here() else null)
	return n

const KINGDOMS := [["sanctuary", 0.5, 0.45, "#cdb8ff"], ["vareth", 0.55, 0.62, "#a8d070"], ["aetherion", 0.42, 0.55, "#dfe8ff"], ["ashen", 0.5, 0.62, "#ff9a50"], ["drowned", 0.5, 0.6, "#7fe0d8"], ["frost", 0.5, 0.55, "#a8d8ff"]]

# ------------------------------------------------------------------------------------ 1. The New Guardian
func _guardian() -> Array:
	var seat := w(SEAT.x, SEAT.y, SEAT.z)
	var k0 := w(0.0, 33.92, 484.6)
	var st := {}
	var boots: Array = []
	_return_to(w(0, 33.2, 474), PI)
	if has("island.boots"):      # he knows what is going to stand up out of it
		boots = [{"dur": 6.0, "fov": [32.0, 28.0], "hand": 0.3, "blur": [2.0, 0.07],
			"start": func():
				c.kael("Fixing_Kneeling", false, 0.0, 0.12, "cut")
				st["b"] = _node(w(1.15, 33.92, 486.3))
				st["b"].add_child(preload("res://assets/props/old_boots.glb").instantiate())
				st["b"].rotation.y = 0.5,
			"lines": [[2.0, K, "He was right. They're good boots.", 2.4]],
			"from": [w(2.4, 34.7, 484.4), w(0.9, 34.2, 486.0)], "to": [w(2.2, 34.5, 484.8), w(1.05, 34.05, 486.2)]}]
	var out: Array = [
		{"dur": 5.6, "fade": [0.6, 0.0], "fov": [40.0, 36.0], "hand": 0.3,
			"start": func():
				c.put_kael(k0, PI)
				c.kael("Idle_Loop", true, 0.7, 0.0, "cut")
				thin(0.6)
				_wear_crown(st, false),
			"cues": [[2.4, func(): c.kael("Interact", false, 0.7)], [3.4, func(): c.sound("hit_metal", seat, -8.0, 1.6)]],
			"from": [w(-2.4, 35.6, 481.6), w(0, 35.0, 486.4)], "to": [w(-2.0, 35.5, 482.2), w(0, 35.0, 486.4)]}]
	out.append_array(boots)
	out.append_array([
		{"dur": 8.0, "fov": [48.0, 34.0], "hand": 0.15,      # it fits him. That is the frightening part
			"start": func():
				g.player.visible = false
				st["k"] = _who("kael", seat + Vector3(0, 0.15, -0.36), 0.0, "Sit")
				if st["k"] != null: st["k"].hold("Sit", 0.5); AsAera._red(st["k"])
				st["l"] = _lamp(seat + Vector3(0, 3.0, -1.6), Color("#ffd890"), 0.0, 9.0),
			"tick": func(t: float, _k: float, _d: float):
				var hd: Vector3 = st["k"].bone_at("head") if st["k"] != null else seat
				(st["cr"] as Node3D).global_position = (seat + UP * 2.6).lerp(hd + UP * 0.115 + Vector3(0, 0, 0.02), smoothstep(1.0, 4.2, t))
				(st["cr"] as Node3D).scale = Vector3.ONE * lerpf(1.0, 0.86, smoothstep(1.0, 4.2, t))
				(st["l"] as OmniLight3D).light_energy = 5.0 * smoothstep(4.0, 5.6, t),
			"cues": [[4.3, func(): c.sound("slam", seat, 2.0, 0.6); c.sound("spirit", seat, 2.0, 0.5); g.cam_shake = 0.3]],
			"from": [w(0, 34.6, 470.0), w(0, 35.0, 487)], "to": [w(0, 34.9, 481.2), w(0, 35.2, 487)]}])
	for e in KINGDOMS:      # it works. It really does work
		out.append(film(e[0], 3.4, {"tint": Color(1.06, 1.0, 0.86), "light": [e[1], e[2], Color("#ffd890")]}))
	out.append_array([
		{"dur": 6.6, "fade": [0.6, 0.0], "fov": [40.0, 32.0], "hand": 0.4, "blur": [2.4, 0.06],      # every line in it, at once
			"start": func():
				g.player.visible = false
				c.put_kael(w(0, 30, 12), 0.0)
				g._update_zone(4.0)
				st["she"] = _who("aera", s.floor_(w(0.6, 47, 11.0)), PI, "Read")
				st["l2"] = _lamp(w(0.2, 48.6, 12.6), Color("#ffd8a0"), 1.6, 6.0)
				_her(st["she"], "Read", {"grief": 0.3}),
			"cues": [[2.0, func(): c.sound("spirit", w(0, 47, 11), 0.0, 1.6)], [2.4, func(): _her(st["she"], "", {"wide": 0.8, "smile": 0.3}, 0.4, true, 3.0)], [4.0, func(): _her(st["she"], "ALaugh", {"smile": 1.0}, 0.8, true, 2.0)]],
			"lines": [[4.2, A, "The song. The dog. His *laugh.*", 2.4]],
			"look": func(_t: float, k: float) -> Array: return _on(st["she"], Vector3(0, 0, 1), lerpf(2.2, 1.45, k), 24.0, -0.02)},
		{"dur": 3.6, "fov": 48.0, "hand": 1.0,      # down, laughing
			"start": func(): if st["she"] != null: st["she"].play("ARun", 0.2); st["from"] = st["she"].global_position,
			"tick": func(t: float, _k: float, _dt: float):
				if st["she"] != null: st["she"].global_position = s.floor_((st["from"] as Vector3) + Vector3(0, 1.0, t * 3.6), 1.5, 9.0),
			"look": func(_t: float, _k: float) -> Array:
				var p: Vector3 = st["she"].global_position if st["she"] != null else w(0, 47, 14)
				return [p + Vector3(1.5, 1.3, 3.8), p + UP * 1.1]},
		{"dur": 5.0, "fov": [44.0, 38.0], "hand": 0.4,
			"start": func():
				c.put_kael(w(0, 28, 470), 0.0)
				g.player.visible = false
				g._update_zone(4.0)
				if st["she"] != null:
					st["she"].at(w(0, 32.24, 455), PI)
					st["she"].walk(w(0, 32.24, 470), 3.4, "ARun"),
			"cues": [[3.5, func(): _her(st["she"], "Idle", {"smile": 0.4, "wide": 0.3})]],
			"lines": [[3.6, A, "Kael?", 1.3]],
			"from": [w(3.0, 34.0, 474.4), w(0, 33.4, 462)], "to": [w(2.0, 34.0, 474.0), w(0, 33.5, 469)]},
		{"dur": 7.0, "fov": [30.0, 20.0], "hand": 0.15, "blur": [3.4, 0.05],      # very kindly
			"start": func():
				if st["k"] != null:
					st["k"].feel({"smile": 0.55})
					st["k"].voice(V)
					st["k"].bow(-0.22)
					for n in st["k"].find_children("*", "MeshInstance3D", true, false):      # his eyes are dark all the way across
						for i in (n as MeshInstance3D).mesh.get_surface_count():
							var m: Material = n.get_surface_override_material(i)
							if m == null: m = n.mesh.surface_get_material(i)
							if m is BaseMaterial3D and m.resource_name.contains("eyes"):
								m = m.duplicate()
								m.albedo_texture = null
								m.albedo_color = Color("#020103")
								m.emission_enabled = false
								m.roughness = 0.08
								n.set_surface_override_material(i, m)
					st["cr"].reparent(st["k"]),
			"lines": [[2.6, V, "You must be freezing.", 2.8]],
			"look": func(_t: float, k: float) -> Array: return _on(st["k"], Vector3(0, 0, -1), lerpf(2.1, 1.0, k), 5.0, 0.0)},
		{"dur": 2.6, "dark": 1.0, "hand": 0.0, "cues": [[0.1, func(): c.sound("wind", s.kael(), 4.0, 0.8)], [1.2, func(): c.sound("oath_breath", s.kael(), 2.0, 1.3)]],
			"from": [w(0, 34, 470), w(0, 34, 480)]},
		{"dur": 6.0, "fade": [1.8, 1.4], "fov": 25.0, "hand": 0.4, "blur": [1.4, 0.08],      # a gloved hand in the snow. It is a woman's hand
			"start": func():
				c.put_kael(w(34, 34, 44), 0.0)
				g.player.visible = false
				g._update_zone(4.0)
				var sn: Vector3 = s.floor_(w(34, 41, 47.4))
				st["w"] = _who("aera", sn + UP * 0.09, 0.4, "Idle")
				if st["w"] != null:
					st["w"].hold("LayToIdle", 0.02)
					for n in st["w"].find_children("*", "MeshInstance3D", true, false):      # gloves
						for i in (n as MeshInstance3D).mesh.get_surface_count():
							var m0: Material = n.mesh.surface_get_material(i)
							if m0 != null and m0.resource_name.contains("skin"):
								var gl := StandardMaterial3D.new()
								gl.albedo_color = Color("#2a1a12")
								gl.roughness = 0.6
								if m0 is BaseMaterial3D: gl.normal_enabled = m0.normal_enabled; gl.normal_texture = m0.normal_texture
								n.set_surface_override_material(i, gl)
				_lamp(sn + Vector3(1.0, 1.6, 1.0), Color("#c8d8f8"), 1.6, 5.0),
			"cues": [[0.3, func(): c.sound("wind", w(34, 41, 44), 4.0, 0.8)], [2.6, func(): c.sound("oath_breath", w(34, 41, 44), 0.0, 1.35)], [3.2, func(): if st["w"] != null: st["w"].play("LayToIdle", 0.0, 0.10, false, 0.02)]],
			"look": func(_t: float, k: float) -> Array:
				var h: Vector3 = st["w"].bone_at("hand_r") if st["w"] != null else w(34, 41, 47)
				return [h + Vector3(0.5, lerpf(0.36, 0.31, k), 0.5), h]},
	])
	return out

# ------------------------------------------------------------------------------------ 2. The Broken Crown
func _broken() -> Array:
	var seat := w(SEAT.x, SEAT.y, SEAT.z)
	var k0 := w(0.15, 33.92, 484.4)
	var st := {}
	_return_to(w(0, 33.2, 474), PI)
	return [
		{"dur": 3.0, "fov": [36.0, 33.0], "hand": 0.5,
			"start": func():
				c.put_kael(k0, PI)
				c.kael("Sword_Regular_A" if g.kael_model.has_move("Sword_Regular_A") else "Sword_Attack", false, 0.55, 0.0, "cut")
				thin(0.7)
				_wear_crown(st, false),
			"cues": [[1.15, func():
				c.sound("hit_metal_heavy", seat, 6.0, 0.6)
				c.sound("slam", seat, 4.0, 0.7)
				g.cam_shake = 0.6
				g.combat.fx.flash(seat + UP * 0.8, Color("#fff0d0"), 16.0, 30.0)
				for i in 4: g.combat.fx.burst("plate" if i % 2 else "ember", seat + UP * 0.8, UP + Vector3(sin(i * 2.0), 0, cos(i * 2.0)), 3.0)
				(st["cr"] as Node3D).visible = false]],
			"from": [w(-3.7, 35.3, 484.2), w(0.1, 34.95, 485.7)], "to": [w(-3.3, 35.2, 484.3), w(0.1, 34.95, 485.8)]},
		{"dur": 6.6, "fov": [40.0, 46.0], "hand": 0.2,      # like seven candles
			"start": func():
				c.kael("Idle_Loop", true, 0.7, 0.0, "cut")
				st["c"] = []
				for i in 7:
					var a := PI * (i + 0.5) / 7.0
					var p := seat + Vector3(cos(a) * 2.6, 1.0 + sin(a) * 2.2, -0.4)
					var n := _node(p)
					var m := SphereMesh.new()
					m.radius = 0.07
					m.height = 0.14
					var col := Color(["#8a7cff", "#8fd07a", "#cfe0ff", "#ff8a48", "#58d0c4", "#a8d8ff", "#ff5040"][i])
					thing(n, m, Transform3D.IDENTITY, col, 0.3, 0.0, 4.0)
					var l := _lamp(p, col, 1.6, 4.0)
					st["c"].append([n, l]),
			"tick": func(t: float, _k: float, _d: float):
				for i in 7:
					var on := t < 1.2 + 0.55 * i
					if not on and st["c"][i][0].visible: c.sound("silence", st["c"][i][0].global_position, -6.0, 1.3 + 0.1 * i)
					st["c"][i][0].visible = on
					st["c"][i][1].light_energy = 1.6 if on else 0.0,
			"from": [w(0.8, 34.7, 478.6), w(0, 35.4, 487)], "to": [w(1.2, 34.9, 476.6), w(0, 35.3, 487)]},
		{"dur": 5.6, "fov": 38.0, "hand": 0.4,      # quickly, then slowly
			"start": func():
				c.put_kael(w(0, 47, 24), 0.0)
				g._update_zone(4.0)
				st["a"] = s.floor_(w(0, 47.0, 26.0), 3.0)
				st["b"] = s.floor_(w(0, 47.4, 10.0), 3.0)
				c.put_kael(st["a"], 0.0)
				c.kael("Walk_Loop", true, 1.15, 0.0, "cut")
				st["lp"] = _lamp(st["a"], Color("#ffc890"), 2.2, 7.0)
				thin(0.5),
			"tick": func(t: float, _k: float, dt: float):
				(st["lp"] as Node3D).global_position = s.kael() + Vector3(1.4, 2.3, -1.6)
				thin(lerpf(0.5, 0.28, t / 5.6))
				c.step_kael(s.floor_((st["a"] as Vector3).lerp(st["b"], t / 11.0) + UP * 0.6, 1.5), dt),
			"look": func(_t: float, k: float) -> Array: return [s.kael() + Vector3(1.3, lerpf(1.0, 1.4, k), -3.6), s.kael() + UP * 1.1]},
		{"dur": 6.4, "fade": [0.0, 1.6], "fov": [34.0, 30.0], "hand": 0.3, "blur": [2.6, 0.06],      # his feet, and then no feet
			"start": func():
				c.kael("Walk_Loop", true, 0.62)
				c.after.append(func():
					if is_instance_valid(g.sword_grip): g.sword_grip.visible = true
					if is_instance_valid(g.kael_model.scab): g.kael_model.scab.visible = true),
			"tick": func(t: float, _k: float, dt: float):
				(st["lp"] as Node3D).global_position = s.kael() + Vector3(1.2, 1.6, 1.4)
				if is_instance_valid(g.sword_grip): g.sword_grip.visible = false
				if is_instance_valid(g.kael_model.scab): g.kael_model.scab.visible = t < 2.2
				thin(lerpf(0.28, 0.0, smoothstep(0.6, 5.0, t)))
				c.step_kael(s.floor_((st["a"] as Vector3).lerp(st["b"], 0.51 + t / 19.0) + UP * 0.6, 1.5), dt),
			"cues": [[5.0, func(): g.player.visible = false], [5.1, func(): c.sound("wind", s.kael(), 0.0, 1.2)]],
			"look": func(_t: float, _k: float) -> Array: return [s.kael() + Vector3(0.9, 0.35, 2.2), s.kael() + Vector3(0, 0.35, 0)]},
	]

func _cape(n: Node3D) -> MeshInstance3D:      # what is left of him
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := func(i: int, j: int) -> Vector3:
		var u := j / 14.0 - 0.5
		var v := i / 16.0
		return Vector3(u * lerpf(0.5, 0.9, v), -1.15 * v + (0.10 * absf(sin(j * 2.3)) if i == 16 else 0.0), 0.07 * sin(u * 17.0 + v * 5.0) + 0.14 * sin(v * 4.0))
	for i in 16:
		for j in 14:
			for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]:
				st.set_smooth_group(0)
				st.add_vertex(at.call(i + q[0], j + q[1]))
	st.index()
	st.generate_normals()
	var mi := thing(n, st.commit(), Transform3D.IDENTITY, Color("#6e1216"), 0.92)
	(mi.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	return mi

const CLOTH := """shader_type spatial;
render_mode cull_disabled;
uniform sampler2D weave : source_color, repeat_enable, filter_linear_mipmap;
void vertex() {      // held by the wind along one edge, and never flat
	float v = UV.y, t = TIME * 3.1;
	VERTEX.z += v * (0.30 * sin(v * 5.0 - t) + 0.10 * sin(UV.x * 9.0 + v * 7.0 - t * 1.7));
	VERTEX.x += v * 0.16 * sin(v * 6.0 - t * 1.2);
	VERTEX.y += v * v * 0.55 + 0.10 * v * sin(UV.x * 6.0 + t);
	float gather = mix(0.42, 1.0, smoothstep(0.0, 0.55, v));      // bunched where the clasp held it
	VERTEX.x *= gather;
	VERTEX.z += (0.055 - 0.03 * v) * sin(UV.x * 31.0 + sin(v * 3.0) * 1.4);
	vec3 a = vec3(1.0, 0.0, v * 0.9 * cos(UV.x * 9.0 + v * 7.0 - t * 1.7));
	vec3 b = vec3(0.0, -1.0, 0.30 * sin(v * 5.0 - t) + v * 1.5 * cos(v * 5.0 - t));
	NORMAL = normalize(cross(b, a));
}
void fragment() {
	ALBEDO = vec3(0.17, 0.012, 0.016) * (0.8 + 0.4 * fract(sin(dot(floor(UV * vec2(190.0, 260.0)), vec2(12.9, 78.2))) * 43758.5));
	ROUGHNESS = 0.9;
	float rag = 0.80 + 0.07 * sin(UV.x * 17.0) + 0.06 * sin(UV.x * 41.0 + 1.0) + 0.03 * sin(UV.x * 97.0);
	float slit = abs(fract(UV.x * 5.0 + 0.04 * sin(UV.y * 19.0)) - 0.5) - max(0.0, UV.y - 0.52 - 0.22 * fract(sin(floor(UV.x * 5.0 + 0.04 * sin(UV.y * 19.0)) * 7.31) * 91.7)) * 0.16;
	if (UV.y > rag || slit < 0.0) discard;      // torn
	if (min(UV.x, 1.0 - UV.x) < 0.02 + 0.012 * sin(UV.y * 47.0)) discard;
	if (!FRONT_FACING) NORMAL = -NORMAL;
}"""

## The cape on the wind.
func _flying(n: Node3D) -> MeshInstance3D:
	var q := PlaneMesh.new()
	q.orientation = PlaneMesh.FACE_Z
	q.size = Vector2(0.85, 1.2)
	q.subdivide_width = 24
	q.subdivide_depth = 32
	var sh := Shader.new()
	sh.code = CLOTH
	var m := ShaderMaterial.new()
	m.shader = sh
	var mi := thing(n, q, Transform3D(Basis.IDENTITY, Vector3(0, -0.5, 0)), Color.WHITE)
	mi.material_override = m
	return mi

## And laid over her two hands: the fold is along x, and it hangs down on both sides of it.
func _folded(n: Node3D) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var at := func(i: int, j: int) -> Vector3:
		var u := j / 40.0 - 0.5
		var v := i / 24.0 * 2.0 - 1.0      # -1 behind, 0 over the hands, 1 in front
		var down := maxf(0.0, absf(v) - 0.16) * (0.40 if v > 0.0 else 0.26)
		var ripple := (0.014 * sin(u * 34.0) + 0.009 * sin(u * 71.0 + 1.0)) * absf(v)
		return Vector3(u * (0.36 - 0.05 * absf(v)) + 0.02 * sin(v * 6.0), -down - 0.035 * cos(u * TAU) * (1.0 - absf(v)) - 0.02 * absf(sin(u * 11.0)) * absf(v), signf(v) * (0.05 * minf(1.0, absf(v) * 5.0)) + ripple)
	st.set_smooth_group(0)
	for i in 24:
		for j in 40:
			for q in [[0, 0], [1, 0], [1, 1], [0, 0], [1, 1], [0, 1]]: st.add_vertex(at.call(i + q[0], j + q[1]))
	st.index()
	st.generate_normals()
	var mi := thing(n, st.commit(), Transform3D.IDENTITY, Color("#5c0e12"), 0.92)
	(mi.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	return mi

## At the top of it, in the Sanctum: nobody comes up.
func _stair_empty() -> Array:
	var o := Vector3(0, -23.95, 0)
	var her := o + Vector3(0, 0, -1.6)
	var st := {}
	_return_to(HOME + UP * 1.5, 0.0)
	return [
		{"dur": 6.4, "fade": [1.4, 0.0], "fov": [34.0, 30.0], "hand": 0.3, "blur": [2.6, 0.06],      # she has heard steps
			"start": func():
				c.put_kael(o + Vector3(0, -6, 0), 0.0)
				g.player.visible = false
				g._update_zone(4.0)
				st["she"] = _who("aera", her, PI, "Idle")
				st["sefa"] = _who("sefa", her + Vector3(-1.7, 0, -0.3), toward(her + Vector3(-1.7, 0, -0.3), o + Vector3(0, 0, 1)), "Idle")
				_her(st["she"], "", {"wide": 0.3, "smile": 0.15})
				_lamp(o + Vector3(1.4, 2.6, 1.4), Color("#ffd8a8"), 1.8, 8.0),
			"cues": [[0.6, func(): c.sound("step_stone", o, 0.0, 1.0)], [1.4, func(): c.sound("step_stone", o, -4.0, 1.0)], [2.5, func(): c.sound("step_stone", o, -9.0, 1.0)], [4.0, func(): c.sound("wind", o, 0.0, 1.2)]],
			"look": func(_t: float, k: float) -> Array: return _on(st["she"], Vector3(0, 0, 1), lerpf(1.9, 1.5, k), 24.0, 0.0)},
		{"dur": 5.0, "fov": 40.0, "hand": 0.5,      # up the last few stairs on the wind
			"start": func():
				st["cape"] = _node(o + UP * -0.4)
				_flying(st["cape"])
				st["fold"] = _node(o + UP * -5.0)
				_folded(st["fold"]),
			"tick": func(t: float, _k: float, _d: float):
				var to: Vector3 = (st["she"].bone_at("hand_l") if st["she"] != null else her) + UP * 0.1
				var u := smoothstep(0.0, 3.6, t)
				(st["cape"] as Node3D).global_position = (o + Vector3(0.5, -0.4, 1.8)).lerp(to, u) + Vector3(0.4 * sin(t * 2.2), 1.1 * sin(u * PI), 0) * (1.0 - u * 0.9)
				(st["cape"] as Node3D).scale = Vector3.ONE.lerp(Vector3(0.5, 0.42, 0.8), smoothstep(0.75, 1.0, u))
				(st["cape"] as Node3D).rotation = Vector3(1.2 * (1.0 - u) * sin(t * 1.7), 0.5 * sin(t * 1.3), 0.7 * (1.0 - u) * cos(t * 2.0)),
			"cues": [[2.4, func(): if st["she"] != null: st["she"].play("AReach", 0.4, 1.0, false)]],
			"from": [o + Vector3(2.6, 1.7, 3.2), o + Vector3(0.1, 0.9, 0)], "to": [o + Vector3(2.0, 1.6, 2.4), her + UP * 1.2]},
		{"dur": 7.6, "fov": [28.0, 25.0], "hand": 0.4, "blur": [1.9, 0.08],      # she doesn't know what it is
			"start": func():
				_her(st["she"], "Read", {"grief": 0.3}, 1.0, true, 2.0)
				if st["she"] != null: st["she"].bow(0.4)
				(st["cape"] as Node3D).visible = false,
			"tick": func(_t: float, _k: float, _d: float):
				if st["she"] != null:
					_over_hands(st),
			"cues": [[4.0, func(): if st["she"] != null: st["she"].bow(0.0)]],
			"lines": [[4.6, "SEFA", "Who was he?", 1.8]],
			"look": func(_t: float, k: float) -> Array: return _on(st["she"], Vector3(0, 0, 1), lerpf(2.1, 1.6, k), 22.0, lerpf(-0.34, -0.12, k))},
		{"dur": 9.0, "fade": [0.0, 1.6], "fov": [27.0, 23.0], "hand": 0.4, "blur": [1.8, 0.09],
			"start": func(): _her(st["she"], "", {"grief": 0.8}, 1.0),
			"tick": func(_t: float, _k: float, _d: float):
				if st["she"] != null: _over_hands(st),
			"lines": [[1.0, A, "I don't...", 1.6], [4.4, A, "Somebody who said he'd come home.", 3.2]],
			"look": func(_t: float, k: float) -> Array: return _on(st["she"], Vector3(0, 0, 1), lerpf(1.35, 1.1, k), -22.0, -0.02)},
		{"dur": 8.0, "fade": [1.6, 2.4], "fov": [40.0, 34.0], "hand": 0.2,      # spring. The seventh stand is empty
			"start": func():
				g._update_zone(4.0)
				c.put_kael(Vector3(0, 1, 2) + UP * -6.0, 0.0)
				_spring(st),
			"look": func(_t: float, k: float) -> Array:
				var q: Vector3 = st["stand"]
				return [q + Vector3(1.9, 1.5, -3.2).lerp(Vector3(1.2, 1.1, -2.2), k), q + UP * 0.7]},
	]

func _over_hands(st: Dictionary) -> void:
	var a: Vector3 = st["she"].bone_at("hand_l")
	var b: Vector3 = st["she"].bone_at("hand_r")
	(st["fold"] as Node3D).global_transform = Transform3D(Basis(UP, atan2(-(a.z - b.z), a.x - b.x)), a.lerp(b, 0.5) + UP * 0.07)

## A stand with no sword in it, and flowers.
func _spring(st: Dictionary, sword := false) -> void:
	var q: Vector3 = s.floor_(Vector3(3.4, 1.0, 1.6), 3.0)
	st["stand"] = q
	var n := _node(q)
	var kt = g.kit
	var art = load("res://scripts/world/sanctuary/courtyard_art.gd")
	var pl: Node3D = art.piece(n, "hc_plinth", Vector3.ZERO, 0.0, 1.0)
	var bb := AABB()
	for m in ([pl] if pl is MeshInstance3D else []) + pl.find_children("*", "MeshInstance3D", true, false): bb = bb.merge(m.get_aabb())
	pl.scale = Vector3.ONE * (0.82 / maxf(0.1, bb.end.y))
	if sword:
		var v := (load("res://assets/weapons/varynth_v5/varynth.glb") as PackedScene).instantiate() as Node3D
		n.add_child(v)
		v.transform = Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), Vector3(0, 1.52, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var stem := CylinderMesh.new()
	stem.top_radius = 0.004
	stem.bottom_radius = 0.005
	stem.height = 0.26
	var head := SphereMesh.new()
	head.radius = 0.026
	head.height = 0.03
	head.radial_segments = 8
	head.rings = 4
	for i in 26:
		var p := Vector3(rng.randf_range(-0.13, 0.13), 0.94, rng.randf_range(-0.1, 0.1))
		var tilt := Basis.from_euler(Vector3(rng.randf_range(-0.5, 0.5), 0, rng.randf_range(-0.5, 0.5)))
		thing(n, stem, Transform3D(tilt, p), Color("#4c6a34"))
		thing(n, head, Transform3D(tilt, p + tilt * Vector3(0, 0.14, 0)), Color(["#e8e2d0", "#c8506a", "#e0b448", "#8a90d8"][i % 4]), 0.7)
	_lamp(q + Vector3(0.8, 2.4, -1.4), Color("#ffeccc"), 0.8, 5.0)

# ------------------------------------------------------------------------------------ 3. The Hollow Crown
func _hollow() -> Array:
	var seat := w(SEAT.x, SEAT.y, SEAT.z)
	var top := seat + UP * 0.78
	var k0 := w(0.3, 33.92, 483.6)
	var step := w(1.3, 32.55, 479.0)
	var st := {}
	var enough := Helped.enough()
	var them := Helped.names()
	_return_to(w(0, 33.2, 474), PI)
	var out := [
		{"dur": 6.6, "fade": [0.5, 0.0], "fov": [58.0, 50.0], "hand": 0.3, "ink": {"drain": 0.45, "corner": 0.6, "keep": 0.8},      # all running to the Crown
			"start": func():
				c.put_kael(k0, PI)
				c.kael("Sword_Idle", true, 0.7, 0.0, "cut")
				thin(0.68)
				_wear_crown(st, false)
				st["t"] = threads(top, 35, 30.0, 4)
				for m in st["t"]: c.actors.append(m),
			"tick": func(t: float, _k: float, _d: float):
				for i in st["t"].size(): (st["t"][i].material_override as StandardMaterial3D).albedo_color.a = smoothstep(0.0, 1.4, t) * (0.6 + 0.4 * sin(t * 2.0 + i)),
			"cues": [[0.2, func(): c.sound("silence", top, 3.0, 0.8)]],
			"from": [w(-5.2, 35.8, 476.0), w(0, 36.4, 487)], "to": [w(-4.2, 35.6, 477.6), w(0, 36.0, 487)]}]
	var cut := func(n: int) -> void:      # one of the seven bundles
		c.sound("sword_draw", top, 2.0, 1.2 + 0.08 * n)
		c.sound("parry", top, 0.0, 0.9 + 0.1 * n)
		g.combat.fx.flash(top + UP * 0.2, Color(["#cdb8ff", "#8fd07a", "#cfe0ff", "#ff8a48", "#58d0c4", "#a8d8ff", "#ff5040"][n]), 6.0, 12.0)
		for i in range(n * 5, n * 5 + 5):
			var m = st["t"][i]
			if not is_instance_valid(m): continue
			var e: Array = m.get_meta("ends")
			var tw: Tween = m.create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
			tw.tween_method(func(u: float): g.combat.powers.string(m, (e[0] as Vector3).lerp(e[1], u), e[1]), 0.0, 0.98, 0.5)
			tw.tween_callback(func(): m.visible = false)
	for i in 6:
		var nth := i
		out.append({"dur": 1.7, "fov": 34.0, "hand": 0.6, "ink": {"drain": 0.45, "corner": 0.6, "keep": 0.8},
			"start": func(): c.kael(["Sword_Regular_A", "Sword_Regular_B", "Sword_Attack", "Sword_Regular_A", "Sword_Regular_B", "Sword_Regular_A"][nth] if g.kael_model.has_move("Sword_Regular_B") else "Sword_Attack", false, 0.9, 0.0, "cut"),
			"cues": [[0.55, func(): cut.call(nth)]],
			"from": [k0 + Vector3([-2.6, 2.4, -1.4, 2.8, -2.2, 1.6][i], 1.2 + 0.2 * (i % 3), [1.6, 1.0, -2.6, -1.2, 2.2, -2.8][i]), k0 + Vector3(0, 1.25, 0.8)], "to": [k0 + Vector3([-2.4, 2.2, -1.3, 2.6, -2.0, 1.4][i], 1.2 + 0.2 * (i % 3), [1.5, 0.9, -2.4, -1.1, 2.0, -2.5][i]), k0 + Vector3(0, 1.25, 0.8)]})
		out.append(film(KINGDOMS[i][0], 3.8, {"light": [KINGDOMS[i][1], KINGDOMS[i][2], Color(KINGDOMS[i][3])]}))
	out.append_array([
		{"dur": 5.4, "fov": [40.0, 36.0], "hand": 0.4, "ink": {"drain": 0.4, "corner": 0.6, "keep": 0.8},      # and the seventh goes down, to be a floor again
			"start": func(): c.kael("Sword_Attack", false, 0.8, 0.0, "cut"),
			"cues": [[0.7, func(): cut.call(6)], [1.6, func(): c.sound("slam", w(0, 20, 480), 4.0, 0.4); g.cam_shake = 0.35]],
			"from": [w(3.6, 34.6, 480.6), w(0, 35.0, 486)], "to": [w(3.0, 34.6, 480.0), w(0, 34.8, 486)]},
		{"dur": 6.0, "fov": [28.0, 24.0], "hand": 0.2, "blur": [1.8, 0.07],      # a ring of old metal
			"start": func(): c.kael("Idle_Loop", true, 0.7, 0.0, "cut"),
			"cues": [[0.8, func(): c.sound("hit_metal", top, -10.0, 1.7)]],
			"from": [seat + Vector3(-0.9, 1.3, -1.5), seat + UP * 0.72], "to": [seat + Vector3(-1.2, 1.4, -2.0), seat + UP * 0.72]},
		{"dur": 8.0, "fov": [38.0, 32.0], "hand": 0.3, "blur": [3.4, 0.05],      # he sits down on the step to wait for it
			"start": func():
				g.player.visible = false
				st["k"] = _who("kael", step + UP * -0.08, 0.0, "Sit")
				if st["k"] != null: AsAera._red(st["k"]); st["k"].hold("Sit", 0.5); st["k"].bow(0.3),
			"tick": func(t: float, _k: float, _d: float): if st["k"] != null: Kael.thin_any(st["k"], lerpf(0.65, 0.22, smoothstep(0.5, 7.5, t))),
			"cues": [[0.3, func(): c.sound("wind", step, -6.0, 0.6)]],
			"from": [step + Vector3(2.4, 1.2, -3.0), step + UP * 0.8], "to": [step + Vector3(1.8, 1.0, -2.3), step + UP * 0.8]},
	])
	# then a line that he has not cut
	var secs := 2.6 + 1.15 * them.size()
	out.append({"dur": secs, "fov": [40.0, 50.0], "hand": 0.3,
		"start": func():
			st["mine"] = []
			if st["k"] != null: st["k"].bow(0.0),
		"tick": func(t: float, _k: float, _d: float):
			var chest: Vector3 = (st["k"].bone_at("spine_03") if st["k"] != null else step + UP) + UP * 0.05
			while st["mine"].size() < them.size() and t > 1.0 + 1.15 * st["mine"].size():
				var i: int = st["mine"].size()
				var m: MeshInstance3D = g.combat.powers.thread(chest, w(sin(i * 1.7) * 4.5, 44.0 + 2.2 * sin(i * 2.9), 430), 0.0, Color("#ff9a70"), 0.006)
				c.actors.append(m)
				st["mine"].append(m)
				c.sound("spirit", step, -4.0, 1.0 + 0.06 * i)
				g.subs.now("", them[i][0], 1.1)
			for i in st["mine"].size():
				(st["mine"][i].material_override as StandardMaterial3D).albedo_color.a = (0.65 + 0.35 * sin(t * 2.4 + i)) * (1.0 if enough else 1.0 - smoothstep(secs - 1.4, secs - 0.3, t))
			if st["k"] != null: Kael.thin_any(st["k"], lerpf(0.22, 1.0 if enough else 0.42, clampf(float(st["mine"].size()) / maxf(FEW, them.size()), 0.0, 1.0))),
		"from": [step + Vector3(1.7, 1.75, 1.9), step + Vector3(-0.15, 0.75, -0.6)], "to": [step + Vector3(2.7, 2.2, 3.6), step + Vector3(-0.3, 2.4, -4.0)]})
	if enough:
		out.append({"dur": 7.0, "fade": [0.0, 2.0], "fov": [28.0, 24.0], "hand": 0.4, "blur": [1.9, 0.08],
			"start": func():
				for m in st["mine"]: m.visible = false
				if st["k"] != null:
					Kael.thin_any(st["k"], 1.0)
					st["k"].feel({"smile": 0.5, "grief": 0.6})
					st["k"].weep(0.8)
				_lamp(step + Vector3(-0.6, 1.6, -1.6), Color("#ffb890"), 1.4, 4.0),
			"lines": [[2.2, K, "Oh.", 2.2]],
			"look": func(_t: float, k: float) -> Array: return _on(st["k"], Vector3(0, 0, -1), lerpf(1.5, 1.2, k), 22.0, -0.04)})
	else:
		out.append({"dur": 6.4, "fade": [0.0, 1.8], "fov": [28.0, 26.0], "hand": 0.4, "blur": [1.9, 0.08],      # there were not enough. He is smiling, though
			"start": func(): if st["k"] != null: st["k"].feel({"smile": 0.7, "grief": 0.3}),
			"tick": func(t: float, _k: float, _d: float): if st["k"] != null: Kael.thin_any(st["k"], lerpf(0.42, 0.0, smoothstep(1.5, 5.6, t))),
			"cues": [[5.0, func(): c.sound("wind", step, 0.0, 1.2)]],
			"look": func(_t: float, k: float) -> Array: return _on(st["k"], Vector3(0, 0, -1), lerpf(1.6, 1.9, k), 22.0, -0.04)})
	return out

const Kael := preload("res://scripts/story/thin.gd")

# ------------------------------------------------------------------------------------ daylight
const WALL := Vector3(-13.0, 0.0, -21.0)

func _wall(st: Dictionary) -> void:      # what she sits on
	var q: Vector3 = s.floor_(WALL + UP * 1.0, 3.0)
	st["q"] = q
	var n := _node(q)
	var kt = g.kit
	for i in 5:
		kt.box(n, Vector3(0.94, 0.46, 0.62), Vector3(-1.9 + 0.96 * i, 0.22 + 0.01 * (i % 2), 0), kt.m("granite_pale" if i % 2 else "granite"), false, Vector3(0, 2.0 * sin(i * 3.0), 0))

func _daylight() -> Array:
	var o: Vector3 = s.floor_(Vector3(0.0, 1.0, -12.0), 3.0)
	var d := Vector3(0, 0, -1)
	var st := {}
	var them := Helped.names()
	_return_to(HOME + UP * 1.5, 0.0)
	var on_k := func(a: float, near: float, far_: float) -> Callable: return func(_t: float, k: float) -> Array: return on_face(lerpf(far_, near, k), a, -0.02)
	var q_: Vector3 = s.floor_(WALL + UP * 1.0, 3.0)
	var her_at := q_ + Vector3(0.45, 0.02, -0.05)
	var k_at := q_ + Vector3(-0.95, 0.02, -0.05)
	var out: Array = [
		{"dur": 8.0, "fade": [2.0, 0.0], "fov": [50.0, 42.0], "hand": 0.4,      # they're all there. Nobody cheers
			"start": func():
				c.put_kael(o, _yaw(d))
				g._update_zone(4.0)
				c.kael("Walk_Loop", true, 0.8, 0.0, "cut")
				_wall(st)
				st["all"] = []
				for i in them.size():
					var a := deg_to_rad(-62.0 + 124.0 * (i + 0.5) / them.size())
					var p: Vector3 = s.floor_(o + d * 3.4 + Vector3(sin(a) * 5.4, 0.8, -cos(a) * 3.6 - 0.8 * (i % 2)), 2.0)
					st["all"].append(_who(them[i][3], p, toward(p, o + d * 2.0), "Idle")),
			"tick": func(t: float, _k: float, dt: float):
				c.step_kael(o.lerp(o + d * 3.2, clampf(t / 5.0, 0.0, 1.0)), dt)
				if t > 5.0 and not st.has("st"): st["st"] = true; c.kael("Idle_Loop", true, 0.8),
			"from": [o + Vector3(1.6, 2.2, 4.6), o + d * 4.0 + UP * 1.2], "to": [o + Vector3(1.2, 1.9, 2.4), o + d * 5.0 + UP * 1.2]},
		{"dur": 4.6, "fov": 34.0, "hand": 0.8, "blur": [2.8, 0.06],      # in the arm
			"start": func(): if st["all"][0] != null: st["all"][0].walk(o + d * 4.1 + Vector3(0.35, 0, 0), 1.3); st["sf"] = st["all"][0],
			"cues": [[1.5, func(): if st["sf"] != null: st["sf"].face(s.kael()); st["sf"].play("Sword_Attack" if st["sf"].has("Sword_Attack") else "Talk", 0.15, 1.3, false)], [1.95, func(): c.sound("hit_flesh", s.kael(), -4.0, 1.4); c.face({"smile": 0.5, "blink": 1.0})], [2.4, func(): c.face({"smile": 0.7}); if st["sf"] != null: st["sf"].play("Idle", 0.4)]],
			"look": func(_t: float, k: float) -> Array: return [s.kael() + Vector3(-1.9, 1.45, -1.3).lerp(Vector3(-1.7, 1.45, -1.1), k), s.kael() + Vector3(0.1, 1.35, -0.4)]},
		{"dur": 5.4, "fov": [36.0, 30.0], "hand": 0.4,      # with the book in her lap
			"start": func():
				for n in st["all"]: if n != null: n.visible = false
				st["she"] = _who("aera", her_at, 0.0, "Sit")
				_her(st["she"], "Sit", {"smile": 0.15})
				if st["she"] != null: st["she"].bow(0.45)
				st["book"] = _book()
				c.put_kael(q_ + Vector3(-1.25, 0, -1.9), PI)
				c.kael("Idle_Loop", true, 0.8, 0.0, "cut"),
			"tick": func(_t: float, _k: float, _d: float): _lap(st),
			"cues": [[2.8, func(): if st["she"] != null: st["she"].bow(0.0)]],
			"from": [q_ + Vector3(-0.72, 1.45, -2.75), her_at + Vector3(-0.22, 0.85, 0)], "to": [q_ + Vector3(-0.55, 1.32, -2.2), her_at + Vector3(-0.10, 0.86, 0)]},
		{"dur": 4.6, "fov": [28.0, 26.0], "hand": 0.4, "blur": [1.9, 0.08],      # friendly, at a stranger
			"start": func(): _her(st["she"], "", {"smile": 0.45}, 0.0, true, 2.0),
			"tick": func(_t: float, _k: float, _d: float): _lap(st),
			"lines": [[0.7, A, "Hello. Do I know you?", 2.4]],
			"look": func(_t: float, k: float) -> Array: return _on(st["she"], Vector3(0, 0, -1), lerpf(1.6, 1.4, k), 22.0, 0.0)},
		{"dur": 7.0, "fov": [27.0, 24.0], "hand": 0.5, "blur": [1.8, 0.09],      # this is the price, and it isn't given back
			"tick": func(t: float, _k: float, _d: float): c.face({"grief": 0.75 * (1.0 - 0.5 * smoothstep(4.0, 6.0, t)), "smile": 0.35 * smoothstep(3.6, 5.4, t), "blink": _blink(t, 2.0) + _blink(t, 4.2)}),
			"look": on_k.call(24.0, 1.08, 1.3)},
		{"dur": 9.0, "fov": [36.0, 32.0], "hand": 0.4, "blur": [4.0, 0.05],      # next to her, not too close
			"start": func():
				g.player.visible = false
				st["k"] = _who("kael", k_at, 0.0, "Sit")
				if st["k"] != null: AsAera._red(st["k"]); st["k"].feel({"smile": 0.3, "grief": 0.25})
				_lamp(q_ + Vector3(-1.4, 1.9, -2.4), Color("#ffe0b8"), 1.3, 5.0)
				_her(st["she"], "Sit", {"smile": 0.4}),
			"tick": func(_t: float, _k: float, _d: float): _lap(st),
			"lines": [[1.4, K, "No. I'm Kael.", 2.0], [4.4, A, "Aera.", 1.4], [6.4, K, "I know a story about a kitchen. D'you want it?", 2.6]],
			"from": [q_ + Vector3(-0.4, 1.35, -3.3), q_ + Vector3(-0.25, 0.95, 0)], "to": [q_ + Vector3(-0.3, 1.3, -2.8), q_ + Vector3(-0.25, 0.98, 0)]},
	]
	if GameState.has_item("quest.f_jar"):      # Sunna's
		out.append({"dur": 7.6, "fov": [30.0, 26.0], "hand": 0.4, "blur": [2.0, 0.08],
			"start": func():
				st["jar"] = _node(q_)
				thing(st["jar"], lathe(PackedVector2Array([Vector2(0, 0), Vector2(0.045, 0), Vector2(0.055, 0.03), Vector2(0.055, 0.10), Vector2(0.035, 0.125), Vector2(0.038, 0.14), Vector2(0, 0.14)])), Transform3D.IDENTITY, Color("#8a6a48"), 0.35)
				(st["book"] as Node3D).visible = false
				if st["she"] != null: st["she"].bow(0.3)
				_her(st["she"], "Sit", {"smile": 0.2, "blink": 1.0}),
			"tick": func(_t: float, _k: float, _d: float): if st["she"] != null: (st["jar"] as Node3D).global_position = (st["she"].bone_at("hand_l") as Vector3).lerp(st["she"].bone_at("hand_r"), 0.5) + UP * 0.05,
			"cues": [[4.2, func(): _her(st["she"], "", {"smile": 0.4, "grief": 0.5, "blink": 1.0}, 0.5)]],
			"lines": [[2.4, A, "Onions.", 1.6]],
			"look": func(_t: float, k: float) -> Array: return _on(st["she"], Vector3(0, 0, -1), lerpf(1.6, 1.3, k), 22.0, -0.02)})
	out.append({"dur": 9.4, "fov": [34.0, 28.0], "hand": 0.4, "blur": [2.4, 0.07],      # we don't hear all of it. There's a dog in it
		"start": func():
			if st.has("jar"): (st["jar"] as Node3D).visible = false
			if st["k"] != null: st["k"].feel({"smile": 0.6}); st["k"].play("Sit", 0.2)
			_her(st["she"], "Sit", {"smile": 0.5}),
		"tick": func(_t: float, _k: float, _d: float): _lap(st),
		"lines": [[0.6, K, "...and the dog had got up on the table, you see. So she said,", 3.4]],
		"cues": [[4.4, func(): _her(st["she"], "ALaugh" if st["she"] != null and st["she"].has("ALaughSit") else "Sit", {"smile": 1.0, "talk": 0.6}, 0.0, true, 3.0); if st["she"] != null: st["she"].bow(-0.35)], [6.6, func(): if st["k"] != null: st["k"].feel({"smile": 0.9, "grief": 0.6})]],
		"look": func(_t: float, k: float) -> Array: return _on(st["she"], Vector3(0, 0, -1), lerpf(1.9, 1.5, k), 20.0, 0.0)})
	if has("island.boots"):
		out.append({"dur": 7.0, "fov": [30.0, 27.0], "hand": 0.4, "blur": [2.0, 0.08],
			"start": func(): _her(st["she"], "Sit", {"smile": 0.5}); if st["she"] != null: st["she"].bow(0.0),
			"tick": func(_t: float, _k: float, _d: float): _lap(st),
			"lines": [[0.6, K, "And he wasn't scared. He asked me to tell you.", 3.0], [4.4, A, "Who did?", 1.6]],
			"look": func(_t: float, k: float) -> Array: return _on(st["k"], Vector3(0, 0, -1), lerpf(1.6, 1.4, k), -22.0, 0.0)})
	out.append({"dur": 6.4, "fov": [26.0, 23.0], "hand": 0.4, "blur": [1.8, 0.09],      # and she has no idea why
		"start": func(): _her(st["she"], "Sit", {"smile": 0.75, "grief": 0.35}, 1.0, true, 1.2); if st["she"] != null: st["she"].bow(0.0),
		"look": func(_t: float, k: float) -> Array: return _on(st["she"], Vector3(0, 0, -1), lerpf(1.35, 1.1, k), 22.0, 0.0)})
	out.append({"dur": 7.0, "fade": [0.0, 2.0], "fov": [32.0, 28.0], "hand": 0.3, "blur": [1.6, 0.06],      # a clean page, and the pencil
		"start": func():
			(st["book"] as Node3D).visible = true
			st["pen"] = _node(q_)
			var cy := CylinderMesh.new()
			cy.top_radius = 0.004
			cy.bottom_radius = 0.004
			cy.height = 0.15
			thing(st["pen"], cy, Transform3D(Basis(Vector3.BACK, 1.3), Vector3.ZERO), Color("#c89048"), 0.6),
		"tick": func(_t: float, _k: float, _d: float):
			_lap(st)
			var bk := st["book"] as Node3D
			(st["pen"] as Node3D).global_transform = Transform3D(bk.global_basis * Basis(UP, 0.5), bk.global_transform * Vector3(-0.09, 0.018, 0.01)),
		"lines": [[1.2, "", "She turns to a clean page, and gives him the pencil.", 4.0]],
		"look": func(_t: float, k: float) -> Array:
			var b: Vector3 = (st["book"] as Node3D).global_position
			return [b + Vector3(-0.35, 0.75, -0.75).lerp(Vector3(-0.42, 0.62, -0.62), k), b + Vector3(-0.18, 0, 0)]})
	return out

func _book() -> Node3D:
	var n := _node(Vector3.ZERO)
	var b := BoxMesh.new()
	b.size = Vector3(0.36, 0.012, 0.25)
	thing(n, b, Transform3D(Basis.IDENTITY, Vector3(0, -0.012, 0)), Color("#3e2216"), 0.8)
	var q := BoxMesh.new()
	q.size = Vector3(0.165, 0.016, 0.23)
	for x in [-1.0, 1.0]: thing(n, q, Transform3D(Basis(Vector3.BACK, 0.06 * x), Vector3(0.085 * x, 0.0, 0)), Color("#d8ccac"), 0.95)
	return n
func _lap(st: Dictionary) -> void:
	if st.get("she") == null or not is_instance_valid(st.get("book")): return
	var a: Vector3 = st["she"].bone_at("hand_l")
	var b: Vector3 = st["she"].bone_at("hand_r")
	(st["book"] as Node3D).global_position = a.lerp(b, 0.5) + UP * 0.05
	(st["book"] as Node3D).rotation = Vector3(-0.35, 0, 0)

# ------------------------------------------------------------------------------------ the last scene
func _last() -> Array:
	var gate: Vector3 = s.floor_(Vector3(0.0, 4.0, -40.0), 6.0, 20.0)
	var k0 := gate + Vector3(-0.2, 0, 1.4)
	var st := {}
	_return_to(HOME + UP * 1.5, 0.0)
	var yard: Vector3 = s.floor_(Vector3(-1.6, 1.0, -20.0), 3.0)
	return [
		{"dur": 8.0, "fade": [2.0, 0.0], "fov": [52.0, 46.0], "hand": 0.3,      # some months later
			"start": func():
				c.put_kael(k0, 0.0)
				g._update_zone(4.0)
				_scaffold(st)
				_prints()
				st["bexa"] = _who("bexa", s.floor_(Vector3(2.6, 1.0, -17.4), 3.0), _yaw(Vector3(0.8, 0, 0.6)), "Talk")
				st["her"] = _who("aera", yard, _yaw(Vector3(-1, 0, 0.2)), "Idle")
				st["kid"] = _who("vh_child", s.floor_(yard + Vector3(-1.5, 0.6, 0.3), 2.0), _yaw(Vector3(1, 0, -0.2)), "Idle")
				st["w1"] = _who("ae_crew_b", s.floor_(Vector3(4.2, 1.0, -13.6), 3.0), _yaw(Vector3(0.5, 0, 0.8)), "Work")
				st["w2"] = _who("tobin", s.floor_(Vector3(-3.0, 1.0, -12.4), 3.0), -0.6, "Sweep"),
			"lines": [[2.0, "BEXA", "Not *there!* Did I say there?", 2.4]],
			"from": [Vector3(-0.6, 4.4, -29.0), Vector3(0.8, 1.6, -12)], "to": [Vector3(-0.2, 2.9, -26.4), Vector3(0.6, 1.5, -13)]},
		{"dur": 5.6, "fov": [40.0, 36.0], "hand": 0.5,      # up the north road, stamping their feet
			"start": func():
				st["tr"] = _who("ae_crew_c", s.floor_(gate + Vector3(0.4, 1.5, -6.0), 4.0), PI, "Idle")
				if st["tr"] != null: st["tr"].walk(s.floor_(gate + Vector3(0.1, 1.0, -0.8), 3.0), 4.6)
				_lamp(gate + Vector3(-1.2, 2.6, 0.6), Color("#ffe4c0"), 2.6, 7.0)
				c.kael("Idle_Loop", true, 0.8, 0.0, "cut"),
			"from": [k0 + Vector3(0.9, 1.75, 1.7), gate + Vector3(0.3, 1.2, -4)], "to": [k0 + Vector3(0.8, 1.7, 1.4), gate + Vector3(0.1, 1.3, -1)]},
		{"dur": 4.4, "fov": 32.0, "hand": 0.4, "blur": [2.4, 0.06],
			"start": func(): if st["tr"] != null: st["tr"].play("Talk", 0.3); st["tr"].feel({"wide": 0.3}),
			"lines": [[0.6, "TRAVELLER", "Are you the Last Swordmaster?", 2.8]],
			"look": func(_t: float, k: float) -> Array: return _on(st["tr"], Vector3(0, 0, 1), lerpf(1.9, 1.7, k), -22.0, 0.0)},
		{"dur": 5.4, "fov": [36.0, 30.0], "hand": 0.3, "blur": [3.0, 0.05],      # in the seventh stand. It isn't humming
			"start": func(): _spring(st, true),
			"look": func(_t: float, k: float) -> Array: return [(st["stand"] as Vector3) + Vector3(1.9, 1.7, -3.2).lerp(Vector3(1.4, 1.6, -2.6), k), (st["stand"] as Vector3) + UP * 1.18]},
		{"dur": 7.0, "fov": [30.0, 26.0], "hand": 0.4, "blur": [5.0, 0.04],      # not so tight
			"cues": [[0.8, func(): if st["kid"] != null: st["kid"].play("Sword_Attack" if st["kid"].has("Sword_Attack") else "Work", 0.3, 0.6)], [3.0, func(): _her(st["her"], "ASpeak", {"smile": 0.6})]],
			"lines": [[2.8, A, "Not so tight.", 2.0]],
			"from": [yard + Vector3(0.6, 1.5, -4.4), yard + Vector3(-0.7, 1.05, 0)], "to": [yard + Vector3(0.3, 1.45, -3.7), yard + Vector3(-0.7, 1.05, 0)]},
		{"dur": 6.0, "fov": [27.0, 24.0], "hand": 0.4, "blur": [1.9, 0.08],
			"tick": func(t: float, _k: float, _d: float): c.face({"smile": 0.3 + 0.35 * smoothstep(2.0, 4.0, t), "talk": _says(t, 1.2, 1.7) + _says(t, 2.6, 4.6), "blink": _blink(t, 0.6)}),
			"lines": [[1.2, K, "No.", 1.0], [2.6, K, "Just the last one who remembers.", 2.6]],
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.3, 1.12, k), 24.0, 0.0)},
		{"dur": 5.0, "fov": [26.0, 23.0], "hand": 0.3, "blur": [1.6, 0.08],      # hands
			"start": func():
				c.kael("Interact", false, 0.0, 0.42, "cut")
				if st["tr"] != null: st["tr"].hold("Interact", 0.42),
			"tick": func(t: float, _k: float, _d: float):
				if st["tr"] == null: return
				var a: Vector3 = bone("hand_l").origin
				var b: Vector3 = st["tr"].bone_at("hand_l")
				st["tr"].global_position += (a + Vector3(0.0, -0.02, -0.19 - 0.25 * (1.0 - smoothstep(0.2, 1.8, t))) - b) * Vector3(1, 1, 1),
			"look": func(_t: float, k: float) -> Array: return [bone("hand_l").origin + Vector3(-0.95, 0.16, -0.06).lerp(Vector3(-0.78, 0.13, -0.08), k), bone("hand_l").origin + Vector3(0, 0, -0.07)]},
		{"dur": 12.0, "fade": [0.0, 3.0], "fov": [44.0, 58.0], "hand": 0.2, "bars": false,      # hundreds, coming up the road, from every side
			"start": func():
				c.kael("Idle_Loop", true, 0.8, 0.0, "cut")
				if st["tr"] != null: st["tr"].at(s.floor_(gate + Vector3(0.7, 1.0, 1.9), 3.0), 0.0); st["tr"].play("Idle", 0.0),
			"cues": [[2.4, func(): c.title("WHO CLIMBS THIS ROAD COMES HOME", 7.0)]],
			"from": [gate + Vector3(3.0, 3.6, -7.0), gate + UP * 1.0], "to": [gate + Vector3(5.0, 22.0, -34.0), gate + Vector3(0, 2.0, -8)]},
	]

func _scaffold(st: Dictionary) -> void:
	var kt = g.kit
	for e in [[Vector3(5.4, 1.0, -12.0), 0.25], [Vector3(-6.0, 1.0, -9.6), -0.3]]:
		var n := _node(s.floor_(e[0], 3.0))
		n.rotation.y = e[1]
		for x in 3:
			for z in 2: kt.box(n, Vector3(0.10, 6.0, 0.10), Vector3(-2.2 + 2.2 * x, 3.0, -0.6 + 1.2 * z), kt.m("wood"), false)
		for y in [2.0, 4.0]:
			kt.box(n, Vector3(5.0, 0.07, 1.3), Vector3(0, y, 0), kt.m("wood"), false)
			kt.box(n, Vector3(5.0, 0.07, 0.07), Vector3(0, y + 1.0, -0.62), kt.m("wood"), false)
		kt.box(n, Vector3(0.08, 4.4, 0.08), Vector3(1.0, 2.1, -0.9), kt.m("wood"), false, Vector3(14, 0, 0))
		kt.box(n, Vector3(0.08, 4.4, 0.08), Vector3(1.6, 2.1, -0.9), kt.m("wood"), false, Vector3(14, 0, 0))

func _prints() -> void:
	var one := QuadMesh.new()
	one.size = Vector2(0.13, 0.30)
	one.orientation = PlaneMesh.FACE_Y
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = one
	var at: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for w_ in 26:
		var x := rng.randf_range(-5.0, 6.0)
		var z := rng.randf_range(-112.0, -84.0)
		var i := 0
		while z < -26.0:
			var u := clampf((z + 112.0) / 80.0, 0.0, 1.0)
			var px := lerpf(x, x * 0.35, u) + 0.3 * sin(z * 0.4 + w_) + (0.1 if i % 2 else -0.1)
			var p := gy(px, z)
			at.append(Transform3D(Basis(UP, rng.randf_range(-0.2, 0.2)), p + UP * 0.035))
			z += 0.64
			i += 1
	mm.instance_count = at.size()
	for i in at.size(): mm.set_instance_transform(i, at[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.20, 0.22, 0.28, 0.55)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_grain", true)
	g.world_root.add_child(mi)
	c.actors.append(mi)
