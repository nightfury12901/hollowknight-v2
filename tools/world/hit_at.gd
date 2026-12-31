extends "res://tools/world/full_play_core.gd"
## What stands round a point: --p=x,y,z  prints every body within half a metre of Kael's capsule there.
func _ready() -> void:
	GameState.use_save_slot("capture"); GameState.reset_progress()
	game = load(GAME_SCENE).instantiate(); add_child(game)
	await _wait(0.8)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--p="):
			var v := a.substr(4).split_floats(",")
			var p := Vector3(v[0], v[1], v[2])
			for b in OS.get_cmdline_user_args():
				if b.begins_with("--flags="):
					for f in b.substr(8).split(","): GameState.set_flag(f)
			game._place_player(p + Vector3(0, 0.95, 0), 0.0)
			await _wait(0.4)
			_probe_setup()
			for h in [0.1, 0.35, 0.8, 1.5]:
				for k in 8:
					var d := Vector3(cos(TAU * k / 8.0), 0, sin(TAU * k / 8.0))
					var o := Vector3(p.x, p.y + h, p.z)
					var r := _space.intersect_ray(PhysicsRayQueryParameters3D.create(o, o + d * 1.2, 7, _q.exclude))
					if not r.is_empty(): print("HIT h%.2f dir(%.1f,%.1f) at %s %s %s" % [h, d.x, d.z, (r.position as Vector3).snapped(Vector3.ONE * 0.01), _size(r.collider), str((r.collider as Node).get_path()).right(60)])
	get_tree().quit()

func _size(b: Node) -> String:
	for c in b.get_children():
		if c is CollisionShape3D and c.shape is BoxShape3D: return "box %s at %s" % [c.shape.size, c.global_position.snapped(Vector3.ONE * 0.01)]
	return "mesh"
