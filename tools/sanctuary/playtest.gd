extends Node
## Automated playthrough of the Last Sanctuary through the real game scene. Drives the same code
## paths a player does: walking into zones and encounters, pressing interact on Interactables,
## choosing dialogue options, killing encounters with the real damage function, jumping with the
## real controller, and saving / loading. Prints "PT PASS" / "PT FAIL" lines and a summary.
##   Godot --path . res://tools/sanctuary/playtest.tscn

const GAME_SCENE := "res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn"

var game: Node
var passed := 0
var failed := 0
var failures: PackedStringArray = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.use_save_slot("playtest")
	GameState.reset_progress()
	game = load(GAME_SCENE).instantiate()
	add_child(game)
	await _wait(1.5)
	await _run()
	print("PT SUMMARY passed=", passed, " failed=", failed)
	for f in failures:
		print("PT FAILED: ", f)
	GameState.use_save_slot("main")
	get_tree().quit()

func _process(_d: float) -> void:
	if is_instance_valid(game) and game.get("player") != null:
		game.player_iframes = 999.0   # the test is about progression, not survival

func check(name: String, cond: bool, detail: String = "") -> void:
	if cond:
		passed += 1
		print("PT PASS ", name)
	else:
		failed += 1
		failures.append(name + " " + detail)
		print("PT FAIL ", name, " ", detail)

func _wait(seconds: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < int(seconds * 1000.0):
		await get_tree().process_frame

func _frames(n: int) -> void:
	for i in range(n):
		await get_tree().physics_frame

func tp(p: Vector3, yaw: float = 0.0, seat: bool = false) -> void:
	if seat:
		p.y = game.hf.height_at(p.x, p.z) + 1.0
	game._place_player(p, yaw)
	await _frames(4)

func it(id: String) -> Interactable:
	for n in get_tree().get_nodes_in_group("interactables"):
		if (n as Interactable).interact_id == id:
			return n
	return null

func use(id: String) -> bool:
	var i := it(id)
	if i == null:
		check("interactable exists " + id, false)
		return false
	if i.is_blocked():
		print("PT note: ", id, " blocked: ", i.prompt_text())
		return false
	i.use(game)
	await _frames(2)
	_close_ui()
	return true

func _close_ui() -> void:
	if game.journal_ui.active:
		game.journal_ui.close()
	get_tree().paused = false

func read(lore_id: String) -> void:
	game.show_record(lore_id)
	await _frames(2)
	_close_ui()

## Runs a conversation. `picks` are choice ids taken in order when choices appear.
func talk(npc: String, picks: Array) -> void:
	game.start_dialogue(npc)
	await _talk_loop(picks)

func _talk_loop(picks: Array) -> void:
	var d = game.dialogue_ui
	var guard := 0
	while d.active and guard < 400:
		guard += 1
		if d.choices.size() > 0 and d._choices_box.get_child_count() > 0:
			var want: String = picks.pop_front() if picks.size() > 0 else ""
			var idx := 0
			for i in range(d.choices.size()):
				if String(d.choices[i].get("id", "")) == want:
					idx = i
			d._choose(idx)
		else:
			d.advance()
		await get_tree().process_frame

func kill_current(label: String) -> void:
	var guard := 0
	while not game.current_encounter.is_empty() and guard < 600:   # the colossus has an intro, a halo tear and a finisher
		guard += 1
		# A great foe on its knees waits for the finishing blow; an ordinary one does not end it.
		game._damage_enemy(30.0, "FINISHING BLOW" if game.boss_ctl != null and game.boss_ctl.get("ending") == true else "TEST")
		await _frames(2)
	check(label + " defeated", game.current_encounter.is_empty())

func _run() -> void:
	# --- Start and traversal -------------------------------------------------------------------
	check("starts at the Broken Approach", game.player.global_position.distance_to(Vector3(1.5, game.player.global_position.y, -117.0)) < 2.0, str(game.player.global_position))
	check("main quest active", Quests.status("main.unfinished_vigil") == "active", Quests.status("main.unfinished_vigil"))
	await tp(Vector3(0.0, 0.0, -14.0), 0.0, false)
	await tp(Vector3(-20.0, 0.0, 20.0), 0.0, true)
	await _wait(0.6)
	var held := 0
	while game.motion_lock and held < 600:      # the Sentinel wakes as he passes: his entrance is watched to its end
		held += 1
		await get_tree().physics_frame
	check("the Sentinel's entrance lets him go", not game.motion_lock, "%d frames" % held)
	await _wait(0.3)
	var y0: float = game.player.global_position.y
	check("grounded before jump", game.player.is_on_floor(), str(y0))
	game.jump_buffer_t = 0.15
	var peak := y0
	for i in range(30):
		await get_tree().physics_frame
		peak = maxf(peak, game.player.global_position.y)
	check("SPACE jump rises ~1 m", peak - y0 > 0.8 and peak - y0 < 1.5, "rise=" + str(peak - y0))
	await _wait(0.8)
	check("lands again after jump", game.player.is_on_floor())
	# Shadow Step is now C (base _dodge) and Space no longer dodges.
	var ev := InputEventKey.new()
	ev.keycode = KEY_C
	ev.pressed = true
	game._input(ev)
	check("C triggers Shadow Step", game.dodge_time > 0.0 or game.combat.travel.on)
	await _wait(0.8)
	# Mantle over the fallen viaduct span.
	await tp(Vector3(1.5, 0.0, -106.6), PI, true)
	var mantles := 0
	for n in get_tree().get_nodes_in_group("interactables"):
		if (n as Interactable).verb == "Climb over" and game.region.is_ancestor_of(n):   # Sanctuary only
			mantles += 1
	check("viaduct mantle points exist", mantles == 2)
	# --- Courtyard and Sentinel ----------------------------------------------------------------
	await tp(Vector3(-6.0, 0.0, -28.0), PI, true)
	await _wait(0.5)
	check("courtyard visited", GameState.has_flag("zone.courtyard.visited"))
	check("main stage -> Sentinel", Quests.stage_index("main.unfinished_vigil") == 1, str(Quests.stage_index("main.unfinished_vigil")))
	check("West Gate sealed before the Sigil", it("gate:west").is_blocked())
	check("Archive door sealed before the Sigil", it("archive:door").is_blocked())
	await tp(Vector3(0.0, 0.0, -6.0), 0.0, true)
	await _wait(0.5)
	check("Sentinel encounter starts in the arena", game.current_encounter == "sentinel", game.current_encounter)
	await kill_current("Sentinel")
	check("Sigil dropped", GameState.has_item("sigil.gatewarden"))
	check("Sentinel stays dead (flag)", GameState.has_flag("boss.sentinel.defeated"))
	await _wait(0.3)
	check("XP gained", GameState.experience > 0 or GameState.player_level > 1)
	# --- Hospice and Joric ----------------------------------------------------------------------
	await tp(Vector3(45.0, 3.2, -29.0), PI)
	await talk("joric", ["favour", "leave"])
	check("Joric gave draughts", GameState.item_count("consumable.ember_draught") >= 2, str(GameState.item_count("consumable.ember_draught")))
	check("Joric quest started", Quests.status("side.quartermasters_ledger") == "active")
	await read("maren_1")
	check("Maren quest started", Quests.status("side.sister_maren") == "active")
	check("cellar locked without key", it("hospice:cellar").is_blocked())
	game.player_health = 40.0
	game.drink_draught()
	check("H drinks a draught (heal)", game.player_health > 40.0)
	# --- Watchtower ------------------------------------------------------------------------------
	await read("maren_2")
	# --- West Gate -------------------------------------------------------------------------------
	await tp(Vector3(-97.0, 0.0, -4.5), PI * 0.5, true)
	await use("gate:west")
	check("West Gate opens with the Sigil", GameState.has_flag("door.west_gate.open"))
	check("Vareth Waygate sealed before the trial", it("route:vareth").is_blocked())
	# --- Woods shrine -----------------------------------------------------------------------------
	await tp(Vector3(-74.0, 0.0, -36.0), PI * 0.5, true)
	game.current_encounter = game.current_encounter # (woods shade may engage; leave it)
	await read("woods_shrine_marker")
	check("Seventh Place quest started", Quests.status("side.seventh_place") == "active")
	await use("woods:roots")
	check("roots severed", GameState.has_flag("path.woods_roots.cut"))
	var wv = game.region.location("West")
	for i in range(3):
		var guard := 0
		while int(GameState.get_flag("woods.stone." + str(i), wv.waystones[i]["start"])) != int(wv.waystones[i]["dir"]) and guard < 8:
			guard += 1
			await use("woods:stone" + str(i))
	check("woods stones solved", GameState.has_flag("puzzle.woods_stones.solved"))
	await use("woods:sword")
	check("Seventh Blade taken", GameState.has_item("sword.seventh"))
	check("Seventh Place complete", Quests.status("side.seventh_place") == "complete")
	check("pine charm reward", GameState.has_item("relic.pine_charm"))
	if not game.current_encounter.is_empty():
		await kill_current("woods shade")
	# --- Bastion: Seven Blades ---------------------------------------------------------------------
	await tp(Vector3(-50.0, 0.6, 32.0), PI * 0.5)
	if not game.current_encounter.is_empty():
		await kill_current("bastion shade")
	check("vault sealed before puzzle", not GameState.has_flag("door.bastion_vault.open"))
	await use("seven_blades:6")   # places the sword
	check("Seventh Blade placed", GameState.has_flag("seven_blades.sword_placed"))
	for i in range(7):
		var guard := 0
		while int(GameState.get_flag("seven_blades.dir." + str(i), wv.FOUNDERS[i]["start"])) != int(wv.FOUNDERS[i]["dir"]) and guard < 8:
			guard += 1
			await use("seven_blades:" + str(i))
	check("Seven Blades solved", GameState.has_flag("puzzle.seven_blades.solved"))
	check("vault door open", GameState.has_flag("door.bastion_vault.open"))
	var blades_found := 0
	for bl in wv.statue_blades:
		if bl != null:
			blades_found += 1
	check("seven founder monuments with blades", wv.statues.size() == 7 and blades_found == 7, str(blades_found))
	check("solved blades glow", wv.statue_blades[0].material_override != null)
	await use("bastion:vault_enter")
	await _wait(1.3)
	check("vault crypt reachable", game.player.global_position.y < -8.0, str(game.player.global_position))
	await use("bastion:vault_exit")
	await _wait(1.3)
	check("climb back to the court", game.player.global_position.y > -2.0, str(game.player.global_position))
	var dmg_before: float = game.damage_mult
	await use("chest.vault_chest_a")
	await use("chest.vault_chest_b")
	check("insignia recovered", GameState.has_item("insignia.joric"))
	check("Oathsteel Fitting raises damage", game.damage_mult > dmg_before, str(dmg_before) + "->" + str(game.damage_mult))
	check("chest is one-shot", not it("chest.vault_chest_a").is_usable())
	# --- Joric reward -----------------------------------------------------------------------------
	var hp_before: float = game.player_max_health
	await talk("joric", ["give", "leave"])
	check("Joric quest complete", Quests.status("side.quartermasters_ledger") == "complete")
	check("cellar key + knot", GameState.has_item("key.supply_cellar") and GameState.has_item("relic.quartermasters_knot"))
	check("knot raises max health", game.player_max_health > hp_before)
	await use("hospice:cellar")
	await _wait(1.2)
	check("cellar reachable", game.player.global_position.y < -3.0, str(game.player.global_position))
	await use("chest.hospice_cellar")
	await use("hospice:cellar_up")
	await _wait(1.2)
	# --- Frozen Aqueduct ----------------------------------------------------------------------------
	await tp(Vector3(80.0, 4.6, -10.5), PI)
	# A fall into the ravine before the wheel turns must not trap the player.
	var ladder := it("Climb:the aqueduct ladder")
	check("ravine ladder exists", ladder != null)
	if ladder != null:
		game.player.global_position = ladder.global_position + Vector3(0.0, 1.2, 0.5)
		await _frames(30)
		check("ladder reachable from the ravine floor", game.player.global_position.y < -6.0 and game.player.global_position.distance_to(ladder.global_position) < 2.6)
		ladder.use(game)
		await get_tree().create_timer(4.5).timeout
		check("ladder climbs out of the ravine", game.player.global_position.y > 3.5 and absf(game.player.global_position.z + 12.0) < 2.4)
		print("PT ladder top ", game.player.global_position)
	await read("aqueduct_plaque")
	check("Aqueduct quest started", Quests.status("side.frozen_aqueduct") == "active")
	await use("aqueduct:ice")
	await use("aqueduct:gate_c")
	await use("aqueduct:gate_b")   # 1 -> 2
	check("not solved with half race", not GameState.has_flag("puzzle.aqueduct.solved"))
	await use("aqueduct:gate_a")   # 1 -> 2
	await use("aqueduct:gate_c")   # 1 -> 2
	check("aqueduct solved", GameState.has_flag("puzzle.aqueduct.solved"))
	check("archive gallery drained", GameState.has_flag("archive.gallery.drained"))
	await tp(Vector3(72.0, 4.6, -10.5), PI)
	await use("aqueduct:lift_down")
	await _wait(4.2)
	check("lift reached ravine floor", game.player.global_position.y < -4.0, str(game.player.global_position))
	check("Aqueduct quest complete", Quests.status("side.frozen_aqueduct") == "complete")
	# --- Sunken Archive ------------------------------------------------------------------------------
	await tp(Vector3(0.0, 0.0, 97.5), PI, true)
	for z in [98.0, 98.8, 99.4]:      # whatever he stands nearest to, the prompt is the thing that can be done
		await tp(Vector3(0.0, 0.0, z), PI, true)
		await _wait(0.2)
		check("shut door offers the Sigil at %.1f" % z, game.focused_interactable == it("archive:door"), "" if game.focused_interactable == null else game.focused_interactable.prompt_text())
	await use("archive:door")
	check("Archive door opens", GameState.has_flag("door.archive_main.open"))
	for z in [98.0, 98.8, 99.4]:
		await tp(Vector3(0.0, 0.0, z), PI, true)
		await _wait(0.2)
		check("open door offers the way down at %.1f" % z, game.focused_interactable == it("archive:enter"), "" if game.focused_interactable == null else game.focused_interactable.prompt_text())
	await _wait(0.3)
	await use("archive:enter")
	await _wait(1.4)
	check("archive entered", GameState.has_flag("zone.archive.entered"), str(game.player.global_position))
	check("main stage -> bells", Quests.stage_index("main.unfinished_vigil") == 3, str(Quests.stage_index("main.unfinished_vigil")))
	await tp(Vector3(-2.4, -21.0, 56.5), 0.0)
	await use("archive:inner_lever")
	check("inner shortcut opens", GameState.has_flag("door.archive_inner.open"))
	await use("chest.archive_stacks")
	await read("maren_3")
	check("Maren quest complete", Quests.status("side.sister_maren") == "complete")
	await use("archive:culvert_lever")
	check("culvert shortcut opens", GameState.has_flag("door.archive_culvert.open"))
	# Counterweight: overweight first, then the right six.
	await tp(Vector3(-26.0, -21.0, 52.0), 0.0)
	await use("archive:weight3")
	await use("archive:weight4")
	check("overweight resets the cage", not GameState.has_flag("cw.in.3") and not GameState.has_flag("cw.in.4") and not GameState.has_flag("puzzle.counterweight.solved"))
	await use("archive:weight2")
	await use("archive:weight4")
	check("counterweight solved at six", GameState.has_flag("puzzle.counterweight.solved"))
	var av = game.region.location("Archive")
	await _wait(1.5)
	check("portcullis raised", av.cw_gate.position.y > -19.0, str(av.cw_gate.position))
	# Bells: a wrong note resets; then the mural order.
	await tp(Vector3(-34.0, -21.0, 30.0), 0.0)
	await use("lore:vigil_mural")
	await use("bell:STAR")
	await use("bell:CROWN")
	check("wrong bell resets the vigil", av.vigil_progress == 0)
	for sym in av.VIGIL_ORDER:
		await use("bell:" + sym)
	check("Seven-Bell Vigil solved", GameState.has_flag("puzzle.seven_bells.solved"))
	check("tablet verses match puzzle order", av.VIGIL_VERSES.size() == 7 and String(av.VIGIL_VERSES[0][1]).contains("STAR") and String(av.VIGIL_VERSES[1][1]).contains("TOWER") and String(av.VIGIL_VERSES[2][1]).contains("BLADE") and String(av.VIGIL_VERSES[3][1]).contains("WAVE") and String(av.VIGIL_VERSES[4][1]).contains("FLAME") and String(av.VIGIL_VERSES[5][1]).contains("ROOT") and String(av.VIGIL_VERSES[6][1]).contains("CROWN"))
	check("records door open", GameState.has_flag("door.archive_records.open"))
	await read("threshold_record")
	# The archive opens this door on its next processed frame after the record closes; poll up
	# to 1 s rather than a fixed 3 frames (heavier frames made the fixed wait flaky).
	var door_wait := 0
	while not GameState.has_flag("door.archive_arena_west.open") and door_wait < 60:
		door_wait += 1
		await _frames(1)
	check("arena door opens after the record", GameState.has_flag("door.archive_arena_west.open"), "frames=" + str(door_wait))
	check("main stage -> shadow", Quests.stage_index("main.unfinished_vigil") == 5, str(Quests.stage_index("main.unfinished_vigil")))
	# Oath-Broken climax.
	await tp(Vector3(-38.0, -21.0, 8.0), 0.0)
	await _wait(0.4)
	check("Oath-Broken encounter starts", game.current_encounter == "oathbroken", game.current_encounter)
	await kill_current("Oath-Broken")
	check("arena east door opens", GameState.has_flag("door.archive_arena_east.open"))
	# Shadow of the Oath.
	await tp(Vector3(0.0, -21.0, 32.5), 0.0)
	for ray in [1, 3, 5, 7]:
		var guard := 0
		while av._shadow_facing(ray) != (ray + 4) % 8 and guard < 8:
			guard += 1
			await use("shadow:" + str(ray))
	check("Shadow of the Oath solved", GameState.has_flag("puzzle.shadow_oath.solved"))
	check("Sanctum seal open", GameState.has_flag("door.sanctum_seal.open"))
	# --- Guardian's Sanctum ------------------------------------------------------------------------
	await tp(Vector3(0.0, -23.0, -2.0), PI)
	check("lift sealed before trial", it("lift:sanctum_bottom").is_blocked())
	await talk("ilyra", ["defy"])
	await _frames(4)
	check("defiance starts the non-lethal duel", game.current_encounter == "ilyra", game.current_encounter)
	var hp: float = game.player_health
	game.player_iframes = 0.0
	game._damage_player(9999.0, Vector3.ZERO)
	check("duel cannot kill Kael", not game.player_dead and game.player_health >= 1.0, str(game.player_health))
	await kill_current("Ilyra (yields)")
	check("Ilyra yields, not killed", GameState.has_flag("enc.ilyra_duel.done"))
	await _frames(4)
	if game.dialogue_ui.active:
		await _talk_loop(["sheathe"])
	else:
		await talk("ilyra", ["sheathe"])
	check("trial started", GameState.has_flag("trial.started"))
	await _frames(3)
	check("Varynth sheathed in the Sanctum", game.combat_locked)
	var corr: float = GameState.corruption
	for n in range(1, 8):
		await talk("pillar_" + str(n), ["deflect" if n == 7 else "honest"])
	check("seven pillars answered", GameState.has_flag("trial.pillar.7") and GameState.has_flag("trial.pillar.1"))
	check("answers move corruption", GameState.corruption != corr, str(corr) + "->" + str(GameState.corruption))
	await talk("ilyra", ["promise_keep"])
	await _frames(4)
	check("trial passed", GameState.has_flag("npc.ilyra.trial_passed"))
	check("testimony received", GameState.has_item("record.ilyra_testimony"))
	check("Ancient Way open", GameState.has_flag("door.ancient_way.open"))
	check("Waygate unsealed", GameState.has_flag("door.vareth_waygate.open"))
	check("courtyard lift released", not it("lift:sanctum_bottom").is_blocked())
	await _frames(3)
	check("Varynth free again", not game.combat_locked)
	await use("lift:sanctum_bottom")
	await _wait(1.3)
	check("lift returns to courtyard", game.player.global_position.y > -1.0 and absf(game.player.global_position.z - 21.0) < 2.0, str(game.player.global_position))
	await use("lift:courtyard_top")
	await _wait(1.3)
	check("lift goes back down", game.player.global_position.y < -20.0)
	await tp(Vector3(-12.5, -23.0, 4.0), -PI * 0.5)
	await use("ancient_way:sanctum")
	await _wait(1.3)
	check("Ancient Way leads to the gorge", game.player.global_position.x < -105.0, str(game.player.global_position))
	# --- Exit to Vareth ------------------------------------------------------------------------------
	await tp(Vector3(-118.5, 0.0, -12.0), PI * 0.5, false)
	game._place_player(Vector3(-119.0, game.hf.height_at(-121.0, -12.0) + 1.2, -12.0), PI * 0.5)
	await _frames(3)
	await use("route:vareth")
	await _wait(2.6)
	check("Vareth gorge reached", GameState.has_flag("zone.vareth_gorge.reached"))
	var wp: Vector3 = game.player.global_position
	check("Kael walked through the Waygate into the Ancient Way", wp.x < -125.0 and absf(wp.z + 12.0) < 3.0, str(wp))
	check("no black screen on the Vareth exit", game.fade_rect.color.a < 0.05, str(game.fade_rect.color.a))
	var sp: PhysicsDirectSpaceState3D = game._get_direct_space_state()
	var rq := PhysicsRayQueryParameters3D.create(wp + Vector3.UP * 0.6, game.camera.global_position, 1 | 2, [game.player.get_rid()])
	check("camera clear of geometry in the Ancient Way", sp.intersect_ray(rq).is_empty(), str(game.camera.global_position))
	check("far door to Vareth opens", GameState.has_flag("door.vareth_far.open"))
	check("main quest complete", Quests.status("main.unfinished_vigil") == "complete", Quests.status("main.unfinished_vigil"))
	check("region complete flag", GameState.has_flag("region.sanctuary.complete"))
	# --- Future routes stay sealed --------------------------------------------------------------------
	for rid in ["route:frostbound", "route:aetherion", "route:ashen", "route:depths"]:
		check("future route marker " + rid, it(rid) != null)
	# --- Save / load round trip ------------------------------------------------------------------------
	game._sync_stats_to_state()
	var flags_before := GameState.flags.size()
	var draughts := GameState.item_count("consumable.ember_draught")
	var lvl := GameState.player_level
	check("save writes", GameState.save_game())
	GameState.reset_progress()
	check("reset clears", GameState.flags.size() == 0)
	check("load reads", GameState.load_game())
	check("flags restored", GameState.flags.size() == flags_before, str(GameState.flags.size()) + "/" + str(flags_before))
	check("inventory restored", GameState.item_count("consumable.ember_draught") == draughts)
	check("level restored", GameState.player_level == lvl)
	check("quests restored", Quests.status("main.unfinished_vigil") == "complete")
