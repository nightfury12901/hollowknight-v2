extends Node3D
## What stands beyond the walkable places: the mountains' smoke and lava, the citadel's towers, the far quarters of a city.

var r
var k
var g
var a

func build() -> void:
	# x, z, radius at the mouth, height
	for e in [[150, 430, 16, 200], [-140, 440, 9, 120], [196, 330, 10, 130]]:
		var y: float = r.terrain.height_at(e[0], e[1] + r.Z0)
		var cm := CylinderMesh.new()
		cm.bottom_radius = e[2]
		cm.top_radius = e[2] * 5.5
		cm.height = e[3]
		cm.radial_segments = 28
		cm.rings = 6
		cm.cap_top = false
		cm.cap_bottom = false
		var mi := MeshInstance3D.new()
		mi.mesh = cm
		mi.position = r.at(e[0] + e[3] * 0.16, y + e[3] * 0.5 - 4.0, e[1])
		mi.rotation_degrees.z = -18.0
		mi.material_override = a._surf("plume", {"seed": float(e[2])})
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		add_child(mi)
		a.sheet(self, r.at(e[0], y + 6.0, e[1]), Vector2(e[2] * 2.4, e[2] * 2.4), "lava", {"gain": 1.6})
	# rivers down the great mountain, and falls into the lake
	_run([[136, 422], [112, 412], [92, 396], [72, 380], [58, 362]], 7.0)
	_run([[150, 412], [146, 392], [150, 372]], 6.0)
	_run([[-128, 428], [-108, 412], [-88, 392], [-70, 372]], 5.0)
	_run([[182, 322], [172, 300], [176, 280]], 5.0)
	for e in [[-62, 128, 26, 6, 0, 1], [64, 226, 30, 7, -1, 0], [-78, 300, 34, 9, 1, 0], [94, 300, 28, 10, -1, 0]]:
		var top: Vector3 = r.at(e[0], e[2], e[1])
		a.lavafall(self, top, 2.0, Vector3(e[4], 0, e[5]).normalized(), e[3])
	# the citadel behind the citadel
	for e in [["keep", 0, 30, 512, 180, 1.15], ["spire", -34, 40, 500, 0, 1.25], ["spire", 36, 38, 498, 0, 1.15], ["ward_a", -58, 34, 470, 90, 1.0], ["ward_a", 60, 34, 468, 270, 1.0],
			["ward_c", -52, 26, 408, 90, 0.9], ["ward_c", 52, 26, 410, 270, 0.9], ["spire", -46, 24, 372, 0, 0.8], ["spire", 46, 24, 368, 0, 0.8],
			["ward_a", 172, 44, 300, 90, 0.8], ["spire", 174, 40, 344, 0, 0.7], ["spire", 170, 36, 264, 0, 0.6], ["ward_c", -152, 30, 296, 90, 0.8]]:
		a.piece(self, e[0], r.at(e[1], e[2], e[3]), e[4], {"s": e[5], "solid": false, "shadow": false, "vis": 900.0})
	for e in [[-70, 98, 10, 1.6], [58, 60, 24, 1.3], [-24, 82, 26, 0.9], [40, 104, 22, 1.2], [-94, 150, 12, 1.6], [118, 214, 14, 1.4], [-60, 238, 8, 1.3], [66, 256, 6, 1.1], [-150, 250, 20, 1.5]]:
		a.crag(self, r.at(e[0], e[2], e[1]), e[0] * 7.0, Vector3.ONE * 0.35 * e[3])

## Lava following the ground downhill.
func _run(pts: Array, w: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rows := []
	for i in range(pts.size() - 1):
		var n := 10
		for j in range(n + (1 if i == pts.size() - 2 else 0)):
			var p := Vector2(pts[i][0], pts[i][1]).lerp(Vector2(pts[i + 1][0], pts[i + 1][1]), j / float(n))
			var d := (Vector2(pts[i + 1][0], pts[i + 1][1]) - Vector2(pts[i][0], pts[i][1])).normalized()
			var s := Vector2(-d.y, d.x) * w * (0.5 + 0.18 * sin(rows.size() * 1.3))
			var row := []
			for q in [-1.0, -0.4, 0.4, 1.0]:
				var x: Vector2 = p + s * q
				row.append(r.on(x.x, x.y, 0.9 - absf(q) * 0.9))
			rows.append(row)
	for i in range(rows.size() - 1):
		for j in 3:
			for v in [rows[i][j], rows[i][j + 1], rows[i + 1][j + 1], rows[i][j], rows[i + 1][j + 1], rows[i + 1][j]]:
				st.add_vertex(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = a._surf("lava", {"size": 0.28, "gain": 1.25})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
