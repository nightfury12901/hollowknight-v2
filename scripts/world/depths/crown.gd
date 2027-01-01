extends RefCounted
## The Crown, whole but for the last join: a plain ring of old metal in seven pieces, with seven thorns.
static func build(h: Node3D, size := 1.0) -> void:
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("#8a6a36")
	gold.metallic = 0.9
	gold.roughness = 0.38
	for i in 7:
		var t0 := TAU * i / 7.0
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var gap := 0.10 if i == 6 else 0.02
		var n := 6
		for j in n:
			var a := t0 + (TAU / 7.0 - gap) * j / n
			var b := t0 + (TAU / 7.0 - gap) * (j + 1) / n
			var pa := Vector3(cos(a), 0, sin(a))
			var pb := Vector3(cos(b), 0, sin(b))
			for f in [[0.112, 0.128, 0.0, 0.034]]:
				var q := [pa * f[1], pb * f[1], pb * f[1] + Vector3.UP * f[3], pa * f[1] + Vector3.UP * f[3], pa * f[0], pb * f[0], pb * f[0] + Vector3.UP * f[3], pa * f[0] + Vector3.UP * f[3]]
				for e in [[0, 1, 2], [0, 2, 3], [5, 4, 7], [5, 7, 6], [3, 2, 6], [3, 6, 7], [4, 5, 1], [4, 1, 0]]:
					for v in e: st.add_vertex(q[v] * size)
		var m := t0 + TAU / 14.0      # its thorn
		var c := Vector3(cos(m), 0, sin(m)) * 0.120
		var s := Vector3(-sin(m), 0, cos(m)) * 0.020
		var o := Vector3(cos(m), 0, sin(m)) * 0.006
		var tip := c * 1.12 + Vector3.UP * (0.115 if i % 2 else 0.085)
		var up := Vector3.UP * 0.03
		for e in [[c - s + up + o, tip, c + s + up + o], [c + s + up - o, tip, c - s + up - o], [c + s + up + o, tip, c + s + up - o], [c - s + up - o, tip, c - s + up + o]]:
			for v in e: st.add_vertex(v * size)
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var mt := gold.duplicate() as StandardMaterial3D
		mt.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = mt
		mi.set_meta("no_grain", true)
		h.add_child(mi)
