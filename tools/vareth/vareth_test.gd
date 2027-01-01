extends Node
## Vareth playtest through the real game scene and the real controller (keys held via Input
## events, not teleports, wherever the check is about walking). Prints "VT PASS" / "VT FAIL".
##   Godot --path . res://tools/vareth/vareth_test.tscn

const GAME_SCENE := "res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn"

var game: Node
var passed := 0
var failed := 0
var failures: PackedStringArray = []
var _log_t := 0
var allow_damage := false   # m9 lets the Monarch's hitboxes land on Kael

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.use_save_slot("vareth_test")
	GameState.reset_progress()
	if not starts_itself():
		game = load(GAME_SCENE).instantiate()
		add_child(game)
		await _wait(1.5)
	await _run()
	print("VT SUMMARY passed=", passed, " failed=", failed)
	for f in failures:
		print("VT FAILED: ", f)
	GameState.use_save_slot("main")
	get_tree().quit()

## A test that boots the game its own way. (Two games at once share one save: an idle Kael in the first was dying into the second's ledger.)
func starts_itself() -> bool:
	return false

func _process(_d: float) -> void:
	if is_instance_valid(game) and game.get("player") != null and not allow_damage:
		game.player_iframes = 999.0

func check(name: String, cond: bool, detail: String = "") -> void:
	if cond:
		passed += 1
		print("VT PASS ", name)
	else:
		failed += 1
		failures.append(name + " " + detail)
		print("VT FAIL ", name, " ", detail)

func _wait(seconds: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < int(seconds * 1000.0):
		await get_tree().process_frame

func _frames(n: int) -> void:
	for i in range(n):
		await get_tree().physics_frame

func key(k: Key, down: bool) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = down
	Input.parse_input_event(ev)

## Holds W with the camera facing `yaw` until `done` returns true or `limit` seconds pass.
func walk(yaw: float, limit: float, done: Callable) -> bool:
	game.camera_yaw = yaw
	key(KEY_W, true)
	var t := Time.get_ticks_msec()
	_log_t = 0
	var ok := false
	while Time.get_ticks_msec() - t < int(limit * 1000.0):
		await get_tree().physics_frame
		game.camera_yaw = yaw
		if Time.get_ticks_msec() - t > _log_t + 2000:
			_log_t += 2000
			print("VT walk ", pos(), " vel ", game.player.velocity)
		if done.call():
			ok = true
			break
	key(KEY_W, false)
	await _frames(4)
	return ok

func tp(p: Vector3, yaw: float = 0.0, seat: bool = true) -> void:
	if seat:
		p.y = game.hf.height_at(p.x, p.z) + 1.0
	game._place_player(p, yaw)
	await _frames(4)

func it(id: String) -> Interactable:
	for n in get_tree().get_nodes_in_group("interactables"):
		if (n as Interactable).interact_id == id:
			return n
	return null

func ground_below(p: Vector3) -> float:
	var sp: PhysicsDirectSpaceState3D = game.player.get_world_3d().direct_space_state
	var rq := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.5, p + Vector3.DOWN * 30.0, 1, [game.player.get_rid()])
	var hit := sp.intersect_ray(rq)
	return (hit["position"] as Vector3).y if not hit.is_empty() else -999.0

func pos() -> Vector3:
	return game.player.global_position

func _run() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
	if only == "" or only == "m1":
		await m1_world()
	if only == "" or only == "m4":
		await m4_puzzles()
	if only == "" or only == "m5":
		await m5_quests()
	if only == "" or only == "m6":
		await m6_combat()
	if only == "" or only == "m7":
		await m7_world()
	if only == "" or only == "save":
		await m8_save()
	if only == "m9":
		await m9_monarch()

func use_id(id: String) -> bool:
	var n := it(id)
	if n == null:
		print("VT missing interactable ", id)
		return false
	n.use(game)
	await _frames(2)
	return true

func close_ui() -> void:
	# Records, dialogue and title cards may pause the tree; close them so the test keeps running.
	for i in range(6):
		if game.has_method("ui_open") and game.ui_open():
			if game.dialogue_ui != null and game.dialogue_ui.active:
				game.dialogue_ui._end()
			if game.journal_ui != null and game.journal_ui.active:
				game.journal_ui.close()
			get_tree().paused = false
			await _frames(2)
	get_tree().paused = false

# ----------------------------------------------------------------------------------- M4 ----------
func m4_puzzles() -> void:
	await tp(Vector3(-240.0, 0.0, 2.0), PI * 0.5)
	await _wait(1.0)
	check("Vareth region visible for the puzzle pass", game.vareth.visible and game.vareth.region_visible)
	# 1. Rootbound Gate: valve -> north crank -> gear -> south crank.
	check("gate crank blocked before the valve", it("v_gate:crank_a") != null and it("v_gate:crank_a").is_blocked())
	await use_id("v_gate:valve")
	await use_id("v_gate:crank_a")
	check("gate gear blocked without the gear", it("v_gate:gear").is_blocked())
	GameState.add_item("key.v_gate_gear", 1)
	await use_id("v_gate:gear")
	await use_id("v_gate:crank_b")
	await close_ui()
	check("Rootbound Gate solved", GameState.has_flag("puzzle.v_gate.solved") and GameState.has_flag("door.v_rootbound.open"))
	# 2. Canopy's Path: a false span tips under Kael.
	await use_id("v_canopy:plate")
	await close_ui()
	check("Canopy's Path solved at the crown plate", GameState.has_flag("puzzle.v_canopy.solved"))
	# 3. River: wrong set first, then the relief's pattern (up, down, up).
	await use_id("v_river:sluice_2")
	check("river not solved by a wrong pattern", not GameState.has_flag("puzzle.v_river.solved"))
	await use_id("v_river:sluice_2")
	await use_id("v_river:sluice_1")
	await use_id("v_river:sluice_3")
	await close_ui()
	check("River puzzle solved (up, down, up)", GameState.has_flag("puzzle.v_river.solved"))
	# 5. Aqueduct: diverter, roots, crane.
	await use_id("v_aq:diverter")
	await use_id("v_aq:plug")
	check("aqueduct not solved before the trough", not GameState.has_flag("puzzle.v_aqueduct.solved"))
	await use_id("v_aq:crane")
	await close_ui()
	check("Overgrown Aqueduct solved", GameState.has_flag("puzzle.v_aqueduct.solved"))
	await _wait(0.3)
	game.vareth.refresh_from_state()
	await _frames(2)
	check("Sanctum water-lock opens on aqueduct water", GameState.has_flag("door.v_sanctum.open"))
	# 4. Three Living Seals: A twice, B twice (C would need six).
	await use_id("v_seal:3")
	check("seals not solved by a wrong turn", not GameState.has_flag("puzzle.v_seals.solved"))
	for i in range(5):
		await use_id("v_seal:3")   # back round to where it was
	for id in ["v_seal:1", "v_seal:1", "v_seal:2", "v_seal:2"]:
		await use_id(id)
	await close_ui()
	check("Three Living Seals solved", GameState.has_flag("puzzle.v_seals.solved") and GameState.has_flag("door.v_seals.open"),
		str([GameState.get_flag("puzzle.v_seals.d1"), GameState.get_flag("puzzle.v_seals.d2"), GameState.get_flag("puzzle.v_seals.d3")]))
	# 6. Heartwood Alignment: ring 1 three times, ring 3 twice.
	for id in ["v_ring:1", "v_ring:1", "v_ring:1", "v_ring:3", "v_ring:3"]:
		await use_id(id)
	await close_ui()
	check("Heartwood Alignment solved", GameState.has_flag("puzzle.v_heartwood.solved") and GameState.has_flag("door.v_heartwood.open"),
		str([GameState.get_flag("puzzle.v_heartwood.r1"), GameState.get_flag("puzzle.v_heartwood.r2"), GameState.get_flag("puzzle.v_heartwood.r3")]))
	check("rings blocked once solved", it("v_ring:1").is_blocked())

# ----------------------------------------------------------------------------------- M5 ----------
func m5_quests() -> void:
	await tp(Vector3(-240.0, 0.0, 2.0), PI * 0.5)
	await _wait(0.5)
	var chain := [
		["main.v_living_road", ["zone.vareth.gorge", "zone.vareth.approach", "puzzle.v_gate.solved", "zone.vareth.hearthward", "npc.nera.met"]],
		["main.v_out_of_balance", ["vareth.canopy.reached", "puzzle.v_canopy.solved", "npc.nera.canopy_reported"]],
		["main.v_river_remembers", ["vareth.river.regulator_found", "puzzle.v_river.solved", "vareth.river.crossed"]],
		["main.v_beneath_roots", ["zone.vareth.hollow_roots", "npc.wren.found", "npc.nera.map_delivered"]],
		["main.v_overgrown_oath", ["vareth.aqueduct.top", "puzzle.v_aqueduct.roots_cut", "puzzle.v_aqueduct.diverter", "puzzle.v_aqueduct.solved", "vareth.oath.read"]],
		["main.v_heart_forest", ["zone.vareth.sanctum", "puzzle.v_seals.solved", "vareth.sanctum.descent", "puzzle.v_heartwood.solved", "boss.monarch.defeated", "boss.monarch.choice_made"]],
	]
	for q in chain:
		for f in q[1]:
			if f == "npc.nera.map_delivered":
				GameState.add_item("key.v_waterworks_map", 1)
			GameState.set_flag(f)
			Quests.evaluate()
			await _frames(1)
		await close_ui()
		check("quest complete: " + str(q[0]), Quests.status(q[0]) == "complete", Quests.status(q[0]) + " stage " + str(Quests.stage_index(q[0])))
	var sides := [
		["side.v_lost_gatherer", ["npc.aune.gatherer_asked", "npc.ama.found", "vareth.ama.freed", "npc.aune.gatherer_done"]],
		["side.v_shrine_roots", ["npc.nera.shrine_asked", "zone.vareth.grove", "vareth.shrine.read", "vareth.shrine.cleared", "npc.nera.shrine_done"]],
		["side.v_broken_watch", ["npc.ketter.asked", "vareth.watch.lit", "npc.ketter.done"]],
		["side.v_debt_hearthward", ["npc.hollis.debt_asked", "vareth.poachers.found", "vareth.debt.resolved", "npc.hollis.debt_done"]],
	]
	GameState.add_item("quest.v_watch_lens", 1)
	GameState.add_item("quest.v_watch_chain", 1)
	for q in sides:
		for f in q[1]:
			GameState.set_flag(f)
			Quests.evaluate()
			await _frames(1)
		await close_ui()
		check("side quest complete: " + str(q[0]), Quests.status(q[0]) == "complete", Quests.status(q[0]) + " stage " + str(Quests.stage_index(q[0])))
	check("Bark-Woven Mantle raised max health", float(game.player_max_health) >= 120.0 or GameState.has_flag("effect.applied.armor.bark_woven"), str(game.player_max_health))

# ----------------------------------------------------------------------------------- M6 ----------
func m6_combat() -> void:
	for id in ["v_husk_gate", "v_poacher_canopy", "v_moth_hollow", "v_briar_stag", "v_husk_sanctum", "v_moth_sanctum"]:
		var def: Dictionary = game.encounters.get(id, {})
		check("encounter defined: " + id, not def.is_empty())
		if def.is_empty():
			continue
		GameState.set_flag(String(def["flag"]), false)
		var c: Vector3 = def["center"]
		var ground: float = float(game._enc_ground(def))
		game._place_player(Vector3(c.x + 3.0, ground + 1.0, c.z + 3.0), 0.0)
		await _frames(3)
		game.start_encounter(id)
		await _wait(3.5)
		var alive: bool = is_instance_valid(game.enemy) and not game.enemy_dead
		var model_ok: bool = String(def["kind"]) == "spore_moth" or is_instance_valid(game.enemy_model) or (game.vfoe != null and is_instance_valid(game.vfoe.model))
		check(id + " spawned with its model", alive and model_ok)
		if alive:
			var ey: float = game.enemy.global_position.y
			check(id + " stands on its floor", absf(ey - (ground + 1.15)) < 1.6, "y %.2f floor %.2f" % [ey, ground])
			var guard := 0
			while is_instance_valid(game.enemy) and not game.enemy_dead and guard < 40:
				if game.vfoe != null and game.vfoe.kind == "briar_stag":
					game.vfoe.state = "stuck"
					game.vfoe.t = 0.0
				if game.vfoe != null and game.vfoe.kind == "poacher" and game.vfoe.state == "hidden":
					game.vfoe.state = "up"
					game.enemy_visual.visible = true
				game._damage_enemy(40.0, "TEST")
				guard += 1
				await _frames(2)
		check(id + " defeated sets its flag", GameState.has_flag(String(def["flag"])))
		game.player_health = game.player_max_health
	# The Rootbound Monarch: three phases and the yield.
	var md: Dictionary = game.encounters.get("monarch", {})
	check("Monarch encounter defined", not md.is_empty())
	if md.is_empty():
		return
	GameState.set_flag("boss.monarch.defeated", false)
	GameState.set_flag("boss.monarch.choice_made", false)
	game._place_player(Vector3(-440.0, -24.0 + 1.0, -30.0), PI)
	await _frames(4)
	check("basin floor under Kael", absf(ground_below(pos()) + 24.0) < 1.0, str(ground_below(pos())))
	game.start_encounter("monarch")
	await _wait(3.0)
	var m = game.monarch
	check("Monarch controller and rigged body", m != null and is_instance_valid(m.model))
	if m == null:
		return
	# Phase 1: a sweep tell shows, then the stagger window doubles damage.
	var saw_tell := false
	var new_fight: bool = m.get("takes") != null      # monarch_fight.gd: warnings are on the hand and in the ground, and a stagger is won by breaking his stance
	var t0 := Time.get_ticks_msec()
	m.cooldown = 0.0
	while Time.get_ticks_msec() - t0 < 24000:
		await get_tree().physics_frame
		game._place_player(game.enemy.global_position + Vector3(0, -0.25, 4.0), PI)
		if String(m.state).ends_with("_tell") and (new_fight or is_instance_valid(m.tele_wide) and m.tele_wide.visible):
			saw_tell = true
			if new_fight and m.t > 0.3:
				break
		if m.state == "stagger":
			break
	check("Monarch sweep is telegraphed", saw_tell)
	if new_fight:
		m._cancel_attack()
		m.state = "stagger"
		m.t = 0.0
	else:
		check("Monarch overextends after the sweep", m.state == "stagger", m.state)
	var hp0: float = game.enemy_health
	game._damage_enemy(20.0, "TEST")
	check("stagger takes double damage", hp0 - float(game.enemy_health) >= 39.0, str(hp0 - float(game.enemy_health)))
	# Reach: walk into the Monarch with the real controller; the sword must reach its centre.
	var ep: Vector3 = game.enemy.global_position
	game._place_player(Vector3(ep.x, ep.y - 0.25, ep.z + 6.0), 0.0)
	await _frames(3)
	var t_walk := Time.get_ticks_msec()
	var near := [99.0]
	var into := await walk(0.0, 3.0, func():
		m.state = "stagger"
		m.t = 0.0
		near[0] = minf(near[0], Vector2(pos().x - game.enemy.global_position.x, pos().z - game.enemy.global_position.z).length())
		return Time.get_ticks_msec() - t_walk > 2500)
	var gap: float = near[0]      # the nearest he came: he slides round a round body
	check("Kael can stand within sword reach of the Monarch", gap < 2.55, "gap %.2f" % gap)
	while m.phase == 1 and game.enemy_health > 0.0:
		m.state = "stagger"
		game._damage_enemy(60.0, "TEST")
		await _frames(1)
	check("stage 2 at 70%: the Monarch gives itself to the roots", m.phase == 2 and game.enemy_health > game.enemy_max_health * 0.6, "%.2f" % (game.enemy_health / game.enemy_max_health))
	await monarch_nodes(m)
	# It roars first (the Phase clip, when the model has one), then climbs: wait for it to cling.
	var t_cl := Time.get_ticks_msec()
	while m.state != "clinging" and Time.get_ticks_msec() - t_cl < 8000:
		await get_tree().process_frame
	await _wait(0.6)
	check("growth node is the target on the trunk", game.enemy.global_position.distance_to((m.GROW if m.get("takes") != null else m.NODE) + Vector3(0, 1.15, 0)) < 0.5, str(game.enemy.global_position))
	# The root network reaches the node: walk-free check of the deck under the node.
	var deck_gap := Vector2(m.NODE.x + 1.6 - game.enemy.global_position.x, m.NODE.z + 0.4 - game.enemy.global_position.z).length()
	check("growth node in sword reach from the root deck", deck_gap < 2.4, "gap %.2f" % deck_gap)
	check("root network deck under the node", absf(ground_below(m.NODE + Vector3(1.6, 2.0, 0.4)) - m.NODE.y) < 0.8, str(ground_below(m.NODE + Vector3(1.6, 2.0, 0.4))))
	while m.phase == 2 and game.enemy_health > 0.0:
		game._damage_enemy(60.0, "TEST")
		await _frames(1)
	check("stage 3 at 40%: it falls", m.phase == 3 and game.enemy_health > game.enemy_max_health * 0.3, "%.2f" % (game.enemy_health / game.enemy_max_health))
	await monarch_last(m)
	check("the Monarch yields instead of dying", m.defeated and game.enemy_health > 0.0)
	var ty := Time.get_ticks_msec()
	while str(game.talking_npc) != "monarch_choice" and Time.get_ticks_msec() - ty < 14000:
		await get_tree().process_frame
	await _wait(0.5)
	check("yield ends the fight and sets the flag", game.current_encounter == "" and GameState.has_flag("boss.monarch.defeated"))
	check("choice dialogue opened", str(game.talking_npc) == "monarch_choice", str(game.talking_npc))
	# Choose through the real dialogue: advance the lines, then pick 1 (offer the core back).
	var guard2 := 0
	while game.dialogue_ui.active and game.dialogue_ui.choices.size() == 0 and guard2 < 30:
		guard2 += 1
		key(KEY_F, true)
		await _frames(2)
		key(KEY_F, false)
		await _wait(0.3)
	check("choice offered in the dialogue", game.dialogue_ui.choices.size() == 2, str(game.dialogue_ui.choices.size()))
	key(KEY_1, true)
	await _frames(2)
	key(KEY_1, false)
	await _wait(1.0)
	await close_ui()
	await _wait(10.0)      # the light comes back into the ground over a few seconds
	check("offer choice sets the offered flag", GameState.has_flag("boss.monarch.offered") and GameState.has_flag("boss.monarch.choice_made"))
	var heal: Vector4 = game.vareth.terrain.ground_material.get_shader_parameter("heal_a")
	check("basin corruption recedes after the offer", heal.w > 0.99, str(heal))
	check("Growth Relic awarded", GameState.has_item("relic.growth"))
	game.player_health = 50.0
	await _wait(2.0)
	check("Growth Relic heals out of combat", float(game.player_health) > 50.5, str(game.player_health))

## Out of its fist, if he is in it.
func break_hold() -> void:
	var tb := Time.get_ticks_msec()
	while game.combat.clash.on and Time.get_ticks_msec() - tb < 8000:
		game.combat.clash.press()
		await _frames(3)

## Stage 2 on the floor: it cannot be hurt but through the three growths, and then it climbs.
func monarch_nodes(m) -> void:
	var t0 := Time.get_ticks_msec()
	while m.state != "rooted" and Time.get_ticks_msec() - t0 < 15000:
		await get_tree().process_frame
	check("stage 2: it roots itself and three growths open", m.state == "rooted" and m.grove.alive_nodes().size() == 3, m.state)
	var marks := false
	var burst := 0
	t0 = Time.get_ticks_msec()
	while m.state == "rooted" and Time.get_ticks_msec() - t0 < 60000:
		if m.node == null:
			await _frames(1)
			continue
		var n: Dictionary = m.node
		game._place_player((n["at"] as Vector3) + Vector3(1.4, 0.4, 0.0), 0.0)
		await _frames(2)
		marks = marks or m.hazards.size() > 0 or not m.grove.tides.is_empty()
		if marks and not n["shut"] and m.node == n:
			game._damage_enemy(20.0, "TEST")
			if not n["alive"]:
				burst += 1
		await _frames(2)
	check("stage 2: roots answer him, each marked first", marks)
	check("stage 2: all three growths can be destroyed", burst >= 3 or m.grove.alive_nodes().is_empty(), str(m.grove.alive_nodes().size()))
	check("stage 2: its health held above 40% until the climb", game.enemy_health > game.enemy_max_health * 0.4)

## Stage 3 to the end: the threshold, the last root lived through, the knee, and the cut.
func monarch_last(m) -> void:
	var t0 := Time.get_ticks_msec()
	while m.state in ["falling", "phase_shift"] and Time.get_ticks_msec() - t0 < 9000:
		await get_tree().process_frame
	while m.phase == 3 and Time.get_ticks_msec() - t0 < 40000:
		m.state = "stagger"
		game._damage_enemy(40.0, "TEST")
		await _frames(1)
	check("stage 4 at 15%: the last root", m.phase == 4 and m.state == "last_root", "%d %s" % [m.phase, m.state])
	check("stage 4: it cannot be finished before the roots are spent", not m.use_key())
	var hp0: float = game.enemy_health
	game._damage_enemy(30.0, "TEST")
	check("stage 4: no damage while they rise", float(game.enemy_health) == hp0)
	t0 = Time.get_ticks_msec()
	while m.state != "doomed" and Time.get_ticks_msec() - t0 < 60000:
		var e: Vector3 = game.enemy.global_position
		game._place_player(Vector3(e.x, -23.0, e.z + 7.0), 0.0)
		if m.state == "stagger":
			game._damage_enemy(40.0, "TEST")
		await _frames(2)
	check("stage 4: it goes down on one knee", m.state == "doomed", m.state)
	t0 = Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < 15000 and not m.severing and not m.defeated:
		var e: Vector3 = game.enemy.global_position
		if m.state == "doomed":
			game._place_player(Vector3(e.x, -23.0, e.z + 3.0), 0.0)
			m.use_key()
		await _frames(3)
	check("stage 4: [F] beside it starts the cut", m.severing or m.defeated, m.state)
	t0 = Time.get_ticks_msec()
	while not m.defeated and Time.get_ticks_msec() - t0 < 20000:
		if game.combat.clash.on:
			game.combat.clash.press()
		await _frames(4)

# ----------------------------------------------------------------------------------- M9 ----------
## The Monarch's animation-driven combat, both endings' second branch, and a reload after victory.
## Run alone (--only=m9); it lets the boss damage Kael.
func m9_monarch() -> void:
	GameState.set_flag("boss.monarch.defeated", false)
	for f in ["boss.monarch.choice_made", "boss.monarch.offered", "boss.monarch.severed", "boss.monarch.choice"]:
		GameState.set_flag(f, false)
	game._place_player(Vector3(-440.0, -24.0 + 1.0, -30.0), PI)
	await _frames(4)
	game.start_encounter("monarch")
	await _wait(3.2)
	var m = game.monarch
	check("Monarch spawned", m != null and is_instance_valid(m.model))
	if m == null:
		return
	print("VT monarch model ", m.kind)
	var sweep_anim: Animation = m.ap.get_animation("Sweep")
	var path: NodePath = m.ap.get_node(m.ap.root_node).get_path_to(m.events_node)
	check("event track installed on the Sweep clip", sweep_anim.find_track(path, Animation.TYPE_METHOD) != -1)
	allow_damage = true
	var e: CharacterBody3D = game.enemy
	var dist := {"sweep": 4.0, "bash": 2.6, "slam": 3.6, "grab": 5.5, "erupt": 4.0}
	for an in ["sweep", "bash", "slam", "grab", "erupt"]:
		if not m.can_attack(an):
			print("VT skip ", an, " (this model has no clip or event for it)")
			continue
		for behind in [false, true]:
			if an == "erupt" and behind:
				continue
			await break_hold()
			m._cancel_attack()
			m.free_hazards_only()
			m.state = "chase"
			m.t = 0.0
			m.cooldown = 99.0
			game.player_health = game.player_max_health
			await _frames(3)
			var fwd := -e.global_transform.basis.z
			fwd.y = 0.0
			fwd = fwd.normalized()
			# Bash, slam and grab track Kael through the first half of the wind-up: for those,
			# Kael stands in front until the Monarch commits, then steps behind it.
			var tracks: bool = an in m.LIMBS      # they all follow him now, until 0.72 of the wind-up
			# Stand where the attack lands: on its line, mid-way through the range it reaches.
			var rg: Vector2 = m.hit_range(an)
			var hit_d: float = (rg.x + rg.y) * 0.5 if an != "erupt" else float(dist[an])
			var front_spot: Vector3 = e.global_position + fwd * hit_d
			front_spot.y = e.global_position.y - 0.25
			var spot: Vector3 = e.global_position + fwd * (-3.5 if behind else hit_d)
			spot.y = e.global_position.y - 0.25
			game._place_player(spot, 0.0)
			await _frames(2)
			var to: Vector3 = (spot - e.global_position) * Vector3(1, 0, 1)
			if behind:
				to = fwd
				if tracks:
					game._place_player(front_spot, 0.0)
			var hp0: float = game.player_health
			var t0 := Time.get_ticks_msec()
			m.event_log.clear()
			m._begin_attack(an, to)
			var tele_seen := false
			var hurt_in_tell := false
			var impact_ms := -1
			var hits := 0
			var last_hp: float = hp0
			var closed_ms := -1
			while Time.get_ticks_msec() - t0 < 4000:
				await get_tree().process_frame
				game.player_iframes = 0.0
				game.dodge_time = 0.0
				if behind and tracks and m.state.ends_with("_tell") and m._tell_progress() < 0.74:
					game._place_player(front_spot, 0.0)
				else:
					game._place_player(spot, 0.0)
				if m.state.ends_with("_tell") and m.teles.has(an) and m.teles[an].visible:
					tele_seen = true
				if m.state.ends_with("_tell") and float(game.player_health) < hp0:
					hurt_in_tell = true
				if impact_ms < 0 and (m.state == an or m.state == "hold"):
					impact_ms = Time.get_ticks_msec() - t0
				if float(game.player_health) < last_hp:
					hits += 1
					last_hp = game.player_health
				if impact_ms >= 0 and closed_ms < 0 and not m.hit_open:
					closed_ms = Time.get_ticks_msec() - t0
				if m.state in ["chase", "stagger", "hold"] and impact_ms >= 0:
					break
			var a: Dictionary = m.ATTACKS[an]
			var tell: float = float(a["tell"])
			var src := ""
			for ev in m.event_log:
				if String(ev[0]) == String(a["on"]):
					src = String(ev[1])
			var tag: String = an + (" (Kael behind)" if behind else "")
			check(tag + ": impact came from the animation event", src == "anim", str(m.event_log))
			if tell > 0.0:
				check(tag + ": telegraph shown during the wind-up", tele_seen)
				check(tag + ": impact lands at the end of the telegraph", absf(impact_ms / 1000.0 - tell) < 0.15, "impact %.2f s, tell %.2f s" % [impact_ms / 1000.0, tell])
				check(tag + ": hitbox closes after the swing", closed_ms > 0 and closed_ms - impact_ms < 700, "%d ms" % (closed_ms - impact_ms))
			check(tag + ": no damage before the impact", not hurt_in_tell)
			if behind:
				check(tag + ": misses when Kael is behind", hits == 0, str(hits))
			elif an == "erupt":
				check(tag + ": the eruption under Kael lands", hits >= 1, str(hits))
			else:
				check(tag + ": hits Kael exactly once", hits == 1, str(hits))
			if an == "grab" and not behind:
				check("grab: the Monarch has hold of him", game.combat.clash.on and game.combat.clash.held)
				var tg := Time.get_ticks_msec()
				while game.combat.clash.on and Time.get_ticks_msec() - tg < 8000:
					game.combat.clash.press()
					await _frames(3)
				check("grab: he can break free, and it is open for it", not game.combat.clash.on and m.state == "stagger", m.state)
				await _wait(1.0)
	# Warning == damage, sampled: for each limb attack Kael stands still at scattered spots round
	# the Monarch. Where the drawn area (shrunk 0.3 m) covers Kael at the impact, the swing must hit;
	# where the area grown by 0.3 m does not, it must miss. The 0.3 m band is the strip edge.
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for an in ["sweep", "bash", "slam", "grab", "cross", "backhand"]:
		if not m.paths.has(an):
			continue
		var bad: Array = []
		var n_in := 0
		var n_out := 0
		for k in range(10):
			await break_hold()
			m._cancel_attack()
			m.free_hazards_only()
			m.state = "chase"
			m.t = 0.0
			m.cooldown = 99.0
			game.player_health = game.player_max_health
			await _frames(3)
			var fwd := (-e.global_transform.basis.z * Vector3(1, 0, 1)).normalized()
			# Even spots sit near the limb's line and reach, odd ones anywhere in front.
			var rg: Vector2 = m.hit_range(an)
			var ang := rng.randf_range(-1.4, 1.4)
			var dd := rng.randf_range(1.2, 8.5)
			if k % 2 == 0:
				ang = -float(m.paths[an]["aim"]) + rng.randf_range(-0.5, 0.5)
				dd = rng.randf_range(maxf(1.0, rg.x - 0.5), rg.y + 1.5)
			var spot: Vector3 = e.global_position + fwd.rotated(Vector3.UP, ang) * dd
			spot.y = e.global_position.y - 0.25
			game._place_player(spot, 0.0)
			await _frames(2)
			var hp0: float = game.player_health
			var out0: int = m.outside_hits
			m._begin_attack(an, fwd)
			var t0 := Time.get_ticks_msec()
			var cls := ""
			while Time.get_ticks_msec() - t0 < 4000:
				await get_tree().process_frame
				game.player_iframes = 0.0
				game.dodge_time = 0.0
				game.push_vel = Vector3.ZERO      # not still flying from the last one
				game._place_player(spot, 0.0)
				if cls == "" and (m.state == an or m.state == "hold"):
					var pp: Vector3 = spot      # where he stood; a grab has already moved him
					if m.state == "hold":      # the grab has cleared its mark by now; the fight itself checked the hit against it
						cls = "in" if m.outside_hits == out0 else "out"
					else:
						cls = "in" if m.danger_at(pp, -0.3) else ("out" if not m.danger_at(pp, 0.3) else "edge")
				if m.state in ["chase", "stagger", "hold"] and cls != "":
					break
			var hit := float(game.player_health) < hp0
			if cls == "in":
				n_in += 1
				if not hit:
					bad.append("in-but-missed a%.2f d%.1f" % [ang, dd])
			elif cls == "out":
				n_out += 1
				if hit:
					bad.append("out-but-hit a%.2f d%.1f" % [ang, dd])
		check("%s: damage matches the drawn area at %d inside / %d outside spots" % [an, n_in, n_out], bad.is_empty() and n_in + n_out >= 5, str(bad))
	check("no hit landed outside a drawn telegraph", m.outside_hits == 0, str(m.outside_hits))
	for an in ["sweep", "bash", "slam", "grab"]:
		if m.paths.has(an):
			print("VT limb reach %s: %.2f..%.2f m, aim %.0f deg" % [an, m.hit_range(an).x, m.hit_range(an).y, rad_to_deg(float(m.paths[an]["aim"]))])
	# Interruption: the 70% threshold mid wind-up cancels the attack cleanly.
	m.free_hazards_only()
	m.state = "chase"
	game.player_health = game.player_max_health
	var rg2: Vector2 = m.hit_range("slam") if m.can_attack("slam") else Vector2(3.0, 4.0)
	var spot2: Vector3 = e.global_position + (-e.global_transform.basis.z * Vector3(1, 0, 1)).normalized() * ((rg2.x + rg2.y) * 0.5)
	spot2.y = e.global_position.y - 0.25
	game._place_player(spot2, 0.0)
	var atk_name := "slam" if m.can_attack("slam") else "erupt"
	m._begin_attack(atk_name, (spot2 - e.global_position) * Vector3(1, 0, 1))
	await _wait(0.4)
	var hp_i: float = game.player_health
	game.enemy_health = game.enemy_max_health * 0.59
	await _frames(4)
	check("threshold mid-attack: hitbox closed and pending roots dropped", not m.hit_open and m.atk == "" and m.hazards.filter(func(h): return h.get("wait", false)).is_empty())
	var t_i := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_i < 1500:
		await get_tree().process_frame
		game.player_iframes = 0.0
		game._place_player(spot2, 0.0)
	check("threshold mid-attack: the cancelled swing deals no damage", float(game.player_health) >= hp_i, "%.0f -> %.0f" % [hp_i, game.player_health])
	allow_damage = false
	# Phase change: it roars (shielded), then climbs.
	if m.has_clip("Phase"):
		check("phase change plays the Phase roar", m.state == "phase_shift" and String(m.ap.current_animation) == "Phase", m.state + " " + String(m.ap.current_animation))
		var hp_r: float = game.enemy_health
		game._damage_enemy(30.0, "TEST")
		check("no damage during the roar", float(game.enemy_health) == hp_r)
		var roar := false
		var t_r := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t_r < 3000 and not roar:
			await get_tree().process_frame
			for ev in m.event_log:
				if String(ev[0]) == "roar" and String(ev[1]) == "anim":
					roar = true
		check("roar event fired by the Phase clip", roar)
	await monarch_nodes(m)
	var t_c := Time.get_ticks_msec()
	while m.state != "clinging" and Time.get_ticks_msec() - t_c < 8000:
		await get_tree().process_frame
	check("it climbs and clings to the trunk", m.state == "clinging" and m.phase == 2, m.state)
	var cl: Vector3 = m.body_root.global_position
	print("VT monarch cling at ", cl, " node ", m.NODE)
	while m.phase == 2 and game.enemy_health > 0.0:
		game._damage_enemy(60.0, "TEST")
		await _frames(1)
	await _wait(1.8)
	if m.has_clip("Phase"):
		var rose := false
		var t_p := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t_p < 3000:
			await get_tree().process_frame
			if m.state == "phase_shift" and String(m.ap.current_animation) == "Phase":
				rose = true
			if m.state == "chase":
				break
		check("phase 3: it rises roaring, then fights", rose and m.state == "chase", m.state)
	# Hurt reaction out of an attack; boss damage applies.
	m._cancel_attack()
	m.state = "chase"
	m.cooldown = 99.0
	m.hurt_cd = 0.0
	m.core_hits = 0      # (every seventh cut to its heart staggers it instead)
	game.combat.duel.worn = 0.0      # a full stance: this is an ordinary cut, not the one that breaks it
	game.combat.duel.broken_t = 0.0
	await _frames(2)
	m.state = "chase"
	var hp_b: float = game.enemy_health
	game._damage_enemy(10.0, "TEST")
	await _frames(2)
	check("Kael's hits damage the Monarch", float(game.enemy_health) < hp_b)
	if m.has_clip("Hurt"):
		check("hit reaction plays out of an attack", String(m.ap.current_animation) == "Hurt", String(m.ap.current_animation))
	# Defeat, and this time sever the bindings (m6 takes the offer).
	await monarch_last(m)
	var ty := Time.get_ticks_msec()
	while str(game.talking_npc) != "monarch_choice" and Time.get_ticks_msec() - ty < 14000:
		await get_tree().process_frame
	await _wait(0.5)
	check("yield ends the fight and sets the flag", game.current_encounter == "" and GameState.has_flag("boss.monarch.defeated"))
	var guard := 0
	while game.dialogue_ui.active and game.dialogue_ui.choices.size() == 0 and guard < 30:
		guard += 1
		key(KEY_F, true)
		await _frames(2)
		key(KEY_F, false)
		await _wait(0.3)
	var relics0 := GameState.item_count("relic.growth")
	key(KEY_2, true)
	await _frames(2)
	key(KEY_2, false)
	await _wait(0.6)
	var death_anim := String(m.ap.current_animation) if is_instance_valid(m.model) else ""
	await close_ui()
	await _frames(3)
	check("sever choice sets the severed flag", GameState.has_flag("boss.monarch.severed") and GameState.has_flag("boss.monarch.choice_made"))
	check("Growth Relic awarded on the sever path", GameState.item_count("relic.growth") > relics0)
	check("severed: the body plays its Death", death_anim == "Death", death_anim)
	var sanctum = null
	for c in game.vareth.get_children():
		if c.get("arena_exit_roots") != null:
			sanctum = c
	check("post-boss: the basin exit roots are open", sanctum != null and sanctum.arena_exit_roots.visible)
	# Save, then reload the whole game from the save and walk back into the basin.
	check("save after victory", game.save_now(""))
	var flags := ["boss.monarch.defeated", "boss.monarch.choice_made", "boss.monarch.severed"]
	var relic_n := GameState.item_count("relic.growth")
	game.queue_free()
	await _frames(3)
	GameState.reset_progress()
	check("reload: save loads", GameState.load_game())
	game = load(GAME_SCENE).instantiate()
	add_child(game)
	await _wait(1.5)
	var same := true
	for f in flags:
		same = same and GameState.has_flag(f)
	check("reload: Monarch flags kept", same)
	check("reload: Growth Relic kept", GameState.item_count("relic.growth") == relic_n)
	game._place_player(Vector3(-440.0, -24.0 + 1.0, -38.0), PI)
	await _wait(1.5)
	check("reload: the beaten Monarch does not return", game.current_encounter == "" and game.monarch == null, game.current_encounter)
	var sanctum2 = null
	for c in game.vareth.get_children():
		if c.get("arena_exit_roots") != null:
			sanctum2 = c
	check("reload: the basin exit roots stay open", sanctum2 != null and sanctum2.arena_exit_roots.visible)

# ----------------------------------------------------------------------------------- M7 ----------
func m7_world() -> void:
	# Hidden cave behind the falls: walk in through the falls with the real controller.
	await tp(Vector3(-171.4, 0.0, -18.9), 0.0)
	await _wait(0.5)
	var climb := it_near("Climb", pos(), 3.0)
	check("scarred root by the falls", climb != null)
	if climb != null:
		climb.use(game)
		await _wait(4.0)
		print("VT after climb ", pos())
	var into := await walk(0.0, 8.0, func(): return pos().z < -33.0)
	check("walked behind the falls into the hidden cave", into, str(pos()))
	if not into:
		var sp: PhysicsDirectSpaceState3D = game.player.get_world_3d().direct_space_state
		for hgt in [-0.6, 0.0, 0.8]:
			var rq := PhysicsRayQueryParameters3D.create(pos() + Vector3(0, hgt, 0), pos() + Vector3(0, hgt, -3.0), 0xFFFFFFFF, [game.player.get_rid()])
			var hit := sp.intersect_ray(rq)
			print("VT probe h=", hgt, " ", hit.get("position", "none"), " ", (hit["collider"] as Node).get_path() if not hit.is_empty() else "", " shape ", hit.get("shape", -1))
	check("falls cave zone flag", GameState.has_flag("vareth.secret.falls_cave"))
	check("falls cave cache", it("cache:v_falls_cave") != null or _has_prefix("v_falls_cave"))
	# Life: deer and birds exist, deer bolt from Kael.
	var life = null
	for loc in game.vareth.locations:
		if loc.has_method("_update_deer"):
			life = loc
	check("wildlife layer built", life != null and life.deer.size() >= 8 and life.flocks.size() >= 3, str(life.deer.size() if life else -1))
	if life != null:
		var d: Dictionary = life.deer[0]
		var dn: Node3D = d["node"]
		await tp(dn.position + Vector3(4.0, 0.0, 0.0), 0.0)
		var p0 := dn.position
		await _wait(1.5)
		check("deer bolt when Kael comes close", String(d["state"]) in ["flee", "away"] and dn.position.distance_to(p0) > 3.0, String(d["state"]))
		check("ambience loops built (windowed run)", DisplayServer.get_name() == "headless" or life.players.size() == 5)
	# Map.
	game.open_map()
	await _frames(3)
	check("map opens on M and pauses", game.map_ui.active and get_tree().paused)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(ProjectSettings.globalize_path("user://vareth_map.png"))
	print("VT map shot ", ProjectSettings.globalize_path("user://vareth_map.png"))
	game.map_ui.close()
	await _frames(2)
	check("map closes", not game.map_ui.active and not get_tree().paused)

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

func _has_prefix(prefix: String) -> bool:
	for n in get_tree().get_nodes_in_group("interactables"):
		if String((n as Interactable).interact_id).contains(prefix):
			return true
	return false

# ----------------------------------------------------------------------------------- M8 ----------
func m8_save() -> void:
	GameState.set_flag("vareth.test.marker")
	check("save written", game.save_now(""))
	var keep := ["puzzle.v_gate.solved", "puzzle.v_seals.d1", "puzzle.v_heartwood.solved", "boss.monarch.defeated", "vareth.test.marker"]
	var before := {}
	for f in keep:
		before[f] = GameState.get_flag(f)
	var items_before := GameState.item_count("relic.growth")
	GameState.reset_progress()
	check("reset cleared the marker", not GameState.has_flag("vareth.test.marker"))
	check("load succeeds", GameState.load_game())
	var same := true
	for f in keep:
		if GameState.get_flag(f) != before[f]:
			same = false
			print("VT save mismatch ", f, " ", GameState.get_flag(f), " vs ", before[f])
	check("Vareth flags survive save/load", same)
	check("Vareth items survive save/load", GameState.item_count("relic.growth") == items_before)

# ----------------------------------------------------------------------------------- M1 ----------
func m1_world() -> void:
	var v = game.get("vareth")
	check("Vareth region built in the Sanctuary world", v != null)
	if v == null:
		return
	check("Vareth terrain has collision", v.terrain.get_node_or_null("VarethTerrainCollision") != null or v.terrain.find_children("*", "StaticBody3D", true, false).size() > 0)
	check("composite height west of the seam", absf(game.hf.height_at(-215.0, -5.0) - v.terrain.height_at(-215.0, -5.0)) < 0.01)
	check("composite height east of the seam unchanged", game.hf.height_at(-50.0, 0.0) != v.terrain.height_at(-50.0, 0.0) or not v.terrain.contains(-50.0, 0.0))
	var west = game.region.location("West")
	var floor_far: float = float(west.way_top) - float(west.WAY_DROP)
	check("gorge floor meets the Way floor", absf(v.terrain.height_at(-153.0, -12.0) - floor_far) < 0.35, "%.2f vs %.2f" % [v.terrain.height_at(-153.0, -12.0), floor_far])
	# The Way: unlocked by the trial, the far door sinks once Kael takes the Way.
	for f in ["door.ancient_way.open", "door.vareth_waygate.open", "npc.ilyra.trial_passed", "boss.sentinel.defeated"]:
		GameState.set_flag(f)
	game._place_player(Vector3(-119.0, game.hf.height_at(-121.0, -12.0) + 1.2, -12.0), PI * 0.5)
	await _frames(4)
	var route := it("route:vareth")
	check("Waygate route interactable", route != null)
	if route != null:
		route.use(game)
		await _wait(2.8)
	await _wait(2.6)   # door sink tween
	check("far door opened by taking the Way", GameState.has_flag("door.vareth_far.open"))
	var start := pos()
	check("Kael is in the Ancient Way", start.x < -121.0 and absf(start.z + 12.0) < 3.0, str(start))
	# Walk west, real controller, to the gorge.
	var through := await walk(PI * 0.5, 30.0, func(): return pos().x < -160.0)
	check("walked through the far door into Vareth", through, str(pos()))
	var gy := ground_below(pos())
	check("on Vareth ground after the door", absf(pos().y - gy) < 1.6, str(pos()) + " ground " + str(gy))
	await _wait(2.0)
	check("zone title is the Lower Falls", str(game.get("current_zone")).begins_with("The Root-Cut Gorge: Lower Falls") or str(v.zone_at(pos())).begins_with("The Root-Cut Gorge: Lower Falls"), str(v.zone_at(pos())))
	check("Vareth daylight blended in", float(game.vareth_mix) > 0.9, str(game.vareth_mix))
	check("SDFGI off under the canopy", not game.world_env.sdfgi_enabled)
	# On into the Approach along the road.
	await tp(Vector3(-200.0, 0.0, -4.0), PI * 0.5)
	var road := await walk(PI * 0.5, 20.0, func(): return pos().x < -225.0)
	check("road walkable into the Verdant Approach", road, str(pos()))
	check("Sanctuary hidden deep in Vareth", not game.region.visible)
	check("Verdant Approach zone", str(v.zone_at(pos())) == "The Verdant Approach", str(v.zone_at(pos())))
	# Back to the Sanctuary on foot.
	await tp(Vector3(-158.0, 0.0, -12.0), -PI * 0.5)
	var back := await walk(-PI * 0.5, 30.0, func(): return pos().x > -124.0)
	check("walked back east into the Ancient Way", back, str(pos()))
	if not back:
		var sp: PhysicsDirectSpaceState3D = game.player.get_world_3d().direct_space_state
		for i in range(12):
			var x := -131.0 + i * 0.4
			var rq := PhysicsRayQueryParameters3D.create(Vector3(x, 12.0, -12.0), Vector3(x, 0.0, -12.0), 0xFFFFFFFF, [game.player.get_rid()])
			var hit := sp.intersect_ray(rq)
			print("VT probe x=", x, " ", (hit["position"] as Vector3).y if not hit.is_empty() else -1.0, " ", (hit["collider"] as Node).get_path() if not hit.is_empty() else "")
		var rq2 := PhysicsRayQueryParameters3D.create(pos() + Vector3(0, -0.6, 0), pos() + Vector3(2.0, -0.6, 0), 0xFFFFFFFF, [game.player.get_rid()])
		var h2 := sp.intersect_ray(rq2)
		print("VT probe ahead ", h2)
	await _wait(2.0)
	check("Sanctuary visible again", game.region.visible)
	check("Sanctuary night restored", float(game.vareth_mix) < 0.2, str(game.vareth_mix))
	# Every Vareth area has a zone and a mood.
	for a in [["The Verdant Approach", Vector3(-225, 5, 0)], ["The Whispering Canopy", Vector3(-235, 5, -110)], ["The River of Returning", Vector3(-260, 0, 120)],
			["Hearthward", Vector3(-320, 6, 10)], ["The Forgotten Grove", Vector3(-415, 5, -120)], ["The River Road", Vector3(-440, 5, 170)]]:
		var zp: Vector3 = a[1]
		zp.y = v.terrain.height_at(zp.x, zp.z) + 1.0
		check("zone " + str(a[0]), str(v.zone_at(zp)) == a[0], str(v.zone_at(zp)))
