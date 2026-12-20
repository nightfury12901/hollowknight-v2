extends SceneTree
## Reports how the rigged Sentinel imported: skeleton bones, and whether each mesh is skinned.
func _initialize() -> void:
	var m := (load("res://assets/megascans/characters/death_samurai_rigged.glb") as PackedScene).instantiate()
	root.add_child(m)
	for s in m.find_children("*", "Skeleton3D", true, false):
		var sk := s as Skeleton3D
		var names: Array[String] = []
		for i in sk.get_bone_count():
			names.append(sk.get_bone_name(i))
		print("RIG skeleton ", sk.get_path(), " bones=", sk.get_bone_count(), " ", names)
	for n in m.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		print("RIG mesh ", mi.name, " skin=", mi.skin != null, " skeleton=", mi.skeleton, " parent=", mi.get_parent().name)
	quit()
