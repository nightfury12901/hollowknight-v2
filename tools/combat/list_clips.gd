extends SceneTree
## Lists every animation in the models named after "--".
func _init() -> void:
	for p in OS.get_cmdline_user_args():
		var r = load(p)
		if r == null: print("CLIPS none ", p); continue
		var n: Node = r.instantiate()
		for a in n.find_children("*", "AnimationPlayer", true, false):
			var l := []
			for c in (a as AnimationPlayer).get_animation_list(): l.append("%s:%.1f" % [c, a.get_animation(c).length])
			print("CLIPS ", p.get_file(), " ", l.size(), " ", " ".join(l))
		n.free()
	quit()
