extends "res://tools/combat/combat_suite.gd"
## What a body meets on the floor of a boss's fight: a map of where Kael can stand, and the names of what stops him.
##   godot --headless --path . res://tools/combat/arena_scan.tscn -- --enc=sentinel --r=17
func _ready() -> void:
	GameState.use_save_slot("arena_scan")
	GameState.reset_progress()
	GameState.set_flag("cine.opening.seen")
	var enc := "sentinel"
	var far := 17.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--enc="): enc = a.substr(6)
		if a.begins_with("--r="): far = float(a.substr(4))
	game = (load(GAME_SCENE) as PackedScene).instantiate()
	add_child(game)
	await get_tree().create_timer(1.5).timeout
	var def: Dictionary = game.encounters[enc]
	var c: Vector3 = def["center"]
	var ground: float = game._enc_ground(def)
	var space: PhysicsDirectSpaceState3D = game.player.get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.38
	cap.height = 1.3
	var seen := {}
	var free := 0
	var all := 0
	var n := int(far)
	for iz in range(-n, n + 1):
		var row := ""
		for ix in range(-n, n + 1):
			var x := c.x + ix
			var z := c.z + iz
			if Vector2(ix, iz).length() > far:
				row += "  "
				continue
			var y := ground
			var down := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, ground + 0.7, z), Vector3(x, ground - 3.0, z), 1, [game.player.get_rid()]))
			if not down.is_empty():
				y = down["position"].y
			var q := PhysicsShapeQueryParameters3D.new()
			q.shape = cap
			q.transform.origin = Vector3(x, y + 0.36 + 0.65, z)      # a step of a third of a metre is only a step
			q.exclude = [game.player.get_rid()]
			var hits := space.intersect_shape(q, 6)
			all += 1
			if hits.is_empty():
				free += 1
				row += " ."
			else:
				row += " #"
				for h in hits:
					var o: Node = h["collider"]
					var s: Node = (o as CollisionObject3D).shape_owner_get_owner((o as CollisionObject3D).shape_find_owner(h["shape"])) if o is CollisionObject3D else o
					var key: String = String(o.get_path()).right(70) + "|" + str(s.global_position.snapped(Vector3.ONE * 0.1)) + "|" + (str(s.shape.size.snapped(Vector3.ONE * 0.1)) if s is CollisionShape3D and s.shape is BoxShape3D else (s.shape.get_class() + (" r%.1f h%.1f" % [s.shape.radius, s.shape.height] if s.shape is CylinderShape3D or s.shape is CapsuleShape3D else "") if s is CollisionShape3D else ""))
					seen[key] = int(seen.get(key, 0)) + 1
		print("MAP ", row)
	print("FREE %d of %d (%.0f%%)" % [free, all, 100.0 * free / all])
	for k in seen:
		print("BLOCK %d %s" % [seen[k], k])
	get_tree().quit()
