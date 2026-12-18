extends SceneTree
func _init() -> void:
	for path in ["res://assets/environments/last_sanctuary/sanctuary_environment.glb", "res://assets/environments/last_sanctuary/sanctuary_terrain.glb"]:
		var root := (load(path) as PackedScene).instantiate()
		var seen := {}
		var stack: Array = [root]
		while stack.size():
			var n: Node = stack.pop_back()
			stack.append_array(n.get_children())
			if n is MeshInstance3D and (n as MeshInstance3D).mesh:
				var mesh := (n as MeshInstance3D).mesh
				for i in mesh.get_surface_count():
					var mat := mesh.surface_get_material(i)
					if mat and not seen.has(mat.resource_name):
						seen[mat.resource_name] = true
						var c = (mat as BaseMaterial3D).albedo_color if mat is BaseMaterial3D else "shader"
						print("MAT ", path.get_file(), " ", mat.resource_name, " ", c, " ", mat.get_class())
	quit()
