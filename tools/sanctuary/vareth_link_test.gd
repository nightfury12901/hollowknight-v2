extends SceneTree
## Waygate -> Vareth -> Esc -> Sanctuary, with the real game as the running scene. Uses the
## "vareth_link_test" save slot so the player's own save is untouched.
##   Godot --path . --script res://tools/sanctuary/vareth_link_test.gd
const GAME := "res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn"
const VARETH := "res://scenes/vareth_poc/vareth_poc.tscn"

func _initialize() -> void:
	_run.call_deferred()

func _frames(n: int) -> void:
	for i in n:
		await process_frame

func _wait_scene(path: String, seconds: float) -> bool:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < int(seconds * 1000.0):
		await process_frame
		if current_scene != null and current_scene.scene_file_path == path:
			return true
	return false

func _run() -> void:
	var gs = root.get_node("GameState")
	gs.use_save_slot("vareth_link_test")
	gs.reset_progress()
	change_scene_to_file(GAME)
	print("VL game loaded=", await _wait_scene(GAME, 30.0))
	await _frames(30)
	var west = current_scene.region.location("West")
	var way := Vector3(west.WAY_X0 - 6.5, west.way_top + 1.2, west.WAY_Z)   # where walking the Way ends
	current_scene._place_player(way, PI * 0.5)
	await _frames(5)
	var way_pos: Vector3 = current_scene.player.global_position
	west._leave_for_vareth()
	var ok := await _wait_scene(VARETH, 20.0)
	print("VL vareth loaded=", ok, " flag=", gs.has_flag("zone.vareth_gorge.reached"))
	await _frames(20)
	var ev := InputEventKey.new()
	ev.keycode = KEY_ESCAPE
	ev.pressed = true
	root.push_input(ev)
	var back := await _wait_scene(GAME, 30.0)
	await _frames(40)
	var p: Vector3 = current_scene.player.global_position if back else Vector3.ZERO
	print("VL back in sanctuary=", back, " player=", p, " at_way=", p.distance_to(way_pos) < 3.0, " (way ", way_pos, ")")
	gs.use_save_slot("main")
	quit()
