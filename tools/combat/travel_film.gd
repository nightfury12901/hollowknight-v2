extends "res://tools/combat/combat_suite.gd"
## Shadow Step against the Sentinel, filmed: into his shadow, and out of a corner.  --write-movie, --fixed-fps 30
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.use_save_slot("travel_film")
	GameState.reset_progress()
	GameState.set_flag("cine.opening.seen")
	game = (load(GAME_SCENE) as PackedScene).instantiate()
	add_child(game)
	await _wait(1.2)
	var c = game.combat
	var seen := [false]
	place(Vector2(1.0, 4.0), 0.0)
	game.start_encounter("sentinel")
	var t := now()
	while (game.motion_lock or now() - t < 2.0) and now() - t < 14.0: await _frames(3)
	var e: Node3D = game.enemy
	get_tree().physics_frame.connect(func():
		if is_instance_valid(game) and game.sentinel_boss != null:
			game.sentinel_boss.cooldown = 99.0
			if c.travel.on and not seen[0]: print("FILM frame ", Engine.get_frames_drawn())
			seen[0] = c.travel.on)
	for s in [[Vector2(1.0, 1.0), 4.5, 0, true], [Vector2(-7.5, -7.4), 1.8, 0, true], [Vector2(9.0, -5.9), 1.8, KEY_S, false], [Vector2(1.0, 2.0), 3.0, KEY_A, false]]:
		release_all()
		game.player_health = game.player_max_health
		c.since_dodge = 9.0
		var out: Vector2 = (Vector2(1.0, -3.0) - s[0]).normalized()
		place(s[0], atan2(-out.x, -out.y))
		e.global_position = Vector3(s[0].x + out.x * s[1], e.global_position.y, s[0].y + out.y * s[1])
		e.look_at(Vector3(s[0].x, e.global_position.y, s[0].y))
		if s[3]: c.toggle_lock()
		await _wait(1.3)
		if s[2] != 0: key(s[2], true)
		await _frames(1)
		await tap(KEY_C)
		await _wait(1.0)
		if s[3]: c.lock_target = null
	GameState.use_save_slot("main")
	get_tree().quit()
