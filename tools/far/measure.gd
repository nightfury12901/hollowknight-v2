extends SceneTree
## Where a weapon is fastest in each lent clip, for one of the cast. godot --headless --path . -s tools/far/measure.gd -- sorn people.glb MxGreatCut ...
func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var m := (load("res://assets/characters/cast/%s.glb" % a[0]) as PackedScene).instantiate() as Node3D
	root.add_child(m)
	await process_frame
	var ap: AnimationPlayer = m.find_children("*", "AnimationPlayer", true, false)[0]
	var sk: Skeleton3D = m.find_children("*", "Skeleton3D", true, false)[0]
	print("OWN ", ap.get_animation_list())
	var tip: Vector3 = preload("res://scripts/combat/hit_rig.gd").tip_of(m, sk, "hand_r", "x")
	print("TIP ", tip, " len ", tip.length(), " bones ", sk.get_bone_count())
	var ask := {}
	for i in range(2, a.size()):
		ask[a[i]] = a[i]
	if a.size() > 2:
		print("MISS ", preload("res://scripts/combat/lent_moves.gd").lend(m, ap, "res://assets/characters/mixamo/" + a[1], ask))
	var h := sk.find_bone("hand_r")
	for c in ask:
		if not ap.has_animation(c):
			continue
		var n := ap.get_animation(c).length
		ap.play(c, 0.0, 1.0)
		var was := Vector3.INF
		var sp := []
		var t := 0.0
		while t < n:
			ap.seek(t, true)
			var x := sk.global_transform * sk.get_bone_global_pose(h)
			var p := x * tip
			sp.append([0.0 if was == Vector3.INF else p.distance_to(was) * 60.0, t, p, x.origin])
			was = p
			t += 1.0 / 60.0
		var out := []
		for i in range(3, sp.size() - 3):
			if sp[i][0] > 9.0 and range(-3, 4).all(func(q): return sp[i + q][0] <= sp[i][0]):
				out.append("%.2f v%.0f tip(%.1f %.1f %.1f)" % [sp[i][1], sp[i][0], sp[i][2].x, sp[i][2].y, sp[i][2].z])
		print("%s len %.2f  %s" % [c, n, "  ".join(out)])
	quit()
