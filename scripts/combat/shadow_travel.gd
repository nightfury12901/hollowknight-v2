extends RefCounted
## Shadow Step (C). Kael goes down into his own shadow, the shadow runs along the ground, and he comes up out of it.
##   no direction, or toward a foe   he rises out of that foe's shadow, behind its back
##   any other direction             the shadow runs that way; where there is no room it takes the foe's shadow after all
## The shadow passes under whatever stands in the way (stones, statues, the foe itself), never through a wall.
## Nothing can touch him from the press until he is up. `--old-dodge`: the step and the roll there were before.
const SINK := 0.11
const RISE := 0.17
const LONG := 5.4            # metres, when it only runs
const SHORT := 2.2           # less room than this is no room
const ROUND := [2.0, 1.2]   # he comes up at least this far from where he went down, if there is any such place
const REACH := 10.0          # how far off a foe's shadow can be
const AGAIN := 0.75
const TINT := Color(0.52, 0.34, 1.0)      # never red: red on the ground is somebody else's blow
const AFTER := 0.10          # still untouchable this long once he is up

var c
var g
var on := false
var t := 0.0
var way := 0.14
var from := Vector3.ZERO
var to := Vector3.ZERO
var foe = null
var sunk := 0.0              # 0 standing .. 1 gone (kael_model.gd)
var _last := Vector3.ZERO
var _eye_t := 9.0
var _eye_from := Vector3.ZERO
var _eye_side := 1.0
var _up := false
var log := {"foe": 0, "run": 0, "stay": 0}

static func off() -> bool: return OS.get_cmdline_user_args().has("--old-dodge")

func setup(combat) -> void:
	c = combat
	g = combat.g

func total() -> float: return SINK + way + RISE
func hidden() -> bool: return on and t < SINK + way

## Begins, for a press with this direction (ZERO: none).
func begin(want: Vector3) -> void:
	from = g.player.global_position
	foe = _whose(want)
	var at := Vector3.INF
	if foe != null:
		at = _behind(foe)
	if at == Vector3.INF:
		foe = null
		at = _along(want if want != Vector3.ZERO else c._fwd())
		if at == Vector3.INF:      # cornered: out by the nearest shadow there is
			foe = _nearest(12.0)
			at = _behind(foe) if foe != null else Vector3.INF
			if at == Vector3.INF:
				foe = null
				at = _along(want if want != Vector3.ZERO else c._fwd(), true)
	log["foe" if foe != null else "run" if at != Vector3.INF else "stay"] += 1
	to = at if at != Vector3.INF else from
	on = true
	t = 0.0
	_up = false
	_last = from
	var d := Vector3(to.x - from.x, 0.0, to.z - from.z)
	way = clampf(0.08 + d.length() * 0.012, 0.09, 0.20)
	c.dodge_dir = d.normalized() if d.length() > 0.3 else c._fwd()
	g.push_vel = Vector3.ZERO
	var ground := from + Vector3.DOWN * 0.88
	_pool(ground, c.dodge_dir, Vector2(2.1, 2.1), 0.07, SINK + 0.10, 0.20)
	c.fx.shroud(ground, 1.3, 0.34, TINT, 1.2)
	var end := to + Vector3.DOWN * 0.88
	if foe != null:      # the foe's own shadow reaches out to where he will stand
		var n: Node3D = foe.node()
		var b := Vector3(end.x - n.global_position.x, 0.0, end.z - n.global_position.z)
		_pool(end - b * 0.42, b.normalized(), Vector2(1.9 + float(foe.radius()) * 0.6, b.length() * 1.15 + 2.0), SINK + way * 0.6, 0.16, 0.34)
	else:
		_pool(end, c.dodge_dir, Vector2(2.2, 2.2), SINK + way * 0.8, 0.14, 0.30)
	if d.length() > 1.0:
		_runner(ground, end)
	c.sfx("whoosh_heavy", from, -7.0, 0.72)
	if foe != null:
		_eye_t = 0.0
		_eye_from = g.cam_focus
		_eye_side = c.side

const EYE := 0.60
## The lens goes round the foe while he goes under it, looking at it all the way (never through it).
func eye_on() -> bool:
	return _eye_t < EYE and foe != null and foe.alive() and is_instance_valid(foe.node())

func eye(focus: Vector3) -> Vector3:
	var k := smoothstep(0.0, 1.0, _eye_t / EYE)
	var o: Vector3 = foe.node().global_position
	var a := _eye_from - o
	var b := focus - o
	if on:
		b += to - g.player.global_position
	var a0 := atan2(a.x, a.z)
	var way_round := wrapf(atan2(b.x, b.z) - a0, -PI, PI)
	if absf(way_round) > 2.8 and signf(way_round) != _eye_side:      # straight behind: round the side his shoulder is on
		way_round += TAU * _eye_side
	var r := lerpf(_flat_len(a), _flat_len(b), k)
	r = maxf(r, minf(float(foe.radius()) + 1.2, maxf(_flat_len(a), _flat_len(b))))
	var ang := a0 + way_round * k
	var at := Vector3(o.x + sin(ang) * r, lerpf(_eye_from.y, o.y + b.y, k), o.z + cos(ang) * r)
	g.camera_yaw = lerp_angle(g.camera_yaw, atan2(at.x - o.x, at.z - o.z) + c.view_off, 0.5 if _eye_t < 0.1 else 1.0)
	return at

func _process_gone() -> bool:
	return g.player_dead or g.motion_lock or c.paired.on or c.stunned()

func tick(delta: float) -> void:
	_eye_t += delta
	if on and _process_gone():
		if g.player.global_position.distance_to(_last) < 1.0 and t > SINK:
			g.player.global_position = to
		_end()

## Instead of his own walking while it lasts (sanctuary_game.gd _move_player).
func move(delta: float) -> void:
	t += delta
	var p: CharacterBody3D = g.player
	p.velocity = Vector3.ZERO
	g.vertical_velocity = 0.0
	g.airborne_t = 0.0
	var k := clampf((t - SINK) / way, 0.0, 1.0)
	p.global_position = from.lerp(to, smoothstep(0.0, 1.0, k))
	_last = p.global_position
	if t < SINK:
		sunk = pow(t / SINK, 1.5)
	elif k < 1.0:
		sunk = 1.0
	else:
		if not _up:
			_up = true
			if foe != null and foe.alive() and is_instance_valid(foe.node()):
				g._face_direction(c._flat(foe.node().global_position - to).normalized(), 0.0, true)
			elif c.lock_target == null:
				g._face_direction(c.dodge_dir, 0.0, true)
			c.fx.shroud(to + Vector3.DOWN * 0.88, 1.5, 0.42, TINT, 1.5)
			c.sfx("whoosh_heavy", to, -9.0, 1.25)
		sunk = pow(1.0 - clampf((t - SINK - way) / RISE, 0.0, 1.0), 1.8)
		if t >= total():
			_end()

func _end() -> void:
	on = false
	sunk = 0.0
	g.vertical_velocity = -1.5
	g.dodge_time = 0.0
	if c.buffered in ["light", "heavy"] and c.buffer_t > 0.0 and not c.stunned():
		c._consume_buffer()

# ------------------------------------------------------------------------------------------------ where to
func _nearest(reach: float):
	var best = null
	var d := reach
	for q in c.targets():
		if c.gap_to(q) < d and absf(q.node().global_position.y - from.y) < 3.0 + float(q.height()) * 0.5:
			d = c.gap_to(q)
			best = q
	return best

func _whose(want: Vector3):
	var q = c.lock_target if c.lock_target != null and c.lock_target.alive() else null
	if q == null or c.gap_to(q) > REACH:
		q = null
		var score := INF
		for o in c.targets():
			var rel: Vector3 = c._flat(o.node().global_position - from)
			if c.gap_to(o) > REACH:
				continue
			var s: float = c.gap_to(o)
			if want != Vector3.ZERO:
				s += 6.0 * (1.0 - want.dot(rel.normalized()))
			if s < score:
				score = s
				q = o
	if q == null or want == Vector3.ZERO:
		return q
	var toward: float = want.dot(c._flat(q.node().global_position - from).normalized())
	return q if toward > (0.5 if c.lock_target == q or q.boss() else 0.8) else null

## Behind its back, or as near to behind as there is room.
func _behind(q) -> Vector3:
	var n: Node3D = q.node()
	var f: Vector3 = q.face if "face" in q else -n.global_transform.basis.z
	f = Vector3(f.x, 0.0, f.z)
	f = f.normalized() if f.length() > 0.1 else c._flat(from - n.global_position).normalized()
	for far in [1.45, 2.1, 1.5]:
		for a in [0.0, 30.0, -30.0, 60.0, -60.0, 90.0, -90.0, 120.0, -120.0]:
			var p: Vector3 = n.global_position - f.rotated(Vector3.UP, deg_to_rad(a)) * (float(q.radius()) + far)
			p = _stand(Vector3(p.x, from.y, p.z), 3.0)
			if p != Vector3.INF and _flat_len(p - from) > float(ROUND[0] if far != 1.5 else ROUND[1]) and _reach(from, p):
				return p
	return Vector3.INF

func _along(d: Vector3, any := false) -> Vector3:
	var best := Vector3.INF
	var far := 0.0
	for a in ([0.0, 20.0, -20.0, 40.0, -40.0] if not any else [60.0, -60.0, 90.0, -90.0, 120.0, -120.0, 150.0, -150.0, 180.0]):
		var r := LONG
		while r > maxf(SHORT, far + 0.5):
			var p := _stand(from + d.rotated(Vector3.UP, deg_to_rad(a)) * r, 1.0 + r * 0.35)
			if p != Vector3.INF and _reach(from, p):
				best = p
				far = r
				break
			r -= 0.4
		if far >= 3.6:
			break
	return best

static func _flat_len(v: Vector3) -> float: return Vector2(v.x, v.z).length()

## Where he would stand at this point: floor under him and room for him, or INF.
func _stand(p: Vector3, drop: float) -> Vector3:
	var space: PhysicsDirectSpaceState3D = g._get_direct_space_state()
	var skip: Array[RID] = [g.player.get_rid()]
	for q in c.targets():
		if q.node() is CollisionObject3D: skip.append(q.node().get_rid())
	var foot := p.y - 0.88
	var h := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(p.x, foot + minf(drop, 1.9), p.z), Vector3(p.x, foot - drop, p.z), 1, skip))
	if h.is_empty() or (h["normal"] as Vector3).y < 0.64:
		return Vector3.INF
	var at: Vector3 = (h["position"] as Vector3) + Vector3.UP * 0.90
	var cap := CapsuleShape3D.new()
	cap.radius = 0.40
	cap.height = 1.45
	var s := PhysicsShapeQueryParameters3D.new()
	s.shape = cap
	s.transform.origin = at + Vector3.UP * 0.18
	s.collision_mask = 1 | 2 | 4
	s.exclude = [g.player.get_rid()]
	return at if space.intersect_shape(s, 1).is_empty() else Vector3.INF

## Not through walls: seen from here straight, or round one side of whatever stands between.
func _reach(a: Vector3, b: Vector3) -> bool:
	var ex: Array = [g.player.get_rid()]
	for q in c.targets():
		if q.node() is CollisionObject3D: ex.append(q.node().get_rid())
	var u := Vector3.UP * 0.55
	if c._los(a + u, b + u, ex).is_empty():
		return true
	var side := Vector3(b.z - a.z, 0.0, a.x - b.x).normalized()
	for w in [1.6, -1.6, 2.8, -2.8]:
		var m: Vector3 = (a + b) * 0.5 + side * w + u
		if c._los(a + u, m, ex).is_empty() and c._los(m, b + u, ex).is_empty():
			return true
	return false

# ------------------------------------------------------------------------------------------------ what is seen
func _mouth(at: Vector3, dir: Vector3, size: Vector2) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bx := BoxMesh.new()
	bx.size = Vector3(size.x, 1.1, size.y)
	mi.mesh = bx
	var m := ShaderMaterial.new()
	m.shader = preload("res://assets/shaders/fx_umbra.gdshader")
	m.set_shader_parameter("size", size)
	m.set_shader_parameter("seed", randf() * 40.0)
	m.set_shader_parameter("rim", TINT)
	m.render_priority = 2
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.fx.add_child(mi)
	mi.global_position = at
	mi.rotation.y = atan2(dir.x, dir.z)
	return mi

func _pool(at: Vector3, dir: Vector3, size: Vector2, opens: float, stays: float, shuts: float) -> void:
	var mi := _mouth(at, dir, size)
	var m: ShaderMaterial = mi.material_override
	var tw := mi.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	tw.tween_method(func(v: float): m.set_shader_parameter("open", v), 0.15, 1.0, opens).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_interval(stays)
	tw.tween_method(func(v: float): m.set_shader_parameter("open", v), 1.0, 0.0, shuts).set_ease(Tween.EASE_IN)
	tw.tween_callback(mi.queue_free)

## The shadow itself, running: long in the way it goes, and a trail of it behind.
func _runner(a: Vector3, b: Vector3) -> void:
	var dir := (b - a).normalized()
	for i in 3:
		var mi := _mouth(a, dir, Vector2(1.25 - 0.28 * i, 2.4 + 0.5 * i))
		var m: ShaderMaterial = mi.material_override
		m.set_shader_parameter("open", 0.0)
		var tw := mi.create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
		tw.tween_interval(SINK * 0.7 + 0.035 * i)
		tw.tween_callback(func(): m.set_shader_parameter("open", 1.0))
		tw.tween_property(mi, "global_position", b, way).set_trans(Tween.TRANS_SINE)
		tw.tween_method(func(v: float): m.set_shader_parameter("fade", v), 1.0, 0.0, 0.14)
		tw.tween_callback(mi.queue_free)
