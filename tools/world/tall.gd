extends Node
## Films any test scene upright (9:16), for --write-movie:
##   tall.tscn --resolution 1080x1920 -- --scene=res://tools/combat/combat_suite.tscn --only=duel --who=tyrant --show [--hud] [--lens=84] [--cut=30]
## The size comes from an override.cfg that is there only while filming (display/window/size/viewport_* 1080 x 1920, borderless).
## The picture is taller than the game's, so the lens opens up; menus and bars are left out unless --hud. --cut ends it after so many seconds.
var lens := 0.0
var hud := false
var cut := 0.0
var n := 0
var _out: Array = []

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	process_priority = 1000
	var scene := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--scene="): scene = a.trim_prefix("--scene=")
		elif a.begins_with("--lens="): lens = float(a.trim_prefix("--lens="))
		elif a.begins_with("--cut="): cut = float(a.trim_prefix("--cut="))
		elif a == "--hud": hud = true
	RenderingServer.frame_pre_draw.connect(_draw_)
	add_child((load(scene) as PackedScene).instantiate())
	print("TALL ", get_viewport().get_visible_rect().size, " ", DisplayServer.window_get_size())

func _process(_d: float) -> void:
	n += 1
	if n % 20 == 0:      # last in the line, after whatever the scene itself sets
		RenderingServer.frame_pre_draw.disconnect(_draw_)
		RenderingServer.frame_pre_draw.connect(_draw_)
	if cut > 0.0 and n > cut * Engine.get_frames_per_second() and n > cut * 30.0:
		get_tree().quit()

func _draw_() -> void:
	var cam := get_viewport().get_camera_3d()
	if cam != null:
		var f := lens if lens > 0.0 else clampf(rad_to_deg(2.0 * atan(tan(deg_to_rad(cam.fov * 0.5)) * 1.55)), 40.0, 92.0)
		RenderingServer.camera_set_perspective(cam.get_camera_rid(), f, cam.near, cam.far)
	if hud:
		return
	if n % 10 == 1 or _out.is_empty():
		_out = get_tree().root.find_children("*", "CanvasLayer", true, false)
		var g = get_child(0).get("game") if get_child_count() > 0 else null
		if g != null and is_instance_valid(g):
			_out += [g.get("hud"), g.get("goal_marker"), g.get("toast_box")]
			_out += g.find_children("*", "Control", true, false).filter(func(c): return c.get_script() != null)
	for q in _out:
		if q != null and is_instance_valid(q) and q.visible: q.visible = false
