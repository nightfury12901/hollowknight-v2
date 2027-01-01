extends "res://tools/world/title_shot.gd"
## Walks the Sanctuary like a player for a minute, then starts a fight, and writes down every moment the game stands still:
## how long, where, and what was made in it (graphics programs, nodes, memory).
##   stand_still.tscn -- [--secs=60] [--fight=sentinel]
const ROAD := [Vector3(1.5, 0, -117), Vector3(0, 0, -100), Vector3(0, 0, -80), Vector3(0, 0, -50), Vector3(0, 0, -24), Vector3(-14, 0, -6), Vector3(0, 0, 10), Vector3(14, 0, 0), Vector3(0, 0, -24), Vector3(0, 0, -50), Vector3(0, 0, -80)]
var t_was := 0
var made := {}
var long := []
var t_pre := 0
var t_post := 0
var cache := 0

func stamp() -> int:
	var t := 0
	for f in DirAccess.get_files_at("user://vulkan"): t = maxi(t, FileAccess.get_modified_time("user://vulkan/" + f))
	return t

func _counts() -> Dictionary:
	var m := Performance
	return {"mesh": int(m.get_monitor(m.PIPELINE_COMPILATIONS_MESH)), "draw": int(m.get_monitor(m.PIPELINE_COMPILATIONS_DRAW)), "surface": int(m.get_monitor(m.PIPELINE_COMPILATIONS_SURFACE)), "special": int(m.get_monitor(m.PIPELINE_COMPILATIONS_SPECIALIZATION)), "nodes": int(m.get_monitor(m.OBJECT_NODE_COUNT)), "res": int(m.get_monitor(m.OBJECT_RESOURCE_COUNT)), "mb": OS.get_static_memory_usage() >> 20, "video": int(m.get_monitor(m.RENDER_VIDEO_MEM_USED)) >> 20}

func look(what: String) -> void:
	var now := Time.get_ticks_usec()
	var c := _counts()
	var ms := (now - t_was) * 0.001
	if t_was > 0 and ms > 90.0:
		var d := {}
		for k in c:
			if c[k] != made[k]: d[k] = c[k] - made[k]
		print("STILL %5.0f ms at %5.1f s  %-10s %s  scripts %.0f drawing %.0f  %s %s" % [ms, now * 1e-6, what, game.player.global_position.round(), (t_pre - t_was) * 0.001, (t_post - t_pre) * 0.001, d, "cache written" if stamp() != cache else ""])
		long.append(ms)
	cache = stamp()
	t_was = now
	made = c

func _run() -> void:
	land = "sanctuary"
	GameState.use_save_slot("stand_still")
	await boot()
	GameState.set_flag("boss.sentinel.defeated", false)
	mem("loaded")
	RenderingServer.frame_pre_draw.connect(func(): t_pre = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func(): t_post = Time.get_ticks_usec())
	var frames := 0
	var t0 := Time.get_ticks_msec()
	var secs := float(arg("secs", "60"))
	var p: Vector3 = ROAD[0]
	var leg := 0
	game.motion_lock = true
	while Time.get_ticks_msec() - t0 < secs * 1000.0:
		var to: Vector3 = ROAD[leg % ROAD.size()]
		var dt := minf(get_process_delta_time(), 0.1)
		p = p.move_toward(to, 7.0 * dt)
		if p.distance_to(to) < 0.5: leg += 1
		game.player.global_position = Vector3(p.x, game.hf.height_at(p.x, p.z) + 1.1, p.z)
		game.player.velocity = Vector3.ZERO
		if "camera_yaw" in game: game.camera_yaw = lerp_angle(game.camera_yaw, atan2(-(to.x - p.x), -(to.z - p.z)) + sin(frames * 0.01) * 0.8, 0.05)
		await get_tree().process_frame
		look("walk")
		frames += 1
	print("WALK frames %d, %.1f a second, stood still %d times, %.1f s in all, longest %.0f ms" % [frames, frames / secs, long.size(), long.reduce(func(a, b): return a + b, 0.0) * 0.001, long.max() if long else 0.0])
	game.motion_lock = false
	long.clear()
	game._open_journal()
	for i in 20:
		await get_tree().process_frame
		look("journal")
	game.journal_ui.close()
	var id := arg("fight", "sentinel")
	game.combat_dir.clear_all()
	game._place_player(game.encounters[id]["center"] + Vector3(0, 1.4, 9), 0.0)
	game.start_encounter(id)
	for i in 900:
		await get_tree().process_frame
		look("fight")
	game.save_now("")
	for i in 30:
		await get_tree().process_frame
		look("save")
	mem("end")
