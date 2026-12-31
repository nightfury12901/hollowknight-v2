extends Node3D
## Real-3D effect director for The Hollow Crown.
##
## Everything here is geometry, particles and lights that live INSIDE the low-res 3D viewport, next to Kael
## and the world, so the full-screen ASCII pass converts it to glyphs + bloom exactly like the references.
## Nothing is a screen-space sprite. Effects are depth-tested (walls and props hide them), lie flat on the
## ground where they should, light the scene with OmniLights and leave scorch marks behind.
##
## Palette rule:  Kael = cyan / white   |   corruption (Shadow Arts) = violet   |   red = DANGER telegraphs only.

const GROUND_Y := 0.06            # ground effects float this far above the floor
const MIN_FEATURE := 0.1          # ~2 ASCII cells at gameplay distance; nothing thinner than this

const KAEL_CYAN := Color("#3fdcff")
const KAEL_WHITE := Color("#eefcff")
const CORRUPT := Color("#9a5cff")
const CORRUPT_HOT := Color("#e2d0ff")
const DANGER := Color("#ff3526")
const DANGER_HOT := Color("#ffc4b4")

const KIND_PAL := {
	"slash": "kael", "combo": "kael", "whirl": "kael", "blink": "kael", "boomerang": "kael", "wave": "kael",
	"storm": "kael", "levelup": "kael", "soul": "kael", "hitflash": "kael",
	"arcane": "corrupt", "gravity": "corrupt", "void": "corrupt", "slam": "danger",
}

var camera: Camera3D
var painter = null               # combat/ranged_art.gd draws the thrown powers in its place
var space_provider: Callable
var exclude_provider: Callable
var _shaders: Dictionary = {}
var _timed: Array[Dictionary] = []
var _marks: Array[Dictionary] = []
var _mesh_cache: Dictionary = {}

# ------------------------------------------------------------------ palette / materials

func _pal(name: String) -> Dictionary:
	match name:
		"corrupt":
			return {"a": CORRUPT, "b": CORRUPT_HOT, "dark": Color("#05020f")}
		"danger":
			return {"a": DANGER, "b": DANGER_HOT, "dark": Color("#120201")}
	return {"a": KAEL_CYAN, "b": KAEL_WHITE, "dark": Color("#010812")}

func _sh(path: String) -> Shader:
	if not _shaders.has(path):
		_shaders[path] = load(path)
	return _shaders[path] as Shader

func _mat(path: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _sh(path)
	for k in params.keys():
		m.set_shader_parameter(str(k), params[k])
	return m

func _glow(pal: Dictionary, energy: float = 1.4, extra: Dictionary = {}) -> ShaderMaterial:
	var d: Dictionary = {"tint": pal["a"], "core_tint": pal["b"], "energy": energy}
	d.merge(extra, true)
	return _mat("res://assets/shaders/fx_glow.gdshader", d)

func _ground_mat(pal: Dictionary, energy: float = 1.3, extra: Dictionary = {}) -> ShaderMaterial:
	var d: Dictionary = {"tint": pal["a"], "core_tint": pal["b"], "energy": energy}
	d.merge(extra, true)
	return _mat("res://assets/shaders/fx_ground.gdshader", d)

func _mi(parent: Node, mesh: Mesh, mat: Material, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	n.material_override = mat
	n.position = pos
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n

func _ground_plane(parent: Node, size: Vector2, mat: Material, y: float = GROUND_Y) -> MeshInstance3D:
	var pm := PlaneMesh.new()
	pm.size = size
	return _mi(parent, pm, mat, Vector3(0.0, y, 0.0))

# ------------------------------------------------------------------ procedural meshes

## Flat arc sheet in the XZ plane. Angle 0 = forward (-Z), positive angles go to +X.
## UV.x runs along the arc, UV.y across the band (inner edge 0 -> outer edge 1).
func _arc_sheet(r_in: float, r_out: float, a0: float, a1: float, segs: int = 24) -> ArrayMesh:
	var key := "arc_%.2f_%.2f_%.2f_%.2f_%d" % [r_in, r_out, a0, a1, segs]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segs:
		var u0 := float(i) / float(segs)
		var u1 := float(i + 1) / float(segs)
		var an0 := lerpf(a0, a1, u0)
		var an1 := lerpf(a0, a1, u1)
		var p00 := Vector3(sin(an0) * r_in, 0.0, -cos(an0) * r_in)
		var p01 := Vector3(sin(an0) * r_out, 0.0, -cos(an0) * r_out)
		var p10 := Vector3(sin(an1) * r_in, 0.0, -cos(an1) * r_in)
		var p11 := Vector3(sin(an1) * r_out, 0.0, -cos(an1) * r_out)
		_quad(st, p00, p01, p11, p10, Vector2(u0, 0.0), Vector2(u0, 1.0), Vector2(u1, 1.0), Vector2(u1, 0.0))
	var m := st.commit()
	_mesh_cache[key] = m
	return m

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, ud: Vector2) -> void:
	for tri in [[a, ua], [b, ub], [c, uc], [a, ua], [c, uc], [d, ud]]:
		st.set_uv(tri[1] as Vector2)
		st.add_vertex(tri[0] as Vector3)

## Vertical curved band (a wall of energy). Apex points forward (-Z). UV.x across the arc, UV.y 0 bottom -> 1 top.
func _wall_arc(radius: float, half_angle: float, height: float, segs: int = 20) -> ArrayMesh:
	var key := "wall_%.2f_%.2f_%.2f_%d" % [radius, half_angle, height, segs]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segs:
		var u0 := float(i) / float(segs)
		var u1 := float(i + 1) / float(segs)
		var an0 := lerpf(-half_angle, half_angle, u0)
		var an1 := lerpf(-half_angle, half_angle, u1)
		var b0 := Vector3(sin(an0) * radius, 0.0, -cos(an0) * radius)
		var b1 := Vector3(sin(an1) * radius, 0.0, -cos(an1) * radius)
		_quad(st, b0, b0 + Vector3.UP * height, b1 + Vector3.UP * height, b1, Vector2(u0, 0.0), Vector2(u0, 1.0), Vector2(u1, 1.0), Vector2(u1, 0.0))
	var m := st.commit()
	_mesh_cache[key] = m
	return m

## Open unit cylinder / prism (radius 1, height 1, y 0..1). UV.x around, UV.y bottom 0 -> top 1.
func _open_cylinder(segs: int = 24) -> ArrayMesh:
	var key := "cyl_%d" % segs
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in segs:
		var u0 := float(i) / float(segs)
		var u1 := float(i + 1) / float(segs)
		var a0 := u0 * TAU
		var a1 := u1 * TAU
		var b0 := Vector3(sin(a0), 0.0, cos(a0))
		var b1 := Vector3(sin(a1), 0.0, cos(a1))
		_quad(st, b0, b0 + Vector3.UP, b1 + Vector3.UP, b1, Vector2(u0, 0.0), Vector2(u0, 1.0), Vector2(u1, 1.0), Vector2(u1, 0.0))
	var m := st.commit()
	_mesh_cache[key] = m
	return m

## Two crossed thin quads along Y: always visible from any angle, used for velocity-aligned sparks and glints.
func _cross_streak(width: float = 0.07, length: float = 1.0) -> ArrayMesh:
	var key := "cross_%.2f_%.2f" % [width, length]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := length * 0.5
	var w := width * 0.5
	_quad(st, Vector3(-w, -h, 0), Vector3(-w, h, 0), Vector3(w, h, 0), Vector3(w, -h, 0), Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1))
	_quad(st, Vector3(0, -h, -w), Vector3(0, h, -w), Vector3(0, h, w), Vector3(0, -h, w), Vector2(0, 1), Vector2(0, 0), Vector2(1, 0), Vector2(1, 1))
	var m := st.commit()
	_mesh_cache[key] = m
	return m

## Blade: long 4-sided prism, tip pointing along -Y. UV.y 0 at the tip .. 1 at the hilt.
func _blade_mesh(length: float = 1.5, width: float = 0.16) -> ArrayMesh:
	var key := "blade_%.2f_%.2f" % [length, width]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := length * 0.5
	var w := width * 0.5
	var tip := Vector3(0, -h, 0)
	var corners := [Vector3(-w, h, -w * 0.4), Vector3(w, h, -w * 0.4), Vector3(w, h, w * 0.4), Vector3(-w, h, w * 0.4)]
	for i in 4:
		var c0: Vector3 = corners[i]
		var c1: Vector3 = corners[(i + 1) % 4]
		for v in [[tip, Vector2(0.5, 0.0)], [c0, Vector2(0.0, 1.0)], [c1, Vector2(1.0, 1.0)]]:
			st.set_uv(v[1] as Vector2)
			st.add_vertex(v[0] as Vector3)
	var m := st.commit()
	_mesh_cache[key] = m
	return m

## Full sword silhouette (blade + crossguard + grip) pointing along -Y.
func _sword_mesh(length: float = 1.7, width: float = 0.24) -> ArrayMesh:
	var key := "sword_%.2f_%.2f" % [length, width]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var h := length * 0.5
	var w := width * 0.5
	var tip := Vector3(0.0, -h, 0.0)
	var sh_y := h * 0.42
	var thick := w * 0.45
	# Four-sided blade converging to tip, UV.y = 0.5 along edges -> bright core/outline
	var sh := [Vector3(-w, sh_y, 0.0), Vector3(0.0, sh_y, thick), Vector3(w, sh_y, 0.0), Vector3(0.0, sh_y, -thick)]
	for i in 4:
		var c0: Vector3 = sh[i]
		var c1: Vector3 = sh[(i + 1) % 4]
		for v in [[tip, Vector2(0.0, 0.5)], [c0, Vector2(0.7, 0.2)], [c1, Vector2(0.7, 0.8)]]:
			st.set_uv(v[1] as Vector2)
			st.add_vertex(v[0] as Vector3)
	# Crossguard bar (visible from top & side)
	var gw := width * 1.15
	var gy0 := sh_y
	var gy1 := sh_y + width * 0.36
	var gz := thick * 0.8
	_quad(st, Vector3(-gw, gy0, -gz), Vector3(-gw, gy1, -gz), Vector3(gw, gy1, -gz), Vector3(gw, gy0, -gz), Vector2(0.75, 0.0), Vector2(0.75, 1.0), Vector2(0.85, 1.0), Vector2(0.85, 0.0))
	_quad(st, Vector3(-gw, gy0, gz), Vector3(gw, gy0, gz), Vector3(gw, gy1, gz), Vector3(-gw, gy1, gz), Vector2(0.75, 0.0), Vector2(0.85, 0.0), Vector2(0.85, 1.0), Vector2(0.75, 1.0))
	_quad(st, Vector3(-gw, gy1, -gz), Vector3(-gw, gy1, gz), Vector3(gw, gy1, gz), Vector3(gw, gy1, -gz), Vector2(0.75, 0.2), Vector2(0.75, 0.8), Vector2(0.85, 0.8), Vector2(0.85, 0.2))
	# Grip + pommel
	var hw := w * 0.45
	_quad(st, Vector3(-hw, gy1, 0.0), Vector3(-hw * 1.3, h, 0.0), Vector3(hw * 1.3, h, 0.0), Vector3(hw, gy1, 0.0), Vector2(0.85, 0.2), Vector2(1.0, 0.2), Vector2(1.0, 0.8), Vector2(0.85, 0.8))
	_quad(st, Vector3(0.0, gy1, -hw), Vector3(0.0, h, -hw * 1.3), Vector3(0.0, h, hw * 1.3), Vector3(0.0, gy1, hw), Vector2(0.85, 0.2), Vector2(1.0, 0.2), Vector2(1.0, 0.8), Vector2(0.85, 0.8))
	var m := st.commit()
	_mesh_cache[key] = m
	return m

## Stylized Kael silhouette (conical hat + flowing robe cone) for Blink Strike echoes.
func _kael_echo_mesh() -> ArrayMesh:
	var key := "kael_echo"
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var segs := 10
	# Cloak cone (y 0.05..1.35)
	for i in segs:
		var u0 := float(i) / float(segs)
		var u1 := float(i + 1) / float(segs)
		var a0 := u0 * TAU
		var a1 := u1 * TAU
		var b0 := Vector3(sin(a0) * 0.46, 0.05, cos(a0) * 0.46)
		var b1 := Vector3(sin(a1) * 0.46, 0.05, cos(a1) * 0.46)
		var t0 := Vector3(sin(a0) * 0.16, 1.38, cos(a0) * 0.16)
		var t1 := Vector3(sin(a1) * 0.16, 1.38, cos(a1) * 0.16)
		_quad(st, b0, t0, t1, b1, Vector2(u0, 0.0), Vector2(u0, 0.7), Vector2(u1, 0.7), Vector2(u1, 0.0))
	# Wide conical hat (y 1.44..1.86)
	var apex := Vector3(0.0, 1.88, 0.0)
	for i in segs:
		var u0 := float(i) / float(segs)
		var u1 := float(i + 1) / float(segs)
		var a0 := u0 * TAU
		var a1 := u1 * TAU
		var h0 := Vector3(sin(a0) * 0.68, 1.44, cos(a0) * 0.68)
		var h1 := Vector3(sin(a1) * 0.68, 1.44, cos(a1) * 0.68)
		for v in [[apex, Vector2(0.5, 1.0)], [h0, Vector2(u0, 0.4)], [h1, Vector2(u1, 0.4)]]:
			st.set_uv(v[1] as Vector2)
			st.add_vertex(v[0] as Vector3)
	var m := st.commit()
	_mesh_cache[key] = m
	return m

## Ring of vertical jagged energy spikes around a circle of radius 1, height 1 (for shock/impact crowns).
func _spike_crown(count: int = 12, spike_w: float = 0.28, tilt_out: float = 0.25) -> ArrayMesh:
	var key := "crown_%d_%.2f_%.2f" % [count, spike_w, tilt_out]
	if _mesh_cache.has(key):
		return _mesh_cache[key] as ArrayMesh
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in count:
		var ang := float(i) * TAU / float(count)
		var rad := Vector3(sin(ang), 0.0, cos(ang))
		var tanv := Vector3(cos(ang), 0.0, -sin(ang))
		var h_var := 1.0 if i % 2 == 0 else 0.68
		var hw := spike_w * (0.5 if i % 2 == 0 else 0.38)
		var p0 := rad - tanv * hw
		var p1 := rad + tanv * hw
		var tip := rad * (1.0 + tilt_out) + Vector3.UP * h_var
		for v in [[p0, Vector2(0.0, 0.0)], [tip, Vector2(0.5, 1.0)], [p1, Vector2(1.0, 0.0)]]:
			st.set_uv(v[1] as Vector2)
			st.add_vertex(v[0] as Vector3)
	var m := st.commit()
	_mesh_cache[key] = m
	return m

func _glint_quad(parent: Node, tint: Color, size: float, shape: int = 4, energy: float = 2.2) -> MeshInstance3D:
	var qm := QuadMesh.new()
	qm.size = Vector2(size, size)
	return _mi(parent, qm, _mat("res://assets/shaders/fx_particle.gdshader", {"shape": shape, "billboard": true, "energy": energy, "tint": tint}))

# ------------------------------------------------------------------ ribbons (trails, beams)

## Rebuild a ribbon strip. pts are NEWEST FIRST. mode 0 = camera-facing, 1 = vertical sheet, 2 = lies flat on the ground.
func _ribbon(im: ImmediateMesh, pts: Array, head_w: float, tail_w: float, mode: int = 0) -> void:
	im.clear_surfaces()
	var n := pts.size()
	if n < 2:
		return
	var cam_pos := camera.global_position if is_instance_valid(camera) else Vector3(0.0, 2.0, 8.0)
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in n:
		var p: Vector3 = pts[i]
		var prev: Vector3 = pts[maxi(i - 1, 0)]
		var nxt: Vector3 = pts[mini(i + 1, n - 1)]
		var tangent := (prev - nxt)
		if tangent.length() < 0.0001:
			tangent = Vector3(0.0, 0.0, -1.0)
		tangent = tangent.normalized()
		var side := Vector3.UP
		if mode == 0:
			side = tangent.cross((cam_pos - p).normalized())
		elif mode == 2:
			side = tangent.cross(Vector3.UP)
		if side.length() < 0.0001:
			side = Vector3.RIGHT
		side = side.normalized()
		var f := float(i) / float(n - 1)
		var w := maxf(lerpf(head_w, tail_w, f), MIN_FEATURE * 0.5)
		var a := pow(1.0 - f, 1.25)
		im.surface_set_color(Color(1, 1, 1, a))
		im.surface_set_uv(Vector2(f, 0.0))
		im.surface_add_vertex(p + side * w * 0.5)
		im.surface_set_color(Color(1, 1, 1, a))
		im.surface_set_uv(Vector2(f, 1.0))
		im.surface_add_vertex(p - side * w * 0.5)
	im.surface_end()

func _push_trail(trail: Array, p: Vector3, max_len: int) -> void:
	trail.push_front(p)
	while trail.size() > max_len:
		trail.pop_back()

# ------------------------------------------------------------------ particles

func _gradient(core: Color, tint: Color) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.22, 1.0])
	g.colors = PackedColorArray([Color(core.r, core.g, core.b, 1.0), Color(tint.r, tint.g, tint.b, 0.95), Color(tint.r, tint.g, tint.b, 0.0)])
	return g

## Pixel-square / glint / streak particle emitter. o: amount life pos dir spread vmin vmax grav size_min size_max
## core tint shape billboard emit emit_r radial tang one_shot explosive emitting energy streak
func _parts(parent: Node, o: Dictionary) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	var streak: bool = bool(o.get("streak", false))
	p.amount = int(o.get("amount", 16))
	p.lifetime = float(o.get("life", 0.5))
	p.one_shot = bool(o.get("one_shot", true))
	p.explosiveness = float(o.get("explosive", 0.9 if p.one_shot else 0.0))
	p.local_coords = false
	p.direction = o.get("dir", Vector3.UP) as Vector3
	p.spread = float(o.get("spread", 180.0))
	p.initial_velocity_min = float(o.get("vmin", 1.0))
	p.initial_velocity_max = float(o.get("vmax", 3.0))
	p.gravity = o.get("grav", Vector3(0.0, -4.0, 0.0)) as Vector3
	p.radial_accel_min = float(o.get("radial", 0.0))
	p.radial_accel_max = float(o.get("radial", 0.0))
	p.tangential_accel_min = float(o.get("tang", 0.0))
	p.tangential_accel_max = float(o.get("tang", 0.0))
	p.damping_min = float(o.get("damp", 0.0))
	p.damping_max = float(o.get("damp", 0.0))
	p.scale_amount_min = float(o.get("size_min", 0.1))
	p.scale_amount_max = float(o.get("size_max", 0.16))
	var shrink := Curve.new()
	shrink.add_point(Vector2(0.0, 1.0))
	shrink.add_point(Vector2(1.0, 0.25))
	p.scale_amount_curve = shrink
	p.color_ramp = _gradient(o.get("core", KAEL_WHITE) as Color, o.get("tint", KAEL_CYAN) as Color)
	var emit: String = str(o.get("emit", "point"))
	if emit == "sphere":
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
		p.emission_sphere_radius = float(o.get("emit_r", 0.5))
	elif emit == "ring":
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		p.emission_ring_axis = Vector3.UP
		p.emission_ring_radius = float(o.get("emit_r", 1.0))
		p.emission_ring_inner_radius = float(o.get("emit_r", 1.0)) * 0.9
		p.emission_ring_height = 0.1
	elif emit == "disc":
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
		p.emission_ring_axis = Vector3.UP
		p.emission_ring_radius = float(o.get("emit_r", 1.0))
		p.emission_ring_inner_radius = 0.0
		p.emission_ring_height = 0.1
	var q := QuadMesh.new()
	if streak:
		p.mesh = _cross_streak(0.1, 1.0)
		p.particle_flag_align_y = true
	else:
		q.size = Vector2(1.0, 1.0)
		p.mesh = q
	p.material_override = _mat("res://assets/shaders/fx_particle.gdshader", {
		"energy": float(o.get("energy", 1.6)),
		"shape": 3 if streak else int(o.get("shape", 0)),
		"billboard": not streak,
	})
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(p)
	p.global_position = o.get("pos", (parent as Node3D).global_position) as Vector3
	p.emitting = bool(o.get("emitting", true))
	return p

# ------------------------------------------------------------------ lights

func _light(parent: Node, color: Color, energy: float, rng: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.4
	l.shadow_enabled = false
	parent.add_child(l)
	return l

# ------------------------------------------------------------------ shockwave: ground ring + low vertical band (+ optional radial spokes)

func _shock_make(parent: Node3D, pal: Dictionary, r: float, r0: float, dur: float, band_h: float = 0.55, segs: int = 28, start: float = 0.0, energy: float = 1.6, spokes: float = 0.0) -> Dictionary:
	var half := r * 1.12
	var ring := _ground_plane(parent, Vector2(half * 2.0, half * 2.0), _ground_mat(pal, energy, {"radius": 0.5, "ring_w": 0.12, "ticks": 0.0, "spokes": spokes, "spoke_w": 0.16}))
	ring.visible = false
	var band := _mi(parent, _open_cylinder(segs), _glow(pal, energy * 1.05, {"profile": 1, "core_width": 0.36, "steps": 3.0, "rim_outline": 0.65}))
	band.visible = false
	return {"ring": ring, "band": band, "r": r, "r0": r0, "dur": dur, "half": half, "band_h": band_h, "start": start}

func _shock_update(sw: Dictionary, age: float) -> void:
	var ring: MeshInstance3D = sw["ring"]
	var band: MeshInstance3D = sw["band"]
	var a := age - float(sw["start"])
	var dur: float = sw["dur"]
	if a < 0.0 or a > dur:
		ring.visible = false
		band.visible = false
		return
	var k := a / dur
	var e := 1.0 - pow(1.0 - k, 3.0)
	var rr := lerpf(float(sw["r0"]), float(sw["r"]), e)
	var half: float = sw["half"]
	var fade := 1.0 - smoothstep(0.28, 1.0, k)
	ring.visible = true
	var rm: ShaderMaterial = ring.material_override as ShaderMaterial
	rm.set_shader_parameter("radius", rr / half)
	rm.set_shader_parameter("ring_w", lerpf(0.32, 0.12, e) / half)
	rm.set_shader_parameter("alpha", fade)
	band.visible = true
	var bh := float(sw["band_h"]) * (1.0 - e * 0.62)
	band.scale = Vector3(rr, maxf(bh, 0.16), rr)
	band.position.y = GROUND_Y
	(band.material_override as ShaderMaterial).set_shader_parameter("alpha", fade * 0.9)

# ------------------------------------------------------------------ one-shot helpers

func _fwd(inst: Dictionary) -> Vector3:
	var d: Vector3 = inst.get("dir", Vector3(0.0, 0.0, -1.0))
	d.y = 0.0
	if d.length() < 0.001:
		return Vector3(0.0, 0.0, -1.0)
	return d.normalized()

func _yaw(fwd: Vector3) -> float:
	return atan2(-fwd.x, -fwd.z)

func _p_at(arr: Array, f: float) -> float:
	if arr.is_empty():
		return 0.0
	var fc := clampf(f, 0.0, float(arr.size() - 1))
	var i0 := int(floorf(fc))
	var i1 := mini(i0 + 1, arr.size() - 1)
	return lerpf(float(arr[i0]), float(arr[i1]), fc - float(i0))

func _sat(x: float) -> float:
	return clampf(x, 0.0, 1.0)

func _sp(m: Material, key: String, v: Variant) -> void:
	(m as ShaderMaterial).set_shader_parameter(key, v)

## Ground scorch: darkens the floor and leaves a fading ember rim. Marks are pooled so they never pile up.
func add_scorch(pos: Vector3, radius: float, pal_name: String, dur: float = 4.0, cracks: float = 7.0) -> void:
	var pal := _pal(pal_name)
	var mat := _mat("res://assets/shaders/fx_scorch.gdshader", {"mark_color": pal["dark"], "ember_color": pal["a"], "seed": randf() * 20.0, "cracks": cracks})
	mat.render_priority = -2
	var mesh := _ground_plane(self, Vector2(radius * 2.0, radius * 2.0), mat, 0.04)
	mesh.global_position = Vector3(pos.x, 0.04, pos.z)
	mesh.rotation.y = randf() * TAU
	_marks.append({"node": mesh, "mat": mat, "t": 0.0, "dur": dur})
	while _marks.size() > 10:
		var old: Dictionary = _marks.pop_front()
		(old["node"] as Node).queue_free()

## Small self-cleaning burst of sparks + star glint + flash light (wall hits, arrivals, pops).
func pop(pos: Vector3, normal: Vector3, pal_name: String, count: int = 14, light_e: float = 2.8, size: float = 1.0) -> void:
	var pal := _pal(pal_name)
	var root := Node3D.new()
	add_child(root)
	root.global_position = pos
	_parts(root, {"amount": count, "life": 0.48, "dir": normal, "spread": 60.0, "vmin": 2.2 * size, "vmax": 6.0 * size, "grav": Vector3(0, -7, 0),
		"size_min": 0.1, "size_max": 0.17, "core": pal["b"], "tint": pal["a"], "pos": pos, "energy": 1.9})
	_parts(root, {"amount": maxi(4, count / 3), "life": 0.34, "dir": normal, "spread": 55.0, "vmin": 4.0 * size, "vmax": 8.0 * size, "grav": Vector3(0, -6, 0),
		"size_min": 0.45 * size, "size_max": 0.75 * size, "core": pal["b"], "tint": pal["a"], "pos": pos, "streak": true, "energy": 2.0})
	_parts(root, {"amount": 3, "life": 0.22, "dir": normal, "spread": 35.0, "vmin": 0.5, "vmax": 2.0, "grav": Vector3.ZERO,
		"size_min": 0.65 * size, "size_max": 1.05 * size, "core": pal["b"], "tint": pal["a"], "pos": pos, "shape": 4, "energy": 2.2})
	var l := _light(root, pal["a"] as Color, light_e, 5.5)
	_timed.append({"node": root, "light": l, "t": 0.0, "dur": 0.6, "e": light_e})

## Impact on a wall: flat disc facing out of the wall, star flare, sparks along the normal, light that washes the wall.
func wall_splash(pos: Vector3, normal: Vector3, pal_name: String) -> void:
	var pal := _pal(pal_name)
	var root := Node3D.new()
	add_child(root)
	root.global_position = pos + normal * 0.06
	var n := normal.normalized()
	var up := Vector3.UP if absf(n.y) < 0.95 else Vector3.RIGHT
	root.look_at(root.global_position + n, up)
	root.rotate_object_local(Vector3.RIGHT, -PI * 0.5)   # PlaneMesh faces +Y, so tip it to face the normal
	var disc := _ground_plane(root, Vector2(3.2, 3.2), _ground_mat(pal, 1.7, {"radius": 0.62, "ring_w": 0.12, "fill": 0.5, "ticks": 14.0, "spokes": 8.0}), 0.0)
	_parts(root, {"amount": 22, "life": 0.55, "dir": n, "spread": 65.0, "vmin": 2.5, "vmax": 7.0, "grav": Vector3(0, -6, 0),
		"size_min": 0.1, "size_max": 0.16, "core": pal["b"], "tint": pal["a"], "pos": pos + n * 0.15, "energy": 2.0})
	_parts(root, {"amount": 8, "life": 0.4, "dir": n, "spread": 55.0, "vmin": 4.5, "vmax": 9.0, "grav": Vector3(0, -7, 0),
		"size_min": 0.55, "size_max": 0.9, "core": pal["b"], "tint": pal["a"], "pos": pos + n * 0.15, "streak": true, "energy": 2.1})
	_parts(root, {"amount": 3, "life": 0.24, "dir": n, "spread": 25.0, "vmin": 0.4, "vmax": 1.5, "grav": Vector3.ZERO,
		"size_min": 0.9, "size_max": 1.35, "core": pal["b"], "tint": pal["a"], "pos": pos + n * 0.2, "shape": 4, "energy": 2.3})
	var l := _light(root, pal["a"] as Color, 4.2, 7.0)
	l.position = Vector3(0, 0.7, 0)
	_timed.append({"node": root, "light": l, "t": 0.0, "dur": 0.7, "e": 4.2, "disc": disc})

func ray_clip(from: Vector3, to: Vector3) -> Dictionary:
	var out := {"point": to, "normal": Vector3.ZERO, "hit": false}
	if not space_provider.is_valid():
		return out
	var space = space_provider.call()
	if space == null:
		return out
	var q := PhysicsRayQueryParameters3D.create(from, to)
	if exclude_provider.is_valid():
		q.exclude = exclude_provider.call() as Array[RID]
	var hit: Dictionary = (space as PhysicsDirectSpaceState3D).intersect_ray(q)
	if not hit.is_empty():
		out["point"] = hit["position"]
		out["normal"] = hit["normal"]
		out["hit"] = true
	return out

# ------------------------------------------------------------------ per-frame upkeep of pooled things

func tick(dt: float) -> void:
	for i in range(_marks.size() - 1, -1, -1):
		var m: Dictionary = _marks[i]
		m["t"] = float(m["t"]) + dt
		var k := float(m["t"]) / float(m["dur"])
		if k >= 1.0:
			(m["node"] as Node).queue_free()
			_marks.remove_at(i)
			continue
		var mat: ShaderMaterial = m["mat"]
		mat.set_shader_parameter("alpha", 1.0 - smoothstep(0.55, 1.0, k))
		mat.set_shader_parameter("ember", 1.0 - smoothstep(0.0, 0.35, k))
	for i in range(_timed.size() - 1, -1, -1):
		var e: Dictionary = _timed[i]
		e["t"] = float(e["t"]) + dt
		var k := float(e["t"]) / float(e["dur"])
		var node: Node3D = e["node"]
		if k >= 1.0 or not is_instance_valid(node):
			if is_instance_valid(node):
				node.queue_free()
			_timed.remove_at(i)
			continue
		var l: OmniLight3D = e["light"]
		if is_instance_valid(l):
			l.light_energy = float(e["e"]) * pow(1.0 - k, 2.0)
		if e.has("disc"):
			var d: MeshInstance3D = e["disc"]
			(d.material_override as ShaderMaterial).set_shader_parameter("alpha", 1.0 - k)
			d.scale = Vector3.ONE * (0.6 + 0.6 * (1.0 - pow(1.0 - k, 3.0)))

# ================================================================== rig lifecycle (called by pixel_ascii_game.gd)

func spawn_rig(inst: Dictionary) -> void:
	var kind: String = inst["kind"]
	var pal := _pal(str(inst.get("pal", KIND_PAL.get(kind, "kael"))))
	var root := Node3D.new()
	root.name = "Fx_" + kind
	add_child(root)
	root.global_position = inst["origin"] as Vector3
	var rig: Dictionary = {"root": root, "pal": pal, "n": {}, "light": null, "lp": Vector3.ZERO, "has_lp": false, "boom": false, "extra": [], "flash_boost": 0.0}
	inst["rig"] = rig
	if float(inst.get("le", 0.0)) > 0.0:
		var rng := 7.0
		if kind in ["storm", "gravity", "void", "combo"]:
			rng = 9.0
		rig["light"] = _light(root, pal["a"] as Color, 0.0, rng)
	if painter != null and painter.build(inst, rig):
		return
	match kind:
		"slash": _b_slash(inst, rig)
		"combo": _b_combo(inst, rig)
		"whirl": _b_whirl(inst, rig)
		"blink": _b_blink(inst, rig)
		"arcane": _b_arcane(inst, rig)
		"storm": _b_storm(inst, rig)
		"gravity": _b_gravity(inst, rig)
		"void": _b_void(inst, rig)
		"boomerang": _b_boomerang(inst, rig)
		"wave": _b_wave(inst, rig)
		"hitflash": _b_hit(inst, rig)
		"slam": _b_slam(inst, rig)
		"levelup": _b_levelup(inst, rig)
		"soul": _b_soul(inst, rig)

func update_rig(inst: Dictionary, frame: int, dt: float) -> void:
	if not inst.has("rig"):
		return
	var rig: Dictionary = inst["rig"]
	var root: Node3D = rig["root"]
	if not is_instance_valid(root):
		return
	rig["has_lp"] = false
	match "" if painter != null and painter.update(inst, rig, dt) else str(inst["kind"]):
		"slash": _u_slash(inst, rig, dt)
		"combo": _u_combo(inst, rig, dt)
		"whirl": _u_whirl(inst, rig, dt)
		"blink": _u_blink(inst, rig, dt)
		"arcane": _u_arcane(inst, rig, dt)
		"storm": _u_storm(inst, rig, dt)
		"gravity": _u_gravity(inst, rig, dt)
		"void": _u_void(inst, rig, dt)
		"boomerang": _u_boomerang(inst, rig, dt)
		"wave": _u_wave(inst, rig, dt)
		"hitflash": _u_hit(inst, rig, dt)
		"slam": _u_slam(inst, rig, dt)
		"levelup": _u_levelup(inst, rig, dt)
		"soul": _u_soul(inst, rig, dt)
	var l := rig["light"] as OmniLight3D
	if is_instance_valid(l):
		var env: Array = inst.get("env", [])
		var e := 0.0
		if not env.is_empty():
			e = float(env[clampi(frame, 0, env.size() - 1)]) / 99.0
		var t: float = inst["t"]
		var fb := float(rig.get("flash_boost", 0.0))
		rig["flash_boost"] = maxf(0.0, fb - dt * 24.0)
		l.light_energy = e * float(inst.get("le", 1.0)) * (0.93 + 0.07 * sin(t * 53.0)) + fb
		var base_c: Color = rig["pal"]["a"] as Color
		var hot_c: Color = rig["pal"]["b"] as Color
		l.light_color = base_c.lerp(hot_c, clampf(fb / 3.0, 0.0, 1.0))
		l.global_position = rig["lp"] if bool(rig["has_lp"]) else root.global_position + Vector3(0.0, 1.0, 0.0)

func free_rig(inst: Dictionary) -> void:
	if painter != null:
		painter.freed(inst)
	if inst.has("rig"):
		var rig: Dictionary = inst["rig"]
		var root: Node3D = rig["root"]
		if is_instance_valid(root):
			root.queue_free()
		for x in rig["extra"] as Array:
			if is_instance_valid(x):
				(x as Node).queue_free()
		inst.erase("rig")

func _lp(rig: Dictionary, p: Vector3) -> void:
	rig["lp"] = p
	rig["has_lp"] = true

func _follow(inst: Dictionary, rig: Dictionary) -> void:
	(rig["root"] as Node3D).global_position = inst["origin"] as Vector3

func _ease_in(k: float) -> float:
	return pow(clampf(k, 0.0, 1.0), 2.4)

func _ease_out(k: float) -> float:
	return 1.0 - pow(1.0 - clampf(k, 0.0, 1.0), 3.0)

# ================================================================== SLASH  (LMB)  - a tilted energy arc around Kael, crisp leading rim, echo + tip glint

func _b_slash(inst: Dictionary, rig: Dictionary) -> void:
	var root: Node3D = rig["root"]
	var pal: Dictionary = rig["pal"]
	var n: Dictionary = rig["n"]
	root.rotation.y = _yaw(_fwd(inst))
	var mirror := -1.0 if bool(inst.get("flipy", false)) else 1.0
	var arm := Node3D.new()
	root.add_child(arm)
	arm.position = Vector3(0.0, 0.95, 0.0)
	arm.rotation.z = 0.42
	arm.scale.x = mirror
	n["arm"] = arm
	n["outer"] = _mi(arm, _arc_sheet(1.15, 2.4, -1.45, 1.45, 30), _glow(pal, 1.45, {"head": 0.0, "trail": 0.65, "rim_outline": 0.45}))
	n["inner"] = _mi(arm, _arc_sheet(1.92, 2.20, -1.45, 1.45, 30), _glow(pal, 1.85, {"head": 0.0, "trail": 0.42, "core_width": 0.85}))
	n["fin"] = _mi(arm, _wall_arc(2.4, 1.45, 0.3, 24), _glow(pal, 1.4, {"profile": 1, "head": 0.0, "trail": 0.5, "core_width": 0.45}))
	var echo_arm := Node3D.new()
	root.add_child(echo_arm)
	echo_arm.position = Vector3(0.0, 1.08, 0.0)
	echo_arm.rotation.z = 0.28
	echo_arm.scale.x = mirror
	n["echo"] = _mi(echo_arm, _arc_sheet(1.38, 2.25, -1.45, 1.45, 24), _glow(pal, 1.0, {"head": 0.0, "trail": 0.48, "dither_amt": 0.9, "steps": 3.0}))
	var gm := Node3D.new()
	root.add_child(gm)
	gm.scale.x = mirror
	n["ground"] = _mi(gm, _arc_sheet(1.45, 2.4, -1.45, 1.45, 24), _glow(pal, 0.95, {"head": 0.0, "trail": 0.7}), Vector3(0.0, GROUND_Y, 0.0))
	n["tip"] = _glint_quad(arm, pal["b"] as Color, 0.52, 4, 1.8)
	n["sparks"] = _parts(root, {"amount": 32, "life": 0.42, "one_shot": false, "emitting": false, "vmin": 1.0, "vmax": 3.8, "grav": Vector3(0, -3.0, 0),
		"damp": 2.4, "size_min": 0.09, "size_max": 0.16, "core": pal["b"], "tint": pal["a"], "pos": root.global_position + Vector3(0, 1, 0)})
	n["embers"] = _parts(root, {"amount": 14, "life": 0.55, "one_shot": false, "emitting": false, "vmin": 2.4, "vmax": 5.2, "grav": Vector3(0, -1.2, 0),
		"damp": 2.8, "size_min": 0.35, "size_max": 0.65, "core": pal["b"], "tint": pal["a"], "pos": root.global_position + Vector3(0, 0.3, 0), "streak": true})

func _u_slash(inst: Dictionary, rig: Dictionary, _dt: float) -> void:
	var n: Dictionary = rig["n"]
	var root: Node3D = rig["root"]
	var t: float = inst["t"]
	var h := _sat(t / 0.11)
	var fade := 1.0 - smoothstep(0.14, 0.46, t)
	for k in ["outer", "inner", "fin", "ground"]:
		var mat := (n[k] as MeshInstance3D).material_override
		_sp(mat, "head", h * 1.25)
		_sp(mat, "alpha", fade)
		_sp(mat, "scroll", t * 18.0)
	var emat := (n["echo"] as MeshInstance3D).material_override
	_sp(emat, "head", maxf(0.0, h * 1.25 - 0.14))
	_sp(emat, "alpha", (1.0 - smoothstep(0.18, 0.5, t)) * 0.72)
	var arm: Node3D = n["arm"]
	var a := lerpf(-1.45, 1.45, h)
	var tip_local := Vector3(sin(a) * 2.22, 0.0, -cos(a) * 2.22)
	var tip: MeshInstance3D = n["tip"]
	tip.position = tip_local
	var tip_sc := (1.25 * (1.0 - smoothstep(0.08, 0.24, t))) if t > 0.0 else 1.0
	tip.scale = Vector3.ONE * maxf(tip_sc, 0.01)
	tip.visible = t < 0.24
	var sp: CPUParticles3D = n["sparks"]
	sp.global_position = arm.to_global(tip_local)
	sp.emitting = t < 0.14
	var emb: CPUParticles3D = n["embers"]
	emb.global_position = Vector3(sp.global_position.x, GROUND_Y + 0.18, sp.global_position.z)
	emb.emitting = t < 0.14
	_lp(rig, root.global_position + _fwd(inst) * 1.2 + Vector3(0, 1.0, 0))

# ================================================================== COMBO FINISHER - converge, overhead chop, ground shockwave at the true damage radius (3.3 m)

func _b_combo(inst: Dictionary, rig: Dictionary) -> void:
	var root: Node3D = rig["root"]
	var pal: Dictionary = rig["pal"]
	var n: Dictionary = rig["n"]
	var imp: float = inst["impact"]
	root.rotation.y = _yaw(_fwd(inst))
	var sz := Vector2(7.6, 7.6)
	n["rune"] = _ground_plane(root, sz, _ground_mat(pal, 1.15, {"radius": 0.87, "ring_w": 0.04, "ticks": 36.0, "tick_amt": 0.8, "spokes": 8.0}))
	n["focus"] = _ground_plane(root, sz, _ground_mat(pal, 1.6, {"radius": 0.8, "ring_w": 0.05, "ticks": 0.0}), GROUND_Y + 0.01)
	var fwall := _mi(root, _open_cylinder(20), _glow(pal, 1.1, {"profile": 1, "core_width": 0.3, "steps": 3.0}))
	fwall.position.y = GROUND_Y
	n["fwall"] = fwall
	var chop := Node3D.new()
	root.add_child(chop)
	chop.position = Vector3(0.0, 0.25, 2.3)
	chop.rotation = Vector3(0.0, 0.24, PI * 0.5 - 0.32)
	n["chop"] = _mi(chop, _arc_sheet(1.65, 2.7, 0.08, 2.95, 34), _glow(pal, 1.65, {"head": 0.0, "trail": 0.48, "reverse": 1.0, "rim_outline": 0.45}))
	n["chop2"] = _mi(chop, _arc_sheet(2.22, 2.48, 0.08, 2.95, 34), _glow(pal, 1.95, {"head": 0.0, "trail": 0.34, "reverse": 1.0, "core_width": 0.95}))
	var cwall := Node3D.new()
	root.add_child(cwall)
	cwall.position = Vector3(0.0, 0.2, 1.3)
	n["cwall"] = _mi(cwall, _wall_arc(1.75, 0.72, 1.8, 20), _glow(pal, 1.5, {"profile": 2, "head": 0.0, "trail": 0.45, "core_width": 0.4, "rim_outline": 0.45}))
	n["wglint"] = _glint_quad(root, pal["b"] as Color, 0.62, 4, 1.8)
	(n["wglint"] as MeshInstance3D).position = Vector3(0.0, 2.2, 1.2)
	n["crown"] = _mi(root, _spike_crown(12, 0.26, 0.35), _glow(pal, 1.45, {"profile": 1, "core_width": 0.35, "steps": 3.0, "rim_outline": 0.4}))
	(n["crown"] as MeshInstance3D).visible = false
	var flare := _mi(root, _cross_streak(0.28, 2.4), _mat("res://assets/shaders/fx_particle.gdshader", {"shape": 3, "billboard": false, "energy": 1.8, "tint": pal["b"]}))
	flare.position = Vector3(0.0, 1.25, 0.0)
	flare.visible = false
	n["flare"] = flare
	n["sw"] = _shock_make(root, pal, 3.3, 0.6, 0.38, 0.78, 28, imp, 1.75, 10.0)
	n["sw2"] = _shock_make(root, pal, 2.1, 0.3, 0.32, 0.42, 20, imp + 0.06, 1.35)
	n["motes"] = _parts(root, {"amount": 36, "life": 0.55, "one_shot": false, "emit": "ring", "emit_r": 3.0, "vmin": 0.0, "vmax": 0.4, "radial": -9.0, "grav": Vector3(0, 0.8, 0),
		"size_min": 0.09, "size_max": 0.15, "core": pal["b"], "tint": pal["a"], "pos": root.global_position + Vector3(0, 0.2, 0)})

func _u_combo(inst: Dictionary, rig: Dictionary, _dt: float) -> void:
	var n: Dictionary = rig["n"]
	var root: Node3D = rig["root"]
	var pal: Dictionary = rig["pal"]
	var t: float = inst["t"]
	var imp: float = inst["impact"]
	if t < imp:
		_follow(inst, rig)
	var k := _sat(t / imp)
	var focus: MeshInstance3D = n["focus"]
	var rune: MeshInstance3D = n["rune"]
	var fwall: MeshInstance3D = n["fwall"]
	var half := 3.8
	var rr := lerpf(3.3, 0.65, _ease_out(k))
	_sp(focus.material_override, "radius", rr / half)
	_sp(focus.material_override, "ring_w", 0.16 / half)
	_sp(focus.material_override, "alpha", (0.38 + 0.62 * k) if t < imp else 0.0)
	fwall.visible = t < imp
	fwall.scale = Vector3(rr, 0.4 + 1.1 * k, rr)
	_sp(fwall.material_override, "alpha", (0.25 + 0.55 * k))
	_sp(fwall.material_override, "scroll", t * 14.0)
	_sp(rune.material_override, "spin", t * 0.7)
	_sp(rune.material_override, "alpha", (0.3 + 0.55 * k) if t < imp else 0.72 * (1.0 - smoothstep(imp, imp + 1.35, t)))
	var hp := _ease_in(_sat((t - 0.18) / maxf(imp - 0.18, 0.1))) * 1.25
	var cf := 1.0 - smoothstep(imp + 0.1, imp + 0.52, t)
	for key in ["chop", "chop2"]:
		var m := (n[key] as MeshInstance3D).material_override
		_sp(m, "head", hp)
		_sp(m, "alpha", cf if t > 0.15 else 0.0)
	var cw := n["cwall"] as MeshInstance3D
	_sp(cw.material_override, "head", hp)
	_sp(cw.material_override, "alpha", cf * 0.85 if t > 0.18 else 0.0)
	_sp(cw.material_override, "scroll", t * 16.0)
	var wg: MeshInstance3D = n["wglint"]
	wg.visible = t > 0.15 and t < imp + 0.08
	var wsc := sin(_sat((t - 0.15) / maxf(imp - 0.1, 0.1)) * PI) * 1.6
	wg.scale = Vector3.ONE * maxf(wsc, 0.01)
	(n["motes"] as CPUParticles3D).emitting = t < imp - 0.05
	(n["motes"] as CPUParticles3D).global_position = root.global_position + Vector3(0, 0.2, 0)
	_shock_update(n["sw"] as Dictionary, t)
	_shock_update(n["sw2"] as Dictionary, t)
	var crown: MeshInstance3D = n["crown"]
	var flare: MeshInstance3D = n["flare"]
	if t >= imp and t < imp + 0.42:
		var ck := (t - imp) / 0.42
		crown.visible = true
		var cr := lerpf(0.8, 3.25, _ease_out(ck))
		crown.scale = Vector3(cr, lerpf(0.95, 0.18, ck), cr)
		crown.position.y = GROUND_Y
		_sp(crown.material_override, "alpha", 1.0 - smoothstep(0.2, 1.0, ck))
		flare.visible = t < imp + 0.18
		flare.scale = Vector3(1.0, maxf(1.0 - (t - imp) / 0.18, 0.01), 1.0)
	else:
		crown.visible = false
		flare.visible = false
	if t >= imp and not bool(rig["boom"]):
		rig["boom"] = true
		rig["flash_boost"] = 4.5
		var p := root.global_position
		_parts(root, {"amount": 44, "life": 0.85, "dir": Vector3.UP, "spread": 75.0, "vmin": 3.0, "vmax": 8.5, "grav": Vector3(0, -8, 0),
			"damp": 1.6, "size_min": 0.1, "size_max": 0.18, "core": pal["b"], "tint": pal["a"], "pos": p + Vector3(0, 0.25, 0)})
		_parts(root, {"amount": 18, "life": 0.55, "dir": Vector3.UP, "spread": 60.0, "vmin": 4.5, "vmax": 9.5, "grav": Vector3(0, -9, 0),
			"size_min": 0.55, "size_max": 1.0, "core": pal["b"], "tint": pal["a"], "pos": p + Vector3(0, 0.25, 0), "streak": true})
		_parts(root, {"amount": 16, "life": 1.0, "dir": Vector3.UP, "spread": 75.0, "vmin": 0.6, "vmax": 1.8, "grav": Vector3(0, 0.3, 0),
			"damp": 2.0, "size_min": 0.09, "size_max": 0.14, "core": pal["b"], "tint": pal["a"], "pos": p + Vector3(0, 0.2, 0), "emit": "disc", "emit_r": 2.4})
		add_scorch(p, 2.8, "kael", 4.5, 9.0)
	_lp(rig, root.global_position + Vector3(0, 0.9, 0))

# ================================================================== WHIRLWIND - orbiting blade fans + vertical rims + sword silhouettes at 3.1 m

func _b_whirl(inst: Dictionary, rig: Dictionary) -> void:
	var root: Node3D = rig["root"]
	var pal: Dictionary = rig["pal"]
	var n: Dictionary = rig["n"]
	var fans: Array = []
	for i in 3:
		var fan := Node3D.new()
		root.add_child(fan)
		fan.position = Vector3(0.0, 0.35 + 0.42 * float(i), 0.0)
		fan.rotation.x = (float(i) - 1.0) * 0.12
		var mat_s := _glow(pal, 1.45, {"head": 1.0, "trail": 0.78, "reverse": 1.0, "rim_outline": 0.4})
		var sheet := _mi(fan, _arc_sheet(1.7 + 0.1 * float(i), 3.05 - 0.12 * float(i), 0.0, 1.95, 22), mat_s)
		var mat_w := _glow(pal, 1.35, {"profile": 1, "head": 1.0, "trail": 0.72, "reverse": 1.0, "core_width": 0.4, "rim_outline": 0.4})
		var wall := _mi(fan, _wall_arc(3.02 - 0.12 * float(i), 0.9, 0.36, 16), mat_w)
		wall.rotation.y = -0.95
		var swd := _mi(fan, _sword_mesh(1.25, 0.2), _glow(pal, 1.7, {"profile": 0, "core_width": 0.5, "rim_outline": 0.45}))
		swd.position = Vector3(0.0, 0.12, -(2.75 - 0.1 * float(i)))
		swd.rotation = Vector3(0.0, 0.0, PI * 0.5)
		var gl := _glint_quad(fan, pal["b"] as Color, 0.45, 4, 1.7)
		gl.position = Vector3(0.65, 0.12, -(2.75 - 0.1 * float(i)))
		fans.append({"node": fan, "mats": [mat_s, mat_w, swd.material_override], "glint": gl, "ph": TAU * float(i) / 3.0})
	n["fans"] = fans
	var core_cyl := _mi(root, _open_cylinder(20), _glow(pal, 1.05, {"profile": 1, "core_width": 0.3, "crackle": 0.4}))
	core_cyl.scale = Vector3(1.5, 0.65, 1.5)
	core_cyl.position.y = GROUND_Y
	n["core_cyl"] = core_cyl
	n["ring"] = _ground_plane(root, Vector2(6.6, 6.6), _ground_mat(pal, 1.25, {"radius": 0.91, "ring_w": 0.055, "ticks": 32.0, "inner_rings": 3.0, "fill": 0.08, "spokes": 8.0}))
	n["wind"] = _parts(root, {"amount": 42, "life": 0.7, "one_shot": false, "emit": "ring", "emit_r": 2.5, "vmin": 0.6, "vmax": 1.6, "tang": 8.5, "grav": Vector3(0, 2.4, 0),
		"size_min": 0.09, "size_max": 0.15, "core": pal["b"], "tint": pal["a"], "pos": root.global_position + Vector3(0, 0.15, 0)})

func _u_whirl(inst: Dictionary, rig: Dictionary, _dt: float) -> void:
	var n: Dictionary = rig["n"]
	var root: Node3D = rig["root"]
	var pal: Dictionary = rig["pal"]
	var t: float = inst["t"]
	_follow(inst, rig)
	var a := smoothstep(0.0, 0.08, t) * (1.0 - smoothstep(0.92, 1.25, t))
	for f in n["fans"] as Array:
		var d: Dictionary = f
		(d["node"] as Node3D).rotation.y = t * 15.5 + float(d["ph"])
		for m in d["mats"] as Array:
			_sp(m as Material, "alpha", a)
			_sp(m as Material, "scroll", t * 14.0)
		var gl: MeshInstance3D = d["glint"]
		gl.visible = a > 0.1
		gl.scale = Vector3.ONE * (0.6 + 0.55 * absf(sin(t * 18.0 + float(d["ph"]))))
	var cc: MeshInstance3D = n["core_cyl"]
	_sp(cc.material_override, "alpha", a * 0.7)
	_sp(cc.material_override, "scroll", t * 18.0)
	var ring: MeshInstance3D = n["ring"]
	_sp(ring.material_override, "spin", -t * 3.4)
	_sp(ring.material_override, "inner_phase", -t * 1.6)
	_sp(ring.material_override, "alpha", a * 0.9)
	var w: CPUParticles3D = n["wind"]
	w.global_position = root.global_position + Vector3(0, 0.15, 0)
	w.emitting = t < 1.02
	if t >= 0.95 and not bool(rig["boom"]):
		rig["boom"] = true
		var p := root.global_position
		_parts(root, {"amount": 28, "life": 0.6, "dir": Vector3.UP, "spread": 85.0, "vmin": 2.5, "vmax": 6.5, "grav": Vector3(0, -4.5, 0),
			"damp": 2.2, "size_min": 0.1, "size_max": 0.16, "core": pal["b"], "tint": pal["a"], "pos": p + Vector3(0, 0.4, 0), "emit": "ring", "emit_r": 2.6})
		_parts(root, {"amount": 12, "life": 0.45, "dir": Vector3.UP, "spread": 70.0, "vmin": 3.5, "vmax": 7.5, "grav": Vector3(0, -5, 0),
			"size_min": 0.45, "size_max": 0.8, "core": pal["b"], "tint": pal["a"], "pos": p + Vector3(0, 0.4, 0), "streak": true})
	_lp(rig, root.global_position + Vector3(0, 1.0, 0))

# ================================================================== BLINK STRIKE - departure echo, cut-line with glints, arrival charge & burst at 3 m

func _b_blink(inst: Dictionary, rig: Dictionary) -> void:
	var root: Node3D = rig["root"]
	var pal: Dictionary = rig["pal"]
	var n: Dictionary = rig["n"]
	var from: Vector3 = inst["origin"]
	var dest: Vector3 = inst["dest"]
	var imp: float = inst["impact"]
	var fwd := dest - from
	fwd.y = 0.0
	var yaw := _yaw(fwd.normalized() if fwd.length() > 0.01 else Vector3(0, 0, -1))
	root.global_position = Vector3.ZERO
	var pts: Array = []
	for i in 14:
		pts.append(dest.lerp(from, float(i) / 13.0) + Vector3(0.0, 0.95, 0.0))
	var gpts: Array = []
	for i in 14:
		gpts.append(dest.lerp(from, float(i) / 13.0) + Vector3(0.0, GROUND_Y + 0.02, 0.0))
	var meshes := {}
	for key in ["sheet", "core", "ground"]:
		var im := ImmediateMesh.new()
		var energy := 1.6
		if key == "core":
			energy = 2.25
		var mat := _glow(pal, energy, {"core_width": 0.8 if key == "core" else 0.4, "rim_outline": 0.45})
		_mi(root, im, mat)
		meshes[key] = mat
		if key == "sheet":
			_ribbon(im, pts, 0.95, 0.5, 0)
		elif key == "core":
			_ribbon(im, pts, 0.32, 0.12, 0)
		else:
			_ribbon(im, gpts, 0.95, 0.5, 2)
	n["mats"] = meshes
	var path_glints: Array = []
	for i in 3:
		var g := _glint_quad(root, pal["b"] as Color, 0.62 - 0.08 * float(i), 4, 1.8)
		g.global_position = from.lerp(dest, 0.25 + 0.25 * float(i)) + Vector3(0.0, 0.95, 0.0)
		path_glints.append(g)
	n["path_glints"] = path_glints
	var vn := Node3D.new()
	root.add_child(vn)
	vn.global_position = from
	n["vanish"] = _shock_make(vn, pal, 1.7, 0.35, 0.34, 0.75, 20, 0.0, 1.6)
	var dep_echo := _mi(vn, _kael_echo_mesh(), _glow(pal, 1.4, {"profile": 2, "core_width": 0.4, "steps": 3.0, "dither_amt": 0.9}))
	dep_echo.rotation.y = yaw
	n["dep_echo"] = dep_echo
	_parts(vn, {"amount": 18, "life": 0.55, "dir": Vector3.UP, "spread": 45.0, "vmin": 2.2, "vmax": 5.5, "grav": Vector3(0, -1.5, 0),
		"size_min": 0.1, "size_max": 0.16, "core": pal["b"], "tint": pal["a"], "pos": from + Vector3(0, 0.3, 0)})
	var dn := Node3D.new()
	root.add_child(dn)
	dn.global_position = dest
	n["dnode"] = dn
	n["focus"] = _ground_plane(dn, Vector2(6.4, 6.4), _ground_mat(pal, 1.6, {"radius": 0.8, "ring_w": 0.055, "ticks": 16.0}), GROUND_Y + 0.01)
	var dcol := _mi(dn, _open_cylinder(18), _glow(pal, 1.3, {"profile": 1, "core_width": 0.35, "steps": 3.0}))
	dcol.position.y = GROUND_Y
	n["dcol"] = dcol
	var arr_echo := _mi(dn, _kael_echo_mesh(), _glow(pal, 1.65, {"profile": 2, "core_width": 0.5, "steps": 3.0}))
	arr_echo.rotation.y = yaw
	arr_echo.visible = false
	n["arr_echo"] = arr_echo
	n["crown"] = _mi(dn, _spike_crown(12, 0.26, 0.35), _glow(pal, 1.5, {"profile": 1, "core_width": 0.4, "steps": 3.0, "rim_outline": 0.4}))
	(n["crown"] as MeshInstance3D).visible = false
	var aflare := _glint_quad(dn, pal["b"] as Color, 1.15, 4, 1.8)
	aflare.position = Vector3(0.0, 1.0, 0.0)
	aflare.visible = false
	n["aflare"] = aflare
	n["sw"] = _shock_make(dn, pal, 3.0, 0.6, 0.38, 0.68, 26, imp, 1.75, 8.0)
	n["motes"] = _parts(dn, {"amount": 34, "life": 0.5, "one_shot": false, "emit": "ring", "emit_r": 2.6, "vmin": 0.0, "vmax": 0.4, "radial": -9.5, "grav": Vector3(0, 0.6, 0),
		"size_min": 0.09, "size_max": 0.14, "core": pal["b"], "tint": pal["a"], "pos": dest + Vector3(0, 0.2, 0)})

func _u_blink(inst: Dictionary, rig: Dictionary, _dt: float) -> void:
	var n: Dictionary = rig["n"]
	var pal: Dictionary = rig["pal"]
	var t: float = inst["t"]
	var imp: float = inst["impact"]
	var dest: Vector3 = inst["dest"]
	var mats: Dictionary = n["mats"]
	var fade := 1.0 - smoothstep(0.16, 0.68, t)
	for k in mats.keys():
		_sp(mats[k] as Material, "alpha", fade)
		_sp(mats[k] as Material, "scroll", t * 18.0)
	var pglints: Array = n["path_glints"]
	for i in pglints.size():
		var g: MeshInstance3D = pglints[i]
		var gt := t - 0.03 * float(i)
		g.visible = gt > 0.0 and gt < 0.45
		var gsc := sin(_sat(gt / 0.45) * PI) * (1.2 - 0.15 * float(i))
		g.scale = Vector3.ONE * maxf(gsc, 0.01)
	var dep_echo: MeshInstance3D = n["dep_echo"]
	var dk := _sat(t / 0.42)
	dep_echo.visible = dk < 1.0
	dep_echo.scale = Vector3(1.0 + 0.25 * dk, 1.0 + 0.5 * dk, 1.0 + 0.25 * dk)
	_sp(dep_echo.material_override, "alpha", 1.0 - _ease_in(dk))
	_sp(dep_echo.material_override, "scroll", t * 20.0)
	_shock_update(n["vanish"] as Dictionary, t)
	_shock_update(n["sw"] as Dictionary, t)
	var kf := _sat(t / imp)
	var focus: MeshInstance3D = n["focus"]
	var rr := lerpf(2.8, 0.55, _ease_out(kf))
	_sp(focus.material_override, "radius", rr / 3.2)
	_sp(focus.material_override, "ring_w", 0.15 / 3.2)
	_sp(focus.material_override, "alpha", (0.35 + 0.65 * kf) if t < imp else 0.0)
	var dcol: MeshInstance3D = n["dcol"]
	dcol.visible = t < imp
	dcol.scale = Vector3(rr, 0.45 + 1.55 * kf, rr)
	_sp(dcol.material_override, "alpha", 0.35 + 0.6 * kf)
	_sp(dcol.material_override, "scroll", t * 16.0)
	var arr_echo: MeshInstance3D = n["arr_echo"]
	var crown: MeshInstance3D = n["crown"]
	var aflare: MeshInstance3D = n["aflare"]
	if t >= imp and t < imp + 0.38:
		var ak := (t - imp) / 0.38
		arr_echo.visible = ak < 0.72
		_sp(arr_echo.material_override, "alpha", 1.0 - smoothstep(0.15, 0.72, ak))
		crown.visible = true
		var cr := lerpf(0.7, 2.95, _ease_out(ak))
		crown.scale = Vector3(cr, lerpf(1.5, 0.25, ak), cr)
		crown.position.y = GROUND_Y
		_sp(crown.material_override, "alpha", 1.0 - smoothstep(0.25, 1.0, ak))
		aflare.visible = ak < 0.45
		aflare.scale = Vector3.ONE * lerpf(1.2, 0.15, ak / 0.45)
	else:
		arr_echo.visible = false
		crown.visible = false
		aflare.visible = false
	(n["motes"] as CPUParticles3D).emitting = t < imp - 0.04
	if t >= imp and not bool(rig["boom"]):
		rig["boom"] = true
		rig["flash_boost"] = 4.0
		_parts(rig["root"] as Node3D, {"amount": 38, "life": 0.7, "dir": Vector3.UP, "spread": 75.0, "vmin": 3.2, "vmax": 8.0, "grav": Vector3(0, -8.5, 0),
			"damp": 1.4, "size_min": 0.1, "size_max": 0.17, "core": pal["b"], "tint": pal["a"], "pos": dest + Vector3(0, 0.25, 0)})
		_parts(rig["root"] as Node3D, {"amount": 16, "life": 0.5, "dir": Vector3.UP, "spread": 60.0, "vmin": 4.5, "vmax": 9.5, "grav": Vector3(0, -9, 0),
			"size_min": 0.5, "size_max": 0.9, "core": pal["b"], "tint": pal["a"], "pos": dest + Vector3(0, 0.25, 0), "streak": true})
		add_scorch(dest, 2.4, "kael", 3.5, 8.0)
	_lp(rig, dest + Vector3(0, 0.9, 0))

# ================================================================== ARCANE MISSILES - 3D bolt heads, tight spiral weave, shed sparks, strong pops at 2.4 m

func _b_arcane(inst: Dictionary, rig: Dictionary) -> void:
	var root: Node3D = rig["root"]
	var pal: Dictionary = rig["pal"]
	var n: Dictionary = rig["n"]
	var o: Vector3 = inst["origin"]
	root.global_position = Vector3.ZERO
	var bolts: Array = []
	for i in 5:
		var im := ImmediateMesh.new()
		var rib := _mi(root, im, _glow(pal, 1.75, {"core_width": 0.45, "rim_outline": 0.8, "glitch": 0.35}))
		var head := Node3D.new()
		root.add_child(head)
		var dart := _mi(head, _blade_mesh(0.62, 0.22), _glow(pal, 1.85, {"profile": 0, "core_width": 0.55, "rim_outline": 0.85}))
		dart.rotation.x = PI * 0.5
		_glint_quad(head, pal["b"] as Color, 0.56, 4, 2.0)
		var shed := _parts(root, {"amount": 8, "life": 0.34, "one_shot": false, "emitting": false, "vmin": 0.5, "vmax": 1.8, "grav": Vector3(0, -1.8, 0),
			"size_min": 0.07, "size_max": 0.11, "core": pal["b"], "tint": pal["a"], "pos": o + Vector3(0, 1.0, 0)})
		bolts.append({"im": im, "rib": rib, "head": head, "shed": shed, "trail": [], "prev_pos": o + Vector3(0, 1.1, 0), "arrived": false, "ph": float(i) * 1.26})
	n["bolts"] = bolts
	n["aim"] = _ground_plane(root, Vector2(4.6, 4.6), _ground_mat(pal, 1.45, {"radius": 0.6, "ring_w": 0.08, "ticks": 12.0, "fill": 0.14, "spokes": 6.0}))
	var tn := Node3D.new()
	root.add_child(tn)
	tn.global_position = inst["target"] as Vector3
	n["tnode"] = tn
	n["sw"] = _shock_make(tn, pal, 2.4, 0.45, 0.38, 0.7, 24, inst["impact"] as float, 1.8, 8.0)
	n["crown"] = _mi(tn, _spike_crown(10, 0.28, 0.35), _glow(pal, 1.8, {"profile": 1, "core_width": 0.45, "steps": 3.0, "rim_outline": 0.8}))
	(n["crown"] as MeshInstance3D).visible = false
	pop(o + Vector3(0, 1.1, 0), _fwd(inst) + Vector3(0, 0.3, 0), "corrupt", 14, 2.4, 0.95)

func _u_arcane(inst: Dictionary, rig: Dictionary, _dt: float) -> void:
	var n: Dictionary = rig["n"]
	var pal: Dictionary = rig["pal"]
	var t: float = inst["t"]
	var fps: float = inst["fps"]
	var imp: float = inst["impact"]
	var o: Vector3 = inst["origin"]
	var tgt: Vector3 = inst["target"]
	var parr: Array = inst["p"]
	var dirv := tgt - o
	dirv.y = 0.0
	dirv = dirv.normalized() if dirv.length() > 0.01 else Vector3(0, 0, -1)
	var side := dirv.cross(Vector3.UP)
	var bolts: Array = n["bolts"]
	var aim: MeshInstance3D = n["aim"]
	(n["tnode"] as Node3D).global_position = Vector3(tgt.x, 0.0, tgt.z)
	aim.global_position = Vector3(tgt.x, GROUND_Y, tgt.z)
	_sp(aim.material_override, "spin", t * 2.2)
	_sp(aim.material_override, "radius", lerpf(0.92, 0.48, _sat(t / imp)) * 0.72)
	_sp(aim.material_override, "alpha", (0.45 + 0.55 * _sat(t / imp)) if t < imp + 0.1 else 0.0)
	for i in bolts.size():
		var b: Dictionary = bolts[i]
		var pb := _p_at(parr, t * fps - float(i) * 1.4)
		var base := o.lerp(tgt, pb)
		base.y = lerpf(1.15, 1.0, pb)
		var amp := 0.65 * sin(pb * PI)
		var ph: float = float(b["ph"]) + t * 14.0
		var pos := base + side * sin(ph) * amp + Vector3.UP * (cos(ph) * amp * 0.7 + sin(pb * PI) * 0.45)
		var trail: Array = b["trail"]
		var head: Node3D = b["head"]
		var shed: CPUParticles3D = b["shed"]
		if pb < 0.995 and not bool(b["arrived"]):
			_push_trail(trail, pos, 18)
			head.visible = true
			head.global_position = pos
			var vel_dir := pos - (b["prev_pos"] as Vector3)
			if vel_dir.length() > 0.01:
				head.look_at(pos + vel_dir.normalized(), Vector3.UP)
			b["prev_pos"] = pos
			shed.global_position = pos
			shed.emitting = pb > 0.02
		else:
			shed.emitting = false
			if not bool(b["arrived"]):
				b["arrived"] = true
				head.visible = false
				pop(tgt + Vector3(0, 0.95, 0), Vector3.UP, "corrupt", 14, 2.4, 0.95)
			if not trail.is_empty():
				trail.pop_back()
		_ribbon(b["im"] as ImmediateMesh, trail, 0.3, 0.06, 0)
	_shock_update(n["sw"] as Dictionary, t)
	var crown: MeshInstance3D = n["crown"]
	if t >= imp and t < imp + 0.38:
		var ck := (t - imp) / 0.38
		crown.visible = true
		var cr := lerpf(0.6, 2.35, _ease_out(ck))
		crown.scale = Vector3(cr, lerpf(1.4, 0.2, ck), cr)
		crown.position.y = GROUND_Y
		_sp(crown.material_override, "alpha", 1.0 - smoothstep(0.2, 1.0, ck))
	else:
		crown.visible = false
	if t >= imp and not bool(rig["boom"]):
		rig["boom"] = true
		rig["flash_boost"] = 4.2
		_parts(rig["root"] as Node3D, {"amount": 40, "life": 0.78, "dir": Vector3.UP, "spread": 75.0, "vmin": 2.8, "vmax": 7.8, "grav": Vector3(0, -7.5, 0),
			"damp": 1.6, "size_min": 0.1, "size_max": 0.17, "core": pal["b"], "tint": pal["a"], "pos": tgt + Vector3(0, 0.3, 0)})
		_parts(rig["root"] as Node3D, {"amount": 14, "life": 0.45, "dir": Vector3.UP, "spread": 60.0, "vmin": 4.0, "vmax": 8.5, "grav": Vector3(0, -8, 0),
			"size_min": 0.45, "size_max": 0.8, "core": pal["b"], "tint": pal["a"], "pos": tgt + Vector3(0, 0.3, 0), "streak": true})
		add_scorch(tgt, 2.4, "corrupt", 4.5, 8.0)
	_lp(rig, tgt + Vector3(0, 1.0, 0) if t > imp * 0.8 else o.lerp(tgt, _p_at(parr, t * fps)) + Vector3(0, 1.1, 0))

# ================================================================== BLADE STORM - varied swords orbit overhead, staggered plunge, fissure crown + embedded glints at 3.2 m

func _b_storm(inst: Dictionary, rig: Dictionary) -> void:
	var root: Node3D = rig["root"]
	var pal: Dictionary = rig["pal"]
	var n: Dictionary = rig["n"]
	var imp: float = inst["impact"]
	var blades: Array = []
	var scales := [1.0, 1.22, 0.95, 1.32, 1.05, 1.18, 0.98, 1.28, 2.25]
	for i in 9:
		var holder := Node3D.new()
		root.add_child(holder)
		var s: float = scales[i]
		var mesh := _mi(holder, _sword_mesh(1.65, 0.25), _glow(pal, 1.95 if i == 8 else 1.8, {"profile": 0, "core_width": 0.5, "steps": 4.0, "dither_amt": 0.25, "rim_outline": 0.85}))
		mesh.scale = Vector3(s, s, s)
		var gl := _glint_quad(holder, pal["b"] as Color, 0.9 * s, 4, 2.2)
		gl.position = Vector3(0.0, 0.2 * s, 0.0)
		gl.visible = false
		var im := ImmediateMesh.new()
		var rib := _mi(self, im, _glow(pal, 1.5, {"core_width": 0.35, "rim_outline": 0.6}))
		(rig["extra"] as Array).append(rib)
		var plunge_dur := 0.22 if i == 8 else 0.2
		var land_t := imp if i == 8 else (imp - 0.28 + float((i * 3) % 8) * 0.036)
		blades.append({"holder": holder, "mesh": mesh, "glint": gl, "im": im, "rib": rib, "trail": [], "s": s, "land_t": land_t, "pdur": plunge_dur, "landed": false})
	n["blades"] = blades
	n["field"] = _ground_plane(root, Vector2(7.4, 7.4), _ground_mat(pal, 1.3, {"radius": 0.89, "ring_w": 0.05, "ticks": 40.0, "inner_rings": 3.0, "fill": 0.12, "spokes": 8.0}))
	n["sw"] = _shock_make(root, pal, 3.2, 0.6, 0.42, 0.85, 28, imp, 1.8, 12.0)
	n["sw2"] = _shock_make(root, pal, 2.0, 0.3, 0.32, 0.45, 20, imp + 0.06, 1.4)
	n["crown"] = _mi(root, _spike_crown(14, 0.25, 0.35), _glow(pal, 1.45, {"profile": 1, "core_width": 0.38, "steps": 3.0, "rim_outline": 0.4}))
	(n["crown"] as MeshInstance3D).visible = false
	var col := _mi(root, _open_cylinder(16), _glow(pal, 1.2, {"profile": 1, "core_width": 0.3, "steps": 3.0, "crackle": 0.55, "alpha": 0.0}))
	col.scale = Vector3(1.1, 4.6, 1.1)
	col.position.y = GROUND_Y
	n["col"] = col
	n["motes"] = _parts(root, {"amount": 40, "life": 0.6, "one_shot": false, "emit": "ring", "emit_r": 3.1, "vmin": 0.0, "vmax": 0.45, "radial": -8.5, "grav": Vector3(0, 1.1, 0),
		"size_min": 0.09, "size_max": 0.15, "core": pal["b"], "tint": pal["a"], "pos": root.global_position + Vector3(0, 0.2, 0)})

func _u_storm(inst: Dictionary, rig: Dictionary, _dt: float) -> void:
	var n: Dictionary = rig["n"]
	var root: Node3D = rig["root"]
	var pal: Dictionary = rig["pal"]
	var t: float = inst["t"]
	var imp: float = inst["impact"]
	if t < imp:
		_follow(inst, rig)
	var base := root.global_position
	var k := _sat(t / imp)
	var dis := 1.0 - smoothstep(imp + 0.9, imp + 1.5, t)
	var field: MeshInstance3D = n["field"]
	_sp(field.material_override, "spin", t * 0.75)
	_sp(field.material_override, "inner_phase", -t * 1.2)
	_sp(field.material_override, "fill", lerpf(0.08, 0.32, k))
	_sp(field.material_override, "alpha", (0.35 + 0.65 * k) if t < imp else 0.75 * (1.0 - smoothstep(imp, imp + 1.45, t)))
	var blades: Array = n["blades"]
	for i in blades.size():
		var b: Dictionary = blades[i]
		var s: float = b["s"]
		var holder: Node3D = b["holder"]
		var land_t: float = b["land_t"]
		var pdur: float = b["pdur"]
		var kp_i := _sat((t - (land_t - pdur)) / pdur)
		var ang := float(i) * TAU / 8.0 + minf(t, land_t) * 2.4 + 2.0 * pow(_sat(minf(t, land_t) / imp), 2.0)
		var rho := lerpf(3.0, 2.05, _sat(minf(t, land_t) / imp))
		var hover := 3.15 + sin(t * 3.0 + float(i)) * 0.18
		var ring_r := lerpf(rho, 2.35, kp_i)
		var fin := 0.85 * s - 0.22
		var pos_h := hover if t < land_t - pdur else lerpf(hover, fin, _ease_in(kp_i))
		if t >= land_t:
			pos_h = fin
		var rr := ring_r if i < 8 else 0.0
		if i == 8:
			pos_h += 1.0 * (1.0 - kp_i) if t < imp else 0.0
			pos_h = maxf(pos_h, fin)
		holder.global_position = base + Vector3(sin(ang) * rr, pos_h, cos(ang) * rr)
		holder.rotation = Vector3(0.14 if i < 8 else 0.0, ang, 0.0)
		holder.scale = Vector3.ONE * (0.28 + 0.72 * smoothstep(0.0, 0.45, t)) * lerpf(1.0, 0.45, 1.0 - dis)
		_sp((b["mesh"] as MeshInstance3D).material_override, "alpha", dis * smoothstep(0.0, 0.35, t))
		var gl: MeshInstance3D = b["glint"]
		var gl_pulse := 0.0
		if t >= land_t and dis > 0.15:
			gl_pulse = maxf(0.0, sin((t - land_t) * 14.0 + float(i) * 0.9))
		gl.visible = gl_pulse > 0.35
		gl.scale = Vector3.ONE * (0.6 + 0.6 * gl_pulse)
		if t >= land_t and not bool(b["landed"]):
			b["landed"] = true
			if i < 8:
				pop(Vector3(holder.global_position.x, GROUND_Y + 0.2, holder.global_position.z), Vector3.UP, "kael", 8, 1.5, 0.65)
		var tr: Array = b["trail"]
		if t < land_t + 0.22:
			_push_trail(tr, holder.global_position + Vector3(0, 0.55 * s, 0), 10)
		elif not tr.is_empty():
			tr.pop_back()
		_ribbon(b["im"] as ImmediateMesh, tr, 0.28 * minf(s, 1.4), 0.05, 0)
		_sp((b["rib"] as MeshInstance3D).material_override, "alpha", dis * 0.95)
	_shock_update(n["sw"] as Dictionary, t)
	_shock_update(n["sw2"] as Dictionary, t)
	var crown: MeshInstance3D = n["crown"]
	if t >= imp and t < imp + 0.45:
		var ck := (t - imp) / 0.45
		crown.visible = true
		var cr := lerpf(0.8, 3.2, _ease_out(ck))
		crown.scale = Vector3(cr, lerpf(1.15, 0.2, ck), cr)
		crown.position.y = GROUND_Y
		_sp(crown.material_override, "alpha", 1.0 - smoothstep(0.2, 1.0, ck))
	else:
		crown.visible = false
	(n["motes"] as CPUParticles3D).emitting = t < imp - 0.05
	(n["motes"] as CPUParticles3D).global_position = base + Vector3(0, 0.2, 0)
	var col: MeshInstance3D = n["col"]
	var ca := (1.0 - _sat((t - imp) / 0.42)) if t >= imp else 0.0
	_sp(col.material_override, "alpha", ca * 0.85)
	_sp(col.material_override, "scroll", t * 22.0)
	col.scale = Vector3(lerpf(0.75, 1.45, _sat((t - imp) / 0.4)), 4.6, lerpf(0.75, 1.45, _sat((t - imp) / 0.4)))
	if t >= imp and not bool(rig["boom"]):
		rig["boom"] = true
		rig["flash_boost"] = 5.5
		_parts(root, {"amount": 48, "life": 0.85, "dir": Vector3.UP, "spread": 75.0, "vmin": 3.5, "vmax": 9.5, "grav": Vector3(0, -9.5, 0),
			"damp": 1.4, "size_min": 0.1, "size_max": 0.18, "core": pal["b"], "tint": pal["a"], "pos": base + Vector3(0, 0.25, 0)})
		_parts(root, {"amount": 20, "life": 0.6, "dir": Vector3.UP, "spread": 55.0, "vmin": 5.0, "vmax": 10.5, "grav": Vector3(0, -10, 0),
			"size_min": 0.55, "size_max": 1.0, "core": pal["b"], "tint": pal["a"], "pos": base + Vector3(0, 0.25, 0), "streak": true})
		add_scorch(base, 3.2, "kael", 5.0, 12.0)
	_lp(rig, base + Vector3(0, 1.4 if t < imp else 0.8, 0))

# ================================================================== GRAVITY CRUSH - inward pull streaks, heavy hex press, radial cracks & floating motes at 3.4 m

func _b_gravity(inst: Dictionary, rig: Dictionary) -> void:
	var root: Node3D = rig["root"]
	var pal: Dictionary = rig["pal"]
	var n: Dictionary = rig["n"]
	var imp: float = inst["impact"]
	n["field"] = _ground_plane(root, Vector2(8.0, 8.0), _ground_mat(pal, 1.2, {"radius": 0.85, "ring_w": 0.05, "ticks": 32.0, "inner_rings": 4.0, "fill": 0.12, "spokes": 12.0}))
	n["inward"] = _ground_plane(root, Vector2(7.8, 7.8), _ground_mat(pal, 1.3, {"radius": 0.85, "ring_w": 0.055, "ticks": 12.0}), GROUND_Y + 0.01)
	var slab := _ground_plane(root, Vector2(7.6, 7.6), _ground_mat(pal, 1.35, {"radius": 0.84, "ring_w": 0.065, "ticks": 24.0, "fill": 0.22, "spokes": 6.0}), 3.2)
	n["slab"] = slab
	var curtain := _mi(root, _open_cylinder(6), _glow(pal, 1.15, {"profile": 1, "core_width": 0.25, "steps": 3.0, "rim_outline": 0.45}), Vector3(0, 2.1, 0))
	curtain.scale = Vector3(3.2, 1.05, 3.2)
	n["curtain"] = curtain
	var beams := _mi(root, _open_cylinder(6), _glow(pal, 0.75, {"profile": 0, "core_width": 0.2, "steps": 3.0, "crackle": 0.55}), Vector3(0, GROUND_Y, 0))
	beams.scale = Vector3(3.3, 3.2, 3.3)
	n["beams"] = beams
	n["crown"] = _mi(root, _spike_crown(12, 0.28, 0.35), _glow(pal, 1.4, {"profile": 1, "core_width": 0.35, "steps": 3.0, "rim_outline": 0.4}))
	(n["crown"] as MeshInstance3D).visible = false
	n["sw"] = _shock_make(root, pal, 3.4, 0.8, 0.44, 0.85, 6, imp, 1.55, 6.0)
	n["sw2"] = _shock_make(root, pal, 2.2, 0.4, 0.34, 0.45, 6, imp + 0.06, 1.3)
	n["debris"] = _parts(root, {"amount": 40, "life": 0.85, "one_shot": false, "emit": "ring", "emit_r": 3.1, "dir": Vector3.DOWN, "spread": 25.0, "vmin": 0.6, "vmax": 1.8,
		"radial": -3.5, "grav": Vector3(0, -3.5, 0), "size_min": 0.1, "size_max": 0.17, "core": pal["b"], "tint": pal["a"], "pos": root.global_position + Vector3(0, 2.6, 0)})
	n["instreaks"] = _parts(root, {"amount": 22, "life": 0.45, "one_shot": false, "emit": "ring", "emit_r": 3.4, "dir": Vector3.DOWN, "spread": 20.0, "vmin": 0.5, "vmax": 1.5,
		"radial": -14.0, "grav": Vector3(0, -2.0, 0), "size_min": 0.45, "size_max": 0.85, "core": pal["b"], "tint": pal["a"], "pos": root.global_position + Vector3(0, 0.6, 0), "streak": true})

func _u_gravity(inst: Dictionary, rig: Dictionary, _dt: float) -> void:
	var n: Dictionary = rig["n"]
	var root: Node3D = rig["root"]
	var pal: Dictionary = rig["pal"]
	var t: float = inst["t"]
	var imp: float = inst["impact"]
	if t < imp:
		_follow(inst, rig)
	var base := root.global_position
	var k := _sat(t / imp)
	var field: MeshInstance3D = n["field"]
	_sp(field.material_override, "spin", t * 0.6)
	_sp(field.material_override, "inner_phase", -t * 1.1)
	_sp(field.material_override, "fill", lerpf(0.08, 0.38, k))
	_sp(field.material_override, "alpha", (0.35 + 0.65 * k) if t < imp else 0.85 * (1.0 - smoothstep(imp, imp + 1.25, t)))
	var inw: MeshInstance3D = n["inward"]
	var iph := fposmod(t, 0.4) / 0.4
	inw.visible = t < imp
	_sp(inw.material_override, "radius", lerpf(0.86, 0.2, iph))
	_sp(inw.material_override, "spin", -t * 1.4)
	_sp(inw.material_override, "alpha", sin(iph * PI) * (0.4 + 0.6 * k))
	var beams: MeshInstance3D = n["beams"]
	beams.visible = t < imp + 0.05
	var br := lerpf(3.3, 2.75, k)
	beams.scale = Vector3(br, 3.2, br)
	_sp(beams.material_override, "alpha", (0.15 + 0.35 * k) * (1.0 - smoothstep(imp - 0.05, imp + 0.05, t)))
	_sp(beams.material_override, "scroll", -t * 16.0)
	var slab: MeshInstance3D = n["slab"]
	var curtain: MeshInstance3D = n["curtain"]
	var kp := _sat((t - (imp - 0.45)) / 0.45)
	var y := lerpf(3.2, 0.1, pow(kp, 2.4))
	var sa := smoothstep(0.2, 0.65, t) * (1.0 - smoothstep(imp, imp + 0.32, t))
	slab.position.y = y
	_sp(slab.material_override, "alpha", sa)
	_sp(slab.material_override, "spin", t * 1.4)
	var ch := minf(1.1, y)
	curtain.scale = Vector3(3.2, maxf(ch, 0.06), 3.2)
	curtain.position.y = y - ch
	_sp(curtain.material_override, "alpha", sa)
	_sp(curtain.material_override, "scroll", t * 16.0)
	_shock_update(n["sw"] as Dictionary, t)
	_shock_update(n["sw2"] as Dictionary, t)
	var crown: MeshInstance3D = n["crown"]
	if t >= imp and t < imp + 0.46:
		var ck := (t - imp) / 0.46
		crown.visible = true
		var cr := lerpf(0.9, 3.35, _ease_out(ck))
		crown.scale = Vector3(cr, lerpf(1.9, 0.25, ck), cr)
		crown.position.y = GROUND_Y
		_sp(crown.material_override, "alpha", 1.0 - smoothstep(0.22, 1.0, ck))
	else:
		crown.visible = false
	var d: CPUParticles3D = n["debris"]
	d.emitting = t < imp - 0.05
	d.global_position = base + Vector3(0, 2.6, 0)
	var ins: CPUParticles3D = n["instreaks"]
	ins.emitting = t < imp - 0.05
	ins.global_position = base + Vector3(0, 0.6, 0)
	if t >= imp and not bool(rig["boom"]):
		rig["boom"] = true
		rig["flash_boost"] = 5.0
		_parts(root, {"amount": 44, "life": 0.75, "dir": Vector3.UP, "spread": 80.0, "vmin": 2.8, "vmax": 8.5, "grav": Vector3(0, -9, 0),
			"size_min": 0.1, "size_max": 0.17, "core": pal["b"], "tint": pal["a"], "pos": base + Vector3(0, 0.25, 0), "emit": "ring", "emit_r": 2.4})
		_parts(root, {"amount": 28, "life": 1.25, "dir": Vector3.UP, "spread": 35.0, "vmin": 0.6, "vmax": 1.9, "grav": Vector3(0, 0.85, 0),
			"damp": 1.8, "size_min": 0.1, "size_max": 0.16, "core": pal["b"], "tint": pal["a"], "pos": base + Vector3(0, 0.2, 0), "emit": "disc", "emit_r": 2.8, "shape": 1})
		add_scorch(base, 3.4, "corrupt", 5.5, 6.0)
	_lp(rig, base + Vector3(0, 1.2 if t < imp else 0.7, 0))

# ================================================================== VOID ORB - dark core + multi-ring spiral accretion, inflow streaks, implosion beat + ember field

func _b_void(inst: Dictionary, rig: Dictionary) -> void:
	var root: Node3D = rig["root"]
	var pal: Dictionary = rig["pal"]
	var n: Dictionary = rig["n"]
	var imp: float = inst["impact"]
	root.global_position = Vector3.ZERO
	var orb := Node3D.new()
	root.add_child(orb)
	n["orb"] = orb
	var sm := SphereMesh.new()
	sm.radius = 0.5
	sm.height = 1.0
	sm.radial_segments = 20
	sm.rings = 10
	var core_mat := _mat("res://assets/shaders/fx_core.gdshader", {"rim_tint": pal["a"], "rim_energy": 2.6, "rim_pow": 1.45, "swirl": 1.2})
	n["core_mat"] = core_mat
	n["core"] = _mi(orb, sm, core_mat)
	var tilt := Node3D.new()
	orb.add_child(tilt)
	tilt.rotation.x = 0.34
	var disc := Node3D.new()
	tilt.add_child(disc)
	n["disc"] = disc
	n["disc_mat"] = _glow(pal, 1.75, {"head": 1.0, "trail": 0.85, "core_width": 0.5, "crackle": 0.45, "rim_outline": 0.45})
	_mi(disc, _arc_sheet(0.68, 1.55, 0.0, TAU - 0.01, 32), n["disc_mat"] as Material)
	for j in 3:
		var arm := _mi(disc, _arc_sheet(0.55, 1.85, 0.0, 2.1, 18), _glow(pal, 1.4, {"head": 1.0, "trail": 0.75, "reverse": 1.0}))
		arm.rotation.y = TAU * float(j) / 3.0
		arm.position.y = 0.04 * float(j - 1)
	var tilt2 := Node3D.new()
	orb.add_child(tilt2)
	tilt2.rotation = Vector3(-0.48, 0.0, 0.42)
	var disc2 := Node3D.new()
	tilt2.add_child(disc2)
	n["disc2"] = disc2
	n["disc2_mat"] = _glow(pal, 1.5, {"head": 1.0, "trail": 0.8, "core_width": 0.45, "rim_outline": 0.45})
	_mi(disc2, _arc_sheet(0.58, 1.18, 0.0, TAU - 0.01, 28), n["disc2_mat"] as Material)
	n["imp_star"] = _glint_quad(orb, pal["b"] as Color, 0.9, 4, 2.0)
	(n["imp_star"] as MeshInstance3D).visible = false
	var im := ImmediateMesh.new()
	n["trail_im"] = im
	n["trail_mat"] = _glow(pal, 1.55, {"core_width": 0.4, "rim_outline": 0.7})
	_mi(root, im, n["trail_mat"] as Material)
	n["trail"] = []
	n["pull"] = _ground_plane(root, Vector2(8.2, 8.2), _ground_mat(pal, 1.35, {"radius": 0.878, "ring_w": 0.045, "ticks": 28.0, "inner_rings": 3.0, "fill": 0.1, "spokes": 10.0}))
	(n["pull"] as MeshInstance3D).visible = false
	n["shadow"] = _ground_plane(root, Vector2(3.0, 3.0), _ground_mat(pal, 1.15, {"radius": 0.52, "ring_w": 0.12, "fill": 0.55}))
	var tn := Node3D.new()
	root.add_child(tn)
	tn.global_position = Vector3(inst["target"].x, 0.0, inst["target"].z)
	n["crown"] = _mi(tn, _spike_crown(14, 0.3, 0.38), _glow(pal, 1.9, {"profile": 1, "core_width": 0.5, "steps": 3.0, "rim_outline": 0.85}))
	(n["crown"] as MeshInstance3D).visible = false
	n["sw"] = _shock_make(tn, pal, 3.6, 0.8, 0.46, 0.9, 28, imp, 1.95, 10.0)
	n["sw2"] = _shock_make(tn, pal, 2.3, 0.4, 0.34, 0.5, 20, imp + 0.06, 1.5)
	var hq := QuadMesh.new()
	hq.size = Vector2(1.0, 1.0)
	var halo := _mi(orb, hq, _mat("res://assets/shaders/fx_particle.gdshader", {"shape": 2, "billboard": true, "energy": 1.15, "tint": pal["a"]}))
	halo.scale = Vector3(3.4, 3.4, 3.4)
	n["halo"] = halo
	n["inflow"] = _parts(root, {"amount": 40, "life": 0.55, "one_shot": false, "emitting": false, "emit": "sphere", "emit_r": 2.8, "vmin": 0.0, "vmax": 0.5, "radial": -15.0, "grav": Vector3.ZERO,
		"size_min": 0.09, "size_max": 0.14, "core": pal["b"], "tint": pal["a"], "pos": Vector3.ZERO})
	n["instreaks"] = _parts(root, {"amount": 22, "life": 0.4, "one_shot": false, "emitting": false, "emit": "sphere", "emit_r": 3.2, "vmin": 0.0, "vmax": 0.4, "radial": -19.0, "grav": Vector3.ZERO,
		"size_min": 0.45, "size_max": 0.85, "core": pal["b"], "tint": pal["a"], "pos": Vector3.ZERO, "streak": true})
	n["arr_t"] = -1.0

func _u_void(inst: Dictionary, rig: Dictionary, _dt: float) -> void:
	var n: Dictionary = rig["n"]
	var pal: Dictionary = rig["pal"]
	var t: float = inst["t"]
	var fps: float = inst["fps"]
	var imp: float = inst["impact"]
	var o: Vector3 = inst["origin"]
	var tgt: Vector3 = inst["target"]
	var pb := _p_at(inst["p"] as Array, t * fps)
	var pos := o.lerp(tgt, pb)
	pos.y = lerpf(0.9, 1.25, _sat(pb))
	var orb: Node3D = n["orb"]
	var arrived := pb >= 0.97
	if arrived and float(n["arr_t"]) < 0.0:
		n["arr_t"] = t
	var arr_t: float = n["arr_t"]
	var pulling := arrived and t < imp
	var s := 0.72
	if arrived:
		s = lerpf(0.72, 1.18, _sat((t - arr_t) / maxf(imp - arr_t, 0.1)))
	var cl := _sat((t - (imp - 0.22)) / 0.22)
	s *= (1.0 - _ease_in(cl) * 0.88)
	orb.visible = t < imp + 0.04
	orb.global_position = pos
	orb.scale = Vector3.ONE * s
	_sp(n["core_mat"] as Material, "flash", _ease_in(cl))
	(n["disc"] as Node3D).rotation.y = t * (9.5 + 8.0 * cl)
	(n["disc2"] as Node3D).rotation.y = -t * (11.0 + 9.0 * cl)
	_sp(n["disc_mat"] as Material, "alpha", 0.8 if not arrived else 1.0)
	_sp(n["disc_mat"] as Material, "scroll", t * 18.0)
	_sp(n["disc2_mat"] as Material, "alpha", 0.75 if not arrived else 0.95)
	var istar: MeshInstance3D = n["imp_star"]
	istar.visible = cl > 0.08 and t < imp + 0.04
	istar.scale = Vector3.ONE * lerpf(0.3, 2.2, sin(cl * PI))
	var tr: Array = n["trail"]
	if pb < 0.97 and t < imp:
		_push_trail(tr, pos, 18)
	elif not tr.is_empty():
		tr.pop_back()
	_ribbon(n["trail_im"] as ImmediateMesh, tr, 0.45, 0.07, 0)
	var pull: MeshInstance3D = n["pull"]
	var kp := 0.0
	if arrived:
		kp = _sat((t - arr_t) / maxf(imp - arr_t, 0.1))
	pull.visible = arrived
	pull.global_position = Vector3(tgt.x, GROUND_Y, tgt.z)
	_sp(pull.material_override, "inner_phase", -t * 1.8)
	_sp(pull.material_override, "spin", t * 0.9)
	_sp(pull.material_override, "alpha", (0.25 + 0.65 * kp) if t < imp else 0.75 * (1.0 - smoothstep(imp, imp + 0.95, t)))
	var sh: MeshInstance3D = n["shadow"]
	sh.visible = t < imp
	sh.global_position = Vector3(pos.x, GROUND_Y + 0.01, pos.z)
	_sp(sh.material_override, "alpha", 0.85)
	var inflow: CPUParticles3D = n["inflow"]
	inflow.emitting = pulling and t < imp - 0.12
	inflow.global_position = pos
	var ins: CPUParticles3D = n["instreaks"]
	ins.emitting = inflow.emitting
	ins.global_position = pos
	_shock_update(n["sw"] as Dictionary, t)
	_shock_update(n["sw2"] as Dictionary, t)
	var crown: MeshInstance3D = n["crown"]
	if t >= imp and t < imp + 0.48:
		var ck := (t - imp) / 0.48
		crown.visible = true
		var cr := lerpf(0.8, 3.55, _ease_out(ck))
		crown.scale = Vector3(cr, lerpf(2.0, 0.25, ck), cr)
		crown.position.y = GROUND_Y
		_sp(crown.material_override, "alpha", 1.0 - smoothstep(0.22, 1.0, ck))
	else:
		crown.visible = false
	if t >= imp and not bool(rig["boom"]):
		rig["boom"] = true
		rig["flash_boost"] = 6.0
		_parts(rig["root"] as Node3D, {"amount": 48, "life": 0.82, "dir": Vector3.UP, "spread": 85.0, "vmin": 3.2, "vmax": 9.5, "grav": Vector3(0, -8, 0),
			"size_min": 0.1, "size_max": 0.18, "core": pal["b"], "tint": pal["a"], "pos": tgt + Vector3(0, 1.0, 0)})
		_parts(rig["root"] as Node3D, {"amount": 20, "life": 0.55, "dir": Vector3.UP, "spread": 75.0, "vmin": 5.0, "vmax": 10.5, "grav": Vector3(0, -7, 0),
			"size_min": 0.5, "size_max": 0.95, "core": pal["b"], "tint": pal["a"], "pos": tgt + Vector3(0, 1.0, 0), "streak": true})
		_parts(rig["root"] as Node3D, {"amount": 28, "life": 1.15, "dir": Vector3.UP, "spread": 40.0, "vmin": 0.4, "vmax": 1.6, "grav": Vector3(0, 0.5, 0),
			"damp": 1.6, "size_min": 0.09, "size_max": 0.15, "core": pal["b"], "tint": pal["a"], "pos": tgt + Vector3(0, 0.2, 0), "emit": "disc", "emit_r": 2.9, "shape": 1})
		add_scorch(tgt, 3.5, "corrupt", 6.0, 10.0)
	_lp(rig, pos)

# ================================================================== SWORD BOOMERANG - spinning crossed swords, motion ring, glints + catch burst

func _b_boomerang(inst: Dictionary, rig: Dictionary) -> void:
	var root: Node3D = rig["root"]
	var pal: Dictionary = rig["pal"]
	var n: Dictionary = rig["n"]
	root.global_position = Vector3.ZERO
	var holder := Node3D.new()
	root.add_child(holder)
	n["holder"] = holder
	var spin := Node3D.new()
	holder.add_child(spin)
	spin.rotation.x = 0.22
	n["spin"] = spin
	for i in 2:
		var swd := _mi(spin, _sword_mesh(1.8, 0.26), _glow(pal, 2.0, {"profile": 0, "core_width": 0.5, "rim_outline": 0.9}))
		swd.rotation = Vector3(0.0, TAU * float(i) / 4.0, PI * 0.5)
	n["ring_spin"] = _mi(spin, _arc_sheet(0.72, 1.15, 0.0, TAU - 0.01, 26), _glow(pal, 1.35, {"head": 1.0, "trail": 0.75, "crackle": 0.4, "rim_outline": 0.4}))
	n["glint"] = _glint_quad(holder, pal["b"] as Color, 0.65, 4, 1.8)
	var im := ImmediateMesh.new()
	n["im"] = im
	_mi(root, im, _glow(pal, 1.45, {"core_width": 0.4, "rim_outline": 0.7}))
	n["trail"] = []
	n["shadow"] = _ground_plane(root, Vector2(2.6, 2.6), _ground_mat(pal, 1.15, {"radius": 0.5, "ring_w": 0.12, "fill": 0.55, "ticks": 12.0}))
	n["sparks"] = _parts(root, {"amount": 28, "life": 0.42, "one_shot": false, "vmin": 0.8, "vmax": 2.4, "grav": Vector3(0, -1.5, 0),
		"size_min": 0.08, "size_max": 0.14, "core": pal["b"], "tint": pal["a"], "pos": Vector3.ZERO})
	n["turned"] = false
	n["caught"] = false

func _u_boomerang(inst: Dictionary, rig: Dictionary, _dt: float) -> void:
	var n: Dictionary = rig["n"]
	var t: float = inst["t"]
	var fps: float = inst["fps"]
	var o: Vector3 = inst["origin"]
	var tgt: Vector3 = inst["target"]
	var pb := _p_at(inst["p"] as Array, t * fps)
	var pos := o.lerp(tgt, pb)
	var bdir := tgt - o
	bdir.y = 0.0
	bdir = bdir.normalized() if bdir.length() > 0.01 else Vector3(0, 0, -1)
	var out_phase := 1.0 if t * fps <= 16.0 else -1.0
	pos += bdir.cross(Vector3.UP) * 1.35 * sin(pb * PI) * out_phase
	pos.y = 1.05
	var holder: Node3D = n["holder"]
	holder.scale = Vector3(1.25, 1.25, 1.25)
	holder.global_position = pos
	(n["spin"] as Node3D).rotation.y = -t * 24.0
	_sp((n["ring_spin"] as MeshInstance3D).material_override, "scroll", t * 20.0)
	var gl: MeshInstance3D = n["glint"]
	gl.scale = Vector3.ONE * (0.45 + 0.9 * pow(absf(sin(t * 24.0)), 3.0))
	var alive := pb > 0.012 or t < 0.2
	holder.visible = alive
	var tr: Array = n["trail"]
	if alive:
		_push_trail(tr, pos, 22)
	elif not tr.is_empty():
		tr.pop_back()
	_ribbon(n["im"] as ImmediateMesh, tr, 0.55, 0.07, 0)
	var sh: MeshInstance3D = n["shadow"]
	sh.visible = alive
	sh.global_position = Vector3(pos.x, GROUND_Y, pos.z)
	_sp(sh.material_override, "spin", -t * 8.0)
	var sp: CPUParticles3D = n["sparks"]
	sp.global_position = pos
	sp.emitting = alive
	if pb >= 0.985 and not bool(n["turned"]):
		n["turned"] = true
		if inst.has("wall_n") and (inst["wall_n"] as Vector3).length() > 0.1:
			wall_splash(inst.get("wall_pt", tgt) as Vector3, inst["wall_n"] as Vector3, "kael")
		else:
			pop(tgt + Vector3(0, 0.9, 0), Vector3.UP, "kael", 14, 2.4, 0.9)
	if t * fps > 22.0 and pb <= 0.045 and not bool(n["caught"]):
		n["caught"] = true
		pop(o + Vector3(0, 1.0, 0), Vector3.UP, "kael", 14, 2.5, 0.85)
	_lp(rig, pos)

# ================================================================== ENERGY WAVE - layered blade crescent, echo ribs, ground cracks, side spray, wall-aware

func _b_wave(inst: Dictionary, rig: Dictionary) -> void:
	var root: Node3D = rig["root"]
	var pal: Dictionary = rig["pal"]
	var n: Dictionary = rig["n"]
	root.global_position = Vector3.ZERO
	n["m_lead"] = _glow(pal, 1.5, {"profile": 2, "end_fade": 0.25, "crackle": 0.5, "core_width": 0.35, "rim_outline": 0.5})
	n["m_wing"] = _glow(pal, 1.35, {"profile": 0, "end_fade": 0.3, "crackle": 0.35, "core_width": 0.4, "rim_outline": 0.45})
	n["m_echo1"] = _glow(pal, 0.85, {"profile": 1, "end_fade": 0.35, "crackle": 0.45, "dither_amt": 0.9, "steps": 3.0})
	n["m_echo2"] = _glow(pal, 0.5, {"profile": 1, "end_fade": 0.4, "crackle": 0.5, "dither_amt": 0.95, "steps": 3.0})
	var lead := Node3D.new()
	root.add_child(lead)
	var wall_m := _mi(lead, _wall_arc(2.0, 1.05, 1.2, 24), n["m_lead"] as Material)
	wall_m.rotation.x = -0.18
	_mi(lead, _arc_sheet(1.7, 2.38, -1.05, 1.05, 24), n["m_wing"] as Material, Vector3(0.0, 0.65, 0.0))
	n["lead"] = lead
	var echoes: Array = []
	for i in 2:
		var ec := Node3D.new()
		root.add_child(ec)
		_mi(ec, _wall_arc(1.85 - 0.15 * float(i), 0.92, 0.95 - 0.2 * float(i), 20), n["m_echo1" if i == 0 else "m_echo2"] as Material)
		echoes.append(ec)
	n["echoes"] = echoes
	var im := ImmediateMesh.new()
	n["im"] = im
	n["m3"] = _glow(pal, 1.35, {"core_width": 0.4, "crackle": 0.75, "glitch": 0.5, "rim_outline": 0.7})
	_mi(root, im, n["m3"] as Material)
	n["trail"] = []
	n["charge"] = _ground_plane(root, Vector2(3.6, 3.6), _ground_mat(pal, 1.5, {"radius": 0.55, "ring_w": 0.09, "ticks": 16.0, "fill": 0.22, "spokes": 6.0}))
	n["sparks"] = _parts(root, {"amount": 36, "life": 0.48, "one_shot": false, "spread": 75.0, "vmin": 1.6, "vmax": 4.8, "grav": Vector3(0, -3.5, 0),
		"size_min": 0.09, "size_max": 0.16, "core": pal["b"], "tint": pal["a"], "pos": Vector3.ZERO})
	n["streaks"] = _parts(root, {"amount": 16, "life": 0.35, "one_shot": false, "spread": 65.0, "vmin": 3.5, "vmax": 7.5, "grav": Vector3(0, -4, 0),
		"size_min": 0.4, "size_max": 0.7, "core": pal["b"], "tint": pal["a"], "pos": Vector3.ZERO, "streak": true})
	n["ended"] = false
	n["scorch_mid"] = false

func _u_wave(inst: Dictionary, rig: Dictionary, _dt: float) -> void:
	var n: Dictionary = rig["n"]
	var t: float = inst["t"]
	var fps: float = inst["fps"]
	var frame_f := t * fps
	var o: Vector3 = inst["origin"]
	var tgt: Vector3 = inst["target"]
	var pb := _p_at(inst["p"] as Array, frame_f)
	var fwd := tgt - o
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length() > 0.01 else Vector3(0, 0, -1)
	var wp := o.lerp(tgt, pb)
	var grow := _sat(t / 0.65)
	var endk := _sat((frame_f - 38.0) / 16.0)
	var lead: Node3D = n["lead"]
	var s0 := 0.42 + 0.58 * grow
	lead.global_position = wp + fwd * 0.7 - fwd * 1.95 * s0
	lead.rotation.y = _yaw(fwd)
	lead.scale = Vector3(s0, (0.4 + 0.6 * grow) * (1.0 - endk), s0)
	var echoes: Array = n["echoes"]
	for i in echoes.size():
		var ec: Node3D = echoes[i]
		var lag := 1.4 * float(i + 1)
		var si := (0.86 - 0.14 * float(i)) * s0
		ec.global_position = wp + fwd * 0.7 - fwd * 1.95 * si - fwd * lag
		ec.rotation.y = _yaw(fwd)
		ec.scale = Vector3(si, (0.35 + 0.65 * grow) * (1.0 - endk), si)
	var a := 1.0 - endk * endk
	for k in ["m_lead", "m_wing", "m_echo1", "m_echo2", "m3"]:
		_sp(n[k] as Material, "alpha", a)
		_sp(n[k] as Material, "scroll", t * 18.0)
	var tr: Array = n["trail"]
	if frame_f > 12.0 and endk < 1.0:
		_push_trail(tr, wp + Vector3(0, GROUND_Y + 0.02, 0) + fwd * 0.5, 32)
	elif not tr.is_empty():
		tr.pop_back()
	_ribbon(n["im"] as ImmediateMesh, tr, 1.35, 0.35, 2)
	var ch: MeshInstance3D = n["charge"]
	ch.global_position = Vector3(o.x, GROUND_Y, o.z) + fwd * 0.9
	_sp(ch.material_override, "spin", t * 3.5)
	_sp(ch.material_override, "radius", lerpf(0.9, 0.35, grow))
	_sp(ch.material_override, "alpha", 1.0 - smoothstep(0.55, 0.85, t))
	var sp: CPUParticles3D = n["sparks"]
	sp.global_position = wp + fwd * 0.5 + Vector3(0, 0.45, 0)
	sp.emitting = frame_f > 10.0 and endk < 0.82
	var st: CPUParticles3D = n["streaks"]
	st.global_position = sp.global_position
	st.emitting = sp.emitting
	if pb >= 0.48 and not bool(n["scorch_mid"]):
		n["scorch_mid"] = true
		add_scorch(wp, 1.4, "kael", 3.0, 5.0)
	if pb >= 0.93 and not bool(n["ended"]):
		n["ended"] = true
		if inst.has("wall_n") and (inst["wall_n"] as Vector3).length() > 0.1:
			wall_splash(inst.get("wall_pt", tgt) as Vector3, inst["wall_n"] as Vector3, "kael")
		else:
			pop(tgt + Vector3(0, 0.5, 0), Vector3.UP, "kael", 20, 2.8, 1.15)
			add_scorch(tgt, 2.1, "kael", 3.5, 7.0)
	_lp(rig, wp + fwd * 0.5 + Vector3(0, 0.7, 0))

# ================================================================== HIT FLASH / SLAM - punchy 3-frame core flash, radial glints, fast ring, hang-time sparks

func _b_hit(inst: Dictionary, rig: Dictionary) -> void:
	var root: Node3D = rig["root"]
	var pal: Dictionary = rig["pal"]
	var n: Dictionary = rig["n"]
	var sz: float = float(inst.get("size", 1.0))
	root.global_position = (inst["origin"] as Vector3) + Vector3(0, 0.95, 0)
	var glints: Array = []
	for i in 6:
		var m := _mi(root, _cross_streak(0.32, 1.0), _mat("res://assets/shaders/fx_particle.gdshader", {"shape": 3, "billboard": false, "energy": 2.4, "tint": pal["b"] if i % 2 == 0 else pal["a"]}))
		m.rotation = Vector3(randf() * TAU, randf() * TAU, randf() * TAU)
		glints.append({"mesh": m, "len": (1.9 + randf() * 1.1) * sz})
	n["glints"] = glints
	n["sw"] = _shock_make(root, pal, 1.65 * sz, 0.25, 0.28, 0.48, 18, 0.0, 1.9, 6.0)
	(n["sw"] as Dictionary)["ring"].position.y = -0.95 + GROUND_Y
	(n["sw"] as Dictionary)["band"].position.y = -0.95 + GROUND_Y
	_parts(root, {"amount": 28, "life": 0.56, "dir": Vector3.UP, "spread": 180.0, "vmin": 3.0 * sz, "vmax": 7.5 * sz, "grav": Vector3(0, -4.5, 0),
		"damp": 3.2, "size_min": 0.16, "size_max": 0.26, "core": pal["b"], "tint": pal["a"], "pos": root.global_position, "energy": 2.1})
	_parts(root, {"amount": 10, "life": 0.36, "dir": Vector3.UP, "spread": 180.0, "vmin": 4.5 * sz, "vmax": 9.0 * sz, "grav": Vector3(0, -5, 0),
		"damp": 2.2, "size_min": 0.45 * sz, "size_max": 0.8 * sz, "core": pal["b"], "tint": pal["a"], "pos": root.global_position, "streak": true, "energy": 2.2})
	n["flash"] = _glint_quad(root, pal["b"] as Color, 0.68, 4, 2.0)
	n["core_d"] = _glint_quad(root, pal["b"] as Color, 0.65, 1, 2.1)
	rig["sz"] = sz
	rig["flash_boost"] = 2.8 * sz

func _u_hit(inst: Dictionary, rig: Dictionary, _dt: float) -> void:
	var n: Dictionary = rig["n"]
	var root: Node3D = rig["root"]
	var t: float = inst["t"]
	if str(inst.get("follow", "")) != "":
		root.global_position = (inst["origin"] as Vector3) + Vector3(0, 0.95, 0)
	var k := _sat(t / 0.26)
	for g in n["glints"] as Array:
		var d: Dictionary = g
		var m: MeshInstance3D = d["mesh"]
		var sc := float(d["len"]) * sin(k * PI)
		m.scale = Vector3(1.0, maxf(sc, 0.001), 1.0)
		m.visible = k < 1.0
	_shock_update(n["sw"] as Dictionary, t)
	var fl: MeshInstance3D = n["flash"]
	var cd: MeshInstance3D = n["core_d"]
	var fk := _sat(t / 0.16)
	var sz: float = float(rig["sz"])
	fl.visible = fk < 1.0
	fl.scale = Vector3.ONE * sz * lerpf(1.4, 0.25, fk)
	cd.visible = t < 0.12
	cd.scale = Vector3.ONE * sz * lerpf(1.2, 0.2, _sat(t / 0.12))
	_lp(rig, root.global_position)

func _b_slam(inst: Dictionary, rig: Dictionary) -> void:
	var root: Node3D = rig["root"]
	var pal: Dictionary = rig["pal"]
	var n: Dictionary = rig["n"]
	var red_pal := {"a": pal["a"], "b": Color("#ff7868")}
	n["sw"] = _shock_make(root, red_pal, 2.4, 0.45, 0.38, 0.8, 24, 0.0, 1.5, 8.0)
	n["sw2"] = _shock_make(root, red_pal, 1.35, 0.25, 0.24, 0.4, 16, 0.0, 1.3)
	n["crown"] = _mi(root, _spike_crown(10, 0.28, 0.3), _glow(red_pal, 1.4, {"profile": 1, "core_width": 0.25, "steps": 3.0, "rim_outline": 0.4}))
	n["glint"] = _glint_quad(root, Color("#ff7868"), 0.85, 4, 1.7)
	(n["glint"] as MeshInstance3D).position = Vector3(0.0, 0.55, 0.0)
	var p := root.global_position
	_parts(root, {"amount": 32, "life": 0.68, "dir": Vector3.UP, "spread": 70.0, "vmin": 3.2, "vmax": 8.5, "grav": Vector3(0, -9.5, 0),
		"damp": 1.4, "size_min": 0.11, "size_max": 0.19, "core": pal["b"], "tint": pal["a"], "pos": p + Vector3(0, 0.18, 0)})
	_parts(root, {"amount": 14, "life": 0.5, "dir": Vector3.UP, "spread": 55.0, "vmin": 4.5, "vmax": 9.5, "grav": Vector3(0, -10, 0),
		"size_min": 0.45, "size_max": 0.85, "core": pal["b"], "tint": pal["a"], "pos": p + Vector3(0, 0.18, 0), "streak": true})
	_parts(root, {"amount": 14, "life": 0.75, "dir": Vector3.UP, "spread": 60.0, "vmin": 0.6, "vmax": 1.8, "grav": Vector3(0, 0.4, 0),
		"damp": 1.8, "size_min": 0.09, "size_max": 0.15, "core": pal["b"], "tint": pal["a"], "pos": p + Vector3(0, 0.2, 0), "emit": "disc", "emit_r": 1.9})
	add_scorch(p, 2.0, "danger", 3.0, 8.0)
	rig["flash_boost"] = 3.5

func _u_slam(inst: Dictionary, rig: Dictionary, _dt: float) -> void:
	var n: Dictionary = rig["n"]
	var t: float = inst["t"]
	_shock_update(n["sw"] as Dictionary, t)
	_shock_update(n["sw2"] as Dictionary, t)
	var crown: MeshInstance3D = n["crown"]
	if t < 0.36:
		var ck := t / 0.36
		crown.visible = true
		var cr := lerpf(0.6, 2.3, _ease_out(ck))
		crown.scale = Vector3(cr, lerpf(1.5, 0.2, ck), cr)
		crown.position.y = GROUND_Y
		_sp(crown.material_override, "alpha", 1.0 - smoothstep(0.2, 1.0, ck))
	else:
		crown.visible = false
	var gl: MeshInstance3D = n["glint"]
	gl.visible = t < 0.18
	gl.scale = Vector3.ONE * lerpf(1.25, 0.15, _sat(t / 0.18))
	_lp(rig, (rig["root"] as Node3D).global_position + Vector3(0, 0.7, 0))

# ================================================================== LEVEL UP / SOUL

func _b_levelup(inst: Dictionary, rig: Dictionary) -> void:
	var root: Node3D = rig["root"]
	var pal: Dictionary = rig["pal"]
	var n: Dictionary = rig["n"]
	n["ring"] = _ground_plane(root, Vector2(5.2, 5.2), _ground_mat(pal, 1.45, {"radius": 0.3, "ring_w": 0.07, "ticks": 24.0, "inner_rings": 2.0, "fill": 0.14, "spokes": 8.0}))
	n["sw"] = _shock_make(root, pal, 2.6, 0.3, 0.42, 0.7, 24, 0.0, 1.8, 8.0)
	var bands: Array = []
	for i in 3:
		var b := _mi(root, _open_cylinder(24), _glow(pal, 1.75, {"profile": 1, "core_width": 0.55, "steps": 3.0, "rim_outline": 0.8}))
		b.scale = Vector3(1.0, 0.18, 1.0)
		bands.append(b)
	n["bands"] = bands
	var col := _mi(root, _open_cylinder(18), _glow(pal, 1.05, {"profile": 1, "core_width": 0.25, "steps": 3.0, "glitch": 0.88, "crackle": 0.8, "rim_outline": 0.55, "alpha": 0.0}))
	col.scale = Vector3(0.42, 3.8, 0.42)
	col.position.y = GROUND_Y
	n["col"] = col
	n["rise"] = _parts(root, {"amount": 40, "life": 1.35, "one_shot": false, "emit": "ring", "emit_r": 0.95, "dir": Vector3.UP, "spread": 16.0, "vmin": 1.4, "vmax": 2.8,
		"tang": 5.5, "grav": Vector3(0, 0.8, 0), "size_min": 0.1, "size_max": 0.17, "core": pal["b"], "tint": pal["a"], "pos": root.global_position + Vector3(0, 0.15, 0), "shape": 1})
	rig["flash_boost"] = 3.0

func _u_levelup(inst: Dictionary, rig: Dictionary, _dt: float) -> void:
	var n: Dictionary = rig["n"]
	var root: Node3D = rig["root"]
	var t: float = inst["t"]
	_follow(inst, rig)
	_shock_update(n["sw"] as Dictionary, t)
	var ring: MeshInstance3D = n["ring"]
	_sp(ring.material_override, "radius", lerpf(0.32, 0.84, _ease_out(t / 0.45)))
	_sp(ring.material_override, "spin", t * 1.1)
	_sp(ring.material_override, "inner_phase", -t * 1.0)
	_sp(ring.material_override, "alpha", smoothstep(0.0, 0.12, t) * (1.0 - smoothstep(2.3, 3.1, t)))
	var bands: Array = n["bands"]
	for i in bands.size():
		var b: MeshInstance3D = bands[i]
		var ph := fposmod(t - 0.24 * float(i), 1.15) / 1.15
		var live := t > 0.24 * float(i) and t < 2.65
		b.visible = live
		b.position.y = lerpf(0.1, 2.5, ph)
		_sp(b.material_override, "alpha", sin(ph * PI))
		b.scale = Vector3(lerpf(1.05, 0.72, ph), 0.18, lerpf(1.05, 0.72, ph))
	var col: MeshInstance3D = n["col"]
	var col_burst := smoothstep(0.0, 0.15, t) * (1.0 - smoothstep(0.35, 1.1, t)) * 0.32 + smoothstep(0.0, 0.25, t) * (1.0 - smoothstep(2.0, 3.0, t)) * 0.14
	_sp(col.material_override, "alpha", col_burst)
	_sp(col.material_override, "scroll", t * 14.0)
	var r: CPUParticles3D = n["rise"]
	r.global_position = root.global_position + Vector3(0, 0.15, 0)
	r.emitting = t < 2.25
	_lp(rig, root.global_position + Vector3(0, 1.3, 0))

func _b_soul(inst: Dictionary, rig: Dictionary) -> void:
	var root: Node3D = rig["root"]
	var pal: Dictionary = rig["pal"]
	var n: Dictionary = rig["n"]
	root.global_position = Vector3.ZERO
	var wisps: Array = []
	for i in 6:
		var im := ImmediateMesh.new()
		var m := _glow(pal, 1.55, {"core_width": 0.38, "rim_outline": 0.7, "glitch": 0.45})
		_mi(root, im, m)
		var head := _glint_quad(root, pal["a"] as Color, 0.38, 4, 2.1)
		wisps.append({"im": im, "mat": m, "head": head, "trail": [], "ph": TAU * float(i) / 6.0})
	n["wisps"] = wisps
	n["ring"] = _ground_plane(root, Vector2(4.4, 4.4), _ground_mat(pal, 1.25, {"radius": 0.65, "ring_w": 0.06, "ticks": 18.0, "inner_rings": 2.0}))
	var sn := Node3D.new()
	root.add_child(sn)
	sn.global_position = inst["origin"] as Vector3
	n["sw"] = _shock_make(sn, pal, 2.2, 0.3, 0.4, 0.5, 20, 0.0, 1.5)
	n["motes"] = _parts(root, {"amount": 32, "life": 1.6, "one_shot": false, "emit": "ring", "emit_r": 0.85, "dir": Vector3.UP, "spread": 24.0, "vmin": 0.6, "vmax": 1.45,
		"tang": 4.0, "grav": Vector3.ZERO, "size_min": 0.1, "size_max": 0.17, "core": pal["b"], "tint": pal["a"], "pos": inst["origin"] as Vector3, "shape": 1, "energy": 1.9})

func _u_soul(inst: Dictionary, rig: Dictionary, _dt: float) -> void:
	var n: Dictionary = rig["n"]
	var t: float = inst["t"]
	var o: Vector3 = inst["origin"]
	var fade := 1.0 - smoothstep(2.4, 3.1, t)
	_shock_update(n["sw"] as Dictionary, t)
	var wisps: Array = n["wisps"]
	for i in wisps.size():
		var w: Dictionary = wisps[i]
		var phi := float(w["ph"]) + t * 2.5
		var rad := 0.72 + 0.12 * t
		var y := 0.25 + t * (0.9 + 0.07 * float(i))
		var p := o + Vector3(cos(phi) * rad, y, sin(phi) * rad)
		var tr: Array = w["trail"]
		var head: MeshInstance3D = w["head"]
		if t < 2.6:
			_push_trail(tr, p, 16)
			head.visible = true
			head.global_position = p
			head.scale = Vector3.ONE * fade
		else:
			head.visible = false
			if not tr.is_empty():
				tr.pop_back()
		_ribbon(w["im"] as ImmediateMesh, tr, 0.18, 0.05, 0)
		_sp(w["mat"] as Material, "alpha", fade * smoothstep(0.0, 0.22, t))
		_sp(w["mat"] as Material, "scroll", t * 14.0)
	var ring: MeshInstance3D = n["ring"]
	ring.global_position = Vector3(o.x, GROUND_Y, o.z)
	_sp(ring.material_override, "spin", t * 0.7)
	_sp(ring.material_override, "alpha", fade * smoothstep(0.0, 0.22, t))
	(n["motes"] as CPUParticles3D).emitting = t < 2.4
	_lp(rig, o + Vector3(0, 1.0 + t * 0.4, 0))

# ================================================================== ENEMY TELEGRAPH - hatched danger zone, rising edge curtains, front wall & corner pylons (red lives here)

func make_telegraph(width: float, length: float) -> Node3D:
	var pal := {"a": DANGER, "b": Color("#ff6a5a")}
	var root := Node3D.new()
	root.name = "DangerTelegraph"
	add_child(root)
	var zone := _ground_plane(root, Vector2(width, length), _mat("res://assets/shaders/fx_ground.gdshader", {
		"shape": 1, "tint": pal["a"], "core_tint": pal["b"], "energy": 1.15, "fill": 1.0, "hatch": 10.0, "rect_aspect": length / width,
		"edge_x": 0.08, "edge_y": 0.055, "pulse": 9.0, "sweep": 0.0, "hatch_scroll": 2.2}), GROUND_Y + 0.01)
	# A dark-red underlay so the zone reads on bright snow (the glow alone adds light and vanishes).
	var under_m := StandardMaterial3D.new()
	under_m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	under_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	under_m.albedo_color = Color(0.32, 0.0, 0.02, 0.0)
	under_m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var under := _ground_plane(root, Vector2(width, length), under_m, GROUND_Y + 0.004)
	under.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.set_meta("under", under)
	var curtains: Array = []
	for sx in [-1.0, 1.0]:
		var wall_q := QuadMesh.new()
		wall_q.size = Vector2(length, 1.0)
		var c := _mi(root, wall_q, _glow(pal, 1.05, {"profile": 1, "core_width": 0.2, "steps": 8.0, "glitch": 0.0, "rim_outline": 0.45}))
		c.rotation.y = PI * 0.5
		curtains.append(c)
		c.set_meta("sx", sx)
	var fq := QuadMesh.new()
	fq.size = Vector2(width, 1.0)
	var front_wall := _mi(root, fq, _glow(pal, 1.15, {"profile": 1, "core_width": 0.22, "steps": 8.0, "glitch": 0.0, "rim_outline": 0.55}))
	var sweep_bar := _mi(root, fq, _glow(pal, 1.25, {"profile": 1, "core_width": 0.28, "steps": 8.0}))
	var pylons: Array = []
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var py := _mi(root, _open_cylinder(4), _glow(pal, 1.3, {"profile": 1, "core_width": 0.28, "steps": 8.0, "rim_outline": 0.55}))
			py.set_meta("sx", sx)
			py.set_meta("sz", sz)
			pylons.append(py)
	var l := _light(root, pal["a"] as Color, 0.0, 6.0)
	l.position = Vector3(0, 0.7, 0)
	root.set_meta("zone", zone)
	root.set_meta("curtains", curtains)
	root.set_meta("front_wall", front_wall)
	root.set_meta("sweep_bar", sweep_bar)
	root.set_meta("pylons", pylons)
	root.set_meta("light", l)
	root.set_meta("w", width)
	root.set_meta("l", length)
	root.visible = false
	return root

func set_telegraph(node: Node3D, active: bool, ramp: float) -> void:
	if not is_instance_valid(node):
		return
	node.visible = active
	if not active:
		return
	var zone: MeshInstance3D = node.get_meta("zone")
	var w: float = node.get_meta("w")
	var l: float = node.get_meta("l")
	var r := _sat(ramp)
	var warn := smoothstep(0.72, 1.0, r)
	var pre_pulse := 1.0 + 0.25 * warn * absf(sin(Time.get_ticks_msec() * 0.025))
	_sp(zone.material_override, "sweep", r)
	_sp(zone.material_override, "pulse", 8.0 + 26.0 * r)
	_sp(zone.material_override, "alpha", 0.42 + 0.33 * r)
	if node.has_meta("under"):
		var um := (node.get_meta("under") as MeshInstance3D).material_override as StandardMaterial3D
		um.albedo_color.a = 0.05 + 0.09 * r
	_sp(zone.material_override, "energy", (1.0 + 0.45 * r) * pre_pulse)
	var h := 0.07 + 0.1 * r   # a low rim on the ground marking; tall walls read as a debug volume
	var curtains: Array = node.get_meta("curtains")
	for c in curtains:
		var cm: MeshInstance3D = c
		var sx: float = cm.get_meta("sx")
		cm.scale = Vector3(1.0, h, 1.0)
		cm.position = Vector3(sx * w * 0.5, GROUND_Y + h * 0.5, 0.0)
		_sp(cm.material_override, "alpha", 0.12 + 0.14 * r)
		_sp(cm.material_override, "scroll", r * 14.0)
	var fw: MeshInstance3D = node.get_meta("front_wall")
	fw.scale = Vector3(1.0, h * 0.85, 1.0)
	fw.position = Vector3(0.0, GROUND_Y + h * 0.425, -l * 0.5)
	_sp(fw.material_override, "alpha", 0.12 + 0.14 * r)
	var sb: MeshInstance3D = node.get_meta("sweep_bar")
	var sb_h := 0.08 + 0.14 * r
	sb.scale = Vector3(1.0, sb_h, 1.0)
	sb.position = Vector3(0.0, GROUND_Y + sb_h * 0.5, lerpf(l * 0.5, -l * 0.5, r))
	_sp(sb.material_override, "alpha", 0.14 + 0.16 * r)
	var pylons: Array = node.get_meta("pylons")
	var py_h := 0.08 + 0.1 * r
	for py in pylons:
		var pm: MeshInstance3D = py
		var sx: float = pm.get_meta("sx")
		var sz: float = pm.get_meta("sz")
		pm.scale = Vector3(0.08, py_h * pre_pulse, 0.08)
		pm.position = Vector3(sx * w * 0.5, GROUND_Y, sz * l * 0.5)
		_sp(pm.material_override, "alpha", 0.0)
	var lt: OmniLight3D = node.get_meta("light")
	lt.light_energy = 0.15 + 0.35 * r
