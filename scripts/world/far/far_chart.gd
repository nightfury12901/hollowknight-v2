extends RefCounted
## What the map knows about the far regions without building them: their places, their waystones, their roads. World coordinates.

const VIEW := {"ashen": Rect2(-186, 694, 372, 524), "drowned": Rect2(-186, 1494, 372, 524), "frost": Rect2(-186, 2294, 372, 524), "depths": Rect2(-186, 3094, 372, 524)}
const FIRST := {"ashen": "zone.ashen.approach", "drowned": "zone.drowned.gate", "frost": "zone.frost.passage", "depths": "zone.depths.stair"}
const NAME := {"ashen": "Ashen Reach", "drowned": "The Drowned Kingdom", "frost": "The Frostbound Expanse", "depths": "The Hollow Depths"}
## name, rect (local x, z), below ground
const ZONES := {
	"ashen": [["Cinder Approach", Rect2(-62, 2, 118, 126)], ["Emberfall Valley", Rect2(-134, 130, 242, 130)], ["Black Anvil", Rect2(98, 260, 70, 94)], ["Hearth of the Fallen", Rect2(-148, 266, 70, 78)],
		["Furnace Depths", Rect2(-60, 364, 120, 128), true], ["Crownfire Citadel", Rect2(-36, 264, 72, 180)], ["The Hall of Names", Rect2(-31, 441, 62, 62)]],
	"drowned": [["The Sunken Gate", Rect2(-34, 2, 68, 104)], ["The Veiled District", Rect2(-72, 110, 144, 88)], ["The Sunken Cathedral", Rect2(-170, 174, 82, 92)], ["The Abyssal Gardens", Rect2(76, 176, 98, 98)],
		["The Tidebreaker Aqueduct", Rect2(-48, 244, 96, 72)], ["The Abyssal Palace", Rect2(-38, 316, 76, 88)], ["The Pearl Court", Rect2(-31, 401, 62, 62)], ["The Last Beach", Rect2(-40, 470, 84, 36)]],
	"frost": [["The White Passage", Rect2(-36, 0, 64, 108)], ["Sunna's House", Rect2(-76, 74, 36, 36)], ["The Eternal Icefields", Rect2(-108, 140, 216, 112)], ["The Memory Spires", Rect2(94, 234, 68, 68)], ["The Crystal Sanctum", Rect2(-156, 270, 68, 68), true],
		["The Forgotten City", Rect2(-64, 262, 128, 114)], ["The Frostbound Palace", Rect2(-30, 398, 60, 116)], ["The Edge", Rect2(117, 391, 66, 66)]],
	"depths": [["The Sealed Stair", Rect2(-14, 0, 28, 32)], ["The Nursery", Rect2(20, 32, 26, 26)], ["The Descent", Rect2(6, 58, 48, 52)], ["Miners' Level", Rect2(72, 90, 50, 60)], ["The Buried Kingdom", Rect2(-114, 154, 206, 112)], ["The Veiled Archive", Rect2(-84, 288, 50, 58)], ["The Broken Kingdoms", Rect2(34, 284, 70, 78)], ["The Root of the Crown", Rect2(-30, 300, 60, 60)], ["The Last Hall", Rect2(-16, 380, 32, 46)], ["The Empty Seat", Rect2(-33, 430, 66, 66)]]}
## label, x, y, z (local), yaw of the stone
const STONES := {
	"ashen": [["The Vent Road", -7.0, 34.1, 20, 270.0], ["The Outlook", 19, 30.0, 117, 90.0], ["Hearth", -33, 20.0, 187, 90.0], ["The Black Anvil", 113, 31.0, 271, 180.0], ["Hearth of the Fallen", -104, 40.0, 274, 200.0], ["The Furnace Depths", -5.5, -38.0, 374, 150.0], ["Crownfire Citadel", -10, 30.0, 350, 160.0]],
	"drowned": [["The Sea Stair", -7, 24.0, 18, 270.0], ["The Lantern Quay", 8, 11.7, 119, 200.0], ["The Cathedral Steps", -98, 13.2, 186, 90.0], ["The Gardener's Rest", 86, 13.0, 196, 250.0], ["The Tidebreaker", -9, 13.0, 252, 160.0], ["The Pearl Stair", 9, 14.4, 348, 200.0]],
	"frost": [["The White Road", -9, 62.0, 14, 270.0], ["Sunna's Door", -46, 45.0, 98, 160.0], ["The Frozen Lake", 14, 20.0, 176, 200.0], ["The Spire Stair", 112, 46.0, 248, 60.0], ["The Forgotten City", -9, 34.0, 268, 150.0], ["The Palace Court", 20, 72.0, 404, 220.0], ["The Edge", 132, 40.0, 412, 90.0]],
	"depths": [["The Sealed Stair", -4.6, 46.0, 12.6, 270.0], ["Forty Up", 76, 14.0, 122, 90.0], ["The Buried Quay", 50, 6.0, 164, 300.0], ["The Buried Plaza", -68, 8.0, 246, 45.0], ["The Veiled Archive", -78, 28.0, 300, 300.0], ["The Root of the Crown", -22, 20.0, 338, 300.0], ["The Broken Kingdoms", 41, 24.0, 338, 250.0], ["The Last Hall", -11.5, 32.0, 387, 300.0]]}
const MARKS := {
	"ashen": [["settlement", Vector2(-24, 182), "Hearth", "zone.ashen.emberfall"], ["sight", Vector2(-112, 336), "The Wall of Names", "zone.ashen.fallen"], ["dungeon", Vector2(-9, 250), "The chain-lift", "forge.3"], ["short", Vector2(0, 303), "The lift bridge", "citadel.bridge"], ["way", Vector2(0, 6), "The Vent Road", "zone.ashen.approach"]],
	"drowned": [["settlement", Vector2(0, 150), "Saltmarket", "zone.drowned.district"], ["sight", Vector2(-130, 226), "The Bell Stair", "zone.drowned.cathedral"], ["sight", Vector2(124, 224), "The Listening Tree", "zone.drowned.gardens"], ["way", Vector2(0, 6), "The River Road", "zone.drowned.gate"], ["way", Vector2(4, 500), "The north ferry", "boss.sovereign.defeated"]],
	"frost": [["settlement", Vector2(-58, 92), "Sunna's House", "npc.sunna.met"], ["sight", Vector2(128, 268), "The Beam Tower", "zone.frost.spires"], ["dungeon", Vector2(-122, 304), "The Crystal Sanctum", "zone.frost.sanctum"], ["way", Vector2(0, 6), "The north ferry", "zone.frost.passage"], ["sight", Vector2(150, 424), "The Edge", "zone.frost.edge"]],
	"depths": [["way", Vector2(0, 4), "The Sealed Stair", "zone.depths.stair"], ["sight", Vector2(34, 44), "The Nursery", "zone.depths.nursery"], ["sight", Vector2(0, 330), "The Root of the Crown", "zone.depths.root"], ["dungeon", Vector2(0, 460), "The Empty Seat", "zone.depths.throne"]]}
const ROADS := {
	"ashen": [[Vector2(0, 6), Vector2(0, 24), Vector2(-12, 48), Vector2(4, 66), Vector2(12, 84), Vector2(4, 108), Vector2(18, 132), Vector2(2, 146), Vector2(0, 180), Vector2(0, 260), Vector2(0, 472)], [Vector2(0, 180), Vector2(64, 180), Vector2(84, 230), Vector2(108, 262), Vector2(130, 340)], [Vector2(-20, 190), Vector2(-70, 206), Vector2(-112, 220), Vector2(-112, 330)]],
	"drowned": [[Vector2(0, 6), Vector2(0, 62), Vector2(0, 150), Vector2(0, 270), Vector2(0, 432), Vector2(0, 500)], [Vector2(-60, 170), Vector2(-94, 190), Vector2(-130, 224)], [Vector2(60, 172), Vector2(78, 196), Vector2(124, 224), Vector2(108, 268), Vector2(44, 272)]],
	"frost": [[Vector2(0, 4), Vector2(0, 18), Vector2(-14, 32), Vector2(-18, 46), Vector2(-6, 54), Vector2(6, 64), Vector2(4, 82), Vector2(-6, 98), Vector2(-4, 142), Vector2(10, 160), Vector2(4, 172), Vector2(0, 238), Vector2(0, 484)], [Vector2(-6, 98), Vector2(-44, 92)], [Vector2(0, 210), Vector2(82, 210), Vector2(100, 226), Vector2(112, 246)], [Vector2(0, 210), Vector2(-94, 224), Vector2(-112, 250), Vector2(-122, 276)], [Vector2(26, 484), Vector2(58, 482), Vector2(92, 464), Vector2(124, 440), Vector2(150, 394), Vector2(150, 360), Vector2(130, 298)]],
	"depths": [[Vector2(0, 2), Vector2(0, 18), Vector2(24, 40), Vector2(46, 58), Vector2(40, 84), Vector2(46, 100), Vector2(64, 112), Vector2(80, 118), Vector2(80, 140), Vector2(66, 160), Vector2(54, 168), Vector2(42, 180), Vector2(46, 230), Vector2(38, 249), Vector2(0, 270), Vector2(-62, 249), Vector2(-96, 258), Vector2(-104, 280), Vector2(-82, 302), Vector2(-58, 316), Vector2(-20, 330), Vector2(0, 336)], [Vector2(79, 252), Vector2(79, 274), Vector2(92, 290), Vector2(84, 306)], [Vector2(24, 330), Vector2(44, 330), Vector2(52, 339), Vector2(66, 348), Vector2(84, 344), Vector2(95, 325), Vector2(86, 303), Vector2(66, 298), Vector2(50, 312), Vector2(44, 326)], [Vector2(0, 340), Vector2(0, 382), Vector2(0, 462)]]}

static func z0(id: String) -> float: return {"ashen": 700.0, "drowned": 1500.0, "frost": 2300.0, "depths": 3100.0}[id]

static func stones(id: String) -> Array:
	var out := []
	for s in STONES[id]:
		var b := Basis(Vector3.UP, deg_to_rad(s[4]))
		out.append({"label": s[0], "node": null, "pos": Vector3(s[1], s[2], s[3] + z0(id)) + b * Vector3(0, 0.2, -0.9), "yaw": deg_to_rad(s[4])})
	return out
