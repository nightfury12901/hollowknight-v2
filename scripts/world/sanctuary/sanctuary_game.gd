extends "res://scripts/visual_prototype/kael_rigged_game.gd"
## The Last Sanctuary: region gameplay layer on top of the existing rigged ASCII combat scene.
##
## Inheritance keeps every existing system (Kael's rig, combat, Shadow Arts, Sentinel AI, camera
## and the 960x540 SubViewport -> full_ascii.gdshader pipeline) owned by the base scripts. This
## layer only overrides what assumed a flat world at y = 0, and adds: gravity + jump, interaction,
## dialogue, journal, quests, inventory effects, save/load, encounters and zone lighting.
##
## Controls added/changed: SPACE jump, C Shadow Step (was SPACE), F interact, J journal,
## H drink Ember Draught, F5 save, F9 load. All other existing bindings are unchanged.

const HeightField := preload("res://scripts/world/sanctuary/height_field.gd")
const Kit := preload("res://scripts/world/sanctuary/kit.gd")
const Region := preload("res://scripts/world/sanctuary/sanctuary_region.gd")
const DialogueUI := preload("res://scripts/dialogue/dialogue_ui.gd")
const JournalUI := preload("res://scripts/ui/journal_ui.gd")
const ToneSynth := preload("res://scripts/world/sanctuary/tone_synth.gd")

const GRAVITY := 24.0
const JUMP_VELOCITY := 7.4
const COYOTE_TIME := 0.14
const JUMP_BUFFER := 0.15
const MAX_FALL := 38.0
const START_POS := Vector3(1.5, 16.2, -117.0)
const START_YAW := PI
const KAEL_HALF := 0.9
const ENEMY_HALF := 1.15

const CharacterModel := preload("res://scripts/world/sanctuary/character_model.gd")
var dawn_rim: DirectionalLight3D
var _cam_probe: SphereShape3D = _make_cam_probe()
var cam_len := 6.0
var cam_avoid := Vector2.ZERO   # eased extra (pitch, yaw) in degrees while the view is boxed in
var zone_min_pitch := -90.0
var zone_max_pitch := 90.0
var zone_shoulder := CAMERA_SHOULDER
var cam_shoulder := CAMERA_SHOULDER
var mood_ambient := Color("#2e3648")
var mood_energy := -1.0
var mood_fog := Color("#2a3240")
var enemy_model: Node3D
var enemy_model_state := -1
var talking_npc := ""
var hf: HeightField
var kit: Kit
var region: Node3D
var moonlight: DirectionalLight3D
var world_env: Environment
var base_ambient := 0.16
var base_moon := 2.2

# Traversal
var vertical_velocity := 0.0
var coyote_t := 0.0
var jump_buffer_t := 0.0
var airborne_t := 0.0
var landing_squash := 0.0
var motion_lock := false
var last_safe_pos := START_POS

# UI
var dialogue_ui: Control
var journal_ui: Control
var prompt_label: Label
var quest_label: RichTextLabel
var toast_box: VBoxContainer
var corruption_bar: HudBar
var fade_rect: ColorRect
var focused_interactable: Interactable
var title_card: Label
var title_card_t := 0.0

# Encounters: the base controller drives exactly one enemy. Each encounter re-uses that slot.
var encounters: Dictionary = {}
var current_encounter := ""
var combat_locked := false
var sfx_player: AudioStreamPlayer
var ambience_player: AudioStreamPlayer
var underground_mix := 0.0
var zone_name := ""
var autosave_cooldown := 0.0

# ------------------------------------------------------------------------------------------------
# Setup
# ------------------------------------------------------------------------------------------------
## Sanctuary looks for the same full_ascii shader (unchanged). The base presets kept everything
## near grey (saturation 0.35) on a 6 px grid; these keep the glyph identity but let each glyph
## carry the surface colour, use larger cells, and keep empty space near-black so lit forms pop.
const SANCTUARY_ASCII_PRESETS: Array[Dictionary] = [
	# Default: the material-aware renderer (assets/shaders/sanctuary_ascii.gdshader). Every other
	# preset uses the original full_ascii.gdshader unchanged.
	{"name": "SANCTUARY", "shader": "sanctuary", "rows": 60, "contrast": 1.04, "brightness": 0.1, "gamma": 0.78,
		"color_intensity": 1.1, "cell_fill": 0.62, "effect_strength": 1.0, "saturation": 0.72,
		"accent_saturation": 1.35, "ink_boost": 1.45, "ink_gain": 1.25, "dark_glyph_threshold": 0.16,
		"vignette_strength": 0.25, "shadow_lift": 0.04, "glow_threshold": 0.74, "highlight_knee": 0.78,
		"shadow_glyph": 0.55, "outline_strength": 0.55, "edge_glyphs": 0.0, "edge_strength": 0.6, "use_albedo": 1.0},
	# Default: larger cells, no edge-line glyphs, glyphs only where there is light, and the smooth
	# image showing through underneath, so shapes and inscriptions read before the texture does.
	{"name": "SANCTUARY CLEAN (ORIGINAL SHADER)", "rows": 56, "contrast": 1.02, "brightness": 0.1, "gamma": 0.76,
		"color_intensity": 1.1, "cell_fill": 0.7, "edge_strength": 0.35, "edge_glyphs": 0.0, "effect_strength": 1.0,
		"saturation": 0.72, "accent_saturation": 1.35, "grass_saturation": 1.0, "ink_boost": 1.35, "ink_gain": 1.4,
		"dark_glyph_threshold": 0.26, "vignette_strength": 0.25, "shadow_lift": 0.06, "glow_threshold": 0.72,
		"scroll_text_strength": 0.0},
	{"name": "SANCTUARY COLOUR", "rows": 84, "contrast": 1.02, "brightness": 0.1, "gamma": 0.76,
		"color_intensity": 1.1, "cell_fill": 0.34, "edge_strength": 1.15, "effect_strength": 1.0,
		"saturation": 0.72, "accent_saturation": 1.35, "grass_saturation": 1.0, "ink_boost": 1.9,
		"dark_glyph_threshold": 0.05, "vignette_strength": 0.34, "shadow_lift": 0.06, "glow_threshold": 0.72, "edge_glyphs": 1.0, "ink_gain": 2.4, "scroll_text_strength": 0.0},
	{"name": "SANCTUARY FINE", "rows": 110, "contrast": 1.18, "brightness": 0.03, "gamma": 0.92,
		"color_intensity": 1.12, "cell_fill": 0.3, "edge_strength": 1.0, "effect_strength": 1.0,
		"saturation": 0.8, "accent_saturation": 1.3, "grass_saturation": 1.0, "ink_boost": 1.45,
		"dark_glyph_threshold": 0.08, "vignette_strength": 0.4, "shadow_lift": 0.03, "glow_threshold": 0.75, "edge_glyphs": 1.0, "ink_gain": 2.4, "scroll_text_strength": 0.0},
	{"name": "CLASSIC (ORIGINAL)", "rows": 120, "contrast": 1.1, "brightness": 0.0, "gamma": 1.0,
		"color_intensity": 1.0, "cell_fill": 0.75, "edge_strength": 0.8, "effect_strength": 1.0,
		"saturation": 0.35, "accent_saturation": 1.0, "grass_saturation": 0.55, "ink_boost": 1.3,
		"dark_glyph_threshold": 0.12, "vignette_strength": 0.5, "shadow_lift": 0.0, "glow_threshold": 0.8, "edge_glyphs": 1.0, "ink_gain": 2.4, "scroll_text_strength": 0.045},
	{"name": "PIXEL ONLY", "rows": 120, "contrast": 1.0, "brightness": 0.0, "gamma": 1.0,
		"color_intensity": 1.0, "cell_fill": 0.75, "edge_strength": 1.0, "effect_strength": 0.0,
		"saturation": 1.0, "accent_saturation": 1.0, "grass_saturation": 1.0, "ink_boost": 1.3,
		"dark_glyph_threshold": 0.12, "vignette_strength": 0.3, "shadow_lift": 0.0, "glow_threshold": 0.8, "edge_glyphs": 1.0, "ink_gain": 2.4, "scroll_text_strength": 0.0},
]
var _sanctuary_preset_started := false

func apply_ascii_preset(index: int, announce: bool = true) -> void:
	if ascii_material == null:
		return
	if not _sanctuary_preset_started:
		_sanctuary_preset_started = true
		index = 0   # the base pipeline asks for its own default; the Sanctuary starts in colour
		for arg in OS.get_cmdline_user_args():
			if arg.begins_with("--ascii-preset="):
				index = int(arg.get_slice("=", 1))
	ascii_preset_index = posmod(index, SANCTUARY_ASCII_PRESETS.size())
	var preset: Dictionary = SANCTUARY_ASCII_PRESETS[ascii_preset_index]
	_set_ascii_shader(String(preset.get("shader", "classic")))
	ascii_rows = int(preset["rows"])
	for key in preset:
		if key != "name" and key != "rows" and key != "shader":
			ascii_material.set_shader_parameter(key, preset[key])
	_apply_ascii_overrides()
	_update_ascii_grid()
	if announce:
		_show_message("ASCII PRESET: " + String(preset["name"]) + "   (F1 to cycle)")

# --- Material-aware ASCII ----------------------------------------------------------------------
const SANCTUARY_SHADER := preload("res://assets/shaders/sanctuary_ascii.gdshader")
const SANCTUARY_ATLAS := preload("res://assets/ui/sanctuary_glyph_atlas.png")
var _classic_shader: Shader
var _classic_atlas: Texture2D
var ascii_mode := "classic"
var material_pass: SubViewport
var material_cam: Camera3D
var figure_pass: SubViewport
var figure_cam: Camera3D
const FIGURE_LAYER := 1 << 19      # visual layer 20: Kael and the current enemy (mask pass only)
var _figure_layer_t := 0.0

## Swaps the glyph shader in place. The classic shader and atlas are kept for the other presets.
func _set_ascii_shader(mode: String) -> void:
	if _classic_shader == null:
		_classic_shader = ascii_material.shader
		_classic_atlas = ascii_material.get_shader_parameter("glyph_atlas")
	ascii_mode = mode
	if mode == "sanctuary":
		ascii_material.shader = SANCTUARY_SHADER
		ascii_material.set_shader_parameter("glyph_atlas", SANCTUARY_ATLAS)
		ascii_material.set_shader_parameter("atlas_grid", Vector2(16.0, 8.0))
		ascii_material.set_shader_parameter("glyph_texels", Vector2(16.0, 24.0))
		_ensure_material_pass()
	else:
		ascii_material.shader = _classic_shader
		ascii_material.set_shader_parameter("glyph_atlas", _classic_atlas)
		ascii_material.set_shader_parameter("atlas_grid", Vector2(16.0, 5.0))
		ascii_material.set_shader_parameter("glyph_texels", Vector2(8.0, 12.0))
	ascii_material.set_shader_parameter("source_texture", render_viewport.get_texture())
	if material_pass != null:
		material_pass.render_target_update_mode = SubViewport.UPDATE_ALWAYS if mode == "sanctuary" and not _no_material_pass() else SubViewport.UPDATE_DISABLED

func _no_material_pass() -> bool:
	return OS.get_cmdline_user_args().has("--no-material-pass")

## The unshaded material pass: a second camera in the same world, one texel per glyph cell,
## drawing surface colour without lighting. Cheap (about 150 x 60 pixels, no lights or shadows).
func _ensure_material_pass() -> void:
	if material_pass != null:
		return
	material_pass = SubViewport.new()
	material_pass.name = "MaterialPass"
	material_pass.own_world_3d = false
	material_pass.world_3d = render_viewport.find_world_3d()
	material_pass.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
	material_pass.msaa_3d = Viewport.MSAA_DISABLED
	material_pass.positional_shadow_atlas_size = 0
	material_pass.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	material_pass.size = Vector2i(160, 60)
	add_child(material_pass)
	material_cam = Camera3D.new()
	material_cam.name = "MaterialCamera"
	material_pass.add_child(material_cam)
	material_cam.current = true
	ascii_material.set_shader_parameter("albedo_texture", material_pass.get_texture())
	# Figure mask: only Kael and the enemy (visual layer 20), white on transparent.
	figure_pass = SubViewport.new()
	figure_pass.name = "FigurePass"
	figure_pass.own_world_3d = false
	figure_pass.world_3d = render_viewport.find_world_3d()
	figure_pass.transparent_bg = true
	figure_pass.debug_draw = Viewport.DEBUG_DRAW_UNSHADED
	figure_pass.msaa_3d = Viewport.MSAA_DISABLED
	figure_pass.positional_shadow_atlas_size = 0
	figure_pass.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	figure_pass.size = Vector2i(160, 60)
	add_child(figure_pass)
	figure_cam = Camera3D.new()
	figure_cam.name = "FigureCamera"
	figure_cam.cull_mask = FIGURE_LAYER
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.background_color = Color(0, 0, 0, 0)
	figure_cam.environment = env
	figure_pass.add_child(figure_cam)
	figure_cam.current = true
	ascii_material.set_shader_parameter("figure_texture", figure_pass.get_texture())
	if _no_material_pass():
		ascii_material.set_shader_parameter("use_albedo", 0.0)

func _update_ascii_grid() -> void:
	super._update_ascii_grid()
	if material_pass != null and ascii_material != null:
		var cell: Vector2 = ascii_material.get_shader_parameter("cell_px")
		var ds := get_viewport().get_visible_rect().size
		if cell.x > 0.0 and cell.y > 0.0:
			# Two texels per cell each way; the shader averages them (one texel point-sampled a
			# textured surface and made material edges flicker on brick patterns).
			var grid := Vector2i(int(ceil(ds.x / cell.x)), int(ceil(ds.y / cell.y)))
			material_pass.size = grid * 2
			if figure_pass != null:
				figure_pass.size = grid * 2

## Per frame: the material camera follows the game camera; Kael and the enemy are passed as
## screen rectangles; the scene tint lets the no-pass fallback white-balance coloured light.
func _update_ascii_frame() -> void:
	if ascii_material == null or ascii_mode != "sanctuary" or not is_instance_valid(camera):
		return
	if material_cam != null:
		material_cam.global_transform = camera.global_transform
		material_cam.fov = camera.fov
		material_cam.near = camera.near
		# Only the near 70 m carry material data (that is where glyph families are legible);
		# beyond it the shader classifies the lit colour. Halves the pass's draw calls outdoors.
		material_cam.far = minf(camera.far, 70.0)
		material_cam.cull_mask = camera.cull_mask
	if figure_cam != null:
		figure_cam.global_transform = camera.global_transform
		figure_cam.fov = camera.fov
		figure_cam.near = camera.near
		figure_cam.far = minf(camera.far, 45.0)
		# Keep Kael's and the enemy's meshes on the figure layer (models are swapped per encounter).
		_figure_layer_t -= get_process_delta_time()
		if _figure_layer_t <= 0.0:
			_figure_layer_t = 0.5
			for who in [player, enemy]:
				if is_instance_valid(who):
					for vi in (who as Node).find_children("*", "VisualInstance3D", true, false):
						(vi as VisualInstance3D).layers |= FIGURE_LAYER
	if no_ascii_override_uniform("use_albedo"):
		ascii_material.set_shader_parameter("use_albedo", 0.0 if _no_material_pass() else 1.0)
	ascii_material.set_shader_parameter("scene_tint", mood_ambient if mood_energy >= 0.0 else Color(1, 1, 1))


func no_ascii_override_uniform(key: String) -> bool:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--ascii-set=") and arg.contains(key + "="):
			return false
	return true

## Screen-space UV box around a standing figure (feet to head), or -1 when off screen.
func _screen_rect(node: Node3D, height: float, half_width: float) -> Vector4:
	if not is_instance_valid(node) or not is_instance_valid(camera):
		return Vector4(-1, -1, -1, -1)
	var base: Vector3 = node.global_position - Vector3.UP * (KAEL_HALF if node == player else ENEMY_HALF)
	var top := base + Vector3.UP * height
	if camera.is_position_behind(base) or camera.is_position_behind(top):
		return Vector4(-1, -1, -1, -1)
	var size := Vector2(render_viewport.size)
	var right := camera.global_transform.basis.x * half_width
	var pts := [camera.unproject_position(base - right), camera.unproject_position(base + right), camera.unproject_position(top - right), camera.unproject_position(top + right)]
	var mn := Vector2(INF, INF)
	var mx := Vector2(-INF, -INF)
	for q in pts:
		mn = mn.min(q)
		mx = mx.max(q)
	return Vector4(mn.x / size.x, mn.y / size.y, mx.x / size.x, mx.y / size.y)

## Tuning aid: --ascii-set=key=value;key=value overrides uniforms from the command line.
func _apply_ascii_overrides() -> void:
	for arg in OS.get_cmdline_user_args():
		if not arg.begins_with("--ascii-set="):
			continue
		for pair in arg.trim_prefix("--ascii-set=").split(";", false):
			var kv := pair.split("=")
			if kv.size() != 2:
				continue
			if kv[0] == "rows":
				ascii_rows = int(kv[1])
			else:
				ascii_material.set_shader_parameter(kv[0], float(kv[1]))

func _ready() -> void:
	super._ready()
	_build_region_ui()
	_define_encounters()
	Quests.reward_xp.connect(func(amount, source): grant_xp(amount, source))
	Quests.quest_started.connect(func(qid): _quest_toast(qid, "NEW QUEST"))
	Quests.quest_advanced.connect(func(qid, _i): _quest_toast(qid, "QUEST UPDATED"))
	Quests.quest_completed.connect(func(qid): _quest_toast(qid, "QUEST COMPLETE"))
	GameState.inventory_changed.connect(_on_inventory_changed)
	var loaded := false
	if GameState.continue_requested:
		GameState.continue_requested = false
		loaded = _apply_loaded_state()
	if not loaded:
		var start := kit.seat(START_POS, 1.2)
		_place_player(start, START_YAW)
		if GameState.checkpoint.is_empty():
			GameState.checkpoint = {"pos": [start.x, start.y, start.z], "yaw": START_YAW, "label": "The Broken Approach"}
		_sync_stats_from_state()
	Quests.evaluate()
	_show_message("WASD MOVE | SPACE JUMP | C SHADOW STEP | F INTERACT | J JOURNAL | H DRAUGHT | LMB SLASH | RMB ARCANE | E STORM | Q BOOMERANG | R WAVE | X GRAVITY | Z VOID | F5 SAVE")
	show_title_card("THE BROKEN APPROACH" if not loaded else String(GameState.checkpoint.get("label", "THE LAST SANCTUARY")).to_upper())

## Cold dawn rim (art bible): the moon stays the cold key; a low warm light from the east rakes
## the ruins so faces separate by hue, and a dark teal-to-rose horizon backs the skyline.
## Debug: what the camera probe starts inside of, and what its sweep hits first.
func debug_camera_probe() -> String:
	var space := _get_direct_space_state()
	if space == null:
		return "no-space"
	var focus := player.global_position + Vector3.UP * CAMERA_PIVOT_HEIGHT
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = _cam_probe
	params.transform = Transform3D(Basis.IDENTITY, focus)
	params.collision_mask = 1 | 2
	params.exclude = [player.get_rid()]
	var inside := []
	for h in space.intersect_shape(params, 8):
		inside.append(String(h["collider"].get_path()).get_slice("/", -1) + "<" + String(h["collider"].get_parent().name) + ">")
	var cb := Basis.from_euler(Vector3(-camera_pitch, camera_yaw, 0.0))
	var q := PhysicsRayQueryParameters3D.create(focus, focus + cb * Vector3(CAMERA_SHOULDER, CAMERA_LIFT, camera_distance), 1 | 2, [player.get_rid()])
	var hit := space.intersect_ray(q)
	var hs := "none" if hit.is_empty() else String(hit["collider"].name) + "<" + String(hit["collider"].get_parent().name) + "> at " + str(hit["position"])
	return "inside=" + str(inside) + " ray=" + hs

## Camera target for a pivot and view angles, terrain-clamped BEFORE the sweep so the clamp can
## never lift the camera into an overhang or a ceiling after collision was checked.
func _cam_target(pivot: Vector3, pitch: float, yaw: float) -> Vector3:
	var b := Basis.from_euler(Vector3(-pitch, yaw, 0.0))
	var d := pivot + b * Vector3(cam_shoulder, CAMERA_LIFT, camera_distance)
	if hf != null and player.global_position.y > hf.height_at(player.global_position.x, player.global_position.z) - 3.0:
		# Only a small lift over a slope: a big one means a cliff (a gorge wall) is behind, and the
		# sweep against the terrain collider handles that; lifting would put the camera on the cliff top.
		var lift := hf.height_at(d.x, d.z) + 0.45 - d.y
		if lift > 0.0 and lift < 1.6:
			d.y += lift
	return d

## How far the camera sphere can travel from `pivot` toward `target` (metres), with a margin.
## Never returns more than the free distance: the old 0.5 m floor pushed the camera through walls
## that were closer than that.
func _cam_sweep(space: PhysicsDirectSpaceState3D, pivot: Vector3, target: Vector3, exclude: Array[RID]) -> float:
	var full := (target - pivot).length()
	if space == null or full < 0.001:
		return full
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = _cam_probe
	params.transform = Transform3D(Basis.IDENTITY, pivot)
	params.motion = target - pivot
	params.collision_mask = 1 | 2
	params.exclude = exclude
	var frac := space.cast_motion(params)
	if frac.size() < 2 or frac[0] >= 1.0:
		return full
	return maxf(0.0, full * float(frac[0]) - 0.08)

func _cam_overlaps(space: PhysicsDirectSpaceState3D, p: Vector3, exclude: Array[RID]) -> bool:
	var params := PhysicsShapeQueryParameters3D.new()
	params.shape = _cam_probe
	params.transform = Transform3D(Basis.IDENTITY, p)
	params.collision_mask = 1 | 2
	params.exclude = exclude
	return not space.intersect_shape(params, 1).is_empty()

static func _make_cam_probe() -> SphereShape3D:
	var sp := SphereShape3D.new()
	sp.radius = 0.3
	return sp

var snowfall: CPUParticles3D

## Wind-driven snow around the camera, outdoors only. Flakes are sized to cover about a glyph
## cell at mid distance so they read as drifting points, and few enough not to fizz the grid.
func _build_snowfall() -> void:
	snowfall = CPUParticles3D.new()
	snowfall.name = "Snowfall"
	snowfall.amount = 220
	snowfall.lifetime = 5.0
	snowfall.preprocess = 5.0
	snowfall.local_coords = false
	snowfall.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	snowfall.emission_box_extents = Vector3(18.0, 1.0, 18.0)
	snowfall.direction = Vector3(0.45, -1.0, 0.15)
	snowfall.spread = 12.0
	snowfall.gravity = Vector3(0.6, -0.4, 0.2)
	snowfall.initial_velocity_min = 1.6
	snowfall.initial_velocity_max = 2.6
	snowfall.scale_amount_min = 0.7
	snowfall.scale_amount_max = 1.3
	var qm := QuadMesh.new()
	qm.size = Vector2(0.13, 0.13)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = Color("#e6eef8")
	qm.material = mat
	snowfall.mesh = qm
	world_root.add_child(snowfall)

func _update_snowfall() -> void:
	if snowfall == null or not is_instance_valid(camera):
		return
	snowfall.global_position = camera.global_position + Vector3(0.0, 9.0, 0.0) - camera.global_transform.basis.z * 6.0
	snowfall.emitting = underground_mix < 0.5

const SKY_FILL_ENERGY := 0.6
var sky_fill: DirectionalLight3D

func _build_sanctuary_sky_and_rim() -> void:
	# Cold sky fill from opposite the moon: faces turned away keep a readable value instead of
	# falling to void. No shadows; it only lifts the dark side.
	sky_fill = DirectionalLight3D.new()
	sky_fill.name = "SkyFill"
	sky_fill.light_color = Color("#8aa0c0")
	sky_fill.light_energy = SKY_FILL_ENERGY
	sky_fill.shadow_enabled = false
	sky_fill.rotation = Vector3(-0.55, (moonlight.rotation.y if moonlight != null else 0.0) + PI, 0.0)
	world_root.add_child(sky_fill)
	if moonlight != null:
		moonlight.light_color = Color("#b8cbe8")
	var rim := DirectionalLight3D.new()
	rim.name = "DawnRim"
	rim.rotation_degrees = Vector3(-12.0, 105.0, 0.0)   # from the east, low
	rim.light_color = Color("#ffd2b0")
	rim.light_energy = 0.4
	rim.shadow_enabled = false
	world_root.add_child(rim)
	dawn_rim = rim
	if world_env != null:
		var sky := Sky.new()
		var sm := ProceduralSkyMaterial.new()
		sm.sky_top_color = Color("#04060b")
		sm.sky_horizon_color = Color("#2a3a48")
		sm.sky_curve = 0.18
		sm.ground_horizon_color = Color("#241c22")
		sm.ground_bottom_color = Color("#030305")
		sm.sun_angle_max = 0.0
		sky.sky_material = sm
		world_env.sky = sky
		world_env.background_mode = Environment.BG_SKY
		world_env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		world_env.ambient_light_color = Color("#2e3648")
		world_env.fog_light_color = Color("#2a3240")
		# Shadowed faces outdoors kept collapsing to blank cells; a higher cold floor keeps form.
		base_ambient = maxf(base_ambient, 0.42)
		world_env.ambient_light_energy = base_ambient

func _build_world() -> void:
	super._build_world()
	for child in world_root.get_children():
		if child is DirectionalLight3D:
			moonlight = child
		elif child is WorldEnvironment:
			world_env = (child as WorldEnvironment).environment
	if moonlight != null:
		base_moon = moonlight.light_energy
	if world_env != null:
		base_ambient = world_env.ambient_light_energy
		world_env.fog_density = 0.006
	_build_sanctuary_sky_and_rim()
	_build_snowfall()
	region = Region.new()
	region.name = "LastSanctuaryRegion"
	region.game = self
	region.kit = kit
	world_root.add_child(region)
	sfx_player = AudioStreamPlayer.new()
	sfx_player.volume_db = -6.0
	add_child(sfx_player)

func _build_sanctuary_environment() -> void:
	var sanctuary := SANCTUARY_ENVIRONMENT_SCRIPT.new() as Node3D
	sanctuary.name = "LastSanctuaryEnvironment"
	sanctuary.set("clear_zones", Region.CLEAR_ZONES)
	sanctuary.set("material_tints", {
		"MAT_Env_Vegetation": {"albedo": Color("#7fa06a")},    # muted pine
		"MAT_Env_Grass": {"albedo": Color("#9aa86a")},
		"MAT_Env_Stone": {"albedo": Color("#c4b8a2")},         # bone granite
		"MAT_Cliff_Rock": {"albedo": Color("#6e7684"), "vertex_lift": true},   # slate (baked colours were near-black on steep faces)
		"MAT_Terrain_Ground": {"albedo": Color("#8a909c"), "rock_floor": Color("#7c8494")},    # sleet-grey ground: never the brightest thing in frame
		"MAT_Ice_Frozen": {"albedo": Color("#8fd0e0")},
	})
	world_root.add_child(sanctuary)
	hf = HeightField.new()
	var terrain_root: Node = sanctuary.get("terrain_root")
	if terrain_root != null:
		hf.build_from_scene(terrain_root)
	kit = Kit.new(hf)

## The base courtyard hall, lanterns and graves, without the old 50 m boundary wall: the courtyard
## now opens onto the whole valley, so the region's own walls and terrain define the edges.
func _build_architecture() -> void:
	var wall := _stone(Color("#3a4250"), 0.42, 0.62, 1.2)
	var wood := _mat(Color("#333138"), 0.9)
	var slate := _roof_material(Color("#2a313a"), Color("#4a5562"))
	var ridge := _mat(Color("#414a56"), 0.72)
	var window_glow := _mat(Color("#ffb060"), 0.5, 0.0, Color("#ff9a4a"), 0.8)
	var hall_z := -18.0
	_add_box(world_root, Vector3(18.0, 0.5, 10.0), Vector3(0.0, 0.25, hall_z), _stone(Color("#444d60"), 0.35, 0.25))
	_add_box(world_root, Vector3(5.5, 0.22, 1.4), Vector3(0.0, 0.11, -12.4), _stone(Color("#566078"), 0.25))
	_add_box(world_root, Vector3(5.0, 0.42, 1.0), Vector3(0.0, 0.21, -13.1), _stone(Color("#566078"), 0.25))
	# The old roofed hall blocked the whole courtyard with a black roof. In its place: the roofless
	# Hall of Arrival, a ruined colonnade of Order columns under a standing pointed arch, so the
	# player's first view south runs through it to the monument and the Sentinel's ring.
	var M := preload("res://scripts/world/sanctuary/monuments.gd")
	if M.available("column"):
		for side in [-1.0, 1.0]:
			for k_i in range(4):
				var cz := hall_z - 3.6 + k_i * 2.4
				var broken: bool = (side < 0.0 and k_i == 2) or (side > 0.0 and k_i == 0)
				var col: Node3D = M.place(world_root, "column", Vector3(side * 7.0, 0.5, cz), 0.0, 0.62 if not broken else 0.62)
				if broken and col != null:
					col.scale = Vector3(0.62, 0.32, 0.62)   # a snapped drum, top lost
			# Architrave fragments still bridging some pairs.
			_add_box(world_root, Vector3(0.9, 0.7, 5.6), Vector3(side * 7.0, 8.2, hall_z + 2.4), _stone(Color("#8a8478"), 0.3, 0.4))
		var gate: Node3D = M.place(world_root, "arch", Vector3(0.0, 0.5, hall_z - 4.6), 0.0, 1.05)
		if gate == null:
			_add_box(world_root, Vector3(16.0, 3.6, 0.6), Vector3(0.0, 2.3, hall_z - 4.4), wall)
		# A fallen column across the floor and scattered drums.
		_add_cylinder(world_root, 0.42, 6.5, Vector3(-3.6, 0.9, hall_z + 1.2), _stone(Color("#8a8478"), 0.3, 0.4))
		var fallen: Node3D = world_root.get_child(world_root.get_child_count() - 1)
		fallen.rotation_degrees = Vector3(0.0, 35.0, 90.0)
	else:
		_add_box(world_root, Vector3(16.0, 3.6, 0.6), Vector3(0.0, 2.3, hall_z - 4.4), wall)
	var hall_light := OmniLight3D.new()
	hall_light.light_color = Color("#ffb070")
	hall_light.light_energy = 0.6
	hall_light.omni_range = 9.0
	hall_light.position = Vector3(0.0, 3.0, hall_z + 1.0)
	world_root.add_child(hall_light)
	for lantern in [Vector3(-2.6, 0.0, 4.0), Vector3(2.8, 0.0, 1.0), Vector3(-3.0, 0.0, -6.0), Vector3(7.4, 0.0, -5.8), Vector3(-3.4, 0.0, -11.0), Vector3(4.0, 0.0, -11.5)]:
		_build_lantern(lantern)
	var graves: Array[Vector4] = [
		Vector4(-6.0, 4.0, 0.3, 1.0), Vector4(-7.6, 2.6, -0.2, 0.8), Vector4(-5.3, 1.4, 0.15, 1.15),
		Vector4(-8.4, 5.4, 0.4, 0.7), Vector4(8.0, 6.0, -0.3, 0.95), Vector4(9.4, 4.4, 0.2, 0.75),
		Vector4(-9.5, -9.5, 0.1, 1.0), Vector4(-7.2, -10.4, -0.25, 0.85),
	]
	for g in graves:
		_build_gravestone(Vector3(g.x, 0.0, g.y), g.z, g.w)

## The enemy slot is filled by the encounter director, not at world build.
func _build_enemy() -> void:
	if current_encounter.is_empty():
		enemy = null
		enemy_dead = true
		enemy_respawn_timer = 1.0e9
		return
	var def: Dictionary = encounters[current_encounter]
	match String(def["kind"]):
		"sentinel":
			super._build_enemy()
		_:
			_build_variant_enemy(def)

func _build_variant_enemy(def: Dictionary) -> void:
	enemy = CharacterBody3D.new()
	enemy.name = String(def["name"]).capitalize()
	var collision := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.5
	capsule.height = 2.3
	collision.shape = capsule
	enemy.add_child(collision)
	enemy_visual = Node3D.new()
	enemy.add_child(enemy_visual)
	var kind := String(def["kind"])
	enemy_model = null
	enemy_model_state = -1
	# Blender-built rigged models (tools/blender); the primitive figures below are the fallback.
	if kind in ["ilyra", "oathbroken"]:
		enemy_stone_mat = _mat(Color("#8a7a5a"), 0.5, 0.6, Color("#c9a24f"), 0.3) if kind == "ilyra" else _mat(Color("#20182c"), 0.7, 0.1, Color("#6a2cb0"), 0.35)
		enemy_model = CharacterModel.spawn(enemy_visual, kind, Vector3(0.0, -1.15, 0.0), 1.0)
	if enemy_model != null:
		pass
	elif kind == "ilyra":
		enemy_stone_mat = _mat(Color("#8a7a5a"), 0.5, 0.6, Color("#c9a24f"), 0.3)
		var bronze := _mat(Color("#b08a48"), 0.4, 0.8)
		var torso := _part(enemy_visual, CylinderMesh.new(), enemy_stone_mat, Vector3(0.0, 0.1, 0.0))
		(torso.mesh as CylinderMesh).top_radius = 0.42
		(torso.mesh as CylinderMesh).bottom_radius = 0.7
		(torso.mesh as CylinderMesh).height = 2.0
		var head := _part(enemy_visual, SphereMesh.new(), bronze, Vector3(0.0, 1.35, 0.0))
		(head.mesh as SphereMesh).radius = 0.26
		(head.mesh as SphereMesh).height = 0.6
		var halo := _part(enemy_visual, TorusMesh.new(), _mat(Color("#ffd27a"), 0.3, 0.0, Color("#ffc65a"), 1.8), Vector3(0.0, 1.4, 0.35))
		(halo.mesh as TorusMesh).inner_radius = 0.55
		(halo.mesh as TorusMesh).outer_radius = 0.68
		halo.rotation_degrees.x = 90.0
		for side in [-1.0, 1.0]:
			var arm := _part(enemy_visual, CylinderMesh.new(), bronze, Vector3(side * 0.62, 0.35, -0.15))
			(arm.mesh as CylinderMesh).top_radius = 0.13
			(arm.mesh as CylinderMesh).bottom_radius = 0.16
			(arm.mesh as CylinderMesh).height = 1.2
		var staff := _part(enemy_visual, BoxMesh.new(), bronze, Vector3(0.62, 0.3, -0.55))
		(staff.mesh as BoxMesh).size = Vector3(0.12, 2.6, 0.12)
	else:
		# Scavenger shade / Oath-Broken: a hooded, hunched spectre with a visible blade arm.
		var big := kind == "oathbroken"
		enemy_stone_mat = _mat(Color("#20182c"), 0.7, 0.1, Color("#6a2cb0"), 0.35)
		var cloth := _mat(Color("#141019"), 0.95)
		var eye := _mat(Color("#d070ff"), 0.2, 0.0, Color("#d070ff"), 3.0)
		var blade := _mat(Color("#b8c0d0"), 0.3, 0.8, Color("#8a60c0"), 0.4)
		var s := 1.25 if big else 1.0
		var robe := _part(enemy_visual, CylinderMesh.new(), cloth, Vector3(0.0, -0.1 * s, 0.0))
		(robe.mesh as CylinderMesh).top_radius = 0.28 * s
		(robe.mesh as CylinderMesh).bottom_radius = 0.75 * s
		(robe.mesh as CylinderMesh).height = 1.7 * s
		var chest := _part(enemy_visual, SphereMesh.new(), enemy_stone_mat, Vector3(0.0, 0.7 * s, -0.05))
		(chest.mesh as SphereMesh).radius = 0.42 * s
		(chest.mesh as SphereMesh).height = 0.7 * s
		var hood := _part(enemy_visual, PrismMesh.new(), cloth, Vector3(0.0, 1.2 * s, -0.12))
		(hood.mesh as PrismMesh).size = Vector3(0.62 * s, 0.75 * s, 0.6 * s)
		for side in [-1.0, 1.0]:
			var e := _part(enemy_visual, SphereMesh.new(), eye, Vector3(side * 0.1 * s, 1.08 * s, -0.38 * s))
			(e.mesh as SphereMesh).radius = 0.05 * s
			(e.mesh as SphereMesh).height = 0.1 * s
		var arm_blade := _part(enemy_visual, BoxMesh.new(), blade, Vector3(0.55 * s, 0.35 * s, -0.45 * s))
		(arm_blade.mesh as BoxMesh).size = Vector3(0.1, 0.12, 1.5 * s)
		arm_blade.rotation_degrees.x = -25.0
		if big:
			for side in [-1.0, 1.0]:
				var horn := _part(enemy_visual, PrismMesh.new(), _mat(Color("#8f8aa0"), 0.7), Vector3(side * 0.3, 1.75, -0.1))
				(horn.mesh as PrismMesh).size = Vector3(0.14, 0.6, 0.14)
				horn.rotation_degrees.z = -side * 28.0
	var glow := OmniLight3D.new()
	glow.light_color = Color("#ffcf7a") if kind == "ilyra" else Color("#8a5cc0")
	glow.light_energy = 0.5
	glow.omni_range = 3.5
	glow.position = Vector3(0.0, 1.0, -0.4)
	enemy.add_child(glow)
	world_root.add_child(enemy)

# ------------------------------------------------------------------------------------------------
# UI
# ------------------------------------------------------------------------------------------------
func _build_region_ui() -> void:
	corruption_bar = _make_hud_bar(Vector2(22.0, 118.0), Vector2(276.0, 4.0), Color("#9a4ad8"))
	corruption_bar.max_value = 100.0
	add_child(corruption_bar)
	prompt_label = Label.new()
	prompt_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	prompt_label.offset_left = -300.0
	prompt_label.offset_right = 300.0
	prompt_label.offset_top = -104.0
	prompt_label.offset_bottom = -78.0
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	prompt_label.add_theme_font_size_override("font_size", 15)
	prompt_label.add_theme_color_override("font_color", Color("#ffe2a8"))
	prompt_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	prompt_label.add_theme_constant_override("outline_size", 6)
	prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(prompt_label)
	quest_label = RichTextLabel.new()
	quest_label.bbcode_enabled = true
	quest_label.fit_content = true
	quest_label.scroll_active = false
	quest_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	quest_label.offset_left = -390.0
	quest_label.offset_right = -18.0
	quest_label.offset_top = 16.0
	quest_label.offset_bottom = 140.0
	quest_label.add_theme_font_size_override("normal_font_size", 12)
	quest_label.add_theme_color_override("default_color", Color("#d9d0e2"))
	quest_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	quest_label.add_theme_constant_override("outline_size", 5)
	quest_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(quest_label)
	toast_box = VBoxContainer.new()
	# Notifications live in the bottom-right corner (they used to sit across the middle of the frame).
	toast_box.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	toast_box.offset_left = -400.0
	toast_box.offset_right = -18.0
	toast_box.offset_top = -250.0
	toast_box.offset_bottom = -64.0
	toast_box.alignment = BoxContainer.ALIGNMENT_END
	toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast_box)
	title_card = Label.new()
	title_card.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	title_card.offset_left = -400.0
	title_card.offset_right = 400.0
	title_card.offset_top = 58.0
	title_card.offset_bottom = 96.0
	title_card.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_card.add_theme_font_size_override("font_size", 24)
	title_card.add_theme_color_override("font_color", Color("#e8dcc8"))
	title_card.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	title_card.add_theme_constant_override("outline_size", 8)
	title_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_card.modulate.a = 0.0
	add_child(title_card)
	fade_rect = ColorRect.new()
	fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade_rect.color = Color(0.0, 0.0, 0.02, 0.0)
	fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade_rect)
	dialogue_ui = DialogueUI.new()
	dialogue_ui.game = self
	add_child(dialogue_ui)
	dialogue_ui.finished.connect(_on_dialogue_finished)
	journal_ui = JournalUI.new()
	add_child(journal_ui)
	journal_ui.closed.connect(_on_ui_closed)
	# Keep the pause menu on top of the new UI.
	move_child(pause_layer, get_child_count() - 1)

func ui_open() -> bool:
	return (dialogue_ui != null and dialogue_ui.active) or (journal_ui != null and journal_ui.active)

func show_toast(text: String, color: Color = Color("#e8dcc8"), seconds: float = 4.0) -> void:
	if toast_box == null:
		return
	var l := Label.new()
	l.text = text
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(380.0, 0.0)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.add_theme_font_size_override("font_size", 13)
	l.modulate.a = 0.92
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	l.add_theme_constant_override("outline_size", 6)
	toast_box.add_child(l)
	while toast_box.get_child_count() > 3:
		toast_box.get_child(0).queue_free()
		toast_box.remove_child(toast_box.get_child(0))
	var tw := create_tween()
	tw.tween_interval(seconds)
	tw.tween_property(l, "modulate:a", 0.0, 0.8)
	tw.tween_callback(l.queue_free)

func show_title_card(text: String) -> void:
	if title_card == null:
		return
	title_card.text = text
	title_card_t = 3.2

func _quest_toast(qid: String, prefix: String) -> void:
	var def: Dictionary = ContentDB.quests.get(qid, {})
	var col := Color("#ffd27a") if String(def.get("type", "")) == "main" else Color("#b8d8ff")
	var t := prefix + ": " + String(def.get("title", qid))
	show_toast(t, col, 4.0)
	play_chime(0.55 if prefix == "QUEST COMPLETE" else 0.35)

func announce_item(item_id: String, count: int = 1) -> void:
	show_toast("ACQUIRED: " + ContentDB.item_name(item_id) + ("  x" + str(count) if count > 1 else ""), Color("#ffe9a8"))

func _on_inventory_changed(item_id: String, count: int) -> void:
	# Permanent effects apply once, when the item first arrives.
	var def := ContentDB.item(item_id)
	if count <= 0 or not def.has("effect"):
		return
	var applied_flag := "effect.applied." + item_id
	if GameState.has_flag(applied_flag):
		return
	GameState.set_flag(applied_flag)
	var effect: Dictionary = def["effect"]
	if effect.has("damage_mult"):
		damage_mult += float(effect["damage_mult"])
	if effect.has("cooldown_mult"):
		cooldown_mult = maxf(0.5, cooldown_mult * float(effect["cooldown_mult"]))
	if effect.has("max_health"):
		player_max_health += float(effect["max_health"])
		player_health = minf(player_max_health, player_health + float(effect["max_health"]))
	show_toast(String(def.get("name", item_id)) + " takes hold.", Color("#d0b0ff"))
	_sync_stats_to_state()

func _update_hud() -> void:
	super._update_hud()
	if not is_instance_valid(hud_label):
		return
	var t := "KAEL  LV " + str(level) + "   " + str(roundi(player_health)) + " / " + str(roundi(player_max_health)) + " HP"
	t += "   DRAUGHTS " + str(GameState.item_count("consumable.ember_draught"))
	if not current_encounter.is_empty() and not enemy_dead:
		t += "\n" + String(encounters[current_encounter]["name"]) + "  " + str(roundi(enemy_health)) + " / " + str(roundi(enemy_max_health))
	else:
		t += "\nFRAGMENT  " + str(roundi(GameState.corruption)) + "%"
	hud_label.text = t
	if is_instance_valid(enemy_health_bar):
		enemy_health_bar.visible = not current_encounter.is_empty() and not enemy_dead
	if is_instance_valid(corruption_bar):
		corruption_bar.value = GameState.corruption
	if quest_label != null:
		var q := ""
		for qid in Quests.active_quests():
			var def: Dictionary = ContentDB.quests[qid]
			var main := String(def.get("type", "")) == "main"
			if main:
				q = "[color=#ffd27a]◆ " + String(def.get("title", "")) + "[/color]\n" + Quests.current_stage_text(qid) + "\n" + q
			else:
				q += "[color=#b8d8ff]◇ " + String(def.get("title", "")) + "[/color]\n[color=#a8b0c0]" + Quests.current_stage_text(qid) + "[/color]\n"
		quest_label.text = q

# ------------------------------------------------------------------------------------------------
# Input
# ------------------------------------------------------------------------------------------------
func _input(event: InputEvent) -> void:
	if dialogue_ui != null and dialogue_ui.active:
		dialogue_ui.handle_input(event)
		get_viewport().set_input_as_handled()
		return
	if journal_ui != null and journal_ui.active:
		journal_ui.handle_input(event)
		get_viewport().set_input_as_handled()
		return
	if is_paused:
		super._input(event)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_SPACE:
				jump_buffer_t = JUMP_BUFFER
				return
			KEY_C:
				if not motion_lock:
					_dodge()
				return
			KEY_F:
				try_interact()
				return
			KEY_J:
				_open_journal()
				return
			KEY_H:
				drink_draught()
				return
			KEY_F5:
				save_now("Saved.")
				return
			KEY_F9:
				_quickload()
				return
			KEY_Q, KEY_E, KEY_R, KEY_X, KEY_Z:
				if combat_locked or motion_lock:
					show_toast("Varynth is sheathed." if combat_locked else "Not now.")
					return
	if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
		if combat_locked:
			show_toast("Varynth is sheathed. The Guardian is watching.")
			return
		if motion_lock:
			return
	super._input(event)

func _open_journal() -> void:
	journal_ui.open_journal()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true

func show_record(lore_id: String) -> void:
	if GameState.add_journal("lore:" + lore_id):
		show_toast("RECORD ADDED: " + String(ContentDB.lore_entry(lore_id).get("title", lore_id)), Color("#d8c8a8"))
	GameState.set_flag("lore." + lore_id)
	journal_ui.show_record(lore_id)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true

func _on_ui_closed() -> void:
	get_tree().paused = false
	if not is_paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func start_dialogue(npc_id: String) -> void:
	if dialogue_ui.start(npc_id):
		talking_npc = npc_id
		region.set_npc_talking(npc_id, true)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		player.velocity = Vector3.ZERO
		lmb_down = false

func _on_dialogue_finished(_npc_id: String) -> void:
	if not talking_npc.is_empty():
		region.set_npc_talking(talking_npc, false)
		talking_npc = ""
	if not is_paused:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	Quests.evaluate()

func try_interact() -> void:
	if player_dead or motion_lock:
		return
	if focused_interactable != null and is_instance_valid(focused_interactable):
		focused_interactable.use(self)

func _update_interaction() -> void:
	var best: Interactable = null
	var best_score := INF
	var p := player.global_position
	var fwd := -player.global_transform.basis.z
	fwd.y = 0.0
	for node in get_tree().get_nodes_in_group("interactables"):
		var it := node as Interactable
		if it == null or not it.is_usable():
			continue
		var to := it.global_position - p
		var vertical := absf(to.y + 0.4)
		to.y = 0.0
		var d := to.length()
		if d > it.radius or vertical > 2.6:
			it.set_proximity(d if vertical < 4.0 else INF, false)
			continue
		var facing := fwd.dot(to.normalized()) if d > 0.3 else 1.0
		var score := d - facing * 0.8
		if score < best_score:
			best_score = score
			best = it
		it.set_proximity(d, false)
	if best != null:
		best.set_proximity(0.0, true)
	focused_interactable = best
	if prompt_label != null:
		prompt_label.text = ("[F]  " + best.prompt_text()) if best != null and not ui_open() and not motion_lock else ""

# ------------------------------------------------------------------------------------------------
# Movement: gravity, jump, safe ground and scripted traversal (ladders, lifts, mantles)
# ------------------------------------------------------------------------------------------------
func _move_player(delta: float) -> void:
	if player_dead:
		player.velocity = Vector3.ZERO
		return
	if motion_lock or ui_open():
		player.velocity = Vector3.ZERO
		_animate_kael(delta, 0.0)
		return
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
	var accel := 25.0 if player.is_on_floor() else 9.0
	player.velocity.x = move_toward(player.velocity.x, move_direction.x * speed, accel * delta)
	player.velocity.z = move_toward(player.velocity.z, move_direction.z * speed, accel * delta)

	# Vertical: grounded stick, coyote time and buffered jump.
	jump_buffer_t = maxf(0.0, jump_buffer_t - delta)
	if player.is_on_floor():
		coyote_t = COYOTE_TIME
		if airborne_t > 0.35:
			landing_squash = clampf(airborne_t * 0.6, 0.15, 0.45)
			if airborne_t > 0.7:
				_fx_spawn("hitflash", _feet(player), _feet(player), {"size": 0.55})
		airborne_t = 0.0
		vertical_velocity = -1.5
	else:
		coyote_t = maxf(0.0, coyote_t - delta)
		airborne_t += delta
		vertical_velocity = maxf(-MAX_FALL, vertical_velocity - GRAVITY * delta)
	if jump_buffer_t > 0.0 and coyote_t > 0.0 and not combat_locked_jump():
		vertical_velocity = JUMP_VELOCITY
		jump_buffer_t = 0.0
		coyote_t = 0.0
		airborne_t = 0.01
		_trigger_kael_action("dodge", 0.22)
	player.floor_snap_length = 0.0 if vertical_velocity > 0.0 else 0.45
	player.velocity.y = vertical_velocity
	var walk_velocity := player.velocity
	player.velocity += push_vel
	player.move_and_slide()
	if player.is_on_ceiling() and vertical_velocity > 0.0:
		vertical_velocity = 0.0
	player.velocity = walk_velocity
	push_vel = push_vel.move_toward(Vector3.ZERO, 32.0 * delta)
	var aiming := attack_cooldown > 0.0 or magic_cooldown > 0.55 or lmb_down
	if aiming or move_direction.length_squared() <= 0.01:
		_face_direction(_aim_direction(), delta)
	else:
		_face_direction(move_direction, delta)
	_animate_kael(delta, Vector2(walk_velocity.x, walk_velocity.z).length() / PLAYER_SPEED)
	# Airborne tuck and landing squash on the visual only (collision is untouched).
	if is_instance_valid(kael_visual):
		landing_squash = maxf(0.0, landing_squash - delta * 2.4)
		var air := clampf(airborne_t * 4.0, 0.0, 1.0) if not player.is_on_floor() else 0.0
		kael_visual.scale = Vector3(1.0 + landing_squash * 0.25, 1.0 - landing_squash * 0.3 + air * 0.04, 1.0 + landing_squash * 0.25)
	if player.is_on_floor() and player.global_position.y > -60.0:
		last_safe_pos = player.global_position
	# Safety: out of bounds or stuck under the terrain returns Kael to the last safe ground.
	if player.global_position.y < -70.0:
		_place_player(last_safe_pos + Vector3.UP * 0.5, player.rotation.y)
		show_toast("The fall would have ended you. You find your footing again.")

# Dialogue "call" actions land here and are forwarded to the Sanctum.
func begin_trial() -> void:
	_sanctum_call("begin_trial")

func start_ilyra_duel() -> void:
	_sanctum_call("start_duel")

func complete_trial() -> void:
	_sanctum_call("complete_trial")

func _sanctum_call(method: String) -> void:
	var s: Node = region.location("Sanctum") if region != null else null
	if s != null and s.has_method(method):
		s.call(method)

func combat_locked_jump() -> bool:
	return false

func _place_player(pos: Vector3, yaw: float) -> void:
	player.global_position = pos
	player.velocity = Vector3.ZERO
	vertical_velocity = 0.0
	player.rotation.y = yaw
	camera_yaw = yaw
	camera_pitch = CAMERA_PITCH + 0.08
	last_safe_pos = pos
	_update_camera(1.0)

## Moves Kael through a list of points over `duration` seconds with input locked (ladders, lifts,
## mantles). `carry` nodes move by the same offset (lift platforms).
func play_motion(points: Array, duration: float, done: Callable = Callable(), carry: Array = [], face: Vector3 = Vector3.ZERO) -> void:
	if points.is_empty():
		return
	motion_lock = true
	player.velocity = Vector3.ZERO
	vertical_velocity = 0.0
	if face != Vector3.ZERO:
		_face_direction(face, 0.0, true)
	var tw := create_tween()
	var per := duration / float(points.size())
	var start := player.global_position
	var carry_start: Array = []
	for c in carry:
		carry_start.append((c as Node3D).global_position)
	var prev := start
	for p in points:
		var target: Vector3 = p
		var from := prev
		tw.tween_method(func(t: float):
			var pos := from.lerp(target, t)
			player.global_position = pos
			for i in range(carry.size()):
				(carry[i] as Node3D).global_position = carry_start[i] + (pos - start)
			_animate_kael(get_physics_process_delta_time(), 0.55), 0.0, 1.0, per)
		prev = target
	tw.tween_callback(func():
		motion_lock = false
		last_safe_pos = player.global_position
		if done.is_valid():
			done.call())

func fade_transition(callback: Callable, hold: float = 0.25) -> void:
	var tw := create_tween()
	tw.tween_property(fade_rect, "color:a", 1.0, 0.35)
	tw.tween_callback(callback)
	tw.tween_interval(hold)
	tw.tween_property(fade_rect, "color:a", 0.0, 0.5)

# ------------------------------------------------------------------------------------------------
# Height-aware combat helpers (the base assumed a flat floor at y = 0)
# ------------------------------------------------------------------------------------------------
func _feet(node: Node3D) -> Vector3:
	var half := KAEL_HALF if node == player else ENEMY_HALF
	return Vector3(node.global_position.x, node.global_position.y - half + 0.05, node.global_position.z)

func _ground_y() -> float:
	return player.global_position.y - KAEL_HALF if is_instance_valid(player) else 0.0

func _mouse_ray_ground() -> Vector3:
	var mouse := _mouse_viewport_position()
	var origin := camera.project_ray_origin(mouse)
	var direction := camera.project_ray_normal(mouse)
	if direction.y > -0.001:
		return Vector3.INF
	var t := (_ground_y() - origin.y) / direction.y
	return origin + direction * t

func _mouse_ground_point() -> Vector3:
	if not is_instance_valid(camera) or not is_instance_valid(player):
		return Vector3.INF
	var gy := _ground_y()
	if _enemy_aim_assisted():
		return Vector3(enemy.global_position.x, gy, enemy.global_position.z)
	var point := _mouse_ray_ground()
	if point == Vector3.INF:
		var forward := -camera.global_transform.basis.z
		forward.y = 0.0
		if forward.length_squared() < 0.0001:
			forward = -player.global_transform.basis.z
			forward.y = 0.0
		var far := player.global_position + forward.normalized() * AIM_MAX_RANGE
		far.y = gy
		return far
	var flat := Vector3(point.x - player.global_position.x, 0.0, point.z - player.global_position.z)
	if flat.length() > AIM_MAX_RANGE:
		point = player.global_position + flat.normalized() * AIM_MAX_RANGE
	point.y = gy
	return point

func _aim_target(min_range: float, max_range: float) -> Vector3:
	var point := super._aim_target(min_range, max_range)
	if point != Vector3.INF:
		point.y = _ground_y() + 0.05
	return point

func _set_telegraph(active: bool, direction: Vector3 = Vector3.FORWARD, ramp: float = 0.0) -> void:
	if not is_instance_valid(telegraph):
		return
	if not active or not is_instance_valid(enemy):
		telegraph.visible = false
		return
	var centre := Vector3(enemy.global_position.x, enemy.global_position.y - ENEMY_HALF + 0.02, enemy.global_position.z) + direction * (ENEMY_STRIKE_START + ENEMY_STRIKE_LENGTH * 0.5)
	telegraph.global_position = centre
	telegraph.rotation = Vector3(0.0, atan2(-direction.x, -direction.z), 0.0)
	fx3d.set_telegraph(telegraph, true, ramp)

## The render SubViewport uses own_world_3d, so `world_3d` is null and the base lookup always
## returned null: camera collision, blink wall-stops and projectile wall hits silently never ran.
## find_world_3d() returns the viewport's own world, which is where every body actually lives.
func _get_direct_space_state() -> PhysicsDirectSpaceState3D:
	if not is_instance_valid(render_viewport):
		return null
	var world: World3D = render_viewport.find_world_3d()
	return world.direct_space_state if world != null else null

func _update_camera(delta: float) -> void:
	if not is_instance_valid(player) or not is_instance_valid(camera):
		return
	view_yaw = camera_yaw
	# Zone moods can hold the camera higher (narrow gorges, tall halls) or closer in.
	if zone_min_pitch > -90.0 and camera_pitch < deg_to_rad(zone_min_pitch):
		camera_pitch = lerpf(camera_pitch, deg_to_rad(zone_min_pitch), 1.0 - exp(-delta * 4.0)) if delta < 0.5 else deg_to_rad(zone_min_pitch)
	if zone_max_pitch < 90.0 and camera_pitch > deg_to_rad(zone_max_pitch):
		camera_pitch = lerpf(camera_pitch, deg_to_rad(zone_max_pitch), 1.0 - exp(-delta * 3.0)) if delta < 0.5 else deg_to_rad(zone_max_pitch)
	view_pitch = camera_pitch
	var focus := player.global_position + Vector3.UP * CAMERA_PIVOT_HEIGHT
	if delta >= 0.5:
		cam_focus = focus
	else:
		cam_focus = cam_focus.lerp(focus, 1.0 - exp(-delta * 30.0))
	cam_shoulder = zone_shoulder if delta >= 0.5 else move_toward(cam_shoulder, zone_shoulder, delta * 1.2)
	var space := _get_direct_space_state()
	var exclude: Array[RID] = [player.get_rid()]
	if is_instance_valid(enemy):
		exclude.append(enemy.get_rid())
	# Pivot: the head, unless the head itself is already touching geometry (Kael pressed against a
	# wall or under a low lintel); then pull the pivot back toward his body until it is clear.
	var pivot := cam_focus
	if space != null and _cam_overlaps(space, pivot, exclude):
		var body := player.global_position + Vector3.UP * 0.6
		for t in [0.66, 0.33, 0.0]:
			var cand := body.lerp(cam_focus, t)
			if not _cam_overlaps(space, cand, exclude):
				pivot = cand
				break
	# Desired camera for the player's chosen view, plus the current avoidance offset (eased).
	var best_extra := Vector2.ZERO
	var free_len := _cam_sweep(space, pivot, _cam_target(pivot, view_pitch, view_yaw), exclude)
	var full := (_cam_target(pivot, view_pitch, view_yaw) - pivot).length()
	# A short straight view is fine (corridors, tunnels); only search when it gets really cramped.
	if space != null and free_len < minf(full * 0.6, 2.2):
		# Boxed in: look for a clearer view, first higher over the obstacle, then swung to the side.
		var best_len := free_len
		for cand in [Vector2(12, 0), Vector2(24, 0), Vector2(36, 0), Vector2(14, 35), Vector2(14, -35), Vector2(20, 70), Vector2(20, -70)]:
			var l := _cam_sweep(space, pivot, _cam_target(pivot, view_pitch + deg_to_rad(cand.x), view_yaw + deg_to_rad(cand.y)), exclude)
			if l > best_len + 0.8:
				best_len = l
				best_extra = cand
			if l >= full * 0.85:
				break
	# Ease the avoidance in quickly and out slowly, so the view never pops.
	if delta >= 0.5:
		cam_avoid = best_extra
	else:
		var rate := 6.0 if best_extra.length() > cam_avoid.length() else 1.6
		cam_avoid = cam_avoid.lerp(best_extra, 1.0 - exp(-delta * rate))
	var pitch_v := view_pitch + deg_to_rad(cam_avoid.x)
	var yaw_v := view_yaw + deg_to_rad(cam_avoid.y)
	var cam_basis := Basis.from_euler(Vector3(-pitch_v, yaw_v, 0.0))
	var desired := _cam_target(pivot, pitch_v, yaw_v)
	full = (desired - pivot).length()
	var allowed := _cam_sweep(space, pivot, desired, exclude)
	# Snap in when blocked; ease back out when the obstruction clears.
	if delta >= 0.5 or allowed < cam_len:
		cam_len = allowed
	else:
		cam_len = move_toward(cam_len, allowed, delta * 3.5)
	if full > 0.001:
		desired = pivot + (desired - pivot) / full * minf(cam_len, allowed)
	var shake_offset := Vector3.ZERO
	if cam_shake > 0.001:
		cam_shake = maxf(0.0, cam_shake - delta * 1.8)
		shake_offset = Vector3(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * cam_shake * 0.35
	camera.global_transform = Transform3D(cam_basis, desired + shake_offset)

func _cast_blink() -> void:
	super._cast_blink()
	# Blink keeps Kael's height; on slopes lift him back onto the ground.
	if hf != null and is_instance_valid(player):
		var g := hf.height_at(player.global_position.x, player.global_position.z)
		if player.global_position.y - KAEL_HALF < g and player.global_position.y > g - 3.0:
			player.global_position.y = g + KAEL_HALF + 0.05

# ------------------------------------------------------------------------------------------------
# Encounters
# ------------------------------------------------------------------------------------------------
func _define_encounters() -> void:
	encounters = {
		"sentinel": {"name": "CORRUPTED SENTINEL", "kind": "sentinel", "spawn": Vector3(3.2, 0.0, -5.0), "center": Vector3(1.0, 0.0, -3.0), "radius": 17.0, "leash": 30.0, "health": 150.0, "flag": "boss.sentinel.defeated"},
		"shade_woods": {"name": "SCAVENGER SHADE", "kind": "shade", "spawn": Vector3(-80.0, 0.0, -16.0), "center": Vector3(-80.0, 0.0, -16.0), "radius": 11.0, "leash": 22.0, "health": 80.0, "flag": "enc.shade_woods.defeated"},
		"shade_bastion": {"name": "SCAVENGER SHADE", "kind": "shade", "spawn": Vector3(-42.0, 0.0, 40.0), "center": Vector3(-42.5, 0.0, 30.0), "radius": 5.5, "leash": 20.0, "health": 80.0, "flag": "enc.shade_bastion.defeated", "floor_y": -0.6},
		"oathbroken": {"name": "THE OATH-BROKEN", "kind": "oathbroken", "spawn": Vector3(-16.0, -22.0, 20.0), "center": Vector3(-16.0, -22.0, 20.0), "radius": 8.5, "leash": 16.0, "health": 200.0, "flag": "enc.oathbroken.defeated", "underground": true},
		"ilyra": {"name": "GUARDIAN ILYRA", "kind": "ilyra", "spawn": Vector3(0.0, -24.0, -2.0), "center": Vector3(0.0, -24.0, 4.0), "radius": 0.0, "leash": 40.0, "health": 260.0, "flag": "enc.ilyra_duel.done", "manual": true, "nonlethal": true},
	}

func _update_encounters(delta: float) -> void:
	if player_dead:
		return
	var p := player.global_position
	if current_encounter.is_empty():
		for id in encounters:
			var def: Dictionary = encounters[id]
			if def.get("manual", false) or GameState.has_flag(String(def["flag"])):
				continue
			var c: Vector3 = def["center"]
			if absf(p.y - (c.y + KAEL_HALF) - (_enc_ground(def) - c.y)) > 6.0:
				continue
			if Vector2(p.x - c.x, p.z - c.z).length() <= float(def["radius"]):
				start_encounter(id)
				break
	else:
		var def: Dictionary = encounters[current_encounter]
		var c: Vector3 = def["center"]
		if not enemy_dead and Vector2(p.x - c.x, p.z - c.z).length() > float(def["leash"]):
			_end_encounter(false)
			show_toast("You leave the fight behind. It will be waiting.")

func _enc_ground(def: Dictionary) -> float:
	var c: Vector3 = def["center"]
	if def.has("floor_y"):
		return float(def["floor_y"])
	if def.get("underground", false) or c.y < -5.0:
		return c.y
	return hf.height_at(c.x, c.z) if hf != null else c.y

func start_encounter(id: String) -> void:
	if not current_encounter.is_empty():
		_end_encounter(false)
	current_encounter = id
	var def: Dictionary = encounters[id]
	_build_enemy()
	var s: Vector3 = def["spawn"]
	var ground := _enc_ground(def) if def.has("floor_y") else (s.y if (def.get("underground", false) or s.y < -5.0) else (hf.height_at(s.x, s.z) if hf != null else 0.0))
	enemy.global_position = Vector3(s.x, ground + ENEMY_HALF + 0.05, s.z)
	enemy_max_health = float(def["health"])
	enemy_health = enemy_max_health
	enemy_dead = false
	enemy_stun = 0.0
	enemy_state = ENEMY_CHASE
	enemy_state_t = 0.0
	enemy_attack_cooldown = 1.2
	enemy_respawn_timer = 1.0e9
	_set_telegraph(false)
	show_title_card(String(def["name"]))
	if id == "sentinel":
		_show_message("THE SENTINEL TURNS. IT IS STILL KEEPING ITS LAST ORDER.")

func _end_encounter(defeated: bool) -> void:
	var id := current_encounter
	if id.is_empty():
		return
	var def: Dictionary = encounters[id]
	if is_instance_valid(enemy) and not enemy.is_queued_for_deletion():
		enemy.queue_free()
	enemy = null
	enemy_dead = true
	enemy_respawn_timer = 1.0e9
	_set_telegraph(false)
	current_encounter = ""
	if defeated:
		GameState.set_flag(String(def["flag"]))
		if region != null and region.has_method("on_encounter_defeated"):
			region.on_encounter_defeated(id)

func _update_enemy(delta: float) -> void:
	super._update_enemy(delta)
	_animate_enemy_model()
	# The base sentinel only sinks at 0.5 m/s; on sloped ground let it settle properly.
	if not enemy_dead and is_instance_valid(enemy) and not enemy.is_on_floor():
		enemy.velocity = Vector3(0.0, -9.0, 0.0)
		enemy.move_and_slide()
		enemy.velocity = Vector3.ZERO

## Maps the shared enemy state machine onto the rigged model's clips.
func _animate_enemy_model() -> void:
	if not is_instance_valid(enemy_model) or enemy_dead:
		return
	if is_instance_valid(enemy_visual):
		enemy_visual.rotation.x = 0.0   # the rig leans itself; no whole-body tilt
	var state := int(enemy_state)
	if state == ENEMY_WINDUP or state == ENEMY_STRIKE:
		if enemy_model_state != ENEMY_WINDUP:
			CharacterModel.play(enemy_model, "Attack", true, 0.08)
		enemy_model_state = ENEMY_WINDUP
		return
	enemy_model_state = state
	var cur := CharacterModel.current(enemy_model)
	if cur == "Attack" or cur == "Hurt":
		return   # let one-shots finish
	var moving := is_instance_valid(enemy) and Vector2(enemy.velocity.x, enemy.velocity.z).length() > 0.3
	CharacterModel.play(enemy_model, "Walk" if moving else "Idle")

func _respawn_enemy() -> void:
	# Encounters are authored; nothing respawns on a timer.
	enemy_respawn_timer = 1.0e9

func _damage_enemy(amount: float, message: String) -> void:
	if enemy_dead or not is_instance_valid(enemy) or current_encounter.is_empty():
		return
	var def: Dictionary = encounters[current_encounter]
	if is_instance_valid(enemy_model) and CharacterModel.current(enemy_model) != "Attack":
		CharacterModel.play(enemy_model, "Hurt", true, 0.05)
	if def.get("nonlethal", false):
		var dealt := roundf(amount * damage_mult)
		if enemy_health - dealt <= enemy_max_health * 0.3:
			enemy_health = enemy_max_health * 0.3
			_add_floater(enemy.global_position + Vector3.UP * 1.9, "YIELDS", Color("#ffd27a"), 22)
			_end_encounter(true)
			return
	super._damage_enemy(amount, message)
	if enemy_dead and not current_encounter.is_empty():
		var id := current_encounter
		if id != "sentinel":
			_show_message(String(def["name"]) + " FADES.  +" + str(_kill_xp()) + " XP")
		enemy = null
		current_encounter = ""
		GameState.set_flag(String(def["flag"]))
		GameState.kills = kills
		if region != null and region.has_method("on_encounter_defeated"):
			region.on_encounter_defeated(id)
		_sync_stats_to_state()
		save_now("")

func _damage_player(amount: float, from_direction: Vector3 = Vector3.ZERO) -> void:
	if not current_encounter.is_empty() and encounters[current_encounter].get("nonlethal", false):
		amount = minf(amount, maxf(0.0, player_health - 1.0))
		if amount <= 0.0:
			return
	var name_text := String(encounters[current_encounter]["name"]) if not current_encounter.is_empty() else "THE DARK"
	super._damage_player(amount, from_direction)
	if not player_dead:
		_show_message(name_text + " STRIKES  -" + str(roundi(amount)) + " HP")

## Environmental damage (traps, corruption seams). Not blocked by encounters.
func hazard_damage(amount: float, source: String, corruption_gain: float = 0.0) -> void:
	if player_dead or player_iframes > 0.0 or dodge_time > 0.0:
		return
	player_health = maxf(0.0, player_health - amount)
	hurt_flash = 0.25
	player_iframes = 0.9
	_trigger_kael_action("hurt", 0.28)
	cam_shake = maxf(cam_shake, 0.3)
	_add_floater(player.global_position + Vector3.UP * 2.1, "-" + str(roundi(amount)), Color("#d080ff"), 20)
	_show_message(source)
	if corruption_gain > 0.0:
		GameState.add_corruption(corruption_gain)
	if player_health <= 0.0:
		_begin_death()

func _update_death_and_respawn(delta: float) -> void:
	if player_dead:
		death_timer += delta
		if death_timer > 0.35 and player.visible:
			player.visible = false
		if is_instance_valid(death_fade):
			var fade_in := clampf((death_timer - 1.0) / 1.8, 0.0, 1.0)
			var fade_out := clampf((DEATH_DURATION - death_timer) / 0.5, 0.0, 1.0)
			death_fade.color.a = minf(fade_in, fade_out) * 0.92
		if death_timer >= DEATH_DURATION:
			player_dead = false
			player.visible = true
			player_health = player_max_health
			if not current_encounter.is_empty():
				_end_encounter(false)
			var cp: Dictionary = GameState.checkpoint
			var pos := START_POS
			if cp.has("pos"):
				pos = Vector3(float(cp["pos"][0]), float(cp["pos"][1]), float(cp["pos"][2]))
			_place_player(pos, float(cp.get("yaw", START_YAW)))
			if is_instance_valid(death_fade):
				death_fade.color.a = 0.0
			_show_message("YOU WAKE AT " + String(cp.get("label", "THE WAYSTONE")).to_upper())
	elif is_instance_valid(death_fade) and death_fade.color.a > 0.0:
		death_fade.color.a = maxf(0.0, death_fade.color.a - delta * 2.0)

func _gain_xp(amount: int) -> void:
	super._gain_xp(amount)
	_sync_stats_to_state()

func grant_xp(amount: int, source: String = "") -> void:
	_add_floater(player.global_position + Vector3.UP * 2.6, "+" + str(amount) + " XP", Color("#e3b84f"), 18)
	_gain_xp(amount)

func drink_draught() -> void:
	if player_dead:
		return
	if not GameState.has_item("consumable.ember_draught"):
		show_toast("No Ember Draughts left.")
		return
	if player_health >= player_max_health - 0.5:
		show_toast("You are not wounded.")
		return
	GameState.remove_item("consumable.ember_draught")
	var heal := float(ContentDB.item("consumable.ember_draught").get("heal", 45))
	player_health = minf(player_max_health, player_health + heal)
	_add_floater(player.global_position + Vector3.UP * 2.2, "+" + str(roundi(heal)), Color("#8fe39a"), 20)
	_trigger_kael_action("cast", 0.42)
	_fx_spawn("levelup", _feet(player), _feet(player), {"follow": "player", "size": 0.5})

# ------------------------------------------------------------------------------------------------
# Save / load
# ------------------------------------------------------------------------------------------------
func _sync_stats_to_state() -> void:
	GameState.player_level = level
	GameState.experience = xp
	GameState.player_max_health = player_max_health
	GameState.player_health = player_health
	GameState.damage_mult = damage_mult
	GameState.cooldown_mult = cooldown_mult
	GameState.kills = kills

func _sync_stats_from_state() -> void:
	level = GameState.player_level
	xp = GameState.experience
	player_max_health = GameState.player_max_health
	player_health = clampf(GameState.player_health, 1.0, player_max_health)
	damage_mult = GameState.damage_mult
	cooldown_mult = GameState.cooldown_mult
	kills = GameState.kills

func set_checkpoint(pos: Vector3, yaw: float, label: String) -> void:
	GameState.checkpoint = {"pos": [pos.x, pos.y, pos.z], "yaw": yaw, "label": label}

func save_now(message: String = "Saved.") -> bool:
	if player_dead:
		return false
	if not current_encounter.is_empty() and not enemy_dead:
		if not message.is_empty():
			show_toast("Cannot save during a fight.")
		return false
	_sync_stats_to_state()
	var ok := GameState.save_game()
	if not message.is_empty():
		show_toast(message if ok else "Save failed: " + GameState.last_save_error, Color("#a8d8b0") if ok else Color("#ff8a8a"))
	return ok

func _apply_loaded_state() -> bool:
	if not GameState.load_game():
		show_toast("Could not load: " + GameState.last_save_error, Color("#ff8a8a"))
		return false
	_sync_stats_from_state()
	var cp: Dictionary = GameState.checkpoint
	if cp.has("pos"):
		_place_player(Vector3(float(cp["pos"][0]), float(cp["pos"][1]), float(cp["pos"][2])), float(cp.get("yaw", START_YAW)))
	else:
		_place_player(START_POS, START_YAW)
	if region != null and region.has_method("refresh_from_state"):
		region.refresh_from_state()
	return true

func _quickload() -> void:
	if not GameState.has_save():
		show_toast("No save yet. Rest at a waystone or press F5.")
		return
	GameState.continue_requested = true
	get_tree().reload_current_scene()

# ------------------------------------------------------------------------------------------------
# Frame update
# ------------------------------------------------------------------------------------------------
func _process(delta: float) -> void:
	super._process(delta)
	if is_paused or not is_instance_valid(player):
		return
	_update_interaction()
	_update_zone(delta)
	_update_ascii_frame()
	_update_snowfall()
	if title_card_t > 0.0 and title_card != null:
		title_card_t -= delta
		title_card.modulate.a = clampf(title_card_t / 1.0, 0.0, 1.0) * clampf((4.0 - title_card_t) / 0.6, 0.0, 1.0)
	autosave_cooldown = maxf(0.0, autosave_cooldown - delta)

func _physics_process(delta: float) -> void:
	if ui_open():
		return
	super._physics_process(delta)
	if is_paused:
		return
	_update_encounters(delta)
	if region != null and region.has_method("tick"):
		region.tick(delta)

func _update_zone(delta: float) -> void:
	var p := player.global_position
	var underground := 0.0
	if hf != null and p.y < hf.height_at(p.x, p.z) - 4.0:
		underground = 1.0
	underground_mix = move_toward(underground_mix, underground, delta * 0.8)
	if moonlight != null:
		moonlight.light_energy = base_moon * (1.0 - underground_mix)
		moonlight.shadow_enabled = underground_mix < 0.5
	if world_env != null:
		# Zone moods first; any other underground space falls back to a readable warm floor.
		var mood: Dictionary = region.mood_at(p) if region != null else {}
		# Outdoor night: a cold sky ambient bright enough that faces turned from the moon keep a
		# readable value in ASCII (was #2e3648 at base energy, which read as void on the pass walls).
		var t_amb := Color("#56627a")
		var t_energy := maxf(base_ambient, 0.95)
		var t_fog := Color("#2a3240")
		if mood.has("ambient"):
			t_amb = mood["ambient"]
			t_energy = float(mood["energy"])
			t_fog = mood["fog"]
		elif underground_mix > 0.5:
			t_amb = Color("#857596")
			t_energy = 1.35
			t_fog = Color("#1c1624")
		zone_min_pitch = float(mood.get("min_pitch", -90.0))
		zone_max_pitch = float(mood.get("max_pitch", 90.0))
		zone_shoulder = float(mood.get("shoulder", CAMERA_SHOULDER))
		var k := 1.0 - exp(-delta * 2.5)
		if mood_energy < 0.0 or delta >= 0.5:
			k = 1.0
		mood_ambient = mood_ambient.lerp(t_amb, k)
		mood_fog = mood_fog.lerp(t_fog, k)
		mood_energy = lerpf(maxf(mood_energy, 0.0), t_energy, k)
		world_env.ambient_light_color = mood_ambient
		world_env.ambient_light_energy = mood_energy
		world_env.fog_light_color = mood_fog
		world_env.fog_density = 0.006
		if dawn_rim != null:
			dawn_rim.light_energy = 0.4 * (1.0 - underground_mix)
		if sky_fill != null:
			sky_fill.light_energy = SKY_FILL_ENERGY * (1.0 - underground_mix)
	if region != null and region.has_method("zone_at"):
		var z: String = region.zone_at(p)
		if z != zone_name and not z.is_empty():
			zone_name = z
			show_title_card(z.to_upper())

# ------------------------------------------------------------------------------------------------
# Audio: synthesized cues (no audio assets exist in the project yet)
# ------------------------------------------------------------------------------------------------
func play_tone(stream: AudioStream, volume_db: float = -6.0) -> void:
	var p := AudioStreamPlayer.new()
	p.stream = stream
	p.volume_db = volume_db
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(p)
	p.play()
	p.finished.connect(p.queue_free)

func play_chime(pitch: float = 0.4) -> void:
	play_tone(ToneSynth.chime(660.0 * (1.0 + pitch)), -14.0)

func play_rumble() -> void:
	play_tone(ToneSynth.rumble(1.6), -8.0)
