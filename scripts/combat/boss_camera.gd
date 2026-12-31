extends RefCounted
## The camera in a boss fight. Two parts, both on top of the ordinary camera:
##   frame()  one solver for every boss, fed by a profile of its own. It reads how tall the boss really stands (its
##            head bone, live) and works out the nearest place from which its head and Kael's feet are both in the
##            picture: low behind Kael's shoulder, Kael to one side, the boss to the other.
##   shot()   a short staged view (it lands, it takes the air, the sky breaks, it falls), blended out of and
##            back into the player's own camera, so there is never a cut

## near/far: metres behind Kael; eye: lens height over his feet; fov; side: metres off his shoulder;
## turn: degrees round him in melee, which puts the boss beside him and not behind him; crown: metres of
## helm, horns or halo over the head bone; foot: share of the picture kept under Kael's feet.
const PROFILES := {
	"sentinel":    {"near": 3.0, "far": 6.2, "eye": 1.25, "fov": 64.0, "side": 1.2, "turn": 13.0, "crown": 0.55, "foot": 0.05},
	"gatebreaker": {"near": 3.3, "far": 6.0, "eye": 1.2, "fov": 63.0, "side": 1.0, "turn": 17.0, "crown": 0.45, "foot": 0.05},
	"oathbroken":  {"near": 2.9, "far": 4.7, "eye": 1.75, "fov": 64.0, "side": 0.85, "turn": 20.0, "crown": 0.45, "foot": 0.03},
	"ilyra":       {"near": 3.0, "far": 5.4, "eye": 1.6, "fov": 64.0, "side": 0.95, "turn": 18.0, "crown": 0.5, "foot": 0.04},
	"tyrant":      {"near": 3.0, "far": 5.4, "eye": 1.55, "fov": 64.0, "side": 1.0, "turn": 18.0, "crown": 0.45, "foot": 0.04},
	"sovereign":   {"near": 3.0, "far": 5.8, "eye": 1.55, "fov": 64.0, "side": 1.0, "turn": 18.0, "crown": 0.55, "foot": 0.04},
	"monarch":     {"near": 4.0, "far": 8.4, "eye": 1.35, "fov": 67.0, "side": 1.2, "turn": 13.0, "crown": 1.3, "foot": 0.05},
	"warden":      {"near": 5.0, "far": 11.5, "eye": 1.5, "fov": 70.0, "side": 1.5, "turn": 15.0, "crown": 1.4, "foot": 0.06},
}
const HEADS := ["head", "Head", "neck", "neck_01"]
const TOP := 0.115             # share of the picture that belongs to the boss's name and health

var g
var dist := 4.0
var pitch := 0.0
var eye := 1.4
var head := Vector3.ZERO
var prof := {}
var _for := ""
var _sk: Skeleton3D
var _hb := -1
var _s := {}
var _st := 0.0
var swing := 0.0               # radians round Kael, to where there is room for the lens
var pan := 0.0                 # what the view turns on top, so both of them are in it
var tilt := 0.0
var _swing_to := 0.0
var _swing_t := 0.0

## The profile of the fight that is on, or {} when there is none to frame.
func profile() -> Dictionary:
	var enc := String(g.current_encounter)
	if enc != _for:
		_for = enc
		_sk = null
		head = Vector3.ZERO
		prof = PROFILES.get(String(g.encounters[enc]["kind"]), {}) if enc != "" and not OS.get_cmdline_user_args().has("--old-frame") else {}
		if not prof.is_empty():
			dist = float(prof["near"]) + 0.8
			swing = 0.0
			_swing_to = 0.0
			pan = 0.0
			tilt = 0.0
			eye = float(prof["eye"])
	return prof if is_instance_valid(g.enemy) and not g.enemy_dead else {}

## The crown of the boss, wherever its body has put it.
func top_of(b: Node3D) -> Vector3:
	var ctl = g.combat.duel.controller()
	if ctl != null and ctl.has_method("head_point"):
		return ctl.head_point() + Vector3.UP * float(prof["crown"])
	if not is_instance_valid(_sk) or not b.is_ancestor_of(_sk):
		_sk = null
		for s in b.find_children("*", "Skeleton3D", true, false):
			for n in HEADS:
				_hb = (s as Skeleton3D).find_bone(n)
				if _hb >= 0:
					break
			if _hb >= 0:
				_sk = s
				break
	if _sk == null:
		return b.global_position + Vector3.UP * 1.2
	return _sk.global_transform * _sk.get_bone_global_pose(_hb).origin + Vector3.UP * float(prof["crown"])

func frame(delta: float) -> void:
	var h: Vector3 = top_of(g.enemy)
	var k: Vector3 = g.player.global_position
	head = h if head == Vector3.ZERO or head.distance_to(h) > 40.0 else head.lerp(h, 1.0 - exp(-delta * 4.0))
	var foot: float = k.y - 0.9
	var d := Vector2(head.x - k.x, head.z - k.z).length()
	var up := clampf(head.y - foot, 2.0, 16.0)
	var half := deg_to_rad(float(prof["fov"])) * 0.5
	var near: float = float(prof["near"]) + bias()
	var far: float = float(prof["far"]) + bias()
	var want := far
	var lens: float = prof["eye"]
	var u := 0.0
	for step in 24:
		var l := lerpf(near, far, step / 23.0)
		# The taller it stands over him, the lower the lens goes to take all of it in.
		lens = lerpf(float(prof["eye"]), 0.62, clampf((atan2(up - float(prof["eye"]), l + d) - 0.3) / 0.35, 0.0, 1.0))
		var lo := atan2(up - lens, l + d) - half * (1.0 - TOP * 2.0)            # any flatter and its head is cut off
		var hi := half * (1.0 - float(prof["foot"]) * 2.0) - atan2(lens, l)     # any steeper and his feet are
		want = l
		if lo <= hi:
			u = clampf(atan2(lerpf(1.35, up, 0.42) - lens, l + d * 0.7), lo, hi)
			break
		u = lerpf(hi, lo, 0.42)                                                 # neither will quite do: share what is lost
	# A wall at his back has pushed the lens in: tilt for the distance there really is. His own body comes first.
	var got: float = float(g.get("cam_len")) if g.get("cam_len") != null else want
	if got > 0.5 and got < dist - 0.5:
		var lo2 := atan2(up - lens, got + d) - half * (1.0 - TOP * 2.0)
		var hi2 := half * (1.0 - float(prof["foot"]) * 2.0) - atan2(lens, got)
		u = clampf(u, lo2, hi2) if lo2 <= hi2 else lerpf(hi2, lo2, 0.15)
	if downed():      # thrown down, he wants room round him
		want = maxf(want, minf(near + 1.4, far))
	var closing: bool = String(g.combat.atk).begins_with("exec")
	dist = lerpf(dist, want, 1.0 - exp(-delta * ((9.0 if closing or downed() else 6.0 if bias() > 1.0 and feels() else 3.0) if want > dist else 1.4)))
	eye = lerpf(eye, lens, 1.0 - exp(-delta * 3.0))
	pitch = lerpf(pitch, -u, 1.0 - exp(-delta * 3.6))

## Off his feet, and not only shaken.
func lying() -> bool: return feels() and (g.combat.clash.flight > 0.0 or g.combat.stun_t > 0.3 and String(g.combat.act_name) in ["fallen", "down"])
func downed() -> bool: return feels() and (g.combat.clash.flight > 0.0 or g.combat.stun_t > 0.3)

func feels() -> bool:
	return not prof.is_empty() and preload("res://scripts/combat/feel.gd").on(g)

## With a wall at Kael's back the lens does not come in on him: it goes round to where there is room, his foe still ahead.
## `line` is the yaw that looks straight from Kael to the boss.
func find_room(delta: float, line: float) -> void:
	_swing_t -= delta
	if _swing_t <= 0.0:
		_swing_t = 0.12
		var sp: PhysicsDirectSpaceState3D = g._get_direct_space_state()
		if sp == null:
			return
		var out: Array[RID] = [g.player.get_rid()]
		if is_instance_valid(g.enemy):
			out.append(g.enemy.get_rid())
		var k: Vector3 = g.player.global_position
		var from := k + Vector3.UP * 0.75
		var foe: Vector3 = g.enemy.global_position
		var best := -9.0
		var pick := _swing_to
		for deg in [0.0, 22.0, -22.0, 44.0, -44.0, 66.0, -66.0, 85.0, -85.0]:
			var a := deg_to_rad(deg)
			var to: Vector3 = k + Basis(Vector3.UP, line + a) * Vector3(g.cam_shoulder, eye - 0.9, dist)
			var room: float = g._cam_sweep(sp, from, to, out) / maxf(0.1, from.distance_to(to))
			var lens := from.lerp(to, room)
			var w := clampf(room, 0.0, 0.9) * 1.6 - absf(deg) * 0.0042 - absf(a - _swing_to) * 0.16
			w -= 0.8 * clampf((2.2 - Vector2(lens.x - foe.x, lens.z - foe.z).length()) / 1.2, 0.0, 1.0)      # nor in among his legs
			if feels():
				w -= 1.1 * clampf(lens.distance_to(clear_of(lens)) / 0.8, 0.0, 1.0)      # nor inside him
			if w > best:
				best = w
				pick = a
		_swing_to = pick
	swing = lerpf(swing, _swing_to, 1.0 - exp(-delta * (7.0 if lying() else 3.4)))

## The last word on where it looks: his helm under the bar at the top, Kael's body in the picture, neither off the side.
func hold_both(delta: float, basis: Basis, lens: Vector3) -> Basis:
	var f: float = g.camera.fov
	var vh := deg_to_rad(f) * 0.5
	var vs: Vector2 = g.render_viewport.size
	var hh := atan(tan(vh) * vs.x / maxf(1.0, vs.y)) * 0.70
	var kb: Vector3 = (g.player.global_position - lens) * basis
	var bb: Vector3 = ((g.enemy.global_position + top_of(g.enemy)) * 0.5 - lens) * basis
	var ak := atan2(kb.x, -kb.z)
	var ab := atan2(bb.x, -bb.z)
	var want := 0.0
	if maxf(absf(ak), absf(ab)) > hh and absf(ab) < 2.2:
		want = clampf((ak + ab) * 0.5, ak - hh, ak + hh)
	pan = lerpf(pan, want, 1.0 - exp(-delta * 7.0))
	var b := Basis(Vector3.UP, -pan) * basis
	var hb: Vector3 = (top_of(g.enemy) - lens) * b
	var low := 0.75 if downed() else 0.25      # on his back he is all below the belt
	var lies: Vector3 = ((lens - g.player.global_position) * Vector3(1, 0, 1)).normalized() * 0.8 if downed() else Vector3.ZERO      # head toward the lens
	var cb: Vector3 = (g.player.global_position + lies + Vector3.DOWN * low - lens) * b      # the belt: his legs may go, he may not
	var up := 0.0
	if hb.z < -0.4 and cb.z < (0.3 if lying() else -0.2):
		var over := atan2(hb.y, Vector2(hb.x, hb.z).length()) - vh * (1.0 - TOP * 2.0)
		var spare := atan2(cb.y, Vector2(cb.x, minf(cb.z, 0.0)).length()) + vh * 0.94
		up = clampf(over, 0.0, maxf(0.0, spare)) if spare > 0.0 else maxf(spare, -0.95 if lying() else -0.55 if feels() else -0.2)
	tilt = lerpf(tilt, up, 1.0 - exp(-delta * (9.0 if downed() else 6.0)))
	return b * Basis(Vector3.RIGHT, tilt)

## No lens inside him: it is put back out to arm's length from the line between his feet and his helm.
func clear_of(eye_: Vector3) -> Vector3:
	if feels() and is_instance_valid(g.enemy) and g.combat.duel.controller() != null and g.combat.duel.controller().has_method("lens_out"):
		return g.combat.duel.controller().lens_out(eye_)
	var far := float(preload("res://scripts/combat/feel.gd").KEEP_OUT.get(String(g.current_encounter), 0.0))
	if far <= 0.0 or prof.is_empty() or not is_instance_valid(g.enemy) or not preload("res://scripts/combat/feel.gd").on(g):
		return eye_
	var a: Vector3 = g.enemy.global_position + Vector3.DOWN * 1.1
	var b := top_of(g.enemy)
	var k := clampf((eye_ - a).dot(b - a) / maxf(0.01, (b - a).length_squared()), 0.0, 1.0)
	var p := a.lerp(b, k)
	var off := (eye_ - p) * Vector3(1, 0, 1)
	if off.length() >= far:
		return eye_
	var kd: Vector3 = (g.player.global_position - p) * Vector3(1, 0, 1)
	var out := off.normalized() if off.length() > 0.15 else kd.normalized()
	return eye_ + out * (far - off.length())

## Metres the boss asks for on top: a sweep of the whole court wants a wider picture, a grapple a closer one.
func bias() -> float:
	var c = g.combat.duel.controller()
	return float(c.view_bias()) if c != null and c.has_method("view_bias") else 0.0

## `eye` and `look` are called with 0..1 along the shot and give world points.
func shot(secs: float, eye: Callable, look: Callable, o := {}) -> void:
	_s = {"secs": secs, "eye": eye, "look": look, "fov": float(o.get("fov", 58.0)), "in": float(o.get("in", 0.55)), "out": float(o.get("out", 0.8)), "hold": bool(o.get("hold", true)), "live": bool(o.get("live", false))}
	_st = 0.0
	if _s["hold"]:
		g.motion_lock = true

## Ends an open-ended view now, easing home.
func release() -> void:
	if not _s.is_empty():
		_s["secs"] = _st + float(_s["out"])

func playing() -> bool: return not _s.is_empty()

func stop() -> void:
	if not _s.is_empty() and _s["hold"]:
		g.motion_lock = false
	_s = {}

## Runs last, on the finished gameplay view.
func apply(delta: float) -> void:
	if _s.is_empty():
		return
	if g.player_dead:
		stop()
		return
	_st += delta
	var secs: float = _s["secs"]
	if _s["hold"]:
		g.player_iframes = maxf(g.player_iframes, 0.25)      # nothing touches him while the view is not his
		if _st > secs - float(_s["out"]):
			g.motion_lock = false
			_s["hold"] = false
	if _st >= secs:
		stop()
		return
	var w := smoothstep(0.0, float(_s["in"]), _st) * (1.0 - smoothstep(secs - float(_s["out"]), secs, _st))
	var x := clampf(_st / secs, 0.0, 1.0)
	var eye: Vector3 = (_s["eye"] as Callable).call(x)
	var at: Vector3 = (_s["look"] as Callable).call(x)
	if feels() and not _s["live"]:      # a staged view keeps out of him too
		eye = clear_of(eye)
	if eye.distance_to(at) < 0.5:
		return
	var cam: Camera3D = g.camera
	var home := cam.global_transform
	var set_ := Transform3D(Basis.looking_at(at - eye, Vector3.UP), eye)
	cam.global_transform = Transform3D(Basis(home.basis.get_rotation_quaternion().slerp(set_.basis.get_rotation_quaternion(), w)), home.origin.lerp(eye, w))
	cam.fov = lerpf(cam.fov, float(_s["fov"]), w)
