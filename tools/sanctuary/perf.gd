extends Node
## Frame-time measurement of the real game through the full ASCII path, vsync off.
##   Godot --path . res://tools/sanctuary/perf.tscn --
const GAME_SCENE := "res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn"
var game: Control
const SPOTS := [
	["courtyard", Vector3(0, 0, -24), 180.0],
	["bastion", Vector3(-40, 0.6, 24), 60.0],
	["woods", Vector3(-74, 0, -34), 90.0],
	["sanctum", Vector3(0, -23, 12), 0.0],
	["bells", Vector3(-34, -21, 31), 0.0],
]

## --vareth measures the Vareth areas instead (y 0 = on the terrain; else an explicit floor).
const VARETH_SPOTS := [
	["v_gorge", Vector3(-175, 0, -14), 90.0],
	["v_approach", Vector3(-240, 0, 2), 90.0],
	["v_canopy", Vector3(-226, 0, -80), 180.0],
	["v_river", Vector3(-296, 0, 112), 90.0],
	["v_hearthward", Vector3(-312, 0, 4), 90.0],
	["v_hollow", Vector3(-275, -17, -40), 90.0],
	["v_aqueduct", Vector3(-344, 0, 60), 90.0],
	["v_grove", Vector3(-408, 0, -114), 90.0],
	["v_riverroad", Vector3(-436, 0, 164), 90.0],
	["v_sanctum", Vector3(-450, -3, 30), 90.0],
	["v_basin", Vector3(-440, -23, -30), 180.0],
]

## --aetherion measures the Aetherion areas.
const AETHERION_SPOTS := [
	["a_causeway", Vector3(118, 52.1, -4), 270.0],
	["a_approach", Vector3(150, 0, -4), 270.0],
	["a_bridge", Vector3(215, 0, -4), 270.0],
	["a_plaza", Vector3(366, 0, -8), 270.0],
	["a_aqueduct", Vector3(304, 74.2, -84), 0.0],
	["a_gallery", Vector3(298, 65.6, -120), 80.0],
	["a_houses", Vector3(396, 92.2, 80), 300.0],
	["a_nest", Vector3(372, 108.2, 112), 210.0],
	["a_sanctum", Vector3(499, 84.4, -28), 20.0],
	["a_mine", Vector3(476, 72.3, 60), 250.0],
]

## --ashen / --drowned: the two far regions (they are built on the way in).
const ASHEN_SPOTS := [["h_gate", Vector3(0, 0, 760), 180.0], ["h_town", Vector3(-24, 20.6, 896), 0.0], ["h_town_s", Vector3(0, 21, 860), 180.0], ["h_anvil", Vector3(131, 0, 975), 180.0],
	["h_fallen", Vector3(-118, 0, 915), 90.0], ["h_citadel", Vector3(0, 37.5, 1150), 180.0], ["h_hall", Vector3(0, 37.5, 1178), 0.0]]
const DROWNED_SPOTS := [["t_gate", Vector3(0, 0, 1545), 180.0], ["t_mile", Vector3(0, 12.6, 1622), 180.0], ["t_mile_n", Vector3(0, 12.6, 1690), 0.0], ["t_garden", Vector3(100, 11.0, 1724), 90.0],
	["t_nave", Vector3(-120, 9.0, 1724), 180.0], ["t_aqueduct", Vector3(0, 0, 1804), 180.0], ["t_palace", Vector3(0, 15.4, 1852), 180.0], ["t_court", Vector3(0, 14.6, 1932), 180.0]]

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
	var spots: Array = VARETH_SPOTS if OS.get_cmdline_user_args().has("--vareth") else SPOTS
	if OS.get_cmdline_user_args().has("--aetherion"):
		spots = AETHERION_SPOTS
	for far in ["ashen", "drowned"]:
		if OS.get_cmdline_user_args().has("--" + far):
			spots = ASHEN_SPOTS if far == "ashen" else DROWNED_SPOTS
			game.open_far_at(spots[0][1])
	for s in spots:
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
	print("PERF_AVG %.2f ms" % (total / spots.size()))
	get_tree().quit()
