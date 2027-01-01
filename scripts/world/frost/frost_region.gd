extends "res://scripts/world/far/far_region.gd"
## The Frostbound Expanse, where memory is kept: north over the sea from the Last Beach (docs/story/CHAPTER_6*, docs/FROSTBOUND_EXPANSE_DESIGN.md).
## Local z runs 0..520 from the ferry's landing up to the palace. The look follows docs/briefs/ref_a.jpg.

var _snow: GPUParticles3D
var _dust: GPUParticles3D

func _init() -> void:
	ID = "frost"
	TITLE = "The Frostbound Expanse"
	Z0 = 2300
	DIR = "res://scripts/world/frost/"
	PLACES = ["scenery", "passage", "sunna", "icefields", "spires", "sanctum", "city", "palace", "edge", "night", "wrong"]
	start = Vector3(0, 63.0, 2306)
	base = {"dir": Vector3(-24, 148, 0), "ambient": Color("#6f90c8"), "energy": 1.2, "fog": Color("#5f82ac"), "sun": Color("#e4e6f4"), "sun_energy": 1.5, "density": 0.0026, "exposure": 0.95, "sat": 1.05, "height": 26.0, "hdens": 0.020, "under": 1.0}
	looks = {
		"The Eternal Icefields": {"sun": Color("#ffdfb4"), "sun_energy": 2.0, "ambient": Color("#7f9cc8"), "fog": Color("#7f9ab8")},
		"The Memory Spires": {"ambient": Color("#6488c8"), "fog": Color("#4f78ac"), "sun_energy": 1.2},
		"The Crystal Sanctum": {"ambient": Color("#5f82d8"), "energy": 2.6, "fog": Color("#1c3c74"), "sun_energy": 0.0, "density": 0.006, "hdens": 0.0},
		"The Forgotten City": {"sun": Color("#f0e0d4"), "sun_energy": 1.5, "energy": 1.25},
		"The Frostbound Palace": {"ambient": Color("#7f9cd4"), "energy": 1.7, "fog": Color("#5a7cac")},
		"The Chamber of Hours": {"ambient": Color("#9aa4c4"), "energy": 2.1, "fog": Color("#5c6c8c"), "sun": Color("#f4e6d4"), "sun_energy": 1.5, "density": 0.0036},
		"The Last Night": {"ambient": Color("#b07a50"), "energy": 0.55, "fog": Color("#5a3420"), "sun_energy": 0.0, "density": 0.012, "hdens": 0.0, "exposure": 1.0},
		"The Wrong Sanctuary": {"ambient": Color("#9fb0cc"), "energy": 1.3, "fog": Color("#a8b8cc"), "sun": Color("#e8ecf8"), "sun_energy": 1.0, "density": 0.018, "sat": 0.6},
		"The Edge": {"ambient": Color("#a4b8d4"), "energy": 1.5, "fog": Color("#b0c2d6"), "sun": Color("#fff0dc"), "sun_energy": 1.6, "density": 0.006, "sat": 0.85},
	}

func sky(m: ShaderMaterial) -> void:
	for e in [["top", "#0c1c34"], ["mid", "#33597c"], ["horizon", "#8fa9c2"], ["ground", "#5f82ac"], ["cloud_lit", "#8fa6bc"], ["cloud_shade", "#2c4460"], ["ridge_far", "#5f82a6"], ["ridge_near", "#3e5c80"], ["sun_col", "#ffd9a6"]]:
		m.set_shader_parameter(e[0], Color(e[1]))
	m.set_shader_parameter("clouds", 0.85)
	m.set_shader_parameter("cumulus", 0.0)
	m.set_shader_parameter("ridges", 1.0)
	m.set_shader_parameter("gain", 0.9)
	m.set_shader_parameter("sun_dir", Basis.from_euler(Vector3(deg_to_rad(base["dir"].x), deg_to_rad(base["dir"].y), 0)).z)

func first() -> void:
	zone("The White Passage", Vector3(-90, 20, -10), Vector3(90, 200, 138), "zone.frost.passage")
	zone("Sunna's House", Vector3(-66, 42, 86), Vector3(-50, 54, 98), "zone.frost.sunna")
	zone("The Eternal Icefields", Vector3(-140, 0, 138), Vector3(140, 160, 256), "zone.frost.icefields")
	zone("The Memory Spires", Vector3(92, 36, 232), Vector3(166, 200, 304), "zone.frost.spires")
	zone("The Crystal Sanctum", Vector3(-160, -10, 262), Vector3(-86, 58, 342), "zone.frost.sanctum")
	zone("The Forgotten City", Vector3(-68, 28, 258), Vector3(68, 160, 380), "zone.frost.city")
	zone("The Frostbound Palace", Vector3(-40, 55, 380), Vector3(40, 200, 462), "zone.frost.palace")
	zone("The Chamber of Hours", Vector3(-34, 60, 458), Vector3(34, 200, 518), "zone.frost.hours")
	zone("The Last Night", Vector3(-30, 36, 570), Vector3(30, 70, 630), "")
	zone("The Wrong Sanctuary", Vector3(-190, 40, 366), Vector3(-126, 90, 512), "")
	zone("The Edge", Vector3(112, 30, 384), Vector3(190, 120, 462), "zone.frost.edge")
	for e in [[-60, 330, 900, 300, 190, 0.0, 1.0], [150, 260, 760, 240, 230, 3.0, 0.7], [-260, 420, 700, 260, 170, 7.0, 0.6]]:
		aurora(at(e[0], e[4], e[1] + 330), e[2], e[3], e[5], e[6])
	_snow = _fall(520, Vector3(20, 9, 20), 0.040, 1.0)
	_dust = _fall(160, Vector3(12, 5, 12), 0.018, 0.3)

func aurora(p: Vector3, w: float, h: float, sd: float, gain: float) -> void:
	var pm := PlaneMesh.new()
	pm.size = Vector2(w, h)
	pm.subdivide_width = 60
	pm.subdivide_depth = 3
	pm.orientation = PlaneMesh.FACE_Z
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.scale.y = -1.0 if false else 1.0
	mi.material_override = art._surf("aurora", {"seed": sd, "gain": gain})
	mi.position = p + Vector3.UP * h * 0.5
	mi.rotation_degrees = Vector3(14, sd * 6.0 - 12.0, 0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.extra_cull_margin = 200.0
	mi.set_meta("no_grain", true)
	mi.add_to_group("aurora")
	add_child(mi)

func _fall(n: int, box: Vector3, size: float, speed: float) -> GPUParticles3D:
	var s := GPUParticles3D.new()
	s.amount = n
	s.lifetime = 8.0
	s.preprocess = 6.0
	s.visibility_aabb = AABB(-box * 1.6, box * 3.2)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = box
	pm.direction = Vector3(0.75, -0.55, 0.35)
	pm.spread = 14.0
	pm.initial_velocity_min = 0.7 * speed
	pm.initial_velocity_max = 1.8 * speed
	pm.gravity = Vector3(0, -0.05, 0)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.8
	pm.scale_min = 0.5
	pm.scale_max = 1.5
	s.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(size, size)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	qm.distance_fade_min_distance = 0.7
	qm.distance_fade_max_distance = 2.2
	qm.albedo_texture = preload("res://scripts/combat/ashen_tyrant.gd")._puff()
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.albedo_color = Color(0.90, 0.95, 1.0, 0.9)
	q.material = qm
	s.draw_pass_1 = q
	add_child(s)
	return s

func tick(delta: float) -> void:
	super.tick(delta)
	var c: Camera3D = game.camera
	if c != null:
		var out: bool = game.underground_mix < 0.5
		for s in [_snow, _dust]:
			s.global_position = c.global_position + Vector3.UP * 2.0
		_snow.emitting = out

func squads() -> Dictionary: return preload("res://scripts/world/frost/foes.gd").squads(self)

func encounters() -> Dictionary:
	return {"memory_warden": {"name": "The Memory Warden", "kind": "memory_warden", "spawn": at(0, 72, 496), "center": at(0, 72, 484), "radius": 0.0, "leash": 90.0, "health": 3500.0, "flag": "boss.memory_warden.defeated",
		"manual": true, "floor_y": 72.0, "xp": 760},
		"aera": {"name": "Aera", "kind": "aera", "spawn": at(158, 40, 430), "center": at(152, 40, 426), "radius": 0.0, "leash": 90.0, "health": 2600.0, "flag": "aera.duel_done", "manual": true, "floor_y": 40.0, "xp": 0}}

func danger(p: Vector3) -> String:
	if location("Icefields") != null and location("Icefields").give_way(p, get_physics_process_delta_time()):
		game.hazard_damage(12.0, "THE ICE GIVES")
		if not GameState.has_flag("frost.lied") and Vector2(p.x - 33.0, p.z - Z0 - 186.0).length() < 10.0:
			GameState.set_flag("frost.lied")
		return "" if game.player_dead else "You haul yourself out on your elbows."
	if p.y < 13.0 and p.z - Z0 > 96.0 and p.z - Z0 < 160.0:
		return "Somebody has hold of your collar. Then nobody has."
	if p.y < 36.0 and p.z - Z0 < 98.0:
		return "Snow, and more snow, and then the road again. Something has dragged you by the cape."
	return ""

func steady(p: Vector3) -> bool:
	return location("Icefields") == null or location("Icefields").thin(p) < 0

## Somebody the winter kept, exactly as they were.
static var _ice_people := {}
func frozen(parent: Node, kind: String, pos: Vector3, yaw: float, clip := "Idle", at_ := 0.5, dim := false) -> Node3D:
	var h: Node3D = art.holder(parent, "", pos, yaw)
	var m := preload("res://scripts/world/sanctuary/character_model.gd").spawn(h, kind, Vector3.ZERO, 1.0)
	if m == null:
		return h
	var ap := preload("res://scripts/world/sanctuary/character_model.gd").player_of(m)
	if ap != null:
		var c := clip if ap.has_animation(clip) else ("Idle" if ap.has_animation("Idle") else "")
		if c != "":
			ap.play(c)
			ap.seek(ap.get_animation(c).length * at_, true)
			ap.pause()
			ap.active = false
	var mat: Material = art.m("frozen")
	for n in m.find_children("*", "MeshInstance3D", true, false):
		(n as MeshInstance3D).material_override = mat
		(n as MeshInstance3D).visibility_range_end = 120.0
	if not dim:
		kit.collider(h, Vector3(0.7, 1.9, 0.7), Vector3(0, 0.95, 0))
	return h
