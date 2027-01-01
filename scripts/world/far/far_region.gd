extends "res://scripts/world/sanctuary/sanctuary_region.gd"
## A region that is not next door: Ashen Reach and the Drowned Kingdom. They lie far to the south of the valley in the same world
## (each at its own z) and are only built when somebody goes there (sanctuary_game.gd, open_far). While Kael is in one,
## the three old regions are hidden. A land script says what is different: ID, TITLE, Z0, PLACES, looks(), encounters(), squads().

const Terrain := preload("res://scripts/world/far/far_terrain.gd")
const Art := preload("res://scripts/world/far/far_art.gd")
const Mats := preload("res://scripts/world/far/far_mats.gd")

var ID := ""
var TITLE := ""
var Z0 := 700
var PLACES := []
var DIR := ""
var terrain: Terrain
var art: Art
var ground: ShaderMaterial
var start := Vector3.ZERO        # where the road comes in
var start_yaw := PI
var _safe := Vector3.INF

func prepare(game_node: Node, kit_script) -> void:
	game = game_node
	terrain = Terrain.new(ID, Z0)
	terrain.name = "Terrain"
	add_child(terrain)
	kit = kit_script.new(terrain)
	kit.art_theme = "sanctuary"
	art = Art.new(self, kit)
	art.setup(ID)

func _ready() -> void:
	ground = Mats.land_ground(ID)
	terrain.build(ground)
	first()
	for id in PLACES:
		var loc: Node3D = (load(DIR + String(id) + ".gd") as GDScript).new()
		loc.name = String(id).capitalize()
		for e in [["r", self], ["k", kit], ["g", game], ["a", art]]:
			loc.set(e[0], e[1])
		add_child(loc)
		locations.append(loc)
	for loc in locations:
		loc.call("build")
	for e in [[Vector3(4, 500, 520), Vector3(-196, 100, Z0 + 260)], [Vector3(4, 500, 520), Vector3(196, 100, Z0 + 260)], [Vector3(400, 500, 4), Vector3(0, 100, Z0 + 3)], [Vector3(400, 500, 4), Vector3(0, 100, Z0 + 517)]]:
		kit.collider(self, e[0], e[1])
	print("FAR_REGION ", ID, " places=", locations.size(), " pieces=", art.pieces, " zones=", zones.size(), " lights=", kit.light_count)

## The waystones are the Order's, but cut from whatever stone the place had.
func waystone(parent: Node, pos: Vector3, yaw: float, label: String) -> Node3D:
	var h := super.waystone(parent, pos, yaw, label)
	if Mats.old():
		return h
	for n in h.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var sm := mi.mesh.surface_get_material(i)
			var id := String(sm.resource_name) if sm != null else ""
			if id != "" and mi.material_override == null:
				mi.set_surface_override_material(i, art.m("bronze" if id.contains("gold") or id.contains("bronze") else "cut"))
	return h

func record(parent: Node, pos: Vector3, lore_id: String, style: String = "lectern", yaw: float = 0.0, verb: String = "Read") -> Interactable:
	if style != "stone" or Mats.old():
		return super.record(parent, pos, lore_id, style, yaw, verb)
	var h: Node3D = art.holder(parent, "", pos, yaw)      # a slab of the place's own stone, set up on a foot
	art.block(h, Vector3.ZERO, Vector3(1.15, 0.22, 0.62), "ae_ashlar_dark")
	var s := kit.box(h, Vector3(0.86, 1.45, 0.24), Vector3(0, 0.90, 0), art.m("cut"), true, Vector3(-3.0, 0, 1.5)) as Node3D
	for i in 6:
		kit.box(s, Vector3([0.56, 0.62, 0.44, 0.60, 0.52, 0.30][i], 0.030, 0.012), Vector3(-0.02 * (i % 2), 0.46 - 0.15 * i, 0.121), art.m("bronze"), false)
		kit.box(s, Vector3([0.56, 0.62, 0.44, 0.60, 0.52, 0.30][i], 0.030, 0.012), Vector3(0.02 * (i % 2), 0.46 - 0.15 * i, -0.121), art.m("bronze"), false)
	return super.record(parent, pos, lore_id, "mural", yaw, verb)

func first() -> void: pass          # before the places are built
func encounters() -> Dictionary: return {}
func squads() -> Dictionary: return {}

## Local point to world point: the layout is written from the region's own north edge.
func at(x: float, y: float, z: float) -> Vector3:
	return Vector3(x, y, z + Z0)

## On the ground there, `up` above it.
func on(x: float, z: float, up := 0.0) -> Vector3:
	return Vector3(x, terrain.height_at(x, z + Z0) + up, z + Z0)

func zone(title: String, from: Vector3, to: Vector3, flag := "") -> void:
	add_zone(title, from + Vector3(0, 0, Z0), to + Vector3(0, 0, Z0), flag)

# ------------------------------------------------------------------ light
## Per place: ambient, energy, fog, sun, sun_energy, density, exposure, sat, under.
var looks := {}
var base := {}
func mood_at(p: Vector3) -> Dictionary:
	var best: Dictionary = base
	var vol := INF
	for z in zones:
		var b: AABB = z["aabb"]
		if b.has_point(p) and b.get_volume() < vol and looks.has(String(z["name"])):
			vol = b.get_volume()
			best = looks[String(z["name"])]
	if best == base:
		return best
	var m := base.duplicate()
	m.merge(best, true)
	return m

func sky(_m: ShaderMaterial) -> void: pass

func _exit_tree() -> void:
	if game != null and game.world_env != null: game.world_env.fog_mode = Environment.FOG_MODE_EXPONENTIAL

## Set outright: nothing of the old regions' light is left in here.
var _now := {}
func light(delta: float, p: Vector3) -> void:
	var env: Environment = game.world_env
	var sun: DirectionalLight3D = game.moonlight
	if env == null or sun == null:
		return
	var m := mood_at(p)
	var u: float = game.underground_mix
	var k := 1.0 - exp(-delta * 2.2) if delta < 0.5 and not _now.is_empty() else 1.0
	for key in ["ambient", "fog", "sun", "energy", "sun_energy", "density", "exposure", "sat", "height", "hdens", "near", "far", "most"]:
		if not m.has(key): continue
		_now[key] = lerp(_now[key], m[key], k) if _now.has(key) else m[key]
	sun.rotation_degrees = base["dir"]
	sun.light_color = _now["sun"]
	sun.light_energy = float(_now["sun_energy"]) * (1.0 - u)
	sun.shadow_enabled = u < 0.5 and float(_now["sun_energy"]) > 0.05
	env.ambient_light_color = _now["ambient"]
	env.ambient_light_energy = _now["energy"]
	env.fog_light_color = _now["fog"]
	var clear: bool = m.has("most") and not OS.get_cmdline_user_args().has("--old-fog")
	var kind := Environment.FOG_MODE_DEPTH if clear else Environment.FOG_MODE_EXPONENTIAL
	if env.fog_mode != kind:
		env.fog_mode = kind      # this sets the density too, so it comes first
	env.fog_density = _now["density"]
	env.fog_height = _now["height"]
	env.fog_height_density = _now["hdens"]
	env.fog_aerial_perspective = 0.35
	if clear:      # nothing up close, and never more than `most`, however far off: haze gives distance, it must not hide what is there
		env.fog_depth_begin = _now["near"]
		env.fog_depth_end = _now["far"]
		env.fog_depth_curve = 0.9
		env.fog_density = _now["most"]
	env.tonemap_exposure = _now["exposure"]
	env.adjustment_saturation = _now["sat"]
	env.adjustment_contrast = 1.10
	env.adjustment_color_correction = null
	env.sdfgi_enabled = false
	if env.volumetric_fog_enabled:
		env.volumetric_fog_density = float(_now["density"]) * (0.25 if clear else 0.6)
		env.volumetric_fog_albedo = _now["fog"]
	if game.sky_fill != null:
		game.sky_fill.light_color = _now["ambient"]
		game.sky_fill.light_energy = 0.22 * (1.0 - u)
	if game.dawn_rim != null:
		game.dawn_rim.light_energy = 0.0

# ------------------------------------------------------------------ every frame
func tick(delta: float) -> void:
	for loc in locations:
		if loc.has_method("tick"):
			loc.tick(delta)
	_catch()

func steady(_p: Vector3) -> bool: return true        # is this ground that will still be here
func danger(_p: Vector3) -> String: return ""        # what takes him, if something here does

## Out of reach of any path, or taken by what flows here: back on the last ground he could walk from.
func _catch() -> void:
	var pl: CharacterBody3D = game.player
	if not is_instance_valid(pl) or game.motion_lock or game.player_dead:
		return
	var p := pl.global_position
	var why := danger(p)
	if why == "" and pl.is_on_floor():
		var on_rock := p.y > -20.0 and absf(p.y - 0.9 - terrain.height_at(p.x, p.z)) < 1.2
		if not on_rock or terrain.returns(p.x, p.z):
			if pl.is_on_floor() and steady(p):      # never the air he is falling through
				_safe = p
			return
		why = "No way up from there. You find the ledge you fell from."
	if why == "":
		return
	if _safe == Vector3.INF:
		_safe = start
	game._place_player(_safe + Vector3.UP * 0.3, pl.rotation.y)
	game.last_safe_pos = _safe
	game.show_toast(why)
