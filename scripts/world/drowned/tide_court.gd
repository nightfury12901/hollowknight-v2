extends Node3D
## What the sea has done to the Pearl Court: water let down the columns in sheets, a reef about the foot of each, crystal
## where the salt has had time. It all stands outside the ring the fight uses. `--old-far-look` leaves the court bare.

const F := preload("res://scripts/world/far/found.gd")
const CoralMesh := preload("res://scripts/world/drowned/coral_mesh.gd")
const RED := Color(0.50, 0.075, 0.055)
const ROSE := Color(0.46, 0.15, 0.20)
const OCHRE := Color(0.44, 0.27, 0.11)
const BONE := Color(0.48, 0.50, 0.44)
const DULL := Color(0.34, 0.40, 0.37)
var r
var a
var falls: Array = []

func build(columns: Array, foot_y: float) -> void:
	if not F.has("corals"):
		return
	var rg := RandomNumberGenerator.new()
	rg.seed = 77
	var lots := {}
	var own := {}
	var shards := []
	var c: Vector3 = r.at(0, foot_y, 432)
	for i in columns.size():
		var n: Node3D = columns[i]
		var at := n.position
		var out := ((at - c) * Vector3(1, 0, 1)).normalized()
		var side := out.cross(Vector3.UP)
		var box := AABB(at, Vector3.ZERO)
		for q in n.find_children("*", "MeshInstance3D", true, false):
			var t := Transform3D.IDENTITY
			var up: Node = q
			while up != self and up is Node3D and up != n.get_parent():
				t = (up as Node3D).transform * t
				up = up.get_parent()
			box = box.merge(t * (q as MeshInstance3D).get_aabb())
		var tall := maxf(box.size.y, 6.0)
		var rad := clampf(minf(box.size.x, box.size.z) * 0.36, 0.5, 1.4)
		if i % 3 != 1:
			_fall(at, tall, rad, -out, 0.9 + 0.5 * rg.randf())
		# the reef: great fans standing behind, bushes at their feet, small stuff in front
		for j in 3:
			var q := at + out * rg.randf_range(1.6, 2.2) + side * ((j - 1) * 1.7 + rg.randf_range(-0.4, 0.4))
			_add(own, ["fan", (i + j) % 3, [RED, ROSE, RED, OCHRE][(i + j) % 4]], F.put(q, atan2(out.x, out.z) + rg.randf_range(-0.5, 0.5), rg.randf_range(2.4, 4.0), rg.randf_range(-0.12, 0.12)))
		for j in 5:
			var d := out.rotated(Vector3.UP, rg.randf_range(-1.9, 1.9)) * rg.randf_range(1.9, 2.9)
			_add(own, ["bush", j % 3, [RED, BONE, ROSE][(i + j) % 3]], F.put(at + d, rg.randf() * TAU, rg.randf_range(0.8, 1.7), rg.randf_range(-0.15, 0.15)))
		for j in 9:
			var an := rg.randf() * TAU
			var d := Vector3(sin(an), 0, cos(an)) * rg.randf_range(1.7, 2.9)
			_add(lots, [["corals_08", "corals_15", "corals_22", "corals_07", "corals_06"][rg.randi() % 5], DULL], F.put(at + d, rg.randf() * TAU, rg.randf_range(0.5, 1.0), rg.randf_range(-0.3, 0.3)))
		if i % 2 == 0:
			var o := at + out * 0.9 + side * (2.7 if i % 4 == 0 else -2.7)
			for j in 13:
				var an := rg.randf() * TAU
				var lean := rg.randf_range(0.05, 0.75)
				var h := rg.randf_range(1.0, 3.9) * (1.15 - lean)
				shards.append(Transform3D(Basis(Vector3(cos(an), 0, sin(an)), lean) * Basis(Vector3.UP, rg.randf() * TAU) * Basis.from_scale(Vector3(0.13 + 0.085 * h, h, 0.13 + 0.085 * h)), o + Vector3(sin(an), 0, -cos(an)) * 0.6 * rg.randf()))
	# and a low hedge of it all the way round, where the floor meets the sea
	for i in 230:
		var an := rg.randf() * TAU
		if absf(sin(an)) < 0.24:
			continue
		var p := c + Vector3(sin(an), 0, -cos(an)) * rg.randf_range(28.6, 30.6)
		var hump := 0.55 + 0.75 * absf(sin(an * 5.0 + 1.0))
		var yaw := PI - an + rg.randf_range(-0.6, 0.6)
		match i % 5:
			0, 1: _add(own, ["fan", i % 3, [RED, OCHRE, ROSE][i / 5 % 3]], F.put(p, yaw, rg.randf_range(1.4, 3.0) * hump, rg.randf_range(-0.2, 0.2)))
			2, 3: _add(own, ["bush", i % 3, [BONE, RED, ROSE, OCHRE][i / 5 % 4]], F.put(p, yaw, rg.randf_range(0.9, 1.8) * hump, rg.randf_range(-0.2, 0.2)))
			4: _add(lots, [["corals_04", "corals_06", "corals_03", "corals_14"][rg.randi() % 4], DULL], F.put(p, yaw, rg.randf_range(0.7, 1.5) * hump, rg.randf_range(-0.2, 0.2)))
	for id in own:
		CoralMesh.scatter(self, id[0], id[1], own[id], id[2], 130.0)
	for id in lots:
		var mi := F.scatter(self, "corals", id[0], lots[id], 130.0, false, id[1])
		if mi != null:
			mi.set_meta("reef", true)
	_crystal(shards)

func _add(d: Dictionary, id: Array, t: Transform3D) -> void:
	if not d.has(id):
		d[id] = []
	d[id].append(t)

## Six sides and a point, not quite regular.
func _crystal(at: Array) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := func(y: float, w: float, tw: float) -> Array:
		var o := []
		for i in 6:
			var an := TAU * i / 6.0 + tw
			o.append(Vector3(cos(an) * w * (1.0 + 0.16 * sin(i * 2.4)), y, sin(an) * w * (1.0 - 0.13 * cos(i * 1.7))))
		return o
	var lo: Array = ring.call(-0.05, 0.86, 0.0)
	var mid: Array = ring.call(0.70, 1.0, 0.05)
	var tip := Vector3(0.18, 1.0, -0.12)
	st.set_smooth_group(-1)
	for i in 6:
		var j := (i + 1) % 6
		for v in [lo[i], mid[i], mid[j], lo[i], mid[j], lo[j], mid[i], tip, mid[j]]:
			st.set_uv(Vector2(v.y, float(i) / 6.0))
			st.add_vertex(v)
	st.generate_normals()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = st.commit()
	mm.instance_count = at.size()
	for i in at.size():
		mm.set_instance_transform(i, at[i])
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#0e3344")
	m.roughness = 0.12
	m.metallic_specular = 0.8
	m.rim_enabled = true
	m.rim = 0.35
	m.emission_enabled = true
	m.emission = Color("#1a8fa6")
	m.emission_energy_multiplier = 0.06
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.visibility_range_end = 150.0
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(mi)

## A sheet of water that keeps to the round of the column and breaks at its foot.
func _fall(at: Vector3, tall: float, rad: float, to: Vector3, arc: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base := atan2(to.x, to.z)
	var nu := 10
	var nv := 16
	for v in nv + 1:
		var y := float(v) / nv
		var w := rad * (1.10 + 0.10 * y * y + 0.35 * smoothstep(0.93, 1.0, y))
		for u in nu + 1:
			var an := base + (float(u) / nu - 0.5) * 2.0 * arc
			st.set_uv(Vector2(float(u) / nu, y))
			st.set_normal(Vector3(sin(an), 0, cos(an)))
			st.add_vertex(Vector3(sin(an) * w, tall * 0.93 * (1.0 - y), cos(an) * w))
	for v in nv:
		for u in nu:
			var q := v * (nu + 1) + u
			for e in [q, q + 1, q + nu + 1, q + 1, q + nu + 2, q + nu + 1]:
				st.add_index(e)
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/painted_fall.gdshader")
	m.set_shader_parameter("body", Color(0.20, 0.42, 0.46))
	m.set_shader_parameter("foam", Color(0.66, 0.84, 0.84))
	m.set_shader_parameter("len", tall)
	m.set_shader_parameter("wide", rad * arc * 2.0)
	m.set_shader_parameter("veil", 0.62)
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = m
	mi.position = at
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.visibility_range_end = 140.0
	add_child(mi)
	falls.append(mi)

## The sea has gone: nothing runs down them any more.
func dry(on: bool) -> void:
	for f in falls:
		f.visible = not on
