extends "res://scripts/story/chapter.gd"
## Chapter 1: The Sanctuary (docs/story/CHAPTER_1_SANCTUARY.md).

const SEAL := Vector3(0.0, -24.0, 3.6)
const ROOM := Vector3(44.0, -70.0, 0.0)          # the small room behind the Sanctum
const SCENES := ["opening", "meet_gatebreaker", "ilyra", "promise", "leaving", "water", "candles", "teller"]

var _prints: MultiMeshInstance3D
var _print_at: PackedVector3Array = []
var _gone := {}

func meets() -> Array: return ["gatebreaker"]

func places() -> Array:
	return [
		{"id": "c1.stone", "at": Vector3(2.8, 14.6, -112.0), "r": 7.0, "dy": 6.0, "need": ["cine.opening.seen"], "wait": 1.0, "say": [[K, "Seven people. Seven came up here."], [K, "...Where's mine?"]]},
		{"id": "c1.tower", "at": Vector3(-14.4, 17.9, -63.0), "r": 6.0, "dy": 3.0, "say": [[K, "There's a light. Out there, in the sky. What is that?"], [V, "...Rock. Old rock."]], "wait": 1.2},
		{"id": "c1.fire", "at": TELLER, "r": 15.0, "dy": 6.0, "not": ["cine.teller.seen"], "wait": 0.4, "say": [[K, "Somebody's got a fire going."]]},
		{"id": "c1.court", "at": Vector3(0, 0.2, -24.0), "r": 16.0, "say": [[V, "Careful of the big one. It was told to stand here, and nobody ever came back to tell it to stop."]], "not": ["boss.sentinel.defeated"]},
		{"id": "c1.hospice", "at": Vector3(48.4, 2.2, -31.0), "r": 13.0, "need": ["dlg.joric.meet"], "wait": 1.0, "say": [[V, "I like this one. He counts everybody."]]},
		{"id": "c1.woods", "at": Vector3(-83.4, 2.0, -36.9), "r": 6.0, "need": ["lore.woods_shrine_marker"], "say": [[K, "These flowers are fresh."], [V, "Plain steel. Leave it."]], "wait": 0.8},
		{"id": "c1.fountain", "at": Vector3(0, -3.4, 74.0), "r": 13.0, "dy": 7.0, "not": ["puzzle.aqueduct.solved"], "wait": 0.6, "say": [[K, "It's frozen solid."], [V, "The aqueduct fed it. There was a wheel, up on the east side. It made such a noise."], [K, "There's still water behind this. Listen. It wants to come through."]]},
		{"id": "c1.last_water", "at": Vector3(-119.0, 7.2, -12.0), "r": 24.0, "dy": 9.0, "need": ["npc.ilyra.trial_passed"], "not": ["puzzle.aqueduct.solved"], "say": [[K, "That fountain. I never got it running."], [V, "Then go back, if it bothers you. Vareth isn't going anywhere."]]},
		{"id": "c1.last_woods", "at": Vector3(-119.0, 7.2, -12.0), "r": 24.0, "dy": 9.0, "need": ["npc.ilyra.trial_passed"], "not": ["puzzle.woods_stones.solved"], "say": [[K, "Those candles are still burning. In the trees, down there."], [V, "It's only a grave, Kael."], [K, "Whose?"], [V, "..."]]},
		{"id": "c1.names", "at": Vector3(-51.0, -0.6, 32.0), "r": 9.0, "run": _names},
		{"id": "c1.archive", "at": Vector3(0, -3.6, 104.0), "r": 7.0, "dy": 6.0, "say": [[V, "They wrote down everything in here. Every single thing but one."]]},
		{"id": "c1.bells", "at": Vector3(-37.0, -22.0, 26.0), "r": 12.0, "need": ["puzzle.seven_bells.solved"], "run": _six_come_back},
		{"id": "c1.kind", "at": Vector3(0, -24.0, 6.0), "r": 24.0, "dy": 4.0, "need": ["npc.ilyra.trial_passed"], "not": ["c1.none"], "run": _kind},
		{"id": "c1.leave", "at": Vector3(-119.0, 7.2, -12.0), "r": 14.0, "dy": 8.0, "need": ["npc.ilyra.trial_passed"], "run": func(): s.scene("leaving")},
	]

func glimpses() -> Array:
	return [
		{"id": "c1.g_road", "at": Vector3(3.5, 9.0, -84.0), "yaw": 180.0, "from": 30.0, "to": 13.0, "dy": 12.0, "clip": "Idle", "need": ["story.c1.name"], "say": [[K, "Somebody's on the road."], [V, "Is there? I don't see anyone but you."]]},
		{"id": "c1.g_fallen", "at": Vector3(7.2, 0.2, -9.5), "yaw": 200.0, "from": 46.0, "to": 9.0, "clip": "Idle_FoldArms_Loop", "need": ["boss.sentinel.defeated", "story.c1.knelt"]},
		{"id": "c1.g_beds", "at": Vector3(42.0, 2.2, -33.5), "yaw": 90.0, "from": 17.0, "to": 5.0, "clip": "Sit", "need": ["story.c1.hospice"], "say": [[K, "There was a man by that bed."], [V, "There's been a man by every bed in this house, one night or another."]]},
		{"id": "c1.g_grave", "at": Vector3(-86.5, 2.0, -39.5), "yaw": -120.0, "from": 26.0, "to": 8.0, "clip": "Idle", "not": ["story.c1.woods"]},
		{"id": "c1.g_archive", "at": Vector3(-6.0, -3.6, 118.0), "yaw": 40.0, "from": 22.0, "to": 7.0, "dy": 5.0, "clip": "Read"},
		{"id": "c1.g_gorge", "at": Vector3(-126.0, 7.0, -12.0), "yaw": -90.0, "from": 26.0, "to": 9.0, "clip": "Idle", "need": ["npc.ilyra.trial_passed"]},
	]

func flag(id: String) -> void:
	match id:
		"boss.sentinel.defeated":
			s.talk("c1.knelt", [[K, "It knelt."], [V, "They all do, in the end."]], 4.0)
			s.after(9.0, _light_candles)
		"path.woods_roots.cut":
			s.talk("c1.roots", [[K, "The last candle's on the other side. Whoever lit it walked straight through these."]], 1.2)
		"boss.gatebreaker.defeated":
			s.talk("c1.again", [[K, "Again?"], [V, "He's taken a great many blows to the head."], [V, "Most of them yours."]], 4.0)
		"enc.oathbroken.defeated":
			s.talk("c1.guarding", [[K, "He was asking me. He wasn't fighting me, he was asking me."], [V, "He didn't know what he was guarding."]], 4.5)
		"lore.courtyard_inscription":
			s.after(0.6, _seven_stands)
		"dlg.joric.meet":
			s.talk("c1.boots", [[K, "These boots fit. How did you know my size?"], ["JORIC", "I count things. It's a habit."], ["JORIC", "Get some sleep, lad."]], 1.0)
		"puzzle.aqueduct.solved":
			s.after(3.4, func():
				if not s.scene("water", _racing): _racing())
		"door.west_gate.open":
			s.talk("c1.west", [[V, "Vareth's through there, when she lets you. You'll like it. It's green."]], 2.0)

func fight_over() -> void:
	if s.did("c1.mine"):
		s.talk("c1.name", [[V, "The Crown is broken, Kael. You can feel it, can't you? Like a cold room in a house you know."], [K, "You know my name."], [V, "One of us should."]], 1.6)

## Told by the combat the first time he reaches with the shadow (story.gd first_power).
func first_power() -> void:
	s.talk("c1.mine", [[V, "Careful. That's mine."], [K, "Who's there?"], [V, "A friend. You dropped your sword. I kept it warm."]], 0.0, true)

func tick(p: Vector3) -> void:
	if _prints != null:
		for i in _print_at.size():
			if not _gone.has(i) and p.distance_to(_print_at[i]) < 0.75:
				_gone[i] = 1.0
		for i in _gone:
			if float(_gone[i]) > 0.0:
				_gone[i] = float(_gone[i]) - 0.12
				_prints.multimesh.set_instance_color(i, Color(1, 1, 1, maxf(0.0, float(_gone[i]))))

# ------------------------------------------------------------------------------------ what is added to the place
func furnish() -> void:
	if not GameState.has_flag("boss.sentinel.defeated"):
		_footprints()
	_wet_cup()
	_hidden_wall()
	_candles()
	_boat_there()
	_teller_there()
	g.region.record(s.props, s.floor_(Vector3(44.6, 3.0, -35.2)), "king_beds", "note", 20.0)

## Seven sets of prints up the road from beside where he lay. One turns away. None lead to him.
func _footprints() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [[-0.5, -0.5], [0.5, -0.5], [0.5, 0.5], [-0.5, -0.5], [0.5, 0.5], [-0.5, 0.5]]:
		st.set_uv(Vector2(q[0] + 0.5, q[1] + 0.5))
		st.set_normal(Vector3.UP)
		st.add_vertex(Vector3(q[0], 0, q[1]))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = st.commit()
	var at: Array[Transform3D] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for w in 7:
		var lane := (w - 3) * 0.52 + rng.randf_range(-0.12, 0.12)
		var z := -115.2 + rng.randf_range(0.0, 0.6)
		var x := 1.5 + lane
		var step := 0
		while z < -93.0:
			var off := 0.0
			if w == 6 and z > -109.0:      # the one that turns away
				off = pow((z + 109.0) * 0.32, 1.7)
				if off > 9.0:
					break
			var side := 0.11 if step % 2 == 0 else -0.11
			var p := gy(x + off + side + sin(z * 0.5) * 0.25, z)
			var n := (gy(p.x + 0.3, p.z) - gy(p.x - 0.3, p.z)).cross(gy(p.x, p.z + 0.3) - gy(p.x, p.z - 0.3)).normalized()
			n = -n if n.y < 0.0 else n
			var b := Basis(Vector3.UP, rng.randf_range(-0.16, 0.16) + (atan(off * 0.4) if w == 6 else 0.0))
			b = Basis(Quaternion(Vector3.UP, n)) * b
			at.append(Transform3D(b.scaled_local(Vector3(0.15, 1.0, 0.34)), p + n * 0.025))
			z += 0.62 + rng.randf_range(-0.05, 0.05)
			step += 1
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
		mm.set_instance_color(i, Color.WHITE)
		_print_at.append(at[i].origin)
	var sh := Shader.new()
	sh.code = "shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, shadows_disabled;
varying float keep;
void vertex() { keep = COLOR.a; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float sole = length(vec2(p.x / (0.62 + 0.16 * p.y), (p.y - 0.28) / 0.70));
	float heel = length(vec2(p.x / 0.52, (p.y + 0.62) / 0.34));
	float d = min(sole, heel);
	float a = 1.0 - smoothstep(0.62, 1.0, d);
	float lip = smoothstep(0.80, 0.95, d) * (1.0 - smoothstep(0.98, 1.25, d)) * step(p.y, 0.4);
	ALBEDO = mix(vec3(0.10, 0.13, 0.19), vec3(0.85, 0.90, 1.0), lip);
	ROUGHNESS = 1.0;
	ALPHA = max(a * 0.62, lip * 0.30) * keep;
}"
	var mat := ShaderMaterial.new()
	mat.shader = sh
	_prints = MultiMeshInstance3D.new()
	_prints.multimesh = mm
	_prints.material_override = mat
	_prints.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.props.add_child(_prints)

## Behind the Sanctum: a bed, a table, two cups. One is still wet.
func _wet_cup() -> void:
	var k = g.kit
	var r = g.region
	var A = k.InteriorArt
	r.add_zone("A Small Room", ROOM + Vector3(-4, -2, -4), ROOM + Vector3(4, 6, 4))
	k.room(s.props, ROOM, Vector3(6.4, 3.4, 6.4), k.m("granite_dark"), k.m("paving"), [])
	if A.on():
		A.bunch(k, s.props, [["ik_bed_b", ROOM + Vector3(-2.0, 0, -1.6), 0.0], ["ik_table_med", ROOM + Vector3(0.9, 0, -1.7), 0.0], ["ik_chair", ROOM + Vector3(0.4, 0, -0.7), 172.0], ["ik_chair", ROOM + Vector3(1.7, 0, -0.8), 196.0], ["ik_chest", ROOM + Vector3(-2.3, 0, 1.6), 90.0], ["ik_candelabrum", ROOM + Vector3(2.5, 0, -2.4), 0.0]])
	k.light(s.props, ROOM + Vector3(1.2, 1.9, -1.4), Color("#ffc27c"), 1.5, 7.0)
	var top := _on_top_of(ROOM + Vector3(0.75, 2.2, -1.6), 0.86)
	var dusty := thing(s.props, cup(), Transform3D(Basis(Vector3.UP, 0.4), top + Vector3(-0.22, 0, 0.05)), Color("#8d857a"), 1.0)
	dusty.scale = Vector3.ONE * 1.15
	var wet := thing(s.props, cup(), Transform3D(Basis(Vector3.UP, 2.0), top + Vector3(0.3, 0, -0.04)), Color("#5f7f9a"), 0.12)
	wet.scale = Vector3.ONE * 1.15
	var tea := CylinderMesh.new()
	tea.top_radius = 0.034 * 1.15
	tea.bottom_radius = 0.034 * 1.15
	tea.height = 0.002
	thing(s.props, tea, Transform3D(Basis.IDENTITY, top + Vector3(0.3, 0.076 * 1.15, -0.04)), Color("#2a1408"), 0.02)
	# The marks on the wall: two children, year by year. The taller one stops.
	var bar := BoxMesh.new()
	bar.size = Vector3(0.16, 0.012, 0.012)
	for i in 9:
		thing(s.props, bar, Transform3D(Basis(Vector3.BACK, randf_range(-0.05, 0.05)), ROOM + Vector3(-0.55, 0.74 + i * 0.088, -3.13)), Color("#d9cfb8"))
	for i in 6:
		thing(s.props, bar, Transform3D(Basis(Vector3.BACK, randf_range(-0.05, 0.05)), ROOM + Vector3(-0.82, 1.02 + i * 0.105, -3.13)), Color("#c9a27a"))
	r.interact(s.props, ROOM + Vector3(0.75, 0.0, -1.2), "Touch", "the cups", func(_g):
		s.talk("c1.cup", [[K, "This one's still wet."], [V, "We should go."], [K, "Who lives here?"], [V, "Kael. We should go."]]), {"id": "story:cup", "height": 1.3, "color": Color("#ffe0a0"), "consumed_flag": "story.c1.cup", "one_shot": true})
	r.interact(s.props, ROOM + Vector3(-0.7, 0.0, -2.3), "Look at", "the marks on the wall", func(_g):
		s.talk("c1.marks", [[K, "Two of them. Somebody measured them every year."], [K, "The tall one stops."]]), {"id": "story:marks", "height": 1.6, "color": Color("#d8c8a8")})
	r.interact(s.props, ROOM + Vector3(0, 0, 2.5), "Leave", "the small room", func(gm): _go(gm, Vector3(-10.6, -24.0, 4.0), -PI * 0.5), {"id": "story:room_out", "color": Color("#c9d2e6")})
	r.interact(s.props, Vector3(9.5, -24.0, -9.0), "Open", "a small plain door", func(gm): _go(gm, ROOM + Vector3(0, 0, 1.6), 0.0), {"id": "story:room_in", "radius": 2.4, "color": Color("#ffe0a0"),
		"condition": func() -> bool: return GameState.has_flag("npc.ilyra.trial_passed"), "blocked": func() -> String: return "A small plain door. Ilyra has not said you may not. She is watching you not ask." if g.current_encounter.is_empty() else ""})

func _on_top_of(p: Vector3, fallback: float) -> Vector3:
	var q := PhysicsRayQueryParameters3D.create(p, p + Vector3.DOWN * 2.0, 1)
	var h: Dictionary = g.player.get_world_3d().direct_space_state.intersect_ray(q)
	return h["position"] if not h.is_empty() and float(h["position"].y) > ROOM.y + 0.4 else Vector3(p.x, ROOM.y + fallback, p.z)

func _go(gm, to: Vector3, yaw: float) -> void:
	gm.motion_lock = true
	gm.fade_transition(func() -> void:
		gm._place_player(to + Vector3(0, 1.0, 0), yaw)
		gm.motion_lock = false
		gm._update_zone(1.0), 0.6)

# ------------------------------------------------------------------------------------ memories
## The monument. Seven round something bright; one asks, and six look at the floor.
func _seven_stands() -> void:
	if s.did("c1.seven"):
		return
	var m := gy(0.0, -1.5)
	var who: Array = []
	var light := OmniLight3D.new()
	var bright := SphereMesh.new()
	bright.radius = 0.16
	bright.height = 0.32
	s.memory("c1.seven", {"secs": 19.0, "face": m, "actors": func() -> Array:
			var cast := ["ae_scholar_c", "ae_seamstress", "ae_scholar_a", "ae_crew", "ae_scholar_c", "ae_scholar_b"]
			for i in 7:
				var a := deg_to_rad(-90.0 + 360.0 / 7.0 * i)
				var p := m + Vector3(cos(a), 0, sin(a)) * 3.6
				p = s.floor_(p)
				var kind: String = "ae_scholar_b" if i == 6 else cast[i % cast.size()]
				var n = s.shade(kind, p, toward(p, m), "Idle", 1.0 if i < 6 else 0.96, Color(0.86, 0.88, 0.92) if i < 6 else Color(1.0, 0.78, 0.42))
				if n != null:
					who.append(n)
			light.light_color = Color("#ffe0a0")
			light.light_energy = 3.0
			light.omni_range = 9.0
			s.props.add_child(light)
			light.global_position = m + Vector3.UP * 1.3
			var orb := thing(light, bright, Transform3D.IDENTITY, Color("#ffd890"), 1.0, 0.0, 5.0)
			orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			return who.duplicate(),
		"lines": [[2.6, "A YOUNG WOMAN", "Who is it for?", 3.0], [10.5, "A YOUNG WOMAN", "...Who is it for?", 3.0]],
		"cues": [[5.6, func(): _bow(who, 0)], [6.4, func(): _bow(who, 3)], [7.0, func(): _bow(who, 1)], [7.8, func(): _bow(who, 5)], [8.6, func(): _bow(who, 2)], [9.6, func(): _bow(who, 4)]],
		"until": func() -> bool:      # nobody sees her face
			if who.size() < 7 or not is_instance_valid(who[6]):
				return false
			var d: Vector3 = (s.kael() - who[6].global_position) * Vector3(1, 0, 1)
			return d.length() < 5.0 and d.normalized().dot(-who[6].global_transform.basis.z) > 0.35,
		"done": func():
			light.queue_free()
			s.talk("", [[K, "Who was she?"], [V, "The one who broke it."]], 1.0)})

func _bow(who: Array, i: int) -> void:
	if i < who.size() and is_instance_valid(who[i]):
		who[i].bow(1.0)

# --- The candles: from the courtyard to the roots, one lit after another by somebody who will not be caught up with.
const TRAIL := [Vector2(-13.5, -4.0), Vector2(-20.5, -6.2), Vector2(-27.5, -4.0), Vector2(-34.0, -6.0), Vector2(-39.6, -8.2), Vector2(-44.2, -15.2), Vector2(-48.4, -19.8), Vector2(-53.6, -22.6), Vector2(-57.0, -28.0), Vector2(-63.0, -30.4), Vector2(-68.0, -34.2), Vector2(-72.6, -38.2), Vector2(-74.8, -36.6)]
var _lit: Array[Node3D] = []

func _candles() -> void:
	var wax := StandardMaterial3D.new()
	wax.albedo_color = Color("#d8ccb0")
	wax.roughness = 0.7
	wax.emission_enabled = true
	wax.emission = Color("#ff9a4a")
	wax.emission_energy_multiplier = 0.16
	var flame := StandardMaterial3D.new()
	flame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flame.albedo_color = Color(1.9, 1.25, 0.55)
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	for i in TRAIL.size():
		var spot := Node3D.new()
		s.props.add_child(spot)
		spot.global_position = s.floor_(Vector3(TRAIL[i].x, gy(TRAIL[i].x, TRAIL[i].y).y + 0.5, TRAIL[i].y), 1.2)
		for j in 5 + i % 3:
			var h := rng.randf_range(0.14, 0.44)
			var at := Vector3(cos(j * 2.4) * 0.075 * sqrt(j * 3.0), h * 0.5, sin(j * 2.4) * 0.075 * sqrt(j * 3.0))
			var m := CylinderMesh.new()
			m.top_radius = 0.040
			m.bottom_radius = 0.052
			m.height = h
			m.radial_segments = 10
			var stick := MeshInstance3D.new()
			stick.mesh = m
			stick.material_override = wax
			stick.position = at
			spot.add_child(stick)
			var fm := SphereMesh.new()
			fm.radius = 0.0135
			fm.height = 0.092
			fm.radial_segments = 8
			fm.rings = 5
			var f := MeshInstance3D.new()
			f.mesh = fm
			f.material_override = flame
			f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			f.position = at + Vector3.UP * (h * 0.5 + 0.048)
			spot.add_child(f)
		var halo := MeshInstance3D.new()
		var hq := QuadMesh.new()
		hq.size = Vector2(1.5, 1.5)
		halo.mesh = hq
		halo.material_override = _halo()
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		halo.position = Vector3(0, 0.42, 0)
		spot.add_child(halo)
		var l := OmniLight3D.new()
		l.light_color = Color("#ffae5c")
		l.light_energy = 1.5
		l.omni_range = 4.6
		l.position = Vector3(0.1, 0.5, 0)
		l.distance_fade_enabled = true
		l.distance_fade_begin = 38.0
		l.distance_fade_length = 14.0
		spot.add_child(l)
		spot.visible = s.did("c1.candles")
		_lit.append(spot)
	if GameState.has_flag("boss.sentinel.defeated") and not s.did("c1.candles"):      # a game from before the candles, or one left off here
		s.after(4.0, _light_candles)

var _halo_m: StandardMaterial3D
func _halo() -> Material:
	if _halo_m == null:
		var g_ := Gradient.new()
		g_.set_color(0, Color(1.0, 0.62, 0.24, 0.62))
		g_.set_color(1, Color(1.0, 0.45, 0.1, 0.0))
		g_.add_point(0.25, Color(1.0, 0.55, 0.18, 0.2))
		var t := GradientTexture2D.new()
		t.gradient = g_
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(1.0, 0.5)
		_halo_m = StandardMaterial3D.new()
		_halo_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_halo_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_halo_m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_halo_m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		_halo_m.albedo_texture = t
	return _halo_m

func _light_candles() -> void:
	if s.did("c1.candles") or GameState.has_flag("puzzle.woods_stones.solved"):
		return
	if s.c.active or not s.quiet() or absf(s.kael().y) > 6.0 or s.kael().distance_to(Vector3(-6, 0, -4)) > 34.0:      # only where he can see it happen
		s.after(1.5, _light_candles)
		return
	s.mark("c1.candles")
	s.scene("candles", func():
		for l in _lit: l.visible = true
		s.talk("", [[V, "Leave it, Kael. There's nothing in those trees. The Archive is south."], [K, "...She left them lit."]], 0.8))

func frame(delta: float) -> void:
	for i in _lit.size():
		if _lit[i].visible:
			var l := _lit[i].get_child(_lit[i].get_child_count() - 1) as OmniLight3D
			l.light_energy = 1.5 + 0.22 * sin(Time.get_ticks_msec() * 0.011 + i * 2.1) + 0.12 * sin(Time.get_ticks_msec() * 0.027 + i)

## He is still catching his breath when he sees there is somebody else in the courtyard.
func _candle_scene() -> Array:
	var her = preload("res://scripts/story/aera.gd").new()
	g.world_root.add_child(her)
	c.actors.append(her)
	her.wear()
	for i in _lit.size():
		_lit[i].visible = false
	c.after.append(func():
		for l in _lit: l.visible = true)
	var a: Vector3 = _lit[1].global_position
	var k0: Vector3 = s.kael()
	if k0.distance_to(a) < 9.0:
		k0 = s.floor_(a + Vector3(11.0, 0.5, 1.5), 1.5)
	var see := atan2(-(a.x - k0.x), -(a.z - k0.z))
	var walk := {"i": 2}
	var go := func(d: float, v: float):
		var i := int(walk["i"])
		if i >= _lit.size(): return
		var to: Vector3 = _lit[i].global_position + Vector3(0.0, 0, 0.75) - her.global_position
		to.y = 0.0
		if to.length() < 0.35:
			_lit[i].visible = true
			walk["i"] = i + 1
			return
		var dir := to.normalized()
		her.global_position = s.floor_(her.global_position + dir * v * d, 1.2, 4.0)
		her.global_rotation.y = lerp_angle(her.global_rotation.y, atan2(-dir.x, -dir.z), 1.0 - exp(-d * 7.0))
	return [
		{"dur": 3.4, "fade": [0.5, 0.0], "fov": 34.0, "hand": 0.4, "blur": [1.9, 0.09],      # the flame first, then the hem and the hand that lit it, and him far behind
			"start": func():
				c.put_kael(k0, see)
				c.kael("Idle_Loop", true, 1.0, 0.0, "cut")
				_lit[0].visible = true
				her.at(a + Vector3(0.30, 0, 0.62), 0.0)
				her.play("Idle"),
			"cues": [[1.1, func(): _lit[1].visible = true]],
			"from": [a + Vector3(-1.55, 0.42, -0.75), a + Vector3(0.1, 0.34, 0.1)], "to": [a + Vector3(-1.75, 0.55, -0.85), a + Vector3(0.2, 0.62, 0.2)]},
		{"dur": 2.8, "fov": 30.0, "hand": 0.5, "lines": [[0.5, "KAEL", "Hey.", 1.2]],
			"start": func(): her.face(k0),
			"from": [k0 + Vector3(1.5, 1.75, 0.9), a + Vector3(0, 1.1, 0.4)], "to": [k0 + Vector3(1.0, 1.7, 0.8), a + Vector3(0, 1.15, 0.4)]},
		{"dur": 3.0, "fov": 40.0, "hand": 0.9, "lines": [[0.9, "KAEL", "Wait!", 1.2]],
			"start": func(): her.play("Sprint_Loop", 0.15),
			"tick": func(_t: float, _k: float, d: float): go.call(d, 6.2),
			"from": [a + Vector3(3.2, 1.25, 1.9), a + Vector3(-6.0, 0.9, 0)], "to": [a + Vector3(1.6, 1.2, 1.7), a + Vector3(-14.0, 0.7, 0)]},
		{"dur": 3.2, "fov": 32.0, "hand": 0.3,
			"start": func():
				her.visible = false
				for l in _lit: l.visible = true,
			"from": [_lit[4].global_position + Vector3(4.6, 1.5, 3.4), _lit[6].global_position + Vector3(0, 0.6, 0)], "to": [_lit[4].global_position + Vector3(3.2, 1.9, 2.6), _lit[8].global_position + Vector3(0, 0.9, 0)]}]

# --- The water comes back, and something with it.
const BASIN := Vector3(0.0, 0.0, 75.0)
var _boat: Node3D

func _basin() -> Vector3:
	var y := -INF
	for q in [Vector2(0, 71), Vector2(0, 79), Vector2(-4, 75), Vector2(4, 75), Vector2(0, 75)]:
		y = maxf(y, g.kit.gy(q.x, q.y))
	return Vector3(BASIN.x, y + 0.1 + 1.13, BASIN.z)

func _boat_there() -> void:
	_boat = Node3D.new()
	s.props.add_child(_boat)
	var hull := SurfaceTool.new()
	hull.begin(Mesh.PRIMITIVE_TRIANGLES)
	hull.set_smooth_group(-1)
	var rows := []
	for i in 9:
		var t := i / 8.0
		var w := 0.075 * pow(sin(PI * clampf(t * 0.86 + 0.14, 0.0, 1.0)), 0.7)
		var z := lerpf(0.16, -0.2, t)
		rows.append([Vector3(-w, 0.05 + 0.02 * t * t, z), Vector3(-w * 0.55, -0.025, z), Vector3(w * 0.55, -0.025, z), Vector3(w, 0.05 + 0.02 * t * t, z), Vector3(0, 0.028, z)])
	for i in 8:
		for e in [[0, 1], [1, 2], [2, 3], [3, 4], [4, 0]]:
			var a: Vector3 = rows[i][e[0]]
			var b: Vector3 = rows[i][e[1]]
			var c_: Vector3 = rows[i + 1][e[1]]
			var d: Vector3 = rows[i + 1][e[0]]
			for v in [a, c_, b, a, d, c_]:
				hull.add_vertex(v)
	hull.generate_normals()
	var body := thing(_boat, hull.commit(), Transform3D.IDENTITY, Color("#7a5234"), 0.85)
	var both := (body.material_override as BaseMaterial3D)
	if both != null: both.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mast := CylinderMesh.new()
	mast.top_radius = 0.005
	mast.bottom_radius = 0.007
	mast.height = 0.24
	thing(_boat, mast, Transform3D(Basis.IDENTITY, Vector3(0, 0.14, -0.03)), Color("#5a3c26"), 0.9)
	var sail := PrismMesh.new()
	sail.left_to_right = 0.0
	sail.size = Vector3(0.13, 0.17, 0.004)
	thing(_boat, sail, Transform3D(Basis(Vector3.UP, PI * 0.5 + 0.35), Vector3(0.0, 0.16, 0.035)), Color("#cdbf9c"), 1.0)
	_boat.visible = GameState.has_flag("puzzle.aqueduct.solved")
	_boat.global_position = _basin() + Vector3(1.60, 0, -2.77)
	var spot := _basin() + Vector3(2.2, -1.2, -5.2)
	s.interact(s.floor_(spot, 1.5), "Look at", "the little boat", func(_gm): _look_boat(), {"id": "story:boat", "radius": 2.6, "color": Color("#ffcf8a"),
		"condition": func() -> bool: return GameState.has_flag("puzzle.aqueduct.solved"), "blocked": ""})

func _look_boat() -> void:
	if not s.did("c1.boat"):
		s.talk("c1.boat", [[K, "Somebody carved this. It's been stuck up there under the ice all this time."], [K, "Two notches in the side. Like a score."], [K, "...I was winning."], [K, "Why did I say that?"]], 0.3)
	g.player_health = g.player_max_health
	g.show_toast("Kael drinks. The water is so cold it hurts, and then nothing does.", Color("#bcd8ec"))

func _water() -> Array:
	var b := _basin()
	var wheel := Vector3(66.5, g.kit.gy(66.5, -18.0) + 3.4, -18.0)
	var goal := b + Vector3(1.60, 0, -2.77)
	var turning: Node3D = g.region.location("East").wheel
	var art = g.region.find_child("OuterArt", true, false)
	c.after.append(func():
		art.pour(1.0)
		_boat.global_position = goal)
	var drift := func(t: float):
		var k := smoothstep(0.0, 1.0, clampf(t / 3.4, 0.0, 1.0))
		_boat.visible = true
		_boat.global_position = b + Vector3(0, 0, -3.2).rotated(Vector3.UP, lerpf(0.10, -0.524, k)) + Vector3.UP * (0.012 * sin(t * 3.1))
		_boat.rotation = Vector3(0.05 * sin(t * 2.3), lerpf(-1.9, -1.2, k), 0.07 * sin(t * 2.9))
	return [
		{"dur": 3.0, "fade": [0.35, 0.0], "fov": 46.0, "hand": 0.5, "tick": func(t: float, _k: float, _d: float): turning.rotation.z = -t * (0.25 + 0.3 * minf(t, 3.0)), "from": [wheel + Vector3(8.2, 3.2, -8.2), wheel + Vector3(0, 0.3, 0)], "to": [wheel + Vector3(6.6, 2.4, -7.0), wheel]},
		{"dur": 4.2, "fov": 40.0, "hand": 0.45, "tick": func(t: float, _k: float, _d: float): art.pour((t - 0.9) / 2.2), "from": [b + Vector3(-7.5, 1.0, -9.5), b + Vector3(0, 1.2, 0)], "to": [b + Vector3(-6.2, 0.9, -8.6), b + Vector3(0, 1.5, 0)]},
		{"dur": 4.4, "fov": 24.0, "hand": 0.4, "blur": [2.6, 0.08], "tick": func(t: float, _k: float, _d: float): drift.call(t),
			"from": [b + Vector3(0.7, 1.95, -5.3), b + Vector3(0.0, 0.12, -3.0)], "to": [b + Vector3(2.7, 1.55, -4.8), goal + Vector3.UP * 0.10]}]

## Kael reads the wall of names, and there is one he cannot say.
func _names() -> void:
	s.talk("", [[K, "Arden. Tamsin. Hesk. Orrel. Corvane. Liss."], [K, "..."], [K, "It won't... There's another one here. I can't say it."], [V, "Then don't. It's only a gap in a wall."]], 0.8)

func _racing() -> void:
	s.talk("c1.race", [["A CHILD", "You're cheating! You started first!"], ["ANOTHER CHILD", "I'm littler! Littler goes first!"], [K, "...Did you hear that?"]], 1.4)

## Below the bells. Seven go down the stair and six come back.
func _six_come_back() -> void:
	var top := Vector3(-34.0, -22.0, 30.0)
	var wall := Vector3(-44.2, -22.0, 31.2)
	var who: Array = []
	s.memory("c1.six", {"secs": 24.0, "face": top + Vector3(-6, 0, -6), "actors": func() -> Array:
			var cast := ["ae_scholar_c", "ae_seamstress", "ae_scholar_a", "ae_crew", "ae_scholar_c", "ae_scholar_a", "ae_scholar_b"]
			for i in 7:
				var p: Vector3 = s.floor_(top + Vector3(-1.1 * i, 0, 0.5 * (i % 2)))
				var n = s.shade(cast[i], p, PI, "Walk", 1.0, Color(0.86, 0.88, 0.92) if i < 6 else Color(1.0, 0.78, 0.42))
				if n != null:
					n.walk(s.floor_(p + Vector3(-1.0, 0, -11.0)), 5.5)
					n.fade(1.0, 0.8)
					who.append(n)
			return who.duplicate(),
		"cues": [[5.0, func():
				for n in who:
					if is_instance_valid(n): n.fade(0.0, 0.8)],
			[8.0, func():
				for i in 6:
					if i < who.size() and is_instance_valid(who[i]):
						var p: Vector3 = s.floor_(top + Vector3(-1.3 * i - 1.0, 0, -11.0))
						who[i].at(p, 0.0)
						who[i].fade(1.0, 0.8)
						if i < 5:
							who[i].walk(s.floor_(p + Vector3(1.0, 0, 12.0)), 6.5)
						else:
							who[i].walk(s.floor_(wall + Vector3(0.75, 0, 0)), 7.0)],
			[15.2, func():
				for i in 5:
					if i < who.size() and is_instance_valid(who[i]): who[i].fade(0.0, 0.8)
				if who.size() > 5 and is_instance_valid(who[5]):
					who[5].face(wall)
					who[5].hold("Push_Loop", 0.1, 0.8)
					who[5].bow(0.7)]],
		"done": func(): s.talk("", [[K, "Seven went down. Six."], [K, "He put his hand on the wall. Just there."]], 0.8)})

## The place he touched. Behind it, the one thing nobody wrote down.
func _hidden_wall() -> void:
	var k = g.kit
	var at := Vector3(-44.6, -22.0, 31.2)
	var frame := Node3D.new()
	s.props.add_child(frame)
	frame.global_position = at
	k.box(frame, Vector3(0.5, 2.4, 0.3), Vector3(0, 1.2, -0.85), k.m("granite_dark"))
	k.box(frame, Vector3(0.5, 2.4, 0.3), Vector3(0, 1.2, 0.85), k.m("granite_dark"))
	k.box(frame, Vector3(0.56, 0.3, 2.0), Vector3(0, 2.5, 0), k.m("granite_dark"))
	k.box(frame, Vector3(0.5, 0.75, 1.4), Vector3(-0.02, 0.37, 0), k.m("granite_dark"))
	var slab: Node3D = k.box(frame, Vector3(0.16, 1.62, 1.4), Vector3(0.14, 1.55, 0), k.m("granite_dark"))
	for i in 2:      # two wooden swords, a long and a short, tied together
		var b := BoxMesh.new()
		b.size = Vector3(0.022, 0.92 if i == 0 else 0.58, 0.05)
		thing(frame, b, Transform3D(Basis(Vector3.RIGHT, 0.22 - 0.44 * i), Vector3(-0.05, 0.78 + b.size.y * 0.5, -0.12 + 0.24 * i)), Color("#a9835a"), 0.7)
		var h := BoxMesh.new()
		h.size = Vector3(0.03, 0.03, 0.2 if i == 0 else 0.15)
		thing(frame, h, Transform3D(Basis(Vector3.RIGHT, 0.22 - 0.44 * i), Vector3(-0.05, 0.98 - 0.05 * i, -0.17 + 0.34 * i)), Color("#8a6238"), 0.7)
	var red := BoxMesh.new()
	red.size = Vector3(0.06, 0.05, 0.12)
	thing(frame, red, Transform3D(Basis.IDENTITY, Vector3(-0.03, 1.12, 0.0)), Color("#8a1f24"), 0.9)
	k.light(frame, Vector3(0.5, 1.7, 0), Color("#ffc27c"), 0.0, 3.5)
	var lamp: OmniLight3D = frame.find_children("*", "OmniLight3D", true, false).back() if not frame.find_children("*", "OmniLight3D", true, false).is_empty() else null
	var open := func(secs: float):
		var tw: Tween = slab.create_tween()
		tw.tween_property(slab, "position:y", 0.72 - 0.81, secs).set_trans(Tween.TRANS_SINE)
		if lamp != null:
			tw.parallel().tween_property(lamp, "light_energy", 1.1, maxf(0.1, secs))
	if s.did("c1.wall"):
		open.call(0.01)
	g.region.interact(frame, Vector3(0.7, 0.0, 0.0), "Put a hand to", "the wall", func(gm):
		s.mark("c1.wall")
		gm.play_rumble()
		open.call(2.2)
		if gm.kael_model != null:
			gm.kael_model.play_gesture("Interact")
		s.after(3.0, func(): gm.show_record("two_swords")), {"id": "story:wall", "radius": 1.8, "consumed_flag": "story.c1.wall", "one_shot": true, "color": Color("#c9d2e6"),
		"condition": func() -> bool: return s.did("c1.six"), "blocked": ""})

## When he is almost gone she asks the thing she has been holding back.
func _kind() -> void:
	var her := Vector3(0.0, -23.5, -9.5)
	if s.kael().distance_to(her) < 7.0 or not s.quiet():
		GameState.set_flag("story.c1.kind", false)
		GameState.flags.erase("story.c1.kind")
		return
	s.talk("", [["ILYRA", "It's kind to you, isn't it? The voice."], [K, "Yes."], ["ILYRA", "Yes. It was kind to her."]], 0.2)

# ------------------------------------------------------------------------------------ scenes
func shots(id: String) -> Array:
	match id:
		"opening": return _waking()
		"meet_gatebreaker": return _meet_gate()
		"ilyra": return _meet_ilyra()
		"promise": return _promise()
		"leaving": return _leaving()
		"water": return _water()
		"candles": return _candle_scene()
		"teller": return _teller_scene()
	return []

func _waking() -> Array:
	var foot: Vector3 = s.kael()
	var yaw: float = g.player.rotation.y
	var f := Vector3(-sin(yaw), 0, -cos(yaw))
	var r := f.cross(Vector3.UP)
	var km = g.kael_model
	var lie := foot
	var sword_at := s.floor_(lie + f * 1.75 + r * 0.42) as Vector3
	var fake := Node3D.new()
	g.world_root.add_child(fake)
	g.combat.ranged.sword(fake)
	fake.global_transform = Transform3D(Basis(Vector3.UP, yaw + 0.9) * Basis(Vector3.BACK, PI * 0.5) * Basis(Vector3.RIGHT, 0.03), sword_at + Vector3.UP * 0.05)
	c.actors.append(fake)
	var glow := OmniLight3D.new()
	glow.light_color = Color(1.0, 0.42, 0.30)
	glow.omni_range = 2.2
	glow.light_energy = 0.0
	fake.add_child(glow)
	glow.position = Vector3(0, 0.35, 0)
	var grip: Node3D = g.sword_grip
	var hide_ := func(on: bool): if is_instance_valid(grip): grip.visible = not on
	var ridge := gy(-13.0, -84.0)
	# The night's snow, still on his glove.
	var drift := Node3D.new()
	g.world_root.add_child(drift)
	c.actors.append(drift)
	var ball := SphereMesh.new()
	ball.radius = 0.5
	ball.height = 1.0
	ball.radial_segments = 14
	ball.rings = 7
	var rs := RandomNumberGenerator.new()
	rs.seed = 5
	for i in 120:
		var x := rs.randf_range(-0.17, 0.15)
		var w := rs.randf_range(0.005, 0.015)
		thing(drift, ball, Transform3D(Basis.from_euler(Vector3(rs.randf(), rs.randf() * 6.0, rs.randf())).scaled(Vector3(w, w * 0.6, w * 0.85)), Vector3(x, 0.040 - 0.05 * maxf(0.0, x - 0.06) - rs.randf_range(0.0, 0.006), rs.randfn(0.0, 0.017))), Color("#eef3fb"), 1.0)
	var twitch := func(m):
		var t: float = m.scene_t
		var u := maxf(0.0, sin(c.shot_t * 7.0)) * smoothstep(1.0, 1.3, c.shot_t) * (1.0 - smoothstep(2.4, 2.9, c.shot_t)) if c.shot_i == 1 else 0.0
		for n in ["index_01_l", "middle_01_l", "ring_01_l", "index_02_l", "middle_02_l"]:
			if m.bone.has(n):
				var i := int(m.bone[n])
				m.sk.set_bone_pose_rotation(i, m.sk.get_bone_pose_rotation(i) * Quaternion(Vector3.RIGHT, 0.40 * u))
	var hand := func() -> Vector3: return bone("hand_l").origin
	# The road slopes: laid flat, his head and his hand went under the snow.
	var g0: Vector3 = s.floor_(lie + f * 0.75 + Vector3.UP, 1.5)
	var g1: Vector3 = s.floor_(lie - f * 1.15 + Vector3.UP, 1.5)
	var gl: Vector3 = s.floor_(lie - f * 0.3 + r * 0.6 + Vector3.UP, 1.5)
	var gr: Vector3 = s.floor_(lie - f * 0.3 - r * 0.6 + Vector3.UP, 1.5)
	var up_: Vector3 = (g0 - g1).cross(gr - gl).normalized()
	up_ = -up_ if up_.y < 0.0 else up_
	var bed: float = maxf(0.0, (g1.lerp(g0, 0.605) - lie).y) + 0.035
	var laid := func(at: Vector3, w: float):
		var n := Vector3.UP.slerp(up_, w).normalized() if up_.angle_to(Vector3.UP) > 0.01 else Vector3.UP
		g.player.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, n)) * Basis(Vector3.UP, yaw), at + Vector3.UP * bed * w + n * 0.9)
	c.after.append(func():
		g.player.global_basis = Basis(Vector3.UP, yaw)
		hide_.call(false)
		g.player.global_position = foot + Vector3.UP * 0.95)
	return [
		{"dur": 4.0, "dark": 1.0, "bars": false, "fov": 40.0, "from": [foot + Vector3.UP, foot + f], "start": func():
				hide_.call(true)
				c.put_kael(lie, yaw)
				c.kael("LayToIdle", false, 0.0, 0.0, "cut")
				c.face({"blink": 1.0})
				km.scene_fix = twitch
				laid.call(lie, 1.0),
			"cues": [[1.0, func(): c.sound("oath_breath", foot, -6.0, 0.8)], [2.6, func(): c.sound("oath_breath", foot, -4.0, 0.72)]]},
		{"dur": 3.4, "fade": [0.8, 0.0], "fov": 26.0, "hand": 0.8, "blur": [0.75, 0.12],
			"look": func(_t: float, k_: float) -> Array:
				var h: Vector3 = hand.call()
				return [h + r * lerpf(-0.50, -0.42, k_) + f * 0.34 + Vector3.UP * 0.20, h + Vector3.UP * 0.01],
			"tick": func(t: float, _k: float, _d: float):
				var hb: Transform3D = bone("hand_l")
				var along: Vector3 = ((bone("middle_01_l").origin - hb.origin) * Vector3(1, 0.6, 1)).normalized()
				if t < 1.3:
					drift.global_transform = Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)).orthonormalized(), hb.origin + along * 0.05),
			"cues": [[1.3, func(): c.sound("oath_effort", foot, -10.0, 0.8)], [1.35, func():
				for d in drift.get_children():
					var tw: Tween = d.create_tween()
					tw.tween_property(d, "position", d.position + Vector3(randf_range(-0.05, 0.05), -0.12, randf_range(0.05, 0.12)), 0.45).set_ease(Tween.EASE_IN)
					tw.parallel().tween_property(d, "scale", Vector3.ONE * 0.004, 0.5)]]},
		{"dur": 3.8, "fov": 34.0, "hand": 0.4, "blur": [1.6, 0.10],
			"look": func(_t: float, k_: float) -> Array:
				return [_above(sword_at - f * lerpf(1.1, 0.85, k_) + r * 0.55, 0.16), sword_at + Vector3.UP * 0.05],
			"tick": func(t: float, _k: float, _d: float):
				glow.light_energy = 2.6 * smoothstep(0.6, 1.6, t) * (0.8 + 0.2 * sin(t * 15.0))
				fake.position.x += sin(t * 70.0) * 0.0006 * smoothstep(0.6, 1.6, t),
			"cues": [[0.6, func(): c.sound("void", sword_at, -8.0, 0.4)], [1.3, func(): g.combat.fx.burst("dust", sword_at + Vector3.UP * 0.05, Vector3.UP, 0.7)], [2.0, func(): g.combat.fx.burst("dust", sword_at + Vector3.UP * 0.05, f, 0.5)]]},
		{"dur": 2.8, "fov": 22.0, "hand": 0.7, "blur": [0.7, 0.10],
			"look": func(_t: float, k_: float) -> Array:
				var fc := face()
				return [(fc[0] as Vector3) + (fc[1] as Vector3) * lerpf(0.46, 0.42, k_) + Vector3.UP * 0.06 + r * 0.14, fc[0]],
			"tick": func(t: float, _k: float, _d: float):
				c.face({"blink": 1.0 - smoothstep(0.7, 1.0, t) + 0.8 * maxf(0.0, 1.0 - absf(t - 1.5) * 8.0), "grief": 0.5})},
		{"dur": 4.2, "fov": 40.0, "hand": 0.5,
			"look": func(_t: float, k_: float) -> Array:
				var m := foot + f * lerpf(0.6, 1.1, k_)
				return [m + Vector3.UP * lerpf(4.4, 3.6, k_) - f * 0.5, m],
			"start": func(): c.kael("LayToIdle", false, 0.16, 0.0, "cut"),
			"tick": func(t: float, _k: float, _d: float):
				var pull := smoothstep(0.4, 1.4, t) * 0.4 + smoothstep(1.9, 3.0, t) * 0.45
				laid.call(s.floor_(lie + f * pull), 1.0 - smoothstep(1.0, 3.0, t)),
			"cues": [[0.6, func(): g.combat.fx.burst("dust", foot, f, 0.5)], [2.1, func(): g.combat.fx.burst("dust", foot + f, f, 0.5)], [3.2, func(): c.sound("sword_draw", sword_at, -8.0, 0.8)]]},
		{"dur": 5.0, "fov": 24.0, "hand": 0.9, "blur": [1.0, 0.12],
			"start": func():
				fake.visible = false
				hide_.call(false)
				g.player.global_basis = Basis(Vector3.UP, yaw)
				c.kael("Crouch_Idle_Loop", true, 0.7, 0.0, "cut")
				km.scene_fix = func(m): m._turn_global(int(m.bone["neck_01"]), Quaternion(Vector3.RIGHT, -0.25)),
			"look": func(_t: float, k_: float) -> Array:
				var l := on_face(lerpf(0.95, 0.82, k_), 24.0, -0.03)
				return l,
			"tick": func(t: float, _k: float, _d: float):
				var a := smoothstep(1.0, 1.4, t) * (1.0 - smoothstep(2.0, 2.3, t))
				var b := smoothstep(3.0, 3.4, t) * (1.0 - smoothstep(4.1, 4.4, t))
				c.face({"talk": 0.55 * a + 0.75 * b, "grief": 0.35 + 0.5 * smoothstep(2.4, 3.6, t), "blink": maxf(0.0, 1.0 - absf(t - 2.6) * 7.0)})},
		{"dur": 5.0, "fov": 38.0, "hand": 0.6, "blur": [40.0, 0.04],
			"start": func():
				c.kael("Crouch_Idle_Loop", true, 0.7, 0.0, "cut")
				var her = c.actor("aera", s.floor_(ridge, 12.0, 30.0), toward(ridge, foot))
				if her != null:
					her.name = "OnTheRidge",
			"look": func(_t: float, k_: float) -> Array:
				var e := foot - f * 1.7 + r * 0.75 + Vector3.UP * lerpf(1.25, 1.6, k_)
				return [e, foot + f * lerpf(5.0, 13.0, k_) - r * lerpf(0.0, 2.0, k_) + Vector3.UP * lerpf(0.0, 2.0, k_)],
			"cues": [[3.9, func():
				for a in c.actors:
					if is_instance_valid(a) and a.name == "OnTheRidge": a.visible = false]]},
		{"dur": 3.6, "fov": [44.0, 60.0], "hand": 0.4, "ease": "out", "bars": false,
			"start": func():
				c.kael("LayToIdle", false, 0.5, 0.62, "slow"),
			"tick": func(t: float, _k: float, _d: float):
				if t > 1.7 and km.scene != "": c.kael(""),
			"look": func(_t: float, k_: float) -> Array:
				var x: Transform3D = c.play_view()
				return [(foot - f * 1.7 + r * 0.75 + Vector3.UP * 1.4).lerp(x.origin, k_), (foot + f * 4.0 + Vector3.UP * 1.2).lerp(x.origin - x.basis.z * 6.0, k_)]},
	]

## A lens never under the snow.
func _above(p: Vector3, up: float) -> Vector3:
	var fl: Vector3 = s.floor_(p, 3.0, 6.0)
	return Vector3(p.x, fl.y + up, p.z)

func boss_scene(id: String, boss) -> Array:
	if id != "meet_sentinel":
		return []
	var e: Node3D = g.enemy
	var o: Vector3 = g._feet(e)
	var f: Vector3 = ((g.player.global_position - o) * Vector3(1, 0, 1)).normalized()
	var r := f.cross(Vector3.UP)
	var head := func() -> Vector3: return boss._bone_world("head")
	return [
		# Its back, and past it the gate he has to leave by. He is small in front of it.
		{"dur": 2.4, "fov": 38.0, "hand": 0.5, "from": [o - f * 7.4 + r * 2.6 + Vector3.UP * 2.9, o + f * 5.0 + Vector3.UP * 1.3], "to": [o - f * 6.6 + r * 2.2 + Vector3.UP * 2.6, o + f * 5.0 + Vector3.UP * 1.4]},
		{"dur": 4.0, "fov": [34.0, 28.0], "hand": 0.4, "blur": [7.0, 0.08],
			"look": func(_t: float, k: float) -> Array:
				var h: Vector3 = head.call()
				return [o + f * lerpf(5.6, 4.7, k) - r * 0.7 + Vector3.UP * 1.0, h + Vector3.UP * 0.05]},
		{"dur": 1.7, "fov": 30.0, "hand": 0.8, "blur": [2.2, 0.10],
			"start": func(): c.face({"stern": 0.4, "grief": 0.4}),
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.35, 1.2, k), 28.0, -0.05)},
		{"dur": 3.2, "fov": 52.0, "hand": 1.2, "look": func(_t: float, k: float) -> Array:
				return [o + f * lerpf(7.0, 11.0, k) - r * lerpf(1.9, 1.0, k) + Vector3.UP * lerpf(0.7, 1.2, k), o + Vector3.UP * lerpf(2.1, 3.0, k)]},
	]

## Something is behind that gate, and it is looking at his cape.
func _meet_gate() -> Array:
	var k0: Vector3 = s.kael()
	var gate: Vector3 = g.gate_yard.gate.global_position if g.gate_yard != null and is_instance_valid(g.gate_yard.gate) else Vector3(-56, k0.y, -2)
	var to := ((gate - k0) * Vector3(1, 0, 1)).normalized()
	var r := to.cross(Vector3.UP)
	return [
		{"dur": 2.6, "fov": 30.0, "hand": 0.7, "blur": [2.4, 0.09],
			"start": func():
				g.player.rotation.y = atan2(-to.x, -to.z)
				c.kael("Idle_Loop", true, 0.8),
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.25, 1.12, k), -26.0, -0.04),
			"cues": [[0.7, func(): c.sound("chain_snap", gate, -8.0, 0.55)], [1.5, func(): c.sound("oath_breath", gate, 0.0, 0.5)], [1.9, func(): c.face({"stern": 0.6})]]},
		# From the other side of the wood: a red cape in the yard, and heavy breath.
		{"dur": 4.4, "fov": [30.0, 15.0], "hand": 2.2, "blur": [60.0, 0.03], "ink": {"drain": 0.95, "corner": 1.0, "keep": 1.0},
			"look": func(_t: float, k: float) -> Array:
				return [gate + to * -1.4 + Vector3.UP * 2.35 + r * 0.5, k0 + Vector3.UP * lerpf(1.1, 1.25, k)],
			"start": func(): g.player.rotation.y = atan2(-to.x, -to.z) + PI * 0.72,
			"cues": [[0.3, func(): c.sound("oath_breath", gate, 4.0, 0.45)], [2.2, func(): c.sound("oath_breath", gate, 5.0, 0.42)], [3.7, func(): c.sound("breaker_effort", gate, 2.0, 0.7)]]},
		{"dur": 1.0, "fov": 34.0, "hand": 1.6,
			"start": func(): g.player.rotation.y = atan2(-to.x, -to.z),
			"look": func(_t: float, _k: float) -> Array: return [k0 - to * 2.2 + r * 0.7 + Vector3.UP * 1.5, gate + Vector3.UP * 1.8]},
	]

## She has done this before. Her hand has not got used to it.
func _meet_ilyra() -> Array:
	var sanctum = g.region.location("Sanctum")
	var npc: Node3D = sanctum.ilyra if sanctum != null else null
	var at: Vector3 = npc.global_position if npc != null else Vector3(0, -23.5, -9.5)
	var k0 := Vector3(0.35, -24.0, -4.6)
	k0 = s.floor_(k0)
	var candle := at + Vector3(-0.35, 0, -0.95)
	var her = null
	var props := Node3D.new()
	g.world_root.add_child(props)
	c.actors.append(props)
	var wax := CylinderMesh.new()
	wax.top_radius = 0.028
	wax.bottom_radius = 0.032
	wax.height = 0.26
	var flame := SphereMesh.new()
	flame.radius = 0.014
	flame.height = 0.055
	var lit: Array = []
	for i in 5:
		var p := candle + Vector3(-0.34 + 0.17 * i, 1.02 + 0.05 * float(i % 2), 0.06 * float(i % 2))
		thing(props, wax, Transform3D(Basis.IDENTITY, p), Color("#e8dcc0"), 0.6)
		var fl := thing(props, flame, Transform3D(Basis.IDENTITY, p + Vector3.UP * 0.16), Color("#ffc46a"), 1.0, 0.0, 6.0)
		fl.visible = i < 3
		lit.append(fl)
	var ledge := BoxMesh.new()
	ledge.size = Vector3(1.1, 0.07, 0.34)
	thing(props, ledge, Transform3D(Basis.IDENTITY, candle + Vector3(0, 0.86, 0.02)), Color("#6d675e"), 0.9)
	var leg := BoxMesh.new()
	leg.size = Vector3(0.26, 0.84, 0.2)
	thing(props, leg, Transform3D(Basis.IDENTITY, candle + Vector3(0, 0.42, 0.0)), Color("#5d584f"), 0.9)
	var warm := OmniLight3D.new()
	warm.light_color = Color("#ffbf73")
	warm.light_energy = 1.1
	warm.omni_range = 3.4
	props.add_child(warm)
	warm.position = candle + Vector3(0, 1.35, 0.15)
	var taper := Node3D.new()
	props.add_child(taper)
	var stick := CylinderMesh.new()
	stick.top_radius = 0.006
	stick.bottom_radius = 0.007
	stick.height = 0.24
	thing(taper, stick, Transform3D.IDENTITY, Color("#d9caa4"), 0.7)
	thing(taper, flame, Transform3D(Basis.from_scale(Vector3.ONE * 0.8), Vector3.UP * 0.135), Color("#ffc46a"), 1.0, 0.0, 6.0)
	var state := {"her": null, "shake": 0.0}
	c.after.append(func(): if is_instance_valid(npc): npc.visible = g.current_encounter != "ilyra")
	var hold := func(t: float):
		var h = state["her"]
		if not is_instance_valid(h):
			return
		var w: Vector3 = h.bone_at("hand_r") + Vector3.UP * 0.02
		var jig: float = float(state["shake"])
		taper.global_transform = Transform3D(Basis(Vector3(1, 0, 0.3).normalized(), -0.35 + jig * 0.09 * sin(t * 31.0)), w + Vector3(sin(t * 27.0), sin(t * 33.0 + 1.0), 0) * 0.0035 * jig + Vector3.UP * 0.09)
	return [
		{"dur": 4.6, "fade": [0.5, 0.0], "fov": 40.0, "hand": 0.5, "blur": [30.0, 0.03],
			"start": func():
				if is_instance_valid(npc): npc.visible = false
				c.put_kael(k0 + Vector3(0, 0, 3.4), 0.0)
				c.kael("Walk_Loop", true, 0.75, 0.0, "cut")
				state["her"] = c.actor("ilyra", at, 0.0, "Interact")
				if state["her"] != null: state["her"].play("Interact", 0.0, 0.35, true, 0.3),
			"tick": func(t: float, _k: float, _d: float):
				hold.call(t)
				var u := clampf(t / 3.2, 0.0, 1.0)
				g.player.global_position = (k0 + Vector3(0, 0, 3.4 * (1.0 - u))) + Vector3.UP * 0.9
				if t > 3.2 and g.kael_model.scene == "Walk_Loop": c.kael("Idle_Loop", true, 1.0, 0.0, "slow"),
			"cues": [[2.4, func(): lit[3].visible = true]],
			"from": [k0 + Vector3(-1.5, 1.2, 5.4), at + Vector3(0, 1.3, 0)], "to": [k0 + Vector3(-1.1, 1.35, 3.6), at + Vector3(0, 1.35, 0)]},
		{"dur": 3.8, "fov": 30.0, "hand": 0.6, "blur": [2.0, 0.10],
			"tick": func(t: float, _k: float, _d: float): hold.call(t),
			"lines": [[0.8, "ILYRA", "You took longer this time.", 2.6]],
			"cues": [[2.0, func(): lit[4].visible = true]],
			"look": func(_t: float, k: float) -> Array:
				var h = state["her"]
				var w: Vector3 = h.bone_at("head") if is_instance_valid(h) else at + Vector3.UP * 1.9
				return [w + Vector3(lerpf(-0.95, -0.80, k), -0.12, -1.55), w + Vector3(0.12, -0.10, 0)]},
		{"dur": 3.2, "fov": 32.0, "hand": 0.6, "blur": [3.4, 0.08],
			"start": func():
				if state["her"] != null:
					state["her"].turn(PI, 1.5)
					state["her"].play("Idle", 0.8)
				state["shake"] = 1.0
				g.player.rotation.y = 0.0,
			"tick": func(t: float, _k: float, _d: float): hold.call(t),
			"look": func(_t: float, k: float) -> Array:
				return [k0 + Vector3(0.55, 1.62, 0.55).lerp(Vector3(0.48, 1.6, 0.25), k), at + Vector3(0, 1.75, 0)]},
		# The hand with the taper.
		{"dur": 2.8, "fov": 24.0, "hand": 0.3, "blur": [0.9, 0.10],
			"tick": func(t: float, _k: float, _d: float): hold.call(t),
			"look": func(_t: float, _k: float) -> Array:
				var h = state["her"]
				var w: Vector3 = h.bone_at("hand_r") if is_instance_valid(h) else at + Vector3.UP
				return [w + Vector3(-0.30, 0.10, 0.62), w + Vector3.UP * 0.06],
			"cues": [[2.1, func():
				taper.visible = false
				c.sound("oath_breath", at, -14.0, 1.5)]]},
		{"dur": 4.4, "fov": 28.0, "hand": 0.6, "blur": [2.2, 0.09],
			"start": func(): if state["her"] != null: state["her"].play("Talk", 0.5),
			"lines": [[0.5, "ILYRA", "One question, at the end. I ask everyone.", 3.0]],
			"look": func(_t: float, k: float) -> Array:
				var h = state["her"]
				var w: Vector3 = h.bone_at("head") if is_instance_valid(h) else at + Vector3.UP * 1.6
				return [w + Vector3(0.42, 0.02, lerpf(1.45, 1.3, k)), w + Vector3(0, 0.03, 0)]},
		{"dur": 3.0, "fov": 28.0, "hand": 0.6, "blur": [1.8, 0.09],
			"start": func(): c.kael("Idle_Loop", true),
			"lines": [[0.6, V, "She'll never let you through, Kael.", 2.4]],
			"tick": func(_t: float, _k: float, _d: float): c.face({"grief": 0.45}),
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.2, 1.1, k), 24.0, -0.03)},
	]

## The end of it. Her palm on his chest: she finds something there, or she does not.
func _promise() -> Array:
	var sanctum = g.region.location("Sanctum")
	var npc: Node3D = sanctum.ilyra if sanctum != null else null
	var k0: Vector3 = s.kael()
	var at := Vector3(0, -23.5, -9.5)
	var d := ((at - k0) * Vector3(1, 0, 1)).normalized()
	if d.length() < 0.5:
		d = Vector3.FORWARD
	k0 = s.floor_(at - d * 3.6)
	var near := k0 + d * 0.82
	var r := d.cross(Vector3.UP)
	var st := {"her": null}
	c.after.append(func(): if is_instance_valid(npc): npc.visible = true)
	var chest := func() -> Vector3: return bone("spine_03").origin
	return [
		{"dur": 3.4, "fade": [0.4, 0.0], "fov": 26.0, "hand": 0.8, "blur": [1.8, 0.10],
			"start": func():
				if is_instance_valid(npc): npc.visible = false
				c.put_kael(k0, atan2(-d.x, -d.z))
				c.kael("Idle_Loop", true, 1.0, 0.0, "cut")
				st["her"] = c.actor("ilyra", s.floor_(k0 + d * 2.6), toward(d, Vector3.ZERO), "Idle"),
			"tick": func(t: float, _k: float, _d: float):      # he answers, and there is no sound in it
				var a := smoothstep(0.5, 0.9, t) * (1.0 - smoothstep(1.4, 1.7, t)) + smoothstep(2.0, 2.3, t) * (1.0 - smoothstep(2.7, 3.0, t))
				c.face({"talk": 0.7 * a, "grief": 0.3 + 0.5 * smoothstep(1.4, 2.6, t)}),
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.15, 0.98, k), 20.0, -0.02)},
		{"dur": 4.4, "fov": 30.0, "hand": 0.6, "blur": [2.6, 0.08],
			"start": func(): if st["her"] != null: st["her"].walk(near, 3.4),
			"lines": [[0.9, "ILYRA", "Yes. That's where you always stop.", 3.0]],
			"look": func(_t: float, _k: float) -> Array:
				var h = st["her"]
				var w: Vector3 = h.bone_at("head") if is_instance_valid(h) else near + Vector3.UP * 1.9
				return [k0 - d * 0.95 + r * 0.66 + Vector3.UP * 1.58, w + Vector3.UP * -0.02]},
		{"dur": 5.2, "fov": 26.0, "hand": 0.5, "blur": [1.6, 0.10],
			"start": func():
				if st["her"] != null:
					st["her"].at(near, toward(d, Vector3.ZERO))
					st["her"].hold("Push_Loop", 0.1, 0.9),
			"lines": [[1.0, "ILYRA", "I'm so tired of being the one who says no.", 3.6]],
			"look": func(_t: float, k: float) -> Array:
				var w: Vector3 = chest.call()
				return [w - r * lerpf(2.3, 2.0, k) + d * 0.30 + Vector3.UP * 0.30, w + d * 0.38 + Vector3.UP * 0.26]},
		{"dur": 3.4, "fov": 24.0, "hand": 0.5, "blur": [1.5, 0.10],
			"tick": func(t: float, _k: float, _d: float): if st["her"] != null and t > 0.8: st["her"].bow(0.55),
			"look": func(_t: float, k: float) -> Array:
				var h = st["her"]
				var w: Vector3 = h.bone_at("head") if is_instance_valid(h) else near + Vector3.UP * 1.6
				return [w - d * lerpf(1.15, 1.05, k) + r * 0.55 + Vector3.UP * 0.05, w + Vector3.UP * 0.03]},
		{"dur": 4.0, "fade": [0.0, 0.6], "fov": 36.0, "hand": 0.5,
			"start": func():
				if st["her"] != null:
					st["her"].bow(0.0)
					st["her"].play("Idle", 0.7),
			"lines": [[0.4, "ILYRA", "Go, then. Vareth is through the old way.", 3.0]],
			"from": [k0 + r * 2.7 + d * 0.4 + Vector3.UP * 1.5, k0 + d * 0.4 + Vector3.UP * 1.3], "to": [k0 + r * 3.4 + d * 0.4 + Vector3.UP * 1.6, k0 + d * 0.4 + Vector3.UP * 1.25]},
	]

## He goes through. The camera stays, and so does somebody else.
func _leaving() -> Array:
	var gate := Vector3(-119.2, 7.2, -12.0)
	var k0: Vector3 = s.kael()
	var was := k0
	var d := Vector3.LEFT      # the road goes west, whichever side of the gate he is on
	var r := d.cross(Vector3.UP)
	k0 = s.floor_(gate - d * 5.0, 0.8)
	var out: Vector3 = s.floor_(gate + d * 2.0 + r * 0.6, 0.8)
	var hide_at: Vector3 = s.floor_(k0 - d * 0.3 + r * 2.5, 0.8)
	var stand: Vector3 = s.floor_(k0 + d * 0.2 + r * 0.7, 0.8)
	var green := OmniLight3D.new()
	green.light_color = Color("#9fe08a")
	green.light_energy = 2.4
	green.omni_range = 12.0
	g.world_root.add_child(green)
	c.actors.append(green)
	green.global_position = gate + d * 1.6 + Vector3.UP * 2.4
	var book := Node3D.new()
	g.world_root.add_child(book)
	c.actors.append(book)
	var page := BoxMesh.new()
	page.size = Vector3(0.10, 0.008, 0.145)
	for i in 2:
		thing(book, page, Transform3D(Basis(Vector3.BACK, 0.16 * (1 if i == 0 else -1)), Vector3(-0.052 + 0.104 * i, 0.008, 0)), Color("#d9cdb0"), 1.0)
	var skin := BoxMesh.new()
	skin.size = Vector3(0.215, 0.006, 0.155)
	thing(book, skin, Transform3D(Basis.IDENTITY, Vector3(0, -0.006, 0)), Color("#4a2f22"), 0.8)
	var ink_ := BoxMesh.new()
	for i in 9:
		ink_ = BoxMesh.new()
		ink_.size = Vector3(0.072 - 0.02 * float(i % 3 == 2), 0.0012, 0.0035)
		thing(book, ink_, Transform3D(Basis(Vector3.BACK, -0.16), Vector3(0.052, 0.0128, -0.052 + 0.013 * i)), Color("#2a2320"), 1.0)
		thing(book, ink_, Transform3D(Basis(Vector3.BACK, 0.16), Vector3(-0.052, 0.0128, -0.052 + 0.013 * i)), Color("#2a2320"), 1.0)
	book.visible = false
	var st := {"her": null}
	var hold := func():
		var h = st["her"]
		if is_instance_valid(h) and book.visible:
			var a: Vector3 = h.bone_at("hand_l")
			var b: Vector3 = h.bone_at("hand_r")
			var f: Vector3 = -h.global_transform.basis.z
			book.global_transform = Transform3D(Basis(h.global_transform.basis.x, Vector3.UP, h.global_transform.basis.z) * Basis(Vector3.RIGHT, 0.55), a.lerp(b, 0.42) + f * 0.08 + Vector3.UP * 0.05)
	c.after.append(func():
		g.player.visible = true
		g._place_player((was if was.x < gate.x - 2.0 else k0 + d * 3.0) + Vector3.UP * 0.95, atan2(-d.x, -d.z)))
	return [
		{"dur": 3.6, "fade": [0.5, 0.0], "fov": 42.0, "hand": 0.5,
			"start": func():
				c.put_kael(k0, atan2(-d.x, -d.z))
				c.kael("Walk_Loop", true, 0.5, 0.0, "cut"),
			"tick": func(t: float, _k: float, _d: float): c.step_kael(s.floor_(k0 + d * minf(t, 2.6) * 0.45, 0.8), _d),
			"cues": [[2.6, func(): c.kael("Idle_Loop", true, 1.0, 0.0, "slow")]],
			"from": [k0 - d * 2.5 - r * 1.1 + Vector3.UP * 1.3, gate + Vector3.UP * 2.0], "to": [k0 - d * 1.7 - r * 0.9 + Vector3.UP * 1.45, gate + Vector3.UP * 1.9]},
		{"dur": 2.8, "fov": 26.0, "hand": 0.7, "blur": [1.8, 0.10],
			"start": func(): g.player.rotation.y = atan2(-d.x, -d.z) + PI * 0.86,
			"tick": func(_t: float, _k: float, _d: float): c.face({"grief": 0.5}),
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.2, 1.08, k), 24.0, -0.02)},
		# Under the floor of the Sanctum somebody is breathing. It is the breath from the snow.
		{"dur": 5.0, "fade": [0.6, 0.5], "fov": [44.0, 34.0], "hand": 0.3,
			"from": [SEAL + Vector3(3.4, 2.6, 4.2), SEAL], "to": [SEAL + Vector3(1.5, 1.2, 1.9), SEAL],
			"cues": [[0.9, func(): c.sound("oath_breath", SEAL, 2.0, 0.8)], [2.7, func(): c.sound("oath_breath", SEAL, 3.0, 0.72)]]},
		{"dur": 5.4, "fade": [0.4, 0.0], "fov": 40.0, "hand": 0.3,
			"start": func():
				c.put_kael(k0 + d * 1.2, atan2(-d.x, -d.z))
				c.kael("Walk_Loop", true, 0.9, 0.0, "cut")
				st["her"] = c.actor("aera", hide_at, atan2(-d.x, -d.z)),
			"tick": func(t: float, _k: float, _d: float):
				c.step_kael(s.floor_(k0 + d * (1.2 + minf(t * 1.5, 6.0)), 0.8), _d)
				if t > 4.2: g.player.visible = false,
			"cues": [[3.2, func(): if st["her"] != null: st["her"].walk(stand, 2.1)]],
			"from": [k0 - d * 4.4 - r * 1.2 + Vector3.UP * 1.45, gate + Vector3.UP * 1.8], "to": [k0 - d * 4.1 - r * 1.1 + Vector3.UP * 1.45, gate + Vector3.UP * 1.7]},
		{"dur": 5.6, "fov": 30.0, "hand": 0.5, "blur": [0.75, 0.06],
			"start": func():
				if st["her"] != null:
					st["her"].at(s.floor_(k0 + d * 1.9 + r * 0.1, 0.8), atan2(-d.x, -d.z))      # past the brazier, where there is room to look
					st["her"].play("Read", 0.0)
					st["her"].bow(0.5)
				book.visible = true,
			"tick": func(_t: float, _k: float, _d: float): hold.call(),
			"look": func(_t: float, k: float) -> Array:
				var h = st["her"]
				var w: Vector3 = book.global_position if is_instance_valid(h) else stand + Vector3.UP * 1.1
				var eye: Vector3 = h.bone_at("head") if is_instance_valid(h) else w + Vector3.UP * 0.5
				return [w + d * 0.30 - r * lerpf(0.50, 0.44, k) + Vector3.UP * 0.34, w.lerp(eye, 0.22)]},      # across the open book, her hood bent over it
		{"dur": 5.6, "fade": [0.0, 1.0], "fov": 44.0, "hand": 0.3,
			"start": func():
				book.visible = false
				if st["her"] != null:
					st["her"].bow(0.0)
					st["her"].walk(out, 5.0)
				c.title("THE HOLLOW CROWN", 5.2),
			"from": [k0 - d * 4.4 - r * 1.2 + Vector3.UP * 1.45, gate + Vector3.UP * 2.2], "to": [k0 - d * 4.9 - r * 1.2 + Vector3.UP * 1.7, gate + Vector3.UP * 2.8]},
	]

# ------------------------------------------------------------------------------------ the woman at the fire
## She has a fire in the lee of the wall, inside the first gate, and tells whoever passes how things stand: a Crown, seven
## lights, and what people are afraid of. What people say, and no more than that. She does not know Kael's name.
const TELLER := Vector3(8.6, 0.0, -67.5)
const R := "RAVENYTH"
var _her: Node3D
var _her_body: Node3D

func _teller_there() -> void:
	if not ResourceLoader.exists("res://assets/characters/cast/ravenyth.glb"):
		return
	var at: Vector3 = s.floor_(gy(TELLER.x, TELLER.z), 1.5)
	_her = Node3D.new()
	_her.name = "Ravenyth"
	s.props.add_child(_her)
	_her.global_position = at
	_her.rotation.y = toward(at, Vector3(1.0, 0, -72.0))
	_her_body = preload("res://scripts/world/sanctuary/character_model.gd").spawn(_her, "ravenyth")
	g.kit.collider(_her, Vector3(0.7, 1.9, 0.7), Vector3(0, 0.95, 0))
	# her fire: a ring of stones, crossed wood, embers
	var hearth := _by_her(1.05, -1.15)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 10:
		var a := TAU * i / 10.0 + rng.randf_range(-0.1, 0.1)
		var b := SphereMesh.new()
		b.radius = rng.randf_range(0.085, 0.12)
		b.height = b.radius * 1.5
		b.radial_segments = 7
		b.rings = 4
		thing(s.props, b, Transform3D(Basis.from_euler(Vector3(rng.randf(), rng.randf() * TAU, rng.randf())), hearth + Vector3(cos(a) * 0.40, 0.04, sin(a) * 0.40)), Color("#4c4843"), 0.95)
	for i in 5:
		var log := CylinderMesh.new()
		log.top_radius = 0.035
		log.bottom_radius = 0.045
		log.height = 0.62
		log.radial_segments = 8
		var a := TAU * i / 5.0
		thing(s.props, log, Transform3D(Basis(Vector3.UP, a) * Basis(Vector3.RIGHT, 0.95), hearth + Vector3(sin(a) * -0.10, 0.17, cos(a) * -0.10)), Color("#20160f"), 0.95)
	var coals := SphereMesh.new()
	coals.radius = 0.26
	coals.height = 0.12
	thing(s.props, coals, Transform3D(Basis.IDENTITY, hearth + Vector3.UP * 0.03), Color("#ff5a1c"), 1.0, 0.0, 1.6)
	preload("res://scripts/world/sanctuary/courtyard_art.gd").fire(g.kit, s.props, hearth + Vector3.UP * 0.22, 0.42)
	g.region.interact(s.props, at, "Listen to", "the woman at the fire", _listen, {"id": "story:teller", "radius": 3.0, "height": 2.15, "color": Color("#ffcf8a"),
		"condition": func() -> bool: return not s.fighting(), "blocked": "Not now."})

func _listen(_g) -> void:
	if not s.scene("teller"):
		_say("Talk")
		s.talk("", [[R, "Again? It goes the same way every time. A Crown, seven lights, and then the dark."], [R, "I'm waiting for somebody to change the end."]])
		s.after(9.0, func(): _say("Idle"))

func _say(clip: String, again := false) -> void:
	if is_instance_valid(_her_body):
		preload("res://scripts/world/sanctuary/character_model.gd").play(_her_body, clip, again, 0.6)

## A place `f` metres before her and `r` to her right, on the ground.
func _by_her(f: float, r: float) -> Vector3:
	var b := _her.global_transform.basis.orthonormalized()
	return s.floor_(_her.global_position - b.z * f + b.x * r, 1.5)

func _teller_scene() -> Array:
	if not is_instance_valid(_her_body):
		return []
	var h: Vector3 = _her.global_position
	var k0 := _by_her(2.35, 0.55)
	var see := toward(k0, h)
	var up := Vector3.UP
	var q := func(f: float, r: float, y: float) -> Vector3:
		var b := _her.global_transform.basis.orthonormalized()
		return h - b.z * f + b.x * r + up * y
	c.after.append(func(): _say("Idle"))
	return [
		{"dur": 5.6, "fade": [0.5, 0.0], "fov": 40.0, "hand": 0.4, "lines": [[1.1, R, "Come closer. The fire doesn't mind.", 2.2], [3.7, K, "Who are you?", 1.5]],      # the two of them and the fire
			"start": func():
				c.put_kael(k0, see)
				c.kael("Idle_Loop", true, 1.0, 0.0, "cut")
				_say("Idle"),
			"from": [q.call(4.9, -2.6, 1.7), q.call(1.0, 0.1, 1.05)], "to": [q.call(4.4, -2.5, 1.6), q.call(0.9, 0.1, 1.1)]},
		{"dur": 5.0, "fov": 32.0, "hand": 0.35, "blur": [3.4, 0.05], "lines": [[0.5, R, "Somebody who remembers things out loud. It passes the winter.", 3.8]],
			"start": func(): _say("Talk"),
			"from": [q.call(2.25, -0.75, 1.62), q.call(0, 0.05, 1.56)], "to": [q.call(1.95, -0.65, 1.62), q.call(0, 0.05, 1.60)]},
		{"dur": 6.6, "fov": 42.0, "hand": 0.35, "lines": [[0.6, R, "There was a Crown once. Seven lights in it, and a kingdom kept by every one of them.", 5.2]],      # from below: her hand holds it up
			"start": func(): _say("Crown", true),
			"from": [q.call(1.9, -0.75, 0.75), q.call(0, -0.12, 1.62)], "to": [q.call(1.75, -0.85, 0.85), q.call(0, -0.15, 1.70)]},
		{"dur": 7.4, "fov": 34.0, "hand": 0.35, "blur": [3.0, 0.05], "lines": [[0.8, R, "Then it broke. The lights went home, and nobody has kept them since.", 5.6]],      # and lets it go
			"start": func(): _say("Broken", true),
			"from": [q.call(2.25, -0.95, 1.55), q.call(0.1, -0.05, 1.42)], "to": [q.call(1.95, -0.8, 1.5), q.call(0.1, -0.05, 1.42)]},
		{"dur": 8.2, "fov": 26.0, "hand": 0.3, "blur": [2.6, 0.06], "lines": [[0.6, R, "They say something still sits where the Crown was.", 3.0], [4.2, R, "The Hollow King. They tell the children he's only a story. Then they bar the door.", 3.8]],
			"start": func(): _say("Idle"),
			"from": [q.call(1.75, 0.50, 1.74), q.call(0, 0.09, 1.72)], "to": [q.call(1.30, 0.38, 1.74), q.call(0, 0.09, 1.73)]},
		{"dur": 7.4, "fov": 29.0, "hand": 0.35, "blur": [3.4, 0.05], "lines": [[0.5, R, "Seven Blades stood between him and the rest of us.", 2.8], [3.7, R, "They came up this road one winter. Nobody lit the lamps in the morning.", 3.4]],      # over her shoulder: what it does to his face
			"start": func(): _say("Talk"),
			"from": [q.call(-0.75, 0.95, 1.78), k0 + up * 1.55], "to": [q.call(-0.15, 0.95, 1.72), k0 + up * 1.60]},
		{"dur": 7.0, "fov": 32.0, "hand": 0.35, "blur": [3.4, 0.05], "lines": [[0.6, K, "You tell it well.", 1.6], [2.8, R, "I've had practice. You listen better than the last one.", 3.4]],
			"start": func(): _say("Idle"),
			"from": [q.call(2.2, -0.35, 1.66), q.call(0, 0.05, 1.62)], "to": [q.call(1.8, -0.3, 1.68), q.call(0, 0.05, 1.67)]},
		{"dur": 5.6, "fov": 44.0, "hand": 0.4, "fade": [0.0, 0.5], "lines": [[0.5, R, "Seven kingdoms. Seven lights. Somebody ought to go and ask for them back.", 4.2]],
			"start": func(): _say("Talk"),
			"from": [q.call(4.2, 2.3, 1.5), q.call(1.0, 0.0, 1.15)], "to": [q.call(5.3, 2.9, 1.9), q.call(1.0, 0.0, 1.25)]},
	]
