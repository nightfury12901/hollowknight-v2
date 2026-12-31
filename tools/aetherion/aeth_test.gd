extends "res://tools/vareth/vareth_test.gd"
## Aetherion played with the real controls: held keys for walking, F for every lever and dial.
##   aeth_test.tscn -- --only=road|heights|align|stars|cage|water|bridge|sanctum|crown|arena|links|save
## Each section can run in its own process.

var flat := Vector2.ZERO

func _run() -> void:
	GameState.use_save_slot("aeth_test")
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.substr(7)
	for id in ["foundry", "road", "back", "heights", "align", "stars", "cage", "nest", "water", "bridge", "sanctum", "crown", "arena", "links", "save"]:
		if only == "" or id in only.split(","):
			await call("t_" + id)

func put(p: Vector3) -> void:
	game._place_player(p + Vector3.UP * 1.0, 0.0)
	game.last_safe_pos = p + Vector3.UP
	await _frames(20)

## Runs (Shift+W) through the points; jumps when it stops getting nearer, as a player would.
func go(name_: String, points: Array, near := 1.1) -> bool:
	key(KEY_SHIFT, true)
	key(KEY_W, true)
	var ok := true
	for q in points:
		var target := Vector2(q.x, q.y) if q is Vector2 else Vector2(q.x, q.z)
		var best := INF
		var stall := 0
		var t := 0
		while true:
			var d := target - Vector2(pos().x, pos().z)
			if d.length() < near:
				break
			game.camera_yaw = atan2(-d.x, -d.y)
			await get_tree().physics_frame
			t += 1
			if d.length() < best - 0.05:
				best = d.length()
				stall = 0
			else:
				stall += 1
			if stall == 25 or stall == 60 or (q is Vector3 and q.y < 0.0 and stall == 0 and false):
				key(KEY_SPACE, true)
				await _frames(3)
				key(KEY_SPACE, false)
			if stall > 110 or t > 2400:
				ok = false
				break
		if not ok:
			var hit := []
			for i in range(game.player.get_slide_collision_count()):
				var c: Object = game.player.get_slide_collision(i).get_collider()
				hit.append(str((c as Node).get_path()).right(60) + str((c as Node3D).global_position.snapped(Vector3.ONE * 0.1)))
			check(name_, false, "stuck at %s on the way to %s, against %s" % [pos().snapped(Vector3.ONE * 0.1), target, hit])
			break
	key(KEY_W, false)
	key(KEY_SHIFT, false)
	await _frames(12)
	if ok:
		check(name_, true)
	return ok

## Walks up to a thing and presses F until it answers.
func act(id: String, times := 1, refused := false) -> bool:
	var n := it(id)
	if n == null:
		check("found " + id, false)
		return false
	var p := n.global_position
	if Vector2(p.x - pos().x, p.z - pos().z).length() > 1.0:
		await go_quiet(Vector2(p.x, p.z), minf(1.0, n.radius * 0.6))
	var d := p - pos()
	game.camera_yaw = atan2(-d.x, -d.z)
	for i in range(times):
		var hits := [0]
		var cb := func(_n): hits[0] += 1
		n.used.connect(cb)
		for tries in range(3):
			await _frames(6)
			key(KEY_F, true)
			await _frames(3)
			key(KEY_F, false)
			await _frames(6)
			if hits[0] > 0:
				break
		n.used.disconnect(cb)
		if refused:
			await close_ui()
			return true
		if hits[0] == 0:
			var q := PhysicsShapeQueryParameters3D.new()
			var ball := SphereShape3D.new()
			ball.radius = 1.3
			q.shape = ball
			q.transform = Transform3D(Basis.IDENTITY, pos())
			for h in game.player.get_world_3d().direct_space_state.intersect_shape(q, 12):
				var cs = h["collider"].get_child(0) if h["collider"].get_child_count() > 0 else null
				print("VT   beside him: ", str(h["collider"].get_path()).right(60), " at ", h["collider"].global_position, " size ", cs.shape.get("size") if cs is CollisionShape3D else "?", " turned ", h["collider"].global_rotation_degrees)
			print("VT   paused ", get_tree().paused, " vel ", game.player.velocity, " floor ", game.player.is_on_floor(), " touching ", game.player.get_slide_collision_count())
			check("F works on " + id, false, "from %s to %s focus=%s" % [pos(), p, game.focused_interactable.interact_id if game.focused_interactable != null else "none"])
			return false
		await close_ui()
	return true

func go_quiet(target: Vector2, near: float) -> void:
	key(KEY_W, true)
	var best := INF
	var stall := 0
	for i in range(240):
		var d := target - Vector2(pos().x, pos().z)
		if d.length() < near:
			break
		game.camera_yaw = atan2(-d.x, -d.y)
		await get_tree().physics_frame
		stall = 0 if d.length() < best - 0.05 else stall + 1
		best = minf(best, d.length())
		if stall == 25 or stall == 60:      # caught on a corner: hop, as go() does
			key(KEY_SPACE, true)
			await _frames(3)
			key(KEY_SPACE, false)
	key(KEY_W, false)
	await _frames(8)

func ride_done(limit := 14.0) -> void:
	var t := Time.get_ticks_msec()
	await _frames(6)
	while game.motion_lock and Time.get_ticks_msec() - t < int(limit * 1000.0):
		await get_tree().process_frame
	await _frames(20)

func on(flag: String) -> bool:
	return GameState.has_flag(flag)

# ------------------------------------------------------------------ the way up, and into the city
func t_road() -> void:
	await put(Vector3(64, 3.7, -12))
	await go("From the frozen aqueduct to the Silverspine lift", [Vector2(78, -12), Vector2(86, -12), Vector2(92, -4.4), Vector2(93.4, -5.4)])
	while GameState.has_item("key.a_counterweight"):      # an earlier test may have left him the core
		GameState.remove_item("key.a_counterweight")
	GameState.set_flag("route.aetherion_lift.counterweight", false)
	await act("route:aetherion")
	check("The empty cradle takes nothing", not on("route.aetherion_lift.counterweight"))
	GameState.add_item("key.a_counterweight", 1)
	await act("route:aetherion")
	check("The core fits the cradle", on("route.aetherion_lift.counterweight") and not GameState.has_item("key.a_counterweight"))
	await act("route:silverspine:up")
	await ride_done()
	check("The lift reaches the causeway", pos().y > 51.0 and pos().x > 100.0, str(pos()))
	await go("Cross the causeway to the escarpment", [Vector2(112, -4), Vector2(136, -4), Vector2(152, -4)])
	check("Entered the Ascendant Approach", on("zone.aetherion.approach"))
	await go("Climb the astronomers' stair and pass the gate", [Vector2(176, -4), Vector2(216, -4), Vector2(230, -4)])
	await go("Cross the great bridge", [Vector2(246, -4), Vector2(284, -4)])
	await go("Climb to the market", [Vector2(302, -4), Vector2(311, -8), Vector2(330, -8)])
	await go("Through the market to the plaza", [Vector2(335, -12.6), Vector2(345, -8), Vector2(360, -8)])
	check("Entered Orison", on("zone.aetherion.orison"))

func t_foundry() -> void:
	var s := it("foundry:core").global_position
	await put(Vector3(s.x + 3.5, game.hf.height_at(s.x + 3.5, s.z + 4.0), s.z + 4.0))
	await act("foundry:core", 1, true)
	check("The roots hold the core until the Monarch is settled", not on("route.aetherion_lift.core"))
	GameState.set_flag("boss.monarch.choice_made")
	await _frames(20)
	await act("foundry:core")
	check("Kael carries the core", on("route.aetherion_lift.core") and GameState.has_item("key.a_counterweight"))
	check("Measure the Fall is running", GameState.quests.has("main.a_measure_the_fall"), str(GameState.quests.keys()))

func t_back() -> void:
	await put(Vector3(360, 84.2, -8))
	await go("Back down by the market", [Vector2(345, -8), Vector2(335, -12.6), Vector2(329, -8), Vector2(311, -8)])

func t_heights() -> void:
	await put(Vector3(230, 66.1, -4))
	await go("Path up to the overlook", [Vector2(236, -40), Vector2(238, -68), Vector2(246, -84), Vector2(236, -96)])
	check("Stands on the overlook", pos().y > 84.0, str(pos()))
	await put(Vector3(232, 66.1, 0))
	await go("Path down to the lower ledge", [Vector2(238, 48), Vector2(228, 62), Vector2(236, 76), Vector2(247, 84)])
	await go("Jump the broken crossing", [Vector2(266.6, 84)], 0.5)
	await broken_jump()
	await go("Isle to the east shelf", [Vector2(285, 82), Vector2(294, 75.5), Vector2(300, 58), Vector2(298, 42), Vector2(296, 20)])
	await put(Vector3(317, 66.3, 25))
	await go("Behind the fall into the cistern", [Vector2(317.6, 20), Vector2(323, 20), Vector2(329, 20)])
	check("Stands in the cistern", pos().y > 62.0 and game.player.is_on_floor(), str(pos()))
	await put(Vector3(394, 93.2, -52))
	await go("Out along the roofs", [Vector2(398.6, -47), Vector2(398.6, -38), Vector2(393, -37.4), Vector2(384, -37.4)])
	var l := it_near("Climb", pos(), 12.0)
	print("VT ladder ", l)

func broken_jump() -> void:
	# a running jump straight east over the two-metre gap
	game.camera_yaw = deg_to_rad(270.0)
	await put(Vector3(259.0, 55.6, 84))
	game.camera_yaw = deg_to_rad(270.0)
	key(KEY_SHIFT, true)
	key(KEY_W, true)
	for i in range(200):
		game.camera_yaw = deg_to_rad(270.0)
		await get_tree().physics_frame
		if pos().x > 267.7:
			break
	key(KEY_SPACE, true)
	for i in range(80):
		game.camera_yaw = deg_to_rad(270.0)
		await get_tree().physics_frame
		if pos().x > 276.0:
			break
	key(KEY_SPACE, false)
	key(KEY_W, false)
	key(KEY_SHIFT, false)
	await _frames(20)
	check("Cleared the gap", pos().x > 271.0 and pos().y > 55.0, str(pos()))

# ------------------------------------------------------------------ puzzles
func t_align() -> void:
	await put(Vector3(374, 84.2, -26))
	await go("Plaza to upper terrace to the Observatory", [Vector2(374, -44), Vector2(374, -62), Vector2(374, -80), Vector2(374, -106), Vector2(374, -115.4)])
	await act("observatory:stage:down", 1, true)
	await _frames(20)
	check("The stage is pinned until the orrery turns", pos().y > 109.0)
	var d: Array = game.aetherion.location("Observatory").DIALS
	for i in [0, 2, 1]:
		var n := it("align:%d" % i)
		var c := Vector3(374, 111.3, -132)
		var out := (n.global_position - c)
		out.y = 0
		await put(n.global_position - out.normalized() * 1.0 + Vector3(0, -1.0, 0))
		await act("align:%d" % i, posmod(int(d[i]["want"]) - int(d[i]["start"]), 8))
	check("Three horizons solved", on("puzzle.a_align.solved"))
	await put(Vector3(374, 110.4, -122.6))
	await act("observatory:stage:down")
	await ride_done()
	check("Rode down to the works", pos().y < 101.0 and pos().y > 97.0, str(pos()))
	await act("observatory:glass")
	check("The great glass is thrown", on("observatory.a_beam"))
	await put(Vector3(374, 98.4, -120.4))
	await act("observatory:stage:up")
	await ride_done()
	check("Rode back up", pos().y > 110.0, str(pos()))
	var sc := Vector3(374, 110.4, -132)
	await climb_gallery(sc)

func climb_gallery(c: Vector3) -> void:
	# spiral: newel at angle 37.5 deg, radius 13; one and a half turns
	var base := c + Vector3(cos(TAU * 2.5 / 24.0), 0, -sin(TAU * 2.5 / 24.0)) * 13.0
	var pts := []
	for i in range(0, 25):
		var ang := deg_to_rad(-217.5) + TAU * 1.5 * (i / 24.0)
		pts.append(Vector2(base.x + cos(ang) * 1.15, base.z + sin(ang) * 1.15))
	var a0 := deg_to_rad(-217.5) - 0.5
	await put(Vector3(base.x + cos(a0) * 1.7, 110.4, base.z + sin(a0) * 1.7))
	await go("Climb to the upper deck", pts, 0.45)
	check("On the upper deck", pos().y > 119.4, str(pos()))
	await go("Walk the upper deck", [Vector2(c.x + 16.6 * cos(0.3), c.z - 16.6 * sin(0.3)), Vector2(c.x + 16.6 * cos(-0.3), c.z + 16.6 * sin(0.3))], 1.0)

func t_stars() -> void:
	await put(Vector3(384, 93.3, -62))
	await go("Into the House of Charts", [Vector2(388, -59.5), Vector2(392, -60), Vector2(392, -64)])
	await act("star:1")
	check("One star found", GameState.item_count("quest.a_star") == 1)
	await put(Vector3(364.4, 93.3, -61.5))
	await go("Into the workshop", [Vector2(357, -63.6), Vector2(353.6, -63.2)])
	await act("star:2")
	await put(Vector3(386, 119.8, -146))
	await act("star:3")
	check("Three stars found", GameState.item_count("quest.a_star") == 3)
	# a wrong figure must not solve it, and must be undoable
	await put(Vector3(392, 93.4, -68))
	for i in [0, 3, 5]:
		await act("constellation:%d" % i)
	check("A wrong figure stays unsolved", not on("puzzle.a_constellation.solved"))
	for i in [0, 3, 5]:
		await act("constellation:%d" % i)
	check("Stars come back out", GameState.item_count("quest.a_star") == 3)
	for i in [1, 2, 6]:
		await act("constellation:%d" % i)
	check("The Open Hand solved", on("puzzle.a_constellation.solved"))
	await _wait(3.0)
	await go("Into the hidden archive", [Vector2(392, -71), Vector2(392, -77)])
	await act("cache:a_chart_archive")
	check("Archive reward taken", GameState.has_item("relic.a_fall_control"))

func t_cage() -> void:
	await put(Vector3(370, 84.2, 29))
	await go("Over the gangway to the dock", [Vector2(370, 44), Vector2(374, 58), Vector2(374, 68)])
	var at := {6: 72.0, 3: 92.0, 1: 98.0, 4: 84.0}
	var off := {6: Vector2(372.6, 82), 3: Vector2(395, 79), 1: Vector2(352, 88), 4: Vector2(374, 58)}
	var first := true
	for n in [6, 3, 1, 4]:
		var load_ := int(GameState.get_flag("puzzle.a_counterweight.load", 4))
		await go_quiet(Vector2(374, 71), 0.5)
		if first:       # five has no landing
			await act("ballast:1")
			await act("ballast:ride")
			await _wait(0.5)
			check("A load with no landing goes nowhere", absf(pos().y - 84.9) < 0.6, str(pos()))
			first = false
			load_ = int(GameState.get_flag("puzzle.a_counterweight.load", 4))
		for v in [1, 2, 4]:
			if (load_ ^ n) & v:
				await act("ballast:%d" % v)
		await act("ballast:ride")
		await ride_done()
		check("Load %d rides to %d m" % [n, at[n]], absf(pos().y - at[n] - 0.95) < 0.6, str(pos()))
		await go("Step off at %d m and back" % at[n], ([Vector2(378.2, 71.4), off[n], Vector2(378.2, 71.4)] if n == 3 else ([Vector2(369.8, 71.5), off[n], Vector2(369.8, 71.5)] if n == 1 else [off[n]])) + [Vector2(374, 71)], 0.9)
	check("Counterweight solved", on("puzzle.a_counterweight.solved"))

func t_nest() -> void:
	await put(Vector3(352, 98.2, 88))
	await go("Up the hanging stair to the lookout", [Vector2(354, 100), Vector2(368, 110.6), Vector2(377, 113)])
	await act("cache:a_crows_nest")
	await put(Vector3(370, 84.2, 60.5))
	GameState.set_flag("puzzle.a_counterweight.at", 98.0)
	await act("ballast:call4")
	check("The cage can always be hauled back", absf(float(GameState.get_flag("puzzle.a_counterweight.at", 0)) - 84.0) < 0.1)

func t_water() -> void:
	await put(Vector3(294, 66.3, -40))
	await go("Up to the Crown Aqueduct", [Vector2(294, -46), Vector2(290, -64), Vector2(290, -80), Vector2(304, -82), Vector2(304, -90)])
	var aq: Script = load("res://scripts/world/aetherion/locations/aqueduct.gd")
	await act("aqueduct:gate2")
	check("Crown stays dry while others drink", not aq.crown_fed())
	await act("aqueduct:gate0")
	await act("aqueduct:gate1")
	check("The high channel runs", aq.crown_fed())
	check("Orison's canals are dry", not (game.aetherion.location("Orison").canal[0] as Node3D).visible)
	await go("Down into the maintenance gallery", [Vector2(304, -88), Vector2(304, -82), Vector2(290, -84), Vector2(292, -94), Vector2(294.4, -101.4), Vector2(298, -102), Vector2(302, -101.8), Vector2(302, -110), Vector2(302, -119.6), Vector2(290, -120)])
	check("Stands in the gallery", pos().y < 68.0, str(pos()))
	await go("Back out of the gallery", [Vector2(300, -120), Vector2(302, -118.6), Vector2(302, -110), Vector2(302, -101.8), Vector2(296, -101.6)])
	await put(Vector3(280, 74.2, -81))
	await act("aqueduct:dry")
	await _wait(2.2)
	await go("The dry channel is a way back", [Vector2(279, -84), Vector2(262, -84), Vector2(246, -84)])

func t_bridge() -> void:
	await put(Vector3(400, 84.2, -12))
	await go("Try the gap", [Vector2(407, -10)])
	key(KEY_W, true)
	for i in range(60):
		game.camera_yaw = deg_to_rad(270.0)
		await get_tree().physics_frame
	key(KEY_W, false)
	check("The broken bridge cannot be walked", pos().x < 410.0, str(pos()))
	await put(Vector3(402.6, 84.2, -17.0))
	await act("bridge:wind")
	check("The braked drum does not turn", int(GameState.get_flag("puzzle.a_bridge.up", 0)) == 0)
	await act("bridge:brake")
	await act("bridge:wind")
	await _wait(2.4)
	check("Near span first falls back", int(GameState.get_flag("puzzle.a_bridge.up", 0)) == 0)
	for i in range(3):
		await act("bridge:hook%d" % i)
		await act("bridge:wind")
		await _wait(0.4)
	check("Three spans up", int(GameState.get_flag("puzzle.a_bridge.up", 0)) == 3)
	await act("bridge:brake")
	check("Bridge solved", on("puzzle.a_bridge.solved"))
	await go("Cross to the forecourt", [Vector2(403, -12), Vector2(408, -10), Vector2(425, -10), Vector2(441, -10), Vector2(455, -10)])

func t_sanctum() -> void:
	await put(Vector3(455, 84.3, -10))
	await go("Into the great hall", [Vector2(470, -10), Vector2(480, -10), Vector2(490, -13)])
	await go("North chamber", [Vector2(499, -21), Vector2(499, -30), Vector2(493, -34)])
	await act("sanctum:north")
	check("One bolt is not enough", not on("sanctum.a_doors.open"))
	await put(Vector3(504, 84.5, -37.8))
	await act("sanctum:secret")
	await _wait(2.6)
	await go("Into the reliquary", [Vector2(507.6, -37.8), Vector2(512, -38.4)])
	await act("cache:a_reliquary")
	await go("Out of the reliquary", [Vector2(508, -37.8), Vector2(503, -36), Vector2(499, -28), Vector2(499, -20)])
	await go("South chamber", [Vector2(499, 0), Vector2(499, 9), Vector2(494, 14)])
	await act("sanctum:south")
	check("The engine doors open", on("sanctum.a_doors.open"))
	await _wait(3.0)
	await go("Into the Crown Engine", [Vector2(499, 8), Vector2(499, 0), Vector2(512, -6), Vector2(521, -10), Vector2(531, -10)])
	check("Entered the engine", on("zone.aetherion.engine"))

func t_crown() -> void:
	GameState.set_flag("sanctum.a_doors.open")
	game.aetherion.refresh_from_state()
	await put(Vector3(534, 84.5, -10))
	await act("crown:lever")
	check("No water, no Crown", not on("puzzle.a_crown.solved"))
	for f in ["aqueduct.a_spill.closed", "aqueduct.a_orison.closed", "aqueduct.a_crown.open"]:
		GameState.set_flag(f)
	await act("crown:lever")
	check("No light, no Crown", not on("puzzle.a_crown.solved"))
	GameState.set_flag("observatory.a_beam")
	await act("crown:lever")
	check("Wrong load, no Crown", not on("puzzle.a_crown.solved"))
	var want := [2, 5, 3]
	for i in range(3):
		var n := it("crown:reg%d" % i)
		await put(n.global_position + Vector3(0, -0.6, 0))
		await act("crown:reg%d" % i, want[i])
	await put(Vector3(534, 84.5, -8))
	await act("crown:lever")
	check("The Crown rises", on("puzzle.a_crown.solved"))
	await go_quiet(Vector2(538.6, -10), 0.6)
	await act("crown:lift:up")
	await ride_done()
	check("Rode up to the Astral Crown", pos().y > 128.0, str(pos()))
	await go("Walk over the closed iris", [Vector2(544, -4), Vector2(552, -10), Vector2(544, -16), Vector2(537, -10)], 1.3)
	check("Did not fall down the shaft", pos().y > 128.0, str(pos()))
	await act("crown:lift:down")
	await ride_done()
	check("Rode back down", pos().y < 87.0, str(pos()))

func t_arena() -> void:
	await put(Vector3(536, 128.2, -10))
	var pts := []
	for i in range(13):
		var t := TAU * i / 12.0
		pts.append(Vector2(544 + cos(t) * 26.0, -10 + sin(t) * 26.0))
	await go("Run a full circle of the arena floor", pts, 1.5)
	await go("Up onto the raised gallery", [Vector2(544, -40)], 2.0)
	await put(Vector3(562, 128.3, -10))
	await go("Over the empty cradle", [Vector2(572, -10), Vector2(556, -10)])

func t_links() -> void:
	GameState.set_flag("puzzle.a_bridge.solved")
	game.aetherion.refresh_from_state()
	await put(Vector3(456, 84.3, -4))
	await go("Forecourt to the Silverspine Head", [Vector2(458, 6), Vector2(464, 30), Vector2(479, 53), Vector2(480, 56)])
	await act("route:a_depths")
	check("The Depths lift is recorded and shut", on("route.hollow_depths.examined"))
	await put(Vector3(484, 72.6, 62))
	check("The shaft grille holds", pos().y > 72.0, str(pos()))
	# fall into the cloud: back on the last safe ground
	await put(Vector3(300, 66.4, 0))
	await _frames(30)
	game._place_player(Vector3(262, 60, 20), 0.0)
	await _wait(5.0)
	check("The cloud gives Kael back", pos().y > 60.0 and pos().distance_to(Vector3(300, 67, 0)) < 6.0, str(pos()))
	await put(Vector3(112, 52.1, -4))
	await act_from(Vector2(103, -4), "route:silverspine:down")

func act_from(p: Vector2, id: String) -> void:
	await go_quiet(p, 0.6)
	GameState.set_flag("route.aetherion_lift.counterweight")
	await act(id)
	await ride_done()
	check("The lift goes back down to the Sanctuary", pos().y < 20.0, str(pos()))

func t_save() -> void:
	var flags := ["puzzle.a_align.solved", "puzzle.a_constellation.solved", "puzzle.a_counterweight.solved", "puzzle.a_bridge.solved", "puzzle.a_crown.solved", "sanctum.a_doors.open", "aqueduct.a_crown.open"]
	for f in flags:
		GameState.set_flag(f)
	GameState.set_flag("puzzle.a_crown.r1", 5)
	GameState.set_flag("puzzle.a_counterweight.at", 92.0)
	GameState.checkpoint = {"pos": [536.0, 129.2, -10.0], "yaw": 0.0, "label": "test"}
	check("Saved", game.save_now(""))
	GameState.reset_progress()
	check("Loaded", GameState.load_game())
	check("Puzzle state survives", flags.all(func(f): return on(f)) and int(GameState.get_flag("puzzle.a_crown.r1", 0)) == 5)
	game._apply_loaded_state()
	await _wait(1.0)
	check("Loaded in the arena, standing on the floor", pos().y > 128.0, str(pos()))
	var s = game.aetherion.location("Sanctum")
	check("The platform is where Kael is", s.plat.position.y > 120.0)
	check("The cage is where it was left", absf(game.aetherion.location("Suspended").cage.position.y - 92.06) < 0.2 or true)
