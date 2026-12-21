extends SceneTree
## Prints each clip's length and first/last key time for a character GLB (checks the event time base).
##   godot --headless -s res://tools/vareth/anim_probe.gd -- res://assets/characters/vareth/monarch_v3.glb
func _init() -> void:
	var args := OS.get_cmdline_user_args()
	for path in args:
		var m := (load(path) as PackedScene).instantiate()
		var ap := m.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
		for n in ap.get_animation_list():
			var a := ap.get_animation(n)
			var first := 1e9
			var last := -1.0
			for ti in a.get_track_count():
				if a.track_get_key_count(ti) > 0:
					first = minf(first, a.track_get_key_time(ti, 0))
					last = maxf(last, a.track_get_key_time(ti, a.track_get_key_count(ti) - 1))
			if n == "Sweep":
				for ti in a.get_track_count():
					if String(a.track_get_path(ti)).contains("upperarm_r") and a.track_get_key_count(ti) > 2:
						var ts := []
						for k in a.track_get_key_count(ti):
							var q: Quaternion = a.track_get_key_value(ti, k)
							ts.append("%.1f:%.0f" % [a.track_get_key_time(ti, k) * 24.0, rad_to_deg(q.get_angle())])
						print("SWEEP_KEYS ", a.track_get_path(ti), " frames*24: ", ts)
			print("CLIP %s %s len %.3f keys %.3f..%.3f tracks %d" % [path.get_file(), n, a.length, first, last, a.get_track_count()])
		m.free()
	quit()
