extends Control

class Crosshair extends Control:
	func _draw() -> void:
		var c := size * 0.5
		var col := Color(0.85, 0.9, 1.0, 0.85)
		draw_line(c + Vector2(-9, 0), c + Vector2(-3, 0), col, 2.0)
		draw_line(c + Vector2(3, 0), c + Vector2(9, 0), col, 2.0)
		draw_line(c + Vector2(0, -9), c + Vector2(0, -3), col, 2.0)
		draw_line(c + Vector2(0, 3), c + Vector2(0, 9), col, 2.0)

class HudBar extends Control:
	var max_value := 100.0
	var value := 100.0:
		set(new_value):
			value = new_value
			queue_redraw()
	var fill_color := Color.WHITE
	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Color("#0c0c14"))
		var ratio := clampf(value / maxf(max_value, 0.001), 0.0, 1.0)
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * ratio, size.y)), fill_color)
		draw_rect(Rect2(Vector2.ZERO, size), Color("#51465a"), false, 1.0)

const RENDER_SIZE := Vector2i(960, 540)
const GLYPH_ASPECT := 0.667
const PLAYER_SPEED := 6.0
const ENEMY_MAX_HEALTH := 150.0

# Crosshair framing: the camera looks at a ground point this far ahead of Kael (and a little to his
# right), so Kael sits low and to the left of the screen and the centre crosshair floats in front of him.
const AIM_DISTANCE := 4.6
const AIM_SIDE_OFFSET := 0.9
const AIM_MAX_RANGE := 16.0

# Blade Storm: Leira PixelFX sprite sheet (94 frames, 340x214, 30 fps, plays once).
const BLADE_STORM_SHEET := "res://assets/fx/sword_blade_storm.png"
const BLADE_STORM_SHADER := "res://assets/shaders/pixelfx_billboard.gdshader"
const BLADE_STORM_FRAMES := 94
const BLADE_STORM_COLUMNS := 8
const BLADE_STORM_ROWS := 12
const BLADE_STORM_FPS := 30.0
const BLADE_STORM_IMPACT_FRAME := 49
const BLADE_STORM_FRAME_SIZE := Vector2(340.0, 214.0)
const BLADE_STORM_ANCHOR := Vector2(219.0, 172.0) # impact point inside a frame, in pixels from top-left
const BLADE_STORM_METRES_PER_PIXEL := 0.024
const BLADE_STORM_RADIUS := 2.7
const BLADE_STORM_DAMAGE := 65.0
const BLADE_STORM_COOLDOWN := 5.0

var render_viewport: SubViewport
var world_root: Node3D
var camera: Camera3D
var player: CharacterBody3D
var enemy: CharacterBody3D
var sword_pivot: Node3D
var hud_label: Label
var message_label: Label
var health_bar: HudBar
var enemy_health_bar: HudBar
var pause_layer: Control
var is_paused := false

var camera_yaw := 0.0
var camera_pitch := 0.62
var camera_distance := 8.2
var view_yaw := 0.0
var view_pitch := 0.62
const MOUSE_SENSITIVITY := 0.0032
var camera_dragging := false
var camera_focus_offset := Vector3.ZERO
var ascii_material: ShaderMaterial
var ascii_preset_index := 0
var kael_light: OmniLight3D

var player_health := 100.0
var enemy_health := ENEMY_MAX_HEALTH
var enemy_dead := false
var attack_cooldown := 0.0
var magic_cooldown := 0.0
var combo_window := 0.0
var combo_index := 0
var dodge_time := 0.0
var dodge_cooldown := 0.0
var enemy_attack_cooldown := 0.0

var projectiles: Array[Dictionary] = []
var transient_effects: Array[Dictionary] = []
var blade_storms: Array[Dictionary] = []
var blade_storm_cooldown := 0.0
var blade_storm_sheet: Texture2D
var blade_storm_shader: Shader
var blade_storm_mesh: QuadMesh

func _ready() -> void:
	randomize()
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_render_pipeline()
	_build_world()
	_build_hud()
	_build_pause_menu()
	_update_hud()
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for arg in OS.get_cmdline_user_args():
		if arg == "--selftest":
			_run_selftest()
		if arg.begins_with("--preset="):
			apply_ascii_preset(int(arg.get_slice("=", 1)), false)
	_show_message("WASD MOVE  |  SHIFT RUN  |  LMB SWORD  |  E BLADE STORM  |  RMB UMBRAL BOLT  |  Q SHADOW BURST  |  SPACE DODGE")
	set_process(true)
	set_physics_process(true)

const ASCII_PRESETS: Array[Dictionary] = [
	{"name": "SANCTUARY", "rows": 84, "contrast": 1.12, "brightness": 0.02, "gamma": 1.0, "color_intensity": 1.1, "cell_fill": 0.5, "edge_strength": 1.0, "effect_strength": 1.0},
	{"name": "COARSE", "rows": 52, "contrast": 1.3, "brightness": 0.04, "gamma": 0.9, "color_intensity": 1.15, "cell_fill": 0.45, "edge_strength": 1.2, "effect_strength": 1.0},
	{"name": "FINE", "rows": 120, "contrast": 1.1, "brightness": 0.02, "gamma": 1.0, "color_intensity": 1.1, "cell_fill": 0.6, "edge_strength": 0.8, "effect_strength": 1.0},
	{"name": "PIXEL ONLY", "rows": 84, "contrast": 1.0, "brightness": 0.0, "gamma": 1.0, "color_intensity": 1.0, "cell_fill": 0.5, "edge_strength": 1.0, "effect_strength": 0.0},
]
var ascii_rows := 84

func apply_ascii_preset(index: int, announce: bool = true) -> void:
	if ascii_material == null:
		return
	ascii_preset_index = posmod(index, ASCII_PRESETS.size())
	var preset: Dictionary = ASCII_PRESETS[ascii_preset_index]
	ascii_rows = int(preset["rows"])
	for key in ["contrast", "brightness", "gamma", "color_intensity", "cell_fill", "edge_strength", "effect_strength"]:
		ascii_material.set_shader_parameter(key, preset[key])
	_update_ascii_grid()
	if announce:
		_show_message("ASCII PRESET: " + String(preset["name"]) + "   (F1 to cycle)")

func _update_ascii_grid() -> void:
	# Glyph cells are a whole number of screen pixels so strokes never beat against the pixel grid.
	if ascii_material == null:
		return
	var display_size := get_viewport().get_visible_rect().size
	# Render at a fixed height but the window's aspect ratio, so nothing is stretched.
	var aspect := display_size.x / maxf(display_size.y, 1.0)
	var render_width := int(roundf(float(RENDER_SIZE.y) * aspect / 2.0)) * 2
	render_viewport.size = Vector2i(clampi(render_width, 640, 2400), RENDER_SIZE.y)
	var cell_h := maxf(6.0, roundf(display_size.y / float(ascii_rows)))
	var cell_w := maxf(4.0, roundf(cell_h * GLYPH_ASPECT))
	ascii_material.set_shader_parameter("display_size", display_size)
	ascii_material.set_shader_parameter("cell_px", Vector2(cell_w, cell_h))

func _build_render_pipeline() -> void:
	render_viewport = SubViewport.new()
	render_viewport.name = "LowResolution3D"
	render_viewport.process_mode = Node.PROCESS_MODE_PAUSABLE
	render_viewport.size = RENDER_SIZE
	render_viewport.own_world_3d = true
	render_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	render_viewport.msaa_3d = Viewport.MSAA_DISABLED
	render_viewport.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	add_child(render_viewport)

	var display := TextureRect.new()
	display.name = "FullScreenGlyphDisplay"
	display.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	display.texture = render_viewport.get_texture()
	display.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	display.stretch_mode = TextureRect.STRETCH_SCALE
	display.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	display.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var ascii_shader := load("res://assets/shaders/full_ascii.gdshader") as Shader
	var glyph_texture := load("res://assets/ui/ascii_glyph_atlas.png") as Texture2D
	var shader_material := ShaderMaterial.new()
	shader_material.shader = ascii_shader
	shader_material.set_shader_parameter("source_texture", render_viewport.get_texture())
	shader_material.set_shader_parameter("glyph_atlas", glyph_texture)
	shader_material.set_shader_parameter("atlas_grid", Vector2(16.0, 5.0))
	shader_material.set_shader_parameter("glyph_count", 70.0)
	shader_material.set_shader_parameter("glyph_texels", Vector2(8.0, 12.0))
	display.material = shader_material
	ascii_material = shader_material
	add_child(display)
	get_viewport().size_changed.connect(_update_ascii_grid)
	_update_ascii_grid()

func _build_world() -> void:
	world_root = Node3D.new()
	world_root.name = "World"
	render_viewport.add_child(world_root)
	_build_lighting()
	_build_ground()
	_build_architecture()
	_build_vegetation()
	_build_path_dressing()
	_build_fireflies()
	_build_crystals()
	_build_player()
	_build_enemy()
	_build_camera()

func _build_lighting() -> void:
	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#0a1322")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#566a8e")
	env.ambient_light_energy = 0.62
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color("#0a1322")
	env.fog_density = 0.024
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_strength = 0.9
	env.glow_bloom = 0.08
	environment.environment = env
	world_root.add_child(environment)

	var moonlight := DirectionalLight3D.new()
	moonlight.name = "Moonlight"
	moonlight.rotation_degrees = Vector3(-46.0, -38.0, 0.0)
	moonlight.light_color = Color("#b7c6f0")
	moonlight.light_energy = 1.15
	moonlight.shadow_enabled = true
	moonlight.directional_shadow_max_distance = 38.0
	world_root.add_child(moonlight)

	# Warm amber fill near the combat area and cold cyan sanctuary glow.
	var amber := OmniLight3D.new()
	amber.name = "AmberBrazier"
	amber.light_color = Color("#ffb060")
	amber.light_energy = 1.0
	amber.omni_range = 8.0
	amber.position = Vector3(3.0, 2.5, -5.0)
	world_root.add_child(amber)
	var cyan := OmniLight3D.new()
	cyan.name = "SanctuaryGlow"
	cyan.light_color = Color("#5fd8ff")
	cyan.light_energy = 1.1
	cyan.omni_range = 9.0
	cyan.position = Vector3(-9.0, 3.5, -5.0)
	world_root.add_child(cyan)

func _mat(color: Color, roughness: float = 0.92, metallic: float = 0.0, emission: Color = Color.BLACK, emission_energy: float = 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	if emission != Color.BLACK:
		material.emission_enabled = true
		material.emission = emission
		material.emission_energy_multiplier = emission_energy
	return material

func _stone(color: Color, moss: float = 0.35, course: float = 0.0, scale: float = 1.6) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/weathered_stone.gdshader") as Shader
	material.set_shader_parameter("base_color", color)
	material.set_shader_parameter("moss_amount", moss)
	material.set_shader_parameter("course_height", course)
	material.set_shader_parameter("noise_scale", scale)
	return material

func _roof_material(base: Color, highlight: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/roof_tiles.gdshader") as Shader
	material.set_shader_parameter("base_color", base)
	material.set_shader_parameter("highlight_color", highlight)
	return material

func _add_box(parent: Node3D, size: Vector3, position: Vector3, material: Material, collision: bool = true, yaw: float = 0.0) -> MeshInstance3D:
	var mesh_instance := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	mesh_instance.position = position
	mesh_instance.rotation.y = yaw
	if collision:
		var body := StaticBody3D.new()
		body.position = position
		body.rotation.y = yaw
		mesh_instance.position = Vector3.ZERO
		mesh_instance.rotation = Vector3.ZERO
		body.add_child(mesh_instance)
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		shape_node.shape = shape
		body.add_child(shape_node)
		parent.add_child(body)
	else:
		parent.add_child(mesh_instance)
	return mesh_instance

func _path_x(z: float) -> float:
	return sin(z * 0.22) * 0.9

func _build_ground() -> void:
	var ground := StaticBody3D.new()
	ground.name = "Ground"
	var ground_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(90.0, 90.0)
	ground_mesh.mesh = plane
	var ground_material := ShaderMaterial.new()
	ground_material.shader = load("res://assets/shaders/sanctuary_ground.gdshader") as Shader
	ground_mesh.material_override = ground_material
	ground.add_child(ground_mesh)
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(90.0, 0.5, 90.0)
	collision.shape = shape
	collision.position.y = -0.25
	ground.add_child(collision)
	world_root.add_child(ground)

	# Stone path from the entrance to the hall steps, with moss-tinged slabs.
	var slab_a := _stone(Color("#363d4d"), 0.35)
	var slab_b := _stone(Color("#38483f"), 0.6)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var z := 14.0
	var i := 0
	while z > -12.5:
		var width := rng.randf_range(1.7, 2.3)
		var depth := rng.randf_range(1.0, 1.45)
		_add_box(world_root, Vector3(width, 0.1, depth), Vector3(_path_x(z) + rng.randf_range(-0.12, 0.12), 0.04, z), slab_a if i % 3 != 1 else slab_b, false, rng.randf_range(-0.07, 0.07))
		z -= depth + 0.12
		i += 1

	# The paved combat circle is drawn by the ground shader; a broken kerb ring marks its edge.
	for ring in range(10):
		var a := TAU * float(ring) / 10.0
		_add_box(world_root, Vector3(1.1, 0.12, 0.5), Vector3(3.0 + cos(a) * 4.6, 0.06, -5.0 + sin(a) * 4.6), slab_a, false, -a)

func _add_roof(center: Vector3, width_x: float, depth_z: float, rise: float, material: Material) -> void:
	# Ridge runs along X. PrismMesh cross-section is XY extruded along Z, so rotate 90 degrees.
	var roof := MeshInstance3D.new()
	var mesh := PrismMesh.new()
	mesh.size = Vector3(depth_z, rise, width_x)
	roof.mesh = mesh
	roof.material_override = material
	roof.position = center + Vector3.UP * rise * 0.5
	roof.rotation.y = PI * 0.5
	world_root.add_child(roof)

func _build_lantern(position: Vector3, energy: float = 1.5) -> void:
	var stone := _stone(Color("#5e6678"), 0.3, 0.0, 3.0)
	var glow := _mat(Color("#ffb347"), 0.4, 0.0, Color("#ffa030"), 3.2)
	_add_box(world_root, Vector3(0.55, 0.28, 0.55), position + Vector3(0.0, 0.14, 0.0), stone)
	_add_cylinder(world_root, 0.12, 0.85, position + Vector3(0.0, 0.7, 0.0), stone)
	_add_box(world_root, Vector3(0.5, 0.12, 0.5), position + Vector3(0.0, 1.18, 0.0), stone, false)
	_add_box(world_root, Vector3(0.36, 0.36, 0.36), position + Vector3(0.0, 1.42, 0.0), glow, false)
	var cap := MeshInstance3D.new()
	var cap_mesh := PrismMesh.new()
	cap_mesh.size = Vector3(0.72, 0.34, 0.72)
	cap.mesh = cap_mesh
	cap.material_override = stone
	cap.position = position + Vector3(0.0, 1.78, 0.0)
	world_root.add_child(cap)
	var light := OmniLight3D.new()
	light.light_color = Color("#ffae50")
	light.light_energy = energy
	light.omni_range = 6.5
	light.position = position + Vector3(0.0, 1.5, 0.0)
	world_root.add_child(light)

func _build_gravestone(position: Vector3, yaw: float, height: float) -> void:
	var stone := _stone(Color("#4f586b"), 0.55, 0.0, 3.0)
	var moss := _mat(Color("#2c4a36"), 1.0)
	_add_box(world_root, Vector3(0.6, height, 0.2), position + Vector3(0.0, height * 0.5, 0.0), stone, true, yaw)
	var cap := MeshInstance3D.new()
	var cap_mesh := PrismMesh.new()
	cap_mesh.size = Vector3(0.6, 0.22, 0.2)
	cap.mesh = cap_mesh
	cap.material_override = stone
	cap.position = position + Vector3(0.0, height + 0.11, 0.0)
	cap.rotation.y = yaw
	world_root.add_child(cap)
	var patch := _add_box(world_root, Vector3(0.62, 0.18, 0.22), position + Vector3(0.0, 0.1, 0.0), moss, false, yaw)
	patch.name = "Moss"

func _build_architecture() -> void:
	var wall := _stone(Color("#413f52"), 0.45, 0.62, 1.2)
	var wood := _mat(Color("#4a2e26"), 0.9)
	var slate := _roof_material(Color("#1c2540"), Color("#3a4a74"))
	var ridge := _mat(Color("#4a5a82"), 0.8)
	var window_glow := _mat(Color("#ffb04a"), 0.5, 0.0, Color("#ff9a2e"), 2.6)
	var hall_z := -18.0
	# Hall: raised plinth, steps, walls with lit windows, wooden pillars, tiered tile roofs.
	_add_box(world_root, Vector3(18.0, 0.5, 10.0), Vector3(0.0, 0.25, hall_z), _stone(Color("#4a5163"), 0.4, 0.25))
	_add_box(world_root, Vector3(5.5, 0.22, 1.4), Vector3(0.0, 0.11, -12.4), _stone(Color("#5d6578"), 0.25))
	_add_box(world_root, Vector3(5.0, 0.42, 1.0), Vector3(0.0, 0.21, -13.1), _stone(Color("#5d6578"), 0.25))
	_add_box(world_root, Vector3(16.0, 3.6, 0.6), Vector3(0.0, 2.3, hall_z - 4.4), wall)
	for side in [-1.0, 1.0]:
		_add_box(world_root, Vector3(0.6, 3.6, 8.8), Vector3(side * 7.8, 2.3, hall_z), wall)
		_add_box(world_root, Vector3(5.2, 3.6, 0.6), Vector3(side * 5.2, 2.3, hall_z + 4.4), wall)
		_add_box(world_root, Vector3(1.3, 1.5, 0.1), Vector3(side * 5.2, 2.6, hall_z + 4.72), window_glow, false)
		for pillar_x in [2.7, 7.9]:
			_add_cylinder(world_root, 0.3, 3.9, Vector3(side * pillar_x, 2.45, hall_z + 5.0), wood)
	for window_x in [-4.5, 0.0, 4.5]:
		_add_box(world_root, Vector3(1.4, 1.6, 0.1), Vector3(window_x, 2.6, hall_z - 4.05), window_glow, false)
	var hall_light := OmniLight3D.new()
	hall_light.light_color = Color("#ff9d45")
	hall_light.light_energy = 2.0
	hall_light.omni_range = 12.0
	hall_light.position = Vector3(0.0, 2.4, hall_z + 1.0)
	world_root.add_child(hall_light)
	_add_roof(Vector3(0.0, 3.9, hall_z), 20.0, 11.5, 2.3, slate)
	_add_roof(Vector3(0.0, 5.9, hall_z), 13.0, 7.5, 1.9, slate)
	_add_roof(Vector3(0.0, 3.1, hall_z + 5.6), 15.5, 3.2, 0.9, slate)
	_add_box(world_root, Vector3(13.0, 0.14, 0.16), Vector3(0.0, 7.85, hall_z), ridge, false)
	_add_box(world_root, Vector3(20.0, 0.14, 0.16), Vector3(0.0, 6.2, hall_z), ridge, false)

	# Lanterns light the path and the arena edge.
	for lantern in [Vector3(-2.6, 0.0, 4.0), Vector3(2.8, 0.0, 1.0), Vector3(-3.0, 0.0, -6.0), Vector3(7.4, 0.0, -5.8), Vector3(-3.4, 0.0, -11.0), Vector3(4.0, 0.0, -11.5)]:
		_build_lantern(lantern)

	# Burial ground west of the path, and a small cluster east.
	var graves: Array[Vector4] = [
		Vector4(-6.0, 4.0, 0.3, 1.0), Vector4(-7.6, 2.6, -0.2, 0.8), Vector4(-5.3, 1.4, 0.15, 1.15),
		Vector4(-8.4, 5.4, 0.4, 0.7), Vector4(8.0, 6.0, -0.3, 0.95), Vector4(9.4, 4.4, 0.2, 0.75),
		Vector4(-9.5, -9.5, 0.1, 1.0), Vector4(-7.2, -10.4, -0.25, 0.85),
	]
	for g in graves:
		_build_gravestone(Vector3(g.x, 0.0, g.y), g.z, g.w)

	# Low boundary wall keeps the courtyard enclosed and dark at its edges.
	var edge := _stone(Color("#323b50"), 0.55, 0.4, 1.0)
	_add_box(world_root, Vector3(50.0, 1.1, 0.8), Vector3(0.0, 0.55, 24.0), edge)
	_add_box(world_root, Vector3(0.8, 1.1, 50.0), Vector3(-25.0, 0.55, 0.0), edge)
	_add_box(world_root, Vector3(0.8, 1.1, 50.0), Vector3(25.0, 0.55, 0.0), edge)
	_add_box(world_root, Vector3(50.0, 1.1, 0.8), Vector3(0.0, 0.55, -25.0), edge)

func _add_cylinder(parent: Node3D, radius: float, height: float, position: Vector3, material: Material) -> void:
	var body := StaticBody3D.new()
	body.position = position
	var mesh_instance := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.84
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	mesh_instance.mesh = mesh
	mesh_instance.material_override = material
	body.add_child(mesh_instance)
	var collision := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)

func _build_tree(position: Vector3, canopy_radius: float, tint: Color, seed_value: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var bark := _mat(Color("#3a2d2a"), 0.95)
	var trunk := MeshInstance3D.new()
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.16
	trunk_mesh.bottom_radius = 0.34
	trunk_mesh.height = 3.6
	trunk.mesh = trunk_mesh
	trunk.material_override = bark
	trunk.position = position + Vector3(0.0, 1.8, 0.0)
	trunk.rotation.z = 0.12
	world_root.add_child(trunk)
	var trunk_body := StaticBody3D.new()
	trunk_body.position = position + Vector3(0.0, 1.2, 0.0)
	var trunk_shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.35
	cyl.height = 2.4
	trunk_shape.shape = cyl
	trunk_body.add_child(trunk_shape)
	world_root.add_child(trunk_body)
	for b in range(4):
		var branch := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = 0.05
		bm.bottom_radius = 0.12
		bm.height = canopy_radius * 1.1
		branch.mesh = bm
		branch.material_override = bark
		var a := TAU * float(b) / 4.0 + rng.randf() * 0.5
		branch.position = position + Vector3(cos(a) * canopy_radius * 0.32, 3.5 + rng.randf() * 0.4, sin(a) * canopy_radius * 0.32)
		branch.rotation = Vector3(sin(a) * 1.0, 0.0, -cos(a) * 1.0)
		world_root.add_child(branch)
	# Hanging leaves: thin tapered blades in a loose canopy.
	var leaf_mesh := PrismMesh.new()
	leaf_mesh.size = Vector3(0.18, 0.85, 0.01)
	var leaf_material := _mat(Color.WHITE, 0.8, 0.0, tint, 0.3)
	leaf_material.vertex_color_use_as_albedo = true
	leaf_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = leaf_mesh
	multimesh.instance_count = 650
	for i in range(650):
		var dir := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-0.25, 0.8), rng.randf_range(-1.0, 1.0)).normalized()
		var pos := position + Vector3(0.0, 3.7, 0.0) + dir * canopy_radius * rng.randf_range(0.35, 1.0) * Vector3(1.0, 0.65, 1.0)
		var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis(Vector3.RIGHT, rng.randf_range(-0.9, 0.9)) * Basis(Vector3.FORWARD, rng.randf_range(-0.6, 0.6))
		basis = basis.scaled(Vector3.ONE * rng.randf_range(0.8, 1.4))
		multimesh.set_instance_transform(i, Transform3D(basis, pos))
		var k := rng.randf_range(0.7, 1.15)
		multimesh.set_instance_color(i, Color(tint.r * k, tint.g * k, tint.b * k))
	var leaves := MultiMeshInstance3D.new()
	leaves.name = "TreeLeaves"
	leaves.multimesh = multimesh
	leaves.material_override = leaf_material
	leaves.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_root.add_child(leaves)

func _build_vegetation() -> void:
	# Grass lives in a few deliberate clusters (boundary, gravestones, tree roots, path edges),
	# so the ground shader and the stonework stay readable instead of being buried in blades.
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var patch_noise := FastNoiseLite.new()
	patch_noise.seed = 4
	patch_noise.frequency = 0.07
	var blade := PrismMesh.new()
	blade.size = Vector3(0.06, 1.0, 0.01)
	var grass_material := _mat(Color.WHITE, 1.0)
	grass_material.vertex_color_use_as_albedo = true
	grass_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var anchors: Array[Vector3] = [
		Vector3(-6.5, 0.0, 3.0), Vector3(8.6, 0.0, 5.2), Vector3(-8.3, 0.0, -9.8), Vector3(-10.5, 0.0, -5.0),
		Vector3(7.4, 0.0, -9.0), Vector3(-13.0, 0.0, 1.0), Vector3(12.5, 0.0, -2.0), Vector3(1.0, 0.0, 14.5),
	]
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var attempts := 0
	while transforms.size() < 2600 and attempts < 30000:
		attempts += 1
		var x := rng.randf_range(-23.0, 23.0)
		var z := rng.randf_range(-23.0, 23.0)
		if z > -12.5 and z < 15.0 and absf(x - _path_x(z)) < 2.0:
			continue
		if Vector2(x - 3.0, z + 5.0).length() < 6.2:
			continue
		if z < -12.0 and absf(x) < 10.0:
			continue
		var near_anchor := false
		for anchor in anchors:
			if Vector2(x - anchor.x, z - anchor.z).length() < 2.6:
				near_anchor = true
				break
		var at_edge := absf(x) > 19.0 or z > 18.0 or z < -21.0
		if not near_anchor and not at_edge:
			continue
		if patch_noise.get_noise_2d(x, z) < -0.2 and not near_anchor:
			continue
		var height := rng.randf_range(0.3, 0.62)
		if at_edge:
			height *= 1.2
		var tuft := rng.randi_range(3, 5)
		for blade_index in range(tuft):
			var bx := x + rng.randf_range(-0.14, 0.14)
			var bz := z + rng.randf_range(-0.14, 0.14)
			var h := height * rng.randf_range(0.7, 1.15)
			var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU)) * Basis(Vector3.RIGHT, rng.randf_range(-0.3, 0.3))
			basis = basis.scaled(Vector3(rng.randf_range(0.9, 1.3), h, 1.0))
			transforms.append(Transform3D(basis, Vector3(bx, h * 0.5, bz)))
			var tone := rng.randf_range(0.75, 1.1)
			if rng.randf() < 0.14:
				colors.append(Color(0.46 * tone, 0.55 * tone, 0.2 * tone))
			else:
				colors.append(Color(0.1 * tone, rng.randf_range(0.28, 0.4) * tone, 0.16 * tone))
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = blade
	multimesh.instance_count = transforms.size()
	for i in range(transforms.size()):
		multimesh.set_instance_transform(i, transforms[i])
		multimesh.set_instance_color(i, colors[i])
	var grass := MultiMeshInstance3D.new()
	grass.name = "InstancedGrass"
	grass.multimesh = multimesh
	grass.material_override = grass_material
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_root.add_child(grass)

	# Landmark teal tree beside the path, darker trees framing the edges.
	_build_tree(Vector3(-10.5, 0.0, -5.0), 3.6, Color("#3fb8a8"), 3)
	_build_tree(Vector3(-17.0, 0.0, 8.0), 3.0, Color("#1f5f66"), 5)
	_build_tree(Vector3(16.0, 0.0, 12.0), 3.2, Color("#1f5f66"), 9)
	_build_tree(Vector3(17.5, 0.0, -9.0), 3.0, Color("#256b66"), 11)


func _build_path_dressing() -> void:
	# Kerb stones along the path and two broken pillars give the middle ground structure.
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	var kerb_material := _stone(Color("#4d5568"), 0.5, 0.0, 4.0)
	var kerb_mesh := BoxMesh.new()
	kerb_mesh.size = Vector3(0.34, 0.2, 0.34)
	var kerb_transforms: Array[Transform3D] = []
	var z := 13.0
	while z > -12.0:
		for side in [-1.0, 1.0]:
			if rng.randf() < 0.55:
				var basis := Basis(Vector3.UP, rng.randf_range(0.0, TAU))
				basis = basis.scaled(Vector3(rng.randf_range(0.7, 1.5), rng.randf_range(0.7, 1.6), rng.randf_range(0.7, 1.4)))
				kerb_transforms.append(Transform3D(basis, Vector3(_path_x(z) + side * rng.randf_range(1.45, 1.85), 0.08, z + rng.randf_range(-0.3, 0.3))))
		z -= 0.85
	var kerb_multimesh := MultiMesh.new()
	kerb_multimesh.transform_format = MultiMesh.TRANSFORM_3D
	kerb_multimesh.mesh = kerb_mesh
	kerb_multimesh.instance_count = kerb_transforms.size()
	for i in range(kerb_transforms.size()):
		kerb_multimesh.set_instance_transform(i, kerb_transforms[i])
	var kerbs := MultiMeshInstance3D.new()
	kerbs.name = "PathKerbStones"
	kerbs.multimesh = kerb_multimesh
	kerbs.material_override = kerb_material
	world_root.add_child(kerbs)

	var pillar_material := _stone(Color("#555d70"), 0.5, 0.5, 1.5)
	for pillar in [Vector4(-4.8, -8.4, 1.9, 0.0), Vector4(9.6, -1.4, 1.2, 0.5)]:
		var base := Vector3(pillar.x, 0.0, pillar.y)
		_add_cylinder(world_root, 0.46, pillar.z, base + Vector3(0.0, pillar.z * 0.5, 0.0), pillar_material)
		_add_box(world_root, Vector3(0.62, 0.22, 0.62), base + Vector3(0.0, 0.11, 0.0), pillar_material, false, pillar.w)
		_add_box(world_root, Vector3(0.5, 0.3, 0.4), base + Vector3(0.7, 0.15, 0.3), pillar_material, false, 0.6 + pillar.w)
		_add_box(world_root, Vector3(0.36, 0.22, 0.3), base + Vector3(-0.55, 0.11, 0.55), pillar_material, false, -0.4)

func _build_fireflies() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 55
	var mote := SphereMesh.new()
	mote.radius = 0.035
	mote.height = 0.07
	mote.radial_segments = 6
	mote.rings = 3
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/firefly.gdshader") as Shader
	var multimesh := MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mote
	multimesh.instance_count = 46
	for i in range(46):
		var position := Vector3(rng.randf_range(-14.0, 14.0), rng.randf_range(0.5, 2.3), rng.randf_range(-12.0, 12.0))
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, position))
	var fireflies := MultiMeshInstance3D.new()
	fireflies.name = "Fireflies"
	fireflies.multimesh = multimesh
	fireflies.material_override = material
	fireflies.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world_root.add_child(fireflies)

func _build_crystals() -> void:
	var crystal_material := _mat(Color("#2a5a78"), 0.24, 0.18, Color("#40d0ff"), 2.2)
	for position in [Vector3(-8.2, 0.7, -3.6), Vector3(-9.0, 0.5, -7.0), Vector3(12.0, 0.6, -14.0)]:
		var crystal := MeshInstance3D.new()
		var mesh := PrismMesh.new()
		mesh.size = Vector3(0.55, 1.4, 0.55)
		crystal.mesh = mesh
		crystal.material_override = crystal_material
		crystal.position = position
		crystal.rotation = Vector3(0.0, randf_range(0.0, TAU), randf_range(-0.2, 0.2))
		world_root.add_child(crystal)
		var light := OmniLight3D.new()
		light.position = position
		light.light_color = Color("#50d8ff")
		light.light_energy = 0.8
		light.omni_range = 5.0
		world_root.add_child(light)

func _build_player() -> void:
	player = CharacterBody3D.new()
	player.name = "Kael"
	player.position = Vector3(0.0, 1.0, 5.0)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.38
	capsule.height = 1.8
	collision.shape = capsule
	player.add_child(collision)

	var armor := _mat(Color("#4a5670"), 0.38, 0.55)
	var plate := _mat(Color("#8c97b2"), 0.3, 0.75)
	var trim := _mat(Color("#cdd6ea"), 0.25, 0.85)
	var cloth := _mat(Color("#2a3150"), 0.95)
	var cloak_material := _mat(Color("#1d2440"), 0.98, 0.0, Color("#16335a"), 0.25)
	var rune_glow := _mat(Color("#7ee8ff"), 0.2, 0.0, Color("#5fe0ff"), 3.2)
	var skin_dark := _mat(Color("#1a1d2b"), 0.9)

	var visual := Node3D.new()
	visual.name = "KaelModel"
	player.add_child(visual)

	# Legs and boots.
	for side in [-1.0, 1.0]:
		var leg := _part(visual, CylinderMesh.new(), cloth, Vector3(side * 0.16, -0.5, 0.0))
		(leg.mesh as CylinderMesh).top_radius = 0.13
		(leg.mesh as CylinderMesh).bottom_radius = 0.1
		(leg.mesh as CylinderMesh).height = 0.7
		var boot := _part(visual, BoxMesh.new(), armor, Vector3(side * 0.16, -0.84, -0.05))
		(boot.mesh as BoxMesh).size = Vector3(0.2, 0.18, 0.34)
	# Torso: tapered chest plate over a waist.
	var torso := _part(visual, CylinderMesh.new(), armor, Vector3(0.0, 0.08, 0.0))
	(torso.mesh as CylinderMesh).top_radius = 0.34
	(torso.mesh as CylinderMesh).bottom_radius = 0.22
	(torso.mesh as CylinderMesh).height = 0.62
	var chest := _part(visual, BoxMesh.new(), plate, Vector3(0.0, 0.2, -0.17))
	(chest.mesh as BoxMesh).size = Vector3(0.46, 0.34, 0.1)
	var belt := _part(visual, CylinderMesh.new(), trim, Vector3(0.0, -0.2, 0.0))
	(belt.mesh as CylinderMesh).top_radius = 0.24
	(belt.mesh as CylinderMesh).bottom_radius = 0.24
	(belt.mesh as CylinderMesh).height = 0.07
	var sigil := _part(visual, SphereMesh.new(), rune_glow, Vector3(0.0, 0.18, -0.24))
	(sigil.mesh as SphereMesh).radius = 0.05
	(sigil.mesh as SphereMesh).height = 0.1
	# Pauldrons: stacked plates with spikes for a strong shoulder silhouette.
	for side in [-1.0, 1.0]:
		var pauldron := _part(visual, SphereMesh.new(), plate, Vector3(side * 0.4, 0.36, 0.0))
		(pauldron.mesh as SphereMesh).radius = 0.2
		(pauldron.mesh as SphereMesh).height = 0.26
		var spike := _part(visual, PrismMesh.new(), trim, Vector3(side * 0.5, 0.5, 0.0))
		(spike.mesh as PrismMesh).size = Vector3(0.14, 0.26, 0.14)
		spike.rotation_degrees = Vector3(0.0, 0.0, -side * 28.0)
		var arm := _part(visual, CylinderMesh.new(), armor, Vector3(side * 0.44, 0.08, 0.0))
		(arm.mesh as CylinderMesh).top_radius = 0.09
		(arm.mesh as CylinderMesh).bottom_radius = 0.07
		(arm.mesh as CylinderMesh).height = 0.5
		var gauntlet := _part(visual, BoxMesh.new(), plate, Vector3(side * 0.44, -0.2, 0.0))
		(gauntlet.mesh as BoxMesh).size = Vector3(0.14, 0.18, 0.14)
	# Head: helm with hood, glowing visor slit and horns.
	var head := _part(visual, SphereMesh.new(), armor, Vector3(0.0, 0.66, 0.0))
	(head.mesh as SphereMesh).radius = 0.19
	(head.mesh as SphereMesh).height = 0.4
	var hood := _part(visual, PrismMesh.new(), cloak_material, Vector3(0.0, 0.86, 0.08))
	(hood.mesh as PrismMesh).size = Vector3(0.46, 0.3, 0.46)
	var visor := _part(visual, BoxMesh.new(), rune_glow, Vector3(0.0, 0.68, -0.17))
	(visor.mesh as BoxMesh).size = Vector3(0.22, 0.04, 0.04)
	var face := _part(visual, BoxMesh.new(), skin_dark, Vector3(0.0, 0.64, -0.15))
	(face.mesh as BoxMesh).size = Vector3(0.2, 0.16, 0.06)
	# Cloak: tall tapered mantle that reads clearly from behind.
	var mantle := _part(visual, PrismMesh.new(), cloak_material, Vector3(0.0, -0.22, 0.27))
	(mantle.mesh as PrismMesh).size = Vector3(0.78, 1.05, 0.1)
	mantle.rotation_degrees = Vector3(0.0, 0.0, 0.0)
	var collar := _part(visual, CylinderMesh.new(), cloak_material, Vector3(0.0, 0.5, 0.06))
	(collar.mesh as CylinderMesh).top_radius = 0.3
	(collar.mesh as CylinderMesh).bottom_radius = 0.36
	(collar.mesh as CylinderMesh).height = 0.14

	# Varynth: ancient blade with runes, fuller, crossguard and pommel.
	sword_pivot = Node3D.new()
	sword_pivot.name = "VarynthPivot"
	sword_pivot.position = Vector3(0.46, -0.1, -0.05)
	sword_pivot.rotation.x = 0.85
	player.add_child(sword_pivot)
	var steel := _mat(Color("#d6e0f2"), 0.15, 0.92)
	var dark_steel := _mat(Color("#3a4260"), 0.3, 0.8)
	var gold := _mat(Color("#b8924a"), 0.3, 0.85)
	var grip := _part(sword_pivot, CylinderMesh.new(), cloth, Vector3(0.0, 0.0, 0.0))
	(grip.mesh as CylinderMesh).top_radius = 0.025
	(grip.mesh as CylinderMesh).bottom_radius = 0.025
	(grip.mesh as CylinderMesh).height = 0.26
	grip.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	var pommel := _part(sword_pivot, SphereMesh.new(), rune_glow, Vector3(0.0, 0.0, 0.15))
	(pommel.mesh as SphereMesh).radius = 0.045
	(pommel.mesh as SphereMesh).height = 0.09
	var guard := _part(sword_pivot, BoxMesh.new(), gold, Vector3(0.0, 0.0, -0.15))
	(guard.mesh as BoxMesh).size = Vector3(0.46, 0.05, 0.07)
	for side in [-1.0, 1.0]:
		var wing := _part(sword_pivot, PrismMesh.new(), gold, Vector3(side * 0.26, 0.0, -0.15))
		(wing.mesh as PrismMesh).size = Vector3(0.12, 0.08, 0.1)
		wing.rotation_degrees = Vector3(0.0, 0.0, -side * 90.0)
	var blade := _part(sword_pivot, BoxMesh.new(), steel, Vector3(0.0, 0.0, -0.72))
	(blade.mesh as BoxMesh).size = Vector3(0.11, 0.035, 1.1)
	var fuller := _part(sword_pivot, BoxMesh.new(), rune_glow, Vector3(0.0, 0.02, -0.7))
	(fuller.mesh as BoxMesh).size = Vector3(0.025, 0.02, 0.85)
	var edge_l := _part(sword_pivot, BoxMesh.new(), dark_steel, Vector3(-0.06, 0.0, -0.72))
	(edge_l.mesh as BoxMesh).size = Vector3(0.015, 0.03, 1.08)
	var edge_r := _part(sword_pivot, BoxMesh.new(), dark_steel, Vector3(0.06, 0.0, -0.72))
	(edge_r.mesh as BoxMesh).size = Vector3(0.015, 0.03, 1.08)
	var tip := _part(sword_pivot, PrismMesh.new(), steel, Vector3(0.0, 0.0, -1.34))
	(tip.mesh as PrismMesh).size = Vector3(0.11, 0.2, 0.035)
	tip.rotation_degrees = Vector3(-90.0, 0.0, 0.0)

	kael_light = OmniLight3D.new()
	kael_light.name = "KaelRimLight"
	kael_light.light_color = Color("#7fd8ff")
	kael_light.light_energy = 1.4
	kael_light.omni_range = 6.0
	kael_light.position = Vector3(0.0, 1.2, 0.6)
	player.add_child(kael_light)
	world_root.add_child(player)

func _part(parent: Node3D, mesh: Mesh, material: Material, position: Vector3) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.mesh = mesh
	instance.material_override = material
	instance.position = position
	parent.add_child(instance)
	return instance

func _build_enemy() -> void:
	enemy = CharacterBody3D.new()
	enemy.name = "Corrupted Sentinel"
	enemy.position = Vector3(3.2, 1.0, -5.0)
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.55
	capsule.height = 2.3
	collision.shape = capsule
	enemy.add_child(collision)
	var stone := _mat(Color("#4a3a5c"), 0.6, 0.35, Color("#4a1668"), 0.35)
	var crack := _mat(Color("#c050ff"), 0.2, 0.0, Color("#c050ff"), 3.0)
	var bone := _mat(Color("#8f8aa0"), 0.7, 0.1)
	# Hulking, hunched silhouette: broad shoulders, long arms, antlered skull.
	var torso := _part(enemy, CylinderMesh.new(), stone, Vector3(0.0, 0.25, 0.0))
	(torso.mesh as CylinderMesh).top_radius = 0.55
	(torso.mesh as CylinderMesh).bottom_radius = 0.3
	(torso.mesh as CylinderMesh).height = 0.95
	var core := _part(enemy, SphereMesh.new(), crack, Vector3(0.0, 0.3, -0.3))
	(core.mesh as SphereMesh).radius = 0.12
	(core.mesh as SphereMesh).height = 0.24
	var skull := _part(enemy, SphereMesh.new(), bone, Vector3(0.0, 0.98, -0.12))
	(skull.mesh as SphereMesh).radius = 0.26
	(skull.mesh as SphereMesh).height = 0.5
	for side in [-1.0, 1.0]:
		var shoulder := _part(enemy, SphereMesh.new(), stone, Vector3(side * 0.62, 0.65, 0.0))
		(shoulder.mesh as SphereMesh).radius = 0.3
		(shoulder.mesh as SphereMesh).height = 0.5
		var arm := _part(enemy, CylinderMesh.new(), stone, Vector3(side * 0.74, 0.05, -0.1))
		(arm.mesh as CylinderMesh).top_radius = 0.16
		(arm.mesh as CylinderMesh).bottom_radius = 0.2
		(arm.mesh as CylinderMesh).height = 1.0
		var fist := _part(enemy, SphereMesh.new(), bone, Vector3(side * 0.74, -0.55, -0.1))
		(fist.mesh as SphereMesh).radius = 0.22
		(fist.mesh as SphereMesh).height = 0.4
		var horn := _part(enemy, PrismMesh.new(), bone, Vector3(side * 0.24, 1.38, -0.1))
		(horn.mesh as PrismMesh).size = Vector3(0.12, 0.55, 0.12)
		horn.rotation_degrees = Vector3(0.0, 0.0, -side * 24.0)
		var eye := _part(enemy, SphereMesh.new(), crack, Vector3(side * 0.1, 1.02, -0.36))
		(eye.mesh as SphereMesh).radius = 0.05
		(eye.mesh as SphereMesh).height = 0.1
	var glow := OmniLight3D.new()
	glow.light_color = Color("#b050ff")
	glow.light_energy = 1.2
	glow.omni_range = 5.0
	glow.position = Vector3(0.0, 0.8, -0.5)
	enemy.add_child(glow)
	world_root.add_child(enemy)

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.name = "DynamicIsometricCamera"
	camera.fov = 52.0
	camera.current = true
	world_root.add_child(camera)
	_update_camera(1.0)

func _build_hud() -> void:
	var panel := ColorRect.new()
	panel.position = Vector2(14.0, 14.0)
	panel.size = Vector2(370.0, 138.0)
	panel.color = Color(0.015, 0.02, 0.035, 0.82)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	hud_label = Label.new()
	hud_label.position = Vector2(25.0, 20.0)
	hud_label.size = Vector2(350.0, 60.0)
	hud_label.add_theme_color_override("font_color", Color("#d9d9e8"))
	hud_label.add_theme_font_size_override("font_size", 14)
	hud_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hud_label)
	health_bar = _make_hud_bar(Vector2(25.0, 96.0), Vector2(330.0, 10.0), Color("#a94760"))
	health_bar.max_value = 100.0
	health_bar.value = player_health
	add_child(health_bar)
	enemy_health_bar = _make_hud_bar(Vector2(25.0, 116.0), Vector2(330.0, 8.0), Color("#8b4aa4"))
	enemy_health_bar.max_value = ENEMY_MAX_HEALTH
	enemy_health_bar.value = enemy_health
	add_child(enemy_health_bar)
	var crosshair := Crosshair.new()
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(crosshair)
	message_label = Label.new()
	message_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	message_label.offset_left = 18.0
	message_label.offset_top = -38.0
	message_label.offset_right = -18.0
	message_label.offset_bottom = -10.0
	message_label.add_theme_color_override("font_color", Color("#c4b8d7"))
	message_label.add_theme_font_size_override("font_size", 13)
	message_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(message_label)

func _make_hud_bar(position: Vector2, bar_size: Vector2, fill_color: Color) -> HudBar:
	var bar := HudBar.new()
	bar.position = position
	bar.size = bar_size
	bar.fill_color = fill_color
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return bar

func _build_pause_menu() -> void:
	pause_layer = Control.new()
	pause_layer.name = "PauseMenu"
	pause_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_layer.visible = false
	pause_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(pause_layer)
	var dim := ColorRect.new()
	dim.color = Color(0.015, 0.01, 0.025, 0.82)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_layer.add_child(dim)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	pause_layer.add_child(center)
	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(380.0, 240.0)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("#15111c")
	panel_style.border_color = Color("#735783")
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(5)
	panel_style.set_content_margin(SIDE_LEFT, 24.0)
	panel_style.set_content_margin(SIDE_RIGHT, 24.0)
	panel_style.set_content_margin(SIDE_TOP, 22.0)
	panel_style.set_content_margin(SIDE_BOTTOM, 22.0)
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	panel.add_child(column)
	var title := Label.new()
	title.text = "THE WORLD WAITS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 24)
	title.add_theme_color_override("font_color", Color("#e4d9e9"))
	column.add_child(title)
	_add_pause_button(column, "RESUME", _resume_game)
	_add_pause_button(column, "RETURN TO TITLE", _return_to_title)

func _add_pause_button(parent: VBoxContainer, caption: String, callback: Callable) -> void:
	var button := Button.new()
	button.text = caption
	button.custom_minimum_size.y = 42.0
	button.add_theme_font_size_override("font_size", 14)
	button.pressed.connect(callback)
	parent.add_child(button)

func _toggle_pause() -> void:
	is_paused = not is_paused
	pause_layer.visible = is_paused
	get_tree().paused = is_paused
	if is_paused:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	else:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _resume_game() -> void:
	_toggle_pause()

func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

func _return_to_title() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/main/main_menu.tscn")

func _process(delta: float) -> void:
	if is_paused:
		return
	attack_cooldown = maxf(0.0, attack_cooldown - delta)
	magic_cooldown = maxf(0.0, magic_cooldown - delta)
	combo_window = maxf(0.0, combo_window - delta)
	dodge_time = maxf(0.0, dodge_time - delta)
	dodge_cooldown = maxf(0.0, dodge_cooldown - delta)
	blade_storm_cooldown = maxf(0.0, blade_storm_cooldown - delta)
	enemy_attack_cooldown = maxf(0.0, enemy_attack_cooldown - delta)
	_update_camera(delta)
	_update_projectiles(delta)
	_update_effects(delta)
	_update_blade_storms(delta)
	_update_hud()

func _physics_process(delta: float) -> void:
	if is_paused:
		return
	_move_player(delta)
	_update_enemy(delta)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_toggle_pause()
		return
	if is_paused:
		return
	if event is InputEventMouseButton and event.pressed and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if event is InputEventMouseButton:
		if event.pressed:
			if event.button_index == MOUSE_BUTTON_LEFT:
				_sword_attack()
			elif event.button_index == MOUSE_BUTTON_RIGHT:
				_cast_shadow_bolt()
			elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
				camera_distance = maxf(4.0, camera_distance - 0.6)
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				camera_distance = minf(14.0, camera_distance + 0.6)
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		camera_yaw -= event.relative.x * MOUSE_SENSITIVITY
		camera_pitch = clampf(camera_pitch + event.relative.y * MOUSE_SENSITIVITY, 0.12, 1.2)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				_dodge()
			KEY_Q:
				_shadow_burst()
			KEY_E:
				_cast_blade_storm()
			KEY_F1:
				apply_ascii_preset(ascii_preset_index + 1)

func _move_player(delta: float) -> void:
	var input_vector := Vector2.ZERO
	if Input.is_key_pressed(KEY_A):
		input_vector.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		input_vector.x += 1.0
	if Input.is_key_pressed(KEY_W):
		input_vector.y -= 1.0
	if Input.is_key_pressed(KEY_S):
		input_vector.y += 1.0
	input_vector = input_vector.normalized()

	var camera_right := camera.global_transform.basis.x
	camera_right.y = 0.0
	camera_right = camera_right.normalized()
	var camera_forward := -camera.global_transform.basis.z
	camera_forward.y = 0.0
	camera_forward = camera_forward.normalized()
	var move_direction := (camera_right * input_vector.x) + (camera_forward * -input_vector.y)
	if move_direction.length_squared() > 1.0:
		move_direction = move_direction.normalized()

	var speed := PLAYER_SPEED
	if Input.is_key_pressed(KEY_SHIFT):
		speed *= 1.45
	if dodge_time > 0.0:
		speed *= 2.4
	player.velocity.x = move_toward(player.velocity.x, move_direction.x * speed, 25.0 * delta)
	player.velocity.z = move_toward(player.velocity.z, move_direction.z * speed, 25.0 * delta)
	player.velocity.y = -0.5
	player.move_and_slide()
	var aiming := attack_cooldown > 0.0 or magic_cooldown > 0.55
	if aiming:
		_face_direction(_aim_direction(), delta)
	elif move_direction.length_squared() > 0.01:
		_face_direction(move_direction, delta)

func _aim_direction() -> Vector3:
	var forward := -camera.global_transform.basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.0001:
		return -player.global_transform.basis.z
	return forward.normalized()

func _face_direction(direction: Vector3, delta: float, snap: bool = false) -> void:
	if direction.length_squared() < 0.0001:
		return
	var target_yaw := atan2(-direction.x, -direction.z)
	if snap:
		player.rotation.y = target_yaw
	else:
		player.rotation.y = lerp_angle(player.rotation.y, target_yaw, 1.0 - exp(-delta * 14.0))

func _mouse_viewport_position() -> Vector2:
	var visible_rect := get_viewport().get_visible_rect()
	if visible_rect.size.x <= 0.0 or visible_rect.size.y <= 0.0:
		return Vector2(render_viewport.size) * 0.5
	var mouse_position := get_viewport().get_mouse_position() - visible_rect.position
	var normalized := Vector2(
		mouse_position.x / visible_rect.size.x,
		mouse_position.y / visible_rect.size.y
	)
	return normalized * Vector2(render_viewport.size)

func _mouse_ground_point() -> Vector3:
	# Mouse is captured for camera orbit, so the aim point is the crosshair at screen centre.
	if not is_instance_valid(camera) or not is_instance_valid(player):
		return Vector3.INF
	var centre := Vector2(render_viewport.size) * 0.5
	var ray_origin := camera.project_ray_origin(centre)
	var ray_direction := camera.project_ray_normal(centre)
	var space_state := _get_direct_space_state()
	if space_state != null:
		var query := PhysicsRayQueryParameters3D.create(ray_origin, ray_origin + ray_direction * 120.0)
		query.exclude = [player.get_rid()]
		var hit := space_state.intersect_ray(query)
		if not hit.is_empty():
			var hit_position: Vector3 = hit["position"]
			if hit_position.distance_to(player.global_position) > 2.0:
				var flat := Vector3(hit_position.x - player.global_position.x, 0.0, hit_position.z - player.global_position.z)
				if flat.length() > AIM_MAX_RANGE:
					hit_position = player.global_position + flat.normalized() * AIM_MAX_RANGE
					hit_position.y = 0.0
				return hit_position
	return player.global_position + _aim_direction() * 12.0

func _get_direct_space_state() -> PhysicsDirectSpaceState3D:
	if not is_instance_valid(render_viewport):
		return null
	var world: World3D = render_viewport.world_3d
	if world == null:
		return null
	return world.direct_space_state

func _update_camera(delta: float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(camera):
		return
	var smooth := 1.0 - exp(-delta * 30.0)
	view_yaw = lerp_angle(view_yaw, camera_yaw, smooth)
	view_pitch = lerpf(view_pitch, camera_pitch, smooth)
	var horizontal_distance := camera_distance * cos(view_pitch)
	var offset := Vector3(
		sin(view_yaw) * horizontal_distance,
		camera_distance * sin(view_pitch),
		cos(view_yaw) * horizontal_distance
	)
	var focus := player.global_position + Vector3.UP * 1.0 + camera_focus_offset
	var desired_position := focus + offset
	var pulled_in := false
	var space_state := _get_direct_space_state()
	if space_state != null:
		var camera_query := PhysicsRayQueryParameters3D.create(focus, desired_position)
		camera_query.exclude = [player.get_rid()]
		var camera_hit := space_state.intersect_ray(camera_query)
		if not camera_hit.is_empty():
			var hit_position: Vector3 = camera_hit["position"]
			var hit_normal: Vector3 = camera_hit["normal"]
			desired_position = hit_position + hit_normal * 0.35
			pulled_in = true
	if pulled_in:
		camera.global_position = desired_position
	else:
		camera.global_position = camera.global_position.lerp(desired_position, 1.0 - exp(-delta * 22.0))
	# Look at a ground point ahead of Kael instead of at Kael: the screen centre (the crosshair) then
	# rests in front of him, like an over-the-shoulder action camera. Orbit and zoom are unchanged.
	var aim_forward := Vector3(-sin(view_yaw), 0.0, -cos(view_yaw))
	var aim_right := Vector3(cos(view_yaw), 0.0, -sin(view_yaw))
	var look_target := player.global_position + aim_forward * AIM_DISTANCE + aim_right * AIM_SIDE_OFFSET
	look_target.y = 0.0
	camera.look_at(look_target, Vector3.UP)

func _sword_attack() -> void:
	if attack_cooldown > 0.0:
		return
	attack_cooldown = 0.42
	_face_direction(_aim_direction(), 0.0, true)
	combo_index = (combo_index % 3) + 1 if combo_window > 0.0 else 1
	combo_window = 0.9
	var swing := 1.2 if combo_index % 2 == 1 else -1.2
	var tween := create_tween()
	tween.tween_property(sword_pivot, "rotation:y", swing, 0.10)
	tween.tween_property(sword_pivot, "rotation:y", -swing * 0.8, 0.12)
	tween.tween_property(sword_pivot, "rotation:y", 0.0, 0.16)
	_spawn_slash_effect()
	if not enemy_dead and is_instance_valid(enemy):
		var to_enemy := enemy.global_position - player.global_position
		var distance := to_enemy.length()
		var facing := -player.global_transform.basis.z
		if distance <= 2.65 and facing.dot(to_enemy.normalized()) > 0.05:
			_damage_enemy(22.0 + float(combo_index - 1) * 7.0, "SWORD HIT")
		else:
			_show_message("The blade cuts through the air. Turn toward your target.")

func _spawn_slash_effect() -> void:
	var slash := MeshInstance3D.new()
	var mesh := TorusMesh.new()
	mesh.inner_radius = 0.65
	mesh.outer_radius = 0.78
	slash.mesh = mesh
	slash.material_override = _mat(Color("#b9d8ff"), 0.25, 0.0, Color("#82baff"), 2.0)
	slash.scale = Vector3(1.0, 0.08, 0.6)
	slash.position = player.global_position + (-player.global_transform.basis.z) + Vector3.UP * 0.8
	slash.rotation.x = PI * 0.5
	world_root.add_child(slash)
	transient_effects.append({"node": slash, "life": 0.2, "kind": "slash"})

func _cast_shadow_bolt() -> void:
	if magic_cooldown > 0.0:
		_show_message("Shadow energy is recovering.")
		return
	var target := _mouse_ground_point()
	if target == Vector3.INF:
		_show_message("No valid cursor target.")
		return
	magic_cooldown = 0.85
	_face_direction(_aim_direction(), 0.0, true)
	var forward := -player.global_transform.basis.z
	var right := player.global_transform.basis.x
	var spawn := player.global_position + Vector3.UP * 0.8 + forward * 0.55 + right * 0.28
	var bolt := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 0.2
	mesh.height = 0.4
	bolt.mesh = mesh
	bolt.material_override = _mat(Color("#4625a8"), 0.18, 0.0, Color("#8b4dff"), 3.0)
	bolt.position = spawn
	world_root.add_child(bolt)
	var direction := target - spawn
	direction.y = 0.0
	if direction.length_squared() < 0.001:
		direction = forward
	projectiles.append({"node": bolt, "direction": direction.normalized(), "life": 2.4, "damage": 35.0})
	_show_message("UMBRAL BOLT")

func _shadow_burst() -> void:
	if magic_cooldown > 0.0:
		_show_message("Shadow energy is recovering.")
		return
	magic_cooldown = 2.0
	var pulse := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radius = 1.0
	mesh.height = 2.0
	pulse.mesh = mesh
	pulse.material_override = _mat(Color("#32165c"), 0.22, 0.0, Color("#713cff"), 2.4)
	pulse.position = player.global_position + Vector3.UP * 0.8
	pulse.scale = Vector3(0.2, 0.2, 0.2)
	world_root.add_child(pulse)
	transient_effects.append({"node": pulse, "life": 0.38, "kind": "burst"})
	if not enemy_dead and is_instance_valid(enemy) and player.global_position.distance_to(enemy.global_position) < 4.0:
		_damage_enemy(42.0, "ABYSSAL PULSE")
	_show_message("THE DARKNESS ANSWERS")

func _ensure_blade_storm_assets() -> bool:
	if blade_storm_mesh != null:
		return true
	blade_storm_sheet = load(BLADE_STORM_SHEET) as Texture2D
	blade_storm_shader = load(BLADE_STORM_SHADER) as Shader
	if blade_storm_sheet == null or blade_storm_shader == null:
		push_warning("Blade Storm assets missing: " + BLADE_STORM_SHEET)
		return false
	var scale_m := BLADE_STORM_METRES_PER_PIXEL
	blade_storm_mesh = QuadMesh.new()
	blade_storm_mesh.size = BLADE_STORM_FRAME_SIZE * scale_m
	# Shift the quad so the impact point inside the frame sits at the node's origin.
	blade_storm_mesh.center_offset = Vector3(
		(BLADE_STORM_FRAME_SIZE.x * 0.5 - BLADE_STORM_ANCHOR.x) * scale_m,
		(BLADE_STORM_ANCHOR.y - BLADE_STORM_FRAME_SIZE.y * 0.5) * scale_m,
		0.0)
	return true

func _cast_blade_storm() -> void:
	if blade_storm_cooldown > 0.0:
		_show_message("Blade Storm: " + str(snappedf(blade_storm_cooldown, 0.1)) + "s")
		return
	var target := _mouse_ground_point()
	if target == Vector3.INF:
		_show_message("No valid target.")
		return
	if not _ensure_blade_storm_assets():
		_show_message("Blade Storm effect files not found.")
		return
	blade_storm_cooldown = BLADE_STORM_COOLDOWN
	_face_direction(_aim_direction(), 0.0, true)
	target.y = 0.05
	var fx := MeshInstance3D.new()
	fx.name = "BladeStorm"
	fx.mesh = blade_storm_mesh
	fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	fx.extra_cull_margin = 6.0
	var material := ShaderMaterial.new()
	material.shader = blade_storm_shader
	material.set_shader_parameter("sheet", blade_storm_sheet)
	material.set_shader_parameter("columns", BLADE_STORM_COLUMNS)
	material.set_shader_parameter("rows", BLADE_STORM_ROWS)
	material.set_shader_parameter("frame", 0)
	material.set_shader_parameter("intensity", 1.0)
	fx.material_override = material
	fx.position = target
	var flash := OmniLight3D.new()
	flash.light_color = Color("#9fd0ff")
	flash.omni_range = 7.0
	flash.light_energy = 0.0
	flash.position = Vector3(0.0, 1.2, 0.0)
	fx.add_child(flash)
	world_root.add_child(fx)
	blade_storms.append({"node": fx, "material": material, "light": flash, "time": 0.0, "target": target, "hit": false})
	_show_message("BLADE STORM")

func _update_blade_storms(delta: float) -> void:
	for i in range(blade_storms.size() - 1, -1, -1):
		var storm: Dictionary = blade_storms[i]
		var node := storm["node"] as Node3D
		if not is_instance_valid(node):
			blade_storms.remove_at(i)
			continue
		storm["time"] = float(storm["time"]) + delta
		var frame := int(float(storm["time"]) * BLADE_STORM_FPS)
		if frame >= BLADE_STORM_FRAMES:
			node.queue_free()
			blade_storms.remove_at(i)
			continue
		(storm["material"] as ShaderMaterial).set_shader_parameter("frame", frame)
		var light := storm["light"] as OmniLight3D
		var since_impact := float(frame - BLADE_STORM_IMPACT_FRAME)
		light.light_energy = 0.0 if since_impact < -2.0 else 6.0 * clampf(1.0 - maxf(since_impact, 0.0) / 16.0, 0.0, 1.0)
		if not bool(storm["hit"]) and frame >= BLADE_STORM_IMPACT_FRAME:
			storm["hit"] = true
			_blade_storm_impact(storm["target"])
		blade_storms[i] = storm

func _blade_storm_impact(target: Vector3) -> void:
	if enemy_dead or not is_instance_valid(enemy):
		return
	var flat := Vector2(enemy.global_position.x - target.x, enemy.global_position.z - target.z)
	if flat.length() <= BLADE_STORM_RADIUS:
		_damage_enemy(BLADE_STORM_DAMAGE, "BLADE STORM")
	else:
		_show_message("The blades strike empty ground.")

func _dodge() -> void:
	if dodge_time > 0.0 or dodge_cooldown > 0.0:
		return
	dodge_time = 0.24
	dodge_cooldown = 0.72
	var direction := Vector3(player.velocity.x, 0.0, player.velocity.z).normalized()
	if direction.length_squared() < 0.01:
		direction = -player.global_transform.basis.z
	player.velocity.x = direction.x * 15.0
	player.velocity.z = direction.z * 15.0
	_show_message("SHADOW STEP")

func _damage_enemy(amount: float, message: String) -> void:
	if enemy_dead:
		return
	enemy_health = maxf(0.0, enemy_health - amount)
	var push := (enemy.global_position - player.global_position).normalized()
	enemy.global_position += push * 0.22
	_show_message(message + "  -" + str(roundi(amount)))
	if enemy_health <= 0.0:
		enemy_dead = true
		enemy.queue_free()
		_show_message("THE SENTINEL FALLS. THE SANCTUARY IS QUIET.")

func _update_enemy(delta: float) -> void:
	if enemy_dead or not is_instance_valid(enemy):
		return
	var to_player := player.global_position - enemy.global_position
	var distance := to_player.length()
	if distance > 1.55 and distance < 15.0:
		var direction := to_player.normalized()
		enemy.velocity.x = direction.x * 2.25
		enemy.velocity.z = direction.z * 2.25
		enemy.velocity.y = -0.5
		enemy.move_and_slide()
		enemy.look_at(Vector3(player.global_position.x, enemy.global_position.y, player.global_position.z), Vector3.UP)
	else:
		enemy.velocity = Vector3.ZERO
	if distance <= 1.65 and enemy_attack_cooldown <= 0.0 and dodge_time <= 0.0:
		enemy_attack_cooldown = 1.35
		player_health = maxf(0.0, player_health - 12.0)
		_show_message("THE SENTINEL STRIKES  -12 HP")
		if player_health <= 0.0:
			player_health = 100.0
			player.global_position = Vector3(0.0, 1.0, 5.0)
			_show_message("YOU RETURN TO THE SHRINE")

func _update_projectiles(delta: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var projectile: Dictionary = projectiles[i]
		var node := projectile["node"] as Node3D
		projectile["life"] = float(projectile["life"]) - delta
		var previous_position := node.global_position
		var direction: Vector3 = projectile["direction"]
		var next_position: Vector3 = previous_position + direction * 17.0 * delta
		var space_state := _get_direct_space_state()
		var hit: Dictionary = {}
		if space_state != null:
			var query := PhysicsRayQueryParameters3D.create(previous_position, next_position)
			query.exclude = [player.get_rid()]
			hit = space_state.intersect_ray(query)
		node.global_position = next_position
		node.rotate_y(delta * 5.0)
		if not hit.is_empty() and hit["collider"] == enemy and not enemy_dead:
			_damage_enemy(float(projectile["damage"]), "UMBRAL BOLT HIT")
			node.queue_free()
			projectiles.remove_at(i)
		elif not hit.is_empty():
			node.queue_free()
			projectiles.remove_at(i)
		elif float(projectile["life"]) <= 0.0:
			node.queue_free()
			projectiles.remove_at(i)
		else:
			projectiles[i] = projectile

func _update_effects(delta: float) -> void:
	for i in range(transient_effects.size() - 1, -1, -1):
		var effect: Dictionary = transient_effects[i]
		var node := effect["node"] as Node3D
		effect["life"] = float(effect["life"]) - delta
		var life := float(effect["life"])
		if effect["kind"] == "burst":
			var progress := 1.0 - clampf(life / 0.38, 0.0, 1.0)
			node.scale = Vector3.ONE * lerpf(0.3, 3.4, progress)
		else:
			node.scale *= 1.0 + delta * 2.0
		if life <= 0.0:
			node.queue_free()
			transient_effects.remove_at(i)
		else:
			transient_effects[i] = effect

func _update_hud() -> void:
	if not is_instance_valid(hud_label):
		return
	var enemy_text := "DEFEATED" if enemy_dead else str(roundi(enemy_health)) + " / 150"
	hud_label.text = "THE HOLLOW CROWN  //  THE LAST SANCTUARY\n"
	hud_label.text += "KAEL   VITALITY  " + str(roundi(player_health)) + " / 100\n"
	hud_label.text += "CORRUPTED SENTINEL   " + enemy_text
	if is_instance_valid(health_bar):
		health_bar.value = player_health
	if is_instance_valid(enemy_health_bar):
		enemy_health_bar.value = enemy_health

func _show_message(value: String) -> void:
	if is_instance_valid(message_label):
		message_label.text = value

func _run_selftest() -> void:
	await get_tree().create_timer(0.6).timeout
	print("SELFTEST mouse_mode=", Input.mouse_mode, " yaw=", snapped(camera_yaw, 0.001), " pitch=", snapped(camera_pitch, 0.001))
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(150.0, -60.0)
	Input.parse_input_event(motion)
	await get_tree().create_timer(0.4).timeout
	print("SELFTEST after motion yaw=", snapped(camera_yaw, 0.001), " pitch=", snapped(camera_pitch, 0.001), " view_yaw=", snapped(view_yaw, 0.001))
	print("SELFTEST aim=", _aim_direction(), " target=", _mouse_ground_point())
