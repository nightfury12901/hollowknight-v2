extends RefCounted
## The old road network. A waystone is kindled by resting at it. Roads between waystones open when the
## beacon of each region they touch has been restored by hand; travel starts at a kindled waystone.

const BEACONS := {
	"sanctuary": ["route.sanctuary.beacon", "the shutters of the Northern Watchtower", Vector2(-14, -62)],
	"vareth": ["vareth.watch.lit", "the watch beacon on the Verdant Approach", Vector2(-222, 10)],
	"aetherion": ["route.aetherion.beacon", "the instrument Orin Pell is mending in Orison", Vector2(356, -61)]}
const NAMES := {"sanctuary": "The Last Sanctuary", "vareth": "Vareth", "aetherion": "Aetherion", "ashen": "Ashen Reach", "drowned": "The Drowned Kingdom", "frost": "The Frostbound Expanse", "depths": "The Hollow Depths"}
const Far := preload("res://scripts/world/far/far_chart.gd")

static func region_of(p: Vector3) -> String:
	if p.z > 600.0:
		return "ashen" if p.z < 1400.0 else "drowned" if p.z < 2200.0 else "frost" if p.z < 3000.0 else "depths"
	if p.x < -131.0:
		return "vareth"
	if p.x > 131.0 or (p.x > 101.0 and p.y > 44.0):
		return "aetherion"
	return "sanctuary"

static func lit(label: String) -> bool:
	return GameState.has_flag("waystone." + label)

static func open_road(region: String) -> bool:
	return not BEACONS.has(region) or GameState.has_flag(BEACONS[region][0])      # the far kingdoms' stones never went dark

static func stones(tree: SceneTree) -> Array:
	var out := []
	for n in tree.get_nodes_in_group("interactables"):
		var id := String(n.get("interact_id"))
		if id.begins_with("waystone:"):
			out.append({"label": id.substr(9), "node": n, "pos": (n as Node3D).global_position})
	for id in Far.STONES:      # a region that is not built just now still has its stones on the map
		for s in Far.stones(id):
			if not out.any(func(o): return o["label"] == s["label"]):
				out.append(s)
	return out

static func near(tree: SceneTree, p: Vector3) -> Dictionary:
	for s in stones(tree):
		if lit(s["label"]) and p.distance_to(s["pos"]) < 5.0:
			return s
	return {}

## "" when the road is open, otherwise what is missing, in words.
static func why_not(from: Dictionary, to: Dictionary) -> String:
	if from.is_empty():
		return "Stand at a kindled waystone to travel."
	if not lit(to["label"]):
		return "You have not rested there."
	if from["label"] == to["label"]:
		return "You are here."
	for r in [region_of(from["pos"]), region_of(to["pos"])]:
		if not open_road(r):
			return "%s's road is dark. It wants %s." % [NAMES[r], BEACONS[r][1]]
	return ""
