extends Node3D
## Stills of the lead, each clip and each face, in the game's own renderer.  -- --out=<dir> [--who=aera] [--only=face|body]
const Actor := preload("res://scripts/story/actor.gd")
var cam := Camera3D.new()
var a
var out := ""
func arg(k: String, d := "") -> String:
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--" + k + "="): return x.split("=")[1] if x.count("=") == 1 else x.substr(k.length() + 3)
	return d
func _ready() -> void:
	out = arg("out")
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.background_mode = Environment.BG_COLOR
	e.environment.background_color = Color("#566070")
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color("#a9b6c8")
	e.environment.ambient_light_energy = 0.55
	e.environment.tonemap_mode = Environment.TONE_MAPPER_AGX
	add_child(e)
	for q in [[Vector3(-35, -145, 0), Color("#ffe9cf"), 1.5], [Vector3(-20, 40, 0), Color("#8fb0e8"), 0.7]]:
		var l := DirectionalLight3D.new()
		l.rotation_degrees = q[0]
		l.light_color = q[1]
		l.light_energy = q[2]
		l.shadow_enabled = q[2] > 1.0
		add_child(l)
	var f := MeshInstance3D.new()
	f.mesh = PlaneMesh.new()
	f.mesh.size = Vector2(20, 20)
	f.material_override = StandardMaterial3D.new()
	f.material_override.albedo_color = Color("#5b6470")
	add_child(f)
	add_child(cam)
	cam.current = true
	a = Actor.new()
	add_child(a)
	if not a.setup(arg("who", "aera")):
		get_tree().quit(1)
		return
	print("BONES ", a.sk.get_bone_count(), " CLIPS ", a.ap.get_animation_list())
	var only := arg("only")
	if only != "body": await faces()
	if only != "face": await bodies()
	print("LOOK DONE")
	get_tree().quit()
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(out + "/" + n + ".jpg", 0.92)
func faces() -> void:
	a.play("Idle", 0.0)
	cam.fov = 24.0
	for l in a.model.find_children("Life", "", true, false): l.portrait = true
	var i := 0
	for m in [{}, {"smile": 0.8}, {"grief": 0.9}, {"cry": 1.0}, {"stern": 0.9}, {"wide": 0.9}, {"grief": 0.4, "smile": 0.5}]:
		for l in a.model.find_children("Life", "", true, false):
			l.mood = m
			for f in l._feel: l._shape(l._feel[f], float(m.get(f, 0.0)))
		a.weep(1.0 if m.has("cry") else 0.0)
		await get_tree().create_timer(2.6 if m.has("cry") else 0.4).timeout
		var h: Vector3 = a.bone_at("head") + Vector3.UP * 0.05
		cam.look_at_from_position(h + Vector3(0.36, 0.02, -1.0).rotated(Vector3.UP, 0.0), h)
		await snap("f%d" % i)
		i += 1
func bodies() -> void:
	cam.fov = 34.0
	var j := 0
	var cl: Array = arg("clips", "AIdle,AWalk,ARun,ATurnL,ASpeak,AReach,AWeep,AKneel,AKneelWeep,AMourn,ATouchSword,AHoldSword,AWrite,ALaugh,AFlinch,AEmbrace").split(",")
	for c in cl:
		if a.ap == null or not a.has(c): print("NO ", c); continue
		a.play(c, 0.0)
		var n: float = a.ap.get_animation(a._name(c)).length
		for u in [0.35, 0.75]:
			await get_tree().create_timer(maxf(0.05, n * u - a.ap.current_animation_position)).timeout
			var y := 0.9
			cam.look_at_from_position(Vector3(1.5, 1.35, -3.1) if u < 0.5 else Vector3(-2.7, 1.3, -2.0) if j % 2 else Vector3(2.2, 1.4, 2.6), Vector3(0, y, 0))
			await snap("b%02d_%s_%d" % [j, c, int(u * 100)])
		j += 1
