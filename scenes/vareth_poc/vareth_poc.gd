extends Node3D
## Vareth visual proof of concept: a forest-swallowed civic gate in a root ravine, dressed with
## processed Quixel Megascans assets (assets/megascans/vareth/<id>.glb, made by
## tools/blender/megascans_prepare.py). Standalone: does not touch the Sanctuary or gameplay.
##
## Run (Forward+ is the target look; Compatibility also works with fewer effects):
##   godot --path . --rendering-method forward_plus res://scenes/vareth_poc/vareth_poc.tscn
##   ... -- --shots=<abs dir>     renders the fixed framings to PNG and quits
## Any library asset that is not downloaded yet is replaced by a grey stand-in and listed as
## VARETH_POC_MISSING, and the frame is stamped STAND-IN, so nothing pretends to be final art.

const LIB := "res://assets/megascans/vareth/"
const SURF := "res://assets/megascans/surfaces/"
const KAEL := "res://dark knight 3d model.glb"

# id, position, yaw (deg), uniform scale. Megascans are real-world size; monumental pieces are
# scaled up uniformly (never stretched) so texel density stays even across the asset.
const LAYOUT := [
	# The civic gate: chapel arch x3.6 (~9 m), flanking pillars, roots pouring over it
	["mossy_chapel_arch", Vector3(0, 0, -14), 0.0, 3.6],
	# church-ruin pillar is a 1 m modular drum: stacked three high, the top one knocked askew
	["medieval_church_ruin_pillar_01", Vector3(-6.2, 0, -13.2), 8.0, 2.4],
	["medieval_church_ruin_pillar_01", Vector3(-6.2, 2.4, -13.2), 31.0, 2.4],
	["medieval_church_ruin_pillar_01", Vector3(-6.3, 4.8, -13.1), 77.0, 2.4],
	["medieval_church_ruin_pillar_01", Vector3(6.4, 0, -14.6), -12.0, 2.4],
	["medieval_church_ruin_pillar_01", Vector3(6.4, 2.4, -14.6), 20.0, 2.4],
	# the root mat is 0.39 m thick: stood up against the masonry so roots pour down the faces
	["ancient_temple_jungle_roots", Vector3(-2.2, 0.0, -12.2), 0.0, 3.4, -90.0],
	["ancient_temple_jungle_roots", Vector3(3.0, 0.0, -12.3), 12.0, 2.8, -90.0],
	["ancient_temple_jungle_roots", Vector3(-6.2, 0.0, -12.6), -8.0, 2.2, -90.0],
	["ancient_temple_jungle_roots", Vector3(0.0, 0.02, -7.0), 90.0, 3.0],
	["medieval_church_ruin_stairs_01", Vector3(0, 0, -9.6), 0.0, 2.2],
	# Trunks as dark vertical bars, framing the gate
	["beech_tree_trunk", Vector3(-11, 0, -8), 20.0, 5.5],
	["beech_tree_trunk", Vector3(12, 0, -10), -70.0, 6.0],
	["beech_tree_trunk", Vector3(-16, 0, -20), 140.0, 6.5],
	["beech_tree_trunk", Vector3(17, 0, -22), 60.0, 5.0],
	["beech_tree_trunk", Vector3(-22, 0, 2), 250.0, 6.0],
	["beech_tree_trunk", Vector3(23, 0, -1), 10.0, 6.2],
	# Ravine walls
	["mossy_rock_formation", Vector3(-20, 0, -6), 70.0, 5.5],
	["mossy_rock_formation", Vector3(21, 0, -4), -100.0, 6.0],
	["mossy_rock_formation", Vector3(-9, 0, -28), 10.0, 7.0],
	["mossy_rock_formation", Vector3(10, 0, -30), 200.0, 6.5],
	# Fallen dead trunks lying across the ravine floor, framing the clearing
	["large_fallen_tree", Vector3(9, 0, -3), 115.0, 1.6],
	["large_fallen_tree", Vector3(-12, 0, -14), 20.0, 1.8],
	# The deliberate old clearing: a ring of stumps
	["mossy_stump", Vector3(-6, 0, 2), 0.0, 1.4],
	["mossy_stump", Vector3(-3, 0, 5.5), 90.0, 1.2],
	["mossy_stump", Vector3(3.5, 0, 5.2), 200.0, 1.3],
	["mossy_stump", Vector3(6.5, 0, 1.5), 300.0, 1.5],
]
const FERN_COUNT := 260

const SHOTS := [
	# name, camera position, look target, fov
	["01_gate_hero", Vector3(1.5, 1.9, 9.0), Vector3(0, 5.0, -14), 55.0],
	["02_low_roots", Vector3(-4.0, 0.8, -6.0), Vector3(1, 6.0, -14), 62.0],
	["03_bridge", Vector3(9.0, 2.2, 6.0), Vector3(2, 6.5, -6), 58.0],
	["04_clearing", Vector3(0.0, 9.0, 16.0), Vector3(0, 1.0, -6), 50.0],
]

var missing: Array[String] = []
var standin_used := false
var cam: Camera3D

func _ready() -> void:
	_environment()
	_ground()
	for row in LAYOUT:
		_place(row[0], row[1], row[2], row[3], row[4] if row.size() > 4 else 0.0)
	_civic_wall()
	_ferns()
	_canopy()
	_lights()
	_kael()
	cam = Camera3D.new()
	add_child(cam)
	cam.make_current()
	_frame(SHOTS[0])
	if not missing.is_empty():
		print("VARETH_POC_MISSING ", ",".join(missing))
		_stamp()
	print("VARETH_POC_READY method=", RenderingServer.get_current_rendering_method(), " standin=", standin_used)
	var out := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			out = a.substr(8)
	if out != "":
		_render_shots(out)
	else:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		var hint := Label.new()
		hint.text = "VARETH   ·   ESC  return to the Sanctuary"
		hint.position = Vector2(24, 20)
		hint.add_theme_color_override("font_color", Color("#c8e6c0"))
		hint.add_theme_font_size_override("font_size", 18)
		var ui := CanvasLayer.new()
		ui.add_child(hint)
		add_child(ui)

## Esc returns to the Sanctuary at the saved checkpoint (the Ancient Way), like Continue.
func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		GameState.continue_requested = true
		get_tree().change_scene_to_file("res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn")

func _frame(s: Array) -> void:
	cam.fov = s[3]
	cam.look_at_from_position(s[1], s[2], Vector3.UP)

func _render_shots(dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await get_tree().create_timer(2.0).timeout   # let SDFGI/volumetric fog converge
	for s in SHOTS:
		_frame(s)
		var t0 := Time.get_ticks_usec()
		for i in 45:
			await get_tree().process_frame
		var ms := float(Time.get_ticks_usec() - t0) / 45000.0
		print("VARETH_POC_FRAME ", s[0], " %.2f ms (%d fps) draws=%d prims=%d vram_tex=%.0fMB" % [ms, int(1000.0 / ms),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0])
		var img := get_viewport().get_texture().get_image()
		img.save_png(dir.path_join(String(s[0]) + ".png"))
		print("VARETH_POC_SHOT ", s[0])
	get_tree().quit()

# ---------------------------------------------------------------------------------------------

func _asset(id: String) -> Node3D:
	var path := LIB + id + ".glb"
	if ResourceLoader.exists(path):
		return (load(path) as PackedScene).instantiate() as Node3D
	if not missing.has(id):
		missing.append(id)
	standin_used = true
	return _standin(id)

func _standin(id: String) -> Node3D:
	# Grey blockout with the asset's real-world proportions, so the layout reads before download.
	var dims := {
		"mossy_chapel_arch": Vector3(2.56, 2.49, 0.83), "medieval_church_ruin_pillar_01": Vector3(0.7, 3.2, 0.7),
		"ancient_temple_jungle_roots": Vector3(1.31, 2.33, 0.39), "medieval_church_ruin_stairs_01": Vector3(3.0, 0.9, 2.0),
		"beech_tree_trunk": Vector3(1.4, 2.86, 1.4), "mossy_rock_formation": Vector3(1.63, 3.28, 1.41),
		"large_fallen_tree": Vector3(6.83, 1.01, 1.2), "mossy_stump": Vector3(0.9, 0.7, 0.9),
	}
	var d: Vector3 = dims.get(id, Vector3.ONE)
	var mi := MeshInstance3D.new()
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.42, 0.42, 0.42)
	mat.roughness = 0.9
	if id == "mossy_rock_formation" and ResourceLoader.exists("res://assets/megascans/_pipeline_test/standin_rock_fbx.glb"):
		var r := (load("res://assets/megascans/_pipeline_test/standin_rock_fbx.glb") as PackedScene).instantiate() as Node3D
		r.scale = d / Vector3(2.25, 2.12, 1.75)
		var holder := Node3D.new()
		holder.add_child(r)
		return holder
	if id == "beech_tree_trunk" or id == "mossy_stump":
		var c := CylinderMesh.new()
		c.top_radius = d.x * 0.35
		c.bottom_radius = d.x * 0.5
		c.height = d.y
		mi.mesh = c
	else:
		var b := BoxMesh.new()
		b.size = d
		mi.mesh = b
	mi.material_override = mat
	mi.position.y = d.y * 0.5
	var holder := Node3D.new()
	holder.add_child(mi)
	return holder

func _place(id: String, pos: Vector3, yaw: float, s: float, pitch: float = 0.0) -> void:
	var n := _asset(id)
	n.position = pos
	n.rotation_degrees = Vector3(pitch, yaw, 0.0)
	n.scale = Vector3.ONE * s
	add_child(n)

func _civic_wall() -> void:
	# The swallowed civic core: green-black slate masonry behind the gate with a copper band,
	# built from our own blocks wearing the scanned Megascans surfaces (triplanar, no UV work).
	if not ResourceLoader.exists(SURF + "black_slate.tres"):
		return
	var slate: Material = load(SURF + "black_slate.tres")
	var copper: Material = load(SURF + "oxidized_copper_sheet.tres") if ResourceLoader.exists(SURF + "oxidized_copper_sheet.tres") else slate
	var parts := [
		[Vector3(-9.5, 5.5, -16.0), Vector3(9.0, 11.0, 2.2), slate],
		[Vector3(9.5, 4.0, -16.5), Vector3(9.0, 8.0, 2.2), slate],
		[Vector3(-9.5, 8.6, -14.85), Vector3(9.0, 0.35, 0.12), copper],
		[Vector3(9.5, 6.2, -15.35), Vector3(9.0, 0.35, 0.12), copper],
		[Vector3(0, 0.25, -11.0), Vector3(7.5, 0.5, 4.0), slate],
	]
	for p in parts:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = p[1]
		mi.mesh = b
		mi.material_override = p[2]
		mi.position = p[0]
		add_child(mi)

func _ground() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(120, 120)
	pm.subdivide_width = 1
	pm.subdivide_depth = 1
	mi.mesh = pm
	var mat := StandardMaterial3D.new()
	var floor_path := SURF + "mossy_forest_floor.tres"
	if ResourceLoader.exists(floor_path):
		mat = load(floor_path)
	else:
		if not missing.has("mossy_forest_floor"):
			missing.append("mossy_forest_floor")
		standin_used = true
		mat.albedo_color = Color("#2f3a26")
		mat.roughness = 0.95
	mi.material_override = mat
	add_child(mi)

func _ferns() -> void:
	var path := LIB + "lady_fern.glb"
	var mesh: Mesh = null
	var mat: Material = null
	if ResourceLoader.exists(path):
		var f := (load(path) as PackedScene).instantiate()
		var m := f.find_children("*", "MeshInstance3D", true, false)
		if not m.is_empty():
			mesh = (m[0] as MeshInstance3D).mesh
			mat = (m[0] as MeshInstance3D).get_active_material(0)
			if mat is BaseMaterial3D:
				mat = mat.duplicate()
				mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				mat.alpha_scissor_threshold = 0.4
				mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		f.free()
	if mesh == null:
		if not missing.has("lady_fern"):
			missing.append("lady_fern")
		standin_used = true
		var q := PrismMesh.new()
		q.size = Vector3(0.6, 0.5, 0.6)
		mesh = q
		var sm := StandardMaterial3D.new()
		sm.albedo_color = Color("#3c5a2a")
		mat = sm
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = FERN_COUNT
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	for i in FERN_COUNT:
		var p := Vector3(rng.randf_range(-22, 22), 0, rng.randf_range(-30, 12))
		if absf(p.x) < 2.2 and p.z > -10:   # keep the path to the gate clear
			p.x += signf(p.x if p.x != 0.0 else 1.0) * 2.5
		var t := Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.6)), p)
		mm.set_instance_transform(i, t)
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)

func _canopy() -> void:
	# A broken canopy: dark slabs high above with gaps, so the sun falls in readable shafts.
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("#0f160c")
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 110:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3(rng.randf_range(5, 9), 0.6, rng.randf_range(5, 9))
		mi.mesh = b
		mi.material_override = mat
		var p := Vector3(rng.randf_range(-40, 40), rng.randf_range(20, 25), rng.randf_range(-48, 28))
		if Vector2(p.x + 4, p.z + 10).length() < 4.0 or Vector2(p.x - 3, p.z - 3).length() < 3.0 or Vector2(p.x + 10, p.z - 6).length() < 2.5:
			continue   # holes over the gate and the clearing
		mi.position = p
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		add_child(mi)

func _lights() -> void:
	var sun := DirectionalLight3D.new()
	sun.light_color = Color("#ffe2b0")
	sun.light_energy = 3.4
	sun.rotation_degrees = Vector3(-58, 32, 0)
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 90.0
	sun.light_volumetric_fog_energy = 6.0
	add_child(sun)
	# Hearthward-style warm lamp at the gate: the inhabited signal through mist.
	for p in [Vector3(-2.6, 1.6, -9.2), Vector3(2.8, 1.6, -9.4)]:
		var l := OmniLight3D.new()
		l.light_color = Color("#ffa24a")
		l.light_energy = 2.2
		l.omni_range = 7.0
		l.position = p
		add_child(l)
	# Copper-green bounce in the ravine floor
	var fill := OmniLight3D.new()
	fill.light_color = Color("#5fae8a")
	fill.light_energy = 0.6
	fill.omni_range = 26.0
	fill.position = Vector3(0, 3, -6)
	add_child(fill)

func _environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	var psm := ProceduralSkyMaterial.new()
	psm.sky_top_color = Color("#6f8c86")
	psm.sky_horizon_color = Color("#a9b89a")
	psm.ground_bottom_color = Color("#1a2014")
	psm.ground_horizon_color = Color("#a9b89a")
	sky.sky_material = psm
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.32
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.05
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.04
	env.fog_enabled = true
	env.fog_light_color = Color("#7f9580")
	env.fog_density = 0.012
	env.fog_height = 1.5
	env.fog_height_density = 0.08
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		env.fog_enabled = false
		env.volumetric_fog_enabled = true
		env.volumetric_fog_density = 0.011
		env.volumetric_fog_albedo = Color("#b7c9b0")
		env.volumetric_fog_emission = Color("#03070a")
		env.volumetric_fog_anisotropy = 0.7
		env.ssao_enabled = true
		env.ssao_radius = 1.4
		env.ssao_intensity = 2.0
		env.ssil_enabled = true
		env.sdfgi_enabled = true
		env.sdfgi_use_occlusion = true
		env.ssr_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

func _kael() -> void:
	if not ResourceLoader.exists(KAEL):
		return
	var k := (load(KAEL) as PackedScene).instantiate() as Node3D
	add_child(k)
	# Normalise to ~1.85 m so the frame shows true scale against the scanned assets.
	var aabb := AABB()
	var first := true
	for m in k.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
		aabb = b if first else aabb.merge(b)
		first = false
	if not first and aabb.size.y > 0.01:
		k.scale = Vector3.ONE * (1.85 / aabb.size.y)
	k.position = Vector3(0.3, 0, -3.0)
	k.rotation_degrees.y = 180.0

func _stamp() -> void:
	var layer := CanvasLayer.new()
	var l := Label.new()
	l.text = "STAND-IN: " + str(missing.size()) + " Megascans assets not downloaded yet (grey)"
	l.position = Vector2(16, 12)
	l.add_theme_color_override("font_color", Color(1, 0.8, 0.4))
	layer.add_child(l)
	add_child(layer)
