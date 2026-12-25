extends "res://tools/combat/combat_suite.gd"
## Each enemy in a real fight, through the game's own camera, at the top of an attack.
##   godot --path . --resolution 960x600 res://tools/combat/foe_shots.tscn -- --shots=DIR --only=foeshots|places

func _snap(id: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg(shots_dir.path_join(id + ".jpg"), 0.9)
	print("FS ", id)

func t_foeshots() -> void:
	var F = game.combat_dir.Foe
	for ty in F.TYPES:
		await fresh()
		var f = game.combat_dir.spawn_single(ty, Vector2(kpos().x + 1.0, kpos().z - 6.5), 180.0, {"leash": 60.0})
		f.wake()
		await _wait(0.5)
		game.combat.lock_target = f
		var t := now()
		while now() - t < 6.0:
			await get_tree().physics_frame
			game.player_health = 100.0
			if not f.atk.is_empty() and f.body.global_position.distance_to(game.player.global_position) < 9.0:
				break
		await _wait(0.45)
		await _snap(ty)

## The fights that belong to one place.
func t_places() -> void:
	for id in game.encounters:
		var d: Dictionary = game.encounters[id]
		var kind := String(d["kind"])
		if kind in ["ilyra"] or id in ["v_poacher_river", "v_husk_sanctum", "v_moth_sanctum", "shade_bastion"]:
			continue
		if not game.current_encounter.is_empty():
			game._end_encounter(false)
		var c: Vector3 = d["spawn"]
		var z := c + Vector3(0.0, 0.0, 6.0)
		if c.y == 0.0:
			z.y = game.hf.height_at(z.x, z.z)
		game._place_player(z + Vector3.UP * 0.95, 0.0)
		game.camera_yaw = 0.0
		await _wait(0.4)
		game.start_encounter(id)
		await _wait(1.6)
		game.player_health = 100.0
		if is_instance_valid(game.enemy):
			var to: Vector3 = game.enemy.global_position - game.player.global_position
			game.camera_yaw = atan2(-to.x, -to.z)
		await _wait(0.5)
		await _snap("at_" + String(id))

## The Astral Warden at each of its three appearances: Kael's view, and a closer one from the same side.
func t_warden() -> void:
	var w = game.aetherion.find_children("*", "Node3D", true, false).filter(func(n): return n.get("warden") != null or (n.get_script() != null and "SEEN" in n.get_script().get_script_constant_map()))[0]
	var space: PhysicsDirectSpaceState3D = game.player.get_world_3d().direct_space_state
	for i in w.SEEN.size():
		for j in 3:
			GameState.set_flag("warden.seen.%d" % (j + 1), j != i)
		w._walk = {}
		var from: Vector3 = w.SEEN[i][0]
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from + Vector3.UP * 6.0, from + Vector3.DOWN * 20.0))
		game._place_player((hit["position"] if not hit.is_empty() else from) + Vector3.UP * 1.0, 0.0)
		# look round slowly, as a player would, until it comes; then let it reach its stop
		var t := now()
		while w._walk.is_empty() and now() - t < 50.0:
			game.camera_yaw += 0.03
			await get_tree().physics_frame
		print("FS warden came after %.1f s" % (now() - t))
		t = now()
		while not w._walk.is_empty() and w._walk["to"] < 2 and now() - t < 20.0:
			await get_tree().physics_frame
		if w._walk.is_empty():
			print("FS warden did not come ", i)
			continue
		var at: Vector3 = w.warden.global_position
		var eye: Vector3 = game.player.global_position + Vector3.UP * 0.7
		var to: Vector3 = at - eye
		var block := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, at + Vector3.UP * 2.0, 0xffffffff, [game.player.get_rid()]))
		print("FS warden %d at %s, Kael %s, %.0f m, visible %s, sight line %s" % [i + 1, at, eye, to.length(), w.warden.visible, "clear" if block.is_empty() else "meets %s %s" % [block["collider"].name, block["position"]]])
		game.camera_yaw = atan2(-to.x, -to.z)
		await _wait(0.5)
		await _snap("warden%d_far" % (i + 1))
		var was := get_viewport().get_camera_3d()
		var cam := Camera3D.new()
		game.player.get_parent().add_child(cam)
		cam.fov = 45.0
		cam.look_at_from_position(at - to.normalized() * 22.0 + Vector3.UP * 3.0, at + Vector3.UP)
		cam.make_current()
		await _wait(0.2)
		await _snap("warden%d_near" % (i + 1))
		if was != null:
			was.make_current()
		cam.free()

## Where could the Warden stand? Level, empty ground, ranked by how much of the area around the trigger sees it.
func t_ridges() -> void:
	var w = game.aetherion.find_children("*", "Node3D", true, false).filter(func(n): return n.get_script() != null and "SEEN" in n.get_script().get_script_constant_map())[0]
	var space: PhysicsDirectSpaceState3D = game.player.get_world_3d().direct_space_state
	var ball := SphereShape3D.new()
	ball.radius = 3.0
	for i in w.SEEN.size():
		var c: Vector3 = w.SEEN[i][0]
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(c + Vector3.UP * 6.0, c + Vector3.DOWN * 20.0))
		var base: Vector3 = hit["position"]
		game._place_player(base + Vector3.UP, 0.0)
		await _wait(0.5)
		var eyes: Array[Vector3] = []
		for dx in range(-4, 5):
			for dz in range(-4, 5):
				var o := Vector3(dx, 0, dz) * float(w.SEEN[i][1]) / 5.5
				if o.length() > float(w.SEEN[i][1]):
					continue
				var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(base + o + Vector3.UP * 5.0, base + o + Vector3.DOWN * 5.0))
				if not h.is_empty() and h["normal"].y > 0.9:
					eyes.append(h["position"] + Vector3.UP * 1.7)
		var out := []
		for x in range(int(c.x) - 130, int(c.x) + 131, 6):
			for z in range(int(c.z) - 130, int(c.z) + 131, 6):
				var d := Vector2(x - c.x, z - c.z).length()
				if d < 30.0 or d > 130.0:
					continue
				var gh: float = w.r.terrain.height_at(x, z)
				if gh < base.y - 25.0 or gh > base.y + 45.0:
					continue
				var rough := 0.0
				for o in [Vector2(3, 0), Vector2(-3, 0), Vector2(0, 3), Vector2(0, -3)]:
					rough = maxf(rough, absf(w.r.terrain.height_at(x + o.x, z + o.y) - gh))
				if rough > 2.4:
					continue
				var q := PhysicsShapeQueryParameters3D.new()
				q.shape = ball
				q.transform.origin = Vector3(x, gh + 6.0, z)
				if not space.intersect_shape(q, 1).is_empty():
					continue
				var n := 0
				for e in eyes:
					if space.intersect_ray(PhysicsRayQueryParameters3D.create(e, Vector3(x, gh + 6.0, z))).is_empty():
						n += 1
				if n > 0:
					out.append([n, "%d%%(%d,%.0f,%d)d%.0f" % [100 * n / eyes.size(), x, gh, z, d]])
		out.sort_custom(func(p, r): return p[0] > r[0])
		print("FS ridge ", i + 1, " base ", base, " eyes ", eyes.size(), " spots ", out.size(), ": ", " ".join(out.slice(0, 40).map(func(v): return v[1])))

## Look round from a point: --at=x,y,z
func t_look() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--at="):
			for part in a.substr(5).split(";"):
				var v := part.split_floats(",")
				var at := Vector3(v[0], v[1], v[2])
				game._place_player(at, 0.0)
				var cam := Camera3D.new()
				game.player.get_parent().add_child(cam)
				cam.fov = 62.0
				cam.global_position = at + Vector3.UP * 1.7
				cam.make_current()
				await _wait(1.0)
				for q in 6:
					cam.rotation = Vector3(-0.08, q * PI / 3.0, 0)
					await _wait(0.15)
					await _snap("look_%d_%d_%d" % [int(at.x), int(at.z), q * 60])
				cam.free()

## Heights of whatever is on top, on a grid: --grid=x0,x1,z0,z1,step,from_y
func t_grid() -> void:
	for a in OS.get_cmdline_user_args():
		if not a.begins_with("--grid="):
			continue
		for part in a.substr(7).split(";"):
			var v := part.split_floats(",")
			game._place_player(Vector3(v[0], v[5], v[2]), 0.0)
			await _wait(0.4)
			var space: PhysicsDirectSpaceState3D = game.player.get_world_3d().direct_space_state
			var z := v[2]
			while z <= v[3]:
				var row := "FS z%4d " % int(z)
				var x := v[0]
				while x <= v[1]:
					var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x, v[5], z), Vector3(x, v[5] - 60.0, z), 0xffffffff, [game.player.get_rid()]))
					row += "%4d" % (int(round(h["position"].y)) if not h.is_empty() else 0)
					x += v[4]
				print(row)
				z += v[4]
