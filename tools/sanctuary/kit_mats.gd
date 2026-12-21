extends SceneTree
## Lists every material (name, albedo, emission) used by the monument GLBs.
func _init() -> void:
	var seen := {}
	var dir := "res://assets/environments/sanctuary_monuments/"
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".glb"):
			continue
		var root := (load(dir + f) as PackedScene).instantiate()
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			var m := (mi as MeshInstance3D).mesh
			for i in m.get_surface_count():
				var mat := m.surface_get_material(i) as BaseMaterial3D
				if mat and not seen.has(mat.resource_name):
					seen[mat.resource_name] = f
					print("KM ", mat.resource_name, " ", mat.albedo_color.to_html(false), " emis=", mat.emission_enabled, " ", f)
		root.free()
	quit()
