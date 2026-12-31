extends "res://tools/vareth/vareth_test.gd"
## Looks at and plays the two far regions.
##   far_lab.tscn -- --land=ashen --look="x,y,z,yaw,pitch;..." --stills=<dir>     free camera, local coordinates (y ! = above ground)
##   far_lab.tscn -- --land=ashen --play=<test,test>                             tests in tools/far/play_<land>.gd
##   --flags=a,b,c   set before the region is built      --slot=<name>

func arg(n: String, d := "") -> String:
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--" + n + "="):
			return x.substr(n.length() + 3)
	return d

var land := "ashen"
func _run() -> void:
	GameState.use_save_slot("far_lab_" + arg("slot", "a"))
	land = arg("land", "ashen")
	await boot()
	var play := arg("play")
	if play != "":
		var t = load("res://tools/far/play_%s.gd" % land).new()
		t.t = self
		t.g = game
		add_child(t)
		for id in play.split(","):
			print("== ", id)
			await t.call("t_" + id)
		return
	var dir := arg("stills")
	var i := 0
	for s in arg("look").split(";", false):
		var v := s.split(",")
		var z: float = float(v[2]) + game.far.Z0
		var y: float = game.far.terrain.height_at(float(v[0]), z) + float(v[1].substr(1)) if v[1].begins_with("!") else float(v[1])
		var p := Vector3(float(v[0]), y, z)
		game.motion_lock = true
		game.player.global_position = Vector3(p.x, maxf(p.y - 3.0, -100.0), p.z)
		game.player.visible = false
		game.hud.visible = false
		var c := Camera3D.new()
		add_child(c)
		c.fov = float(v[5]) if v.size() > 5 else 62.0
		c.far = 900.0
		c.global_position = p
		c.rotation_degrees = Vector3(float(v[4]), float(v[3]) , 0)
		c.make_current()
		game._update_zone(1.0)
		await _frames(26)
		get_viewport().get_texture().get_image().save_jpg(dir + "/%02d.jpg" % i, 0.9)
		i += 1
		c.queue_free()

func boot() -> void:
	GameState.reset_progress()
	for f in (["boss.sentinel.defeated", "region.sanctuary.complete", "boss.monarch.defeated", "boss.monarch.choice_made", "boss.warden.defeated"] + Array(arg("flags").split(",", false))):
		GameState.set_flag(f)
	GameState.checkpoint = {"pos": [0.0, 36.0, 712.0 if land == "ashen" else 1512.0], "yaw": PI, "label": "far"}
	GameState.save_game()
	GameState.continue_requested = true
	var sc = load("res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn").instantiate()
	get_tree().root.add_child(sc)
	game = sc
	await _frames(40)
