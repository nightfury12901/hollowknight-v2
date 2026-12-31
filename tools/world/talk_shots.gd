extends Node
## Photographs who is speaking: walks Kael up to each named person and opens their dialogue.  -- --out=<dir>
func _ready() -> void:
	var out := "user://talk"
	var turn := 0.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--turn="): turn = float(a.substr(7))
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
	DirAccess.make_dir_recursive_absolute(out)
	GameState.use_save_slot("capture"); GameState.reset_progress()
	GameState.set_flag("npc.ilyra.trial_passed")
	var g = load("res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn").instantiate()
	add_child(g)
	for i in 30: await get_tree().process_frame
	var seen := {}
	for at in [Vector3.ZERO, Vector3(-320, 0, 0), Vector3(365, 84, -21)]:
		var reg = g.region_for(at)
		if seen.has(reg): continue
		seen[reg] = true
		if at != Vector3.ZERO:
			g._place_player(at + Vector3.UP * (3.0 if at.y > 1.0 else 12.0), 0.0)
			for i in 90: await get_tree().process_frame
		var only := ""
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--only="): only = a.substr(7)
		var folk: Array = []
		for id in reg.npc_all:
			for m in reg.npc_all[id]: folk.append([id, m])
		for e in folk:
			var id: String = e[0]
			var m = e[1]
			if only != "" and not id in only.split(","): continue
			if not is_instance_valid(m) or not m.is_visible_in_tree(): continue
			var n := m as Node3D
			var f: Vector3 = (n.get_parent() as Node3D).global_basis.z * -1.0
			var yaw := 0.0
			if "--hard" in OS.get_cmdline_user_args():      # too near, off to one side, and looking the other way
				f = f.rotated(Vector3.UP, [0.9, -0.9, 0.3, -1.4, 1.4][seen.size() + id.length() - 1 - 5 * ((seen.size() + id.length() - 1) / 5)])
				g._place_player(n.global_position + f * 0.95 + Vector3.UP * 0.95, atan2(-f.x, -f.z))
			elif turn != 0.0:      # come up to them from another side
				f = f.rotated(Vector3.UP, deg_to_rad(turn))
				g._place_player(n.global_position + f * 1.5 + Vector3.UP * 0.95, atan2(f.x, f.z))
			else:
				g._place_player(n.global_position + f * 1.9 + Vector3.UP * 0.95, yaw)
			g.camera_yaw = atan2(f.x, f.z)
			for i in 20: await get_tree().process_frame
			g.start_dialogue(id)
			var on: bool = g.dialogue_ui.active
			var t := Time.get_ticks_msec()
			while Time.get_ticks_msec() - t < 900: await get_tree().process_frame
			var head: Vector3 = g._head_of(n)
			var s: Vector2 = g.camera.unproject_position(head) / Vector2(g.render_viewport.size)
			print("TALK %s open=%s framed=%s at %.2f,%.2f dist %.1f" % [id, on, g._talk_at != Vector3.ZERO, s.x, s.y, g.camera.global_position.distance_to(head)])
			get_viewport().get_texture().get_image().save_png(out + "/" + id + str(folk.find(e)) + ".png")
			if g.dialogue_ui.active: g.dialogue_ui._end()
			for i in 45: await get_tree().process_frame
	get_tree().quit()
