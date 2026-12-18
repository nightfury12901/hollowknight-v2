extends Node

func _ready() -> void:
	var packed = load("res://dark knight 3d model.glb")
	print("LOAD_RES=", packed)
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	var err := doc.append_from_file(ProjectSettings.globalize_path("res://dark knight 3d model.glb"), state)
	var model: Node3D = doc.generate_scene(state) if err == OK else null
	if model == null:
		print("FAILED")
		get_tree().quit()
		return
	var mi := model.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	var mat := mi.get_active_material(0)
	print("MAT=", mat, " class=", mat.get_class() if mat else "none")
	if mat is StandardMaterial3D:
		var sm := mat as StandardMaterial3D
		print("ALBEDO_TEX=", sm.albedo_texture, " ROUGH=", sm.roughness, " METAL=", sm.metallic, " EMISSION=", sm.emission_enabled)

	var vp := SubViewport.new()
	vp.size = Vector2i(960, 540)
	vp.own_world_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)

	var env := WorldEnvironment.new()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.05, 0.07, 0.12)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.6, 0.65, 0.75)
	e.ambient_light_energy = 1.2
	env.environment = e
	vp.add_child(env)

	var dl := DirectionalLight3D.new()
	dl.rotation_degrees = Vector3(-35, 30, 0)
	dl.light_energy = 2.0
	vp.add_child(dl)

	# Show 4 views side by side: +Z facing cam (rot 0), -Z facing cam (rot PI), +X (rot PI/2), -X (rot -PI/2)
	var angles := [0.0, PI, PI * 0.5, -PI * 0.5]
	for i in 4:
		var inst := model.duplicate() as Node3D
		inst.position = Vector3(-1.5 + float(i) * 1.0, 0.0, 0.0)
		inst.rotation.y = angles[i]
		vp.add_child(inst)

	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 0.6, 2.8)
	cam.look_at(Vector3(0.0, 0.5, 0.0), Vector3.UP)
	vp.add_child(cam)

	var tr := TextureRect.new()
	tr.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tr.texture = vp.get_texture()
	add_child(tr)

	await get_tree().process_frame
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	img.save_png(r"C:\Users\CHINMAY MISHRA\.gemini\antigravity\brain\2b7ea93a-7642-4ad0-b96f-2308800c3f67\scratch\glb_views.png")
	print("SAVED_VIEWS")
	get_tree().quit()
