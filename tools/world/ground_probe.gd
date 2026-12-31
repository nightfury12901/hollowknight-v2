extends Node
## Drops a ray on points of the map and says what is there and what the height field claims.  -- --at=x,z --at=x,z
func _ready() -> void:
	GameState.use_save_slot("capture"); GameState.reset_progress()
	var g = load("res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn").instantiate()
	add_child(g)
	for i in 30: await get_tree().physics_frame
	var sp = g._get_direct_space_state()
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--at="): continue
		var p := a.substr(5).split(",")
		var at := Vector3(float(p[0]), 0, float(p[1]))
		var said := []
		var ex: Array[RID] = []
		for k in 5:
			var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 60, at + Vector3.DOWN * 120, 1, ex)
			var h: Dictionary = sp.intersect_ray(q)
			if h.is_empty(): break
			ex.append(h["rid"])
			said.append("%s %.1f" % [h["collider"].name, h["position"].y])
		print("GROUND ", at, " field ", snappedf(g.hf.height_at(at.x, at.z), 0.1), " hits ", said)
	get_tree().quit()
