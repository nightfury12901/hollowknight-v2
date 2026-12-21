extends SceneTree
## Checks every imported Megascans GLB/FBX under a folder: mesh, triangles, generated LODs,
## PBR textures on the material, collision shapes and real-world size. Prints one line per asset:
##   MS_PROBE <path> tris=<n> lods=<n> albedo=<bool> normal=<bool> rough=<bool> ao=<bool>
##            alpha=<mode> collision=<shape types> size=<x,y,z m>
## Usage: godot --headless --path <project> --script res://tools/megascans/megascans_probe.gd -- [res://assets/megascans]

func _initialize() -> void:
	var root := "res://assets/megascans"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("res://"):
			root = a
	var files: Array[String] = []
	_walk(root, files)
	var bad := 0
	for f in files:
		bad += 0 if _probe(f) else 1
	print("MS_PROBE_DONE assets=", files.size(), " problems=", bad)
	quit()

func _walk(dir: String, out: Array[String]) -> void:
	var d := DirAccess.open(dir)
	if d == null:
		return
	for sub in d.get_directories():
		_walk(dir.path_join(sub), out)
	for f in d.get_files():
		if f.get_extension().to_lower() in ["glb", "gltf", "fbx"]:
			out.append(dir.path_join(f))

func _probe(path: String) -> bool:
	var ps := load(path) as PackedScene
	if ps == null:
		print("MS_PROBE ", path, " LOAD_FAILED")
		return false
	var inst := ps.instantiate()
	var tris := 0
	var lods := 0
	var tex := {"albedo": false, "normal": false, "rough": false, "ao": false}
	var alpha := "-"
	var shapes: Array[String] = []
	var aabb := AABB()
	var first := true
	for n in _all(inst):
		if n is MeshInstance3D and n.mesh != null:
			var m: Mesh = n.mesh
			for s in m.get_surface_count():
				var arr := m.surface_get_arrays(s)
				var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
				tris += idx.size() / 3 if idx.size() > 0 else (arr[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3
				var mat: Material = n.get_active_material(s)
				if mat is BaseMaterial3D:
					var bm := mat as BaseMaterial3D
					tex.albedo = tex.albedo or bm.albedo_texture != null
					tex.normal = tex.normal or (bm.normal_enabled and bm.normal_texture != null)
					tex.rough = tex.rough or bm.roughness_texture != null
					tex.ao = tex.ao or (bm.ao_enabled and bm.ao_texture != null)
					if bm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
						alpha = ["off", "blend", "scissor", "hash", "depth_prepass"][bm.transparency]
			lods = maxi(lods, _lod_count(m))
			var b: AABB = (n as MeshInstance3D).get_aabb()
			aabb = b if first else aabb.merge(b)
			first = false
		elif n is CollisionShape3D and n.shape != null:
			shapes.append(n.shape.get_class())
	inst.free()
	var ok: bool = tris > 0 and tex.albedo and tex.normal
	print("MS_PROBE ", path, " tris=", tris, " lods=", lods, " albedo=", tex.albedo, " normal=", tex.normal,
		" rough=", tex.rough, " ao=", tex.ao, " alpha=", alpha, " collision=", ",".join(shapes) if shapes.size() else "none",
		" size=", "%.2f,%.2f,%.2f" % [aabb.size.x, aabb.size.y, aabb.size.z], "" if ok else "  <-- PROBLEM")
	return ok

func _lod_count(m: Mesh) -> int:
	# ImporterMesh-generated LODs live on the ArrayMesh surfaces as index arrays per LOD.
	if m is ArrayMesh and m.get_surface_count() > 0:
		var rid := m.get_rid()
		var surf := RenderingServer.mesh_get_surface(rid, 0)
		var l = surf.get("lods", [])
		return (l as Array).size()
	return 0

func _all(n: Node) -> Array[Node]:
	var out: Array[Node] = [n]
	for c in n.get_children():
		out.append_array(_all(c))
	return out
