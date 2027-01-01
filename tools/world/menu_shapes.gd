extends Node
## The start screen in several window shapes, with each of its pages.  menu_shapes.tscn -- --out=<dir>
func _ready() -> void:
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
	var m = load("res://scenes/main/main_menu.tscn").instantiate()
	add_child(m)
	var i := 0
	for s in [[Vector2i(1920, 1080), ""], [Vector2i(1920, 1080), "page"], [Vector2i(1920, 1080), "confirm"], [Vector2i(1366, 768), ""], [Vector2i(1280, 960), ""], [Vector2i(1920, 800), ""]]:
		DisplayServer.window_set_size(s[0])
		m._show(m._page if s[1] == "page" else m._confirm if s[1] == "confirm" else null)
		for n in 25: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(out + "/shape%d.png" % i)
		i += 1
	var t := Time.get_ticks_usec()
	for n in 120: await get_tree().process_frame
	print("SHAPES ", i, " ms a frame ", (Time.get_ticks_usec() - t) / 120000.0, " ", RenderingServer.get_current_rendering_method())
	get_tree().quit()
