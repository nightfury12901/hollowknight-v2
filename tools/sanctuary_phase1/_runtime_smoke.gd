extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load("res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn") as PackedScene
	if packed == null:
		push_error("Active ASCII gameplay scene failed to load")
		quit(1)
		return
	var game := packed.instantiate()
	root.add_child(game)
	for _frame in range(20):
		await process_frame
	var environment := game.find_child("LastSanctuaryEnvironment", true, false)
	if environment == null:
		push_error("Active game has no LastSanctuaryEnvironment")
		quit(1)
		return
	var mm_count := environment.find_children("*", "MultiMeshInstance3D", true, false).size()
	var body_count := environment.find_children("*", "StaticBody3D", true, false).size()
	print("SANCTUARY_SMOKE multimesh_batches=", mm_count, " static_bodies=", body_count)
	quit(0)
