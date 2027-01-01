extends "res://scripts/world/far/far_region.gd"
## The Drowned Kingdom, the kingdom of tide: south along the River Road from Vareth (docs/story/CHAPTER_5_DROWNED_KINGDOM.md,
## docs/DROWNED_KINGDOM_IMPLEMENTATION.md). Local z runs 0..520 from the coast road to the last beach.
## It has two states, high water and low, and every place is dressed for both. A tide bell changes one into the other.

const HIGH := 12.0
const LOW := 4.4
var water
var tide := 1.0                    # 0 low .. 1 high, as it stands now
var ebb := false                   # what the bells last asked for
var _was_low := false
var _wet := -1000.0
var _motes: GPUParticles3D

func _init() -> void:
	ID = "drowned"
	TITLE = "The Drowned Kingdom"
	Z0 = 1500
	DIR = "res://scripts/world/drowned/"
	PLACES = ["scenery", "gate", "district", "cathedral", "gardens", "aqueduct", "palace", "beach", "dress"]
	start = Vector3(0, 25.0, 1510)
	base = {"dir": Vector3(-24, 152, 0), "ambient": Color("#6c8a92"), "energy": 1.75, "fog": Color("#6d8f96"), "sun": Color("#ffe0b0"), "sun_energy": 2.0, "density": 0.0052, "exposure": 1.05, "sat": 1.02, "height": 10.0, "hdens": 0.03, "under": 1.0}
	looks = {
		"The Sunken Gate": {"ambient": Color("#72909a"), "sun_energy": 2.2},
		"The Veiled District": {"ambient": Color("#5f7688"), "fog": Color("#4f6f7e"), "sun": Color("#ffcf9a"), "sun_energy": 1.4, "density": 0.0066},
		"The Sunken Cathedral": {"ambient": Color("#6a8f94"), "fog": Color("#5a868a"), "sun_energy": 2.0},
		"The Abyssal Gardens": {"ambient": Color("#5c7f92"), "fog": Color("#3f6a80"), "sun": Color("#d8e4d0"), "sun_energy": 1.3, "density": 0.0075},
		"The Tidebreaker Aqueduct": {"ambient": Color("#7c969a"), "sun_energy": 2.3},
		"The Abyssal Palace": {"ambient": Color("#667a94"), "fog": Color("#56708c"), "sun": Color("#ffd8a4"), "sun_energy": 1.6},
		"The Pearl Court": {"ambient": Color("#6a86a4"), "energy": 2.0, "fog": Color("#3c6076"), "sun": Color("#ffe2b8"), "sun_energy": 1.9, "density": 0.006},
		"The Last Beach": {"ambient": Color("#8a949c"), "fog": Color("#98a4a8"), "sun": Color("#ffe6c8"), "sun_energy": 2.2, "density": 0.008, "sat": 0.86},
	}

var _netted := false

## Under the surface: close, green, and nothing past a stone's throw.
func light(delta: float, p: Vector3) -> void:
	super.light(delta, p)
	var env: Environment = game.world_env
	if env == null or water == null or OS.get_cmdline_user_args().has("--old-water"):
		return
	var k: float = water.sunk()
	env.fog_sky_affect = lerpf(0.15, 1.0, k)
	if k > 0.0:
		env.fog_light_color = env.fog_light_color.lerp(Color("#1d6670"), k)
		env.fog_density = lerpf(env.fog_density, 0.021, k)
		env.fog_aerial_perspective = lerpf(env.fog_aerial_perspective, 0.0, k)

func sky(m: ShaderMaterial) -> void:
	for e in [["top", "#24404e"], ["mid", "#5f8590"], ["horizon", "#e0c398"], ["ground", "#1a2e34"], ["cloud_lit", "#f0d8b0"], ["cloud_shade", "#4a6470"], ["sun_col", "#ffe2b0"]]:
		m.set_shader_parameter(e[0], Color(e[1]))
	m.set_shader_parameter("clouds", 1.0)
	m.set_shader_parameter("cumulus", 0.7)
	m.set_shader_parameter("ridges", 1.0)
	m.set_shader_parameter("sun_dir", Basis.from_euler(Vector3(deg_to_rad(base["dir"].x), deg_to_rad(base["dir"].y), 0)).z)

func first() -> void:
	water = preload("res://scripts/world/drowned/water.gd").new()
	water.name = "Water"
	add_child(water)
	water.setup(self, game, art)
	ebb = GameState.has_flag("tide.low")
	tide = 0.0 if ebb else 1.0
	_was_low = ebb
	var y := LOW if ebb else HIGH
	# one sea with a hole where the nave goes down
	water.put("sea", Rect2(-230, -40, 460, 620), y, -20.0, [Rect2(-230, -40, 87, 620), Rect2(-143, -40, 26, 238), Rect2(-143, 249, 26, 331), Rect2(-117, -40, 347, 620)])
	water.open_ = [Rect2(-20, 40, 40, 74), Rect2(-80, 108, 160, 94), Rect2(-98, 168, 36, 34), Rect2(64, 172, 112, 106)]
	zone("The Sunken Gate", Vector3(-60, -20, -10), Vector3(60, 120, 110), "zone.drowned.gate")
	zone("The Veiled District", Vector3(-84, -20, 110), Vector3(84, 120, 203), "zone.drowned.district")
	zone("The Sunken Cathedral", Vector3(-176, -20, 172), Vector3(-90, 120, 266), "zone.drowned.cathedral")
	zone("The Abyssal Gardens", Vector3(74, -20, 172), Vector3(180, 120, 282), "zone.drowned.gardens")
	zone("The Tidebreaker Aqueduct", Vector3(-60, -20, 203), Vector3(74, 120, 314), "zone.drowned.aqueduct")
	zone("The Abyssal Palace", Vector3(-50, -20, 314), Vector3(50, 120, 402), "zone.drowned.palace")
	zone("The Pearl Court", Vector3(-40, -20, 402), Vector3(40, 120, 463), "zone.drowned.court")
	zone("The Last Beach", Vector3(-60, -20, 463), Vector3(60, 120, 520), "zone.drowned.beach")
	_motes = GPUParticles3D.new()
	_motes.amount = 120
	_motes.lifetime = 8.0
	_motes.preprocess = 6.0
	_motes.visibility_aabb = AABB(Vector3(-20, -12, -20), Vector3(40, 24, 40))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(17, 8, 17)
	pm.direction = Vector3(0.3, 0.6, 0.2)
	pm.initial_velocity_min = 0.05
	pm.initial_velocity_max = 0.35
	pm.gravity = Vector3.ZERO
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.4
	pm.scale_min = 0.4
	pm.scale_max = 1.3
	pm.color = Color(0.85, 0.95, 0.85)
	_motes.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.03, 0.03)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA      # never a pane against the lens
	qm.distance_fade_min_distance = 0.7
	qm.distance_fade_max_distance = 2.2
	qm.vertex_color_use_as_albedo = true
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.albedo_color = Color(1, 1, 0.9, 0.55)
	q.material = qm
	_motes.draw_pass_1 = q
	add_child(_motes)

# ------------------------------------------------------------------ the tide
func low() -> bool: return tide < 0.5

## Any tide bell. The sea takes a little while to do as it is told.
func ring_tide(secs := 7.0) -> void:
	set_tide(not ebb, secs)

func set_tide(down: bool, secs := 7.0) -> void:
	if down == ebb and not water.moving("sea"):
		return
	ebb = down
	if down:
		GameState.set_flag("tide.low")
	else:
		GameState.flags.erase("tide.low")
	water.to("sea", LOW if down else HIGH, secs)
	if secs > 0.5:
		game.play_rumble()
		game.show_toast("The bell goes on ringing under the ground. The sea draws back from the streets." if down else "The sea comes home, and brings its lights with it.", Color("#a8dcd8"), 4.5)

## A bell on its frame, and what it does.
func tide_bell(parent: Node, pos: Vector3, yaw: float, id: String) -> void:
	art.piece(parent, "bellframe", pos, yaw)
	art.light(parent, pos + Vector3(0, 3.2, 0), Color("#8fe0d4"), 0.7, 6.0, 50.0)
	interact(parent, pos + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, 0, -1.4), "Ring", "the tide bell", func(_gm):
		toll(pos)
		ring_tide(), {"id": "tide:" + id, "radius": 2.8, "color": Color("#a8e8dc"), "condition": func(): return not water.moving("sea"), "blocked": "The sea is still answering the last one."})

func toll(pos: Vector3, pitch := 0.42) -> void:
	game.combat.sfx("parry", pos + Vector3.UP * 3.0, 5.0, pitch)
	game.combat.sfx("hit_metal_heavy", pos + Vector3.UP * 3.0, 0.0, pitch)
	game.combat.fx.ring(pos + Vector3.UP * 0.1, 9.0, Color(0.66, 0.92, 0.88, 0.8), 1.4)

func mood_at(p: Vector3) -> Dictionary:
	var m := super.mood_at(p).duplicate()
	if tide < 0.99 and p.z < Z0 + 330:      # with the water gone the light goes out of the place
		var k := 1.0 - tide
		m["ambient"] = (m["ambient"] as Color).lerp(Color("#6a7474"), k * 0.7)
		m["fog"] = (m["fog"] as Color).lerp(Color("#66706c"), k * 0.8)
		m["sun_energy"] = lerpf(m["sun_energy"], float(m["sun_energy"]) * 0.45, k)
		m["sat"] = lerpf(m["sat"], 0.66, k)
		m["density"] = lerpf(m["density"], 0.013, k)
	return m

func tick(delta: float) -> void:
	tide = clampf((water.level("sea") - LOW) / (HIGH - LOW), 0.0, 1.0)
	if low() != _was_low:
		_was_low = low()
		for loc in locations:
			if loc.has_method("on_tide"):
				loc.on_tide(_was_low)
	var lv: float = water.level("sea")
	if absf(lv - _wet) > 0.02:      # the walls and the shore are dark as far up as the water stands
		_wet = lv
		ground.set_shader_parameter("level", lv)
		(art.m("crag") as ShaderMaterial).set_shader_parameter("level", lv)
		for m in Mats.stones:
			m.set_shader_parameter("level", lv)
	if not _netted and not OS.get_cmdline_user_args().has("--old-water"):      # the light it throws on its own floor
		_netted = true
		for m in Mats.stones + [ground]:
			m.set_shader_parameter("waves", load("res://assets/textures/water/waves.png"))
			m.set_shader_parameter("net", 1.6)
			m.set_shader_parameter("dry_box", Vector4(-143, -117, Z0 + 198, Z0 + 249))
			m.set_shader_parameter("dry_disc", Vector3(0, Z0 + 432.0, 31.0))
	super.tick(delta)
	if game.camera != null:
		_motes.global_position = game.camera.global_position
	# the drowned guard stands where the sea leaves it
	if game.combat_dir != null:
		for f in game.combat_dir.foes:
			if f.type_id == "drowned_guard" and f.alive() and is_instance_valid(f.body):
				f.held = low() and water.surface(f.body.global_position) < f.body.global_position.y - 0.7

## Low water can leave him under the quays with nothing to climb; high water never does. After a while he works his way back round.
var _below := 0.0
const DEEP := [Rect2(-20, 60, 40, 54), Rect2(-42, 108, 20, 92), Rect2(26, 108, 20, 92), Rect2(-70, 144, 140, 16), Rect2(-143, 196, 26, 54)]
func _catch() -> void:
	var pl: CharacterBody3D = game.player
	if not is_instance_valid(pl) or game.motion_lock or game.player_dead:
		return
	var p := pl.global_position
	var q := Vector2(p.x, p.z - Z0)
	if p.y > 11.5 or DEEP.any(func(e): return (e as Rect2).has_point(q)):
		_below = 0.0
		if pl.is_on_floor() and p.y > 11.5 and not water.swim:
			_safe = p
		return
	if not low() or water.moving("sea"):
		_below = 0.0
		return
	_below += get_physics_process_delta_time() if Engine.is_in_physics_frame() else get_process_delta_time()
	if _below < 9.0 or _safe == Vector3.INF:
		return
	_below = 0.0
	water.leave()
	game._place_player(_safe + Vector3.UP * 0.3, pl.rotation.y)
	game.last_safe_pos = _safe
	game.show_toast("The water is too low to climb out of here. You work your way back round to the steps.")

func swimming() -> bool: return water.swim

func squads() -> Dictionary:
	return preload("res://scripts/world/drowned/foes.gd").squads(self)

func encounters() -> Dictionary:
	return {"sovereign": {"name": "MARIS, THE DROWNED SOVEREIGN", "kind": "sovereign", "spawn": at(0, 13.6, 444), "center": at(0, 13.6, 432), "radius": 0.0, "leash": 90.0, "health": 4300.0, "flag": "boss.sovereign.defeated", "manual": true, "floor_y": 13.6, "xp": 700}}
