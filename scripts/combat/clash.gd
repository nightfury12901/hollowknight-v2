extends RefCounted
## What a boss fight does with bodies. Three things every boss can use:
##   hurl()   Kael is sent across the ground, ploughs dust, and breaks what he hits
##   lock()   two weapons meet and hold: [LMB] again and again to win it. The winner throws the loser
##   scene()  between phases: the boss sends him flying, and the view waits by him while he gets up
## The boss's side of it (being thrown itself, waiting in a lock) is in boss_base.gd: thrown(), "lock".

const PRESS := 0.085
const DRAIN := [0.22, 0.26, 0.30]
const LONGEST := 2.8          # seconds: it is a shove, not a conversation

var g
var c
var on := false            # weapons locked
var push := 0.5            # 0 lost .. 1 won
var held := false          # not weapons: something has hold of him
var grip: Callable         # where it holds him (world), while held
var lock_t := 0.0
var cd := 9.0
var drive := 0.0           # m/s both of them are moving along his push: + he gains ground, - he is ploughed back
var heave := 0.0
var _cam_side := 1.0
var boss = null
var flight := 0.0
var fly_dir := Vector3.ZERO
var _puff := 0.0
var _spark := 0.0
var _sc := {}
var stats := {"hurls": 0, "walls": 0, "locks": 0, "won": 0, "lost": 0, "scenes": 0, "thrown": 0, "far": 0.0}
var _from := Vector3.ZERO
static var _seen := {}     # a scene is only waited through once

func setup(combat) -> void:
	c = combat
	g = combat.g

func _big_foe() -> bool: return c._legacy != null and c._legacy.alive() and float(c._legacy.mass()) >= 2.0
func busy() -> bool: return on or not _sc.is_empty()

# --- Kael thrown ---------------------------------------------------------------------------------
## Sends him `metres` along `dir`, less if there is no ground to land on.
func hurl(dir: Vector3, metres: float, up := 3.4) -> void:
	dir = Vector3(dir.x, 0.0, dir.z).normalized()
	if dir == Vector3.ZERO:
		return
	metres = minf(metres, _ground_ahead(dir, metres))
	g.push_vel = dir * sqrt(64.0 * metres)       # it is slowed by 32 m/s each second
	g.vertical_velocity = up if metres > 3.0 else 1.5
	fly_dir = dir
	flight = 0.75 if metres < 8.0 else 1.1
	_from = g.player.global_position
	stats["hurls"] += 1

func _ground_ahead(dir: Vector3, metres: float) -> float:
	var sp: PhysicsDirectSpaceState3D = g._get_direct_space_state()
	if sp == null:
		return metres
	var p: Vector3 = g.player.global_position
	var good := 0.0
	for i in range(1, ceili(metres) + 2):
		var q := PhysicsRayQueryParameters3D.create(p + dir * float(i) + Vector3.UP * 1.2, p + dir * float(i) + Vector3.DOWN * 2.6, 1, [g.player.get_rid()])
		if sp.intersect_ray(q).is_empty():
			return maxf(0.0, good - 0.8)
		good = float(i)
	return metres

func _tick_flight(delta: float) -> void:
	if flight <= 0.0:
		return
	flight -= delta
	_puff -= delta
	var feet: Vector3 = g.player.global_position + Vector3.DOWN * 0.9
	if _puff <= 0.0 and g.player.is_on_floor() and g.push_vel.length() > 4.0:
		_puff = 0.07
		c.fx.burst("dust", feet, -fly_dir + Vector3.UP * 0.4, 1.1)
	for i in range(g.player.get_slide_collision_count()):
		var k: KinematicCollision3D = g.player.get_slide_collision(i)
		var n := k.get_normal()
		if g.push_vel.length() > 7.0 and absf(n.y) < 0.4 and n.dot(fly_dir) < -0.6 and k.get_collider() != g.enemy:
			stats["walls"] += 1
			_into_wall(k.get_position(), n)
			break
	if flight <= 0.0:
		var far: float = Vector2(g.player.global_position.x - _from.x, g.player.global_position.z - _from.z).length()
		stats["far"] = maxf(float(stats["far"]), far)

## His back meets the wall. It takes the wind out of him and something out of the wall; he hangs there a moment, slides
## down it and has to find his feet. It never kills him by itself: the blow that threw him did the killing.
const WALL_HURT := 9.0
var pin := 0.0
func _into_wall(p: Vector3, n: Vector3) -> void:
	n = Vector3(n.x, 0.0, n.z).normalized()
	_smash(p, n, 1.0)
	flight = 0.0
	pin = 0.26
	g.push_vel = Vector3.ZERO
	g.vertical_velocity = 0.0
	g.player.rotation.y = atan2(-n.x, -n.z)
	if g.player_dead:
		return
	var hurt := minf(WALL_HURT, g.player_health - 1.0)
	if hurt > 0.5:
		g.player_health -= hurt
		g.hurt_flash = 0.25
		g._add_floater(g.player.global_position + Vector3.UP * 2.1, "-" + str(roundi(hurt)), Color("#ff7a7a"), 20)
	c.act_name = ""
	c.play_action("wall")
	c.stun_t = 1.35
	g.player_iframes = maxf(g.player_iframes, 1.7)
	c.sfx("hit_flesh", g.player.global_position, 0.0, 0.7)

## Something heavy meets something hard.
func _smash(p: Vector3, n: Vector3, k: float) -> void:
	c.fx.burst("stone", p, n + Vector3.UP * 0.3, 2.0 * k)
	c.fx.burst("dust", p, n, 2.2 * k)
	var r: Node3D = preload("res://scripts/combat/rubble.gd").new()
	g.world_root.add_child(r)
	r.open(g, p, n, k)
	c.fx.flash(p + n * 0.4, Color("#ffe0b0"), 2.0, 4.0)
	c.sfx("slam", p, 1.0, 0.85)
	c.cam_kick += -n * 0.12
	g.cam_shake = maxf(g.cam_shake, 0.65 * k)
	c.hitstop(0.07)

# --- Weapons locked ------------------------------------------------------------------------------
## `mid`: he may be caught in the middle of his own cut (the blades met).
func can_lock(b, mid := false) -> bool:
	return not on and _sc.is_empty() and cd <= 0.0 and not g.player_dead and (mid or c.atk == "") and not c.giant.playing() and b.phase >= 1

func lock(b) -> void:
	if c.Feel.on(g) and b.has_method("lock_move"):      # two bodies set to one crossing of the blades (paired.gd)
		on = true
		two = true
		boss = b
		push = 0.5
		lock_t = 0.0
		drive = -2.2
		heave = 0.75
		stats["locks"] += 1
		label = "[LMB]  FORCE IT BACK"
		c.sfx("parry", b.weapon_at(c._hilt(), c._tip()), 3.0, 0.7)
		c.sfx("blade_grind", g.player.global_position, 2.0)
		c.weigh("light")
		c.paired.begin(b.lock_move(), "locks")
		return
	on = true
	boss = b
	push = 0.5
	lock_t = 0.0
	drive = -2.2             # the blow is still arriving
	heave = 0.75
	stats["locks"] += 1
	label = "[LMB]  HEAVE THE LEG OFF" if bool(boss.meet.get("foot", false)) else "[LMB]  FORCE IT BACK"
	stats["on"] = String(boss.meet.get("clip", ""))
	if c.atk != "":
		c._end_attack()
	c.play_action("lock")
	g.motion_lock = true
	c.sfx("parry", g.player.global_position, 2.0, 0.6)
	_cam_side = _open_side()
	if _cam_side != 0.0:
		c.giant.shot(8.0, _lock_eye, _lock_look, {"fov": 46.0, "in": 0.3, "out": 0.45, "hold": false})

## From the side, both of them whole and the weapons between them. 0 if there is no room for it on either side.
func _lock_frame() -> Array:
	var k: Vector3 = g.player.global_position + Vector3.DOWN * 0.9
	var b: Vector3 = boss._feet()
	var to: Vector3 = ((b - k) * Vector3(1, 0, 1)).normalized()
	var tall: float = maxf(2.0, c.giant.top_of(g.enemy).y - b.y) if c.giant.has_method("top_of") else 2.6
	return [k.lerp(b, 0.5), to, tall]
func _lock_at(side: float) -> Vector3:
	var f := _lock_frame()
	return f[0] + (f[1] as Vector3).cross(Vector3.UP) * side * (1.9 + float(f[2]) * 1.15) - (f[1] as Vector3) * 1.5 + Vector3.UP * (0.75 + float(f[2]) * 0.12)
func _lock_eye(_x: float) -> Vector3: return _lock_at(_cam_side)
func _lock_look(_x: float) -> Vector3:
	var f := _lock_frame()
	return f[0] + Vector3.UP * float(f[2]) * 0.47
func _open_side() -> float:
	var sp: PhysicsDirectSpaceState3D = g._get_direct_space_state()
	var f := _lock_frame()
	var mine: float = signf(((g.camera.global_position - f[0]) as Vector3).dot((f[1] as Vector3).cross(Vector3.UP)))
	for s in [mine if mine != 0.0 else 1.0, -mine if mine != 0.0 else -1.0]:
		var ok := true
		for from in [g.player.global_position + Vector3.UP * 0.4, boss._feet() + Vector3.UP * float(f[2]) * 0.7]:
			ok = ok and (sp == null or sp.intersect_ray(PhysicsRayQueryParameters3D.create(from, _lock_at(s), 1 | 2 | 8, [g.player.get_rid(), g.enemy.get_rid()])).is_empty())
		if ok:
			return s
	return 0.0

## Taken bodily, in jaws or in a tail. The boss goes to state "hold" and answers let_go(won).
var label := "[LMB]  BREAK FREE"
func seize(b, at: Callable, say := "[LMB]  BREAK FREE", act := "held") -> void:
	label = say
	on = true
	held = true
	grip = at
	boss = b
	push = 0.38
	lock_t = 0.0
	stats["seized"] = int(stats.get("seized", 0)) + 1
	c.play_action(act)
	g.motion_lock = true

func _tick_held(delta: float) -> void:
	if not is_instance_valid(g.enemy) or g.enemy_dead or g.player_dead or boss == null or not (boss.holding() if boss.has_method("holding") else str(boss.state) == "hold"):
		stats["cut"] = str(boss.state) if boss != null else "?"
		_let_go()
		return
	lock_t += delta
	push -= delta * 0.22 * (0.0 if lock_t < 0.5 else 1.0)
	c.stun_t = maxf(c.stun_t, 0.12)
	g.player_iframes = maxf(g.player_iframes, 0.3)
	g.push_vel = Vector3.ZERO
	g.vertical_velocity = 0.0
	var want: Vector3 = grip.call()
	g.player.global_position = g.player.global_position.lerp(want, 1.0 - exp(-delta * (14.0 if lock_t < 0.25 else 40.0)))
	g.cam_shake = maxf(g.cam_shake, 0.14)
	if push >= 0.96 or push <= 0.0 or lock_t > 3.4:      # it drains again within the frame: it can never read a full 1.0
		var won := push >= 0.5
		stats["freed" if won else "crushed"] = int(stats.get("freed" if won else "crushed", 0)) + 1
		var b = boss
		_let_go()
		b.let_go(won)

func press() -> bool:
	if not on:
		return false
	if two:
		push = minf(1.0, push + PRESS)
		drive = minf(drive + 1.3, 2.0)
		c.cam_kick += boss.face * -0.012
		c.fx.burst("metal", boss.weapon_at(c._hilt(), c._tip()), Vector3.UP, 0.5)
		return true
	push = minf(1.0, push + PRESS)
	if held:
		c.fx.burst("metal", g.player.global_position + Vector3.UP * 0.3, Vector3.UP, 0.5)
	else:
		drive = minf(drive + 1.5, 2.2)
		if boss.get("rig") != null and boss.rig.has_method("kick"):
			boss.rig.kick((boss._pos() - g.player.global_position), 0.45)
	c.cam_kick += (boss._pos() - g.player.global_position).normalized() * 0.012
	return true

func _tick_lock(delta: float) -> void:
	if not is_instance_valid(g.enemy) or g.enemy_dead or g.player_dead or g.boss_ctl != boss or boss.state != "lock":
		_let_go()
		return
	lock_t += delta
	push -= delta * float(DRAIN[clampi(boss.phase - 1, 0, 2)]) * (0.0 if lock_t < 0.35 else 1.0)
	c.stun_t = maxf(c.stun_t, 0.12)
	g.player_iframes = maxf(g.player_iframes, 0.3)
	var to: Vector3 = boss._pos() - g.player.global_position
	to.y = 0.0
	to = to.normalized()
	g._face_direction(to, delta * 2.0)
	# He stands where the weapon meets his; the ground moves under both of them.
	var blade: Vector3 = c._hilt().lerp(c._tip(), 0.5)
	var want: Vector3 = (boss.lock_point() - blade) * Vector3(1, 0, 1)
	var near: float = ((boss._pos() - g.player.global_position) * Vector3(1, 0, 1)).length() - (boss.radius() + 0.45)
	if want.dot(to) > near:                           # never inside it
		want -= to * (want.dot(to) - near)
	stats["touch"] = snappedf(boss.lock_point().distance_to(blade), 0.01)
	drive = lerpf(drive, 0.0, 1.0 - exp(-delta * 2.6))
	heave -= delta
	if heave <= 0.0 and lock_t < LONGEST - 0.3:      # it throws its weight in again
		heave = randf_range(0.6, 0.85)
		drive = -2.6
		push -= 0.05
		g.cam_shake = maxf(g.cam_shake, 0.22)
		c.sfx("giant_step", g.player.global_position, 0.0, 0.6)
		if boss.get("rig") != null and boss.rig.has_method("kick"):
			boss.rig.kick(-to, 0.7)
	if want.dot(to) > 0.45 and drive < 0.0:           # his back is to something: it cannot walk through him
		drive = 0.0
	# The game holds a locked body still, so he is moved here.
	g.push_vel = Vector3.ZERO
	var v: Vector3 = want.limit_length(0.8) * 11.0 + to * drive
	g.player.velocity = Vector3(v.x, -2.0, v.z)
	g.player.move_and_slide()
	g.player.velocity = Vector3.ZERO
	_puff -= delta
	if _puff <= 0.0 and absf(drive) > 0.9:
		_puff = 0.09
		c.fx.burst("dust", (g.player.global_position + Vector3.DOWN * 0.9) if drive < 0.0 else boss._feet(), -to * signf(drive) + Vector3.UP * 0.4, 0.8)
	_spark -= delta
	if _spark <= 0.0:
		_spark = randf_range(0.05, 0.12)
		c.fx.burst("metal", boss.lock_point(), Vector3.UP + to.cross(Vector3.UP) * randf_range(-1.0, 1.0), 0.4)
	g.cam_shake = maxf(g.cam_shake, 0.05)
	if push >= 0.96 or push <= 0.0 or lock_t > LONGEST:
		_decide(push >= 0.5)

var two := false
func _tick_two(delta: float) -> void:
	if not c.paired.on or not is_instance_valid(boss.g.enemy) or g.enemy_dead or g.player_dead:
		on = false
		two = false
		cd = randf_range(10.0, 14.0)
		return
	lock_t += delta
	push -= delta * float(DRAIN[clampi(boss.phase - 1, 0, 2)]) * (0.0 if lock_t < 0.35 else 1.0)
	drive = lerpf(drive, 0.0, 1.0 - exp(-delta * 2.6))
	heave -= delta
	if heave <= 0.0 and lock_t < LONGEST - 0.3:      # he throws his weight in again
		heave = randf_range(0.6, 0.85)
		drive = -2.4
		push -= 0.05
		g.cam_shake = maxf(g.cam_shake, 0.16)
		c.sfx(boss.voice() + "_effort", g.player.global_position, -4.0, 1.1)
	var p: Vector3 = boss.weapon_at(c._hilt(), c._tip())
	stats["touch"] = snappedf(p.distance_to(c._hilt().lerp(c._tip(), clampf((p - c._hilt()).dot(c._tip() - c._hilt()) / maxf(0.01, (c._tip() - c._hilt()).length_squared()), 0.0, 1.0))), 0.01)
	_spark -= delta
	if _spark <= 0.0:
		_spark = randf_range(0.03, 0.08)
		c.fx.burst("metal", p, Vector3.UP * 0.6 + g.camera.global_basis.x * randf_range(-1.0, 1.0), randf_range(0.3, 0.7))
	_puff -= delta
	if _puff <= 0.0 and absf(drive) > 0.9:
		_puff = 0.09
		c.fx.burst("dust", (g.player.global_position + Vector3.DOWN * 0.9) if drive < 0.0 else boss._feet(), Vector3.UP * 0.4, 0.7)
	g.cam_shake = maxf(g.cam_shake, 0.04)
	if push >= 0.96 or push <= 0.0 or lock_t > LONGEST:
		var won := push >= 0.5
		stats["won" if won else "lost"] += 1
		cd = randf_range(10.0, 14.0)
		on = false
		two = false
		boss.settle(won)

func _decide(won: bool) -> void:
	var b = boss
	var to: Vector3 = (b._pos() - g.player.global_position) * Vector3(1, 0, 1)
	to = to.normalized()
	var p: Vector3 = b.lock_point()
	_let_go()
	c.fx.slash_flare(p, 20.0, 2.0, Color(1.0, 0.9, 0.65))
	if not c.giant.feels():
		c.fx.ring(p + Vector3.DOWN * 1.3, 3.0, Color(1.0, 0.85, 0.6, 0.8), 0.35)
	c.sfx("parry", p, 3.0, 0.7)
	c.hitstop(0.12)
	c.slow_motion(0.35, 0.45)
	if won:
		stats["won"] += 1
		b.pried(to)
		g._damage_enemy(24.0, "SWORD HIT")
		c.duel.add(45.0)
	else:
		stats["lost"] += 1
		b._to_chase(0.7)
		g.player_iframes = 0.0
		g.boss_blow(14.0 * b.hit_scale, -to, {"heavy": true, "unblockable": true})
		hurl(-to, 4.0, 2.6)

func _let_go() -> void:
	if on and not held:
		c.giant.release()
	on = false
	held = false
	cd = randf_range(22.0, 30.0)
	g.motion_lock = false
	c.stun_t = 0.0
	if c.act_name in ["lock", "held", "throat"]:
		c.act_name = ""

# --- Between phases ------------------------------------------------------------------------------
func scene(b, key: String) -> void:
	if on:
		_let_go()
	_sc = {"b": b, "t": 0.0, "step": 0, "long": not _seen.has(key)}
	_seen[key] = true
	stats["scenes"] += 1
	if g.get("story") != null:
		g.story.turn(b, int(b.phase))

func _tick_scene(delta: float) -> void:
	var b = _sc["b"]
	if g.player_dead or g.enemy_dead or not is_instance_valid(g.enemy):
		_sc = {}
		return
	_sc["t"] = float(_sc["t"]) + delta
	var u: float = _sc["t"]
	g.player_iframes = maxf(g.player_iframes, 0.4)
	if _sc["step"] == 0 and u > 0.7 + (float(b.throw_delay()) if u > 0.7 and b.has_method("throw_delay") else 0.0):
		_sc["step"] = 1
		var o: Vector3 = g.enemy.global_position
		var away: Vector3 = (g.player.global_position - o) * Vector3(1, 0, 1)
		away = away.normalized() if away.length() > 0.1 else Vector3.BACK
		if not c.giant.feels():
			c.fx.ring(o + Vector3.DOWN * 1.1, 9.0, Color(1.0, 0.8, 0.55, 0.9), 0.5)
		c.fx.burst("dust", o + Vector3.DOWN, Vector3.UP, 2.6)
		c.sfx("slam", o, 2.0, 0.7)
		g.cam_shake = maxf(g.cam_shake, 0.8)
		if not b.has_method("breaks_ground") or b.breaks_ground():
			upheave(o + Vector3.DOWN * 1.1, 9.0, 22)
		if away.length() > 0.1 and ((g.player.global_position - o) * Vector3(1, 0, 1)).length() < 14.0:
			var l: Vector3 = g.player.global_transform.basis.inverse() * away
			c.fig_dir = Vector3(l.x, 0.0, l.z).normalized()
			c.play_action("fallen" if _sc["long"] else "down")
			c.stun_t = float(c.act_def["dur"]) - 0.25
			if b.has_method("thrown_by_light"):
				b.thrown_by_light()
			hurl(away, 8.5)
	elif _sc["step"] == 1 and u > (1.35 if _sc["long"] else 1.0) and (not c.giant.playing() or u > 2.4):
		_sc["step"] = 2
		_sc["end"] = u + (2.0 if _sc["long"] else 0.6)
		if _sc["long"] and c.giant.feels():      # the fight's own view keeps both of them in it, and he can be up as soon as he likes
			g.player_iframes = maxf(g.player_iframes, 1.2)
		elif _sc["long"]:
			c.giant.shot(2.5, _eye, _look, {"fov": 50.0, "in": 0.45, "out": 0.7})
	elif _sc["step"] == 2 and u > float(_sc["end"]):
		_sc = {}

## The arena breaks. What it leaves behind stays until the fight is done, four rounds of it at most.
var _floor: Array = []
func upheave(at: Vector3, reach: float, count: int, tint := Color("#8f8a82"), wave := 17.0, lie := 1.0) -> void:
	if _floor.size() >= 4 and is_instance_valid(_floor[0]):
		_floor.pop_front().queue_free()
	var u: Node3D = preload("res://scripts/combat/upheaval.gd").new()
	g.world_root.add_child(u)
	u.wave = wave
	u.lie = lie
	u.open(g, at, reach, count, tint)
	_floor.append(u)
	stats["broken"] = int(stats.get("broken", 0)) + 1
	g.cam_shake = maxf(g.cam_shake, 1.0)

func _side() -> Array:
	var k: Vector3 = g.player.global_position
	var to: Vector3 = (g.enemy.global_position - k) * Vector3(1, 0, 1) if is_instance_valid(g.enemy) else Vector3.FORWARD
	return [k, to.normalized()]

## By his shoulder, low, with what he is fighting standing beyond him.
func _eye(x: float) -> Vector3:
	var s := _side()
	var want: Vector3 = s[0] - (s[1] as Vector3) * lerpf(1.9, 2.3, x) + (s[1] as Vector3).cross(Vector3.UP) * 1.05 + Vector3.UP * lerpf(-0.35, 0.55, smoothstep(0.2, 0.9, x))
	var sp: PhysicsDirectSpaceState3D = g._get_direct_space_state()
	if sp != null:
		var from: Vector3 = s[0] + Vector3.UP * 0.3
		var h := sp.intersect_ray(PhysicsRayQueryParameters3D.create(from, want, 1 | 2 | 8, [g.player.get_rid()]))
		if not h.is_empty():
			return from.lerp(h["position"], 0.85)
	return want

func _look(x: float) -> Vector3:
	var s := _side()
	return s[0] + (s[1] as Vector3) * lerpf(1.5, 4.0, x) + Vector3.UP * lerpf(-0.1, 0.55, smoothstep(0.2, 0.9, x))

func tick(delta: float) -> void:
	cd = maxf(0.0, cd - delta)
	if pin > 0.0:
		pin -= delta
		g.vertical_velocity = maxf(g.vertical_velocity, -0.5)
	_tick_flight(delta)
	if not _floor.is_empty() and String(g.current_encounter) == "":
		for u in _floor:
			if is_instance_valid(u):
				u.queue_free()
		_floor.clear()
	if on and two:
		_tick_two(delta)
	elif held:
		_tick_held(delta)
	elif on:
		_tick_lock(delta)
	if not _sc.is_empty():
		_tick_scene(delta)
