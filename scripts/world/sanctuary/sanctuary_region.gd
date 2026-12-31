extends Node3D
## The Last Sanctuary region: owns the location builders, named zones, shared construction helpers
## (interactables, doors, waystones, NPC figures, record lecterns) and the future-route stubs.
##
## Coordinates are Godot world space: +X east, -Z north, Y up. The valley floor sits near y = 0;
## the Sunken Archive and Guardian's Sanctum are built beneath it (floor y = -22 / -24).

const CourtyardArt := preload("res://scripts/world/sanctuary/courtyard_art.gd")
const ToneSynth := preload("res://scripts/world/sanctuary/tone_synth.gd")

const LOCATIONS := [
	"res://scripts/world/sanctuary/locations/approach.gd",
	"res://scripts/world/sanctuary/locations/courtyard.gd",
	"res://scripts/world/sanctuary/locations/west.gd",
	"res://scripts/world/sanctuary/locations/east.gd",
	"res://scripts/world/sanctuary/locations/archive.gd",
	"res://scripts/world/sanctuary/locations/sanctum.gd",
	"res://scripts/world/sanctuary/locations/seventh.gd",
]

## Generated dressing (trees, rocks) is removed inside these Vector3(x, z, radius) circles so it
## never pierces authored architecture.
const CLEAR_ZONES := [
	Vector3(0.0, 14.0, 9.0),        # Seven-Blade monument
	Vector3(-48.0, 27.0, 19.0),     # Western Bastion
	Vector3(-96.0, -40.0, 12.0),    # Woodland shrine grove
	Vector3(-104.0, -5.0, 10.0),    # West Gate
	Vector3(-124.0, -13.0, 10.0),   # Vareth Waygate
	Vector3(46.0, -31.0, 14.0),     # Eastern Hospice
	Vector3(75.0, -12.0, 18.0),     # Frozen Aqueduct
	Vector3(101.0, -4.0, 8.0),      # Aetherion lift
	Vector3(91.0, -2.0, 9.0),       # the steps up to it
	Vector3(-14.0, -62.0, 7.0),     # Northern Watchtower
	Vector3(0.0, -112.0, 10.0),     # Broken Approach viaduct / waystone
	Vector3(1.5, -91.0, 12.0),      # Gate of Arrival
	Vector3(0.0, 97.0, 9.0),        # Archive door
	Vector3(66.0, 92.0, 7.0),       # Ashen road portal
	Vector3(0.0, 62.0, 11.0), Vector3(0.0, 74.0, 11.5), Vector3(0.0, 86.0, 11.0),   # Archive Court
	Vector3(46.0, -4.0, 9.0),       # Pilgrims' Round, east of the courtyard
	# Region pass 4: keep the scanned dressing off the new ruins.
	Vector3(-82.0, -17.0, 6.0), Vector3(-87.0, -24.0, 6.0), Vector3(-90.0, -53.0, 6.0),
	Vector3(-27.0, -66.0, 6.0), Vector3(-9.0, -77.0, 6.0), Vector3(14.0, -100.0, 6.0), Vector3(-14.0, -104.0, 8.0),
]

## Every connection out of the Sanctuary, with its physical location, gate and integration hook.
## Only the Vareth route is traversable in this build; the others are sealed in-world.
const FUTURE_ROUTES := {
	"vareth": {"target_region": "vareth", "via": "Ancient Way / root-cut gorge", "position": Vector3(-128.0, 0.0, -13.0), "gate_flag": "door.vareth_waygate.open", "status": "open after the Guardian's trial; region not built (transition stub)"},
	"frostbound": {"target_region": "frostbound", "via": "Dreadspire pass", "position": Vector3(-2.0, 0.0, -127.0), "gate_flag": "route.dreadspire.cleared", "status": "sealed by avalanche ice"},
	"aetherion": {"target_region": "aetherion", "via": "Silverspine aqueduct + counterweighted lift", "position": Vector3(101.0, 0.0, -4.0), "gate_flag": "route.aetherion_lift.counterweight", "status": "built; the lift runs once the counterweight core from Hearthward is fitted"},
	"ashen": {"target_region": "ashen_reach", "via": "southern vent road", "position": Vector3(66.0, 0.0, 92.0), "gate_flag": "route.ashen_vent.cooled", "status": "heat-sealed basalt door"},
	"depths": {"target_region": "hollow_depths", "via": "hidden Order stair below the Sanctum", "position": Vector3(0.0, -24.0, 4.0), "gate_flag": "route.depths_seal.broken", "status": "Order seal, unbreakable for now"},
}

const CharacterModel := preload("res://scripts/world/sanctuary/character_model.gd")
var npc_models: Dictionary = {}
var game: Node
var kit
var locations: Array = []
var zones: Array = []   # [{name, aabb, flag}]

func _ready() -> void:
	if kit.InteriorArt.on():
		# Coursed masonry and plain slabs in place of the crazy-paving scan.
		kit.mats["archive"] = kit.InteriorArt.masonry()
		kit.mats["archive_dark"] = kit.InteriorArt.masonry(true)
		kit.mats["paving"] = kit.InteriorArt.mat("ik_slab", "sanctuary")
	var Cut = load("res://scripts/world/sanctuary/sanctuary_stone.gd")
	Cut.dress_kit(kit)
	for path in LOCATIONS:
		var script := load(path) as GDScript
		if script == null:
			push_error("Missing location builder " + path)
			continue
		var loc: Node3D = script.new()
		loc.name = path.get_file().get_basename().capitalize().replace(" ", "")
		loc.set("r", self)
		loc.set("k", kit)
		loc.set("g", game)
		add_child(loc)
		loc.call("build")
		locations.append(loc)
	if CourtyardArt.on():
		var outer: Node3D = load("res://scripts/world/sanctuary/outer_art.gd").new()
		outer.name = "OuterArt"
		add_child(outer)
		outer.build(kit)
	if Cut.on():
		var life: Node3D = load("res://scripts/world/sanctuary/signs_of_life.gd").new()
		life.name = "SignsOfLife"
		add_child(life)
		print("SANCTUARY_LIFE placed=", life.build(kit))
	_build_map_edges()
	_ground_pieces.call_deferred()
	print("SANCTUARY_REGION locations=", locations.size(), " zones=", zones.size(), " interactables=", get_tree().get_nodes_in_group("interactables").size(), " lights=", kit.light_count)

## Footings under props that hover on slopes (needs the colliders in the physics space first).
func _ground_pieces() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var n: int = load("res://scripts/world/sanctuary/grounding.gd").run(self, kit, locations)
	print("SANCTUARY_GROUNDING footings=", n)

func location(loc_name: String) -> Node:
	return get_node_or_null(loc_name)

func tick(delta: float) -> void:
	for loc in locations:
		if loc.has_method("tick"):
			loc.tick(delta)

func on_encounter_defeated(id: String) -> void:
	for loc in locations:
		if loc.has_method("on_encounter_defeated"):
			loc.on_encounter_defeated(id)

func refresh_from_state() -> void:
	for loc in locations:
		if loc.has_method("refresh"):
			loc.refresh()

# --- Zones -------------------------------------------------------------------------------------
## Per-zone lighting and camera moods. Darkness is a choice per room, never an accident:
## every interior gets an ambient floor the ASCII pass can still draw.
## ambient/energy/fog drive the WorldEnvironment; min_pitch (deg) lifts the camera in tight places.
## grade_lo / grade_hi are unused since the ASCII renderer was removed (2026-12-19); kept as data. Each place has
## its own colour identity while the Sanctuary stays cold at heart.
const MOODS := {
	# Outdoors. Approach: sapphire night with amber lanterns.
	"The Broken Approach": {"ambient": Color("#55607a"), "energy": 1.0, "fog": Color("#2a3348"), "grade_lo": Vector3(0.72, 0.9, 1.4), "grade_hi": Vector3(1.14, 1.0, 0.84)},
	"The Northern Watchtower": {"ambient": Color("#55607a"), "energy": 1.0, "fog": Color("#2a3348"), "grade_lo": Vector3(0.72, 0.9, 1.4), "grade_hi": Vector3(1.14, 1.0, 0.84)},
	# Courtyard: turquoise moonlight on stone, the gold beacon.
	"The Ruined Courtyard": {"ambient": Color("#5a6a80"), "energy": 1.05, "fog": Color("#24344a"), "grade_lo": Vector3(0.76, 0.96, 1.26), "grade_hi": Vector3(1.14, 1.03, 0.86)},
	# Bastion: aged bronze and amber torchlight against blue shadow.
	"The Western Bastion": {"ambient": Color("#69645e"), "energy": 1.05, "fog": Color("#2b2a2a"), "grade_lo": Vector3(0.82, 0.86, 1.25), "grade_hi": Vector3(1.2, 1.02, 0.74)},
	# Hospice and aqueduct: warm gold refuge; glacial turquoise water.
	"The Eastern Hospice": {"ambient": Color("#626979"), "energy": 1.0, "fog": Color("#29303e"), "grade_lo": Vector3(0.8, 0.9, 1.3), "grade_hi": Vector3(1.22, 1.04, 0.76)},
	"The Frozen Aqueduct": {"ambient": Color("#5b757f"), "energy": 1.05, "fog": Color("#23363e"), "grade_lo": Vector3(0.68, 1.04, 1.28), "grade_hi": Vector3(0.95, 1.08, 1.12)},
	"The Whispering Woods": {"ambient": Color("#496354"), "energy": 0.95, "fog": Color("#1c2c25"), "grade_lo": Vector3(0.7, 1.12, 0.95), "grade_hi": Vector3(1.0, 1.12, 0.88)},
	"The Woodland Shrine": {"ambient": Color("#546561"), "energy": 1.0, "fog": Color("#1f2c29"), "grade_lo": Vector3(0.92, 0.82, 1.25), "grade_hi": Vector3(0.92, 1.14, 0.98)},
	"The Root-Cut Gorge": {"min_pitch": 16.0, "shoulder": 0.0, "ambient": Color("#544c68"), "energy": 0.9, "fog": Color("#211b2f"), "grade_lo": Vector3(1.0, 0.76, 1.35), "grade_hi": Vector3(0.95, 1.1, 1.0)},
	"The Ancient Way": {"shoulder": 0.3, "ambient": Color("#6a7060"), "energy": 1.3, "fog": Color("#141e18"), "grade_lo": Vector3(0.78, 1.08, 1.02), "grade_hi": Vector3(1.14, 1.02, 0.82)},
	# Interiors.
	"The Vault of the Seven": {"ambient": Color("#8a7052"), "energy": 1.3, "fog": Color("#201812"), "grade_lo": Vector3(0.85, 0.85, 1.2), "grade_hi": Vector3(1.2, 1.02, 0.74)},
	"The Hospice Hall": {"ambient": Color("#9a7250"), "energy": 1.2, "fog": Color("#2a2018"), "grade_lo": Vector3(1.0, 0.88, 0.95), "grade_hi": Vector3(1.2, 1.04, 0.76)},
	"The Hospice Cellar": {"ambient": Color("#8a6a48"), "energy": 1.15, "fog": Color("#221a14"), "grade_lo": Vector3(1.0, 0.88, 0.95), "grade_hi": Vector3(1.2, 1.02, 0.76)},
	"The Sunken Archive": {"ambient": Color("#86705a"), "energy": 1.3, "fog": Color("#1e1814"), "grade_lo": Vector3(0.8, 0.9, 1.22), "grade_hi": Vector3(1.18, 1.02, 0.78)},
	"The Entrance Hall": {"ambient": Color("#86705a"), "energy": 1.35, "fog": Color("#1e1814"), "grade_lo": Vector3(0.8, 0.9, 1.22), "grade_hi": Vector3(1.18, 1.02, 0.78)},
	"The Flooded Gallery": {"ambient": Color("#4f7c84"), "energy": 1.3, "fog": Color("#10201f"), "grade_lo": Vector3(0.66, 1.06, 1.22), "grade_hi": Vector3(0.94, 1.12, 1.08)},
	"The Stacks": {"ambient": Color("#86705a"), "energy": 1.3, "fog": Color("#1e1814"), "grade_lo": Vector3(0.82, 0.9, 1.18), "grade_hi": Vector3(1.16, 1.02, 0.8)},
	"The Counterweight Hall": {"ambient": Color("#80705e"), "energy": 1.3, "fog": Color("#1c1814"), "grade_lo": Vector3(0.78, 1.0, 1.1), "grade_hi": Vector3(1.18, 1.0, 0.76)},
	# Bell Chamber: bronze and gold over deep blue-violet stone.
	"The Bell Chamber": {"ambient": Color("#8a7a6a"), "energy": 1.5, "fog": Color("#1c1622"), "grade_lo": Vector3(0.86, 0.8, 1.3), "grade_hi": Vector3(1.22, 1.02, 0.72)},
	"The Hidden Records": {"ambient": Color("#86705a"), "energy": 1.3, "fog": Color("#1e1814"), "grade_lo": Vector3(0.8, 0.9, 1.22), "grade_hi": Vector3(1.18, 1.02, 0.78)},
	"The Oath-Broken's Rest": {"ambient": Color("#6e5288"), "energy": 1.25, "fog": Color("#1a1224"), "grade_lo": Vector3(1.0, 0.72, 1.35), "grade_hi": Vector3(1.12, 0.92, 1.15)},
	"The Antechamber of Shadows": {"ambient": Color("#6a7488"), "energy": 1.2, "fog": Color("#141820"), "grade_lo": Vector3(0.78, 0.84, 1.35), "grade_hi": Vector3(1.0, 1.02, 1.1)},
	# Sanctum: deep violet vaults, cold blue oculus, warm gold dais.
	# v2 benchmark: a dimmer, neutral ambient so the cold oculus, the warm braziers and the recess
	# lamps compose the room (was a strong blue fill that flattened every form).
	"The Seventh Place": {"ambient": Color("#77706c"), "energy": 0.9, "fog": Color("#171416")},
	"The Guardian's Sanctum": {"ambient": Color("#5e5a58"), "energy": 1.0, "fog": Color("#141114"), "max_pitch": 5.0, "grade_lo": Vector3(0.9, 0.86, 1.14), "grade_hi": Vector3(1.14, 1.03, 0.86)},
}

func mood_at(p: Vector3) -> Dictionary:
	var best: Dictionary = {}
	var best_vol := INF
	for z in zones:
		var box: AABB = z["aabb"]
		if box.has_point(p) and MOODS.has(String(z["name"])) and box.get_volume() < best_vol:
			best_vol = box.get_volume()
			best = MOODS_ART.get(String(z["name"]), MOODS[String(z["name"])]) if kit.InteriorArt.on() else MOODS[String(z["name"])]
	return best

## Rooms dressed with the interior kit: a low, coloured ambient, so lamps and forms compose them.
const MOODS_ART := {
	"The Vault of the Seven": {"ambient": Color("#7d7488"), "energy": 0.8, "under": 1.0, "fog": Color("#201812")},
	"The Hospice Hall": {"ambient": Color("#9a7c60"), "energy": 0.9, "under": 1.0, "fog": Color("#2a2018")},
	"The Hospice Cellar": {"ambient": Color("#7a7068"), "energy": 0.8, "under": 1.0, "fog": Color("#1c1612")},
	"The Sunken Archive": {"ambient": Color("#80788a"), "energy": 0.85, "under": 1.0, "fog": Color("#1e1814")},
	"The Entrance Hall": {"ambient": Color("#8d8894"), "energy": 0.9, "under": 1.0, "fog": Color("#1e1a18")},
	"The Flooded Gallery": {"ambient": Color("#5f8f96"), "energy": 0.95, "under": 1.0, "fog": Color("#10201f")},
	"The Stacks": {"ambient": Color("#7a7078"), "energy": 0.85, "under": 1.0, "fog": Color("#1e1814")},
	"The Counterweight Hall": {"ambient": Color("#6f7c88"), "energy": 0.9, "under": 1.0, "fog": Color("#1c1814")},
	"The Bell Chamber": {"ambient": Color("#747a9c"), "energy": 0.95, "under": 1.0, "fog": Color("#1c1622")},
	"The Hidden Records": {"ambient": Color("#74665e"), "energy": 0.75, "under": 1.0, "fog": Color("#1e1814")},
	"The Oath-Broken's Rest": {"ambient": Color("#6e5a88"), "energy": 0.9, "under": 1.0, "fog": Color("#1a1224")},
	"The Antechamber of Shadows": {"ambient": Color("#76809a"), "energy": 0.85, "under": 1.0, "fog": Color("#141820")},
}

func add_zone(zone_name: String, from: Vector3, to: Vector3, flag: String = "") -> void:
	var a := Vector3(minf(from.x, to.x), minf(from.y, to.y), minf(from.z, to.z))
	var b := Vector3(maxf(from.x, to.x), maxf(from.y, to.y), maxf(from.z, to.z))
	zones.append({"name": zone_name, "aabb": AABB(a, b - a), "flag": flag})

## The smallest zone containing p wins, so rooms can nest inside larger areas.
func zone_at(p: Vector3) -> String:
	var best := ""
	var best_vol := INF
	for z in zones:
		var box: AABB = z["aabb"]
		if box.has_point(p):
			var v := box.get_volume()
			if v < best_vol:
				best_vol = v
				best = String(z["name"])
			if not String(z["flag"]).is_empty() and not GameState.has_flag(String(z["flag"])):
				GameState.set_flag(String(z["flag"]))
	return best

# --- Shared helpers -----------------------------------------------------------------------------
func interact(parent: Node, pos: Vector3, verb: String, title: String, on_use: Callable, opts: Dictionary = {}) -> Interactable:
	var it := Interactable.new()
	it.interact_id = String(opts.get("id", verb + ":" + title))
	it.verb = verb
	it.title = title
	it.on_use = on_use
	it.radius = float(opts.get("radius", 2.4))
	it.one_shot = bool(opts.get("one_shot", false))
	it.consumed_flag = String(opts.get("consumed_flag", ""))
	it.marker_height = float(opts.get("height", 1.7))
	if opts.has("color"):
		it.marker_color = opts["color"]
	if opts.has("condition"):
		it.condition = opts["condition"]
	if opts.has("blocked"):
		var b: Variant = opts["blocked"]
		it.blocked_text = b if b is Callable else func() -> String: return String(b)
	it.position = pos
	parent.add_child(it)
	return it

## A record the player can read: lectern, plaque or note. Reading adds it to the journal.
func record(parent: Node, pos: Vector3, lore_id: String, style: String = "lectern", yaw: float = 0.0, verb: String = "Read") -> Interactable:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees.y = yaw
	parent.add_child(holder)
	match style:
		"lectern":
			if kit.InteriorArt.on():
				kit.InteriorArt.piece(holder, "ik_lectern", Vector3.ZERO, 0.0, Vector3.ONE, kit.art_theme, true)
				kit.collider(holder, Vector3(0.5, 1.1, 0.4), Vector3(0.0, 0.55, 0.0))
				style = ""
		"note":
			if kit.InteriorArt.on():
				kit.InteriorArt.prop(kit, holder, "ik_crate", Vector3.ZERO, 0.0, 0.7, kit.art_theme)
				kit.box(holder, Vector3(0.36, 0.012, 0.26), Vector3(0.0, 0.312, 0.0), kit.m("parchment"), false, Vector3(0.0, 20.0, 0.0))
				style = ""
	match style:
		"lectern":
			kit.box(holder, Vector3(0.5, 1.0, 0.4), Vector3(0.0, 0.5, 0.0), kit.m("wood"))
			kit.box(holder, Vector3(0.75, 0.08, 0.55), Vector3(0.0, 1.08, 0.0), kit.m("wood"), false, Vector3(-18.0, 0.0, 0.0))
			kit.box(holder, Vector3(0.55, 0.03, 0.4), Vector3(0.0, 1.13, 0.0), kit.m("parchment"), false, Vector3(-18.0, 0.0, 0.0))
		"plaque":
			if CourtyardArt.on():
				CourtyardArt.piece(holder, "hc_grave", Vector3.ZERO, 180.0, 1.05)
				kit.box(holder, Vector3(0.62, 0.42, 0.05), Vector3(0.0, 0.42, 0.16), CourtyardArt.mat("hc_bronze"), false)
			else:
				kit.box(holder, Vector3(1.4, 1.0, 0.18), Vector3(0.0, 1.4, 0.0), kit.m("bronze"), false)
				kit.box(holder, Vector3(1.6, 0.12, 0.22), Vector3(0.0, 1.95, 0.0), kit.m("granite_pale"), false)
		"note":
			kit.box(holder, Vector3(0.7, 0.55, 0.7), Vector3(0.0, 0.27, 0.0), kit.m("rubble"))
			kit.box(holder, Vector3(0.36, 0.02, 0.26), Vector3(0.0, 0.56, 0.0), kit.m("parchment"), false, Vector3(0.0, 20.0, 0.0))
		"stone":
			kit.box(holder, Vector3(0.9, 1.5, 0.5), Vector3(0.0, 0.75, 0.0), kit.m("granite_pale"), true, Vector3(0.0, 0.0, 4.0))
		"mural":
			pass
	var title := String(ContentDB.lore_entry(lore_id).get("title", lore_id))
	return interact(holder, Vector3(0.0, 0.2, 0.0), verb, title, func(gm): gm.show_record(lore_id), {"id": "lore:" + lore_id, "color": Color("#d8c8a8")})

func door(parent: Node, id: String, pos: Vector3, yaw: float, size: Vector3, mat: Material, trim: Material = null, mode: String = "lift") -> WorldDoor:
	var d := WorldDoor.new()
	d.door_id = id
	d.size = size
	d.material = mat
	d.trim_material = trim
	d.mode = mode
	d.position = pos
	d.rotation_degrees.y = yaw
	parent.add_child(d)
	if kit.InteriorArt.on() and size.x < 5.5 and mode != "slide" and trim != null:
		kit.InteriorArt.leaf(d._visual, size, mat == trim, kit.art_theme)
	d.opened.connect(_on_door_opened)
	return d

func _on_door_opened(_id: String) -> void:
	if game != null:
		game.play_rumble()

func open_door(id: String) -> void:
	GameState.set_flag("door." + id + ".open")

func door_open(id: String) -> bool:
	return GameState.has_flag("door." + id + ".open")

func give(item_id: String, count: int = 1) -> void:
	GameState.add_item(item_id, count)
	game.announce_item(item_id, count)

## Waystone: rest point. Restores health, sets the checkpoint and saves.
func waystone(parent: Node, pos: Vector3, yaw: float, label: String) -> Node3D:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation_degrees.y = yaw
	parent.add_child(holder)
	if CourtyardArt.on():
		CourtyardArt.waystone(kit, holder)
	else:
		kit.box(holder, Vector3(2.4, 0.3, 2.4), Vector3(0.0, 0.15, 0.0), kit.m("paving"))
		kit.box(holder, Vector3(0.8, 2.2, 0.55), Vector3(0.0, 1.4, 0.0), kit.m("granite_pale"), true, Vector3(0.0, 0.0, 2.0))
		kit.box(holder, Vector3(0.36, 0.36, 0.06), Vector3(0.0, 1.9, -0.3), kit.m("glow_cold"), false, Vector3(0.0, 0.0, 45.0))
	kit.light(holder, Vector3(0.0, 2.1, -0.8), Color("#9fd0ff"), 0.6, 5.0)
	interact(holder, Vector3(0.0, 0.2, -0.9), "Rest at", "the Waystone", func(gm):
		gm.player_health = gm.player_max_health
		gm.set_checkpoint(holder.global_position + holder.global_basis * Vector3(0.0, 1.1, -1.6), holder.global_rotation.y + PI, label)
		var first := not GameState.has_flag("waystone." + label)
		GameState.set_flag("waystone." + label)
		if first:
			gm.show_toast("The waystone kindles. It is on your map.", Color("#a8d8ff"))
		if gm.save_now(""):
			gm.show_toast("Rested at " + label + ". Health restored. Progress saved.", Color("#a8d8ff"))
		else:
			gm.show_toast("Rested at " + label + ". Health restored.", Color("#a8d8ff"))
		gm.play_chime(0.2), {"id": "waystone:" + label, "color": Color("#9fd0ff")})
	return holder

## Simple robed NPC figure; readable as a person through the glyph pass.
## Speaking NPCs gesture while their conversation is open.
var npc_all: Dictionary = {}      # everyone with that name, wherever they stand
func set_npc_talking(npc_id: String, talking: bool) -> void:
	var m: Node = npc_here(npc_id)
	if is_instance_valid(m):
		CharacterModel.play(m, "Talk" if talking else "Idle")

## Some people are in two places over the story (the camp, then the village): this is the one Kael is with.
func npc_here(npc_id: String) -> Node:
	var best: Node = npc_models.get(npc_id)
	var near := INF
	for m in npc_all.get(npc_id, []):
		if not is_instance_valid(m) or not (m as Node3D).is_visible_in_tree():
			continue
		var d: float = (m as Node3D).global_position.distance_to(game.player.global_position)
		if d < near:
			near = d
			best = m
	return best

func npc_figure(parent: Node, pos: Vector3, yaw: float, style: String) -> Node3D:
	var root := Node3D.new()
	root.position = pos
	root.rotation_degrees.y = yaw
	parent.add_child(root)
	var model := CharacterModel.spawn(root, style)
	if model != null:
		npc_models[style] = model
		npc_all[style] = npc_all.get(style, []) + [model]
		if style == "ilyra":
			kit.light(root, Vector3(0.0, 2.6, -0.8), Color("#ffd58a"), 0.9, 6.0)
		else:
			kit.light(root, Vector3(0.45, 1.1, -0.6), Color("#ffb060"), 0.5, 4.0)
		return root
	var robe: Material
	var trim: Material
	var tall := 1.0
	match style:
		"ilyra":
			robe = kit.flat(Color("#c9b48a"), 0.6, 0.3, Color("#8a6a2a"), 0.35)
			trim = kit.m("bronze_lit")
			tall = 1.22
		_:
			robe = kit.flat(Color("#4a3a2c"), 0.95)
			trim = kit.m("cloth_red")
	kit.cyl(root, 0.32 * tall, 0.58 * tall, 1.5 * tall, Vector3(0.0, 0.75 * tall, 0.0), robe, true, 10)
	kit.cyl(root, 0.42 * tall, 0.36 * tall, 0.5 * tall, Vector3(0.0, 1.55 * tall, 0.0), robe, false, 10)
	kit.sphere(root, 0.2 * tall, Vector3(0.0, 1.98 * tall, -0.03), kit.flat(Color("#b89a80"), 0.8), Vector3(1.0, 1.15, 1.0))
	kit.prism(root, Vector3(0.52 * tall, 0.5 * tall, 0.5 * tall), Vector3(0.0, 2.16 * tall, 0.04), robe)
	kit.box(root, Vector3(0.7 * tall, 0.1, 0.5 * tall), Vector3(0.0, 1.25 * tall, 0.0), trim, false)
	if style == "ilyra":
		var halo := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 0.42
		tm.outer_radius = 0.52
		halo.mesh = tm
		halo.material_override = kit.m("glow_gold")
		halo.position = Vector3(0.0, 2.45, 0.25)
		halo.rotation_degrees.x = 90.0
		root.add_child(halo)
		kit.box(root, Vector3(0.1, 3.0, 0.1), Vector3(0.6, 1.5, -0.25), kit.m("bronze"), false)
		kit.sphere(root, 0.14, Vector3(0.6, 3.1, -0.25), kit.m("glow_gold"))
		kit.light(root, Vector3(0.0, 2.6, -0.8), Color("#ffd58a"), 0.9, 6.0)
	else:
		# Joric: broad shoulders, apron, a lantern at his belt.
		kit.box(root, Vector3(0.9, 0.3, 0.55), Vector3(0.0, 1.75, 0.0), robe, false)
		kit.box(root, Vector3(0.6, 0.9, 0.06), Vector3(0.0, 0.95, -0.42), kit.m("wood_pale"), false, Vector3(-12.0, 0.0, 0.0))
		kit.box(root, Vector3(0.2, 0.26, 0.2), Vector3(0.45, 1.0, -0.2), kit.m("glow_warm"), false)
		kit.light(root, Vector3(0.45, 1.1, -0.6), Color("#ffb060"), 0.5, 4.0)
	return root

## Ladder from bottom to top (world points). Two interactables ride Kael along it.
func ladder(parent: Node, bottom: Vector3, top: Vector3, face_dir: Vector3, label: String = "") -> void:
	var holder := Node3D.new()
	parent.add_child(holder)
	var height := top.y - bottom.y
	var right := Vector3(-face_dir.z, 0.0, face_dir.x).normalized()
	var base := Vector3(bottom.x, bottom.y, bottom.z)
	var yaw := rad_to_deg(atan2(-face_dir.x, -face_dir.z))
	for s in [-0.32, 0.32]:
		kit.box(holder, Vector3(0.08, height + 1.0, 0.08), base + right * s + Vector3(0.0, (height + 1.0) * 0.5, 0.0), kit.m("wood"), false, Vector3(0.0, yaw, 0.0))
	var rungs := int(height / 0.4)
	for i in range(rungs):
		kit.box(holder, Vector3(0.7, 0.05, 0.06), base + Vector3(0.0, 0.3 + i * 0.4, 0.0), kit.m("wood_pale"), false, Vector3(0.0, yaw, 0.0))
	var stand_bottom := base - face_dir * 0.7 + Vector3(0.0, 0.95, 0.0)
	var stand_top := Vector3(top.x, top.y, top.z) + face_dir * 0.6 + Vector3(0.0, 0.95, 0.0)
	interact(holder, base - face_dir * 0.6, "Climb", label if not label.is_empty() else "the ladder", func(gm):
		gm.play_motion([stand_bottom, base - face_dir * 0.35 + Vector3(0.0, height + 0.6, 0.0), stand_top], 1.6 + height * 0.12, Callable(), [], face_dir), {"height": 1.5})
	interact(holder, Vector3(top.x, top.y, top.z) + face_dir * 0.5, "Climb down", label if not label.is_empty() else "the ladder", func(gm):
		gm.play_motion([base - face_dir * 0.35 + Vector3(0.0, height + 0.6, 0.0), stand_bottom], 1.4 + height * 0.12, Callable(), [], -face_dir), {"height": 1.2})

## Mantle point: a short scripted climb over an obstacle (fallback for players who miss a jump).
func mantle(parent: Node, from: Vector3, over: Vector3, to: Vector3, title: String) -> void:
	interact(parent, from, "Climb over", title, func(gm):
		gm.play_motion([over + Vector3(0.0, 1.0, 0.0), to + Vector3(0.0, 0.95, 0.0)], 0.9, Callable(), [], (to - from).normalized()), {"height": 1.4, "radius": 2.0})

func rumble() -> void:
	if game != null:
		game.play_rumble()

# --- Map edge ------------------------------------------------------------------------------------
func _build_map_edges() -> void:
	# The terrain is a 260 m tile with mountain rims; invisible walls make the edge absolute.
	var h := 400.0
	if preload("res://scripts/world/aetherion/aetherion_region.gd").wanted():
		# East wall: open above the ridge where the Silverspine causeway crosses into Aetherion (z -9 .. 1).
		kit.collider(self, Vector3(4.0, h, 126.0), Vector3(133.0, 50.0, -72.0))
		kit.collider(self, Vector3(4.0, h, 134.0), Vector3(133.0, 50.0, 68.0))
		kit.collider(self, Vector3(4.0, 200.0, 10.0), Vector3(133.0, -49.0, -4.0))
	else:
		kit.collider(self, Vector3(4.0, h, 270.0), Vector3(133.0, 50.0, 0.0))
	kit.collider(self, Vector3(270.0, h, 4.0), Vector3(0.0, 50.0, -133.0))
	kit.collider(self, Vector3(270.0, h, 4.0), Vector3(0.0, 50.0, 133.0))
	# West wall: open where the Ancient Way tunnel runs on into Vareth (z -15.4 .. -8.6, below y 30).
	kit.collider(self, Vector3(4.0, h, 135.0 - 15.4), Vector3(-133.0, 50.0, (-135.0 - 15.4) * 0.5))
	kit.collider(self, Vector3(4.0, h, 135.0 - 8.6), Vector3(-133.0, 50.0, (135.0 - 8.6) * 0.5))
	kit.collider(self, Vector3(4.0, h, 7.0), Vector3(-133.0, 30.0 + h * 0.5, -12.0))
