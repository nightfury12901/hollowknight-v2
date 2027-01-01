extends "res://tools/far/play_base.gd"
## The Hollow Depths from the foot of the seal to each of the three ends, by the keys. Coordinates are the region's own.

func echo(what: String, f: Callable) -> bool:
	g.combat.powers.cds["echo"] = 0.0
	t.key(KEY_Q, true)
	await frames(4)
	t.key(KEY_Z, true)
	await frames(4)
	t.key(KEY_Z, false)
	t.key(KEY_Q, false)
	return await until(what, f, 4.0)
func look(p: Vector3) -> void:
	var d: Vector3 = p - g.player.global_position
	g.camera_yaw = atan2(-d.x, -d.z)
func flags(a: Array) -> void:
	for f in a: GameState.set_flag(f)
func lend() -> void:      # as Chapter 6 leaves him
	flags(["ability.echo", "powers.taken", "echo.hers", "depths.begun", "boss.memory_warden.defeated"])

func t_down() -> void:
	lend()
	await put(0, 46, 6)
	calm_foes()
	await go("Off the foot of the stair", [[0, 14], [0, 22], [8, 28], [16, 34]], 1.6)
	calm_foes()
	await go("Into the Nursery", [[22, 39.4], [27, 41.6], [31, 43.6]], 1.4)
	await put(34 + 4.3, 40.3, 44 + 4.9)
	await act("depths:cups")
	await hush()
	ok("The cup is still wet", on("depths.cups"))
	await go("Out of it and down", [[36.6, 52], [36.6, 57], [41, 64], [44, 76]], 1.6)
	calm_foes()
	await go("Along to the ledge", [[40, 88], [32, 94], [24, 96]], 1.8)
	await go("Up onto the ledge", [[19.3, 95.6], [19.3, 99.4], [19.0, 102]], 1.2)

func t_mine() -> void:
	lend()
	await put(44, ground(44, 76) + 0.2, 76)
	calm_foes()
	await go("Down to the miners", [[40, 84], [44, 96], [47, 100.4], [55, 106], [64, 112], [72, 115], [79, 117.6]], 1.4)
	calm_foes()
	await put(84.6, ground(84.6, 134) + 0.2, 134)
	calm_foes()
	for i in 4:
		if on("mine.open"): break
		await act("mine:tally")
		await secs(0.4)
	ok("Thirty-one", on("mine.open"))
	await secs(3.0)
	calm_foes()
	await go("Out by the gate, down to the quay", [[79.6, 140.6], [73, 150], [66, 160], [60, 164], [54, 168]], 1.4)

func t_quay() -> void:
	lend()
	await put(50, ground(50, 166) + 0.2, 166)
	calm_foes()
	await go("Up from the quay into the city", [[43, 179], [44, 188.6], [46, 198], [48, 210], [51, 220]], 1.4)
	calm_foes()
	await go("Through the square to the long bridge", [[48, 232], [46, 242], [40, 248.4], [24, 256], [8, 266], [0, 266]], 1.4)
	calm_foes()
	await go("And over to the west court", [[-6, 269.6], [-10, 269.2], [-24, 263.8], [-44, 256], [-60, 249.8], [-68, 242]], 1.4)

func t_west() -> void:
	lend()
	var c = g.far.location("City")
	await put(-68, ground(-68, 244) + 0.2, 244)
	calm_foes()
	await go("To the dead king's hall", [[-74, 236], [-86, 232], [-86, 222]], 1.6)
	calm_foes()
	await put(-109, ground(-109, 236.4) + 0.2, 236.4)
	look(c.span.global_position)
	await echo("The floor remembers itself", func(): return c.span.there)
	await go("To the hidden chamber", [[-113, 236], [-119, 233.4], [-123, 232.4]], 1.0)

func t_up() -> void:
	lend()
	await put(-90, ground(-90, 256) + 0.2, 256)
	calm_foes()
	await go("From the court up to the Archive", [[-96, 258.4], [-100, 269], [-104, 280], [-93, 291], [-82, 302], [-72, 306]], 1.4)

func t_archive() -> void:
	lend()
	var a = g.far.location("Archive")
	await put(-59, 28.9, 314)
	calm_foes()
	for i in 7:
		var n := 0
		var p: Vector3 = t.it("archive:%d" % i).global_position
		var m: Vector3 = V(-59, 28.9, 314)
		var q: Vector3 = p.move_toward(m, 1.2)
		await put(q.x, 28.9, q.z - Z)
		while int(a._turns[i]) != 0 and n < 5:
			await act("archive:%d" % i)
			await secs(0.2)
			n += 1
	ok("They all look at the empty place", on("archive.open"))
	await secs(3.4)
	await put(-50, 28.6, 318)
	await go("Down to the Root", [[-44, 321.4], [-39, 322.8], [-33, 324], [-26, 327], [-16, 330]], 1.6)

func t_root() -> void:
	lend()
	var r = g.far.location("Root")
	await put(-14, 20.2, 340)
	calm_foes()
	await go("Across the round", [[0, 336], [12, 336], [16.4, 336]], 1.4)
	await act("root:wheel0")
	ok("The first wheel", on("root.wheel_0"))
	await put(-8.0, 20.2, 341.6)
	calm_foes()
	look(r.steps.global_position)
	await echo("The stair comes back", func(): return r.steps.there)
	await go("Up it", [[-10.5, 344.3], [-15, 345.6], [-20, 347.2], [-22.6, 348]], 0.9)
	await act("root:wheel1")
	ok("The second wheel", on("root.wheel_1"))
	await put(12.4, 20.2, 348.4)
	calm_foes()
	await act("root:weight")
	await secs(4.4)
	await go("Into the cage", [[17.4, 347.6], [20.2, 348.4]], 0.5, false)
	await act("root:lift:up")
	await until("The cage goes up", func(): return pos().y > 32.4 and not g.motion_lock, 20.0)
	await act("root:wheel2")
	ok("The third wheel, and a bridge", on("root.wheel_2") and on("root.open"))
	await put(22, 20.2, 330)
	await go("Over the bridge", [[28, 330], [33, 330], [38, 330], [42, 330]], 1.4)

## what stands in the way of a man walking west onto the bridge, at three widths
func t_snag() -> void:
	flags(["root.wheel_0", "root.wheel_1", "root.wheel_2", "root.open", "frost.lied"])
	g.far.refresh_from_state()
	calm_foes()
	var sp: PhysicsDirectSpaceState3D = g.player.get_world_3d().direct_space_state
	for zz in [328.6, 330.0, 331.5]:
		var line := ""
		for i in 14:
			var x := 43.0 - i * 0.5
			var q := PhysicsRayQueryParameters3D.create(Vector3(x, 28.0, zz + Z), Vector3(x, 14.0, zz + Z), 1)
			var h := sp.intersect_ray(q)
			line += " %.1f:%.2f(%s)" % [x, h.position.y, h.collider.get_parent().name] if not h.is_empty() else " %.1f:-" % x
		print("SNAG z %.1f" % zz, line)
		await put(43, 24.4, zz)
		await secs(0.6)
		await go("West from z %.1f" % zz, [[38, zz], [33, zz], [28, zz]], 1.4)

func t_walk() -> void:
	lend()
	flags(["root.wheel_0", "root.wheel_1", "root.wheel_2", "root.open", "frost.lied"])
	g.far.refresh_from_state()
	await put(38, 24.2, 330)
	calm_foes()
	var w = g.far.location("Walk")
	if not ok("He is waiting", w.osric != null): return
	Engine.time_scale = 3.0
	var n := 0.0
	var said := {}
	while n < 700.0 and not on("walk.answered"):
		if g.dialogue_ui.active: await hush()
		if is_instance_valid(w.osric) and w.osric.who != null:
			var h: Vector3 = w.osric.who.global_position - Vector3(0, 0, Z)
			said[w.osric.i] = true
			var d := Vector2(h.x - pos().x, h.z - pos().z)
			g.camera_yaw = atan2(-d.x, -d.y)
			t.key(KEY_W, d.length() > 2.6)
		await get_tree().physics_frame
		n += 1.0 / 60.0
		if fmod(n, 15.0) < 0.017: print("walk %.0f at %s, he is at %s, spot %s, talking %s" % [n, pos(), w.osric.who.global_position - Vector3(0, 0, Z) if is_instance_valid(w.osric) and w.osric.who != null else null, w.osric.i if is_instance_valid(w.osric) else -1, g.dialogue_ui.active])
	t.key(KEY_W, false)
	Engine.time_scale = 1.0
	ok("He has walked him to the last door", on("walk.answered"), "at %s after %.0f s, spots %s" % [pos(), n, said.keys()])
	await until("And the way up is open", func(): return on("depths.walked"), 8.0)
	await secs(1.0)
	await put(0, 20.2, 355)
	await go("Up to the last hall", [[0, 360], [0, 372], [0, 384], [0, 398]], 1.6)

## the door after the walk opens by itself, without a reload
func t_door() -> void:
	flags(["root.wheel_0", "root.wheel_1", "root.wheel_2", "root.open", "frost.lied"])
	g.far.refresh_from_state()
	await put(0, 20.2, 350)
	await secs(1.0)
	GameState.set_flag("walk.answered")
	await until("The walk is over", func(): return on("depths.walked"), 20.0)
	await secs(1.0)
	await go("Up to the last hall", [[0, 355], [0, 360], [0, 372], [0, 384], [0, 398]], 1.6)

func t_hall() -> void:
	lend()
	flags(["root.open", "depths.walked"])
	g.far.refresh_from_state()
	await put(0, 32.2, 394)
	calm_foes()
	await act("depths:lights")
	await hush(90.0)
	ok("They come to him, and there is a knife among them", on("powers.back") and on("ability.sever"))
	await go("Through the last door", [[0, 418], [0, 430], [0, 438]], 1.6)
	await until("The King comes down", func(): return talking() or g.current_encounter == "hollow_king", 5.0)
	await hush(90.0)
	ok("And the fight begins", g.current_encounter == "hollow_king", g.current_encounter)

func t_side() -> void:      # the door barred from the other side
	lend()
	flags(["root.open"])
	g.far.refresh_from_state()
	await put(82, 24.2, 306)
	calm_foes()
	await go("Down to the lit door", [[84, 303], [92, 290], [85, 281.6], [79, 274], [79, 269.6]], 1.4)
	await act("city:unbar")
	ok("Unbarred", on("depths.shortcut"))
	await go("Through into the city", [[79, 262], [78, 254], [72, 246]], 1.6)

func t_rim() -> void:      # thrown off the island in the bout, he comes back to it and stays on it
	lend()
	flags(["depths.walked", "powers.back", "ability.sever", "boss.sentinel.defeated"])
	g.far.refresh_from_state()
	await put(-136, 152.2, 156)
	g.start_encounter("first_kael")
	await secs(1.5)
	var mid: Vector3 = g.encounters["first_kael"]["center"]
	for d in [Vector3(1, 0, 0), Vector3(0.7, 0, 0.7), Vector3(0, 0, -1)]:
		g.player_health = 100.0
		g.last_safe_pos = mid + d * 13.7 + Vector3.UP      # the worst case: the lip was the last thing he stood on
		g.player.global_position = mid + d * 20.0 + Vector3.UP
		await secs(9.0)
		ok("Back on the island", pos().y > 150.0 and ((g.player.global_position - mid) * Vector3(1, 0, 1)).length() < 12.5 and g.player.is_on_floor(), str(pos()))
	ok("The bout goes on", g.current_encounter == "first_kael")
	g._end_encounter(false)

func t_island() -> void:
	lend()
	flags(["depths.walked", "powers.back", "ability.sever", "boss.sentinel.defeated"])
	g.far.refresh_from_state()
	await put(-112, ground(-112, 176) + 0.2, 176)
	calm_foes()
	await put(-136, 40.3, 152)
	await hush(20.0)
	for i in 7:
		await act("island:%d" % i)
		await secs(3.2)
	ok("He is up", pos().y > 150.0, str(pos()))
	await act("npc:first_kael", 1.6)
	await hush(60.0)
	await until("He would like a bout", func(): return on("island.bout") or g.current_encounter == "first_kael", 6.0)
	await until("It begins", func(): return g.current_encounter == "first_kael", 6.0)
	await secs(3.0)
	g.enemy_health = 60.0
	await until("There he is", func():
		if g.current_encounter == "first_kael": g.enemy_health = 60.0
		return on("island.won"), 8.0)
	await secs(1.4)
	await hush(90.0)
	ok("The boots", on("island.boots"))
	await go("Away to the edge", [[-131, 145], [-129.8, 144]], 1.4)
	await until("There is no one there", func(): return on("island.gone"), 5.0)
	await act("island:down")
	await secs(2.5)
	ok("Down again", pos().y < 60.0, str(pos()))

func _end(pick: Callable, id: String, helped: Array) -> void:
	lend()
	flags(["root.open", "depths.walked", "powers.back", "ability.sever", "boss.hollow_king.defeated"] + helped)
	g.far.refresh_from_state()
	await put(0, 32.3, 470)
	calm_foes()
	await until("The empty seat", func(): return talking() or on("cine.empty_seat.seen"), 6.0)
	await hush(90.0)
	await go("Up to the chair", [[0, 476], [0, 482.4]], 0.8, false)
	await pick.call()
	await until("He has chosen", func(): return g.story.chapters.any(func(c): return c.get("ending") is String and c.ending != ""), 4.0)
	var n := 0.0
	var ch = g.story.chapters.filter(func(c): return c.get("ending") is String)[0]
	while n < 200.0 and not (ch.ending == "" and g.fade_rect.color.a < 0.05 and on("ending." + id) and not g.motion_lock and not talking() and g.get_node_or_null("Credits") == null):
		if talking() or g.get_node_or_null("Credits") != null:
			t.key(KEY_ENTER, true)
			await frames(3)
			t.key(KEY_ENTER, false)
		await secs(0.4)
		n += 0.4
	ok("It ends, and he stands before the chair again", on("ending." + id) and not g.motion_lock and pos().z > 440.0, "at %s, lock %s, ending flag %s" % [pos(), g.motion_lock, on("ending." + id)])
	ok("It is still his to play", g.player.visible and g.hud.visible and g.fade_rect.color.a < 0.99, "player %s, hud %s, fade %.2f" % [g.player.visible, g.hud.visible, g.fade_rect.color.a])
	ok("Saved", GameState.has_save())
	await go("He can walk away", [[0, 466], [0, 456]], 1.4, false)
	await go("And come back to choose again", [[0, 466], [0, 476], [0, 482.4]], 0.8, false)
	ok("The chair asks again", t.it("end:sit") != null)

func t_sit() -> void:
	await _end(func(): await act("end:sit"), "new_guardian", ["island.boots"])
func t_strike() -> void:
	await _end(func():
		g.camera_yaw = PI
		await secs(0.3)
		g.combat.on_light(), "broken_crown", [])
func cut() -> void:
	g.combat.powers.cds["sever"] = 0.0
	t.key(KEY_Q, true)
	await frames(20)
	ok("The lines show while Q is held", g.get_tree().get_nodes_in_group("sever_things").any(func(n): return n.get("k") != null and n.k > 0.1))
	t.key(KEY_V, true)
	await frames(4)
	t.key(KEY_V, false)
	t.key(KEY_Q, false)
func t_sever() -> void:
	await _end(cut, "hollow_crown", ["npc.ketter.done", "npc.nera.shrine_done", "npc.cass.done", "npc.orin.done"])
func t_few() -> void:
	await _end(cut, "broken_crown", [])

func t_crowd() -> void:      # home: the people at the stair, and the way down
	lend()
	GameState.flags.erase("depths.begun")
	flags(["npc.ketter.done", "npc.cass.done"])
	g.open_far_at(Vector3(0, -23, 14))
	g._place_player(Vector3(0, -23.0, 14), 0.0)
	await secs(2.5)
	ok("They are all there", g.story.chapters[6].crowd.size() >= 5, str(g.story.chapters[6].crowd.size()))
	Engine.time_scale = 1.0
	var n = t.it("route:depths_down")
	if not ok("There is a way down", n != null): return
	g._place_player(Vector3(0, -23.0, 3.6), 0.0)
	await secs(0.6)
	t.key(KEY_F, true)
	await frames(4)
	t.key(KEY_F, false)
	await until("They say what there is to say", func(): return talking() or on("depths.begun"), 4.0)
	await hush(90.0)
	await until("Down", func(): return g.far != null and g.far.ID == "depths", 8.0)
	await secs(1.5)
	ok("At the foot of the stair", pos().z > 0.0 and pos().z < 20.0 and pos().y > 40.0, str(pos()))

func t_squads() -> void:
	lend()
	await groups()
