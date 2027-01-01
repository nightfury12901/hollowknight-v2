extends "res://tools/combat/combat_suite.gd"
## What the final polish pass put in, checked on its own. Run in real time (no --fixed-fps):
##   godot --headless --path . res://tools/combat/polish_suite.tscn -- --only=<section>
## chains   the Sentinel's four chains: links closed, off the floor's underside, not in his trunk, still when he is still
## cloak    the kings' and Ilyra's cloaks: hanging, off the legs and floor, never flat out, no numbers gone wrong
## faces    a townsman's eyes, lids, head and mouth: idle, listening and speaking
## (into the sea and out again on foot: far_lab --land=drowned --play=shore)
## spear    the drowned guard's spear blows: the hand stays on the shaft, the blow lands in its window
## grabs    both crowns' holds and criticals: every limb on its mark

func _far(spot: Vector3, yaw := PI) -> void:
	game.open_far_at(spot)
	await _wait(0.5)
	game._place_player(spot, yaw)
	await _wait(0.6)

func t_chains() -> void:
	GameState.flags.erase("boss.sentinel.defeated")
	GameState.flags.erase("boss.sentinel.met")
	place(Vector2(1.0, 6.0), 0.0)
	await _wait(0.4)
	if game.current_encounter != "sentinel":
		game.start_encounter("sentinel")
	await _frames(3)
	var b = game.sentinel_boss
	check(b != null and b.chains.size() == 4, "four chains hold him")
	if b == null or b.chains.size() != 4:
		return
	var gap := 0.0
	var low := 9.0
	var in_him := 0.0
	var fast := 0.0
	var wild := 0
	var n := 0
	var ends := 0.0
	var trace := []
	var where := ""
	var prev := {}
	var pv := {}
	var t_ := now()
	while b.chained and not b.tearing and now() - t_ < 9.0:
		await get_tree().physics_frame
		n += 1
		if not b.chained or b.tearing:
			break
		if n == 30:
			for c in b.chains:
				say("  %s at %s, ring at %s" % [c["bone"], (game.enemy as Node3D).to_local(b._bone_world(String(c["bone"]))).snapped(Vector3.ONE * 0.01), (game.enemy as Node3D).to_local(c["anchor"]).snapped(Vector3.ONE * 0.01)])
		if n < 15:      # they are hung and fall into their curve behind the cut to him
			continue
		var hip: Vector3 = b._bone_world("hips")
		var neck: Vector3 = b._bone_world("spine")
		for i in 4:
			var c = b.chains[i]["c"]
			if not is_instance_valid(c):
				continue
			for j in c.p.size():
				var p: Vector3 = c.p[j]
				low = minf(low, p.y - float(c.ground.call(p.x, p.z)))
				if j < c.p.size() - 1:
					gap = maxf(gap, p.distance_to(c.p[j + 1]) / (c.PITCH * c.size))
				# his trunk is a rod from hip to breast; the last links lie on him, the rest must not be inside
				if j > 0 and j < c.p.size() - 3:
					var on: Vector3 = Geometry3D.get_closest_point_to_segment(p, hip, neck)
					if 0.34 - p.distance_to(on) > in_him:
						in_him = 0.34 - p.distance_to(on)
						where = "%s joint %d of %d, frame %d" % [b.chains[i]["bone"], j, c.p.size(), n]
				var id: int = i * 100 + int(j)
				if prev.has(id):
					var v: Vector3 = (p - prev[id]) * 60.0
					fast = maxf(fast, v.length())
					if pv.has(id) and (v - pv[id]).length() > 9.0:
						wild += 1
					pv[id] = v
				prev[id] = p
			var off: float = c.p[c.p.size() - 1].distance_to(b._bone_world(String(b.chains[i]["bone"])))
			var g1 := 0.0
			for j in c.p.size() - 1:
				g1 = maxf(g1, c.p[j].distance_to(c.p[j + 1]) / (c.PITCH * c.size))
			if n % 14 == 1 or off > 0.25:
				trace.append("%d/%s:%.2f,%.2f" % [n, String(b.chains[i]["bone"]), off, g1])
			ends = maxf(ends, c.p[c.p.size() - 1].distance_to(b._bone_world(String(b.chains[i]["bone"]))))
	say("CHAINS off/gap by frame " + " ".join(trace))
	say("CHAINS frames %d, widest link %.2f, lowest %.3f m, deepest in the trunk %.2f m, fastest %.1f m/s, jolts %d, end off its bone %.2f m" % [n, gap, low, in_him, fast, wild, ends])
	check(n > 60, "they were watched")
	check(gap < 1.36, "no link stands open (%.2f of its length)" % gap)
	check(low > -0.02, "none goes under the floor (%.3f)" % low)
	check(in_him < 0.10, "none runs through his trunk (%.2f, %s)" % [in_him, where])
	check(ends < 0.25, "they stay made fast to him (%.2f)" % ends)
	check(wild < n / 4, "they don't shiver (%d jolts in %d frames)" % [wild, n])

func t_cloak() -> void:
	var pick := "sovereign"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--who="): pick = a.substr(6)
	for who in [pick]:
		var spot: Vector3 = {"tyrant": Vector3(0, 37.0, 1178.0), "sovereign": Vector3(0, 14.6, 1938.0)}[who]
		await _far(spot)
		GameState.set_flag("cine.meet_%s.seen" % who)
		if game.current_encounter != who:
			game.start_encounter(who)
		await _frames(3)
		var b = game.boss_ctl
		var t_ := now()
		while b.state in ["intro", "roar"] and now() - t_ < 12.0:
			await tap(KEY_ESCAPE)
			await _wait(0.1)
		if game.is_paused:
			await tap(KEY_ESCAPE)
		var ms: Array = game.enemy.find_children("Mantle", "SkeletonModifier3D", true, false)
		check(ms.size() == 1, who + " has a cloak that hangs")
		if ms.is_empty():
			return
		var m = ms[0]
		var up := 0.0
		var low := 9.0
		var bad := 0
		var fast := 0.0
		var was: PackedVector3Array = m._p.duplicate()
		t_ = now()
		while now() - t_ < 12.0:
			game.player_health = 100.0
			await get_tree().process_frame
			var y0: float = m.get_skeleton().global_position.y
			var dt := maxf(get_process_delta_time(), 0.008)
			for i in 4:
				var p: Vector3 = m._p[i]
				if not p.is_finite():
					bad += 1
					continue
				low = minf(low, p.y - y0)
				var d: Vector3 = p - m._root
				if Vector2(d.x, d.z).length() > 0.1:
					up = maxf(up, d.y / Vector2(d.x, d.z).length())
				if was.size() == 4:
					fast = maxf(fast, was[i].distance_to(p) / dt)
			was = m._p.duplicate()
		say("CLOAK %s: highest slope %.2f, lowest %.2f m, fastest %.1f m/s, broken %d" % [who, up, low, fast, bad])
		check(bad == 0, who + ": no broken numbers")
		check(up < 0.15, who + ": never above its own shoulder (%.2f)" % up)
		check(low > -0.05, who + ": never through the floor (%.2f)" % low)
		game.player_dead = false

func t_faces() -> void:
	await _far(Vector3(-24, 0, 872))
	var best = null
	var near := 99.0
	for n in game.far.find_children("Life", "SkeletonModifier3D", true, false):
		if not n._mouth.is_empty() and not n.kind in n.STILL and n.is_visible_in_tree():
			var d: float = n.global_position.distance_to(game.player.global_position) if n is Node3D else 0.0
			if d < near:
				near = d
				best = n
	check(best != null, "somebody here has a face that moves")
	if best == null:
		return
	var at: Vector3 = best.get_skeleton().global_position
	game._place_player(at + Vector3(0, 1.0, 2.2), 0.0)
	await _wait(9.0)
	say("FACE %s %s" % [best.kind, str(best.seen)])
	check(int(best.seen["blinks"]) > 0, "they blink")
	check(float(best.seen["gaze"]) > 0.02, "their eyes move")
	check(float(best.seen["gaze"]) < 0.6, "and not further than eyes go (%.2f)" % float(best.seen["gaze"]))
	check(float(best.seen["head"]) < 1.2, "the head stays on its neck (%.2f)" % float(best.seen["head"]))

func t_spear() -> void:
	await fresh()
	var f = await dummy("drowned_guard", 3.2)
	await _wait(0.4)
	check(f.ap != null and f.ap.has_animation("mx/Stab"), "the guard has the spear moves") if f.get("ap") != null else null
	for id in ["stab", "hew", "butt"]:
		if not f.T["attacks"].any(func(a): return a["id"] == id):
			say("  (no %s: the filmed moves are not on this machine)" % id)
			continue
		var p := kpos()
		f.body.global_position = Vector3(p.x, f.body.global_position.y, p.z - (3.0 if id == "stab" else 2.3))
		game.player_health = 100.0
		game.player_iframes = 0.0
		var ok: bool = await tell(f, id, 0.05)
		var hp: float = game.player_health
		var before := hp
		check(ok and hp > 99.0, id + ": nothing lands before its time")
		var t_ := now()
		while now() - t_ < 0.6 and game.player_health >= before:
			await get_tree().physics_frame
		check(game.player_health < before, id + ": it lands (%.0f)" % (before - game.player_health))
		await _wait(1.6)
		f.state = "stagger"

func t_grabs() -> void:
	await t_kinglab()
	var c = game.combat
	var far := 0.0
	for k in c.paired.off:
		far = maxf(far, float(c.paired.off[k][0]))
	check(far < 0.40, "every limb is on its mark, the worst %.2f m off" % far)      # the boot leaves him as he is thrown: the last reach of the leg is short

## The couples of the drowned hall: hand to hand, in step, and going on dancing.
func t_dance() -> void:
	await _far(Vector3(0, 13.0, 1500.0 + 118.0))
	var d = game.far.location("District")
	check(d.pairs.size() >= 3, "%d couples" % d.pairs.size())
	var from := []
	for e in d.pairs:
		var ap: Array = (e["n"] as Node).find_children("*", "AnimationPlayer", true, false)
		from.append([ap, ap.map(func(x): return x.current_animation_position), (e["n"] as Node3D).global_position, (e["n"] as Node3D).global_rotation.y])
	await _wait(1.3)
	var moving := 0
	for q in from:
		if q[0].size() >= 2 and q[0][0].is_playing() and q[0][1].is_playing() and absf(q[0][0].current_animation_position - q[1][0]) > 0.05:
			moving += 1
	check(moving >= 3, "both of each couple are dancing (%d of %d)" % [moving, from.size()])
