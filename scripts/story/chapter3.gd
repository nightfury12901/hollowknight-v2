extends "res://scripts/story/chapter.gd"
## Chapter 3: Aetherion (docs/story/CHAPTER_3_AETHERION.md).

const SCENES := ["above_cloud", "throne", "the_man", "warden_end", "starfall", "drawing"]
const LIFT := Vector3(108.0, 52.0, -4.0)
const TABLE := Vector3(390.6, 84.0, -27.4)         # Ione's
const STEP := Vector3(373.0, 84.05, 22.4)
const CROWN := Vector3(544.0, 128.0, -10.0)
const PLAZA := Vector3(381.0, 84.0, -4.0)
const BACK := preload("res://assets/story/drawing_back.png")
const FRONT := preload("res://assets/story/drawing.png")

var _things: Array[Node3D] = []        # what is in her room that she tidies round
var _near := false
var end_ := {}                         # where it lies: {"skull", "face"}

func places() -> Array:
	return [
		{"id": "c3.lift", "at": LIFT, "r": 13.0, "dy": 5.0, "run": func(): s.scene("above_cloud")},
		{"id": "c3.carts", "at": Vector3(152.0, 52.0, -14.0), "r": 9.0, "dy": 6.0, "need": ["lore.a_viaduct_tally"], "wait": 0.8, "say": [[K, "Nine days of carts. All of them going out."], [V, "They packed the stars and forgot the bread. People do."]]},
		{"id": "c3.ione_king", "at": TABLE, "r": 9.0, "dy": 5.0, "need": ["dlg.ione.meet"], "wait": 1.6, "say": [[K, "She keeps moving that horse."], [V, "Leave her, Kael. Some doors are kind when they're shut."]]},
		{"id": "c3.rain", "at": TABLE, "r": 7.0, "dy": 5.0, "need": ["lore.a_weather_book", "dlg.ione.meet"], "wait": 0.5, "say": [
			["IONE", "We had clear skies for sixty years. I was so proud of them."], [K, "Where did the rain go?"], ["IONE", "The coast."], [K, "And the frost?"], ["IONE", "North. There were people there."], ["IONE", "I checked those figures. They were correct."]]},
		{"id": "c3.understand", "at": TABLE, "r": 7.0, "dy": 5.0, "need": ["story.c3.throne", "dlg.ione.meet"], "wait": 0.5, "say": [[K, "The Orrery showed me something. It hasn't happened."], ["IONE", "Seeing something doesn't mean you understand it."]]},
		{"id": "c3.drawing", "at": TABLE, "r": 8.0, "dy": 5.0, "need": ["boss.warden.defeated"], "run": func(): s.scene("drawing")},
	]

func glimpses() -> Array:
	return [
		{"id": "c3.g_rail", "at": Vector3(383.0, 84.05, 29.4), "yaw": 180.0, "from": 34.0, "to": 10.0, "dy": 9.0, "clip": "Idle", "need": ["dlg.ione.meet"], "say": [[K, "He was looking at the island."], [V, "Everyone looks at it, from here."]]},
		{"id": "c3.g_chair", "at": Vector3(364.0, 93.05, -62.0), "yaw": 180.0, "from": 26.0, "to": 8.0, "dy": 6.0, "clip": "Read", "not": ["lore.a_weather_book"]},
		{"id": "c3.g_engine", "at": Vector3(538.0, 84.5, -18.0), "yaw": 60.0, "from": 22.0, "to": 8.0, "dy": 6.0, "clip": "Idle_FoldArms_Loop", "need": ["story.c3.broke"], "not": ["boss.warden.defeated"]},
	]

func flag(id: String) -> void:
	match id:
		"lore.a_weather_book":
			s.talk("c3.book", [[K, "Rain, moved to the coast. They could move the rain."], [K, "Did they ask who was standing under it?"], [V, "They were asked not to write that down."]], 2.0)
		"lore.a_warden_steps":
			s.talk("c3.ninth", [[K, "It went round. Something that size, and it went round a flower."], [V, "...Yes. It would."]], 1.6)
		"puzzle.a_align.solved": s.after(5.0, _throne)
		"lore.a_hall_of_bearers": s.after(0.5, _the_man)

func tick(p: Vector3) -> void:
	if _things.is_empty():
		return
	# Each time he comes back there is one more thing, and she has tidied round it.
	var d := p.distance_to(TABLE)
	if d > 45.0 and _near:
		_near = false
	elif d < 12.0 and not _near:
		_near = true
	if d > 45.0 and d < 60.0 or d > 200.0:
		if GameState.has_flag("dlg.ione.meet") and not _away:
			_away = true
			GameState.set_flag("story.c3.visits", int(GameState.get_flag("story.c3.visits", 0)) + 1)
			_lay_out()
	elif d < 12.0:
		_away = false

var _away := false
func _lay_out() -> void:
	var n := int(GameState.get_flag("story.c3.visits", 0))
	for i in _things.size():
		_things[i].visible = i <= n
		for x in _things[i].find_children("*", "Interactable", true, false):
			(x as Node3D).set("radius", 1.8 if i <= n else 0.0)

func furnish() -> void:
	if g.aetherion == null:
		return
	_her_things()
	_step()
	s.interact(CROWN + Vector3(0, 0.15, -29.0), "Let go, over", "the edge of the Crown", func(_gm): s.scene("starfall"), {"id": "story:fall", "radius": 3.4, "color": Color("#8fc8ff"),
		"condition": func() -> bool: return GameState.has_flag("boss.warden.defeated") and s.quiet() and not GameState.has_flag("cine.starfall.seen"), "blocked": ""})

func _piece(parent: Node3D, size: Vector3, at: Vector3, col: Color, turn := Vector3.ZERO) -> void:
	var b := CapsuleMesh.new()
	b.radius = 0.5
	b.height = 1.6
	thing(parent, b, Transform3D(Basis.from_euler(turn) * Basis.from_scale(Vector3(size.x, size.y / 1.6, size.z)), at), col, 0.75)

func _her_things() -> void:
	var top: Vector3 = s.floor_(TABLE + Vector3(0.35, 1.4, 0.45), 0.2, 1.5)
	if top.y < TABLE.y + 0.4:      # nothing solid there: a small stand of its own
		var st := CylinderMesh.new()
		st.top_radius = 0.42
		st.bottom_radius = 0.34
		st.height = 0.84
		thing(s.props, st, Transform3D(Basis.IDENTITY, TABLE + Vector3(0.35, 0.42, 1.05)), Color("#5a4636"), 0.8)
		top = TABLE + Vector3(0.35, 0.84, 1.05)
	var oak := Color("#9a7145")
	for i in 4:
		var h := Node3D.new()
		s.props.add_child(h)
		_things.append(h)
	var horse := _things[0]
	horse.global_position = top + Vector3(0, 0, 0)
	horse.rotation.y = 0.7
	_piece(horse, Vector3(0.05, 0.13, 0.05), Vector3(0, 0.085, 0), oak, Vector3(PI * 0.5, 0, 0))
	for q in [[-0.016, -0.045], [0.016, -0.045], [-0.016, 0.045], [0.016, 0.045]]:
		_piece(horse, Vector3(0.018, 0.075, 0.018), Vector3(q[0], 0.036, q[1]), oak.darkened(0.12))
	_piece(horse, Vector3(0.034, 0.09, 0.036), Vector3(0, 0.125, -0.062), oak, Vector3(-0.55, 0, 0))
	_piece(horse, Vector3(0.03, 0.07, 0.032), Vector3(0, 0.158, -0.092), oak, Vector3(-1.9, 0, 0))
	_piece(horse, Vector3(0.012, 0.06, 0.014), Vector3(0, 0.08, 0.075), oak.darkened(0.3), Vector3(0.6, 0, 0))
	var blue := _things[1]
	blue.global_position = top + Vector3(0.24, 0, 0.10)
	thing(blue, cup(), Transform3D(Basis.from_scale(Vector3.ONE * 0.95)), Color("#3f6fb0"), 0.2)
	var bird := _things[2]
	bird.global_position = top + Vector3(-0.20, 0, 0.16)
	_piece(bird, Vector3(0.045, 0.10, 0.05), Vector3(0, 0.038, 0), Color("#b08a5c"), Vector3(PI * 0.42, 0, 0))
	_piece(bird, Vector3(0.032, 0.036, 0.034), Vector3(0, 0.068, -0.044), Color("#b08a5c"))
	_piece(bird, Vector3(0.008, 0.03, 0.008), Vector3(0, 0.066, -0.066), Color("#6d5338"), Vector3(PI * 0.5, 0, 0))
	var coat := _things[3]
	coat.global_position = s.floor_(TABLE + Vector3(-1.5, 0.4, 0.4))
	var pole := CylinderMesh.new()
	pole.top_radius = 0.02
	pole.bottom_radius = 0.028
	pole.height = 1.6
	thing(coat, pole, Transform3D(Basis.IDENTITY, Vector3(0, 0.8, 0)), Color("#4a3a2c"), 0.8)
	var wool := lathe(PackedVector2Array([Vector2(0.03, 1.42), Vector2(0.075, 1.40), Vector2(0.115, 1.33), Vector2(0.12, 1.15), Vector2(0.145, 0.98), Vector2(0.17, 0.86), Vector2(0.155, 0.87)]), 18)
	thing(coat, wool, Transform3D(Basis.from_scale(Vector3(1.15, 1, 0.62)), Vector3(0, 0, 0.05)), Color("#8a5a2f"), 1.0)
	for sd in [-1.0, 1.0]:
		_piece(coat, Vector3(0.062, 0.34, 0.06), Vector3(0.155 * sd, 1.18, 0.05), Color("#80522a"), Vector3(0, 0, 0.16 * sd))
	var r = g.region
	r.interact(horse, Vector3(0, -0.9, 0.5), "Ask about", "the wooden horse", func(_g): s.talk("c3.horse", [[K, "Is that your child's?"], ["IONE", "I never had children."], [K, "..."]]), {"id": "story:horse", "radius": 1.8, "height": 1.2, "color": Color("#ffe0a0"), "condition": func() -> bool: return not s.did("c3.horse") and GameState.has_flag("dlg.ione.meet"), "blocked": ""})
	r.interact(coat, Vector3(0, 0, 0.7), "Ask about", "the small coat", func(_g): s.talk("c3.coat", [[K, "Whose is the coat?"], ["IONE", "It's been there since I moved in."], ["IONE", "...I've always lived here."]]), {"id": "story:coat", "radius": 1.8, "height": 1.5, "color": Color("#ffe0a0"), "condition": func() -> bool: return coat.visible and not s.did("c3.coat"), "blocked": ""})
	_lay_out()

## A dried flower on the step, and one print the size of a cart that goes carefully round it.
func _step() -> void:
	var f := Node3D.new()
	s.props.add_child(f)
	f.global_position = s.floor_(STEP, 0.6, 2.0) + Vector3.UP * 0.012
	var stem := CylinderMesh.new()
	stem.top_radius = 0.005
	stem.bottom_radius = 0.006
	stem.height = 0.24
	thing(f, stem, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 0.01, 0)), Color("#6b6338"), 1.0)
	for i in 7:
		var a := TAU * i / 7.0
		_piece(f, Vector3(0.022, 0.06, 0.008), Vector3(sin(a) * 0.035, 0.016, -0.13 + cos(a) * 0.035), Color("#b9836a"), Vector3(PI * 0.5, a, 0))
	var pr := Node3D.new()
	s.props.add_child(pr)
	pr.global_position = f.global_position + Vector3(0.15, -0.004, 1.25)
	var sh := Shader.new()
	sh.code = "shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
float blob(vec2 p, vec2 c, vec2 r) { return length((p - c) / r); }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d = blob(p, vec2(0.0, 0.34), vec2(0.40, 0.34));
	d = min(d, blob(p, vec2(-0.52, -0.22), vec2(0.15, 0.40)));
	d = min(d, blob(p, vec2(-0.16, -0.40), vec2(0.15, 0.44)));
	d = min(d, blob(p, vec2(0.22, -0.40), vec2(0.15, 0.44)));
	d = min(d, blob(p, vec2(0.56, -0.20), vec2(0.15, 0.40)));
	float n = fract(sin(dot(floor(p * 60.0), vec2(12.9, 78.2))) * 43758.5);
	float in_ = 1.0 - smoothstep(0.80, 1.0, d);
	float lip = smoothstep(0.9, 1.0, d) * (1.0 - smoothstep(1.02, 1.16, d));
	ALBEDO = mix(vec3(0.07, 0.075, 0.09), vec3(0.72, 0.70, 0.66), lip);
	ROUGHNESS = 1.0;
	ALPHA = max(in_ * (0.52 + 0.12 * n), lip * 0.4);
}"
	var m := ShaderMaterial.new()
	m.shader = sh
	var pl := PlaneMesh.new()
	pl.size = Vector2(2.3, 2.3)
	var mi := MeshInstance3D.new()
	mi.mesh = pl
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pr.add_child(mi)

# ------------------------------------------------------------------------------------ what has not happened
func _throne() -> void:
	if s.did("c3.throne"):
		return
	if not s.quiet():
		s.after(2.0, _throne)
		return
	s.mark("c3.throne")
	s.scene("throne", func(): s.talk("", [[K, "That was me."], [V, "You looked happy, Kael. I haven't seen you happy."]], 1.0), true)

const INK := {"drain": 0.9, "corner": 0.8, "keep": 0.7, "paper": 0.2}

## Between him and the great rings there is a chair that was not there, and he is in it.
func _throne_shots() -> Array:
	var at := Vector3(374.0, 110.05, -124.6)
	at = s.floor_(at + Vector3.UP, 1.0, 3.0)
	var k0: Vector3 = s.floor_(Vector3(374.0, 111.0, -118.0), 1.0, 3.0)
	var d := Vector3(0, 0, 1)      # the way the chair looks
	var r := d.cross(Vector3.UP)
	var km = g.kael_model
	var seat := Node3D.new()
	g.world_root.add_child(seat)
	c.actors.append(seat)
	seat.global_transform = Transform3D(Basis(Vector3.UP, PI), at)
	seat.visible = false
	var ink_ := Color("#14121a")
	for e in [[Vector3(0.86, 0.40, 0.80), Vector3(0, 0.20, 0.06)], [Vector3(0.92, 1.75, 0.14), Vector3(0, 0.875, 0.42)], [Vector3(0.14, 0.70, 0.80), Vector3(-0.52, 0.35, 0.06)], [Vector3(0.14, 0.70, 0.80), Vector3(0.52, 0.35, 0.06)], [Vector3(2.2, 0.14, 2.2), Vector3(0, -0.02, 0)]]:
		var b := BoxMesh.new()
		b.size = e[0]
		thing(seat, b, Transform3D(Basis.IDENTITY, e[1]), ink_, 0.45, 0.4)
	for i in 7:      # seven points over his head
		var b := BoxMesh.new()
		b.size = Vector3(0.075, 0.40 + 0.24 * (3 - absi(i - 3)), 0.075)
		var lean := Basis(Vector3.BACK, (3 - i) * 0.13)
		thing(seat, b, Transform3D(lean, Vector3(-0.42 + 0.14 * i, 1.70, 0.42) + lean * Vector3(0, b.size.y * 0.5, 0)), ink_, 0.4, 0.5)
	var star := OmniLight3D.new()
	star.light_color = Color("#d8e4ff")
	star.light_energy = 3.2
	star.omni_range = 8.0
	seat.add_child(star)
	star.position = Vector3(1.3, 2.9, -2.6)
	var was: Color = km.eyes.albedo_color if km.eyes != null else Color.WHITE
	c.after.append(func():
		if km.eyes != null: km.eyes.albedo_color = was
		c.put_kael(k0, 0.0)
		g.player.global_position = k0 + Vector3.UP * 0.95
		_hide("halden", false))
	return [
		{"dur": 3.4, "fov": 27.0, "hand": 0.6, "blur": [2.0, 0.09],
			"start": func():
				_hide("halden", true)
				c.put_kael(k0, 0.0)
				c.kael("Idle_Loop", true, 0.8, 0.0, "cut"),
			"cues": [[0.2, func(): c.sound("wind", k0, -4.0, 0.7)], [2.6, func(): c.sound("void", k0, 0.0, 0.45)]],
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.5, 1.15, k), 22.0, -0.02)},
		{"dur": 5.4, "fov": [50.0, 44.0], "hand": 0.9, "ink": INK,
			"start": func():
				seat.visible = true
				preload("res://scripts/story/chapter2.gd").sit(km)
				c.put_kael(at, PI)
				c.kael("Sit", true, 0.5, 0.0, "cut"),
			"from": [k0 + Vector3.UP * 1.6, at + Vector3.UP * 1.7], "to": [k0 - d * 1.9 + Vector3.UP * 1.55, at + Vector3.UP * 1.5]},
		{"dur": 5.0, "fov": 40.0, "hand": 0.4, "ink": INK,
			"cues": [[0.6, func(): c.sound("oath_breath", at, 0.0, 0.5)]],
			"from": [at + d * 3.2 - r * 1.2 + Vector3.UP * 0.5, at + Vector3.UP * 1.25], "to": [at + d * 2.5 - r * 0.9 + Vector3.UP * 0.55, at + Vector3.UP * 1.2]},
		{"dur": 5.0, "fov": 25.0, "hand": 0.3, "ink": INK, "blur": [2.0, 0.08],
			"start": func(): if km.eyes != null: km.eyes.albedo_color = Color(0.01, 0.01, 0.015),
			"tick": func(_t: float, _k: float, _d: float): c.face({"stern": 0.0, "grief": 0.0, "pain": 0.0}),
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.35, 1.0, k), 8.0, -0.04)},
		{"dur": 3.6, "fov": 27.0, "hand": 0.9, "ink": {}, "blur": [2.0, 0.09],
			"start": func():
				if km.eyes != null: km.eyes.albedo_color = was
				seat.visible = false
				c.put_kael(k0, 0.0)
				c.kael("Idle_Loop", true, 1.3, 0.0, "cut")
				g.combat.ink.ask({"split": 1.0}),
			"tick": func(t: float, _k: float, _d: float): c.face({"grief": 0.7 * smoothstep(0.0, 0.8, t)}),
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.2, 1.3, k), 22.0, -0.02)},
	]

func _hide(id: String, on: bool) -> void:
	var pp = g.aetherion.location("People")
	if pp == null:
		return
	for e in pp.folk.people:
		if String((e["o"] as Dictionary).get("id", "")) == id:
			(e["node"] as Node3D).visible = not on

# ------------------------------------------------------------------------------------ the man
func _the_man() -> void:
	if s.did("c3.broke"):
		return
	if not s.quiet():
		s.after(1.0, _the_man)
		return
	s.mark("c3.broke")
	s.scene("the_man", func():
		_carved()
		s.talk("c3.told", [[K, "'Its guardian broke it. They call him Hollow.'"], [K, "You told me the Seventh broke it."], [V, "I told you what I was told."], [V, "You're angry. You should be."], [V, "Let's find him, you and I. And ask him why."]], 1.2), true)

## Seven blades beaten out of one band, for seven people.
func _crown_mesh(only := -1) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 24
	var at := func(p: int, q: int, k: float, thick: float) -> Vector3:
		var u := float(q) / n - 0.5
		var a := (float(p) + u) * TAU / 7.0
		var y := lerpf(0.0, 0.056 + 0.175 * pow(maxf(0.0, 1.0 - absf(u) * 2.7), 1.7), k)
		var r := 0.172 + y * 0.16 + thick * (1.0 - 0.6 * y / 0.23)
		return Vector3(cos(a) * r, y, sin(a) * r)
	for p in 7:
		if only >= 0 and p != only:
			continue
		for q in n:
			for v in 4:
				var k0 := v / 4.0
				var k1 := (v + 1) / 4.0
				var o := [at.call(p, q, k0, 0.005), at.call(p, q + 1, k0, 0.005), at.call(p, q + 1, k1, 0.005), at.call(p, q, k1, 0.005)]
				var i := [at.call(p, q, k0, -0.005), at.call(p, q + 1, k0, -0.005), at.call(p, q + 1, k1, -0.005), at.call(p, q, k1, -0.005)]
				for w in [0, 2, 1, 0, 3, 2]: st.add_vertex(o[w])
				for w in [0, 1, 2, 0, 2, 3]: st.add_vertex(i[w])
				if v == 3:
					for e in [o[3], i[2], o[2], o[3], i[3], i[2]]: st.add_vertex(e)
	st.generate_normals()
	return st.commit()

## A tired man, with his back to us, and what he could not go on carrying.
func _man_shots() -> Array:
	var h = g.combat.ink.shadow
	var m: Vector3 = s.floor_(Vector3(497.0, 86.0, -15.6), 1.0, 3.0)
	var d := Vector3(-1, 0, 0)
	var r := d.cross(Vector3.UP)
	var k0: Vector3 = s.floor_(Vector3(505.0, 86.0, -15.6), 1.0, 3.0)
	var c0 := m + d * 0.74 + Vector3.UP * 1.36
	var crown := Node3D.new()
	g.world_root.add_child(crown)
	c.actors.append(crown)
	crown.global_position = c0
	crown.visible = false
	thing(crown, _crown_mesh(), Transform3D.IDENTITY, Color("#c9a050"), 0.34, 0.95, 0.35)
	for y in [0.006, 0.052]:
		var hoop := TorusMesh.new()
		hoop.inner_radius = 0.165
		hoop.outer_radius = 0.181
		hoop.rings = 64
		thing(crown, hoop, Transform3D(Basis.IDENTITY, Vector3(0, y, 0)), Color("#e2bd6c"), 0.25, 0.95, 0.5)
	var bits: Array[MeshInstance3D] = []
	var broken := Node3D.new()
	g.world_root.add_child(broken)
	c.actors.append(broken)
	broken.global_position = c0
	broken.visible = false
	for i in 7:
		bits.append(thing(broken, _crown_mesh(i), Transform3D.IDENTITY, Color("#c9a050"), 0.34, 0.95, 0.6))
	var scatter := func(t: float):      # each goes its own way, turning, and falls
		if t < 0.0: return
		for i in 7:
			var a := TAU * i / 7.0
			var out_ := Vector3(cos(a), 0.0, sin(a))
			var spin := Basis(out_.cross(Vector3.UP).normalized().rotated(Vector3.UP, i * 0.9), t * (5.0 + i * 1.3))
			var mid := out_ * 0.17 + Vector3.UP * 0.08
			var to_ := out_ * (1.5 + 0.5 * sin(i * 2.3)) * t + Vector3.UP * ((1.1 + 0.35 * cos(i * 1.7)) * t - 3.6 * t * t)
			bits[i].transform = Transform3D(Basis.IDENTITY, mid + to_) * Transform3D(spin, Vector3.ZERO) * Transform3D(Basis.IDENTITY, -mid)
	var lit := OmniLight3D.new()
	lit.light_color = Color("#ffe3a0")
	lit.light_energy = 4.5
	lit.omni_range = 10.0
	crown.add_child(lit)
	var shake := [0.0]
	c.after.append(func():
		if h != null:
			h.uncrowned()
			h.go(0.3))
	var held := func(t: float):
		crown.global_position = c0 + Vector3(sin(t * 31.0), sin(t * 37.0), sin(t * 29.0)) * 0.006 * float(shake[0])
	var look := INK.duplicate()
	look["paper"] = 0.35
	return [
		{"dur": 5.6, "fov": [42.0, 36.0], "hand": 0.5, "ink": look,
			"start": func():
				c.put_kael(k0, atan2(-d.x, -d.z))
				c.kael("Idle_Loop", true, 0.7, 0.0, "cut")
				crown.visible = true
				if h != null:
					h.stand(m, atan2(-d.x, -d.z), "Idle_Loop", 0.9)
					h.edges(false),
			"cues": [[1.6, func(): c.sound("oath_breath", m, 0.0, 0.7)]],
			"from": [k0 - d * 2.2 + r * 1.0 + Vector3.UP * 1.7, m + Vector3.UP * 1.3], "to": [k0 - d * 0.4 + r * 0.8 + Vector3.UP * 1.65, m + Vector3.UP * 1.3]},
		{"dur": 6.6, "fov": 36.0, "hand": 0.5, "ink": look,
			"start": func(): if h != null: h.play("Push_Loop", true, 0.25),
			"cues": [[0.4, func(): c.sound("oath_breath", m, 2.0, 0.6)]],
			"tick": func(t: float, _k: float, _d: float):
				shake[0] = smoothstep(2.0, 6.0, t)
				held.call(t),
			"lines": [[1.2, "THE MAN", "No more. Please. No more.", 3.8]],
			"from": [m - d * 1.5 + r * 2.1 + Vector3.UP * 1.5, m + d * 0.3 + Vector3.UP * 1.45], "to": [m - d * 1.0 + r * 1.8 + Vector3.UP * 1.5, m + d * 0.4 + Vector3.UP * 1.45]},
		{"dur": 3.4, "fov": 24.0, "hand": 1.0, "ink": look,
			"tick": func(t: float, _k: float, _d: float):
				shake[0] = 1.0 + 2.5 * smoothstep(0.0, 1.7, t)
				held.call(t)
				scatter.call((t - 1.9) * 0.62),
			"cues": [[0.2, func(): c.sound("sword_draw", c0, 0.0, 0.5)],
				[1.9, func():      # all seven at once
					crown.visible = false
					broken.visible = true
					c.sound("chain_snap", c0, 8.0, 0.55)
					c.sound("stone_shift", c0, 6.0, 0.6)
					g.cam_shake = maxf(g.cam_shake, 0.9)
					g.combat.ink.ask({"split": 1.0, "rush": 0.8})
					g.combat.fx.burst("metal", c0, Vector3.UP, 0.35)]],
			"from": [c0 + r * 1.9 + Vector3.UP * 0.35, c0 + Vector3.UP * 0.06], "to": [c0 + r * 1.7 + Vector3.UP * 0.35, c0 + Vector3.UP * 0.06]},
		{"dur": 4.6, "fov": 40.0, "hand": 0.4, "ink": look,
			"start": func():
				if h != null: h.play("Fixing_Kneeling", false, 0.5)
				lit.light_energy = 0.0,
			"cues": [[0.9, func(): c.sound("oath_breath", m, 0.0, 0.5)]],
			"from": [m - d * 4.4 + r * 1.9 + Vector3.UP * 0.7, m + Vector3.UP * 0.9], "to": [m - d * 3.8 + r * 1.6 + Vector3.UP * 0.7, m + Vector3.UP * 0.8]},
		# What gets up is wearing his clothes, and what is left of it.
		{"dur": 5.0, "fade": [0.0, 0.7], "fov": 38.0, "hand": 0.4, "ink": look,
			"start": func():
				if h != null:
					h.crowned()
					h.play("Idle_Loop")
				c.sound("void", m, 3.0, 0.4),
			"cues": [[3.2, func(): if h != null: h.go(1.6)]],
			"from": [m - d * 3.6 - r * 1.2 + Vector3.UP * 0.8, m + Vector3.UP * 1.5], "to": [m - d * 2.4 - r * 0.8 + Vector3.UP * 1.2, m + Vector3.UP * 1.85]},
	]

func _carved() -> void:
	if g.aetherion == null or _things.is_empty():
		return
	g.kit.inscription(s.props, Vector3(506.0, 87.4, -23.6), 180.0, "ITS GUARDIAN BROKE IT\nTHEY CALL HIM HOLLOW", Vector2(4.4, 1.2), 44, Color("#f0dcae"))

# ------------------------------------------------------------------------------------ Vaelthar
## It has come up over the edge and its eye is level with his. warden_unbound.gd waits this long, and says these.
const MEET := [[0.5, "VAELTHAR", "I have seen you seated.", 2.6], [3.5, K, "That hasn't happened.", 1.9], [5.8, "VAELTHAR", "No. That is why I am here.", 2.8]]

## It lies where it fell. Called by the fight once it is still. `rig`: its bones (dragon_rig.gd).
func dragon_end(rig, fw: Vector3) -> void:
	end_ = {"rig": rig, "face": fw}      # its body is being moved this very frame: where its head is, is asked later
	s.after(1.9, func(): s.scene("warden_end", Callable(), true))

func shots(id: String) -> Array:
	if g.aetherion == null:
		return []
	match id:
		"above_cloud": return _above_cloud()
		"throne": return _throne_shots()
		"the_man": return _man_shots()
		"warden_end": return _goodbye()
		"starfall": return _starfall()
		"drawing": return _drawing()
	return []

## White, and then the sky. He laughs, and looks round to see who it was.
func _above_cloud() -> Array:
	var k0: Vector3 = s.kael()
	var d := Vector3(1, 0, 0.02).normalized()
	var r := d.cross(Vector3.UP)
	var fog := MeshInstance3D.new()
	var km = g.kael_model
	return [
		{"dur": 3.6, "fade": [1.2, 0.0], "fov": 27.0, "hand": 0.8, "blur": [2.0, 0.10],
			"start": func():
				c.put_kael(k0, atan2(-d.x, -d.z))
				c.kael("Idle_Loop", true, 0.7, 0.0, "cut")
				km.scene_fix = func(m): m._turn_global(int(m.bone["neck_01"]), Quaternion(Vector3.RIGHT, -0.22 * smoothstep(1.2, 2.8, m.scene_t))),
			"tick": func(t: float, _k: float, _d: float): c.face({"blink": 0.75 * (1.0 - smoothstep(1.0, 2.0, t))}),
			"cues": [[0.4, func(): c.sound("wind", k0, 0.0, 1.0)]],
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.0, 1.25, k), 30.0, 0.0)},
		{"dur": 7.0, "fov": [44.0, 52.0], "hand": 0.35,
			"from": [k0 - d * 2.6 + r * 0.9 + Vector3.UP * 1.5, k0 + d * 30.0 + Vector3.UP * 6.0], "to": [k0 - d * 4.8 + r * 1.7 + Vector3.UP * 1.9, k0 + d * 60.0 + Vector3.UP * 13.0]},
		{"dur": 5.2, "fov": 26.0, "hand": 0.8, "blur": [2.0, 0.10],
			"start": func(): km.scene_fix = func(m):
				var t: float = c.shot_t
				m._turn_global(int(m.bone["neck_01"]), Quaternion(Vector3.RIGHT, -0.20 * smoothstep(0.6, 0.9, t) * (1.0 - smoothstep(1.7, 2.2, t))) * Quaternion(Vector3.UP, -0.62 * smoothstep(2.7, 3.3, t))),
			"tick": func(t: float, _k: float, _d: float):
				var ha := smoothstep(0.7, 0.8, t) * (1.0 - smoothstep(1.7, 1.9, t))
				c.face({"talk": ha * (0.35 + 0.35 * absf(sin(t * 13.0))), "blink": 0.35 * ha}),
			"lines": [[0.75, K, "Ha.", 1.1]],
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.2, 1.05, k), -22.0, 0.0) if c.shot_t < 0.1 else _still(lerpf(1.2, 1.05, k), d, r)},
	]

## A lens that does not go round with his head.
func _still(dist: float, d: Vector3, r: Vector3) -> Array:
	var h: Vector3 = g.kael_model.head_at()
	return [h + (d * 0.93 - r * 0.38).normalized() * dist, h]

func _goodbye() -> Array:
	var sk: Vector3 = end_["rig"].at["skull"] if is_instance_valid(end_.get("rig")) else CROWN + Vector3.UP
	var fw: Vector3 = end_.get("face", Vector3.LEFT)
	var rt := fw.cross(Vector3.UP)
	var fl: Vector3 = s.floor_(Vector3(sk.x, CROWN.y + 0.2, sk.z) + rt * 2.0 + fw * 0.2, 1.0, 3.0)
	var to := ((sk - fl) * Vector3(1, 0, 1)).normalized()
	var yaw := atan2(-to.x, -to.z)
	c.after.append(func(): g.player.global_position = fl + Vector3.UP * 0.95)
	return [
		{"dur": 5.4, "fade": [0.5, 0.0], "fov": 40.0, "hand": 0.4,
			"start": func():
				c.put_kael(fl, yaw)
				c.kael("Fixing_Kneeling", true, 0.25, 0.0, "cut"),
			"cues": [[1.0, func(): c.sound("warden_effort", sk, -2.0, 0.55)]],
			"lines": [[1.4, "VAELTHAR", "I looked... through every road.", 3.4]],
			"from": [fl + rt * 3.4 + fw * 3.4 + Vector3.UP * 1.3, sk + Vector3.UP * 0.2], "to": [fl + rt * 2.7 + fw * 2.8 + Vector3.UP * 1.2, sk + Vector3.UP * 0.2]},
		{"dur": 5.6, "fov": 34.0, "hand": 0.5, "blur": [2.4, 0.07],
			"start": func():
				c.put_kael(fl, yaw)
				c.kael("Crouch_Idle_Loop", true, 0.5, 0.0, "cut")
				g.kael_model.scene_fix = func(m): m._turn_global(int(m.bone["neck_01"]), Quaternion(Vector3.RIGHT, -0.28)),
			"lines": [[0.4, "VAELTHAR", "There was one where you said no. Only one.", 3.4], [4.0, K, "How do I find it?", 1.5]],
			"tick": func(t: float, _k: float, _d: float): c.face({"grief": 0.6, "talk": 0.5 * smoothstep(4.0, 4.1, t) * (1.0 - smoothstep(4.9, 5.1, t))}),
			"look": func(_t: float, k: float) -> Array: return _still(lerpf(1.25, 1.05, k), to, to.cross(Vector3.UP))},
		{"dur": 8.0, "fov": [34.0, 26.0], "hand": 0.4,
			"cues": [[0.3, func(): c.sound("warden_effort", sk, -6.0, 0.5)], [6.4, func(): c.sound("oath_breath", sk, 2.0, 0.4)]],
			"lines": [[0.6, "VAELTHAR", "I could not see... your hand.", 2.8], [4.2, "VAELTHAR", "You were holding someone's.", 3.0]],
			"from": [sk + rt * 2.2 + fw * 2.6 + Vector3.UP * 0.7, sk], "to": [sk + rt * 1.8 + fw * 2.1 + Vector3.UP * 0.6, sk + Vector3.UP * 0.1]},
		# It looks at the sky until it is not looking at anything.
		{"dur": 5.6, "fade": [0.0, 0.9], "fov": 46.0, "hand": 0.3,
			"start": func(): c.kael("Fixing_Kneeling", true, 0.2, 0.0, "cut"),
			"from": [fl + rt * 4.6 - fw * 1.6 + Vector3.UP * 1.0, sk + Vector3.UP * 0.8], "to": [fl + rt * 6.0 - fw * 2.4 + Vector3.UP * 1.6, sk + Vector3.UP * 6.5]},
	]

## The light has gone out of the dragon and into the blade. He steps off.
func _starfall() -> Array:
	var out := Vector3(0, 0, -1)      # the open bay in the gallery, and its rail
	var k0: Vector3 = s.floor_(CROWN + out * 32.2 + Vector3.UP, 1.0, 3.0)
	var r := out.cross(Vector3.UP)
	var land: Vector3 = s.floor_(PLAZA + Vector3(0, 1, 3.0), 1.0, 4.0)
	var sky := land + Vector3(16.0, 46.0, 4.0)
	var glow := OmniLight3D.new()
	glow.light_color = Color("#a9c8ff")
	glow.omni_range = 9.0
	glow.light_energy = 0.0
	g.world_root.add_child(glow)
	c.actors.append(glow)
	var streak := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.02
	cone.bottom_radius = 0.26
	cone.height = 13.0
	streak.mesh = cone
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_color = Color(0.55, 0.72, 1.0, 0.32)
	streak.material_override = m
	streak.visible = false
	g.world_root.add_child(streak)
	c.actors.append(streak)
	c.after.append(func(): g._place_player(land + Vector3.UP * 0.95, 0.0))
	return [
		{"dur": 3.6, "fov": 34.0, "hand": 0.5,
			"start": func():
				c.put_kael(k0, atan2(-out.x, -out.z))
				c.kael("Sword_Idle", true, 0.8, 0.0, "cut"),
			"lines": [[0.6, V, "It gave you the last of its light. Trust it.", 2.6]],
			"tick": func(t: float, _k: float, _d: float):
				glow.global_position = k0 + Vector3.UP * 1.1
				glow.light_energy = 3.0 * smoothstep(0.4, 2.2, t),
			"from": [k0 - out * 3.4 + r * 1.3 + Vector3.UP * 1.8, k0 + out * 20.0 + Vector3.UP], "to": [k0 - out * 2.6 + r * 1.0 + Vector3.UP * 2.0, k0 + out * 20.0 + Vector3.DOWN * 4.0]},
		{"dur": 1.3, "fov": 50.0, "hand": 1.0,
			"start": func(): c.kael("Jump_Loop" if g.kael_model.has_move("Jump_Loop") else "Idle_Loop"),
			"tick": func(t: float, _k: float, dt: float):
				g.player.global_position += (out * 4.0 + Vector3.UP * (5.2 - 13.0 * t)) * dt
				glow.global_position = g.player.global_position,
			"from": [k0 - out * 2.6 + r * 1.0 + Vector3.UP * 2.0, k0 + out * 3.0 + Vector3.UP * 1.4], "to": [k0 - out * 1.0 + r * 0.8 + Vector3.UP * 2.3, k0 + out * 5.0 + Vector3.DOWN * 0.4]},
		{"dur": 1.7, "fov": 58.0, "hand": 1.6, "ease": "in",
			"start": func():
				streak.visible = true
				c.sound("wing_beat", sky, 2.0, 1.4),
			"tick": func(t: float, _k: float, _d: float):
				var p := sky.lerp(land + Vector3.UP * 0.9, pow(clampf(t / 1.7, 0.0, 1.0), 1.7))
				g.player.global_position = p
				glow.global_position = p
				glow.light_energy = 7.0
				var u := (sky - land).normalized()
				streak.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, u)), p + u * 6.6),
			"look": func(t: float, _k: float) -> Array:
				var p := sky.lerp(land + Vector3.UP * 0.9, pow(clampf(t / 1.7, 0.0, 1.0), 1.7))
				return [land + Vector3(-6.5, 1.1, 5.0), p]},
		{"dur": 3.4, "fov": 46.0, "hand": 0.8,
			"start": func():
				streak.visible = false
				c.put_kael(land, atan2(4.6, -4.0))
				c.kael("Jump_Land" if g.kael_model.has_move("Jump_Land") else "Idle_Loop", false, 0.55, 0.0, "cut")
				g.cam_shake = 1.2
				g.play_rumble()
				g.combat.fx.crack(land, 4.0, Color(0.35, 0.5, 0.9))
				g.combat.clash.upheave(land, 5.0, 12, Color("#8d95a6"))
				c.sound("slam", land, 8.0, 0.7)
				c.sound("gate_bang", land, 5.0, 0.5)
				for i in 10: g.combat.fx.burst("dust", land + Vector3(sin(i), 0.1, cos(i)) * 1.4, Vector3(sin(i), 0.3, cos(i)), 2.6),
			"tick": func(t: float, _k: float, _d: float): glow.light_energy = 9.0 * (1.0 - smoothstep(0.1, 1.6, t)),
			"from": [land + Vector3(-4.6, 0.9, 4.0), land + Vector3.UP * 0.8], "to": [land + Vector3(-3.8, 1.2, 3.6), land + Vector3.UP * 1.1]},
	]

# ------------------------------------------------------------------------------------ the drawing
func _drawing() -> Array:
	var at: Vector3 = s.floor_(TABLE + Vector3(1.9, 0.6, 2.2), 0.5, 2.0)
	var d := Vector3(0.35, 0, 1.0).normalized()      # the way she looks
	var k0: Vector3 = s.floor_(at + d * 1.9, 0.6, 2.0)
	var r := d.cross(Vector3.UP)
	var st := {"her": null, "shake": 0.0}
	var sheet := Node3D.new()
	g.world_root.add_child(sheet)
	c.actors.append(sheet)
	var q := QuadMesh.new()
	q.size = Vector2(0.30, 0.22)
	for i in 2:      # 0 the picture (toward her first), 1 the back
		var m := StandardMaterial3D.new()
		m.albedo_texture = FRONT if i == 0 else BACK
		m.roughness = 1.0
		m.emission_enabled = true      # paper lets the light through
		m.emission_texture = m.albedo_texture
		m.emission_energy_multiplier = 0.14
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = m
		sheet.add_child(mi)
		mi.rotation.y = 0.0 if i == 0 else PI
		mi.position.z = 0.0006 if i == 0 else -0.0006
	var hold := func(t: float, back := false):
		var h = st["her"]
		if not is_instance_valid(h):
			return
		var j: float = st["shake"]
		var w: Vector3 = (h.bone_at("hand_l") as Vector3).lerp(h.bone_at("hand_r"), 0.5) + d * (0.07 if c.shot_i == 0 else 0.17) + Vector3.UP * 0.05
		w += Vector3(sin(t * 47.0), sin(t * 53.0 + 1.0), 0) * 0.0028 * j
		var look_ := Basis.looking_at(d if not back else -d, Vector3.UP)      # +Z of the sheet is toward her, or away
		sheet.global_transform = Transform3D(look_ * Basis(Vector3.RIGHT, (0.55 if not back else -0.55)) * Basis(Vector3.BACK, 0.03 * j * sin(t * 39.0)), w)
	c.after.append(func(): _hide("ione", false))
	return [
		{"dur": 5.4, "fade": [0.6, 0.0], "fov": 34.0, "hand": 0.5, "blur": [5.0, 0.05],
			"start": func():
				_hide("ione", true)
				c.put_kael(k0, atan2(d.x, d.z))
				c.kael("Idle_Loop", true, 0.9, 0.0, "cut")
				st["her"] = c.actor("ione", at, atan2(-d.x, -d.z), "Read"),
			"tick": func(t: float, _k: float, _d: float): hold.call(t),
			"lines": [[0.8, "IONE", "It was behind the desk. I don't know who drew it.", 3.4]],
			"from": [at + d * 1.0 + r * 2.7 + Vector3.UP * 1.5, at + d * 0.8 + Vector3.UP * 1.3], "to": [at + d * 0.9 + r * 2.2 + Vector3.UP * 1.5, at + d * 0.7 + Vector3.UP * 1.3]},
		{"dur": 5.2, "fov": 30.0, "hand": 0.4, "blur": [1.6, 0.05],
			"tick": func(t: float, _k: float, _d: float): hold.call(t, true),
			"lines": [[0.9, "IONE", "I don't know who it's of. It was addressed to me.", 3.4]],
			"look": func(_t: float, k: float) -> Array:
				var p := sheet.global_position
				var n := sheet.global_basis.z
				return [p + n * lerpf(0.70, 0.60, k), p]},
		{"dur": 6.4, "fov": 30.0, "hand": 0.4, "blur": [1.6, 0.05],
			"tick": func(t: float, _k: float, _d: float):
				st["shake"] = smoothstep(3.0, 5.0, t)
				hold.call(t),
			"lines": [[0.6, "IONE", "'For Mama. The nice lady and her brother came again.'", 4.6]],
			"look": func(_t: float, k: float) -> Array:
				var p := sheet.global_position
				var n := -sheet.global_basis.z
				return [p + n * lerpf(0.68, 0.58, k), p]},
		{"dur": 6.6, "fov": 27.0, "hand": 0.6, "blur": [2.0, 0.09],
			"start": func(): if st["her"] != null: st["her"].bow(0.5),
			"cues": [[2.6, func(): if st["her"] != null: st["her"].bow(0.0)]],
			"tick": func(t: float, _k: float, _d: float): hold.call(t),
			"lines": [[3.0, "IONE", "I think I need to go to the coast.", 3.0]],
			"look": func(_t: float, k: float) -> Array:
				var w: Vector3 = st["her"].bone_at("head") if is_instance_valid(st["her"]) else at + Vector3.UP * 1.6
				return [w + d * lerpf(1.5, 1.35, k) + r * 0.45 + Vector3.DOWN * 0.10, w + Vector3.DOWN * 0.10]},
		{"dur": 6.6, "fade": [0.0, 0.8], "fov": [30.0, 24.0], "hand": 0.5, "blur": [1.9, 0.10],
			"start": func(): c.kael("Idle_Loop"),
			"tick": func(t: float, _k: float, _d: float): c.face({"grief": 0.3 + 0.55 * smoothstep(0.5, 3.0, t)}),
			"lines": [[2.8, V, "Kael. The ash road. Now, please.", 3.0]],
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.3, 1.1, k), 24.0, -0.02)},
	]
