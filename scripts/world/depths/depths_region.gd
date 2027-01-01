extends "res://scripts/world/far/far_region.gd"
## The Hollow Depths, under all of it: down through the seal in the Sanctuary's floor (docs/story/CHAPTER_7*, docs/HOLLOW_DEPTHS_DESIGN.md).
## Local z runs 0..500 from the foot of the seal to the Empty Seat. The look follows docs/briefs/ref_b.jpg, panel VII.

var _dust: GPUParticles3D

func _init() -> void:
	ID = "depths"
	TITLE = "The Hollow Depths"
	Z0 = 3100
	DIR = "res://scripts/world/depths/"
	PLACES = ["scenery"]
	for p in ["descent", "mine", "city", "archive", "root", "walk", "throne", "island"]:
		if ResourceLoader.exists(DIR + p + ".gd"): PLACES.append(p)
	start = Vector3(0, 47.0, 3108)
	base = {"dir": Vector3(-46, 152, 0), "ambient": Color("#66708e"), "energy": 1.0, "fog": Color("#3e4152"), "sun": Color("#a8b2cc"), "sun_energy": 1.15, "density": 0.0019, "exposure": 1.2, "sat": 1.0, "height": -2.0, "hdens": 0.05, "under": 1.0, "near": 110.0, "far": 900.0, "most": 0.34}
	looks = {
		"The Sealed Stair": {"ambient": Color("#666c90"), "energy": 1.0, "fog": Color("#3a3e50"), "sun_energy": 0.8, "density": 0.0024},
		"The Nursery": {"ambient": Color("#8c96ac"), "energy": 1.1, "fog": Color("#363c4e"), "sun_energy": 0.35, "density": 0.007, "hdens": 0.0, "sat": 0.75, "near": 10.0, "far": 220.0, "most": 0.55},
		"The Miners' Level": {"ambient": Color("#7c7a94"), "energy": 1.35, "fog": Color("#2c2a34"), "sun_energy": 0.55, "density": 0.009, "hdens": 0.0, "near": 12.0, "far": 220.0, "most": 0.60},
		"The Veiled Archive": {"ambient": Color("#84809c"), "energy": 1.2, "fog": Color("#4c4552"), "sun_energy": 0.5, "near": 40.0, "far": 600.0, "most": 0.38},
		"The Broken Kingdoms": {"ambient": Color("#8480a4"), "energy": 1.3, "fog": Color("#5c5668"), "sun_energy": 0.7, "density": 0.004, "near": 50.0, "far": 600.0, "most": 0.42},
		"The Root of the Crown": {"ambient": Color("#8c80a0"), "energy": 1.25, "fog": Color("#6c5850"), "sun_energy": 0.8},
		"The Last Hall": {"ambient": Color("#747090"), "energy": 1.0, "fog": Color("#38323a"), "sun_energy": 0.3, "density": 0.005, "hdens": 0.0, "near": 18.0, "far": 260.0, "most": 0.45},
		"The Empty Seat": {"ambient": Color("#7c7a9c"), "energy": 1.2, "fog": Color("#4a4452"), "sun_energy": 0.7, "density": 0.004, "near": 30.0, "far": 420.0, "most": 0.42},
		"The Unreachable Island": {"ambient": Color("#a8b4cc"), "energy": 1.4, "fog": Color("#4e566c"), "sun": Color("#ffe8c8"), "sun_energy": 1.7, "density": 0.0016, "hdens": 0.0, "sat": 1.05, "near": 160.0, "far": 1100.0, "most": 0.26},
	}

func sky(m: ShaderMaterial) -> void:
	m.shader = preload("res://assets/shaders/cave_sky.gdshader")
	m.set_shader_parameter("sun_dir", Vector3(0.0, 0.2, 1.0))
	m.set_shader_parameter("gain", 1.0)

func first() -> void:
	zone("The Sealed Stair", Vector3(-14, 38, 0), Vector3(14, 90, 32), "zone.depths.stair")
	zone("The Nursery", Vector3(20, 35, 32), Vector3(46, 80, 58), "zone.depths.nursery")
	zone("The Descent", Vector3(0, 18, 58), Vector3(60, 80, 114), "zone.depths.descent")
	zone("The Miners' Level", Vector3(70, 6, 88), Vector3(126, 60, 152), "zone.depths.mine")
	zone("The Buried Kingdom", Vector3(-116, -4, 152), Vector3(94, 100, 284), "zone.depths.city")
	zone("The Veiled Archive", Vector3(-86, 22, 284), Vector3(-32, 90, 350), "zone.depths.archive")
	zone("The Broken Kingdoms", Vector3(34, 16, 282), Vector3(106, 100, 364), "zone.depths.walk")
	zone("The Root of the Crown", Vector3(-32, 10, 298), Vector3(33, 140, 374), "zone.depths.root")
	zone("The Last Hall", Vector3(-20, 28, 374), Vector3(20, 90, 430), "zone.depths.hall")
	zone("The Empty Seat", Vector3(-40, 26, 430), Vector3(40, 140, 500), "zone.depths.throne")
	zone("The Unreachable Island", Vector3(-170, 130, 120), Vector3(-110, 240, 190), "zone.depths.island")
	_dust = _motes()

## Dust, turning slowly in what light there is.
func _motes() -> GPUParticles3D:
	var s := GPUParticles3D.new()
	s.amount = 170
	s.lifetime = 12.0
	s.preprocess = 10.0
	s.visibility_aabb = AABB(Vector3(-24, -12, -24), Vector3(48, 24, 48))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(14, 6, 14)
	pm.direction = Vector3(0.2, 0.6, 0.1)
	pm.spread = 60.0
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.22
	pm.gravity = Vector3(0, 0.01, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.4
	pm.scale_min = 0.4
	pm.scale_max = 1.4
	s.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.022, 0.022)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	qm.distance_fade_min_distance = 0.7
	qm.distance_fade_max_distance = 2.2
	qm.albedo_texture = preload("res://scripts/combat/ashen_tyrant.gd")._puff()
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.albedo_color = Color(1.0, 0.82, 0.55, 0.8)
	q.material = qm
	s.draw_pass_1 = q
	add_child(s)
	return s

func tick(delta: float) -> void:
	super.tick(delta)
	if game.camera != null:
		_dust.global_position = game.camera.global_position

func squads() -> Dictionary:
	return load(DIR + "foes.gd").squads(self) if ResourceLoader.exists(DIR + "foes.gd") else {}

func danger(p: Vector3) -> String:
	if p.y < -15.8:
		return "The water is not deep. It only had no bottom while you were in it."
	return ""

func encounters() -> Dictionary:
	return {"hollow_king": {"name": "The Hollow King", "kind": "hollow_king", "spawn": at(0, 32.2, 468), "center": at(0, 32.2, 456), "radius": 0.0, "leash": 90.0, "health": 7200.0, "flag": "boss.hollow_king.defeated", "manual": true, "floor_y": 32.2, "xp": 1200},
		"first_kael": {"name": "The First Kael", "kind": "first_kael", "spawn": at(-136, 152.0, 146), "center": at(-136, 152.0, 150), "radius": 0.0, "leash": 90.0, "health": 4000.0, "flag": "island.fought", "manual": true, "floor_y": 152.0, "xp": 0}}
