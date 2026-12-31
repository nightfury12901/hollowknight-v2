extends Node3D
## What stands out in the sea beyond the walkable places: towers of the city that went under, arches, the far aqueduct.

var r
var k
var g
var a

func build() -> void:
	# piece, x, y, z, yaw, scale
	for e in [["spire", -46, -6, 128, 0, 0.62], ["spire", 104, -8, 150, 0, 0.7], ["ward_a", -112, -6, 142, 60, 0.55], ["ward_c", 108, -9, 118, 280, 0.6], ["keep", -72, -9, 232, 90, 0.55],
			["rotunda", 60, -5, 222, 0, 0.6], ["spire", -62, -9, 300, 0, 1.0], ["spire", 72, -9, 306, 0, 0.9], ["ward_a", -88, -7, 360, 90, 0.9], ["ward_a", 88, -7, 366, 270, 0.9],
			["spire", -58, -2, 398, 0, 1.15], ["spire", 58, -2, 398, 0, 1.15], ["keep", -98, -9, 424, 90, 0.8], ["keep", 100, -9, 430, 270, 0.8], ["tower", -46, -6, 330, 0, 0.6], ["tower", 46, -6, 330, 0, 0.6],
			["ward_c", 0, -14, 540, 180, 0.9], ["spire", -160, -9, 300, 0, 0.8], ["tower", 172, -7, 200, 0, 0.6], ["tower", 150, -9, 290, 0, 0.7]]:
		var o := {"s": e[5], "solid": false, "shadow": false, "vis": 800.0}
		if int(e[1]) % 3 == 0:
			o["tilt"] = Vector3(fmod(e[3] * 1.7, 9.0) - 4.0, 0, fmod(e[1] * 1.3, 9.0) - 4.0)
		a.piece(self, e[0], r.at(e[1], e[2], e[3]), e[4], o)
	# a line of the old aqueduct walking in from the hills and stopping
	for i in 6:
		if i == 3:
			continue
		a.piece(self, "aq", r.at(-150 + i * 15.0, 1.0, 296.0 + i * 3.0), -11.0, {"solid": false, "shadow": false, "vis": 700.0, "tilt": Vector3(0, 0, 5.0 if i == 4 else 0.0)})
	for e in [[-28, 96, 10, 1.2], [34, 70, 8, 1.4], [-88, 150, 6, 1.4], [96, 176, 4, 1.3], [-54, 214, 4, 1.2], [30, 224, 3, 1.0], [-30, 320, 4, 1.2], [36, 316, 4, 1.2], [-52, 470, 8, 1.6], [58, 476, 8, 1.7], [-26, 30, 20, 1.2], [30, 18, 20, 1.3]]:
		a.crag(self, r.at(e[0], e[2], e[1]), e[0] * 7.0, Vector3.ONE * 0.35 * e[3])
	for e in [[-70, 88, 1.0], [78, 100, 1.4], [-108, 214, 0.8], [40, 214, 1.0], [-20, 226, 0.7]]:      # great rings, half under
		var t := TorusMesh.new()
		t.inner_radius = 7.0 * e[2]
		t.outer_radius = 8.1 * e[2]
		var mi := MeshInstance3D.new()
		mi.mesh = t
		mi.material_override = a.m("bronze")
		mi.position = r.at(e[0], 11.0, e[1])
		mi.rotation_degrees = Vector3(78, e[0] * 3.0, 12)
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		add_child(mi)
