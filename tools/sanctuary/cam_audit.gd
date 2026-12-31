extends Node
## Camera audit: reproduces camera-in-geometry and black-frame problems through the real game,
## the real camera code and the real SubViewport. For every case it places Kael, settles the
## camera, then reads the pre-ASCII render and reports:
##   WALL  - the frame is one flat surface (camera inside or against geometry)
##   DARK  - the frame is near-black
##   INSIDE- the camera point lies inside a large visual mesh (no collider stopped it)
## Usage (needs a window):
##   Godot --path . res://tools/sanctuary/cam_audit.tscn -- [--only=prefix] [--save=dir]

const GAME_SCENE := "res://scenes/visual_prototype/hollow_crown_pixel_ascii.tscn"
var game: Control
var only := ""
var save_dir := ""
var results: Array = []

## --peace: with the boss-fight fading off (clear_view.gd), as when no fight is on.
class Peace:
	extends "res://scripts/combat/clear_view.gd"
	func update(_g, _e: String) -> Array[RID]: return rids

func _ready() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.get_slice("=", 1)
		elif arg.begins_with("--save="):
			save_dir = arg.get_slice("=", 1)
			DirAccess.make_dir_recursive_absolute(save_dir)
	GameState.use_save_slot("capture")
	GameState.reset_progress()
	for f in ["boss.sentinel.defeated", "door.sanctum_seal.open", "door.archive_arena_east.open", "door.archive_arena_west.open", "door.archive_records.open", "door.ancient_way.open", "door.ancient_way_gorge.open", "door.vareth_waygate.open", "door.bastion_vault.open", "npc.ilyra.trial_passed"]:
		GameState.set_flag(f)
	game = (load(GAME_SCENE) as PackedScene).instantiate() as Control
	add_child(game)
	if "--peace" in OS.get_cmdline_user_args():
		game.clear_view = Peace.new()
	for i in range(4):
		await get_tree().process_frame
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	game.region.refresh_from_state()
	for c in _cases():
		if only != "" and not String(c["name"]).begins_with(only):
			continue
		await _run(c)
	var bad := 0
	for r in results:
		if r["flags"] != "":
			bad += 1
	print("CAM_AUDIT_DONE cases=", results.size(), " bad=", bad)
	get_tree().quit()

func _g(x: float, z: float) -> float:
	return game.hf.height_at(x, z) + 1.0

func _cases() -> Array:
	var cs: Array = []
	# The demo's cut points (as recorded), then the post-Vareth spawn.
	cs.append({"name": "demo_courtyard", "pos": Vector3(-1.0, 1.2, -16.0), "yaw": 180.0, "pitch": 16.0, "dist": 7.0})
	cs.append({"name": "demo_bastion", "pos": Vector3(-50.5, 0.6, 32.0), "yaw": 90.0, "pitch": 30.0, "dist": 7.5})
	cs.append({"name": "demo_bells", "pos": Vector3(-34.0, -21.0, 33.0), "yaw": 0.0, "pitch": 14.0, "dist": 6.0})
	cs.append({"name": "demo_sanctum", "pos": Vector3(0.0, -23.0, 14.0), "yaw": 0.0, "pitch": 4.0, "dist": 6.5})
	cs.append({"name": "demo_gorge", "pos": Vector3(-116.5, _g(-116.5, -12.0), -12.0), "yaw": 90.0, "pitch": 12.0, "dist": 6.5})
	cs.append({"name": "demo_vareth_spawn", "pos": Vector3(-114.0, _g(-114.0, -12.0) + 0.2, -12.0), "yaw": 90.0, "pitch": 14.0, "dist": 6.0})
	# Sweeps: 8 view directions at each point, default pitch / distance.
	var sweep := {
		"sw_approach": [Vector3(1.5, 0, -100), Vector3(1.5, 0, -90), Vector3(1.5, 0, -80)],
		"sw_courtyard": [Vector3(0, 0, -24), Vector3(-6, 0, -30), Vector3(0, 0, 3), Vector3(-30, 0, 30)],
		"sw_bastion": [Vector3(-33, 0, 26), Vector3(-44, 0, 26), Vector3(-51, 0.6, 32), Vector3(-58, 0, 38), Vector3(-62, 0, 32)],
		"sw_gorge": [Vector3(-106, 0, -10), Vector3(-110, 0, -11), Vector3(-112, 0, -10.6), Vector3(-115, 0, -12), Vector3(-118, 0, -12)],
		"sw_sanctum": [Vector3(0, -23, 14), Vector3(0, -23, 0), Vector3(0, -23, -7), Vector3(-12, -23, 4), Vector3(12, -23, 4), Vector3(-7.5, -23, 15), Vector3(10, -23, 14), Vector3(-12, -23, -16)],
		"sw_bells": [Vector3(-34, -21, 33), Vector3(-34, -21, 24), Vector3(-42, -21, 29), Vector3(-26, -21, 29)],
		"sw_archive": [Vector3(0, -17, 74), Vector3(-16, -21, 20)],
		"sw_crypt": [Vector3(-47.5, -9.8, 32)],
		"sw_way": [Vector3(-119.0, 0, -12), Vector3(-124.0, 8.4, -12.0), Vector3(-134.0, 6.5, -12.0), Vector3(-146.0, 4.8, -12.0)],
	}
	for key in sweep:
		var pts: Array = sweep[key]
		for i in range(pts.size()):
			var p: Vector3 = pts[i]
			if p.y == 0.0:
				p.y = _g(p.x, p.z)
			for k in range(8):
				cs.append({"name": "%s_%d_y%d" % [key, i, k * 45], "pos": p, "yaw": float(k * 45), "pitch": 14.0, "dist": 6.0})
	return cs

func _run(c: Dictionary) -> void:
	var yaw := deg_to_rad(float(c["yaw"]))
	game._place_player(c["pos"], yaw)
	game.player.velocity = Vector3.ZERO
	game.camera_yaw = yaw
	game.camera_pitch = deg_to_rad(float(c["pitch"]))
	game.camera_distance = float(c["dist"])
	game._update_zone(1.0)
	game._update_camera(1.0)
	for i in range(3):
		await get_tree().process_frame
	game._update_camera(1.0)
	await get_tree().process_frame
	await get_tree().process_frame
	var img: Image = game.render_viewport.get_texture().get_image()
	img.resize(96, 54, Image.INTERPOLATE_BILINEAR)
	var n := 0
	var sum := 0.0
	var sum2 := 0.0
	var dark := 0
	for y in range(54):
		for x in range(96):
			var col := img.get_pixel(x, y)
			var l := col.get_luminance()
			sum += l
			sum2 += l * l
			n += 1
			if l < 0.035:
				dark += 1
	var mean := sum / n
	var sd := sqrt(maxf(0.0, sum2 / n - mean * mean))
	var flags := ""
	if sd < 0.035 and mean > 0.04:
		flags += "WALL "
	if float(dark) / n > 0.7:
		flags += "DARK "
	var cam: Vector3 = game.camera.global_position
	var inside := _meshes_containing(cam)   # informational only (bounds include arch openings)
	var focus: Vector3 = game.player.global_position + Vector3.UP * game.CAMERA_PIVOT_HEIGHT
	# THROUGH: something solid (gameplay or camera collision) lies between Kael's body and the camera.
	var space: PhysicsDirectSpaceState3D = game._get_direct_space_state()
	var body: Vector3 = game.player.global_position + Vector3.UP * 0.6
	var ex: Array[RID] = [game.player.get_rid()]
	if is_instance_valid(game.enemy):
		ex.append(game.enemy.get_rid())   # the camera passes enemies on purpose
	var q := PhysicsRayQueryParameters3D.create(body, cam, 1 | 2, ex)
	q.hit_back_faces = true
	var hit := space.intersect_ray(q)
	var through := ""
	if not hit.is_empty():
		var col: Node = hit["collider"]
		through = String(col.name) + "<" + String(col.get_parent().name) + "> at " + str(hit["position"])
		for sc in col.get_children():
			if sc is CollisionShape3D and (sc as CollisionShape3D).shape is BoxShape3D:
				through += " box=" + str(((sc as CollisionShape3D).shape as BoxShape3D).size) + "@" + str((sc as CollisionShape3D).global_position)
		# a ray from the body can graze the pivot's own wall; only count real occlusion
		if body.distance_to(hit["position"]) < body.distance_to(cam) - 0.05:
			flags += "THROUGH "
			var c_: CollisionObject3D = hit["collider"]
			print("DBG layer ", c_.collision_layer, " path ", String(c_.get_path()).right(90), " sweep ", game._cam_sweep(space, focus, cam, ex), " focus ", focus, " ovl ", game._cam_overlaps(space, focus, ex), " enc ", game.current_encounter, " cine ", game.cinematic.active, " rids ", game.clear_view.rids.size(), " boss shot ", game.combat.giant.playing())
	inside.append("hit=" + through)
	var r := {"name": c["name"], "flags": flags.strip_edges(), "cam": cam, "len": cam.distance_to(focus), "mean": mean, "sd": sd, "inside": inside}
	results.append(r)
	if flags != "":
		flags += "[fight:%s] " % game.current_encounter if String(game.current_encounter) != "" else ""
		print("CAM BAD %-28s %-16s len=%.2f mean=%.3f sd=%.3f cam=%s inside=%s" % [c["name"], flags, r["len"], mean, sd, str(cam), str(inside)])
		if save_dir != "":
			game.render_viewport.get_texture().get_image().save_png(save_dir.path_join(String(c["name"]) + ".png"))
	else:
		print("CAM ok  %-28s len=%.2f" % [c["name"], r["len"]])

## Large visual meshes whose (oriented) bounds contain the camera point.
func _meshes_containing(p: Vector3) -> Array:
	var out: Array = []
	for mi in game.render_viewport.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m == null or not m.is_visible_in_tree() or m.mesh == null:
			continue
		var mat := m.material_override as BaseMaterial3D
		if mat != null and mat.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
			continue   # light shafts, glows: not solid
		var aabb := m.mesh.get_aabb()
		# Skip tiny props, collision-debug meshes and valley-sized meshes (terrain, sky).
		if aabb.get_volume() < 0.5 or String(m.name).ends_with("-col") or aabb.get_longest_axis_size() * m.global_transform.basis.get_scale().x > 60.0:
			continue
		var local := m.global_transform.affine_inverse() * p
		if aabb.grow(-0.02).has_point(local):
			var nm := String(m.name)
			if nm.begins_with("@"):
				nm = String(m.get_parent().name) + "/" + nm
			out.append(nm)
			if out.size() >= 4:
				break
	return out
