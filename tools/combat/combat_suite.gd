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
## skills    points, requirements, saving, loading, old saves

var part := -1           # --part=0|1 runs half of a long section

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
	GameState.use_save_slot("combat_suite_" + only + (str(part) if part >= 0 else ""))
	GameState.reset_progress()
	GameState.set_flag("boss.sentinel.defeated")
	if only != "skills":
		for s in load("res://scripts/combat/skills.gd").data()["skills"]:
			GameState.set_flag("tech." + String(s["id"]))
		GameState.set_flag("skills.tree")
	game = (load(GAME_SCENE) as PackedScene).instantiate()
	add_child(game)
	await _wait(1.2)
	t0 = _ms()
	await call("t_" + only)
	release_all()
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
	check(float(c.parry_window) < 0.12, "mashing the guard shrinks the parry window (%.2f)" % c.parry_window)
	await _wait(0.7)
	key(KEY_Q, true)
	await _frames(1)
	check(float(c.parry_window) > 0.19, "a breath restores it")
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
	check(int(c.stats["parries"]) - pr == hits_n, "every blow of a chain can be deflected (%s %s: %d of %d)" % [chain_type, chain_id, int(c.stats["parries"]) - pr, hits_n])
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
func open_gate() -> void:
	place(Vector2(-37, -2), PI * 0.5)
	await _wait(0.3)
	var t := now()
	while game.current_encounter != "gatebreaker" and now() - t < 6.0:
		look_at_point(Vector3(-48, 0, -2))
		move_dir(Vector3(-48, 0, -2) - kpos())
		await get_tree().physics_frame
	release_all()

func boss_threat() -> Dictionary:
	var b = game.boss_ctl
	if b == null:
		return {}
	if b.state in ["paw", "charge"]:
		return {"id": "charge", "red": true, "lead": 9.0 if b.state == "paw" else maxf(0.0, (b._to_kael().length() - 2.6) / 12.0)}
	if b.state != "attack":
		return {}
	var rate: float = b.speed_mul * float(b.a.get("speed", 1.0))
	var sl: Array = b.a.get("strikes", [])
	for i in range(sl.size()):
		if b.struck.has(i) or b.fired.has(String(sl[i].get("off", ""))):
			continue
		return {"id": String(b.a["id"]) + str(i), "red": bool(sl[i].get("red", false)), "lead": (b._event_time(String(b.a["clip"]), String(sl[i]["on"])) / rate) - b.t, "s": sl[i]}
	return {}

func t_gate() -> void:
	var c = game.combat
	await open_gate()
	check(game.current_encounter == "gatebreaker" and game.boss_ctl != null, "walking into the west yard wakes the Gate-Breaker")
	if game.boss_ctl == null:
		return
	await shot("intro")
	var b = game.boss_ctl
	var last_id := ""
	var q_until := 0.0
	var res := {}
	var phases := {}
	var worst_step := 0.0
	var finals := 0
	var t := now()
	var shots := {}
	var slips := 0
	while now() - t < 150.0:
		await get_tree().physics_frame
		track_damage()
		if game.player_dead or game.boss_ctl == null or game.enemy_dead:
			break
		phases[b.phase] = true
		var e: Vector3 = game.enemy.global_position
		look_at_point(e)
		if shots_dir != "" and b.state in ["attack", "charge", "hold", "stagger"]:
			var k: String = b.state + str(b.a.get("id", ""))
			if not shots.has(k) and float(b.t) > 0.9:
				shots[k] = true
				await shot("gate_" + k)
		var th := boss_threat()
		var d := flat_dist_v(e)
		if q_until > 0.0 and now() > q_until:
			key(KEY_Q, false)
			q_until = 0.0
		if not th.is_empty() and String(th["id"]) != last_id and float(th["lead"]) < (0.13 if not th["red"] else 0.16):
			last_id = String(th["id"])
			# A player is not a machine: one answer in nine comes late.
			if randf() < 0.11:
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
				if b.state == "stagger" and c.atk == "":
					await rmb()
				else:
					await click()
	release_all()
	for ev in b.event_log:
		if String(ev[1]) in ["strike", "MISSED"]:
			res[ev[0] if ev[1] == "strike" else "MISSED " + ev[0]] = int(res.get(ev[0] if ev[1] == "strike" else "MISSED " + ev[0], 0)) + 1
	say("gate fight %.0f s, Kael lost %.0f, stance breaks %d, finishing blows %d, late answers %d, walls met %d, crossings %d" % [now() - t, took, c.duel.breaks, finals, slips, b.walls_met, int(c.stats.get("crossings", 0))])
	say("outcomes: " + str(res))
	check(phases.has(2), "it reaches its second phase at half health")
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
		while now() - t < 3.0 and at < 0.0:
			await get_tree().physics_frame
			if game.player_health < hp:
				at = b.t if b.state == "attack" else now() - t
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
		if c.can_execute() != null:
			var h0: float = game.enemy_health
			await tap(KEY_F)
			await _wait(2.0)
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
		f.hit({"dmg": 99999.0, "poise": 0.0, "dir": Vector3.FORWARD, "str": "light", "pos": f.body.global_position, "knock": 0.0})
		await _wait(0.2)
		check(not f.alive(), "%s dies" % ty)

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
	check(M.path_for("hollowed_knight", "x") == "x", "no entry keeps the built-in model")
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
