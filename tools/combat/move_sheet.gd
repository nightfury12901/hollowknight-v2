extends Node
## Contact sheets of Kael's moves for judging poses: every move against a standing foe, frames at even
## steps through the move. Needs a window (not headless); run with --fixed-fps 30.
##   godot --path . --fixed-fps 30 res://tools/combat/move_sheet.tscn -- --out=DIR [--moves=l1,h3] [--foe=hollowed_knight] [--game-cam]

const GAME_SCENE := "res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn"
const Data := preload("res://scripts/combat/attack_data.gd")
const N := 7
var game: Node
var out := "user://moves"
var moves: Array = []
var foe_type := "hollowed_knight"
var game_cam := false
var at := Vector2(1.0, 1.0)
var side := 1.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 100
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.substr(6)
		elif a.begins_with("--moves="):
			moves = Array(a.substr(8).split(","))
		elif a.begins_with("--foe="):
			foe_type = a.substr(6)
		elif a == "--game-cam":
			game_cam = true
	DirAccess.make_dir_recursive_absolute(out)
	GameState.use_save_slot("move_sheet_" + (String(moves[0]) if not moves.is_empty() else "all"))
	GameState.reset_progress()
	for f in ["boss.sentinel.defeated", "boss.gatebreaker.defeated"]:
		GameState.set_flag(f)
	game = (load(GAME_SCENE) as PackedScene).instantiate()
	add_child(game)
	for i in 30:
		await get_tree().physics_frame
	for s in game.combat.Skills.data()["skills"]:
		GameState.set_flag("tech." + String(s["id"]))
	if moves.is_empty():
		moves = Data.ATTACKS.keys() + Data.ACTIONS.keys()
	for m in moves:
		await one(String(m))
	GameState.use_save_slot("main")
	get_tree().quit()

func one(id: String) -> void:
	game.combat_dir.clear_all()
	game.combat.lock_target = null
	game.combat.atk = ""
	game.combat.act_name = ""
	game.combat.stun_t = 0.0
	game.player_health = 100.0
	var y: float = game.hf.height_at(at.x, at.y)
	game._place_player(Vector3(at.x, y + 0.95, at.y), 0.0)
	game.camera_yaw = 0.0
	game.camera_pitch = 0.18
	var f = null
	if foe_type != "none":
		f = game.combat_dir.spawn_single(foe_type, Vector2(at.x, at.y - 2.1 - (1.0 if id in ["thrust", "rheavy"] else 0.0)), 180.0, {"hp_mul": 20.0})
	for i in 14:
		await get_tree().physics_frame
	if f != null:
		f.state = "stagger"
		f.set_meta("stagger_len", 99.0)
		f._play("Idle")
		game.combat.lock_target = f
	var c = game.combat
	var dur := 0.0
	if Data.ATTACKS.has(id):
		dur = float(Data.ATTACKS[id]["dur"])
		if id == "air":
			game.vertical_velocity = 7.0
			for i in 12:
				await get_tree().physics_frame
		c._start(id)
		if id.begins_with("exec") and f != null:
			c.atk_hits[f] = true
			f.begin_execution(game.player.global_position, float(Data.ATTACKS[id]["act"][0]))
	else:
		dur = float(Data.ACTIONS[id]["dur"])
		c.fig_dir = Vector3.BACK
		c.play_action(id)
		c.stun_t = dur if id in ["down", "reel", "flinch"] else 0.0
	var steps := int(ceil(dur * 60.0 / float(N)))
	for k in range(N):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join("%s_%d.png" % [id, k]))
		for i in steps:
			await get_tree().physics_frame

func _process(_d: float) -> void:
	if game == null or not is_instance_valid(game.camera) or game_cam:
		return
	var p: Vector3 = game.player.global_position + Vector3(0, 0.1, -0.8)
	game.camera.global_position = p + Vector3(3.6 * side, 0.7, 1.4)
	game.camera.look_at(p)
	game.camera.fov = 52.0
