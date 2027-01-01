extends Node
## Stills from given spots. look_at.tscn -- --out=<prefix> ; each spot: name, feet, yaw
const SPOTS := [["start", Vector3(2, 0, -100), 180.0], ["court", Vector3(0, 0, -24), 180.0], ["gate", Vector3(0, 0, 60), 0.0], ["woods", Vector3(-50, 0, 0), 90.0]]
func _ready() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.trim_prefix("--out=")
	GameState.use_save_slot("capture")
	GameState.reset_progress()
	var game = (load("res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn") as PackedScene).instantiate()
	add_child(game)
	for i in 30: await get_tree().process_frame
	if game.cinematic != null and game.cinematic.active and game.cinematic.has_method("skip"): game.cinematic.skip()
	for s in SPOTS:
		var p: Vector3 = s[1]
		p.y = game.hf.height_at(p.x, p.z) + 1.0
		game._place_player(p, deg_to_rad(s[2]))
		game.camera_yaw = deg_to_rad(s[2])
		for i in 90: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_jpg(out + s[0] + ".jpg", 0.92)
	get_tree().quit()
