extends Node
## Motion seen from the side, frame by frame, in the real game: the way to judge a run, a blow or a root.
##   godot --path . --fixed-fps 30 --resolution 640x400 res://tools/combat/motion_strip.tscn -- --shots=DIR [--only=run,cuts,...]
const GAME_SCENE := "res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn"
var game
var dir := ""
var only: PackedStringArray = []
var who := "kael"
var side := 1.0
var far := 3.6
var up := 0.1
var fixed = null
var part := ""
var n := 0
var every := 1
var fr := 0
var heading := Vector3(0, 0, 1)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="): dir = a.substr(8)
		elif a.begins_with("--only="): only = a.substr(7).split(",")
	DirAccess.make_dir_recursive_absolute(dir)
	GameState.use_save_slot("motion_strip")
	GameState.reset_progress()
	for f in ["boss.sentinel.defeated", "zone.vareth.sanctum", "puzzle.v_seals.solved", "vareth.sanctum.descent", "puzzle.v_heartwood.solved"]:
		GameState.set_flag(f)
	game = (load(GAME_SCENE) as PackedScene).instantiate()
	add_child(game)
	await _wait(1.0)
	await _run()
	print("STRIP done ", n)
	get_tree().quit()

func _wait(s: float) -> void: await _count(int(s * 30.0))
func _count(k: int) -> void:
	for i in k: await get_tree().process_frame

func key(k: Key, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = down
	Input.parse_input_event(e)

func click(b := MOUSE_BUTTON_LEFT) -> void:
	for d in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = b
		e.pressed = d
		Input.parse_input_event(e)
		await _count(2)

func film(name_: String, ev := 1) -> void:
	part = name_
	n = 0
	fr = 0
	every = ev
func cut() -> void: part = ""

func want(s: String) -> bool: return only.is_empty() or s in only

func _process(_d: float) -> void:
	if game == null or not is_instance_valid(game) or game.get("player") == null: return
	var cam: Camera3D = game.camera
	if cam == null or part == "": return
	var o: Vector3
	var f: Vector3
	if fixed != null:
		o = fixed
		f = Vector3(0, 0, -1)
	else:
		var b: Node3D = game.player if who == "kael" else game.enemy
		o = b.global_position
		f = -b.global_basis.z if who == "boss" else game.player.global_basis.z
		if who == "kael" and part in ["run", "sprint"]:
			var v: Vector3 = game.player.velocity * Vector3(1, 0, 1)
			if v.length() > 1.0: heading = v.normalized()
			f = heading
	f.y = 0.0
	f = f.normalized()
	cam.global_position = o + f.cross(Vector3.UP) * far * side + Vector3.UP * up
	cam.look_at(o + Vector3.UP * up * 0.4, Vector3.UP)
	cam.fov = 50.0
	fr += 1
	if part in ["run", "sprint"] and game.kael_model != null:
		var k = game.kael_model
		print("RUN %s f%d v %.1f phase %.2f key %s zL %.2f zR %.2f yL %.2f yR %.2f" % [part, n, k.speed, fposmod(k.phase, 1.0), k.key, k._bp("foot_l").z, k._bp("foot_r").z, k._bp("foot_l").y, k._bp("foot_r").y])
	if fr % every == 0:
		_shot("%s/%s_%03d.jpg" % [dir, part, n])
		n += 1

func _shot(p: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(p, 0.85)

func _run() -> void:
	game.set_process_input(true)
	var A := Vector3(-440.0, -23.0, -24.0)
	if want("run") or want("sprint") or want("cuts") or want("heavy") or want("hurt") or want("back"):
		GameState.set_flag("boss.monarch.defeated")
		GameState.set_flag("boss.monarch.choice_made")
		game._place_player(Vector3(-425.0, -23.0, -38.0), PI * 0.5)
		game.camera_yaw = PI * 0.5
		await _wait(1.0)
	for e in [["run", false], ["sprint", true]]:
		if want(e[0]):
			game._place_player(Vector3(-425.0, -23.0, -38.0), PI * 0.5)
			game.camera_yaw = PI * 0.5
			await _wait(0.4)
			key(KEY_W, true)
			key(KEY_SHIFT, e[1])
			film(e[0])
			await _count(50)
			key(KEY_W, false)
			key(KEY_SHIFT, false)
			await _count(12)
			cut()
	if want("cuts"):
		game._place_player(Vector3(-438.0, -23.0, -38.0), PI * 0.5)
		await _wait(0.5)
		film("cuts")
		for i in 4:
			await click()
			await _count(9)
		await _count(16)
		cut()
	if want("heavy"):
		await _wait(0.6)
		film("heavy")
		await click(MOUSE_BUTTON_RIGHT)
		await _count(40)
		cut()
	if want("hurt"):
		await _wait(0.5)
		film("flinch")
		game.boss_blow(6.0, game.player.global_basis.z, {"heavy": false})
		await _count(20)
		cut()
		await _wait(1.0)
		far = 7.0
		film("hurl")
		game.player_iframes = 0.0
		game.boss_blow(6.0, game.player.global_basis.z, {"heavy": true, "unblockable": true})
		game.combat.clash.hurl(game.player.global_basis.z, 10.0, 6.0)
		await _count(70)
		cut()
	if want("m_walk") or want("m_charge") or want("m_hits") or want("m_blows"):
		game._place_player(Vector3(-440.0, -23.0, -26.0), 0.0)
		game.start_encounter("monarch")
		await _wait(1.0)
		var m = game.monarch
		m.state = "chase"
		m.cooldown = 99.0
		m.body_root.visible = true
		who = "boss"
		far = 9.5
		up = 1.6
		game.player_health = 9999.0
		if want("m_walk"):
			game.enemy.global_position = Vector3(-440.0, game.enemy.global_position.y, -44.0)
			film("m_walk", 2)
			for i in 90:
				m.cooldown = 99.0
				game._place_player(Vector3(-440.0, -23.0, -25.0), 0.0)
				await _count(1)
			cut()
		if want("m_charge"):
			game.enemy.global_position = Vector3(-440.0, game.enemy.global_position.y, -44.0)
			game._place_player(Vector3(-440.0, -23.0, -24.0), 0.0)
			m._start_charge(Vector3(0, 0, 1))
			film("m_charge")
			await _count(80)
			cut()
		if want("m_blows"):
			for a in ["bash", "cross", "backhand", "pounce", "hunt"]:
				m.chain = []
				m.string_n = 0
				m.state = "chase"
				game.enemy.global_position = Vector3(-440.0, game.enemy.global_position.y, -42.0)
				game._place_player(Vector3(-440.0, -23.0, -34.0 if a in ["pounce", "hunt"] else -37.0), 0.0)
				await _count(3)
				m._launch(a, Vector3(0, 0, 1))
				film("b_" + a)
				await _count(45)
				cut()
				await _count(30)
		if want("m_hits"):
			m.state = "chase"
			m.cooldown = 99.0
			game.enemy.global_position = Vector3(-440.0, game.enemy.global_position.y, -36.0)
			game._place_player(game.enemy.global_position + Vector3(0, -0.2, 2.2), 0.0)
			await _wait(0.8)
			film("m_hits")
			for i in 4:
				m.cooldown = 99.0
				await click()
				await _count(10)
			await _count(20)
			cut()
	if want("roots"):
		fixed = Vector3(-439.0, -23.0, -37.5)
		who = "kael"
		far = 9.0
		up = 1.5
		if game.monarch == null:
			game._place_player(Vector3(-440.0, -23.0, -24.0), 0.0)
			game.start_encounter("monarch")
			await _wait(1.0)
		var m = game.monarch
		m.state = "chase"
		m.cooldown = 99.0
		game.enemy.global_position = Vector3(-440.0, game.enemy.global_position.y, -45.0)
		game._place_player(Vector3(-452.0, -23.0, -24.0), 0.0)
		game.enemy.global_position.z = -50.0
		m.state = "stagger"
		m.open_len = 60.0
		m.t = 0.0
		film("r_erupt")
		m._add_hazard(Vector3(-440.0, -24.0, -36.0), "erupt", 0.2)
		m._add_hazard(Vector3(-438.0, -24.0, -39.5), "snare", 0.35)
		await _count(48)
		cut()
		film("r_fall")
		m._add_hazard(Vector3(-440.0, -24.0, -36.0), "fall", 0.6)
		await _count(40)
		cut()
		far = 6.0
		film("r_wall")
		game.monarch_grove().open_nodes(100.0)
		fixed = game.monarch_grove().NODES[1] + Vector3.UP
		await _count(50)
		game.monarch_grove().burst_node(game.monarch_grove().nodes[1])
		await _count(30)
		fixed = Vector3(-439.0, -23.0, -37.5)
		cut()
		far = 14.0
		film("r_tide", 2)
		game.monarch_grove().tide(Vector3(-440.0, -24.0, -45.0), 8.5, 2)
		for i in 80:
			m.cooldown = 99.0
			await _count(1)
		cut()
		far = 15.0
		up = 7.0
		fixed = Vector3(-440.0, -23.0, -40.0)
		film("r_giants", 6)
		game.monarch_grove().set_stage("last_root")
		for i in 150:
			m.cooldown = 99.0
			await _count(1)
		cut()
