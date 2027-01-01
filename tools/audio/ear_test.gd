extends "res://tools/audio/score_test.gd"
## The air of each land, the far-off sounds and his feet, by walking him:  ear_test.tscn -- --music --no-squads
const Air := {"sanctuary": "sanctuary", "vareth": "", "aetherion": "aetherion", "ashen": "ashen", "drowned": "drowned", "frost": "frost", "depths": "cave"}
func key(k: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = down
	Input.parse_input_event(e)
func _ready() -> void:
	GameState.use_save_slot("ear%d" % OS.get_process_id())
	GameState.reset_progress()
	g = load(GAME).instantiate()
	add_child(g)
	await secs(2.0)
	ok("the recordings are there", g.ear != null)
	g.player_iframes = 9999.0
	g.motion_lock = false
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--lands="): only = a.substr(8)
	for l in At:
		if only != "" and not l in only.split(","): continue
		var p: Vector3 = At[l]
		if p.z > 600.0: g.open_far_at(p)
		var y: float = g.far.terrain.height_at(p.x, p.z) if p.z > 600.0 else p.y
		if l == "vareth":
			p = Vector3(-205.0, 0, 34.0)      # a clearing
			y = g.vareth.terrain.height_at(p.x, p.z) if g.vareth.get("terrain") != null else g.vareth.height_at(p.x, p.z)
		g._place_player(Vector3(p.x, y + 0.6, p.z), 0.0)
		g._update_zone(4.0)
		for i in 40:
			await secs(0.25)
			if g.ear.bed == g.ear.wants() and g.player.is_on_floor(): break
		var n: int = g.ear.steps
		var was: Vector3 = g.player.global_position
		var went := 0.0
		for way in [KEY_W, KEY_S, KEY_A, KEY_D]:      # whichever way is open
			key(way, true)
			await secs(1.6)
			key(way, false)
			went += was.distance_to(g.player.global_position)
			was = g.player.global_position
			if went > 5.0: break
		var on: Array = g.ear._a.filter(func(q): return q.playing and q.volume_db > -25.0)
		ok("air in " + l, g.ear.bed != "" and (Air[l] == "" or g.ear.bed == Air[l]) and on.size() >= 1, "%s %s" % [g.ear.bed, on.map(func(q): return "%.0f dB" % q.volume_db)])
		ok("feet in " + l, went > 3.0 and g.ear.steps - n >= int(went / 3.2) and g.ear.steps - n <= int(went / 0.7) + 2, "%d steps in %.1f m on %s" % [g.ear.steps - n, went, g.ear.ground])
		g.ear._far_t = 0.0
		await secs(0.2)
		if g.ear.FAR.has(l) and (l == "depths" or not g.ear.inside()): ok("far off in " + l, g.ear._far.playing, g.ear.FAR[l][0])
	for k in ["hit_metal", "hit_wood", "hit_flesh", "slam", "warden_roar"]:
		var s = g.combat.CombatAudio.get_sound(k)
		ok("recorded " + k, s != null and s.resource_path.contains("recorded"), "%.1f s" % s.get_length())
	print("SCORE SUMMARY passed=%d failed=%d" % [good, bad])
	get_tree().quit()
