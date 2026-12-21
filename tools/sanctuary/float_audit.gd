extends Node
## Finds solid props that hover: a mesh whose underside sits clear of anything below it at every
## sample point (centre and four corners). Prints candidates nearest-first per area; it reports,
## it changes nothing. Run headless: res://tools/sanctuary/float_audit.tscn

const GAME_SCENE := "res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn"
var game: Node

func _ready() -> void:
	GameState.use_save_slot("float_audit")
	var path := GAME_SCENE
	if not ResourceLoader.exists(path):
		path = String(ProjectSettings.get_setting("application/run/main_scene"))
	game = load(path).instantiate()
	add_child(game)
	for i in range(40):
		await get_tree().physics_frame
	var root: Node = game.get("world_root")
	var space: PhysicsDirectSpaceState3D = game.player.get_world_3d().direct_space_state
	var found := 0
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if not m.is_visible_in_tree() or m.mesh == null:
			continue
		var bb: AABB = m.global_transform * m.get_aabb()
		if bb.position.x < -131.0:   # Vareth is audited separately
			continue
		if bb.size.y < 0.8 or bb.size.x * bb.size.z < 0.3 or bb.size.x > 30.0 or bb.size.z > 30.0:
			continue
		var low := bb.position.y
		var own: Array[RID] = []
		var host := m.get_parent()
		if host is CollisionObject3D:
			own.append((host as CollisionObject3D).get_rid())
		var pts := [Vector2(bb.get_center().x, bb.get_center().z)]
		for sx in [0.2, 0.8]:
			for sz in [0.2, 0.8]:
				pts.append(Vector2(bb.position.x + bb.size.x * sx, bb.position.z + bb.size.z * sz))
		var min_gap := INF
		for p in pts:
			var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, low + 0.4, p.y), Vector3(p.x, low - 6.0, p.y))
			q.exclude = own
			var hit := space.intersect_ray(q)
			var kit = game.get("region").kit if game.get("region") != null else null
			var gy0: float = (float(kit.gy(p.x, p.y)) if kit != null else low - 6.0) if hit.is_empty() else (hit["position"] as Vector3).y
			var gap: float = low - gy0
			min_gap = minf(min_gap, gap)
		# Hovering 0.25..4 m with nothing under any sample: a floating solid (lintels and roofs sit
		# higher; things on the ground read 0).
		if min_gap > 0.25 and min_gap < 4.0 and low < 40.0:
			found += 1
			var anc := m.get_parent()
			var chain := m.name
			for _i in range(3):
				if anc == null or anc == root:
					break
				chain = String(anc.name) + "/" + chain
				anc = anc.get_parent()
			print("FLOAT gap %.2f  at (%.1f, %.1f, %.1f) size (%.1f, %.1f, %.1f)  %s" % [min_gap, bb.get_center().x, low, bb.get_center().z, bb.size.x, bb.size.y, bb.size.z, chain])
	print("FLOAT_AUDIT candidates=", found)
	get_tree().quit()
