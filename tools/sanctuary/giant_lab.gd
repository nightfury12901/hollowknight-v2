extends Node3D
## The Fallen Giant on his own under the Sanctuary's sky, for quick looks.
##   giant_lab.tscn -- --out=<dir> --cams="x,y,z>x,y,z,fov;..."
const Look := preload("res://scripts/visual/golden_look.gd")
func _ready() -> void:
	var out := "user://"
	var cams := "1.5,20,-121>20,60,200,75"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--cams="): cams = a.substr(7)
	var we := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_SKY
	e.sky = Sky.new()
	e.sky.sky_material = Look.sky()
	Look.blend_sky(e.sky.sky_material, 0.0)
	e.fog_enabled = true
	e.fog_light_color = Look.FOG
	e.fog_density = Look.FOG_DENSITY
	Look.grade(e)
	we.environment = e
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Look.SUN_ROT
	sun.light_color = Look.SUN_COL
	sun.light_energy = Look.SUN_ENERGY
	add_child(sun)
	add_child(load("res://scripts/world/sanctuary/giant.gd").new())
	var c := Camera3D.new()
	c.far = 2000.0
	add_child(c)
	c.make_current()
	for i in 20: await get_tree().process_frame
	await get_tree().create_timer(0.8).timeout
	var n := 0
	for s in cams.split(";", false):
		var p := s.replace(">", ",").split_floats(",")
		c.look_at_from_position(Vector3(p[0], p[1], p[2]), Vector3(p[3], p[4], p[5]))
		c.fov = p[6]
		for i in 6: await get_tree().process_frame
		get_viewport().get_texture().get_image().save_jpg("%s/g%d.jpg" % [out, n], 0.92)
		n += 1
	get_tree().quit()
