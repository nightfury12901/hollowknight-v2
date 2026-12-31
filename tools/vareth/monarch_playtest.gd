extends Node
## Plays the Rootbound Monarch fight through the player's own controls: W/A/S/D (+Shift sprint),
## C Shadow Step, LMB sword, F interact, 1/2 dialogue choices, H draught, and mouse look (the
## camera yaw/pitch a mouse would set; the crosshair at the screen centre is the aim, as in play).
## It never calls the boss or damage functions. It reacts only to what a player sees: the boss's
## pose/state, the red telegraphs and the hazard squares, with a reaction delay.
##   godot --headless --path . res://tools/vareth/monarch_playtest.tscn -- --choice=offer|sever [--seed=N] [--react=0.3]
## Prints MPT lines: every telegraph and how it was handled, hits taken, damage dealt, phase
## times, deaths, and the outcome; then MPT SUMMARY.

const GAME_SCENE := "res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn"
const BASIN := Vector3(-440.0, -24.0, -40.0)
const ROOT_PATH := [Vector3(-423.19, -24.0, -46.33), Vector3(-424.38, -24.0, -47.24), Vector3(-428.36, -21.6, -50.28), Vector3(-431.93, -19.2, -53.01), Vector3(-435.11, -16.6, -55.43), Vector3(-436.11, -16.6, -56.19)]
const EXIT_CLIMB := Vector3(-446.0, -24.0, -17.5)   # BASIN + (-6, 0, 23) - face_dir * 0.5

var game: Node
var m
var held := {}
var choice := "offer"
var react := 0.3
var miss := 0.05
var q_until := 0.0
var t0 := 0
var phase_t := {}
var stats := {"tells": 0, "escaped": 0, "hit_by": {}, "dodges": 0, "swings": 0, "dmg_dealt": 0.0, "dmg_taken": 0.0, "deaths": 0, "stagger_windows": 0, "stagger_hits": 0, "hazard_hits": 0, "draughts": 0, "jumps": 0}
var seen_tell := ""
var tell_seen_at := 0.0
var last_hp := 100.0
var last_boss_hp := 0.0
var swing_cd := 0.0
var notes: Array = []
var wp := 0

func _ready() -> void:
	if perf:
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		Engine.max_fps = 0
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--choice="):
			choice = a.substr(9)
		elif a.begins_with("--seed="):
			seed(int(a.substr(7)))
		elif a.begins_with("--shots="):
			_stills(a.substr(8))
		elif a.begins_with("--miss="):
			miss = float(a.substr(7))
		elif a.begins_with("--react="):
			react = float(a.substr(8))
	GameState.use_save_slot("monarch_playtest")
	GameState.reset_progress()
	for f in ["boss.sentinel.defeated", "zone.vareth.sanctum", "puzzle.v_seals.solved", "vareth.sanctum.descent", "puzzle.v_heartwood.solved"]:
		GameState.set_flag(f)
	GameState.add_item("consumable.ember_draught", 3)
	game = (load(GAME_SCENE) as PackedScene).instantiate()
	add_child(game)
	await _wait(1.5)
	game._place_player(Vector3(-440.0, -23.0, -21.0), PI)
	await _wait(0.5)
	t0 = _ms()
	if OS.get_cmdline_user_args().has("--what"):      # what stands in the way of the lens near the trunk
		var cnt := {}
		for n in game.find_children("*", "GeometryInstance3D", true, false):
			var gi := n as GeometryInstance3D
			var bb: AABB = gi.global_transform * gi.get_aabb()
			if bb.size.length() < 60.0 and bb.intersects(AABB(Vector3(-447, -23.5, -53), Vector3(16, 6, 10))):
				say("WHAT %s  %s  size %s at %s" % [gi.get_path(), gi.visible, bb.size.snappedf(0.1), bb.get_center().snappedf(0.1)])
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--path-only"):
		await path_only()
		get_tree().quit()
		return
	await fight()
	_summary()
	GameState.use_save_slot("main")
	get_tree().quit()

func _wait(s: float) -> void:
	var t := _ms()
	while _ms() - t < int(s * 1000.0):
		await get_tree().process_frame

func now() -> float:
	return (_ms() - t0) / 1000.0

var meter = preload("res://tools/combat/frame_meter.gd").new()
func say(text: String) -> void:
	print("MPT %6.1f  %s" % [now(), text])

# ------------------------------------------------------------------------------- controls ---------
func key(k: Key, down: bool) -> void:
	if bool(held.get(k, false)) == down:
		return
	held[k] = down
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = down
	Input.parse_input_event(ev)

func tap(k: Key) -> void:
	key(k, true)
	await get_tree().process_frame
	key(k, false)

func click() -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().process_frame
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	Input.parse_input_event(up)

func release_all() -> void:
	for k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SHIFT]:
		key(k, false)

## Mouse look: puts the crosshair on `target` (yaw), with a gameplay pitch.
func look_at_point(target: Vector3, pitch_deg: float = 14.0) -> void:
	var p: Vector3 = game.player.global_position
	var c = game.combat
	var at_it: bool = m != null and is_instance_valid(game.enemy) and Vector2(target.x - game.enemy.global_position.x, target.z - game.enemy.global_position.z).length() < 1.5
	if at_it and not m.veiled:      # as a player would: locked on, and the camera is the game's own
		if c.lock_target == null:
			game.camera_yaw = lerp_angle(game.camera_yaw, atan2(p.x - target.x, p.z - target.z), 0.2)
			c.toggle_lock()
		return
	if c.lock_target != null and m != null and p.distance_to(target) > 0.5 and m.phase in [2, 3] and not at_it:
		c.toggle_lock()
	if c.lock_target != null:
		return
	game.camera_yaw = lerp_angle(game.camera_yaw, atan2(p.x - target.x, p.z - target.z), 0.2)
	game.camera_pitch = lerpf(game.camera_pitch, deg_to_rad(pitch_deg), 0.1)

## Moves in world direction `d` with the camera kept where it is: picks the WASD keys nearest
## to d in the camera's frame, as a player strafes while watching the boss.
func move_dir(d: Vector3, sprint: bool = false) -> void:
	d.y = 0.0
	if d.length() < 0.05:
		release_all()
		return
	d = d.normalized()
	var fwd := Vector3(-sin(game.camera_yaw), 0.0, -cos(game.camera_yaw))
	var right := Vector3(cos(game.camera_yaw), 0.0, -sin(game.camera_yaw))
	var f := d.dot(fwd)
	var r := d.dot(right)
	key(KEY_W, f > 0.38)
	key(KEY_S, f < -0.38)
	key(KEY_D, r > 0.38)
	key(KEY_A, r < -0.38)
	key(KEY_SHIFT, sprint)

func goto_point(p: Vector3, sprint: bool = false) -> void:
	look_at_point(p, 18.0)
	move_dir(p - game.player.global_position, sprint)

# ------------------------------------------------------------------------------- the fight --------
func fight() -> void:
	# Walk into the basin; the encounter starts the way it does in play.
	var t_in := _ms()
	while game.current_encounter != "monarch" and _ms() - t_in < 15000:
		goto_point(BASIN)
		await get_tree().physics_frame
	release_all()
	if game.current_encounter != "monarch":
		say("FAIL the encounter did not start on walking in")
		return
	m = game.monarch
	get_tree().physics_frame.connect(func(): if is_instance_valid(game) and game.combat != null: meter.sample(game))
	say("encounter started by walking in; model %s; Kael LV %s HP %.0f" % [m.kind, str(game.get("level")), game.player_health])
	last_hp = game.player_health
	last_boss_hp = game.enemy_health
	phase_t[1] = now()
	var guard := _ms()
	while _ms() - guard < 540000:
		await get_tree().physics_frame
		var dt := get_physics_process_delta_time()
		swing_cd = maxf(0.0, swing_cd - dt)
		_account()
		if game.dialogue_ui != null and game.dialogue_ui.active:
			release_all()
			await _dialogue()
			break
		if (m == null or not is_instance_valid(game.enemy)) and int(stats["deaths"]) == 0:
			if game.dialogue_ui != null and game.dialogue_ui.active:
				continue
			await get_tree().process_frame
			continue
		if game.player_dead:
			release_all()
			continue
		if game.current_encounter != "monarch":
			say("encounter ended without a yield (Kael died or left)")
			release_all()
			await _wait(4.0)
			if game.player_dead:
				continue
			# Back to the edge of the basin, and in again.
			react = 0.3
			wp = 0
			game._place_player(Vector3(-440.0, -23.0, -21.0), PI)
			await _wait(1.0)
			say("second try: arena %s, nodes %d, sleeper back %s" % [game.grove_node.stage if is_instance_valid(game.grove_node) else "none", game.grove_node.alive_nodes().size() if is_instance_valid(game.grove_node) else -1, str(is_instance_valid(game.grove_node))])
			var t_back := _ms()
			while game.current_encounter != "monarch" and _ms() - t_back < 40000:
				goto_point(BASIN)
				await get_tree().physics_frame
			release_all()
			m = game.monarch
			if m == null:
				return
			say("re-engaged; boss HP %.0f" % game.enemy_health)
			continue
		if not phase_t.has(m.phase):
			phase_t[m.phase] = now()
			say("PHASE %d begins (boss HP %.0f / %.0f)" % [m.phase, game.enemy_health, game.enemy_max_health])
		if game.player_health < 38.0 and GameState.has_item("consumable.ember_draught") and not _threatened():
			await tap(KEY_H)
			stats["draughts"] += 1
			say("drinks an Ember Draught at %.0f HP" % game.player_health)
		if m.state != seen_state:
			seen_state = m.state
			if m.state in ["plant", "rooted", "climbing", "clinging", "descent", "last_root", "doomed", "sever", "hold", "phase_shift"]:
				say("-- %s (boss HP %.0f)" % [m.state, game.enemy_health])
		if game.combat.clash.on:      # held, or cutting: press again and again
			release_all()
			await _mash()
			continue
		if q_until > 0.0 and now() > q_until:
			key(KEY_Q, false)
			q_until = 0.0
		if game.combat.paired.on or m.get("takes") != null and m.state in ["paired", "yield"]:
			release_all()
			continue
		if await _over_tide():
			continue
		if m.get("takes") != null and m.asks_key():
			release_all()
			await _wait(0.35)
			say("[F] at the root (%s)" % m.state)
			await tap(KEY_F)
			await _wait(0.2)
			continue
		if m.phase == 2 and m.state == "rooted":
			await _nodes()
		elif m.phase == 4:
			await _final()
		elif m.phase == 2 and m.state in ["clinging", "climbing"]:
			await _phase2()
		else:
			await _ground()
	release_all()
	if game.dialogue_ui != null and game.dialogue_ui.active:
		await _dialogue()
	await _exit()

## Tracks damage taken/dealt and logs what caused each hit on Kael.
func _process(_delta: float) -> void:
	if perf and is_instance_valid(game) and game.current_encounter == "monarch":
		m = game.monarch
		var ph := "%d %s" % [m.phase if m != null else 0, m.state if m != null and m.state in ["rooted", "last_root", "clinging"] else "duel"]
		if not frames.has(ph):
			frames[ph] = []
		frames[ph].append(get_process_delta_time_real())

func _account() -> void:
	var hp: float = game.player_health
	if hp < last_hp - 0.5:
		var what := "unknown"
		if m != null and m.atk != "" and m.hit_done:
			what = String(m.atk)
		elif m != null:
			what = "hazard (" + m.state + (" " + m.last_root if m.last_root != "" else "") + ")"
			m.last_root = ""
			stats["hazard_hits"] += 1
		stats["dmg_taken"] += last_hp - hp
		stats["hit_by"][what] = int(stats["hit_by"].get(what, 0)) + 1
		say("HIT by %s: -%.0f HP (Kael %.0f)" % [what, last_hp - hp, hp])
	if game.player_dead and last_hp > 0.0:
		stats["deaths"] += 1
		say("KAEL DIED")
	last_hp = hp
	if is_instance_valid(game.enemy) and game.current_encounter == "monarch":
		var bh: float = game.enemy_health
		if bh < last_boss_hp - 0.5:
			stats["dmg_dealt"] += last_boss_hp - bh
			if m != null and m.state == "stagger":
				stats["stagger_hits"] += 1
		last_boss_hp = bh

func _threatened() -> bool:
	if m == null:
		return false
	if String(m.state).ends_with("_tell"):
		return true
	for h in m.hazards:
		if is_instance_valid(h.get("tele")) and _flat(game.player.global_position - (h["pos"] as Vector3)) < 2.6:
			return true
	return m.state in ["last_root", "descent"]

func _flat(v: Vector3) -> float:
	return Vector2(v.x, v.z).length()

func _ground() -> void:
	var e: Vector3 = game.enemy.global_position
	var p: Vector3 = game.player.global_position
	var to_boss := Vector3(e.x - p.x, 0.0, e.z - p.z)
	var d := to_boss.length()
	look_at_point(e)
	var st: String = m.state
	# In the fight as it is now (monarch_fight.gd): gold is turned aside, red is stepped out of.
	if m.get("takes") != null:
		if game.combat.can_execute() != null:
			if d > 4.4:
				move_dir(to_boss, true)
				return
			release_all()
			say("finishing blow [F]")
			await _wait(0.3)
			await tap(KEY_F)
			await _wait(0.2)
			return
		if st.ends_with("_tell") and m.atk != "" and st != "crownfall_tell":
			var left: float = m.atk_on_time - m.t
			var id := "%s%d" % [st, m.bout_no]
			if left < 0.15 and seen_tell != id:
				seen_tell = id
				stats["tells"] += 1
				if randf() < miss:
					return
				if m.atk in m.RED:
					release_all()
					key(KEY_D if randf() < 0.5 else KEY_A, true)
					await tap(KEY_C)
					stats["dodges"] += 1
					await get_tree().physics_frame
					release_all()
				else:
					key(KEY_Q, true)
					q_until = now() + 0.3
				return
			if d > 4.4:
				move_dir(to_boss)
			elif left > 0.5:
				release_all()
				await _swing()
			else:
				release_all()
			return
		if not st.ends_with("_tell"):
			seen_tell = ""
	# 1. A telegraph is up: after the reaction delay, get out of the box it marks.
	if st.ends_with("_tell") and m.atk != "" and not (m.ATTACKS[m.atk]["box"] as Array).is_empty():
		if seen_tell != st:
			seen_tell = st
			tell_seen_at = now()
			stats["tells"] += 1
		if now() - tell_seen_at < react:
			return
		# The red area on the floor: is Kael in it (with a little margin)? Then find the nearest
		# way out by probing directions, as a player reads the shape and steps clear.
		var margin := 0.8
		if m.danger_at(p, margin):
			var esc := Vector3.ZERO
			var best := 99.0
			for i in range(16):
				var dv := Vector3(cos(TAU * i / 16.0), 0.0, sin(TAU * i / 16.0))
				for step in range(1, 16):
					if not m.danger_at(p + dv * (step * 0.5), margin):
						if step * 0.5 < best:
							best = step * 0.5
							esc = dv
						break
			move_dir(esc, true)
			var tell: float = float(m.ATTACKS[m.atk]["tell"]) / (1.35 if m.phase == 3 else 1.0)
			var left: float = tell - float(m.t)
			if left < 0.32 and game.dodge_cooldown <= 0.0:
				await tap(KEY_C)
				stats["dodges"] += 1
		else:
			release_all()
		return
	if seen_tell != "" and not st.ends_with("_tell"):
		var hit_by_it: bool = m.hit_done
		if not hit_by_it:
			stats["escaped"] += 1
		say("%s: %s" % [seen_tell.trim_suffix("_tell"), "hit Kael" if hit_by_it else "avoided"])
		seen_tell = ""
	if st == "crownfall_tell" and d < 5.4 or st == "descent" and m.step == 2 and _flat(p - m.drop_at) < 5.4:
		var from: Vector3 = e if st != "descent" else m.drop_at
		var out := (p - from) * Vector3(1, 0, 1)
		if out.length() < 0.2:
			out = Vector3(1, 0, 0)
		var a0 := atan2(out.x, out.z)
		for h in m.hazards:      # out between the lines, not along one
			var hr := ((h["pos"] as Vector3) - from) * Vector3(1, 0, 1)
			if st != "descent" and absf(angle_difference(a0, atan2(hr.x, hr.z))) < 0.4:
				a0 += 0.45
				break
		move_dir(Vector3(sin(a0), 0, cos(a0)), true)
		return
	# The pounce: he sees it gather itself, runs out from under it and rolls as it comes down.
	if st == "pounce" and m.step <= 1 and (m.step == 1 or m.t > react):
		var pn: Vector3 = (to_boss / maxf(d, 0.1)).cross(Vector3.UP)
		move_dir(pn - to_boss / maxf(d, 0.1) * 0.35, true)
		if m.step == 1 and m.t > m.POUNCE.y * 0.62 and game.dodge_cooldown <= 0.0:
			await tap(KEY_C)
			stats["dodges"] += 1
		return
	# Roots running after him: across their line, not away along it.
	for h in m.hunts:
		var hv: Vector3 = (p - (h["p"] as Vector3)) * Vector3(1, 0, 1)
		var hd: Vector3 = h["d"]
		if hv.length() < 4.5 and hv.dot(hd) > -0.8:
			var hs: Vector3 = hd.cross(Vector3.UP)
			move_dir(hs * (1.0 if hv.dot(hs) >= 0.0 else -1.0), true)
			if hv.length() < 2.2 and game.dodge_cooldown <= 0.0:
				await tap(KEY_C)
				stats["dodges"] += 1
			return
	# 2. Hazard squares under Kael (eruptions, closing roots): step clear of them.
	var push := Vector3.ZERO
	for h in m.hazards:
		if h.get("fx") != null or not is_instance_valid(h.get("tele")):
			continue
		var hp: Vector3 = h["pos"]
		var away := Vector3(p.x - hp.x, 0.0, p.z - hp.z)
		if away.length() < 2.4:
			push += away.normalized() * (2.4 - away.length() + 0.3) if away.length() > 0.05 else Vector3(1, 0, 0)
	if push.length() > 0.05:
		move_dir(push, true)
		return
	if st == "charge" or st == "boulder" and m.step == 2 or not m.rocks.is_empty():
		var side: Vector3 = m.dir.cross(Vector3.UP)
		var off := (p - e).dot(side)
		if absf(off) < 3.4 and (st != "charge" or m.t > react + 0.25 or m.step == 1):
			move_dir(side * (1.0 if off >= 0.0 else -1.0), true)
			if (st == "charge" and m.step == 1 and d < 6.0 or st != "charge") and game.dodge_cooldown <= 0.0:
				await tap(KEY_C)
				stats["dodges"] += 1
			return
	if m.get("takes") == null and game.combat.duel.executable() and d < 3.4:
		say("finishing blow [F]")
		await tap(KEY_F)
		return
	# 3. Stagger: the core is exposed. Close in and strike.
	if st == "stagger":
		if not bool(get_meta("in_stagger", false)):
			set_meta("in_stagger", true)
			stats["stagger_windows"] += 1
			say("stagger window opens")
		if d > 2.2:
			move_dir(to_boss, true)
		else:
			release_all()
			await _swing()
		return
	set_meta("in_stagger", false)
	# 4. Otherwise press it while it recovers or walks, keep out of reach while it is roaring.
	if st in ["phase_shift", "intro", "falling"]:
		if d < 6.0:
			move_dir(-to_boss)
		else:
			release_all()
		return
	if d > 2.3:
		move_dir(to_boss)
	else:
		release_all()
		await _swing()

var perf := OS.get_cmdline_user_args().has("--perf")
var frames := {}
var last_us := 0
func get_process_delta_time_real() -> float:
	var u := Time.get_ticks_usec()
	var d := (u - last_us) / 1000.0
	last_us = u
	return d
func _perf_report() -> void:
	for k in frames:
		var a: Array = frames[k].filter(func(x): return x < 1000.0)
		a.sort()
		var sum := 0.0
		for x in a: sum += x
		say("PERF %-12s %4.0f fps average, slowest 1 in 100 frames %.1f ms, worst %.1f ms (%d)" % [k, 1000.0 / maxf(0.01, sum / maxf(1.0, a.size())), a[int(a.size() * 0.99)] if a.size() > 0 else 0.0, a[-1] if a.size() > 0 else 0.0, a.size()])

var seen_state := ""
var jump_cd := 0.0

func _mash() -> void:
	if swing_cd > 0.0:
		return
	swing_cd = 0.13
	await click()

## A tide of roots is almost at his feet: jump it.
func _over_tide() -> bool:
	jump_cd = maxf(0.0, jump_cd - get_physics_process_delta_time())
	if m.grove == null or jump_cd > 0.0:
		return false
	var p: Vector3 = game.player.global_position
	for w in m.grove.tides:
		var d := _flat(p - (w["c"] as Vector3)) - float(w["r"])
		if not w["hit"] and d > 0.0 and d < 2.3 + react * 2.0 and p.y < -22.6:
			jump_cd = 0.8
			stats["jumps"] = int(stats.get("jumps", 0)) + 1
			await tap(KEY_SPACE)
			return true
	return false

func _dodge_marks() -> bool:
	var p: Vector3 = game.player.global_position
	var push := Vector3.ZERO
	for h in m.hazards:
		if h.get("fx") != null or not is_instance_valid(h.get("tele")):
			continue
		var hp: Vector3 = h["pos"]
		var away := Vector3(p.x - hp.x, 0.0, p.z - hp.z)
		if away.length() < 2.4 and absf(hp.y - (p.y - 0.9)) < 1.6 and float(h["max"]) - float(h["t"]) > react:
			push += away.normalized() * (2.7 - away.length()) if away.length() > 0.05 else Vector3(1, 0, 0)
	if push.length() < 0.05:
		return false
	move_dir(push, true)
	return true

func _nodes() -> void:
	if m.node == null:
		return
	var p: Vector3 = game.player.global_position
	var at: Vector3 = m.node["at"]
	var to := at - p
	var goal := at
	if int(m.node["i"]) == 0 and not m.node["plain"]:      # round the hedge
		var inn := (BASIN - at) * Vector3(1, 0, 1)
		inn = inn.normalized()
		var rel := (p - at) * Vector3(1, 0, 1)
		var side := inn.cross(Vector3.UP)
		if rel.dot(inn) > -0.5 and absf(rel.dot(side)) < 4.4 and rel.length() > 1.9:
			goal = at + side * (5.2 if rel.dot(side) > 0.0 else -5.2) + inn * minf(rel.dot(inn), 2.0)
		elif rel.dot(inn) > -1.5 and rel.length() > 2.0:
			goal = at - inn * 2.6 + side * (3.6 if rel.dot(side) > 0.0 else -3.6)
	look_at_point(at)
	if _dodge_marks():
		return
	if _flat(to) > 1.9:
		move_dir(goal - p, _flat(to) > 5.0)
		if int(m.node["i"]) == 2 and not m.node["plain"] and _flat(to) < 3.4 and p.y < at.y + 0.6 and jump_cd <= 0.0:
			jump_cd = 0.9
			await tap(KEY_SPACE)
	else:
		release_all()
		if not m.node["shut"]:
			await _swing()

func _final() -> void:
	var p: Vector3 = game.player.global_position
	var e: Vector3 = game.enemy.global_position
	var to := Vector3(e.x - p.x, 0.0, e.z - p.z)
	look_at_point(e)
	match m.state:
		"last_root":
			if _dodge_marks():
				return
			if to.length() < 7.0:
				move_dir(-to)
			elif to.length() > 10.0:
				move_dir(to)
			else:
				release_all()
		"doomed":
			if m.get("takes") != null:
				if to.length() > 4.6:
					move_dir(to)
				else:
					release_all()
			elif m.tries < 0 and to.length() < 4.4:
				release_all()
				await _wait(0.4)
				say("cuts the root [F]")
				await tap(KEY_F)
			elif to.length() > 3.4:
				move_dir(to)
			else:
				release_all()
		"sever", "yield", "done":
			release_all()
		_:
			await _ground()

func _swing() -> void:
	if swing_cd > 0.0:
		return
	swing_cd = 0.45
	stats["swings"] += 1
	if m != null and m.get("takes") != null and int(stats["swings"]) % 5 == 0:
		for down in [true, false]:
			var ev := InputEventMouseButton.new()
			ev.button_index = MOUSE_BUTTON_RIGHT
			ev.pressed = down
			Input.parse_input_event(ev)
			await get_tree().process_frame
		return
	await click()

func _phase2() -> void:
	var p: Vector3 = game.player.global_position
	# Pods and floor waves: step clear of a telegraph under Kael.
	for h in m.hazards:
		if h.get("fx") != null or not is_instance_valid(h.get("tele")):
			continue
		var hp: Vector3 = h["pos"]
		if absf(hp.y - (p.y - 0.9)) < 1.5 and _flat(p - hp) < 2.2:
			var away := Vector3(p.x - hp.x, 0.0, p.z - hp.z)
			if away.length() < 0.05:
				away = Vector3(1, 0, 0)
			# On the root path, step along it rather than off it.
			if wp >= 2:
				var along: Vector3 = (ROOT_PATH[mini(wp, ROOT_PATH.size() - 1)] - ROOT_PATH[wp - 1]).normalized()
				away = along if away.dot(along) >= 0.0 else -along
			move_dir(away, true)
			return
	if m.get("takes") != null:
		if m.state != "clinging":
			release_all()
			return
		var goal: Vector3 = m.LADDER + Vector3(0.4, 0, 2.4) if p.y < -20.0 else m.GROW
		look_at_point(goal, 6.0)
		if "--trace" in OS.get_cmdline_user_args() and Engine.get_physics_frames() % 40 == 0:
			say("TRACE at %s goal %s dist %.2f atk %s act %s lock %s growth %s touch %s due %s stun %.1f" % [p, goal, _flat(goal - p), game.combat.atk, game.combat.act_name, game.combat.lock_target != null, m._growth(), m.reach_of(p), m.due, game.combat.stun_t])
		if _flat(goal - p) > (0.8 if p.y < -20.0 else 2.9):
			move_dir(goal - p, p.y < -20.0)
		else:
			release_all()
			await _swing()
		return
	# Climb the root network to the node, then strike it.
	var node_t: Vector3 = game.enemy.global_position
	if wp < ROOT_PATH.size():
		var target: Vector3 = ROOT_PATH[wp]
		if _flat(p - target) < 1.0:
			wp += 1
			say("root path waypoint %d reached (y %.1f)" % [wp, p.y])
			return
		goto_point(target, wp == 0)
		return
	if _flat(p - node_t) > 2.0:
		look_at_point(node_t, 4.0)
		move_dir(node_t - p)
		return
	release_all()
	look_at_point(node_t, 4.0)
	await _swing()

## Walks the root network to the node with no fight running, logging where Kael is.
func path_only() -> void:
	GameState.set_flag("boss.monarch.defeated")
	game._place_player(ROOT_PATH[1] + Vector3(0, 1.0, 0), 0.0)
	await _wait(0.5)
	for i in range(1, ROOT_PATH.size()):
		var tgt: Vector3 = ROOT_PATH[i]
		var t := _ms()
		var last_log := 0
		while _flat(game.player.global_position - tgt) > 0.8 and _ms() - t < 8000:
			goto_point(tgt)
			await get_tree().physics_frame
			if _ms() - t > last_log + 500:
				last_log += 500
				say("to wp%d %s  at %s  vel %s floor %s" % [i, str(tgt), str(game.player.global_position), str(game.player.velocity), str(game.player.is_on_floor())])
		say("wp%d %s: %s" % [i, "reached" if _flat(game.player.global_position - tgt) <= 0.8 else "NOT reached", str(game.player.global_position)])
		if _flat(game.player.global_position - tgt) > 0.8:
			var sp0: PhysicsDirectSpaceState3D = game.player.get_world_3d().direct_space_state
			var pp: Vector3 = game.player.global_position
			var dd := (tgt - pp)
			dd.y = 0.0
			dd = dd.normalized()
			for hgt in [-0.7, -0.3, 0.2, 0.8]:
				var hit0 := sp0.intersect_ray(PhysicsRayQueryParameters3D.create(pp + Vector3(0, hgt, 0), pp + Vector3(0, hgt, 0) + dd * 2.0, 0xFFFFFFFF, [game.player.get_rid()]))
				if not hit0.is_empty():
					var col: Node = hit0["collider"]
					say("  blocker at h %.1f: %s dist %.2f  node %s parent %s grandparent %s" % [hgt, str(hit0["position"]), (hit0["position"] as Vector3).distance_to(pp + Vector3(0, hgt, 0)), col.name, col.get_parent().name, col.get_parent().get_parent().name if col.get_parent().get_parent() else ""])
				else:
					say("  clear at h %.1f" % hgt)
	release_all()
	var sp: PhysicsDirectSpaceState3D = game.player.get_world_3d().direct_space_state
	for k in range(9):
		var q: Vector3 = ROOT_PATH[3].lerp(ROOT_PATH[4], k / 8.0)
		var hit := sp.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3(0, 3, 0), q + Vector3(0, -4, 0), 0xFFFFFFFF, [game.player.get_rid()]))
		say("ground along last span %d/8: %s -> %s %s" % [k, str(q), str(hit.get("position", "none")), str(hit.get("collider", ""))])

func _dialogue() -> void:
	say("the Monarch yields; choice dialogue open (%s)" % choice)
	phase_t["yield"] = now()
	var guard := 0
	while game.dialogue_ui.active and game.dialogue_ui.choices.size() == 0 and guard < 40:
		guard += 1
		await tap(KEY_F)
		await _wait(0.35)
	await tap(KEY_1 if choice == "offer" else KEY_2)
	await _wait(0.8)
	guard = 0
	while game.dialogue_ui.active and guard < 40:
		guard += 1
		await tap(KEY_F)
		await _wait(0.35)
	var flag := "boss.monarch.offered" if choice == "offer" else "boss.monarch.severed"
	say("choice made: %s flag %s, relic %s" % [choice, str(GameState.has_flag(flag)), str(GameState.has_item("relic.growth"))])
	if m != null and is_instance_valid(m.model):
		say("body animation after the choice: %s; body y %.2f" % [String(m.ap.current_animation), m.body_root.global_position.y])

func _exit() -> void:
	# Walk to the risen roots and climb out with F.
	await _wait(3.0)      # look at what has changed
	var t := _ms()
	while _flat(game.player.global_position - EXIT_CLIMB) > 1.0 and _ms() - t < 30000:
		goto_point(EXIT_CLIMB)
		await get_tree().physics_frame
	release_all()
	await _wait(0.3)
	var y0: float = game.player.global_position.y
	await tap(KEY_F)
	await _wait(4.5)
	var y1: float = game.player.global_position.y
	say("exit climb: Kael y %.1f -> %.1f (%s)" % [y0, y1, "climbed out" if y1 > y0 + 3.0 else "DID NOT CLIMB"])
	phase_t["exit"] = now()

func _summary() -> void:
	var keys := phase_t.keys()
	var parts := []
	for k in keys:
		parts.append("%s@%.0fs" % [str(k), float(phase_t[k])])
	say("timeline " + ", ".join(parts))
	if perf:
		_perf_report()
	say("CLASH %s jumps %d core hits %s" % [str(game.combat.clash.stats), stats["jumps"], str(m.core_hits) if m != null else "-"])
	print("MPT  " + meter.report())
	if m != null and m.get("takes") != null:
		say("new fight: %s, takes %d, nearest each blow came %s, off the marks %s" % [m.log_, m.takes, m.blow_gap, game.combat.paired.stats])
	print("MPT SUMMARY choice=%s tells=%d avoided=%d dodges=%d swings=%d dealt=%.0f taken=%.0f deaths=%d stagger_windows=%d stagger_hits=%d hazard_hits=%d draughts=%d hit_by=%s" % [
		choice, stats["tells"], stats["escaped"], stats["dodges"], stats["swings"], stats["dmg_dealt"], stats["dmg_taken"], stats["deaths"],
		stats["stagger_windows"], stats["stagger_hits"], stats["hazard_hits"], stats["draughts"], str(stats["hit_by"])])


## --shots=<dir>: a still each 1.5 s of the fight, plus one whenever the roots come up.
func _stills(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	var shot_every := 1300
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--every="):
			shot_every = int(a.substr(8))
	var i := 0
	var next := 0
	var up := false
	while true:
		await get_tree().process_frame
		if not is_instance_valid(game) or game.get("grove_node") == null or m == null:
			if is_instance_valid(game) and _ms() > next and is_instance_valid(game.get("grove_node")):
				next = _ms() + shot_every
				get_viewport().get_texture().get_image().save_jpg(dir + "/m_%03d_asleep.jpg" % i, 0.8)
				i += 1
			continue
		var w: bool = not m.walls.is_empty() and m.walls[0]["up"] and float(m.walls[0]["t"]) > 1.8
		if _ms() < next and not (w and not up):
			continue
		up = w
		next = _ms() + shot_every
		get_viewport().get_texture().get_image().save_jpg(dir + "/m_%03d_%d_%s.jpg" % [i, m.phase, m.state], 0.8)
		i += 1


## The clock of the fight: real time, or the film's own when it is being recorded.
func _ms() -> int:
	return int(Engine.get_physics_frames() * 1000.0 / Engine.physics_ticks_per_second) if OS.has_feature("movie") else Time.get_ticks_msec()
