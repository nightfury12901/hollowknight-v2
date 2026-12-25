extends Node
## Prints ground heights and the first solid hit from above at points given as --at=x,z;x,z
func _ready() -> void:
	GameState.use_save_slot("capture")
	GameState.reset_progress()
	var game = (load("res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn") as PackedScene).instantiate()
	add_child(game)
	for i in 20:
		await get_tree().physics_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at="):
			for q in a.substr(5).split(";"):
				var c := q.split(",")
				var x := float(c[0])
				var z := float(c[1])
				var top := float(c[2]) if c.size() > 2 else 200.0
				var reg = game.region_for(Vector3(x, 60, z))
				var t = reg.get("terrain")
				var s := "%s h=%.1f" % [q, t.height_at(x, z) if t != null and t.has_method("height_at") else 0.0]
				for up in 3:
					var hit: Dictionary = get_viewport().world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, top, z), Vector3(x, -80, z)))
					if hit.is_empty():
						break
					top = hit.position.y - 0.6
					s += "  hit=%.2f %s" % [hit.position.y, str((hit.collider as Node).get_path()).right(40)]
				print("PROBE ", s)
	get_tree().quit()
