extends "res://tools/world/photos.gd"
## The picture behind the start screen (scripts/main/main_menu.gd): the giant over the Sanctuary, Kael before it, and the same
## picture once more with the sky cut out. Also clicks through the journal and a talk as a player would, and prints memory.
##   title_shot.tscn -- --out=<dir> --views="from > at,lens > kael,yaw;..."
func mem(what: String) -> void:
	print("MEM %s static %d MB, video %d MB (textures %d, buffers %d), nodes %d, programs canvas %d mesh %d surface %d draw %d special %d" % [what, OS.get_static_memory_usage() >> 20, int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)) >> 20, int(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)) >> 20, int(Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED)) >> 20, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_CANVAS)), int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_MESH)), int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SURFACE)), int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_DRAW)), int(Performance.get_monitor(Performance.PIPELINE_COMPILATIONS_SPECIALIZATION))])

func click(p: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = p
	m.global_position = p
	get_viewport().push_input(m, true)
	for down in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = down
		b.position = p
		b.global_position = p
		get_viewport().push_input(b, true)
		await get_tree().process_frame

func tried(what: String, ok: bool) -> void: print("CLICK ", "PASS " if ok else "FAIL ", what)

func clicks() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	game._open_journal()
	await _frames(4)
	var j = game.journal_ui
	for t in [3, 1, 2, 0]:
		await click((j._tabs.get_child(t) as Control).get_global_rect().get_center())
		tried("journal section %d" % t, j.tab == t)
	var rows: Array = range(j._entries.size()).filter(func(i): return j._entries[i] != "")
	for i in [rows[-1], rows[0]]:
		await click(j._list.get_global_rect().position + j._list.get_item_rect(i).get_center())
		tried("journal entry %d of %d" % [i, j._entries.size()], Array(j._list.get_selected_items()) == [i])
	tried("a click on the page leaves it open", j.active)
	await click(Vector2(6, 6))
	tried("a click beside the page closes it", not j.active and not get_tree().paused)
	game._open_journal()
	await _frames(2)
	j.handle_input(_key(KEY_E))
	tried("keys still work", j.tab == 1)
	j.handle_input(_key(KEY_J))
	tried("J still closes", not j.active)
	game.start_dialogue(arg("npc", "ilyra"))
	var d = game.dialogue_ui
	for i in 60:
		if not d.active or d.choosing(): break
		await click(Vector2(640, 200))
		tried("the click that brings the answers does not pick one", d.active) if d.choosing() else null
	tried("answers are on the page", d.choosing())
	if d.choosing():
		var was: Variant = d.node
		await _frames(3)
		await click((d._choices_box.get_child(0) as Control).get_global_rect().get_center())
		tried("an answer can be clicked", not d.active or d.node != was)
	if d.active: d._end()
	await _frames(3)

func _key(k: int) -> InputEventKey:
	var e := InputEventKey.new()
	e.keycode = k
	e.pressed = true
	return e

func _run() -> void:
	land = "sanctuary"
	GameState.use_save_slot("title_shot")
	await boot()
	mem("loaded")
	if not "--no-clicks" in OS.get_cmdline_user_args(): await clicks()
	var i := 0
	for s in arg("views").split(";", false):
		var e := s.split(">")
		var from := spot(e[0])
		var at := spot(e[1])
		var k := spot(e[2])
		var lens := float(e[1].split(",")[3])
		var xf := Transform3D(Basis.IDENTITY, from).looking_at(at)
		game._place_player(k, deg_to_rad(float(e[2].split(",")[3])))
		for n in 150: await get_tree().process_frame
		for q in game.find_children("*", "GPUParticles3D", true, false) + game.find_children("*", "CPUParticles3D", true, false): q.visible = false      # the start screen has its own snow
		for q in game.find_children("*", "MeshInstance3D", true, false):      # and its own sky: no day-lit cloud banks
			var qm: Material = (q as MeshInstance3D).material_override
			if qm is ShaderMaterial and qm.shader != null and qm.shader.resource_path.ends_with("giant_cloud.gdshader"): q.visible = false
		var env: Environment = game.world_env
		for cut in 2:
			for n in 8:
				if cut == 1:
					env.background_mode = Environment.BG_COLOR
					env.background_color = Color(1, 0, 1)
					env.background_energy_multiplier = 4.0
					env.fog_enabled = false
					env.volumetric_fog_enabled = false
					env.glow_enabled = false
				await RenderingServer.frame_pre_draw
				game.hud.visible = false
				game.snowfall.visible = false
				for q in game.find_children("*", "CanvasLayer", true, false) + _huds() + [game.get("goal_marker"), game.get("toast_box"), game.get("crosshair_node")]:
					if q != null and is_instance_valid(q): q.visible = false
				var rid: RID = game.camera.get_camera_rid()
				RenderingServer.camera_set_perspective(rid, lens, 0.05, 1500.0)
				RenderingServer.camera_set_transform(rid, xf)
				await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(arg("out") + "/%02d%s.png" % [i, "_cut" if cut else ""])
		env.background_mode = Environment.BG_SKY
		env.background_energy_multiplier = 1.0
		env.fog_enabled = true
		i += 1
	mem("after")
	print("TITLE ", i)
