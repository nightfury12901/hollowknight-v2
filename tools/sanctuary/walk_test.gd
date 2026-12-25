extends Node
## Walks the real controller along routes past the finish-pass pieces (their colliders are new).
##   Godot --headless --path . res://tools/sanctuary/walk_test.tscn -- --only=court,round
const GAME_SCENE := "res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn"
const ROUTES := {
	"court_w": [Vector2(0, 46), Vector2(0, 62), Vector2(-6.4, 71), Vector2(-6.4, 78), Vector2(0, 86), Vector2(0, 97)],
	"court_e": [Vector2(0, 97), Vector2(0, 86), Vector2(6.4, 78), Vector2(6.4, 71), Vector2(0, 62), Vector2(0, 46)],
	"woods": [Vector2(-96, -5), Vector2(-86, -10), Vector2(-78, -9)],
	"arch": [Vector2(-104.5, -7), Vector2(-107, -8.4), Vector2(-111, -9)],
	"tower": [Vector2(-3, -56), Vector2(-9.2, -61), Vector2(-12.5, -62)],
	"stones": [Vector2(-231, -83.5), Vector2(-240, -92), Vector2(-235.5, -87.8)],
	"log": [Vector2(-244, -132), Vector2(-244, -143), Vector2(-244, -153)],
	"round": [Vector2(32, -3), Vector2(39, -4), Vector2(43, -1), Vector2(47, -0.6), Vector2(53, -3)],
	"bridge": [Vector2(-212, -5), Vector2(-223, 20), Vector2(-223.5, 38), Vector2(-213.4, 40), Vector2(-204.5, 41.8), Vector2(-213.4, 40), Vector2(-223.5, 38)],
	"road": [Vector2(-200, -4), Vector2(-211, -5), Vector2(-232, -7), Vector2(-247, -6.2), Vector2(-255, -5.4)],
	"hearth": [Vector2(-327, 13), Vector2(-325, 25), Vector2(-338, 31), Vector2(-350, 44)],
	"tree_up": [Vector2(-331.9, -0.2), Vector2(-326.2, 8.2), Vector2(-327.8, 10.2), Vector2(-328.6, 12.6), Vector2(-328.4, 14.6), Vector2(-326.2, 17.9), Vector2(-323.9, 18.9), Vector2(-321.4, 18.8), Vector2(-319.6, 18.0), Vector2(-311.6, 29.8)],
	"approach": [Vector2(0, -118), Vector2(0, -100), Vector2(0, -80), Vector2(0, -60), Vector2(0, -30)],
	"courtyard": [Vector2(0, -30), Vector2(10.5, -22), Vector2(12, -8), Vector2(6, 6), Vector2(0, 14)],
	"canopy": [Vector2(-219, -62), Vector2(-222, -80), Vector2(-226, -95), Vector2(-226, -108), Vector2(-226, -122), Vector2(-226, -132)],
	"hgate": [Vector2(-276, -2), Vector2(-285, -0.5), Vector2(-292, 0), Vector2(-300, 3), Vector2(-312, 6)],
	"moot": [Vector2(-318, 1), Vector2(-328, 2.5), Vector2(-333, -1)],
	"wheel": [Vector2(-328, 62), Vector2(-334, 72), Vector2(-338, 80)],
	"moon": [Vector2(-409, -106), Vector2(-408, -115), Vector2(-408, -124), Vector2(-411, -128)],
	"steps": [Vector2(-410.6, -140.8), Vector2(-417.1, -149.4), Vector2(-422, -145.6)],
	"grove": [Vector2(-335, -11), Vector2(-352, -30), Vector2(-388, -78), Vector2(-400, -94.5), Vector2(-409, -106), Vector2(-419, -112), Vector2(-420.5, -119)],
	"sanctum": [Vector2(-368, 24), Vector2(-384, 27.3), Vector2(-398, 30), Vector2(-410, 30), Vector2(-419.5, 30)],
}
var game: Control
var bad := 0

func _key(down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = KEY_W
	e.physical_keycode = KEY_W
	e.pressed = down
	Input.parse_input_event(e)

func _ready() -> void:
	GameState.use_save_slot("capture")
	GameState.reset_progress()
	for f in ["boss.sentinel.defeated", "door.vareth_far.open", "zone.vareth_gorge.reached"]:
		GameState.set_flag(f)
	game = (load(GAME_SCENE) as PackedScene).instantiate() as Control
	add_child(game)
	for i in range(12):
		await get_tree().process_frame
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			only = a.trim_prefix("--only=")
	for name: String in ROUTES:
		if only.is_empty() or only.split(",").has(name):
			await _route(name, ROUTES[name])
	print("WT SUMMARY failed=", bad)
	get_tree().quit()

func _route(name: String, pts: Array) -> void:
	var a: Vector2 = pts[0]
	game._place_player(Vector3(a.x, game.hf.height_at(a.x, a.y) + 1.0, a.y), 0.0)
	for i in range(20):
		await get_tree().physics_frame
	for i in range(1, pts.size()):
		var q: Vector2 = pts[i]
		var p := Vector2(game.player.global_position.x, game.player.global_position.z)
		var limit := p.distance_to(q) / 3.0 + 3.0
		var t := 0.0
		_key(true)
		while t < limit:
			game.player_health = game.player_max_health
			p = Vector2(game.player.global_position.x, game.player.global_position.z)
			if p.distance_to(q) < 1.0:
				break
			game.camera_yaw = atan2(p.x - q.x, p.y - q.y)
			await get_tree().physics_frame
			if game.cinematic.active:   # a scripted arrival holds Kael; it is not an obstacle
				game.cinematic.set("skip_requested", true)
				continue
			t += get_physics_process_delta_time()
		_key(false)
		var ok := p.distance_to(q) < 1.0
		if not ok:
			bad += 1
		print("WT ", "PASS" if ok else "FAIL", " ", name, " leg ", i, " to ", q, " at ", game.player.global_position.snapped(Vector3.ONE * 0.1), " %.1fs" % t)
		if not ok:
			print("WT   ui_open=", game.ui_open(), " lock=", game.motion_lock, " cine=", game.cinematic.active, " vel=", game.player.velocity)
			var kc := KinematicCollision3D.new()
			var dir := Vector3(q.x - p.x, 0, q.y - p.y).normalized()
			for up: float in [0.0, 0.1, 0.4, 1.0]:
				var hit: bool = game.player.test_move(game.player.global_transform.translated(Vector3.UP * up), dir * 0.4, kc)
				print("WT   probe +", up, " ", hit, " ", (str(kc.get_collider().get_path()) + " n=" + str(kc.get_normal()) + " at " + str(kc.get_position())) if hit else "")
			for c in game.player.get_slide_collision_count():
				var col = game.player.get_slide_collision(c)
				print("WT   against ", col.get_collider().get_path(), " n=", col.get_normal())
			return
