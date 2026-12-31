extends "res://tools/world/full_play_core.gd"
## Runs, hops and dodges Kael back and forth over a join in Vareth's ground (z -42) and says where he
## sinks or hangs. --bare-seams: without the strips that cover the joins.
func _ready() -> void:
	GameState.use_save_slot("capture"); GameState.reset_progress()
	game = load(GAME_SCENE).instantiate(); add_child(game)
	await _wait(0.8)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed="): seed(int(a.substr(7)))
	var t = game.vareth.terrain
	var stuck := 0
	var runs := 0
	while clock < 260.0:
		var x := randf_range(-239.0, -226.0)
		var up := 1.0 if randf() < 0.5 else -1.0
		var z := -42.0 - up * 2.0
		game._place_player(Vector3(x, t.height_at(x, z) + 1.0, z), 0.0)
		game.player_health = game.player_max_health
		await _frames(6)
		var d := Vector3(randf_range(-1.0, 1.0), 0, up)
		var how := randi() % 3
		move_dir(d, true)
		for i in 45:
			await get_tree().physics_frame
			if how == 1 and i == 14: await tap(KEY_C)
			if how == 2 and i == 10: await tap(KEY_SPACE)
			var sunk: float = t.height_at(kpos().x, kpos().z) - (kpos().y - 0.9)
			if sunk > 0.45:
				stuck += 1
				print("SEAM sunk %.2f at %s way %d" % [sunk, kpos().snapped(Vector3.ONE * 0.1), how])
				break
		release_all()
		runs += 1
	print("SEAM runs %d stuck %d" % [runs, stuck])
	get_tree().quit()
