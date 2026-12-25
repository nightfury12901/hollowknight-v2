extends "res://scripts/world/sanctuary/sanctuary_region.gd"
## Vareth, the Kingdom Reclaimed: built in the same world as the Last Sanctuary, west of x -131.
## Reuses the Sanctuary region's helpers (interactables, records, doors, waystones, ladders, NPC
## figures, zones) with its own terrain, kit palette, moods, locations and map edges.

const VarethTerrain := preload("res://scripts/world/vareth/vareth_terrain.gd")
const VKit := preload("res://scripts/world/vareth/vareth_kit.gd")
const VARETH_LOCATIONS := [
	"res://scripts/world/vareth/locations/gorge.gd",
	"res://scripts/world/vareth/locations/approach.gd",
	"res://scripts/world/vareth/locations/canopy.gd",
	"res://scripts/world/vareth/locations/borrowed_light.gd",
	"res://scripts/world/vareth/locations/river.gd",
	"res://scripts/world/vareth/locations/hollow_roots.gd",
	"res://scripts/world/vareth/locations/aqueduct.gd",
	"res://scripts/world/vareth/locations/hearthward.gd",
	"res://scripts/world/vareth/locations/grove.gd",
	"res://scripts/world/vareth/locations/sanctum.gd",
	"res://scripts/world/vareth/locations/river_road.gd",
	"res://scripts/world/vareth/locations/life.gd",
	"res://scripts/world/vareth/locations/landmarks.gd",
	"res://scripts/world/vareth/locations/civilisation.gd",
	"res://scripts/world/vareth/locations/completion.gd",
	"res://scripts/world/vareth/locations/hero.gd",
	"res://scripts/world/vareth/locations/city.gd",
]

var terrain: VarethTerrain
var vkit  # VKit: Vareth props (trees, roots, water, timber) on top of the shared Kit
var region_visible := true

func _ready() -> void:
	# Locations shape the terrain first (levelled plazas, cut entrances), then it is built once.
	for path in VARETH_LOCATIONS:
		if not ResourceLoader.exists(path):
			continue
		var script := load(path) as GDScript
		var loc: Node3D = script.new()
		loc.name = path.get_file().get_basename().capitalize().replace(" ", "")
		loc.set("r", self)
		loc.set("k", kit)
		loc.set("g", game)
		loc.set("v", vkit)
		add_child(loc)
		locations.append(loc)
		if loc.has_method("shape_terrain"):
			loc.call("shape_terrain", terrain)
	terrain.build(vkit.ground_material())
	vkit.build_water(terrain)
	for loc in locations:
		loc.call("build")
	vkit.finish()
	_build_map_edges()
	print("VARETH_REGION locations=", locations.size(), " zones=", zones.size(), " lights=", kit.light_count, " instances=", vkit.instance_count)

## Called by the game before add_child: terrain and kits must exist before _ready.
func prepare(game_node: Node, kit_script) -> void:
	game = game_node
	terrain = VarethTerrain.new()
	terrain.name = "VarethTerrain"
	add_child(terrain)
	kit = kit_script.new(terrain)
	kit.art_theme = "vareth"
	vkit = VKit.new(self, kit, terrain)

## Moods: deep emerald forest, warm canopy gold, wet violet shadow; each place its own identity.
const V_MOODS := {
	"The Root-Cut Gorge: Lower Falls": {"ambient": Color("#76847e"), "energy": 1.3, "fog": Color("#2a3836"), "sun": Color("#ffd9a0"), "sun_energy": 1.4},
	"The Verdant Approach": {"ambient": Color("#7a937f"), "energy": 1.4, "fog": Color("#34493f"), "sun": Color("#ffe1a8"), "sun_energy": 1.6},
	"The Whispering Canopy": {"ambient": Color("#71897a"), "energy": 1.35, "fog": Color("#2b4038"), "sun": Color("#ffd890"), "sun_energy": 1.5},
	"The River of Returning": {"ambient": Color("#6e8a8a"), "energy": 1.3, "fog": Color("#26393a"), "sun": Color("#ffe6b8"), "sun_energy": 1.6},
	"The Hollow Roots": {"ambient": Color("#6a6458"), "energy": 1.25, "fog": Color("#15140f"), "sun": Color("#000000"), "sun_energy": 0.0},
	"The Overgrown Aqueduct": {"ambient": Color("#7a8e88"), "energy": 1.3, "fog": Color("#30443e"), "sun": Color("#ffdca0"), "sun_energy": 1.6},
	"Hearthward": {"ambient": Color("#8a8874"), "energy": 1.3, "fog": Color("#34392e"), "sun": Color("#ffcc88"), "sun_energy": 1.4},
	"The Forgotten Grove": {"ambient": Color("#5e746c"), "energy": 1.05, "fog": Color("#283832"), "sun": Color("#e8e0c8"), "sun_energy": 1.1},
	"The Rootbound Sanctum": {"ambient": Color("#5e6a64"), "energy": 1.3, "fog": Color("#111814"), "sun": Color("#000000"), "sun_energy": 0.0},
	"The Forgotten Archives": {"ambient": Color("#7a6a52"), "energy": 1.3, "fog": Color("#1a1610"), "sun": Color("#000000"), "sun_energy": 0.0},
	"The Heartwood Descent": {"ambient": Color("#5a4a6a"), "energy": 1.2, "fog": Color("#160f1c"), "sun": Color("#000000"), "sun_energy": 0.0},
	"The Heartwood Basin": {"ambient": Color("#5c5a6e"), "energy": 1.15, "fog": Color("#1c1826"), "sun": Color("#e8c890"), "sun_energy": 1.0},
	"The River Road": {"ambient": Color("#6e8688"), "energy": 1.25, "fog": Color("#263638"), "sun": Color("#ffe0b0"), "sun_energy": 1.4},
}

## The painted look's forest light: brighter air and sun, each place still its own.
const V_MOODS_GOLD := {
	"The Root-Cut Gorge: Lower Falls": {"ambient": Color("#a3b8b2"), "energy": 1.05, "fog": Color("#a9bdb4"), "sun": Color("#ffe0a8"), "sun_energy": 2.6},
	"The Verdant Approach": {"ambient": Color("#93a3a8"), "energy": 0.85, "fog": Color("#7e98a0"), "sun": Color("#ffdaa0"), "sun_energy": 2.6},
	"The Whispering Canopy": {"ambient": Color("#8ba09c"), "energy": 0.78, "fog": Color("#587c7a"), "sun": Color("#ffdc98"), "sun_energy": 2.7},
	"The River of Returning": {"ambient": Color("#a4bcbc"), "energy": 0.9, "fog": Color("#84a8a4"), "sun": Color("#ffe6b4"), "sun_energy": 3.1},
	"The Hollow Roots": {"ambient": Color("#7c8878"), "energy": 0.9, "under": 1.15, "fog": Color("#1d1a12"), "sun": Color("#000000"), "sun_energy": 0.0},
	"The Overgrown Aqueduct": {"ambient": Color("#94a6ae"), "energy": 0.86, "fog": Color("#84a0ae"), "sun": Color("#ffe0ac"), "sun_energy": 2.6},
	"Hearthward": {"ambient": Color("#9a9c9c"), "energy": 0.82, "fog": Color("#8a949a"), "sun": Color("#ffc684"), "sun_energy": 2.6},
	"The Forgotten Grove": {"ambient": Color("#8a9ba6"), "energy": 0.82, "fog": Color("#66858e"), "sun": Color("#e6eacb"), "sun_energy": 2.3},
	"The Forgotten Archives": {"ambient": Color("#80746a"), "energy": 0.85, "under": 1.1, "fog": Color("#1a1610"), "sun": Color("#000000"), "sun_energy": 0.0},
	"The Heartwood Descent": {"ambient": Color("#6f6a80"), "energy": 0.9, "under": 1.15, "fog": Color("#18141c"), "sun": Color("#000000"), "sun_energy": 0.0},
	"The Rootbound Sanctum": {"ambient": Color("#8a9088"), "energy": 0.9, "under": 1.1, "fog": Color("#17211a"), "sun": Color("#000000"), "sun_energy": 0.0},
	"The Heartwood Basin": {"ambient": Color("#7c8482"), "energy": 1.15, "fog": Color("#3c423e"), "sun": Color("#f0c88a"), "sun_energy": 1.7},
	"The River Road": {"ambient": Color("#a0b6b2"), "energy": 0.9, "fog": Color("#84a49a"), "sun": Color("#ffe2ac"), "sun_energy": 3.0},
}

## Canopy Deep: under the oldest crowns the sun hardly lands; blue-green shade, a few hard shafts.
const DEEP := {"ambient": Color("#7f9d9a"), "energy": 0.72, "fog": Color("#3f665f"), "sun": Color("#e6e2a0"), "sun_energy": 2.0}

func mood_at(p: Vector3) -> Dictionary:
	if VKit.VarethArt.on() and p.z < -126.0 and p.z > -172.0 and p.x > -266.0 and p.x < -196.0 and p.y > -9.0:
		return DEEP
	var m := _mood_legacy(p)
	if VKit.VarethArt.on():
		for key in V_MOODS:
			if is_same(V_MOODS[key], m):
				return V_MOODS_GOLD.get(key, m)
	return m

func _mood_legacy(p: Vector3) -> Dictionary:
	var best: Dictionary = {}
	var best_vol := INF
	for z in zones:
		var box: AABB = z["aabb"]
		var zn := String(z["name"])
		if box.has_point(p) and box.get_volume() < best_vol:
			var base: String = zn.get_slice(" / ", 0)
			if V_MOODS.has(zn) or V_MOODS.has(base):
				best_vol = box.get_volume()
				best = V_MOODS.get(zn, V_MOODS.get(base))
	if best.is_empty():
		best = V_MOODS["The Verdant Approach"]
	return best

func tick(delta: float) -> void:
	if not region_visible:
		return
	for loc in locations:
		if loc.has_method("tick"):
			loc.tick(delta)
	vkit.tick(delta)

func set_region_visible(on: bool) -> void:
	if region_visible == on:
		return
	region_visible = on
	for loc in locations:
		if loc.has_method("on_region_visible"):
			loc.on_region_visible(on)
	for c in get_children():
		if c is Node3D and c != terrain:
			(c as Node3D).visible = on
	if terrain.mesh_instance != null:
		terrain.mesh_instance.visible = on
	for w in terrain.water_nodes:
		(w as Node3D).visible = on

func _build_map_edges() -> void:
	var h := 400.0
	var cx := (VarethTerrain.X0 + VarethTerrain.X1) * 0.5
	var w := VarethTerrain.X1 - VarethTerrain.X0
	kit.collider(self, Vector3(4.0, h, VarethTerrain.Z1 - VarethTerrain.Z0 + 10.0), Vector3(VarethTerrain.X0 + 2.0, 50.0, 0.0))
	kit.collider(self, Vector3(w + 10.0, h, 4.0), Vector3(cx, 50.0, VarethTerrain.Z0 + 2.0))
	kit.collider(self, Vector3(w + 10.0, h, 4.0), Vector3(cx, 50.0, VarethTerrain.Z1 - 2.0))
