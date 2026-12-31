extends Node
## Loads the save written by playtest.tscn through the CONTINUE path and checks the world state.
func _ready() -> void:
	GameState.use_save_slot("playtest")
	GameState.reset_progress()
	GameState.continue_requested = true
	var game = load("res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn").instantiate()
	add_child(game)
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 1500:
		await get_tree().process_frame
	var cp: Array = GameState.checkpoint.get("pos", [0, 0, 0])
	var p: Vector3 = game.player.global_position
	print("CT checkpoint=", GameState.checkpoint.get("label", ""), " player=", p)
	print("CT ", "PASS" if p.distance_to(Vector3(cp[0], cp[1], cp[2])) < 3.0 else "FAIL", " player at checkpoint")
	print("CT ", "PASS" if GameState.has_flag("region.sanctuary.complete") else "FAIL", " region flag after continue")
	print("CT ", "PASS" if game.region.location("West").statues[0].rotation_degrees.y == -45.0 * 0 else "FAIL", " solved statue restored (Arden faces north)")
	print("CT ", "PASS" if GameState.has_flag("door.west_gate.open") else "FAIL", " door flags")
	var shut := []
	for d in get_tree().get_nodes_in_group("world_doors"):
		if GameState.has_flag(d.flag_id()) and not d.is_open: shut.append(d.door_id)
	print("CT ", "PASS" if shut.is_empty() else "FAIL", " opened doors still stand open ", shut)
	GameState.use_save_slot("main")
	get_tree().quit()
