extends Node3D
## Loads the authored Last Sanctuary GLBs, builds collision from their naming suffixes,
## and batches repeated visual meshes into MultiMeshes for the Compatibility renderer.

const TERRAIN_GLB := "res://assets/environments/last_sanctuary/sanctuary_terrain.glb"
const ENVIRONMENT_GLB := "res://assets/environments/last_sanctuary/sanctuary_environment.glb"

var terrain_root: Node3D
var dressing_root: Node3D
var collision_count := 0
var batch_count := 0
## Optional Vector3(x, z, radius) circles in which generated dressing (trees, rocks, ruins) is
## removed so authored region architecture does not intersect it. Terrain is never touched.
var clear_zones: Array = []
var cleared_count := 0
## Optional material-name -> albedo multiplier. The authored GLB materials are white over vertex
## colour, so these tints carry the region palette (pine, bone granite, slate) into the ASCII pass.
var material_tints: Dictionary = {}
## Large dressing (boulders, ruined walls, standing stones) gets box colliders on this layer only.
## The player never collides with it (mask 1); the camera's probe does, so it cannot pass inside.
const CAMERA_BLOCK_LAYER := 2
const CAMERA_BLOCK_PREFIXES := ["Boulder", "RuinedWall", "AncientStone", "BrokenBridgeStub", "DeadTree", "Pine"]
var camera_block_count := 0

func _ready() -> void:
	terrain_root = _load_glb(TERRAIN_GLB, "GeneratedSanctuaryTerrain")
	if terrain_root != null:
		_apply_material_tints(terrain_root)
		add_child(terrain_root)
		collision_count += _build_named_collisions(terrain_root)

	dressing_root = _load_glb(ENVIRONMENT_GLB, "GeneratedSanctuaryDressing")
	if dressing_root != null:
		_apply_material_tints(dressing_root)
		add_child(dressing_root)
		cleared_count = _apply_clear_zones(dressing_root)
		collision_count += _build_named_collisions(dressing_root)
		camera_block_count = _build_camera_blockers(dressing_root)
		batch_count = _batch_repeated_visuals(dressing_root)

	print("SANCTUARY_WORLD terrain=", terrain_root != null,
		" dressing=", dressing_root != null,
		" static_collisions=", collision_count,
		" multimesh_batches=", batch_count,
		" cleared_dressing=", cleared_count,
		" camera_blockers=", camera_block_count)

func _apply_material_tints(scene_root: Node) -> void:
	if material_tints.is_empty():
		return
	var meshes: Array[MeshInstance3D] = []
	_mesh_instances(scene_root, meshes)
	var done := {}
	for mi in meshes:
		if mi.mesh == null:
			continue
		for i in mi.mesh.get_surface_count():
			var mat := mi.mesh.surface_get_material(i) as BaseMaterial3D
			if mat == null or not material_tints.has(mat.resource_name):
				continue
			if done.has(mat):
				if material_tints[mat.resource_name].has("rock_floor"):
					_lift_vertex_colours(mi, i, material_tints[mat.resource_name]["rock_floor"])
				continue
			done[mat] = true
			var t: Dictionary = material_tints[mat.resource_name]
			mat.albedo_color = t.get("albedo", mat.albedo_color)
			if t.has("roughness"):
				mat.roughness = t["roughness"]
			# Some baked vertex colours are near-black (steep cliff faces): they rendered as void
			# even in the unlit material pass. "vertex_lift" keeps the variation but raises its floor.
			if t.has("rock_floor"):
				_lift_vertex_colours(mi, i, t["rock_floor"])
			if t.has("vertex_lift"):
				mat.vertex_color_use_as_albedo = false
				mat.albedo_color = t["albedo"]
				if t.has("detail"):
					mat.detail_enabled = false

## Trees get a trunk-sized column (canopies stay soft); rocks and ruins get their oriented box.
func _build_camera_blockers(scene_root: Node3D) -> int:
	var meshes: Array[MeshInstance3D] = []
	_mesh_instances(scene_root, meshes)
	var count := 0
	for mi in meshes:
		if not is_instance_valid(mi) or mi.mesh == null:
			continue
		var name_s := String(mi.name)
		var match_prefix := ""
		for prefix in CAMERA_BLOCK_PREFIXES:
			if name_s.begins_with(prefix):
				match_prefix = prefix
				break
		if match_prefix.is_empty():
			continue
		var box := mi.mesh.get_aabb()
		var body := StaticBody3D.new()
		body.collision_layer = CAMERA_BLOCK_LAYER
		body.collision_mask = 0
		var cs := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		if match_prefix == "Pine" or match_prefix == "DeadTree":
			shape.size = Vector3(0.7, box.size.y * 0.55, 0.7)
			cs.position = Vector3(box.get_center().x, box.position.y + box.size.y * 0.275, box.get_center().z)
		else:
			if box.size.x < 1.0 and box.size.z < 1.0:
				continue
			shape.size = box.size * 0.9
			cs.position = box.get_center()
		# Bodies live on the scene root (batching frees the source meshes); scale goes into the shape.
		var xf := mi.global_transform
		var sc := xf.basis.get_scale()
		shape.size *= sc
		cs.position *= sc
		cs.shape = shape
		body.add_child(cs)
		scene_root.add_child(body)
		body.global_transform = Transform3D(xf.basis.orthonormalized(), xf.origin)
		count += 1
	return count

func _apply_clear_zones(scene_root: Node3D) -> int:
	if clear_zones.is_empty():
		return 0
	var meshes: Array[MeshInstance3D] = []
	_mesh_instances(scene_root, meshes)
	var removed := 0
	for mesh_instance in meshes:
		if not is_instance_valid(mesh_instance) or mesh_instance.name.begins_with("SanctuaryTerrain"):
			continue
		var p := mesh_instance.global_position
		for zone in clear_zones:
			var z: Vector3 = zone
			if Vector2(p.x - z.x, p.z - z.y).length() <= z.z:
				mesh_instance.get_parent().remove_child(mesh_instance)
				mesh_instance.free()
				removed += 1
				break
	return removed

const PACKED := "res://assets/packed/"
func _load_glb(path: String, root_name: String) -> Node3D:
	# A packed game holds models only in their imported form; the two read whole here travel as plain copies (make_release.py).
	var bytes := FileAccess.get_file_as_bytes(path if FileAccess.file_exists(path) else PACKED + path.get_file() + ".bin")
	if bytes.is_empty():
		push_error("Sanctuary GLB missing or empty: " + path)
		return null
	var document := GLTFDocument.new()
	var state := GLTFState.new()
	var error := document.append_from_buffer(bytes, "", state)
	if error != OK:
		push_error("Could not parse Sanctuary GLB %s (error %d)" % [path, error])
		return null
	var scene := document.generate_scene(state)
	if scene == null:
		push_error("Could not create scene from Sanctuary GLB: " + path)
		return null
	scene.name = root_name
	return scene

func _mesh_instances(node: Node, result: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		result.append(node as MeshInstance3D)
	for child in node.get_children():
		_mesh_instances(child, result)

func _build_named_collisions(scene_root: Node3D) -> int:
	var meshes: Array[MeshInstance3D] = []
	_mesh_instances(scene_root, meshes)
	var created := 0
	for mesh_instance in meshes:
		if not is_instance_valid(mesh_instance) or mesh_instance.mesh == null:
			continue
		var convex := mesh_instance.name.ends_with("-convcol")
		if not convex and not mesh_instance.name.ends_with("-col"):
			continue
		var faces := mesh_instance.mesh.get_faces()
		if faces.size() < 3:
			push_warning("Collision suffix has no triangle geometry: " + mesh_instance.name)
			continue

		var parent := mesh_instance.get_parent() as Node3D
		if parent == null:
			continue
		var original_transform := mesh_instance.transform
		var body := StaticBody3D.new()
		body.name = "Collision_" + mesh_instance.name.trim_suffix("-convcol").trim_suffix("-col")
		body.collision_layer = 1
		body.collision_mask = 1
		parent.add_child(body)
		body.transform = original_transform
		mesh_instance.reparent(body, false)
		mesh_instance.transform = Transform3D.IDENTITY

		var collision := CollisionShape3D.new()
		collision.name = "GeneratedCollisionShape"
		if convex:
			var shape := ConvexPolygonShape3D.new()
			shape.points = faces
			collision.shape = shape
		else:
			collision.shape = mesh_instance.mesh.create_trimesh_shape()
		body.add_child(collision)
		created += 1
	return created

func _inside_static_body(node: Node, stop: Node) -> bool:
	var parent := node.get_parent()
	while parent != null and parent != stop:
		if parent is StaticBody3D:
			return true
		parent = parent.get_parent()
	return false

func _batch_repeated_visuals(scene_root: Node3D) -> int:
	var meshes: Array[MeshInstance3D] = []
	_mesh_instances(scene_root, meshes)
	var groups: Dictionary = {}
	for source in meshes:
		if not is_instance_valid(source) or source.mesh == null or not source.visible:
			continue
		if source.name.ends_with("-col") or source.name.ends_with("-convcol"):
			continue
		if _inside_static_body(source, scene_root):
			continue
		var active_materials: Array[Material] = []
		var key := str(source.mesh.get_instance_id())
		for surface in range(source.mesh.get_surface_count()):
			var active_material := source.get_active_material(surface)
			active_materials.append(active_material)
			key += ":" + str(active_material.get_instance_id() if active_material != null else 0)
		if not groups.has(key):
			groups[key] = {
				"mesh": source.mesh,
				"materials": active_materials,
				"transforms": [],
				"sources": [],
				"casts_shadows": source.cast_shadow,
			}
		var group: Dictionary = groups[key]
		var scene_transform := scene_root.global_transform.affine_inverse() * source.global_transform
		(group["transforms"] as Array).append(scene_transform)
		(group["sources"] as Array).append(source)

	var batches := 0
	for key in groups:
		var group: Dictionary = groups[key]
		var sources: Array = group["sources"]
		if sources.size() < 2:
			continue
		var mesh := (group["mesh"] as Mesh).duplicate() as Mesh
		var materials: Array = group["materials"]
		for surface in range(mini(mesh.get_surface_count(), materials.size())):
			mesh.surface_set_material(surface, materials[surface])

		var transforms: Array = group["transforms"]
		var multimesh := MultiMesh.new()
		multimesh.transform_format = MultiMesh.TRANSFORM_3D
		multimesh.mesh = mesh
		multimesh.instance_count = transforms.size()
		var local_bounds := mesh.get_aabb()
		var bounds_min := Vector3(INF, INF, INF)
		var bounds_max := Vector3(-INF, -INF, -INF)
		for index in range(transforms.size()):
			var transform: Transform3D = transforms[index]
			multimesh.set_instance_transform(index, transform)
			var basis_scale := transform.basis.get_scale()
			var largest_scale := maxf(absf(basis_scale.x), maxf(absf(basis_scale.y), absf(basis_scale.z)))
			var radius := local_bounds.size.length() * maxf(largest_scale, 1.0) * 0.5 + 1.0
			bounds_min = bounds_min.min(transform.origin - Vector3.ONE * radius)
			bounds_max = bounds_max.max(transform.origin + Vector3.ONE * radius)
		multimesh.custom_aabb = AABB(bounds_min, bounds_max - bounds_min)

		var instance := MultiMeshInstance3D.new()
		instance.name = "Batched_" + str(batches).pad_zeros(2)
		instance.multimesh = multimesh
		instance.cast_shadow = group["casts_shadows"]
		scene_root.add_child(instance)
		for source in sources:
			source.queue_free()
		batches += 1
	return batches

## Baked vertex colours on steep terrain faces were near-black (luminance < 0.2 for most of the
## pass walls), so they read as void even in the unlit material pass. Lift steep faces toward a
## frost-rock grey, keeping the original variation; flat ground keeps its colours.
func _lift_vertex_colours(mi: MeshInstance3D, surface: int, rock: Color) -> void:
	var src := mi.mesh as ArrayMesh
	if src == null:
		return
	var arrays := src.surface_get_arrays(surface)
	var cols = arrays[Mesh.ARRAY_COLOR]
	var norms = arrays[Mesh.ARRAY_NORMAL]
	if cols == null or norms == null or (cols as PackedColorArray).is_empty():
		return
	var out := PackedColorArray(cols)
	for v in out.size():
		var n: Vector3 = norms[v]
		var steep := clampf((0.85 - n.y) / 0.5, 0.0, 1.0)
		var c: Color = out[v]
		var lum := c.get_luminance()
		var floor_mix := steep * clampf((0.45 - lum) / 0.45, 0.0, 1.0)
		out[v] = c.lerp(rock * (0.75 + lum), floor_mix)
	arrays[Mesh.ARRAY_COLOR] = out
	var mesh := ArrayMesh.new()
	for s in src.get_surface_count():
		if s == surface:
			mesh.add_surface_from_arrays(src.surface_get_primitive_type(s), arrays)
		else:
			mesh.add_surface_from_arrays(src.surface_get_primitive_type(s), src.surface_get_arrays(s))
		mesh.surface_set_material(s, src.surface_get_material(s))
	mi.mesh = mesh
