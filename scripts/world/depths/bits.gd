extends RefCounted
## Small things the last country is made of that no kit has: snow that somebody has lain in, a tray with two cups, a wall of children's heights.

const Art := preload("res://scripts/world/aetherion/aetherion_art.gd")
const Chapter := preload("res://scripts/story/chapter.gd")
static var _snow: StandardMaterial3D

static func plain(c: Color, rough := 0.9, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m

static func snow() -> StandardMaterial3D:
	if _snow == null:
		_snow = plain(Color(0.62, 0.67, 0.78), 0.92)
		_snow.normal_enabled = true
		_snow.normal_texture = Art.scan("fresh_snow", "Normal")
		_snow.albedo_texture = Art.scan("fresh_snow", "BaseColor")
		_snow.uv1_triplanar = true
		_snow.uv1_world_triplanar = true
		_snow.uv1_scale = Vector3.ONE * 0.35
	return _snow

static func put(parent: Node, mesh: Mesh, p: Vector3, m: Material, s := Vector3.ONE, turn := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = p
	mi.rotation_degrees = turn
	mi.scale = s
	mi.set_meta("no_grain", true)
	mi.visibility_range_end = 90.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

## The shape a man leaves when he gets up out of snow: pressed down where he lay, pushed up all round. warm: 1 = he only just did.
static var _press: ArrayMesh
const LAY := [[0.0, -0.80, 0.0, -0.74, 0.135], [0.0, -0.52, 0.0, -0.12, 0.215], [0.0, -0.05, 0.0, 0.06, 0.185], [-0.24, -0.46, -0.43, -0.10, 0.075], [-0.43, -0.10, -0.47, 0.18, 0.065], [0.24, -0.46, 0.41, -0.12, 0.075], [0.41, -0.12, 0.50, 0.16, 0.065],
	[-0.10, 0.10, -0.15, 0.55, 0.115], [-0.15, 0.55, -0.17, 0.98, 0.085], [0.10, 0.10, 0.17, 0.54, 0.115], [0.17, 0.54, 0.21, 0.97, 0.085]]
static func _lie(p: Vector2) -> float:      # how far from him
	var d := 9.0
	for e in LAY:
		var a := Vector2(e[0], e[1])
		var ab := Vector2(e[2], e[3]) - a
		var u := clampf((p - a).dot(ab) / ab.length_squared(), 0.0, 1.0)
		var q: float = p.distance_to(a + ab * u) - float(e[4])
		var h := clampf(0.5 + 0.5 * (d - q) / 0.09, 0.0, 1.0)
		d = lerpf(d, q, h) - 0.09 * h * (1.0 - h)
	return d
static func press() -> ArrayMesh:
	if _press != null: return _press
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nx := 56
	var nz := 84
	var n := FastNoiseLite.new()
	n.frequency = 2.2
	for j in nz + 1:
		for i in nx + 1:
			var p := Vector2(-1.05 + 2.1 * i / nx, -1.5 + 3.0 * j / nz)
			var d := _lie(p) + n.get_noise_2d(p.x, p.y) * 0.03
			var y := 0.115 * exp(-pow(maxf(d, 0.0) / 0.26, 2.0))
			y = lerpf(0.012 + 0.012 * n.get_noise_2d(p.x * 3.0, p.y * 3.0), y, smoothstep(-0.07, 0.035, d))
			var e := maxf(absf(p.x) / 1.05, absf(p.y) / 1.5)
			y = lerpf(y, -0.03, smoothstep(0.86, 1.0, e))
			var c := smoothstep(-0.10, 0.02, d)
			st.set_color(Color(lerpf(0.42, 1.0, c), lerpf(0.50, 1.0, c), lerpf(0.68, 1.0, c)))
			st.set_uv(p)
			st.add_vertex(Vector3(p.x, y, p.y))
	for j in nz:
		for i in nx:
			var q := j * (nx + 1) + i
			for v in [q, q + 1, q + nx + 1, q + 1, q + nx + 2, q + nx + 1]: st.add_index(v)
	st.generate_normals()
	_press = st.commit()
	return _press
static var _pressed: StandardMaterial3D
static func hollow(parent: Node, p: Vector3, yaw: float, warm: float) -> Node3D:
	if _pressed == null:
		_pressed = snow().duplicate()
		_pressed.vertex_color_use_as_albedo = true
	var m := _pressed
	if warm > 0.0:
		m = _pressed.duplicate()
		m.albedo_color = m.albedo_color.lerp(Color(0.80, 0.68, 0.62), 0.5)
	return put(parent, press(), p, m, Vector3.ONE, Vector3(0, yaw, 0))

static func tray(parent: Node, p: Vector3) -> void:
	var box := BoxMesh.new()
	box.size = Vector3(0.56, 0.03, 0.36)
	put(parent, box, p + Vector3(0, 0.02, 0), plain(Color("#4a3526"), 0.6))
	var cup: ArrayMesh = Chapter.new().cup()
	for i in 2:
		put(parent, cup, p + Vector3(-0.13 + 0.26 * i, 0.035, 0.02 * i), plain(Color("#b8ac94"), 0.45), Vector3.ONE * 1.25)
	var tea := CylinderMesh.new()
	tea.top_radius = 0.043
	tea.bottom_radius = 0.043
	tea.height = 0.004
	put(parent, tea, p + Vector3(0.13, 0.115, 0.02), plain(Color("#3a1e0c"), 0.08))      # one is still wet

## Height marks, copied from memory, over and over. The later copies are wrong.
static func marks(parent: Node, p: Vector3, yaw: float) -> void:
	var h := Node3D.new()
	h.position = p
	h.rotation_degrees.y = yaw
	parent.add_child(h)
	var ink := plain(Color("#d8cdb4"), 0.9)
	var wood := plain(Color("#33271f"), 0.85)
	var box := BoxMesh.new()
	var rg := RandomNumberGenerator.new()
	rg.seed = 12
	for c in 6:
		var x := -2.2 + c * 0.88
		put(h, box, Vector3(x, 1.25, 0), wood, Vector3(0.34, 2.5, 0.07))
		var y := 0.55
		for i in 7:
			y += 0.16 + rg.randf_range(-0.02, 0.02) * (c + 1) * 1.6
			put(h, box, Vector3(x + 0.02 * c * rg.randf_range(-1, 1), y, 0.045), ink, Vector3(0.22 if i % 2 else 0.15, 0.014, 0.01), Vector3(0, 0, rg.randf_range(-2.0, 2.0) * c))

static func words(parent: Node, p: Vector3, yaw: float, text: String, size := 48, col := Color("#cbbfa6")) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = load("res://assets/fonts/Cinzel.ttf") if ResourceLoader.exists("res://assets/fonts/Cinzel.ttf") else null
	l.font_size = size
	l.pixel_size = 0.005
	l.modulate = col
	l.outline_size = 0
	l.shaded = true
	l.double_sided = false
	l.position = p
	l.rotation_degrees.y = yaw
	l.visibility_range_end = 60.0
	parent.add_child(l)
	return l
