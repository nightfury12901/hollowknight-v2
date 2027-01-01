extends "res://tools/combat/combat_test.gd"
## The woman at the fire, played: walk up, press F, hear her out; then again for the short answer.
##   teller_test.tscn -- --cinematics --story

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.use_save_slot("teller_test")
	GameState.reset_progress()
	GameState.set_flag("cine.opening.seen")
	game = (load(GAME_SCENE) as PackedScene).instantiate()
	add_child(game)
	await _wait(1.0)
	var ch = game.story.chapters[0]
	check(is_instance_valid(ch._her_body), "she is there")
	var h: Vector3 = ch._her.global_position
	var from: Vector3 = game.story.floor_(ch.gy(3.0, -63.0))
	game._place_player(from + Vector3.UP, ch.toward(from, h))
	await _wait(1.0)
	for i in 900:
		if not game.motion_lock: break
		await get_tree().physics_frame
	for i in 300:      # towards her, and on for a while when he is stopped
		move_dir(h - kpos())
		await get_tree().physics_frame
	release_all()
	await _wait(0.4)
	var d: float = Vector2(game.player.global_position.x - h.x, game.player.global_position.z - h.z).length()
	check(d > 0.5 and d < 3.0, "Kael walks up to her and not through her (%.2f m)" % d)
	await _press()
	check(game.cinematic.active and game.cinematic.cine_id == "teller", "F: she tells it")
	var t := 0.0
	while game.cinematic.active and t < 80.0:
		await get_tree().process_frame
		t += get_process_delta_time()
	check(t > 40.0 and t < 62.0, "it lasts %.0f s" % t)
	await _wait(1.0)
	await _press()
	check(not game.cinematic.active, "F again: not the whole tale twice")
	await _wait(1.5)
	check(GameState.has_flag("cine.teller.seen"), "it is remembered")
	var ap := ch._her_body.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	check(ap.current_animation == "Talk", "she speaks the short answer (%s)" % ap.current_animation)
	print("TELLER SUMMARY pass=%d fail=%d" % [pass_n, fail_n])
	get_tree().quit(1 if fail_n > 0 else 0)

func _press() -> void:
	key(KEY_F, true)
	await _wait(0.12)
	key(KEY_F, false)
	await _wait(0.4)
