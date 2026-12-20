extends SceneTree
## Plays clips on a character GLB and prints bone heights at given times (pose sanity check).
##   godot --headless -s res://tools/vareth/pose_probe.gd -- res://...glb Clip:time ...
var m: Node3D
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	m = (load(args[0]) as PackedScene).instantiate()
	root.add_child(m)
	call_deferred("_run", args.slice(1))

func _run(specs: Array) -> void:
	var ap := m.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	var sk := m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	for spec in specs:
		var parts := String(spec).split(":")
		ap.play(parts[0], 0.0)
		ap.seek(float(parts[1]), true)
		await process_frame
		var out := []
		for b in ["root", "hips", "head", "hand_l", "hand_r", "foot_l", "shin_l"]:
			var i := sk.find_bone(b)
			if i >= 0:
				var p := (sk.global_transform * sk.get_bone_global_pose(i)).origin
				out.append("%s(%.2f,%.2f,%.2f)" % [b, p.x, p.y, p.z])
		print("POSE ", spec, " cur=", ap.current_animation, " ", " ".join(out))
	quit()
