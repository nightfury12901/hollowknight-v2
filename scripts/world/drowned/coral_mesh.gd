extends RefCounted
## Coral grown here: a stem that forks and forks again. "fan" keeps to one plane, as a sea fan does, across the current;
## "bush" goes every way. One metre tall; six kinds of each shape at most are ever made, and shared.
##   CoralMesh.scatter(parent, "fan", 0, [Transform3D, ...], Color, vis)

static var _mesh := {}
static var _mat := {}

static func mesh(shape: String, sort: int) -> ArrayMesh:
	var key := shape + str(sort)
	if _mesh.has(key):
		return _mesh[key]
	var rg := RandomNumberGenerator.new()
	rg.seed = 900 + sort * 17 + (0 if shape == "fan" else 5)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := [0]
	var todo := []
	if shape == "fan":
		for i in 3:
			todo.append([Vector3((i - 1) * 0.03, -0.05, 0), Vector3((i - 1) * 0.55 + rg.randf_range(-0.1, 0.1), 1, 0).normalized(), 0.026, 0.23, 0])
	else:
		for i in 8:
			var an := TAU * i / 8.0 + rg.randf()
			var out := rg.randf_range(0.25, 1.15)
			todo.append([Vector3(cos(an), 0, sin(an)) * 0.03 + Vector3.DOWN * 0.05, Vector3(cos(an) * out, 1, sin(an) * out).normalized(), 0.030, 0.24, 0])
	var deep := 6 if shape == "fan" else 4
	while not todo.is_empty():
		var e: Array = todo.pop_back()
		var p: Vector3 = e[0]
		var d: Vector3 = e[1]
		var w: float = e[2]
		var l: float = e[3] * rg.randf_range(0.8, 1.2)
		var lv: int = e[4]
		var side := Vector3(-d.y, d.x, 0) if shape == "fan" else d.cross(Vector3(rg.randfn(), rg.randfn(), rg.randfn())).normalized()
		var bend := side * rg.randf_range(-0.10, 0.10) * l
		var q := p + d * l + bend
		_twig(st, n, p, p + d * l * 0.5 + bend * 0.1, q, w, w * 0.74, float(lv) / deep, lv < 2)
		if lv + 1 >= deep:
			continue
		var kids := 2 if rg.randf() < (0.86 if shape == "fan" else 0.70) else 3
		for i in kids:
			var a := (float(i) / (kids - 1) - 0.5) * rg.randf_range(0.75, 1.25)
			var dd := (d * cos(a) + side * sin(a) + Vector3.UP * 0.16).normalized()
			if shape == "fan":
				dd.z = rg.randf_range(-0.07, 0.07)
			todo.append([q, dd.normalized(), w * 0.74, float(e[3]) * 0.79, lv + 1])
	st.generate_tangents()
	_mesh[key] = st.commit()
	return _mesh[key]

static func _twig(st: SurfaceTool, n: Array, a: Vector3, m: Vector3, b: Vector3, ra: float, rb: float, tip: float, thick: bool) -> void:
	var seg := 6 if thick else 4
	var d := (b - a).normalized()
	var x := d.cross(Vector3(0.31, 0.2, 0.93)).normalized()
	var y := d.cross(x)
	var base: int = n[0]
	var k := 0
	for e in [[a, ra, 0.0], [m, (ra + rb) * 0.5, 0.5], [b, rb, 1.0]]:
		for i in seg:
			var an := TAU * i / seg
			var o := x * cos(an) + y * sin(an)
			st.set_normal(o)
			st.set_uv(Vector2(float(i) / seg * 2.0, tip * 5.0 + e[2]))
			var c := clampf(tip + 0.16 * float(e[2]), 0.0, 1.0)
			st.set_color(Color(1, 1, 1).lerp(Color(1.0, 1.0, 1.0) * 0.45, 1.0 - c))
			st.add_vertex(e[0] + o * e[1])
			k += 1
	for r in 2:
		for i in seg:
			var j := (i + 1) % seg
			var q := base + r * seg
			for v in [q + i, q + seg + i, q + j, q + j, q + seg + i, q + seg + j]:
				st.add_index(v)
	n[0] = base + k

static func mat(c: Color) -> StandardMaterial3D:
	var key := c.to_html()
	if not _mat.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.vertex_color_use_as_albedo = true
		m.roughness = 0.78
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		var nt := NoiseTexture2D.new()
		nt.width = 128
		nt.height = 128
		nt.seamless = true
		nt.as_normal_map = true
		nt.bump_strength = 6.0
		var fn := FastNoiseLite.new()
		fn.frequency = 0.09
		nt.noise = fn
		m.normal_enabled = true
		m.normal_texture = nt
		m.uv1_scale = Vector3(2, 2, 2)
		m.backlight_enabled = true
		m.backlight = c * 0.35
		_mat[key] = m
	return _mat[key]

static func scatter(parent: Node, shape: String, sort: int, at: Array, c: Color, vis := 90.0) -> MultiMeshInstance3D:
	if at.is_empty():
		return null
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh(shape, sort)
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat(c)
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.visibility_range_end = vis
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.set_meta("no_grain", true)
	parent.add_child(mi)
	return mi
