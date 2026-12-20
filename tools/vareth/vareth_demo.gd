extends "res://tools/sanctuary/demo.gd"
## Scripted gameplay recording of Vareth, driven through real input events (WASD / Space / F / mouse /
## number keys / M). Cuts use the game's fade and are printed as DEMO lines; between segments the
## flags a player would have earned off-camera are set. Kael is invulnerable so the take cannot end.
##   Godot --path . --write-movie ../shots/vareth_demo.avi --fixed-fps 30 res://tools/vareth/vareth_demo.tscn

const VARETH_MAX_SECONDS := 330.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.use_save_slot("demo")
	GameState.reset_progress()
	game = load(GAME_SCENE).instantiate()
	add_child(game)
	get_tree().create_timer(VARETH_MAX_SECONDS, true, false, true).timeout.connect(func():
		print("DEMO_WATCHDOG_QUIT")
		get_tree().quit())
	await wait(1.0)
	await run()
	print("DEMO_DONE")
	GameState.use_save_slot("main")
	get_tree().quit()

func ground(x: float, z: float) -> float:
	return game.hf.height_at(x, z) + 1.0

func it_near(verb: String, p: Vector3, radius: float) -> Interactable:
	var best: Interactable = null
	var bd := radius
	for n in get_tree().get_nodes_in_group("interactables"):
		var ia := n as Interactable
		var d := ia.global_position.distance_to(p)
		if ia.verb == verb and d < bd and ia.is_usable():
			bd = d
			best = ia
	return best

## Steps up to an interactable (at its own height) and presses F.
func use_at(ia: Interactable, times: int = 1, back: float = 1.4, gap: float = 0.6) -> void:
	if ia == null:
		print("DEMO missing interactable")
		return
	var target := ia.global_position
	var away: Vector3 = game.player.global_position - target
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else Vector3.BACK
	var pos: Vector3 = target + away * back
	pos.y = target.y + 1.0
	var yaw := yaw_to(pos, target)
	game._place_player(pos, yaw)
	game.camera_yaw = yaw
	await wait(0.45)
	for i in range(times):
		var f = game.focused_interactable
		if f == ia:
			await tap(KEY_F, gap)
		else:
			print("DEMO focus mismatch want=", ia.interact_id, " got=", (f as Interactable).interact_id if f != null else "none", " (used directly)")
			ia.use(game)
			await wait(gap)

func use_id(id: String, times: int = 1, gap: float = 0.6) -> void:
	await use_at(find_it(id), times, 1.4, gap)

func close_reading() -> void:
	await wait(1.6)
	if game.journal_ui.active:
		game.journal_ui.close()
	get_tree().paused = false
	await wait(0.3)

func walk_for(yaw: float, seconds: float) -> void:
	game.camera_yaw = yaw
	key(KEY_W, true)
	var t := 0.0
	while t < seconds:
		game.camera_yaw = lerp_angle(game.camera_yaw, yaw, 0.2)
		await wait(0.1)
		t += 0.1
	key(KEY_W, false)
	await wait(0.2)

## Fights the current encounter with the sword for up to `seconds` (or until it ends).
func fight(seconds: float, target: Callable = Callable()) -> void:
	var t := 0.0
	while t < seconds and not game.current_encounter.is_empty() and is_instance_valid(game.enemy):
		var ep: Vector3 = target.call() if target.is_valid() else game.enemy.global_position
		var yaw := yaw_to(game.player.global_position, ep)
		game.camera_yaw = lerp_angle(game.camera_yaw, yaw, 0.35)
		var d: float = Vector2(game.player.global_position.x - ep.x, game.player.global_position.z - ep.z).length()
		if d < 2.2:
			key(KEY_W, false)
		elif d > 2.9:
			key(KEY_W, true)
		await click()
		await wait(0.3)
		t += 0.38
	key(KEY_W, false)

func dialogue_through(choice: int = 1, max_lines: int = 40) -> void:
	var guard := 0
	while game.dialogue_ui.active and guard < max_lines:
		guard += 1
		if game.dialogue_ui.choices.size() > 0:
			await wait(1.4)
			await tap(KEY_1 + choice - 1, 1.6)
		else:
			await wait(1.5)
			await tap(KEY_F, 0.2)

func run() -> void:
	for f in ["door.ancient_way.open", "door.vareth_waygate.open", "npc.ilyra.trial_passed", "boss.sentinel.defeated", "door.vareth_far.open"]:
		GameState.set_flag(f)
	game.player_health = game.player_max_health

	# 1. Out of the Ancient Way into the Root-Cut Gorge.
	await cut("Ancient Way -> Lower Falls", Vector3(-124.0, ground(-124.0, -12.0), -12.0), PI * 0.5, 12.0, 6.0)
	await walk_for(PI * 0.5, 6.0)
	await tap(KEY_SPACE, 0.5)
	await walk_for(PI * 0.45, 2.0)

	# 2. The hidden cave behind the falls: scarred root, then through the water.
	await cut("falls / hidden cave", Vector3(-171.4, ground(-171.4, -18.4), -18.4), 0.0, 18.0, 6.5)
	await wait(0.8)
	await use_at(it_near("Climb", Vector3(-171.4, game.player.global_position.y, -20.4), 3.0), 1, 1.2)
	await wait(3.6)
	await walk_for(0.0, 2.6)
	await use_id("cache:v_falls_cave")
	await wait(1.6)

	# 3. The Verdant Approach: a root husk, then the Rootbound Gate.
	await cut("Rootbound Gate", Vector3(-241.0, ground(-241.0, 2.0), 2.0), PI * 0.5, 16.0, 6.5)
	await walk_for(PI * 0.5, 1.2)
	await fight(10.0)
	await use_id("v_gate:valve")
	await wait(2.0)
	await use_id("v_gate:crank_a")
	await wait(1.6)
	GameState.add_item("key.v_gate_gear", 1)
	await use_id("v_gate:gear")
	await wait(1.2)
	await use_id("v_gate:crank_b")
	await wait(1.0)
	game.camera_yaw = PI * 0.5
	game.camera_distance = 9.0
	await wait(4.0)

	# 4. The Briar Stag.
	await cut("Briar Stag", Vector3(-226.0, ground(-226.0, -40.0), -40.0), yaw_to(Vector3(-226, 0, -40), Vector3(-236, 0, -52)), 18.0, 8.0)
	await wait(0.6)
	await fight(12.0)
	print("DEMO state gate=", GameState.has_flag("puzzle.v_gate.solved"), " cave=", GameState.has_flag("cache.v_falls_cave.opened"))

	# 5. The Whispering Canopy: up the scarred root, onto the decks, to the Elder Beech's plate.
	await cut("Whispering Canopy", Vector3(-219.0, ground(-219.0, -62.0), -62.0), 0.0, 14.0, 6.0)
	await use_at(it_near("Climb", game.player.global_position, 6.0), 1, 1.2)
	await wait(3.4)
	await walk_for(yaw_to(game.player.global_position, Vector3(-226.0, 0.0, -88.0)), 2.5)
	await use_id("v_canopy:plate")
	await close_reading()
	game.camera_pitch = deg_to_rad(8.0)
	await wait(1.2)

	# 6. The River of Returning: the relief's pattern on the sluices.
	await cut("River regulator", Vector3(-299.0, ground(-299.0, 99.0), 99.0), PI, 16.0, 7.0)
	await use_id("v_river:sluice_1")
	await wait(0.8)
	await use_id("v_river:sluice_3")
	await wait(1.2)
	game.camera_yaw = yaw_to(game.player.global_position, Vector3(-278.0, 0.0, 132.0))
	game.camera_distance = 10.0
	await wait(2.4)
	print("DEMO state canopy=", GameState.has_flag("puzzle.v_canopy.solved"), " river=", GameState.has_flag("puzzle.v_river.solved"))

	# 7. Hearthward: the village and Nera Vale.
	await cut("Hearthward", Vector3(-296.0, ground(-296.0, 8.0), 8.0), PI * 0.5, 14.0, 7.0)
	await walk_for(PI * 0.5, 3.0)
	var nera := find_it("npc:nera")
	if nera != null:
		await use_at(nera, 1, 1.8)
		await dialogue_through(1, 5)
		if game.dialogue_ui.active:
			game.dialogue_ui._end()
	await wait(0.4)

	# 8. The Overgrown Aqueduct.
	await cut("Overgrown Aqueduct", Vector3(-344.0, ground(-344.0, 60.0), 60.0), PI * 0.5, 20.0, 9.0)
	await wait(1.2)
	await use_id("v_aq:diverter")
	await wait(0.8)
	await use_id("v_aq:plug")
	await wait(0.8)
	await use_id("v_aq:crane")
	await wait(1.6)
	print("DEMO state aqueduct=", GameState.has_flag("puzzle.v_aqueduct.solved"))

	# 9. The Rootbound Sanctum: the water-lock, the Three Living Seals, Heartwood Alignment.
	game.vareth.refresh_from_state()
	await cut("Sanctum water-lock", Vector3(-436.0, -3.0, 30.0), PI * 0.5, 10.0, 6.0)
	await walk_for(PI * 0.5, 2.4)
	await cut("Three Living Seals", Vector3(-452.0, -3.0, 5.0), 0.0, 22.0, 6.0)
	for id in ["v_seal:1", "v_seal:1", "v_seal:2", "v_seal:2"]:
		await use_id(id, 1, 0.8)
	await wait(1.4)
	await cut("Heartwood Alignment", Vector3(-406.0, -23.0, -30.0), 0.0, 4.0, 5.0)
	for id in ["v_ring:1", "v_ring:1", "v_ring:1", "v_ring:3", "v_ring:3"]:
		await use_id(id, 1, 0.8)
	game.camera_pitch = deg_to_rad(-12.0)
	await wait(2.2)
	print("DEMO state seals=", GameState.has_flag("puzzle.v_seals.solved"), " heartwood=", GameState.has_flag("puzzle.v_heartwood.solved"))

	# 10. The Rootbound Monarch.
	await cut("Heartwood Basin / Monarch", Vector3(-440.0, -23.0, -27.0), PI, 16.0, 8.0)
	await wait(2.6)
	await fight(14.0)
	if game.monarch != null:
		game.enemy_health = game.enemy_max_health * 0.59
		game._damage_enemy(2.0, "SWORD HIT")
		game.camera_yaw = yaw_to(game.player.global_position, Vector3(-440.0, 0.0, -58.0))
		game.camera_pitch = deg_to_rad(4.0)
		game.camera_distance = 10.0
		await wait(3.2)
		var node_spot: Vector3 = game.monarch.NODE + Vector3(2.2, 1.0, 0.6)
		await cut("growth node", node_spot, yaw_to(node_spot, game.monarch.NODE), 12.0, 6.0)
		await fight(6.0)
		if game.monarch != null:
			game.enemy_health = game.enemy_max_health * 0.26
			game._damage_enemy(2.0, "SWORD HIT")
		await wait(2.0)
		await cut("phase 3", Vector3(-440.0, -23.0, -40.0), PI, 16.0, 8.0)
		await fight(6.0)
		if game.monarch != null and not game.current_encounter.is_empty():
			game.enemy_health = 20.0
			while game.monarch != null and not game.monarch.defeated:
				await fight(1.0)
		await wait(3.0)
		await dialogue_through(1)
		await wait(3.0)
		print("DEMO state monarch=", GameState.has_flag("boss.monarch.defeated"), " offered=", GameState.has_flag("boss.monarch.offered"))

	# 11. The map.
	await tap(KEY_M, 3.5)
	await tap(KEY_M, 0.8)
	if game.dialogue_ui.active:
		game.dialogue_ui._end()
