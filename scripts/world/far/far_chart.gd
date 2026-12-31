extends RefCounted
## What the map knows about the far regions without building them: their places, their waystones, their roads. World coordinates.

const VIEW := {"ashen": Rect2(-186, 694, 372, 524), "drowned": Rect2(-186, 1494, 372, 524)}
const FIRST := {"ashen": "zone.ashen.approach", "drowned": "zone.drowned.gate"}
const NAME := {"ashen": "Ashen Reach", "drowned": "The Drowned Kingdom"}
## name, rect (local x, z), below ground
const ZONES := {
	"ashen": [["Cinder Approach", Rect2(-62, 2, 118, 126)], ["Emberfall Valley", Rect2(-134, 130, 242, 130)], ["Black Anvil", Rect2(98, 260, 70, 94)], ["Hearth of the Fallen", Rect2(-148, 266, 70, 78)],
		["Furnace Depths", Rect2(-60, 364, 120, 128), true], ["Crownfire Citadel", Rect2(-36, 264, 72, 180)], ["The Hall of Names", Rect2(-31, 441, 62, 62)]],
	"drowned": [["The Sunken Gate", Rect2(-34, 2, 68, 104)], ["The Veiled District", Rect2(-72, 110, 144, 88)], ["The Sunken Cathedral", Rect2(-170, 174, 82, 92)], ["The Abyssal Gardens", Rect2(76, 176, 98, 98)],
		["The Tidebreaker Aqueduct", Rect2(-48, 244, 96, 72)], ["The Abyssal Palace", Rect2(-38, 316, 76, 88)], ["The Pearl Court", Rect2(-31, 401, 62, 62)], ["The Last Beach", Rect2(-40, 470, 84, 36)]]}
## label, x, y, z (local), yaw of the stone
const STONES := {
	"ashen": [["The Vent Road", -7.0, 34.1, 20, 270.0], ["The Outlook", 19, 30.0, 117, 90.0], ["Hearth", -33, 20.0, 187, 90.0], ["The Black Anvil", 113, 31.0, 271, 180.0], ["Hearth of the Fallen", -104, 40.0, 274, 200.0], ["The Furnace Depths", -5.5, -38.0, 374, 150.0], ["Crownfire Citadel", -10, 30.0, 350, 160.0]],
	"drowned": [["The Sea Stair", -7, 24.0, 18, 270.0], ["The Lantern Quay", 8, 11.7, 119, 200.0], ["The Cathedral Steps", -98, 13.2, 186, 90.0], ["The Gardener's Rest", 86, 13.0, 196, 250.0], ["The Tidebreaker", -9, 13.0, 252, 160.0], ["The Pearl Stair", 9, 14.4, 348, 200.0]]}
const MARKS := {
	"ashen": [["settlement", Vector2(-24, 182), "Hearth", "zone.ashen.emberfall"], ["sight", Vector2(-112, 336), "The Wall of Names", "zone.ashen.fallen"], ["dungeon", Vector2(-9, 250), "The chain-lift", "forge.3"], ["short", Vector2(0, 303), "The lift bridge", "citadel.bridge"], ["way", Vector2(0, 6), "The Vent Road", "zone.ashen.approach"]],
	"drowned": [["settlement", Vector2(0, 150), "Saltmarket", "zone.drowned.district"], ["sight", Vector2(-130, 226), "The Bell Stair", "zone.drowned.cathedral"], ["sight", Vector2(124, 224), "The Listening Tree", "zone.drowned.gardens"], ["way", Vector2(0, 6), "The River Road", "zone.drowned.gate"], ["way", Vector2(4, 500), "The north ferry", "boss.sovereign.defeated"]]}
const ROADS := {
	"ashen": [[Vector2(0, 6), Vector2(0, 24), Vector2(-12, 48), Vector2(4, 66), Vector2(12, 84), Vector2(4, 108), Vector2(18, 132), Vector2(2, 146), Vector2(0, 180), Vector2(0, 260), Vector2(0, 472)], [Vector2(0, 180), Vector2(64, 180), Vector2(84, 230), Vector2(108, 262), Vector2(130, 340)], [Vector2(-20, 190), Vector2(-70, 206), Vector2(-112, 220), Vector2(-112, 330)]],
	"drowned": [[Vector2(0, 6), Vector2(0, 62), Vector2(0, 150), Vector2(0, 270), Vector2(0, 432), Vector2(0, 500)], [Vector2(-60, 170), Vector2(-94, 190), Vector2(-130, 224)], [Vector2(60, 172), Vector2(78, 196), Vector2(124, 224), Vector2(108, 268), Vector2(44, 272)]]}

static func z0(id: String) -> float: return 700.0 if id == "ashen" else 1500.0

static func stones(id: String) -> Array:
	var out := []
	for s in STONES[id]:
		var b := Basis(Vector3.UP, deg_to_rad(s[4]))
		out.append({"label": s[0], "node": null, "pos": Vector3(s[1], s[2], s[3] + z0(id)) + b * Vector3(0, 0.2, -0.9), "yaw": deg_to_rad(s[4])})
	return out
