extends SceneTree
## Prints baked vertex-colour luminance per material inside a box (finds near-black terrain faces).
func _init() -> void:
	var lo := Vector3(-14, -50, -122)
	var hi := Vector3(14, 120, -104)
	var root := (load("res://assets/environments/last_sanctuary/sanctuary_terrain.glb") as PackedScene).instantiate()
	var stack: Array = [root]
	while stack.size():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		if n is MeshInstance3D and (n as MeshInstance3D).mesh:
			var mi := n as MeshInstance3D
			var xf := _global(mi)
			for s in mi.mesh.get_surface_count():
				var arr := mi.mesh.surface_get_arrays(s)
				var verts: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				var cols = arr[Mesh.ARRAY_COLOR]
				var mat := mi.mesh.surface_get_material(s)
				var name := mat.resource_name if mat else "?"
				if cols == null or (cols as PackedColorArray).size() == 0:
					print("VC ", name, " no vertex colours")
					continue
				var hist := [0, 0, 0, 0, 0]
				var cnt := 0
				for i in verts.size():
					var p := xf * verts[i]
					if p.x < lo.x or p.x > hi.x or p.z < lo.z or p.z > hi.z:
						continue
					var c: Color = cols[i]
					var l := c.get_luminance()
					hist[mini(int(l * 5.0), 4)] += 1
					cnt += 1
				print("VC ", mi.name, " ", name, " n=", cnt, " lum-hist(0-.2,.2-.4,..)=", hist)
	quit()

func _global(n: Node3D) -> Transform3D:
	var t := n.transform
	var p := n.get_parent()
	while p is Node3D:
		t = (p as Node3D).transform * t
		p = p.get_parent()
	return t
