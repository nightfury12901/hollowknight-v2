extends Node
## How long the game stands still when a fight, or the Monarch's basin, is first made; and again, when everything is in memory.
##   godot --path . res://tools/world/hitch.tscn -- --who=monarch,oathbroken
const GAME := "res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn"
func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	GameState.use_save_slot("hitch")
	GameState.reset_progress()
	var g = load(GAME).instantiate()
	add_child(g)
	for i in 90: await get_tree().process_frame
	var who := "monarch,sentinel,gatebreaker,oathbroken,ilyra,warden"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--who="): who = a.substr(6)
	for id in who.split(","):
		for go in 2:
			var c: Vector3 = g.encounters[id]["center"]
			g.combat_dir.clear_all()
			var grove := 0
			if id == "monarch":
				var t := Time.get_ticks_usec()
				g.monarch_grove(false)
				grove = Time.get_ticks_usec() - t
				for i in 200:
					t = Time.get_ticks_usec()
					await get_tree().process_frame
					grove = maxi(grove, Time.get_ticks_usec() - t)
			g._place_player(c + Vector3(0, 1.4, 9), 0.0)
			for i in 20: await get_tree().process_frame
			var t1 := Time.get_ticks_usec()
			g.start_encounter(id)
			var made := Time.get_ticks_usec() - t1
			var worst := 0
			for i in 60:
				var t2 := Time.get_ticks_usec()
				await get_tree().process_frame
				worst = maxi(worst, Time.get_ticks_usec() - t2)
			print("HITCH %s pass %d: worst frame of the basin %.0f ms, made in %.0f ms, worst frame after %.0f ms" % [id, go, grove * 0.001, made * 0.001, worst * 0.001])
			g._end_encounter(false)
			for i in 30: await get_tree().process_frame
	get_tree().quit()
