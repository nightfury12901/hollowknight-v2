extends SceneTree
## The valley's broadleaf trees as they are seen from far: one leaf card in four, each grown to cover what the others did.
## Makes hc_redtree_N_far.res beside each tree. Run with -s after changing a tree.
const KEEP := 4
func _init() -> void:
	var dir: String = (load("res://scripts/world/sanctuary/courtyard_art.gd") as Script).get_script_constant_map()["DIR"]
	for n in 3:
		var src := (load(dir + "hc_redtree_%d.glb" % n) as PackedScene).instantiate()
		for m in src.find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = m.mesh
			for i in mesh.get_surface_count():
				if String(mesh.surface_get_material(i).resource_name) != "hc_leaf": continue
				var a := mesh.surface_get_arrays(i)
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
				var up := PackedInt32Array()
				up.resize(v.size())
				for q in v.size(): up[q] = q
				for t in range(0, ix.size(), 3):
					for e in [[0, 1], [1, 2]]:
						var x := ix[t + e[0]]
						while up[x] != x: x = up[x]
						var y := ix[t + e[1]]
						while up[y] != y: y = up[y]
						up[maxi(x, y)] = mini(x, y)
				var cards := {}
				for t in range(0, ix.size(), 3):
					var r := ix[t]
					while up[r] != r: r = up[r]
					if not cards.has(r): cards[r] = PackedInt32Array()
					for e in 3: cards[r].append(ix[t + e])
				var out := PackedInt32Array()
				var k := 0
				for r in cards:
					k += 1
					if (k * 7919) % KEEP != 0: continue
					var seen := {}
					var mid := Vector3.ZERO
					for q in cards[r]: seen[q] = true
					for q in seen: mid += v[q] / seen.size()
					for q in seen: v[q] = mid + (v[q] - mid) * 1.8
					out.append_array(cards[r])
				print("tree %d surface %d: %d tris, %d cards -> %d tris" % [n, i, ix.size() / 3, cards.size(), out.size() / 3])
				# only the corners that are still used
				var at := {}
				var order := PackedInt32Array()
				for q in out.size():
					if not at.has(out[q]):
						at[out[q]] = order.size()
						order.append(out[q])
					out[q] = at[out[q]]
				a[Mesh.ARRAY_VERTEX] = v
				var was_n := v.size()
				for c in a.size():
					if a[c] == null or c == Mesh.ARRAY_INDEX: continue
					var per: int = a[c].size() / was_n
					var was = a[c].duplicate()
					a[c].resize(order.size() * per)
					for q in order.size():
						for p in per: a[c][q * per + p] = was[order[q] * per + p]
				a[Mesh.ARRAY_INDEX] = out
				var am := ArrayMesh.new()
				am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
				print("saved ", ResourceSaver.save(am, dir + "hc_redtree_%d_far.res" % n, ResourceSaver.FLAG_COMPRESS), "  surfaces in mesh ", mesh.get_surface_count(), " at ", m.transform)
		src.free()
	quit()
