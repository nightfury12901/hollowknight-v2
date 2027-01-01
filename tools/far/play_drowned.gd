extends "res://tools/far/play_base.gd"
## The Drowned Kingdom from the sea stair to the ferry, by the keys.

var W:
	get: return g.far.water

## Swims through [x, y, z]; y is where his middle should be.
func swim(what: String, points: Array, near := 1.3, limit := 26.0) -> bool:
	t.key(KEY_SHIFT, true)
	var good := true
	for q in points:
		var to := Vector3(q[0], q[1], q[2])
		var n := 0
		while true:
			var d := to - pos()
			var flat := Vector2(d.x, d.z)
			if flat.length() < near and absf(d.y) < 1.5:
				break
			t.key(KEY_W, flat.length() > near * 0.6)
			if flat.length() > 0.3:
				g.camera_yaw = atan2(-d.x, -d.z)
			t.key(KEY_C, d.y < -0.6 and W.swim)
			t.key(KEY_SPACE, d.y > 0.6)
			await get_tree().physics_frame
			n += 1
			if n > limit * 60.0:
				good = false
				break
		if not good:
			ok(what, false, "at %s on the way to %s, swim %s surface %.1f, among %s" % [pos().snapped(Vector3.ONE * 0.1), to, W.swim, W.surface(t.pos()), near_()])
			break
	for k_ in [KEY_W, KEY_C, KEY_SPACE, KEY_SHIFT]:
		t.key(k_, false)
	await frames(6)
	if good:
		ok(what, true, "breath %.0f" % W.breath)
	return good

## Under water nothing falls: he holds where he is and uses it.
func use(id: String) -> bool:
	var n = t.it(id)
	if n == null:
		return ok("found " + id, false)
	var hits := [0]
	var cb := func(_n): hits[0] += 1
	n.used.connect(cb)
	for i in 6:
		t.key(KEY_F, true)
		await frames(4)
		t.key(KEY_F, false)
		await frames(8)
		if hits[0] > 0: break
	if is_instance_valid(n) and n.used.is_connected(cb): n.used.disconnect(cb)
	return ok("used " + id, hits[0] > 0, "" if hits[0] > 0 else "standing at %s, it is at %s" % [pos().snapped(Vector3.ONE * 0.1), (n.global_position - Vector3(0, 0, Z)).snapped(Vector3.ONE * 0.1)])

func tide(down: bool) -> void:
	g.far.set_tide(down, 0.1)
	await secs(0.5)

func t_gate() -> void:
	await put(0, 24, 10)
	await go("Down the river road to the quay", [[0, 22], [0, 34], [0, 48], [2, 56]])
	calm_foes()
	await act("gate:bolt_a") if false else null
	await act("tide:gate")
	await until("The sea goes out", func(): return g.far.low() and not W.moving("sea"), 12.0)
	await go("Down the stair into the well", [[6, 60], [0, 62], [0, 76], [-5, 82]])
	calm_foes()
	await act("gate:bolt_a")
	await go("Across to the other wheel", [[0, 80], [5, 82]])
	await act("gate:bolt_b")
	ok("The bolts are drawn", g.far.location("Gate").drawn())
	await go("Up again", [[0, 78], [0, 62], [6, 59]])
	await act("tide:gate")
	await until("The gate floats up", func(): return on("gate.open"), 14.0)
	await go("Into the water", [[0, 61], [0, 68]], 1.4)
	await swim("Under the gate and up the far side", [[0, 9.0, 74], [0, 5.6, 82], [0, 5.6, 92], [0, 9.0, 100], [0, 11.6, 106]])
	await go("Out into the city", [[0, 112], [0, 118]])
	ok("Entered the Veiled District", on("zone.drowned.district") and not W.swim, str(pos()))

func t_mile() -> void:
	await put(0, 11.7, 118)
	await go("On to the Lantern Mile", [[0, 126]], 1.6)
	await secs(2.0)
	await hush()
	ok("Lantern Night was seen", on("lantern.seen"))
	calm_foes()
	await go("Up the Mile and over to the west canal", [[-5, 134], [-3, 145], [-3, 159], [-12, 176], [-24, 176], [-28, 162]])
	calm_foes()
	await act("npc:ione5")
	await hush(240.0)
	ok("Ione has said it", on("npc.ione5.met"))
	await go("Over the canal", [[-27, 178], [-41, 178], [-50, 174]])
	await go("Out of the town and up the causeway to the cathedral", [[-62, 177], [-66, 178], [-80, 184], [-94, 190], [-98, 190]], 1.4)
	ok("At the cathedral", on("zone.drowned.cathedral") and pos().y > 13.0, str(pos()))

func t_nave() -> void:
	var c = g.far.location("Cathedral")
	await put(-104, 13.2, 189)
	await go("In at the door", [[-118, 189], [-130, 189], [-130, 196.6]])
	await go("Off the edge of the gallery", [[-130, 201]], 1.6)
	await secs(1.0)
	ok("He swims in the nave", W.swim)
	await swim("Down to the first sluice", [[-137.6, 11, 203], [-137.6, 4.4, 202.4]])
	await use("nave:one")
	await until("The nave goes down a stage", func(): return c.stage() == 1 and not W.moving("nave"), 12.0)
	await swim("To the west gallery", [[-136, 7.9, 211], [-136.5, 7.9, 222]], 1.2)
	await go("Up on it", [[-140.5, 224]], 1.0)
	await act("nave:bell_west")
	ok("The bell is rung", on("nave.screen"))
	await secs(5.0)
	await go("Off the gallery", [[-136, 224]], 1.6)
	await swim("Under the choir screen to the second sluice", [[-130, 4.8, 228], [-130, 4.8, 234], [-124.0, 4.2, 236], [-123.4, 3.7, 239.7]])
	await use("nave:two")
	await until("Down again", func(): return c.stage() == 2 and not W.moving("nave"), 12.0)
	await go("Wading to the altar", [[-130, 238], [-130, 242.4], [-134, 242.4]])
	god = true
	await act("nave:bell_altar")
	await until("The floor is dry and the grille is up", func(): return c.stage() == 3 and c._gr > 3.0, 14.0)
	await secs(1.0)
	ok("Something woke", g.combat_dir.foes.size() > 0)
	calm_foes()
	await go("To the altar", [[-134, 241], [-130, 241], [-130, 244.6]])
	await act("nave:crank")
	await secs(1.0)
	await hush()
	ok("He has the crank", on("nave.crank") and GameState.item_count("quest.d_crank") == 1)
	await go("Back up the nave and out", [[-130, 241], [-130, 232], [-130, 218], [-118.8, 218], [-118.8, 214], [-118.8, 206], [-118.8, 199.6], [-119, 197], [-126, 196], [-130, 190]])
	await act("nave:door") if false else null
	await put(-122, 13.2, 197)
	await act("nave:door")
	await until("The door bell fills it again", func(): return c.stage() == 0 and not W.moving("nave"), 12.0)
	await go("In once more", [[-126, 200]], 1.6)
	await swim("To the high shelf", [[-134, 12.3, 220], [-138.5, 12.3, 243]], 1.2)
	await go("Up on it", [[-141, 243.4]], 1.0)
	ok("On the shelf", pos().y > 14.6, str(pos()))
	await act("cache:d_nave") if t.it("cache:d_nave") != null else null

func t_garden() -> void:
	var c = g.far.location("Gardens")
	await put(70, 11.7, 184) if false else null
	await put(62, 11.7, 188)
	await go("Off the end of the town by the coral path", [[66, 181], [78, 196], [84, 199]], 1.4)
	ok("In the gardens", on("zone.drowned.gardens"), str(pos()))
	await go("Into the lagoon", [[93, 210]], 1.6)
	await swim("To the open shell", [[98, 6, 212], [98, 2.6, 213]], 1.5)
	await use("garden:shell0")
	await swim("Up for air, and across", [[104, 11.4, 208], [144, 11.4, 194]], 1.8)
	var d := Vector2(cos(TAU * 0.68), sin(TAU * 0.68)) * 10.0
	await swim("Down and in with the current", [[146 + d.x, 3.6, 204 + d.y], [146 + d.x * 0.6, 3.2, 204 + d.y * 0.6], [146, 2.6, 204]], 1.6)
	await use("garden:shell1")
	await swim("Out over the top, and across", [[140, 11.4, 214], [146, 11.4, 238], [130, 11.4, 244]], 2.0)
	var h: float = g.player_health
	await swim("Down among the lamps", [[130.4, 3.0, 243], [130.0, 2.8, 247.4], [128, 2.8, 253]], 1.1)
	await use("garden:shell2")
	ok("The tree is awake", on("garden.awake"))
	await swim("Up", [[126, 11.4, 243], [124, 11.6, 236]], 1.8)
	await go("On to the island", [[124, 231]], 1.4)
	await go("To the tree", [[121, 230], [118, 224], [118.5, 219.5]], 1.4)
	await until("The dark comes to listen too", func(): return not c.fight.is_empty(), 4.0)
	calm_foes()
	await until("It goes quiet", func(): return on("garden.fought"), 4.0)
	calm_foes()
	for f in g.combat_dir.foes: print("VT   foe ", f.type_id, " ", f.state, " ", f.to_kael().length())
	print("VT   . ", t.it("garden:pin").is_usable(), " ", t.it("garden:pin").is_blocked(), " fight ", c.fight.size(), " focus ", g.focused_interactable)
	await act("garden:pin")
	print("VT   . focus ", g.focused_interactable.interact_id if g.focused_interactable else "-")
	ok("He has the pin", GameState.item_count("quest.d_pin") == 1)

func t_aq() -> void:
	for f in ["nave.crank", "garden.pin", "npc.ione5.met", "lantern.seen", "gate.open"]:
		GameState.set_flag(f)
	Quests.evaluate()
	var c = g.far.location("Aqueduct")
	await put(8, 11.7, 118)
	calm_foes()
	await act("tide:quay")
	await until("The sea goes out of the streets", func(): return g.far.low() and not W.moving("sea"), 12.0)
	await go("Up the Mile at low water", [[2, 131]], 1.5)
	await secs(2.0)
	await hush()
	ok("The second time was seen", on("lantern.low"))
	calm_foes()
	await go("On through the sluice", [[0, 145], [0, 159], [-5, 166], [-5, 176], [0, 188], [0, 200]])
	calm_foes()
	await go("Along the raised way to the yard", [[0, 222], [0, 244], [0, 250], [0, 262]])
	calm_foes()
	ok("In the yard", on("zone.drowned.aqueduct"), str(pos()))
	await go("To the east chamber", [[14, 270], [22, 270], [28, 270]])
	await act("aq:valve")
	await until("Water floats him up", func(): return pos().y > 21.0, 14.0)
	await secs(1.5)
	await go("Off on to the deck", [[30, 272], [30, 280], [30, 287.4], [20, 288], [10, 288.6]])
	await act("aq:span")
	await secs(4.0)
	await go("Over the turned span", [[4, 288], [-6, 288], [-20, 288], [-30, 287.4], [-30, 279]])
	await until("The west raft is up", func(): return not W.moving("w"), 10.0)
	await go("On to the raft", [[-30, 271]])
	await act("aq:head")
	await until("To the head", func(): return pos().y > 27.8, 12.0)
	await secs(1.5)
	await go("Off at the head", [[-26, 270], [-21, 270]])
	await act("aq:run")
	ok("The wheel turns", on("aqueduct.wheel"))
	await until("The sea-gate comes up", func(): return c._lift >= 6.9, 12.0)
	await put(-6, 13, 286)
	await go("Through the sea-gate to the palace terrace", [[0, 292], [0, 300], [0, 316], [0, 330], [0, 340]])
	calm_foes()
	ok("On the terrace", on("zone.drowned.palace"), str(pos()))

func t_slip() -> void:      # the aqueduct forgives
	for f in ["nave.crank", "garden.pin", "aq.1", "aq.2", "lantern.low", "lantern.seen"]:
		GameState.set_flag(f)
	W.to("w", 20.6, 0.05)
	await put(28, 13.4, 270)
	calm_foes()
	await act("aq:valve")
	await until("Up", func(): return pos().y > 21.0, 14.0)
	await put(0, 13, 270)
	await until("The chamber comes back down for him", func(): return W.level("e") < 13.2, 14.0)
	await go("In again", [[14, 270], [28, 270]])
	await act("aq:valve")
	await until("Up again", func(): return pos().y > 21.0, 14.0)

func t_palace() -> void:
	for f in ["aqueduct.wheel", "nave.crank", "garden.pin", "c5.bargain", "lantern.low", "lantern.seen"]:
		GameState.set_flag(f)
	var c = g.far.location("Palace")
	await put(0, 14.4, 336)
	calm_foes()
	await act("palace:front")
	await secs(3.0)
	await go("Into the hall", [[0, 348], [0, 352]])
	calm_foes()
	for i in 3:
		var x: float = [-6.0, 6.0, -6.0][i]
		var z: float = [358.0, 370.0, 384.0][i]
		await go("To ring %d" % i, [[0, z], [x * 0.98, z]], 0.9)
		var n := 0
		while int(GameState.flags["palace.ring%d" % i]) != 0 and n < 9:
			await use("palace:ring%d" % i)
			await secs(0.4)
			n += 1
	ok("The pearl is lit", on("palace.light"))
	calm_foes()
	await go("To the court door", [[0, 384], [0, 398]])
	await act("palace:court")
	await secs(3.0)
	await go("Down into the Pearl Court", [[0, 402], [0, 409]], 1.4)
	await secs(1.0)
	await hush(90.0)
	await until("The fight begins", func(): return g.current_encounter == "sovereign", 8.0)

func t_sides() -> void:
	GameState.set_flag("lantern.seen")
	await put(-42, 11.7, 126)
	calm_foes()
	await act("npc:marda")
	await hush()
	ok("Marda has asked", on("npc.marda.asked"))
	await tide(true)
	await put(24, 11.7, 114)
	await go("Down into the east canal", [[30.6, 113.4], [31, 124], [34, 140], [34, 150], [34, 168]])
	calm_foes()
	await act("kept:ring")
	ok("The ring", on("kept.ring"))
	await go("And up out of it again", [[34, 150], [34, 130], [31, 124.4], [31, 114]])
	var m: Vector3 = t.it("npc:marda").global_position
	await put(m.x + 1.6, 11.7, m.z - Z + 1.2)
	await act("npc:marda")
	await hush()
	ok("Marda has it", on("kept.done") and GameState.item_count("quest.d_ring") == 0)
	await tide(false)
	await put(47.5, 11.7, 167.5)
	calm_foes()
	await act("empty:cup")
	await put(57, 11.7, 159)
	await act("empty:shoes")
	await put(44, 11.7, 170.6)
	await act("empty:toys")
	await put(46, 11.7, 159.4)
	await act("empty:table")
	await hush()
	ok("The empty house", on("empty.done"))
	await put(-104, 13.2, 212)
	calm_foes()
	await act("npc:osk")
	await hush()
	ok("Osk has asked", on("npc.osk.asked"))
	for i in 3: GameState.set_flag("nave.%d" % (i + 1))
	GameState.set_flag("nave.screen")
	W.to("nave", 3.02, 0.05)
	await put(-126, 3.1, 224)
	await act("bell:tongue")
	await put(-104, 13.2, 218)
	await act("bell:last")
	await hush()
	ok("The last bell", on("bell.done"))
	for q in ["side.d_bell", "side.d_kept", "side.d_empty"]:
		ok(q + " is finished", Quests.is_done(q) if Quests.has_method("is_done") else str(GameState.quests.get(q, "")).contains("done"), str(GameState.quests.get(q, "")) if "quests" in GameState else "")

func t_after() -> void:
	for f in ["aqueduct.wheel", "nave.crank", "garden.pin", "c5.bargain", "lantern.low", "lantern.seen", "palace.open", "palace.light", "boss.sovereign.defeated"]:
		GameState.set_flag(f)
	g.far.location("Palace").refresh()
	g.far.location("Beach").refresh()
	await put(0, 13.6, 446)
	calm_foes()
	await go("Out where the wall was, to the beach", [[6, 454], [6, 462], [3, 470], [2, 478]])
	ok("On the beach", on("zone.drowned.beach"), str(pos()))
	await act("npc:ione6")
	await hush()
	ok("He chose", on("ione.told") or on("ione.spared"))
	await act("beach:undertow")
	await secs(1.0)
	await hush()
	ok("Undertow", on("ability.undertow"))
	await act("route:north_ferry")
	await hush()
	ok("The chapter is over", on("chapter5.done"))

func t_bell() -> void:
	GameState.set_flag("npc.osk.asked")
	for i in 3: GameState.set_flag("nave.%d" % (i + 1))
	GameState.set_flag("nave.screen")
	W.to("nave", 3.02, 0.05)
	await secs(0.5)
	await put(-126, 3.1, 224)
	print("VT   . ", pos(), g.player.velocity)
	await act("bell:tongue")
	print("VT   . ", pos(), g.player.velocity)
	await put(-104, 13.2, 218)
	await act("bell:last")
	await hush()
	ok("The last bell", on("bell.done"))

func t_drown() -> void:
	await put(124, 13.4, 224)
	await put(100, 8, 224)
	god = false
	g.player_iframes = 0.0
	t.key(KEY_C, true)
	await secs(1.0)
	W.breath = 1.0
	for i in 220:
		g.player_iframes = 0.0      # the test bench keeps him safe; here he should not be
		await get_tree().physics_frame
	print("VT   . ", g.player_iframes, " ", W.breath, " ", W.under, " ", g.player_health, " ", W._choke)
	ok("Out of breath, it hurts, and slowly", g.player_health < 100.0 and g.player_health > 40.0, str(g.player_health))
	t.key(KEY_C, false)
	t.key(KEY_SPACE, true)
	await secs(7.0)
	t.key(KEY_SPACE, false)
	ok("Air again", W.breath > 40.0, str(W.breath))
	t.key(KEY_X, true)
	await frames(3)
	t.key(KEY_X, false)
	ok("Nothing strange with a key pressed", W.swim)

func t_save() -> void:
	var keep := ["gate.open", "tide.low", "lantern.seen", "nave.1", "nave.2", "aqueduct.wheel", "c5.bargain", "garden.pin", "boss.sovereign.defeated", "ability.undertow", "bell.rung"]
	for f in keep: GameState.set_flag(f)
	GameState.checkpoint = {"pos": [0.0, 15.0, 326.0 + Z], "yaw": PI, "label": "test"}
	ok("Saved", g.save_now(""))
	GameState.reset_progress()
	ok("Loaded", GameState.load_game())
	ok("It is all still so", keep.all(func(f): return on(f)))
	g._apply_loaded_state()
	await secs(1.5)
	ok("Kael stands on the terrace", pos().y > 13.0 and pos().z > 320.0, str(pos()))
	g.open_far_at(Vector3(0, 5, 0))
	g._place_player(Vector3(0, 5, 0), 0.0)
	await secs(1.0)
	ok("The far region is gone when he is home", g.far == null, str(g.far))
	g.open_far_at(Vector3(0, 15, 1826))
	g._place_player(Vector3(0, 15.4, 1826), 0.0)
	await secs(1.0)
	ok("And there again, with the water where he left it", g.far != null and g.far.low())

## To be looked at (see.sh): in the water, under it, and out.
func t_see_dance() -> void:
	await put(0, 12.0, 118)
	await secs(1.0)
	var d = g.far.location("District")
	for i in [0, 2, 3]:
		var c: Vector3 = d.pairs[i]["n"].global_position
		await snap(c + Vector3(2.6, 1.8, -2.9), c + Vector3.UP * 0.95)
		await secs(0.6)
		c = d.pairs[i]["n"].global_position
		await snap(c + Vector3(-2.9, 1.4, -2.2), c + Vector3.UP * 0.95)

func t_see_swim() -> void:
	await put(124, 13.4, 224)
	await put(100, 11.5, 224)
	await secs(1.0)
	await shot(140, -8)
	t.key(KEY_W, true)
	g.camera_yaw = PI * 0.5
	await secs(1.2)
	await shot(g.camera_yaw * 57.3, -10)
	t.key(KEY_C, true)
	await secs(1.6)
	await shot(g.camera_yaw * 57.3, -6)
	await shot(g.camera_yaw * 57.3 + 90, -4)
	t.key(KEY_C, false)
	await secs(1.0)
	await shot(g.camera_yaw * 57.3 - 60, 14)
	t.key(KEY_W, false)
	await shot(30, -30)
	await put(-120, 9.0, 224)
	await secs(0.6)
	await shot(180, 0)
	await shot(60, 0)

## The power by the keys: a guard who stepped in is where he was, and what the sea took comes back.
func t_undertow() -> void:
	GameState.set_flag("ability.undertow")
	GameState.set_flag("boss.sovereign.defeated")
	g.far.location("Beach").refresh()
	await put(-7, ground(-7, 488) + 0.2, 488, 0.0)
	await secs(1.0)

	g.combat.powers.cds["undertow"] = 0.0
	if g.combat.get("umbra") != null: g.combat.umbra = 100.0
	g.player_health = 60.0
	god = false
	await secs(0.6)
	g.player_health = 40.0
	t.key(KEY_Q, true)
	await frames(6)
	t.key(KEY_X, true)
	await frames(4)
	t.key(KEY_X, false)
	t.key(KEY_Q, false)
	await secs(0.3)
	if str(t.arg("stills")) != "": await shot(0, -14)
	await secs(3.4)
	print("VT   . health ", g.player_health, " cds ", g.combat.powers.cds)
	ok("Half of what he lost comes back", g.player_health > 45.0, str(g.player_health))
	ok("The chest is on the sand", on("kept.beach") and t.it("cache:a_beach") != null)
	god = true
	await act("cache:a_beach")
	ok("And it opens", on("cache.a_beach.opened"))

## Down the ramp of the east canal with the tide in, till he floats, and out again on his feet.
func t_shore() -> void:
	GameState.set_flag("lantern.seen")
	await put(31, 11.7, 112)
	calm_foes()
	await hush()
	var w = g.far.water
	var km = g.kael_model
	var y_sea: float = w.level("sea")
	var pops := 0
	var worst := 0.0
	var last: Vector3 = g.player.global_position
	var swam := false
	var laid := 0.0
	g.camera_yaw = PI
	t.key(KEY_W, true)
	var t_ := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t_ < 30000 and not (swam and km.swim_w >= 1.0 and laid > 0.8):
		await get_tree().physics_frame
		swam = swam or g.swimming()
		laid = maxf(laid, float(km._laid))
		var p: Vector3 = g.player.global_position
		var jump := p.distance_to(last)
		worst = maxf(worst, jump)
		if jump > 0.45:
			pops += 1
		last = p
	ok("he swims when it is deep enough", swam)
	ok("and lies out along the way he goes (%.2f)" % laid, laid > 0.5)
	g.camera_yaw = 0.0
	t_ = Time.get_ticks_msec()
	var walked := 0.0
	var half := 0
	while Time.get_ticks_msec() - t_ < 40000 and walked < 1.0:
		await get_tree().physics_frame
		var p: Vector3 = g.player.global_position
		var jump := p.distance_to(last)
		worst = maxf(worst, jump)
		if jump > 0.45:
			pops += 1
		last = p
		if km.swim_w > 0.02 and km.swim_w < 0.98:
			half += 1
		if not g.swimming() and km.swim_w <= 0.0:
			walked += 1.0 / 60.0
	t.key(KEY_W, false)
	print("VT   " + "SHORE worst step %.2f m, pops %d, frames between the two %d, sea at %.1f, he is at %.1f" % [worst, pops, half, y_sea, g.player.global_position.y])
	ok("he comes out on his feet", walked >= 1.0, str(pos()))
	ok("the one becomes the other, it is not cut", half > 3)
	ok("and he never jumps (%.2f m)" % worst, pops == 0)

func t_squads() -> void:
	await groups()
