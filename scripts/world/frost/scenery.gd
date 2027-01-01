extends Node3D
## What stands beyond the walkable places: the citadel on its crag, the great viaducts, the frozen falls (sheet panels 1, 3, 4).

var r
var k
var g
var a

func far(kind: String, x: float, y: float, z: float, s := 1.0, yaw := 0.0, shadow := false) -> void:
	a.piece(self, kind, r.at(x, y, z), yaw, {"s": s, "solid": false, "shadow": shadow, "vis": 1600.0})

func build() -> void:
	citadel()
	# the great viaduct, es
	viaduct(Vector3(-36, 60, 150), Vector3(-111, 60, 74), 4)      # over the gorge, on the right of the ledge
	viaduct(Vector3(-60, 64, 262), Vector3(-160, 70, 200), 4)
	viaduct(Vector3(70, 58, 156), Vector3(190, 64, 200), 5)
	for e in [[-38, 74, 400, 0, -1, 1.1], [44, 74, 401, 0, -1, 1.3], [-62, 66, 404, -0.3, -1, 1.2], [68, 62, 402, 0.3, -1, 1.2]]:
		fall(e)

func citadel() -> void:
	# kind, x, y, z, across, up: the tall ones in the middle, lower and thinner outwards
	for e in [["tower_g", 0, 78, 548, 2.1, 2.5], ["tower_c", -34, 82, 536, 2.0, 2.45], ["tower_c", 38, 80, 538, 1.9, 2.2], ["tower_g", -76, 62, 552, 1.5, 1.75], ["tower_g", 82, 60, 548, 1.4, 1.55], ["tower_a", -16, 86, 526, 2.1, 2.7], ["tower_a", 18, 86, 525, 2.0, 2.4],
			["tower_c", -56, 70, 506, 1.5, 1.8], ["tower_c", 58, 70, 508, 1.4, 1.6], ["tower_b", -42, 70, 474, 1.35, 1.6], ["tower_b", 44, 70, 476, 1.25, 1.5], ["tower_a", -36, 72, 452, 1.6, 2.0], ["tower_a", 36, 72, 450, 1.5, 1.8], ["tower_b", -33, 70, 429, 1.1, 1.3], ["tower_b", 33, 70, 429, 1.1, 1.2],
			["tower_a", -66, 62, 470, 1.5, 1.9], ["tower_a", 68, 62, 468, 1.4, 1.7], ["tower_c", -96, 52, 512, 1.3, 1.5], ["tower_c", 104, 52, 508, 1.2, 1.35], ["tower_e", -48, 66, 438, 1.6, 2.0], ["tower_e", 49, 66, 440, 1.5, 1.9], ["tower_b", -88, 50, 470, 1.2, 1.4], ["tower_a", 92, 46, 474, 1.3, 1.6],
			["tower_a", -124, 52, 520, 1.6, 1.8], ["tower_a", 132, 52, 520, 1.5, 1.7], ["tower_f", -40, 66, 414, 1.0, 1.15], ["tower_f", 40, 66, 414, 1.0, 1.1], ["hall_a", -48, 72, 454, 1.0, 1.0], ["hall_a", 50, 72, 456, 1.0, 1.0], ["hall_b", -68, 58, 436, 1.1, 1.1], ["hall_b", 70, 56, 438, 1.1, 1.1],
			["tower_d", -108, 48, 452, 1.3, 1.4], ["tower_d", 110, 44, 448, 1.2, 1.3], ["tower_h", -56, 52, 420, 1.1, 1.0], ["tower_h", 58, 50, 418, 1.1, 0.9]]:
		a.piece(self, e[0], r.at(e[1], e[2], e[3]), 0.0, {"s": Vector3(e[4], e[5], e[4]), "solid": false, "shadow": false, "vis": 1600.0, "swap": {"ae_pane_lit": "fb_glass"}})
	for i in 7:
		if i != 3:
			far("wall_c", -78 + i * 26, 50, 418 - absf(i - 3.0) * 3.0, 1.0)

## Bays from a to b, level, running down into whatever is there.
func viaduct(p: Vector3, q: Vector3, n: int) -> void:
	var d := q - p
	var yaw := rad_to_deg(atan2(-d.z, d.x))
	var l := Vector2(d.x, d.z).length() / n
	for i in n:
		var c := p.lerp(q, (i + 0.5) / n)
		a.piece(self, "viaduct_b" if i % 3 == 1 else "viaduct", r.at(c.x, c.y, c.z), yaw, {"s": Vector3(l / 26.0, 1.0, 1.0), "solid": false, "vis": 1600.0})

func fall(e: Array) -> void:
	a.piece(self, "icefall_0", r.at(e[0], e[1], e[2]), 0.0, {"s": Vector3(e[5], e[5] * 1.4, e[5]), "solid": false, "vis": 900.0})
