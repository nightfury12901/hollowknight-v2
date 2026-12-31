extends Node3D
## Masonry and timber that a great body can go through: made of its own stones and planks, so that when it goes each of them
## goes. Standing, it is solid and stops the camera like any wall. Down, its pieces lie where they fell and hold nobody up.
##   stone(), plank(), iron()   put a piece in place (this node's own space)
##   solid(size, at)            what stands in the way while it is whole
##   crack(p, k)                struck and still standing: dust, and the pieces nearest shift
##   burst(p, dir, k, within)   it goes; pieces farther than `within` metres from p stay up
##   restore()                  whole again

static var _blocks: Array = []
static var _mats := {}
var g
var bits: Array = []           # {"n", "home", "half", "v", "spin", "floor", "hits", "wait", "down"}
var bodies: Array = []         # [StaticBody3D, keeps standing]
var whole := true
var solid_look := true         # false: may thin to a ghost when it stands between the lens and the fight
var t := 0.0
var floor_y := NAN             # a floor of its own, where the ground under it is not the land's

static func _block(i: int) -> ArrayMesh:      # a dressed stone with its corners knocked about
	if _blocks.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = 41
		for k in 7:
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var c := []
			for q in 8:
				c.append(Vector3(0.5 if q & 1 else -0.5, 0.5 if q & 2 else -0.5, 0.5 if q & 4 else -0.5) * Vector3(rng.randf_range(0.93, 1.0), rng.randf_range(0.93, 1.0), rng.randf_range(0.93, 1.0)))
			var hurt := rng.randi() % 8
			for f in [[0, 2, 3, 1], [4, 5, 7, 6], [0, 4, 6, 2], [1, 3, 7, 5], [2, 6, 7, 3], [0, 1, 5, 4]]:
				var mid := Vector3.ZERO
				for q in f:
					mid += c[q] * 0.25
				var inner := []
				for q in f:
					inner.append((c[q] as Vector3).lerp(mid, 0.14 if q != hurt else 0.42))
				var n := mid.normalized()
				for q in 4:
					inner[q] += n * 0.02
				for tri in [[inner[0], inner[1], inner[2]], [inner[0], inner[2], inner[3]]]:
					for v in tri:
						st.set_smooth_group(-1)
						st.set_color(Color(1, 1, 1))
						st.add_vertex(v)
				for q in 4:
					var w := (q + 1) % 4
					for v in [c[f[q]], c[f[w]], inner[w], c[f[q]], inner[w], inner[q]]:
						st.set_smooth_group(-1)
						st.set_color(Color(0.72, 0.70, 0.67))
						st.add_vertex(v)
			st.generate_normals()
			_blocks.append(st.commit())
	return _blocks[i % _blocks.size()]

static func mat(kind: String) -> Material:
	if _mats.has(kind):
		return _mats[kind]
	if kind in ["stone", "dark"]:
		var sm := ShaderMaterial.new()
		sm.shader = preload("res://assets/shaders/broken_stone.gdshader")
		var sp := "res://assets/megascans/surfaces/old_stone_wall/old_stone_wall_"
		if ResourceLoader.exists(sp + "Normal.jpg"):
			sm.set_shader_parameter("grain_alb", load(sp + "BaseColor.jpg"))
			sm.set_shader_parameter("grain_nrm", load(sp + "Normal.jpg"))
		sm.set_shader_parameter("base", Color("#a19b91") if kind == "stone" else Color("#7e7a74"))
		sm.set_shader_parameter("deep", Color("#5c5650") if kind == "stone" else Color("#45413d"))
		_mats[kind] = sm
		return sm
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.uv1_triplanar = true
	var d: Array = {"wood": ["weathered_planks", Color("#c9a683"), 0.9, 0.55, 1.4], "iron": ["Metal008", Color("#857a70"), 0.55, 1.2, 1.0]}[kind]
	m.albedo_color = d[1]
	m.roughness = d[2]
	m.uv1_scale = Vector3.ONE * float(d[3])
	m.metallic = 0.35 if kind == "iron" else 0.0
	for e in ["_a.jpg", "_n.jpg"]:
		var p := "res://assets/textures/cc0/%s/%s%s" % [d[0], d[0], e]
		if ResourceLoader.exists(p):
			if e == "_a.jpg":
				m.albedo_texture = load(p)
			else:
				m.normal_enabled = true
				m.normal_texture = load(p)
				m.normal_scale = d[4]
	_mats[kind] = m
	return m

func piece(kind: String, size: Vector3, at: Vector3, turn := Vector3.ZERO) -> void:
	var m := MeshInstance3D.new()
	m.mesh = _block(bits.size() * 5 + int(at.length() * 7.0))
	m.material_override = mat(kind)
	m.add_to_group("fight_piece")      # not to be seen through while it stands (clear_view.gd)
	add_child(m)
	m.transform = Transform3D(Basis.from_euler(turn) * Basis.from_scale(size), at)
	bits.append({"n": m, "kind": kind, "home": m.transform, "half": minf(size.x, minf(size.y, size.z)) * 0.5, "v": Vector3.ZERO, "spin": Vector3.ZERO, "floor": 0.0, "hits": 0, "wait": 0.0, "down": false})

func solid(size: Vector3, at: Vector3, stays := false) -> void:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = size
	cs.shape = s
	b.add_child(cs)
	add_child(b)
	b.position = at
	bodies.append([b, stays])

## A run of coursed stone with a broken top, along this node's x.
func wall(w: float, h: float, thick: float, seed_: int, x0 := 0.0, kind := "stone") -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_
	var high := 0.52
	var rows := ceili(h / high)
	for r in rows:
		var x := -w * 0.5 + (0.0 if r % 2 == 0 else -0.42)
		while x < w * 0.5 - 0.2:
			var bw := rng.randf_range(0.8, 1.15)
			var a := maxf(x, -w * 0.5)
			var b := minf(x + bw, w * 0.5)
			x += bw
			if b - a < 0.25:
				continue
			var mid := (a + b) * 0.5
			var top := h * (0.62 + 0.38 * absf(sin(mid * 1.3 + seed_))) if r > 1 else h
			if r * high < top - 0.1:
				piece(kind if rng.randf() > 0.25 else "dark", Vector3(b - a - 0.02, high - 0.015, thick * rng.randf_range(0.92, 1.03)), Vector3(x0 + mid, (r + 0.5) * high - 0.12, rng.randf_range(-0.03, 0.03)), Vector3(0, rng.randf_range(-0.02, 0.02), 0))

func see_through() -> void:
	solid_look = false
	for b in bits:
		b["n"].remove_from_group("fight_piece")

func crack(p: Vector3, k := 1.0, out := Vector3.ZERO) -> void:
	for b in bits:
		var n: MeshInstance3D = b["n"]
		var d := n.global_position.distance_to(p)
		if not b["down"] and d < 1.9:
			var push := (global_basis.inverse() * out) * (0.10 * k * (1.0 - d / 1.9))
			n.position += push
			n.rotation += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.05 * k
	g.combat.fx.burst("dust", p, out if out != Vector3.ZERO else Vector3.UP, 1.4 * k)
	g.combat.fx.burst("stone", p, out + Vector3.UP * 0.2, 0.9 * k)

func burst(p: Vector3, dir: Vector3, k := 1.0, within := 99.0) -> void:
	if not whole:
		return
	whole = false
	t = 0.0
	set_process(true)
	for b in bodies:
		if not b[1]:
			(b[0] as StaticBody3D).process_mode = Node.PROCESS_MODE_DISABLED
			((b[0] as StaticBody3D).get_child(0) as CollisionShape3D).disabled = true
	for b in bits:
		var n: MeshInstance3D = b["n"]
		var at := n.global_position
		var off := at - p
		if b["down"] or Vector2(off.x, off.z).length() > within:
			continue
		var near := clampf(1.0 - off.length() / 3.6, 0.0, 1.0)
		b["down"] = true
		n.remove_from_group("fight_piece")
		b["hits"] = 0
		b["wait"] = off.length() * 0.035 + (0.25 * randf() if near < 0.3 else 0.0)
		b["v"] = dir * lerpf(0.6, 7.5, near) * k * randf_range(0.6, 1.2) + off.normalized() * randf_range(0.4, 1.8) + Vector3.UP * lerpf(0.0, 3.0, near) * randf_range(0.4, 1.2)
		b["spin"] = Vector3(randf_range(-6, 6), randf_range(-3, 3), randf_range(-6, 6)) * (0.4 + near)
	for i in 4:
		g.combat.fx.burst("dust", p + Vector3(randf_range(-1.2, 1.2), randf_range(-0.8, 1.6), randf_range(-1.2, 1.2)), dir + Vector3.UP * 0.4, 2.2)
	g.combat.fx.burst("stone", p, dir + Vector3.UP * 0.3, 2.2)

func restore() -> void:
	whole = true
	set_process(false)
	for b in bits:
		(b["n"] as MeshInstance3D).transform = b["home"]
		(b["n"] as MeshInstance3D).visible = true
		b["down"] = false
		if solid_look:
			b["n"].add_to_group("fight_piece")
	for b in bodies:
		(b[0] as StaticBody3D).process_mode = Node.PROCESS_MODE_INHERIT
		((b[0] as StaticBody3D).get_child(0) as CollisionShape3D).disabled = false

func _ready() -> void:
	set_process(false)

## The long way of a beam or plank, or nothing for a block.
func _long(b: Dictionary) -> Vector3:
	var m: Basis = (b["n"] as MeshInstance3D).global_basis
	var l := m.x
	for a in [m.y, m.z]:
		if (a as Vector3).length() > l.length():
			l = a
	return l if l.length() > float(b["half"]) * 7.0 else Vector3.ZERO

func _lies(b: Dictionary) -> bool:
	var l := _long(b)
	return l == Vector3.ZERO or absf(l.y) < l.length() * 0.06

func _process(delta: float) -> void:
	t += delta
	delta = minf(delta, 0.05)
	var busy := false
	for b in bits:
		if not b["down"] or (int(b["hits"]) >= 3 and _lies(b)):
			continue
		busy = true
		b["wait"] = float(b["wait"]) - delta
		if float(b["wait"]) > 0.0:
			continue
		var n: MeshInstance3D = b["n"]
		var v: Vector3 = b["v"]
		v.y -= 15.0 * delta
		n.global_position += v * delta
		var sp: Vector3 = b["spin"]
		n.basis = Basis.from_euler(sp * delta) * n.basis
		var ground: float = (floor_y if not is_nan(floor_y) else g.kit.gy(n.global_position.x, n.global_position.z) if g.kit != null else 0.0) + float(b["half"]) * 0.8
		var l := _long(b)
		if l != Vector3.ZERO:      # a beam does not end up standing: it comes down on one end and falls over
			if int(b["hits"]) >= 1:
				var flat := l * Vector3(1, 0, 1)
				if flat.length() < 0.05:
					flat = Vector3(v.x, 0, v.z) if Vector2(v.x, v.z).length() > 0.05 else Vector3.RIGHT
				var up_ := signf(l.y) if l.y != 0.0 else 1.0
				var ax := (l * up_).cross(flat.normalized() * up_)
				if ax.length() > 0.001:
					var lean := asin(clampf(absf(l.y) / l.length(), 0.0, 1.0))
					n.global_basis = Basis(ax.normalized(), minf(lean, (0.6 + 4.5 * cos(lean)) * delta)) * n.global_basis
				l = _long(b)
			ground += absf(l.y) * 0.5
		if n.global_position.y < ground and v.y < 0.0:
			n.global_position.y = ground
			b["hits"] = int(b["hits"]) + 1
			if int(b["hits"]) == 1 and float(b["half"]) > 0.2 and randf() < 0.35:
				g.combat.fx.burst("dust", n.global_position, Vector3.UP, 0.7)
			v = Vector3(v.x * 0.4, -v.y * 0.22, v.z * 0.4)
			b["spin"] = sp * 0.35
		b["v"] = v
	if not busy and t > 1.0:
		set_process(false)
