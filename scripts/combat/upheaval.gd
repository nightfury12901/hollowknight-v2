extends Node3D
## The floor of an arena giving way: a shock runs out from the boss and heaves up slabs of broken paving, which stay
## where they fell until the fight is over. They are low and do not collide, so they never take ground from the player.

static var _shapes: Array = []
static var _mats: Dictionary = {}
var slabs: Array = []          # {"n", "at", "up", "wait"}
var t := 0.0
var lie := 1.0                 # how steeply they are thrown up: less in soft ground
var wave := 17.0               # metres a second, outward
var fx
var g

static func _shape(i: int) -> ArrayMesh:
	if _shapes.is_empty():
		var rng := RandomNumberGenerator.new()
		rng.seed = 77
		for k in 8:      # torn paving: a chipped rim, a rough broken flank, earth and rubble hanging under it
			var n := rng.randi_range(9, 12)
			var long := rng.randf_range(0.62, 1.0)      # few of them are as broad as they are long
			var rings := [[], [], [], []]
			for j in n:
				var an := TAU * j / n + rng.randf_range(-0.2, 0.2)
				var r := rng.randf_range(0.66, 1.04) * (0.8 if rng.randf() < 0.2 else 1.0)
				var d := Vector3(cos(an), 0.0, sin(an) * long)
				rings[0].append(d * r * rng.randf_range(0.80, 0.93) + Vector3.UP * (0.13 + rng.randf_range(-0.012, 0.012)))
				rings[1].append(d * r + Vector3.UP * rng.randf_range(0.04, 0.10))
				rings[2].append(d * r * rng.randf_range(0.70, 0.98) + Vector3.UP * rng.randf_range(-0.10, -0.01))
				rings[3].append(d * r * rng.randf_range(0.25, 0.6) + Vector3.UP * rng.randf_range(-0.30, -0.15))
			var tone := [Color(1.0, 1.0, 1.0), Color(0.95, 0.94, 0.93), Color(0.84, 0.80, 0.75), Color(0.62, 0.55, 0.47)]
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			st.set_smooth_group(-1)      # broken stone has edges
			for j in n:
				var m := (j + 1) % n
				for v in [[Vector3(0, 0.135, 0), 0], [rings[0][j], 0], [rings[0][m], 0]]:
					st.set_color(tone[v[1]])
					st.set_smooth_group(-1)
					st.add_vertex(v[0])
				for q in 3:
					for v in [[rings[q][j], q], [rings[q + 1][j], q + 1], [rings[q + 1][m], q + 1], [rings[q][j], q], [rings[q + 1][m], q + 1], [rings[q][m], q]]:
						st.set_color(tone[v[1]])
						st.set_smooth_group(-1)
						st.add_vertex(v[0])
				for v in [[Vector3(0, -0.24, 0), 3], [rings[3][m], 3], [rings[3][j], 3]]:
					st.set_color(tone[3])
					st.set_smooth_group(-1)
					st.add_vertex(v[0])
			st.generate_normals()
			_shapes.append(st.commit())
	return _shapes[i % _shapes.size()]

static func _mat(tint: Color) -> StandardMaterial3D:
	if not _mats.has(tint):
		var m := StandardMaterial3D.new()
		m.albedo_color = tint
		m.roughness = 0.95
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 0.8
		m.normal_scale = 1.6
		for p in TEX:
			if ResourceLoader.exists(p[0]):
				m.albedo_texture = load(p[0])
				if ResourceLoader.exists(p[1]):
					m.normal_enabled = true
					m.normal_texture = load(p[1])
				break
		_mats[tint] = m
	return _mats[tint]

const TEX := [["res://assets/textures/cc0/Travertine009/Travertine009_a.jpg", "res://assets/textures/cc0/Travertine009/Travertine009_n.jpg"]]

func open(game, at: Vector3, reach: float, count: int, tint: Color) -> void:
	g = game
	fx = game.combat.fx
	var sp: PhysicsDirectSpaceState3D = game._get_direct_space_state()
	for i in count:
		var an := TAU * i / count + randf_range(-0.2, 0.2)
		var r := reach * lerpf(0.38, 1.0, sqrt(randf()))
		var p := at + Vector3(sin(an), 0.0, cos(an)) * r
		if sp != null:
			var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.9, p + Vector3.DOWN * 1.6, 1))
			if h.is_empty() or (h["normal"] as Vector3).y < 0.85 or h["collider"] is CharacterBody3D:
				continue
			p = h["position"]
		var m := MeshInstance3D.new()
		m.mesh = _shape(randi())
		m.material_override = _mat(tint)
		var s := randf_range(0.35, 0.8)
		m.scale = Vector3(s, randf_range(0.8, 1.3), s)
		var out := Vector3(sin(an), 0.0, cos(an))
		m.basis = Basis(out.cross(Vector3.UP).normalized(), randf_range(0.18, 0.50) * lie) * Basis(Vector3.UP, randf() * TAU) * m.basis
		m.visible = false
		m.visibility_range_begin = 1.6      # never against the lens
		add_child(m)
		m.global_position = p + Vector3.DOWN * 0.8
		slabs.append({"n": m, "at": p, "up": randf_range(0.02, 0.20) * lie - 0.06 * (1.0 - lie), "wait": r / wave})

func _process(delta: float) -> void:
	t += delta
	var moving := false
	for s in slabs:
		var u: float = (t - float(s["wait"])) / 0.34
		if u < 0.0:
			moving = true
			continue
		var n: MeshInstance3D = s["n"]
		if not n.visible:
			n.visible = true
			fx.burst("stone", s["at"], Vector3.UP, 1.3)
			fx.burst("dust", s["at"], Vector3.UP, 1.5)
		if u < 1.0:
			moving = true
		var k := clampf(u, 0.0, 1.0)
		# up past its place, then it drops and settles
		var y := lerpf(-0.8, 0.0, smoothstep(0.0, 0.4, k)) + sin(k * PI) * 0.55
		n.global_position = (s["at"] as Vector3) + Vector3.UP * (y + float(s["up"]))
		if is_instance_valid(g) and is_instance_valid(g.camera):      # none of it across the lens
			n.transparency = 1.0 - smoothstep(1.3, 2.1, n.global_position.distance_to(g.camera.global_position))
	if not moving and t > 7.0:      # they settle back: the court must not fill up with stones he fights knee-deep in
		var left := false
		for s in slabs:
			var n2: MeshInstance3D = s["n"]
			n2.global_position.y -= delta * 0.22
			left = left or t < 10.0
		if not left:
			set_process(false)
			visible = false
