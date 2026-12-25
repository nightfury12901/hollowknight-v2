extends Node
## Lists the meshes whose bounds cross a box: --box=x0,x1,y0,y1,z0,z1
func _ready() -> void:
	GameState.use_save_slot("capture")
	GameState.reset_progress()
	var game: Control = load("res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn").instantiate()
	add_child(game)
	for i in 5: await get_tree().process_frame
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--box="): continue
		var b := a.trim_prefix("--box=").split_floats(",")
		var box := AABB(Vector3(b[0], b[2], b[4]), Vector3(b[1] - b[0], b[3] - b[2], b[5] - b[4]))
		for n in game.find_children("*", "GeometryInstance3D", true, false):
			var g := n as GeometryInstance3D
			if n is MeshInstance3D and (n as MeshInstance3D).mesh != null:
				# count triangles that really enter the box
				var hits := 0
				var gb := g.global_transform * g.get_aabb()
				if not gb.intersects(box): continue
				var f := (n as MeshInstance3D).mesh.get_faces()
				var gt := g.global_transform
				for q in range(0, f.size(), 3):
					var v0 := gt * f[q]
					var v1 := gt * f[q + 1]
					var v2 := gt * f[q + 2]
					if not AABB(v0, Vector3.ZERO).expand(v1).expand(v2).intersects(box): continue
					if box.has_point(v0) or box.intersects_segment(v0, v1) or box.intersects_segment(v1, v2) or box.intersects_segment(v2, v0) or box.has_point(v1): hits += 1
				if hits > 0: print("BOX ", hits, " ", str(g.get_path()).right(90), " at ", g.global_position.snapped(Vector3.ONE * 0.1))
			elif n is MultiMeshInstance3D:
				var mm := (n as MultiMeshInstance3D).multimesh
				for i in mm.instance_count:
					var t := g.global_transform * mm.get_instance_transform(i)
					var ab := t * mm.mesh.get_aabb()
					if ab.intersects(box): print("BOX multi ", str(g.get_path()).right(70), " #", i, " at ", t.origin.snapped(Vector3.ONE * 0.1), " size ", ab.size.snapped(Vector3.ONE * 0.1))
	get_tree().quit()
