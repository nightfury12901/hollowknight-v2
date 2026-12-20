extends Node
## Scripted gameplay recording of the Last Sanctuary, driven through real input events
## (WASD / Space / C / F / mouse buttons / number keys go through Input.parse_input_event and the
## game's own _input). Between segments it cuts with the game's fade and sets the progression flags
## a player would have earned off-camera; every cut is listed in DEMO lines on stdout.
## Kael is kept invulnerable so the take cannot end early. Record with Movie Maker:
##   Godot --path . --write-movie shots/sanctuary_demo.avi --fixed-fps 30 res://tools/sanctuary/demo.tscn

const GAME_SCENE := "res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn"
var game: Node
var _cut_done := false
const MAX_SECONDS := 260.0   # hard stop: the recording can never run away


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.use_save_slot("demo")
	GameState.reset_progress()
	game = load(GAME_SCENE).instantiate()
	add_child(game)
	get_tree().create_timer(MAX_SECONDS, true, false, true).timeout.connect(func():
		print("DEMO_WATCHDOG_QUIT")
		get_tree().quit())
	await wait(1.0)
	await run()
	print("DEMO_DONE")
	GameState.use_save_slot("main")
	get_tree().quit()

func _process(_d: float) -> void:
	if is_instance_valid(game) and game.get("player") != null:
		game.player_iframes = 999.0

func d_far(gm) -> bool:
	return is_instance_valid(gm.enemy) and gm.player.global_position.distance_to(gm.enemy.global_position) < 2.0

func wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, false).timeout

func key(code: Key, pressed: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = code
	ev.physical_keycode = code
	ev.pressed = pressed
	Input.parse_input_event(ev)

func tap(code: Key, gap: float = 0.25) -> void:
	key(code, true)
	await wait(0.06)
	key(code, false)
	await wait(gap)

func click(button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.pressed = true
	ev.position = get_viewport().get_visible_rect().size * 0.5
	Input.parse_input_event(ev)
	await wait(0.05)
	var up := ev.duplicate() as InputEventMouseButton
	up.pressed = false
	Input.parse_input_event(up)

func yaw_to(from: Vector3, to: Vector3) -> float:
	var d := to - from
	return atan2(-d.x, -d.z)

func cut(label: String, pos: Vector3, yaw: float, pitch_deg: float = 14.0, dist: float = 6.0) -> void:
	print("DEMO cut -> ", label)
	# Lambdas capture locals by value, so completion is signalled through a member variable.
	_cut_done = false
	game.fade_transition(func():
		game._place_player(pos, yaw)
		game.camera_yaw = yaw
		game.camera_pitch = deg_to_rad(pitch_deg)
		game.camera_distance = dist
		_cut_done = true, 0.25)
	var guard := 0
	while not _cut_done and guard < 120:
		guard += 1
		await get_tree().process_frame
	await wait(0.6)

func find_it(id: String) -> Interactable:
	for n in get_tree().get_nodes_in_group("interactables"):
		if (n as Interactable).interact_id == id:
			return n
	return null

## Steps up to an interactable (placed `back` metres away, facing it) and presses F `times`.
func press_at(id: String, times: int = 1, back: float = 1.3, side: Vector3 = Vector3.ZERO, gap: float = 0.55) -> void:
	var it := find_it(id)
	if it == null:
		print("DEMO missing interactable ", id)
		return
	var target := it.global_position
	var away: Vector3 = side if side != Vector3.ZERO else (game.player.global_position - target)
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else Vector3.BACK
	var pos: Vector3 = target + away * back
	pos.y = game.player.global_position.y
	var yaw := yaw_to(pos, target)
	game._place_player(pos, yaw)
	game.camera_yaw = yaw
	await wait(0.35)
	var f = game.focused_interactable
	if f == null or (f as Interactable).interact_id != id:
		print("DEMO focus mismatch want=", id, " got=", (f as Interactable).interact_id if f != null else "none", " it_pos=", target, " player=", game.player.global_position)
	for i in range(times):
		await tap(KEY_F, gap)

func run() -> void:
	# 1. The Broken Approach: walk down the road, jump, shadow step.
	print("DEMO segment approach")
	game.camera_yaw = game.player.rotation.y
	await wait(1.6)
	key(KEY_W, true)
	await wait(2.2)
	await tap(KEY_SPACE, 0.7)
	await wait(1.2)
	await tap(KEY_C, 0.6)
	await wait(1.4)
	key(KEY_W, false)
	await wait(0.4)

	# 2. The Corrupted Sentinel, fought with the sword and Shadow Arts.
	await cut("courtyard / Sentinel", Vector3(-1.0, 1.2, -16.0), PI, 16.0, 7.0)
	key(KEY_W, true)
	var t := 0.0
	var used := 0
	while t < 60.0 and not GameState.has_flag("boss.sentinel.defeated"):
		if is_instance_valid(game.enemy):
			var yaw := yaw_to(game.player.global_position, game.enemy.global_position)
			game.camera_yaw = lerp_angle(game.camera_yaw, yaw, 0.35)
			var d: float = game.player.global_position.distance_to(game.enemy.global_position)
			if d < 2.6:
				key(KEY_W, false)
			elif d > 3.4:
				key(KEY_W, true)
		await click()
		if t > 5.0 + used * 4.0:
			await tap([KEY_E, KEY_Q, KEY_R][used % 3], 0.1)
			used += 1
		if used % 4 == 3 and d_far(game):
			await tap(KEY_C, 0.1)
		await wait(0.38)
		t += 0.43 + (0.16 if used > 0 else 0.0)
	key(KEY_W, false)
	print("DEMO sentinel defeated=", GameState.has_flag("boss.sentinel.defeated"))
	await wait(2.0)
	if not GameState.has_item("sigil.gatewarden"):
		GameState.add_item("sigil.gatewarden")   # off-camera: the fight ran past the take

	# 3. The Seven Blades in the Western Bastion keep (five statues set off-camera).
	var west = game.region.location("West")
	for i in range(7):
		if i != 2 and i != 5:
			GameState.set_flag("seven_blades.dir." + str(i), int(west.FOUNDERS[i]["dir"]))
	GameState.add_item("sword.seventh")
	GameState.set_flag("seven_blades.sword_placed")
	game.region.refresh_from_state()
	await cut("Western Bastion / Seven Blades", Vector3(-50.5, 0.6, 32.0), PI * 0.5, 30.0, 7.5)
	await wait(0.8)
	for i in [2, 5]:
		var turns := posmod(int(west.FOUNDERS[i]["dir"]) - int(GameState.get_flag("seven_blades.dir." + str(i), west.FOUNDERS[i]["start"])), 8)
		var centre := Vector3(-51.0, 0.0, 32.0)
		var it := find_it("seven_blades:" + str(i))
		var out := it.global_position - centre
		out.y = 0.0
		await press_at("seven_blades:" + str(i), turns, 1.2, -out.normalized(), 0.5)
		await wait(0.4)
	await wait(2.2)
	print("DEMO seven blades solved=", GameState.has_flag("puzzle.seven_blades.solved"))

	# 4. The Seven-Bell Vigil in the Sunken Archive.
	await cut("Sunken Archive / Bell Chamber", Vector3(-34.0, -21.0, 33.0), 0.0, 14.0, 6.0)
	await press_at("lore:vigil_mural", 1, 1.4, Vector3.BACK)
	await wait(2.2)
	await tap(KEY_F, 0.3)   # close the record
	if game.journal_ui.active:
		game.journal_ui.close()
	get_tree().paused = false
	var arch = game.region.location("Archive")
	for sym in arch.VIGIL_ORDER:
		await press_at("bell:" + sym, 1, 0.9, Vector3.BACK, 0.75)
	await wait(2.0)
	print("DEMO bells solved=", GameState.has_flag("puzzle.seven_bells.solved"))

	# 5. The Guardian's Sanctum: Ilyra's verdict and the promise.
	for f in ["puzzle.shadow_oath.solved", "trial.started", "enc.oathbroken.defeated"]:
		GameState.set_flag(f)
	for n in range(1, 8):
		GameState.set_flag("trial.pillar." + str(n))
	for d in ["sanctum_seal", "archive_arena_east", "archive_arena_west", "archive_records"]:
		GameState.set_flag("door." + d + ".open")
	game.region.refresh_from_state()
	# Enter from the south stair and walk the processional axis toward the colossus.
	await cut("Guardian's Sanctum / Ilyra", Vector3(0.0, -23.0, 14.0), 0.0, 4.0, 6.5)
	key(KEY_W, true)
	await wait(3.6)
	key(KEY_W, false)
	await wait(0.8)
	await press_at("npc:ilyra", 1, 2.2, Vector3.BACK, 1.6)   # speak with Ilyra
	var guard := 0
	while game.dialogue_ui.active and guard < 40:
		guard += 1
		if game.dialogue_ui.choices.size() > 0:
			await wait(1.4)
			await tap(KEY_1, 1.6)
		else:
			await tap(KEY_F, 1.7)
	await wait(1.5)
	print("DEMO trial passed=", GameState.has_flag("npc.ilyra.trial_passed"))

	# 6. The Vareth Waygate at the end of the root-cut gorge.
	var gy: float = game.hf.height_at(-118.0, -12.0) + 1.2
	await cut("Root-cut gorge / Vareth Waygate", Vector3(-116.5, gy, -12.0), PI * 0.5, 12.0, 6.5)
	key(KEY_W, true)
	await wait(0.6)
	key(KEY_W, false)
	await press_at("route:vareth", 1, 1.4, Vector3.RIGHT)
	await wait(3.2)
	# Down the Ancient Way's stair toward the far door to Vareth.
	game.camera_yaw = PI * 0.5
	key(KEY_W, true)
	await wait(3.4)
	key(KEY_W, false)
	await wait(2.0)
	print("DEMO vareth reached=", GameState.has_flag("zone.vareth_gorge.reached"))
