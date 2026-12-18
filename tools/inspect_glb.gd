extends SceneTree

func _init() -> void:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var path := ProjectSettings.globalize_path("res://dark knight 3d model.glb")
	var err := doc.append_from_file(path, state)
	print("GLTF_LOAD_ERR=", err)
	if err == OK:
		var root := doc.generate_scene(state)
		print("ROOT=", root.name, " ", root.get_class())
		_dump(root, "")
		var anims := root.find_children("*", "AnimationPlayer", true, false)
		print("ANIM_PLAYERS=", anims.size())
		for ap in anims:
			var a := ap as AnimationPlayer
			print("AP ", a.name, " anims=", a.get_animation_list())
		var skels := root.find_children("*", "Skeleton3D", true, false)
		print("SKELETONS=", skels.size())
		for sk in skels:
			var s := sk as Skeleton3D
			var bnames: Array[String] = []
			for i in s.get_bone_count():
				bnames.append(s.get_bone_name(i))
			print("SKEL ", s.name, " count=", s.get_bone_count(), " bones=", bnames)
		root.free()
	quit()

func _dump(n: Node, ind: String) -> void:
	var extra := ""
	if n is MeshInstance3D:
		var m := (n as MeshInstance3D).mesh
		if m != null:
			extra = " aabb=" + str(m.get_aabb()) + " surf=" + str(m.get_surface_count())
	if n is Node3D:
		extra += " pos=" + str((n as Node3D).position) + " scl=" + str((n as Node3D).scale)
	print(ind, n.name, " (", n.get_class(), ")", extra)
	for c in n.get_children():
		_dump(c, ind + "  ")
