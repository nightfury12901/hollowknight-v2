extends Node
## Does the right music play in the right place, one piece at a time, and does it get there and leave?
##   godot --headless --path . res://tools/audio/score_test.tscn -- --music --no-squads
const GAME := "res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn"
const At := {"sanctuary": Vector3(0, 2, 60), "vareth": Vector3(-300, 2, 0), "aetherion": Vector3(420, 2, 0), "ashen": Vector3(0, 40, 720), "drowned": Vector3(0, 20, 1520), "frost": Vector3(0, 66, 2310), "depths": Vector3(0, 50, 3110)}
var g
var good := 0
var bad := 0
func ok(what: String, y: bool, more := "") -> void:
	if y: good += 1
	else: bad += 1
	print("SCORE ", "PASS " if y else "FAIL ", what, "  ", more)
func secs(s: float) -> void: await get_tree().create_timer(s, true, false, true).timeout
func hears(what: String, piece: String) -> void:
	var m = g.score
	var on: Array = []
	var fine := false
	for i in 60:      # a land may take some seconds to build, and nothing moves while it does
		await secs(0.5)
		on = m._a.filter(func(p): return p.playing)
		fine = m.now == piece and (on.is_empty() if piece == "" else on.size() == 1 and on[0].get_meta("piece") == piece and on[0].volume_db > -3.0 and on[0].get_playback_position() > 0.5)
		if fine: break
	ok(what, fine, "wants '%s', plays %s" % [m.now, on.map(func(p): return "%s %.0f dB at %.1f s" % [p.get_meta("piece"), p.volume_db, p.get_playback_position()])])
func _ready() -> void:
	GameState.use_save_slot("score")
	GameState.reset_progress()
	g = load(GAME).instantiate()
	add_child(g)
	await secs(3.0)
	var S = g.Score
	for p in S.LANDS.values() + S.BOSSES.values() + S.SCENES.values() + [S.FIGHT, "virtutes_vocis", "long_road_ahead"]:
		if p != "" and not ResourceLoader.exists(S.DIR + p + ".ogg"): ok("there is a file for " + p, false)
	g.player_iframes = 9999.0
	g.motion_lock = true
	for l in At:
		var p: Vector3 = At[l]
		if p.z > 600.0: g.open_far_at(p)
		g._place_player(p, 0.0)
		g._update_zone(4.0)
		await hears("in " + l, S.LANDS[l])
	g.score._fight_t = 8.0
	await hears("a fight", S.FIGHT)
	g.score._fight_t = 0.0
	for k in ["hollow_king", "first_kael"]:
		g.current_encounter = k
		g.enemy_dead = false
		await hears("against " + k, S.BOSSES[k])
	g.current_encounter = ""
	g.enemy_dead = true
	for e in ["memory_warden"]: ok("its fights are named", S.BOSSES.has(e))
	g.cinematic.cine_id = "end_guardian"
	g.cinematic.active = true
	g.cinematic.set_process(false)
	await hears("the first ending", "rites")
	g.cinematic.cine_id = "empty_seat"
	await hears("the empty chair: nothing", "")
	g.cinematic.active = false
	g.score.only = "long_road_ahead"
	await hears("the credits", "long_road_ahead")
	g.score.only = ""
	await hears("and back in the land", S.LANDS["depths"])
	for enc in g.encounters:
		var kind := String(g.encounters[enc]["kind"])
		if float(g.encounters[enc]["health"]) > 400.0: ok("boss has its music: " + enc, S.BOSSES.has(enc) or S.BOSSES.has(kind), kind)
	print("SCORE SUMMARY passed=%d failed=%d" % [good, bad])
	get_tree().quit()
