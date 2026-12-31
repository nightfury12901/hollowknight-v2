extends Node
func _ready() -> void:
	await get_tree().process_frame
	get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn")
	await get_tree().create_timer(2.5).timeout
	var menu := get_tree().current_scene
	GameState.use_save_slot("boot_test")
	if "--go=continue" in OS.get_cmdline_user_args():
		menu._continue_game()
	else:
		menu._start_game()
	await get_tree().create_timer(1.0).timeout
	await get_tree().create_timer(12.0).timeout
	print("BOOT OK ", get_tree().current_scene.name, " fps ", Engine.get_frames_per_second())
	get_tree().quit()
