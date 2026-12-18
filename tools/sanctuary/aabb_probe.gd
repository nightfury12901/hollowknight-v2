extends SceneTree
## Prints the combined AABB of each GLB given after "--".
func _init() -> void:
	for path in OS.get_cmdline_user_args():
		var root := (load(path) as PackedScene).instantiate() as Node3D
		var box := AABB()
		var first := true
		for mi in root.find_children("*", "MeshInstance3D", true, false):
			var t := (mi as Node3D).transform
			var p := mi.get_parent()
			while p != null and p != root and p is Node3D:
				t = (p as Node3D).transform * t
				p = p.get_parent()
			var b := t * (mi as MeshInstance3D).get_aabb()
			box = b if first else box.merge(b)
			first = false
		print("AABB ", path.get_file(), " pos=", box.position, " size=", box.size)
		root.free()
	quit()
