extends Node3D
## The same person in several held poses, side by side: which one is a man on his knees?
func _ready() -> void:
	var A = load("res://scripts/story/actor.gd")
	var w := WorldEnvironment.new(); var e := Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color("#555a60"); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color.WHITE; e.ambient_light_energy = 0.7; w.environment = e; add_child(w)
	var s := DirectionalLight3D.new(); s.rotation_degrees = Vector3(-40, 150, 0); add_child(s)
	var who := OS.get_cmdline_user_args()[0]
	var i := 0
	for p in [["Fixing_Kneeling", 0.12], ["Fixing_Kneeling", 0.3], ["Fixing_Kneeling", 0.5], ["Fixing_Kneeling", 0.75], ["Crouch_Idle_Loop", 0.2], ["Mx", 0.3], ["Mx", 0.4], ["Mx", 0.5], ["Mx", 0.6], ["Sit", 0.3], ["Yield", 0.6], ["Interact", 0.4]]:
		var n = A.new(); add_child(n); n.setup(who)
		if p[0] == "Mx":
			load("res://scripts/combat/lent_moves.gd").lend(n.model, n.ap, "res://assets/characters/mixamo/people.glb", {"Mx": "MxDieKnees"})
		n.at(Vector3((i % 6) * 1.7 - 4.2, 0, -(i / 6) * 2.6), PI - 0.6)
		n.hold(p[0], p[1])
		var l := Label3D.new(); l.text = "%s %.2f" % p; l.font_size = 40; l.position = n.position + Vector3(0, 2.1, 0); add_child(l)
		i += 1
	var c := Camera3D.new(); c.position = Vector3(0, 2.6, 6.8); c.rotation_degrees.x = -12; c.fov = 60; add_child(c); c.make_current()
	for q in 20: await get_tree().process_frame
	get_viewport().get_texture().get_image().save_jpg(OS.get_cmdline_user_args()[1], 0.9)
	get_tree().quit()
