extends RefCounted
## Kael's combat controller: input, the combo machine, the dodge, guard and parry, lock-on, hit
## detection, his own reactions, and what the camera adds. What each move IS lives in attack_data.gd;
## what the fragment can do lives in shadow_arts.gd; what he has learned lives in skills.gd.
##
## A move runs anticipation -> active (the hitbox is open) -> recovery. One input is remembered and
## plays when the move allows it (chain_at). Lights chain L1-L2-L3-L4; a heavy after 0/1/2/3 lights is
## the overhead, the sweep, the rising cut or the whirl; holding heavy charges. Heavy wind-ups commit;
## everything after the blow can be cancelled into a dodge or a guard.
##
##   LMB light / RMB heavy (hold: charge) / Shift-run + LMB or RMB / in the air: plunge
##   W + LMB at a distance: long thrust / S + LMB close: retreating cut / C + direction: Shadow Step
##   C alone: up behind the nearest foe, out of its shadow (shadow_travel.gd)
##   Q guard, tapped late = parry (LMB after it: riposte) / Q+LMB, Q+RMB, Q+E shadow arts
##   V Hollow Release / F execute / MMB lock-on, wheel switches target

const Data := preload("res://scripts/combat/attack_data.gd")
const Skills := preload("res://scripts/combat/skills.gd")
const Arts := preload("res://scripts/combat/shadow_arts.gd")
const UserSettings := preload("res://scripts/ui/user_settings.gd")
const ATTACKS := Data.ATTACKS
const CombatAudio := preload("res://scripts/combat/combat_audio.gd")
const ImpactFX := preload("res://scripts/combat/impact_fx.gd")
const Duel := preload("res://scripts/combat/duel.gd")
const Feel := preload("res://scripts/combat/feel.gd")

const PARRY_WINDOW := 0.28     # was 0.20, which only a machine met every time
const PARRY_MIN := 0.14       # what the window shrinks to when the guard is only being mashed
## Kael's own posture: blocked blows fill it, and a full one breaks his guard. It empties when he is
## left alone, faster behind a still guard, slower when he is badly hurt. A parry never costs any.
const POSTURE := {"block": 1.5, "heavy": 1.9, "hit": 0.5, "rest": 14.0, "guard_rest": 26.0, "wait": 0.8, "break": 1.0}
const GUARD_FRONT_DOT := 0.15
const LOCK_RANGE := 24.0
const SOFT_RANGE := 4.8
const SOFT_ANGLE := 75.0
const SEVERANCE_TIME := 12.0
const ECHO_WINDOW := 0.2
## Shadow Step: seconds of travel, untouchable from/to, when the next one may start, speed at each end.
const STEP := {"time": 0.27, "safe_from": 0.0, "safe_to": 0.28, "again": 0.62, "fast": 15.5, "slow": 7.0}
const REACT_INPUT := 0.5     # share of a stagger after which a queued input ends it

# Arm keys: [progress, raise, sweep, pitch up, elbow, wrist dev, ease] (ease 0 smooth, 1 accelerate
# into the key = the strike, 2 decelerate into it = anticipation / follow-through).
# Body keys: [progress, rx (- leans in), ry (twist), rz, rise, squash].
const REST_ARM := [0.10, 0.0, 0.12, 0.60, 0.0]

const GUARD_ARM := [0.55, 1.25, 1.35, 1.45, 0.55]
const GUARD_BODY := [0.06, 0.25, 0.0, -0.05, -0.05]
const CHARGE_ARM := [0.95, -0.5, 1.7, 1.8, 0.6]
const FLARE := {"metal": Color(1.0, 0.84, 0.55), "stone": Color(1.0, 0.86, 0.66), "wood": Color(1.0, 0.8, 0.5), "flesh": Color(1.0, 0.72, 0.6), "spirit": Color(0.75, 0.92, 1.0)}
const WHIRL_ARM := [1.1, 1.7, 0.7, 0.7, 0.3]

var g                      # the game (sanctuary_game.gd)
var fx: ImpactFX
var trail: ImpactFX.SwordTrail
var _players: Array[AudioStreamPlayer3D] = []
var _pi := 0

var atk := ""
var atk_t := 0.0
var atk_def: Dictionary = {}
var atk_hits: Dictionary = {}
var atk_dmg_mul := 1.0
var atk_face := Vector3.FORWARD
var _impact_done := false
var buffered := ""
var _feet: Dictionary = STEP      # the dodge under way: a step or a roll
var buffer_t := 0.0
var chain := 0
var chain_t := 0.0
var last_heavy_t := 9.0
var _last_heavy := ""
var rmb_down := false
var rmb_t := 0.0
var charging := false
var guard := false
var guard_t := 0.0
var guard_break_t := 0.0
var counter_t := 0.0
var since_dodge := 9.0
var travel := preload("res://scripts/combat/shadow_travel.gd").new()
var echo_t := 0.0
var echo_cd := 0.0
var lock_target = null
var _let_go := ""             # the fight in which the player took the lock off by hand
const AIM_RANGE := 30.0
const RangedArt := preload("res://scripts/combat/ranged_art.gd")
var ranged := RangedArt.new()
var severance := 0.0
var sev_t := 0.0
var cds := {"void_slash": 0.0, "burst": 0.0, "grasp": 0.0}
var cam_kick := Vector3.ZERO
var framing := 0.0
var _real := 0.0                 # seconds of play, untouched by hit-pauses and slow motion
var paused_t := 0.0              # how long hit-pauses and slow motion have held things up (tests)
var _hitstop_end := 0.0
var _slow_end := 0.0
var _slow_scale := 1.0
var _legacy: LegacyTarget
var _sev_told := false
var arts: Arts
const Ink := preload("res://scripts/combat/ink.gd")
var powers = preload("res://scripts/combat/powers.gd").new()      # what the kingdoms gave him: Ember Edge, Undertow
var ink: Ink                    # his strikes as brush strokes, and the shadow that strikes with him
var duel: Duel
var clash = preload("res://scripts/combat/clash.gd").new()
var finisher = preload("res://scripts/combat/finisher.gd").new()
var paired = preload("res://scripts/combat/paired.gd").new()
var touch_log: Array = []      # how far the blade was from the body on every hit (tests)
var posture := 0.0
var posture_q := 9.0         # seconds since it last rose
var since_press := 9.0       # seconds since the guard key went down (a tap parries too)
var parry_window := PARRY_WINDOW
var _press_paid := true      # the last press met a blow
var cam_roll := 0.0
var clock := 0.0
var _exec_side := 1.0
var _exec_n := 0
var _exec_wait := 0.0
var _sev_wait := 0.0
var breather_until := -1.0      # clock time before which a group starts nothing new (combat_director.breather)
var _exec_view := 0.0        # eases the camera down and across for a finisher
var crossed_t := 0.0
var _cross_body: CollisionObject3D
var act_name := ""           # one of Data.ACTIONS while Kael steps, reels or falls
var act_t := 0.0
var act_def: Dictionary = {}
var stun_t := 0.0            # no control while above zero
var down_cd := 0.0
var fig_dir := Vector3.BACK  # local direction the whole figure tips toward
var dodge_dir := Vector3.FORWARD
var step_chain := 0
var legs := PackedFloat32Array([0, 0, 0, 0, 0, 0])
var hip_drop := 0.0
var gait := Vector2(0, 1)
var charge_kind := "hc"
var _ring_t := 0.0
var _vis_rest := Vector3.INF
var _turns_left := 0
var _pre_done := false
var _hold_t := 0.0
var _zip_to = null
var _zip_gap := 1.5
var _zip_t := 0.0
var _occ_t := 0.0
var _occ_check := 0.0
var _aura := Color(0, 0, 0, 0)
var _aura_t := 0.0
var _aura_dur := 1.0
var _fov_kick := 0.0
var _big := 0.0
var _huge_t := 0.0
var giant = preload("res://scripts/combat/boss_camera.gd").new()
var huge := 0.0              # 1 against something the size of a house: the view stands well back and looks up
var focus_p := Vector3.ZERO
var focus_c := Color.BLACK
var focus_k := 0.0
var focus_t := 0.0
var focus_dur := 1.0
var _rally := 0.0
var _rally_t := 0.0
var _vigil_used := false
var _step_hits := {}
var event_log: Array = []    # [move, event, seconds into it] for the tests
var stats := {"hits": 0, "parries": 0, "blocks": 0, "perfect_dodges": 0, "executions": 0, "attacks": 0, "downs": 0, "steps": 0}
var projectiles: Array[Dictionary] = []
# Rhythm: a light or heavy pressed once, as the last blow finishes, lands harder than a mashed one.
const FLOW := {"early": 0.13, "late": 0.12, "dmg": 1.12, "poise": 1.35}
var _presses := 0            # presses since this move began
var _press_at := -9.0        # atk_t of the first of them
var _flow_next := false
var flow := false            # this move was thrown in rhythm
# The fight camera: over the shoulder, turned a little so the foe stands beside Kael, not behind him.
var fight := 0.0             # 0 walking the world, 1 with a foe in reach
var side := 1.0              # which shoulder
var view_off := 0.0          # how far the lock holds the view off the line to the target (radians)
var _side_t := 0.0
var _yaw_seen := 0.0
var _yaw_idle := 0.0

func setup(game) -> void:
	g = game
	fx = ImpactFX.new()
	fx.game = g
	finisher.setup(self)
	paired.setup(self)
	Feel.buses()
	g.world_root.add_child(fx)
	trail = ImpactFX.SwordTrail.new()
	g.world_root.add_child(trail)
	for i in range(16):
		var ap := AudioStreamPlayer3D.new()
		ap.max_distance = 46.0
		ap.unit_size = 9.0
		ap.bus = "SFX"
		ap.panning_strength = 0.6
		g.world_root.add_child(ap)
		_players.append(ap)
	_legacy = LegacyTarget.new(game)
	arts = Arts.new()
	arts.setup(self)
	powers.setup(self)
	travel.setup(self)
	ink = Ink.new()
	g.world_root.add_child(ink)
	ink.setup(self)
	fx.ink = null if Ink.off() else ink
	ranged.setup(self)
	duel = Duel.new()
	duel.setup(self)
	clash.setup(self)
	Skills.adopt_old_save(int(g.level))

# ------------------------------------------------------------------------------------------------
# Sound, hit-stop, slow motion
# ------------------------------------------------------------------------------------------------
func sfx(name: String, pos: Vector3, vol_db: float = 0.0, pitch: float = 1.0) -> void:
	if _players.is_empty():
		return
	var ap := _players[_pi]
	_pi = (_pi + 1) % _players.size()
	ap.stream = CombatAudio.get_sound(name)
	ap.volume_db = vol_db
	ap.pitch_scale = pitch * randf_range(0.94, 1.06)
	ap.global_position = pos
	ap.play()

## A wind that takes his cape: off wings, off a roar.
func kick_cape(v: Vector3) -> void:
	if g.get("kael_model") != null and "blast" in g.kael_model:
		g.kael_model.blast = v

## A blow of this weight has landed, in a fight that uses feel.gd: it holds, the ground shakes, the lens comes in.
func weigh(kind: String, dir := Vector3.ZERO) -> void:
	hitstop(float(Feel.STOP.get(kind, 0.05)))
	g.cam_shake = maxf(g.cam_shake, float(Feel.SHAKE.get(kind, 0.1)))
	_fov_kick = minf(_fov_kick, float(Feel.PUSH_IN.get(kind, 0.0)))
	cam_kick += dir * 0.05 * (1.0 if kind == "light" else 2.0)

var _drag := 0.0      # seconds the edge goes on dragging after the hold
var _drag_full := 0.0
func hitstop(seconds: float, drag := 0.0) -> void:
	if seconds <= 0.0 or OS.get_cmdline_user_args().has("--no-hitstop"):
		return
	_hitstop_end = maxf(_hitstop_end, _real + seconds)
	_drag = drag
	_drag_full = drag
	Engine.time_scale = 0.06

func slow_motion(seconds: float, scale: float) -> void:
	if OS.get_cmdline_user_args().has("--no-hitstop"):
		return
	_slow_end = maxf(_slow_end, _real + seconds)
	_slow_scale = scale

func _update_time_scale() -> void:
	# Ticks, not the computer's clock: a pause is as long on a slow machine or in a recording as in play.
	_real += 1.0 / Engine.physics_ticks_per_second
	paused_t += (1.0 - Engine.time_scale) / Engine.physics_ticks_per_second
	var now := _real
	if now < _hitstop_end:
		Engine.time_scale = 0.06
	elif now < _slow_end:
		Engine.time_scale = _slow_scale
	elif _drag > 0.0:
		_drag -= 1.0 / Engine.physics_ticks_per_second
		Engine.time_scale = lerpf(1.0, 0.3, clampf(_drag / maxf(_drag_full, 0.001), 0.0, 1.0))
	elif Engine.time_scale != 1.0:
		Engine.time_scale = 1.0

func release_time() -> void:
	_hitstop_end = 0.0
	_drag = 0.0
	_slow_end = 0.0
	Engine.time_scale = 1.0

# ------------------------------------------------------------------------------------------------
# Targets
# ------------------------------------------------------------------------------------------------
func targets() -> Array:
	var out: Array = []
	if _legacy.alive():
		out.append(_legacy)
	if g.combat_dir != null:
		for f in g.combat_dir.foes:
			if f.alive():
				out.append(f)
	return out

func _kpos() -> Vector3:
	return g.player.global_position

func _fwd() -> Vector3:
	var f: Vector3 = -g.player.global_transform.basis.z
	f.y = 0.0
	return f.normalized() if f.length_squared() > 0.0001 else Vector3.FORWARD

func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)

func _los(a: Vector3, b: Vector3, exclude: Array) -> Dictionary:
	var space: PhysicsDirectSpaceState3D = g._get_direct_space_state()
	if space == null:
		return {}
	var ex: Array[RID] = []
	ex.assign(exclude)
	var q := PhysicsRayQueryParameters3D.create(a, b, 1 | 2, ex)
	return space.intersect_ray(q)

func _input_dir() -> Vector3:
	var v := Vector2.ZERO
	if Input.is_key_pressed(KEY_A):
		v.x -= 1.0
	if Input.is_key_pressed(KEY_D):
		v.x += 1.0
	if Input.is_key_pressed(KEY_W):
		v.y -= 1.0
	if Input.is_key_pressed(KEY_S):
		v.y += 1.0
	if v.length_squared() < 0.01:
		return Vector3.ZERO
	var r: Vector3 = g.camera.global_transform.basis.x
	var f: Vector3 = -g.camera.global_transform.basis.z
	return _flat(r * v.x + f * -v.y).normalized().rotated(Vector3.UP, -view_off)

func _cam_fwd() -> Vector3:
	return _flat(-g.camera.global_transform.basis.z).normalized()

## Lock target if any, else the best target in front of where Kael means to strike.
func _pick_target(max_range: float):
	if lock_target != null and lock_target.alive():
		return lock_target
	var want := _input_dir()
	if want == Vector3.ZERO:
		want = _cam_fwd()
	var best = null
	var best_score := 1.0e9
	for t in targets():
		var rel := _flat(t.node().global_position - _kpos())
		var d := rel.length() - float(t.radius())
		if d > max_range or absf(t.node().global_position.y - _kpos().y) > 5.0:
			continue
		var ang := rad_to_deg(want.angle_to(rel.normalized())) if rel.length() > 0.05 else 0.0
		if ang > SOFT_ANGLE:
			continue
		var score := d + ang * 0.04
		if score < best_score:
			best_score = score
			best = t
	return best

## Whom a thrown power goes to: the one locked, or the boss wherever he looks, or whoever is before him.
func aim_foe(reach: float = AIM_RANGE):
	if lock_target != null and lock_target.alive() and gap_to(lock_target) <= reach:
		return lock_target
	if _legacy.alive() and _legacy.boss() and gap_to(_legacy) <= reach:
		return _legacy
	return _pick_target(minf(reach, 18.0))

func aim_point(t) -> Vector3:
	var ctl = duel.controller() if t == _legacy else null
	if ctl != null and ctl.has_method("aim_at"):
		return ctl.aim_at()
	return t.node().global_position + Vector3.UP * minf(1.2, float(t.height()) * 0.5)

## A boss is watched from the first moment (Settings: "Lock onto bosses"). Taking the lock off by hand holds for that fight.
func _watch_boss() -> void:
	if g.current_encounter == "" or not _legacy.alive() or not _legacy.boss():
		_let_go = ""
		return
	if lock_target != null or _let_go == g.current_encounter or g.motion_lock or not bool(UserSettings.get_("lock_bosses")):
		return
	if gap_to(_legacy) < LOCK_RANGE or _legacy.radius() > 2.0 and gap_to(_legacy) < 60.0:
		lock_target = _legacy

## The nearest foe Kael faces while he moves the other way.
func _near_front(want: Vector3):
	for t in targets():
		var rel := _flat(t.node().global_position - _kpos())
		if gap_to(t) < 3.2 and rel.length() > 0.05 and want.dot(rel.normalized()) < -0.6:
			return t
	return null

func gap_to(t) -> float:
	return _flat(t.node().global_position - _kpos()).length() - float(t.radius())

func grounded() -> bool:
	if g.player.is_on_floor() or float(g.airborne_t) < 0.12:
		return true
	return not _los(feet() + Vector3.UP * 0.3, feet() + Vector3.DOWN * 0.45, [g.player.get_rid()]).is_empty()   # a step down is not a fall

func stunned() -> bool:
	return stun_t > 0.0 or guard_break_t > 0.0

func feet() -> Vector3:
	return _kpos() + Vector3.DOWN * 0.88

func off_hand() -> Vector3:
	var sk = g.get("rig_skeleton")
	if sk != null and is_instance_valid(sk):
		var b := (sk as Skeleton3D).find_bone("hand_l" if g.get("kael_model") != null else "hand.R")
		if b >= 0:
			return (sk as Skeleton3D).global_transform * (sk as Skeleton3D).get_bone_global_pose(b).origin
	return _kpos() + Vector3.UP * 0.4 + _fwd() * 0.4

# ------------------------------------------------------------------------------------------------
# Input
# ------------------------------------------------------------------------------------------------
func busy() -> bool:
	return atk != "" or charging or stunned()

## On his back or on his knees: any of the three quick keys brings him up in a roll.
func floored() -> bool:
	return act_name in ["down", "wall", "fallen"] and stun_t > 0.0

func on_light() -> void:
	if Feel.on(g) and floored() and act_t > Feel.GET_UP_AFTER and step():
		return
	if g.player_dead:
		return
	arts.idle_t = 0.0
	if guard and guard_t > PARRY_WINDOW and atk == "":
		arts.cast("void_slash")
		return
	_note_press()
	if travel.on:      # struck as soon as he is up
		buffered = "light"
		buffer_t = 0.6
		return
	if atk != "" or charging or stunned():
		buffered = "light"
		buffer_t = _buffer_time()
		return
	_light_now()

func _note_press() -> void:
	_presses += 1
	if _presses == 1:
		_press_at = atk_t if atk != "" else -9.0
	var off := _press_at - float(atk_def["chain_at"]) if atk != "" else -9.0
	_flow_next = _presses == 1 and atk != "" and not atk.begins_with("exec") and off > -float(FLOW["early"]) and off < float(FLOW["late"])

## A press is remembered for 0.45 s; one made once a slow move is under way is kept until it can be used.
func _buffer_time() -> float:
	if Feel.on(g):
		return Feel.BUFFER + (maxf(0.0, float(atk_def.get("chain_at", atk_def["dur"])) - atk_t) if atk != "" else 0.0)
	if atk != "" and atk_t > float(atk_def["act"][0]) * 0.4:
		return maxf(0.45, float(atk_def.get("chain_at", atk_def["dur"])) - atk_t + 0.08)
	return 0.45

## Which light attack this press means, from what Kael and the foe in front of him are doing.
func _light_now() -> void:
	if counter_t > 0.0 and has_tech("riposte"):
		counter_t = 0.0
		_start("riposte")
	elif not grounded():
		_start("air")
	elif since_dodge < (0.4 if travel.off() else 0.85):
		_start("dodge")
	elif _running():
		_start("run")
	else:
		var want := _input_dir()
		var t = _pick_target(6.8)
		if t == null and want != Vector3.ZERO:
			t = _near_front(want)      # stepping away from someone he is facing
		if t != null and chain_t <= 0.0 and t.downed() and gap_to(t) < 2.6:
			_start("ground")
			return
		if t != null and want != Vector3.ZERO:
			var k := want.dot(_flat(t.node().global_position - _kpos()).normalized())
			var gap := gap_to(t)
			if k > 0.7 and gap > 2.6 and chain_t <= 0.0:
				_start("thrust")
				return
			if k < -0.6 and gap < 3.2:
				_start("back")
				return
		elif t == null and lock_target == null and want == Vector3.ZERO:
			pass
		_start_light()

func _running() -> bool:
	return Input.is_key_pressed(KEY_SHIFT) and _flat(g.player.velocity).length() > 6.0 * 1.15

func _start_light() -> void:
	var n := chain + 1 if chain_t > 0.0 else 1
	if n > (4 if has_tech("finisher") else 3):
		n = 1
	chain = n
	_start("l" + str(n))

func on_heavy_press() -> void:
	if g.player_dead:
		return
	arts.idle_t = 0.0
	if guard and guard_t > PARRY_WINDOW and atk == "":
		arts.cast("burst")
		return
	rmb_down = true
	rmb_t = 0.0
	_note_press()
	if travel.on:
		buffered = "heavy"
		buffer_t = 0.6
		return
	if atk != "" or stunned():
		buffered = "heavy"
		buffer_t = _buffer_time()

func on_heavy_release() -> void:
	if not rmb_down:
		return
	rmb_down = false
	if travel.on:
		return
	if charging:
		var k := clampf((rmb_t - 0.35) / 0.85, 0.0, 1.0)
		charging = false
		_start(charge_kind)
		atk_dmg_mul = 1.0 + 0.7 * k
		if k >= 0.95 and GameState.corruption >= 25.0:
			atk_def["void"] = true
			arts.taint(0.4)
		return
	if atk != "" or stunned():
		return
	_start_heavy()

func _start_heavy() -> void:
	var n := chain if chain_t > 0.0 else 0
	var again := last_heavy_t < 1.25 and _last_heavy == "h1"      # counted from the start of the last one
	chain = 0
	chain_t = 0.0
	if not grounded():
		_start("air")
		return
	if _running():
		_start("rheavy")
		return
	var t = _pick_target(3.0)
	if n == 0 and t != null and t.downed() and gap_to(t) < 2.4:
		_start("ground")
		return
	var id := String(Data.HEAVY_AFTER[clampi(n, 0, 3)])
	if n == 0 and again:
		id = "h2"
	if id == "h3" and not has_tech("rising") or id == "hf" and not has_tech("finisher"):
		id = "h2"
	_start(id)

func on_guard(pressed: bool) -> void:
	if pressed:
		if stunned() or g.player_dead:
			return
		# Pressing again and again without meeting anything closes the window: read the blow.
		parry_window = maxf(PARRY_MIN, parry_window - 0.05) if since_press < 0.5 and not _press_paid else PARRY_WINDOW
		_press_paid = false
		since_press = 0.0
		guard = true
		guard_t = 0.0
		if eased() and buffered in ["light", "heavy"]:
			buffered = ""      # a blow still waiting its turn would take the guard down again
		if atk != "" and not atk.begins_with("exec") and (eased() or atk_t >= float(atk_def["act"][1]) or String(atk_def["str"]) == "light" and atk_t < float(atk_def["act"][0])):
			_end_attack()   # the guard comes up out of a follow-through, or out of a light not yet thrown (on Hard; else out of any blow: a key pressed is a key answered)
	else:
		guard = false

## Whether a good parry does all it can (feel.gd parry_breaks): not on Hard.
func eased() -> bool:
	return Feel.parry_breaks()

## The first moments after the key goes down, held or already let go.
func parrying() -> bool:
	return since_press <= parry_window and not stunned()

func guarding() -> bool:
	return guard or since_press <= maxf(parry_window, 0.16) and atk == ""

func on_dodge() -> void:
	since_dodge = 0.0
	held_t = 0.0
	stats["steps"] += 1
	chain = 0
	chain_t = 0.0
	if atk != "":
		_end_attack()
	charging = false
	rmb_down = false
	buffered = ""
	stun_t = 0.0
	_step_hits.clear()

## Shadow Step. Goes where the stick points; with no direction it gives ground when there is a foe to
## give ground to, and otherwise goes forward. Returns false when Kael may not step now.
func step() -> bool:
	if g.player_dead or (float(g.dodge_time) > 0.0 and step_chain > 0):
		return false
	if act_name in (["down", "wall", "fallen"] if Feel.on(g) else ["down", "wall"]) and stun_t > 0.0:
		if act_t < (0.42 if act_name == "down" else Feel.GET_UP_AFTER + 0.2 if act_name == "wall" else 0.7):
			return false   # still falling
	elif stunned() or dodge_blocked():
		buffered = "dodge"
		buffer_t = 0.35
		return false
	if not travel.off() and not g.swimming():
		return _travel()
	var kit := Feel.on(g)
	if kit:
		if since_dodge < (float(Feel.ROLL["again"]) if step_chain > 0 else float(STEP["again"])):
			if step_chain > 0 or since_dodge > float(Feel.TWICE[1]):
				return false
			if since_dodge < float(Feel.TWICE[0]):
				return false
			step_chain = 1
		else:
			step_chain = 0
	elif since_dodge < float(STEP["again"]):
		if step_chain >= 1 or not has_tech("long_step") or since_dodge < 0.16:
			return false
		step_chain += 1
	else:
		step_chain = 0
	var d := _input_dir()
	if d == Vector3.ZERO:
		d = -_fwd() if lock_target != null or _threatened() else _fwd()
	dodge_dir = d
	on_dodge()
	_feet = STEP if not kit else Feel.ROLL if step_chain > 0 else Feel.TAP
	g.dodge_time = float(_feet["time"])
	g.dodge_cooldown = 0.0
	var l: Vector3 = g.player.global_transform.basis.inverse() * d
	var facing: bool = lock_target != null or _threatened()
	if not facing:
		g._face_direction(d, 0.0, true)
		l = Vector3.FORWARD
	play_action("step_f" if l.z < -0.6 else "step_b" if l.z > 0.6 else "step_r" if l.x > 0.0 else "step_l")
	if kit and step_chain > 0:
		act_def = (act_def as Dictionary).duplicate()
		act_def["dur"] = float(Feel.ROLL["dur"])
	g.player.velocity = Vector3(d.x, 0.0, d.z) * float(_feet["fast"])
	fx.burst("void", _kpos() + Vector3.DOWN * 0.3, -d + Vector3.UP * 0.2, 0.8)
	fx.burst("dust", feet(), -d + Vector3.UP * 0.4, 0.9)
	return true

## Shadow Step as it is now (shadow_travel.gd). A press that comes too early waits for its turn instead of being lost.
func _travel() -> bool:
	if travel.on or since_dodge < float(travel.AGAIN):
		if travel.on or step_chain > 0 or not has_tech("long_step"):      # Second Step: one more, straight out of the first
			if since_dodge > float(travel.AGAIN) - 0.35:
				buffered = "dodge"
				buffer_t = 0.1
			return false
		step_chain = 1
	else:
		step_chain = 0
	var chain_was := step_chain
	var due := {}      # a blow that was about to land: leaving it at the last moment is still a perfect dodge
	if g.has_meta("press"):
		for k in g.get_meta("press").asks:
			var a: Array = g.get_meta("press").asks[k]
			if Engine.get_physics_frames() - int(a[0]) <= 2 and float(a[1]) < 0.26 and float(a[1]) > -0.06:
				due = {"red": bool(a[2])}
	on_dodge()
	step_chain = chain_was
	play_action("step_b")
	travel.begin(_input_dir())
	g.dodge_time = travel.total()
	g.dodge_cooldown = 0.0
	if not due.is_empty():
		var who = travel.foe if travel.foe != null else lock_target
		receive_attack(who.node().global_position if who != null else _kpos() + _fwd(), 0.0, {"foe": who, "unblockable": bool(due["red"]), "boss": who != null and who.boss()})
	return true

func _threatened() -> bool:
	for t in targets():
		if gap_to(t) < 7.0:
			return true
	return false

func step_speed() -> float:
	return lerpf(float(_feet["slow"]), float(_feet["fast"]), clampf(float(g.dodge_time) / float(_feet["time"]), 0.0, 1.0)) * (float(Feel.ROLL["tech"]) if _feet == Feel.ROLL and has_tech("long_step") else 1.0)

func untouchable() -> bool:
	if travel.on or not travel.off() and since_dodge < travel.total() + travel.AFTER and act_name != "fallen":
		return true
	return since_dodge >= float(STEP["safe_from"]) and since_dodge <= float(_feet.get("safe", STEP["safe_to"])) or act_name == "flip" and act_t < 0.5

## The base _dodge runs unless this says the current attack is still committed.
func dodge_blocked() -> bool:
	if stunned():
		return true
	if atk == "":
		return false
	if Feel.on(g):      # out of the wind-up or the follow-through of anything, never out of the cut itself
		return atk.begins_with("exec") or atk_t >= float(atk_def["act"][0]) and atk_t < float(atk_def["act"][1])
	# Anticipation of a heavy is a commitment; light anticipation and every recovery can be cancelled.
	var act0 := float(atk_def["act"][0])
	return String(atk_def["str"]) != "light" and atk_t < act0

func toggle_lock() -> void:
	if lock_target != null:
		if lock_target == _legacy:
			_let_go = g.current_encounter
		lock_target = null
		return
	_let_go = ""
	var best = null
	var best_score := 1.0e9
	var cf := _cam_fwd()
	for t in targets():
		var rel := _flat(t.node().global_position - _kpos())
		var d := rel.length()
		if d > LOCK_RANGE:
			continue
		var ang := rad_to_deg(cf.angle_to(rel.normalized())) if d > 0.05 else 0.0
		if ang > 70.0:
			continue
		var score := ang + d * 1.5
		if score < best_score:
			best_score = score
			best = t
	lock_target = best

func switch_target(dirn: int) -> void:
	if lock_target == null:
		return
	var cam: Camera3D = g.camera
	var cur_x := cam.unproject_position(lock_target.node().global_position).x
	var best = null
	var best_dx := 1.0e9
	var far_one = null
	var far_dx := 1.0e9
	for t in targets():
		if t == lock_target:
			continue
		var p: Vector3 = t.node().global_position
		if cam.is_position_behind(p) or _flat(p - _kpos()).length() > LOCK_RANGE:
			continue
		var dx := (cam.unproject_position(p).x - cur_x) * float(dirn)
		if dx > 0.0 and dx < best_dx:
			best_dx = dx
			best = t
		elif dx <= 0.0 and dx < far_dx:      # nobody further that way: round to the other end
			far_dx = dx
			far_one = t
	if best == null:
		best = far_one
	if best != null:
		lock_target = best

func can_execute():
	for t in targets():
		if t == _legacy and Feel.on(g) and t.executable() and duel.controller() != null and duel.controller().has_method("within"):      # too great to be reached by its middle
			if duel.controller().within(_kpos()):
				return t
			continue
		if t.executable() and gap_to(t) < 2.4 and absf(t.node().global_position.y - _kpos().y) < 2.0 and _los(_kpos() + Vector3.UP * 0.3, t.node().global_position + Vector3.UP * 0.6, [g.player.get_rid(), (t.node() as CollisionObject3D).get_rid()]).is_empty():
			return t
	return null

func try_execute() -> bool:
	if g.player_dead:
		return false
	if stunned() or not grounded() or atk != "" and atk_t < float(atk_def["act"][1]):
		# Pressed a moment early (mid-swing): kept, and thrown as soon as the blade is free.
		if can_execute() != null and not atk.begins_with("exec"):
			_exec_wait = 0.7
			return true
		return false
	_exec_wait = 0.0
	var t = can_execute()
	if t == null:
		return false
	lock_target = t
	if t == _legacy and Feel.on(g) and duel.controller() != null and duel.controller().has_method("grab_move"):
		var ctl = duel.controller()
		if ctl.get("ending") == true and ctl.has_method("kill_move"):      # it is on its knees for the last time
			paired.begin(ctl.kill_move(), "kills")
		else:
			paired.begin(ctl.grab_move(), "grabs")
		stats["executions"] += 1
		return true
	if t == _legacy and finisher.begin(t):
		stats["executions"] += 1
		return true
	var big: bool = float(t.mass()) >= 2.0
	_exec_n += 1
	_start("exec_big" if big else "exec_b" if _exec_n % 2 == 0 else "exec")
	_exec_side = _open_side(t.node())
	atk_hits[t] = true
	zip_to(t.node(), float(t.radius()) + (0.95 if atk != "exec_b" else 1.25))
	t.begin_execution(g.player.global_position, float(atk_def["act"][0]) + 0.05)
	g.player_iframes = maxf(g.player_iframes, float(atk_def["dur"]))
	focus(t.node().global_position + Vector3.UP, Color(0.1, 0.05, 0.02), 0.7, float(atk_def["dur"]) * 0.8)
	if has_tech("executioner"):
		g.player_health = minf(g.player_max_health, g.player_health + g.player_max_health * 0.25)
		arts.gain(100.0)
	stats["executions"] += 1
	slow_motion(0.4, 0.7)
	return true

func has_tech(id: String) -> bool:
	if powers.gone() and (id == "severance" or Arts.ARTS.has(id)):      # it has taken back what it lent
		return false
	return id == "severance" or Skills.owned(id)   # the Release is the fragment's own: its gauge is the only gate

func try_severance() -> bool:
	if severance >= 100.0 and sev_t <= 0.0 and atk.begins_with("exec"):
		_sev_wait = 3.0   # asked for during a finishing blow: it answers when the blow is done
		return false
	if severance < 100.0 or sev_t > 0.0 or g.player_dead or atk.begins_with("exec"):
		return false
	# It answers from the ground too: nothing holds him down through it.
	stun_t = 0.0
	guard_break_t = 0.0
	posture = 0.0
	act_name = ""
	sev_t = SEVERANCE_TIME + 1.5 * arts.tier()
	severance = 0.0
	arts.taint(4.0)
	sfx("severance", _kpos(), 2.0)
	fx.ring(_kpos(), 6.0, Color(0.7, 0.3, 1.0, 0.9), 0.6)
	fx.shroud(feet(), 5.5, 1.1, arts.color(), 1.5)
	fx.burst("void", _kpos() + Vector3.UP, Vector3.UP, 1.4)
	fx.flash(_kpos() + Vector3.UP * 1.5, Color("#a050ff"), 6.0, 9.0)
	slow_motion(0.35, 0.3)
	arts.gain(100.0)
	fx.ribbons(_kpos(), arts.color(), 2.4, 0.8)
	focus(_kpos(), Color(0.12, 0.02, 0.26), 0.9, 0.9)
	aura(arts.color(), sev_t, 1.6)
	if not _sev_told:
		_sev_told = true
		g.show_toast("The fragment answers through Varynth. It always answers.", Color("#d8b4ff"), 4.0)
	# Severance knocks back and staggers everything close when it ignites.
	for t in targets():
		var rel := _flat(t.node().global_position - _kpos())
		if rel.length() < 4.5:
			t.hit({"dmg": 18.0, "poise": 50.0, "dir": rel.normalized(), "str": "heavy", "msg": "HOLLOW RELEASE", "pos": t.node().global_position + Vector3.UP, "knock": 9.0, "down": true, "break": true})
	return true

# ------------------------------------------------------------------------------------------------
# Attack state
# ------------------------------------------------------------------------------------------------
## What this player does most, kept with the save: somebody has been watching (last_king.gd).
func _habit(id: String) -> void:
	var k := "light" if id in ["l1", "l2", "l3", "l4", "back"] else "heavy" if id in ["h1", "h2", "h3", "hc"] else id
	GameState.flags["used." + k] = int(GameState.flags.get("used." + k, 0)) + 1

func _start(id: String) -> void:
	atk = id
	atk_t = 0.0
	_habit(id)
	act_name = ""
	atk_def = (ATTACKS[id] as Dictionary).duplicate()
	atk_dmg_mul = 1.0
	if Feel.on(g) and Feel.LAST_BLOW.has(id):
		atk_def["reach"] = float(atk_def["reach"]) + float(Feel.LAST_BLOW[id])
		atk_def["lunge"] = float(atk_def["lunge"]) * 1.35
	flow = _flow_next
	_flow_next = false
	_presses = 0
	if flow:
		stats["flow"] = int(stats.get("flow", 0)) + 1
		atk_def["poise"] = float(atk_def["poise"]) * float(FLOW["poise"])
	_turns_left = int(atk_def.get("turns", 1)) - 1
	_pre_done = false
	_hold_t = 0.0
	event_log = []
	atk_hits.clear()
	_impact_done = false
	buffered = ""
	stats["attacks"] += 1
	if not id.begins_with("l"):
		chain = 0
	if id.begins_with("h"):
		last_heavy_t = 0.0
		_last_heavy = id
	# Face the target (or where Kael means to strike). Snap most of the way now, the rest eases in
	# during the anticipation so a fast foe stepping aside is still tracked a little.
	var t = lock_target if id.begins_with("exec") else _pick_target(maxf(SOFT_RANGE, float(atk_def.get("seek", 0.0)) + 2.0))
	var face := _input_dir()
	if t != null:
		face = _flat(t.node().global_position - _kpos()).normalized()
	elif face == Vector3.ZERO:
		face = _cam_fwd() if lock_target == null else _fwd()
	atk_face = face
	g._face_direction(face, 0.0, true)
	var dur := float(atk_def["dur"])
	g.atk_arm_keys = atk_def["arm"]
	g.atk_body_keys = atk_def["body"]
	g.atk_two_hand = bool(atk_def["two"])
	g.atk_free = bool(atk_def.get("free", false))
	g.atk_hand = bool(atk_def.get("hand", false))
	if atk_def.has("hop"):
		g.hop_v = float(atk_def["hop"])
	if atk_def.get("plunge", false):
		g.vertical_velocity = maxf(g.vertical_velocity, 1.5)
	g._trigger_kael_action("atk", dur)
	g.attack_cooldown = 0.0
	trail.active = String(atk_def["str"]) != "special" or id == "void_slash" or id.begins_with("exec")
	trail.color = Color(0.72, 0.4, 1.0, 0.7) if sev_t > 0.0 or bool(atk_def.get("void", false)) else Color(0.95, 0.93, 0.86, 0.8)
	var weighty := String(atk_def["str"]) == "heavy" or id.begins_with("exec")
	trail.max_age = 0.24 if atk_def.has("ribbon") or id in ["hc", "rheavy", "h3"] else 0.2 if weighty else 0.15
	trail.weight = 1.0 if weighty else 0.35 if id == "l3" else 0.0
	trail.dark = 1.0 if sev_t > 0.0 or bool(atk_def.get("void", false)) or id == "void_slash" else 0.0
	if Feel.on(g):
		trail.ribbon = true
		trail.max_age = Feel.TRAIL_LIFE
		if weighty:
			sfx("kael_effort", _kpos() + Vector3.UP * 0.6, -9.0)
	else:
		trail.ribbon = false
	g.atk_gain = 1.0 if id.begins_with("exec") else 1.25
	if String(atk_def["str"]) == "special" and not id.begins_with("exec"):
		# The fragment wakes in the hand and the blade before it is let go.
		aura(arts.color(), dur + 0.25, 1.1)
		fx.burst("shade", off_hand() if id == "grasp" else _tip(), Vector3.UP, 0.5)
	if not Ink.off():
		trail.color = Color(ink.hue(id) if not powers.lit() else powers.HOT, 0.75)
	elif id in ["hc", "rheavy", "exec", "exec_big"]:
		trail.color = Color(1.0, 0.85, 0.6, 0.65) if sev_t <= 0.0 else trail.color

func _end_attack() -> void:
	atk = ""
	trail.active = false
	g.atk_free = false
	g.atk_hand = false
	if g.kael_action == "atk":
		g.kael_action_t = g.kael_action_dur   # let the body ease back to the guard stance

func physics_update(delta: float) -> void:
	_update_time_scale()
	since_dodge += delta
	held_t = 0.0 if held_t > 0.0 and (held_by == null or not is_instance_valid(held_by.body) or held_by.state in ["dead", "stagger", "launched", "down"]) else maxf(0.0, held_t - delta)
	since_press += delta
	clock += delta
	_tick_posture(delta)
	travel.tick(delta)
	if _exec_wait > 0.0:
		_exec_wait -= delta
		if not stunned() and (atk == "" or atk_t >= float(atk_def["act"][1])):
			try_execute()
	if _sev_wait > 0.0:
		_sev_wait -= delta
		if not atk.begins_with("exec"):
			_sev_wait = 0.0
			try_severance()
	if atk.begins_with("exec"):
		breather_until = maxf(breather_until, clock + 0.5)
	finisher.tick(delta)
	paired.tick(delta)
	duel.tick(delta)
	clash.tick(delta)
	last_heavy_t += delta
	chain_t = maxf(0.0, chain_t - delta)
	buffer_t = maxf(0.0, buffer_t - delta)
	counter_t = maxf(0.0, counter_t - delta)
	echo_cd = maxf(0.0, echo_cd - delta)
	echo_t = maxf(0.0, echo_t - delta)
	guard_break_t = maxf(0.0, guard_break_t - delta)
	stun_t = maxf(0.0, stun_t - delta)
	down_cd = maxf(0.0, down_cd - delta)
	_rally_t = maxf(0.0, _rally_t - delta)
	arts.tick(delta)
	powers.tick(delta)
	_tick_action(delta)
	_tick_legs(delta)
	_tick_zip(delta)
	_tick_lock(delta)
	if buffered == "dodge" and buffer_t > 0.0 and not dodge_blocked():
		buffered = ""
		step()
	if _step_hits.is_empty() and has_tech("step_echo") and float(g.dodge_time) > 0.0 or not _step_hits.is_empty() and float(g.dodge_time) > 0.0:
		_step_cut()
	for k in cds.keys():
		cds[k] = maxf(0.0, float(cds[k]) - delta)
	if sev_t > 0.0:
		sev_t = maxf(0.0, sev_t - delta)
		if sev_t <= 0.0:
			g._show_message("The fragment quiets.")
	if lock_target != null and (not lock_target.alive() or _flat(lock_target.node().global_position - _kpos()).length() > (LOCK_RANGE + 6.0 if huge < 0.3 else 95.0)):
		lock_target = null
		toggle_lock()   # the lock passes to the next foe when the target falls
	_watch_boss()
	if g.player_dead:
		atk = ""
		charging = false
		guard = false
		stun_t = 0.0
		trail.active = false
		return
	if guard:
		guard_t += delta
		if not Input.is_key_pressed(KEY_Q) and not OS.get_cmdline_user_args().has("--bot-guard"):
			guard = false
	# Charging the heavy: after 0.35 s held the windup becomes a charge; hold up to 1.2 s.
	if rmb_down:
		rmb_t += delta
		if not Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not g.has_meta("bot_rmb"):
			on_heavy_release()
		elif atk == "" and not charging and not stunned() and rmb_t >= 0.35 and has_tech("charged"):
			charging = true
			_ring_t = 0.0
			charge_kind = "hs" if chain_t > 0.0 and chain > 0 and has_tech("whirl") else "hc"
			fx.star(_tip(), Color(1.0, 0.85, 0.55, 0.9), 0.7, 0.25)
			sfx("void" if GameState.corruption >= 25.0 else "swing_heavy", _kpos(), -10.0, 0.6)
	if charging:
		var k := clampf((rmb_t - 0.35) / 0.85, 0.0, 1.0)
		_ring_t -= delta
		if _ring_t <= 0.0:
			_ring_t = lerpf(0.26, 0.16, k)
			ink.gather(k, Ink.RED)
		var arm: Array = WHIRL_ARM if charge_kind == "hs" else CHARGE_ARM
		var twist := 0.95 if charge_kind == "hs" else 0.55
		g.atk_arm_keys = [[0.0] + arm + [0], [1.0] + arm + [0]]
		g.atk_body_keys = [[0.0, 0.2, twist, 0.0, 0.0, -0.05 - 0.03 * k], [1.0, 0.2, twist, 0.0, 0.0, -0.05 - 0.03 * k]]
		g.atk_two_hand = charge_kind != "hs"
		if k >= 1.0 and not g.has_meta("charge_full"):
			g.set_meta("charge_full", true)
			fx.star(_tip(), Color(1.0, 0.95, 0.8, 1.0), 1.5, 0.22)
			fx.burst("dust", feet(), Vector3.UP, 0.7)
		g._trigger_kael_action("atk", 0.3)
		if k >= 1.0 and fmod(rmb_t, 0.25) < delta:
			fx.burst("void" if GameState.corruption >= 25.0 else "amber", _tip(), Vector3.UP, 0.5)
	elif guarding() and atk == "" and act_name == "":
		g.atk_arm_keys = [[0.0] + GUARD_ARM + [0], [1.0] + GUARD_ARM + [0]]
		g.atk_body_keys = [[0.0] + GUARD_BODY, [1.0] + GUARD_BODY]
		g.atk_two_hand = true
		g._trigger_kael_action("atk", 0.25)
	if not charging and g.has_meta("charge_full"):
		g.remove_meta("charge_full")
	if atk == "":
		trail.tick(delta)
		if stunned():
			return
		if buffered != "" and buffer_t > 0.0:
			_consume_buffer()
		return
	atk_t += delta
	var act0 := float(atk_def["act"][0])
	var act1 := float(atk_def["act"][1])
	var dur := float(atk_def["dur"])
	# A plunge waits in its pose until there is ground under it.
	if atk_def.get("plunge", false) and atk_t >= act0 - 0.02 and not g.player.is_on_floor() and _hold_t < 1.6:
		_hold_t += delta
		atk_t = act0 - 0.02
		g.kael_action_t = atk_t
		g.vertical_velocity = minf(g.vertical_velocity, -20.0)
		trail.push(_hilt(), _tip())
		trail.tick(delta)
		return
	# A leap carries Kael to where the blow will land, never through the target.
	if atk_def.has("fly"):
		if atk_t < act0:
			var ft = _pick_target(float(atk_def["seek"]) + 2.0)
			var go: float = float(atk_def["fly"]) if ft == null else clampf((gap_to(ft) - 1.2) / maxf(act0 - atk_t, 0.05), 0.0, float(atk_def["fly"]) * 1.25)
			g.push_vel = _fwd() * go
		if atk_t > act0 - 0.1:
			g.vertical_velocity = minf(g.vertical_velocity, -14.0)
	if atk_def.has("pre") and not _pre_done and atk_t >= float(atk_def["pre"]):
		_pre_done = true
		_cut_down(lock_target)
	# Ease the last of the facing in during anticipation (tracks a sidestepping target a little).
	if atk_t < act0 and not atk.begins_with("exec"):
		var t = _pick_target(maxf(SOFT_RANGE, float(atk_def.get("seek", 0.0)) + 2.0))
		if t != null:
			var want := _flat(t.node().global_position - _kpos()).normalized()
			g._face_direction(want, delta * 0.6)
	# Lunge: the step into the strike happens at the start of the active window.
	if atk_t - delta < act0 and atk_t >= act0:
		var lunge := float(atk_def["lunge"])
		event_log.append([atk, "open", atk_t])
		ink.swing(atk)
		var tgt = _pick_target(maxf(SOFT_RANGE + absf(lunge) * 0.3, float(atk_def.get("seek", 0.0)) + 1.0))
		if tgt != null and lunge > 0.0:
			# Never lunge through the target: stop at striking distance.
			var gap := _flat(tgt.node().global_position - _kpos()).length() - (Feel.LUNGE_GAP if Feel.on(g) and tgt.boss() else float(tgt.radius()) + 1.3)
			if tgt.boss() and Feel.on(g) and duel.controller() != null and duel.controller().has_method("reach_of"):
				gap = duel.controller().reach_of(_kpos()) - 0.75
			lunge = clampf(gap * (4.6 if atk_def.has("seek") else 3.0), 0.0, lunge * (1.5 if atk_def.has("seek") else 1.0))
		g.push_vel += _fwd() * lunge * (1.4 if atk_def.has("leap") else 1.0)
		var vol := -4.0 if String(atk_def["str"]) == "light" else 0.0
		sfx(String(atk_def["sfx"]), _kpos() + Vector3.UP, vol, 1.0 + randf_range(-0.05, 0.05))
		if atk_def.has("special") and not atk.begins_with("exec"):
			if atk in ["ember", "undertow"]:
				powers.release(atk)
			else:
				arts.release(String(atk_def["special"]))
		if atk_def.has("ribbon"):
			fx.ribbons(_kpos() + Vector3.UP * 0.1, Color(0.95, 0.95, 0.9, 0.7) if sev_t <= 0.0 else Color(arts.color(), 0.6), 1.9 if not Feel.on(g) else 1.0, 0.42 if not Feel.on(g) else 0.25)
		if String(atk_def["str"]) == "heavy" or lunge > 4.0:
			fx.burst("dust", feet(), -_fwd() + Vector3.UP * 0.5, 0.9 if lunge > 4.0 else 0.6)
	trail.push(_hilt(), _tip())
	trail.tick(delta)
	if atk_t >= act0 and atk_t <= act1 + delta and float(atk_def["dmg"]) > 0.0:
		# A blow of several turns opens its arc again on every turn.
		var n := int(atk_def.get("turns", 1))
		var span := (act1 - act0) / float(n)
		var turn := clampi(int((atk_t - act0) / span), 0, n - 1)
		if n - 1 - turn < _turns_left:
			_turns_left = n - 1 - turn
			atk_hits.clear()
			fx.ribbons(_kpos() + Vector3.UP * 0.1, Color(0.95, 0.95, 0.9, 0.7), 2.0 if not Feel.on(g) else 1.0, 0.4 if not Feel.on(g) else 0.25)
		_sweep_hits(atk_t, delta, act0 + span * turn, act0 + span * (turn + 1))
	if atk_t >= act1 and not _impact_done:
		_impact_done = true
		event_log.append([atk, "close", atk_t])
		if atk_def.has("ground"):
			_ground_impact()
	if atk_t >= act1:
		trail.active = false
	# Once the blow is through and nothing is queued, a direction walks him out of the follow-through.
	if buffered == "" and atk_t >= float(atk_def["chain_at"]) + (0.06 if String(atk_def["str"]) == "light" else 0.12) and not atk.begins_with("exec") and not charging and _input_dir() != Vector3.ZERO and grounded():
		atk_t = maxf(atk_t, dur)
	# Chain window: the next buffered input may start once the strike is through.
	if atk_t >= float(atk_def["chain_at"]) and buffered != "" and buffer_t > 0.0:
		if atk.begins_with("l"):
			chain_t = 0.6
			if atk == "l4":
				chain = 0
		elif atk in ["run", "dodge", "riposte", "thrust", "back"]:
			chain = 1
			chain_t = 0.6
		_end_attack()
		_consume_buffer()
		return
	if atk_t >= dur:
		if atk.begins_with("l"):
			chain_t = 0.55
			if atk == "l4":
				chain = 0
				chain_t = 0.0
		elif atk in ["run", "dodge", "riposte", "thrust", "back"]:
			chain = 1
			chain_t = 0.5
		_end_attack()

func _consume_buffer() -> void:
	var b := buffered
	buffered = ""
	if b == "light":
		_light_now()
	elif b == "dodge":
		step()
	elif b == "heavy":
		if rmb_down and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			return   # still held: it becomes a charge
		_start_heavy()

# ------------------------------------------------------------------------------------------------
# Kael's body: evasions, being hit, being thrown down; the legs; the pull of the Grasp
# ------------------------------------------------------------------------------------------------
func play_action(id: String) -> void:
	act_name = id
	act_t = 0.0
	act_def = Data.ACTIONS[id]
	if atk != "":
		_end_attack()
	g.atk_arm_keys = [[0.0] + REST_ARM + [0], [1.0] + REST_ARM + [0]]
	g.atk_body_keys = act_def["body"]
	g.atk_gain = 1.0
	g.atk_two_hand = false
	g.atk_free = id == "flip"
	g.atk_hand = false
	g._trigger_kael_action("atk", float(act_def["dur"]))

func _tick_action(delta: float) -> void:
	var vis: Node3D = g.kael_visual
	if not is_instance_valid(vis):
		return
	if _vis_rest == Vector3.INF:
		_vis_rest = vis.position
	var want := Quaternion.IDENTITY
	var lift := 0.0
	if paired.on:
		want = paired.tilt()
	elif act_name != "":
		act_t += delta
		var p := act_t / float(act_def["dur"])
		if p >= 1.0:
			act_name = ""
			if atk == "":
				g.atk_free = false
		elif act_def.has("fig") and (g.get("kael_model") == null or act_name == "flip"):
			var k: Array = g._atk_sample(act_def["fig"], p, 3, false)
			var axis := Vector3.UP.cross(fig_dir).normalized() if act_name == "down" else Vector3.RIGHT
			want = Quaternion(axis, float(k[0]))
			lift = float(k[2])
	elif g.get("kael_model") == null and atk != "" and not atk.begins_with("exec") and not atk_def.has("plunge"):
		# The weight goes over the front foot with the blow, and comes back off it.
		var b: Array = g._atk_sample(atk_def["body"], clampf(atk_t / float(atk_def["dur"]), 0.0, 1.0), 5, false)
		if b.size() == 5:
			want = Quaternion(Vector3.RIGHT, clampf(float(b[0]) * 0.4, -0.2, 0.1)) * Quaternion(Vector3.BACK, clampf(float(b[2]) * 0.4, -0.1, 0.1))
	var sc := vis.scale
	vis.quaternion = vis.quaternion.normalized().slerp(want, 1.0 - exp(-delta * 20.0))
	vis.scale = sc
	vis.position = vis.position.lerp(_vis_rest + Vector3.UP * lift, 1.0 - exp(-delta * 20.0))

## Kael takes the blow: a flinch, a reel, or off his feet.
func _react(dir: Vector3, heavy: bool) -> void:
	if atk.begins_with("exec"):
		return
	charging = false
	rmb_down = false
	buffered = ""
	if sev_t > 0.0 and not heavy:
		return
	if atk != "":
		_end_attack()
	var l: Vector3 = g.player.global_transform.basis.inverse() * dir
	l.y = 0.0
	fig_dir = l.normalized() if l.length() > 0.05 else Vector3.BACK
	if heavy and down_cd <= 0.0 and sev_t <= 0.0:
		down_cd = 3.0
		stats["downs"] += 1
		play_action("down")
		stun_t = 1.12
		g.player_iframes = maxf(g.player_iframes, 1.5)
		g.push_vel = dir * 11.0
		if not g.current_encounter.is_empty():
			clash.hurl(dir, 7.0 if clash._big_foe() else 5.0)      # a boss's heavy blow carries him
		guard = false
		_fov_kick = -4.0
	elif heavy:
		play_action("reel")
		stun_t = 0.42
	else:
		play_action("flinch")
		stun_t = 0.2

func _resume_attack() -> void:
	g.atk_arm_keys = atk_def["arm"]
	g.atk_body_keys = atk_def["body"]
	g._trigger_kael_action("atk", float(atk_def["dur"]))
	g.kael_action_t = atk_t

func _tick_legs(delta: float) -> void:
	var a: Array = Data.POSES["stand"]
	var b: Array = a
	var k := 0.0
	var track: Array = []
	var p := 0.0
	var air: bool = not g.player.is_on_floor() and float(g.airborne_t) > 0.08
	var moving := clampf(_flat(g.player.velocity).length() / 3.0, 0.0, 1.0)
	var hold := 1.0
	if atk != "":
		track = Data.LEGS.get(atk, [])
		p = atk_t / float(atk_def["dur"])
	elif act_name != "":
		track = act_def["legs"]
		p = act_t / float(act_def["dur"])
	elif charging:
		a = Data.POSES["coil"]
		b = a
		hold = 1.0 - moving * 0.6
	elif air:
		a = Data.POSES["air"]
		b = a
		hold = 0.55
	elif guard or lock_target != null:
		a = Data.POSES["stance"]
		b = a
		hold = 0.8 * (1.0 - moving)
	if not track.is_empty():
		for i in range(track.size() - 1):
			if p <= float(track[i + 1][0]) or i == track.size() - 2:
				a = Data.POSES[track[i][1]]
				b = Data.POSES[track[i + 1][1]]
				k = smoothstep(0.0, 1.0, clampf((p - float(track[i][0])) / maxf(float(track[i + 1][0]) - float(track[i][0]), 0.001), 0.0, 1.0))
				break
		if p > 0.8 and atk != "":
			hold = 1.0 - moving * 0.7
	var e := 1.0 - exp(-delta * 20.0)
	for i in 6:
		legs[i] = lerpf(legs[i], lerpf(float(a[i]), float(b[i]), k) * hold, e)
	# Hips sink by what the straighter leg lost, so a foot is always on the ground.
	var drop := 0.28 - maxf(_leg_len(0), _leg_len(3))
	hip_drop = lerpf(hip_drop, 0.0 if air else drop, e)
	var v: Vector3 = g.player.global_transform.basis.inverse() * g.player.velocity
	var dirn := Vector2(v.x, -v.z)
	gait = gait.lerp(dirn.normalized() if dirn.length() > 0.4 else Vector2(0, 1), 1.0 - exp(-delta * 10.0))

func _leg_len(i: int) -> float:
	return (0.15 * cos(legs[i]) + 0.13 * cos(legs[i] - legs[i + 1])) * cos(legs[i + 2])

func aura_now() -> Color:
	return Color(_aura, _aura.a * clampf(_aura_t / 0.4, 0.0, 1.0)) if _aura_t > 0.0 else Color(arts.color(), 0.5 if arts.tier() >= 3 else 0.25 if arts.tier() == 2 else 0.0)

func aura(col: Color, dur: float, strength: float) -> void:
	_aura = Color(col, strength)
	_aura_t = dur

## Darkens the world round one point for a moment (combat_hud.gd draws it).
func focus(pos: Vector3, col: Color, strength: float, dur: float) -> void:
	focus_p = pos
	focus_c = col
	focus_k = strength
	focus_t = dur
	focus_dur = maxf(dur, 0.01)

func _tick_posture(delta: float) -> void:
	posture_q += delta
	crossed_t = maxf(0.0, crossed_t - delta)
	if crossed_t <= 0.0 and _cross_body != null:
		if is_instance_valid(_cross_body):
			g.player.remove_collision_exception_with(_cross_body)
		_cross_body = null
	if posture_q > float(POSTURE["wait"]) and posture > 0.0:
		var hp := clampf(float(g.player_health) / maxf(1.0, float(g.player_max_health)), 0.0, 1.0)
		var still: bool = guard and _flat(g.player.velocity).length() < 0.5
		posture = maxf(0.0, posture - delta * float(POSTURE["guard_rest" if still else "rest"]) * (0.5 + 0.5 * hp))

## Stepping into a red attack at the last moment: Kael goes through the shadow of whoever threw it and
## comes out behind them.
func _cross(foe) -> void:
	stats["crossings"] = int(stats.get("crossings", 0)) + 1
	var n: Node3D = foe.node()
	if n is CollisionObject3D:
		_cross_body = n
		g.player.add_collision_exception_with(n)
		crossed_t = 0.6
	g.dodge_time = float(STEP["time"])
	since_dodge = minf(since_dodge, 0.06)
	fx.burst("void", n.global_position + Vector3.UP, dodge_dir, 1.6)
	if Feel.on(g):      # his, and no bigger than he is
		fx.ribbons(_kpos() + Vector3.UP * 0.3, Color(arts.color(), 0.4), 0.7, 0.3)
	else:
		fx.ribbons(n.global_position + Vector3.UP, arts.color(), 1.6, 0.5)
		fx.slash_flare(n.global_position + Vector3.UP * 1.2, 0.0, 1.6, arts.color())
	arts.gain(14.0)
	counter_t = 0.0
	foe.crossed()
	_word("THROUGH THE SHADOW", n.global_position + Vector3.UP * 1.6)

## Which side of the finisher has room for the camera.
func _open_side(n: Node3D) -> float:
	var f := _flat(n.global_position - _kpos()).normalized()
	var mid := _kpos() + Vector3.UP * 0.6
	var best := 1.0
	var room := -1.0
	for sd in [1.0, -1.0]:
		var hit := _los(mid, mid + (-f).rotated(Vector3.UP, sd * 0.95) * 4.5, [g.player.get_rid()])
		var r: float = 4.5 if hit.is_empty() else mid.distance_to(hit["position"])
		if r > room + 0.3:
			room = r
			best = sd
	return best

## The last one standing falls: the world holds its breath for a moment.
func last_blow(pos: Vector3) -> void:
	focus(pos, Color(0.09, 0.05, 0.02), 0.65, 0.9)
	slow_motion(0.45, 0.35)
	_fov_kick = -7.0

func zip_to(n: Node3D, gap: float) -> void:
	_zip_to = n
	_zip_gap = gap
	_zip_t = 0.5

func _tick_zip(delta: float) -> void:
	if _zip_t <= 0.0:
		return
	_zip_t -= delta
	if not is_instance_valid(_zip_to):
		_zip_t = 0.0
		return
	var rel := _flat((_zip_to as Node3D).global_position - _kpos())
	var left := rel.length() - _zip_gap
	if left < 0.1:
		_zip_t = 0.0
		g.push_vel *= 0.2
		return
	g.push_vel = rel.normalized() * minf(24.0, left / maxf(delta, 0.001))
	g.player_iframes = maxf(g.player_iframes, 0.05)

## A foe the player cannot see any more does not hold the camera for long.
func _tick_lock(delta: float) -> void:
	if targets().is_empty():
		_vigil_used = false
	if lock_target == null or lock_target.boss():
		_occ_t = 0.0
		return
	_occ_check -= delta
	if _occ_check <= 0.0:
		_occ_check = 0.15
		var n: Node3D = lock_target.node()
		var ex: Array = [g.player.get_rid()]
		if n is CollisionObject3D:
			ex.append((n as CollisionObject3D).get_rid())
		var seen: bool = _los(_kpos() + Vector3.UP * 0.6, n.global_position + Vector3.UP * minf(1.4, float(lock_target.height()) * 0.7), ex).is_empty()
		_occ_t = 0.0 if seen else _occ_t + 0.15
	if _occ_t > 1.5 and huge > 0.5 and giant.feels():
		_occ_t = 0.0                # a slab between them does not end a duel
	if _occ_t > 1.5:
		_occ_t = 0.0
		lock_target = null

## Echoing Step: what the shadow passes through, it cuts.
func _step_cut() -> void:
	for t in targets():
		if not _step_hits.has(t) and gap_to(t) < 0.9:
			_step_hits[t] = true
			var n: Node3D = t.node()
			t.hit({"dmg": 12.0 * arts.power(), "poise": 14.0, "dir": dodge_dir, "str": "light", "msg": "ECHOING STEP", "pos": n.global_position + Vector3.UP, "knock": 1.0})
			fx.slash_flare(n.global_position + Vector3.UP, -20.0, 0.8, arts.color())

## The first half of the giants' finisher: the leg goes, the giant drops to a knee.
func _cut_down(t) -> void:
	if t == null:
		return
	var n: Node3D = t.node()
	var pos := n.global_position + Vector3.UP * (0.8 if atk != "exec_b" else 1.2) + (_kpos() - n.global_position).normalized() * float(t.radius())
	fx.slash_flare(pos, 8.0, 1.6, FLARE.get(String(t.material()), FLARE["metal"]))
	fx.burst(String(t.material()), pos, Vector3.UP, 1.6)
	sfx(CombatAudio.hit_sound_for(String(t.material())), pos, 0.0, 0.9)
	t.jolt((n.global_position - _kpos()).normalized())
	hitstop(0.1)
	_fov_kick = -4.0

## Somebody has hold of him. A step tears loose; a blow that lands on them does too.
var held_t := 0.0
var held_by
func hold_on(f, t: float) -> void:
	held_t = maxf(held_t, t)
	held_by = f

func move_scale() -> float:
	if held_t > 0.0:
		return 0.2
	if stunned():
		return 0.0
	if charging:
		return 0.22
	if atk != "":
		var act1 := float(atk_def["act"][1])
		if atk.begins_with("exec"):
			return 0.0
		if atk == "hs" and atk_t < act1:
			return 0.45   # the whirl can be steered
		if atk_t < act1:
			return 0.0
		var out := clampf((atk_t - act1) / maxf(float(atk_def["dur"]) - act1, 0.05), 0.0, 1.0)
		return lerpf(0.3, 0.85, out) if String(atk_def["str"]) == "light" else lerpf(0.05, 0.6, out * out)
	if act_name == "flip":
		return 0.5
	if guard:
		return 0.45
	if lock_target != null and not Input.is_key_pressed(KEY_SHIFT):
		return 0.82   # circling a foe
	return 1.0

## True while the combat layer owns Kael's facing (attacks, guard, charge, lock-on).
func owns_facing() -> bool:
	return atk != "" or charging or guard or stunned() or act_name == "flip" or (lock_target != null and not Input.is_key_pressed(KEY_SHIFT))

## Which way the next blow comes from, if one is about to land and Kael could see it coming (not from
## behind him) and it can be blocked at all. ZERO when there is none.
const GUARD_TURN := 125.0
func _striker() -> Vector3:
	var best := Vector3.ZERO
	var soon := 0.4
	for f in g.combat_dir.foes:
		if not is_instance_valid(f.body) or f.state not in ["tell", "active"] or not f.atk.has("hits") or bool(f.atk.get("unblockable", false)):
			continue
		var to := _flat(f.body.global_position - _kpos())
		if to.length() > 6.0 or to.length() < 0.05 or rad_to_deg(_fwd().angle_to(to.normalized())) > GUARD_TURN:
			continue
		for h in f.atk["hits"]:
			var left := float(h[0]) - float(f.st)
			if float(h[1]) > float(f.st) and left < soon:
				soon = left
				best = to.normalized()
	return best

func face_update(delta: float, move_dir: Vector3) -> void:
	if atk != "" or stunned():
		return
	if charging:
		var ct = _pick_target(9.0)
		if ct != null:
			g._face_direction(_flat(ct.node().global_position - _kpos()).normalized(), delta)
		return
	if guard or parrying():
		var by := _striker()
		if by != Vector3.ZERO:
			g._face_direction(by, delta * 2.0)      # the guard turns to meet a flanker's blow, locked on or not
			return
	if lock_target != null and lock_target.alive():
		var want := _flat(lock_target.node().global_position - _kpos()).normalized()
		g._face_direction(want, delta)
	elif guard:
		g._face_direction(_cam_fwd() if move_dir == Vector3.ZERO else _cam_fwd(), delta)

# ------------------------------------------------------------------------------------------------
# Hit detection: the strike sweeps an arc in Kael's frame (from the attack's start angle to its end
# angle over the active window, matching the arm keys) and the real blade segment is tested too.
# Each foe is struck once per swing; a wall between Kael and the foe stops the blade.
# ------------------------------------------------------------------------------------------------
func _hilt() -> Vector3:
	var grip = g.get("sword_grip")
	if grip != null and is_instance_valid(grip):
		return (grip as Node3D).global_position
	return _kpos() + Vector3.UP * 1.2

func _tip() -> Vector3:
	var grip = g.get("sword_grip")
	if grip != null and is_instance_valid(grip):
		var gn := grip as Node3D
		return gn.global_position + (-gn.global_transform.basis.z).normalized() * 1.22
	return _kpos() + Vector3.UP * 1.2 + _fwd() * 1.4

var _blade_was: Array = []
var _touch := {}      # where the blade met him: {"d", "at", "bone"}

func _sweep_hits(t: float, delta: float, act0: float, act1: float) -> void:
	var sw: Array = atk_def["sweep"]
	var a0 := float(sw[0])
	var a1 := float(sw[1])
	var u0 := clampf((t - delta - act0) / maxf(act1 - act0, 0.001), 0.0, 1.0)
	var u1 := clampf((t - act0) / maxf(act1 - act0, 0.001), 0.0, 1.0)
	var lo := minf(lerpf(a0, a1, u0), lerpf(a0, a1, u1))
	var hi := maxf(lerpf(a0, a1, u0), lerpf(a0, a1, u1))
	var vertical := absf(a1 - a0) < 1.0
	var width := float(atk_def.get("width", 14.0))
	var reach := float(atk_def["reach"]) * (1.15 if sev_t > 0.0 else 1.0)
	var f := _fwd()
	var right := Vector3(-f.z, 0.0, f.x)   # Kael's right in the ground plane
	var tip := _tip()
	var hilt := _hilt()
	if t - delta < act0 or _blade_was.is_empty():
		_blade_was = [hilt, tip]
	var was: Array = _blade_was
	_blade_was = [hilt, tip]
	for tg in targets():
		if atk_hits.has(tg):
			continue
		var body: Node3D = tg.node()
		var rel := _flat(body.global_position - _kpos())
		var d := rel.length()
		var rad := float(tg.radius())
		if d - rad > reach:
			continue
		if absf(body.global_position.y - _kpos().y) > 2.6 + float(tg.height()) * 0.5:
			continue
		var ang := 0.0
		if d > 0.05:
			ang = rad_to_deg(atan2(rel.dot(right), rel.dot(f)))
		var pad := width + rad_to_deg(atan2(rad, maxf(d, 0.3)))
		var in_arc := false
		if vertical:
			in_arc = u1 >= 0.45 and absf(ang) <= pad
		else:
			in_arc = ang >= lo - pad and ang <= hi + pad
		# The real blade passing through the foe's capsule counts as well.
		if not in_arc:
			var axis_a := body.global_position + Vector3.UP * 0.2
			var axis_b := body.global_position + Vector3.UP * maxf(1.0, float(tg.height()) - 0.4)
			var dd := 9.0      # everywhere it has been since the last tick: a fast cut may not jump over a foe
			for q in 4:
				var w := (q + 1) / 4.0
				dd = minf(dd, _seg_seg((was[0] as Vector3).lerp(hilt, w), (was[1] as Vector3).lerp(tip, w), axis_a, axis_b))
			in_arc = dd < rad + 0.15
		var ctl = duel.controller() if tg.boss() and Feel.on(g) else null
		if ctl != null and ctl.has_method("touch"):      # nothing is hit until the steel is on him
			var near := {"d": 99.0}
			for q in 4:
				var w := (q + 1) / 4.0
				var n: Dictionary = ctl.touch((was[0] as Vector3).lerp(hilt, w), (was[1] as Vector3).lerp(tip, w))
				if float(n["d"]) < float(near["d"]):
					near = n
			if float(near["d"]) > Feel.TOUCH and not (in_arc and t + delta >= act1 and float(near["d"]) < Feel.TOUCH_LATE):
				continue
			_touch = near
			touch_log.append(snappedf(near["d"], 0.01))
			in_arc = true
		if not in_arc:
			continue
		atk_hits[tg] = true
		var chest := body.global_position + Vector3.UP * minf(1.2, float(tg.height()) * 0.55)
		# Bosses keep their own reach rules (the Monarch's growth node sits on the trunk itself).
		var block := {} if tg.boss() else _los(_kpos() + Vector3.UP * 0.35, chest, [g.player.get_rid(), (body as CollisionObject3D).get_rid()] if body is CollisionObject3D else [g.player.get_rid()])
		if not block.is_empty():
			# The blade meets stone first: sparks on the wall, no damage through it.
			fx.burst("metal", block["position"], block["normal"], 0.8)
			sfx("hit_stone", block["position"], -6.0, 1.3)
			hitstop(0.03)
			continue
		_apply_hit(tg, rel.normalized() if d > 0.05 else f)

func _seg_seg(p1: Vector3, q1: Vector3, p2: Vector3, q2: Vector3) -> float:
	var best := 1.0e9
	for i in range(6):
		var a := p1.lerp(q1, float(i) / 5.0)
		var ab := q2 - p2
		var k := clampf((a - p2).dot(ab) / maxf(ab.length_squared(), 0.0001), 0.0, 1.0)
		best = minf(best, a.distance_to(p2 + ab * k))
	return best

func _str_mul() -> float:
	var m := atk_dmg_mul
	if sev_t > 0.0:
		m *= 1.35
	if echo_t > 0.0:
		m *= 1.5
	return m

func _apply_hit(tg, dir: Vector3) -> void:
	event_log.append([atk, "hit", atk_t])
	var body: Node3D = tg.node()
	var strength := String(atk_def["str"])
	var dmg := float(atk_def["dmg"]) * _str_mul()
	var poise := float(atk_def["poise"]) * (1.8 if sev_t > 0.0 else 1.0) * (1.5 if echo_t > 0.0 else 1.0)
	if tg.staggered():
		dmg *= 1.25   # stagger punish
	if flow:
		dmg *= float(FLOW["dmg"])
	echo_t = 0.0
	var pos := body.global_position + Vector3.UP * minf(1.25, float(tg.height()) * 0.55) - dir * float(tg.radius()) * 0.8
	var felt := not _touch.is_empty()
	var ctl = duel.controller() if felt else null
	if felt:
		pos = _touch["at"]
		if ctl.has_method("guards") and ctl.guards():      # steel, not him
			_touch = {}
			tg.hit({"dmg": dmg, "poise": poise, "dir": dir, "str": strength, "attack": atk, "msg": _msg(), "pos": ctl.weapon_at(_hilt(), _tip()), "knock": 0.0, "side": 0.0})
			stats["turned"] = int(stats.get("turned", 0)) + 1
			return
		ctl.struck_at(_touch, strength, signf(float(atk_def["sweep"][1]) - float(atk_def["sweep"][0])))
		_touch = {}
	var info := {"dmg": dmg, "poise": poise, "dir": dir, "str": strength, "attack": atk, "msg": _msg(), "pos": pos, "knock": float(atk_def.get("knock", 2.6 if strength == "light" else 4.5)) * (1.35 if strength == "heavy" else 1.0),
		"side": signf(float(atk_def["sweep"][0]) - float(atk_def["sweep"][1]))}
	for k in ["launch", "down"]:
		if atk_def.has(k):
			info[k] = atk_def[k]
	if atk == "l4":
		info["down"] = true
	var turned: bool = tg.turns(dir, strength)     # plate or a raised shield takes it
	info = powers.strike(tg, info)
	tg.hit(info)
	stats["hits"] += 1
	arts.gain(6.0 if strength == "heavy" else 4.0)
	arts.idle_t = 0.0
	if _rally_t > 0.0 and _rally > 0.0 and has_tech("rally"):
		var back := minf(_rally, dmg * 0.35)
		_rally -= back
		g.player_health = minf(g.player_max_health, g.player_health + back)
		fx.burst("void", _kpos(), Vector3.UP, 0.5)
	var mat := String(tg.material())
	var heavy := strength == "heavy"
	var sw: Array = atk_def["sweep"]
	var cut := float(atk_def.get("cut", 12.0 if float(sw[1]) > float(sw[0]) else -14.0 if float(sw[1]) < float(sw[0]) else 82.0))
	var flare: Color = FLARE.get(mat, FLARE["metal"]) if sev_t <= 0.0 else arts.color()
	if felt:
		fx.burst("plate", pos, -dir + Vector3.UP * 0.5, 1.6 if heavy else 0.8)      # it sheds what it is made of
		if heavy:
			fx.burst("dust", pos, -dir, 0.6)
	elif Ink.off():
		fx.slash_flare(pos, cut, (1.45 if heavy else 0.85) * (1.2 if atk == "l4" else 1.0) * (0.6 if turned else 1.0), flare)
	ink.bite(pos, dir, cut, heavy, Feel.LAST_BLOW.has(atk) or atk in ["hc", "rheavy", "hf"], ink.hue(atk))
	if flow and not felt:
		if Ink.off():
			fx.slash_flare(pos, cut + 24.0, 0.9, Color("#ffffff") if arts.tier() < 1 else arts.color())
		arts.gain(2.0)
	if turned and not heavy:
		# The edge skids off: sparks back along the blade, and Kael is pushed off his step.
		fx.burst("metal", pos, -dir + Vector3.UP * 0.2, 1.5)
		g.push_vel -= dir * 3.0
		cam_roll -= 0.012
	if tg.tainted():
		fx.burst("shade", pos, dir + Vector3.UP * 0.4, 0.8 if heavy else 0.5)
	if heavy and not felt:
		_fov_kick = -5.0
		if float(atk_def["stop"]) >= 0.12:
			focus(pos, Color(0.07, 0.04, 0.02), 0.5, 0.3)
	fx.burst(mat, pos, (-dir if mat in ["metal", "stone"] else dir * 0.7) + Vector3.UP * 0.4, (1.7 if heavy else 1.0) * (0.6 if turned else 1.0))
	if mat == "metal" or mat == "stone":
		fx.burst("metal", pos, -dir + Vector3.UP * 0.6, 0.6)
	if sev_t > 0.0 or bool(atk_def.get("void", false)):
		fx.burst("void", pos, dir + Vector3.UP * 0.3, 1.0)
	fx.flash(pos, Color("#ffd9a0") if mat == "metal" else Color("#ffe8c8"), (3.0 if heavy else 1.8) * (Feel.FLASH if felt else 1.0), 4.0)
	sfx("hit_metal_heavy" if heavy and mat == "metal" else CombatAudio.hit_sound_for(mat), pos, 2.0 if heavy else -2.0, 0.92 if heavy else 1.0)
	if felt:
		weigh("last" if Feel.LAST_BLOW.has(atk) else "heavy" if heavy else "light", dir)
		if Feel.LAST_BLOW.has(atk):
			arts.gain(Feel.COMBO_UMBRA)
	elif Feel.old_weight():
		hitstop(float(atk_def["stop"]) * (1.2 if tg.boss() else 1.0))
	else:      # what the edge meets decides how it holds
		var w: Array = Feel.MEETS.get("turned" if turned else mat, Feel.MEETS["flesh"])
		var ends: bool = tg.has_method("alive") and not tg.alive()
		hitstop(float(atk_def["stop"]) * float(w[0]) * (1.2 if tg.boss() else 1.0) + (0.02 if ends else 0.0), float(w[1]))
		g.cam_shake = maxf(g.cam_shake, float(w[2]) * (2.4 if heavy else 1.0))
		_fov_kick = minf(_fov_kick, -1.2 if not heavy else -6.0 if ends else -5.0)
	cam_roll += (0.028 if heavy else 0.011) * (1.0 if float(sw[1]) > float(sw[0]) else -1.0 if float(sw[1]) < float(sw[0]) else 0.0)
	cam_kick += dir * float(atk_def["kick"]) + Vector3.DOWN * float(atk_def["kick"]) * (0.6 if heavy else 0.2)
	severance = minf(100.0, severance + (6.0 if heavy else 3.0)) if sev_t <= 0.0 else severance

func _msg() -> String:
	if atk == "hc" and bool(atk_def.get("void", false)):
		return "HOLLOW SUNDERING"
	return String(Data.NAMES.get(atk, "SWORD HIT"))

## Heavy strikes that meet the ground: shock ring, debris, and an area hit around the blade's point.
func _ground_impact() -> void:
	var center := _kpos() + _fwd() * 2.0
	var r := float(atk_def["ground"]) * (1.2 if sev_t > 0.0 else 1.0)
	var under: Dictionary = _los(center + Vector3.UP * 0.6, center + Vector3.DOWN * 3.0, [g.player.get_rid()])
	var gp: Vector3 = under["position"] if not under.is_empty() else Vector3(center.x, feet().y, center.z)
	if atk != "ground":
		cam_kick += Vector3.DOWN * float(atk_def["kick"]) * 0.8
		_fov_kick = -4.0
	if not Feel.on(g): fx.ring(gp, r, Color(1.0, 0.8, 0.5, 0.8) if sev_t <= 0.0 else Color(0.7, 0.35, 1.0, 0.9), 0.35)
	fx.burst("dust", gp, Vector3.UP, 1.2)
	fx.burst("stone", gp, Vector3.UP, 1.0)
	if atk != "ground":
		fx.crack(gp, r * 0.85, Color("#ff8a38") if sev_t <= 0.0 else Color("#a050ff"))
	sfx("slam", gp, 0.0 if atk in ["hc", "rheavy", "air"] else -4.0)
	var void_hit := sev_t > 0.0 or bool(atk_def.get("void", false))
	if void_hit:
		fx.burst("void", gp, Vector3.UP, 1.6)
		if not Feel.on(g): fx.ring(gp, r * 1.3, Color(0.55, 0.2, 0.9, 0.7), 0.5)
	for tg in targets():
		var rel := _flat(tg.node().global_position - gp)
		if rel.length() - float(tg.radius()) > r * (1.3 if void_hit else 1.0):
			continue
		if atk_hits.has(tg):
			if void_hit:
				tg.hit({"dmg": 14.0, "poise": 15.0, "dir": rel.normalized(), "str": "light", "msg": "HOLLOW ERUPTION", "pos": tg.node().global_position + Vector3.UP, "knock": 2.0})
			continue
		atk_hits[tg] = true
		_apply_hit(tg, rel.normalized() if rel.length() > 0.05 else _fwd())

## Severing Wave: a standing crescent of the fragment's light (shadow_arts.gd decides how many).
func spawn_wave(dir: Vector3, dmg: float, col: Color, size: float = 1.0, foe = null) -> void:
	var origin := _kpos() + Vector3.UP * 0.25 + dir * 0.9
	var mesh := MeshInstance3D.new()
	mesh.mesh = g.fx3d._arc_sheet(1.0 * size, 1.8 * size, -0.95, 0.95, 20)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.disable_fog = true
	m.albedo_color = Color(col, 0.9)
	mesh.material_override = m
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tilt := deg_to_rad(randf_range(14.0, 26.0)) * (1.0 if randf() < 0.5 else -1.0)
	if RangedArt.off():
		g.world_root.add_child(mesh)
		mesh.global_rotation = Vector3(0.0, atan2(-dir.x, -dir.z) + PI * 0.5, deg_to_rad(18.0))
	else:
		mesh.free()
		mesh = ranged.wave_node(size)
		fx.burst("shade", origin, dir, 0.8)
	mesh.global_position = origin
	projectiles.append({"node": mesh, "pos": origin, "dir": dir, "speed": 26.0, "life": 0.65 if foe == null else 1.15, "hit": {}, "dmg": dmg, "size": size, "foe": foe, "tilt": tilt, "puff": 0.0})
	fx.flash(origin, col, 3.5, 5.0)
	fx.slash_flare(origin, 18.0, 1.1, col)

func update_projectiles(delta: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var p: Dictionary = projectiles[i]
		var node: MeshInstance3D = p["node"]
		p["life"] = float(p["life"]) - delta
		if p["foe"] != null and p["foe"].alive() and not (p["hit"] as Dictionary).has(p["foe"]):      # it finds him, however he moves
			var to_him: Vector3 = aim_point(p["foe"]) - (p["pos"] as Vector3)
			if to_him.length() > 0.5:
				p["dir"] = (p["dir"] as Vector3).slerp(to_him.normalized(), 1.0 - exp(-delta * 9.0)).normalized()
		var step: Vector3 = (p["dir"] as Vector3) * float(p["speed"]) * delta
		var from: Vector3 = p["pos"]
		var to: Vector3 = from + step
		var wall := _los(from, to, [g.player.get_rid()])
		if not wall.is_empty() or float(p["life"]) <= 0.0:
			if not wall.is_empty():
				fx.burst("void", wall["position"], wall["normal"], 1.0)
			if is_instance_valid(node):
				node.queue_free()
			projectiles.remove_at(i)
			continue
		p["pos"] = to
		if is_instance_valid(node):
			node.global_position = to
			if node.material_override is StandardMaterial3D:
				(node.material_override as StandardMaterial3D).albedo_color.a = clampf(float(p["life"]) / 0.2, 0.0, 0.85)
			else:
				var d: Vector3 = p["dir"]
				node.global_basis = Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.95 else Vector3.RIGHT) * Basis(Vector3.BACK, float(p["tilt"])) * Basis.from_scale(Vector3.ONE * 1.55 * float(p["size"]))
				(node.material_override as ShaderMaterial).set_shader_parameter("alpha", clampf(float(p["life"]) / 0.18, 0.0, 1.0))
				p["puff"] = float(p["puff"]) - delta
				if float(p["puff"]) <= 0.0:
					p["puff"] = 0.05
					fx.burst("void", to - d * 0.5, -d, 0.4)
		var hit: Dictionary = p["hit"]
		for tg in targets():
			if hit.has(tg):
				continue
			var rel := _flat(tg.node().global_position - to)
			if rel.length() - float(tg.radius()) < 1.4 * float(p["size"]) and absf(tg.node().global_position.y + minf(1.0, float(tg.height()) * 0.5) - to.y) < 1.0 + float(tg.height()) * 0.5:
				hit[tg] = true
				tg.hit({"dmg": float(p["dmg"]), "poise": 24.0, "dir": p["dir"], "str": "light", "msg": "SEVERING WAVE", "pos": to, "knock": 3.0})
				tg.afflict("umbral", 4.0)
				fx.slash_flare(to, 18.0, 1.0, arts.color())
				fx.burst("void", to, p["dir"], 1.2)
				sfx("hit_spirit", to, -2.0, 0.7)
				severance = minf(100.0, severance + 2.0) if sev_t <= 0.0 else severance

# ------------------------------------------------------------------------------------------------
# Incoming attacks: dodge (perfect dodge = Shadow Echo), parry, guard, or a hit.
# info: {"unblockable": bool, "heavy": bool, "name": String, "ranged": bool}
# Returns "dodged" | "parried" | "blocked" | "hit" | "none".
# ------------------------------------------------------------------------------------------------
func receive_attack(source_pos: Vector3, dmg: float, info: Dictionary = {}) -> String:
	if g.player_dead:
		return "none"
	var to_src := _flat(source_pos - _kpos())
	var dir_from_src := -to_src.normalized() if to_src.length() > 0.05 else -_fwd()
	if untouchable():
		if since_dodge < ECHO_WINDOW and echo_cd <= 0.0:
			echo_cd = 2.0
			echo_t = 1.5
			stats["perfect_dodges"] += 1
			slow_motion(0.28, 0.35)
			fx.burst("void", _kpos() + Vector3.UP, Vector3.UP, 1.0)
			arts.gain(18.0 * (2.0 if has_tech("kindle") else 1.0))
			if not Feel.on(g):
				fx.ribbons(_kpos(), arts.color(), 1.5, 0.5)
				focus(_kpos(), Color(0.06, 0.04, 0.16), 0.7, 0.55)
			aura(arts.color(), 1.0, 1.2)
			if bool(info.get("heavy", false)) and not travel.on:
				play_action("flip")   # the big ones he turns over
			if info.get("foe") != null and dodge_dir.dot(to_src.normalized()) > 0.45 and bool(info.get("unblockable", false)):
				_cross(info["foe"])
			else:
				_word("SHADOW ECHO", _kpos() + Vector3.UP * 1.1)
				if bool(info.get("boss", false)) and not bool(info.get("ranged", false)):
					duel.add(duel.DODGE)
		return "dodged"
	if g.player_iframes > 0.0:
		return "none"
	var frontal := to_src.length() < 0.05 or _fwd().dot(to_src.normalized()) > GUARD_FRONT_DOT
	var unblockable := bool(info.get("unblockable", false))
	if (guard or parrying()) and frontal and not unblockable and atk == "":
		var spark := _hilt().lerp(_tip(), 0.55)
		var feel := Feel.on(g)
		if feel and bool(info.get("boss", false)) and not bool(info.get("ranged", false)) and duel.controller() != null and duel.controller().has_method("weapon_at"):
			spark = duel.controller().weapon_at(_hilt(), _tip())      # where the two weapons are nearest
		if parrying():
			stats["parries"] += 1
			_press_paid = true
			parry_window = PARRY_WINDOW
			posture = maxf(0.0, posture - 8.0)
			if bool(info.get("more", false)) and not eased():
				# Another blow of the same chain is coming: steel on steel, and he stays in it.
				arts.gain(6.0)
				ink.turned(spark, false)
				if feel:
					duel.controller().knocked(0.6)
				elif Ink.off():
					fx.slash_flare(spark, 35.0 if stats["parries"] % 2 == 0 else -40.0, 1.1, Color(1.0, 0.9, 0.68))
				fx.burst("metal", spark, to_src.normalized() + Vector3.UP * 0.5, 1.5)
				fx.flash(spark, Color("#fff0c0"), 3.5, 4.0)
				sfx("parry", spark, 1.0, 1.0 + 0.06 * float(stats["parries"] % 3))
				hitstop(0.055)
				cam_kick += -to_src.normalized() * 0.04
				cam_roll += 0.012 if stats["parries"] % 2 == 0 else -0.012
				g.push_vel += dir_from_src * 1.6
				severance = minf(100.0, severance + 5.0) if sev_t <= 0.0 else severance
				return "parried"
			counter_t = 0.9
			if bool(info.get("boss", false)) and not bool(info.get("ranged", false)):
				duel.add(duel.PARRY_HEAVY if bool(info.get("heavy", false)) else duel.PARRY)
			if bool(info.get("heavy", false)):
				g.push_vel += dir_from_src * 6.0
				fx.burst("dust", feet(), -dir_from_src, 1.0)
			arts.gain(14.0 * (2.0 if has_tech("kindle") else 1.0))
			ink.turned(spark, bool(info.get("heavy", false)))
			if not feel and Ink.off():
				fx.slash_flare(spark, 35.0, 1.5, Color(1.0, 0.92, 0.7))
				focus(spark, Color(0.12, 0.07, 0.02), 0.6, 0.45)
			_fov_kick = -5.0
			severance = minf(100.0, severance + 12.0) if sev_t <= 0.0 else severance
			fx.burst("metal", spark, to_src.normalized() + Vector3.UP * 0.5, 2.0)
			fx.flash(spark, Color("#fff0c0"), 5.0 * (Feel.FLASH if feel else 1.0), 5.0)
			sfx("parry", spark, 3.0)
			if feel:
				weigh("parry", -to_src.normalized())
				slow_motion(Feel.STOP["parry"] + Feel.PARRY_SLOW[0], Feel.PARRY_SLOW[1])
			else:
				hitstop(0.09)
				slow_motion(0.25, 0.4)
			cam_kick += -to_src.normalized() * 0.06
			_word("PARRY", spark)
			return "parried"
		stats["blocks"] += 1
		fx.burst("metal", spark, to_src.normalized() + Vector3.UP * 0.4, 1.0)
		sfx("guard", spark, 0.0)
		var big := bool(info.get("heavy", false))
		posture += dmg * float(POSTURE["heavy" if big else "block"]) * (0.5 if has_tech("iron") else 1.0)
		posture_q = 0.0
		g.push_vel += dir_from_src * (8.0 if big else 4.0)
		g.player_health = maxf(1.0, g.player_health - dmg * (0.16 if big else 0.08))
		cam_kick += dir_from_src * (0.09 if big else 0.04)
		hitstop(0.05 if big else 0.03)
		if g.get("kael_model") != null and g.kael_model.has_method("guard_hit"):
			g.kael_model.guard_hit(_fwd().cross(to_src.normalized()).y, big)
		if big:
			fx.burst("dust", feet(), -dir_from_src, 1.0)
		if posture >= 100.0:
			posture = 40.0
			guard = false
			guard_break_t = float(POSTURE["break"])
			play_action("reel")
			fx.star(spark, Color(1.0, 0.35, 0.2), 1.6, 0.35)
			fx.burst("metal", spark, to_src.normalized() + Vector3.UP, 2.0)
			sfx("slam", spark, -2.0, 1.4)
			g.push_vel += dir_from_src * 5.0
			_word("GUARD BROKEN", _kpos() + Vector3.UP * 1.2, Color("#ff8a6a"))
		g.hurt_flash = 0.08
		return "blocked"
	if sev_t > 0.0:
		dmg *= 0.6
	var heavy_blow := bool(info.get("heavy", false))
	# A heavy strike already falling cannot be stopped by a light blow. It still hurts.
	var braced := atk != "" and String(atk_def["str"]) == "heavy" and atk_t > float(atk_def["act"][0]) - 0.12 and atk_t < float(atk_def["act"][1]) and not heavy_blow
	if dmg >= g.player_health and has_tech("last") and not _vigil_used:
		_vigil_used = true
		dmg = maxf(0.0, g.player_health - 1.0)
		severance = 100.0 if sev_t <= 0.0 else severance
		focus(_kpos(), Color(0.14, 0.02, 0.2), 0.9, 1.2)
		slow_motion(0.4, 0.45)
		g.show_toast("Not yet. The watch is not finished.", Color("#d8b4ff"), 3.5)
	var hp0: float = g.player_health
	posture = minf(95.0, posture + dmg * float(POSTURE["hit"]))
	posture_q = 0.0
	_hurt_from(dir_from_src)
	g.blow_passing = true
	g._damage_player(dmg, dir_from_src)
	g.blow_passing = false
	if g.player_health < hp0:
		breather_until = clock + 0.9
		severance = minf(100.0, severance + dmg * 0.5) if sev_t <= 0.0 else severance
		_rally = (hp0 - g.player_health) * 0.6
		_rally_t = 4.0
		g.hurt_flash = 0.25
		if braced:
			g.push_vel *= 0.2
			_resume_attack()
		elif not g.player_dead:
			_react(dir_from_src, heavy_blow)
			sfx("hit_flesh", _kpos() + Vector3.UP * 0.4, 1.0)
			sfx("kael_pain", _kpos() + Vector3.UP * 0.7, -5.0)
	return "hit"


## One word where it happened, gone in half a second.
func _word(s: String, at: Vector3, col: Color = Color("#ffe9b8")) -> void:
	if Feel.mute(g, s):
		return
	g._add_floater(at, s, col, 16)
	if not g.floaters.is_empty():
		g.floaters[g.floaters.size() - 1]["life"] = 0.6

## Which way on the screen the blow came from (the hurt edge of the frame, combat only).
func _hurt_from(dir: Vector3) -> void:
	var l: Vector3 = g.camera.global_transform.basis.inverse() * -dir
	(g.hurt_overlay.material as ShaderMaterial).set_shader_parameter("from", Vector2(l.x, l.z).normalized() if l.length() > 0.1 else Vector2.ZERO)

# ------------------------------------------------------------------------------------------------
# Camera assistance: lock-on yaw, wider framing in a crowd, and impact kicks.
# ------------------------------------------------------------------------------------------------
func camera_assist(delta: float) -> void:
	var near := 0
	for t in targets():
		if _flat(t.node().global_position - _kpos()).length() < 9.0:
			near += 1
	# Something three times his size needs room in the frame.
	var tall := 0.0
	for t in targets():
		if gap_to(t) < 12.0:
			tall = maxf(tall, clampf((float(t.height()) - 2.6) / 1.2, 0.0, 1.0))
	_big = lerpf(_big, tall, 1.0 - exp(-delta * 1.6))
	giant.g = g
	if not giant.profile().is_empty():
		_huge_t = 2.0            # and it stays a moment while the body lies there
		giant.frame(delta)
	_huge_t = maxf(0.0, _huge_t - delta)
	huge = lerpf(huge, 1.0 if _huge_t > 0.0 else 0.0, 1.0 - exp(-delta * 2.4))
	framing = lerpf(framing, clampf(float(near - 1) / 3.0, 0.0, 1.0), 1.0 - exp(-delta * 2.0))
	fight = move_toward(fight, 1.0 if near > 0 else 0.0, delta * (1.6 if near > 0 else 0.7))
	_pick_side(delta)
	if absf(wrapf(g.camera_yaw - _yaw_seen, -PI, PI)) > 0.0005:
		_yaw_idle = 0.0
	else:
		_yaw_idle += delta
	cam_roll = lerpf(cam_roll, 0.0, 1.0 - exp(-delta * 9.0))
	if paired.on and paired.d.has("home") and paired.t > 1.5:      # where the view is to come home to
		var hm: Vector2 = (paired.d["home"] as Callable).call()
		g.camera_yaw = hm.x
		g.camera_pitch = hm.y
		_yaw_seen = hm.x
		view_off = 0.0
		return
	if atk.begins_with("exec") and not (duel.controller() != null and duel.controller().get("colossal") == true) and lock_target != null and is_instance_valid(lock_target.node()):
		# The finisher is watched from the side, low and close.
		var ev := _flat(lock_target.node().global_position - _kpos())
		if ev.length() > 0.3:
			g.camera_yaw = lerp_angle(g.camera_yaw, atan2(-ev.x, -ev.z) + 0.85 * _exec_side, 1.0 - exp(-delta * 7.0))
			g.camera_pitch = lerpf(g.camera_pitch, 0.1, 1.0 - exp(-delta * 6.0))
		_yaw_seen = g.camera_yaw
		view_off = lerpf(view_off, 0.0, 1.0 - exp(-delta * 4.0))
		return
	var off := 0.0
	if travel.eye_on():      # it has the lens (sanctuary_game.gd _update_camera)
		_yaw_seen = g.camera_yaw
		return
	if lock_target != null and lock_target.alive():
		var tp: Vector3 = lock_target.node().global_position
		var rel := _flat(tp - _kpos())
		var ctl = duel.controller()
		if ctl != null and ctl.has_method("view_point"):      # the thing being struck is not the thing being fought: both stay in the picture
			var vp: Vector3 = _flat(ctl.view_point() - _kpos())
			if vp != Vector3.ZERO and vp.length() > 1.5 and rel.length() > 0.1:
				var near_ := clampf((rel.length() - 3.0) / 6.0, 0.0, 1.0)
				rel = vp.normalized() * maxf(1.3, rel.length()) if vp.length() < 8.1 and vp.length() > 7.9 else (vp.normalized() * lerpf(0.8, 0.45, near_) + rel.normalized() * lerpf(0.2, 0.55, near_)).normalized() * maxf(1.3, rel.length())
		if rel.length() > 1.2 or ctl != null and ctl.has_method("view_point"):
			off = side * deg_to_rad(lerpf(17.0, 4.0, clampf((rel.length() - 2.0) / 8.0, 0.0, 1.0))) * (0.5 if _big > 0.5 or lock_target.boss() else 1.0)
			if huge > 0.5 and not giant.prof.is_empty():
				off = side * deg_to_rad(float(giant.prof["turn"])) * lerpf(1.0, 0.45, clampf((rel.length() - 3.0) / 7.0, 0.0, 1.0))
			var want_yaw := atan2(-rel.x, -rel.z) + view_off
			if huge > 0.5 and giant.feels():
				giant.find_room(delta, want_yaw)
				want_yaw += giant.swing
			g.camera_yaw = lerp_angle(g.camera_yaw, want_yaw, 1.0 - exp(-delta * (5.0 if huge < 0.5 else lerpf(2.2, 6.5, clampf(absf(wrapf(want_yaw - g.camera_yaw, -PI, PI)) / 0.9, 0.0, 1.0)))))
			var h := clampf((tp.y - _kpos().y) / maxf(rel.length(), 1.0), -0.6, 0.6)
			var want_pitch := clampf(0.16 - h * 0.6 + (0.05 if rel.length() < 3.0 else 0.0) + 0.06 * framing - 0.07 * _big, -0.55, 0.6)
			if huge > 0.01:
				want_pitch = lerpf(want_pitch, giant.pitch, huge)
			g.camera_pitch = lerpf(g.camera_pitch, want_pitch, 1.0 - exp(-delta * 3.0))
	elif huge > 0.5 and _yaw_idle > 0.4 and _legacy != null and _legacy.alive():
		# Not locked on, hands off the mouse: a thing that size is still never let out of the picture.
		var bp: Vector3 = _legacy.node().global_position
		var br := _flat(bp - _kpos())
		if br.length() > 1.2:
			if not giant.prof.is_empty():
				off = side * deg_to_rad(float(giant.prof["turn"])) * lerpf(1.0, 0.45, clampf((br.length() - 3.0) / 7.0, 0.0, 1.0))
			g.camera_yaw = lerp_angle(g.camera_yaw, atan2(-br.x, -br.z) + view_off, 1.0 - exp(-delta * 2.6))
			g.camera_pitch = lerpf(g.camera_pitch, giant.pitch, 1.0 - exp(-delta * 2.0))
	elif atk != "" and _yaw_idle > 0.5:
		# No lock, hands off the mouse, fighting something at the edge of the frame: the view drifts to it.
		var t = _pick_target(SOFT_RANGE)
		if t != null:
			var r2 := _flat(t.node().global_position - _kpos())
			var diff := wrapf(atan2(-r2.x, -r2.z) - g.camera_yaw, -PI, PI)
			if absf(diff) > 0.6:
				g.camera_yaw += (diff - signf(diff) * 0.6) * (1.0 - exp(-delta * 2.2))
	view_off = lerpf(view_off, off, 1.0 - exp(-delta * 3.0))
	_yaw_seen = g.camera_yaw

## The shoulder with room for the lens. It changes sides only when the one it has is walled in.
func _pick_side(delta: float) -> void:
	_side_t -= delta
	if fight <= 0.0:
		side = 1.0
		return
	if _side_t > 0.0:
		return
	_side_t = 0.35
	var r: Vector3 = _flat(g.camera.global_transform.basis.x).normalized()
	var b: Vector3 = _flat(g.camera.global_transform.basis.z).normalized()
	var from := _kpos() + Vector3.UP * 0.7
	var room := {}
	for s in [side, -side]:
		var to: Vector3 = from + r * s * 1.5 + b * 2.6
		var h := _los(from, to, [g.player.get_rid()])
		room[s] = 1.0 if h.is_empty() else from.distance_to(h["position"]) / from.distance_to(to)
		if s == side and float(room[s]) > 0.8:
			return
	if float(room[-side]) > float(room[side]) + 0.18:
		side = -side
		_side_t = 2.0

func shoulder(base: float) -> float:
	var s := base * (1.0 + 0.35 * fight * (1.0 - _big))
	return side * (lerpf(s, float(giant.prof["side"]), huge) if not giant.prof.is_empty() else s)

static func calm() -> float:
	return 0.25 if bool(UserSettings.get_("reduced_shake")) else 1.0

var _kick_p := Vector3.ZERO
var _kick_v := Vector3.ZERO
func camera_offset(delta: float) -> Vector3:
	var o := cam_kick * calm()
	if g.get("rig") != null and delta < 0.5:      # a blow pushes the lens and it swings back once, instead of fading where it stands
		_kick_v += cam_kick * 34.0
		cam_kick = Vector3.ZERO
		_kick_v += (-_kick_p * 480.0 - _kick_v * 24.0) * minf(delta, 0.03)
		_kick_p = (_kick_p + _kick_v * minf(delta, 0.03)).limit_length(0.34)
		o = _kick_p * calm()
	_fov_kick = lerpf(_fov_kick, 0.0, 1.0 - exp(-delta * 9.0))
	cam_kick = cam_kick.lerp(Vector3.ZERO, 1.0 - exp(-delta * 14.0))
	_exec_view = move_toward(_exec_view, 1.0 if atk.begins_with("exec") else 0.0, delta * 3.0)
	if _exec_view > 0.0:
		var e := smoothstep(0.0, 1.0, _exec_view)
		var toward := Vector3.ZERO
		if lock_target != null and is_instance_valid(lock_target.node()):
			toward = _flat(lock_target.node().global_position - _kpos()).limit_length(1.4) * 0.5
		o += (toward + Vector3.DOWN * 0.75) * e
	return o

func extra_distance() -> float:
	return lerpf(framing * 1.2 - fight * 0.35 * (1.0 - framing) * (1.0 - _big) + _big * 2.7, giant.dist - float(g.camera_distance), huge) + (0.4 if charging else 0.0) - (1.5 if atk in ["exec", "exec_b"] else 0.0)

func extra_fov() -> float:
	return framing * 5.0 * (1.0 - huge) + _big * 5.0 * (1.0 - huge) + (float(giant.prof["fov"]) - g.CAMERA_FOV if not giant.prof.is_empty() else 0.0) * huge + _fov_kick * calm() - (6.0 if atk.begins_with("exec") else 0.0) + (4.0 if sev_t > 0.0 else 0.0)

func process(delta: float) -> void:
	focus_t = maxf(0.0, focus_t - delta)
	_aura_t = maxf(0.0, _aura_t - delta)
	update_projectiles(delta)
	ranged.tick(delta)

# ------------------------------------------------------------------------------------------------
class LegacyTarget:
	## The single-enemy encounters (bosses, Vareth foes, shades) as a strike target. Damage goes
	## through the game's own _damage_enemy so every boss rule (blocks, phases, yields) still holds.
	var g
	func _init(game) -> void:
		g = game
	func alive() -> bool:
		return not g.enemy_dead and is_instance_valid(g.enemy) and not g.current_encounter.is_empty()
	func node() -> Node3D:
		return g.enemy
	func _kind() -> String:
		return String(g.encounters[g.current_encounter]["kind"]) if not g.current_encounter.is_empty() else ""
	func radius() -> float:
		match _kind():
			"monarch":
				return 1.3
			"gatebreaker":
				return 1.0
			"warden":
				return 2.1
			"sentinel", "briar_stag":
				return 0.8
		return 0.55
	func height() -> float:
		return 3.6 if _kind() in ["monarch", "gatebreaker", "warden"] else 2.3
	func material() -> String:
		match _kind():
			"tyrant":      # iron while the plate holds, a man after
				return "metal" if g.boss_ctl != null and int(g.boss_ctl.phase) < 3 else "flesh"
			"sovereign", "memory_warden", "hollow_king":
				return "metal" if g.boss_ctl != null and int(g.boss_ctl.phase) < 3 else "spirit"
			"gatebreaker", "oathbroken":      # men, whatever has been done to them
				return "flesh"
			"sentinel", "ilyra":
				return "metal"
			"monarch":
				return g.monarch.hit_material() if g.monarch != null else "stone"
			"warden":
				return "ichor" if Feel.on(g) else "flesh"
			"root_husk", "briar_stag":
				return "wood"
			"spore_moth", "shade":
				return "spirit"
		return "flesh"
	func staggered() -> bool:
		return g.combat.duel.broken_t > 0.0 or g.monarch != null and String(g.monarch.state) == "stagger" or g.boss_ctl != null and g.boss_ctl.staggered()
	func executable() -> bool:
		return g.combat.duel.executable() and not (g.monarch != null and g.monarch.phase in [2, 4])
	func turns(_dir: Vector3, strength: String) -> bool:
		return g.current_encounter == "sentinel" and g.sentinel_boss != null and g.sentinel_boss.guarding() and strength == "light"
	func tainted() -> bool:
		return _kind() == "shade"
	func jolt(_dir: Vector3) -> void:
		pass
	func crossed() -> void:
		g.combat.duel.add(g.combat.duel.CROSS)
	func boss() -> bool:
		return true
	func mass() -> float:
		return 5.0 if height() > 2.6 or _kind() == "sentinel" else 1.4
	func downed() -> bool:
		return false
	func afflict(_what: String, _t: float) -> void:
		if g.boss_ctl != null:
			g.boss_ctl.on_afflict(_what, _t)
	func hit(info: Dictionary) -> void:
		if g.boss_ctl != null:
			g.boss_ctl.on_strike(info)
		g.combat.duel.add(float(info.get("poise", 0.0)) * 0.35)
		g._damage_enemy(float(info["dmg"]), String(info.get("msg", "SWORD HIT")))
	func begin_execution(_from: Vector3, at: float = 0.75) -> void:
		g.combat.duel.begin_execution(at)
