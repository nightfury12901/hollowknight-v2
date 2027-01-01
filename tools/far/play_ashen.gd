extends "res://tools/far/play_base.gd"
## Ashen Reach from the vent road to the ember in the sword, by the keys.

func t_road() -> void:
	await put(0, 34, 12)
	await go("Down the cinder road to the wagons", [[0, 24], [-12, 48], [4, 66], [12, 80]])
	calm_foes()
	await go("On to the outlook", [[12, 90], [4, 108]])
	calm_foes()
	await go("Down into Hearth", [[6, 120], [18, 132], [2, 146], [-10, 164]])
	ok("Entered Emberfall Valley", on("zone.ashen.emberfall") or on("visited.Emberfall Valley"), str(g.current_zone if "current_zone" in g else ""))
	await go("Through the town and up to the bridgehead", [[-14, 176], [-8, 200], [-3, 222], [0, 238]])
	await go("Out to the end of the broken bridge", [[0, 262], [0, 286]])
	ok("On the bridge", pos().y > 25.0, str(pos()))

func t_ways() -> void:
	await put(0, 26, 240)
	await go("From the bridgehead to the Black Anvil", [[0, 219], [6, 212], [7, 198], [9, 180], [26, 180], [62, 180], [70, 199], [84, 230], [94, 250], [108, 262], [112, 276]])
	calm_foes()
	ok("At the anvil", pos().y > 29.0, str(pos()))
	await put(-66, 20, 190)
	await go("From Hearth to Low Harrow", [[-70, 206], [-100, 214], [-112, 220]])
	calm_foes()
	await go("From Low Harrow to the memorial", [[-112, 234], [-112, 252], [-112, 280], [-112, 310], [-108, 320], [-108, 330]])
	ok("On the steps of the wall", pos().y > 42.0, str(pos()))

func t_fire() -> void:
	await put(-24, 20.5, 168)
	GameState.set_flag("npc.bexa.mended")
	var f = g.far.location("Emberfall").night
	if not ok("the evening's script is there", f != null): return
	await act("hearth:sleep")
	await until("Dusk, and the soldiers in the square", func(): return f.state == "dusk" and not g.motion_lock, 12.0)
	ok("Four of them", f.soldiers.size() == 4)
	f.ignite()
	calm_foes()
	var t0: float = f.clock
	for i in 3:
		await act("hearth:mill")
		await secs(0.5)
	ok("The mill is out", on("hearth.saved.mill"), "%.0f s" % f.clock)
	await act("hearth:healer")
	await until("The healer's cart is moved", func(): return on("hearth.saved.healer"), 5.0)
	await go("Up the street to the cistern", [[10, 180], [-6, 190], [-14, 176], [-27, 172], [-30, 176]], 1.4)
	await act("hearth:cistern")
	await secs(3.0)
	await go("By the west street", [[-40, 178], [-51, 184], [-57, 188]], 1.2)
	await act("hearth:well")
	ok("The street by the well is out", on("hearth.saved.well"), "%.0f s" % f.clock)
	await act("hearth:runa")
	await secs(4.0)
	ok("Runa is out", on("hearth.saved.runa"), "%.0f s" % f.clock)
	ok("There was time for four at the least", f.clock - t0 < 150.0, "%.0f s" % f.clock)
	var saved := 0
	for id in f.CASES: saved += int(on("hearth.saved." + id))
	print("VT   saved %d by %.0f s; fallen %s" % [saved, f.clock, f.fires.keys().filter(func(q): return f.fires[q]["fell"])])
	if ok("The inn still stands", not f.fires["inn"]["fell"]):
		await go("To the inn", [[-52, 184], [-46, 196], [-46, 202]], 1.2)
		await act("hearth:inn")
		ok("A child in his arms", not f.carrying.is_empty() and g.combat_locked)
		await go("Carrying the child to the bridge", [[-30, 192], [-14, 200], [-6, 212], [0, 219], [0, 234]], 1.6)
		ok("The child is set down", f.carrying.is_empty() and on("hearth.saved.inn") and not g.combat_locked)
	f.clock = 300.0
	await until("The last roof falls, and there is the boy", func(): return f.state == "boy", 6.0)
	await secs(7.0)
	await put(-34, 20.3, 182)
	await act("hearth:tam")
	await go("Tam to the bridge", [[-14, 198], [-6, 212], [0, 219], [0, 234]], 1.6)
	ok("Sorn came to ask", on("cine.sorn_asks.seen"))
	await secs(1.0)
	await hush()
	ok("Hearth is burned, and it is written down", on("hearth.burned") and f.state == "over")

func t_weight() -> void:
	var an = g.far.location("Anvil") if g.far.location("Anvil") else g.far.location("Black Anvil")
	await put(118, 31, 280)
	calm_foes()
	await act("forge:ore1")
	await act("forge:load")
	await act("forge:ore2")
	await act("forge:load")
	ok("Three on the scale", an.weight() == 3, str(an.weight()))
	await act("forge:brake")
	await until("The platform goes part of the way", func(): return an.plat_y > 2.8, 12.0)
	await secs(0.6)
	await act("forge:ore3")
	ok("The great ore is in his arms, and he cannot fight", an.carry == 2 and g.combat_locked)
	await go("Down off the shelf", [[149.2, 291.6], [145.4, 291.6], [142.6, 286.4], [140, 285]], 1.0)
	await secs(0.5)
	if an.plat_y > 0.4:
		await act("forge:call")
		await until("The platform comes down", func(): return an.plat_y < 0.3, 12.0)
	await act("forge:load")
	ok("Six on the scale", an.weight() == 6, str(an.weight()))
	await act("forge:brake")
	await until("All the way up", func(): return an.plat_y > 5.6, 14.0)
	await secs(0.6)
	await go("Off the platform", [[142.6, 294.6], [148.6, 296.0]], 1.0)
	await act("forge:one")
	await until("The first fire", func(): return an.lit(1), 8.0)
	await secs(3.0)
	await hush()

func t_flow() -> void:
	var an = g.far.location("Anvil") if g.far.location("Anvil") else g.far.location("Black Anvil")
	GameState.set_flag("forge.1")
	an.refresh()
	await put(140, 37, 304)
	calm_foes()
	await act("flow:a")
	await secs(9.0)
	await go("Round the second stone and into the hot room", [[140, 306.4], [150.4, 306.4], [149.6, 311.4], [148.5, 314.6], [148.5, 316.4], [152, 316.4]], 0.6)
	await act("flow:c")
	await go("Out of the hot room", [[153, 316.4], [148.5, 316.4], [148.5, 314.6], [149.8, 311.4], [150.4, 306.4]], 0.7)
	await go("Round to the long chain", [[140, 306.0], [131, 305.6], [128.6, 308.2], [118, 308.2], [112.4, 314.6]], 1.0)
	await act("flow:b")
	await until("The second fire", func(): return an.lit(2), 20.0)
	await secs(3.0)
	await hush()

func t_temper() -> void:
	var an = g.far.location("Anvil") if g.far.location("Anvil") else g.far.location("Black Anvil")
	GameState.set_flag("forge.1")
	GameState.set_flag("forge.2")
	an.refresh()
	await put(130, 43, 334)
	calm_foes()
	await act("temper:0")
	await go("Past the hammer", [[118, 330], [146, 330], [152, 336]], 1.4)
	await act("temper:1")
	calm_foes()      # (they knock him off the bellows: that is the point of them, but not of this test)
	await secs(1.0)
	await act("temper:2")
	await until("The third fire", func(): return an.lit(3), 12.0)
	await secs(4.0)
	calm_foes()
	await hush()
	await put(130, 43, 334)
	calm_foes()
	await act("temper:lay")
	await secs(2.0)
	await hush()
	ok("Varynth is forged", on("varynth.forged"))

func t_silent() -> void:
	for f in ["hearth.burned", "forge.1", "forge.2", "forge.3", "varynth.forged"]:
		GameState.set_flag(f)
	g.far.refresh_from_state()
	await put(82, 25, 226)
	await go("Into High Step", [[83, 233]], 1.2)
	await secs(3.0)
	await hush()
	await secs(2.0)
	ok("They came for him", g.combat_dir.foes.size() > 0)
	for i in 30:
		if on("silent.step"): break
		for f in g.combat_dir.foes:
			if is_instance_valid(f.body) and f.state != "dead": f.hit({"dmg": 400.0, "poise": 100.0, "dir": Vector3.FORWARD, "str": "heavy", "msg": "", "pos": f.body.global_position, "knock": 1.0})
		await secs(1.0)
	ok("High Step is empty", on("silent.step"))
	print("VT   foes in High Step: ", g.combat_dir.foes.size() if "foes" in g.combat_dir else "?")
	calm_foes()

func t_depths() -> void:
	for f in ["forge.1", "forge.2", "forge.3", "varynth.forged", "hearth.burned"]:
		GameState.set_flag(f)
	g.far.refresh_from_state()
	await put(-3, 26, 250)
	await act("depths:down")
	await until("Down", func(): return pos().y < -30.0 and not g.motion_lock, 8.0)
	calm_foes()
	var d = g.far.location("Depths") if g.far.location("Depths") else g.far.location("Furnace Depths")
	await go("Over the slabs that will not bear him twice", [[-5.6, 375.0], [-9.14, 377.2, 0.3], [-10.62, 382.86, 1.35], [-16.5, 382.9, 1.35], [-17.98, 388.54, 1.35], [-23.86, 388.58, 1.35], [-29, 394, 1.35]], 0.8, true, 5)
	ok("Across", pos().y > -40.0, str(pos()))
	await secs(1.0)
	await go("To the edge", [[-26, 399.6]], 0.8)
	await until("The platform comes", func(): return Vector2(d.swings[0][0].position.x + 20.5, d.swings[0][0].position.z - Z - 401.4).length() < 0.8, 12.0)
	await go("On to it", [[d.swings[0][0].position.x, d.swings[0][0].position.z - Z, 1.0]], 0.9)
	await until("It carries him over", func(): return Vector2(d.swings[0][0].position.x + 11.9, d.swings[0][0].position.z - Z - 406.7).length() < 0.8, 12.0)
	await go("On to the middle rock", [[-10.6, 407.6], [-5, 411, 0.5]], 1.0)
	calm_foes()
	await act("depths:pour")
	await secs(7.0)
	await go("To the lip", [[4.6, 415.6]], 0.7)
	await go("Over the poured bridge", [[6.8, 416.4], [17.4, 423.0], [26.4, 428.6], [33, 432]], 1.0)
	calm_foes()
	await act("depths:heat")
	await secs(8.0)
	await go("Through the bronze door", [[32, 437.5], [28.8, 447], [26.2, 455], [24, 462]], 1.0)
	calm_foes()
	await go("To the prisoners' lift", [[17.2, 465.6], [2, 476.4], [-6, 482]], 1.0)
	calm_foes()
	await act("depths:up")
	await until("Up under the gate", func(): return pos().y > 25.0 and not g.motion_lock, 8.0)
	calm_foes()
	await act("citadel:span")
	await secs(5.0)
	ok("The span is down", on("citadel.bridge"))
	await go("Back over the long bridge", [[0, 346], [0, 316], [0, 290], [0, 262]], 1.2)

func t_citadel() -> void:
	for f in ["forge.1", "forge.2", "forge.3", "varynth.forged", "hearth.burned", "citadel.bridge"]:
		GameState.set_flag(f)
	g.far.refresh_from_state()
	await put(0, 30, 348)
	await go("Across the court", [[0, 360], [0, 380], [0, 396]], 1.4)
	calm_foes()
	await go("Up through the halls", [[0, 404], [0, 420], [0, 438]], 1.4)
	calm_foes()
	await act("citadel:hall")
	await secs(3.0)
	await go("Into the round hall", [[0, 446], [0, 449]], 1.4)
	await _go("On to his floor", [[0, 459]], 1.4, false, false)
	await until("He is there", func(): return talking() or g.current_encounter == "tyrant", 8.0)
	await secs(1.0)
	await hush()
	ok("The fight is on", g.current_encounter == "tyrant", g.current_encounter)

func t_after() -> void:
	for f in ["forge.1", "forge.2", "forge.3", "varynth.forged", "hearth.burned", "citadel.bridge", "cine.meet_tyrant.seen"]:
		GameState.set_flag(f)
	g.far.refresh_from_state()
	await put(0, 36, 470)
	if g.current_encounter == "":
		g.start_encounter("tyrant")
	await secs(2.0)
	var b = g.boss_ctl
	b.phase = 3
	b.cit.drop(3); b.cit.drop(2); b.cit.drop(1)
	await secs(3.0)
	g.enemy_health = 20.0
	b.phase = 3
	var n := 0
	while g.current_encounter != "" and n < 60:
		n += 1
		b.hit_boss({"dmg": 60.0, "dir": Vector3(0, 0, 1), "kind": "heavy"}) if b.has_method("hit_boss") else g._damage_enemy(60.0, "test")
		await secs(0.5)
	ok("He is beaten", on("boss.tyrant.defeated"))
	await secs(1.0)
	await hush()
	var cit = g.far.location("Citadel")
	ok("He is on his knees on the last of the floor", is_instance_valid(cit.kneeling))
	await act("sorn:leave", 0.6)
	await secs(1.0)
	await hush()
	ok("The choice is kept", on("boss.tyrant.spared") and on("boss.tyrant.choice_made"))
	await secs(5.0)
	await go("Over the new bridge to the furnace", [[0, 480], [0, 490], [0, 492.6]], 0.9)
	await act("citadel:edge", 1.6)
	await secs(1.0)
	await hush()
	ok("Ember Edge", on("ability.ember_edge"))
	await go("And back out by the other bridge", [[0, 480], [0, 474], [0, 462], [0, 446], [0, 438]], 1.2)
	t.key(KEY_Q, true)
	await frames(4)
	g.combat.arts.umbra = 100.0
	t.key(KEY_R, true)
	await frames(4)
	t.key(KEY_R, false)
	t.key(KEY_Q, false)
	await secs(0.8)
	ok("The sword burns", g.combat.powers.lit())

func t_names() -> void:
	for f in ["hearth.burned", "forge.3"]: GameState.set_flag(f)
	g.far.refresh_from_state()
	await put(-45, ground(-45, 63), 63)
	await act("name:farm")
	await put(95, 20, 176)
	calm_foes()
	await act("name:cairn")
	await put(-101, 27, 226)
	calm_foes()
	await act("name:harrow")
	ok("Three names", GameState.item_count("quest.s_name") == 3, str(GameState.item_count("quest.s_name")))
	await put(-127, 43, 332)
	await act("fallen:names")
	await secs(4.0)
	await hush()
	ok("They are on the wall", on("fallen.names"))

func t_save() -> void:
	var keep := ["hearth.burned", "hearth.saved.runa", "forge.1", "forge.2", "forge.3", "varynth.forged", "citadel.bridge", "boss.tyrant.defeated", "boss.tyrant.spared", "boss.tyrant.choice_made", "ability.ember_edge"]
	for f in keep: GameState.set_flag(f)
	GameState.checkpoint = {"pos": [0.0, 37.0, 446.0 + Z], "yaw": PI, "label": "test"}
	ok("Saved", g.save_now(""))
	GameState.reset_progress()
	ok("Loaded", GameState.load_game())
	ok("It is all still so", keep.all(func(f): return on(f)))
	g._apply_loaded_state()
	await secs(1.5)
	ok("Kael stands in the hall", pos().y > 35.0 and pos().z > 430.0, str(pos()))
	g.open_far_at(Vector3(0, 5, 0))
	g._place_player(Vector3(0, 5, 0), 0.0)
	await secs(1.0)
	ok("The far region is gone when he is home", g.far == null, str(g.far))
	g.open_far_at(Vector3(0, 27, 938))
	g._place_player(Vector3(0, 27, 938), 0.0)
	await secs(1.0)
	ok("And there again when he goes back", g.far != null and g.far.location("Citadel").ways[0].visible)

func t_see_people() -> void:
	await put(-24, 20.5, 176)
	GameState.set_flag("npc.bexa.mended")
	var f = g.far.location("Emberfall").night
	await act("hearth:sleep")
	await until("Dusk", func(): return f.state == "dusk" and not g.motion_lock, 12.0)
	f.ignite()
	calm_foes()
	var ids: Array = f.fires.keys()
	for id in ids:
		if not f.fires[id]["done"]:
			f._out(id)
	await put(-10, 20.4, 200)
	f._carry("vh_child_b", ids[0])
	await secs(3.0)
	var o: Vector3 = g.player.global_position + Vector3.UP * 0.25
	for e in [[2.6, 0.5], [-1.6, 2.2], [0.3, -2.8]]:      # his front, his side
		var bs: Basis = g.player.global_basis
		await snap(o + bs.x * float(e[0]) + bs.z * float(e[1]) + Vector3.UP * 0.4, o)
	t.key(KEY_W, true)
	await secs(0.7)
	o = g.player.global_position + Vector3.UP * 0.2
	await snap(o + g.player.global_basis.x * 2.4 - g.player.global_basis.z * 2.6 + Vector3.UP * 0.5, o)
	t.key(KEY_W, false)
	await secs(9.0)
	var c: Vector3 = Vector3.ZERO
	for q in f.runners:
		if is_instance_valid(q["node"]) and (q["to"] as Array).is_empty() and (q["node"] as Node3D).global_position.distance_to(V(f.SAFE.x, 21, f.SAFE.y)) < 14.0:
			c = q["node"].global_position
	if c != Vector3.ZERO:
		await snap(c + Vector3(3.5, 2.2, -4.5), c + Vector3.UP)
		await snap(c + Vector3(-4.0, 1.9, 3.5), c + Vector3.UP)

func t_see_fire() -> void:
	await put(-24, 20.5, 176)
	GameState.set_flag("npc.bexa.mended")
	await shot(0.0)
	var f = g.far.location("Emberfall").night
	await act("hearth:sleep")
	await until("Dusk", func(): return f.state == "dusk" and not g.motion_lock, 12.0)
	await secs(2.0)
	await shot(-60.0)
	await put(-22, 20.5, 196)
	await shot(0.0)
	f.ignite()
	await secs(6.0)
	await shot(0.0)
	calm_foes()
	f.clock = 60.0
	await secs(3.0)
	await put(-20, 20.3, 190)
	await shot(40.0)
	await put(4, 20.3, 180)
	await shot(100.0)
	await put(-44, 20.3, 178)
	await shot(110.0)
	await put(0, 26, 240)
	await shot(10.0)
	f.clock = 300.0
	await secs(9.0)
	await put(-30, 20.3, 186)
	await shot(60.0)
	for q in ["hearth.saved.tam", "hearth.burned"]: GameState.set_flag(q)
	f.state = "over"
	f._clear()
	g.far.location("Emberfall").refresh()
	await put(-10, 20.3, 200)
	await shot(30.0)

## Ember Edge by the keys: the blade lights, the slag gives, the chest opens.
func t_ember() -> void:
	GameState.set_flag("ability.ember_edge")
	GameState.set_flag("varynth.forged")
	await put(79, ground(79, 240.6) + 0.2, 240.6)
	await secs(0.8)
	if g.combat.get("umbra") != null: g.combat.umbra = 100.0
	if str(t.arg("stills")) != "": await shot(205, -10)
	t.key(KEY_Q, true)
	await frames(6)
	t.key(KEY_R, true)
	await frames(4)
	t.key(KEY_R, false)
	t.key(KEY_Q, false)
	await secs(1.6)
	ok("The blade burns", g.combat.powers.lit())
	g.camera_yaw = PI
	g._place_player(g.player.global_position, PI)
	await secs(0.2)
	g.combat.on_light()
	await secs(0.4)
	if str(t.arg("stills")) != "": await shot(205, -10)
	await secs(1.6)
	ok("The slag has gone", on("kept.slag_step"))
	await act("cache:a_slag_step")
	ok("And the chest opens", on("cache.a_slag_step.opened"))

func t_squads() -> void:
	await groups()
