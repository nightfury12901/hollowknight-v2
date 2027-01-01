extends Node3D
## The Crystal Sanctum (sheet panel 5): a cathedral grown into the inside of a mountain. Three crystals on three ledges keep the core awake;
## each ledge is reached by a different kind of remembering: steps that stay a while, a bridge that stays while it is watched, a wall that is
## gone as soon as nobody is looking at it.

const Memory := preload("res://scripts/world/far/memory.gd")
var r
var k
var g
var a
const C := Vector3(-122, 4.0, 304)
const VOICE := [Vector3(-25, 11.0, 5), Vector3(25, 11.0, 6), Vector3(17.5, 4.4, -19.5)]
var hoops: Array[Node3D] = []
var core: MeshInstance3D
var core_l: OmniLight3D
var shaft: MeshInstance3D
var gems: Array = []
var steps
var span
var wall
var mirror: Node3D
var _spin := 0.0

func woke(i: int) -> bool: return GameState.has_flag("sanctum.voice_%d" % i)
func lit() -> bool: return GameState.has_flag("sanctum.lit")

func build() -> void:
	var c: Vector3 = r.at(C.x, C.y, C.z)
	a.disc(self, c + Vector3(0, 0.18, 0), 32.0, 0.5, a.m("floor_dark"))
	_roof(c)
	# the nave the mountain grew round: piers going up out of sight, arches between them
	for i in 14:
		var t := TAU * (i + 0.5) / 14
		var d := Vector3(cos(t), 0, sin(t))
		if absf(angle_difference(t, -PI * 0.5)) > 0.35:
			a.piece(self, ["tower_a", "tower_h", "tower_e"][i % 3], c + d * 33.0 - Vector3(0, 2, 0), -rad_to_deg(t), {"s": Vector3([0.95, 1.1, 1.5][i % 3], 1.15, [0.95, 1.1, 1.5][i % 3]), "vis": 400.0, "swap": {"ae_pane_lit": "fb_glass"}})
			a.piece(self, "ruin_arch", c + Basis(Vector3.UP, -PI / 14) * d * 31.0, 90.0 - rad_to_deg(t) + 180.0 / 14, {"s": Vector3(0.78, 1.3, 1.0), "vis": 300.0})
	# the dais, seven steps, and what stands on it
	for i in 7:
		a.disc(self, c + Vector3(0, 0.18 + 0.32 * (i + 1), 8.0), 11.4 - i * 1.0, 0.34, a.m("in" if i % 2 else "floor_dark"), 0.0, 40)
	var top := c + Vector3(0, 2.4, 8.0)
	a.piece(self, "crystal_1", top, 20.0, {"s": 1.3, "swap": {"ae_pane_ice": "fb_violet"}, "vis": 400.0})
	a.piece(self, "crystal_2", top + Vector3(0, -0.4, 0), 100.0, {"s": Vector3(0.8, 0.72, 0.8), "swap": {"ae_pane_ice": "fb_violet"}, "vis": 400.0})
	for s in [-1.0, 1.0]:
		a.piece(self, "hooded", c + Vector3(s * 8.6, 0.8, 1.4), 180.0 if false else -s * 20.0, {"s": 0.62})
	for i in 3:
		var h: Node3D = a.holder(self, "Hoop%d" % i, c + Vector3(0, 19.0, 8.0))
		a.piece(h, "hoop", Vector3.ZERO, 0.0, {"s": [1.25, 1.05, 0.86][i], "solid": false, "vis": 500.0})
		h.rotation = [Vector3(0.5, 0.3, 0), Vector3(1.4, 0.9, 0.4), Vector3(-0.7, 0.2, 0.9)][i]
		hoops.append(h)
	core = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 1.5
	sm.height = 3.0
	core.mesh = sm
	core.material_override = a.m("pane_ice")
	core.position = c + Vector3(0, 19.0, 8.0)
	add_child(core)
	core_l = a.light(self, core.position, Color("#58b8ff"), 5.0, 34.0, 200.0)
	shaft = MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 1.5
	cm.bottom_radius = 0.7
	cm.height = 34.0
	cm.cap_top = false
	cm.cap_bottom = false
	shaft.mesh = cm
	shaft.material_override = a._surf("light_column", {"gain": 0.55, "head": 0.4})
	shaft.position = c + Vector3(0, 19.0, 8.0)
	shaft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(shaft)
	# crystal: blue to the left of him as he comes in, violet to the right
	for e in [[-24, -8, 2.0, 2, 0], [-33.5, 1, 2.3, 2, 0], [-20, 16, 1.8, 0, 0], [-14, 24, 2.2, 2, 0], [-27, 12, 1.6, 1, 0], [-16, -20, 1.4, 1, 0], [-10, -25, 1.0, 0, 0], [26, -6, 1.8, 2, 1], [29, 14, 2.4, 2, 1], [20, 20, 1.9, 0, 1], [13, 26, 2.2, 2, 0], [27, -14, 1.4, 1, 1], [10, -26, 1.0, 1, 1], [5, 28, 2.6, 2, 0], [-6, 29, 2.2, 2, 0], [22, 12, 1.2, 3, 1], [-22, -14, 1.4, 3, 0]]:
		a.piece(self, "crystal_%d" % e[3], c + Vector3(-e[0], 0.0, e[1]), e[0] * 13.0, {"s": e[2], "swap": {"ae_pane_ice": "fb_violet"} if e[4] else {}, "vis": 300.0, "solid": absf(e[0]) > 11})
	for e in [[24, 5, -4, "#3f9cff", 3.4], [-24, 5, 2, "#8a4dff", 3.2], [18, 6, 20, "#3f9cff", 2.6], [-17, 5, 20, "#8a4dff", 2.6], [0, 6, 27, "#58b8ff", 3.0], [0, 6, -22, "#6fa8d8", 1.8]]:
		a.light(self, c + Vector3(e[0], e[1], e[2]), Color(e[3]), e[4], 20.0, 130.0)
	# --- one: steps that stay for a while
	_ledge(c, VOICE[0], 0)
	steps = Memory.put(self, r, "steps", c + Vector3(-13.5, 1.0, -3.0), {"mode": "hold", "secs": 15.0, "reach": 7.5, "need": func(): return true})
	for i in 14:
		var u := (i + 0.5) / 14.0
		a.slab(steps.then, c + Vector3(-14.0 - 8.7 * u, 0.42 + 6.6 * u, -5.0 + 8.1 * u), Vector3(2.7, 0.34, 0.95), "ae_ashlar", 47.0, false)
	a.ramp(steps.then, c + Vector3(-13.6, 0.2, -5.4), c + Vector3(-22.9, 7.04, 3.2), 2.6)
	steps.ready_()
	# --- two: a bridge that is there for as long as he watches it
	a.flight(self, c + Vector3(9.0, 0.2, -23.5), c + Vector3(17.4, 5.8, -16.6), 2.8, true) if false else null
	_ledge(c, VOICE[1], 1)
	_ledge(c, Vector3(27.0, 11.0, -11.5), -1)
	a.piece(self, "crystal_3", c + Vector3(28.6, 11.0, -13), 0.0, {"s": 0.8, "solid": false})
	a.spiral(self, c + Vector3(23.6, 0.2, -11.0), 2.3, c.y + 11.0, 1.75, 200.0)
	a.slab(self, c + Vector3(25.4, 11.0, -11.6), Vector3(2.4, 0.5, 3.6), "ae_pave")
	span = Memory.put(self, r, "span", c + Vector3(26.0, 11.6, -3.0), {"mode": "look", "reach": 9.0})
	a.slab(span.then, c + Vector3(26.0, 11.0, -3.0), Vector3(2.6, 0.5, 13.0), "ae_pave")
	for s in [-1.0, 1.0]:
		a.slab(span.then, c + Vector3(26.0 + s * 1.25, 11.6, -3.0), Vector3(0.2, 0.6, 13.0), "ae_metal_plain", 0.0, false)
	span.ready_()
	# --- three: a wall, and nobody looking at it
	var q := c + Vector3(17.5, 0.2, -19.5)
	var nw: Node3D = a.holder(self, "Wall")
	a.block(nw, q + Vector3(-3.0, 0, 3.0), Vector3(7.4, 4.6, 0.9), "ae_ashlar", 45.0)
	a.slab(nw, q + Vector3(-3.0, 3.6, 3.0) + Vector3(-0.36, 0, 0.36), Vector3(1.8, 1.9, 0.1), "ae_pane_ice", 45.0, false)
	for s in [-1.0, 1.0]:
		a.block(self, q + Vector3(s * 2.4 - 0.2, 0, s * 2.4 + 0.2) * 1.0 + Vector3(-s * 0.0, 0, 0), Vector3(1.2, 5.4, 5.6), "ae_ashlar_dark", 45.0) if s > 0 else a.block(self, q + Vector3(-2.6, 0, -2.2), Vector3(1.2, 5.4, 5.6), "ae_ashlar_dark", 45.0)
	wall = Memory.put(self, r, "wall", q + Vector3(-3.0, 1.0, 3.0), {"mode": "away", "reach": 10.0, "now": nw, "need": func(): return GameState.has_flag("ability.echo")})
	wall.ready_()
	r.record(self, c + Vector3(9.5, 0.2, -13.0), "f_wall", "stone", 220.0)
	for i in 3:
		_gem(c, i)
	r.record(self, c + Vector3(-6.5, 0.2, -20.5), "f_sanctum", "stone", 160.0)
	r.record(self, c + Vector3(-9.0, 0.2, -9.0), "f_steps", "stone", 250.0)
	a.cache(self, c + Vector3(27.4, 11.0, 10.0), 200.0, "f_sanctum", {"mat.rime_glass": 2, "mat.memory_shard": 1}, 110, "the choirmaster's chest")
	mirror = a.holder(self, "Mirror", c + Vector3(0, 0.2, 24.5), 0.0)
	a.piece(mirror, "ruin_arch", Vector3(0.6, -0.2, 0), 0.0, {"s": Vector3(0.55, 0.62, 0.8), "solid": false})
	a.slab(mirror, Vector3(0, 5.2, 0.1), Vector3(3.6, 5.2, 0.12), "ae_pane_ice", 0.0, false)
	refresh()

func _ledge(c: Vector3, p: Vector3, i: int) -> void:
	a.disc(self, Vector3(c.x + p.x, c.y - C.y + p.y, c.z + p.z), 3.6, 0.9, a.m("ashlar"), 0.0, 18)
	for q in 3:
		a.block(self, Vector3(c.x + p.x * 1.1, c.y, c.z + p.z * 1.1) + Vector3(cos(q * 2.1), 0, sin(q * 2.1)) * 1.6, Vector3(1.3, p.y - C.y - 0.8, 1.3), "ae_ashlar_dark", q * 31.0)
	if i >= 0:
		a.light(self, Vector3(c.x + p.x, c.y - C.y + p.y + 2.2, c.z + p.z), Color("#8fd0ff"), 1.3, 7.0, 70.0)

func _gem(c: Vector3, i: int) -> void:
	var p := Vector3(c.x + VOICE[i].x, c.y - C.y + VOICE[i].y, c.z + VOICE[i].z)
	a.block(self, p, Vector3(1.0, 1.1, 1.0), "ae_metal_plain", 20.0)
	var h: Node3D = a.holder(self, "Voice%d" % i, p + Vector3(0, 1.5, 0))
	a.piece(h, "crystal_0", Vector3(0, -0.4, 0), 0.0, {"s": 0.30, "solid": false})
	gems.append(h)
	r.interact(self, p + Vector3(-VOICE[i].x, 0, -VOICE[i].z).normalized() * 1.2, "Touch", "the crystal", func(_gm): _wake(i), {"id": "sanctum:voice%d" % i, "radius": 2.6, "color": Color("#8fd0ff"), "condition": func(): return not woke(i)})

func _wake(i: int) -> void:
	GameState.set_flag("sanctum.voice_%d" % i)
	if g.combat != null:
		g.combat.sfx("parry", gems[i].global_position, 0.0, [0.8, 1.0, 1.2][i])
		g.combat.fx.flash(gems[i].global_position, Color("#8fd0ff"), 6.0, 14.0)
	g.play_chime(0.6)
	var n := 0
	for j in 3:
		n += int(woke(j))
	g.show_toast(["", "Somebody laughing, a long way off. Then it is quiet again.", "Two voices now, and one of them is singing.", "Three. The rings begin to move."][n], Color("#a8d8ff"), 5.0)
	if n == 3 and not lit():
		GameState.set_flag("sanctum.lit")
		g.play_rumble()
		if g.story != null:
			g.story.after(3.4, _through)
	Quests.evaluate()
	refresh()

func _roof(c: Vector3) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := FastNoiseLite.new()
	n.frequency = 0.05
	n.fractal_octaves = 4
	var A := 56
	var B := 16
	var pt := func(i: int, j: int) -> Vector3:
		var e := lerpf(0.0, 1.38, float(j) / B)
		var d := Vector3(cos(TAU * i / A) * cos(e), sin(e), sin(TAU * i / A) * cos(e))
		var q := d * Vector3(47, 46, 47)
		return q * (1.0 - 0.22 * absf(n.get_noise_3dv(q * 1.4)) - 0.10 * absf(n.get_noise_3dv(q * 5.0))) + Vector3(0, 12, 0)
	for i in A:
		for j in B:
			for v in [pt.call(i, j), pt.call((i + 1) % A, j + 1), pt.call((i + 1) % A, j), pt.call(i, j), pt.call(i, j + 1), pt.call((i + 1) % A, j + 1)]:
				st.set_smooth_group(0)
				st.add_vertex(v)
	st.index()
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = a.m("crag").duplicate()
	(mi.material_override as ShaderMaterial).set_shader_parameter("winter", 0.0)
	(mi.material_override as ShaderMaterial).set_shader_parameter("cave", 1.0)
	mi.position = c
	mi.set_meta("no_grain", true)
	add_child(mi)

func refresh() -> void:
	for i in gems.size():
		(gems[i] as Node3D).scale = Vector3.ONE * (1.25 if woke(i) else 0.8)
	core.visible = lit()
	shaft.visible = lit()
	core_l.light_energy = 6.0 if lit() else 0.8
	mirror.visible = lit()

func tick(delta: float) -> void:
	if g.player.global_position.distance_to(r.at(C.x, C.y, C.z)) > 80.0:
		return
	var n := 0
	for j in 3:
		n += int(woke(j))
	_spin = move_toward(_spin, [0.02, 0.10, 0.22, 0.42][n], delta * 0.1)
	for i in 3:
		hoops[i].rotate(Vector3([1, 0.2, 0.5][i], [0.3, 1, 0.2][i], [0.1, 0.4, 1][i]).normalized(), delta * _spin * [1.0, -0.8, 1.3][i])
	for i in gems.size():
		gems[i].rotate_y(delta * (0.9 if woke(i) else 0.15))


## The glass at the end of the nave shows a road he knows, and somebody lying in the snow (story/chapter6.gd).
func _through() -> void:
	var second := func(): if not g.story.scene("night_two", func(): g.save_now("")): g.save_now("")
	for ch in g.story.chapters:
		if ch.has_method("begin_wrong"):
			ch.begin_wrong(second)
			return
	second.call()
