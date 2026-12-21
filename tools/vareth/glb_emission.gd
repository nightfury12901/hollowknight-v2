extends SceneTree
## Prints each material's albedo, emission colour and energy for the GLBs given.
func _init() -> void:
	for path in OS.get_cmdline_user_args():
		var root := (load(path) as PackedScene).instantiate()
		for n in root.find_children("*", "MeshInstance3D", true, false):
			var mesh := (n as MeshInstance3D).mesh
			for i in mesh.get_surface_count():
				var mat := mesh.surface_get_material(i) as BaseMaterial3D
				if mat:
					print("EMIT %s alb %s emit_on %s emit %s energy %.2f tex %s" % [mat.resource_name, mat.albedo_color, mat.emission_enabled, mat.emission, mat.emission_energy_multiplier, mat.emission_texture != null])
		root.free()
	quit()
