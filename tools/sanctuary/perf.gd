extends Node
## Frame-time measurement of the real game through the full ASCII path, vsync off.
##   Godot --path . res://tools/sanctuary/perf.tscn --
const GAME_SCENE := "res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn"
var game: Control
const SPOTS := [
	["start", Vector3(2, 0, -100), 180.0],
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

const FROST_SPOTS := [["f_road", Vector3(0, 63, 2306), 180.0], ["f_bridge", Vector3(-4, 42.5, 2396), 180.0], ["f_ice", Vector3(4, 0, 2510), 180.0], ["f_spires", Vector3(128, 47, 2568), 180.0],
	["f_sanctum", Vector3(-122, 6, 2590), 180.0], ["f_city", Vector3(0, 0, 2584), 180.0], ["f_palace", Vector3(0, 73, 2704), 180.0], ["f_hours", Vector3(0, 73, 2766), 180.0], ["f_edge", Vector3(128, 42, 2736), 270.0]]
const DEPTHS_SPOTS := [["d_stair", Vector3(0, 47, 3118), 180.0], ["d_view", Vector3(0, 47, 3132), 180.0], ["d_mine", Vector3(92, 15, 3200), 180.0], ["d_quay", Vector3(44, 7, 3268), 180.0], ["d_city", Vector3(62, 9, 3306), 180.0],
	["d_west", Vector3(-86, 9, 3322), 180.0], ["d_root", Vector3(0, 21, 3424), 180.0], ["d_hall", Vector3(0, 33, 3500), 180.0], ["d_throne", Vector3(0, 33, 3546), 180.0], ["d_island", Vector3(-136, 153, 3240), 180.0]]

## Average, the worst hundredth of the frames, the single worst, and how many took more than twice the average (and over 25 ms).
static func figures(each: Array) -> String:
	var o := each.duplicate()
	o.sort()
	o.reverse()
	var sum := 0.0
	for e in o:
		sum += e
	var avg := sum / o.size()
	var n := maxi(1, o.size() / 100)
	var low := 0.0
	for i in n:
		low += o[i]
	low /= n
	return "%.2f ms/frame (%.0f fps)  1%% low %.0f fps  worst %.1f ms  spikes %d of %d" % [avg, 1000.0 / avg, 1000.0 / low, o[0], o.filter(func(e): return e > maxf(25.0, avg * 2.0)).size(), o.size()]

func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	GameState.use_save_slot("capture")
	GameState.reset_progress()
	GameState.set_flag("boss.sentinel.defeated")
	var from := Time.get_ticks_msec()
	game = (load(GAME_SCENE) as PackedScene).instantiate() as Control
	add_child(game)
	for i in range(10):
		await get_tree().process_frame
	print("PERF_LOAD game %.1f s" % ((Time.get_ticks_msec() - from) * 0.001))
	var total := 0.0
	var all := []
	var spots: Array = VARETH_SPOTS if OS.get_cmdline_user_args().has("--vareth") else SPOTS
	if OS.get_cmdline_user_args().has("--aetherion"):
		spots = AETHERION_SPOTS
	for far in ["ashen", "drowned", "frost", "depths"]:
		if OS.get_cmdline_user_args().has("--" + far):
			spots = {"ashen": ASHEN_SPOTS, "drowned": DROWNED_SPOTS, "frost": FROST_SPOTS, "depths": DEPTHS_SPOTS}[far]
			from = Time.get_ticks_msec()
			game.open_far_at(spots[0][1])
			await get_tree().process_frame
			await get_tree().process_frame
			print("PERF_LOAD %s %.1f s" % [far, (Time.get_ticks_msec() - from) * 0.001])
	for s in spots:
		var p: Vector3 = s[1]
		if p.y == 0.0:
			p.y = game.hf.height_at(p.x, p.z) + 1.0
		game._place_player(p, deg_to_rad(float(s[2])))
		var t0 := Time.get_ticks_usec()
		while Time.get_ticks_usec() - t0 < 1000000:
			await get_tree().process_frame
		var each := []
		t0 = Time.get_ticks_usec()
		var last := t0
		while last - t0 < 3000000:
			await get_tree().process_frame
			var now := Time.get_ticks_usec()
			each.append((now - last) * 0.001)
			last = now
		var ms := 3000.0 / float(each.size())
		total += ms
		all.append_array(each)
		print("PERF %-10s %s" % [s[0], figures(each)])
	print("PERF_AVG %.2f ms" % (total / spots.size()))
	print("PERF_ALL %s   memory %.0f MB   video %.0f MB" % [figures(all), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0, Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0])
	get_tree().quit()
