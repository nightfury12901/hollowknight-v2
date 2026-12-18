extends Node
## Frame-time measurement of the real game through the full ASCII path, vsync off.
##   Godot --path . res://tools/sanctuary/perf.tscn -- [--ascii-preset=N] [--no-material-pass]
const GAME_SCENE := "res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn"
var game: Control
const SPOTS := [
	["courtyard", Vector3(0, 0, -24), 180.0],
	["bastion", Vector3(-40, 0.6, 24), 60.0],
	["woods", Vector3(-74, 0, -34), 90.0],
	["sanctum", Vector3(0, -23, 12), 0.0],
	["bells", Vector3(-34, -21, 31), 0.0],
]

func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	GameState.use_save_slot("capture")
	GameState.reset_progress()
	GameState.set_flag("boss.sentinel.defeated")
	game = (load(GAME_SCENE) as PackedScene).instantiate() as Control
	add_child(game)
	for i in range(10):
		await get_tree().process_frame
	var total := 0.0
	for s in SPOTS:
		var p: Vector3 = s[1]
		if p.y == 0.0:
			p.y = game.hf.height_at(p.x, p.z) + 1.0
		game._place_player(p, deg_to_rad(float(s[2])))
		var t0 := Time.get_ticks_usec()
		while Time.get_ticks_usec() - t0 < 1000000:
			await get_tree().process_frame
		var frames := 0
		t0 = Time.get_ticks_usec()
		while Time.get_ticks_usec() - t0 < 3000000:
			await get_tree().process_frame
			frames += 1
		var ms := 3000.0 / float(frames)
		total += ms
		print("PERF %-10s %.2f ms/frame (%.0f fps)" % [s[0], ms, 1000.0 / ms])
	print("PERF_AVG %.2f ms" % (total / SPOTS.size()))
	get_tree().quit()
