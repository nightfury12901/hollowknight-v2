extends "res://tools/world/full_play_core.gd"
## Where the river ice stands off the ground: --z=<z>, a cut across the ravine; ground and ice heights.
func _ready() -> void:
	GameState.use_save_slot("capture"); GameState.reset_progress()
	game = load(GAME_SCENE).instantiate(); add_child(game)
	await _wait(0.8)
	_probe_setup()
	for z in [-3.0, -7.0, -11.9]:
		var line := "z %.1f " % z
		for i in 26:
			var x := 74.0 + i * 0.5
			var from := Vector3(x, 1.0 if z > -10.5 or z < -13.5 else -4.0, z)
			var found := []
			var ex: Array = _q.exclude.duplicate()
			for k in 4:
				var q := PhysicsRayQueryParameters3D.create(from, Vector3(x, -16, z), 7, ex)
				q.hit_back_faces = true
				var r := _space.intersect_ray(q)
				if r.is_empty(): break
				found.append("%s%.2f" % [String(r.collider.name).trim_prefix("Collision_").left(4), r.position.y])
				ex.append(r.rid)
			line += "| %.1f %s " % [x, " ".join(found)]
		print("CUT ", line)
	get_tree().quit()
