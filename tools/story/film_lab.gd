extends "res://tools/far/tour.gd"
## The short pictures of the kingdoms that the endings cut to (chapter9.gd KINGDOMS), as frames for ffmpeg:
##   film_lab.tscn -- --land=vareth --frames=<dir>      then  tools/story/films.sh
## [from, to, look from, look to, lens], in the world's own metres; "!" heights are above the ground there
const FILMS := {
	"sanctuary": [Vector3(30, 26, -66), Vector3(24, 24, -62), Vector3(0, 4, 0), Vector3(0, 5, 0), 52.0],
	"vareth": [Vector3(-286, 33, 64), Vector3(-291, 31, 57), Vector3(-335, 8, -10), Vector3(-335, 10, -10), 55.0],
	"aetherion": [Vector3(168, 78, -34), Vector3(176, 80, -30), Vector3(330, 84, 10), Vector3(330, 88, 10), 48.0],
	"ashen": [Vector3(-26, 44, 792), Vector3(-14, 40, 800), Vector3(0, 14, 892), Vector3(0, 16, 892), 54.0],
	"drowned": [Vector3(30, 42, 1624), Vector3(20, 39, 1630), Vector3(-6, 21, 1696), Vector3(0, 24, 1720), 54.0],
	"frost": [Vector3(20, 80, 2380), Vector3(12, 78, 2390), Vector3(0, 60, 2500), Vector3(0, 62, 2500), 54.0]}

func _ready() -> void:
	GameState.use_save_slot("film_" + arg("slot", arg("land")))
	land = arg("land", "ashen")
	await get_tree().process_frame
	var want := land
	if want in ["sanctuary", "vareth", "aetherion"]: land = "ashen"      # boot() knows the far ones
	await boot()
	land = want
	var s: Array = FILMS[land]
	if arg("at") != "":
		var v := arg("at").split_floats(",")
		s = [Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]), Vector3(v[6], v[7], v[8]), Vector3(v[9], v[10], v[11]), v[12]]
	game.motion_lock = true
	game.player.visible = false
	game.open_far_at(s[0])
	_layers = game.find_children("*", "CanvasLayer", true, false) + [game.goal_marker, game.hud, game.toast_box]
	RenderingServer.frame_pre_draw.connect(_lens)
	var mid: Vector3 = (s[0] as Vector3).lerp(s[1], 0.5)
	_fov = s[4]
	var put := func(k: float):
		_xf = Transform3D(Basis.IDENTITY, (s[0] as Vector3).lerp(s[1], k)).looking_at((s[2] as Vector3).lerp(s[3], k))
		game.player.global_position = mid
		game._update_zone(1.0)
	for w in 90:
		put.call(0.0)
		await get_tree().process_frame
	var n := int(arg("n", "108"))
	for i in n:
		put.call(float(i) / maxf(1.0, n - 1))
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_jpg(arg("frames") + "/%03d.jpg" % i, 0.95)
		await get_tree().process_frame
	get_tree().quit()
