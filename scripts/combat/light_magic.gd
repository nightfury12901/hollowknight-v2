extends RefCounted
## The shapes Ilyra's light takes (guardian_ilyra.gd): it gathers at the head of her glaive, leaves it, can be followed all
## the way to him, and bursts where it meets him. Nothing in here hurts anyone; the fight's own numbers do that.

const SH := preload("res://assets/shaders/fx_light_magic.gdshader")
const GOLD := [Color(1.0, 0.93, 0.74), Color(1.0, 0.60, 0.18)]
const RED := [Color(1.0, 0.80, 0.58), Color(1.0, 0.24, 0.08)]
static var _arc: ArrayMesh

static func _node(g, mesh: Mesh, mode: int, cols: Array, light := 0.0, reach := 6.0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh
	var m := ShaderMaterial.new()
	m.shader = SH
	m.set_shader_parameter("mode", mode)
	m.set_shader_parameter("core", cols[0])
	m.set_shader_parameter("rim", cols[1])
	m.set_shader_parameter("seed", randf() * 40.0)
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_to_group("fight_piece")
	g.world_root.add_child(n)
	if light > 0.0:
		var l := OmniLight3D.new()
		l.light_color = cols[1]
		l.light_energy = light
		l.omni_range = reach
		l.shadow_enabled = false
		n.add_child(l)
		n.set_meta("light", l)
	return n

static func power(n: MeshInstance3D, k: float) -> void: (n.material_override as ShaderMaterial).set_shader_parameter("power", k)
static func _out(n: MeshInstance3D, from: float, secs: float) -> void:
	var tw := n.create_tween().set_parallel()
	tw.tween_method(func(k: float): power(n, k), from, 0.0, secs)
	if n.has_meta("light"):
		tw.tween_property(n.get_meta("light"), "light_energy", 0.0, secs)
	tw.chain().tween_callback(n.queue_free)

## What gathers at the glaive's head. The fight moves it and says how big it is.
static func gather(g, cols: Array) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = 0.5
	s.height = 1.0
	s.radial_segments = 20
	s.rings = 10
	return _node(g, s, 3, cols, 0.1, 7.0)

## A standing crescent, bowed the way it goes (-z), its foot on the floor.
static func _arc_mesh() -> ArrayMesh:
	if _arc != null:
		return _arc
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for layer in 2:
		for i in 18:
			for v in [[0, 0], [1, 1], [1, 0], [0, 0], [0, 1], [1, 1]]:
				var u := (i + float(v[0])) / 18.0
				var an := (u - 0.5) * 2.1
				var r := 1.5 - 0.22 * layer - 0.35 * float(v[1])
				st.set_normal(Vector3(sin(an), 0.15, -cos(an)).normalized())
				st.set_uv(Vector2(u, float(v[1])))
				st.add_vertex(Vector3(sin(an) * r, 2.3 * float(v[1]) * (1.0 - 0.25 * layer), 0.9 - cos(an) * r))
	_arc = st.commit()
	return _arc

static func crescent(g, at: Vector3, d: Vector3, cols: Array) -> MeshInstance3D:
	var n := _node(g, _arc_mesh(), 0, cols, 2.6, 7.0)
	(n.get_meta("light") as Node3D).position = Vector3(0, 1.0, 0)
	n.global_transform = Transform3D(Basis.looking_at(d, Vector3.UP), at)
	power(n, 1.25)
	return n
static func let_out(n: MeshInstance3D, secs := 0.3) -> void:
	if is_instance_valid(n):
		_out(n, 1.25, secs)

## It bursts: a shell of light that grows to `r` metres in `secs`.
static func burst(g, at: Vector3, r: float, secs: float, cols: Array, k := 1.6) -> void:
	var s := SphereMesh.new()
	s.radius = 1.0
	s.height = 2.0
	s.radial_segments = 40
	s.rings = 20
	var n := _node(g, s, 1, cols, 3.5, maxf(6.0, r * 1.4))
	n.global_position = at
	n.scale = Vector3.ONE * 0.1
	power(n, k)
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3.ONE * r, secs).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_out(n, k, secs * 1.35)

## A column that comes down on a place.
static func pillar(g, at: Vector3, r: float, cols: Array) -> void:
	var c := CylinderMesh.new()
	c.top_radius = r * 0.7
	c.bottom_radius = r
	c.height = 9.0
	c.cap_top = false
	c.cap_bottom = false
	c.radial_segments = 24
	var n := _node(g, c, 2, cols, 7.0, 8.0)
	(n.get_meta("light") as Node3D).position = Vector3(0, -3.6, 0)
	n.global_position = at + Vector3.UP * 4.5
	n.scale = Vector3(1.0, 1.0, 1.0)
	power(n, 1.9)
	n.create_tween().tween_property(n, "scale", Vector3(0.25, 1.0, 0.25), 0.5).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_out(n, 1.9, 0.5)

## Sparks of it drawn in from around to where it gathers.
static func draw_in(g, to: Vector3, cols: Array) -> void:
	var s := SphereMesh.new()
	s.radius = 0.05
	s.height = 0.5
	s.radial_segments = 6
	s.rings = 4
	var n := _node(g, s, 3, cols)
	var off := Vector3(randf_range(-1, 1), randf_range(-0.9, 0.7), randf_range(-1, 1)).normalized() * randf_range(1.1, 1.9)
	var y := off.normalized()
	var x := y.cross(Vector3.UP if absf(y.y) < 0.9 else Vector3.RIGHT).normalized()
	n.global_transform = Transform3D(Basis(x, y, x.cross(y)), to + off)
	power(n, 2.2)
	var tw := n.create_tween()
	tw.tween_property(n, "global_position", to, 0.28).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(n.queue_free)
