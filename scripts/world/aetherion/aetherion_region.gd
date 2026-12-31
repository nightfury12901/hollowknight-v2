extends "res://scripts/world/sanctuary/sanctuary_region.gd"
## Aetherion, the fallen sky-city: the eastern escarpment above the Sanctuary, built in the same world
## (x 100..612). Reuses the Sanctuary region's helpers with its own terrain, kit, moods and places.
## `--no-aetherion` leaves the region out (rollback path).

const Terrain := preload("res://scripts/world/aetherion/aetherion_terrain.gd")
const Art := preload("res://scripts/world/aetherion/aetherion_art.gd")
const PLACES := ["approach", "cloudfall", "orison", "observatory", "suspended", "aqueduct", "sanctum", "arena", "depths", "scenery", "people", "weather"]
const CLOUD_Y := 30.0

var terrain: Terrain
var art: Art
var region_visible := true
var clouds: Array[ShaderMaterial] = []
var _cloud_nodes: Array[Node3D] = []
var _safe := Vector3.INF
var _landmarks: Node3D

static func wanted() -> bool:
	return not OS.get_cmdline_user_args().has("--no-aetherion") and ResourceLoader.exists("res://assets/environments/aetherion/ae_gate.glb")

func prepare(game_node: Node, kit_script) -> void:
	game = game_node
	terrain = Terrain.new()
	terrain.name = "AetherionTerrain"
	add_child(terrain)
	kit = kit_script.new(terrain)
	kit.art_theme = "sanctuary"
	art = Art.new(self, kit)

func _ready() -> void:
	terrain.build(Art.ground())
	_clouds()
	for id in PLACES:
		var path := "res://scripts/world/aetherion/locations/" + String(id) + ".gd"
		if not ResourceLoader.exists(path):
			continue
		var loc: Node3D = (load(path) as GDScript).new()
		loc.name = String(id).capitalize()
		for e in [["r", self], ["k", kit], ["g", game], ["a", art]]:
			loc.set(e[0], e[1])
		add_child(loc)
		locations.append(loc)
	for loc in locations:
		loc.call("build")
	_build_map_edges()
	var growth := preload("res://scripts/world/aetherion/aetherion_growth.gd").new()
	growth.name = "Growth"
	add_child(growth)
	growth.start(terrain)
	refresh_from_state()
	print("AETHERION_REGION places=", locations.size(), " pieces=", art.pieces, " zones=", zones.size(), " lights=", kit.light_count)

# ------------------------------------------------------------------ light and air of each place
const A_MOODS := {
	"The Ascendant Approach": {"ambient": Color("#a3b2ca"), "energy": 0.92, "fog": Color("#7f9bc9"), "sun": Color("#ffe6c8"), "sun_energy": 3.3},
	"Cloudfall Expanse": {"ambient": Color("#a6bdd2"), "energy": 0.95, "fog": Color("#7fa0cf"), "sun": Color("#ffecd4"), "sun_energy": 3.3},
	"Orison": {"ambient": Color("#aab2c4"), "energy": 0.92, "fog": Color("#86a0ca"), "sun": Color("#ffe4c4"), "sun_energy": 3.4},
	"The Celestial Observatory": {"ambient": Color("#9aa8c8"), "energy": 0.88, "fog": Color("#7f99c9"), "sun": Color("#ffe9cf"), "sun_energy": 3.2},
	"The Great Orrery": {"ambient": Color("#7383ac"), "energy": 0.62, "fog": Color("#39455f"), "sun": Color("#ffe0b0"), "sun_energy": 1.6, "under": 1.0},
	"The Orrery Works": {"ambient": Color("#7a7894"), "energy": 0.8, "fog": Color("#191a26"), "sun": Color("#000000"), "sun_energy": 0.0, "under": 1.0},
	"The Suspended District": {"ambient": Color("#9fb4d0"), "energy": 0.92, "fog": Color("#7f9ecf"), "sun": Color("#ffe8cc"), "sun_energy": 3.2},
	"The Crown Aqueduct": {"ambient": Color("#9db9c6"), "energy": 0.9, "fog": Color("#80a2c8"), "sun": Color("#ffead0"), "sun_energy": 3.1},
	"The Maintenance Gallery": {"ambient": Color("#6f8a94"), "energy": 0.85, "fog": Color("#10191c"), "sun": Color("#000000"), "sun_energy": 0.0, "under": 1.0},
	"The Hidden Cistern": {"ambient": Color("#6f94a4"), "energy": 0.85, "fog": Color("#10191c"), "sun": Color("#000000"), "sun_energy": 0.0, "under": 1.0},
	"The Sanctum Forecourt": {"ambient": Color("#9aa2bc"), "energy": 0.86, "fog": Color("#7f90bd"), "sun": Color("#ffdcb4"), "sun_energy": 3.0},
	"The Astral Sanctum": {"ambient": Color("#7a7f9e"), "energy": 0.72, "fog": Color("#1a1c2a"), "sun": Color("#000000"), "sun_energy": 0.0, "under": 1.0},
	"The Crown Engine": {"ambient": Color("#707cae"), "energy": 0.68, "fog": Color("#151a2c"), "sun": Color("#000000"), "sun_energy": 0.0, "under": 1.0},
	"The Astral Crown": {"ambient": Color("#8f8fb8"), "energy": 0.8, "fog": Color("#7f84ba"), "sun": Color("#ffc78e"), "sun_energy": 3.1},
	"The Silverspine Head": {"ambient": Color("#8c94ac"), "energy": 0.84, "fog": Color("#8595b8"), "sun": Color("#ffd8aa"), "sun_energy": 2.8},
}

## The sky over the Crown while the Warden's fight has it awake (locations/arena.gd).
var crown_power := 0.0
const RUPTURE := {"ambient": Color("#6b72c4"), "energy": 0.70, "fog": Color("#3b3d86"), "sun": Color("#b4c0ff"), "sun_energy": 2.3}

func mood_at(p: Vector3) -> Dictionary:
	var best: Dictionary = A_MOODS["Cloudfall Expanse"]
	var vol := INF
	for z in zones:
		var b: AABB = z["aabb"]
		if b.has_point(p) and b.get_volume() < vol and A_MOODS.has(String(z["name"])):
			vol = b.get_volume()
			best = A_MOODS[String(z["name"])]
	if crown_power > 0.3 and best == A_MOODS["The Astral Crown"]:
		var w := smoothstep(0.3, 1.0, crown_power)
		var m := best.duplicate()
		for key in RUPTURE:
			m[key] = lerp(best[key], RUPTURE[key], w)
		return m
	return best

# ------------------------------------------------------------------ the cloud sea
var banks: Array = []         # the towers' materials (boss_mood.gd darkens them)
func _clouds() -> void:
	for i in range(2):
		var pm := PlaneMesh.new()
		pm.size = Vector2(3200, 3200)
		pm.subdivide_width = 159
		pm.subdivide_depth = 159
		var mi := MeshInstance3D.new()
		mi.name = "CloudSea%d" % i
		mi.mesh = pm
		mi.position = Vector3(560, CLOUD_Y + 3.4 * i, 0)
		var m: ShaderMaterial = Art._surf("cloud_sea", {"layer": float(i)})
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mi.sorting_offset = -400.0 + i
		mi.set_meta("no_grain", true)
		add_child(mi)
		clouds.append(m)

	for i in range(2):       # cloud towers on the horizon, the nearer ring lower
		var cm := CylinderMesh.new()
		cm.top_radius = 1500.0 - 350.0 * i
		cm.bottom_radius = cm.top_radius
		cm.height = 620.0 - 240.0 * i
		cm.radial_segments = 64
		cm.rings = 1
		cm.cap_top = false
		cm.cap_bottom = false
		var bank := MeshInstance3D.new()
		bank.name = "CloudBank%d" % i
		bank.mesh = cm
		bank.position = Vector3(380, CLOUD_Y + 60.0, 0)
		bank.material_override = Art._surf("cloud_bank", {"seed": 5.0 + 13.0 * i, "rise": 1.0 - 0.42 * i})
		bank.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bank.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		bank.sorting_offset = -900.0 + i * 100.0
		bank.set_meta("no_grain", true)
		add_child(bank)
		banks.append(bank.material_override)

## The Sanctuary is hidden once Kael is well inside Aetherion; cloud then lies where it stood.
func set_west_open(on: bool) -> void:
	for m in clouds:
		m.set_shader_parameter("west", 1.0 if on else 0.0)

func set_region_visible(on: bool) -> void:
	if region_visible == on:
		return
	region_visible = on
	visible = on

# ------------------------------------------------------------------ every frame
func tick(delta: float) -> void:
	if not region_visible:
		return
	for loc in locations:
		if loc.has_method("tick"):
			loc.tick(delta)
	_catch_falls()

## Nobody dies of a fall here and nobody is left on a ledge: dropping into the cloud, or landing on rock
## with no way back up, sets Kael on the last ground he could walk from.
func _catch_falls() -> void:
	var pl: CharacterBody3D = game.player
	if not is_instance_valid(pl) or game.motion_lock:
		return
	var p := pl.global_position
	if p.x < 137.0:
		return
	var feet := p.y - 0.9
	if pl.is_on_floor():
		var on_rock := absf(feet - terrain.height_at(p.x, p.z)) < 1.2
		if feet > CLOUD_Y + 6.0 and (not on_rock or terrain.returns(p.x, p.z)):
			_safe = p
			return
		if not on_rock:
			return
	elif p.y > CLOUD_Y + 1.0:
		return
	if _safe == Vector3.INF:
		_safe = Vector3(150, 53, -4)
	game._place_player(_safe + Vector3.UP * 0.4, pl.rotation.y)
	game.last_safe_pos = _safe
	game.show_toast("The cloud takes you, and gives you back." if p.y < CLOUD_Y + 8.0 else "No way up from there. You find the ledge you fell from.")

func _build_map_edges() -> void:
	for e in [[Vector3(4, 500, 430), Vector3(610, 100, 0)], [Vector3(490, 500, 4), Vector3(368, 100, -208)], [Vector3(490, 500, 4), Vector3(368, 100, 208)]]:
		kit.collider(self, e[0], e[1])
	# West edge: only the causeway leads back.
	kit.collider(self, Vector3(3, 500, 199), Vector3(136.5, 100, -109.5))
	kit.collider(self, Vector3(3, 500, 207), Vector3(136.5, 100, 105.5))
