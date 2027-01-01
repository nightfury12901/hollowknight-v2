extends RefCounted
## A move that two bodies make together: a grab, a killing. Both are set to shared marks and one clock runs them, so a
## hand that takes hold of something has hold of it, and one view watches the whole of it with no cut.
## The boss describes it (see sentinel_boss.gd grab_move / kill_move):
##   secs   how long, with whatever is held after
##   feet   func(t) -> Transform3D   where Kael's feet are and the way he faces (-Z), world
##   body   func(t) -> [key, fade, clip, seconds, 1.0] or []   the move under it (kael_model.gd); [] = his own
##   limbs  func(t) -> {"hand_r","hand_l","foot_r","foot_l": world point, "blade": world direction, "w": 0..1}
##   tilt   func(t) -> Quaternion    how far he leans out of upright, his own space
##   beats  [[t, Callable], ...]     what happens when
##   eye, look  func(t) -> Vector3   the view; fov: func(t) -> float or a number
##   done   Callable

const Feel := preload("res://scripts/combat/feel.gd")
var c
var g
var on := false
var t := 0.0
var d := {}
var _n := 0
var _room := 1.0
var _way := 0.0      # how far round it has gone to find room, and where it is going
var _way_to := 0.0
var _way_t := 0.0
var off := {}      # the worst each limb was from its mark, and when (tests)
var stats := {"grabs": 0, "kills": 0, "locks": 0, "off_mark": 0.0, "blocked": 0, "frames": 0}

func setup(combat) -> void:
	c = combat
	g = combat.g

func begin(def: Dictionary, kind: String) -> void:
	if not def.has("secs"):      # a scene that could not be made must not hold the fight for ever
		push_error("paired: no scene")
		on = false
		g.motion_lock = false
		return
	d = def
	t = 0.0
	_n = 0
	off = {}
	_room = 1.0
	_way = 0.0
	_way_to = 0.0
	_way_t = 0.0
	on = true
	stats[kind] = int(stats[kind]) + 1
	c._end_attack()
	c.buffered = ""
	c._exec_wait = 0.0
	c.charging = false
	c.rmb_down = false
	c.act_name = ""
	c.stun_t = 0.0
	c.cam_roll = 0.0
	c.clash.flight = 0.0
	g.push_vel = Vector3.ZERO
	g.cam_shake = 0.0
	if not bool(d.get("hud", false)):
		c.finisher._quiet()
	g.motion_lock = true
	c.giant.g = g
	c.giant.shot(float(d["secs"]) + float(d.get("out", 0.9)), _eye, _look, {"fov": 46.0, "in": float(d.get("in", 0.55)), "out": float(d.get("out", 0.9)), "hold": false, "live": true})

func tick(delta: float) -> void:
	if not on:
		return
	if g.player_dead or not is_instance_valid(g.enemy):
		end()
		return
	t += delta
	g.player_iframes = maxf(g.player_iframes, 0.4)
	g.motion_lock = true
	g.push_vel = Vector3.ZERO
	g.player.velocity = Vector3.ZERO
	g.vertical_velocity = 0.0
	var x: Transform3D = (d["feet"] as Callable).call(minf(t, float(d["secs"])))
	g.player.global_position = x.origin + Vector3.UP * 0.9
	var f := -x.basis.z
	if Vector2(f.x, f.z).length() > 0.05:
		g.player.rotation = Vector3(0.0, atan2(-f.x, -f.z), 0.0)
	while on and _n < (d["beats"] as Array).size() and t >= float(d["beats"][_n][0]):
		_n += 1
		(d["beats"][_n - 1][1] as Callable).call()
	if on and t >= float(d["secs"]):
		end()

func end() -> void:
	if not on:
		return
	on = false
	g.motion_lock = false
	g.player_iframes = maxf(g.player_iframes, 0.5)
	c.finisher._loud()
	var done = d.get("done")
	if done is Callable:
		(done as Callable).call()

func tilt() -> Quaternion:
	return (d["tilt"] as Callable).call(t) if d.has("tilt") else Quaternion.IDENTITY

func body() -> Array:
	return (d["body"] as Callable).call(t)

## Called by kael_model once the move under it is in place.
func hold(m) -> void:
	if not d.has("limbs"):
		return
	var l: Dictionary = (d["limbs"] as Callable).call(t)
	var w := float(l.get("w", 1.0))
	if l.is_empty() or w <= 0.0:
		return
	var sk: Skeleton3D = m.sk
	var inv := sk.global_transform.affine_inverse()
	for n in [["foot_l", "thigh", "calf", "foot", "l", Vector3(0.25, 0.1, 1.0)], ["foot_r", "thigh", "calf", "foot", "r", Vector3(-0.25, 0.1, 1.0)],
			["hand_l", "upperarm", "lowerarm", "hand", "l", Vector3(0.8, -0.8, -0.3)], ["hand_r", "upperarm", "lowerarm", "hand", "r", Vector3(-0.8, -0.8, -0.3)]]:
		if not l.has(n[0]):
			continue
		var here := sk.get_bone_global_pose(int(m.bone[n[3] + "_" + n[4]])).origin
		var goal: Vector3 = here.lerp(inv * (l[n[0]] as Vector3), w)
		m._ik(n[1], n[2], n[3], n[4], goal, n[5])
		if w > 0.95:
			var got := sk.global_transform * sk.get_bone_global_pose(int(m.bone[n[3] + "_" + n[4]])).origin
			var miss: float = got.distance_to(l[n[0]])
			stats["off_mark"] = maxf(float(stats["off_mark"]), miss)
			if miss > float((off.get(n[0], [0.0, 0.0]) as Array)[0]):
				off[n[0]] = [snappedf(miss, 0.01), snappedf(t, 0.01)]
	if l.has("palm_l") and sk.find_bone("middle_01_l") >= 0:      # the way the fingers of his free hand point
		var hb := int(m.bone["hand_l"])
		var was := (sk.get_bone_global_pose(sk.find_bone("middle_01_l")).origin - sk.get_bone_global_pose(hb).origin).normalized()
		m._turn_global(hb, Quaternion.IDENTITY.slerp(Quaternion(was, (inv.basis * (l["palm_l"] as Vector3)).normalized()), w))
	if l.has("blade"):
		var gi := int(m.bone["grip_r"])
		var now := sk.get_bone_global_pose(gi).basis.y.normalized()
		var to: Vector3 = (inv.basis * (l["blade"] as Vector3)).normalized()
		m._turn_global(int(m.bone["hand_r"]), Quaternion.IDENTITY.slerp(Quaternion(now, to), w))
	if bool(l.get("both", false)):      # the off hand closes under the other on the hilt
		var gi2 := sk.get_bone_global_pose(int(m.bone["grip_r"]))
		m._ik("upperarm", "lowerarm", "hand", "l", sk.get_bone_global_pose(int(m.bone["hand_l"])).origin.lerp(gi2.origin - gi2.basis.y.normalized() * 0.13, w), Vector3(0.8, -0.8, -0.1))

# --- The view ------------------------------------------------------------------------------------------
func _look(_x: float) -> Vector3:
	return (d["look"] as Callable).call(t)

## Nothing solid between it and them: what is slim is faded (clear_view.gd). With a wall where it would stand it goes round
## to where there is room, and only then comes in: a lens a metre off him sees an arm and nothing else.
func _eye(_x: float) -> Vector3:
	var at := _look(0.0)
	var e: Vector3 = (d["eye"] as Callable).call(t)
	var sp: PhysicsDirectSpaceState3D = g._get_direct_space_state()
	var dt: float = g.get_process_delta_time()
	var want := 1.0
	if sp != null:
		var skip: Array[RID] = [g.player.get_rid()]
		if is_instance_valid(g.enemy):
			skip.append(g.enemy.get_rid())
		skip.append_array(g.clear_view.rids)
		_way_t -= dt
		if _way_t <= 0.0:
			_way_t = 0.15
			var best := -9.0
			for deg in [0.0, 25.0, -25.0, 50.0, -50.0, 80.0, -80.0, 115.0, -115.0, 150.0, -150.0]:
				var w := minf(_clear(sp, at, _round(at, e, deg), skip), 0.85) * 2.0 - absf(deg) * 0.0022 - absf(deg - _way_to) * 0.0022
				if w > best:
					best = w
					_way_to = deg
			if t < 0.2:      # it has not cut in yet: it can simply be there
				_way = _way_to
		_way = lerpf(_way, _way_to, 1.0 - exp(-dt * 5.0))
		e = _round(at, e, _way)
		want = maxf(0.35, _clear(sp, at, e, skip))
		stats["frames"] = int(stats["frames"]) + 1
		stats["blocked"] = int(stats["blocked"]) + (1 if want < 0.7 else 0)
	_room = minf(want, _room) if want < _room else lerpf(_room, want, 0.06)
	var fov = d.get("fov", 46.0)
	c.giant._s["fov"] = float((fov as Callable).call(t)) if fov is Callable else float(fov)
	return _off_steel(at + (e - at) * _room)

## The weapon of a giant that falls swings wide: the lens gives way to it.
func _off_steel(e: Vector3) -> Vector3:
	var b = c.duel.controller()
	if b == null or not b.has_method("weapon_at") or not "_tip" in b or b._hand < 0 or b._tip.length() < 0.2 or not is_instance_valid(b.skel):
		return e
	var x: Transform3D = b.skel.global_transform * b._drawn(b._hand)
	var p := Geometry3D.get_closest_point_to_segment(e, x * (b._tip * -b.butt()), x * b._tip)
	var far := e.distance_to(p)
	if far > 1.25 or far < 0.02:
		return e
	return p + (e - p) / far * 1.25

func _round(at: Vector3, e: Vector3, deg: float) -> Vector3:
	return at + (e - at).rotated(Vector3.UP, deg_to_rad(deg))

func _clear(sp: PhysicsDirectSpaceState3D, at: Vector3, e: Vector3, skip: Array[RID]) -> float:
	var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(at, e + (e - at).normalized() * 0.3, 1 | 2 | 8, skip))
	return 1.0 if h.is_empty() else clampf((at.distance_to(h["position"]) - 0.35) / at.distance_to(e), 0.0, 1.0)

## The side of a body with the most room for a view, +1 its right. `near` breaks a tie.
func open_side(centre: Vector3, right: Vector3, reach: float, near: float) -> float:
	var sp: PhysicsDirectSpaceState3D = g._get_direct_space_state()
	var best := near
	var most := -1.0
	for s in [near, -near]:
		var room := 1.0
		for a in [-0.5, 0.0, 0.5]:
			var to: Vector3 = centre + (right * s).rotated(Vector3.UP, a) * reach
			var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(centre, to, 1 | 2 | 8, [g.player.get_rid(), g.enemy.get_rid()])) if sp != null else {}
			if not h.is_empty():
				room = minf(room, centre.distance_to(h["position"]) / reach)
		if room > most + 0.12:
			most = room
			best = s
	return best
