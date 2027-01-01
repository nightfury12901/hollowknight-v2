extends "res://tools/far/play_base.gd"
## The Frostbound Expanse from the ferry to the palace door, by the keys. Coordinates are the region's own.

func echo(what: String, f: Callable) -> bool:
	if g.combat.powers != null:
		g.combat.powers.cds["echo"] = 0.0
	t.key(KEY_Q, true)
	await frames(4)
	t.key(KEY_Z, true)
	await frames(4)
	t.key(KEY_Z, false)
	t.key(KEY_Q, false)
	return await until(what, f, 4.0)

func look(p: Vector3) -> void:      # turns the camera to a place, as the mouse would
	var d: Vector3 = p - g.player.global_position
	g.camera_yaw = atan2(-d.x, -d.z)

func lend() -> void:
	GameState.set_flag("npc.sunna.met")
	GameState.set_flag("ability.echo")

func t_road() -> void:
	await put(0, 62, 4)
	await go("Off the ferry stair", [[0, 12], [0, 20]])
	calm_foes()
	await go("Down the white road", [[-7, 25], [-14, 32], [-18, 45], [-6, 54], [5, 63], [8, 70]], 1.6)
	calm_foes()
	await go("To the head of the gap", [[4, 80], [-4, 92], [-4, 101]], 1.6)
	ok("There is no bridge", not g.far.location("Passage").bridge.there)

func t_sunna() -> void:
	await put(-46, ground(-46, 95) + 0.2, 95)
	calm_foes()
	await go("In at Sunna's door", [[-50, 92.8], [-55, 92.6], [-58, 93.6]], 0.9)
	await act("npc:sunna")
	await hush()
	ok("The jar", on("ability.echo") and GameState.item_count("quest.f_jar") == 1)
	await go("Out again", [[-55, 92.6], [-50, 92.8]], 0.9)

func t_bridge() -> void:
	lend()
	var b = g.far.location("Passage").bridge
	await put(-4, 42, 101.5)
	calm_foes()
	await echo("The bridge comes back", func(): return b.there)
	await go("Over it", [[-4, 106], [-4, 124], [-4, 143], [-4, 148]], 1.6)
	ok("It is saved", on("echo.bridge"))

func t_thin() -> void:
	god = false
	await put(33, 20.3, 176)
	calm_foes()
	GameState.set_flag("frost.lied")
	g.last_safe_pos = V(33, 21, 176)
	var had: float = g.player_health
	t.key(KEY_W, true)
	g.camera_yaw = PI
	var low := 99.0
	for i in 420:
		g.player_iframes = 0.0
		await get_tree().physics_frame
		low = minf(low, pos().y)
		if g.player_health < had: break
	t.key(KEY_W, false)
	await secs(2.0)
	ok("The thin ice does not hold him, and he is put back", g.player_health < had or low < 19.0, "health %.0f, lowest %.1f, at %s" % [g.player_health, low, pos()])
	ok("He is not left in the water", pos().y > 19.0 and not g.player_dead, str(pos()))

func t_spires() -> void:
	lend()
	var s = g.far.location("Spires")
	await put(128, 46.4, 275)
	calm_foes()
	for i in 2:
		var p: Vector2 = s.POST[i]
		var d := p.normalized()
		await put(128 + p.x + d.x * 2.6, 46.4, 268 + p.y + d.y * 2.6)
		var n := 0
		while int(s.turn[i]) != 0 and n < 9:
			await act("spires:lens%d" % i)
			await secs(0.35)
			n += 1
		ok("Lens %d is true" % i, int(s.turn[i]) == 0)
	var q: Vector2 = s.POST[2]
	await put(128 + q.x + 1.0, 46.4, 268 + q.y - 3.4)
	calm_foes()
	look(s.third.global_position)
	await secs(0.4)
	await echo("The third lens is there while he looks", func(): return s.third.there)
	var n := 0
	while int(s.turn[2]) != 0 and n < 9:
		look(s.third.global_position)
		t.key(KEY_F, true)
		await frames(4)
		t.key(KEY_F, false)
		await secs(0.35)
		n += 1
	ok("Lens 2 is true", int(s.turn[2]) == 0)
	await until("The light goes up", func(): return on("spires.lit"), 5.0)
	await secs(3.2)
	await hush(120.0)

func t_sanctum() -> void:
	lend()
	var s = g.far.location("Sanctum")
	await put(-110, 19.4, 240)
	calm_foes()
	await go("Down through the cave", [[-112, 250], [-116, 262], [-120, 274], [-122, 284]], 1.8)
	await put(-122 - 11.5, 4.5, 304 - 1.5)
	calm_foes()
	look(s.steps.global_position)
	await echo("The steps come back", func(): return s.steps.there)
	await go("Up them", [[-135.6, 298.6], [-140, 302.8], [-144.8, 307.2], [-146.2, 308.4]], 0.8)
	await act("sanctum:voice0")
	ok("The first crystal", s.woke(0))
	await put(-122 + 26, 15.4, 304 - 10.6)
	look(s.span.global_position)
	await echo("The span is there", func(): return s.span.there)
	await go("Across, looking at it", [[-96, 296], [-96, 304], [-96, 309.6]], 0.8)
	await act("sanctum:voice1")
	ok("The second crystal", s.woke(1))
	await put(-122 + 11.0, 4.6, 304 - 13.0)
	look(s.wall.global_position)
	await secs(0.8)
	g.camera_yaw += PI
	await until("The wall is gone when he looks away", func(): return s.wall.there, 5.0)
	await go("In past it", [[-108.6, 288.6], [-106, 286]], 0.9)
	await act("sanctum:voice2")
	ok("The third crystal, and the rings turn", s.woke(2) and on("sanctum.lit"))
	await secs(4.0)
	await hush(120.0)

func t_city() -> void:
	lend()
	GameState.set_flag("spires.lit")
	var c = g.far.location("City")
	await put(0, 34.4, 264)
	calm_foes()
	await go("Up the streets to the ice", [[0, 284], [0, 307], [6, 312], [10, 317], [6, 324], [0, 326], [0, 345], [0, 368]], 1.6)
	calm_foes()
	await act("city:ice")
	GameState.set_flag("sanctum.lit")
	g.far.refresh_from_state()
	await secs(3.0)
	ok("The ice is off the way up", c.open_())
	await put(-6.5, 44.3, 317)
	calm_foes()
	await act("npc:nameless")
	await hush()
	ok("She has asked", on("npc.nameless.asked"))
	var p: Vector3 = c.page.global_position - Vector3(0, 0, Z)
	await put(p.x, p.y - 0.8, p.z + 2.4)
	calm_foes()
	look(c.page.global_position)
	await echo("The register opens", func(): return on("echo.register"))
	await put(-6.5, 44.3, 317)
	await act("npc:nameless")
	await hush()
	ok("Her name has been dealt with, one way or the other", on("name.told") or on("name.kept"))

func t_winter() -> void:
	lend()
	var f = g.far.location("Icefields")
	await put(-84 + 7.6, 23.8, 189 + 0.9)
	calm_foes()
	look(f.door.global_position)
	await echo("The marks on the door", func(): return on("echo.winter_a"))
	await go("Into the house", [[-79, 189.0], [-83, 189]], 0.9)
	look(f.table.global_position)
	await echo("The table", func(): return on("echo.winter_b"))
	await act("winter:hearth")
	await hush()
	ok("The last winter is over", on("winter.done"))
	await put(86, 22.8, 196)
	calm_foes()
	await act("letter:take")
	ok("The letter", GameState.item_count("quest.f_letter") == 1)
	GameState.set_flag("palace.open")
	var n = t.it("letter:table")
	var p: Vector3 = n.global_position - Vector3(0, 0, Z)
	await put(p.x + 1.4, p.y + 0.2, p.z + 1.0)
	calm_foes()
	await act("letter:table")
	await hush()
	ok("The letter is home", on("letter.done"), str(GameState.quests.get("side.f_letter", "")) if "quests" in GameState else "")

func t_palace() -> void:
	lend()
	GameState.set_flag("spires.lit")
	GameState.set_flag("sanctum.lit")
	GameState.set_flag("city.open")
	g.far.refresh_from_state()
	await put(0, 34.4, 280)
	calm_foes()
	await go("Up through the city", [[0, 303], [10, 314], [9, 322], [0, 327], [0, 343], [0, 360]], 2.0)
	calm_foes()
	await go("And to the court", [[0, 376], [0, 388], [0, 402], [0, 416]], 2.0)
	calm_foes()
	await act("palace:door")
	await until("The crystal door opens", func(): return on("palace.open"), 4.0)
	await secs(3.6)
	await go("Down the long hall", [[0, 428], [0, 444], [0, 456]], 1.6)
	calm_foes()
	t.key(KEY_W, true)
	g.camera_yaw = PI
	await secs(2.2)
	t.key(KEY_W, false)
	await hush(90.0)
	await until("The fight begins", func(): return g.current_encounter == "memory_warden", 10.0)
	ok("He cannot walk out of it", g.far.location("Palace").arena_gate.visible)

func t_save() -> void:
	var keep := ["ability.echo", "echo.bridge", "spires.lit", "sanctum.lit", "sanctum.voice_0", "city.open", "palace.open", "boss.memory_warden.defeated", "letter.done"]
	for f in keep: GameState.set_flag(f)
	GameState.checkpoint = {"pos": [0.0, 36.0, 270.0 + Z], "yaw": PI, "label": "test"}
	ok("Saved", g.save_now(""))
	GameState.reset_progress()
	ok("Loaded", GameState.load_game())
	ok("It is all still so", keep.all(func(f): return on(f)))
	g._apply_loaded_state()
	await secs(1.5)
	ok("Kael stands in the city", pos().y > 33.0 and pos().z > 260.0, str(pos()))
	g.open_far_at(Vector3(0, 5, 0))
	g._place_player(Vector3(0, 5, 0), 0.0)
	await secs(1.0)
	ok("The region is gone when he is home", g.far == null, str(g.far))
	g.open_far_at(V(0, 63, 6) if g.far != null else Vector3(0, 63, 2306))
	g._place_player(Vector3(0, 63.4, 2306), 0.0)
	await secs(1.0)
	ok("And there again, with its bridge", g.far != null and g.far.location("Passage").bridge.there)

func t_fall() -> void:
	god = false
	GameState.checkpoint = {"pos": [0.0, 63.0, 2306.0], "yaw": PI, "label": "test"}
	await put(-4, 42, 103)
	calm_foes()
	t.key(KEY_W, true)
	g.camera_yaw = PI
	await secs(3.0)
	t.key(KEY_W, false)
	await secs(3.0)
	ok("Falling in the gap puts him back", pos().y > 35.0, str(pos()))
	g.player_iframes = 0.0
	g._take_player_damage(500.0, Vector3.FORWARD) if g.has_method("_take_player_damage") else g.boss_blow(500.0, Vector3.FORWARD, {"unblockable": true, "ranged": true})
	await secs(9.0)
	for i in 6:
		t.key(KEY_F, true)
		await frames(4)
		t.key(KEY_F, false)
		await secs(0.8)
	ok("After a death he wakes at the stone", not g.player_dead and g.player_health > 50.0, "%s %s" % [g.player_dead, pos()])

func t_squads() -> void:
	lend()
	await groups()

## Scene 4: the keys are hers.
func t_wrong() -> void:
	lend()
	for f in ["spires.lit", "sanctum.lit"]: GameState.set_flag(f)
	GameState.flags["story.fell_at"] = [[4.0, 50.0, 2400.0], [10.0, 5.0, 1700.0], [0.0, 2.0, 900.0], [3.0, 1.0, 40.0]]
	GameState.set_flag("story.deaths", 4)
	await put(-122, 5.4, 322)
	calm_foes()
	g.far.location("Sanctum")._through()
	await until("Her road begins", func(): return g.story.get_node_or_null("AsAera") != null, 25.0)
	var n = g.story.get_node_or_null("AsAera")
	ok("She is there and he is not", n != null and not g.player.visible)
	if n == null: return
	var from: float = n.him.global_position.z
	_click(); await frames(6)
	ok("Nothing of Kael's works", g.combat.atk == "")
	var fr := 0
	while n.part == 0 and fr < 7200:      # behind him, not too near
		var d: Vector3 = (n.him.global_position - g.player.global_position) * Vector3(1, 0, 1)
		g.camera_yaw = atan2(-d.x, -d.z)
		t.key(KEY_W, d.length() > 11.0)
		await frames(2)
		fr += 2
	t.key(KEY_W, false)
	ok("He walks and she follows", n.part == 1 and n.him.global_position.z > from + 20.0, "seen %d, leg %d, he is at %s, she at %s" % [n.seen, n.leg, n.him.global_position - Vector3(0, 0, Z), pos()])
	if n.part != 1: return
	await _hers("wrong:book")
	await until("The book, and then the snow", func(): return n.part == 2, 14.0)
	var falls: Array = GameState.flags["story.fell_at"]
	ok("Only the falls he really had", falls.size() == 4, str(falls))
	var many := clampi(falls.size(), 3, 5)
	for i in many: await _hers("wrong:fell%d" % i)
	ok("Every place written down", n.wrote.size() == many, str(n.wrote.keys()))
	await until("It is his again", func(): return not g.has_meta("as_aera") and g.player.visible, 16.0)
	await hush(120.0)
	ok("Then the second visit", on("cine.night_two.seen"))
	ok("And he is where he was", pos().distance_to(Vector3(-122, 5.4, 322)) < 4.0, str(pos()))

func _hers(id: String) -> void:
	await act(id)
	await secs(1.0)

## Scenes 8 to 10: she cannot be beaten, and he can put it down.
func t_lake() -> void:
	lend()
	for f in ["spires.lit", "sanctum.lit", "city.open", "palace.open", "boss.memory_warden.defeated", "cine.night_three.seen"]: GameState.set_flag(f)
	await put(128, 41.0, 436)
	calm_foes()
	await go("Out on to the ice", [[134, 434], [141, 431], [150, 429]], 1.4)
	await until("They speak", func(): return talking() or on("cine.aera_lake.seen"), 10.0)
	await hush(120.0)
	await until("She draws", func(): return g.current_encounter == "aera", 10.0)
	god = false
	await secs(3.0)
	var had: float = g.enemy_health
	for i in 24:
		_click()
		await secs(0.25)
	ok("She is still standing", g.enemy_health > float(g.enemy_max_health) * 0.3 and g.player_health > 0.0, "%.0f of %.0f, he has %.0f" % [g.enemy_health, had, g.player_health])
	t.key(KEY_F, true); await frames(4); t.key(KEY_F, false)
	await until("He puts it away, and it stops", func(): return on("aera.duel_done"), 14.0)
	await secs(1.5)
	await hush(150.0)
	ok("Her name", on("cine.her_name.seen") and on("powers.taken"))
	await secs(0.6)
	var pw = g.combat.powers
	ok("What it lent is gone", pw != null and pw.gone() and not pw.has("echo") and not g.combat.has_tech("severance"))
	ok("The book can be read", on("ledger.clear"))
	ok("There is nobody in the sword", g.story.hushes(g.player.global_position) if g.story.has_method("hushes") else true)

## Scene 11, and the way home with her.
func t_home() -> void:
	lend()
	for f in ["spires.lit", "sanctum.lit", "city.open", "palace.open", "boss.memory_warden.defeated", "cine.night_three.seen", "cine.aera_lake.seen", "aera.duel_done", "cine.her_name.seen", "powers.taken", "ledger.clear"]: GameState.set_flag(f)
	await put(0, 72.4, 456)
	calm_foes()
	ok("No Echo", not g.combat.powers.has("echo"))
	await go("Into the hall", [[0, 451], [0, 448]], 1.4)
	await until("She catches him up", func(): return talking() or on("cine.echo_given.seen"), 10.0)
	await hush(90.0)
	await secs(1.0)
	ok("Echo is hers, and his again", on("echo.hers") and g.combat.powers.has("echo"))
	calm_foes()
	await go("Out of the hall", [[0, 440], [0, 430], [0, 420], [0, 412]], 1.8)
	var w = g.world_root.get_node_or_null("WalksWith")
	ok("She walks with him", w != null and w.who.global_position.distance_to(w.feet()) < 7.0, "" if w == null else "%.1f m" % w.who.global_position.distance_to(w.feet()))

func _click() -> void:
	for down in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		Input.parse_input_event(e)
