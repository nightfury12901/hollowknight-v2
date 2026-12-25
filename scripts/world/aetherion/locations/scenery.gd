extends Node3D
## What stands beyond the walkable places: the three broken sky arches, outcrops on the escarpment,
## and the far stumps of a city that was once much larger.

var r
var k
var g
var a

func build() -> void:
	_arches()
	_far()
	_adrift()
	_citadel()

## Pieces of the escarpment that never came down. x, y, z, size, island, tree
func _adrift() -> void:
	for e in [[262, 128, 60, 1.5, "a", 1], [214, 112, 78, 0.8, "c", 0], [300, 168, 96, 1.0, "b", 1], [462, 150, 96, 1.9, "a", 1], [500, 176, 66, 0.9, "c", 0], [440, 190, -150, 1.4, "b", 1],
			[250, 176, -190, 2.0, "a", 1], [196, 150, -150, 1.1, "c", 1], [560, 168, -130, 1.7, "b", 1], [330, 196, -196, 1.0, "c", 0], [600, 150, 70, 1.4, "a", 1], [176, 104, 118, 1.3, "b", 1]]:
		var at := Vector3(e[0], e[1], e[2])
		var s: float = e[3]
		a.piece(self, "ae_island_" + String(e[4]), at, e[0] * 2.3, {"s": Vector3(s, s * 1.25, s), "solid": false, "shadow": false})
		for i in range(9):
			var q := Basis(Vector3.UP, i * 2.4 + e[0]) * Vector3(0, 0, (2.0 + 0.85 * i) * s * 0.95)
			a.piece(self, "ae_shrub_%d_far" % (i % 2), at + q - Vector3(0, 0.4, 0), i * 77.0, {"s": s * (1.4 + 0.25 * (i % 3)), "solid": false, "shadow": false, "swap": {"ae_leaf": "ae_shrub"}})
		if e[5] == 1:
			a.piece(self, "ae_thorn_%d" % (e[0] % 3), at + Vector3(1.5 * s, -0.2, 0), e[0] * 1.0, {"s": 1.7 * s, "solid": false, "shadow": false, "vis": 900.0, "swap": {"ae_leaf": "ae_leaf_red" if e[0] % 4 != 0 else "ae_shrub"}})

## The city as it was built: halls on halls up every rock that would carry them. None of it can be walked.
func _citadel() -> void:
	if a.old_city:
		return
	# kind, x, y, z, yaw, scale
	for e in [["keep", 495, 119, 12, 90, 1.1], ["ward_a", 489, 118, -60, 90, 1.0], ["ward_c", 484, 112, 48, 78, 1.0], ["spire_l", 478, 104, -38, 0, 1.0], ["spire_s", 474, 98, 30, 0, 1.0],
			["ward_b", 428, 104, -112, 0, 1.0], ["ward_c", 446, 148, -134, -35, 0.9], ["spire_l", 446, 116, -106, 10, 0.9], ["ward_b", 470, 176, -112, 20, 0.9],
			["ward_a", 262, 160, -168, 20, 1.1], ["ward_c", 288, 100, -156, 8, 0.9], ["spire_l", 244, 112, -152, 0, 1.0], ["spire_s", 278, 122, -176, 0, 1.0],
			["ward_b", 203, 58, -38, 0, 1.0], ["ward_b", 203, 58, 34, 90, 1.0], ["spire_l", 200, 92, -66, 0, 0.9],
			["ward_a", 452, 86, 160, 90, 1.1], ["ward_b", 297, 78, 168, 0, 1.0], ["spire_l", 470, 92, 176, 0, 1.0], ["keep", 545, 140, 112, 60, 1.0], ["ward_b", 508, 104, 104, 30, 1.0]]:
		var s: float = e[5]
		a.piece(self, "ae_city_" + String(e[0]), Vector3(e[1], e[2], e[3]), e[4], {"s": s, "solid": false, "shadow": false, "vis": 1200.0})
	# The southern viaduct, carried over the cloud to a quarter nobody has reached since.
	for i in range(5):
		a.piece(self, "ae_city_viaduct", Vector3(321 + 26 * i, 86, 160), 0.0, {"solid": false, "shadow": false, "vis": 1200.0})
	for x in [334, 412]:
		a.piece(self, "ae_city_pavilion", Vector3(x, 86, 160), 0.0, {"solid": false, "shadow": false, "vis": 1200.0})

func _arches() -> void:
	# Built to carry the sun's shadow across the city. None of the three has met its other half since the fall.
	for e in [["ae_sky_a", Vector3(381, 74, 33), 4.0, 1.75], ["ae_sky_b", Vector3(390, 70, -47), -6.0, 1.9], ["ae_sky_c", Vector3(378, 96, -160), 14.0, 1.6]]:
		a.piece(self, e[0], e[1], e[2], {"s": e[3], "solid": false})

func _far() -> void:
	# Pinnacles in the cloud, each with what is left on it. x, z, top, tower?
	for e in [[205, 165, 58, 1], [150, -150, 74, 0], [260, 182, 44, 0], [430, 170, 70, 1], [520, 150, 64, 0], [640, 120, 90, 1], [660, -60, 120, 1], [640, -190, 84, 0], [470, -190, 96, 1], [230, -230, 100, 1], [360, 250, 52, 1], [560, 270, 60, 1], [330, -290, 86, 0], [720, 40, 72, 0]]:
		var s := 1.0 + fposmod(e[0] * 0.013, 0.5)
		var p := Vector3(e[0], e[2], e[1])
		if r.terrain.contains(p.x, p.z) and r.terrain.height_at(p.x, p.z) > 34.0:
			continue
		var y := float(e[2])
		var n: int = 3 if e[3] == 1 else absi(int(e[0]) / 10 + int(e[1])) % 3
		var tall: float = [74.0, 58.0, 88.0, 70.0][n]
		var sy := maxf((y - 16.0) / tall, 0.7)
		a.piece(self, "ae_spire_" + "abcd"[n], Vector3(p.x, y - tall * sy, p.z), e[0] * 1.7, {"s": Vector3(s * 1.15, sy, s * 1.15), "solid": false, "shadow": false})
		if e[3] == 1:      # what is left of the outer city: one tower to a rock, let into its flat head
			var lean := Basis(Vector3.UP, deg_to_rad(e[0] * 1.7)) * Vector3(0.12 * 18.0, 0, 0) * s * 1.15
			a.piece(self, "ae_tower" if e[0] % 20 == 0 else "ae_tower_b", p + lean + Vector3(0, -2.6, 0), e[0], {"s": s, "solid": false, "shadow": false})
