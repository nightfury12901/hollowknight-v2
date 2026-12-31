extends SceneTree
## Sorts the Monarch's second skin (monarch_growth.glb) into the pieces that can be torn off it, once, so that nothing has to
## be worked out in the middle of a fight.   godot --headless --path . -s tools/combat/bake_monarch_pieces.gd
## Writes assets/characters/cast/monarch_pieces.res: which triangles stay, and for each piece its triangles, its own mesh, the
## bone it hangs on and where a hand takes hold.
func _init() -> void:
	var sc: Node = load("res://assets/characters/cast/monarch_growth.glb").instantiate()
	var sk: Skeleton3D = sc.find_children("*", "Skeleton3D", true, false)[0]
	var mi: MeshInstance3D = sc.find_children("*", "MeshInstance3D", true, false)[0]
	var a := mi.mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var bo = a[Mesh.ARRAY_BONES]
	var w = a[Mesh.ARRAY_WEIGHTS]
	var n := v.size()
	var per: int = bo.size() / n
	var par := PackedInt32Array()
	par.resize(n)
	var seen := {}
	for i in n:
		var k := v[i].snapped(Vector3.ONE * 0.0005)
		if not seen.has(k):
			seen[k] = i
		par[i] = seen[k]
	var top := func(x: int) -> int:
		while par[x] != x:
			par[x] = par[par[x]]
			x = par[x]
		return x
	for t in range(0, ix.size(), 3):
		for q in 2:
			var x: int = top.call(ix[t])
			var y: int = top.call(ix[t + 1 + q])
			if x != y:
				par[x] = y
	var lumps := {}
	for i in n:
		var r: int = top.call(i)
		if not lumps.has(r):
			lumps[r] = {"n": 0, "c": Vector3.ZERO, "b": {}}
		var d: Dictionary = lumps[r]
		d["n"] += 1
		d["c"] += v[i]
		var best := 0
		for q in per:
			if w[i * per + q] > w[i * per + best]:
				best = q
		var bind: int = bo[i * per + best]
		var nm := String(mi.skin.get_bind_name(bind))
		if nm == "":
			nm = sk.get_bone_name(mi.skin.get_bind_bone(bind))
		d["b"][nm] = int(d["b"].get(nm, 0)) + 1
	var piece := {}      # lump -> piece
	var arcs := 0
	for r in lumps:
		var d: Dictionary = lumps[r]
		var c: Vector3 = d["c"] / float(d["n"])
		var bones: Array = d["b"].keys()
		var p := ""
		if bones == ["head"] and c.y > 4.12 and absf(c.x) > 0.25:
			p = "antler_p" if c.x > 0.0 else "antler_n"
		elif bones == ["shoulder_r"]:
			p = "branch_a" if c.z < -0.06 else "branch_b"
		elif bones == ["chest"] and int(d["n"]) > 280:
			p = "arc_%d" % arcs
			arcs += 1
		elif bones == ["forearm_l"]:
			p = "cuff_%d" % (0 if c.y > 2.22 else 1 if c.y > 2.02 else 2)
		if p != "":
			piece[r] = p
	var tris := {"": PackedInt32Array()}
	for t in range(0, ix.size(), 3):
		var p: String = piece.get(top.call(ix[t]), "")
		if not tris.has(p):
			tris[p] = PackedInt32Array()
		tris[p].append_array(PackedInt32Array([ix[t], ix[t + 1], ix[t + 2]]))
	var out := Resource.new()
	var info := {}
	var no: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var uv = a[Mesh.ARRAY_TEX_UV]
	var tg = a[Mesh.ARRAY_TANGENT]
	for p in tris:
		if p == "":
			continue
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var had := {}
		var pts := PackedVector3Array()
		for i in tris[p]:
			if not had.has(i):
				had[i] = pts.size()
				pts.append(v[i])
				st.set_normal(no[i])
				if uv != null: st.set_uv(uv[i])
				if tg != null: st.set_tangent(Plane(tg[i * 4], tg[i * 4 + 1], tg[i * 4 + 2], tg[i * 4 + 3]))
				st.add_vertex(v[i])
			st.add_index(had[i])
		var from := Vector3(0, 4.08, -0.25) if p.begins_with("antler") else Vector3(-0.95, 3.42, -0.05) if p.begins_with("branch") else Vector3(0, 2.95, -0.4)
		var by: Array = Array(pts)
		by.sort_custom(func(x, y): return x.distance_squared_to(from) < y.distance_squared_to(from))
		var mean := func(lo: float, hi: float) -> Vector3:
			var s := Vector3.ZERO
			var i0 := int(by.size() * lo)
			var i1 := maxi(i0 + 1, int(by.size() * hi))
			for i in range(i0, i1):
				s += by[i]
			return s / float(i1 - i0)
		info[p] = {"mesh": st.commit(), "bone": "head" if p.begins_with("antler") else "shoulder_r" if p.begins_with("branch") else "forearm_l" if p.begins_with("cuff") else "chest",
			"root": mean.call(0.0, 0.08), "grip": mean.call(0.45, 0.62), "tip": mean.call(0.95, 1.0)}
		print(p, " tris ", tris[p].size() / 3, " root ", info[p]["root"], " grip ", info[p]["grip"], " tip ", info[p]["tip"])
	print("stays ", tris[""].size() / 3)
	out.set_meta("tris", tris)
	out.set_meta("info", info)
	print("saved ", ResourceSaver.save(out, "res://assets/characters/cast/monarch_pieces.res", ResourceSaver.FLAG_COMPRESS))
	quit()
