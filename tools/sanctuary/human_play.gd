extends Node
## Plays the game at a person's pace: real keys, the game's own camera and HUD, looking around at
## each stop. Saves a picture every couple of seconds and logs anything a player would trip over.
##   Godot --path . res://tools/sanctuary/human_play.tscn -- --run=start --out=C:/somewhere
const GAME_SCENE := "res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn"
## A stop is Vector2 (walk there), Vector3 (walk there, then look around), or [Vector3] (be placed there, look, wander).
const RUNS := {
	"lock": [[Vector3(-446, -3, 30)], Vector2(-450, 33), Vector2(-455, 32), Vector2(-459, 30)],
	"lock2": [[Vector3(-446, -3, 30)], Vector2(-450, 26), Vector2(-455, 28), Vector2(-458, 30), Vector2(-458, 20), Vector2(-452, 16), Vector2(-452, 2)],
	"ravine1": [[Vector3(76, -7.5, -20)], Vector2(64, -20), [Vector3(74, -6.5, -26)], Vector2(70, -33)],
	"ravine2": [[Vector3(74, -6.5, -26)], Vector2(78, -34), [Vector3(78, -8, -6)], Vector2(92, -6)],
	"ravine3": [[Vector3(74, -9, 12)], Vector2(64, 14), [Vector3(74, -9, 12)], Vector2(76, 44)],
	"start": [Vector2(0, -100), Vector3(0, 0, -82), Vector2(0, -66), Vector3(-6, 0, -50), Vector2(0, -36), Vector3(0, 0, -20), Vector2(9, -14), Vector2(12, 0),
		Vector3(6, 0, 8), Vector2(0, 16), Vector3(-12, 0, 16), Vector2(0, 30), Vector2(0, 46), Vector3(0, 0, 60), Vector2(6.4, 72), Vector3(6.4, 0, 78), Vector3(0, 0, 90)],
	"sides": [[Vector3(20, 1, -3)], Vector2(32, -3), Vector3(41, 0, -3), Vector2(44, -14), Vector3(44, 0, -24), Vector3(44, 0, -32), Vector2(44, -22), Vector2(52, -11), Vector3(68, 0, -11), Vector3(76, 0, -11),
		[Vector3(-24, 1, -6)], Vector2(-36, 4), Vector3(-52, 0, 24), Vector2(-52, 6), Vector2(-60, -8), Vector3(-74, 0, -20), Vector2(-72, -34), Vector3(-77, 0, -38), Vector3(-82, 0, -37), Vector2(-74, -24), Vector2(-86, -10), Vector3(-100, 0, -5)],
	"inside": [[Vector3(0, -21, 68)], [Vector3(20, -20.5, 67)], [Vector3(0, -21, 50)], [Vector3(-25, -20, 50)], [Vector3(-34, -21, 31)], [Vector3(-51, -21, 28)], [Vector3(-16, -21, 21)], [Vector3(0, -21, 28)], [Vector3(0, -22, 6)],
		[Vector3(-51, -10, 32)], [Vector3(46, -5, -33)], [Vector3(-275, -17, -40)], [Vector3(-450, -3, 30)], [Vector3(-452, -3, 0)], [Vector3(-422, -11, -3)], [Vector3(-406, -23, -34)]],
	"aeth_a": [[Vector3(110, 53, -4)], Vector2(136, -4), Vector3(150, 0, -8), Vector2(176, -4), Vector2(216, -4), Vector3(230, 0, -4), Vector2(262, -4), Vector3(284, 0, -4), Vector2(302, -4), Vector2(311, -8), Vector2(328, -8), Vector2(335, -12.6), Vector2(345, -8), Vector3(360, 0, -8),
		Vector2(374, -30), Vector2(374, -62), Vector2(374, -80), Vector2(374, -106), Vector3(374, 0, -115.4)],
	"aeth_b": [[Vector3(230, 67, -4)], Vector2(236, -40), Vector2(238, -68), Vector2(246, -84), Vector3(236, 0, -96), [Vector3(232, 67, 0)], Vector2(238, 48), Vector2(228, 62), Vector3(236, 0, 76), [Vector3(294, 67, -40)], Vector2(290, -64), Vector2(290, -80), Vector3(304, 0, -82), Vector3(304, 0, -90),
		[Vector3(370, 85, 29)], Vector2(370, 44), Vector3(374, 0, 58), [Vector3(395, 93, 79)], [Vector3(352, 99, 88)], Vector2(354, 100), Vector3(368, 0, 110.6)],
	"aeth_c": [[Vector3(400, 85, -12)], Vector2(408, -10), Vector2(425, -10), Vector3(455, 0, -10), Vector2(470, -10), Vector3(480, 0, -10), Vector2(490, -13), Vector2(499, -21), Vector3(499, 0, -30), Vector2(499, -20), Vector2(499, 0), Vector3(499, 0, 9), Vector2(499, 0), Vector2(512, -6), Vector2(521, -10), Vector3(531, 0, -10),
		[Vector3(536, 129, -10)], Vector3(562, 0, -10), [Vector3(456, 85, -4)], Vector2(464, 30), Vector3(479, 0, 53)],
	"vareth_a": [[Vector3(-126, 9, -12)], Vector2(-150, -12), Vector3(-172, 0, -9.5), Vector2(-200, -4), Vector3(-212, 0, -5), Vector2(-223, 20), Vector3(-224, 0, 36), Vector2(-213.4, 40), Vector3(-203, 0, 42), Vector2(-213.4, 40), Vector2(-223, 20),
		Vector2(-222, -6), Vector2(-219, -58), Vector3(-222, 0, -80), Vector2(-226, -108), Vector3(-226, 0, -132), [Vector3(-236, 6, -7)], Vector3(-248, 0, -6), Vector2(-256, -5)],
	"vareth_b": [[Vector3(-276, 6, -2)], Vector2(-292, 0), Vector3(-312, 0, 4), Vector2(-318, 8), Vector2(-325, 25), Vector3(-312, 0, 42), Vector3(-300, 0, 48), Vector2(-318, 40), Vector2(-328, 62), Vector3(-336, 0, 76), Vector3(-318, 0, 104),
		[Vector3(-335, 7, -11)], Vector2(-352, -30), Vector3(-370, 0, -54), Vector2(-388, -78), Vector2(-400, -94.5), Vector3(-409, 0, -106), Vector2(-419, -112), Vector3(-420.5, 0, -119), [Vector3(-368, 7, 24)], Vector2(-384, 27.3), Vector3(-398, 0, 30), Vector2(-412, 30),
		[Vector3(-440, -22, -34)], [Vector3(-430, 3, 166)]],
}
var game: Control
var out := ""
var shot := 0
var since := 0.0
var issues := 0
var near_cam := 0.0
var clock := 0.0
var where := ""

func _press(key: int, down: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = key
	e.physical_keycode = key
	e.pressed = down
	Input.parse_input_event(e)

func _issue(kind: String, more := "") -> void:
	issues += 1
	print("HP ISSUE ", kind, " at ", game.player.global_position.snapped(Vector3.ONE * 0.1), " near ", where, " pic ", shot, " ", more)

func _snap() -> void:
	shot += 1
	since = 0.0
	if DisplayServer.get_name() == "headless":
		return
	var im := get_viewport().get_texture().get_image()
	im.resize(960, 540)
	im.save_jpg("%s/%03d.jpg" % [out, shot], 0.85)
	print("HP PIC ", shot, " ", game.player.global_position.snapped(Vector3.ONE * 0.1), " ", where)

## One tick of living in the world: watch the frame, the camera and the feet.
func _live() -> float:
	await get_tree().physics_frame
	var d := get_physics_process_delta_time()
	clock += d
	since += d
	game.player_health = game.player_max_health
	var reach: float = game.camera.global_position.distance_to(game.player.global_position + Vector3.UP * 1.2)
	near_cam = near_cam + d if reach < 1.3 and not game.cinematic.active else 0.0
	if near_cam > 0.7:
		near_cam = -4.0
		_issue("camera jammed close", "len=%.2f" % reach)
	if since > 2.4:
		_snap()
	return d

func _turn(to: float, speed := 1.9) -> void:
	while absf(angle_difference(game.camera_yaw, to)) > 0.03:
		var d: float = await _live()
		game.camera_yaw = rotate_toward(game.camera_yaw, to, speed * d)

func _look_around() -> void:
	var y0: float = game.camera_yaw
	for a: float in [1.4, 2.9, 4.4]:
		await _turn(y0 + a)
		for i in range(12):
			await _live()
		_snap()
	await _turn(y0)

func _walk(q: Vector2) -> void:
	where = str(q).replace(" ", "")
	var p := Vector2(game.player.global_position.x, game.player.global_position.z)
	var best := p.distance_to(q)
	var stuck := 0.0
	var dodge := 0.0
	var side := 1.0
	var tries := 0
	var total := 0.0
	_press(KEY_W, true)
	while true:
		var d: float = await _live()
		p = Vector2(game.player.global_position.x, game.player.global_position.z)
		var left := p.distance_to(q)
		if left < 1.2:
			break
		if game.cinematic.active:
			continue
		total += d
		var want := atan2(p.x - q.x, p.y - q.y)
		if dodge > 0.0:      # step round it, as anyone would
			dodge -= d
			want += side * 1.15
		game.camera_yaw = rotate_toward(game.camera_yaw, want, 3.4 * d)
		if left < best - 0.15:
			best = left
			stuck = 0.0
		else:
			stuck += d
		if stuck > 1.6 and dodge <= 0.0:
			tries += 1
			stuck = 0.0
			side = -side
			dodge = 0.9 + 0.35 * tries
			best = left + 3.0
			var what := ""
			for i in game.player.get_slide_collision_count():
				var k = game.player.get_slide_collision(i)
				if k.get_normal().y < 0.6:
					what = String(k.get_collider().get_path()).get_slice("World3D/World/", 1) + " at " + str(k.get_position().snapped(Vector3.ONE * 0.1))
			print("HP bump ", tries, " at ", game.player.global_position.snapped(Vector3.ONE * 0.1), " to ", q, " ", what, " ui=", game.ui_open())
			_press(KEY_SPACE, true)
			for i in range(5):
				await _live()
			_press(KEY_SPACE, false)
		if tries >= 6 or total > 45.0:
			_press(KEY_W, false)
			_snap()
			_issue("could not reach", str(q) + " left=%.1f" % left)
			await _place(Vector3(q.x, game.hf.height_at(q.x, q.y) + 1.0, q.y))
			return
	_press(KEY_W, false)

func _place(p: Vector3) -> void:
	game._place_player(p, game.camera_yaw)
	for i in range(25):
		await _live()

func _ready() -> void:
	var run := "start"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--run="):
			run = a.trim_prefix("--run=")
		elif a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	GameState.use_save_slot("capture")
	GameState.reset_progress()
	if run != "start":
		for f in ["boss.sentinel.defeated", "door.vareth_far.open", "zone.vareth_gorge.reached", "path.woods_roots.cut"]:
			GameState.set_flag(f)
	if run.begins_with("aeth"):
		for f in ["puzzle.a_bridge.solved", "sanctum.a_doors.open", "puzzle.a_crown.solved", "route.aetherion_lift.counterweight"]:
			GameState.set_flag(f)
	game = (load(GAME_SCENE) as PackedScene).instantiate() as Control
	add_child(game)
	for i in range(30):
		await get_tree().process_frame
	print("HP BEGIN ", run, " at ", game.player.global_position, " ui=", game.ui_open(), " cine=", game.cinematic.active)
	var wait := 0.0
	while (game.cinematic.active or game.ui_open()) and wait < 25.0:
		wait += await _live()
	for stop in RUNS[run]:
		if stop is Array:
			where = str(stop[0])
			await _place(stop[0])
			var y: float = game.player.global_position.y
			if y < (stop[0] as Vector3).y - 5.0:
				_issue("fell", "y=%.1f" % y)
			await _look_around()
		elif stop is Vector3:
			await _walk(Vector2(stop.x, stop.z))
			await _look_around()
		else:
			await _walk(stop)
	_snap()
	print("HP SUMMARY ", run, " pics=", shot, " issues=", issues, " seconds=%.0f" % clock)
	get_tree().quit()
