extends Node
## Pictures of every screen, in the running game. ui_shots.tscn -- --out=<dir>
var game
var out := "."
func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
	GameState.use_save_slot("capture")
	GameState.reset_progress()
	var menu = (load("res://scenes/main/main_menu.tscn") as PackedScene).instantiate()
	add_child(menu)
	await _snap("title", 20)
	menu._show(menu._page)
	await _snap("settings", 6)
	menu.queue_free()
	GameState.use_save_slot("capture")
	game = (load("res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn") as PackedScene).instantiate()
	add_child(game)
	for i in 40:
		await get_tree().process_frame
	if game.cinematic != null and game.cinematic.active and game.cinematic.has_method("skip"):
		game.cinematic.skip()
	for f in ["zone.courtyard.visited", "zone.archive.entered", "zone.vareth.gorge", "zone.vareth.approach", "zone.vareth.hearthward", "zone.vareth.canopy", "zone.vareth.river", "zone.vareth.aqueduct", "zone.vareth.hollow_roots", "zone.vareth.sanctum", "zone.vareth.basin", "vareth.watch.lit", "npc.nera.met", "dlg.joric.meet", "dlg.ilyra.intro",
			"zone.aetherion.approach", "zone.aetherion.cloudfall", "zone.aetherion.orison", "zone.aetherion.observatory", "zone.aetherion.suspended", "zone.aetherion.aqueduct", "npc.orin.met", "npc.ione.asked", "npc.cass.asked", "puzzle.v_light.seen", "lore.threshold_record", "lore.v_threshold_marker", "lore.archive_roll_of_the_seven", "lore.a_alignment_rule", "lore.a_three_horizons", "vey.1",
			"waystone.The Ruined Courtyard", "waystone.Hearthward", "waystone.Orison", "waystone.The Eastern Hospice", "route.sanctuary.beacon", "visited.The Broken Approach", "visited.The Eastern Hospice", "visited.The Whispering Woods", "visited.The Western Bastion", "visited.The Northern Watchtower", "visited.The Frozen Aqueduct"]:
		GameState.set_flag(f)
	GameState.flags["clue.a_align.t"] = 170
	for i in 40:
		await get_tree().process_frame
	game._place_player(Vector3(356.8, 94.1, -60.4), 0.9)
	game.camera_yaw = 0.9
	for i in 60:
		await get_tree().process_frame
	game.start_dialogue("orin")
	await _snap("line", 40)
	for i in 400:
		if not game.dialogue_ui.choices.is_empty():
			break
		if i % 4 == 0:
			game.dialogue_ui.advance()
		await get_tree().process_frame
	await _snap("talk", 30)
	game.dialogue_ui._end()
	game._open_journal()
	for t in [0, 1, 2, 3, 4]:
		game.journal_ui._go(t)
		await _snap("j%d" % t, 5)
	game.journal_ui.close()
	game.open_map()
	for v in 4:
		game.map_ui.view = v
		game.map_ui.queue_redraw()
		await _snap("m%d" % v, 5)
	game.map_ui.close()
	game._toggle_pause()
	await _snap("pause", 8)
	get_tree().paused = false
	get_tree().quit()

func _snap(n: String, frames: int) -> void:
	for i in frames:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(out + "/" + n + ".png")
