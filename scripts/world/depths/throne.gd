extends Node3D
## The Last Hall, where seven lights hang low like lamps in a house, and the room after it, with a chair in it. (docs/briefs/ref_empty_chair.jpg
## for the room; the chair itself is plain cold stone that nobody has ever sat in, as the story has it.)

const Bits := preload("res://scripts/world/depths/bits.gd")
const HALL := Vector3(0, 32.0, 402)
const ROOM := Vector3(0, 32.0, 460)
const SEAT := Vector3(0, 33.9, 487)
const LIGHTS := [["shadow", "#8a7cff"], ["tether", "#8fd07a"], ["star", "#cfe0ff"], ["ember", "#ff8a48"], ["tide", "#58d0c4"], ["echo", "#a8d8ff"], ["sever", "#3a1c22"]]
var r
var k
var g
var a
var lamps: Array[Node3D] = []
var _glows: Array[OmniLight3D] = []
var _seal: Node3D
var seat: Node3D
var crown: Node3D
var rays: Array = []

func build() -> void:
	hall()
	room()
	refresh()

func hall() -> void:
	var c: Vector3 = r.at(HALL.x, HALL.y, HALL.z)
	r.waystone(self, c + Vector3(-11.5, 0, -15), 300.0, "The Last Hall")
	a.slab(self, c + Vector3(0, 0.06, 0), Vector3(24, 0.3, 43), "ae_floor")
	a.slab(self, c + Vector3(0, 0.09, 0), Vector3(4.4, 0.05, 43), "ae_rug", 0.0, false).material_override = _red()
	for s in [-1.0, 1.0]:
		a.block(self, c + Vector3(s * 14.6, -2.0, 0), Vector3(1.6, 22.0, 45.0), "ae_ashlar_dark")
		for i in 7:
			var z := -18.6 + i * 6.2
			a.piece(self, "pillar", c + Vector3(s * 9.4, -0.1, z), 0.0, {"s": Vector3(0.44, 0.92, 0.44), "vis": 300.0})
			a.piece(self, "ruin_arch", c + Vector3(s * 13.5, 0, z + 3.1), 90.0, {"s": Vector3(0.72, 1.5, 0.5), "solid": false, "vis": 220.0}) if i % 2 == 0 and i < 6 else null
			_drape(c + Vector3(s * 13.4, 14.5, z), 90.0 * s, 2.2, 9.5) if i % 2 == 1 else null
	for i in 7:
		a.slab(self, c + Vector3(0, 17.4, -18.6 + i * 6.2), Vector3(30.0, 1.4, 1.2), "ae_ashlar_dark", 0.0, false)
	a.slab(self, c + Vector3(0, 20.4, 0), Vector3(31.0, 1.0, 45.0), "ae_ashlar_dark", 0.0, false)
	for i in 7:
		var s := -1.0 if i % 2 == 0 else 1.0
		var p := c + Vector3(s * (3.6 if i < 6 else 0.0), 2.9, -14.0 + i * 5.0)
		var h: Node3D = a.holder(self, "Light%d" % i, p)
		var had := h.get_child_count()
		a.chain(h, Vector3(0, 0.45, 0), Vector3(0, 13.0, 0), 0.0, 0.35)
		for q in range(had, h.get_child_count()): h.get_child(q).set_meta("chain", true)
		a.piece(h, "hoop", Vector3.ZERO, 0.0, {"s": 0.085, "solid": false})
		var ball := SphereMesh.new()
		ball.radius = 0.24
		ball.height = 0.48
		var col := Color(LIGHTS[i][1])
		Bits.put(h, ball, Vector3.ZERO, Bits.plain(col, 0.2, 0.0, 2.4 if i < 6 else 0.5))
		_glows.append(a.light(h, Vector3.ZERO, col if i < 6 else Color("#ff5040"), 3.0 if i < 6 else 1.2, 11.0, 120.0))
		lamps.append(h)
	r.record(self, c + Vector3(8.0, 0.1, -17.0), "d_hall", "stone", 140.0)
	r.interact(self, c + Vector3(0, 1.0, -2.0), "Reach out", "the seven lights", func(gm): take(gm), {"id": "depths:lights", "radius": 4.2, "color": Color("#ff8a78"),
		"condition": func() -> bool: return GameState.has_flag("depths.walked") and not GameState.has_flag("powers.back")})
	# the last door: it is open; the seven lights are what holds it
	_seal = a.holder(self, "Seal", r.at(0, 32.0, 426.0))
	for s in [-1.0, 1.0]:      # two leaves
		var leaf: Node3D = a.piece(_seal, "door", Vector3.ZERO, 0.0, {"s": Vector3(1.0, 1.1, 1.0), "solid": false})
		if s > 0.0: leaf.rotate_y(PI)
	k.collider(_seal, Vector3(8.4, 9.0, 0.8), Vector3(0, 4.0, 0))
	for s in [-1.0, 1.0]:
		a.block(self, r.at(s * 9.4, 30.0, 426.0), Vector3(11.4, 20.4, 2.6), "ae_ashlar")
	a.block(self, r.at(0, 41.0, 426.0), Vector3(8.0, 9.4, 2.6), "ae_ashlar")

func room() -> void:
	var c: Vector3 = r.at(ROOM.x, ROOM.y, ROOM.z)
	a.disc(self, c + Vector3(0, 0.08, 0), 31.0, 0.4, a.m("floor"), 0.0, 64)
	a.disc(self, c + Vector3(0, 0.12, 0), 21.0, 0.1, a.m("floor_dark"), 0.0, 64)
	a.disc(self, c + Vector3(0, 0.15, 0), 15.0, 0.1, a.m("floor"), 0.0, 64)
	# the runner, all the way from the door to the chair
	a.slab(self, r.at(0, 32.20, 451.5), Vector3(4.2, 0.05, 50.0), "ae_rug", 0.0, false).material_override = _red()
	# a round of pillars, two deep, with arches over them
	for i in 26:
		var t := TAU * (i + 0.5) / 26.0
		var d := Vector3(cos(t), 0, sin(t))
		if d.z < -0.90 or d.z > 0.90: continue
		a.piece(self, "pillar", c + d * 28.6 - Vector3(0, 0.1, 0), -rad_to_deg(t), {"s": Vector3(0.72, 1.35, 0.72), "vis": 500.0})
		a.piece(self, "ruin_arch", c + Vector3(cos(t + PI / 26.0), 0, sin(t + PI / 26.0)) * 31.4, 90.0 - rad_to_deg(t + PI / 26.0), {"s": Vector3(0.9, 1.9, 0.7), "vis": 400.0}) if i % 2 == 0 else null
	for i in 20:
		var t := TAU * (i + 0.5) / 20.0
		var d := Vector3(cos(t), 0, sin(t))
		if absf(d.z) > 0.93: continue
		a.piece(self, "keep_d", c + d * 41.0 - Vector3(0, 16.0, 0), 90.0 - rad_to_deg(t), {"s": Vector3(1.05, 1.35, 1.05), "solid": false, "vis": 700.0})
	# the wall behind it and the window: round-headed, and the light comes in through it from nowhere
	var b: Vector3 = r.at(0, 32.0, 494.0)
	for s in [-1.0, 1.0]:
		a.block(self, b + Vector3(s * 11.6, -4.0, 0), Vector3(12.0, 34.0, 3.4), "ae_ashlar")
		a.piece(self, "pillar", b + Vector3(s * 6.6, 0, -2.4), 0.0, {"s": Vector3(0.62, 1.42, 0.62), "solid": false})
		a.piece(self, "tower_e", b + Vector3(s * 15.5, 0, -2.0), 0.0, {"s": Vector3(1.2, 1.35, 1.2), "solid": false})
		for q in 2:
			_drape(b + Vector3(s * (9.4 + 3.6 * q), 25.0 - 1.5 * q, -2.0), 0.0, 3.0, 19.0 - q * 2.0)
	a.block(self, b + Vector3(0, 24.0, 0), Vector3(12.0, 6.0, 3.4), "ae_ashlar")
	_window(b + Vector3(0, 5.0, 0.4), 5.3, 13.0)
	for i in 5:
		var x := -3.6 + 1.8 * i
		_ray(b + Vector3(x, 15.0, -1.0), Vector3(x * 1.8, 0.4, -22.0 - 2.0 * absf(i - 2)), 1.5)
	# five steps and a chair
	for i in 5:
		a.disc(self, r.at(0, 32.1 + 0.36 * (i + 1), 487.5), 9.6 - i * 1.05, 0.38, a.m("ashlar" if i % 2 else "in"), 0.0, 44)
		var front := 487.5 - (9.6 - i * 1.05)      # the runner goes up them: a tread and a riser to each
		a.slab(self, r.at(0, 32.135 + 0.36 * (i + 1), front + 0.52), Vector3(2.4, 0.035, 1.14), "ae_rug", 0.0, false).material_override = _red()
		a.slab(self, r.at(0, 32.13 + 0.36 * (i + 1), front - 0.03), Vector3(2.4, 0.40, 0.05), "ae_rug", 0.0, false).material_override = _red()
	a.ramp(self, r.at(0, 32.1, 476.6), r.at(0, 33.9, 482.6), 9.0)
	seat = a.holder(self, "Seat", r.at(SEAT.x, SEAT.y, SEAT.z))
	_chair(seat)
	k.collider(self, Vector3(1.7, 3.0, 1.2), r.at(SEAT.x, SEAT.y + 1.4, SEAT.z + 0.35))
	for s in [-1.0, 1.0]:      # fire in bowls on plinths
		var p: Vector3 = r.at(s * 7.6, 32.4, 480.6)
		a.block(self, p, Vector3(1.5, 2.2, 1.5), "ae_ashlar")
		a.block(self, p + Vector3(0, 2.2, 0), Vector3(1.8, 0.24, 1.8), "ae_gold", 0.0, false)
		k.cyl(self, 0.95, 0.45, 0.6, p + Vector3(0, 2.75, 0), a.m("bronze"), false, 20)
		a.fire(self, p + Vector3(0, 3.0, 0), 1.25, 3.4)
	for e in [[-18, 448], [18, 448], [-20, 468], [20, 468]]:
		a.piece(self, "brazier", r.at(e[0], 32.1, e[1]))
		a.light(self, r.at(e[0], 34.5, e[1]), Color("#ffa850"), 2.8, 15.0, 160.0)
	a.light(self, r.at(0, 48, 484), Color("#ffd8a0"), 9.0, 42.0, 300.0)
	a.light(self, r.at(0, 47, 458), Color("#8898c8"), 4.0, 38.0, 300.0)
	crown = a.holder(self, "Crown", r.at(0, SEAT.y + 0.72, SEAT.z - 0.05))
	Crown.build(crown)
	crown.visible = false

const Crown := preload("res://scripts/world/depths/crown.gd")

func _chair(h: Node3D) -> void:      # plain, cold, worn by nothing
	a.block(h, Vector3(0, 0, 0.1), Vector3(1.5, 0.62, 1.2), "ae_in", 0.0, false)
	a.block(h, Vector3(0, 0.62, 0.55), Vector3(1.5, 2.5, 0.32), "ae_in", 0.0, false)
	a.block(h, Vector3(0, 3.12, 0.55), Vector3(1.1, 0.34, 0.32), "ae_in", 0.0, false)
	for s in [-1.0, 1.0]:
		a.block(h, Vector3(s * 0.64, 0.62, 0.05), Vector3(0.24, 0.46, 0.86), "ae_in", 0.0, false)

static var _rug: StandardMaterial3D
func _red() -> StandardMaterial3D:
	if _rug == null:
		_rug = Bits.plain(Color("#2c0a0c"), 0.95)
		_rug.normal_enabled = true
		_rug.normal_texture = Aeth.scan("fresh_snow", "Normal")
		_rug.uv1_triplanar = true
		_rug.uv1_world_triplanar = true
		_rug.normal_scale = 0.5
	return _rug
const Aeth := preload("res://scripts/world/aetherion/aetherion_art.gd")

func _drape(top: Vector3, yaw: float, w: float, h: float) -> void:      # hung in folds
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 22
	var pt := func(i: int, j: int) -> Vector3:
		var u := float(i) / n
		var v := float(j) / 6.0
		return Vector3((u - 0.5) * w * (1.0 - 0.10 * sin(v * PI)), -v * h + (0.35 * sin(u * PI) if j == 6 else 0.0), 0.13 * sin(u * 21.0 + v * 0.8) * (0.4 + 0.6 * v))
	for i in n:
		for j in 6:
			for e in [[i, j], [i, j + 1], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i + 1, j]]:
				st.set_smooth_group(0)
				st.add_vertex(pt.call(e[0], e[1]))
	st.index()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m := _red().duplicate() as StandardMaterial3D
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.position = top
	mi.rotation_degrees.y = yaw
	mi.set_meta("no_grain", true)
	add_child(mi)
	a.slab(self, top + Vector3(0, 0.1, 0), Vector3(w + 0.5, 0.14, 0.14), "ae_gold", yaw, false)

func _window(p: Vector3, half: float, h: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := [Vector3(half, 0, 0), Vector3(-half, 0, 0)]
	for i in 21:
		rim.append(Vector3(-half * cos(PI * i / 20.0), h + half * sin(PI * i / 20.0), 0))
	var mid := Vector3(0, h * 0.6, 0)
	for i in rim.size():
		for v in [mid, rim[(i + 1) % rim.size()], rim[i]]:
			st.set_uv(Vector2(v.x / half * 0.5 + 0.5, 1.0 - v.y / (h + half)))
			st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var m: ShaderMaterial = a._surf("gate_light", {})
	mi.material_override = m
	mi.position = p
	mi.set_meta("no_grain", true)
	add_child(mi)
	for x in [-0.5, 0.0, 0.5]:      # its bars
		a.slab(self, p + Vector3(x * half * 1.3, h + half * 0.8, -0.2), Vector3(0.24, h + half * 0.8, 0.3), "ae_dark", 0.0, false)
	for y in [3.5, 7.5, 11.5]:
		a.slab(self, p + Vector3(0, y, -0.2), Vector3(half * 2.0, 0.18, 0.28), "ae_dark", 0.0, false)
	for i in 14:      # and its arch, in cut stones
		var t := PI * (i + 0.5) / 14.0
		var b: MeshInstance3D = a.slab(self, Vector3.ZERO, Vector3(1.5, 1.35, 1.0), "ae_in", 0.0, false)
		b.position = p + Vector3(cos(t) * (half + 0.5), h + sin(t) * (half + 0.5), -1.5)
		b.rotation = Vector3(0, 0, t)

func _ray(from: Vector3, run: Vector3, w: float) -> void:
	var l := (run + Vector3(0, -15.0, 0)).length()
	var c := CylinderMesh.new()
	c.top_radius = w * 0.45
	c.bottom_radius = w
	c.height = l
	c.radial_segments = 20
	c.cap_top = false
	c.cap_bottom = false
	var mi := MeshInstance3D.new()
	mi.mesh = c
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/shaders/light_shaft.gdshader")
	m.set_shader_parameter("gain", 0.11)
	m.set_shader_parameter("lo", 0.1)
	mi.material_override = m
	var d := (run + Vector3(0, -15.0, 0)).normalized()
	mi.position = from + d * l * 0.5
	mi.basis = Basis(Quaternion(Vector3.DOWN, d))
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_grain", true)
	add_child(mi)
	rays.append(m)

## Without the story there are no scenes: the lights come all the same.
func take(gm) -> void:
	var have := func():
		GameState.set_flag("powers.back")
		GameState.set_flag("ability.sever")
		Quests.evaluate()
		r.refresh_from_state()
		gm.save_now("")
		gm.show_toast("SEVER   Q + V.   What everything is tied with can be seen while Q is held.", Color("#ff9a8a"), 7.0)
	if gm.story != null: gm.story.scene("seven_lights", have)
	else: have.call()

func refresh() -> void:
	var back: bool = GameState.has_flag("powers.back")
	for i in 7:
		lamps[i].visible = not back
	a.gone(_seal, back)
	crown.visible = GameState.has_flag("boss.hollow_king.defeated")

func tick(_d: float) -> void:
	var t := Time.get_ticks_msec() * 0.001
	for i in 7:
		lamps[i].rotation.z = 0.03 * sin(t * 0.7 + i)
		_glows[i].light_energy = (3.0 if i < 6 else 1.2) * (0.92 + 0.08 * sin(t * 1.3 + i * 2.0))
