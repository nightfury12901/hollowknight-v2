extends "res://tools/aetherion/aeth_test.gd"
## The parts that join the regions: travel, journal, dialogue, townsfolk, the new puzzles, saving them all.
##   world_test.tscn -- --only=data|ui|orin|people|lines|light|seventh|travel|keep

const Codex := preload("res://scripts/ui/codex.gd")
const Route := preload("res://scripts/ui/route.gd")
const SECT := ["data", "ui", "orin", "people", "lines", "light", "seventh", "travel", "keep", "old"]

func _run() -> void:
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
	GameState.use_save_slot("world_test_" + only)
	for id in SECT:
		if only == "" or id in only.split(","):
			await call("t_" + id)

## The one that is really there: Perrin can be in either of two places.
func it(id: String) -> Interactable:
	for n in get_tree().get_nodes_in_group("interactables"):
		if n.interact_id == id and n.radius > 0.0 and not (n is Node3D and not n.is_visible_in_tree()):
			return n
	return super.it(id)

## Talks to someone and always takes the choice with this id (or the first one offered).
func talk(who: String, picks := []) -> bool:
	game.start_dialogue(who)
	await _frames(3)
	if not game.dialogue_ui.active:
		check("talks: " + who, false)
		return false
	var todo := picks.duplicate()
	for i in 200:
		if not game.dialogue_ui.active:
			break
		var ch: Array = game.dialogue_ui.choices
		if ch.is_empty():
			key(KEY_SPACE, true)
			await _frames(1)
			key(KEY_SPACE, false)
			await _frames(1)
			continue
		var n := -1
		for q in ch.size():
			if not todo.is_empty() and String(ch[q].get("id", "")) == todo[0]:
				n = q
		if n < 0:
			n = ch.size() - 1
		else:
			todo.pop_front()
		key(KEY_1 + n, true)
		await _frames(1)
		key(KEY_1 + n, false)
		await _frames(2)
	if not todo.is_empty():
		check("choices offered by " + who, false, str(todo))
	return not game.dialogue_ui.active

func t_data() -> void:
	# Every link in the data leads somewhere; every quest stage can be reached by a flag something sets.
	var bad := []
	for id in ContentDB.dialogue if "dialogue" in ContentDB else {}:
		var d: Dictionary = ContentDB.dialogue[id]
		var nodes: Dictionary = d["nodes"]
		for e in d["entries"]:
			if not nodes.has(e["node"]):
				bad.append("%s entry %s" % [id, e["node"]])
		for nid in nodes:
			var n: Dictionary = nodes[nid]
			for c in n.get("choices", []):
				if String(c.get("next", "end")) != "end" and String(c.get("next", "")) != "" and not nodes.has(c["next"]):
					bad.append("%s.%s -> %s" % [id, nid, c["next"]])
			if String(n.get("next", "end")) not in ["end", ""] and not nodes.has(n["next"]):
				bad.append("%s.%s -> %s" % [id, nid, n["next"]])
			for a in n.get("actions", []):
				for k_ in a:
					if k_ in ["give_item", "take_item"] and ContentDB.item(String(a[k_][0] if a[k_] is Array else a[k_])).is_empty():
						bad.append("%s.%s item" % [id, nid])
	check("Dialogue links all lead somewhere", bad.is_empty(), str(bad))
	var lost := []
	for kind in ["people", "places", "codex", "clues"]:
		for id in Codex.table(kind):
			var s := JSON.stringify(Codex.table(kind)[id])
			var rx := RegEx.create_from_string("\"lore\\.([a-z_0-9]+)\"")
			for m in rx.search_all(s):
				if ContentDB.lore_entry(m.get_string(1)).is_empty():
					lost.append(m.get_string(1))
			var rq := RegEx.create_from_string("\"quest_done\": ?\"([a-z_.0-9]+)\"")
			for m in rq.search_all(s):
				if not ContentDB.quests.has(m.get_string(1)):
					lost.append(m.get_string(1))
	check("Codex points only at records and quests that exist", lost.is_empty(), str(lost))
	var zones := []
	for reg in [game.region, game.vareth, game.aetherion]:
		for z in reg.zones:
			zones.append(String(z["name"]).get_slice(" / ", 0))
	var nowhere := []
	for id in Codex.table("places"):
		if not zones.has(id) and id != "The Ancient Way":
			nowhere.append(id)
	check("Every place in the journal is a place in the world", nowhere.is_empty(), str(nowhere))
	check("Nothing is revealed at the start", Codex.known("people").is_empty() and Codex.known("clues").is_empty() and Codex.known("codex").size() <= 2, str(Codex.known("codex")))

func t_ui() -> void:
	key(KEY_J, true)
	await _frames(3)
	key(KEY_J, false)
	check("J opens the journal", game.journal_ui.active)
	for i in 7:
		key(KEY_E, true)
		await _frames(2)
		key(KEY_E, false)
		await _frames(1)
	check("Seven sections turn", game.journal_ui.tab == 0)
	key(KEY_M, true)
	await _frames(3)
	key(KEY_M, false)
	check("M goes from the journal to the map", game.map_ui.active and not game.journal_ui.active)
	var v0: int = game.map_ui.view
	key(KEY_1, true)
	await _frames(2)
	key(KEY_1, false)
	check("1 shows the whole world", game.map_ui.view == 0, str(v0))
	key(KEY_3, true)
	await _frames(2)
	key(KEY_3, false)
	check("Vareth's chart stays closed until it is found", game.map_ui.view == 0)
	key(KEY_ESCAPE, true)
	await _frames(3)
	key(KEY_ESCAPE, false)
	check("Esc closes the map and play goes on", not game.map_ui.active and not get_tree().paused)
	game._toggle_pause()
	await _frames(3)
	check("The pause menu opens", get_tree().paused)
	game._resume_game()
	await _frames(3)
	check("and closes", not get_tree().paused)
	var S = preload("res://scripts/ui/user_settings.gd")
	var was: float = S.get_("mouse")
	S.set_("mouse", 1.7)
	S.v = {}
	check("Settings are remembered", is_equal_approx(float(S.get_("mouse")), 1.7))
	S.set_("mouse", was)
	# hints come with time spent, never before
	await put(Vector3(-228, 2.6, -128))
	GameState.set_flag("puzzle.v_light.seen")
	check("One thought to begin with", Codex.hints("v_light").size() == 1)
	for i in 160:
		Codex.tick(Vector3(-228, 3, -130))
	check("Staying with a puzzle earns another", Codex.hints("v_light").size() == 2)

func t_orin() -> void:
	await put(Vector3(358.4, 93.1, -60.6))
	await talk("orin", ["what", "help", "yes"])
	check("Orin's work is in the quest log", Quests.is_active("side.a_weather") if Quests.has_method("is_active") else Quests.status("side.a_weather") == "active")
	GameState.add_item("quest.a_brass_lens", 2)
	await talk("orin", ["bye"])
	check("Two lenses are not three", not on("npc.orin.lenses"))
	GameState.add_item("quest.a_brass_lens", 1)
	await talk("orin")
	check("Three lenses change hands", on("npc.orin.lenses") and not GameState.has_item("quest.a_brass_lens"))
	var turns := [5, 3, 6]
	for i in 3:
		var W = game.aetherion.location("Weather")
		var p: Vector3 = W.its[i].global_position
		await put(p + Vector3(0.4, 0.1, 0.3))
		await act("weather:%d" % i, 1 + turns[i])
		check("%s is still" % W.GLASSES[i][3], W._dir(i) == 0, str(W._dir(i)))
	check("Three eyes open", on("weather.a_tuned"))
	await put(Vector3(358.4, 93.1, -60.6))
	await talk("orin", ["break"])
	check("The control lens comes out", on("npc.orin.choice_open") and on("route.aetherion.beacon"))
	await _frames(5)
	check("Quest complete, ring given", Quests.status("side.a_weather") == "complete" and GameState.has_item("relic.a_weather_ring"))

func t_people() -> void:
	for id in ["halden", "ione", "perrin", "cass"]:
		await put({"halden": Vector3(374, 110.1, -117), "ione": Vector3(390, 84.1, -20), "perrin": Vector3(395.5, 92.1, 77), "cass": Vector3(366, 84.1, 48)}[id])
		var n := it("npc:" + id)
		check("%s is there, on a floor" % id, n != null and absf(n.global_position.y - (pos().y - 1.0)) < 1.6, str(n.global_position if n != null else 0))
		await act_talk("npc:" + id)
	await talk("ione", ["help"])
	for l in ["a_alignment_rule", "a_crown_sighting", "a_tether_survey"]:
		GameState.set_flag("lore." + l)
	await talk("ione", ["home"])
	await _frames(4)
	check("Ione's sentence is finished", Quests.status("side.a_lecture") == "complete")
	await talk("perrin", ["find"])
	GameState.set_flag("lore.a_viaduct_tally")
	GameState.set_flag("lore.a_evacuation")
	await talk("perrin", ["truth"])
	await _frames(4)
	check("Perrin knows", Quests.status("side.a_three_places") == "complete")
	GameState.set_flag("npc.perrin.dov")
	await talk("dov")
	await talk("perrin")
	check("Word goes from Hearthward to the hanging streets", on("npc.perrin.told"))
	var folk = game.aetherion.location("People").folk
	var shown: int = folk.people.filter(func(e): return e["node"].visible).size()
	GameState.set_flag("puzzle.a_align.solved")
	folk.refresh()
	check("More people in the streets once the glasses are right", folk.people.filter(func(e): return e["node"].visible).size() >= shown + 3)
	var first := []
	for i in 3:
		game.start_dialogue("halden")
		await _frames(2)
		first.append(str(game.dialogue_ui.lines))
		game.dialogue_ui._end()
		await _frames(2)
	check("Nobody says the same thing twice running", first[0] != first[1] and first[1] != first[2] or first[1] != first[0])
	# walkers keep to the floor
	await put(Vector3(350, 80.6, -2))
	var low := 0
	for i in 600:
		await get_tree().physics_frame
	for e in folk.people:
		var n: Node3D = e["node"]
		if n.position.distance_to(Vector3(345, 80, -8)) < 40.0 and (n.position.y < 77.5 or n.position.y > 84.5):
			low += 1
	check("The lamp keeper stays on the stair", low == 0)

func act_talk(id: String) -> void:
	var n := it(id)
	var hits := [0]
	var cb := func(_n): hits[0] += 1
	n.used.connect(cb)
	for tries in 6:
		await go_quiet(Vector2(n.global_position.x, n.global_position.z), 1.0)
		key(KEY_F, true)
		await _frames(3)
		key(KEY_F, false)
		await _frames(6)
		if hits[0] > 0:
			break
	n.used.disconnect(cb)
	check("F talks: " + id, hits[0] > 0)
	for i in 60:
		if not game.dialogue_ui.active:
			break
		game.dialogue_ui._end()
		await _frames(2)

func t_lines() -> void:
	var W = game.aetherion.location("Weather")
	await put(Vector3(366.2, 84.1, 42.8))
	await act("line:near", 1, true)
	check("The winches wait for Cass", int(GameState.get_flag("puzzle.a_lines.n", 0)) == 0)
	GameState.set_flag("npc.cass.asked")
	await act("line:near")
	check("Near first: slack", int(GameState.get_flag("puzzle.a_lines.n", 0)) == 0)
	for e in [["middle", Vector3(394.6, 92.1, 80.4)], ["far", Vector3(348.4, 98.1, 85.6)], ["near", Vector3(366.2, 84.1, 42.8)]]:
		await put(e[1])
		await act("line:" + e[0])
	check("One note", on("puzzle.a_lines.solved"))
	await talk("cass")
	check("Cass opens the line", on("shortcut.a_line.open"))
	await put(W.FOOT + Vector3(2.6, 0.1, 1.6))
	await act("line:foot")
	await ride_done(16.0)
	check("The basket goes up to the lookout", pos().distance_to(W.TOP + Vector3.UP) < 2.5 and game.player.is_on_floor(), str(pos()))
	await act("line:top")
	await ride_done(16.0)
	check("and down to the plaza", pos().distance_to(W.FOOT + Vector3.UP) < 2.5, str(pos()))

func t_light() -> void:
	var L = null
	for n in game.vareth.locations:
		if n.get("mirrors") != null:
			L = n
	await put(L._p(L.A, 0.1) + Vector3(1.6, 0, 2.6))
	check("The shaft is noticed", on("puzzle.v_light.seen"))
	var w: Vector3 = L._p(L.W, 0.1)
	var d := Vector3(L.B.x - L.W.x, 0, L.B.y - L.W.y).normalized()
	await put(L._p(L.W + Vector2(d.x, d.z) * 4.0, 0.2))
	await go_quiet(Vector2(w.x - d.x * 3.0, w.z - d.z * 3.0), 0.5)
	check("The way in is shut", (pos() - w).dot(d) > 0.2, str((pos() - w).dot(d)))
	await put(L._p(L.A, 0.1) + Vector3(1.0, 0, 2.6))
	await act("v_light:0", 5)
	await put(L._p(L.B, 0.1) + Vector3(1.0, 0, 2.6))
	await act("v_light:1", 2)
	check("Borrowed Light", on("puzzle.v_light.solved"))
	await put(L._p(L.W + Vector2(d.x, d.z) * 4.0, 0.2))
	await go("Walk through the root window", [Vector2(w.x - d.x * 1.8, w.z - d.z * 1.8)], 0.7)
	await act("cache:v_borrowed_light")
	check("The root-warden's box", on("cache.v_borrowed_light.opened"))

func t_seventh() -> void:
	GameState.set_flag("lore.courtyard_inscription")      # the notice beside it has been read, so it gives way
	await put(game.region.kit.seat(Vector3(0, 0, 5.4)))
	await act("seventh:down", 1, true)
	check("The empty place keeps its counsel", not on("zone.seventh.entered"))
	GameState.set_flag("lore.archive_roll_of_the_seven")
	GameState.set_flag("puzzle.seven_blades.solved")
	await act("seventh:down")
	await _wait(2.2)
	check("The floor lets Kael down", pos().y < -60.0 and on("zone.seventh.entered"), str(pos()))
	await act("seventh:seal")
	check("The blank seal", GameState.has_item("relic.blank_seal"))
	await act("lore:seventh_place")
	await act("seventh:up")
	await _wait(2.2)
	check("and up again, into the courtyard", pos().y > -4.0 and pos().y < 8.0, str(pos()))
	var c: Vector3 = game.region.kit.seat(Vector3(-14, 0, -62), -0.2) + Vector3(0, 13.0, 0)
	await put(c + Vector3(0.4, 0.1, 1.0))
	await act("beacon:sanctuary")
	check("The Sanctuary's lamp is unbarred", on("route.sanctuary.beacon"))

func t_travel() -> void:
	GameState.set_flag("boss.sentinel.defeated")      # or he is waiting in the courtyard
	GameState.set_flag("route.sanctuary.beacon", false)
	var st := {}
	for s in Route.stones(get_tree()):
		st[s["label"]] = s
	check("Waystones in all three regions", st.has("The Ruined Courtyard") and st.has("Hearthward") and st.has("Orison"), str(st.keys()))
	var c: Vector3 = st["The Ruined Courtyard"]["pos"]
	await put(c + Vector3(0.0, 0.2, -1.4))
	await act("waystone:The Ruined Courtyard")
	check("Resting kindles a stone", Route.lit("The Ruined Courtyard"))
	var here: Dictionary = Route.near(get_tree(), pos())
	check("Kael stands at a kindled stone", not here.is_empty())
	check("An unvisited stone is refused", Route.why_not(here, st["Hearthward"]) != "")
	GameState.set_flag("waystone.Hearthward")
	GameState.set_flag("waystone.Orison")
	GameState.set_flag("waystone.The Eastern Hospice")
	check("Dark roads are refused", Route.why_not(here, st["Hearthward"]) != "" and Route.why_not(here, st["The Eastern Hospice"]) != "")
	GameState.set_flag("route.sanctuary.beacon")
	check("One beacon opens its own region", Route.why_not(here, st["The Eastern Hospice"]) == "" and Route.why_not(here, st["Hearthward"]) != "")
	GameState.set_flag("vareth.watch.lit")
	GameState.set_flag("route.aetherion.beacon")
	for to in ["Hearthward", "Orison", "The Ruined Courtyard"]:
		here = Route.near(get_tree(), pos())
		check("The road to %s is open" % to, Route.why_not(here, st[to]) == "", Route.why_not(here, st[to]))
		game.travel_to(st[to])
		await _wait(3.0)
		check("Arrived at %s, on the ground" % to, pos().distance_to(st[to]["pos"]) < 4.0 and game.player.is_on_floor() and not game.motion_lock, "%s stone %s floor %s lock %s scene %s %s" % [pos(), st[to]["pos"], game.player.is_on_floor(), game.motion_lock, game.story.c.active if game.story != null else false, game.story.c.id if game.story != null and "id" in game.story.c else ""])
	await put(Vector3(0, 1, -30))
	check("No travel away from a stone", Route.why_not(Route.near(get_tree(), pos()), st["Orison"]) != "")

func t_keep() -> void:
	var flags := ["waystone.Orison", "route.aetherion.beacon", "weather.a_tuned", "puzzle.a_lines.solved", "shortcut.a_line.open", "puzzle.v_light.solved", "visited.Orison", "npc.ione.done", "vey.1", "npc.perrin.told"]
	for f in flags:
		GameState.set_flag(f)
	GameState.set_flag("puzzle.a_lines.low", false)
	game.start_dialogue("halden")
	await _frames(4)
	game.dialogue_ui._end()
	var log: int = GameState.npc("halden").get("log", []).size()
	GameState.checkpoint = {"pos": [381.0, 85.0, -8.0], "yaw": 0.0, "label": "Orison"}
	check("Saved", game.save_now(""))
	GameState.reset_progress()
	check("Loaded", GameState.load_game())
	game._apply_loaded_state()
	await _wait(4.0)
	check("Everything new survives a save", flags.all(func(f): return on(f)))
	check("So does what was said", GameState.npc("halden").get("log", []).size() == log and log > 0)
	check("The basket waits where it was left", game.aetherion.location("Weather").basket.position.y > 100.0)
	check("Perrin has gone down to Hearthward", not game.aetherion.location("People").folk.people[3]["node"].visible)

## Joric and Ilyra know what happened elsewhere, say it once, and only when it is true.
func t_old() -> void:
	GameState.set_flag("dlg.joric.meet")
	check("Joric does not speak of Vareth before Kael has been", not (await offered("joric")).has("vareth"))
	GameState.set_flag("boss.monarch.choice_made")
	GameState.set_flag("zone.aetherion.orison")
	GameState.set_flag("zone.aetherion.observatory")
	GameState.set_flag("npc.ilyra.trial_passed")
	game.region.give("relic.blank_seal")
	await talk("joric", ["vareth", "height", "seal", "leave"])
	for f in ["vareth", "height", "seal"]:
		check("Joric answers: " + f, on("dlg.joric." + f))
	await talk("ilyra", ["seventh", "monarch", "warden", "trial", "leave"])
	for f in ["seventh", "monarch", "warden", "fail"]:
		check("Ilyra answers: " + f, on("dlg.ilyra." + f))
	var left := await offered("ilyra")
	check("Ilyra does not repeat herself", left == ["leave"], str(left))
	check("The conversation still closes", not game.dialogue_ui.active)

## What someone will let Kael say, right now.
func offered(who: String) -> Array:
	game.start_dialogue(who)
	await _frames(3)
	for i in 120:
		if not game.dialogue_ui.active or not game.dialogue_ui.choices.is_empty():
			break
		game.dialogue_ui.advance()
		await _frames(1)
	var ids: Array = game.dialogue_ui.choices.map(func(c): return String(c.get("id", "")))
	game.dialogue_ui._end()
	await _frames(2)
	return ids
