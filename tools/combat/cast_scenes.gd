extends Node
## Every new character where it really stands in the game: a picture of each, and how far its feet are from the ground.
##   Godot --path . --resolution 960x600 res://tools/combat/cast_scenes.tscn -- --out=DIR [--region=vareth|aetherion|sanctuary]
const START := {"sanctuary": Vector3.INF, "vareth": Vector3(-308, 7.5, 2), "aetherion": Vector3(366, 85, -8)}

func _ready() -> void:
	var out := ""
	var region := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="): out = a.substr(6)
		if a.begins_with("--region="): region = a.substr(9)
	GameState.use_save_slot("capture_" + region)
	GameState.reset_progress()
	if region != "sanctuary":
		for f in ["boss.sentinel.defeated", "region.sanctuary.complete", "npc.nera.met"]: GameState.set_flag(f)
	if region == "aetherion":
		for f in ["boss.monarch.defeated", "boss.monarch.choice_made", "npc.halden.met", "npc.orin.done"]: GameState.set_flag(f)
	var game: Control = load("res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn").instantiate()
	add_child(game)
	for i in 20: await get_tree().process_frame
	if region != "sanctuary":
		game._place_player(START[region], 0.0)
		for i in 40: await get_tree().physics_frame
	var root: Node = game.player.get_parent()
	var cam := Camera3D.new()
	cam.fov = 42
	root.add_child(cam)
	var seen := {}
	var space: PhysicsDirectSpaceState3D = game.player.get_world_3d().direct_space_state
	for n in game.find_children("*", "Node3D", true, false):
		var f := String(n.scene_file_path)
		if not "characters/cast/" in f or f.get_file().begins_with("moth") or f.get_file().begins_with("warden"): continue
		var p: Vector3 = (n as Node3D).global_position
		var where := "aetherion" if p.x > 140.0 else ("vareth" if game.vareth != null and game.vareth.is_ancestor_of(n) else "sanctuary")
		var id := f.get_file().get_basename()
		var shown := (n as Node3D).is_visible_in_tree()
		var q := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.8, p + Vector3.DOWN * 6.0, 1)
		var h := space.intersect_ray(q)
		print("CS %s %s at %s shown=%s gap=%s" % [region, id, p.snapped(Vector3.ONE * 0.1), shown, "none" if h.is_empty() else str(snappedf(p.y - h.position.y, 0.01))])
		if seen.has(id) or not shown or out == "": continue
		seen[id] = [n, where]
	for id in seen:
		if not is_instance_valid(seen[id][0]): continue
		var n: Node3D = seen[id][0]
		var b := n.global_transform.basis.orthonormalized()
		var p := n.global_position
		game._place_player(p - b.z * 9.0 + Vector3.UP * 1.0, 0.0)
		var top := 1.8
		for m in n.find_children("*", "MeshInstance3D", true, false): top = maxf(top, (m as MeshInstance3D).get_aabb().end.y)
		for i in 30: await get_tree().process_frame
		p = n.global_position
		b = n.global_transform.basis.orthonormalized()
		game.player.visible = false
		for l in game.find_children("*", "CanvasLayer", true, false): (l as CanvasLayer).visible = false
		var best := 0.0
		for yaw in [0.35, -0.35, 0.9, -0.9, 0.0]:       # the first side with nothing in the way
			var d := (-b.z).rotated(Vector3.UP, yaw)
			var from := p + Vector3.UP * top * 0.75
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from + d * 0.7, from + d * top * 1.75, 1))
			var free := top * 1.75 if hit.is_empty() else from.distance_to(hit.position) - 0.2
			if free > best + 0.05:
				best = free
				cam.global_position = from + d * free
		cam.look_at(p + Vector3.UP * top * 0.56)
		cam.make_current()
		for i in 12:
			cam.make_current()
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		cam.get_viewport().get_texture().get_image().save_jpg(out.path_join(region + "_" + id + ".jpg"), 0.9)
	print("CS DONE ", region, " ", seen.size())
	get_tree().quit()
