extends Node
## Flood fill of the space Kael can really walk through, from a start point, using his body size.
## Answers "can you get from A to B on foot?" for indoor routes that no teleporting test covers.
##   walk_flood.tscn -- --from=x,y,z --box=x0,x1,z0,z1 --to=name:x,y,z ... [--flags=a,b]
const STEP := 0.5

func _v(s: String) -> Vector3:
	var q := s.split_floats(",")
	return Vector3(q[0], q[1], q[2])

func _ready() -> void:
	var from := Vector3.ZERO
	var box := PackedFloat64Array()
	var goals := {}
	var flags := PackedStringArray()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--from="): from = _v(a.trim_prefix("--from="))
		elif a.begins_with("--box="): box = a.trim_prefix("--box=").split_floats(",")
		elif a.begins_with("--flags="): flags = a.trim_prefix("--flags=").split(",")
		elif a.begins_with("--to="):
			var p := a.trim_prefix("--to=").split(":")
			goals[p[0]] = _v(p[1])
	GameState.use_save_slot("capture")      # never the player's own save
	GameState.reset_progress()
	var game: Control = load("res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn").instantiate()
	add_child(game)
	for i in 8: await get_tree().process_frame
	for f in flags: GameState.set_flag(f)
	if not flags.is_empty():
		game.region.refresh_from_state()
		if game.vareth != null: game.vareth.refresh_from_state()
	if from.x < -140.0: GameState.set_flag("door.vareth_far.open")
	game._place_player(from + Vector3(0, 1.0, 0), 0.0)
	for i in 10: await get_tree().physics_frame
	if OS.get_cmdline_user_args().has("--open-doors"):
		for n in game.find_children("*", "Node3D", true, false):
			if "door_id" in n:
				GameState.set_flag("door." + String(n.door_id) + ".open")
		for i in 200: await get_tree().physics_frame      # let every leaf finish moving
	for i in 30: await get_tree().physics_frame
	game.process_mode = Node.PROCESS_MODE_DISABLED
	var space: PhysicsDirectSpaceState3D = game.player.get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.4
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	q.exclude = [game.player.get_rid()]
	q.collision_mask = game.player.collision_mask
	for a in OS.get_cmdline_user_args():      # --hit=x,y,z : what fills Kael's body at this spot
		if a.begins_with("--hit="):
			var h := _v(a.trim_prefix("--hit="))
			q.transform = Transform3D(Basis(), h + Vector3(0, 1.35, 0))
			for res in space.intersect_shape(q, 6):
				var c: Node = res.collider
				var par := c.get_parent()
				print("FLOOD HIT ", h, " ", str(c.get_path()).right(90), " at ", (c as Node3D).global_position.snapped(Vector3.ONE * 0.1), " parent ", par.name, " ", par.get("door_id"))
	for a in OS.get_cmdline_user_args():      # --line=x0,z0,x1,z1,ytop : ground height every half metre
		if a.begins_with("--line="):
			var l := a.trim_prefix("--line=").split_floats(",")
			var p0 := Vector2(l[0], l[1])
			var p1 := Vector2(l[2], l[3])
			var txt := ""
			for i in range(int(p0.distance_to(p1) / STEP) + 1):
				var w := p0.move_toward(p1, i * STEP)
				var hr := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(w.x, l[4], w.y), Vector3(w.x, l[4] - 45.0, w.y), q.collision_mask, q.exclude))
				txt += " %.1f:%s" % [w.x if absf(p0.x - p1.x) > absf(p0.y - p1.y) else w.y, "VOID" if hr.is_empty() else "%.2f" % hr.position.y]
			print("FLOOD LINE", txt)
	var seen := {}
	var open: Array = [from]
	var void_edges := 0
	seen[Vector2i(roundi(from.x / STEP), roundi(from.z / STEP))] = from.y
	var head := 0
	while head < open.size() and head < 60000:
		var p: Vector3 = open[head]
		head += 1
		for d in [Vector3(STEP, 0, 0), Vector3(-STEP, 0, 0), Vector3(0, 0, STEP), Vector3(0, 0, -STEP)]:
			var n: Vector3 = p + d
			if n.x < box[0] or n.x > box[1] or n.z < box[2] or n.z > box[3]: continue
			var key := Vector2i(roundi(n.x / STEP), roundi(n.z / STEP))
			if seen.has(key): continue
			q.transform = Transform3D(Basis(), n + Vector3(0, 1.35, 0))
			if not space.intersect_shape(q, 1).is_empty(): continue
			var ray := PhysicsRayQueryParameters3D.create(n + Vector3(0, 1.2, 0), n + Vector3(0, -3.0, 0), q.collision_mask, q.exclude)
			var hit := space.intersect_ray(ray)
			if hit.is_empty():
				void_edges += 1
				if void_edges <= 6: print("FLOOD VOID at ", n)
				seen[key] = -999.0
				continue
			if hit.position.y - p.y > 0.9: continue
			seen[key] = hit.position.y
			open.append(Vector3(n.x, hit.position.y, n.z))
	for g in goals:
		var best := 1e9
		var at := Vector3.ZERO
		for o: Vector3 in open:
			var g3: Vector3 = goals[g]
			var dist := Vector2(o.x - g3.x, o.z - g3.z).length() + maxf(0.0, absf(o.y - g3.y) - 3.0)
			if dist < best:
				best = dist
				at = o
		print("FLOOD ", "PASS" if best < 1.6 else "FAIL", " ", g, " nearest=", snappedf(best, 0.1), " at ", at)
	if OS.get_cmdline_user_args().has("--map"):      # one character per half metre; # = reached
		for zi in range(int(box[2] / STEP), int(box[3] / STEP) + 1):
			var line := ""
			for xi in range(int(box[0] / STEP), int(box[1] / STEP) + 1):
				var c := Vector2i(xi, zi)
				line += "." if not seen.has(c) else ("V" if float(seen[c]) < -900.0 else "#")
			print("MAP %6.1f %s" % [zi * STEP, line])
	print("FLOOD SUMMARY cells=", open.size(), " void_edges=", void_edges)
	get_tree().quit()
