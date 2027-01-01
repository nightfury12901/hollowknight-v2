extends SceneTree
## How far a clip reaches: --who=kael --clip=Interact   prints the right hand, from the feet, through the clip.
func _initialize() -> void:
	_go.call_deferred()
func _go() -> void:
	await process_frame
	var o := {}
	for a in OS.get_cmdline_user_args():
		if a.contains("="): o[a.get_slice("=", 0).trim_prefix("--")] = a.get_slice("=", 1)
	for clip in String(o.get("clip", "Interact")).split(","):
		var n = load("res://scripts/story/actor.gd").new()
		root.add_child(n)
		if not n.setup(o.get("who", "kael")): break
		n.at(Vector3.ZERO, 0.0)
		for i in 11:
			n.hold(clip, i / 10.0)
			await process_frame
			await process_frame
			var h: Vector3 = n.bone_at("hand_r")
			var l: Vector3 = n.bone_at("hand_l")
			print("%s %.1f  right (%.2f %.2f %.2f)  left (%.2f %.2f %.2f)" % [clip, i / 10.0, h.x, h.y, h.z, l.x, l.y, l.z])
		n.queue_free()
	quit()
