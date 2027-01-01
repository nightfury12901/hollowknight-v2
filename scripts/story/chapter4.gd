extends "res://scripts/story/chapter.gd"
## Chapter 4: Ashen Reach (docs/story/CHAPTER_4_ASHEN_REACH.md).

const SCENES := ["sorn_asks", "bexa_join", "smiling", "meet_tyrant", "tyrant_end", "sorn_given", "sorn_left", "ember_edge", "name_cutting"]
const Z := 700.0
const LAND := Vector3(0, 37.0, 1168.0)
const HALL := Vector3(0, 36.0, 1172.0)
const S := "SORN"
const B := "BEXA"

static func w(x: float, y: float, z: float) -> Vector3: return Vector3(x, y, z + Z)

func places() -> Array:
	return [
		{"id": "c4.arrive", "at": w(0, 34, 16), "r": 9.0, "dy": 6.0, "wait": 1.6, "say": [[K, "It's warm."], [V, "Keep to the lamps. What lies between them only looks like ground."]]},
		{"id": "c4.line", "at": w(-26, 32, 50), "r": 17.0, "dy": 7.0, "run": _line},
		{"id": "c4.outlook", "at": w(4, 30, 116), "r": 11.0, "dy": 6.0, "wait": 0.8, "say": [[K, "There are lights down there. People."], [V, "There were always people. That's what makes him unforgivable."]]},
		{"id": "c4.anvil", "at": w(126, 31, 268), "r": 15.0, "dy": 5.0, "need": ["hearth.burned"], "wait": 1.0, "say": [[B, "Eleven years cold. Master Odo used to bring me up here to *look* at it. Like a church."], [B, "Ore, then fire, then breath. Each one wants what the last one made. Come on."]]},
		{"id": "c4.fallen", "at": w(-112, 40, 300), "r": 16.0, "dy": 6.0, "wait": 1.4, "say": [[K, "Who cut all these?"], [V, "The man who made them necessary."]]},
		{"id": "c4.depths", "at": w(0, -44, 380), "r": 24.0, "dy": 14.0, "wait": 2.0, "say": [[K, "It's under everything. All this time they were living on the lid."]]},
		{"id": "c4.court", "at": w(0, 30, 392), "r": 12.0, "dy": 8.0, "wait": 1.0, "say": [[K, "Somebody's hammering."], [V, "He'll tell you he had no choice. They do. Don't let him talk for long."]]},
		{"id": "c4.bed", "at": w(13, 36, 433), "r": 6.0, "dy": 4.0, "need": ["lore.s_sorn_bed"], "wait": 0.6, "say": [[K, "He doesn't sleep either."], [V, "No. But you have me."]]},
	]

func glimpses() -> Array:
	return [
		{"id": "c4.g_wall", "at": w(-104, 43, 334.0), "yaw": 180.0, "from": 36.0, "to": 12.0, "dy": 9.0, "clip": "Idle", "say": [[K, "He was reading them."]]},
		{"id": "c4.g_fire", "at": w(20, 20.4, 214), "yaw": 60.0, "from": 40.0, "to": 13.0, "dy": 9.0, "clip": "Idle_FoldArms_Loop", "need": ["hearth.burned"], "not": ["forge.3"], "say": [[K, "You did this."], [V, "Yes. Hate him. It will keep you warm."]]},
	]

func meets() -> Array: return ["tyrant"]

func flag(id: String) -> void:
	match id:
		"lore.s_gate_slate": s.talk("c4.mark", [[K, "What does the mark mean?"], [V, "It means someone has decided."]], 1.2)
		"forge.1": s.talk("c4.one", [[B, "Did you *hear* that? It knew what it was for!"]], 3.0)
		"forge.2": s.talk("c4.two", [[B, "It ran the way you told it. Fire! You told *fire*."]], 3.0)
		"forge.3": s.talk("c4.three", [[B, "Bring it here. The sword. Quick, before I think about it."]], 3.0)
		"boss.tyrant.choice_made": s.after(4.0, func(): s.talk("c4.after", [[V, "It's over. You can put that down now, Kael."], [K, "Not yet."]], 0.5))
		"fallen.hearth": s.talk("c4.river", [[K, "There's a gate on the River Road."], [V, "There's nothing down there but water."], [K, "Then it won't mind if I look."]], 5.0)

func furnish() -> void:
	if g.far == null or g.far.get("id") != "ashen" and g.far.get("ID") != "ashen" and not g.far.has_method("squads"):
		return

## What the sword remembers at the farm: a line of people led out by the hand, with their bundles carried for them.
func _line() -> void:
	var a := w(-30, 0, 38)
	var way := Vector3(0.45, 0, 1).normalized()
	var row := [["ash_soldier", 0.0, 0.0, "Walk"], ["vh_weaver", 1.7, 0.5, "Walk"], ["vh_child", 2.5, -0.5, "Walk"], ["ash_soldier", 3.9, 1.3, "Walk"], ["vh_wood_b", 5.0, -0.3, "Walk"], ["vh_wood", 6.6, 0.4, "Walk"], ["ash_soldier", 8.2, -0.8, "Walk"]]
	s.memory("c4.line_seen", {"secs": 15.0, "at": a, "dark": 0.1, "face": w(-26, 32, 46),
		"actors": func() -> Array:
			var out := []
			for e in row:
				var from: Vector3 = s.floor_(a - way * float(e[1]) + way.cross(Vector3.UP) * float(e[2]) + Vector3.UP * 40.0, 2.0, 20.0)
				var n = s.shade(e[0], from, atan2(-way.x, -way.z), "Walk", 1.0, Color(1.0, 0.62, 0.36))
				if n != null:
					n.walk(s.floor_(from + way * 17.0 + Vector3.UP * 4.0, 2.0, 12.0), 15.0)
					out.append(n)
			return out,
		"lines": [[1.4, "A SOLDIER", "Mind the step, mother. I've got your bag.", 3.0], [5.6, "A WOMAN", "Will we be long?", 2.0], [8.4, "A SOLDIER", "No. Not long.", 2.4]],
		"done": func(): s.talk("", [[K, "Nobody was shouting."], [V, "No. That's how you know they'd done it before."]], 0.8)})

func shots(id: String) -> Array:
	if g.far == null or not g.far.has_method("location") or g.far.location("Citadel") == null:
		return []
	match id:
		"sorn_asks": return _asks()
		"bexa_join": return _join()
		"smiling": return _smiling()
		"meet_tyrant": return _meet()
		"tyrant_end": return _end()
		"sorn_given": return _given()
		"sorn_left": return _left()
		"ember_edge": return _edge()
		"name_cutting": return _names()
	return []

func _yaw(d: Vector3) -> float: return atan2(-d.x, -d.z)

## A lens on somebody's face: `d` the way they look, `a` degrees round it.
func _on(who, d: Vector3, dist: float, a := 24.0, up := 0.0) -> Array:
	var p: Vector3 = who.bone_at("head") + Vector3.UP * 0.09 if is_instance_valid(who) else s.kael() + Vector3.UP * 1.7
	return [p + d.rotated(Vector3.UP, deg_to_rad(a)) * dist + Vector3.UP * up, p]

func _smoke(p: Vector3, n: int, wide: float, col := Color(0.20, 0.15, 0.14, 0.34), up := 0.5) -> CPUParticles3D:
	var c_ := CPUParticles3D.new()
	c_.amount = n
	c_.lifetime = 7.0
	c_.preprocess = 7.0
	c_.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	c_.emission_box_extents = Vector3(wide, 0.8, 2.2)
	c_.direction = Vector3(0.4, 1, 0)
	c_.spread = 25.0
	c_.initial_velocity_min = up * 0.5
	c_.initial_velocity_max = up
	c_.gravity = Vector3.ZERO
	var q := QuadMesh.new()
	q.size = Vector2(4.4, 4.4)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = preload("res://scripts/combat/ashen_tyrant.gd")._puff()
	q.material = m
	c_.mesh = q
	var gr := Gradient.new()
	gr.set_color(0, Color(col, 0.0))
	gr.set_color(1, Color(col, 0.0))
	gr.add_point(0.3, col)
	gr.add_point(0.7, col)
	c_.color_ramp = gr
	c_.process_mode = Node.PROCESS_MODE_ALWAYS
	g.world_root.add_child(c_)
	c_.global_position = p
	c.actors.append(c_)
	return c_

func _lamp(p: Vector3, col: Color, energy: float, reach := 7.0) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = col
	l.light_energy = energy
	l.omni_range = reach
	g.world_root.add_child(l)
	l.global_position = p
	c.actors.append(l)
	return l

func _chisel(parent: Node3D) -> Node3D:
	var n := Node3D.new()
	parent.add_child(n)
	var a := CylinderMesh.new()
	a.top_radius = 0.013
	a.bottom_radius = 0.011
	a.height = 0.12
	thing(n, a, Transform3D(Basis.IDENTITY, Vector3(0, 0.06, 0)), Color("#4a3222"), 0.7)
	var b := BoxMesh.new()
	b.size = Vector3(0.017, 0.13, 0.008)
	thing(n, b, Transform3D(Basis.IDENTITY, Vector3(0, -0.065, 0)), Color("#8f8a86"), 0.35, 0.9)
	return n

# ------------------------------------------------------------------------------------ what he says he is
func _asks() -> Array:
	var k0: Vector3 = s.floor_(w(0, 27.5, 240), 1.0, 4.0)
	var m1: Vector3 = s.floor_(w(0.5, 27.5, 236.4), 1.0, 4.0)
	var m0: Vector3 = s.floor_(w(1.5, 28.0, 225), 1.0, 12.0)
	var d := Vector3(0, 0, -1)       # from Kael to the town
	var r := Vector3(1, 0, 0)
	var st := {}
	_smoke(w(0, 21.5, 220), 34, 11.0)
	_lamp(w(3, 24.0, 219), Color("#ff6a24"), 7.0, 20.0)
	return [
		{"dur": 7.0, "fade": [0.8, 0.0], "fov": [40.0, 34.0], "hand": 0.6,
			"start": func():
				c.put_kael(k0, _yaw(d))
				c.kael("Idle_Loop", true, 1.2, 0.0, "cut")
				st["sorn"] = c.actor("sorn", m0, _yaw(-d), "Walk")
				st["tam"] = c.actor("vh_child", s.floor_(w(2.6, 27.5, 243.2), 1.0, 4.0), _yaw(d), "Idle")
				st["runa"] = c.actor("runa", s.floor_(w(3.5, 27.5, 243.8), 1.0, 4.0), _yaw(Vector3(-0.8, 0, -0.5).normalized()), "Idle")
				st["bexa"] = c.actor("bexa", s.floor_(w(-3.4, 27.5, 243.0), 1.0, 4.0), _yaw(d), "Idle")
				c.actor("vh_wood_b", s.floor_(w(-5.0, 27.5, 245.0), 1.0, 4.0), _yaw(d), "Idle")
				c.actor("vh_weaver_b", s.floor_(w(5.6, 27.5, 245.4), 1.0, 4.0), _yaw(d), "Talk")
				for i in 2:
					c.actor("ash_soldier", s.floor_(w(-2.9 + 6.6 * i, 25.0, 226.5), 1.0, 8.0), _yaw(-d), "Idle")
				if st["sorn"] != null: st["sorn"].walk(m1, 6.8),
			"cues": [[0.3, func(): c.sound("giant_step", m0, -4.0, 0.9)], [1.9, func(): c.sound("giant_step", m0, -3.0, 0.95)], [3.5, func(): c.sound("giant_step", m1, -2.0, 0.9)], [5.1, func(): c.sound("giant_step", m1, -1.0, 0.95)]],
			"from": [k0 - d * 2.6 + r * 1.1 + Vector3.UP * 1.65, m0 + Vector3.UP * 2.2], "to": [k0 - d * 1.9 + r * 0.95 + Vector3.UP * 1.6, m1 + Vector3.UP * 1.6]},
		{"dur": 4.6, "fov": 30.0, "hand": 0.4, "blur": [2.6, 0.08],
			"start": func(): if st["sorn"] != null: st["sorn"].at(m1, _yaw(-d)); st["sorn"].play("Idle", 0.0),
			"lines": [[1.1, S, "How many did you bring out?", 2.6]],
			"look": func(_t: float, k: float) -> Array: return _on(st["sorn"], -d, lerpf(1.7, 1.45, k), -24.0, -0.06)},
		{"dur": 3.6, "fov": 28.0, "hand": 0.8, "blur": [2.0, 0.09],
			"lines": [[0.6, K, "More than you did.", 2.0]],
			"tick": func(t: float, _k: float, _d: float): c.face({"stern": 0.8, "talk": 0.5 * smoothstep(0.6, 0.7, t) * (1.0 - smoothstep(1.6, 1.8, t))}),
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.25, 1.15, k), 24.0, -0.03)},
		{"dur": 3.6, "fov": 30.0, "hand": 0.4, "blur": [2.6, 0.08],
			"lines": [[0.9, S, "With the mark?", 2.0]],
			"look": func(_t: float, k: float) -> Array: return _on(st["sorn"], -d, lerpf(1.45, 1.35, k), -24.0, -0.06)},
		{"dur": 3.8, "fov": 32.0, "hand": 0.7, "blur": [3.4, 0.06],      # past Kael's shoulder: the boy, smiling, not a mark on him
			"tick": func(_t: float, _k: float, _d: float): c.face({"stern": 0.3, "grief": 0.2}),
			"look": func(_t: float, k: float) -> Array:
				var b: Vector3 = st["tam"].bone_at("head") if is_instance_valid(st.get("tam")) else k0
				return [b + d * lerpf(2.6, 2.0, k) - r * 0.5 + Vector3.UP * 0.12, b + Vector3.UP * 0.02]},
		{"dur": 6.4, "fov": [30.0, 25.0], "hand": 0.4, "blur": [2.6, 0.08],
			"start": func(): if st["sorn"] != null: st["sorn"].bow(0.25),
			"lines": [[1.6, S, "Oh, son. What have you done.", 3.6]],
			"look": func(_t: float, k: float) -> Array: return _on(st["sorn"], -d, lerpf(1.45, 1.2, k), -16.0, -0.04)},
		# The horn. They do not walk away. They hurry.
		{"dur": 7.4, "fade": [0.0, 1.4], "fov": 42.0, "hand": 0.6,
			"start": func():
				if st["sorn"] != null:
					st["sorn"].bow(0.0)
					st["sorn"].walk(m0 + d * 2.0, 7.0)
				c.kael("Idle_Loop"),
			"cues": [[0.3, func(): c.sound("monarch_roar", m0, 0.0, 0.62)], [2.6, func(): c.sound("monarch_roar", m0 + d * 10.0, -5.0, 0.60)]],
			"lines": [[3.4, V, "Look at them run from you.", 2.8]],
			"from": [k0 - d * 2.4 - r * 1.3 + Vector3.UP * 1.5, m1 + Vector3.UP * 1.5], "to": [k0 - d * 3.6 - r * 1.8 + Vector3.UP * 2.0, m0 + Vector3.UP * 2.0]},
	]

# ------------------------------------------------------------------------------------ the join
const SMALL := Vector3(130.0, 43.0, 329.0)          # the finishing anvil (anvil.gd puts it there)
func _join() -> Array:
	var top := w(SMALL.x, SMALL.y + 1.12, SMALL.z)
	var d := Vector3(0, 0, 1)          # the way Bexa looks across it, to Kael
	var r := Vector3(-1, 0, 0)
	var b0: Vector3 = s.floor_(top - d * 0.95, 0.6, 3.0)
	var k0: Vector3 = s.floor_(top + d * 1.35, 0.6, 3.0)
	var st := {}
	var blade := Node3D.new()
	g.world_root.add_child(blade)
	c.actors.append(blade)
	blade.global_position = top + Vector3.UP * 0.03
	if is_instance_valid(g.sword_grip):
		var held: Node3D = g.sword_grip.get_node_or_null("VarynthModel")
		if held != null:
			var copy: Node3D = held.duplicate()
			blade.add_child(copy)
			var box := AABB()
			for mi in ([copy] if copy is MeshInstance3D else []) + copy.find_children("*", "MeshInstance3D", true, false):
				box = (blade.global_transform.affine_inverse() * (mi as MeshInstance3D).global_transform) * (mi as MeshInstance3D).get_aabb() if box.size == Vector3.ZERO else box
			# whichever way it was modelled, its long side goes along the anvil and its thin side up
			var ax := box.size.max_axis_index()
			var thin := box.size.min_axis_index()
			var long_ := Vector3.ZERO; long_[ax] = 1.0
			var up_ := Vector3.ZERO; up_[thin] = 1.0
			var turn := Basis(long_, up_, long_.cross(up_)).inverse()
			copy.transform = Transform3D(turn, -(turn * box.get_center())) * copy.transform
		g.sword_grip.visible = false
		c.after.append(func(): if is_instance_valid(g.sword_grip): g.sword_grip.visible = true)
	var glow := _lamp(top + Vector3.UP * 0.35, Color("#ff7a30"), 2.2, 3.2)
	var clang := func():
		c.sound("hit_metal", top, 0.0, 1.35)
		g.combat.fx.burst("metal", top, Vector3.UP, 1.1)
		glow.light_energy = 4.5
	return [
		{"dur": 6.0, "fade": [0.8, 0.0], "fov": 38.0, "hand": 0.4,
			"start": func():
				c.put_kael(k0, _yaw(-d))
				c.kael("Fixing_Kneeling" if false else "Idle_Loop", true, 0.8, 0.0, "cut")
				st["bexa"] = c.actor("bexa", b0, _yaw(d), "Work"),
			"cues": [[0.9, clang], [2.4, clang], [3.9, clang]],
			"tick": func(_t: float, _k: float, dt: float): glow.light_energy = lerpf(glow.light_energy, 1.8, dt * 5.0),
			"from": [top + r * 2.9 + d * 0.9 + Vector3.UP * 0.9, top + Vector3.UP * 0.25], "to": [top + r * 2.4 + d * 0.6 + Vector3.UP * 0.75, top + Vector3.UP * 0.25]},
		{"dur": 6.6, "fov": 30.0, "hand": 0.4, "blur": [2.2, 0.07],
			"start": func(): if st["bexa"] != null: st["bexa"].play("Idle", 0.3); st["bexa"].bow(0.4); st["bexa"].watch(top),
			"lines": [[1.4, B, "There's a join in it.", 1.8], [3.6, B, "Right down the middle. Somebody made this in two halves.", 3.0]],
			"look": func(_t: float, k: float) -> Array: return _on(st["bexa"], d, lerpf(1.5, 1.3, k), 30.0, 0.0)},
		{"dur": 4.8, "fov": 26.0, "hand": 0.3, "blur": [0.9, 0.05],
			"tick": func(t: float, _k: float, _dt: float): glow.light_energy = 1.2 + 0.9 * sin(t * 1.9),      # it does
			"cues": [[0.8, func(): c.sound("oath_breath", top, -4.0, 0.8)], [3.2, func(): c.sound("oath_breath", top, -5.0, 0.78)]],
			"from": [top + Vector3(-0.75, 0.42, -0.30), top + Vector3(-0.15, 0, 0)], "to": [top + Vector3(0.35, 0.36, -0.28), top + Vector3(0.35, 0, 0)]},
		{"dur": 5.4, "fov": 32.0, "hand": 0.4, "blur": [2.2, 0.07],
			"start": func(): if st["bexa"] != null: st["bexa"].bow(1.0),
			"cues": [[1.7, func(): if st["bexa"] != null: st["bexa"].bow(0.0); st["bexa"].watch(null)]],
			"lines": [[2.2, B, "Did you know it breathes?", 2.4]],
			"look": func(_t: float, k: float) -> Array: return _on(st["bexa"], d, lerpf(1.4, 1.25, k), -26.0, 0.02)},
		{"dur": 5.2, "fade": [0.0, 0.8], "fov": 27.0, "hand": 0.7, "blur": [2.0, 0.09],
			"lines": [[1.5, V, "Children say such things.", 2.4]],
			"tick": func(t: float, _k: float, _d: float): c.face({"stern": 0.2, "grief": 0.35 * smoothstep(1.0, 3.0, t)}),
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.3, 1.1, k), -24.0, -0.03)},
	]

# ------------------------------------------------------------------------------------ the quiet village
func _smiling() -> Array:
	var c0: Vector3 = s.floor_(w(82, 27.5, 243), 2.0, 5.0)
	var k0: Vector3 = s.floor_(w(83.2, 27.5, 231.4), 2.0, 5.0)
	var d := (c0 - k0) * Vector3(1, 0, 1)
	d = d.normalized()
	var r := d.cross(Vector3.UP)
	var v = g.far.location("Villages")
	var boy: Vector3 = s.floor_(w(82, 27.5, 241.6), 2.0, 5.0) + Vector3.UP * 1.05
	_lamp(c0 - d * 4.5 + r * 1.5 + Vector3.UP * 3.4, Color("#c8d4e8"), 3.0, 13.0)
	return [
		{"dur": 5.2, "fade": [0.5, 0.0], "fov": 40.0, "hand": 0.5, "ink": {"drain": 0.35, "corner": 0.5, "keep": 1.0},
			"start": func():
				if v != null: v.turned = 0.0; v.state = "still"
				c.put_kael(k0, _yaw(d))
				c.kael("Idle_Loop", true, 0.6, 0.0, "cut")
				c.sound("silence", k0, 2.0),
			"from": [k0 - d * 2.4 + r * 0.9 + Vector3.UP * 1.65, c0 + Vector3.UP * 1.2], "to": [k0 - d * 1.5 + r * 0.8 + Vector3.UP * 1.6, c0 + Vector3.UP * 1.2]},
		{"dur": 4.6, "fov": [26.0, 23.0], "hand": 0.25, "ink": {"drain": 0.35, "corner": 0.5, "keep": 1.0},
			"cues": [[1.7, func():
				if v != null: v.state = "watch"
				c.sound("root_creak", c0, 0.0, 1.5)]],
			"from": [c0 - d * 6.4 - r * 3.0 + Vector3.UP * 1.5, c0 + Vector3.UP * 1.45], "to": [c0 - d * 5.6 - r * 2.4 + Vector3.UP * 1.5, c0 + Vector3.UP * 1.45]},
		{"dur": 5.2, "fov": [30.0, 24.0], "hand": 0.3, "blur": [2.8, 0.06], "ink": {"drain": 0.45, "corner": 0.6, "keep": 1.0},
			"lines": [[1.1, "ALL OF THEM", "You were so brave.", 3.0]],
			"cues": [[1.0, func(): c.sound("void", c0, 2.0, 0.5)]],
			"from": [boy - d * 2.6 + r * 0.2 + Vector3.UP * 0.05, boy], "to": [boy - d * 1.8 + r * 0.1 + Vector3.UP * 0.05, boy]},
		{"dur": 3.6, "fov": 27.0, "hand": 0.9, "blur": [2.0, 0.09], "ink": {},
			"tick": func(t: float, _k: float, _d: float): c.face({"grief": 0.9 * smoothstep(0.0, 1.2, t)}),
			"lines": [[0.9, K, "No. No, no.", 1.8]],
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.2, 1.05, k), 22.0, -0.02)},
	]

# ------------------------------------------------------------------------------------ Hadric Sorn
func _meet() -> Array:
	var m: Vector3 = HALL + Vector3(0, 0, 15.0)
	var k0: Vector3 = HALL + Vector3(0, 0, 6.6)
	var d := Vector3(0, 0, 1)       # from Kael to him
	var r := Vector3(-1, 0, 0)
	var st := {}
	_lamp(m + Vector3(-1.4, 1.6, -1.2), Color("#ffa45a"), 2.2, 6.0)
	var tap := func():
		c.sound("hit_stone", m - d * 0.6, -4.0, 1.6)
		g.combat.fx.burst("stone", m - d * 0.6 + Vector3.UP * 0.05, Vector3.UP, 0.25)
	return [
		{"dur": 6.6, "fade": [0.8, 0.0], "fov": [50.0, 44.0], "hand": 0.4,
			"start": func():
				c.put_kael(HALL - d * 9.0, _yaw(d))
				c.kael("Walk_Loop", true, 1.0, 0.0, "cut")
				st["sorn"] = c.actor("sorn", m, _yaw(-d), "Fixing_Kneeling")
				if st["sorn"] != null: st["sorn"].work(),
			"tick": func(t: float, _k: float, dt: float): c.step_kael((HALL - d * 9.0).lerp(k0, clampf(t / 6.6, 0.0, 1.0)), dt),
			"cues": [[0.8, tap], [2.1, tap], [3.4, tap], [4.7, tap], [6.0, tap]],
			"from": [HALL - d * 11.6 + r * 1.6 + Vector3.UP * 2.6, m + Vector3.UP * 1.8], "to": [HALL - d * 3.0 + r * 1.9 + Vector3.UP * 1.9, m + Vector3.UP * 1.0]},
		{"dur": 7.6, "fov": 32.0, "hand": 0.4, "blur": [3.0, 0.06],
			"start": func():
				c.put_kael(k0, _yaw(d))
				c.kael("Idle_Loop", true, 0.9, 0.0, "cut"),
			"cues": [[0.3, tap], [0.9, func(): if st["sorn"] != null: st["sorn"].bow(-0.95)], [3.3, func(): if st["sorn"] != null: st["sorn"].bow(0.0)], [4.0, tap], [4.7, func(): if st["sorn"] != null: st["sorn"].bow(-0.95)]],
			"lines": [[1.0, S, "Those were mine.", 1.9], [5.0, S, "This one's yours.", 2.2]],
			"from": [m - d * 2.5 + r * 1.3 + Vector3.UP * 0.62, m - d * 0.3 + Vector3.UP * 0.82], "to": [m - d * 2.0 + r * 1.05 + Vector3.UP * 0.66, m - d * 0.3 + Vector3.UP * 0.92]},
		{"dur": 4.0, "fov": 27.0, "hand": 0.7, "blur": [2.0, 0.09],
			"lines": [[0.8, K, "There must have been another way.", 2.6]],
			"tick": func(t: float, _k: float, _d: float): c.face({"stern": 0.5, "grief": 0.3, "talk": 0.5 * smoothstep(0.8, 0.9, t) * (1.0 - smoothstep(2.6, 2.8, t))}),
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.25, 1.15, k), 24.0, -0.03)},
		{"dur": 7.6, "fov": 31.0, "hand": 0.4, "blur": [2.6, 0.07],
			"start": func(): if st["sorn"] != null: st["sorn"].bow(-0.95),
			"cues": [[5.7, func(): if st["sorn"] != null: st["sorn"].bow(0.0)], [5.9, func():
				if st["sorn"] != null: st["sorn"].play("Idle", 0.9)
				c.sound("hit_metal", m, -6.0, 0.6)]],
			"lines": [[0.6, S, "There was. I stopped looking for it at about the third town.", 3.6], [4.5, S, "It was quicker.", 1.8]],
			"look": func(t: float, k: float) -> Array:      # it waits with him, and goes up when he does
				var up := smoothstep(5.8, 7.5, t)
				return [(m - d * lerpf(2.25, 2.05, k) - r * 0.9 + Vector3.UP * 0.7).lerp(m - d * 2.6 - r * 1.1 + Vector3.UP * 1.25, up), (m - d * 0.3 + Vector3.UP * 0.92).lerp(m - d * 0.1 + Vector3.UP * 1.55, up)]},
		{"dur": 5.0, "fov": 30.0, "hand": 0.4, "blur": [2.6, 0.07],
			"lines": [[1.0, S, "How long has it been talking to you?", 3.0]],
			"look": func(_t: float, k: float) -> Array: return _on(st["sorn"], -d, lerpf(1.7, 1.4, k), 20.0, -0.08)},
		{"dur": 4.4, "fov": [27.0, 24.0], "hand": 0.8, "blur": [2.0, 0.09],      # he says nothing
			"cues": [[0.6, func(): c.sound("oath_breath", k0, -6.0, 0.5)]],
			"tick": func(t: float, _k: float, _d: float): c.face({"stern": 0.4 * (1.0 - smoothstep(0.6, 2.0, t)), "grief": 0.4 * smoothstep(1.0, 3.0, t), "blink": smoothstep(2.0, 2.1, t) * (1.0 - smoothstep(2.2, 2.35, t))}),
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.15, 1.0, k), 14.0, -0.02)},
		{"dur": 6.0, "fade": [0.0, 0.5], "fov": 36.0, "hand": 0.4,
			"cues": [[4.2, func(): c.sound("sword_draw", m, 2.0, 0.6)]],
			"lines": [[0.7, S, "That's what the marked ones do. They go quiet when you ask.", 4.0]],
			"from": [k0 - d * 1.5 - r * 0.9 + Vector3.UP * 1.6, m + Vector3.UP * 1.5], "to": [k0 - d * 1.1 - r * 0.8 + Vector3.UP * 1.55, m + Vector3.UP * 1.5]},
	]

## On his knees on the last of the floor. `end_`: where he is and which way he looks (citadel.gd).
func _where() -> Array:
	var cit = g.far.location("Citadel")
	var there: Node3D = cit.kneeling
	if is_instance_valid(there):      # the one who waits in the hall steps aside for the one in the scene
		there.visible = false
		c.after.append(func(): if is_instance_valid(there): there.visible = true)
	if not cit.sorn_at.is_finite():      # nobody fought him: a scene run on its own
		cit.sorn_at = cit.r.at(0, cit.C.y, cit.C.z + 3.0)
	return [cit.sorn_at, cit.sorn_dir]

func _end() -> Array:
	var q := _where()
	var m: Vector3 = q[0]
	var d: Vector3 = -(q[1] as Vector3)          # from Kael to him
	var r := d.cross(Vector3.UP)
	var k0 := m - d * 1.35
	var st := {}
	var ch := Node3D.new()
	g.world_root.add_child(ch)
	c.actors.append(ch)
	_chisel(ch).scale = Vector3.ONE * 1.5
	c.after.append(func(): g._place_player(m - d * 2.4 + Vector3.UP * 0.95, _yaw(d)))
	return [
		{"dur": 5.4, "fade": [0.5, 0.0], "fov": 40.0, "hand": 0.4,
			"start": func():
				ch.visible = false
				c.put_kael(k0, _yaw(d))
				c.kael("Idle_Loop", true, 1.0, 0.0, "cut")
				st["sorn"] = c.actor("sorn_bare", m, _yaw(-d), "Idle")
				if st["sorn"] != null:
					st["sorn"].kneel()
					st["sorn"].bow(0.7),
			"cues": [[0.6, func(): c.sound("oath_breath", m, 0.0, 0.6)], [3.0, func(): c.sound("oath_breath", m, -2.0, 0.6)]],
			"from": [m - d * 2.2 + r * 2.9 + Vector3.UP * 1.3, m - d * 0.5 + Vector3.UP * 0.95], "to": [m - d * 1.9 + r * 2.3 + Vector3.UP * 1.15, m - d * 0.4 + Vector3.UP * 0.95]},
		{"dur": 7.0, "fov": 30.0, "hand": 0.4, "blur": [2.4, 0.07],
			"start": func(): if st["sorn"] != null: st["sorn"].bow(-0.35),
			"lines": [[1.4, S, "When it's you.", 1.8], [4.0, S, "When you go quiet.", 2.2]],
			"look": func(_t: float, k: float) -> Array: return _on(st["sorn"], -d, lerpf(1.6, 1.35, k), -34.0, 0.02)},
		{"dur": 6.0, "fov": 26.0, "hand": 0.4, "blur": [1.2, 0.05],      # the chisel, into his hand, and the fingers closed on it
			"start": func():
				ch.visible = true
				c.kael("Fixing_Kneeling", false, 0.0, 0.10, "cut"),
			"tick": func(t: float, _k: float, _d: float):
				var a_: Vector3 = st["sorn"].bone_at("hand_r") if is_instance_valid(st["sorn"]) else m + Vector3.UP
				var b_: Vector3 = bone("hand_l").origin
				var u := smoothstep(0.8, 3.0, t)
				ch.global_position = a_.lerp(b_, u) + Vector3.UP * (0.04 + 0.05 * sin(u * PI))
				ch.global_rotation = Vector3(0.0, _yaw(d), PI * 0.5),
			"cues": [[3.0, func(): c.sound("wood", k0, -8.0, 1.6)]],
			"look": func(_t: float, k: float) -> Array:
				var p := ch.global_position
				return [p + r * lerpf(0.62, 0.54, k) - d * 0.30 + Vector3.UP * 0.50, p + Vector3.DOWN * 0.02]},
		{"dur": 8.6, "fov": [29.0, 25.0], "hand": 0.4, "blur": [2.4, 0.07],
			"start": func():
				c.kael("Idle_Loop", true, 0.8, 0.0, "cut")
				ch.visible = false,
			"lines": [[0.6, S, "Have someone by you who'll do it.", 2.8], [3.9, S, "Don't ask them on the day.", 2.0], [6.2, S, "Ask them now.", 2.0]],
			"look": func(_t: float, k: float) -> Array: return _on(st["sorn"], -d, lerpf(1.4, 1.2, k), -30.0, 0.0)},
		{"dur": 4.6, "fov": 27.0, "hand": 0.7, "blur": [2.0, 0.09],
			"tick": func(t: float, _k: float, _d: float): c.face({"grief": 0.5 + 0.4 * smoothstep(0.0, 3.0, t)}),
			"lines": [[1.4, V, "Finish it, Kael. He's asking.", 2.6]],
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.2, 1.1, k), -22.0, -0.03)},
	]

func _given() -> Array:
	var q := _where()
	var m: Vector3 = q[0]
	var d: Vector3 = -(q[1] as Vector3)
	var r := d.cross(Vector3.UP)
	var k0 := m + r * 1.2 - d * 0.5
	var st := {}
	return [
		{"dur": 6.6, "fade": [0.5, 0.0], "fov": 36.0, "hand": 0.4,
			"start": func():
				c.put_kael(k0, _yaw(-r))
				c.kael("Sword_Idle", true, 0.6, 0.0, "cut")
				st["sorn"] = c.actor("sorn_bare", m, _yaw(-d), "Idle")
				if st["sorn"] != null:
					st["sorn"].kneel()
					st["sorn"].bow(0.6),
			"lines": [[1.6, S, "Four thousand and twelve. Put it by the door. There's room.", 3.6]],
			"from": [m - d * 4.0 - r * 0.9 + Vector3.UP * 1.0, m + r * 0.4 + Vector3.UP * 1.15], "to": [m - d * 3.5 - r * 0.8 + Vector3.UP * 1.0, m + r * 0.4 + Vector3.UP * 1.15]},
		{"dur": 3.4, "fov": 27.0, "hand": 0.8, "blur": [2.0, 0.09],
			"tick": func(t: float, _k: float, _d: float): c.face({"grief": 0.9, "blink": smoothstep(2.2, 2.6, t)}),
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.2, 1.05, k), 24.0, -0.02)},
		{"dur": 4.4, "dark": 1.0, "fov": 40.0,      # it is not shown
			"cues": [[0.5, func(): c.sound("swing_heavy", m, 2.0, 0.9)], [0.72, func(): c.sound("hit_flesh", m, 0.0, 0.7)], [2.6, func(): c.sound("hit_stone", m, -3.0, 1.6)], [3.4, func(): c.sound("hit_stone", m, -3.0, 1.6)]],
			"from": [m + Vector3.UP * 3.0, m]},
	]

func _left() -> Array:
	var q := _where()
	var m: Vector3 = q[0]
	var d: Vector3 = -(q[1] as Vector3)
	var r := d.cross(Vector3.UP)
	var k0 := m - d * 1.6
	var st := {}
	return [
		{"dur": 5.0, "fade": [0.5, 0.0], "fov": 34.0, "hand": 0.4, "blur": [3.0, 0.05],
			"start": func():
				c.put_kael(k0, _yaw(-d))
				c.kael("Walk_Loop", true, 0.75, 0.0, "cut")
				st["sorn"] = c.actor("sorn_bare", m, _yaw(-d), "Idle")
				if st["sorn"] != null:
					st["sorn"].kneel()
					st["sorn"].bow(0.3),
			"tick": func(t: float, _k: float, dt: float): c.step_kael(k0 - d * t * 0.9, dt),
			"lines": [[1.0, V, "He'll do it again. You know he will.", 3.0]],
			"from": [k0 - d * 5.2 + r * 1.0 + Vector3.UP * 1.3, m + Vector3.UP * 1.0], "to": [k0 - d * 6.2 + r * 1.2 + Vector3.UP * 1.3, m + Vector3.UP * 1.0]},
		{"dur": 6.0, "fade": [0.0, 0.9], "fov": 30.0, "hand": 0.4, "blur": [2.4, 0.06],
			"start": func(): if st["sorn"] != null: st["sorn"].work(),
			"cues": [[2.6, func(): c.sound("hit_stone", m, -2.0, 1.6)], [4.0, func(): c.sound("hit_stone", m, -2.0, 1.6)]],
			"lines": [[0.8, S, "You're a cruel boy.", 1.8]],
			"from": [m - d * 2.0 + r * 1.2 + Vector3.UP * 0.8, m + Vector3.UP * 0.8], "to": [m - d * 2.6 + r * 1.5 + Vector3.UP * 1.0, m + Vector3.UP * 0.8]},
	]

# ------------------------------------------------------------------------------------ what the furnace kept
func _edge() -> Array:
	var f := HALL + Vector3(0, 0, 21.6)
	var d := Vector3(0, 0, 1)
	var r := Vector3(-1, 0, 0)
	var k0: Vector3 = s.floor_(f - d * 1.2, 1.0, 3.0)
	var hot := _lamp(k0 + Vector3.UP * 1.2, Color("#ff7a30"), 0.0, 9.0)
	var words := HALL + Vector3(0, 3.1, 24.0)
	return [
		{"dur": 6.6, "fade": [0.8, 0.0], "fov": [34.0, 30.0], "hand": 0.35,
			"start": func():
				c.put_kael(k0, _yaw(d))
				c.kael("Idle_Loop", true, 0.7, 0.0, "cut"),
			"cues": [[0.6, func(): c.sound("wind", k0, 2.0, 0.6)]],
			"from": [words - d * 11.0 + r * 1.3 - Vector3.UP * 1.1, words], "to": [words - d * 8.6 + r * 0.6 - Vector3.UP * 0.6, words]},
		{"dur": 5.0, "fov": 27.0, "hand": 0.6, "blur": [2.0, 0.09],
			"lines": [[0.9, K, "\"The world cannot be saved by keeping it from changing.\"", 3.6]],
			"tick": func(_t: float, _k: float, _d: float): c.face({"stern": 0.2}),
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.3, 1.2, k), -22.0, -0.03)},
		{"dur": 5.6, "fov": 40.0, "hand": 0.6,
			"start": func(): c.kael("Sword_Idle", true, 0.7, 0.0, "cut"),
			"cues": [[1.0, func(): c.sound("root_burst", k0, 4.0, 0.5)], [1.1, func():
				g.combat.fx.burst("ember", bone("hand_r").origin, Vector3.UP, 3.0)
				g.combat.fx.ring(k0 + Vector3.UP * 0.1, 3.4, Color("#ff7a30"), 0.8)
				g.combat.ink.ask({"split": 0.5, "rush": 0.4})]],
			"tick": func(t: float, _k: float, _d: float):
				hot.light_energy = 5.0 * smoothstep(0.9, 1.3, t) * (1.0 - 0.6 * smoothstep(2.0, 5.0, t)) + 0.4 * sin(t * 9.0) * smoothstep(1.0, 1.4, t)
				hot.global_position = bone("hand_r").origin + Vector3.UP * 0.5
				if t > 1.0 and fmod(t, 0.12) < _d: g.combat.fx.burst("ember", bone("hand_r").origin + Vector3.UP * randf_range(0.0, 0.8), Vector3.UP, 0.7),
			"from": [k0 - d * 2.4 - r * 1.5 + Vector3.UP * 1.0, k0 + Vector3.UP * 1.25], "to": [k0 - d * 2.0 - r * 1.9 + Vector3.UP * 1.2, k0 + Vector3.UP * 1.25]},
		{"dur": 7.4, "fade": [0.0, 1.0], "fov": 46.0, "hand": 0.4,      # and it snows
			"start": func():
				c.kael("Idle_Loop", true, 0.7, 0.0, "cut")
				var sn := _smoke(k0 + Vector3.UP * 6.0, 1, 1.0)
				sn.queue_free()
				var fl = g.far.snowfall()
				if fl != null:
					fl.global_position = k0 + Vector3.UP * 8.0
					fl.preprocess = 6.0
					fl.emitting = true,
			"lines": [[2.2, K, "Snow.", 1.4]],
			"tick": func(_t: float, _k: float, dt: float): hot.light_energy = lerpf(hot.light_energy, 0.5, dt),
			"from": [k0 + d * 2.0 + r * 1.2 + Vector3.UP * 1.0, k0 + Vector3.UP * 1.7], "to": [k0 + d * 3.2 + r * 1.8 + Vector3.UP * 0.8, k0 + Vector3.UP * 3.4]},
	]

# ------------------------------------------------------------------------------------ the names of Hearth
func _names() -> Array:
	var wall := w(-127, 43.0 + 4.6, 337.0)
	var k0: Vector3 = s.floor_(w(-127, 44.0, 335.6), 0.8, 3.0)
	var d := Vector3(0, 0, 1)
	var r := Vector3(-1, 0, 0)
	var b0: Vector3 = s.floor_(k0 - r * 1.2 - d * 0.35, 0.8, 3.0)
	var st := {}
	var lamp := _lamp(b0 + Vector3.UP * 1.45 + d * 0.2, Color("#ffc074"), 2.6, 9.0)
	var ch := Node3D.new()
	g.world_root.add_child(ch)
	c.actors.append(ch)
	_chisel(ch).scale = Vector3.ONE * 1.4
	ch.visible = false
	return [
		{"dur": 7.0, "fade": [1.0, 0.0], "fov": [40.0, 35.0], "hand": 0.4,
			"start": func():
				c.put_kael(k0, _yaw(d))
				c.kael("Interact", true, 0.45, 0.0, "cut")
				st["bexa"] = c.actor("bexa", b0, _yaw((k0 + d - b0).normalized()), "Idle"),
			"cues": [[0.9, func(): c.sound("hit_stone", wall, -4.0, 1.6)], [2.3, func(): c.sound("hit_stone", wall, -4.0, 1.55)], [3.7, func(): c.sound("hit_stone", wall, -4.0, 1.6)], [5.4, func(): c.sound("hit_stone", wall, -4.0, 1.5)]],
			"tick": func(t: float, _k: float, _d: float): lamp.light_energy = 2.5 + 0.25 * sin(t * 11.0) + 0.15 * sin(t * 17.0),
			"from": [k0 - d * 4.6 - r * 1.8 + Vector3.UP * 1.9, wall - Vector3.UP * 0.6], "to": [k0 - d * 3.4 - r * 1.4 + Vector3.UP * 1.7, wall - Vector3.UP * 0.6]},
		{"dur": 5.2, "fov": 32.0, "hand": 0.4,      # the space he has left
			"start": func(): c.kael("Idle_Loop", true, 0.7, 0.0, "cut"),
			"from": [wall - d * 3.6 - r * 5.6 + Vector3.UP * 0.5, wall - r * 5.6 + Vector3.UP * 0.5], "to": [wall - d * 2.9 - r * 1.2 + Vector3.UP * 0.1, wall - r * 1.6 + Vector3.UP * 0.1]},
		{"dur": 4.6, "fov": 30.0, "hand": 0.4, "blur": [2.2, 0.07],
			"lines": [[1.2, B, "Who's that for?", 2.0]],
			"look": func(_t: float, k: float) -> Array: return _on(st["bexa"], (k0 + d - b0).normalized(), lerpf(1.4, 1.25, k), 20.0, 0.0)},
		{"dur": 4.2, "fov": 27.0, "hand": 0.6, "blur": [2.0, 0.09],
			"tick": func(t: float, _k: float, _d: float): c.face({"grief": 0.6}),
			"start": func(): c.put_kael(k0, _yaw((b0 - k0).normalized())),
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.2, 1.1, k), 26.0, -0.02)},
		# He does not say. He gives it to her handle first.
		{"dur": 6.6, "fade": [0.0, 1.2], "fov": 28.0, "hand": 0.4, "blur": [1.6, 0.05],
			"start": func():
				ch.visible = true
				if st["bexa"] != null: st["bexa"].at(b0, _yaw((k0 - b0).normalized())); st["bexa"].bow(0.5),
			"tick": func(t: float, _k: float, _d: float):
				var u := smoothstep(0.6, 2.2, t)
				var a_ := k0.lerp(b0, 0.32) + Vector3.UP * 1.06
				var e := k0.lerp(b0, 0.66) + Vector3.UP * 1.02
				var to := (b0 - k0).normalized()
				ch.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, to)), a_.lerp(e, u)),
			"cues": [[2.3, func(): c.sound("wood", b0, -8.0, 1.5)]],
			"look": func(_t: float, k: float) -> Array:
				var p := ch.global_position
				return [p - d * lerpf(1.35, 1.15, k) + Vector3.UP * 0.35, p + Vector3.UP * 0.05]},
	]
