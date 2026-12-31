extends "res://tools/far/far_lab.gd"
## A film of one far region: slow camera moves through it, for --write-movie.
##   far_lab-like: tools/far/tour.tscn -- --land=drowned [--only=2,3]
## [from, to, look from, look to, seconds, lens]: local metres (z without the region's offset)
const SHOTS := {
	"drowned": [
		[Vector3(-2, 27, 34), Vector3(0, 21, 54), Vector3(0, 19, 92), Vector3(0, 20, 92), 6.0, 58.0],
		[Vector3(-26, 44, 92), Vector3(8, 31, 116), Vector3(0, 12, 190), Vector3(0, 12, 196), 7.0, 58.0],
		[Vector3(-6.5, 13.3, 118), Vector3(-3.5, 13.2, 134), Vector3(2, 13, 142), Vector3(0, 13.4, 170), 7.0, 50.0],
		[Vector3(-46, 14.4, 112), Vector3(-40, 14, 140), Vector3(-20, 15, 160), Vector3(-10, 15, 170), 5.0, 55.0],
		[Vector3(118, 6.6, 236), Vector3(104, 5.4, 226), Vector3(90, 5, 214), Vector3(84, 5.6, 206), 7.0, 58.0],
		[Vector3(-130, 18, 206), Vector3(-126, 14.6, 222), Vector3(-124, 14, 250), Vector3(-122, 15, 256), 6.0, 60.0],
		[Vector3(34, 27, 222), Vector3(18, 24, 246), Vector3(-6, 20, 290), Vector3(-6, 20, 300), 6.0, 55.0],
		[Vector3(-9, 23, 306), Vector3(0, 18, 334), Vector3(0, 19, 372), Vector3(0, 19, 372), 6.0, 55.0],
		[Vector3(-14, 21, 408), Vector3(0, 17, 420), Vector3(0, 17, 446), Vector3(0, 20, 450), 7.0, 58.0],
		[Vector3(-16, 15.4, 516), Vector3(-10, 15.4, 508), Vector3(14, 16, 560), Vector3(4, 16, 560), 6.0, 55.0],
		# asked for by number, with --flags=boss.sovereign.defeated: the court with the sea gone
		[Vector3(16, 16.6, 452), Vector3(12, 16.4, 446), Vector3(-10, 21, 402), Vector3(-6, 21, 402), 5.0, 62.0],
		[Vector3(46, 22, 424), Vector3(44, 22, 420), Vector3(18, 21, 376), Vector3(18, 21, 374), 5.0, 62.0]],
	"ashen": [
		[Vector3(-3, 40, 40), Vector3(0, 33, 66), Vector3(0, 24, 130), Vector3(0, 24, 170), 6.0, 58.0],
		[Vector3(34, 46, 118), Vector3(10, 38, 134), Vector3(-6, 21, 196), Vector3(0, 26, 230), 7.0, 58.0],
		[Vector3(-20, 22.4, 172), Vector3(-12, 22.4, 182), Vector3(2, 22.5, 204), Vector3(6, 23, 212), 6.0, 52.0],
		[Vector3(122, 50, 258), Vector3(129, 44, 274), Vector3(140, 36, 306), Vector3(139, 37, 318), 7.0, 60.0],
		[Vector3(-92, 45, 190), Vector3(-104, 43.5, 200), Vector3(-126, 43, 226), Vector3(-126, 43, 226), 6.0, 55.0],
		[Vector3(-22, 52, 262), Vector3(-6, 47, 290), Vector3(0, 40, 400), Vector3(0, 44, 430), 6.0, 55.0],
		[Vector3(-13, 39, 404), Vector3(0, 40, 424), Vector3(0, 43, 460), Vector3(0, 44, 460), 6.0, 58.0],
		[Vector3(-12, 41, 456), Vector3(-6, 39, 462), Vector3(8, 39, 490), Vector3(2, 41, 496), 6.0, 60.0]]}

var _layers: Array = []
func _ready() -> void:
	GameState.use_save_slot("far_tour")
	land = arg("land", "ashen")
	await get_tree().process_frame
	await boot()
	GameState.set_flag("lantern.seen")
	game.hud.visible = false
	game.player.visible = false
	game.motion_lock = true
	_layers = game.find_children("*", "CanvasLayer", true, false) + [game.goal_marker, game.hud, game.toast_box]
	var dark := ColorRect.new()
	dark.color = Color.BLACK
	dark.set_anchors_preset(Control.PRESET_FULL_RECT)
	var l := CanvasLayer.new()
	l.layer = 100
	add_child(l)
	l.add_child(dark)
	var z: float = 700.0 if land == "ashen" else 1500.0
	RenderingServer.frame_pre_draw.connect(_lens)
	var only := arg("only").split(",", false)
	var i := -1
	for s in SHOTS[land]:
		i += 1
		if not only.is_empty() and not str(i) in only or only.is_empty() and i > 9:
			continue
		var off := Vector3(0, 0, z)
		var mid: Vector3 = (s[0] as Vector3).lerp(s[1], 0.5) + off
		game.player.global_position = mid
		game._update_zone(1.0)
		_fov = s[5]
		dark.color.a = 1.0
		for w in 30:
			_aim(s[0] + off, s[2] + off)
			game.player.global_position = mid
			await get_tree().process_frame
		var t := 0.0
		var secs: float = s[4]
		while t < secs:
			var d := get_process_delta_time()
			t += d
			var k := smoothstep(0.0, 1.0, t / secs) * 0.6 + 0.4 * t / secs
			_aim((s[0] as Vector3).lerp(s[1], k) + off, (s[2] as Vector3).lerp(s[3], k) + off)
			game.player.global_position = mid
			dark.color.a = 1.0 - smoothstep(0.0, 0.6, t) * (1.0 - smoothstep(secs - 0.5, secs, t))
			await get_tree().process_frame
			if arg("stills") != "" and t >= secs * 0.55 and t - d < secs * 0.55:
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg(arg("stills") + "/%02d.jpg" % i, 0.93)
	get_tree().quit()

var _xf := Transform3D.IDENTITY
var _fov := 58.0
func _aim(from: Vector3, to: Vector3) -> void:
	from.y = maxf(from.y, game.far.terrain.height_at(from.x, from.z) + 1.5)      # never under the ground
	_xf = Transform3D(Basis.IDENTITY, from).looking_at(to)

## The game sets its own lens every frame: this goes in after it.
func _lens() -> void:
	var r: RID = game.camera.get_camera_rid()
	RenderingServer.camera_set_transform(r, _xf)
	RenderingServer.camera_set_perspective(r, _fov, 0.08, 900.0)
	game.player.visible = false
	for n in _layers:
		if is_instance_valid(n):
			n.visible = false
