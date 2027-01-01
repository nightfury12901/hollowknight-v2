extends "res://tools/combat/combat_test.gd"
## The combat system piece by piece, driven only through key and mouse events. Every section runs in
## its own process and its own save slot:
##   godot --headless --path . res://tools/combat/combat_suite.tscn -- --only=<section>
## moves     every attack: how it is thrown, that it hits inside its window and never before, no hit out
##           of reach or through a wall, buffering, chain reset, cancels
## defence   parry early/on time/late, mashing, block and posture, guard break, dodge windows, red blows,
##           stepping through, hits from behind, knockdown and getting up
## reactions flinch, answer, stagger, both finishers, launch, heavy kill, foe parry chain, hold-back
## arts      cost, cooldown, unlock, corruption gain and tiers, grasp, burst, wave, Hollow Release
## camera    lock-on, switching, occlusion, distance limit, death of the target, reduced shake, walls
## gate      the Gate-Breaker, start to finish, by a bot with a player's reactions
## gatelab   its attacks one by one: event times, charge into a wall, grab, rocks, phase, leaving
## monarch   the Rootbound Monarch's blows against parry, guard and dodge, and its stance
## ledge     foes thrown about the captain's terrace
## aether    the Aetherion squads in place
## roster    every foe type: spawns, attacks, can be fought and killed
## warden    the Astral Warden over the Crown, start to finish (`--air` starts it near the second phase)
## skills    points, requirements, saving, loading, old saves

var meter = preload("res://tools/combat/frame_meter.gd").new()
var part := -1           # --part=0|1 runs half of a long section

var _dark: CanvasLayer

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots_dir = a.substr(8)
			DirAccess.make_dir_recursive_absolute(shots_dir)
		elif a.begins_with("--only="):
			only = a.substr(7)
		elif a.begins_with("--part="):
			part = int(a.substr(7))
	seed(11)
	if OS.get_cmdline_user_args().has("--show"):      # a film opens in the arena, out of black
		var dark := CanvasLayer.new()
		dark.layer = 120
		var sheet := ColorRect.new()
		sheet.color = Color.BLACK
		sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
		dark.add_child(sheet)
		add_child(dark)
		_dark = dark
	GameState.use_save_slot("combat_suite_" + only + (str(part) if part >= 0 else ""))
	GameState.reset_progress()
	GameState.set_flag("boss.sentinel.defeated")
	GameState.set_flag("cine.opening.seen")
	if only != "skills":
		for s in load("res://scripts/combat/skills.gd").data()["skills"]:
			GameState.set_flag("tech." + String(s["id"]))
		GameState.set_flag("skills.tree")
	game = (load(GAME_SCENE) as PackedScene).instantiate()
	add_child(game)
	await _wait(1.2)
	get_tree().physics_frame.connect(func(): if is_instance_valid(game) and game.combat != null: meter.sample(game))
	t0 = _ms()
	var bones: Node = null
	if OS.get_cmdline_user_args().has("--bones"):
		bones = preload("res://tools/combat/bone_watch.gd").new()
		bones.g = game
		add_child(bones)
	await call("t_" + only)
	release_all()
	if bones != null:
		bones.report()
	if game != null and game.combat != null:
		say("CLASH %s" % str(game.combat.clash.stats))
		if game.has_meta("shards"):
			say("SHARDS %s" % str(game.get_meta("shards")))
	if meter.n > 0:
		say(meter.report())
	say("SUITE %s SUMMARY pass=%d fail=%d" % [only, pass_n, fail_n])
	for n in notes:
		say("  failed: " + str(n))
	GameState.use_save_slot("main")
	get_tree().quit()

# --- helpers -------------------------------------------------------------------------------------
func place(xz: Vector2, yaw: float = 0.0) -> void:
	game._place_player(Vector3(xz.x, game.hf.height_at(xz.x, xz.y) + 0.95, xz.y), yaw)
	game.camera_yaw = yaw
	game.push_vel = Vector3.ZERO

func fresh() -> void:
	release_all()
	key(KEY_Q, false)
	key(KEY_SPACE, false)
	game.combat_dir.clear_all()
	var c = game.combat
	while c.travel.on:
		await get_tree().physics_frame
	c.lock_target = null
	if c.atk != "":
		c._end_attack()
	c.act_name = ""
	c.stun_t = 0.0
	c.guard_break_t = 0.0
	c.posture = 0.0
	c.chain = 0
	c.chain_t = 0.0
	c.counter_t = 0.0
	c.buffered = ""
	c.since_dodge = 9.0
	c.since_press = 9.0
	c._press_paid = true
	c.last_heavy_t = 9.0
	c.sev_t = 0.0
	c.severance = 0.0
	c.arts.umbra = 100.0
	for k in c.cds:
		c.cds[k] = 0.0
	game.player_health = 100.0
	game.player_iframes = 0.0
	place(Vector2(1, 1))
	await _wait(0.12)

## A foe that stands where it is put. Still a real foe: hurt boxes, poise, reactions.
func dummy(type_id: String, dist: float, hp_mul: float = 30.0, side: float = 0.0):
	var p := kpos()
	var f = game.combat_dir.spawn_single(type_id, Vector2(p.x + side, p.z - dist), 180.0, {"hp_mul": hp_mul, "leash": 60.0})
	await _frames(3)
	f.state = "stagger"
	f.set_meta("stagger_len", 99.0)
	f.set_meta("exec_ok", false)
	return f

func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame

## Watches one move: {id, on, off, hits: [times], dmg}
func watch(limit: float = 1.6) -> Dictionary:
	var c = game.combat
	var t := now()
	var ids := []
	var hits := []
	while now() - t < limit:
		await get_tree().physics_frame
		if c.atk != "" and (ids.is_empty() or ids[-1] != c.atk):
			ids.append(c.atk)
		for e in c.event_log:
			if e[1] == "hit" and not hits.has(e):
				hits.append(e)
		if c.atk == "" and not ids.is_empty() and not c.charging:
			break
	return {"ids": ids, "hits": hits}

func rmb(hold: float = 0.05) -> void:
	mouse(MOUSE_BUTTON_RIGHT, true)
	await _wait(hold)
	mouse(MOUSE_BUTTON_RIGHT, false)

## Puts a foe into one of its own attacks and returns it when the blow is `lead` seconds away.
func tell(f, id: String, lead: float) -> bool:
	f.wake()
	for a in f.T["attacks"]:
		if String(a["id"]) == id:
			f.state = "engage"
			f._begin_attack(a.duplicate(true))
			f.face = f.to_kael().normalized()
			var first: float = float(a["hits"][0][0]) if a.has("hits") else float(a["tell"])
			var t := now()
			while float(f.st) < first - lead and now() - t < 4.0:
				await get_tree().physics_frame
			return true
	return false

# --- sections ------------------------------------------------------------------------------------
func t_moves() -> void:
	var c = game.combat
	var D = c.Data
	# How each move is thrown -> which move it must be.
	var plan := {
		"l1": func(): await click(),
		"h1": func(): await rmb(),
		"hc": func(): await rmb(0.8),
		"thrust": func():
			key(KEY_W, true)
			await _frames(2)
			await click()
			key(KEY_W, false),
		"back": func():
			key(KEY_S, true)
			await _frames(2)
			await click()
			key(KEY_S, false),
		"dodge": func():
			key(KEY_W, true)
			await tap(KEY_C)
			await _wait(0.2)
			await click()
			key(KEY_W, false),
		"air": func():
			await tap(KEY_SPACE)
			await _wait(0.18)
			await click(),
	}
	var gap := {"thrust": 4.2, "dodge": 4.5, "air": 2.0}
	for id in plan:
		await fresh()
		var f = await dummy("hollowed_knight", float(gap.get(id, 2.0)))
		var hp0: float = f.hp
		await plan[id].call()
		var w: Dictionary = await watch()
		var def: Dictionary = D.ATTACKS[id]
		var ok: bool = w["ids"].has(id)
		var hit_ok := false
		var at := -1.0
		for h in w["hits"]:
			if h[0] == id:
				at = h[2]
				hit_ok = float(h[2]) >= float(def["act"][0]) - 0.001 and float(h[2]) <= float(def["act"][1]) + 0.05
		check(ok and hit_ok and f.hp < hp0, "%s: thrown, lands inside its window (%s at %.2f, window %.2f-%.2f)" % [id, str(w["ids"]), at, def["act"][0], def["act"][1]])
	for r in [["run", 0.05, false], ["rheavy", 0.05, true]]:
		await fresh()
		var f = await dummy("hollowed_knight", 9.0)
		key(KEY_SHIFT, true)
		key(KEY_W, true)
		var t := now()
		while flat_dist(f) > 4.4 and now() - t < 3.0:
			await get_tree().physics_frame
		if r[2]:
			await rmb()
		else:
			await click()
		var w: Dictionary = await watch()
		release_all()
		check(w["ids"].has(r[0]) and not w["hits"].is_empty(), "%s: a running attack closes and lands (%s)" % [r[0], str(w["ids"])])
	# Chains by buffered presses only.
	for ch in [["LLLL", ["l1", "l2", "l3", "l4"]], ["RR", ["h1", "h2"]], ["LLR", ["l1", "l2", "h3"]], ["LLLR", ["l1", "l2", "l3", "hf"]]]:
		await fresh()
		var f = await dummy("thornbound", 2.6)
		var seen: Array = []
		var hits := 0
		var n := 0
		var t := now()
		var last_id := ""
		while now() - t < 6.0:
			var ready: bool = n < String(ch[0]).length() and (n == 0 or c.atk != "" and c.buffered == "" and seen.size() == n and float(c.atk_t) > float(c.atk_def["act"][0]) * 0.6)
			if ready:
				if String(ch[0])[n] == "L":
					await click()
				else:
					await rmb()
				n += 1
			await get_tree().physics_frame
			if c.atk != "" and c.atk != last_id:
				seen.append(c.atk)
				last_id = c.atk
			if n >= String(ch[0]).length() and c.atk == "" and c.buffered == "":
				break
		check(seen == ch[1], "chain %s gives %s (got %s)" % [ch[0], str(ch[1]), str(seen)])
	await fresh()
	var fd = await dummy("thornbound", 2.6)
	await click()
	await watch()
	await _wait(1.3)
	await click()
	var w2: Dictionary = await watch()
	check(w2["ids"] == ["l1"], "a chain left alone starts over (%s)" % str(w2["ids"]))
	# Whirl: light, then hold.
	await fresh()
	await dummy("thornbound", 2.6)
	await click()
	await _wait(0.2)
	await rmb(1.1)
	var w3: Dictionary = await watch(2.5)
	check(w3["ids"].has("hs"), "light then held heavy is the whirl (%s)" % str(w3["ids"]))
	# Out of reach, and through a wall.
	await fresh()
	var far = await dummy("hollowed_knight", 9.0)
	var h0: float = far.hp
	await click()
	await watch()
	check(far.hp == h0, "nothing lands on a foe 9 m away")
	await fresh()
	var behind = await dummy("hollowed_knight", 2.4)
	var wall := StaticBody3D.new()
	var ws := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(4, 4, 0.2)
	ws.shape = bx
	wall.add_child(ws)
	wall.collision_layer = 1
	game.world_root.add_child(wall)
	wall.global_position = kpos() + Vector3(0, 0, -1.15)
	await _frames(3)
	h0 = behind.hp
	for i in 2:
		await click()
		await watch()
		await rmb()
		await watch()
	check(behind.hp == h0, "the sword does not cut through a wall")
	wall.queue_free()
	# Cancels.
	await fresh()
	await dummy("thornbound", 2.6)
	await click()
	await _wait(0.26)
	await tap(KEY_C)
	await _frames(2)
	check(c.atk == "" and float(c.since_dodge) < 0.1, "a light's recovery can be stepped out of")
	await fresh()
	await dummy("thornbound", 2.6)
	await rmb()
	await _wait(0.12)
	await tap(KEY_C)
	await _frames(2)
	check(c.atk == "h1", "a heavy's wind-up is a commitment")
	await watch()
	# Ground attack on a foe that is down.
	await fresh()
	var dn = await dummy("hollowed_knight", 1.9)
	dn.state = "down"
	dn.st = 0.0
	await click()
	var w4: Dictionary = await watch()
	check(w4["ids"].has("ground"), "a foe on the ground is struck downward (%s)" % str(w4["ids"]))

func t_defence() -> void:
	var c = game.combat
	# Parry timing against one real blow, at different moments.
	for q in [[0.10, "parried", "on time"], [0.17, "parried", "a little early"], [0.42, "blocked", "early and held"]]:
		await fresh()
		var f = await dummy("thornbound", 2.7)
		var id := ""
		for a in f.T["attacks"]:
			if a.has("hits") and not bool(a.get("unblockable", false)) and not a.has("leap"):
				id = String(a["id"])
				break
		var s0: Dictionary = c.stats.duplicate()
		await tell(f, id, q[0])
		key(KEY_Q, true)
		await _wait(q[0] + 0.2)
		key(KEY_Q, false)
		var got: String = "parried" if c.stats["parries"] > s0["parries"] else "blocked" if c.stats["blocks"] > s0["blocks"] else "neither"
		check(got == q[1], "guard raised %s (%.2f s before %s): %s (got %s, health %.0f)" % [q[2], q[0], id, q[1], got, game.player_health])
	# A tap parries too.
	await fresh()
	var ft = await dummy("hollowed_knight", 2.0)
	var kid := ""
	for a in ft.T["attacks"]:
		if a.has("hits") and not bool(a.get("unblockable", false)):
			kid = String(a["id"])
			break
	var p0: int = c.stats["parries"]
	await tell(ft, kid, 0.09)
	await tap(KEY_Q)
	await _wait(0.3)
	check(c.stats["parries"] > p0, "a tap of the guard parries")
	# Mashing closes the window.
	await fresh()
	for i in 6:
		await tap(KEY_Q)
		await _wait(0.09)
	check(float(c.parry_window) < 0.15, "mashing the guard shrinks the parry window (%.2f)" % c.parry_window)
	await _wait(0.7)
	key(KEY_Q, true)
	await _frames(1)
	check(float(c.parry_window) > 0.27, "a breath restores it")
	key(KEY_Q, false)
	# Posture and the broken guard: hold Q against heavy blows from the front.
	await fresh()
	GameState.set_flag("tech.iron", false)
	key(KEY_Q, true)
	await _wait(0.35)
	var broke := false
	var n := 0
	var top := 0.0
	while n < 8 and not broke:
		n += 1
		c.receive_attack(kpos() + c._fwd() * 2.0, 18.0, {"heavy": true})
		top = maxf(top, c.posture)
		broke = float(c.guard_break_t) > 0.0
		game.player_iframes = 0.0
		await _wait(0.12)
	check(broke and n >= 2 and n <= 5, "holding the guard against heavy blows breaks it (blow %d)" % n)
	check(game.player_health > 60.0, "blocked blows cost posture, not much health (%.0f)" % game.player_health)
	key(KEY_Q, false)
	GameState.set_flag("tech.iron")
	c.guard_break_t = 0.0
	c.stun_t = 0.0
	c.posture = 60.0
	c.posture_q = 0.0
	await _wait(3.0)
	check(float(c.posture) < 35.0, "posture comes back when Kael is left alone (%.0f)" % c.posture)
	# From behind the guard does nothing.
	await fresh()
	key(KEY_Q, true)
	await _wait(0.05)
	c.receive_attack(kpos() - c._fwd() * 2.0, 12.0, {})
	check(game.player_health < 95.0, "a blow from behind is not blocked")
	key(KEY_Q, false)
	# Locked on one foe, a blow comes from another at his side: the raised guard turns to meet it.
	await fresh()
	var ahead = await dummy("hollowed_knight", 3.5)
	var flank = await dummy("hollowed_knight", 0.0, 30.0, 2.2)
	for t in c.targets():
		if t.node() == ahead.node():
			c.lock_target = t
	await _wait(0.3)
	await tell(flank, "thrust", 0.3)
	key(KEY_Q, true)
	await _wait(0.6)
	check(game.player_health > 90.0, "a flanker's blow meets the guard while locked on another (health %.0f)" % game.player_health)
	key(KEY_Q, false)
	# Dodge windows.
	for q in [[0.12, true], [0.24, true], [0.55, false]]:
		await fresh()
		var f = await dummy("hollowed_knight", 2.0)
		await tell(f, kid, q[0])
		var h0: float = game.player_health
		key(KEY_W, true)     # through it, so distance cannot save him
		await tap(KEY_C)
		key(KEY_W, false)
		await _wait(q[0] + 0.12)
		check((game.player_health >= h0) == q[1] or not q[1], "Shadow Step %.2f s before the blow: %s (health %.0f)" % [q[0], "untouched" if q[1] else "too early to be safe by itself", game.player_health])
	# Red: neither guard nor parry; stepping into it passes through.
	var red_type := ""
	var red_id := ""
	for ty in c.g.combat_dir.Foe.TYPES:
		for a in c.g.combat_dir.Foe.TYPES[ty]["attacks"]:
			if red_id == "" and a.has("hits") and bool(a.get("unblockable", false)) and not a.has("leap") and not a.has("shock"):
				red_type = ty
				red_id = String(a["id"])
	await fresh()
	var fr = await dummy(red_type, 2.4)
	await tell(fr, red_id, 0.1)
	key(KEY_Q, true)
	await _wait(0.4)
	key(KEY_Q, false)
	check(game.player_health < 99.0, "a red blow goes through the guard (%s %s)" % [red_type, red_id])
	await fresh()
	fr = await dummy(red_type, 2.4)
	await tell(fr, red_id, 0.08)
	var x0 := int(c.stats.get("crossings", 0))
	c.echo_cd = 0.0
	key(KEY_W, true)
	await tap(KEY_C)
	key(KEY_W, false)
	await _wait(0.7)
	check(int(c.stats.get("crossings", 0)) > x0, "stepping into a red blow at the last moment goes through it")
	check(kpos().z < fr.body.global_position.z + 0.4 or fr.state in ["vulnerable", "stagger"], "and leaves the foe open (state %s)" % fr.state)
	# Knocked down, up again, and never stuck.
	await fresh()
	c.receive_attack(kpos() + c._fwd() * 2.0, 34.0, {"heavy": true, "unblockable": true})
	await _wait(0.1)
	check(c.stunned(), "a heavy unblocked blow staggers or fells Kael (%s)" % c.act_name)
	await _wait(1.6)
	check(not c.stunned() and c.act_name != "down", "and he is up again")
	key(KEY_W, true)
	var p1 := kpos()
	await _wait(0.5)
	key(KEY_W, false)
	check(kpos().distance_to(p1) > 1.0, "and moving")

func t_reactions() -> void:
	var c = game.combat
	await fresh()
	var f = await dummy("hollowed_knight", 1.9, 8.0)
	f.state = "engage"
	f.poise = 999.0
	var saw := {}
	var t := now()
	var hits0: int = c.stats["hits"]
	while now() - t < 5.0:
		if c.atk == "" and c.buffered == "":
			await click()
		await get_tree().physics_frame
		saw[f.state] = true
		if f.state in ["tell", "active"] and int(c.stats["hits"]) - hits0 >= 3:
			break
	check(saw.has("hurt"), "light blows make a man-sized foe flinch")
	check(saw.has("tell"), "pressed too long, it answers (states %s, %d hits)" % [str(saw.keys()), int(c.stats["hits"]) - hits0])
	# Finishers: both men-sized ones, and the big one.
	for q in [["hollowed_knight", "exec"], ["hollowed_knight", "exec_b"], ["thornbound", "exec_big"]]:
		await fresh()
		c._exec_n = 0 if q[1] != "exec_b" else 1
		var e = await dummy(q[0], 2.0, 1.0)
		e.set_meta("exec_ok", true)
		e.st = 0.3
		await _frames(2)
		var hp0: float = e.hp
		check(c.can_execute() == e, "%s: a broken foe offers the finisher" % q[0])
		await tap(KEY_F)
		await _frames(3)
		var id: String = c.atk
		var start := kpos()
		var worst := 0.0
		var prev := kpos()
		while c.atk.begins_with("exec"):
			await get_tree().physics_frame
			worst = maxf(worst, kpos().distance_to(prev))
			prev = kpos()
		check(id == q[1], "finisher %s plays (got %s)" % [q[1], id])
		check(worst < 0.5, "no snap into position (largest step %.2f m)" % worst)
		if q[1] == "exec_big":
			check(e.hp < hp0 * 0.72, "it takes a third or more of a heavy foe (%.0f to %.0f)" % [hp0, e.hp])
		else:
			check(not e.alive(), "it is final for a man-sized foe")
	# Launch and the ground.
	await fresh()
	var l = await dummy("hollowed_knight", 1.9, 8.0)
	l.state = "engage"
	l.poise = 999.0
	await click()
	await _wait(0.3)
	await click()
	await _wait(0.35)
	await rmb()
	var st := {}
	t = now()
	while now() - t < 3.0:
		await get_tree().physics_frame
		st[l.state] = true
	check(st.has("launched"), "the rising cut lifts a man-sized foe (%s)" % str(st.keys()))
	check(l.state not in ["launched", "down"], "and it gets up again (%s)" % l.state)
	# A killing heavy throws the body.
	await fresh()
	var k = await dummy("hollowed_knight", 1.9, 1.0)
	k.hp = 5.0
	var bp: Vector3 = k.body.global_position
	await rmb()
	await _wait(1.3)
	check(not k.alive() and is_instance_valid(k.body) and k.body.global_position.distance_to(bp) > 0.8, "a killing heavy throws the body back (%.1f m)" % (k.body.global_position.distance_to(bp) if is_instance_valid(k.body) else -1.0))
	# Deflecting a whole chain.
	var chain_type := ""
	var chain_id := ""
	for ty in game.combat_dir.Foe.TYPES:
		for a in game.combat_dir.Foe.TYPES[ty]["attacks"]:
			if chain_id == "" and a.has("hits") and (a["hits"] as Array).size() >= 2 and not bool(a.get("unblockable", false)):
				chain_type = ty
				chain_id = String(a["id"])
	await fresh()
	var ch = await dummy(chain_type, 2.0)
	ch.poise = float(ch.T["poise"])
	var hits_n := 0
	await tell(ch, chain_id, 0.09)
	var pr: int = c.stats["parries"]
	var done := {}
	t = now()
	while now() - t < 3.0 and ch.state in ["tell", "active"]:
		var hs: Array = ch.atk["hits"]
		hits_n = hs.size()
		for i in range(hs.size()):
			if not done.has(i) and float(hs[i][0]) - float(ch.st) < 0.09:
				done[i] = true
				key(KEY_Q, false)
				await get_tree().physics_frame
				key(KEY_Q, true)
		await get_tree().physics_frame
	key(KEY_Q, false)
	check(int(c.stats["parries"]) - pr == (1 if c.Feel.parry_breaks() else hits_n), "every blow of a chain can be deflected, or the first one ends it (%s %s: %d of %d)" % [chain_type, chain_id, int(c.stats["parries"]) - pr, hits_n])
	check(ch.poise < float(ch.T["poise"]) * 0.65 or ch.state == "stagger", "and that wears its posture down (%.0f of %.0f, %s)" % [ch.poise, float(ch.T["poise"]), ch.state])

func t_arts() -> void:
	var c = game.combat
	var A = c.arts
	GameState.corruption = 0.0
	await fresh()
	GameState.set_flag("tech.void_slash", false)
	await dummy("hollowed_knight", 5.0)
	key(KEY_Q, true)
	await _wait(0.3)
	await click()
	await _wait(0.2)
	key(KEY_Q, false)
	check(float(A.umbra) >= 99.0 and c.atk != "void_slash", "an art not learned cannot be used and costs nothing")
	GameState.set_flag("tech.void_slash")
	for q in [["void_slash", 5.0, "hollowed_knight"], ["burst", 2.6, "hollowed_knight"], ["grasp", 7.0, "hollowed_knight"]]:
		await fresh()
		var f = await dummy(q[2], q[1])
		await click(MOUSE_BUTTON_MIDDLE)
		await _frames(2)
		var hp0: float = f.hp
		var d0 := flat_dist(f)
		var rot0: float = GameState.corruption
		key(KEY_Q, true)
		await _wait(0.3)
		if q[0] == "void_slash":
			await click()
		elif q[0] == "burst":
			await rmb()
		else:
			await tap(KEY_E)
		await _wait(0.1)
		var used: String = c.atk
		await _wait(1.0)
		key(KEY_Q, false)
		check(used == q[0], "%s is cast (%s)" % [q[0], used])
		check(float(A.umbra) < 100.0 - float(A.cost(q[0])) + 12.0, "%s costs umbra (%.0f left)" % [q[0], A.umbra])
		check(float(c.cds[q[0]]) > 0.0 or q[0] == "void_slash", "%s has a cooldown (%.1f)" % [q[0], c.cds[q[0]]])
		check(f.hp < hp0 or flat_dist(f) < d0 - 1.5, "%s does its work (health %.0f to %.0f, distance %.1f to %.1f)" % [q[0], hp0, f.hp, d0, flat_dist(f)])
		check(GameState.corruption > rot0, "%s feeds the Fragment (%.1f)" % [q[0], GameState.corruption])
		await shot("art_" + q[0])
	await fresh()
	await dummy("hollowed_knight", 5.0)
	A.umbra = 5.0
	key(KEY_Q, true)
	await _wait(0.3)
	await click()
	await _wait(0.1)
	check(c.atk != "void_slash", "with too little umbra nothing is cast")
	key(KEY_Q, false)
	var pw: Array = []
	for k in [0.0, 30.0, 60.0, 80.0]:
		GameState.corruption = k
		pw.append(A.power())
	check(pw[0] < pw[1] and pw[1] < pw[2] and pw[2] < pw[3], "the arts grow with corruption (%s)" % str(pw))
	GameState.corruption = 94.9
	A.taint(3.0)
	check(GameState.corruption <= 95.0, "using the arts alone never completes the possession (%.1f)" % GameState.corruption)
	GameState.corruption = 10.0
	await fresh()
	var fs = await dummy("hollowed_knight", 2.5)
	c.severance = 100.0
	await tap(KEY_V)
	await _wait(0.4)
	check(float(c.sev_t) > 0.0, "V releases the Hollow at a full meter")
	check(float(A.cost("burst")) < 40.0, "and the arts cost half while it lasts")
	await shot("release")

func t_camera() -> void:
	var c = game.combat
	await fresh()
	var a = await dummy("hollowed_knight", 6.0, 30.0, -2.5)
	var b = await dummy("hollowed_knight", 7.0, 30.0, 2.5)
	await _frames(4)
	await click(MOUSE_BUTTON_MIDDLE)
	await _frames(3)
	var first = c.lock_target
	check(first == a or first == b, "middle click locks on")
	mouse(MOUSE_BUTTON_WHEEL_DOWN if game.camera.unproject_position(first.node().global_position).x < 480.0 else MOUSE_BUTTON_WHEEL_UP, true)
	await _frames(1)
	mouse(MOUSE_BUTTON_WHEEL_DOWN, false)
	await _frames(3)
	check(c.lock_target != first and c.lock_target != null, "the wheel switches")
	# Smooth: largest turn in a frame while swinging to the new target.
	var worst := 0.0
	var py: float = game.camera_yaw
	for i in 60:
		await get_tree().physics_frame
		worst = maxf(worst, absf(wrapf(game.camera_yaw - py, -PI, PI)))
		py = game.camera_yaw
	check(worst < deg_to_rad(9.0), "the camera turns to it smoothly (%.1f degrees in the fastest frame)" % rad_to_deg(worst))
	var tgt = c.lock_target
	var sp: Vector2 = game.camera.unproject_position(tgt.node().global_position + Vector3.UP)
	check(Rect2(Vector2.ZERO, Vector2(game.render_viewport.size)).grow(-20.0).has_point(sp), "the target is in the frame")
	# Strafe round it, always facing it.
	key(KEY_D, true)
	await _wait(1.0)
	var fd: Vector3 = (tgt.node().global_position - kpos())
	fd.y = 0.0
	check(c._fwd().dot(fd.normalized()) > 0.8, "Kael keeps facing the target while he strafes")
	key(KEY_D, false)
	# Its death passes the lock on or lets go.
	tgt.hit({"dmg": 99999.0, "poise": 0.0, "dir": Vector3.FORWARD, "str": "heavy", "pos": tgt.node().global_position, "knock": 0.0})
	await _wait(0.4)
	check(c.lock_target != tgt, "a dead target is let go")
	# Distance limit.
	if c.lock_target == null:
		await click(MOUSE_BUTTON_MIDDLE)
		await _frames(3)
	var had: bool = c.lock_target != null
	place(Vector2(1, 1) + Vector2(0, 0))
	if had:
		c.lock_target.body.global_position += Vector3(0, 0, -34)
	await _wait(1.0)
	check(had and c.lock_target == null, "the lock breaks at distance")
	# Behind a wall for long enough: let go.
	await fresh()
	var h = await dummy("hollowed_knight", 6.0)
	await click(MOUSE_BUTTON_MIDDLE)
	await _frames(3)
	var wall := StaticBody3D.new()
	var ws := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(30, 14, 0.4)
	ws.shape = bx
	wall.add_child(ws)
	wall.collision_layer = 1
	game.world_root.add_child(wall)
	wall.global_position = kpos() + Vector3(0, 0, -3.0)
	await _wait(0.5)
	check(c.lock_target == h, "a moment out of sight keeps the lock")
	await _wait(4.0)
	check(c.lock_target == null, "a long time out of sight lets it go")
	# Back to a wall: the camera stays on Kael's side of it.
	wall.global_position = kpos() + Vector3(0, 0, 1.6)
	game.camera_yaw = 0.0
	await _wait(0.8)
	var cam: Vector3 = game.camera.global_position
	check(cam.z < wall.global_position.z, "with a wall at his back the camera stays in front of it (%.2f m)" % (wall.global_position.z - cam.z))
	wall.queue_free()
	# Reduced shake.
	var was: bool = bool(c.UserSettings.get_("reduced_shake"))
	c.UserSettings.set_("reduced_shake", true)
	var calm: float = c.calm()
	c.UserSettings.set_("reduced_shake", false)
	var full: float = c.calm()
	c.UserSettings.set_("reduced_shake", was)
	check(calm < full * 0.5, "reduced shake cuts the kicks (%.2f of %.2f)" % [calm, full])

# --- bosses --------------------------------------------------------------------------------------
func lift_dark() -> void:
	if _dark != null:
		var tw := _dark.create_tween()
		tw.tween_property(_dark.get_child(0), "modulate:a", 0.0, 0.7)
		tw.tween_callback(_dark.queue_free)
		_dark = null

func open_gate() -> void:
	place(Vector2(-37 if _dark == null else -41, -2), PI * 0.5)
	await _wait(0.3)
	var t := now()
	while game.current_encounter != "gatebreaker" and now() - t < 14.0:
		look_at_point(Vector3(-48, 0, -2))
		move_dir(Vector3(-48, 0, -2) - kpos())
		await get_tree().physics_frame
	release_all()
	lift_dark()

func boss_threat() -> Dictionary:
	var b = game.boss_ctl
	if b == null:
		return {}
	if b.state in ["paw", "charge"]:
		return {"id": "charge", "red": true, "lead": 9.0 if b.state == "paw" else maxf(0.0, (b._to_kael().length() - 2.6) / 12.0)}
	if b.state != "attack":
		return {}
	if b.get("feel") == true:      # its wind-ups keep their own time
		var n: int = b.open if b.open >= 0 else b._coming()
		if n < 0:
			return {}
		var s0: Dictionary = b.a["strikes"][n]
		return {"id": String(b.a["id"]) + str(n) + (str(b.bouts) if "bouts" in b else ""), "red": bool(s0.get("red", false)), "lead": 0.0 if b.open >= 0 else b.lead(), "s": s0}
	var rate: float = b.speed_mul * float(b.a.get("speed", 1.0))
	var sl: Array = b.a.get("strikes", [])
	for i in range(sl.size()):
		if b.struck.has(i) or b.fired.has(String(sl[i].get("off", ""))):
			continue
		return {"id": String(b.a["id"]) + str(i) + (str(b.bouts) if "bouts" in b else ""), "red": bool(sl[i].get("red", false)), "lead": (b._event_time(String(b.a["clip"]), String(sl[i]["on"])) / rate) - b.t, "s": sl[i]}
	return {}

func t_gate() -> void:
	var c = game.combat
	await open_gate()
	check(game.current_encounter == "gatebreaker" and game.boss_ctl != null, "walking into the west yard wakes the Gate-Breaker")
	if game.boss_ctl == null:
		return
	await shot("intro")
	var b = game.boss_ctl
	var miss := 0.11
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--miss="):
			miss = float(x.trim_prefix("--miss="))
	GameState.add_item("consumable.ember_draught", 2)
	var sip := 0.0
	var last_id := ""
	var q_until := 0.0
	var res := {}
	var phases := {}
	var worst_step := 0.0
	var finals := 0
	var t := now()
	var shots := {}
	var slips := 0
	var seen_n := {"all": 0, "helm": 0, "chest": 0, "kael": 0, "on_him": 0, "in_him": 0, "hidden": 0}
	var bad_at := []
	while now() - t < 200.0:
		await get_tree().physics_frame
		track_damage()
		if game.boss_ctl != null and not game.enemy_dead:
			_view(seen_n, bad_at, now() - t)
		if game.player_dead or game.boss_ctl == null or game.enemy_dead:
			break
		phases[b.phase] = true
		var e: Vector3 = game.enemy.global_position
		if game.combat.lock_target == null:
			look_at_point(e)
			game.combat.toggle_lock()
		if shots_dir != "" and b.state in ["attack", "charge", "hold", "stagger"]:
			var k: String = b.state + str(b.a.get("id", ""))
			if not shots.has(k) and float(b.t) > 0.9:
				shots[k] = true
				await shot("gate_" + k)
		var hold := false
		for h in b.hazards():
			var off: Vector3 = kpos() - (h["pos"] as Vector3)
			off.y = 0.0
			if off.length() < float(h["r"]) + 0.4 and float(h["left"]) < 0.7:
				move_dir(off if off.length() > 0.2 else Vector3.RIGHT, true)
				hold = true
		if hold:
			continue
		if game.player_health < 45.0 and GameState.item_count("consumable.ember_draught") > 0 and now() - sip > 3.0:
			sip = now()
			await tap(KEY_H)
		var th := boss_threat()
		var d := flat_dist_v(e)
		if q_until > 0.0 and now() > q_until:
			key(KEY_Q, false)
			q_until = 0.0
		if not th.is_empty() and String(th["id"]) != last_id and float(th["lead"]) < (0.13 if not th["red"] else 0.16):
			last_id = String(th["id"])
			# A player is not a machine: one answer in nine comes late.
			if randf() < miss:
				slips += 1
				continue
			if th["red"]:
				release_all()
				if randf() < 0.4 and th["id"] != "stomp0":
					key(KEY_W, true)
				else:
					key(KEY_D if randf() < 0.5 else KEY_A, true)
				await tap(KEY_C)
				await _frames(3)
				release_all()
			else:
				key(KEY_Q, true)
				q_until = now() + 0.3
			continue
		if th.is_empty() or float(th["lead"]) > 1.5:
			last_id = ""
		if c.can_execute() != null:
			finals += 1
			await tap(KEY_F)
			if shots_dir != "" and finals == 1:
				for q in 6:
					await shot("final%d" % q)
					await _wait(0.22)
			await _wait(0.3)
			continue
		if q_until > 0.0:
			continue
		var open_: bool = b.state in ["recover", "stagger"] or b.state == "chase" and float(b.cooldown) > 0.35 or b.state == "attack" and th.is_empty()
		if d > 3.0:
			move_dir(e - kpos(), d > 8.0)
		else:
			release_all()
			if open_ and (c.atk == "" or c.buffered == ""):
				if c.atk == "" and (b.state == "stagger" or b.get("cuts") != null and int(b.cuts) >= 2 and randf() < 0.5):
					await rmb()      # he has stopped falling for it: something else, half the time
				else:
					await click()
	release_all()
	for ev in b.event_log:
		if String(ev[1]) in ["strike", "MISSED"]:
			res[ev[0] if ev[1] == "strike" else "MISSED " + ev[0]] = int(res.get(ev[0] if ev[1] == "strike" else "MISSED " + ev[0], 0)) + 1
	say("gate fight %.0f s, Kael lost %.0f, stance breaks %d, finishing blows %d, late answers %d, walls met %d, crossings %d" % [now() - t, took, c.duel.breaks, finals, slips, b.walls_met, int(c.stats.get("crossings", 0))])
	say("outcomes: " + str(res))
	say("VIEW %s bad %s touch %s gaps %s feel %s paired %s slid %.2f in %.1f s" % [seen_n, bad_at, c.touch_log, b.blow_gap, b.fb.log if b.feel else {}, c.paired.stats, b.pose.slid if is_instance_valid(b.pose) else 0.0, b.pose.stood if is_instance_valid(b.pose) else 0.0])
	check(phases.has(3), "it reaches its third phase")
	check(game.enemy_dead and not game.player_dead, "it can be beaten by a player who reads it")
	check(not str(res).contains("MISSED"), "every animation event arrived")
	check(GameState.has_flag("boss.gatebreaker.defeated"), "its death is recorded")
	await _wait(0.5)
	await shot("gate_dead")
	await _wait(1.5)
	check(game.current_encounter == "", "the fight is over")
	place(Vector2(-48, -2))
	await _wait(1.0)
	check(game.current_encounter == "", "and it does not come back")

func t_gatelab() -> void:
	var c = game.combat
	await open_gate()
	var b = game.boss_ctl
	check(b != null, "fight open")
	if b == null:
		return
	var by := {}
	for x in b.attacks():
		by[String(x["id"])] = x
	while b.state == "intro":
		await get_tree().physics_frame
	# Each strike meets Kael on its own frame, not before.
	for id in ["sweep", "combo", "slam", "stomp", "grab"]:
		game.player_health = 100.0
		game.player_iframes = 0.0
		c.stun_t = 0.0
		c.act_name = ""
		game.motion_lock = false
		b.state = "chase"
		b.cooldown = 9.0
		game._place_player(b._feet() + b.face * 2.4 + Vector3.UP * 0.95, 0.0)
		game.push_vel = Vector3.ZERO
		await _wait(0.4)
		game._place_player(b._feet() + b.face * 2.4 + Vector3.UP * 0.95, 0.0)
		b.start(by[id])
		var on: float = b._event_time(String(by[id]["clip"]), String(by[id]["strikes"][0]["on"]))
		var hp: float = game.player_health
		var t := now()
		var at := -1.0
		var last_t := 0.0
		while now() - t < 3.0 and at < 0.0:
			if b.state == "attack":
				last_t = b.t
			await get_tree().physics_frame
			if game.player_health < hp:
				at = b.t if b.state == "attack" else last_t if b.feel else now() - t
		check(at > on - 0.05 and at < on + 0.3, "%s lands on its frame (%.2f, event %.2f)" % [id, at, on])
		if id == "grab":
			check(b.state == "hold", "the grab holds him")
			await _wait(1.6)
			check(not game.motion_lock and b.state != "hold", "and lets go")
		while b.state != "chase":
			await get_tree().physics_frame
	# Jump the stamp.
	game.player_health = 100.0
	c.stun_t = 0.0
	b.cooldown = 9.0
	game._place_player(b._feet() + b.face * 2.8 + Vector3.UP * 0.95, 0.0)
	await _wait(1.5)
	game.player_iframes = 0.0
	b.start(by["stomp"])
	while float(b.t) < 0.72:
		await get_tree().physics_frame
	var hj: float = game.player_health
	await tap(KEY_SPACE)
	await _wait(0.5)
	check(game.player_health >= hj, "the stamp can be jumped")
	# Stones.
	while b.state != "chase":
		await get_tree().physics_frame
	b.cooldown = 9.0
	b.start(by["throw"])
	var most := 0
	var t2 := now()
	while now() - t2 < 3.6:
		await get_tree().physics_frame
		most = maxi(most, b.rocks.size())
	check(most == 1 and b.rocks.is_empty(), "one stone in the first phase, and it lands")
	# Charge into a wall.
	var wall := StaticBody3D.new()
	var ws := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(12, 8, 0.6)
	ws.shape = bx
	wall.add_child(ws)
	wall.collision_layer = 1
	game.world_root.add_child(wall)
	b.phase = 2
	b.state = "chase"
	b.cooldown = 9.0
	game._place_player(Vector3(-46, game.hf.height_at(-46, 4) + 0.95, 4), 0.0)
	game.enemy.global_position = Vector3(-46, game.hf.height_at(-46, -6) + 1.2, -6)
	b.face = Vector3.BACK
	wall.global_position = Vector3(-46, game.hf.height_at(-46, 7) + 3.0, 7)
	await _frames(3)
	b.start(by["charge"])
	while b.state == "paw":
		await get_tree().physics_frame
	var hb: float = game.player_health
	key(KEY_D, true)
	await tap(KEY_C)
	await _wait(0.5)
	key(KEY_D, false)
	var t3 := now()
	while b.state == "charge" and now() - t3 < 3.0:
		await get_tree().physics_frame
	check(b.walls_met == 1 and b.state == "stagger", "a charge that meets a wall breaks its stance (%s)" % b.state)
	check(game.player_health >= hb, "and stepping aside was enough")
	wall.queue_free()
	# Leaving, and coming back to a whole fight.
	game.enemy_health = 200.0
	place(Vector2(1, 30))
	await _wait(0.6)
	check(game.current_encounter == "" and game.boss_ctl == null and not game.motion_lock, "walking away ends the fight cleanly")
	await open_gate()
	check(game.current_encounter == "gatebreaker" and game.enemy_health == game.enemy_max_health, "it waits, whole again")

func t_monarch() -> void:
	var c = game.combat
	GameState.set_flag("enc.monarch.met")
	game._place_player(Vector3(-440.0, -23.0, -30.0), 0.0)
	await _wait(0.4)
	if game.current_encounter != "monarch":
		game.start_encounter("monarch")
	await _wait(0.3)
	var t := now()
	while game.cinematic != null and game.cinematic.active and now() - t < 10.0:
		await tap(KEY_ESCAPE)
		await _wait(0.2)
	var m = game.monarch
	check(m != null, "the Monarch's fight opens")
	if m == null:
		return
	var tally := {}
	var stance := 0.0
	var acted := ""
	var last_state := ""
	var styles := {"sweep_tell": "parry", "bash_tell": "parry", "slam_tell": "cross", "grab_tell": "cross"}
	t = now()
	var exec := false
	while now() - t < 75.0 and (tally.size() < 3 or not exec):
		await get_tree().physics_frame
		if game.player_health < 60.0:
			game.player_health = 100.0
		if game.monarch == null or m.phase != 1:
			break
		game.enemy_health = maxf(game.enemy_health, game.enemy_max_health * 0.75)   # stay in the first phase
		var e: Vector3 = game.enemy.global_position
		look_at_point(e)
		if m.state != last_state:
			last_state = m.state
			acted = ""
		stance = maxf(stance, c.duel.worn)
		# Near full health its stance mends fastest, and this test holds it there: past 50 s the rest is given, and said so.
		if now() - t > 50.0 and c.duel.breaks == 0 and m.state == "chase":
			say("Monarch: stance at %.0f of %.0f after 50 s; the rest is given by the test" % [c.duel.worn, c.duel.most()])
			c.duel.add(c.duel.most())
		if c.can_execute() != null:
			var h0: float = game.enemy_health
			await tap(KEY_F)
			var w0 := now()
			while now() - w0 < 2.0 or (c.paired.on and now() - w0 < 9.0):      # the whole of it: the blade goes in late
				await get_tree().physics_frame
				exec = game.enemy_health < h0 or exec
			continue
		if styles.has(m.state) and acted == "":
			var left: float = m.atk_on_time - m.t
			if left < 0.12:
				acted = m.state
				var before := {"p": c.stats["parries"], "d": c.stats["perfect_dodges"]}
				if styles[m.state] == "parry":
					key(KEY_Q, true)
					await _wait(0.4)
					key(KEY_Q, false)
				else:
					release_all()
					key(KEY_W, true)
					await tap(KEY_C)
					await _wait(0.3)
					key(KEY_W, false)
				var kind := acted.trim_suffix("_tell")
				if c.stats["parries"] > before["p"]:
					tally[kind + " parried"] = true
				if c.stats["perfect_dodges"] > before["d"]:
					tally[kind + " dodged"] = true
				continue
		if m.state == "chase" or m.state == "stagger":
			if flat_dist_v(e) > 3.2:
				move_dir(e - kpos())
			else:
				release_all()
				if c.atk == "":
					await click()
		else:
			release_all()
	release_all()
	say("Monarch: %s, stance worn up to %.0f of %.0f, breaks %d" % [str(tally.keys()), stance, c.duel.most(), c.duel.breaks])
	check(str(tally).contains("parried"), "its bash or sweep can be parried")
	check(str(tally).contains("dodged"), "its blows can be perfectly dodged")
	check(c.duel.breaks > 0, "its stance can be broken")
	check(exec, "and the finishing blow wounds it")

func t_aether() -> void:
	for id in ["a_first_court", "a_sanctum_court"] if part < 0 else [["a_first_court", "a_sanctum_court"][part]]:
		var sq: Dictionary = game.combat_dir.SQUADS[id]
		var ce: Vector3 = sq["center"]
		game.combat_dir.clear_all()
		game._place_player(ce + Vector3(-11, 1.2, 0), -PI * 0.5)
		var tw := now()
		while not game.combat_dir.active.has(id) and now() - tw < 6.0:
			await get_tree().physics_frame
			if kpos().distance_to(ce) > 20.0:      # teleported in before the far region's floors were ready
				game._place_player(ce + Vector3(-11, 1.2, 0), -PI * 0.5)
				game.last_safe_pos = ce + Vector3(-11, 1.2, 0)
		await _wait(0.3)
		check(game.combat_dir.active.has(id), id + " takes its post when Kael comes near")
		if not game.combat_dir.active.has(id):
			continue
		var list: Array = game.combat_dir.active[id]["foes"]
		for f in list:
			check(absf(f.body.global_position.y - ce.y) < 1.6, "%s stands on the ground (%.1f, floor %.1f)" % [f.type_id, f.body.global_position.y, ce.y])
		heal("start")
		await shot(id)
		var won := await fight(list, "parry", 75.0, id)
		check(won, id + " can be beaten")
		var tc := now()      # the last kill plays in slow motion, so the flag can take a moment
		while not GameState.has_flag("squad." + id + ".cleared") and now() - tc < 5.0:
			await get_tree().physics_frame
		check(GameState.has_flag("squad." + id + ".cleared"), "%s stays cleared (%.1f s after the last blow)" % [id, now() - tc])
	say("Kael lost %.0f in Aetherion" % took)

## Aetherion's captain stands on a terrace: nobody thrown off it may end up where Kael cannot follow.
func t_ledge() -> void:
	var ce: Vector3 = game.combat_dir.SQUADS["a_sanctum_court"]["center"]
	var raw := OS.get_cmdline_user_args().has("--raw")      # without the safeguard, to see what it is for
	GameState.set_flag("squad.a_sanctum_court.cleared")
	game._place_player(ce + Vector3(-3, 1.2, 0), -PI * 0.5)
	await _wait(2.0)
	game._place_player(ce + Vector3(-3, 1.2, 0), -PI * 0.5)
	await _wait(0.5)
	game.combat_dir.clear_all()
	var lost: Array = []
	for i in 12:
		game.player_health = 100.0
		var out := Vector3.FORWARD.rotated(Vector3.UP, TAU * i / 12.0)
		var f = game.combat_dir.spawn_single("hollow_acolyte", Vector2(ce.x, ce.z), 180.0, {"hp_mul": 30.0, "leash": 90.0})
		f.body.global_position = ce + Vector3.UP * 0.6 + out * 3.0
		await _frames(20)
		for n in 5:
			f.hit({"dmg": 1.0, "poise": 0.0, "dir": out, "str": "heavy", "pos": f.body.global_position, "knock": 14.0, "launch": 6.0})
			for k in 54 if n < 4 else 120:
				await get_tree().physics_frame
				if raw:
					f.safe_at = Vector3.INF
		var p: Vector3 = f.body.global_position
		say("ledge %d: %.1f m out, %.1f m down, %s" % [i * 30, Vector2(p.x - ce.x, p.z - ce.z).length(), ce.y - p.y, f.state])
		if ce.y - p.y > 3.5 or f.state == "launched":
			lost.append(i * 30)
		game.combat_dir.clear_all()
	# F by an inscription with a foe close: no panel opens. Alone, it can be used.
	game.combat_dir.clear_all()
	var it = null
	for q in get_tree().get_nodes_in_group("interactables"):
		if q.is_usable() and q.global_position.distance_to(ce) < 40.0 and absf(q.global_position.y - kpos().y) < 2.0:
			it = q
			break
	if it != null:
		game._place_player(Vector3(it.global_position.x + 0.8, ce.y + 1.0, it.global_position.z), 0.0)
		await _wait(0.5)
		var alone: bool = game.focused_interactable != null
		var near = game.combat_dir.spawn_single("hollow_acolyte", Vector2(kpos().x, kpos().z), 180.0, {"hp_mul": 30.0, "leash": 90.0})
		near.body.global_position = kpos() + Vector3(1.5, 0.0, 1.5)
		near.wake()
		await _wait(0.4)
		check(alone and game.focused_interactable == null, "%s: usable alone, not with a foe upon him" % it.name)
	else:
		check(false, "an inscription near the captain's court to test with")
	# Thrown into a cleft too steep to be floor: it must still come down, not hang there for good.
	var walls: Array = []
	for sx in [-1.0, 1.0]:
		var sb := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bx := BoxShape3D.new()
		bx.size = Vector3(0.3, 5.0, 4.0)
		cs.shape = bx
		sb.add_child(cs)
		game.world_root.add_child(sb)
		sb.global_transform = Transform3D(Basis(Vector3.FORWARD, deg_to_rad(24.0) * sx), ce + Vector3(4.0 + sx * 1.0, 2.6, 0))
		walls.append(sb)
	var w = game.combat_dir.spawn_single("hollow_acolyte", Vector2(ce.x, ce.z), 180.0, {"hp_mul": 30.0, "leash": 90.0})
	w.body.global_position = ce + Vector3(-1.0, 0.4, 3.0)
	await _frames(20)
	w.hit({"dmg": 1.0, "poise": 0.0, "dir": Vector3.FORWARD, "str": "heavy", "pos": w.body.global_position, "knock": 0.0, "launch": 6.0})
	w.body.global_position = ce + Vector3(4.0, 3.4, 0.0)
	await _wait(1.5)
	say("in the cleft: %s, floor %s, %.1f m up" % [w.state, str(w.body.is_on_floor()), w.body.global_position.y - ce.y])
	await _wait(3.0)
	check(w.state != "launched", "a foe wedged in the air comes down again (%s, %.1f m up)" % [w.state, w.body.global_position.y - ce.y])
	for sb in walls:
		sb.queue_free()
	check(lost.is_empty(), "nobody thrown about the captain's terrace is lost over an edge %s" % str(lost))

func t_roster() -> void:
	var F = game.combat_dir.Foe
	var i := 0
	for ty in F.TYPES:
		i += 1
		if part >= 0 and i % 2 != part:
			continue
		await fresh()
		var f = game.combat_dir.spawn_single(ty, Vector2(1, -6), 180.0, {"leash": 60.0})
		f.wake()
		var seen := {}
		var moved := 0.0
		var p0: Vector3 = f.body.global_position
		var t := now()
		while now() - t < 7.0:
			await get_tree().physics_frame
			game.player_health = 100.0
			seen[f.state] = true
			if not f.atk.is_empty():
				seen["atk:" + String(f.atk.get("id", ""))] = true
			moved = maxf(moved, f.body.global_position.distance_to(p0))
		var atks := seen.keys().filter(func(x): return String(x).begins_with("atk:"))
		var missing: Array = []
		if f.anim != null:
			for a in f.T["attacks"]:
				if a.has("clip") and not f.anim.has_animation(String(a["clip"])):
					missing.append(a["clip"])
		check(f.model != null and (moved > 0.5 or f.T["arch"] == "ranged") and not atks.is_empty() and missing.is_empty(), "%s: model, moves (%.1f m), attacks %s%s" % [ty, moved, str(atks), "" if missing.is_empty() else ", MISSING CLIPS " + str(missing)])
		while f.state in ["blink", "hidden"]:
			await get_tree().physics_frame
		if String(f.T["brain"]) == "undone":      # it gets up once from a light last blow
			f.set_meta("again", true)
		f.hit({"dmg": 99999.0, "poise": 0.0, "dir": Vector3.FORWARD, "str": "light", "pos": f.body.global_position, "knock": 0.0})
		await _wait(0.2)
		check(not f.alive(), "%s dies" % ty)

## The motion-captured moves of the squad enemies. --part=0..5: one kind of enemy, each new attack against a still Kael,
## then falls, get-ups, flinches and deaths. --part=10..12: a real fight played by the bot (for looking at).
func t_mobs() -> void:
	var Moves = load("res://scripts/combat/foe_moves.gd")
	if part >= 10:
		await _mob_fight([["hollowed_knight", "hollowed_knight"], ["oathbound_captain", "hollow_acolyte"], ["thornbound", "blightcaller"], ["oathbreaker_sentinel", "frostbound_archer"]][part - 10])
		return
	for ty in [["hollowed_knight"], ["oathbound_captain"], ["hollow_acolyte"], ["thornbound"], ["oathbreaker_sentinel"], ["frostbound_archer", "blightcaller", "pale_wraith"], ["drowned_guard"], ["sea_dancer"]][maxi(part, 0)]:
		check(Moves.path(ty) != "", ty + " has the captured moves")
		var giant: bool = ty in Moves.GIANTS
		for a in Moves._more(ty):
			await fresh()
			var gap := 7.0 if a.has("leap") else clampf(float(a["max"]) - 0.5, 1.6, 5.0)
			var f = game.combat_dir.spawn_single(ty, Vector2(kpos().x, kpos().z - gap), 180.0, {"leash": 60.0, "hp_mul": 50.0})
			await _frames(3)
			f.state = "stagger"
			f.set_meta("stagger_len", 99.0)
			await _wait(0.25)
			var hp0: float = game.player_health
			var landed: Array = []
			f.wake()
			f.state = "engage"
			f.face = f.to_kael().normalized()
			f._begin_attack(a.duplicate(true))
			var was: float = hp0
			var clip_ok := true
			while String(f.atk.get("id", "")) == String(a["id"]) and f.state in ["tell", "active", "recover"] and float(f.st) < 6.0:
				await get_tree().physics_frame
				game.player_iframes = 0.0
				if f.state == "tell" and f.anim.current_animation != String(a["clip"]):
					clip_ok = false
				if game.player_health < was - 0.5:
					landed.append(snappedf(f.st, 0.01))
				game.player_health = 100.0
				was = 100.0
				if landed.size() == 1 and shots_dir != "" and not has_meta("shot_" + ty + String(a["id"])):
					set_meta("shot_" + ty + String(a["id"]), true)
					await shot("mob_" + ty + "_" + String(a["id"]))
			check(not landed.is_empty() and clip_ok, "%s %s lands at %s (due %.2f, clip %s)" % [ty, a["id"], str(landed), float(a["hits"][0][0]), "right" if clip_ok else "WRONG"])
		# Off its feet, from the front and from behind.
		if not giant and ty not in ["pale_wraith", "oathbound_captain", "drowned_guard"]:      # too heavy to throw
			for behind in [false, true]:
				await fresh()
				var f = await dummy(ty, 2.4)
				f.state = "vulnerable"
				f.st = 0.0
				f.poise = 9999.0
				f.face = Vector3.BACK * (-1.0 if behind else 1.0)
				f.hit({"dmg": 5.0, "poise": 0.0, "dir": Vector3.FORWARD, "str": "heavy", "pos": f.body.global_position + Vector3.UP, "knock": 4.0, "launch": 4.5})
				var seen: Array = []
				var low := 9.0
				var t := now()
				while f.state in ["launched", "down"] and now() - t < 6.0:
					await get_tree().physics_frame
					if seen.is_empty() or seen[-1] != f.anim.current_animation:
						seen.append(String(f.anim.current_animation))
					if f.state == "down":
						low = minf(low, _bone_y(f, "head") - f.body.global_position.y)
						if shots_dir != "" and not has_meta("d_%s%s" % [ty, behind]) and f.st > 0.35:
							set_meta("d_%s%s" % [ty, behind], true)
							await shot("mob_%s_down_%s" % [ty, "face" if behind else "back"])
				await _wait(0.2)
				var up: float = _bone_y(f, "head") - f.body.global_position.y
				check(low < 0.75 and low > 0.0 and up > 1.1 and f.tip < 0.05, "%s falls %s and gets up in %.1f s: %s, head %.2f then %.2f" % [ty, "forward" if behind else "back", now() - t, str(seen), low, up])
		# Every way of dying leaves it on the ground.
		var ends := {}
		for i in 5:
			await fresh()
			var f = await dummy(ty, 2.6, 1.0, float(i) * 0.2)
			f.hp = 1.0
			f.rng.seed = i * 77 + 5
			f.state = "vulnerable"
			f.hit({"dmg": 50.0, "poise": 0.0, "dir": Vector3.FORWARD, "str": "light", "pos": f.body.global_position + Vector3.UP, "knock": 1.0})
			var c0 := String(f.anim.current_animation)
			await _wait(2.05)
			ends[c0] = snappedf(_bone_y(f, "head") - f.body.global_position.y, 0.01)
		var worst: float = ends.values().max()
		check(ends.size() > 1 or ty == "pale_wraith" or giant, "%s dies in different ways: %s" % [ty, str(ends)])
		check(worst < f_height(ty) * 0.42 or ty == "pale_wraith", "%s ends on the ground (highest head %.2f)" % [ty, worst])

func f_height(ty: String) -> float:
	return float(game.combat_dir.Foe.TYPES[ty]["height"])

func _bone_y(f, bone: String) -> float:
	var sk: Skeleton3D = f.model.find_children("*", "Skeleton3D", true, false)[0]
	return (sk.global_transform * sk.get_bone_global_pose(sk.find_bone(bone))).origin.y

func _mob_fight(kinds: Array) -> void:
	await fresh()
	var c = game.combat
	var foes: Array = []
	for i in kinds.size():
		var f = game.combat_dir.spawn_single(kinds[i], Vector2(kpos().x + 1.6 * (i * 2 - 1), kpos().z - 6.0), 180.0, {"leash": 60.0, "hp_mul": 1.6})
		f.wake()
		foes.append(f)
	var t := now()
	var used := {}
	var q := 0.0
	var beat := 0
	while now() - t < 45.0 and not game.player_dead:
		await get_tree().physics_frame
		track_damage()
		var live := foes.filter(func(f): return f.alive())
		if live.is_empty():
			break
		live.sort_custom(func(a, b): return a.to_kael().length() < b.to_kael().length())
		var f = live[0]
		look_at_point(f.body.global_position)
		for x in live:
			if x.anim != null:
				used[String(x.anim.current_animation)] = true
		if q > 0.0 and now() > q:
			key(KEY_Q, false)
			q = 0.0
		var due := false
		for x in live:
			if x.state == "tell" and x.atk.has("hits") and x.to_kael().length() < 5.0:
				var left: float = float(x.atk["hits"][0][0]) - float(x.st)
				if left < 0.13 and not due:
					due = true
					if randf() < 0.15:
						continue
					if bool(x.atk.get("unblockable", false)):
						release_all()
						key(KEY_A, true)
						await tap(KEY_C)
						await _frames(3)
						release_all()
					elif q == 0.0:
						key(KEY_Q, true)
						q = now() + 0.3
		if due or q > 0.0:
			continue
		if c.can_execute() != null:
			await tap(KEY_F)
			await _wait(0.3)
			continue
		if f.to_kael().length() > 2.6:
			move_dir(f.body.global_position - kpos(), f.to_kael().length() > 7.0)
		else:
			release_all()
			if c.atk == "" or c.buffered == "":
				beat += 1
				if beat % 4 == 0 and c.atk == "":
					await rmb(0.35 if beat % 8 == 0 else 0.05)
				else:
					await click()
	release_all()
	var mx := used.keys().filter(func(k): return String(k).begins_with("mx/"))
	say("MOBS %s %.0f s, Kael lost %.0f, moves seen %s" % [str(kinds), now() - t, took, str(mx)])
	check(mx.size() >= 3, "the captured moves are used in a real fight (%d kinds)" % mx.size())
	check(not game.player_dead, "Kael survives it")
	await _wait(2.5)

func t_orbs() -> void:
	for id in ["hollow_acolyte", "blightcaller"]:
		await fresh()
		var f = game.combat_dir.spawn_single(id, Vector2(kpos().x + 1.5, kpos().z - 9.0), 180.0, {"leash": 60.0})
		var a: Dictionary = {}
		for x in f.T["attacks"]:
			if String(x.get("kind", "")) == "proj":
				a = x.duplicate()
		a["speed"] = 5.0
		var o: Vector3 = kpos() + Vector3(1.6, 0.9, -3.4)
		game.combat_dir.spawn_projectile(f, a, o, o + Vector3(-3.0, 0.0, 0.6))
		await _wait(0.2)
		var pr: Array = game.combat_dir.projectiles
		check(pr.size() >= 1 and pr[0]["node"].get_child_count() == 3, id + "'s orb has its halo, tail and light")
		await shot("orb_" + id)
		game.combat_dir.clear_all()

func t_talk() -> void:
	await fresh()
	var ui = game.dialogue_ui
	GameState.set_flag("npc.ilyra.trial_passed")
	GameState.set_flag("corruption.overdrew", false)
	GameState.set_flag("npc.ilyra.saw_overdraw", false)
	ui.start("ilyra")
	check(ui.node == ui.data["nodes"]["passed"], "Ilyra says nothing of it when Kael never overdrew")
	ui._end()
	await _wait(0.2)
	GameState.set_flag("corruption.overdrew")
	ui.start("ilyra")
	check(ui.node == ui.data["nodes"]["overdrew"], "Ilyra sees what the Fragment paid for")
	for i in 40:
		if ui.node != ui.data["nodes"]["overdrew"]:
			break
		ui.advance()
		await _wait(0.05)
	check(ui.node == ui.data["nodes"]["hub"], "and the talk goes on")
	check(GameState.has_flag("npc.ilyra.saw_overdraw"), "she says it once")
	ui._end()

func t_marker() -> void:
	var gm = null
	for n in game.find_children("*", "", true, false):
		if n.get_script() != null and String(n.get_script().resource_path).ends_with("goal_marker.gd"):
			gm = n
	check(gm != null, "the quest marker exists")
	if gm == null:
		return
	await fresh()
	check(not gm._fighting(), "it shows when nothing is near")
	var f = game.combat_dir.spawn_single("hollowed_knight", Vector2(kpos().x + 1.0, kpos().z - 5.0), 180.0, {"leash": 60.0})
	f.wake()
	await _wait(0.4)
	check(gm._fighting(), "a fight hides it (%s)" % f.state)
	f.state = "return"
	check(not gm._fighting(), "a foe that gave up brings it back")

func t_swap() -> void:
	var M = load("res://scripts/combat/model_swap.gd")
	check(M.path_for("no_such_foe", "x") == "x", "no entry keeps the built-in model")
	# The captain's file on a knight, with one clip under another name and one that does not exist.
	M.entry("hollowed_knight")
	M._d["hollowed_knight"] = {"path": "res://assets/characters/enemies/oathbound_captain.glb", "scale": 0.8, "clips": {"Attack1": "Attack2", "Roar": "Nope"}, "strike": {"Attack1": 0.4}}
	await fresh()
	var f = game.combat_dir.spawn_single("hollowed_knight", Vector2(1, -2), 180.0, {"leash": 60.0})
	check(f.model != null and f.anim.has_animation("Leap") and absf(f.model.scale.x - 0.8) < 0.01, "a swapped model is loaded and sized")
	check(absf(f.anim.get_animation("Attack1").length - f.anim.get_animation("Attack2").length) < 0.001, "its clips answer to the game's names")
	var hp0: float = game.player_health
	await tell(f, "combo", 0.0)
	await _wait(0.3)
	check(game.player_health < hp0, "and it fights as before")
	M._d.erase("hollowed_knight")
	var g2 = game.combat_dir.spawn_single("hollowed_knight", Vector2(5, -2), 180.0, {"leash": 60.0})
	check(not g2.anim.has_animation("Leap"), "the original file is untouched")

func t_skills() -> void:
	var S = load("res://scripts/combat/skills.gd")
	check(S.earned(1) >= 0 and not S.can_learn("rising", 9), "a skill needs what comes before it")
	var pts: int = S.points(5)
	check(pts >= 4, "levels give points (%d at level 5)" % pts)
	check(S.learn("riposte", 5) and S.points(5) == pts - 1, "learning spends one")
	check(S.learn("rising", 5), "and opens the next")
	check(not S.learn("rising", 5), "nothing is bought twice")
	GameState.corruption = 33.0
	game.level = 5
	game._sync_stats_to_state()
	game.save_now("")
	await _wait(0.3)
	var has: Array = GameState.flags.keys().filter(func(k): return String(k).begins_with("tech.")) if GameState.get("flags") is Dictionary else []
	GameState.reset_progress()
	check(not GameState.has_flag("tech.rising"), "(progress wiped)")
	GameState.load_game()
	check(GameState.has_flag("tech.rising") and GameState.has_flag("tech.riposte") and absf(GameState.corruption - 33.0) < 0.1, "skills and corruption come back from the save (%s)" % str(has))
	GameState.reset_progress()
	S.adopt_old_save(6)
	var got := 0
	for id in S.data()["level_grants"]:
		got += int(S.owned(id))
	check(got > 0, "a save from before the tree keeps its techniques (%d)" % got)
	# The screen itself.
	await tap(KEY_K)
	await _wait(0.6)
	await shot("skills")
	var open_: bool = game.get("skill_ui") != null and game.skill_ui.visible
	check(open_, "K opens the skill tree")
	await tap(KEY_K)
	await _wait(0.6)
	check(game.get("skill_ui") == null or not game.skill_ui.visible, "K closes it")

# --- the quality upgrade (Dec 2026): rhythm, recoil, framing, positioning ---------------------------
func _peak(f, secs: float) -> Dictionary:
	var at: Vector3 = f.body.global_position
	var lean := 0.0
	var spin := 0.0
	var t := now()
	while now() - t < secs:
		await get_tree().physics_frame
		lean = maxf(lean, absf(f.visual.rotation.x))
		spin = maxf(spin, absf(f.spin))
	var d: Vector3 = f.body.global_position - at
	return {"lean": lean, "spin": spin, "moved": Vector2(d.x, d.z).length()}

func _wall(at: Vector3, size: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	b.add_child(cs)
	game.world_root.add_child(b)
	b.global_position = at
	return b

func t_upgrade() -> void:
	if part != 1:
		await _up_blade()
	if part != 0:
		await _up_field()

func _up_blade() -> void:
	var c = game.combat
	# Rhythm: one press as the blow finishes counts, a mashed button does not.
	await fresh()
	var f = await dummy("hollowed_knight", 1.9)
	await click(MOUSE_BUTTON_LEFT)
	await _frames(2)
	while c.atk == "l1" and c.atk_t < float(c.atk_def["chain_at"]) - 0.05:
		await get_tree().physics_frame
	await click(MOUSE_BUTTON_LEFT)
	await _wait(0.12)
	check(c.atk == "l2" and c.flow, "a press in rhythm is felt: %s flow=%s" % [c.atk, c.flow])
	await fresh()
	f = await dummy("hollowed_knight", 1.9)
	for i in 9:
		await click(MOUSE_BUTTON_LEFT)
		await _wait(0.03)
	check(not c.flow and int(c.stats["attacks"]) > 1, "mashing still attacks, without the bonus")
	# Recoil: a heavy is not a light.
	await fresh()
	f = await dummy("hollowed_knight", 1.9)
	await click(MOUSE_BUTTON_LEFT)
	var li := await _peak(f, 0.7)
	await fresh()
	f = await dummy("hollowed_knight", 1.9)
	await rmb(0.05)
	var he := await _peak(f, 1.0)
	check(float(li["lean"]) > 0.05 and float(li["spin"]) > 0.08, "a light rocks and turns the foe: lean %.2f turn %.2f moved %.2f" % [li["lean"], li["spin"], li["moved"]])
	check(float(he["lean"]) > float(li["lean"]) * 1.3 and float(he["moved"]) > float(li["moved"]) * 1.8, "a heavy throws it back much further: lean %.2f moved %.2f" % [he["lean"], he["moved"]])
	# Plate turns a light in front, not from behind, and not a heavy.
	await fresh()
	f = await dummy("oathbound_captain", 1.9)
	f.face = f.to_kael().normalized()
	var fr: Vector3 = -f.face
	check(f.turns(fr, "light") and not f.turns(-fr, "light") and not f.turns(fr, "heavy"), "plate turns a light aside only from the front")
	# Out of the follow-through with a direction.
	await fresh()
	f = await dummy("hollowed_knight", 1.9)
	await click(MOUSE_BUTTON_LEFT)
	key(KEY_D, true)
	var t := now()
	while c.atk != "" and now() - t < 1.0:
		await get_tree().physics_frame
	key(KEY_D, false)
	check(now() - t < 0.42, "a direction walks him out of the recovery (%.2f s, the move is 0.46)" % (now() - t))
	# The step goes the same distance whichever way it goes.
	var got := []
	for k in [KEY_W, KEY_A, KEY_S, KEY_D]:
		await fresh()
		var p := kpos()
		key(k, true)
		await _frames(2)
		await tap(KEY_C)
		key(k, false)
		await _wait(0.5)
		var d := kpos() - p
		got.append(Vector2(d.x, d.z).length())
	check(got.min() > 2.0 and got.max() - got.min() < 0.6, "Shadow Step covers the same ground each way: %s" % str(got.map(func(x): return snappedf(x, 0.01))))
	# A powerful cut leaves its body as well as its number: the hurt edge knows the side.
	await fresh()
	c.receive_attack(kpos() + game.camera.global_transform.basis.x * 2.0, 8.0, {})
	var side: Vector2 = game.hurt_overlay.material.get_shader_parameter("from")
	check(side.x > 0.7, "the hurt edge shows on the side the blow came from: %s" % str(side))

func _up_field() -> void:
	var c = game.combat
	# Locked: the foe stands beside Kael in the picture, both whole, and forward still means forward.
	await fresh()
	var f = await dummy("hollowed_knight", 3.0)
	await click(MOUSE_BUTTON_MIDDLE)
	await _wait(1.6)
	var vs := Vector2(game.render_viewport.size)
	var a: Vector2 = game.camera.unproject_position(kpos() + Vector3.UP * 0.3) / vs
	var b: Vector2 = game.camera.unproject_position(f.body.global_position + Vector3.UP * 1.2) / vs
	check(absf(a.x - b.x) > 0.075, "locked, Kael does not stand in front of his foe: Kael x %.2f, foe x %.2f" % [a.x, b.x])
	check(Rect2(0.03, 0.0, 0.94, 1.0).has_point(a) and Rect2(0.1, 0.05, 0.8, 0.8).has_point(b), "both are in the frame")
	var to: Vector3 = f.to_kael() * -1.0
	key(KEY_W, true)
	await _frames(3)
	var w: Vector3 = c._input_dir()
	key(KEY_W, false)
	check(w.dot(to.normalized()) > 0.985, "forward goes at the locked foe (%.3f)" % w.dot(to.normalized()))
	# A wall on that shoulder: the camera takes the other one.
	var r: Vector3 = game.camera.global_transform.basis.x
	r.y = 0.0
	var back: Vector3 = game.camera.global_transform.basis.z
	back.y = 0.0
	var wl := _wall(kpos() + r.normalized() * 1.1 + back.normalized() * 1.4, Vector3(0.5, 5.0, 5.0))
	wl.look_at(wl.global_position + back.normalized())
	await _wait(1.2)
	check(c.side < 0.0, "walled in on the right, the view moves to the left shoulder")
	wl.queue_free()
	# Something solid close behind him: the lens is pushed in, and he stays in the picture.
	await _wait(0.6)
	back = game.camera.global_transform.basis.z
	back.y = 0.0
	wl = _wall(kpos() + back.normalized() * 1.9, Vector3(9.0, 6.0, 0.5))
	wl.look_at(wl.global_position + back.normalized())
	await _wait(1.4)
	a = game.camera.unproject_position(kpos() + Vector3.UP * 0.35) / vs
	b = game.camera.unproject_position(f.body.global_position + Vector3.UP * 1.2) / vs
	check(Rect2(0.0, 0.0, 1.0, 0.98).has_point(a) and Rect2(0.05, 0.0, 0.9, 0.95).has_point(b), "back to a wall, Kael and his foe are both still in view: %s %s" % [str(a.snapped(Vector2.ONE * 0.01)), str(b.snapped(Vector2.ONE * 0.01))])
	wl.queue_free()
	# Three knights: one presses, the others spread to his sides.
	await fresh()
	var p := kpos()
	var pack := []
	for x in [-1.2, 0.0, 1.2]:
		pack.append(game.combat_dir.spawn_single("hollowed_knight", Vector2(p.x + x, p.z - 6.0), 180.0, {"hp_mul": 30.0, "leash": 60.0}))
	for q in pack:
		q.wake()
	var spread := 0.0
	var worst := 0
	var t := now()
	while now() - t < 8.0:
		await get_tree().physics_frame
		game.player_health = 100.0
		var n := 0
		var angs := []
		for q in pack:
			n += int(q.state in ["tell", "active"])
			var at: Vector3 = -q.to_kael()
			angs.append(atan2(at.x, at.z))
		worst = maxi(worst, n)
		if now() - t > 2.5:
			spread = maxf(spread, maxf(absf(wrapf(angs[0] - angs[1], -PI, PI)), maxf(absf(wrapf(angs[1] - angs[2], -PI, PI)), absf(wrapf(angs[0] - angs[2], -PI, PI)))))
	check(rad_to_deg(spread) > 75.0, "the ones waiting spread round him (widest %.0f degrees)" % rad_to_deg(spread))
	check(worst <= 2, "never more than two strike at once (%d)" % worst)
	# A wall between: it goes round.
	await fresh()
	p = kpos()
	var w2 := _wall(p + Vector3(0, 0.5, -4.0), Vector3(5.0, 4.0, 0.6))
	f = game.combat_dir.spawn_single("hollowed_knight", Vector2(p.x, p.z - 6.5), 180.0, {"hp_mul": 30.0, "leash": 60.0})
	f.wake()
	t = now()
	while f.to_kael().length() > 3.4 and now() - t < 12.0:
		await get_tree().physics_frame
		game.player_health = 100.0
	check(f.to_kael().length() <= 3.4, "a foe behind a wall finds its way round it (%.1f s)" % (now() - t))
	w2.queue_free()
	# Heavy foes hold their ground; the quick ones do not stand still in front of him.
	await fresh()
	p = kpos()
	f = game.combat_dir.spawn_single("oathbreaker_sentinel", Vector2(p.x, p.z - 5.0), 180.0, {"hp_mul": 30.0, "leash": 60.0})
	f.wake()
	await _wait(1.0)
	var away := 0.0
	t = now()
	while now() - t < 3.0:
		await get_tree().physics_frame
		game.player_health = 100.0
		if f.state == "engage":
			away = maxf(away, f.vel.normalized().dot(-f.to_kael().normalized()) * float(f.vel.length() > 0.3))
	check(away < 0.5, "the stone giant never gives ground")

# --- the Astral Warden -----------------------------------------------------------------------------
## Called from its cradle and fought to the end by a bot that reads its tells: blocks gold, moves out of red,
## walks out of marked floor, jumps the rings, and hits when it is down.
func t_warden() -> void:
	var c = game.combat
	var C := Vector3(544, 128.1, -10)
	for f in ["dragon.crown_met", "puzzle.a_crown.solved", "boss.monarch.defeated", "boss.monarch.choice_made"]:
		GameState.set_flag(f)
	game._place_player(C + Vector3(8, 1.2, 0), -PI * 0.5)
	await _wait(1.0)
	check(absf(kpos().y - 129.0) < 1.2, "Kael stands on the Crown floor (%.1f)" % kpos().y)
	var its := _find_it(game, "warden:call")
	check(not its.is_empty(), "the cradle can be touched")
	if its.is_empty():
		return
	check(bool(its[0].condition.call()), "it can be called once it has looked at him")
	its[0].on_use.call(game)
	await _frames(3)
	lift_dark()
	var b = game.boss_ctl
	check(game.current_encounter == "warden" and b != null, "a hand on the cradle brings it down")
	if b == null:
		return
	if "--air" in OS.get_cmdline_user_args():
		game.enemy_health = game.enemy_max_health * 0.67
	var miss := 0.04
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--miss="):
			miss = float(x.trim_prefix("--miss="))
	GameState.add_item("consumable.ember_draught", 4)
	var drunk := 0
	var last_bout := 0
	var t := now()
	var res := {}
	var phases := {}
	var states := {}
	var shots := {}
	var last_id := ""
	var q_until := 0.0
	var finals := 0
	var far_out := 0.0
	var worst_y := 0.0
	var hop := 0.0
	var limit := 200.0
	while now() - t < limit:
		await get_tree().physics_frame
		track_damage()
		if game.player_dead or game.boss_ctl == null or game.enemy_dead:
			break
		phases[b.phase] = true
		states[b.state] = float(states.get(b.state, 0.0)) + 1.0 / 60.0
		if b.gait != null and b.state in ["chase", "attack", "recover", "climb", "roar"] and (b._screens("l") or b._screens("r")):
			shots["veil"] = float(shots.get("veil", 0.0)) + 1.0 / 60.0
		if "--timeline" in OS.get_cmdline_user_args() and str(shots.get("tl", "")) != b.state + str(b.bouts):
			shots["tl"] = b.state + str(b.bouts)
			say("TL %d %s %s" % [Engine.get_frames_drawn(), b.state, str(b.a.get("id", "")) if b.state == "attack" else ""])
		if b.get("entering") == true and now() - t < 12.0 and "--show" not in OS.get_cmdline_user_args():
			if now() - t > 1.5:
				await tap(KEY_F)
			continue
		if c.paired.on:
			release_all()
			q_until = 0.0
			if c.clash.on and c.clash.two:      # in its jaws: he holds them open
				await click()
				await _frames(5)
			continue
		if b.ending and b.get("pinned") == false and b.get("pull") != null and is_instance_valid(b.pull) and c.can_execute() == null:
			var to4: Vector3 = (b.pull.end_() - kpos()) * Vector3(1, 0, 1)
			if game.player.is_on_wall():      # round what is in the way, by the middle of the floor
				to4 = to4.normalized() + ((C - kpos()) * Vector3(1, 0, 1)).normalized() * 1.6
			move_dir(to4, true)
			continue
		if b.feel and b.state == "volley" and (b.log_air.has("dive") or b.phase == 3) and miss < 0.3:      # its chain hangs within reach
			var ce: Vector3 = (b.links.end_() - kpos()) * Vector3(1, 0, 1)
			if b._at_chain():
				release_all()
				await tap(KEY_F)
				await _frames(4)
				continue
			elif ce.length() < 12.0 and float(b.t) > 0.5:
				move_dir(ce, true)
				continue
		var e: Vector3 = game.enemy.global_position
		if b.state in ["chase", "attack", "stagger", "recover", "roar"]:
			far_out = maxf(far_out, Vector2(e.x - C.x, e.z - C.z).length())
			if Vector2(e.x - C.x, e.z - C.z).length() > 28.6 and not shots.has("off%d" % b.bouts):
				shots["off%d" % b.bouts] = true
				say("PAST THE RIM %.1f in %s t %.2f %s was %s" % [Vector2(e.x - C.x, e.z - C.z).length(), b.state, b.t, b.a.get("id", ""), str(b.log_air).right(60)])
			if now() - float(shots.get("rim", -9.0)) > 0.9:      # just off the rim it is still coming down
				if absf(e.y - 1.15 - C.y) > 1.2 and not shots.has("up%d" % b.bouts):
					shots["up%d" % b.bouts] = true
					say("OFF THE FLOOR %.1f in %s t %.2f %s, %.1f out" % [e.y - 1.15 - C.y, b.state, b.t, b.a.get("id", ""), Vector2(e.x - C.x, e.z - C.z).length()])
				worst_y = maxf(worst_y, absf(e.y - 1.15 - C.y))
		elif b.state == "climb":
			shots["rim"] = now()
		if c.lock_target == null:
			if now() - t < 3.0:
				look_at_point(e if e.y < 136.0 else Vector3(e.x, 136, e.z))
			c.toggle_lock()
		if shots_dir != "":
			var k: String = b.state + str(b.a.get("id", "")) + (str(b.next) if b.state == "air" else "") + ("P%d" % b.phase if b.state == "roar" else "") + ("END" if b.ending else "")
			var when: float = {"attackbreath": 1.8, "attackstorm": 1.9, "holdbite": 1.0, "hold": 1.0, "attackslam": 1.1, "attackbite": 0.8, "attackclaw": 0.7, "attacktail": 1.05, "attackwing": 0.88, "roarP1": 1.3, "roarP2": 1.3, "roarP3": 1.9, "staggerEND": 1.2, "rise": 1.0, "volley": 1.6, "mark": 0.5, "stagger": 0.8, "airafter": 0.9, "airenter": 2.0}.get(k, 0.6)
			if k in ["attackbreath", "volley"] and not shots.has(k + "b") and float(b.t) > when + 0.5:
				shots[k + "b"] = true
				await shot("warden_" + k + "b")
			if not shots.has(k) and float(b.t) > when:
				shots[k] = true
				await shot("warden_" + k)
		if b.state == "hold" and float(b.t) < 0.02:
			say("SEIZED by %s, phase %d" % [b.hold_by, b.phase])
		if "--seize" in OS.get_cmdline_user_args():      # to look at both holds
			if b.state == "chase" and b.phase == 1 and now() - float(shots.get("sz", 0.0)) > 6.0 and game.player_health > 40.0:
				shots["sz"] = now()
				b._seize("tail" if bool(shots.get("jaws", false)) else "jaws")
				shots["jaws"] = not bool(shots.get("jaws", false))
			if b.state == "hold" and shots_dir != "" and float(b.t) > 0.9 and not shots.has("h1" + b.hold_by):
				shots["h1" + b.hold_by] = true
				await shot("hold_" + b.hold_by)
				say("held at %s, mouth %s, tail %s, push %.2f" % [kpos(), b.rig.mouth, b.rig.tail_tip, c.clash.push])
		if "--breath" in OS.get_cmdline_user_args() and b.state == "chase":
			b.forced = "breath"      # to look at it, from where it would be used
			var in_: Vector3 = (C - e) * Vector3(1, 0, 1)
			game.player.global_position = Vector3(e.x, C.y + 1.0, e.z) + (in_.normalized() if in_.length() > 2.0 else Vector3.RIGHT) * 13.0
		var d := flat_dist_v(e)
		if b.state == "attack":
			var who := "t_" + String(b.a.get("id", ""))
			if last_bout != b.bouts:
				last_bout = b.bouts
				res["n_" + who.substr(2)] = int(res.get("n_" + who.substr(2), 0)) + 1
			states[who] = float(states.get(who, 0.0)) + 1.0 / 60.0
		if q_until > 0.0 and now() > q_until:
			key(KEY_Q, false)
			q_until = 0.0
		# rings and stars first: they do not care what it is doing
		var hold := false
		for q in b.rings:
			var rr: float = (kpos() - (q["c"] as Vector3) * Vector3(1, 0, 1) - Vector3(0, kpos().y, 0)).length()
			if not q["hit"] and float(q["r"]) < rr and rr - float(q["r"]) < 3.2 and now() - hop > 0.7:
				hop = now()
				release_all()
				await tap(KEY_SPACE)
				hold = true
		for s in b.stars:
			var to: Vector3 = s["to"]
			var off := kpos() - to
			off.y = 0.0
			if off.length() < 3.0 and float(s["dur"]) - float(s["t"]) < 0.8:
				move_dir(off if off.length() > 0.2 else Vector3.RIGHT, true)
				hold = true
		if b.get("burns") != null:
			for s in b.burns:
				var off3: Vector3 = (kpos() - (s["p"] as Vector3)) * Vector3(1, 0, 1)
				if off3.length() < 1.35 and float(s["t"]) < 3.4:
					move_dir(off3 if off3.length() > 0.2 else Vector3.RIGHT, true)
					hold = true
		for s in b.storm.due:
			var off2: Vector3 = kpos() - (s["p"] as Vector3)
			off2.y = 0.0
			if off2.length() < 2.7 and float(s["t"]) < 0.75 and int(float(s["t"]) * 1000.0) % 100 >= int(miss * 100.0):
				move_dir(off2 if off2.length() > 0.2 else Vector3.RIGHT, true)
				hold = true
		if b.state in ["mark", "air"] and b.line.size() == 2 and b.next in ["after", "crash", "mark"] and not b.dove and (b.state == "mark" or b.next != "mark"):
			var along: Vector3 = (b.line[1] - b.line[0]).normalized()
			var side: Vector3 = along.cross(Vector3.UP)
			var o: float = (kpos() - (b.line[0] as Vector3)).dot(side)
			if absf(o) < 4.6:
				move_dir(side * (1.0 if o >= 0.0 else -1.0), true)
				hold = true
		if hold:
			continue
		if b.flame_on or b.state == "attack" and String(b.a.get("id", "")) == "breath":
			if b.get("cover") != null and b.gait != null:      # behind a column, when there is one to be had
				var best := {}
				for q in b.cover.cols:
					if q["n"].whole and flat_dist_v(q["p"]) < 10.5 and flat_dist_v(q["p"]) < flat_dist_v(best.get("p", Vector3(9999, 0, 9999))):
						best = q
				if not best.is_empty():
					var m2: Vector3 = b.rig.mouth
					var hide: Vector3 = (best["p"] as Vector3) + (((best["p"] as Vector3) - m2) * Vector3(1, 0, 1)).normalized() * 1.9
					var to2: Vector3 = (hide - kpos()) * Vector3(1, 0, 1)
					if to2.length() > 0.35:
						move_dir(to2, true)
					else:
						release_all()
					continue
			var kx: Vector3 = (kpos() - e) * Vector3(1, 0, 1)
			var away_: float = 1.0 if kx.cross(b.beam).y <= 0.0 else -1.0      # with the sweep, not into it
			move_dir(Vector3.UP.cross(kx).normalized() * away_ * (1.0 if b.flame_on else 0.3) - kx.normalized() * 0.7, true)
			continue
		var th := boss_threat()
		if not th.is_empty() and String(th["id"]) != last_id and float(th["lead"]) < 0.14:
			last_id = String(th["id"])
			if th.has("s") and not b.in_zone(th["s"]):
				continue
			if randf() < miss:
				continue
			if "--show" in OS.get_cmdline_user_args() and last_id.begins_with("bite") and b.get("deeds") != null and int(b.deeds["braced"]) == 0 and game.player_health > 45.0:
				continue      # one of them is let in, for the film
			if th["red"]:
				release_all()
				key(KEY_D if randf() < 0.5 else KEY_A, true)
				await tap(KEY_C)
				await _frames(3)
				release_all()
			else:
				key(KEY_Q, true)
				q_until = now() + 0.3
			continue
		if th.is_empty() or float(th["lead"]) > 1.0:
			last_id = ""
		# shards: fetched between blows, kept for an open mouth
		if b.held_shard != null and (b.open_mouth() or b.charged) and b.state != "roar" and c.atk == "":
			await tap(KEY_F)
			await _wait(0.3)
			continue
		if not ("--show" in OS.get_cmdline_user_args() and b.state != "chase" and b.get("deeds") != null and int(b.deeds["rode"]) == 0) and b.held_shard == null and not b.shards.is_empty() and b.state in ["air", "chase", "volley"] and not b.doomed and miss < 0.3:
			var sp: Vector3 = (b.shards[0]["n"] as Node3D).global_position - kpos()
			sp.y = 0.0
			if b._near_shard() >= 0:
				await tap(KEY_F)
				await _wait(0.1)
				continue
			elif sp.length() < 16.0 and b.state != "chase":
				move_dir(sp, true)
				continue
		if b.gait != null and b.state == "stagger" and not b.ending and float(b.t) < 2.3 and c.can_execute() != null and b.get("wound_side") != null:      # the open place first
			var w3: Vector3 = (b.wound_at()[0] - kpos()) * Vector3(1, 0, 1)
			if w3.length() > 1.9:
				move_dir(w3, true)
			else:
				release_all()
				if c.atk == "":
					await rmb()
			continue
		if c.can_execute() != null:
			finals += 1
			await tap(KEY_F)
			await _wait(0.3)
			continue
		if q_until > 0.0:
			continue
		if game.player_health < (62.0 if "--show" in OS.get_cmdline_user_args() else 45.0) and GameState.item_count("consumable.ember_draught") > 0 and b.state not in ["attack", "mark"] and now() - float(shots.get("sip", 0.0)) > 3.0:
			shots["sip"] = now()
			drunk += 1
			await tap(KEY_H)
		if e.y > C.y + 4.0:
			release_all()
			continue
		if d > 4.2:
			move_dir(e - kpos(), d > 8.0)
		else:
			release_all()
			if c.atk == "" or c.buffered == "":
				if b.state == "stagger" and c.atk == "":
					await rmb()
				else:
					await click()
	release_all()
	for ev in b.event_log:
		if String(ev[1]) in ["strike", "MISSED"]:
			var k: String = ev[0] if ev[1] == "strike" else "MISSED " + ev[0]
			res[k] = int(res.get(k, 0)) + 1
	for k in states:
		states[k] = snappedf(states[k], 0.1)
	say("Warden fight %.0f s, Kael lost %.0f, boss at %.0f, stance breaks %d, finishing blows %d, air %s, farthest out %.1f, height off %.2f" % [now() - t, took, game.enemy_health, c.duel.breaks, finals, str(b.log_air), far_out, worst_y])
	say("draughts %d, bouts %d, miss %.2f, Kael %s" % [drunk, b.bouts, miss, "DEAD" if game.player_dead else "alive"])
	say("outcomes: " + str(res))
	say("states: " + str(states))
	if miss > 0.3:
		check(game.player_dead, "a player who does not read it dies")
		return
	check(phases.has(2) and phases.has(3), "all three phases are reached")
	check(b.log_air.has("dive") and b.log_air.has("stars"), "it dives and it rains stars")
	if b.feel:
		check(b.log_air.has("hauled") or b.log_air.has("crash"), "it is brought down out of the air (%s)" % str(b.log_air))
		say("legs that gave %s" % str(b.hurts))
	check(b.storm.struck > 3 if b != null and b.storm != null else false, "it calls the lightning down (%d bolts, %d hit)" % [b.storm.struck, b.storm.hits])
	check(b.fell, "it breaks on the floor once")
	check(far_out < 28.6 and worst_y < 1.2, "on foot it stays on the Crown floor (%.1f out, %.2f off it)" % [far_out, worst_y])      # the floor ends at 30
	if b.gait != null:
		say("lens: a wing stood before Kael for %.1f s of the fight" % float(shots.get("veil", 0.0)))
		say("crawl: %d steps, %s" % [b.gait.steps, str(b.alive_log)])
		check(float(b.alive_log["idle_max"]) < 1.5, "it is never still for 1.5 s outside an opening (longest %.2f s)" % float(b.alive_log["idle_max"]))
		check(range(1, 4).all(func(q): return int(b.alive_log["near"].get(q, 0)) >= 3), "its jaws come within arm's reach three times or more in each phase (%s)" % str(b.alive_log["near"]))
		check(int(b.alive_log["climbs"]) > 0, "it takes to the rim (%d times)" % int(b.alive_log["climbs"]))
	if b.get("deeds") != null and b.gait != null:
		var cov: Dictionary = b.cover.log if b.cover != null else {}
		say("deeds: %s, columns %s, blows' nearest %s" % [str(b.deeds), str(cov), str(b.blow_gap)])
		check(int(b.deeds["crush"]) > 0 and int(b.deeds["hook"]) > 0, "its claws come down on him from both sides")
		check(int(b.deeds["ripped"]) > 0, "it tears itself up out of an opening")
		check(int(b.deeds["burned"]) > 0, "its breath leaves the floor burning")
		check(int(b.deeds["rode"]) > 0 or not b.log_air.has("hauled"), "he goes up its chain onto its back")
		check(int(b.deeds["pinned"]) == 1 or not game.enemy_dead, "it is pinned before it is ended (%d)" % int(b.deeds["pinned"]))
	check(game.enemy_dead and not game.player_dead, "it can be beaten by a player who reads it")
	check(not str(res).contains("MISSED"), "every animation event arrived")
	await _wait(1.6)
	await shot("warden_dead")
	await _wait(4.2)
	await shot("warden_dead2")
	check(GameState.has_flag("boss.warden.defeated") and game.current_encounter == "", "its death is recorded and the fight is over")
	var key_it := _find_it(game, "warden:keystone")
	check(not key_it.is_empty() and bool(key_it[0].condition.call()), "the keystone is left in the cradle")
	if not key_it.is_empty():
		key_it[0].on_use.call(game)
		check(GameState.has_item("key.a_keystone") and not bool(key_it[0].condition.call()), "and can be taken once")
	check(not bool(its[0].condition.call()), "it cannot be called again")

## One piece of the Rootbound Monarch's fight at a time, as stills: --only=monlab --do=intro|grab|branch|roots|climb|node|kill|sweep|...
func t_monlab() -> void:
	var what := "intro"
	var dir := ""
	var every := 0.2
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--do="):
			what = x.trim_prefix("--do=")
		elif x.begins_with("--stills="):
			dir = x.trim_prefix("--stills=")
		elif x.begins_with("--every="):
			every = float(x.trim_prefix("--every="))
	var c = game.combat
	var F := Vector3(-440, -24, -40)
	var n := [0]
	var snap := func(secs: float, stop: Callable) -> void:
		var t := 0.0
		var next := 0.0
		while t < secs and not stop.call():
			await get_tree().process_frame
			t += get_process_delta_time()
			if t >= next and dir != "":
				next += every
				await RenderingServer.frame_post_draw
				game.render_viewport.get_texture().get_image().save_jpg("%s/%s_%03d_%05.2f.jpg" % [dir, what, n[0], t], 0.85)
				n[0] += 1
	var never := func() -> bool: return false
	for f in ["boss.sentinel.defeated", "zone.vareth.sanctum", "puzzle.v_seals.solved", "vareth.sanctum.descent", "puzzle.v_heartwood.solved"]:
		GameState.set_flag(f)
	if what == "exit":      # out of the basin by the risen roots, with nobody fighting
		GameState.set_flag("boss.monarch.defeated")
		GameState.set_flag("boss.monarch.choice_made")
		game._place_player(Vector3(-446.0, -23.0, -17.5), PI)
		for l_ in game.find_children("*", "Node3D", true, false):
			if "arena_exit_roots" in l_ and l_.arena_exit_roots != null:
				l_.arena_exit_roots.visible = true
				for q_ in l_.arena_exit_roots.find_children("*", "", true, false):
					say("LAB exit %s %s %s" % [q_.name, q_.get_class(), str(q_.global_transform * q_.get_aabb()) if q_ is VisualInstance3D else ""])
		await _wait(2.5)
		lift_dark()
		await snap.call(0.5, never)
		for l_ in game.find_children("*", "Interactable", true, false):
			if l_.global_position.distance_to(kpos()) < 16.0:
				say("LAB inter %s at %s vis %s prompt %s blocked %s" % [l_.get_path().get_concatenated_names().right(40), l_.global_position.snapped(Vector3.ONE * 0.1), l_.is_visible_in_tree(), l_.prompt_text(), l_.is_blocked()])
		for l_ in game.find_children("*", "MeshInstance3D", true, false):
			if (l_.global_transform * l_.get_aabb()).get_center().distance_to(Vector3(-446, -18, -16)) < 7.0 and (l_.global_transform * l_.get_aabb()).size.y > 5.0:
				say("LAB mesh %s %s c %s vis %s" % [String(l_.get_path()).right(60), (l_.global_transform * l_.get_aabb()).size.snapped(Vector3.ONE * 0.1), (l_.global_transform * l_.get_aabb()).get_center().snapped(Vector3.ONE * 0.1), l_.is_visible_in_tree()])
		for x_ in [-3.0, -1.5, 0.0, 1.5, 3.0]:
			var row_ := ""
			for h_ in [1.0, 3.0, 5.0, 7.0, 9.0, 11.0, 13.0]:
				var ray_ := PhysicsRayQueryParameters3D.create(Vector3(-446.0 + x_, -24.0 + h_, -24.0), Vector3(-446.0 + x_, -24.0 + h_, 0.0), 1, [game.player.get_rid()])
				var hit_: Dictionary = game.player.get_world_3d().direct_space_state.intersect_ray(ray_)
				row_ += " %.1f" % hit_["position"].z if not hit_.is_empty() else " -"
			say("LAB wall x %+.1f z:%s" % [x_, row_])
		say("LAB prompt '%s' at %s" % [game.prompt_label.text, kpos()])
		await tap(KEY_F)
		for i_ in 16:
			await snap.call(0.45, never)
			var eye_: Vector3 = game.camera.global_position
			var in_ := []
			for id in RenderingServer.instances_cull_aabb(AABB(eye_ - Vector3.ONE * 0.4, Vector3.ONE * 0.8), game.player.get_world_3d().scenario):
				var n_ := instance_from_id(id) as GeometryInstance3D
				if n_ != null and n_.is_visible_in_tree() and (n_.global_transform * n_.get_aabb()).size.length() < 60.0:
					in_.append(String(n_.get_path()).right(50))
			say("LAB kael %s lens %s len %.1f in %s" % [kpos().snapped(Vector3.ONE * 0.1), eye_.snapped(Vector3.ONE * 0.1), eye_.distance_to(kpos()), in_])
		say("LAB up at %s  lens %s" % [kpos(), game.camera.global_position])
		return
	game._place_player(Vector3(-440, -23, -21), 0.0)
	await _wait(2.5)
	lift_dark()
	if game.current_encounter != "monarch":
		game.start_encounter("monarch")
	await _frames(2)
	var b = game.monarch
	if b == null:
		check(false, "no fight")
		return
	game.player_health = 100.0
	if what == "intro":
		var seen_ := [0.0]
		await snap.call(8.0, func():
			if now() - float(seen_[0]) > 0.7:
				seen_[0] = now()
				var q := PhysicsRayQueryParameters3D.create(b._feet() + Vector3.UP * 0.5, b._feet() + Vector3.DOWN * 3.0, 1)
				var hit: Dictionary = game.player.get_world_3d().direct_space_state.intersect_ray(q)
				say("LAB t %.1f feet %.2f floor %s rig off the floor %.2f sunk %.2f plant %s lock %s" % [b.t, b._feet().y, hit.get("position", "none"), b.rig.off_floor, b.rig.sunk, b.rig.plant, b.rig.floor_at])
			return b.state == "chase" and b.t > 1.0)
		return
	b._met = true
	b.t = 9.0
	b.step = 4
	var t0 := now()
	while b.state != "chase" and now() - t0 < 8.0:
		await _frames(1)
	c.giant.stop()
	c.lock_target = c._legacy
	var stand_ := func(gap: float, side := 0.0) -> void:
		b._cancel_attack()
		b.chain.clear()
		b.state = "chase"
		b.t = 0.0
		b.cooldown = 99.0
		b.first_attack = ""
		b._play("Idle", 0.1)
		game.player_iframes = 0.0
		game.player_health = 100.0
		game.enemy.rotation.y = PI
		b._put(F)
		b.dir = Vector3.BACK
		game._place_player(F + Vector3(side, 1.0, gap), 0.0)
	await stand_.call(6.0)
	match what:
		"tree":      # the fight has backed up against the great trunk
			for a_ in [0.0, 1.2, 2.4, 3.6, 4.8]:
				var hub_: Vector3 = b.TRUNK
				var o_ := Vector3(sin(a_), 0.0, cos(a_))
				b._put(Vector3(hub_.x, F.y, hub_.z) + o_ * 13.0)
				game._place_player(Vector3(hub_.x, F.y + 1.0, hub_.z) + o_ * 6.4, atan2(-o_.x, -o_.z) + PI)
				await snap.call(1.6, never)
				var cp_: Vector3 = game.camera.global_position
				say("LAB behind %.1f kael %s lens %s ground there %.1f" % [a_, kpos(), cp_, game.hf.height_at(cp_.x, cp_.z)])
			say("LAB tree found %s" % str(is_instance_valid(game.clear_view._tree)))
			for n_ in game.find_children("*", "GeometryInstance3D", true, false):
				var gi := n_ as GeometryInstance3D
				var bb: AABB = gi.global_transform * gi.get_aabb()
				if not gi.is_visible_in_tree() or bb.size.length() > 40.0 or bb.size.length() < 0.8 or Vector2(bb.get_center().x - b.TRUNK.x, bb.get_center().z - b.TRUNK.z).length() > 7.5 or bb.position.y > -10.0:
					continue
				var ms_ := [gi.material_override]
				var me_: Mesh = gi.mesh if gi is MeshInstance3D else gi.multimesh.mesh if gi is MultiMeshInstance3D else null
				for q_ in (me_.get_surface_count() if me_ != null else 0):
					ms_.append(me_.surface_get_material(q_))
				for mm in ms_:
					if mm is ShaderMaterial or mm is BaseMaterial3D and (mm.emission_enabled or mm.shading_mode == 0):
						say("LABGLOW %s %s c %s %s" % [String(gi.get_path()).right(60), bb.size.snapped(Vector3.ONE * 0.1), bb.get_center().snapped(Vector3.ONE * 0.1), mm.resource_path if mm is ShaderMaterial and mm.shader == null else (mm.shader.resource_path if mm is ShaderMaterial else "emis %s x%.1f" % [mm.emission, mm.emission_energy_multiplier])])
		"idle":
			await _wait(0.6)
			await snap.call(1.6, never)
		"grab", "branch", "third":
			b.takes = {"grab": 0, "branch": 1, "third": 2}[what]
			await stand_.call(4.6, 1.2)
			await _wait(0.4)
			b.break_stance(3.5)
			c.duel.broken_t = 3.5
			await snap.call(1.1, never)
			say("LAB can execute %s, head %s kael %s" % [c.can_execute() != null, b.fb.at("head"), kpos()])
			c.paired.begin(b.grab_move(), "grabs")
			await snap.call(8.0, func(): return not c.paired.on and b.t > 0.7)
			say("LAB off the mark %s" % [c.paired.off])
		"shift", "shift2":
			await stand_.call(5.0)
			if what == "shift2":      # he is on the far side of Kael from the tree
				b._put(F + Vector3(0, 0, 9.0))
				game._place_player(F + Vector3(0.0, 1.0, 5.0), PI)
				await _wait(0.6)
			b._start_phase_shift()
			await snap.call(7.0, func(): return b.state == "rooted" and b.t > 1.5)
		"roots", "climb", "node":
			b._start_phase_shift()
			t0 = now()
			while b.state != "rooted" and now() - t0 < 8.0:
				await _frames(1)
			for i in 3:
				if b.node == null:
					break
				var at: Vector3 = b.node["at"]
				game.player_health = 100.0
				game._place_player(at + Vector3(0.5, 1.0, 1.9), 0.0)
				c.lock_target = c._legacy
				if what == "roots":
					await snap.call(1.6, never)
					for q in 2:
						await rmb()
						await snap.call(1.2, never)
				else:
					b._node_blow(2)
					await _wait(0.3)
			t0 = now()
			if what == "climb":
				await snap.call(4.0, func(): return b.state == "clinging" and b.t > 0.3)
			while b.state != "clinging" and now() - t0 < 6.0:
				await _frames(1)
			game._place_player(b.LADDER + Vector3(1.0, 1.0, 5.0), 0.0)
			await _wait(1.0)
			say("LAB at the root %s" % b.asks_key())
			if what == "roots":
				return
			await tap(KEY_F)
			if what == "climb":
				await snap.call(8.0, func(): return not c.paired.on and b.t > 0.5)
				say("LAB up at %s off the mark %s" % [kpos(), c.paired.off])
				return
			t0 = now()
			while c.paired.on and now() - t0 < 9.0:
				await _frames(1)
			await _wait(0.4)
			if "--lens" in OS.get_cmdline_user_args():
				say("TRUNK node %s bulb %s kael %s" % [b.NODE, b.trunk_node["bulb"].global_position if b.trunk_node.has("bulb") else "?", kpos()])
				var o_: Vector3 = b.NODE
				for n_ in game.find_children("*", "GeometryInstance3D", true, false):
					var gi := n_ as GeometryInstance3D
					if not gi.is_visible_in_tree(): continue
					var bb: AABB = gi.global_transform * gi.get_aabb()
					if bb.size.y < 9.0 or not bb.grow(1.0).has_point(o_): continue
					var tfs := []
					var me_: Mesh
					if gi is MultiMeshInstance3D:
						me_ = gi.multimesh.mesh
						for i_ in gi.multimesh.instance_count:
							tfs.append(gi.global_transform * gi.multimesh.get_instance_transform(i_))
					elif gi is MeshInstance3D and gi.skin == null:
						me_ = gi.mesh
						tfs.append(gi.global_transform)
					if me_ == null: continue
					var tm: TriangleMesh = null
					for tf: Transform3D in tfs:
						if not (tf * me_.get_aabb()).grow(1.0).has_point(o_): continue
						if tm == null: tm = me_.generate_triangle_mesh()
						if tm == null: break
						var iv := tf.affine_inverse()
						for deg in [0, 20, 40, 60, 80]:
							var wy := Vector3(cos(deg_to_rad(deg)), 0, sin(deg_to_rad(deg)))
							var out_ := ""
							for h_ in [0.1, 0.6, 1.2, 1.8, 3.0]:
								var r_ := tm.intersect_ray(iv * (o_ + wy * 5.0 + Vector3.UP * h_), (iv.basis * -wy).normalized())
								out_ += " %.2f" % ((tf * (r_["position"] as Vector3)) - o_).dot(wy) if not r_.is_empty() else " -"
							say("BARK %s deg %d %s" % [String(gi.get_path()).right(46), deg, out_])
			await click()
			await snap.call(1.2, func(): return c.paired.on)
			await snap.call(9.0, func(): return not c.paired.on and b.state == "chase")
			say("LAB phase %d state %s off the mark %s" % [b.phase, b.state, c.paired.off])
		"hits":
			await stand_.call(3.2)
			for i_ in 6:
				if i_ % 3 == 2:
					await rmb()
				else:
					await click()
				await snap.call(0.7, never)
			say("LAB cuts %d" % c.fx.wounds.cuts.size())
			await snap.call(3.0, never)
		"knee":
			await stand_.call(5.0, 1.4)
			say("FORMAT %s arrays %d bones %d" % [b.pieces.skin.mesh.surface_get_format(0), b.pieces.arrays[Mesh.ARRAY_VERTEX].size(), b.pieces.arrays[Mesh.ARRAY_BONES].size()])
			await snap.call(0.5, never)
			b.state = "yield"
			b._play("Death", 0.0, true, 1.0)
			b.ap.seek(1.24, true)
			b.ap.speed_scale = 0.0
			await snap.call(1.0, never)
			b.pieces.shed_some(3, b.fb, b.dir)
			await snap.call(1.0, never)
			b.phase = 4
			b._grow_crown()
			b.defeated = false
			await snap.call(3.0, never)
		"last", "kill":
			b.phase = 3
			await stand_.call(6.0, 0.8)
			game.enemy_health = game.enemy_max_health * 0.15
			b._start_last()
			if what == "last":
				await snap.call(9.0, func(): return b.state == "doomed" and b.t > 2.2)
				return
			b._kneel()
			await _wait(1.7)
			game._place_player(b._feet() + b.dir * 4.6 + b.dir.cross(Vector3.UP) * 1.6 + Vector3.UP, 0.0)
			game.player_health = 100.0
			await snap.call(1.0, never)
			if "--lens" in OS.get_cmdline_user_args():
				for n_ in game.find_children("*", "GeometryInstance3D", true, false):
					var gi := n_ as GeometryInstance3D
					var ms_ := [gi.material_override]
					if gi is MeshInstance3D and gi.mesh != null:
						for q_ in gi.mesh.get_surface_count():
							ms_.append(gi.get_active_material(q_))
					for mm in ms_:
						if mm is BaseMaterial3D and ((mm as BaseMaterial3D).emission_enabled or mm.shading_mode == 0) and gi.is_visible_in_tree() and gi.global_position.distance_to(b._feet()) < 9.0:
							say("NEAR %s %s at %s" % [gi.get_path(), (gi.global_transform * gi.get_aabb()).size.snappedf(0.01), ((gi.global_transform * gi.get_aabb()).get_center() - b._feet()).snappedf(0.1)])
			say("LAB asks %s" % b.asks_key())
			await tap(KEY_F)
			await snap.call(18.0, func(): return game.enemy_dead and not c.giant.playing())
			say("LAB off the mark %s" % [c.paired.off])
			await snap.call(5.0, never)
		_:
			for hit in 2:
				var far: float = {"boulder": 10.0, "pounce": 9.0, "charge": 11.0, "hunt": 9.0, "descent": 9.0}.get(what, 3.6)
				await stand_.call(far)
				await _wait(0.5)
				game.player_iframes = 0.0
				b.cooldown = 0.0
				b.first_attack = what
				await _frames(3)
				b.cooldown = 9.0
				await snap.call(4.5, func():
					if "--trace" in OS.get_cmdline_user_args() and b.atk != "":
						var h: Array = b._limb3()
						say("TRACE %s %.2f limb %s to him %.2f grip %s fell short %s" % [b.state, b.t, (h[1] - b._feet()).snapped(Vector3.ONE * 0.01), float(b.Body.seg(h[0], h[1], kpos() + Vector3.DOWN * 0.7, kpos() + Vector3.UP * 0.7)[2]), b.pose.hold, b.pose.miss])
					return b.state == "chase" and b.t > 0.4)
				say("LAB %s gaps %s" % [what, b.blow_gap])
				if "--lens" in OS.get_cmdline_user_args():
					var cp: Vector3 = game.camera.global_position
					var seen_ := {}
					for n_ in game.find_children("*", "GeometryInstance3D", true, false):
						var gi := n_ as GeometryInstance3D
						if not gi.is_visible_in_tree(): continue
						var bb: AABB = gi.global_transform * gi.get_aabb()
						if bb.size.length() < 26.0 and bb.grow(0.3).intersects_segment(cp, kpos()):
							say("LENS %s %s %s" % [gi.get_path(), bb.size.snappedf(0.1), gi.get_class()])
				await _wait(1.0)

## One piece of the Astral Warden's fight at a time, as stills: --only=wardlab --do=clips|intro|leg|grab|kill|chain|bite|claw|...
func t_wardlab() -> void:
	var what := "clips"
	var dir := ""
	var every := 0.2
	var arg := ""
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--do="):
			what = x.trim_prefix("--do=")
		elif x.begins_with("--stills="):
			dir = x.trim_prefix("--stills=")
		elif x.begins_with("--every="):
			every = float(x.trim_prefix("--every="))
		elif x.begins_with("--clips="):
			arg = x.trim_prefix("--clips=")
	var c = game.combat
	var C := Vector3(544, 128.1, -10)
	var n := [0]
	var snap := func(secs: float, stop: Callable) -> void:
		var t := 0.0
		var next := 0.0
		while t < secs and not stop.call():
			await get_tree().process_frame
			t += get_process_delta_time()
			if t >= next and dir != "":
				next += every
				await RenderingServer.frame_post_draw
				game.render_viewport.get_texture().get_image().save_jpg("%s/%s_%03d_%05.2f.jpg" % [dir, what, n[0], t], 0.85)
				n[0] += 1
	for f in ["dragon.crown_met", "puzzle.a_crown.solved", "boss.monarch.defeated", "boss.monarch.choice_made"]:
		GameState.set_flag(f)
	game._place_player(C + Vector3(8, 1.2, 0), -PI * 0.5)
	await _wait(1.2)
	lift_dark()
	game.start_encounter("warden")
	await _frames(2)
	var b = game.boss_ctl
	if b == null:
		check(false, "no fight")
		return
	if what == "intro":
		await snap.call(14.0, func(): return b.state == "chase" and b.t > 0.8)
		return
	if what == "clips":
		b.dead = true
		c.giant.stop()
		b._set_feet(C)
		b.face = Vector3.BACK
		b.body_root.rotation = Vector3(0, PI, 0)
		c.giant.shot(90.0, func(_x): return C + Vector3(13.0, 4.5, 13.0), func(_x): return C + Vector3(0, 3.6, 0.5), {"in": 0.01, "out": 0.01, "fov": 56.0})
		for cl in arg.split(","):
			for i in 6:
				b.ap.play(cl, 0.0, 0.0)
				b.ap.seek(b._clip_len(cl) * i / 5.05, true)
				await _frames(3)
				await RenderingServer.frame_post_draw
				game.render_viewport.get_texture().get_image().save_jpg("%s/clips_%03d_%s%.1f.jpg" % [dir, n[0], cl.left(3), b._clip_len(cl) * i / 5.05], 0.85)
				n[0] += 1
		return
	var t0 := now()
	while b.state in ["arrive", "air", "land", "roar"] and now() - t0 < 12.0:
		await tap(KEY_ESCAPE)
		await _wait(0.1)
	c.lock_target = c._legacy
	await _wait(0.5)
	var stand_ := func(gap: float, side := 0.0) -> void:
		c.stun_t = 0.0
		c.act_name = ""
		b._stop_attack()
		b._hush()
		b.state = "chase"
		b.t = 0.0
		b.cooldown = 9.0
		b.seize_cd = 60.0
		b.since_breath = 0.0
		b.air_cd = 60.0
		b.owed = false
		game.player_iframes = 0.0
		game.player_health = 100.0
		b._set_feet(C + Vector3(-3, 0, 0))
		b.face = Vector3.RIGHT
		game._place_player(C + Vector3(-3 + gap, 1.0, side), PI * 0.5)
	match what:
		"grab", "crashgrab":
			await stand_.call(7.0, 2.0)
			await _wait(0.4)
			b.break_stance(3.5)
			c.duel.broken_t = 3.5
			await snap.call(1.0, func(): return false)
			say("LAB can execute: %s, skull %s teeth %s kael %s" % [c.can_execute() != null, b.rig.at["skull"], b.rig.at["teeth"], kpos()])
			c.paired.begin(b.grab_move(), "grabs")
			await snap.call(8.0, func(): return not c.paired.on and b.state == "chase" and b.t > 0.5)
		"kill":
			await stand_.call(7.5, 2.5)
			b.phase = 3
			b.fell = true
			game.enemy_health = 5.0
			game._damage_enemy(50.0, "")
			await snap.call(1.2, func(): return false)
			c.paired.begin(b.kill_move(), "kills")
			await snap.call(16.0, func(): return game.enemy_dead and not c.giant.playing())
			await snap.call(3.0, func(): return false)
		"chain":
			await stand_.call(9.0)
			b.phase = 2
			b._take_off()
			b.passes = 2
			await snap.call(8.0, func(): return b.state == "volley" and b.t > 0.7)
			var e: Vector3 = b.links.end_()
			game._place_player(Vector3(e.x, C.y + 1.0, e.z) + (e - b._feet()).normalized() * Vector3(1, 0, 1) * 1.5, game.player.rotation.y)
			await snap.call(0.4, func(): return false)
			say("LAB at chain %s key %s" % [b._at_chain(), b.asks_key()])
			await tap(KEY_F)
			await snap.call(7.0, func(): return b.state == "stagger" and b.t > 1.2)
		"leg":
			for i in 3:
				await stand_.call(3.4, 0.6)
				await _wait(0.3)
				await click()
				await snap.call(0.7, func(): return false)
			b._buckle("arm_r")
			await snap.call(3.0, func(): return b.state == "chase" and b.t > 0.4)
		"idle":
			await stand_.call(8.0)
			await snap.call(3.0, func(): return false)
		"prowl":      # it is let be, and he stands, then runs
			await stand_.call(9.0)
			b.climb_cd = 60.0
			for i in 8:
				b.cooldown = 60.0
				if i == 5:
					release_all()
				await snap.call(1.0, func(): return false)
			say("LAB steps %d %s dist %.1f" % [b.gait.steps, b.alive_log, b._to_kael().length()])
		"roar":
			await stand_.call(7.5)
			game.enemy_health = game.enemy_max_health * 0.29
			b.phase = 2
			await snap.call(3.8, func(): return false)
		"under":
			await stand_.call(4.2)
			b.climb_cd = 60.0
			b.cooldown = 60.0
			await snap.call(4.0, func(): return false)
		"climb":
			await stand_.call(6.5)
			b._to_rim()
			await snap.call(6.0, func(): return false)
			say("LAB %s state %s" % [b.alive_log, b.state])
		"stag":
			await stand_.call(8.0, 1.0)
			b.break_stance(3.5)
			await snap.call(1.2, func(): return false)
			for i in 3:
				move_dir((b.wound_at()[0] - kpos()) * Vector3(1, 0, 1), false)
				await snap.call(0.5, func(): return false)
				release_all()
				await rmb()
				await snap.call(0.6, func(): return false)
			await snap.call(3.0, func(): return b.state == "chase")
			say("LAB deeds %s" % b.deeds)
		"brace", "bracelose":
			await stand_.call(6.0, 0.6)
			await _wait(0.3)
			b._seize("jaws")
			for i in 16:
				await snap.call(0.16, func(): return false)
				if what == "brace" and c.clash.on:
					await click()
					c.clash.push = maxf(c.clash.push, 0.4) if i < 12 else 0.97
			await snap.call(3.0, func(): return not c.paired.on and b.t > 0.6)
			say("LAB off %s deeds %s" % [c.paired.off, b.deeds])
		"ride":
			await stand_.call(9.0)
			b.phase = 2
			b._play("Stagger", true)
			b.state = "stagger"
			b._open(3.0)
			await _wait(0.8)
			c.paired.begin(b.ride_move(), "grabs")
			await snap.call(9.0, func(): return not c.paired.on)
			say("LAB off %s" % c.paired.off)
		"pin":
			await stand_.call(7.0, 2.5)
			b.phase = 3
			b.fell = true
			b._hang_ring()
			await _wait(1.0)
			b.doomed = true
			await snap.call(1.4, func(): return false)
			var pe: Vector3 = b.pull.end_()
			game._place_player(Vector3(pe.x, C.y + 1.0, pe.z) + b.face * 1.6, game.player.rotation.y)
			await _wait(0.2)
			say("LAB can execute %s chain %s" % [c.can_execute() != null, pe])
			c.paired.begin(b.kill_move(), "kills")
			await snap.call(6.0, func(): return not c.paired.on)
			await snap.call(0.6, func(): return false)
			say("LAB pinned %s off %s" % [b.pinned, c.paired.off])
		"kill2":
			await stand_.call(7.5, 2.5)
			b.phase = 3
			b.fell = true
			b._hang_ring()
			b.pinned = true
			b.doomed = true
			await _wait(1.0)
			c.paired.begin(b.kill_move(), "kills")
			await snap.call(16.0, func(): return game.enemy_dead and not c.giant.playing())
			await snap.call(3.0, func(): return false)
			say("LAB off %s" % c.paired.off)
		"cover":
			await stand_.call(16.0)
			var col: Dictionary = b.cover.cols[0]
			var cp: Vector3 = col["p"]
			b._set_feet(cp + Vector3(-12.0, 0, 0))
			game._place_player(cp + Vector3(2.0, 1.0, 0), PI * 0.5)
			await _wait(0.4)
			for x in b.attacks():
				if x["id"] == "breath":
					b.start(x)
			await snap.call(5.0, func(): return false)
			say("LAB hp %s log %s deeds %s" % [game.player_health, b.event_log.slice(-8), b.deeds])
		_:
			var gap: float = {"bite": 6.0, "claw": 4.0, "slam": 4.5, "pounce": 13.0, "wing": 4.0, "gust": 5.0, "breath": 13.0, "storm": 9.0, "tail": -6.0, "crush": 6.6, "hook": 7.0}.get(what, 5.0)
			for hit in 2:
				await stand_.call(gap)
				await _wait(0.6)
				game.player_iframes = 0.0
				for x in b.attacks():
					if x["id"] == what:
						b.start(x)
				await snap.call(4.5 if what in ["breath", "storm"] else 2.6, func(): return b.state == "chase" and b.t > 0.3 or b.state == "hold" and b.t > 1.4)
				say("LAB %s gap %s log %s" % [what, b.blow_gap, b.event_log.filter(func(q): return q[1] == "strike")])
				if b.state == "hold":
					c.clash.push = 0.97
				await _wait(1.2)
				if what in ["breath", "storm", "slam", "pounce"]:
					break

## The Sentinel, start to finish, by a player who reads it: --only=sentinel --miss=0.1
func t_sentinel() -> void:
	var c = game.combat
	GameState.clear_flag("boss.sentinel.defeated") if GameState.has_method("clear_flag") else GameState.flags.erase("boss.sentinel.defeated")
	var miss := 0.1
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--miss="):
			miss = float(x.trim_prefix("--miss="))
	place(Vector2(1.0, 6.0), 0.0)
	await _wait(0.3)
	if game.current_encounter != "sentinel":
		game.start_encounter("sentinel")
	await _wait(0.3)
	var b = game.sentinel_boss
	check(b != null, "the Sentinel wakes")
	if _dark != null:
		var tw := _dark.create_tween()
		tw.tween_property(_dark.get_child(0), "modulate:a", 0.0, 0.7)
		tw.tween_callback(_dark.queue_free)
	if b == null:
		return
	var t := now()
	while game.cinematic != null and game.cinematic.active and now() - t < 14.0:
		if not OS.get_cmdline_user_args().has("--show"):
			await tap(KEY_ESCAPE)
		await _wait(0.2)
	if OS.get_cmdline_user_args().has("--show"):      # filmed: the entrance is watched
		while b.state == b.INTRO and now() - t < 20.0:
			await get_tree().physics_frame
	# --human: he has eyes and hands. He answers when he judges the blow will land, early or late by a tenth of a second,
	# does not know who is in reach, sometimes takes gold for red or freezes, and swings half as often.
	var human := OS.get_cmdline_user_args().has("--human")
	var lead := 0.13
	if human:
		miss = maxf(miss, 0.2)
		for x in OS.get_cmdline_user_args():      # every run another man
			if x.begins_with("--seed="):
				seed(int(x.trim_prefix("--seed=")))
	GameState.add_item("consumable.ember_draught", 2)
	t = now()
	var phases := {}
	var used := {}
	var took_by := {}
	var shots := {}
	var answered := false
	var far_t := 0.0
	var all_t := 0.0
	var q_until := 0.0
	var sip := 0.0
	var hp: float = game.player_health
	var last_state := -1
	var tale := {}
	var tick_s := -1
	var seen_n := {"all": 0, "helm": 0, "chest": 0, "kael": 0, "in_him": 0, "hidden": 0, "on_him": 0}
	var bad_at := []
	while now() - t < 240.0:
		await get_tree().physics_frame
		track_damage()
		if game.sentinel_boss != null and is_instance_valid(game.enemy) and Engine.get_physics_frames() % 6 == 0:
			_view(seen_n, bad_at, now() - t)
		if game.player_dead or game.enemy_dead or game.current_encounter != "sentinel" or game.sentinel_boss == null:
			break
		phases[b.phase] = true
		if game.player_health < hp - 0.5:
			var k0: String = b.attack if b.state in [b.STRIKE, b.RECOVER] else "blade"
			took_by[k0] = int(took_by.get(k0, 0)) + 1
		hp = game.player_health
		var e: Vector3 = game.enemy.global_position
		all_t += get_physics_process_delta_time()
		far_t += get_physics_process_delta_time() if flat_dist_v(e) > 6.5 else 0.0
		if c.lock_target == null and not human:
			look_at_point(e)
			c.toggle_lock()      # a player keeps a boss locked: the camera is the game's own from here
		if b.state != last_state:
			last_state = b.state
			tale[b.state] = int(tale.get(b.state, 0)) + 1
			if b.state == b.WINDUP:
				answered = randf() < miss
				lead = clampf(randfn(0.16, 0.09), 0.0, 0.45) if human else 0.13
				used[b.attack] = int(used.get(b.attack, 0)) + 1
		if int(now()) != tick_s and int(now()) % 15 == 0:
			tick_s = int(now())
			say("at %d s: phase %d, state %d, health %.0f of %.0f, Kael %.0f" % [tick_s, b.phase, b.state, game.enemy_health, game.enemy_max_health, game.player_health])
		if shots_dir != "":
			var k := "%dP%d%s" % [b.state, b.phase, b.attack]
			if not shots.has(k) and float(b.t) > (0.08 if b.state in [b.STRIKE, b.AIR, b.RECOVER] else 0.5):
				shots[k] = true
				await shot("sen_" + k)
		if q_until > 0.0 and now() > q_until:
			key(KEY_Q, false)
			q_until = 0.0
		if b.state in [b.FINISHER, b.PAIRED, b.INTRO]:
			release_all()
			continue
		if b.state == b.BROKEN:
			if flat_dist_v(e) > 4.0:
				move_dir(e - kpos())
			else:
				release_all()
				key(KEY_F, true)
				await _frames(3)
				key(KEY_F, false)
				await _wait(0.2)
			continue
		if c.clash.on:
			await click()
			continue
		if b.state in [b.RUSH, b.SPIN]:
			used[b.attack] = int(used.get(b.attack, 0)) + 1 if b.t < 0.02 else int(used.get(b.attack, 1))
			if b.state == b.RUSH and b.step == 1 and flat_dist_v(e) < 6.5 and randf() > miss * 4.0 and game.dodge_cooldown <= 0.0:
				release_all()
				key(KEY_D if randf() < 0.5 else KEY_A, true)
				await tap(KEY_C)
				await _frames(3)
				release_all()
			elif b.state == b.SPIN and b.step == 1 and flat_dist_v(e) < 6.0 and q_until <= 0.0:
				key(KEY_Q, true)
				q_until = now() + 0.3
			continue
		if b.state == b.WINDUP and not answered:
			var left: float = b._wind(b.attack) - b.t
			if b.attack == "leap":
				left += 0.46
			if left < lead:
				answered = true
				if not human and not b._in_zone(b.attack):
					continue
				if b.attack in ["stomp", "leap", "reel", "lash", "grab"]:
					release_all()
					key(KEY_D if randf() < 0.5 else KEY_A, true)
					await tap(KEY_C)
					await _frames(3)
					release_all()
				else:
					key(KEY_Q, true)
					q_until = now() + 0.3
				continue
		if q_until > 0.0:
			continue
		var blade := false
		for hb in b.halo_blades:
			if hb["state"] == "aim" and float(hb["t"]) > 0.55 and flat_dist_v(hb["to"]) < 1.8:
				blade = true
		if blade and randf() > miss:
			release_all()
			key(KEY_A if fmod(now(), 4.0) < 2.0 else KEY_D, true)
			continue
		if game.player_health < 45.0 and GameState.item_count("consumable.ember_draught") > 0 and b.state != b.WINDUP and now() - sip > 3.0:
			sip = now()
			await tap(KEY_H)
		if c.can_execute() != null:
			await tap(KEY_F)
			await _wait(0.3)
			continue
		if flat_dist_v(e) > 3.0:
			move_dir(e - kpos(), flat_dist_v(e) > 8.0)
		else:
			release_all()
			if c.atk == "":
				if human and randf() < 0.9 and b.state != b.STAGGER:
					pass      # he looks before he swings
				elif b.state in [b.STAGGER, b.GUARD] or randf() < 0.22:      # a guard is not to be hacked at
					await rmb()
				else:
					await click()
	release_all()
	say("SENTINEL %.0f s, Kael lost %.0f, boss at %.0f, Kael %s, miss %.2f" % [now() - t, took, game.enemy_health, "DEAD" if game.player_dead else "alive", miss])
	say("out of reach %.0f%% of the fight, floor cleared of %d things, human %s" % [100.0 * far_t / maxf(0.1, all_t), b.swept, human])
	say("used: %s  hurt by: %s  states: %s" % [str(used), str(took_by), str(tale)])
	say("VIEW %s | lost at %s" % [str(seen_n), str(bad_at)])
	var near: Array = c.touch_log
	say("FEEL %s | paired %s | blade to body: %d hits, worst %.2f, mean %.2f" % [str(b.feel_log), str(c.paired.stats), near.size(), near.max() if not near.is_empty() else -1.0, near.reduce(func(x, y): return x + y, 0.0) / maxf(1.0, near.size())])
	check(phases.has(3), "all three phases are reached")
	check(used.has("lash") or used.has("reel"), "the chain is used")
	await _wait(1.0)
	await shot("sen_z_dead")
	await _wait(3.0)
	check(GameState.has_flag("boss.sentinel.defeated"), "it falls and it is recorded")
	check(not game.motion_lock, "Kael has his legs back")

## Is this picture any good: his helm, his chest and Kael in it, the lens out of his body, nothing solid across him.
func _view(n: Dictionary, bad: Array, at: float) -> void:
	var b = game.sentinel_boss
	if game.boss_ctl != null:
		if game.boss_ctl.state in ["intro", "paired"] or not game.combat.giant._s.is_empty():
			return
	elif b.state in [b.INTRO, b.PAIRED, b.FINISHER]:
		return
	var cam: Camera3D = game.camera
	var r := Rect2(Vector2.ZERO, Vector2(game.render_viewport.size))
	var e: Vector3 = game.enemy.global_position
	var top: Vector3 = game.combat.giant.top_of(game.enemy) - Vector3.UP * 0.5
	var inn := func(p: Vector3) -> bool: return not cam.is_position_behind(p) and r.has_point(cam.unproject_position(p))
	n["all"] += 1
	var chest: Vector3 = e.lerp(top, 0.7)
	var l0 := cam.global_position
	if inn.call(top): n["helm"] += 1
	if inn.call(chest): n["chest"] += 1
	elif game.boss_ctl != null:
		if bad.size() < 14 and (bad.is_empty() or at - float(bad[-1]) > 1.0): bad.append(snappedf(at, 0.1)); say("LOST %.1f %s/%s gap %.1f" % [at, game.boss_ctl.state, str(game.boss_ctl.a.get("id", "")), flat_dist_v(e)])
	elif bad.size() < 14 and (bad.is_empty() or at - float(bad[-1]) > 1.0): bad.append(snappedf(at, 0.1)); print("LIM dist %.1f cd %.1f len %.1f extra %.1f swing %.0f pan %.0f tilt %.0f gap %.1f eye %.1f lensy %.1f chest %s vs %s" % [game.combat.giant.dist, game.camera_distance, game.cam_len, game._cam_extra_distance(), rad_to_deg(game.combat.giant.swing), rad_to_deg(game.combat.giant.pan), rad_to_deg(game.combat.giant.tilt), flat_dist_v(e), game.combat.giant.eye, l0.y - kpos().y, cam.unproject_position(chest), r.size]); print("LOST %.1f state %d %s t %.2f yaw off %.0f lens %.1f" % [at, b.state, b.attack, b.t, rad_to_deg(wrapf(atan2(kpos().x - e.x, kpos().z - e.z) - game.camera_yaw, -PI, PI)), cam.global_position.distance_to(kpos())])
	if inn.call(kpos()): n["kael"] += 1
	n["gone"] = 0 if inn.call(kpos()) else int(n.get("gone", 0)) + 1
	if int(n["gone"]) % 8 == 2 and OS.get_cmdline_user_args().has("--lost"):
		var gt = game.combat.giant
		var sp := cam.unproject_position(kpos()) / Vector2(game.render_viewport.size)
		say("KLOST at %.2f act %s stun %.1f down %s | on screen %.2f,%.2f behind %s | kael-lens flat %.1f lens up %.1f | len %.1f climb %.1f swing %.0f pan %.0f tilt %.0f | boss gap %.1f beside %.1f" % [at, game.combat.act_name, game.combat.stun_t, gt.downed(), sp.x, sp.y, cam.is_position_behind(kpos()), Vector2(l0.x - kpos().x, l0.z - kpos().z).length(), l0.y - kpos().y, game.cam_len, game.cam_climb, rad_to_deg(gt.swing), rad_to_deg(gt.pan), rad_to_deg(gt.tilt), flat_dist_v(e), gt.beside])
	n["gone_most"] = maxi(int(n.get("gone_most", 0)), int(n["gone"]))
	if Vector2(kpos().x - e.x, kpos().z - e.z).length() < 1.2 and kpos().y > e.y + 0.6: n["on_him"] += 1
	var l := cam.global_position
	if Vector2(l.x - e.x, l.z - e.z).length() < 1.1 and l.y < top.y: n["in_him"] += 1
	var skip: Array[RID] = [game.player.get_rid(), game.enemy.get_rid()]
	skip.append_array(game.clear_view.rids)
	if not game._get_direct_space_state().intersect_ray(PhysicsRayQueryParameters3D.create(l, chest, 1 | 2 | 8, skip)).is_empty(): n["hidden"] += 1

## Any duel on boss_base, fought by the same imperfect player: --only=duel --who=oathbroken|ilyra --miss=0.1
## A blow that would kill, over and over, from the first moment: no boss with a last shape may end before it has put it on.
##   --only=lasthit --who=tyrant|sovereign|memory_warden|hollow_king [--every=frames]
func t_lasthit() -> void:
	var who := "hollow_king"
	var every := 3
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--who="): who = x.trim_prefix("--who=")
		if x.begins_with("--every="): every = int(x.trim_prefix("--every="))
	var spot: Vector3 = {"tyrant": Vector3(0, 37.0, 1178.0), "sovereign": Vector3(0, 14.6, 1938.0), "memory_warden": Vector3(0, 73.2, 2774.0), "hollow_king": Vector3(0, 33.2, 3552.0)}[who]
	game.open_far_at(spot)
	await _wait(0.5)
	GameState.set_flag("cine.meet_%s.seen" % who)
	game._place_player(spot, PI)
	await _wait(0.5)
	if game.current_encounter != who: game.start_encounter(who)
	await _frames(3)
	var b = game.boss_ctl
	var t := now()
	var early := false
	var seen := {}
	while now() - t < 45.0 and is_instance_valid(b) and game.boss_ctl == b and not b.doomed:
		game.player_health = 100.0
		game._damage_enemy(100000.0, "")
		if not is_instance_valid(b) or game.boss_ctl != b: break
		seen[b.phase] = true
		if b.doomed and not b.changed(): early = true
		if who == "sovereign" and not b.bell_down and now() - t > 12.0:      # she goes back to the evening until her bell is down
			check(b.phase == 3 and not b.doomed, "no blow ends her while her bell still rings")
			b.bell_down = true
		await _frames(every)
	check(is_instance_valid(b) and b.doomed, who + " comes to its own ending: %.1f s, phases %s" % [now() - t, seen.keys()])
	check(not early and is_instance_valid(b) and b.changed() and b.phase == 3, who + " has its last shape when it ends: " + (String(b.model_path()).get_file() if is_instance_valid(b) else ""))

func t_duel() -> void:
	var c = game.combat
	var who := "oathbroken"
	var miss := 0.1
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--who="):
			who = x.trim_prefix("--who=")
		if x.begins_with("--miss="):
			miss = float(x.trim_prefix("--miss="))
	var spot: Vector3 = {"oathbroken": Vector3(-38.0, -20.8, 5.0), "ilyra": Vector3(0, -22.8, 5.0), "tyrant": Vector3(0, 37.0, 1178.0), "sovereign": Vector3(0, 14.6, 1938.0), "memory_warden": Vector3(0, 73.2, 2774.0), "hollow_king": Vector3(0, 33.2, 3552.0), "first_kael": Vector3(-136, 153.0, 3254.0)}[who]
	if OS.get_cmdline_user_args().has("--named"):
		GameState.set_flag("lore.d_name")
	if who in ["memory_warden", "hollow_king", "first_kael"]:
		for f in ["ability.echo", "ability.ember_edge", "ability.undertow", "boss.sentinel.defeated", "boss.monarch.defeated", "boss.warden.defeated"]:
			GameState.set_flag(f)
	if spot.z > 600.0:      # the far kingdoms are only there when somebody is
		game.open_far_at(spot)
		await _wait(0.5)
		GameState.set_flag("cine.meet_%s.seen" % who)
	game._place_player(spot, 0.0 if spot.z < 600.0 else PI)
	await _wait(0.5)
	if game.current_encounter != who:
		game.start_encounter(who)
	await _frames(3)
	var b = game.boss_ctl
	lift_dark()
	check(game.current_encounter == who and b != null, who + " fights with a mind of its own")
	if b == null:
		return
	GameState.add_item("consumable.ember_draught", 2)
	var t := now()
	var res := {}
	var phases := {}
	var states := {}
	var shots := {}
	var last_id := ""
	var q_until := 0.0
	var finals := 0
	var drunk := 0
	var sip := 0.0
	var last_bout := 0
	var lost := false
	var gone_out := 0.0
	var seen_n := {"all": 0, "helm": 0, "chest": 0, "kael": 0, "on_him": 0, "in_him": 0, "hidden": 0}
	var bad_at := []
	while now() - t < 220.0:
		await get_tree().physics_frame
		track_damage()
		if game.boss_ctl != null and not game.enemy_dead and not game.player_dead:
			_view(seen_n, bad_at, now() - t)
		if game.player_dead or game.boss_ctl == null or game.enemy_dead:
			break
		phases[b.phase] = true
		states[b.state] = float(states.get(b.state, 0.0)) + 1.0 / 60.0
		if who == "hollow_king" and (b.state == "still" or b.shape == "man" and b.phase == 3 and GameState.has_flag("lore.d_name")):      # one press
			release_all()
			await tap(KEY_F)
			await _frames(20)
			continue
		var e: Vector3 = game.enemy.global_position
		gone_out = maxf(gone_out, absf(e.y - 1.15 - float(game.encounters[who]["spawn"].y)))
		if c.lock_target == null:
			look_at_point(e)
			c.toggle_lock()      # a player keeps a boss locked: the camera is the game's own from here
		if shots_dir != "":
			var k: String = b.state + str(b.a.get("id", "")) + "P%d" % b.phase + ("END" if b.get("ending") == true else "") + ("S" if b.has_method("shielded") and b.shielded() else "")
			if not shots.has(k) and float(b.t) > (0.62 if b.state == "attack" else 0.9 if b.state != "gone" else 0.2):
				shots[k] = true
				await shot(who + "_" + k)
		if last_bout != b.bouts and b.state == "attack":
			last_bout = b.bouts
			var n := "n_" + String(b.a.get("id", ""))
			res[n] = int(res.get(n, 0)) + 1
		var d := flat_dist_v(e)
		if q_until > 0.0 and now() > q_until:
			key(KEY_Q, false)
			q_until = 0.0
		var hold := false
		for h in b.hazards():
			var off: Vector3 = kpos() - (h["pos"] as Vector3)
			off.y = 0.0
			if off.length() < float(h["r"]) + 0.5 and float(h["left"]) > 0.0:
				move_dir(off if off.length() > 0.2 else Vector3.RIGHT, true)
				hold = true
		if hold:
			continue
		var th := boss_threat()
		if b.has_method("threats"):
			for q in b.threats():
				if q.get("still", false) and float(q["lead"]) < 0.55 and float(q["lead"]) > -0.05 and randf() > miss * 0.1:
					release_all()
					hold = true
				elif not q.get("still", false) and (th.is_empty() or float(q["lead"]) < float(th["lead"])):
					th = q
		if hold:
			continue
		if not th.is_empty() and String(th["id"]) != last_id and float(th["lead"]) < 0.14:
			last_id = String(th["id"])
			if th.has("s") and not b.in_zone(th["s"]):
				continue
			if randf() < miss:
				continue
			if th["red"]:
				release_all()
				key(KEY_D if randf() < 0.5 else KEY_A, true)
				await tap(KEY_C)
				await _frames(3)
				release_all()
			else:
				key(KEY_Q, true)
				q_until = now() + 0.3
			continue
		if c.can_execute() != null:
			finals += 1
			await tap(KEY_F)
			await _wait(0.3)
			continue
		if q_until > 0.0:
			continue
		if game.player_health < 45.0 and GameState.item_count("consumable.ember_draught") > 0 and b.state != "attack" and now() - sip > 3.0:
			sip = now()
			drunk += 1
			await tap(KEY_H)
		if String(b.a.get("id", "")) == "riposte" and b.state == "attack" and b.struck.is_empty() and b.open < 0:
			release_all()      # his cut was turned aside: he waits for the answer and meets it
			continue
		var lure: Vector3 = b.lure(kpos()) if b.has_method("lure") else Vector3.INF
		if lure != Vector3.INF and (b.state in ["chase", "ready", "recover", "flinch"] or b.has_method("lure_act")):      # iron too hot to cut: walk him into the water
			if Vector2(lure.x - kpos().x, lure.z - kpos().z).length() > 0.9:
				move_dir(lure - kpos(), true)
			else:
				release_all()
				if b.has_method("lure_act") and b.lure_act() and c.atk == "":
					await click()
			continue
		if d > 2.6:
			move_dir(e - kpos(), d > 7.0)
		else:
			release_all()
			if b.state == "guard":
				if c.atk == "":
					await rmb()
			elif c.atk == "" or c.buffered == "":
				if b.state == "stagger" and c.atk == "":
					await rmb()
				else:
					await click()
	release_all()
	for ev in b.event_log:
		if String(ev[1]) in ["strike", "MISSED"]:
			var k: String = ev[0] if ev[1] == "strike" else "MISSED " + ev[0]
			res[k] = int(res.get(k, 0)) + 1
	for k in states:
		states[k] = snappedf(states[k], 0.1)
	for i in b.event_log.size():
		if String(b.event_log[i][1]) == "MISSED":
			say("DUEL missed: " + str(b.event_log.slice(maxi(0, i - 7), i + 2)))
	say("DUEL view: boss out %.1f %%, Kael out %.1f %%, hidden %.1f %%, longest without Kael %.2f s" % [100.0 - 100.0 * seen_n["chest"] / maxf(1, seen_n["all"]), 100.0 - 100.0 * seen_n["kael"] / maxf(1, seen_n["all"]), 100.0 * seen_n["hidden"] / maxf(1, seen_n["all"]), float(seen_n.get("gone_most", 0)) / 60.0])
	say("DUEL two bodies %s, hands on him %s" % [str(c.paired.stats), str(b.grasp.stats) if b.get("grasp") != null else "-"])
	say("DUEL %s %.0f s, Kael lost %.0f, boss at %.0f, breaks %d, finals %d, draughts %d, miss %.2f, Kael %s, height off %.2f" % [who, now() - t, took, game.enemy_health, c.duel.breaks, finals, drunk, miss, "DEAD" if game.player_dead else "alive", gone_out])
	if b.get("broken") != null:
		say("SPELLS broken %d" % b.broken)
	if b.get("crossed") != null:
		say("SWORDS crossed in the air %d, turned aside %d, meets %s" % [b.crossed, b.met, b.meets.keys()])
	if b.get("log_mind") != null:
		say("MIND " + str(b.log_mind))
	say("outcomes: " + str(res))
	say("states: " + str(states))
	if who == "ilyra":
		say("blades returned %d, unmoved %d, moved %d, let up %d" % [b.returned, b.unmoved, b.moved_hits, b.falls])
	elif who == "tyrant":
		say("quenched %d, skidded %d, struck while he held the names %d, out of breath %d, Kael in the fire %d, names %s" % [b.quenches, b.skids, b.held_blows, b.spent, b.fell, b.guarded])
	elif b.has_method("report"):
		say(b.report())
	else:
		say("echoes %d, ripostes %d" % [b.echoes, b.ripostes])
	check(phases.has(3) or miss > 0.3 or who == "first_kael", "all three phases are reached")
	check(not str(res).contains("MISSED"), "every animation event arrived")
	check(not game.player_dead or miss > 0.3, "it can be survived by a player who reads it")
	await _wait(1.6)
	await shot(who + "_z_after")
	await _wait(3.6)
	if not game.player_dead:
		check((GameState.has_flag(String(game.encounters[who]["flag"])) or who == "first_kael") and game.current_encounter == "", "its end is recorded and the fight is over")
		check(not game.motion_lock or game.dialogue_ui.active, "Kael has his legs back")

func _find_it(n: Node, id: String) -> Array:
	var out := []
	for x in n.find_children("*", "", true, false):
		if x.get("interact_id") == id:
			out.append(x)
	return out

## Every way a push can begin, won and lost, with the real distance between the two weapons while it lasts.
func t_pushlab() -> void:
	var c = game.combat
	await open_gate()
	var b = game.boss_ctl
	check(b != null, "fight open")
	if b == null:
		return
	while b.state == "intro":
		await get_tree().physics_frame
	say("meets: " + str(b.meets))
	check(b.meets.size() >= 2, "it has moments where axe or boot meets the sword")
	var plan: Array = []
	for clip in b.meets:
		plan.append([clip, true])
	plan.append([b.meets.keys()[0], false])
	for pl in plan:
		while b.state != "chase":
			await get_tree().physics_frame
		game.player_health = 100.0
		b.cooldown = 9.0
		game._place_player(b._feet() + b.face * 3.0 + Vector3.UP * 0.95, atan2(b.face.x, b.face.z))
		await _wait(0.5)
		var clip: String = pl[0]
		b._play(clip, true)
		b.ap.seek(float(b.meets[clip]["at"]), true)
		b.meet = b.meets[clip]
		b.state = "lock"
		b.t = 0.0
		c.clash.cd = 0.0
		c.clash.lock(b)
		var t := now()
		var far := 0.0
		var n := 0
		var start: Vector3 = b._feet()
		while c.clash.on and now() - t < 6.0:
			_mash = 0 if not pl[1] else _mash
			await get_tree().physics_frame
			if now() - t > 0.6 and c.clash.on:
				far += float(c.clash.stats.get("touch", 0.0))
				if n % 40 == 0:
					var bl: Vector3 = c._hilt().lerp(c._tip(), 0.5)
					var pt: Vector3 = b.lock_point()
					var rt: Vector3 = b.face.cross(Vector3.UP)
					say("   point %.2f fwd %.2f side %.2f up; blade %.2f fwd %.2f side %.2f up; push %.2f drive %.1f anim %s %.2f" % [(pt - b._feet()).dot(b.face), (pt - b._feet()).dot(rt), pt.y - b._feet().y, (bl - b._feet()).dot(b.face), (bl - b._feet()).dot(rt), bl.y - b._feet().y, c.clash.push, c.clash.drive, b.ap.current_animation, b.ap.current_animation_position])
				n += 1
		var gap := far / maxf(1.0, n)
		say("push on %s (%s): %.1f s, contact off by %.2f m, ground moved %.1f m, then %s" % [clip, "pressed" if pl[1] else "not pressed", now() - t, gap, b._feet().distance_to(start), b.state])
		check(gap < 0.7 and now() - t < 3.6, "%s: weapons touch and it is short" % clip)
		await _wait(0.3)
		check((b.state in ["stuck", "thrown", "stagger"]) == bool(pl[1]), "%s: the right one gives way" % clip)
		await _wait(3.2)

## Thrown into a wall: it costs him, it marks the wall, and he gets up again.
func t_walllab() -> void:
	var c = game.combat
	await open_gate()
	while game.boss_ctl.state == "intro":
		await get_tree().physics_frame
	game.boss_ctl.cooldown = 99.0
	var wall := StaticBody3D.new()
	var ws := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(7, 5, 0.6)
	ws.shape = bx
	wall.add_child(ws)
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = bx.size
	mi.mesh = bm
	mi.material_override = preload("res://scripts/combat/upheaval.gd")._mat(Color("#8f8a82"))
	wall.add_child(mi)
	wall.collision_layer = 1
	game.world_root.add_child(wall)
	wall.add_to_group("fight_piece")
	for i in 2:
		game.boss_ctl.cooldown = 99.0
		game.player_health = 100.0 if i == 0 else 5.0
		var k: Vector3 = kpos()
		wall.global_position = k + Vector3(0, 1.0, 5.0)
		await _wait(0.6)
		var n0: int = c.clash.stats["walls"]
		c.play_action("down")
		c.clash.hurl(Vector3.BACK, 7.0)
		await _wait(0.75)
		check(c.clash.stats["walls"] == n0 + 1, "he meets the wall")
		check(c.act_name == "wall", "and it shows on him")
		check(game.player_health < (100.0 if i == 0 else 5.0) and game.player_health >= 1.0, "it hurts, and does not kill by itself (%.0f)" % game.player_health)
		game.player_iframes = 2.5      # the boss is awake, and may not knock him down again while this is measured
		await _wait(1.8)
		check(c.act_name != "wall" and not c.stunned(), "he is up again (act '%s', stun %.2f, boss %s %s, thrown %d)" % [c.act_name, c.stun_t, game.boss_ctl.state, game.boss_ctl.a.get("id", ""), c.clash.stats["hurls"]])
		check(not game.world_root.find_children("*", "", false, false).is_empty(), "world stands")

## The staged killing of a boss, from the last sliver of health: --who as for the duels, or the Gate-Breaker.
func t_ritelab() -> void:
	var c = game.combat
	await open_gate()
	var b = game.boss_ctl
	while b.state == "intro":
		await get_tree().physics_frame
	b.phase = 3
	game.enemy_health = 4.0
	game._damage_enemy(9.0, "SWORD HIT")
	await _wait(0.4)
	say("state %s, last words %s, rites %d" % [b.state, b.last_words(), b.rites().size()])
	var t := now()
	while c.can_execute() == null and now() - t < 5.0:
		move_dir(b._feet() - kpos())
		await get_tree().physics_frame
	release_all()
	t = now()
	await tap(KEY_F)
	await _frames(3)
	check(c.finisher.on(), "the last blow is a staged one")
	while not game.enemy_dead and now() - t < 9.0:
		await get_tree().physics_frame
	check(game.enemy_dead, "and it kills (%.1f s)" % (now() - t))
	check(c.fx.gore != null and c.fx.gore.marks.size() > 3, "it bleeds")
	await _wait(5.0)
	check(not game.motion_lock and not c.giant.playing(), "Kael has his legs and his eyes back")
	check(GameState.has_flag("boss.gatebreaker.defeated"), "its death is recorded")

## The way into the Oath-Broken's hall, on foot, there and back; and that walking in is what starts the fight.
func t_resthall() -> void:
	game._place_player(Vector3(-19.0, -20.9, 21.0), 0.0)
	await _wait(0.5)
	for p in [Vector3(-19.0, -22, 15.7), Vector3(-26.0, -22, 15.7), Vector3(-31.0, -22, 15.0), Vector3(-38.0, -22, 12.0)]:
		var t := now()
		while flat_dist_v(p) > 0.7 and now() - t < 5.0 and game.current_encounter == "":
			move_dir(p - kpos())
			await get_tree().physics_frame
		release_all()
		say("at %s, wanted %s, encounter '%s'" % [kpos(), p, game.current_encounter])
	if kpos().x > -27.5:
		for z in [14.8, 15.5, 16.2, 16.9, 17.6]:
			for y in [-21.8, -21.0, -20.0]:
				var h: Dictionary = game._get_direct_space_state().intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(-23.5, y, z), Vector3(-31.0, y, z), 0xFFFFFFFF, [game.player.get_rid()]))
				if not h.is_empty():
					var sh = h["collider"].find_children("*", "CollisionShape3D", true, false)
					say("wall at %s: %s at %s, %d shapes, first %s" % [h["position"], h["collider"].get_path(), h["collider"].global_position, sh.size(), str(sh[0].shape.size) if not sh.is_empty() and sh[0].shape is BoxShape3D else ""])
	check(kpos().x < -27.5, "Kael walks from the old room into the hall")
	await _wait(0.4)
	check(game.current_encounter == "oathbroken", "walking in wakes the Oath-Broken")
	check(absf(kpos().y + 21.1) < 0.8, "the floor holds him (%.2f)" % kpos().y)

## How far the Monarch's soles are from the ground that can be seen, whatever it is doing.
func t_soles() -> void:
	game._place_player(Vector3(-440.0, -22.9, -30.0), PI)
	await _wait(1.0)
	if game.current_encounter != "monarch":
		game.start_encounter("monarch")
	await _wait(0.5)
	var m = game.monarch
	var sk: Skeleton3D = m.skel
	var low := {}      # each foot bone: how far the skin reaches under it at rest
	for n in ["foot_l", "foot_r"]:
		var b := sk.find_bone(n)
		var rest := sk.get_bone_global_rest(b).origin
		low[n] = rest.y * sk.global_basis.get_scale().y
	for bn in m.rig._under:
		say("under %s: %d points" % [sk.get_bone_name(bn), m.rig._under[bn].size()])
	say("skeleton scale %s, foot of it %.2f" % [sk.global_basis.get_scale(), sk.global_position.y])
	say("rest height of the ankles %s, capsule %.2f/%.2f" % [low, m.shape.radius, m.shape.height])
	var log_ := {}
	var t := now()
	while now() - t < 45.0:
		game.player_health = game.player_max_health
		game.player_iframes = 1.0
		await get_tree().physics_frame
		if fmod(now() - t, 6.0) < 0.1:
			release_all()
		elif flat_dist_v(m._pos()) > 4.5:
			move_dir(m._pos() - kpos())
		else:
			release_all()
		var g_ := 99.0
		var ys := []
		for n in low:
			var p: Vector3 = sk.global_transform * sk.get_bone_global_pose(sk.find_bone(n)).origin
			var gy: float = game.hf.height_at(p.x, p.z)
			var h: Dictionary = game._get_direct_space_state().intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, p.y + 1.0, p.z), Vector3(p.x, p.y - 5.0, p.z), 1 | 2, [game.player.get_rid(), game.enemy.get_rid()]))
			ys.append(snappedf(h["position"].y if not h.is_empty() else -99.0, 0.01))
			ys.append(snappedf(gy, 0.01))
			g_ = m.rig.off_floor * sk.global_basis.get_scale().y
		var key_: String = m.state + ":" + String(m.ap.current_animation)
		var e: Array = log_.get(key_, [0, 0.0, -99.0, 99.0, 0.0, []])
		e[0] += 1; e[1] += g_; e[2] = maxf(e[2], g_); e[3] = minf(e[3], g_); e[4] = snappedf(game.enemy.global_position.y - 1.15, 0.01); e[5] = ys
		log_[key_] = e
	for k in log_:
		var e: Array = log_[k]
		say("%-26s n %4d  mean %5.2f  max %5.2f  min %5.2f  boss floor %.2f  ground (ray, map) %s" % [k, e[0], e[1] / e[0], e[2], e[3], e[4], e[5]])

func t_bark() -> void:
	game._place_player(Vector3(-440.0, -22.9, -30.0), PI)
	await _wait(1.5)
	# What stands tall in the Monarch's clearing, and whether the camera's view-clearing may thin it.
	var c := Vector3(-440.0, -24.0, -38.0)
	for m in game.find_children("*", "GeometryInstance3D", true, false):
		var gi := m as GeometryInstance3D
		if not gi.is_visible_in_tree() or gi is GPUParticles3D or gi is CPUParticles3D:
			continue
		if gi is MultiMeshInstance3D:
			var mm := (gi as MultiMeshInstance3D).multimesh
			if mm == null or mm.mesh == null:
				continue
			for i in mm.instance_count:
				var bx: AABB = gi.global_transform * mm.get_instance_transform(i) * mm.mesh.get_aabb()
				if bx.size.y > 4.0 and Vector2(bx.get_center().x - c.x, bx.get_center().z - c.z).length() < 23.0:
					say("MULTI %s #%d at %s size %s" % [gi.get_path(), i, bx.get_center().snappedf(0.1), bx.size.snappedf(0.1)])
			continue
		var b: AABB = gi.global_transform * gi.get_aabb()
		if b.size.y > 4.0 and maxf(b.size.x, b.size.z) < 60.0 and Vector2(b.get_center().x - c.x, b.get_center().z - c.z).length() < 26.0:
			say("%s %s at %s size %s" % ["THIN" if maxf(b.size.x, b.size.z) <= 15.0 else "STAY", gi.get_path(), b.get_center().snappedf(0.1), b.size.snappedf(0.1)])

## What stands in a block of rock before a room is cut into it: --box=x0,y0,z0,x1,y1,z1
func t_rock() -> void:
	var b: Array = []
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--box="):
			b = Array(x.trim_prefix("--box=").split_floats(","))
	var lo := Vector3(b[0], b[1], b[2])
	var hi := Vector3(b[3], b[4], b[5])
	var seen := {}
	for n in game.world_root.find_children("*", "VisualInstance3D", true, false):
		var v := n as VisualInstance3D
		if v is Light3D or not v.is_visible_in_tree():
			continue
		var bb: AABB = v.global_transform * v.get_aabb()
		if bb.size.length() < 200.0 and AABB(lo, hi - lo).intersects(bb):
			var key := "%s %s" % [v.get_parent().name, v.name]
			if not seen.has(key):
				seen[key] = true
				say("ROCK %s %s .. %s" % [str(v.get_path()).right(70), bb.position.snappedf(0.1), bb.end.snappedf(0.1)])
	say("ROCK seen %d" % seen.size())
	check(true, "looked")

## What Kael throws: does it find a boss he is not even looking at, and what does it look like.
##   --only=rangelab [--do=arcane|boomerang|wave|storm|gravity|void|sever|grasp] [--stills=<folder>] [--every=0.08]
func t_rangelab() -> void:
	var dir := ""
	var every := 0.08
	var only_one := ""
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--do="):
			only_one = x.trim_prefix("--do=")
		elif x.begins_with("--stills="):
			dir = x.trim_prefix("--stills=")
		elif x.begins_with("--every="):
			every = float(x.trim_prefix("--every="))
	var c = game.combat
	GameState.flags.erase("boss.sentinel.defeated")
	place(Vector2(1.0, 6.0), 0.0)
	await _wait(0.3)
	if game.current_encounter != "sentinel":
		game.start_encounter("sentinel")
	var b = game.sentinel_boss
	var t := now()
	while (b.state == b.INTRO or game.cinematic != null and game.cinematic.active) and now() - t < 14.0:
		await tap(KEY_ESCAPE)
		await _wait(0.1)
	await _wait(0.4)
	check(c.lock_target == c._legacy, "the boss is locked without a key pressed")
	check(b.swept >= 6, "the floor is cleared for the fight (%d)" % b.swept)
	c.toggle_lock()
	await _wait(0.3)
	check(c.lock_target == null, "taking the lock off by hand holds")
	var keys := {"arcane": KEY_T, "boomerang": KEY_G, "wave": KEY_R, "storm": KEY_E, "gravity": KEY_X, "void": KEY_Z, "sever": 0, "grasp": 0}
	var stand := Vector3(1.0, 0.0, 5.0)
	var post := Vector3(1.0, 0.0, -7.0)
	for k in keys:
		if only_one != "" and k != only_one:
			continue
		for turned in ([false] if dir != "" else [false, true]):
			game.player_health = game.player_max_health
			game.enemy_health = game.enemy_max_health
			c.arts.umbra = 100.0
			for q in c.cds:
				c.cds[q] = 0.0
			for q in game.cd:
				game.cd[q] = 0.0
			place(Vector2(stand.x, stand.z), 0.0)
			var hold := func() -> void:
				b.state = b.CHASE
				b.cooldown = 99.0
				b.guard_cd = 9.0
				game.enemy.global_position = Vector3(post.x, game.enemy.global_position.y, post.z)
			hold.call()
			look_at_point(post if not turned else stand * 2.0 - post)
			await _wait(0.4)
			var h0: float = game.enemy_health
			if keys[k] == 0:
				c.arts.cast("void_slash" if k == "sever" else "grasp")
			else:
				await tap(keys[k])
			var s := 0.0
			var next := 0.0
			var i := 0
			while s < 2.7:
				await get_tree().process_frame
				hold.call()
				s += get_process_delta_time()
				if dir != "" and s >= next:
					next += every
					await RenderingServer.frame_post_draw
					game.render_viewport.get_texture().get_image().save_jpg("%s/%s_%03d.jpg" % [dir, k, i], 0.9)
					i += 1
			check(game.enemy_health < h0, "%s reaches him%s (%.0f)" % [k, " with his back to him" if turned else "", h0 - game.enemy_health])
	if dir != "":      # places to look at: --look=name:x,y,z:x,y,z (eye, then what it looks at)
		for x in OS.get_cmdline_user_args():
			if x.begins_with("--look="):
				var w := x.trim_prefix("--look=").split(":")
				var e := w[1].split_floats(",")
				var a := w[2].split_floats(",")
				if game.current_encounter != "":
					game._end_encounter(false)
				game._place_player(Vector3(e[0], e[1] + 1.0, e[2]), 0.0)
				await _wait(1.0)
				var lens := Camera3D.new()
				lens.fov = 62.0
				game.render_viewport.add_child(lens)
				lens.global_position = Vector3(e[0], e[1] + 1.7, e[2])
				lens.look_at(Vector3(a[0], a[1], a[2]))
				lens.current = true
				game.player.visible = false
				await _frames(20)
				await RenderingServer.frame_post_draw
				game.render_viewport.get_texture().get_image().save_jpg("%s/zz_%s.jpg" % [dir, w[0]], 0.92)
				lens.queue_free()
				game.camera.current = true
	var grip = game.get("sword_grip")
	check(grip == null or grip.visible, "he has his sword in his hand again")

## Everything that can be used in the world, and where: --only=places
func t_places() -> void:
	for n in get_tree().get_nodes_in_group("interactables"):
		var it := n as Node3D
		say("PLACE %s | %s | %s | r%.1f" % [it.global_position.snappedf(0.1), it.name, it.prompt_text() if it.has_method("prompt_text") else "", float(it.get("radius"))])
	check(true, "listed")

## Bodies side by side, as they are and in the shadow's ink: --only=bodies --do=ione,halden --stills=<folder>
func t_bodies() -> void:
	var dir := ""
	var ids := []
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--do="):
			ids = Array(x.trim_prefix("--do=").split(","))
		elif x.begins_with("--stills="):
			dir = x.trim_prefix("--stills=")
	await fresh()
	await _wait(0.6)
	game.player.visible = false
	var lens := Camera3D.new()
	lens.fov = 34.0
	game.render_viewport.add_child(lens)
	var o := Vector3(1, game.hf.height_at(1, 0), 0)
	lens.global_position = o + Vector3(0, 1.25, 7.2)
	lens.look_at(o + Vector3(0, 1.05, 0))
	lens.current = true
	for i in ids.size():
		var m = load("res://scripts/world/sanctuary/character_model.gd").spawn(game.world_root, ids[i])
		if m == null:
			say("no body " + ids[i])
			continue
		m.global_position = o + Vector3((i - (ids.size() - 1) * 0.5) * 1.15, 0, 0)
	await _frames(30)
	await RenderingServer.frame_post_draw
	game.render_viewport.get_texture().get_image().save_jpg(dir + "/bodies_%s.jpg" % ids[0], 0.92)
	check(true, "looked")

## His strikes on a foe that stands still, as stills: --only=inklab [--do=l,h,hc,...] --stills=<folder> [--every=0.04]
func t_inklab() -> void:
	var dir := ""
	var every := 0.04
	var ids := ["l1", "l2", "l3", "l4", "h1", "h2", "hc", "rheavy", "hf", "void_slash"]
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--do="):
			ids = Array(x.trim_prefix("--do=").split(","))
		elif x.begins_with("--stills="):
			dir = x.trim_prefix("--stills=")
		elif x.begins_with("--every="):
			every = float(x.trim_prefix("--every="))
	var c = game.combat
	await fresh()
	var f = await dummy("hollowed_knight", 2.2, 200.0)
	game.camera_yaw = 0.35
	await _wait(3.2)
	for id in ids:
		var ahead: Vector3 = c._fwd() * 2.2
		f.body.global_position = Vector3(kpos().x + ahead.x, f.body.global_position.y, kpos().z + ahead.z)
		f.state = "stagger"
		var s := 0.0
		var next := 0.0
		var i := 0
		c._start(id)
		while s < 0.9:
			await get_tree().process_frame
			s += 1.0 / 60.0
			if dir != "" and s >= next:
				next += every
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("%s/%s_%03d.jpg" % [dir, id, i], 0.9)
				i += 1
		c._end_attack()
		check(c.ink._live.size() <= c.ink.POOL, "%s: strokes stay within the pool (%d)" % [id, c.ink._live.size()])
		await _wait(0.5)

## One piece of the Sentinel at a time, as stills: --only=sentlab --do=intro|grab|kill|parry|tells|hits [--stills=<folder>] [--every=0.2]
## One piece of the Oath-Broken's fight at a time, as stills: --only=oblab --do=clips|intro|tells|...
func t_oblab() -> void:
	var what := "clips"
	var dir := ""
	var every := 0.2
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--do="):
			what = x.trim_prefix("--do=")
		elif x.begins_with("--stills="):
			dir = x.trim_prefix("--stills=")
		elif x.begins_with("--every="):
			every = float(x.trim_prefix("--every="))
	var c = game.combat
	var n := [0]
	var snap := func(secs: float, stop: Callable) -> void:
		var t := 0.0
		var next := 0.0
		while t < secs and not stop.call():
			await get_tree().process_frame
			t += get_process_delta_time()
			if t >= next and dir != "":
				next += every
				await RenderingServer.frame_post_draw
				game.render_viewport.get_texture().get_image().save_jpg("%s/%s_%03d_%05.2f.jpg" % [dir, what, n[0], t], 0.85)
				n[0] += 1
	game._place_player(Vector3(-38.0, -20.8, 6.0), 0.0)
	await _wait(0.4)
	if game.current_encounter != "oathbroken":
		game.start_encounter("oathbroken")
	await _frames(2)
	var b = game.boss_ctl
	if b == null:
		check(false, "no fight")
		return
	if what == "intro":
		await snap.call(9.0, func(): return b.state == "chase" and b.t > 0.8)
		return
	if what == "clips":
		await _wait(0.2)
		b.dead = true
		if b.taint != null:
			b._worst()
		b.face = Vector3.BACK
		b.body_root.rotation = Vector3(0, PI, 0)
		c.giant.stop()
		var o: Vector3 = b._feet()
		c.giant.shot(90.0, func(_x): return o + Vector3(3.6, 1.5, 1.9), func(_x): return o + Vector3(0, 0.95, 0.2), {"in": 0.01, "out": 0.01, "fov": 44.0})
		var which := "DxIdle,Kneel,Stagger,DxGut,DxReel,DxDie,DxHitB"
		for x in OS.get_cmdline_user_args():
			if x.begins_with("--clips="):
				which = x.trim_prefix("--clips=")
		for cl in which.split(","):
			if not b.has_clip(cl):
				say("LAB no clip " + cl)
				continue
			for i in 8:
				b.ap.play(cl, 0.0, 0.0)
				b.ap.seek(b._clip_len(cl) * i / 7.6, true)
				await _frames(3)
				await RenderingServer.frame_post_draw
				game.render_viewport.get_texture().get_image().save_jpg("%s/clips_%03d_%s%.1f.jpg" % [dir, n[0], cl.right(3), b._clip_len(cl) * i / 7.6], 0.85)
				n[0] += 1
		return
	lift_dark()
	var t0 := now()
	while b.state in ["kneel", "intro", "roar"] and now() - t0 < 12.0:
		await tap(KEY_ESCAPE)
		await _wait(0.1)
	c.lock_target = c._legacy
	await _wait(0.6)
	var stand_ := func(gap: float, z := 3.5) -> void:
		c.stun_t = 0.0
		c.act_name = ""
		b.state = "chase"
		b.cooldown = 9.0
		b.chain = []
		b.fb.slack()
		game.player_iframes = 0.0
		game.player_health = 100.0
		game.enemy.global_position = Vector3(-38.5, -20.85, z)
		b.face = Vector3.BACK
		game._place_player(Vector3(-38.5, -21.05, z + gap), 0.0)
	match what:
		"views":      # the last long look at him, from every part of the hall and every side
			b.state = "sleep"
			var bad: Array[String] = []
			var spots := 0
			for x in [-7.0, -3.5, 0.0, 3.5, 7.0]:
				for z in [-6.9, -3.5, 0.0, 3.5, 7.0, 10.0]:
					for turn in 6:
						var at := Vector3(-38.5 + x, -22.0, 5.0 + z)
						var kp: Vector3 = b._in_room(at + Vector3.BACK.rotated(Vector3.UP, TAU * turn / 6.0) * 1.9)
						if Vector2(kp.x - at.x, kp.z - at.z).length() < 1.0:
							continue
						game.enemy.global_position = at + Vector3.UP * 1.18
						game.player.global_position = kp + Vector3.UP * 0.93
						await get_tree().physics_frame
						b.state = "paired"
						var d: Dictionary = b.kill_move()
						spots += 1
						var least := 99.0
						for i in 12:
							var tt: float = float(d["secs"]) - 3.4 * i / 11.0
							var e: Vector3 = d["eye"].call(tt)
							var l: Vector3 = d["look"].call(tt)
							var skip: Array[RID] = [game.player.get_rid(), game.enemy.get_rid()]
							skip.append_array(game.clear_view.rids)
							var h: Dictionary = game._get_direct_space_state().intersect_ray(PhysicsRayQueryParameters3D.create(l, e, 1 | 2 | 8, skip))
							least = minf(least, l.distance_to(e if h.is_empty() else h["position"]))
						if least < 2.4:
							bad.append("%.1f,%.1f/%d: %.1f m" % [x, z, turn, least])
			b.ending = false
			say("LAB %d places, too close in %d: %s" % [spots, bad.size(), ", ".join(bad.slice(0, 14))])
			check(bad.is_empty(), "the last look has room everywhere in the hall")
		"grab":
			await stand_.call(1.9)
			await _wait(0.4)
			b.break_stance(3.5)
			c.duel.broken_t = 3.5
			await snap.call(1.2, func(): return false)
			c.paired.begin(b.grab_move(), "grabs")
			await snap.call(7.0, func(): return not c.paired.on and b.state == "chase" and b.t > 0.5)
		"kill":
			await stand_.call(2.4)
			await _wait(0.4)
			b.phase = 3
			game._damage_enemy(9999.0, "")
			await snap.call(1.6, func(): return false)
			check(b.ending, "he goes to his knees first")
			c.paired.begin(b.kill_move(), "kills")
			await snap.call(17.0, func(): return not c.paired.on and n[0] > 20)
			await snap.call(1.2, func(): return false)
			check(game.enemy_dead, "he is dead")
			check(not game.motion_lock, "Kael has his legs back")
		"lockwin", "locklose":
			await stand_.call(1.7)
			await _wait(0.4)
			c.clash.cd = 0.0
			b._bind()
			var press_ := func(): return not c.clash.on
			var t1 := [0.0]
			await snap.call(4.6, func():
				t1[0] += 1
				if what == "lockwin" and int(t1[0]) % 14 == 0:
					c.clash.press()
				return false)
		"tells", "parry", "hits", "stand", "echo", "gone":
			var list: Array = {"tells": ["cut", "rise", "step", "long", "chain", "turn", "kick", "lunge", "leap"], "parry": ["cut", "long"], "hits": ["l1", "l2", "h1"], "stand": ["-"], "echo": ["cut", "long"], "gone": ["-"]}[what]
			for x in OS.get_cmdline_user_args():
				if x.begins_with("--move="):
					list = [x.trim_prefix("--move=")]
			for id in list:
				await stand_.call(2.5 if what != "hits" else 2.0)
				await _wait(0.45)
				match what:
					"stand":
						await snap.call(2.4, func(): return false)
					"gone":
						b.phase = 3
						b.state = "gone"
						b.t = 0.0
						await snap.call(3.0, func(): return false)
					"hits":
						b.parry_left = 0
						b.cuts = 0
						b.weights = 0
						c._start(id)
						await snap.call(1.0, func(): return false)
					_:
						if what == "echo":
							b.phase = 2
							b.force_echo = true
						b._named(id)
						b.feint = false
						b.chain = []
						if what == "parry":
							while b.lead() > 0.10 and b.lead() < 8.0:
								await get_tree().physics_frame
							key(KEY_Q, true)
							await snap.call(1.3, func(): return false)
							key(KEY_Q, false)
						else:
							game.player_iframes = 0.0
							await snap.call(3.2, func(): return b.state == "chase" and b.echo_at.is_empty())
	say("LAB %s: %s off %s touch %s gaps %s log %s slid %.2f in %.1f s" % [what, str(c.paired.stats), str(c.paired.off), str(c.touch_log), str(b.blow_gap), str(b.fb.log), b.pose.slid if is_instance_valid(b.pose) else 0.0, b.pose.stood if is_instance_valid(b.pose) else 0.0])

## One piece of Guardian Ilyra's trial at a time, as stills: --only=illab --do=clips|intro|grab|yield|tells|parry|hits|guard|glide|bell|spells
func t_illab() -> void:
	var what := "clips"
	var dir := ""
	var every := 0.2
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--do="):
			what = x.trim_prefix("--do=")
		elif x.begins_with("--stills="):
			dir = x.trim_prefix("--stills=")
		elif x.begins_with("--every="):
			every = float(x.trim_prefix("--every="))
	var c = game.combat
	var n := [0]
	var snap := func(secs: float, stop: Callable) -> void:
		var t := 0.0
		var next := 0.0
		while t < secs and not stop.call():
			await get_tree().process_frame
			t += get_process_delta_time()
			if t >= next and dir != "":
				next += every
				await RenderingServer.frame_post_draw
				game.render_viewport.get_texture().get_image().save_jpg("%s/%s_%03d_%05.2f.jpg" % [dir, what, n[0], t], 0.85)
				n[0] += 1
	game._place_player(Vector3(0, -22.8, 5.0), 0.0)
	await _wait(0.4)
	if game.current_encounter != "ilyra":
		game.start_encounter("ilyra")
	await _frames(2)
	var b = game.boss_ctl
	if b == null:
		check(false, "no fight")
		return
	if what == "intro":
		await snap.call(9.0, func(): return b.state == "chase" and b.t > 0.8)
		return
	if what == "clips":
		await _wait(0.2)
		b.dead = true
		b._free_hands()
		b.pose.let_go()
		b.fb.slack()
		b.pose.lean = Vector3.ZERO
		b.pose.hips = Vector3.ZERO
		b.pose.blade_w = 0.0
		if not "--plain" in OS.get_cmdline_user_args():
			b.pose.tall = 1.0
			b.pose.both = 1.0
		game.player.visible = false
		await _wait(0.8)
		b.face = Vector3.BACK
		b.body_root.rotation = Vector3(0, PI, 0)
		c.giant.stop()
		var o: Vector3 = b._feet()
		c.giant.shot(90.0, func(_x): return o + Vector3(2.7, 1.5, 1.6), func(_x): return o + Vector3(0, 1.15, 0.2), {"in": 0.01, "out": 0.01, "fov": 50.0})
		var which := "DxIdle"
		for x in OS.get_cmdline_user_args():
			if x.begins_with("--clips="):
				which = x.trim_prefix("--clips=")
		for cl in which.split(","):
			if not b.has_clip(cl):
				say("LAB no clip " + cl)
				continue
			for i in 8:
				b.ap.play(cl, 0.0, 0.0)
				b.ap.seek(b._clip_len(cl) * i / 7.6, true)
				await _frames(3)
				await RenderingServer.frame_post_draw
				game.render_viewport.get_texture().get_image().save_jpg("%s/clips_%03d_%s%.1f.jpg" % [dir, n[0], cl.right(3), b._clip_len(cl) * i / 7.6], 0.85)
				n[0] += 1
		return
	lift_dark()
	var t0 := now()
	while b.state in ["greet", "intro", "roar"] and now() - t0 < 12.0:
		await tap(KEY_ESCAPE)
		await _wait(0.1)
	c.lock_target = c._legacy
	await _wait(0.6)
	var stand_ := func(gap: float, z := 1.5) -> void:
		c.stun_t = 0.0
		c.act_name = ""
		b.state = "chase"
		b.cooldown = 9.0
		b.wheel_cd = 9.0
		b.fb.slack()
		game.player_iframes = 0.0
		game.player_health = 100.0
		game.enemy.global_position = Vector3(0.0, -22.82, z)
		b.face = Vector3.BACK
		game._place_player(Vector3(0.0, -23.05, z + gap), 0.0)
	match what:
		"grab":
			await stand_.call(2.4)
			await _wait(0.4)
			b.break_stance(3.5)
			c.duel.broken_t = 3.5
			await snap.call(1.2, func(): return false)
			c.paired.begin(b.grab_move(), "grabs")
			await snap.call(8.0, func(): return not c.paired.on and b.state == "chase" and b.t > 0.5)
		"yield", "yieldgrab":
			await stand_.call(2.4)
			b.phase = 3
			b.belled = true
			if what == "yield":
				b._open_fan()
				await _wait(0.5)
				b.wards = 0
				game._damage_enemy(9999.0, "")
			else:
				game.enemy_health = game.enemy_max_health * 0.33
				b.break_stance(3.5)
				c.duel.broken_t = 3.5
				await _wait(0.4)
				c.paired.begin(b.grab_move(), "grabs")
			await snap.call(18.0, func(): return game.dialogue_ui.active)
			await snap.call(2.6, func(): return false)
			say("LAB hands short by " + str(b.pose.miss if is_instance_valid(b.pose) else {}))
			check(game.dialogue_ui.active, "she speaks")
			check(not game.enemy_dead or game.current_encounter == "", "nobody dies")
		"vow":
			await stand_.call(4.0)
			for hp in [0.70, 0.36]:
				game.enemy_health = game.enemy_max_health * hp
				await snap.call(3.0, func(): return false)
				await _wait(1.0)
		"down":      # flung at the edge of the hall, with nowhere for the lens to go
			for at in [Vector3(6.4, -23.0, 1.5), Vector3(-6.8, -23.0, 3.0)]:
				await stand_.call(3.0)
				b._clear_spells()
				game.enemy.global_position = Vector3(at.x * 0.45, game.enemy.global_position.y, at.z)
				game.player.global_position = Vector3(at.x, game.player.global_position.y, at.z)
				b.state = "stuck"
				await _wait(0.6)
				b._clear_spells()
				c.stun_t = 0.0
				var away_: Vector3 = Vector3(at.x, 0, 0).normalized()
				game.combat.play_action("fallen")
				game.combat.stun_t = float(game.combat.act_def["dur"]) - 0.25
				game.combat.clash.hurl(away_, 6.0)
				await snap.call(1.8, func(): return false)
				await _wait(1.5)
		"glide":
			await stand_.call(2.4)
			var from_: Vector3 = b._feet()
			b._glide()
			await snap.call(0.46, func(): return false)
			say("LAB glided %.2f m, state %s" % [from_.distance_to(b._feet()), b.state])
			await snap.call(0.9, func(): return false)
		"stand", "fan":
			await stand_.call(3.0)
			if what == "fan":
				b.phase = 2
				b._open_fan()
			await snap.call(2.4, func(): return false)
		"tells", "parry", "hits", "guard", "bell", "spells":
			var list: Array = {"tells": ["form", "arc", "reap", "seven"], "parry": ["form", "arc"], "hits": ["l1", "l2", "h1"], "guard": ["l1", "l2", "l1"], "bell": ["bell"], "spells": ["fall", "wave", "lance"]}[what]
			for x in OS.get_cmdline_user_args():
				if x.begins_with("--move="):
					list = [x.trim_prefix("--move=")]
			for id in list:
				await stand_.call(3.0 if what in ["tells", "parry"] else 2.2 if what in ["hits", "guard"] else 5.0)
				await _wait(0.45)
				match what:
					"hits", "guard":
						b.wards = 0 if what == "hits" else 3
						c._start(id)
						await snap.call(1.0, func(): return false)
					_:
						b.phase = 3 if what in ["bell", "spells"] else b.phase
						b.belled = true
						for x in b.attacks():
							if x["id"] == id:
								b.start(x)
						if what == "parry":
							while b.lead() > 0.10 and b.lead() < 8.0:
								await get_tree().physics_frame
							key(KEY_Q, true)
							await snap.call(1.3, func(): return false)
							key(KEY_Q, false)
						else:
							game.player_iframes = 0.0
							await snap.call(4.6, func(): return b.state == "chase" and b.bells.is_empty() and b.marks.is_empty() and b.waves.is_empty())
	say("LAB %s: %s off %s touch %s gaps %s log %s slid %.2f in %.1f s" % [what, str(c.paired.stats), str(c.paired.off), str(c.touch_log), str(b.blow_gap), str(b.fb.log) if b.fb != null else "", b.pose.slid if is_instance_valid(b.pose) else 0.0, b.pose.stood if is_instance_valid(b.pose) else 0.0])

## One piece of a boss_base fight at a time, as stills: --only=gblab --do=yard|walk|intro|...
func t_gblab() -> void:
	var what := "yard"
	var dir := ""
	var every := 0.2
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--do="):
			what = x.trim_prefix("--do=")
		elif x.begins_with("--stills="):
			dir = x.trim_prefix("--stills=")
		elif x.begins_with("--every="):
			every = float(x.trim_prefix("--every="))
	var c = game.combat
	var n := [0]
	var snap := func(secs: float, stop: Callable) -> void:
		var t := 0.0
		var next := 0.0
		while t < secs and not stop.call():
			await get_tree().process_frame
			t += get_process_delta_time()
			if t >= next and dir != "":
				next += every
				await RenderingServer.frame_post_draw
				game.render_viewport.get_texture().get_image().save_jpg("%s/%s_%03d_%05.2f.jpg" % [dir, what, n[0], t], 0.85)
				n[0] += 1
	if what == "yard":
		place(Vector2(-37, -2), PI * 0.5)
		await _wait(0.5)
		c.giant.g = game
		for v in [[Vector3(-46, 48, -1.9), Vector3(-46, 0, -2)], [Vector3(-34, 7, -2), Vector3(-50, 1, -2)], [Vector3(-46, 7, 12), Vector3(-46, 1, -6)], [Vector3(-62, 7, -2), Vector3(-44, 1, -2)], [Vector3(-46, 7, -16), Vector3(-46, 1, 4)]]:
			c.giant.shot(1.2, func(_x): return v[0], func(_x): return v[1], {"in": 0.01, "out": 0.01, "fov": 60.0})
			await _wait(0.5)
			await RenderingServer.frame_post_draw
			game.render_viewport.get_texture().get_image().save_jpg("%s/yard_%03d_00.00.jpg" % [dir, n[0]], 0.9)
			n[0] += 1
			await _wait(0.8)
		var sp: PhysicsDirectSpaceState3D = game._get_direct_space_state()
		for z in range(-26, 24, 2):      # what stands there, seen from above at the height of a man
			var row := ""
			for x in range(-74, -20, 2):
				var y: float = game.kit.gy(x, z)
				var sh := SphereShape3D.new()
				sh.radius = 0.8
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = sh
				q.transform.origin = Vector3(x, y + 1.6, z)
				q.collision_mask = 1
				row += "#" if not sp.intersect_shape(q, 1).is_empty() else "%d" % clampi(roundi(y + 4.0), 0, 9)
			say("YARD z %3d %s" % [z, row])
		return
	if what == "intro":
		place(Vector2(-39.0, -2), PI * 0.5)
		await _wait(0.4)
		if game.current_encounter == "":
			game.start_encounter("gatebreaker")
		await snap.call(6.6, func(): return false)
		return
	await open_gate()
	var b = game.boss_ctl
	if b == null:
		check(false, "no fight")
		return
	if what in ["grab", "grabfar", "kill", "tells", "hits", "parry", "press", "gait"]:
		var t0 := now()
		while b.state == "intro" and now() - t0 < 12.0:
			await tap(KEY_ESCAPE)
			await _wait(0.1)
		game.player_health = 100.0
		c.lock_target = c._legacy
		await _wait(0.6)
		var stand_ := func(gap: float) -> void:
			c.stun_t = 0.0
			c.act_name = ""
			b.state = "chase"
			b.cooldown = 9.0
			b.fb.slack()
			game.player_iframes = 0.0
			game.player_health = 100.0
			game.enemy.global_position = Vector3(-47.0, game.kit.gy(-47.0, -2.0) + 1.2, -2.0) if what != "grabfar" else Vector3(-55.5, game.kit.gy(-55.5, 4.0) + 1.2, 6.0)
			b.face = Vector3.RIGHT
			var e: Vector3 = game.enemy.global_position
			place(Vector2(e.x + gap, e.z), PI * 0.5)
		match what:
			"grab", "grabfar":
				stand_.call(3.0)
				await _wait(0.5)
				b.break_stance(3.5)
				c.duel.broken_t = 3.5
				await snap.call(0.8, func(): return false)
				c.paired.begin(b.grab_move(), "grabs")
				await snap.call(5.0, func(): return not c.paired.on and b.state == "chase")
			"kill":
				stand_.call(3.0)
				await _wait(0.4)
				b.phase = 3
				game._damage_enemy(9999.0, "")
				await snap.call(1.2, func(): return false)
				check(b.ending, "he goes to his knee first")
				c.paired.begin(b.kill_move(), "kills")
				await snap.call(9.6, func(): return false)
				check(game.enemy_dead, "he is dead")
				check(not game.motion_lock, "Kael has his legs back")
			"tells", "parry", "hits", "press", "gait":
				var list: Array = {"tells": ["sweep", "combo", "jab", "boot", "maul", "slam", "stomp"], "parry": ["sweep", "jab"], "hits": ["l1", "l2", "h1"], "press": ["-"], "gait": ["-"]}[what]
				for x in OS.get_cmdline_user_args():
					if x.begins_with("--move="):
						list = [x.trim_prefix("--move=")]
				for id in list:
					stand_.call(3.6 if what != "hits" else 2.9)
					await _wait(0.45)
					if what == "press":
						stand_.call(8.0)
						c.play_action("down")
						c.stun_t = 1.4
						await snap.call(3.0, func(): return false)
					elif what == "gait":
						stand_.call(12.0)
						await snap.call(3.0, func(): return false)
					elif what == "hits":
						c._start(id)
						await snap.call(0.9, func(): return false)
					else:
						for x in b.attacks():
							if x["id"] == id:
								b.start(x)
						if what == "parry":
							while b.lead() > 0.10 and b.lead() < 8.0:
								await get_tree().physics_frame
							key(KEY_Q, true)
							await snap.call(1.3, func(): return false)
							key(KEY_Q, false)
						else:
							game.player_iframes = 0.0
							await snap.call(3.0, func(): return b.state == "chase")
		say("LAB %s: %s off %s touch %s gaps %s log %s slid %.2f in %.1f s" % [what, str(c.paired.stats), str(c.paired.off), str(c.touch_log), str(b.blow_gap), str(b.fb.log), b.pose.slid if is_instance_valid(b.pose) else 0.0, b.pose.stood if is_instance_valid(b.pose) else 0.0])
		return
	if what == "clips":
		b.dead = true
		var sk: Skeleton3D = b.skel
		var hb := sk.find_bone("hand.R")
		var ax: Vector3 = b._tip.normalized()
		var lo := 0.0
		var wide := 0.0
		for m in b.model.find_children("*", "MeshInstance3D", true, false):
			if m.skin == null:
				continue
			for i in m.skin.get_bind_count():
				if m.skin.get_bind_bone(i) != hb and String(m.skin.get_bind_name(i)) != "hand.R":
					continue
				for su in m.mesh.get_surface_count():
					var arr: Array = m.mesh.surface_get_arrays(su)
					var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
					var bs: PackedInt32Array = arr[Mesh.ARRAY_BONES]
					var ws: PackedFloat32Array = arr[Mesh.ARRAY_WEIGHTS]
					var per := bs.size() / vs.size()
					for v in vs.size():
						for q in per:
							if bs[v * per + q] == i and ws[v * per + q] > 0.9:
								var pp: Vector3 = m.skin.get_bind_pose(i) * vs[v]
								lo = minf(lo, pp.dot(ax))
								wide = maxf(wide, (pp - ax * pp.dot(ax)).length())
		say("AXE tip %s len %.2f butt %.2f wide %.2f" % [b._tip, b._tip.length(), lo, wide])
		b.face = Vector3.BACK
		b.body_root.rotation = Vector3(0, PI, 0)
		var o: Vector3 = b._feet()
		c.giant.shot(90.0, func(_x): return o + Vector3(7.5, 1.9, 2.0), func(_x): return o + Vector3(0, 1.6, 0.4), {"in": 0.01, "out": 0.01, "fov": 42.0})
		var which := "MxIdle,MxFall,MxDying,Death,Stagger,MxReel,MxGut,MxChoke,MxButt,MxFlex"
		for x in OS.get_cmdline_user_args():
			if x.begins_with("--clips="):
				which = x.trim_prefix("--clips=")
		for cl in which.split(","):
			if not b.has_clip(cl):
				say("LAB no clip " + cl)
				continue
			for i in 8:
				b.ap.play(cl, 0.0, 0.0)
				b.ap.seek(b._clip_len(cl) * i / 7.6, true)
				await _frames(3)
				await RenderingServer.frame_post_draw
				game.render_viewport.get_texture().get_image().save_jpg("%s/clips_%03d_%s%.1f.jpg" % [dir, n[0], cl.right(3), b._clip_len(cl) * i / 7.6], 0.85)
				n[0] += 1
		return

func t_sentlab() -> void:
	var what := "kill"
	var dir := ""
	var every := 0.2
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--do="):
			what = x.trim_prefix("--do=")
		elif x.begins_with("--stills="):
			dir = x.trim_prefix("--stills=")
		elif x.begins_with("--every="):
			every = float(x.trim_prefix("--every="))
	GameState.flags.erase("boss.sentinel.defeated")
	if what != "first":
		GameState.set_flag("boss.sentinel.met")
	place(Vector2(1.0, 6.0), 0.0)
	await _wait(0.3)
	if game.current_encounter != "sentinel":
		game.start_encounter("sentinel")
	await _frames(2)
	var b = game.sentinel_boss
	var c = game.combat
	var n := [0]
	var snap := func(secs: float, stop: Callable) -> void:
		var t := 0.0
		var next := 0.0
		while t < secs and not stop.call():
			await get_tree().process_frame
			t += get_process_delta_time()
			if t >= next and dir != "":
				next += every
				await RenderingServer.frame_post_draw
				game.render_viewport.get_texture().get_image().save_jpg("%s/%s_%03d_%05.2f.jpg" % [dir, what, n[0], t], 0.85)
				n[0] += 1
	if what == "first":
		await snap.call(16.0, func(): return b.state != b.INTRO and (game.cinematic == null or not game.cinematic.active))
		return
	if what == "intro":
		while game.cinematic != null and game.cinematic.active:
			await tap(KEY_ESCAPE)
			await _wait(0.1)
		await snap.call(5.4, func(): return false)
		return
	var t0_ := now()
	while (b.state == b.INTRO or game.cinematic != null and game.cinematic.active) and now() - t0_ < 12.0:
		await tap(KEY_ESCAPE)
		await _wait(0.1)
	game.player_health = 100.0
	c.lock_target = c._legacy
	place(Vector2(1.0, -2.0), 0.0)
	await _wait(1.2)
	match what:
		"grab":
			b.break_stance(3.5)
			c.duel.broken_t = 3.5
			await snap.call(0.9, func(): return false)
			c.paired.begin(b.grab_move(), "grabs")
			await snap.call(3.6, func(): return false)
		"kill":
			b.phase = 3
			game.enemy_health = 10.0
			b._enter_broken()
			await snap.call(1.0, func(): return false)
			for bn in ["hips", "spine", "chest", "neck", "head"]:
				var bi: int = b._bi(bn)
				var q: Basis = b.skel.global_basis.orthonormalized() * b.skel.get_bone_global_pose(bi).basis.orthonormalized() * b.skel.get_bone_global_rest(bi).basis.orthonormalized().inverse()
				say("YAW %s -z %.0f +z %.0f" % [bn, rad_to_deg(atan2(q.z.x, q.z.z)), rad_to_deg(atan2(-q.z.x, -q.z.z))])
			var bk: Vector3 = b._torso()["back"]
			say("YAW back by shoulders %.0f, node back %.0f, rest arm.R x %.2f" % [rad_to_deg(atan2(bk.x, bk.z)), rad_to_deg(atan2(game.enemy.global_basis.z.x, game.enemy.global_basis.z.z)), b.skel.get_bone_global_rest(b._bi("upper_arm.R")).origin.x])
			b._start_finisher()
			await snap.call(11.5, func(): return false)
			say("VIEW huge %.2f pitch %.2f len %s off %s" % [c.huge, game.camera_pitch, str(game.get("cam_len")), str(game.player.global_transform.affine_inverse() * game.camera.global_position)])
			check(game.enemy_dead, "he is dead")
			check(not game.motion_lock, "Kael has his legs back")
		"parry", "tells", "hits", "chain":
			var list: Array = {"parry": ["thrust", "overhead"], "tells": ["overhead", "sweep", "stomp", "leap"], "hits": ["l1", "l2", "h1"], "chain": ["lash", "reel", "lash"]}[what]
			if what == "chain":
				b.phase = 3
				b._build_lash()
				await _wait(0.4)
			for a in list:
				b.seq = []
				b.combo_left = 0
				c.stun_t = 0.0
				c.act_name = ""
				place(Vector2(1.0, -2.0), 0.0)
				game.player_iframes = 3.0
				var k := kpos()
				game.enemy.global_position = Vector3(k.x, game.enemy.global_position.y, k.z) + Vector3(0, 0, -4.2 if what != "hits" else -2.9) * (1.9 if a == "lash" else 1.0)
				game._face_direction(Vector3.FORWARD, 0.0, true)
				if what == "parry":
					game.player_iframes = 0.0
				if what == "hits":
					b.state = b.CHASE
					b.cooldown = 9.0
					c._start(a)
					await snap.call(0.9, func(): return false)
				else:
					b._start(a, Vector3.BACK)
					if what == "parry":
						while b.state == b.WINDUP and b._wind(a) - b.t > 0.09:
							await get_tree().physics_frame
						key(KEY_Q, true)
						await snap.call(1.3, func(): return false)
						key(KEY_Q, false)
					else:
						game.player_iframes = 3.0
						get_tree().create_timer(b._wind(a) * 0.8).timeout.connect(func():
							for tn in [b.tele_line, b.tele_wide, b.tele_area]:
								var m = (tn as MeshInstance3D).mesh
								say("TELE %s %s vis %s at %s player %s ramp %s box %s" % [a, tn.name, tn.visible, tn.global_position, game.player.global_position, tn._m.get_shader_parameter("ramp"), m.get_aabb() if m != null else "-"]))
						await snap.call(b._wind(a) + 0.5, func(): return false)
	say("LAB %s: %s off %s touch %s shed %s" % [what, str(c.paired.stats), str(c.paired.off), str(c.touch_log), str(b.feel_log) if b != null else ""])


## Kael's own kit in a fight that uses feel.gd, one rule at a time: --only=kit
func t_kit() -> void:
	var c = game.combat
	var F = c.Feel
	GameState.flags.erase("boss.sentinel.defeated")
	GameState.set_flag("boss.sentinel.met")
	place(Vector2(1.0, 6.0), 0.0)
	await _wait(0.3)
	if game.current_encounter != "sentinel":
		game.start_encounter("sentinel")
	await _frames(2)
	var b = game.sentinel_boss
	var t_ := now()
	while (b.state == b.INTRO or game.cinematic != null and game.cinematic.active) and now() - t_ < 12.0:
		await tap(KEY_ESCAPE)
		await _wait(0.1)
	c.lock_target = c._legacy
	var e: Node3D = game.enemy
	var still := func(gap: float) -> void:      # he stands there, Kael is fresh and faces him
		release_all()
		b._unprop()
		b.state = b.CHASE
		b.cooldown = 99.0
		b.seq = []
		b.combo_left = 0
		game.enemy_health = game.enemy_max_health
		b.poise = 0.0
		c.duel.worn = 0.0
		c.duel.broken_t = 0.0
		if c.atk != "":
			c._end_attack()
		for q in ["stun_t", "chain_t", "guard_break_t", "posture", "last_heavy_t", "down_cd"]:
			c.set(q, 0.0)
		c.last_heavy_t = 9.0
		c.act_name = ""
		c.chain = 0
		c.buffered = ""
		c.since_dodge = 9.0
		c.step_chain = 0
		c.since_press = 9.0
		c._press_paid = true
		c.guard = false
		game.player_iframes = 0.0
		game.player_health = 100.0
		game.push_vel = Vector3.ZERO
		game.dodge_time = 0.0
		place(Vector2(1.0, -3.0), 0.0)
		e.global_position = Vector3(1.0, e.global_position.y, -3.0 - gap)
	# 1. the strings
	await still.call(2.6)
	var seen: Array = []
	var stops := {}
	for i in 4:
		c.on_light()
		var t0k := now()
		while c.atk == "" or (not seen.is_empty() and c.atk == seen[-1]):
			await get_tree().physics_frame
			b.cooldown = 99.0
			b.state = b.CHASE if b.state != b.CHASE and b.state != b.STAGGER else b.state
			if now() - t0k > 1.5: break
		seen.append(c.atk)
		while c.atk == seen[-1] and c.atk_t < float(c.atk_def.get("act", [0, 0])[1]):
			await get_tree().physics_frame
	check(seen == ["l1", "l2", "l3", "l4"], "four lights in a row are four different blows: %s" % str(seen))
	await _wait(0.6)
	await still.call(2.6)
	seen = []
	for i in 2:
		c.on_heavy_press()
		c.on_heavy_release()
		var t1k := now()
		while c.atk == "" or (not seen.is_empty() and c.atk == seen[-1]):
			await get_tree().physics_frame
			if now() - t1k > 1.5: break
		seen.append(c.atk)
	check(seen == ["h1", "h2"], "two heavies in a row: %s" % str(seen))
	var reach_h2 := float(c.atk_def.get("reach", 0.0))
	await still.call(9.0)
	c._start("l3")
	var r3 := float(c.atk_def["reach"])
	c._start("l4")
	check(float(c.atk_def["reach"]) > r3 + 0.4 and reach_h2 > 3.6, "the last blow reaches further: %.1f against %.1f, heavy %.1f" % [float(c.atk_def["reach"]), r3, reach_h2])
	check(F.STOP["last"] > F.STOP["heavy"] and F.PUSH_IN["last"] < F.PUSH_IN["heavy"], "and holds and pushes in more")
	# 2. the buffer
	await still.call(9.0)
	c._start("l1")
	await _frames(1)
	c.on_light()
	await _wait(0.45)
	check(c.atk == "l2" or c.chain >= 1, "a press at the very start of a swing is not lost")
	for early in [0.12, 0.40]:
		await still.call(9.0)
		c.play_action("reel")
		c.stun_t = 0.5
		while c.stun_t > early:
			await get_tree().physics_frame
		c.on_light()
		var came := false
		for i in 40:
			await get_tree().physics_frame
			came = came or c.atk != ""
		say("  buffer: pressed %.2f s before he is free -> %s" % [early, "struck" if came else "nothing"])
		check(came == (early < 0.2) or early > 0.2 and c.REACT_INPUT > 0.0, "a press %.2f s early" % early)
	# 3. what a dodge gets him out of
	for a in ["l1", "h1", "l4"]:
		for part_ in ["wind-up", "cut", "recovery"]:
			while c.travel.on:
				await get_tree().physics_frame
			await still.call(9.0)
			c.since_dodge = 9.0
			c._start(a)
			var act: Array = c.atk_def["act"]
			var at: float = {"wind-up": float(act[0]) * 0.5, "cut": float(act[0]) + 0.01, "recovery": float(act[1]) + 0.03}[part_]
			while c.atk == a and c.atk_t < at:
				await get_tree().physics_frame
			c.step()
			var out: bool = c.atk == "" and c.since_dodge < 0.05
			check(out == (part_ != "cut"), "%s, dodge in the %s: %s" % [a, part_, "out" if out else "held"])
			if part_ == "cut":
				var tw := now()
				while c.since_dodge > 1.0 and now() - tw < 0.5:
					await get_tree().physics_frame
				check(c.since_dodge < 0.1 and now() - tw < 0.25, "%s, and it comes as soon as the cut is through (%.2f s)" % [a, now() - tw])
	# 4. a step and a roll
	var far := {}
	for twice in [false, true]:
		await still.call(9.0)
		await _wait(0.1)
		var p0 := kpos()
		c.step()
		if twice:
			await _wait(0.13)
			c.step()
		await _wait(0.75)
		far[twice] = (kpos() - p0).length()
	check(float(far[false]) > 1.4 and float(far[true]) > 1.4, "a tap goes %.1f m, twice goes %.1f m" % [far[false], far[true]])
	# 5. block and parry
	for d in [[0.17, "parried"], [0.30, "blocked"]]:
		await still.call(3.0)
		key(KEY_Q, true)
		await _wait(d[0])
		var res: String = c.receive_attack(e.global_position, 10.0, {"boss": true})
		check(res == d[1], "guard up %.2f s before the blow: %s" % [d[0], res])
		key(KEY_Q, false)
		await _wait(0.5)
	# 6. he turns to the one he is locked on
	var worst := 0.0
	for a in ["l1", "l3", "h1", "h2"]:
		await still.call(3.5)
		c.lock_target = c._legacy
		game._face_direction(Vector3(1, 0, 0.6).normalized(), 0.0, true)
		c._start(a)
		while c.atk == a and c.atk_t < float(c.atk_def["act"][0]):
			await get_tree().physics_frame
		worst = maxf(worst, rad_to_deg(c._fwd().angle_to(c._flat(e.global_position - kpos()).normalized())))
	check(worst < 12.0, "facing the locked foe when the blade starts to cut: %.0f degrees off at worst" % worst)
	# 7. being hit
	await still.call(3.0)
	c.receive_attack(e.global_position, 8.0, {"boss": true})
	check(c.act_name == "flinch", "a light blow: %s" % c.act_name)
	await still.call(3.0)
	await _wait(0.5)
	game.player_iframes = 0.0
	c.down_cd = 0.0
	c.receive_attack(e.global_position, 20.0, {"boss": true, "heavy": true})
	check(c.act_name == "down", "a heavy one: %s" % c.act_name)
	var td := now()
	while now() - td < 1.0 and not (c.since_dodge < 0.05):
		if c.act_t > F.GET_UP_AFTER:
			c.on_light()
		await get_tree().physics_frame
	check(now() - td < 0.75, "up again %.2f s after it, on one key (left alone: 1.1 s)" % (now() - td))
	# 8. what it is all for
	while c.travel.on:
		await get_tree().physics_frame
	await still.call(3.0)
	c.arts.umbra = 0.0
	c.on_guard(true)
	key(KEY_Q, true)
	await _wait(0.1)
	var why := "atk '%s' press %.2f of %.2f stun %.2f iframes %.2f facing %.2f travel %s dodge %.2f" % [c.atk, c.since_press, c.parry_window, c.stun_t, game.player_iframes, c._fwd().dot(c._flat(e.global_position - kpos()).normalized()), c.travel.on, c.since_dodge]
	why += " -> " + String(c.receive_attack(e.global_position, 10.0, {"boss": true}))
	key(KEY_Q, false)
	c.on_guard(false)
	var from_parry: float = c.arts.umbra
	await _wait(0.8)
	await still.call(2.6)
	c.arts.umbra = 0.0
	c._start("l4")
	await _wait(0.8)
	var from_last: float = c.arts.umbra
	check(from_parry >= 10.0 and from_last >= 14.0, "Umbra: a parry gives %.0f, the blow that ends a string %.0f (%s)" % [from_parry, from_last, why])
	await still.call(3.0)
	c.arts.umbra = 100.0
	c.cds["burst"] = 0.0
	c.arts.cast("burst")
	var hp0: float = game.enemy_health
	await _wait(0.6)
	check(c.arts.umbra < 90.0 and game.enemy_health < hp0, "and Shadow Burst spends it: %.0f left, the Sentinel lost %.0f" % [c.arts.umbra, hp0 - game.enemy_health])

## The two last crowns, hands on: --only=kinglab --who=tyrant|sovereign --do=crit|seize|free|dodge [--stills=<folder>] [--every=0.2]
func t_kinglab() -> void:
	var what := "crit"
	var who := "tyrant"
	var dir := ""
	var every := 0.2
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--do="):
			what = x.trim_prefix("--do=")
		elif x.begins_with("--who="):
			who = x.trim_prefix("--who=")
		elif x.begins_with("--stills="):
			dir = x.trim_prefix("--stills=")
		elif x.begins_with("--every="):
			every = float(x.trim_prefix("--every="))
	var c = game.combat
	var n := [0]
	var snap := func(secs: float, stop: Callable) -> void:
		var t := 0.0
		var next := 0.0
		while t < secs and not stop.call():
			await get_tree().process_frame
			t += get_process_delta_time()
			if t >= next and dir != "":
				next += every
				await RenderingServer.frame_post_draw
				game.render_viewport.get_texture().get_image().save_jpg("%s/%s_%s_%03d_%05.2f.jpg" % [dir, who, what, n[0], t], 0.85)
				n[0] += 1
	var spot: Vector3 = {"tyrant": Vector3(0, 37.0, 1178.0), "sovereign": Vector3(0, 14.6, 1938.0)}[who]
	game.open_far_at(spot)
	await _wait(0.5)
	GameState.set_flag("cine.meet_%s.seen" % who)
	game._place_player(spot, PI)
	await _wait(0.4)
	if game.current_encounter != who:
		game.start_encounter(who)
	await _frames(3)
	var b = game.boss_ctl
	lift_dark()
	var t0 := now()
	while b.state in ["intro", "roar"] and now() - t0 < 12.0:
		await tap(KEY_ESCAPE)
		await _wait(0.1)
	if game.is_paused:      # the last of the taps found nothing to skip
		await tap(KEY_ESCAPE)
	c.lock_target = c._legacy
	for id in ["line_t", "spout_t", "vent_t"]:
		if b.get(id) != null:
			b.set(id, 60.0)
	for step in what.split(","):
		c.stun_t = 0.0
		c.act_name = ""
		b._stop_attack()
		b._unmark()
		b.state = "chase"
		b.cooldown = 9.0
		game.player_iframes = 0.0
		game.player_health = 100.0
		var m: Vector3 = b.mid()
		var up: float = game.enemy.global_position.y
		game.enemy.global_position = Vector3(m.x, up, m.z - 1.0)
		b.face = Vector3.BACK
		game._place_player(Vector3(m.x, b._feet().y + 1.0, m.z + (1.6 if step == "crit" else 2.6)), 0.0)
		await _wait(0.5)
		if step == "crit":
			b.break_stance(3.5)
			c.duel.broken_t = 3.5
			await _wait(0.4)
			c.paired.begin(b.grab_move(), "grabs")
			await snap.call(5.0, func(): return not c.paired.on and b.state != "paired" and b.t > 0.3)
			check(int(c.paired.stats["grabs"]) > 0 and b.state != "paired", "the critical is played through")
		else:
			var hp0: float = game.player_health
			idle_hands = step == "seize"
			for x in b.attacks():
				if x["id"] == "seize":
					b.start(x)
			check(b.state == "reach", "it reaches for him")
			var dodged := [0]
			var took0: int = b.grasp.stats["took"]
			var done := func() -> bool:
				if step == "dodge" and b.state == "reach" and b.t > 0.62 and dodged[0] == 0:
					dodged[0] = 1
					key(KEY_D, true)
					tap(KEY_C)
				return b.state == "chase"
			await snap.call(7.0, done)
			key(KEY_D, false)
			say("LAB %s: %s, health %.0f to %.0f, clash %s" % [step, str(b.grasp.stats), hp0, game.player_health, str(c.clash.stats)])
			match step:
				"seize": check(int(b.grasp.stats["kept"]) > 0 and game.player_health < hp0 - 10.0, "held to the end, it hurts him")
				"free": check(int(b.grasp.stats["broke"]) > 0, "he can break the grip")
				"dodge": check(int(b.grasp.stats["took"]) == took0, "it can be stepped away from")
		await _wait(0.3)
	say("LAB %s %s: %s off %s" % [who, what, str(c.paired.stats), str(c.paired.off)])

# --- Shadow Step: into a foe's shadow, along the ground, out of a corner (shadow_travel.gd) ------------------
func _press_c(hold := 0) -> void:
	if hold != 0: key(hold, true)
	await _frames(1)
	await tap(KEY_C)
	if hold != 0: key(hold, false)

func t_travel() -> void:
	var c = game.combat
	var film := OS.get_cmdline_user_args().has("--film")
	await fresh()
	var f = await dummy("hollowed_knight", 4.5)
	f.face = f.to_kael().normalized()
	var a := kpos()
	var began := [false, false]
	var look := func():
		began[0] = began[0] or c.travel.on
		began[1] = began[1] or float(c.travel.sunk) > 0.9 and c.untouchable()
	get_tree().physics_frame.connect(look)
	await _press_c()
	await _frames(14)
	check(began[0], "C starts it")
	check(began[1], "he is gone, and cannot be touched")
	if not film: await _wait(0.45)
	else: await _wait(1.0)
	var rel: Vector3 = kpos() - f.body.global_position
	check(rel.normalized().dot((a - f.body.global_position).normalized()) < -0.5 and rel.length() < 3.4, "and comes up behind it (%.1f m)" % rel.length())
	check(c._fwd().dot(-Vector3(rel.x, 0, rel.z).normalized()) > 0.8, "facing it")
	check(not c.travel.on and not c.untouchable() and game.kael_body.visible, "and is himself again")
	await fresh()
	f = await dummy("hollowed_knight", 3.0)
	a = kpos()
	await _press_c(KEY_S)
	await _wait(0.7)
	check((kpos() - a).z > 2.5, "with S it runs away from the foe (%.1f m)" % (kpos() - a).z)
	c.since_dodge = 9.0
	await fresh()
	a = kpos()
	await _press_c()
	await _wait(0.7)
	check((kpos() - a).length() > 2.0, "with nobody there it runs ahead (%.1f m)" % (kpos() - a).length())
	# a blow pressed in the dark comes as he does
	await fresh()
	f = await dummy("hollowed_knight", 3.5)
	c.since_dodge = 9.0
	var hits0: int = c.stats["hits"]
	await _press_c()
	await _wait(0.15)
	c.on_light()
	await _wait(0.9)
	check(c.stats["hits"] > hits0, "a blow pressed on the way lands when he is up")
	# leaving at the last moment
	await fresh()
	f = await dummy("thornbound", 2.7)
	var id := ""
	for q in f.T["attacks"]:
		if q.has("hits") and not q.has("leap"):
			id = String(q["id"])
			break
	c.echo_cd = 0.0
	c.since_dodge = 9.0
	var d0: int = c.stats["perfect_dodges"]
	var hp0: float = game.player_health
	await tell(f, id, 0.12)
	await _press_c()
	await _wait(0.7)
	check(c.stats["perfect_dodges"] > d0 and game.player_health >= hp0, "leaving under a blow is a perfect dodge")
	# the Sentinel has him in a corner
	await fresh()
	GameState.flags.erase("boss.sentinel.defeated")
	place(Vector2(1.0, 4.0), 0.0)
	game.start_encounter("sentinel")
	await _wait(0.4)
	var e: Node3D = game.enemy
	var intro := now()
	while (game.motion_lock or now() - intro < 1.5) and now() - intro < 12.0: await _frames(5)
	var stuck := []
	var n := 0
	for s in [Vector2(-7.5, -7.4), Vector2(9.0, -5.9), Vector2(-9.8, -5.4), Vector2(11.8, -5.4), Vector2(-3.9, -11.9), Vector2(5.9, -11.9), Vector2(0.0, 7.6), Vector2(-4.8, -7.3), Vector2(-7.9, 3.2), Vector2(9.6, -2.4)]:
		for hold in [0, KEY_W, KEY_S, KEY_A, KEY_D]:
			release_all()
			c.since_dodge = 9.0
			c.buffered = ""
			c.stun_t = 0.0
			c.act_name = ""
			if c.atk != "": c._end_attack()
			game.player_health = game.player_max_health
			game.sentinel_boss.combo_left = 0
			place(s, 0.0)
			var out: Vector2 = (Vector2(1.0, -3.0) - s).normalized()
			e.global_position = Vector3(s.x + out.x * 1.5, e.global_position.y, s.y + out.y * 1.5)
			game.camera_yaw = atan2(-out.x, -out.y)
			await _frames(2)
			a = kpos()
			var s0: int = c.stats["steps"]
			await _press_c(hold)
			await _wait(0.5)
			if c.stats["steps"] == s0 or c.stunned():
				say("  not counted: %s %s act %s lock %s" % [s, hold, c.act_name, game.motion_lock])
				continue
			n += 1
			var went := Vector2(kpos().x - a.x, kpos().z - a.z).length()
			if c.travel.from.distance_to(c.travel.to) < 1.5 or went < 0.8:      # (he may be walking back already)
				stuck.append("%s %s %.1f m, wanted %.1f to the %s" % [s, hold, went, c.travel.from.distance_to(c.travel.to), "foe" if c.travel.foe != null else "side"])
	check(stuck.is_empty(), "out of every corner: %d of %d tries %s" % [n - stuck.size(), n, str(stuck)])
	# and for somebody who only hammers the key
	var went_n := 0
	c.since_dodge = 9.0
	place(Vector2(-7.5, -7.4), 0.0)
	e.global_position = Vector3(-6.2, e.global_position.y, -6.2)
	var was: int = c.stats["steps"]
	for i in 20:
		await tap(KEY_C)
		await _wait(0.13)
	went_n = int(c.stats["steps"]) - was
	check(went_n >= 3, "hammering C: %d times in 3 s" % went_n)
	say("  travel log %s" % str(c.travel.log))

## A blow turned at the right moment throws its owner open: how long, and what Kael can do with it.
func t_parry() -> void:
	var c = game.combat
	var breaks: bool = c.Feel.parry_breaks()
	for ty in ["hollowed_knight", "thornbound"]:
		await fresh()
		var f = await dummy(ty, 2.0)
		f.hp = f.max_hp
		c.since_press = 0.0
		f._on_parried(true)      # in the middle of its string
		await _frames(2)
		check((f.state in ["stagger", "vulnerable"]) == breaks, "%s, parried in mid-string: %s" % [ty, f.state])
		var t := now()
		while f.state in ["stagger", "vulnerable"] and now() - t < 4.0:
			await get_tree().physics_frame
		check(not breaks or now() - t > 1.3, "open for %.2f s" % (now() - t))
	GameState.flags.erase("boss.sentinel.defeated")
	place(Vector2(1.0, 6.0), 0.0)
	await _wait(0.3)
	if game.current_encounter != "sentinel":
		game.start_encounter("sentinel")
	await _wait(0.3)
	var b = game.sentinel_boss
	var t0 := now()
	while (game.cinematic != null and game.cinematic.active or b.state == b.INTRO or game.motion_lock) and now() - t0 < 25.0:
		await tap(KEY_ESCAPE)
		await _wait(0.2)
	for a in ["slash", "overhead", "sweep", "thrust"]:
		t0 = now()
		while b.state != b.CHASE and now() - t0 < 12.0:
			await get_tree().physics_frame
		game.player_health = game.player_max_health
		game.player_iframes = 0.0
		var e: Vector3 = game.enemy.global_position
		place(Vector2(e.x, e.z + 2.6), PI)
		c.lock_target = c._legacy
		game._face_direction(c._flat(e - kpos()).normalized(), 0.0, true)
		b.attack = a
		b.state = b.STRIKE
		b.strike_dir = c._flat(kpos() - e).normalized()
		c.parry_window = c.PARRY_WINDOW
		c.stun_t = 0.0
		game.player_iframes = 1.0      # nothing of the fight's own before it
		c._start("h1")      # the key goes down in the middle of his own swing
		await _wait(0.12)
		c.on_guard(true)
		game.player_iframes = 0.0
		var hp: float = game.enemy_health
		b.attack = a
		b.state = b.STRIKE
		var why := "atk '%s' press %.2f of %.2f stun %.2f/%.2f facing %.2f act %s travel %s" % [c.atk, c.since_press, c.parry_window, c.stun_t, c.guard_break_t, c._fwd().dot(-b.strike_dir), c.act_name, c.travel.on]
		var res: String = b._strike(a, 12.0, false, true)
		c.on_guard(false)
		check(res == "parried" and (b.state == b.STAGGER) == breaks, "Sentinel's %s parried in mid-string (%s, state %d; %s)" % [a, res, b.state, why])
		if b.state != b.STAGGER:
			b.state = b.CHASE
			b.t = 0.0
			continue
		t0 = now()
		while b.state == b.STAGGER and now() - t0 < 5.0:
			await click()
			await _wait(0.06)
		check(now() - t0 > 1.3, "it stands open for %.2f s, and Kael takes %.0f of its %.0f off it" % [now() - t0, hp - game.enemy_health, game.enemy_max_health])

## The last lesson: it comes when the Sentinel is down, once.
func t_taught() -> void:
	var l = game.hud.get("lessons")
	if l == null:
		l = game.get_meta("lessons") if game.has_meta("lessons") else game.get("lessons")
	check(l != null, "the lessons are there")
	if l == null:
		return
	for x in l.list:
		if x[0] != "taught":
			GameState.set_flag("lesson." + String(x[0]))
	GameState.flags.erase("lesson.taught")
	GameState.flags.erase("boss.gatebreaker.defeated")
	GameState.flags.erase("boss.sentinel.defeated")
	l.on = {}
	l.gap = 0.0
	await _wait(1.0)
	check(l.on.is_empty(), "nothing is said while he stands")
	GameState.set_flag("boss.sentinel.defeated")
	l.gap = 0.0
	await _wait(1.0)
	check(not l.on.is_empty() and l.on["l"][0] == "taught", "the last card comes when he is down")
	await shot("taught")
	await _wait(1.0)
