extends RefCounted
## Puts on the Gate-Breaker what tools/blender/people/gate_breaker_gear.py made for him: the iron of the gates he has
## broken (its own skinned mesh on his skeleton) and his painted, scarred skin. The body file is not changed.
## `--plain-breaker` leaves him as he was.

const DIR := "res://assets/characters/cast/gate_breaker_"

static func dress(model: Node3D) -> void:
	if OS.get_cmdline_user_args().has("--plain-breaker") or not ResourceLoader.exists(DIR + "gear.glb"):
		return
	var sk: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	for m in sk.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		for s in mi.get_surface_override_material_count():
			var was := mi.get_active_material(s) as BaseMaterial3D
			var i := 0 if was != null and was.resource_name.contains("_08_") else 1
			if was == null or not was.resource_name.contains("gate_breaker_v3") or not ResourceLoader.exists(DIR + "paint_%d.png" % i):
				continue
			var mat := was.duplicate() as BaseMaterial3D
			mat.albedo_texture = load(DIR + "paint_%d.png" % i)
			mat.normal_scale = 1.35
			mi.set_surface_override_material(s, mat)
	var kit := (load(DIR + "gear.glb") as PackedScene).instantiate()
	for m in kit.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var iron := mi.mesh
		mi.get_parent().remove_child(mi)
		mi.owner = null
		sk.add_child(mi)
		mi.transform = Transform3D.IDENTITY
		mi.skeleton = NodePath("..")
		for s in iron.get_surface_count():
			var b := iron.surface_get_material(s).duplicate() as BaseMaterial3D
			if b.metallic > 0.3:
				b.normal_enabled = true
				var n := NoiseTexture2D.new()
				n.width = 256
				n.height = 256
				n.seamless = true
				n.as_normal_map = true
				n.bump_strength = 5.0
				n.noise = FastNoiseLite.new()
				(n.noise as FastNoiseLite).frequency = 0.05
				b.normal_texture = n
				b.uv1_scale = Vector3.ONE * 2.0
				b.metallic = 0.55
			mi.set_surface_override_material(s, b)
	kit.free()
