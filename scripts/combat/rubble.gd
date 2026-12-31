extends Node3D
## What a body thrown into a wall knocks out of it: the stone crazes round the place, lumps come away, fall, bounce once
## and lie at its foot until they sink. Nothing here collides, so it never takes ground from anyone.

const Upheaval := preload("res://scripts/combat/upheaval.gd")
const LIE := 9.0
var bits: Array = []           # {"n", "v", "spin", "floor", "rest"}
var t := 0.0
var fx
var mark: ShaderMaterial
var g_
var face_: MeshInstance3D      # the crazed place, and which way it looks
var out_ := Vector3.ZERO

func open(game, p: Vector3, n: Vector3, k: float, tint := Color("#8f8a82")) -> void:
	fx = game.combat.fx
	g_ = game
	var side := n.cross(Vector3.UP).normalized()
	var sp: PhysicsDirectSpaceState3D = game._get_direct_space_state()
	for i in int(13 * k):
		var m := MeshInstance3D.new()
		m.mesh = Upheaval._shape(randi())
		m.material_override = Upheaval._mat(tint)
		var s := lerpf(0.07, 0.30, pow(randf(), 2.2)) * k
		m.scale = Vector3(s, s * randf_range(1.2, 2.4), s)
		m.visibility_range_begin = 1.6      # never against the lens
		add_child(m)
		var at := p + side * randf_range(-0.75, 0.75) * k + Vector3.UP * randf_range(-0.5, 0.95) * k + n * 0.12
		m.global_position = at
		m.rotation = Vector3(randf(), randf(), randf()) * TAU
		var lie := at - Vector3.UP * 2.0
		if sp != null:
			var q := PhysicsRayQueryParameters3D.create(at + n * randf_range(0.3, 1.3), at + n * 0.6 + Vector3.DOWN * 4.0, 1)
			var h := sp.intersect_ray(q)
			if not h.is_empty():
				lie = h["position"]
		bits.append({"n": m, "v": n * randf_range(0.8, 3.6) + side * randf_range(-1.4, 1.4) + Vector3.UP * randf_range(-0.2, 2.6),
			"spin": Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9)), "floor": lie.y + s * 0.18, "hits": 0, "wait": 0.0 if i % 3 else randf_range(0.05, 0.5)})
	# the wall itself
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	var wide := 1.35 * k
	if sp != null:      # no wider than what it is on: a pillar is not a wall
		for s in [-1.0, 1.0]:
			for i in 5:
				var d := 1.35 * k * (i + 1) / 5.0
				var from: Vector3 = p + side * s * d + n * 0.4
				var h2 := sp.intersect_ray(PhysicsRayQueryParameters3D.create(from, from - n * 0.75, 1))
				if h2.is_empty() or h2["collider"] is CharacterBody3D:
					wide = minf(wide, maxf(0.45, d))
					break
	qm.size = Vector2.ONE * 2.0 * wide
	mi.mesh = qm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark = ShaderMaterial.new()
	mark.shader = preload("res://assets/shaders/fx_crack.gdshader")
	mark.set_shader_parameter("hot", Color.BLACK)
	mark.set_shader_parameter("heat", 0.0)
	mark.set_shader_parameter("seed", randf() * 90.0)
	mi.material_override = mark
	add_child(mi)
	mi.global_transform = Transform3D(Basis.looking_at(-n, Vector3.UP), p + n * 0.05)
	face_ = mi
	out_ = n

func _process(delta: float) -> void:
	t += delta
	var cam := get_viewport().get_camera_3d()
	if cam != null:      # nor is it seen through the stone from behind
		face_.visible = (cam.global_position - face_.global_position).dot(out_) > 0.0
		for n in g_.clear_view.ghosts:      # what it is on has been thinned out of the view: it goes with it
			if is_instance_valid(n) and (n.global_transform * n.get_aabb()).grow(0.25).has_point(face_.global_position):
				face_.visible = false
				break
	mark.set_shader_parameter("open", lerpf(0.3, 1.0, clampf(t / 0.12, 0.0, 1.0)))
	mark.set_shader_parameter("fade", 1.0 - smoothstep(LIE - 2.0, LIE, t))
	for b in bits:
		var n: MeshInstance3D = b["n"]
		b["wait"] = float(b["wait"]) - delta
		if int(b["hits"]) >= 2:
			if t > LIE - 1.5:
				n.position.y -= delta * 0.2
			continue
		if float(b["wait"]) > 0.0:
			continue
		var v: Vector3 = b["v"]
		v.y -= 17.0 * delta
		n.global_position += v * delta
		n.rotation += (b["spin"] as Vector3) * delta
		if n.global_position.y < float(b["floor"]) and v.y < 0.0:
			n.global_position.y = float(b["floor"])
			b["hits"] = int(b["hits"]) + 1
			v = Vector3(v.x * 0.35, -v.y * 0.28, v.z * 0.35)
			b["spin"] = (b["spin"] as Vector3) * 0.4
			if n.scale.x > 0.15 and int(b["hits"]) == 1:
				fx.burst("dust", n.global_position, Vector3.UP, 0.5)
		b["v"] = v
	if t > LIE + 1.0:
		queue_free()
