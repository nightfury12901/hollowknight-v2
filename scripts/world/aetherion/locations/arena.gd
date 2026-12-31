extends Node3D
## H. The Astral Crown: the open astrolabe where the Warden kept the sky. The fight is scripts/combat/astral_warden.gd.

var r
var k
var g
var a

const C := Vector3(544, 128.0, -10)
var rings: Array[Node3D] = []
var floor_mat: ShaderMaterial
var power := 0.0              # how far the Crown has woken: 0 asleep, 1 the rupture (set by the Warden's fight)
var want := 0.0
var hub_light: OmniLight3D
var hub_beam: Node3D
var loose: Node3D             # stones the rupture lifts off the mountain
var pillars = null             # what cover there is on the floor (crown_pillars.gd)
var _t := 0.0

func build() -> void:
	r.add_zone("The Astral Crown", Vector3(494, 116, -64), Vector3(600, 260, 44), "zone.aetherion.crown")
	# One clear, level floor thirty metres to the edge. Its rings are cut stone, readable from any side.
	floor_mat = a.star_floor(30.0, {"gloss": 0.4, "rays": 24.0, "worn_amt": 0.6, "calm": 1.0, "stone_a": Color("#5a606d"), "stone_b": Color("#8d8576"), "gold": Color("#b58a45")})
	a.disc(self, C + Vector3(0, 0.1, 0), 30.0, 0.8, floor_mat, 5.0, 96)
	add_to_group("astral_crown")
	_inlay()
	_gallery()
	_ribs()
	_machine()
	_cradle()
	if not OS.get_cmdline_user_args().has("--old-warden"):
		pillars = preload("res://scripts/combat/crown_pillars.gd").new()
		add_child(pillars)
		pillars.build(a, C)

## Bronze let into the floor: three graduated circles, the hours, and a stud at every fifth degree. All of it lies
## within two centimetres of the stone and none of it collides.
func _inlay() -> void:
	var brass: Material = a.mat("ae_metal_plain")
	for e in [[11.6, 0.10], [21.4, 0.13], [29.3, 0.20]]:
		var tm := TorusMesh.new()
		tm.inner_radius = float(e[0]) - float(e[1])
		tm.outer_radius = float(e[0]) + float(e[1])
		tm.rings = 96
		tm.ring_segments = 8
		var mi := MeshInstance3D.new()
		mi.mesh = tm
		mi.material_override = brass
		mi.scale = Vector3(1, 0.22, 1)
		mi.position = C + Vector3(0, 0.105, 0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	for set_ in [[72, 24.6, Vector3(0.09, 0.05, 0.42)], [24, 24.6, Vector3(0.16, 0.06, 1.3)], [12, 15.6, Vector3(0.12, 0.05, 6.6)]]:
		var bm := BoxMesh.new()
		bm.size = set_[2]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = bm
		mm.instance_count = set_[0]
		for i in range(set_[0]):
			var b := Basis(Vector3.UP, TAU * (i + 0.5 * float(set_[0] == 12)) / set_[0])
			mm.set_instance_transform(i, Transform3D(b, C + b * Vector3(0, 0, -float(set_[1])) + Vector3(0, 0.10, 0)))
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = brass
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
	# Instruments still standing on the galleries, clear of the stairs.
	for e in [["ae_quadrant", 60.0, 1.1], ["ae_quadrant", 300.0, 1.1], ["ae_globe", 172.0, 1.0], ["ae_scope", 196.0, 1.0]]:
		var d := Basis(Vector3.UP, deg_to_rad(e[1])) * Vector3(0, 0, -1)
		a.piece(self, e[0], C + d * 33.2 + Vector3(0, 2.2, 0), float(e[1]) + 180.0, {"s": e[2]})
	# Dust in the light, the whole year round.
	var p := CPUParticles3D.new()
	p.amount = 110
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(28, 6, 28)
	p.direction = Vector3(0.4, 1, 0.1)
	p.gravity = Vector3.ZERO
	p.initial_velocity_min = 0.1
	p.initial_velocity_max = 0.5
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 0.07
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.albedo_color = Color(0.75, 0.82, 1.0, 0.55)
	m.albedo_texture = load("res://scripts/combat/astral_warden.gd")._puff_tex()
	q.material = m
	p.mesh = q
	p.position = C + Vector3(0, 6.5, 0)
	p.visibility_aabb = AABB(Vector3(-32, -8, -32), Vector3(64, 22, 64))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)

## The fight turns the old machine on by degrees.
func wake(p: float) -> void:
	want = p

func _gallery() -> void:
	# A raised walk on three sides, a step up from the floor, with stairs between its broken lengths.
	var y := C.y + 2.2
	for q in [[20.0, 100.0], [140.0, 220.0], [260.0, 340.0]]:
		var n := 8
		for i in range(n):
			var a0 := deg_to_rad(lerpf(q[0], q[1], float(i) / n))
			var a1 := deg_to_rad(lerpf(q[0], q[1], (i + 1.0) / n))
			var m := (a0 + a1) * 0.5
			var d := Vector3(-sin(m), 0, -cos(m))
			var yaw := rad_to_deg(m)
			a.slab(self, C + d * 32.2 + Vector3(0, 2.2, 0), Vector3(5.9, 4.4, 5.0), "ae_pave", yaw)
			if i in [0, n - 1]:
				continue
			a.rail(self, C + Vector3(-sin(a0), 0, -cos(a0)) * 34.4 + Vector3(0, 2.2, 0), C + Vector3(-sin(a1), 0, -cos(a1)) * 34.4 + Vector3(0, 2.2, 0), 0.3)
		for e in [[q[0], -1.0], [q[1], 1.0]]:
			var t := deg_to_rad(e[0] + 8.6 * e[1])
			var t1 := deg_to_rad(e[0])
			a.flight(self, C + Vector3(-sin(t), 0, -cos(t)) * 32.2 + Vector3(0, 0.12, 0), C + Vector3(-sin(t1), 0, -cos(t1)) * 32.2 + Vector3(0, 2.2, 0), 4.4, true)
	for t in [0.0, 120.0, 240.0]:       # open bays between galleries, railed at the lip
		var m := deg_to_rad(t)
		var d := Vector3(-sin(m), 0, -cos(m))
		var side := Vector3(-d.z, 0, d.x)
		a.slab(self, C + d * 31.8 + Vector3(0, 0.08, 0), Vector3(17.0, 3.0, 5.4), "ae_pave", t)
		a.rail(self, C + d * 34.2 - side * 6.0, C + d * 34.2 + side * 6.0, 0.2)
	r.record(self, C + Vector3(-31.0, 2.2, 6.0), "a_crown_floor", "note", 270.0)
	a.cache(self, C + Vector3(20.6, 2.2, 24.6), 215.0, "crown_gallery", {"consumable.ember_draught": 2, "quest.a_brass_lens": 1}, 160)

func _ribs() -> void:
	# Twelve horns lean over the floor: the hours. Two have fallen.
	for i in range(12):
		var yaw := 15.0 + 30.0 * i
		var d := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, 0, -1)
		if i == 4:
			a.piece(self, "ae_rib", C + d * 40.0 + Vector3(0, -6.0, 0), yaw + 180.0, {"s": Vector3(1.1, 0.7, 1.1), "solid": false})
			a.debris(self, C + d * 31.8, 2.4, 6, 90 + i, C.y + 2.2)
			continue
		if i == 9:
			a.piece(self, "ae_rib", C + d * 44.0 + Vector3(0, -8.0, 0), yaw + 150.0, {"s": Vector3(1.1, 0.8, 1.1), "tilt": Vector3(-28, 0, 14), "solid": false})
			continue
		a.piece(self, "ae_rib", C + d * 37.6 + Vector3(0, -3.0, 0), yaw + 180.0, {"s": Vector3(1.25, 1.25, 1.25)})
		if i % 3 == 0:
			a.light(self, C + d * 30.0 + Vector3(0, 6.0, 0), Color("#a58cff"), 1.4, 14.0, 110.0)

func _machine() -> void:
	# The sky's own instrument, tipped off its bearings and sunk into the eastern rock.
	for i in range(3):
		var p := Node3D.new()
		p.position = C + Vector3(49.0, 17.0, 0)
		p.rotation_degrees = [Vector3(78, 74, 0), Vector3(60, 118, 0), Vector3(96, 40, 0)][i]
		add_child(p)
		a.piece(p, "ae_ring_%d" % i, Vector3.ZERO, 0.0, {"s": [5.0, 4.6, 4.2][i], "solid": false})
		rings.append(p)
	a.piece(self, "ae_core", C + Vector3(49.0, 17.0, 0), 0.0, {"s": 2.4, "solid": false, "swap": {"ae_lens": "ae_violet"}})
	hub_light = a.light(self, C + Vector3(44.0, 16.0, 0), Color("#8c6bff"), 3.0, 34.0, 200.0)
	hub_beam = a.beam(self, C + Vector3(49.0, 17.0, 0), C + Vector3(49.0, 190.0, 0), 1.6, 5.0, Color("#a9b8ff"), 0.9)
	hub_beam.visible = false
	loose = Node3D.new()
	loose.position = C
	loose.visible = false
	add_child(loose)
	var rg := RandomNumberGenerator.new()
	rg.seed = 5
	for i in range(18):
		var an := TAU * i / 18.0 + rg.randf_range(-0.1, 0.1)
		var rr := rg.randf_range(38.0, 52.0)
		a.piece(loose, ["ae_frag_a", "ae_frag_b", "ae_frag_c"][i % 3], Vector3(cos(an) * rr, rg.randf_range(-3.0, 15.0), sin(an) * rr), rg.randf() * 360.0,
			{"s": rg.randf_range(1.0, 2.6), "solid": false, "shadow": false, "tilt": Vector3(rg.randf() * 90.0, 0, rg.randf() * 90.0), "vis": 200.0})
	for e in [[Vector3(31.0, 2.2, -13.0), Vector3(47, 30, -12)], [Vector3(31.0, 2.2, 13.0), Vector3(47, 30, 12)]]:
		a.piece(self, "ae_anchor", C + (e[0] as Vector3) + Vector3(1.4, -0.2, 0), 0.0, {"s": 0.6})
		a.chain(self, C + (e[0] as Vector3) + Vector3(1.4, 2.0, 0), C + (e[1] as Vector3), 3.0, 1.8)
	for e in [[23.0, 48.0, 1.2, 0.0], [-20.0, 44.0, 1.0, 40.0], [38.0, -38.0, 1.3, 90.0]]:
		a.shards(self, Vector3(C.x + e[0], r.terrain.height_at(C.x + e[0], C.z + e[1]) - 0.3, C.z + e[1]), 2.4 * e[2], true, e[3])
	a.shards(self, C + Vector3(27.4, 0.1, -3.4), 1.2, true, 10.0)
	a.shards(self, C + Vector3(26.6, 0.1, 4.4), 1.0)

func _cradle() -> void:
	# Where it stood: four sockets worn by four feet, the tethers cut from the inside.
	var c := C + Vector3(20.0, 0.12, 0)
	a.disc(self, c + Vector3(0, 0.35, 0), 5.4, 0.5, a.mat("ae_floor_dark"), 0.0, 36)
	for e in [[-3.2, -3.2], [-3.2, 3.2], [3.2, -3.2], [3.2, 3.2]]:
		a.disc(self, c + Vector3(e[0], 0.55, e[1]), 1.1, 0.3, a.mat("ae_metal_plain"), 0.7, 20)
		a.chain(self, c + Vector3(e[0], 0.7, e[1]), c + Vector3(e[0] * 1.9, 0.42, e[1] * 1.7), 0.1, 0.55)
	# Ramps so the dais never trips a dodge.
	for t in range(12):
		var d := Vector3(cos(TAU * t / 12.0), 0, sin(TAU * t / 12.0))
		a.ramp(self, c + d * 6.8 + Vector3(0, -0.02, 0), c + d * 5.2 + Vector3(0, 0.35, 0), 3.4, 0.3)
	r.record(self, C + Vector3(17.6, 0.12, 9.4), "a_empty_cradle", "note", 120.0)
	# Kael calls it down himself. Lose, and it will answer again; win, and its keystone is left in the socket.
	r.interact(self, c + Vector3(-5.2, 0.3, 0), "Set a hand on", "the empty cradle", func(gm):
		gm.start_encounter("warden"), {"id": "warden:call", "color": Color("#8fc8ff"), "radius": 3.0,
		"condition": func(): return GameState.has_flag("dragon.crown_met") and not GameState.has_flag("boss.warden.defeated") and r.game.current_encounter == ""})
	r.interact(self, c + Vector3(-5.2, 0.3, 0), "Take", "the Warden's keystone", func(gm):
		GameState.set_flag("item.wardens_keystone")
		r.give("key.a_keystone")
		gm.show_toast("It is a scale, not a stone. Someone cut a key into it while it was still growing.", Color("#cfe4ff"), 6.0), {"id": "warden:keystone", "color": Color("#ffd98a"), "radius": 3.0,
		"condition": func(): return GameState.has_flag("boss.warden.defeated") and not GameState.has_flag("item.wardens_keystone")})

func refresh() -> void:
	floor_mat.set_shader_parameter("live", 0.4 if GameState.has_flag("puzzle.a_crown.solved") else 0.0)

func tick(delta: float) -> void:
	_t += delta
	var was := power
	power = move_toward(power, want, delta * 0.45)
	r.crown_power = power
	for i in range(rings.size()):
		rings[i].rotate_object_local(Vector3.UP, delta * [0.012, -0.018, 0.026][i] * (1.0 + 34.0 * power * power))
	if power <= 0.0 and was <= 0.0:
		return
	floor_mat.set_shader_parameter("live", maxf(0.4 if GameState.has_flag("puzzle.a_crown.solved") else 0.0, power * (0.75 + 0.2 * sin(_t * 2.2))))
	hub_light.light_energy = 3.0 + 7.0 * power
	hub_beam.visible = power > 0.6
	loose.visible = power > 0.3
	loose.position.y = C.y - 16.0 * (1.0 - smoothstep(0.3, 1.0, power))
	loose.rotate_y(delta * 0.05 * power)
