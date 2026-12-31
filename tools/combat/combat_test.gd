extends Node
## Kael against the new enemy framework, through the player's own inputs: LMB light, RMB heavy
## (hold to charge), MMB lock-on, wheel to switch target, Q guard/parry, C Shadow Step, F execute,
## V Severance, W/A/S/D. The bot reacts to what a player sees (the foe's tell glint and pose
## state), never calls damage functions.
##   godot [--headless] --path . res://tools/combat/combat_test.tscn -- [--shots=DIR] [--only=knight|stalker|squad]
## Phases: 1 squad spawn + models, 2 lock-on, 3 Hollowed Knight (parry + combo + heavy + execute),
## 4 Rootbound Stalker (ambush reveal, perfect dodges, leap opening), 5 mixed squad (attack tokens,
## target switching, crowd framing). Prints CT lines and CT SUMMARY pass/fail counts.
## Between phases the harness restores Kael's health (stated in the log); nothing else is set.

const GAME_SCENE := "res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn"
const ARENA := Vector2(4.0, -84.0)

var game: Node
var held := {}
var t0 := 0
var shots_dir := ""
var shot_n := 0
var only := ""
var pass_n := 0
var fail_n := 0
var notes: Array = []
var seen_atk := {}
var took := 0.0
var last_hp := 100.0
var deaths := 0
var guard_until := 0.0
var swing_cd := 0.0
var heavy_until := -1.0
var reacted := {}
var last_threat_t := 0.0
var hold_attacks := false   # evade only (the dodge test), no swings

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			shots_dir = a.substr(8)
			DirAccess.make_dir_recursive_absolute(shots_dir)
		elif a.begins_with("--only="):
			only = a.substr(7)
	seed(7)
	GameState.use_save_slot("combat_test" + ("_" + only if only != "" else ""))
	GameState.reset_progress()
	game = (load(GAME_SCENE) as PackedScene).instantiate()
	add_child(game)
	await _wait(1.5)
	# Progression gates first (a fresh level-1 Kael), then grant the techniques a seasoned Kael has.
	check(not game.combat.has_tech("charged") and not game.combat.has_tech("void_slash") and game.combat.has_tech("severance"), "level 1 Kael has Severance but not the advanced techniques")
	# Right click at level 1: a tap is the overhead heavy, a hold (not yet learned) still swings it.
	await _wait(0.3)
	mouse(MOUSE_BUTTON_RIGHT, true)
	await _wait(0.08)
	mouse(MOUSE_BUTTON_RIGHT, false)
	var saw := ""
	for i in 20:
		await get_tree().physics_frame
		if game.combat.atk != "":
			saw = game.combat.atk
	check(saw == "h1", "RMB tap swings the overhead heavy (saw '%s')" % saw)
	await _wait(1.0)
	mouse(MOUSE_BUTTON_RIGHT, true)
	await _wait(0.7)
	mouse(MOUSE_BUTTON_RIGHT, false)
	saw = ""
	for i in 20:
		await get_tree().physics_frame
		if game.combat.atk != "":
			saw = game.combat.atk
	check(saw == "h1", "RMB hold before Charged Heavy is learned still swings (saw '%s')" % saw)
	await _wait(1.0)
	for t in ["riposte", "charged", "void_slash", "finisher", "burst"]:
		GameState.set_flag("tech." + t)
	GameState.set_flag("boss.sentinel.defeated")
	check(game.combat.has_tech("charged") and game.combat.has_tech("severance"), "granted techniques unlock")
	var y: float = game.hf.height_at(ARENA.x, ARENA.y + 4.0)
	game._place_player(Vector3(ARENA.x, y + 1.0, ARENA.y + 4.0), 0.0)
	await _wait(0.6)
	t0 = _ms()
	if only == "" or only == "knight":
		await phase_knight()
	if only == "" or only == "stalker":
		await phase_stalker()
	if only == "" or only == "squad":
		await phase_squad()
	if only == "" or only == "sentinel":
		await phase_sentinel()
	_summary()
	GameState.use_save_slot("main")
	get_tree().quit()

# ------------------------------------------------------------------------------- harness ---------
## Real time, or film time while Godot writes a movie with --fixed-fps 60 (which may render slower than it plays).
func _ms() -> int:
	return Time.get_ticks_msec() if Engine.get_write_movie_path() == "" else int(Engine.get_physics_frames() * 1000.0 / Engine.physics_ticks_per_second)

## Whoever plays these tests answers a blade lock the way a player does: LMB, about eight times a second.
var _mash := 0
var idle_hands := false      # for the tests that want to see what happens when he does not
func _physics_process(_d: float) -> void:
	if game == null or game.get("combat") == null or game.combat == null or not game.combat.clash.on or idle_hands:
		_mash = 0
		return
	_mash += 1
	if _mash > 20 and _mash % 8 == 0:
		mouse(MOUSE_BUTTON_LEFT, true)
	elif _mash % 8 == 4:
		mouse(MOUSE_BUTTON_LEFT, false)

func _wait(s: float) -> void:
	var t := _ms()
	while _ms() - t < int(s * 1000.0):
		await get_tree().physics_frame

func now() -> float:
	return (_ms() - t0) / 1000.0

func say(text: String) -> void:
	print("CT %6.1f  %s" % [now(), text])

func check(ok: bool, what: String) -> void:
	if ok:
		pass_n += 1
		say("PASS " + what)
	else:
		fail_n += 1
		say("FAIL " + what)
		notes.append(what)

func shot(label: String) -> void:
	if shots_dir == "" or DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	shot_n += 1
	var img := get_viewport().get_texture().get_image()
	img.save_png(shots_dir.path_join("%02d_%s.png" % [shot_n, label]))

func key(k: Key, down: bool) -> void:
	if bool(held.get(k, false)) == down and (not down or Input.is_physical_key_pressed(k)):      # another window in front makes Godot drop every key
		return
	held[k] = down
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = down
	Input.parse_input_event(ev)

func tap(k: Key) -> void:
	key(k, true)
	await get_tree().physics_frame
	key(k, false)

func mouse(button: MouseButton, down: bool) -> void:
	var ev := InputEventMouseButton.new()
	ev.button_index = button
	ev.pressed = down
	Input.parse_input_event(ev)

func click(button: MouseButton = MOUSE_BUTTON_LEFT) -> void:
	mouse(button, true)
	await get_tree().physics_frame
	mouse(button, false)

func release_all() -> void:
	for k in [KEY_W, KEY_A, KEY_S, KEY_D, KEY_SHIFT]:
		key(k, false)

func kpos() -> Vector3:
	return game.player.global_position

func look_at_point(target: Vector3) -> void:
	var p := kpos()
	game.camera_yaw = atan2(p.x - target.x, p.z - target.z)
	game.camera_pitch = deg_to_rad(16.0)

func move_dir(d: Vector3, sprint: bool = false) -> void:
	d.y = 0.0
	if d.length() < 0.05:
		release_all()
		return
	d = d.normalized()
	var yaw: float = game.camera_yaw
	var fwd := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	var f := d.dot(fwd)
	var r := d.dot(right)
	key(KEY_W, f > 0.38)
	key(KEY_S, f < -0.38)
	key(KEY_D, r > 0.38)
	key(KEY_A, r < -0.38)
	key(KEY_SHIFT, sprint)

func heal(why: String) -> void:
	game.player_health = 100.0
	last_hp = 100.0
	say("harness: Kael's health restored (" + why + ")")

func track_damage() -> void:
	var hp: float = game.player_health
	if hp < last_hp - 0.01:
		took += last_hp - hp
		var who := []
		for f in game.combat_dir.foes:
			if is_instance_valid(f.body) and f.state in ["tell", "active", "recover"]:
				who.append("%s/%s/%s" % [f.type_id.substr(0, 7), f.state, String(f.atk.get("id", ""))])
		say("  Kael -%.0f doing '%s' guard=%s by %s" % [last_hp - hp, game.combat.atk, str(game.combat.guard), ", ".join(who)])
	last_hp = hp
	if game.player_dead:
		deaths += 1
		say("Kael fell")

func flat_dist(f) -> float:
	if f.body == null or not is_instance_valid(f.body):
		return 999.0
	var a: Vector3 = f.body.global_position
	var b := kpos()
	return Vector2(a.x - b.x, a.z - b.z).length()

# ------------------------------------------------------------------------------- fighting --------
## One frame of a player's decisions against `f` (the threat nearest in time), in `style`
## "parry" (guard into blockable strikes, dodge the red ones) or "dodge" (Shadow Step everything).
func fight_frame(f, threats: Array, style: String, delta: float) -> void:
	var c = game.combat
	if c.atk != "":
		seen_atk[c.atk] = true
	swing_cd -= delta
	var tnow := now()
	# React to the most imminent tell first.
	for e in threats:
		if e.state != "tell" and e.state != "active":
			reacted.erase(e.sid)
			continue
		last_threat_t = tnow
		var a: Dictionary = e.atk
		if a.is_empty():
			continue
		var kind := String(a.get("kind", "melee"))
		var first_hit := float(a["tell"])
		if a.has("hits"):
			first_hit = float((a["hits"] as Array)[0][0])
		var key_id: int = e.sid
		var red := bool(a.get("unblockable", false))
		var lead := first_hit - float(e.st)
		if kind == "proj" and flat_dist(e) > 4.0:
			# Arrows: step aside when the shot leaves.
			if lead < 0.12 and not reacted.has(key_id):
				reacted[key_id] = true
				var side: Vector3 = (e.body.global_position - kpos()).cross(Vector3.UP).normalized()
				move_dir(side)
				await tap(KEY_C)
			continue
		if flat_dist(e) > float(e.radius()) + 4.6 and kind == "melee" and not a.has("leap"):
			continue
		if style == "parry" and not red and kind == "melee":
			if lead < 0.13 and lead > -0.05 and not reacted.has(key_id):
				reacted[key_id] = true
				release_all()
				key(KEY_Q, true)
				guard_until = tnow + 0.35
		else:
			if lead < 0.2 and lead > -0.05 and not reacted.has(key_id):
				reacted[key_id] = true
				var away: Vector3 = kpos() - e.body.global_position
				away.y = 0.0
				var side: Vector3 = away.cross(Vector3.UP).normalized()
				move_dir(side * (1.0 if randf() < 0.5 else -1.0) + away.normalized() * 0.4)
				await tap(KEY_C)
				release_all()
	if held.get(KEY_Q, false) and tnow >= guard_until:
		key(KEY_Q, false)
	if held.get(KEY_Q, false):
		return
	# Execution prompt.
	if c.can_execute() != null:
		release_all()
		await tap(KEY_F)
		return
	# Close in or press the attack.
	var dist := flat_dist(f)
	look_at_point(f.body.global_position)
	var reach := float(f.radius()) + 1.7
	# A careful player: punish openings; press a passive foe only after a while.
	var opening: bool = f.state in ["recover", "stagger", "vulnerable", "hurt", "blink", "retreat", "buff_cast", "executed"] or (f.state == "engage" and tnow - last_threat_t > 0.7)
	if dist > reach:
		move_dir(f.body.global_position - kpos(), dist > 6.0)
	else:
		release_all()
	if hold_attacks:
		if dist < 2.5:
			move_dir(kpos() - f.body.global_position)
		return
	if heavy_until > 0.0:
		if tnow >= heavy_until:
			mouse(MOUSE_BUTTON_RIGHT, false)
			heavy_until = -1.0
			swing_cd = 0.5
		return
	if dist < reach + 0.6 and opening and swing_cd <= 0.0 and c.atk == "":
		var stg: bool = f.staggered()
		if (stg and randf() < 0.5) or randf() < 0.22:
			# Heavy: a charged one into a stagger, a quick one otherwise.
			mouse(MOUSE_BUTTON_RIGHT, true)
			heavy_until = tnow + (0.9 if stg else 0.1)
		else:
			await click()
			swing_cd = 0.12
	elif c.atk != "" and dist < reach + 0.6 and opening and swing_cd <= 0.0 and String(c.atk).begins_with("l"):
		# Buffer the next light of the chain (the combo flows into l2, l3, finisher).
		await click()
		swing_cd = 0.18

var _stall_said := -9.0
func fight(foes: Array, style: String, limit: float, label: String) -> bool:
	var start := now()
	var shot_tell := false
	var shot_hit := false
	var hits0: int = game.combat.stats["hits"]
	while now() - start < limit:
		await get_tree().physics_frame
		track_damage()
		if game.player_dead:
			await _wait(3.0)
			heal("after a death")
			return false
		var alive: Array = foes.filter(func(x): return x.alive())
		if alive.is_empty():
			release_all()
			key(KEY_Q, false)
			return true
		for f in foes:
			var lh := float(f.get_meta("bot_hp", f.max_hp))
			if f.hp < lh - 0.01:
				say("  %s -%.0f by %s (state %s, hp %.0f)" % [f.type_id, lh - f.hp, game.combat.atk if game.combat.atk != "" else "?", f.state, f.hp])
			f.set_meta("bot_hp", f.hp)
		if game.combat.clock - _stall_said > 6.0:
			_stall_said = game.combat.clock
			for f in alive:
				say("  where: %s %s hp %.0f at %s, Kael %s atk='%s' stun=%s, gap %.1f" % [f.type_id, f.state, f.hp, str(f.body.global_position.snapped(Vector3.ONE * 0.1)), str(kpos().snapped(Vector3.ONE * 0.1)), game.combat.atk, str(game.combat.stunned()), flat_dist(f)])
		alive.sort_custom(func(a, b): return flat_dist(a) < flat_dist(b))
		var target = alive[0]
		if game.combat.lock_target == null or not game.combat.lock_target.alive():
			await click(MOUSE_BUTTON_MIDDLE)
		await fight_frame(target, alive, style, get_physics_process_delta_time())
		if not shot_tell and target.state == "tell" and target.st > 0.25:
			shot_tell = true
			await shot(label + "_tell")
		if not shot_hit and int(game.combat.stats["hits"]) > hits0 + 2:
			shot_hit = true
			await shot(label + "_combo")
	release_all()
	return false

# ------------------------------------------------------------------------------- phases ----------
func phase_knight() -> void:
	say("=== phase 1: the Hollowed Vanguard squad wakes on approach")
	var d = game.combat_dir
	var t_in := now()
	while not d.active.has("s_approach_vanguard") and now() - t_in < 12.0:
		look_at_point(Vector3(4.0, kpos().y, -90.0))
		move_dir(Vector3(4.0, 0, -88.0) - kpos())
		await get_tree().physics_frame
	release_all()
	check(d.active.has("s_approach_vanguard"), "vanguard squad spawns on approach")
	if not d.active.has("s_approach_vanguard"):
		return
	var k = d.active["s_approach_vanguard"]["foes"][0]
	check(k.model != null and k.anim != null, "Hollowed Knight loads its rigged model")
	if k.anim != null:
		var clips: PackedStringArray = k.anim.get_animation_list()
		say("knight clips: " + ", ".join(clips))
		check(clips.has("Attack1") and clips.has("Stagger") and clips.has("Death") and clips.has("Block"), "knight has attack/stagger/death/block clips")
	var t_w := now()
	while k.state in ["dormant", "hidden"] and now() - t_w < 6.0:
		look_at_point(k.body.global_position)
		move_dir(k.body.global_position - kpos())
		await get_tree().physics_frame
	release_all()
	check(k.state != "dormant", "knight notices Kael (state %s)" % k.state)
	await shot("knight_alert")
	say("=== phase 2: lock-on")
	await click(MOUSE_BUTTON_MIDDLE)
	await _wait(0.1)
	check(game.combat.lock_target == k, "MMB locks onto the knight")
	say("=== phase 3: Kael vs Hollowed Knight (parry style)")
	heal("phase start")
	var s0: Dictionary = game.combat.stats.duplicate()
	var hp0: float = k.hp
	var staggered_seen := false
	var blocked_seen := false
	var ok := false
	var start := now()
	while now() - start < 90.0:
		ok = await fight([k], "parry", 1.0, "knight")
		if k.state == "stagger":
			staggered_seen = true
		if k.state == "block":
			blocked_seen = true
		if ok or not k.alive() or game.player_dead:
			break
	ok = not k.alive()
	var s1: Dictionary = game.combat.stats
	say("knight fight: %.1fs, Kael took %.0f, hits %d, parries %d, blocks %d, executions %d, moves seen %s" % [now() - start, took, int(s1["hits"]) - int(s0["hits"]), int(s1["parries"]) - int(s0["parries"]), int(s1["blocks"]) - int(s0["blocks"]), int(s1["executions"]) - int(s0["executions"]), str(seen_atk.keys())])
	check(ok, "the knight is defeated")
	check(int(s1["hits"]) - int(s0["hits"]) + int(s1["executions"]) - int(s0["executions"]) >= 4, "sword hits land on the knight")
	check(int(s1["parries"]) - int(s0["parries"]) >= 1, "at least one strike parried")
	check(seen_atk.has("h1") or seen_atk.has("hc") or seen_atk.has("h2"), "heavy attacks used")
	check(deaths == 0, "Kael survives the knight")
	var tc := now()
	while not GameState.has_flag("squad.s_approach_vanguard.cleared") and now() - tc < 4.0:
		await get_tree().physics_frame
	check(GameState.has_flag("squad.s_approach_vanguard.cleared"), "cleared squad is saved as cleared (%.1f s)" % (now() - tc))
	await shot("knight_dead")

func phase_stalker() -> void:
	say("=== phase 4: Kael vs Rootbound Stalker (ambush, dodge style)")
	heal("phase start")
	var d = game.combat_dir
	var p := kpos()
	var fwd := Vector3(-sin(game.camera_yaw), 0, -cos(game.camera_yaw))
	var spot := p + fwd * 9.0
	var s = d.spawn_single("rootbound_stalker", Vector2(spot.x, spot.z), rad_to_deg(game.camera_yaw) + 180.0, {"ambush": true, "leash": 30.0})
	check(s.model != null and s.anim != null, "Rootbound Stalker loads its rigged model")
	if s.anim != null:
		say("stalker clips: " + ", ".join(s.anim.get_animation_list()))
	check(s.state == "hidden" and not s.visual.visible, "stalker waits hidden in ambush")
	var t := now()
	while s.state == "hidden" and now() - t < 8.0:
		look_at_point(s.body.global_position)
		move_dir(s.body.global_position - kpos())
		await get_tree().physics_frame
	release_all()
	check(s.state != "hidden", "stalker bursts from ambush as Kael approaches (state %s)" % s.state)
	await shot("stalker_reveal")
	var s0: Dictionary = game.combat.stats.duplicate()
	var took0 := took
	var vuln_seen := false
	var leap_seen := false
	var start := now()
	var last_state := ""
	hold_attacks = true
	var pd0: int = int(game.combat.stats["perfect_dodges"])
	while now() - start < 90.0:
		if hold_attacks and (int(game.combat.stats["perfect_dodges"]) - pd0 >= 2 or now() - start > 25.0):
			hold_attacks = false
			say("  bot: dodge test done, now fighting")
		if s.state != last_state:
			last_state = s.state
			say("  stalker -> %s%s d%.1f" % [s.state, (" " + str(s.atk.get("id", ""))) if not s.atk.is_empty() else "", flat_dist(s)])
		await fight([s], "dodge", 0.05, "stalker")
		if s.state == "vulnerable":
			vuln_seen = true
		if not s.atk.is_empty() and String(s.atk["id"]) == "pounce":
			if not leap_seen:
				leap_seen = true
				await shot("stalker_pounce")
		if not s.alive() or game.player_dead:
			break
	var s1: Dictionary = game.combat.stats
	say("stalker fight: %.1fs, Kael took %.0f, hits %d, perfect dodges %d, leap seen %s, opening seen %s" % [now() - start, took - took0, int(s1["hits"]) - int(s0["hits"]), int(s1["perfect_dodges"]) - int(s0["perfect_dodges"]), leap_seen, vuln_seen])
	check(not s.alive(), "the stalker is defeated")
	check(int(s1["perfect_dodges"]) - int(s0["perfect_dodges"]) >= 1, "a perfect dodge triggers Shadow Echo")
	check(deaths == 0, "Kael survives the stalker")

func phase_squad() -> void:
	say("=== phase 5: mixed squad (two knights + an archer)")
	heal("phase start")
	var d = game.combat_dir
	# Open ground on the approach (the vanguard's own clearing), Kael facing down it.
	game._place_player(Vector3(ARENA.x, game.hf.height_at(ARENA.x, ARENA.y + 4.0) + 1.0, ARENA.y + 4.0), 0.0)
	await _wait(0.4)
	var list: Array = []
	for xz in [Vector2(ARENA.x - 2.0, ARENA.y - 3.0), Vector2(ARENA.x + 2.0, ARENA.y - 3.0), Vector2(ARENA.x, ARENA.y - 9.0)]:
		list.append(d.spawn_single("hollowed_knight" if list.size() < 2 else "frostbound_archer", xz, 180.0))
	for f in list:
		f.wake()
	await _wait(0.3)
	await click(MOUSE_BUTTON_MIDDLE)
	await _wait(0.1)
	var first = game.combat.lock_target
	mouse(MOUSE_BUTTON_WHEEL_DOWN, true)
	await get_tree().physics_frame
	mouse(MOUSE_BUTTON_WHEEL_DOWN, false)
	await _wait(0.1)
	check(first != null and game.combat.lock_target != null and game.combat.lock_target != first, "mouse wheel switches the locked target")
	var max_melee := 0
	var framing_max := 0.0
	var start := now()
	var took0 := took
	var shot_crowd := false
	var f0 := Engine.get_frames_drawn()
	var ms0 := _ms()
	while now() - start < 120.0:
		await fight(list, "parry", 0.25, "squad")
		var n := 0
		for f in list:
			if f.alive() and f.type_id == "hollowed_knight" and f.state in ["tell", "active"]:
				n += 1
		max_melee = maxi(max_melee, n)
		framing_max = maxf(framing_max, float(game.combat.framing))
		if not shot_crowd and n >= 1:
			shot_crowd = true
			await shot("squad_crowd")
		if list.filter(func(x): return x.alive()).is_empty() or game.player_dead:
			break
		if int(now() - start) % 15 == 0 and int((now() - start) * 4.0) % 4 == 0:
			var st_s := []
			for f in list:
				st_s.append("%s:%s hp%.0f d%.1f" % [f.type_id.substr(0, 6), f.state, f.hp, flat_dist(f)])
			st_s.append("kael %s atk=%s guard=%s" % [str(kpos().snapped(Vector3.ONE * 0.1)), game.combat.atk, str(game.combat.guard)])
			say("squad: " + ", ".join(st_s))
	var left: int = list.filter(func(x): return x.alive()).size()
	var frames := Engine.get_frames_drawn() - f0
	if frames > 0 and DisplayServer.get_name() != "headless":
		say("PERF squad fight %.2f ms/frame over %d frames (three foes, FX, HUD)" % [float(_ms() - ms0) / frames, frames])
	say("pace: held up by pauses and slow motion %.1f s so far, hits %d" % [game.combat.paused_t, int(game.combat.stats["hits"])])
	say("squad fight: %.1fs, Kael took %.0f, most knights attacking at once %d, crowd framing peak %.2f, foes left %d" % [now() - start, took - took0, max_melee, framing_max, left])
	check(max_melee <= 2, "attack tokens: at most two melee foes strike at once")
	check(framing_max > 0.2, "camera widens for a crowd")
	check(left == 0, "the squad is defeated")
	check(deaths == 0 and not game.player_dead, "Kael survives the squad")
	say("Severance meter %.0f (V spends it at 100)" % float(game.combat.severance))
	if float(game.combat.severance) >= 100.0:
		var in_exec: bool = game.combat.atk.begins_with("exec")
		say("V pressed during '%s'" % game.combat.atk)
		await tap(KEY_V)
		var tv := now()
		while float(game.combat.sev_t) <= 0.0 and now() - tv < (3.0 if in_exec else 0.2):
			await get_tree().physics_frame
		check(float(game.combat.sev_t) > 0.0, "V enters Severance at a full meter")

func phase_sentinel() -> void:
	say("=== phase 6: the Corrupted Sentinel (boss bar, heavies, Severance, leash)")
	heal("phase start")
	GameState.set_flag("boss.sentinel.defeated", false)
	var c: Vector3 = game.encounters["sentinel"]["center"]
	var y: float = game.hf.height_at(c.x, c.z + 14.0)
	game._place_player(Vector3(c.x, y + 1.0, c.z + 14.0), 0.0)
	var t := now()
	while game.current_encounter != "sentinel" and now() - t < 10.0:
		look_at_point(c)
		move_dir(c - kpos())
		await get_tree().physics_frame
	release_all()
	check(game.current_encounter == "sentinel", "walking in starts the Sentinel fight")
	if game.current_encounter != "sentinel":
		return
	t = now()
	while game.cinematic != null and game.cinematic.active and now() - t < 15.0:
		await tap(KEY_ESCAPE)
		await _wait(0.3)
	await _wait(1.0)
	var hud = game.combat_hud
	check(hud != null and not game.current_encounter.is_empty() and not game.enemy_dead, "boss bar shown for the Sentinel (encounter live, HUD present)")
	await shot("sentinel_bar")
	# Close in and swing a heavy (RMB tap).
	var hp0: float = game.enemy_health
	var used := {}
	t = now()
	while now() - t < 12.0 and not used.has("h1"):
		var e: Vector3 = game.enemy.global_position
		look_at_point(e)
		if int((now() - t) * 60.0) % 60 == 0:
			say("  dbg d%.1f motion_lock=%s combat_locked=%s cine=%s atk='%s' guard_break=%.1f rmb_down=%s dead=%s" % [flat_dist_v(e), str(game.motion_lock), str(game.combat_locked), str(game.cinematic != null and game.cinematic.active), game.combat.atk, float(game.combat.guard_break_t), str(game.combat.rmb_down), str(game.player_dead)])
		if flat_dist_v(e) > 2.6:
			move_dir(e - kpos())
		else:
			release_all()
			mouse(MOUSE_BUTTON_RIGHT, true)
			await _wait(0.08)
			mouse(MOUSE_BUTTON_RIGHT, false)
			for i in 40:
				await get_tree().physics_frame
				if game.combat.atk != "":
					used[game.combat.atk] = true
					if game.combat.atk == "h1" and float(game.combat.atk_t) > 0.3 and not used.has("shot"):
						used["shot"] = true
						await shot("sentinel_heavy_mid")
		await get_tree().physics_frame
	release_all()
	await _wait(0.8)
	used.erase("shot")
	check(used.has("h1"), "RMB swings a heavy in the Sentinel fight (moves %s)" % str(used.keys()))
	say("Sentinel health %.0f -> %.0f" % [hp0, float(game.enemy_health)])
	# Severance: fill the meter (harness) and press V.
	game.combat.severance = 100.0
	say("harness: Severance meter set to 100")
	await tap(KEY_V)
	await _wait(0.2)
	check(float(game.combat.sev_t) > 0.0, "V ignites Severance in the Sentinel fight")
	# Leash: step 35 m out of the arena; the fight must not reset while the Sentinel follows.
	var away := Vector3(c.x, 0.0, c.z + 36.0)
	t = now()
	while now() - t < 8.0 and flat_dist_v(away) > 2.0:
		look_at_point(away)
		move_dir(away - kpos(), true)
		await get_tree().physics_frame
	release_all()
	await _wait(1.0)
	say("Kael %.0f m from the arena centre, %.0f m from the Sentinel" % [flat_dist_v(c), flat_dist_v(game.enemy.global_position) if is_instance_valid(game.enemy) else -1.0])
	check(game.current_encounter == "sentinel", "the Sentinel fight does not reset a short way out of the arena")
	heal("end")

func flat_dist_v(p: Vector3) -> float:
	var b := kpos()
	return Vector2(p.x - b.x, p.z - b.z).length()

func _summary() -> void:
	if only != "" and only != "squad":
		pass   # a single short phase may end before a whole chain is thrown
	else:
		check(seen_atk.has("l2") and seen_atk.has("l3"), "light combo chains l1 -> l2 -> l3 (moves used: %s)" % str(seen_atk.keys()))
	say("CT SUMMARY pass=%d fail=%d deaths=%d damage_taken=%.0f" % [pass_n, fail_n, deaths, took])
	for n in notes:
		say("  failed: " + str(n))
