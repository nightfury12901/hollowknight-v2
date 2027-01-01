extends RefCounted
## The stylised overhaul's outdoor look and its graphics presets. `--legacy-look` runs the game with
## the previous night lighting, snow, courtyard and hooded Kael (the rollback path).

const SNOW_EDGE := -60.0                     # world z: drifts and flakes only north of this
const SUN_ROT := Vector3(-23.0, -36.0, 0.0)  # low, from the south-west, beyond the cathedral's shoulder
const SUN_COL := Color("#ffd6a0")
const SUN_ENERGY := 3.1
const FILL_COL := Color("#9db8e0")
const FILL_ENERGY := 0.55
const AMBIENT := Color("#a9b2c6")
const AMBIENT_ENERGY := 1.05
const FOG := Color("#c9c0b8")
const PASS_AMBIENT := Color("#a4b4d2")
const PASS_FOG := Color("#c4c6d0")
const FOG_DENSITY := 0.0013

const LEVELS := ["low", "medium", "high"]
const CFG := "user://graphics.cfg"
static var _level := -1
static var _legacy := -1

static func on() -> bool:
	if _legacy < 0:
		_legacy = 1 if OS.get_cmdline_user_args().has("--legacy-look") else 0
	return _legacy == 0

## 0 at the foot of the pass, 1 in its snow.
static func pass_mix(z: float) -> float:
	return clampf((-48.0 - z) / 30.0, 0.0, 1.0)

## Which scanned dressing survives: snow scans only in the pass, and nothing loose inside the
## courtyard, which has its own sculpted dressing.
static func keep_scan(id: String, p: Vector3) -> bool:
	if id.contains("snow") and p.z > SNOW_EDGE:
		return false
	return not (absf(p.x) < 36.0 and absf(p.z) < 37.0 and p.y > -4.0)

# ------------------------------------------------------------------ presets
static func level() -> int:
	if _level < 0:
		_level = first_level()
		var cfg := ConfigFile.new()
		if cfg.load(CFG) == OK:
			_level = clampi(int(cfg.get_value("graphics", "level", _level)), 0, 2)
		for a in OS.get_cmdline_user_args():
			if a.begins_with("--quality="):
				_level = maxi(0, LEVELS.find(a.get_slice("=", 1)))
	return _level

## Before anybody has chosen: High on a graphics card of its own, Low on the chip inside the processor.
static func first_level() -> int:
	return 2 if RenderingServer.get_video_adapter_type() in [RenderingDevice.DEVICE_TYPE_DISCRETE_GPU, RenderingDevice.DEVICE_TYPE_OTHER] else 0

static func set_level(v: int) -> void:
	_level = posmod(v, 3)
	var cfg := ConfigFile.new()
	cfg.load(CFG)
	cfg.set_value("graphics", "level", _level)
	cfg.save(CFG)

static func density() -> float:
	return [0.3, 0.65, 1.0][level()]

## Applies the preset; returns whether SDFGI may run outdoors.
static func apply(env: Environment, sun: DirectionalLight3D, vp: Viewport, tree: SceneTree) -> bool:
	var l := level()
	var forward := RenderingServer.get_current_rendering_method() == "forward_plus"
	env.ssao_enabled = forward and l >= 1
	env.ssao_radius = 1.4
	env.ssao_intensity = 1.7
	env.ssil_enabled = false
	env.ssr_enabled = false
	env.volumetric_fog_enabled = forward and l >= 2
	env.volumetric_fog_density = 0.0009
	env.volumetric_fog_albedo = Color("#ffe6c4")
	env.volumetric_fog_anisotropy = 0.55
	env.volumetric_fog_length = 90.0
	env.sdfgi_enabled = forward and l >= 2
	env.sdfgi_use_occlusion = true
	env.sdfgi_energy = 1.0
	env.glow_enabled = true
	if sun != null:
		sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS if l >= 1 else DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sun.directional_shadow_max_distance = [55.0, 90.0, 120.0][l]
		sun.shadow_blur = 1.0
	RenderingServer.directional_shadow_atlas_set_size([2048, 3072, 4096][l], true)
	if vp != null:
		vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if l == 0 else Viewport.SCALING_3D_MODE_BILINEAR
		vp.scaling_3d_scale = [0.72, 1.0, 1.0][l]
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	for n in tree.get_nodes_in_group("density_scaled"):
		var mm := (n as MultiMeshInstance3D).multimesh
		mm.visible_instance_count = int(mm.instance_count * density())
	return env.sdfgi_enabled

## Tonemap and grade: soft contrast, warm lights, cool shadows kept readable.
static func grade(env: Environment) -> void:
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.15
	env.glow_intensity = 0.45
	env.glow_strength = 0.9
	env.glow_bloom = 0.03
	env.glow_hdr_threshold = 1.15
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.18
	env.adjustment_contrast = 1.06
	env.fog_aerial_perspective = 0.55
	env.fog_sky_affect = 0.15
	env.fog_sun_scatter = 0.08

## The heavier picture (Aetherion first): sun against real shade. The flat fill drops, recesses close up,
## shadows fall to blue-black and only sunlit stone reaches the top of the scale. `m` = how far in, `up` = outdoors.
static var _curves := {}
static var old_grade := OS.get_cmdline_user_args().has("--old-grade")      # the flatter picture this replaced
static func deep(env: Environment, sun: DirectionalLight3D, m: float, up: float, fill := 0.74, tint := Color("#7d97c8")) -> void:
	var o := m * up
	env.ambient_light_energy *= lerpf(1.0, fill, o) * lerpf(1.0, 0.72, m * (1.0 - up))
	env.ambient_light_color = env.ambient_light_color.lerp(tint, o * 0.65)
	env.tonemap_exposure = lerpf(env.tonemap_exposure, 0.98, m)
	env.adjustment_contrast = lerpf(1.06, 1.16, m)
	env.ssao_radius = lerpf(1.4, 2.4, m)
	env.ssao_intensity = lerpf(1.7, 3.2, m)
	env.fog_aerial_perspective = lerpf(0.55, 0.25, o)
	var step := clampi(int(round(m * 10.0)), 0, 10)      # the grade fades in with m, so doorways do not snap
	if step > 0 and not _curves.has(step):
		var g := Gradient.new()
		g.offsets = PackedFloat32Array([0.0, 0.12, 0.30, 0.55, 0.80, 1.0])
		g.colors = PackedColorArray([Color(0.022, 0.028, 0.044), Color(0.088, 0.100, 0.132), Color(0.232, 0.244, 0.280), Color(0.475, 0.480, 0.495), Color(0.795, 0.780, 0.755), Color(1.0, 0.985, 0.955)])
		var c := g.colors
		for i in range(c.size()):
			c[i] = Color(g.offsets[i], g.offsets[i], g.offsets[i]).lerp(c[i], step / 10.0)
		g.colors = c
		_curves[step] = GradientTexture1D.new()
		_curves[step].gradient = g
		_curves[step].width = 256
	env.adjustment_color_correction = _curves.get(step)

static func sky() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://assets/shaders/golden_sky.gdshader")
	var b := Basis.from_euler(Vector3(deg_to_rad(SUN_ROT.x), deg_to_rad(SUN_ROT.y), 0.0))
	m.set_shader_parameter("sun_dir", b.z)
	return m

## Vareth's paler green sky takes over as `vm` rises.
static func blend_sky(m: ShaderMaterial, vm: float) -> void:
	m.set_shader_parameter("cumulus", 0.0 if old_grade else 0.75 * (1.0 - vm))
	m.set_shader_parameter("top", Color("#336ba8" if old_grade else "#28589a").lerp(Color("#5d86a6"), vm))
	m.set_shader_parameter("mid", Color("#86b4d8").lerp(Color("#8fb0b4"), vm))
	m.set_shader_parameter("horizon", Color("#ffcc8f" if old_grade else "#f3d3ae").lerp(Color("#bccac6"), vm))
	m.set_shader_parameter("ground", Color("#6b665c").lerp(Color("#3a452f"), vm))
	m.set_shader_parameter("ridges", 1.0 - vm)
	m.set_shader_parameter("clouds", 1.0 - 0.6 * vm)

## Above the cloud: deeper blue overhead, a pale warm horizon and no mountains to look up at.
static func aetherion_sky(m: ShaderMaterial, am: float) -> void:
	blend_sky(m, 0.0)
	m.set_shader_parameter("top", Color("#336ba8").lerp(Color("#1c478a"), am))
	m.set_shader_parameter("mid", Color("#86b4d8").lerp(Color("#6f9ed4"), am))
	m.set_shader_parameter("horizon", Color("#ffcc8f").lerp(Color("#c3d3e8"), am))
	m.set_shader_parameter("ground", Color("#6b665c").lerp(Color("#d9dadb"), am))
	m.set_shader_parameter("ridges", 1.0 - am)
	m.set_shader_parameter("cumulus", maxf(am, 0.0 if old_grade else 0.75))
	m.set_shader_parameter("cloud_lit", Color("#ffdcad").lerp(Color("#fff6ea"), am))
	m.set_shader_parameter("cloud_shade", Color("#9994ad").lerp(Color("#7388ad"), am))
