extends Node3D
## Reusable combat effects, pooled (no per-hit node creation once warm):
##  burst(material, pos, dir, strength)  sparks / stone chips / bark splinters / blood / wisps / void shards
##  flash(pos, color, energy)            one short light pulse (pooled, at most a few live)
##  ring(pos, radius, color, dur)        ground shock ring
##  danger_disc(pos, radius, dur, red)   ground telegraph that fills toward detonation
## Sword trails are drawn by SwordTrail below (one ImmediateMesh ribbon).

const POOL_PER_KIND := 6

const KINDS := {
	# color_a (core), color_b (tail), amount, speed min/max, gravity, size min/max, life, spread, unshaded glow
	"metal": [Color("#fff2c0"), Color("#ff8a30"), 26, 4.0, 11.0, -14.0, 0.025, 0.05, 0.35, 70.0, true],
	"stone": [Color("#b8b2a6"), Color("#6c675e"), 18, 2.5, 7.0, -16.0, 0.05, 0.13, 0.7, 60.0, false],
	"wood": [Color("#7a5a3a"), Color("#3e5a2c"), 20, 2.0, 6.0, -13.0, 0.04, 0.11, 0.65, 65.0, false],
	"flesh": [Color("#5a0d0d"), Color("#2a0606"), 14, 1.6, 5.0, -15.0, 0.03, 0.07, 0.5, 50.0, false],
	"spirit": [Color("#d8f4ff"), Color("#6aa8c8"), 22, 0.8, 3.2, 2.5, 0.05, 0.12, 0.8, 120.0, true],
	"void": [Color("#e0b0ff"), Color("#3a0a5a"), 26, 3.0, 9.0, -4.0, 0.04, 0.10, 0.55, 90.0, true],
	"frost": [Color("#e8fbff"), Color("#7ac8f0"), 20, 2.0, 6.0, -6.0, 0.03, 0.08, 0.6, 80.0, true],
	"amber": [Color("#ffd27a"), Color("#c8601a"), 20, 2.0, 6.5, -9.0, 0.03, 0.08, 0.6, 70.0, true],
	"dust": [Color("#9a9286"), Color("#5a5650"), 12, 0.6, 2.2, 0.4, 0.25, 0.5, 0.9, 85.0, false],
}

var _pools: Dictionary = {}
var _next: Dictionary = {}
var _lights: Array[OmniLight3D] = []
var _light_t: Array[float] = []
var _light_e: Array[float] = []
var _rings: Array[Dictionary] = []
var _discs: Array[Dictionary] = []
var _ring_mesh: ArrayMesh
var quality := 1.0   # scales particle counts (low settings)

func _ready() -> void:
	name = "CombatFX"
	_ring_mesh = _make_ring_mesh(32)
	for i in range(3):
		var l := OmniLight3D.new()
		l.light_energy = 0.0
		l.omni_range = 4.5
		l.shadow_enabled = false
		l.visible = false
		add_child(l)
		_lights.append(l)
		_light_t.append(0.0)
		_light_e.append(0.0)

func _mat_for(kind: String) -> StandardMaterial3D:
	var k: Array = KINDS[kind]
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color.WHITE
	if bool(k[10]):
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	else:
		m.roughness = 0.9
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES if kind in ["spirit", "dust"] else BaseMaterial3D.BILLBOARD_DISABLED
	if kind in ["spirit", "dust"]:
		# Soft round puffs (a bare quad reads as a grey square), fading through the colour ramp.
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_texture = _soft_dot()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	return m

static var _dot: GradientTexture2D

static func _soft_dot() -> GradientTexture2D:
	if _dot == null:
		var gr := Gradient.new()
		gr.set_color(0, Color(1, 1, 1, 0.85))
		gr.set_color(1, Color(1, 1, 1, 0.0))
		_dot = GradientTexture2D.new()
		_dot.gradient = gr
		_dot.fill = GradientTexture2D.FILL_RADIAL
		_dot.fill_from = Vector2(0.5, 0.5)
		_dot.fill_to = Vector2(1.0, 0.5)
		_dot.width = 64
		_dot.height = 64
	return _dot

func _make_emitter(kind: String) -> CPUParticles3D:
	var k: Array = KINDS[kind]
	var p := CPUParticles3D.new()
	p.emitting = false
	p.one_shot = true
	p.explosiveness = 0.92
	p.amount = maxi(4, int(float(k[2]) * quality))
	p.lifetime = float(k[8])
	p.local_coords = false
	var mesh: Mesh
	if kind in ["spirit", "dust"]:
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		mesh = q
	elif kind in ["metal", "frost", "amber", "void"]:
		var b := BoxMesh.new()
		b.size = Vector3(0.2, 1.0, 0.2)   # streak: stretched along its velocity
		mesh = b
		p.particle_flag_align_y = true
	else:
		var b2 := BoxMesh.new()
		b2.size = Vector3.ONE
		mesh = b2
	(mesh as PrimitiveMesh).material = _mat_for(kind)
	p.mesh = mesh
	p.direction = Vector3.UP
	p.spread = float(k[9])
	p.initial_velocity_min = float(k[3])
	p.initial_velocity_max = float(k[4])
	p.gravity = Vector3(0.0, float(k[5]), 0.0)
	p.scale_amount_min = float(k[6])
	p.scale_amount_max = float(k[7])
	p.angular_velocity_min = -360.0
	p.angular_velocity_max = 360.0
	p.damping_min = 1.0
	p.damping_max = 3.0
	var grad := Gradient.new()
	grad.set_color(0, k[0])
	grad.set_color(1, Color(k[1], 0.0))
	p.color_ramp = grad
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 1.0))
	curve.add_point(Vector2(1.0, 0.2))
	p.scale_amount_curve = curve
	add_child(p)
	return p

func burst(kind: String, pos: Vector3, dir: Vector3, strength: float = 1.0) -> void:
	if not KINDS.has(kind):
		kind = "flesh"
	if not _pools.has(kind):
		var arr: Array = []
		for i in range(POOL_PER_KIND):
			arr.append(_make_emitter(kind))
		_pools[kind] = arr
		_next[kind] = 0
	var pool: Array = _pools[kind]
	var idx: int = _next[kind]
	_next[kind] = (idx + 1) % pool.size()
	var p: CPUParticles3D = pool[idx]
	p.global_position = pos
	var d := dir.normalized() if dir.length_squared() > 0.0001 else Vector3.UP
	p.direction = d
	var k: Array = KINDS[kind]
	p.initial_velocity_min = float(k[3]) * (0.7 + 0.3 * strength)
	p.initial_velocity_max = float(k[4]) * (0.7 + 0.5 * strength)
	p.amount = maxi(4, int(float(k[2]) * clampf(strength, 0.6, 2.0) * quality))
	p.restart()
	p.emitting = true

func flash(pos: Vector3, color: Color, energy: float = 2.5, rng: float = 4.5) -> void:
	var best := 0
	for i in range(_lights.size()):
		if _light_t[i] <= 0.0:
			best = i
			break
		if _light_t[i] < _light_t[best]:
			best = i
	var l := _lights[best]
	l.global_position = pos
	l.light_color = color
	l.omni_range = rng
	l.light_energy = energy
	l.visible = true
	_light_t[best] = 0.14
	_light_e[best] = energy

func _make_ring_mesh(segs: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(segs):
		var a0 := TAU * float(i) / float(segs)
		var a1 := TAU * float(i + 1) / float(segs)
		var i0 := Vector3(cos(a0), 0.0, sin(a0)) * 0.86
		var o0 := Vector3(cos(a0), 0.0, sin(a0))
		var i1 := Vector3(cos(a1), 0.0, sin(a1)) * 0.86
		var o1 := Vector3(cos(a1), 0.0, sin(a1))
		for v in [i0, o0, o1, i0, o1, i1]:
			st.set_uv(Vector2(0.0, 0.0))
			st.add_vertex(v)
	return st.commit()

func _glow_mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = c
	return m

func ring(pos: Vector3, radius: float, color: Color, dur: float = 0.35) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = _ring_mesh
	mi.material_override = _glow_mat(color)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.global_position = pos + Vector3.UP * 0.06
	_rings.append({"node": mi, "t": 0.0, "dur": dur, "r": radius, "c": color})

## A ground disc that fills toward its edge as detonation nears. Returns the node; free_disc() or
## it frees itself after `dur`.
func danger_disc(pos: Vector3, radius: float, dur: float, red: bool = true) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.global_position = pos + Vector3.UP * 0.05
	var col := Color("#ff4a30") if red else Color("#f0c040")
	var edge := MeshInstance3D.new()
	edge.mesh = _ring_mesh
	edge.material_override = _glow_mat(Color(col, 0.85))
	edge.scale = Vector3.ONE * radius
	edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(edge)
	var fill := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.0
	disc.bottom_radius = 1.0
	disc.height = 0.01
	disc.radial_segments = 28
	fill.mesh = disc
	fill.material_override = _glow_mat(Color(col, 0.28))
	fill.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(fill)
	_discs.append({"node": root, "fill": fill, "t": 0.0, "dur": dur, "r": radius})
	return root

func _process(delta: float) -> void:
	for i in range(_lights.size()):
		if _light_t[i] > 0.0:
			_light_t[i] -= delta
			_lights[i].light_energy = _light_e[i] * clampf(_light_t[i] / 0.14, 0.0, 1.0)
			if _light_t[i] <= 0.0:
				_lights[i].visible = false
	for i in range(_rings.size() - 1, -1, -1):
		var r: Dictionary = _rings[i]
		r["t"] = float(r["t"]) + delta
		var k := float(r["t"]) / float(r["dur"])
		var node: MeshInstance3D = r["node"]
		if k >= 1.0 or not is_instance_valid(node):
			if is_instance_valid(node):
				node.queue_free()
			_rings.remove_at(i)
			continue
		node.scale = Vector3.ONE * lerpf(0.3, float(r["r"]), 1.0 - (1.0 - k) * (1.0 - k))
		var c: Color = r["c"]
		(node.material_override as StandardMaterial3D).albedo_color = Color(c, (1.0 - k) * c.a)
	for i in range(_discs.size() - 1, -1, -1):
		var d: Dictionary = _discs[i]
		d["t"] = float(d["t"]) + delta
		var node2: Node3D = d["node"]
		var k2 := float(d["t"]) / float(d["dur"])
		if k2 >= 1.0 or not is_instance_valid(node2):
			if is_instance_valid(node2):
				node2.queue_free()
			_discs.remove_at(i)
			continue
		var fill: MeshInstance3D = d["fill"]
		fill.scale = Vector3(float(d["r"]) * k2, 1.0, float(d["r"]) * k2)

# ------------------------------------------------------------------------------------------------
class SwordTrail extends MeshInstance3D:
	## Ribbon between the hilt and the tip over the last few frames, fading at the tail.
	var points: Array = []     # [hilt, tip, age]
	var max_age := 0.13
	var active := false
	var color := Color(0.95, 0.93, 0.86, 0.55)
	var _im := ImmediateMesh.new()
	var _mat := StandardMaterial3D.new()

	func _init() -> void:
		mesh = _im
		_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mat.vertex_color_use_as_albedo = true
		material_override = _mat
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		top_level = true

	func push(hilt: Vector3, tip: Vector3) -> void:
		if active:
			points.push_front([hilt, tip, 0.0])

	func tick(delta: float) -> void:
		for p in points:
			p[2] = float(p[2]) + delta
		while not points.is_empty() and float(points[points.size() - 1][2]) > max_age:
			points.pop_back()
		_im.clear_surfaces()
		if points.size() < 2:
			return
		_im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(points.size() - 1):
			var a: Array = points[i]
			var b: Array = points[i + 1]
			var ka := 1.0 - float(a[2]) / max_age
			var kb := 1.0 - float(b[2]) / max_age
			var ca := Color(color, color.a * ka * ka)
			var cb := Color(color, color.a * kb * kb)
			# Inner 35% of the blade stays clear, so the ribbon reads as the edge's path.
			var a_in: Vector3 = (a[0] as Vector3).lerp(a[1], 0.35)
			var b_in: Vector3 = (b[0] as Vector3).lerp(b[1], 0.35)
			var a_out: Vector3 = a[1]
			var b_out: Vector3 = b[1]
			for v in [[a_in, Color(ca, 0.0)], [a_out, ca], [b_out, cb], [a_in, Color(ca, 0.0)], [b_out, cb], [b_in, Color(cb, 0.0)]]:
				_im.surface_set_color(v[1])
				_im.surface_add_vertex(v[0])
		_im.surface_end()
