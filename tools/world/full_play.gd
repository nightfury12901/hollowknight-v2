extends "res://tools/world/full_play_core.gd"
## The route: what a player does, in order. See full_play_core.gd for how.

func _init() -> void:
	CHAPTERS = {
	"s1": [["look"], "lore:approach_waystone", "waystone:The Broken Approach", ["near", "Climb over", Vector3(1.5, 12.5, -106.4)], ["near", "Climb over", Vector3(-1.5, 10.6, -101.6)],
		Vector2(3, -90), ["look"], "lore:watchtower_orders", "lore:maren_2", "watchtower_view", "beacon:sanctuary", ["look"], Vector2(0, -36), "waystone:The Ruined Courtyard",
		["hunt", "sentinel"], ["flag", "boss.sentinel.defeated"], "lore:sentinel_plinth", "lore:courtyard_inscription"],
	"s2": ["waystone:The Eastern Hospice", ["talk", "npc:joric", ["sentinel_done", "who", "favour", "leave"]], "lore:maren_1", ["hunt", "gatebreaker"], ["flag", "boss.gatebreaker.defeated"],
		["hunt", "shade_woods"], "lore:woods_shrine_marker", "woods:roots", ["call", "stones"], "lore:woods_shrine_plaque", "woods:sword", ["flag", "puzzle.woods_stones.solved"]],
	"s3": [["hunt", "shade_bastion"], "lore:seven_blades_reliefs", "lore:bastion_armory_ledger", "seven_blades:6", ["call", "blades"], ["flag", "puzzle.seven_blades.solved"], ["look"],
		["call", "slip_on"], "bastion:vault_enter", "lore:joric_ledger", "chest.vault_chest_a", "chest.vault_chest_b", "bastion:vault_exit", "waystone:The West Gate", ["call", "slip_off"], "gate:west",
		["talk", "npc:joric", ["give", "leave"]], "hospice:cellar", "chest.hospice_cellar", "hospice:cellar_up"],
	"s4": ["lore:aqueduct_plaque", Vector2(72, -12), "aqueduct:ice", "aqueduct:gate_c", "aqueduct:gate_b", "aqueduct:gate_a", "aqueduct:gate_c", ["flag", "puzzle.aqueduct.solved"], ["look"],
		"aqueduct:lift_down", ["look"], "aqueduct:lift_up", ["look"], Vector2(0, 60), Vector2(0, 90), ["look"], "archive:door", "archive:enter"],
	"s5": ["waystone:The Sunken Archive", "lore:archive_founding", "chest.archive_stacks", "archive:inner_lever", "chest.archive_gallery", "lore:maren_3", "archive:culvert_lever", "lore:counterweight_plaque",
		"archive:weight2", "archive:weight4", ["flag", "puzzle.counterweight.solved"], ["wait", 2.0], "lore:vigil_mural", "bells:inspect", ["call", "bells"], ["flag", "puzzle.seven_bells.solved"],
		"chest.archive_records", "lore:threshold_record", ["wait", 1.5], ["hunt", "oathbroken"], "lore:antechamber_inscription", ["call", "shadows"], ["flag", "puzzle.shadow_oath.solved"]],
	"s6": [Vector3(0, -24, 14), ["look"], "waystone:The Guardian's Sanctum", ["talk", "npc:ilyra", ["defy", "sheathe"]], ["call", "duel"], ["call", "pillars"], ["talk", "npc:ilyra", ["promise_keep"]], ["flag", "npc.ilyra.trial_passed"],
		"ancient_way:sanctum", "route:vareth", ["wait", 2.0], ["flag", "zone.vareth_gorge.reached"]],
	"v1": [["look"], "lore:v_gorge_quartermaster", "waystone:The Lower Falls", "lore:v_threshold_marker", ["look"], "cache:v_falls_cave", "v_watch:chain", "lore:v_watch_log", "lore:v_gate_relief", "v_gate:valve", "v_gate:crank_a",
		["try", "v_gate:gear"], "v_watch:gear", "v_gate:gear", "v_gate:crank_b", ["flag", "puzzle.v_gate.solved"], ["call", "gate_wait"], Vector2(-290, -2), ["look"], "waystone:Hearthward",
		["talk", "npc:nera", ["ask_forest"]], "v_hearth:beacon", ["talk", "npc:ketter", ["why", "help"]], ["talk", "npc:aune", ["help"]], ["talk", "npc:hollis", ["help"]], "v_hearth:lens"],
	"v2": [["hunt", "v_briar_stag"], "v_watch:beacon", "npc:ama", "v_ama:peg", "lore:v_canopy_whisper", ["call", "canopy"], ["look"], "v_canopy:plate", ["flag", "puzzle.v_canopy.solved"], "cache:v_beech",
		["talk", "npc:nera", ["ok"]], ["talk", "npc:nera", ["yes"]], ["talk", "npc:aune", ["ok"]], ["talk", "npc:ketter", ["ok"]]],
	"v3": ["lore:v_river_regulator", "lore:v_river_relief", "v_river:sluice_1", "v_river:sluice_3", ["flag", "puzzle.v_river.solved"], ["look"], Vector2(-278, 106), ["wait", 2.5], ["call", "stones_over"], Vector2(-278, 142), ["talk", "npc:tobin", ["return"]], "lore:v_poacher_camp", Vector2(-278, 137), ["call", "stones_back"],
		["talk", "npc:hollis", ["ok"]], "v_hearth:store", "lore:v_undercroft", "npc:wren_hollow", "v_hollow:map", "v_hollow:lift_pin", "v_hollow:lift_up", ["talk", "npc:nera", ["give"]], ["flag", "npc.nera.map_delivered"]],
	"v4": ["v_aq:diverter", ["look"], "v_aq:plug", "v_aq:ladder", "v_aq:crane", ["wait", 2.0], "v_aq:oath", ["flag", "puzzle.v_aqueduct.solved"], "v_grove:shrine", "v_grove:dead_1", "v_grove:dead_2",
		Vector2(-400, -90), Vector2(-396, -60), Vector2(-395, -30), Vector2(-398, 5), Vector2(-402, 28), "lore:v_sanctum_hall", ["look"], "lore:v_seals", ["use", "v_seal:1", 2], ["use", "v_seal:2", 2], ["flag", "puzzle.v_seals.solved"], "waystone:The Forgotten Archives", "lore:v_archive",
		"waystone:The Heartwood Descent", "lore:v_heartwood", ["use", "v_ring:1", 3], ["use", "v_ring:3", 2], ["flag", "puzzle.v_heartwood.solved"]],
	"v5": [["hunt", "monarch"], ["flag", "boss.monarch.defeated"], ["wait", 3.0], ["flag", "boss.monarch.choice_made"], ["look"], ["near", "Climb:the risen roots", Vector3(-446.0, -24.0, -17.5)],
		"npc:nera", "npc:nera", "foundry:core", ["flag", "route.aetherion_lift.core"], ["travel", "Hearthward", "The Eastern Hospice"]],
	"a1": ["npc:joric", "route:aetherion", "route:silverspine:up", ["look"], "lore:a_evacuation", "lore:a_viaduct_tally", "waystone:The Ascendant Approach", Vector2(216, -4), "lore:a_gate_ledger", Vector2(246, -4), ["look"], Vector2(284, -4),
		["squad", "a_first_court"], Vector2(330, -8), Vector2(360, -8), ["look"], "waystone:Orison", ["flag", "zone.aetherion.orison"], ["talk", "npc:ione", ["who", "help"]]],
	"a2": [["talk", "npc:orin", ["what", "help", "yes"]], "star:2", "star:1", "lore:a_open_hand", "npc:halden", "lore:a_alignment_rule", ["call", "dials"], ["flag", "puzzle.a_align.solved"], ["look"], "observatory:stage:down", "observatory:glass",
		"lore:a_orrery_works", "observatory:stage:up", "star:3", "lore:a_intact_chart", "lore:a_crown_sighting", ["look"], "constellation:1", "constellation:2", "constellation:6", ["flag", "puzzle.a_constellation.solved"], ["wait", 3.0], "cache:a_chart_archive"],
	"a3": [Vector2(360, -8), Vector2(330, -8), Vector2(302, -4), Vector2(294, -20), Vector2(294, -46), Vector2(290, -64), Vector2(290, -80), "waystone:The Crown Aqueduct", "lore:a_water_rule", "aqueduct:gate2", "aqueduct:gate0", "aqueduct:gate1", ["look"], "lore:a_bridge_rule", ["call", "bridge"], ["flag", "puzzle.a_bridge.solved"], ["look"], Vector2(441, -10), ["squad", "a_sanctum_court"],
		"waystone:The Sanctum Forecourt", ["look"], Vector2(480, -10), "lore:a_hall_of_bearers", "sanctum:north", "sanctum:secret", ["wait", 3.0], "cache:a_reliquary", "lore:a_load_table", "sanctum:south", ["flag", "sanctum.a_doors.open"], ["wait", 3.0],
		"lore:a_crown_engine", ["use", "crown:reg0", 2], ["use", "crown:reg1", 5], ["use", "crown:reg2", 3], "crown:lever", ["flag", "puzzle.a_crown.solved"], ["wait", 2.0], "crown:lift:up", ["look"], "lore:a_empty_cradle", ["wait", 14.0], ["look"]],
	}

func stones() -> void:
	var w = game.region.location("West")
	for i in 3:
		var g := 0
		while w._stone_dir(i) != int(w.waystones[i]["dir"]) and g < 9 and not GameState.has_flag("puzzle.woods_stones.solved"):
			g += 1
			await use("woods:stone%d" % i)

## The gate takes a moment to open; nobody turns round and looks for a cellar.
func gate_wait() -> void:
	await _wait(4.0)

func slip_on() -> void:
	slip = true

func slip_off() -> void:
	slip = false

func blades() -> void:
	var w = game.region.location("West")
	for i in 7:
		var g := 0
		while w._statue_dir(i) != int(w.FOUNDERS[i]["dir"]) and g < 9:
			g += 1
			await use("seven_blades:%d" % i)

func bells() -> void:
	for s in game.region.location("Archive").VIGIL_ORDER:
		await use("bell:" + s)

func shadows() -> void:
	var a = game.region.location("Archive")
	for ray in [1, 3, 5, 7]:
		var g := 0
		while a._shadow_facing(ray) != (ray + 4) % 8 and g < 9:
			g += 1
			await use("shadow:%d" % ray)

func duel() -> void:
	await _wait(0.6)
	await danger()
	await _wait(1.0)
	await ui(["sheathe"])
	if not GameState.has_flag("trial.started"): await use("npc:ilyra", 1, ["sheathe"])

func pillars() -> void:
	for i in 7: await use("pillar:%d" % i, 1, ["honest"])

## Follows the pollen light: the three right decks, never the short way.
func canopy() -> void:
	var c = null
	for l in game.vareth.locations:
		if l.get("deck_y") != null: c = l
	for i in 4:
		var d: Array = c.DECKS[i]
		await goto(Vector3(d[0], c.deck_y[i], d[1]), 3.2)

func dials() -> void:
	var d: Array = game.aetherion.location("Observatory").DIALS
	for i in [0, 2, 1]:
		await use("align:%d" % i, posmod(int(d[i]["want"]) - int(d[i]["start"]), 8))

func bridge() -> void:
	await use("bridge:brake")
	for i in 3:
		await use("bridge:hook%d" % i)
		await use("bridge:wind")
		await _wait(0.6)
	await use("bridge:brake")

## The risen stones: a run and a jump from each to the next.
func stones_over() -> void: await _hop(false)
func stones_back() -> void: await _hop(true)
func _hop(back: bool) -> void:
	var rv = null
	for l in game.vareth.locations:
		if l.get("stones") != null and l.get("wheel") != null: rv = l
	var line: Array = rv.stones.duplicate()
	if back: line.reverse()
	else: await _wait(3.5)      # they are still rising
	for s: Node3D in line:
		var to := s.global_position
		var t := clock
		while fxz(kpos(), to) > 0.55 and clock - t < 4.0:
			look_at_point(Vector3(to.x, kpos().y, to.z))
			move_dir(to - kpos())
			if game.player.is_on_floor() and fxz(kpos(), to) < 2.75 and fxz(kpos(), to) > 1.6: await tap(KEY_SPACE)
			await get_tree().physics_frame
		if OS.get_cmdline_user_args().has("--strict"): print("HOP stone %s Kael %s after %.1f" % [to.snapped(Vector3.ONE * 0.1), kpos().snapped(Vector3.ONE * 0.1), clock - t])
		release_all()
		while not game.player.is_on_floor() and clock - t < 5.0: await get_tree().physics_frame
		await _wait(0.12)
	if kpos().y < -1.0: issue("fell in the river")
