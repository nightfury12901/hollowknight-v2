extends "res://tools/combat/combat_test.gd"
## Scenes and memories one at a time, as stills, or checked without a window:
##   story_lab.tscn -- --cinematics --story --do=opening[,meet_sentinel..] [--at=x,y,z,yaw] [--flags=a,b] [--stills=dir] [--every=0.5]
##   --do=mem:<place id>   runs what a place runs           --do=walk:<glimpse id>   stands where it can be seen
##   --do=all              every scene there is: starts, ends, and gives Kael, camera and HUD back

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var o := {}
	for a in OS.get_cmdline_user_args():
		if a.contains("="):
			o[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	seed(4)
	GameState.use_save_slot("story_lab" + String(o.get("slot", "")))
	GameState.reset_progress()
	for f in String(o.get("flags", "")).split(",", false):
		if f.contains("="): GameState.set_flag(f.get_slice("=", 0), int(f.get_slice("=", 1)))
		else: GameState.set_flag(f)
	if not String(o.get("do", "")).begins_with("opening") and o.get("do", "") != "all":
		GameState.set_flag("cine.opening.seen")
	game = (load(GAME_SCENE) as PackedScene).instantiate()
	add_child(game)
	await _wait(1.0)
	if o.has("at"):
		var v := String(o["at"]).split_floats(",")
		if v[2] > 600.0:
			game.open_far_at(Vector3(v[0], v[1], v[2]))
			await _wait(0.5)
		game._place_player(Vector3(v[0], v[1], v[2]), deg_to_rad(v[3]) if v.size() > 3 else 0.0)
		await _wait(2.4)
	t0 = _ms()
	var dir := String(o.get("stills", ""))
	var every := float(o.get("every", "0.5"))
	var ids := Array(String(o.get("do", "opening")).split(",", false))
	if ids == ["all"]:
		ids = []
		for ch in game.story.chapters:
			ids.append_array(ch.SCENES)
	for id in ids:
		await _one(String(id), dir, every, float(o.get("secs", "0")))
	print("STORY LAB SUMMARY pass=%d fail=%d" % [pass_n, fail_n])
	await get_tree().process_frame
	get_tree().quit(1 if fail_n > 0 else 0)

func _one(id: String, dir: String, every: float, secs: float) -> void:
	var st = game.story
	var cn = game.cinematic
	var ran := true
	for ch in st.chapters:      # a scene of a far kingdom is played there
		if not id in ch.SCENES or not ch.get("LAND") is Vector3: continue
		var land: Vector3 = ch.LANDS.get(id, ch.LAND) if ch.get("LANDS") is Dictionary else ch.LAND
		if game.far_of(game.player.global_position) != game.far_of(land) or ch.get("LANDS") is Dictionary and game.player.global_position.distance_to(land) > 60.0:
			game.open_far_at(land)
			await _wait(0.4)
			game._place_player(land, PI)
			await _wait(0.9)
	if id == "stay":      # only stands there: what comes, comes
		pass
	elif id.begins_with("mem:") or id.begins_with("walk:") or id.begins_with("fight:"):
		for ch in st.chapters:
			for e in ch.places():
				if "mem:" + String(e["id"]) == id and e.has("run"):
					(e["run"] as Callable).call()
			if id.begins_with("mem:") and ch.has_method(id.trim_prefix("mem:")):
				ch.call(id.trim_prefix("mem:"))
		if id.begins_with("fight:"):
			game.start_encounter(id.trim_prefix("fight:"))
	elif id == "end:warden":      # its last blow, and what it says after
		GameState.set_flag("cine.meet_warden.seen")
		game.start_encounter("warden")
		await _wait(0.5)
		var b = game.combat._legacy.ctl if game.combat._legacy.get("ctl") != null else game.boss_ctl
		while b.state in ["intro", "arrive", "roar"] or b.t < 0.2 and t0 < 0:
			key(KEY_ESCAPE, true)
			await _wait(0.1)
			key(KEY_ESCAPE, false)
			await _wait(0.1)
		b.phase = 3
		b.fell = true
		b._hang_ring()
		b.pinned = true
		b.doomed = true
		await _wait(0.8)
		game.combat.paired.begin(b.kill_move(), "kills")
	elif not (cn.active and cn.cine_id == id):
		ran = st.scene(id)
		check(ran and cn.active, id + ": the scene starts")
	var t := 0.0
	var next := 0.0
	var i := 0
	var most := 0
	while t < 150.0:
		await get_tree().process_frame
		var dt := 1.0 / 60.0 if dir != "" else get_process_delta_time()
		t += dt
		most = maxi(most, cn.actors.size())
		if dir != "" and t >= next:
			next += every
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%s_%03d.jpg" % [dir, id.replace(":", "_"), i], 0.88)
			i += 1
		if secs > 0.0:
			if t > secs:
				return
		elif not cn.active and not st.remembering() and t > 0.5:
			break
	check(t < 150.0, "%s: it ends (%.1f s, %d bodies)" % [id, t, most])
	await _wait(0.4)
	if not id.contains(":"):
		check(GameState.has_flag("cine.%s.seen" % id), id + ": it is not shown twice")
	check(not cn.active and cn.actors.is_empty() and game.kael_model.scene == "" and (not is_instance_valid(game.sword_grip) or game.sword_grip.visible), id + ": Kael and his sword are his own again")
	check(absf(game.camera.fov - cn._was_fov) < 12.0 and game.hud.visible, id + ": the view and the HUD are back")
