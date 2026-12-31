extends RefCounted
## One of the last two crowns gets a hand on Kael, and Kael gets both of his on them. Shared by the Ashen Tyrant and Queen Maris;
## what each of them does with him once they have him is their own (`way`).
##   reach   0.7 s of warning, the free hand drawn back and a red road on the floor, then two long steps. Not to be blocked: dodge it.
##   has_him held, and fighting it: LMB breaks the grip (clash.gd, seize). He loses the hold if he does nothing.
##   critical()   what Kael does to them when their stance is broken (paired.gd)
## `way`: "fist" (Sorn: by the throat, over his head, into the floor) or "dance" (Maris: by the hand, round and round, and let go)

const Body := preload("res://scripts/combat/boss_body.gd")
const Feel := preload("res://scripts/combat/feel.gd")
const Tell := preload("res://scripts/combat/ground_tell.gd")
const WARN := 0.72
const DASH := 0.42
var b                       # the boss
var g
var way := "fist"
var dir := Vector3.BACK
var touched := false
var spin := 0.0
var from_y := 0.0
var held_at := Vector3.ZERO
var steps := {}
var stats := {"reach": 0, "took": 0, "broke": 0, "kept": 0, "crit": 0}

func _init(boss, style: String) -> void:
	b = boss
	g = boss.g
	way = style

func _once(k: String) -> bool:
	if steps.has(k):
		return false
	steps[k] = true
	return true

static func _e(a: float, c: float, x: float) -> float: return smoothstep(a, c, x)

func can() -> bool: return b.feel and b.pose != null and b.fb != null

func begin() -> void:
	stats["reach"] += 1
	steps.clear()
	touched = false
	b.state = "reach"
	b.t = 0.0
	b.mark_total = WARN
	b._play("DxWalk", true, 0.35, 0.2)

## True while it is this that is happening.
func tick(delta: float) -> bool:
	if b.state == "reach":
		_reach(delta)
		return true
	if b.state == "has_him":
		_hold(delta)
		return true
	if b.state == "paired":      # paired.gd is moving both of them
		return true
	return false

func _reach(delta: float) -> void:
	var rt: Vector3 = b.face.cross(Vector3.UP)
	var o: Vector3 = b._feet()
	if b.t < WARN:
		b._turn(4.0, delta)
		b._move(Vector3.ZERO, delta)
		if b.floor_mark == null:
			b.floor_mark = Tell.make(g, 1.9, 6.0, Feel.DODGE_COL, false)
			g.combat.sfx("tell_red", b.fb.at("chest"), -3.0)
			g.combat.sfx(b.voice() + "_breath" if way == "fist" else "ilyra_breath", b.fb.at("head"), 0.0)
		b.floor_mark.global_position = o + b.face * 3.4 + Vector3.UP * 0.05
		b.floor_mark.rotation.y = atan2(-b.face.x, -b.face.z)
		b.floor_mark.warn(Feel.DODGE_COL, clampf(b.t / WARN, 0.0, 1.0))
		var k := _e(0.0, WARN * 0.7, b.t)
		b.pose.rate = 9.0
		b.pose.hips = Vector3(0, -0.16 * k, 0.10 * k)
		b.pose.lean = Vector3(-7.0 * k, 0, 0)
		b.fb.turn("chest", Vector3(0, 34.0 if way == "fist" else 20.0, 0), 7.0)
		b.pose.grip("hand.L", o + Vector3.UP * (1.55 if way == "fist" else 1.35) - rt * 0.62 - b.face * 0.18 * k, k, 9.0)
		if fmod(b.t, 0.1) < delta:
			g.combat.fx.burst("ember" if way == "fist" else "frost", b.fb.at("hand.L"), Vector3.UP, 0.5)
		return
	if _once("go"):
		b._unmark()
		dir = b.face
		b._play("DxRun", true, 2.0, 0.08)
		b.fb.turn("chest", Vector3(6, -26, 0), 22.0)
		b.pose.lean = Vector3(9, 0, 0)
		b.pose.hips = Vector3(0, -0.08, 0)
		g.combat.sfx(b.voice() + "_effort", b.fb.at("head"), 3.0)
		g.combat.sfx("swing_heavy", o, 0.0, 0.9)
	var u: float = b.t - WARN
	b.walking = true
	b._turn(1.2, delta)
	b._move(dir * lerpf(12.5, 6.0, u / DASH), delta)
	var kc: Vector3 = g.player.global_position
	var rel: Vector3 = b._to_kael()
	b.pose.grip("hand.L", kc + Vector3.UP * 0.5 if rel.length() < 2.2 and rel.dot(dir) > 0.0 else o + dir * 1.1 + Vector3.UP * 1.45, 1.0, 20.0)
	if not touched and rel.length() < 1.55 and rel.dot(dir) > 0.1 and absf(kc.y - 0.9 - o.y) < 1.2:
		var res: String = g.boss_blow(6.0 * b.hit_scale, dir, {"unblockable": true})
		b.event_log.append(["seize:" + res, "strike", b.state, b.t])
		if res != "none":
			touched = true
		if res == "hit" and not g.player_dead:
			_take()
			return
	if u > DASH:      # it closed on nothing, and he is a long way out over his own feet
		b._free_hands()
		b.state = "recover"
		b.t = -0.75
		b._play("MxGut" if b.has_clip("MxGut") else "DxHitB", true, 0.75, 0.15)

func _take() -> void:
	stats["took"] += 1
	steps.clear()
	b.state = "has_him"
	b.t = 0.0
	spin = 0.0
	held_at = b._feet()
	from_y = held_at.y
	b._play("DxIdle", true, 1.0, 0.2)
	g.combat.clash.flight = 0.0
	g.combat.sfx("hit_flesh", g.player.global_position, 2.0, 0.8)
	g.combat.clash.seize(b, _grip, "[LMB]  BREAK FREE", "throat" if way == "fist" else "lock")
	var side: float = 1.0 if (g.camera.global_position - b._feet()).dot(b.face.cross(Vector3.UP)) >= 0.0 else -1.0
	var c0: Vector3 = b._feet()
	var f0: Vector3 = b.face
	var r0: Vector3 = f0.cross(Vector3.UP)
	g.combat.giant.g = g
	if way == "fist":
		g.combat.giant.shot(3.6, func(x: float): return c0 + f0 * lerpf(1.9, 1.5, x) + r0 * side * lerpf(3.6, 2.9, x) + Vector3.UP * lerpf(1.0, 1.3, x),
			func(_x: float): return b._feet() + b.face * 0.45 + Vector3.UP * 1.75, {"fov": 50.0, "in": 0.3, "out": 0.5})
	else:
		g.combat.giant.shot(3.6, func(x: float): return c0 + r0 * side * lerpf(4.0, 3.5, x) + f0 * 0.6 + Vector3.UP * lerpf(1.5, 1.9, x),
			func(_x: float): return b._feet() + b.face * 0.5 + Vector3.UP * 1.25, {"fov": 52.0, "in": 0.35, "out": 0.5})

func _grip() -> Vector3:
	var o: Vector3 = b._feet()
	if way == "fist":
		return o + b.face * 0.80 + Vector3.UP * (0.9 + 0.52 * _e(0.0, 0.5, b.t))
	return o + b.face * 0.92 + Vector3.UP * (0.94 + 0.05 * sin(b.t * 5.0))

func _hold(delta: float) -> void:
	_put(held_at)      # two solid bodies this close would push each other across the court
	g.enemy.velocity = Vector3.ZERO
	g.player.rotation.y = atan2(b.face.x, b.face.z)      # looking at whoever has him
	var rt: Vector3 = b.face.cross(Vector3.UP)
	var o: Vector3 = b._feet()
	var k: Vector3 = g.player.global_position
	b.pose.rate = 9.0
	if way == "fist":      # by the throat
		b.pose.grip("hand.L", k + Vector3.UP * 0.52 - b.face * 0.10, 1.0, 24.0)
		b.pose.lean = Vector3(-8.0 * _e(0.1, 0.6, b.t), 0, 0)
		b.pose.hips = Vector3(0, -0.05, 0)
		b.fb.turn("head", Vector3(14, 0, 0), 6.0)
		if fmod(b.t, 0.14) < delta:
			g.combat.fx.burst("ember", b.fb.at("hand.L"), Vector3.UP, 0.7)
	else:      # by the hand, and round. She is counting under her breath
		spin = move_toward(spin, 3.6, delta * 6.0)
		b.face = b.face.rotated(Vector3.UP, spin * delta).normalized()
		b.pose.grip("hand.L", k + Vector3.UP * 0.42 - rt * 0.42 - b.face * 0.22, 1.0, 24.0)
		b.pose.lean = Vector3(-3.0, 0, 5.0 * sin(b.t * 5.2))
		b.pose.hips = Vector3(0.05 * sin(b.t * 5.2), -0.05 + 0.03 * sin(b.t * 10.4), 0)
		b._walk_clip("left", 1.5)
		if fmod(b.t, 0.12) < delta:
			g.combat.fx.burst("frost", o + b.face.rotated(Vector3.UP, 1.2) * 1.1 + Vector3.UP * 0.25, Vector3.UP + rt * 0.6, 0.8)
	if b.t > 4.5:      # whatever else has happened, he is not held for ever
		b._free_hands()
		g.combat.giant.stop()
		b._to_chase(0.4)

func holding() -> bool: return b.state == "has_him"

func let_go(won: bool) -> void:
	stats["broke" if won else "kept"] += 1
	g.combat.giant.stop()
	b._free_hands()
	var k: Vector3 = g.player.global_position
	var f: Vector3 = b.face
	var o: Vector3 = b._feet()
	var at := o + f * 1.6
	if b.has_method("mid"):      # never over the edge of what is left of the floor
		var m: Vector3 = b.mid()
		var lim: float = (b.safe_out() if b.has_method("safe_out") else b.reach()) - 1.2
		var off := (at - m) * Vector3(1, 0, 1)
		at = Vector3(m.x, at.y, m.z) + off.limit_length(lim)
	g.player.global_position = Vector3(at.x, o.y + 0.95, at.z)
	g.vertical_velocity = 0.0
	g.player_iframes = 0.0
	if won:
		g.player_iframes = 0.8
		g.push_vel = f * 5.0
		g.combat.fx.burst("metal", k, f, 1.8)
		g.combat.fx.burst("flesh", b.fb.at("hand.L"), -f + Vector3.UP * 0.4, 1.2)
		g.combat.sfx("parry", k, 3.0, 0.75)
		g.combat.sfx(b.voice() + "_pain", b.fb.at("head"), 3.0)
		b.fb.turn("chest", Vector3(-16, 24, 0), 24.0)
		b.fb.fling_v += 5.0
		b.state = "stagger"
		b.stagger_len = 1.7
		b.t = 0.0
		b._play("MxReel" if b.has_clip("MxReel") else "DxReel", true, 0.9, 0.08)
		return
	b.state = "recover"
	b.t = -0.35
	if way == "fist":      # down, through the paving
		b.pose.lean = Vector3(24, 0, 0)
		b._play("MxChop" if b.has_clip("MxChop") else "Attack2", true, 1.3, 0.06)
		b.ap.seek(0.5, true)
		g.combat.fx.crack(at, 2.2, Color(1.0, 0.36, 0.08))
		g.combat.fx.burst("stone", at + Vector3.UP * 0.1, Vector3.UP, 2.6)
		g.combat.fx.burst("dust", at + Vector3.UP * 0.1, Vector3.UP, 2.4)
		g.combat.sfx("slam", at, 5.0, 0.8)
		g.cam_shake = maxf(g.cam_shake, 0.8)
		g.boss_blow(20.0 * b.hit_scale, f, {"heavy": true, "unblockable": true})
		if not g.player_dead and b.has_method("_hot_floor"):
			b._hot_floor(at + f * 0.4, 1.4, 3.0)
			g.push_vel = -((at - b.mid()) * Vector3(1, 0, 1)).normalized() * 7.0
	else:      # she lets go of his hand at the end of the figure
		b._play("DxCut", true, 1.2, 0.08)
		b.ap.seek(0.45, true)
		g.combat.fx.burst("frost", at + Vector3.UP * 0.2, Vector3.UP + f, 2.6)
		g.combat.sfx("root_burst", at, 1.0, 1.3)
		g.boss_blow(17.0 * b.hit_scale, f, {"heavy": true, "unblockable": true})
		if not g.player_dead:
			g.combat.clash.hurl(f, 5.5, 3.2)

func hazard() -> Array:
	if b.state != "reach":
		return []
	var rel: Vector3 = b._to_kael()
	var f: Vector3 = b.face if b.t < WARN else dir
	return [{"pos": b._feet() + f * clampf(rel.dot(f), 0.0, 5.5), "r": 1.5, "left": maxf(0.05, WARN - b.t + rel.length() / 12.0)}]

# ------------------------------------------------------------------------------------------ what Kael does
func _enter() -> void:
	stats["crit"] += 1
	steps.clear()
	b._stop_attack()
	b._unmark()
	b._free_hands()
	b.state = "paired"
	b.t = 0.0
	b.meet_t = 0.0
	b.own_blade = true
	if b.music != null:
		b.music.duck = 1.0

func _put(p: Vector3) -> void:
	if b.state not in ["paired", "has_him"]:      # that cut was the last one he could take: his own ending has him now
		return
	g.enemy.global_position = Vector3(p.x, from_y + b.HALF, p.z)

func _leave(open_secs: float) -> void:
	if b.music != null:
		b.music.duck = 0.0
	b._free_hands()
	g.combat.duel.broken_t = 0.0
	if g.enemy_dead or b.state != "paired":
		return
	b._to_chase(open_secs)

func critical() -> Dictionary: return _climb() if way == "fist" else _turn_her()

## Sorn is bent over his own knees. Kael goes up him: a boot on the thigh, a fist in the collar, the pommel into his face twice,
## and on the way down the edge across the chest. Then the boot again, and he goes back four steps.
func _climb() -> Dictionary:
	from_y = b._feet().y
	_enter()
	var c = g.combat
	var from: Vector3 = g.player.global_position + Vector3.DOWN * 0.9
	var o: Vector3 = b._feet()
	var f0: Vector3 = b.face
	var fw: Vector3 = b._to_kael().normalized()
	var rt := fw.cross(Vector3.UP)
	var s: float = c.paired.open_side(o + fw * 0.6 + Vector3.UP * 1.5, rt, 3.4, 1.0 if (g.camera.global_position - o).dot(rt) >= 0.0 else -1.0)
	var r := clampf((from.distance_to(o) - 1.2) / 6.0, 0.14, 0.5)
	var T := {"up": r + 0.24, "one": r + 0.56, "two": r + 0.98, "cut": r + 1.56, "boot": r + 2.10, "end": r + 2.75}
	var back := func(x: float) -> Vector3:      # where he is driven to; the island is small, so not far
		var to: Vector3 = o - fw * 1.5
		var m: Vector3 = b.mid()
		to = Vector3(m.x, o.y, m.z) + ((to - m) * Vector3(1, 0, 1)).limit_length(b.safe_out() - 1.4)
		return o.lerp(to, _e(T["boot"], T["end"], x))
	var gap := func(x: float) -> float: return Body.path([[0.0, Vector3(from.distance_to(o), 0, 0)], [r, Vector3(0.98, 0, 0)], [T["up"], Vector3(0.66, 0, 0)], [T["two"] + 0.1, Vector3(0.66, 0, 0)], [T["cut"] - 0.14, Vector3(1.16, 0, 0)], [T["cut"] + 0.1, Vector3(1.06, 0, 0)], [T["boot"], Vector3(1.0, 0, 0)], [T["end"], Vector3(1.25, 0, 0)]], x).x
	var high := func(x: float) -> float: return 0.44 * _e(r, T["up"], x) * (1.0 - _e(T["two"] + 0.14, T["cut"] - 0.10, x))
	return {"secs": T["end"], "in": 0.3, "out": 0.6,
		"feet": func(x: float) -> Transform3D:
			b.face = f0.slerp(fw, _e(0.0, r, x)).normalized() if f0.dot(fw) > -0.95 else fw
			_put(back.call(x))
			_bent(x, T)
			if x < r:
				return Body.stand(from.lerp(o + fw * 0.98, _e(0.0, r, x)), -fw, -fw)
			return Body.stand(o + fw * (gap.call(x) as float) + Vector3.UP * (high.call(x) as float), -fw, -fw),
		"body": func(x: float) -> Array:
			if x < r:
				return ["pair_run", "guard", "Sprint_Loop", fposmod(x, 0.66), 1.0]
			if x < T["up"] + 0.05:
				return ["pair_kick", "guard", "Sword_Idle", 0.2, 1.0]
			if x < T["one"] + 0.12:
				return ["pair_pom", "attack", "Punch_Cross", lerpf(1.0, 9.0, _e(T["up"] + 0.05, T["one"] + 0.02, x)) / 30.0, 1.0]
			if x < T["two"] + 0.14:
				return ["pair_pom", "attack", "Punch_Cross", lerpf(2.0, 9.0, _e(T["one"] + 0.16, T["two"] + 0.02, x)) / 30.0, 1.0]
			if x < T["cut"] + 0.28:
				return ["pair_cut", "attack", "Sword_Regular_A", (lerpf(1.0, 6.4, _e(T["two"] + 0.14, T["cut"] - 0.06, x)) + 3.4 * clampf((x - T["cut"] + 0.06) / 0.1, 0.0, 1.0) + 4.0 * _e(T["cut"] + 0.05, T["cut"] + 0.3, x)) / 30.0, 1.0]
			if x < T["boot"] + 0.24:
				return ["pair_boot", "guard", "Sword_Idle", 0.5, 1.0]
			return ["pair_rest", "gesture", "Sword_Idle", fposmod(x, 1.6), 1.0],
		"limbs": func(x: float) -> Dictionary:
			if x > r and x < T["two"] + 0.22:      # one boot on him, one hand in his collar, and the hilt coming down
				var w := _e(r, T["up"], x) * (1.0 - _e(T["two"] + 0.08, T["two"] + 0.22, x))
				var thigh: Vector3 = b.fb.at("shin.L").lerp(b.fb.at("thigh.L"), 0.55) + Vector3.UP * 0.12 + fw * 0.10
				var head: Vector3 = b.fb.at("head")
				var hit := maxf(_blow(x, T["one"]), _blow(x, T["two"]))
				var out := {"foot_l": thigh, "hand_l": b.fb.at("neck") + fw * 0.16 - rt * 0.10, "w": w}
				if x > T["up"]:
					out["hand_r"] = (head + fw * 0.42 + Vector3.UP * 0.46 + rt * -0.28).lerp(head + fw * 0.18 + Vector3.UP * 0.02, hit)
					out["blade"] = (fw * 0.8 + Vector3.UP * lerpf(0.9, -0.2, hit) - rt * 0.35).normalized()
				return out
			if x > T["boot"] - 0.28 and x < T["boot"] + 0.24:
				var k2 := clampf((x - T["boot"] + 0.12) / 0.12, 0.0, 1.0)
				var hip := g.player.global_position as Vector3
				var p: Vector3 = (o + fw * 0.66 - rt * 0.16 + Vector3.UP * 0.75).lerp(b.fb.at("chest") + fw * 0.22 + Vector3.DOWN * 0.18, k2)
				return {"foot_r": hip + (p - hip).limit_length(0.92), "w": _e(T["boot"] - 0.28, T["boot"] - 0.14, x) * (1.0 - _e(T["boot"] + 0.08, T["boot"] + 0.24, x))}
			return {},
		"tilt": func(x: float) -> Quaternion:
			return Quaternion(Vector3.RIGHT, -0.16 * _e(r, T["up"], x) * (1.0 - _e(T["two"], T["cut"] - 0.1, x)) + 0.28 * _e(T["boot"] - 0.2, T["boot"], x) * (1.0 - _e(T["boot"] + 0.1, T["end"], x))),
		"beats": [
			[T["up"], func():
				c.sfx("kael_effort", g.player.global_position, 1.0, 1.05)
				c.sfx("hit_metal", b.fb.at("thigh.L"), 0.0, 0.8)],
			[T["one"], func(): _pommel(fw, 10.0)],
			[T["two"], func(): _pommel(fw, -14.0)],
			[T["cut"] - 0.12, func(): c.sfx("swing_heavy", g.player.global_position, 1.0)],
			[T["cut"], func(): _great_cut(fw, rt)],
			[T["boot"], func():
				if b.state != "paired":
					return
				c.weigh("finisher", -fw)
				c.sfx("hit_flesh", b.fb.at("chest"), 4.0, 0.7)
				c.sfx("giant_step", b._feet(), 0.0, 1.2)
				c.fx.burst("dust", b.fb.at("chest") + fw * 0.2, -fw, 0.9)
				b._play("MxReel" if b.has_clip("MxReel") else "Stagger", true, 1.0, 0.06)
				b.fb.turn("chest", Vector3(-18, 0, 0), 24.0)]],
		"eye": func(x: float) -> Vector3:
			var u := _e(T["boot"] - 0.1, T["end"], x)
			return o + rt * s * (2.6 + 0.7 * u) + fw * (0.85 + 0.35 * u) + Vector3.UP * lerpf(1.45, 1.5, u),
		"look": func(x: float) -> Vector3: return o + fw * lerpf(0.45, -0.35, _e(T["boot"], T["end"], x)) + Vector3.UP * (1.42 - 0.22 * _e(T["cut"], T["end"], x)),
		"fov": func(x: float) -> float: return 50.0 - 5.0 * _e(T["up"], T["one"], x) + 8.0 * _e(T["boot"], T["end"], x),
		"done": func(): _leave(0.9)}

func _blow(x: float, at: float) -> float: return _e(at - 0.10, at, x) * (1.0 - _e(at + 0.05, at + 0.20, x))

func _pommel(fw: Vector3, side: float) -> void:
	var c = g.combat
	var h: Vector3 = b.fb.at("head")
	c.weigh("heavy", -fw)
	c.sfx("hit_metal_heavy", h, 2.0, 1.15)
	c.sfx(b.voice() + "_pain", h, 2.0)
	c.fx.burst("flesh", h + fw * 0.12, fw * 0.4 + Vector3.UP * 0.5, 0.9)
	c.fx.burst("metal", h + fw * 0.12, fw + Vector3.UP * 0.6, 0.8)
	b.fb.turn("head", Vector3(26, side, 0), 34.0)

func _great_cut(fw: Vector3, rt: Vector3) -> void:
	var c = g.combat
	c.finisher.bare = true
	c.duel._finishing_blow()
	c.finisher.bare = false
	c.weigh("heavy", -fw)
	c.sfx("hit_metal_heavy", b.fb.at("chest"), 3.0, 0.9)
	c.sfx("flesh_tear", b.fb.at("chest"), 0.0, 1.1)
	c.fx.burst("flesh", b.fb.at("chest") + fw * 0.2, rt * 0.8 + Vector3.UP * 0.4, 1.7)
	c.fx.burst("plate", b.fb.at("chest") + fw * 0.2, rt + Vector3.UP * 0.4, 1.0)
	b.fb.turn("chest", Vector3(-8, 28, 0), 20.0)

func _bent(x: float, T: Dictionary) -> void:
	if b.state != "paired":
		return
	b.pose.planted = false
	b.pose.rate = 13.0
	if x < T["cut"]:
		b._scrub("DxIdle", 0.2, 0.14)
		b.pose.hips = Vector3(0, -0.20, 0.02)
		b.pose.lean = Vector3(lerpf(16.0, -6.0, _e(T["up"], T["one"], x)), 0, 0)
	elif x < T["boot"]:      # what the edge does to him, held a moment
		b._scrub("DxHitB", lerpf(0.05, 0.3, _e(T["cut"], T["cut"] + 0.2, x)), 0.08)
		b.pose.hips = Vector3(0, -0.14, 0)
		b.pose.lean = Vector3(6, 0, 0)
	else:
		b.pose.hips = Vector3(0, -0.08, 0)
		b.pose.lean = Vector3(-8, 0, 0)

## The queen has been dancing with everybody all night. Kael takes the staff between her hands, steps in, and turns her: once
## round, the way the figure goes; and at the end of it, where the man should bow, he cuts.
func _turn_her() -> Dictionary:
	from_y = b._feet().y
	_enter()
	var c = g.combat
	var from: Vector3 = g.player.global_position + Vector3.DOWN * 0.9
	var o: Vector3 = b._feet()
	var f0: Vector3 = b.face
	var fw: Vector3 = b._to_kael().normalized()
	var rt := fw.cross(Vector3.UP)
	var r := clampf((from.distance_to(o) - 1.2) / 6.0, 0.14, 0.5)
	var T := {"take": r + 0.22, "turn": r + 0.40, "stop": r + 1.55, "cut": r + 2.00, "end": r + 2.75}
	var mid_ := o + fw * 0.52
	var s: float = c.paired.open_side(mid_ + Vector3.UP * 1.4, rt, 3.7, 1.0 if (g.camera.global_position - o).dot(rt) >= 0.0 else -1.0)
	var ang := func(x: float) -> float: return TAU * _e(T["turn"], T["stop"], x)
	var axis_ := func(x: float) -> Vector3: return fw.rotated(Vector3.UP, ang.call(x))      # from her to him
	var staff := func(x: float) -> Vector3: return mid_ + Vector3.UP * (1.20 + 0.06 * sin((ang.call(x) as float) * 2.0))
	return {"secs": T["end"], "in": 0.3, "out": 0.7,
		"feet": func(x: float) -> Transform3D:
			var d: Vector3 = axis_.call(x)
			b.face = f0.slerp(fw, _e(0.0, r, x)).normalized() if x < r and f0.dot(fw) > -0.95 else d
			var apart_ := 0.52 + 0.10 * _e(T["stop"], T["cut"], x)
			_put(mid_ - d * apart_ - d * 0.7 * _e(T["cut"], T["cut"] + 0.4, x))
			_led(x, T, staff.call(x), d)
			if x < r:
				return Body.stand(from.lerp(mid_ + fw * 0.56, _e(0.0, r, x)), -fw, -fw)
			return Body.stand(mid_ + d * (0.56 + 0.18 * _e(T["stop"], T["cut"] - 0.1, x)), -d, -d),
		"body": func(x: float) -> Array:
			if x < r:
				return ["pair_run", "guard", "Sprint_Loop", fposmod(x, 0.66), 1.0]
			if x < T["turn"]:
				return ["pair_stand", "guard", "Sword_Idle", 0.2, 1.0]
			if x < T["stop"]:
				return ["pair_step", "guard", "Walk_Loop", fposmod((x - T["turn"]) * 1.15, 1.0), 1.0]
			if x < T["cut"] + 0.30:
				return ["pair_cut", "attack", "Sword_Regular_A", (lerpf(1.0, 6.4, _e(T["stop"], T["cut"] - 0.06, x)) + 3.4 * clampf((x - T["cut"] + 0.06) / 0.1, 0.0, 1.0) + 4.0 * _e(T["cut"] + 0.05, T["cut"] + 0.3, x)) / 30.0, 1.0]
			return ["pair_rest", "gesture", "Sword_Idle", fposmod(x, 1.6), 1.0],
		"limbs": func(x: float) -> Dictionary:
			if x > r - 0.02 and x < T["stop"] + 0.12:
				var d: Vector3 = axis_.call(x)
				var q := d.cross(Vector3.UP)
				return {"hand_l": (staff.call(x) as Vector3) + q * 0.30, "w": _e(r, T["take"], x) * (1.0 - _e(T["stop"], T["stop"] + 0.12, x))}
			return {},
		"tilt": func(x: float) -> Quaternion:
			return Quaternion(Vector3.FORWARD, 0.09 * sin((ang.call(x) as float) * 2.0) * _e(T["turn"], T["turn"] + 0.2, x) * (1.0 - _e(T["stop"] - 0.2, T["stop"], x))),
		"beats": [
			[T["take"], func():
				c.weigh("parry", -fw)
				c.sfx("staff_catch", staff.call(T["take"]), 4.0)
				c.fx.burst("dust", staff.call(T["take"]), Vector3.UP, 0.7)],
			[T["turn"] + 0.05, func(): c.sfx("ilyra_breath", b.fb.at("head"), 3.0)],
			[T["turn"] + 0.35, func(): _splash(o)],
			[T["turn"] + 0.70, func(): _splash(o)],
			[T["cut"] - 0.12, func(): c.sfx("swing_heavy", g.player.global_position, 1.0)],
			[T["cut"], func():
				_great_cut(fw, rt)
				if b.state == "paired":
					b._play("DxReel", true, 0.9, 0.08)
				_splash(o)
				_splash(o)]],
		"eye": func(x: float) -> Vector3:
			var u := _e(T["turn"], T["cut"], x)
			return mid_ + (rt * s).rotated(Vector3.UP, 0.55 * u * s) * lerpf(3.3, 2.8, u) + Vector3.UP * lerpf(1.35, 1.6, u),
		"look": func(_x: float) -> Vector3: return mid_ + Vector3.UP * 1.22,
		"fov": func(x: float) -> float: return 50.0 - 6.0 * _e(T["stop"], T["cut"], x),
		"done": func(): _leave(0.8)}

func _splash(o: Vector3) -> void:
	g.combat.fx.burst("frost", o + Vector3(randf_range(-0.8, 0.8), 0.3, randf_range(-0.8, 0.8)), Vector3.UP, 1.2)

func _led(x: float, T: Dictionary, at: Vector3, d: Vector3) -> void:
	if b.state != "paired":
		return
	b.pose.planted = false
	b.pose.rate = 12.0
	if x > T["cut"]:
		if _once("loose"):
			b._arm(true)
			b.own_blade = false
			b.pose.let_go("", 9.0)
		b.pose.lean = Vector3(-7, 0, 0)
		return
	var q := d.cross(Vector3.UP)
	b._scrub("DxIdle", 0.2, 0.14) if x < T["turn"] or x > T["stop"] else b._walk_clip("left", 1.4)
	b.pose.hips = Vector3(0, -0.06, 0)
	b.pose.lean = Vector3(-3, 0, 6.0 * sin((x - T["turn"]) * 6.0) * _e(T["turn"], T["turn"] + 0.2, x))
	var w := _e(0.0, T["take"], x)      # the staff level between them, her hands outside his
	b._arm(false)
	b._sword_at(at - q * 0.55, q)
	b.pose.blade_w = 0.0
	b.pose.grip("hand.R", at - q * 0.55, w, 14.0)
	b.pose.grip("hand.L", at + q * 0.55, w, 14.0)
	b.fb.turn("head", Vector3(8.0 * sin(x * 3.0), 0, 0), 6.0)
