extends "res://scripts/world/far/far_region.gd"
## Ashen Reach, the kingdom of heat: south of the Sanctuary by the vent road (docs/story/CHAPTER_4_ASHEN_REACH.md,
## docs/ASHEN_REACH.md). Local z runs 0..520 from the vent to the citadel's far wall.

const LAVA_Y := 2.0
var lava: Array[ShaderMaterial] = []
var _ash: GPUParticles3D

func _init() -> void:
	ID = "ashen"
	TITLE = "Ashen Reach"
	Z0 = 700
	DIR = "res://scripts/world/ashen/"
	PLACES = ["scenery", "approach", "emberfall", "anvil", "fallen", "villages", "depths", "citadel", "dress", "works"]
	start = Vector3(0, 35.0, 712)
	base = {"dir": Vector3(-33, 28, 0), "ambient": Color("#77747f"), "energy": 1.45, "fog": Color("#46322c"), "sun": Color("#ffd2b2"), "sun_energy": 2.2, "density": 0.0042, "exposure": 1.05, "sat": 1.0, "height": 6.0, "hdens": 0.02, "under": 1.0}
	looks = {
		"Cinder Approach": {"ambient": Color("#7a7884"), "fog": Color("#4c3b38"), "sun_energy": 2.1, "sat": 0.9},
		"Emberfall Valley": {"ambient": Color("#7c747a"), "sun": Color("#ffcaa2"), "sun_energy": 2.4},
		"Black Anvil": {"energy": 2.4, "ambient": Color("#7c6c6c"), "fog": Color("#4a2c22"), "sun_energy": 1.9},
		"Hearth of the Fallen": {"ambient": Color("#7a7684"), "fog": Color("#48393a"), "sun": Color("#ffc9a0"), "sun_energy": 2.0, "sat": 0.92},
		"Furnace Depths": {"ambient": Color("#8a5a4c"), "energy": 1.9, "fog": Color("#3a1710"), "sun_energy": 0.0, "density": 0.010, "hdens": 0.0},
		"Crownfire Citadel": {"energy": 2.0, "ambient": Color("#776a72"), "fog": Color("#574442"), "sun": Color("#ff9f6a"), "sun_energy": 2.0},
		"The Hall of Names": {"energy": 2.5, "ambient": Color("#827f8c"), "fog": Color("#574442"), "sun": Color("#ff9f6a"), "sun_energy": 1.7},
	}

func sky(m: ShaderMaterial) -> void:
	var cold := GameState.has_flag("boss.tyrant.defeated")
	for e in [["top", "#2c2830" if not cold else "#39424f"], ["mid", "#544a4c" if not cold else "#6d737c"], ["horizon", "#b0704e" if not cold else "#b9a89c"], ["ground", "#2a1f1c"], ["cloud_lit", "#9a6a50" if not cold else "#a8a6a8"], ["cloud_shade", "#2e282c" if not cold else "#4c525c"], ["ridge_far", "#5a4440"], ["ridge_near", "#38292a"], ["sun_col", "#ff9a5a"]]:
		m.set_shader_parameter(e[0], Color(e[1]))
	m.set_shader_parameter("clouds", 1.0)
	m.set_shader_parameter("cumulus", 0.8)
	m.set_shader_parameter("ridges", 1.0)
	m.set_shader_parameter("sun_dir", Basis.from_euler(Vector3(deg_to_rad(base["dir"].x), deg_to_rad(base["dir"].y), 0)).z)

func first() -> void:
	var l := art.sheet(self, at(0, LAVA_Y, 260), Vector2(560, 700), "lava", {"flow": Vector2(0.05, -0.28)})
	l.name = "Lava"
	lava.append(l.material_override)
	zone("Cinder Approach", Vector3(-90, -10, -10), Vector3(90, 120, 128), "zone.ashen.approach")
	zone("Emberfall Valley", Vector3(-140, -10, 128), Vector3(110, 120, 262), "zone.ashen.emberfall")
	zone("Black Anvil", Vector3(94, 20, 255), Vector3(180, 120, 360), "zone.ashen.anvil")
	zone("Hearth of the Fallen", Vector3(-160, 20, 262), Vector3(-70, 120, 350), "zone.ashen.fallen")
	zone("Crownfire Citadel", Vector3(-60, 10, 262), Vector3(60, 160, 446), "zone.ashen.citadel")
	zone("The Hall of Names", Vector3(-40, 20, 440), Vector3(40, 160, 510), "zone.ashen.hall")
	zone("Furnace Depths", Vector3(-80, -110, 360), Vector3(80, -20, 500), "zone.ashen.depths")
	_ash = GPUParticles3D.new()
	_ash.amount = 260
	_ash.lifetime = 9.0
	_ash.preprocess = 6.0
	_ash.visibility_aabb = AABB(Vector3(-24, -14, -24), Vector3(48, 30, 48))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(22, 9, 22)
	pm.direction = Vector3(0.6, -0.4, -0.5)
	pm.initial_velocity_min = 0.3
	pm.initial_velocity_max = 1.1
	pm.gravity = Vector3(0, -0.10, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.6
	pm.scale_min = 0.5
	pm.scale_max = 1.6
	pm.color = Color(0.55, 0.50, 0.50)
	_ash.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.035, 0.028)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA      # never a pane against the lens
	qm.distance_fade_min_distance = 0.7
	qm.distance_fade_max_distance = 2.2
	qm.albedo_texture = preload("res://scripts/combat/ashen_tyrant.gd")._puff()
	qm.vertex_color_use_as_albedo = true
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.albedo_color = Color(1, 1, 1, 0.75)
	q.material = qm
	_ash.draw_pass_1 = q
	add_child(_ash)

func tick(delta: float) -> void:
	super.tick(delta)
	var c: Camera3D = game.camera
	if c != null:
		_ash.global_position = c.global_position
		_ash.emitting = game.underground_mix < 0.5 and not GameState.has_flag("ability.ember_edge")
		if GameState.has_flag("ability.ember_edge"):
			var s := snowfall()
			s.global_position = c.global_position + Vector3.UP * 5.0
			s.emitting = game.underground_mix < 0.5

## The first cold wind in eleven years.
var _snow: CPUParticles3D
func snowfall() -> CPUParticles3D:
	if _snow != null:
		return _snow
	_snow = CPUParticles3D.new()
	_snow.emitting = false
	_snow.amount = 420
	_snow.lifetime = 9.0
	_snow.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_snow.emission_box_extents = Vector3(16, 4, 16)
	_snow.direction = Vector3(0.3, -1, 0.2)
	_snow.spread = 18.0
	_snow.initial_velocity_min = 0.7
	_snow.initial_velocity_max = 1.3
	_snow.gravity = Vector3.ZERO
	var q := QuadMesh.new()
	q.size = Vector2(0.045, 0.045)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA      # never a pane against the lens
	m.distance_fade_min_distance = 0.7
	m.distance_fade_max_distance = 2.2
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = preload("res://scripts/combat/ashen_tyrant.gd")._puff()
	m.albedo_color = Color(0.93, 0.95, 1.0, 0.95)
	q.material = m
	_snow.mesh = q
	_snow.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_snow)
	return _snow

func refresh_from_state() -> void:
	super.refresh_from_state()
	ground.set_shader_parameter("snow", 0.8 if GameState.has_flag("boss.tyrant.defeated") else 0.0)

func steady(p: Vector3) -> bool:
	return p.y > -20.0 or location("Depths").steady(p)

func danger(p: Vector3) -> String:
	if p.y > -20.0 and p.y - 0.9 < LAVA_Y + 0.7 and terrain.height_at(p.x, p.z) < LAVA_Y:
		game.hazard_damage(22.0, "THE FIRE TAKES HOLD")
		return "" if game.player_dead else "You drag yourself back up the rock."
	if p.y < -30.0 and p.y - 0.9 < -45.2:
		game.hazard_damage(22.0, "THE FIRE TAKES HOLD")
		return "" if game.player_dead else "You drag yourself back up the rock."
	if p.y < -30.0 and location("Depths").stranded > 1.1:
		location("Depths").stranded = 0.0
		return "You drag yourself back up the rock."
	var anvil := location("Anvil")
	if anvil != null and anvil.hot(p):
		game.hazard_damage(14.0, "THE CHANNEL IS RUNNING")
		return "" if game.player_dead else "Not that way while it runs."
	return ""

func squads() -> Dictionary:
	return preload("res://scripts/world/ashen/foes.gd").squads(self)

func encounters() -> Dictionary:
	return {"tyrant": {"name": "HADRIC SORN, THE ASHEN TYRANT", "kind": "tyrant", "spawn": at(0, 36.0, 486), "center": at(0, 36.0, 472), "radius": 0.0, "leash": 90.0, "health": 3100.0, "flag": "boss.tyrant.defeated", "manual": true, "floor_y": 36.0, "xp": 640}}
