extends RefCounted
## The shared boss. A new boss is a small script that extends this one and fills in data:
##   MODEL, CLIP events (seconds of each impact frame), and an ATTACKS table. This file does the rest:
##   walking and turning, choosing an attack that fits the distance, telegraph stars, hit windows opened
##   and closed by the animation's own events, one hit per swing, stance breaks, phases, watchdog, death.
## It sits in the game's single-enemy slot (g.enemy is the hit target, g.boss_ctl this controller), so
## health bar, lock-on, damage rules, saving and leaving the fight all come from the game.
## See docs/combat/ADDING_CONTENT.md. The worked example is gate_breaker.gd.
##
## An attack:
##  {"id", "clip", "min", "max" (metres to Kael), "weight", "phase" (from which), "cool",
##   "strikes": [{"on", "off" (event names), "zone": [forward min, forward max, half width] or "ring": r,
##                "dmg", "heavy", "red" (cannot be blocked or parried)}],
##   "turn": radians/s while winding up, "step": metres it steps in with each strike, "speed": clip speed}

const EnemyMaterials := preload("res://scripts/combat/enemy_materials.gd")
const Events := preload("res://scripts/world/vareth/monarch_anim_events.gd")
const HALF := 1.15
const ModelSwap := preload("res://scripts/combat/model_swap.gd")

var g
var body_root: Node3D
var model: Node3D
var ap: AnimationPlayer
var events_node: Node
var state := "intro"      # intro, chase, attack, recover, stagger, roar, or a state of the boss's own
var t := 0.0
var phase := 1
var cooldown := 1.2
var face := Vector3.BACK
var a: Dictionary = {}    # the attack being thrown
var open := -1            # index of the strike whose window is open
var struck := {}          # strike index -> true once it has met Kael (or his guard)
var fired := {}           # events seen in this clip
var speed_mul := 1.0
var last := ""
var cds := {}
var slow_t := 0.0
var hurt_cd := 0.0
var dead := false
var stagger_len := 2.0
var event_log: Array = []
var hit_scale := 1.0
var held := 0.0           # a blow held back at the top of its swing: seconds still to wait
var hold_at := -1.0       # and where in its clip
var tempo := 1.0
var bouts := 0

# --- What a boss provides ------------------------------------------------------------------------
func model_path() -> String: return ""
func model_scale() -> float: return 1.0
func events() -> Dictionary: return {}
func attacks() -> Array: return []
func phase_at() -> Array: return [0.5]          # health fractions where the next phase begins
func radius() -> float: return 1.0
func walk_speed() -> float: return 2.2
func on_phase(_n: int) -> void: pass
func on_event(_ev: String) -> void: pass        # events that are not a strike window
func tick_state(_delta: float) -> bool: return false   # the boss's own states; true when handled
## How often a swing is held back a beat, so that the rhythm has to be watched and cannot be counted.
func hold_chance() -> float: return 0.0
## True when the boss will not die to this blow (it has a last scene of its own).
func last_stand(_message: String) -> bool: return false
## False while the last phase still has to change what it looks like. Nothing may end it before that (not_yet), and if a blow
## knocked it out of the change, it makes the change again as soon as it is on its feet.
func changed() -> bool: return true
var kept := 0.0                 # what not_yet() leaves it with (sanctuary_game.gd reads it once)
func not_yet() -> bool:
	if phase >= 3 and changed(): return false
	kept = minf(g.enemy_health, float(g.enemy_max_health) * 0.10)
	return true
func intro_clip() -> String: return "Roar"
## How far it goes when it is thrown (metres; 0 = it is too heavy, or has its own way out). Over 2.0 m tall
## it is driven back on its feet, otherwise it goes down and gets up again.
func fling() -> float: return 6.0
func drops() -> bool: return model_scale() <= 1.1
## Whether a new phase begins by sending Kael across the arena.
func throws_kael() -> bool: return true
func loops() -> Array: return []
func lend_moves() -> void: pass                 # clips borrowed from another figure (lent_moves.gd), before events go in
## Dangers that are not a strike of its own body: [{"pos", "r", "left"}]. For the tests' player.
func hazards() -> Array: return []

# --- Life ----------------------------------------------------------------------------------------
func setup(game, visual: Node3D) -> bool:
	g = game
	body_root = visual
	hit_scale = clampf(float(g.player_max_health) / 100.0, 1.0, 1.8)
	var id := model_path().get_file().get_basename()
	var path := ModelSwap.path_for(id, model_path())
	if not ResourceLoader.exists(path):
		push_warning("boss model missing: " + model_path())
		return false
	model = (load(path) as PackedScene).instantiate() as Node3D
	model.position.y = -HALF
	model.scale = Vector3.ONE * model_scale()
	body_root.add_child(model)
	EnemyMaterials.apply(model)
	ModelSwap.fit(id, model)
	if path.ends_with("_v4.glb"):
		preload("res://scripts/character/cast_look.gd").apply(model)
	var found := model.find_children("*", "AnimationPlayer", true, false)
	if found.size() > 0:
		ap = found[0]
		lend_moves()
		for c in ap.get_animation_list():
			ap.get_animation(c).loop_mode = Animation.LOOP_LINEAR if String(c) in ["Idle", "Walk", "Run", "Charge", "Stagger"] + loops() else Animation.LOOP_NONE
	_install_events()
	feel = Feel.on(g)
	probing = Engine.get_physics_frames() + 3
	_install_rig()
	if feel:
		_install_feel()
	for k in model.find_children("*", "Skeleton3D", true, false):      # last: it hangs from wherever the rest has put him
		preload("res://scripts/combat/mantle.gd").give(k)
	for c in g.enemy.get_children():
		if c is CollisionShape3D and (c as CollisionShape3D).shape is CapsuleShape3D:
			var s := (c as CollisionShape3D).shape.duplicate() as CapsuleShape3D
			s.radius = radius()
			s.height = maxf(s.height, s.radius * 2.0 + 0.1)
			(c as CollisionShape3D).shape = s
			(c as CollisionShape3D).position.y = s.height * 0.5 - HALF
	face = _to_kael().normalized() if g.player != null else Vector3.BACK
	_play(intro_clip(), true)
	return true

const HitRig := preload("res://scripts/combat/hit_rig.gd")
var rig: SkeletonModifier3D
var skel: Skeleton3D
var trail = null
var _hand := -1
var _tip := Vector3.ZERO

## Borrowed moves from the local Mixamo set (never in the repo). Without them every boss keeps its own.
func borrow(file: String, clips: Array) -> bool:
	var path := "res://assets/characters/mixamo/" + file
	if ap == null or not ResourceLoader.exists(path) or OS.get_cmdline_user_args().has("--no-mixamo"):
		return false
	var ask := {}
	for c in clips:
		ask[c] = c
	return preload("res://scripts/combat/lent_moves.gd").lend(model, ap, path, ask).size() < clips.size()

func heft() -> float: return 1.0
func weapon_hand() -> String: return ""
func _install_rig() -> void:
	var sks := model.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return
	skel = sks[0]
	if heft() > 0.0:
		rig = HitRig.new()
		if rig.setup(skel):
			rig.heft = heft()
			rig.look = 0.8
			rig.set_meta("front", (skel.global_basis.orthonormalized().inverse() * (body_root.global_basis * Vector3.FORWARD)).normalized())
			skel.add_child(rig)
		else:
			rig.free()
			rig = null
	_hand = skel.find_bone(weapon_hand())
	if _hand >= 0:
		_tip = HitRig.tip_of(model, skel, weapon_hand(), model.scene_file_path + model_path())
		if _tip.length() > 0.2:
			trail = preload("res://scripts/combat/impact_fx.gd").SwordTrail.new()
			trail.max_age = 0.17
			trail.color = trail_color()
			g.world_root.add_child(trail)
	_find_meet()

# --- How it feels (numbers in feel.gd; only the fights listed there) --------------------------------
const Feel := preload("res://scripts/combat/feel.gd")
const Body := preload("res://scripts/combat/boss_body.gd")
const Pose := preload("res://scripts/combat/boss_pose.gd")
const Tell := preload("res://scripts/combat/ground_tell.gd")
var feel := false
var fb                         # boss_body.gd: where it can be touched, what gives, what falls off
var pose                       # boss_pose.gd: weight, hands and feet over the clip
var settling                   # pose_settle.gd: no joint jumps from one picture to the next
var edge: ShaderMaterial       # the glow on what is about to strike
var edge_k := 0.0
var music = null
var walking := false
var floor_mark                       # the warning on the ground for this attack
var mark_total := 1.0
var cued := -1
var strikers := {}                 # clip -> [{"part", "near", "far"}, ...] one for each strike: what does the striking, and where it reaches
var was_seg: Array = []
var blow_gap := {}             # strike -> how near its weapon came to him (metres), for the tests
static var _strikers := {}

func flesh() -> Array: return []               # [[bone, bone, thickness], ...]
func voice() -> String: return "sentinel"      # <voice>_pain, _effort, _stagger, _roar, _death
func butt() -> float: return 0.0               # how much of the weapon is behind the hand, as a share of what is before it

func _install_feel() -> void:
	fb = Body.new()
	fb.setup(g, skel, flesh(), voice())
	fb.foot_drop = HALF
	pose = Pose.new()
	pose.body = fb
	pose.g = g
	pose.axis = _tip.normalized() if _tip.length() > 0.2 else Vector3.BACK
	pose.ankle = (skel.get_bone_global_rest(Body.find(skel, "foot.L")).origin.y) * model_scale() if Body.find(skel, "foot.L") >= 0 else 0.2
	if skel.find_bone("hips") < 0:      # one of the cast: which way that skeleton faces is asked of it
		pose.own = (skel.global_basis.orthonormalized().inverse() * body_root.global_basis.orthonormalized()).get_rotation_quaternion()
	skel.add_child(pose)
	settling = preload("res://scripts/combat/pose_settle.gd").give(skel, fb)
	edge = ShaderMaterial.new()
	edge.shader = preload("res://assets/shaders/fx_edge.gdshader")
	if trail != null:
		trail.ribbon = true
		trail.max_age = Feel.TRAIL_LIFE
	_find_arms()

func _drawn(i: int) -> Transform3D: return fb.bone(i) if fb != null else skel.get_bone_global_pose(i)

func _segment(part: String) -> Array:
	var w := func(n: String) -> Vector3: return skel.global_transform * _drawn(Body.find(skel, n)).origin
	if part == "weapon":
		var x := skel.global_transform * _drawn(_hand)
		return [x * (_tip * 0.35), x * _tip]
	if part.begins_with("hand"):
		var e: Vector3 = w.call("forearm" + part.right(2))
		var h: Vector3 = w.call(part)
		return [e, h + (h - e).normalized() * 0.28]
	if part.begins_with("foot"):
		var e2: Vector3 = w.call("shin" + part.right(2))
		var h2: Vector3 = w.call(part)
		return [e2, h2 + (h2 - e2).normalized() * 0.22]
	return [w.call("neck"), w.call("head")]

## For each strike of each move: what it strikes with, and how far in front that is when it does.
func _find_arms() -> void:
	var key := model_path() + str(has_clip("MxIdle") or has_clip("DxIdle"))
	if _strikers.has(key):
		strikers = _strikers[key]
		return
	var was := ap.current_animation
	var front: Vector3 = (body_root.global_basis * Vector3.FORWARD).normalized()
	for x in attacks():
		var c := String(x["clip"])
		if not has_clip(c) or (x.get("strikes", []) as Array).is_empty():
			continue
		var row := []
		for s in x["strikes"]:
			var a0 := _event_time(c, String(s["on"]))
			var a1 := _event_time(c, String(s.get("off", s["on"])))
			var best := {"part": "weapon", "near": 1.0, "far": 3.0}
			var most := -9.0
			for part in ([s["part"]] if s.has("part") else ["foot.R", "foot.L"] if bool(x.get("foot", false)) else ["weapon", "hand.L"]):
				if part == "weapon" and _tip.length() < 0.2:
					continue
				var near := 9.0
				var far := -9.0
				var fast := 0.0
				var last_p := Vector3.INF
				for i in 5:
					skel.reset_bone_poses()
					ap.play(c, 0.0, 1.0)
					ap.seek(lerpf(a0, a1, i / 4.0), true)
					var sg := _segment(part)
					near = minf(near, ((sg[0] as Vector3) - _feet()).dot(front))
					far = maxf(far, ((sg[1] as Vector3) - _feet()).dot(front))
					if last_p != Vector3.INF:
						fast += last_p.distance_to(sg[1])
					last_p = sg[1]
				if fast + far * 0.3 > most:      # what moves is what strikes
					most = fast + far * 0.3
					best = {"part": part, "near": near, "far": far}
			row.append(best)
		strikers[c] = row
	if OS.get_cmdline_user_args().has("--meets"):
		print("ARMS ", strikers)
	if was != "":
		ap.play(was, 0.0)
	_strikers[key] = strikers

func touch(hilt: Vector3, tip: Vector3) -> Dictionary: return fb.touch(hilt, tip)

func struck_at(n: Dictionary, strength: String, side: float) -> void:
	fb.struck(n, strength, side, body_root.global_basis)
	if rig is HitRig:
		rig.kick((_pos() - g.player.global_position), 6.0 if strength == "heavy" else 3.6, -side)
	shaken = maxf(shaken, 0.16)

func weapon_at(hilt: Vector3, tip: Vector3) -> Vector3:
	if _hand < 0 or _tip.length() < 0.2:
		return hilt.lerp(tip, 0.55)
	var x := skel.global_transform * _drawn(_hand)
	return Body.crossing(hilt, tip, x * (_tip * -butt()), x * _tip)

## Turned aside in the middle of a string: the arm jumps, the string goes on.
func knocked(k: float) -> void:
	fb.fling_v += 9.0 * k
	if rig is HitRig:
		rig.kick((_pos() - g.player.global_position), 1.4 * k)

## The last blow of it is turned: the weapon goes wide, its chest is open, it gives half a step.
func _beaten_off() -> void:
	fb.log["beaten"] += 1
	_flinch(-face, true)
	flinch_len = Feel.parry_open() + 0.25
	if Feel.parry_breaks():
		var c := flinch_clip("cut")
		_play(c, true, clampf(_clip_len(c) / (flinch_len + 0.35), 0.6, 1.9), 0.06)
	flinch_v = -face * 1.9
	hurt_cd = Feel.parry_open()
	fb.fling_v += 12.0
	g.combat.sfx(voice() + "_pain", fb.at("head"), 0.0, 1.1)
	g.combat.sfx("hit_metal_heavy", fb.at("hand.R"), -2.0, 1.2)

func prompt_at() -> Vector3:
	return fb.at("chest").lerp(g.camera.global_position, 0.12) if feel else g.enemy.global_position + Vector3.UP

## A warning on the ground that has its own time: a stone coming down, a landing.
func lay(p: Vector3, w: float, l: float, red: bool, secs: float, round_ := true, yaw := 0.0) -> Node3D:
	var n = Tell.make(g, w, l, Feel.DODGE_COL if red else Feel.PARRY_COL, round_)
	n.global_position = p + Vector3.UP * 0.05
	n.rotation.y = yaw
	var tw: Tween = n.create_tween()
	tw.tween_method(func(r: float): n.warn(Feel.DODGE_COL if red else Feel.PARRY_COL, r), 0.0, 1.0, secs)
	tw.tween_interval(0.05)
	tw.tween_callback(n.queue_free)
	return n

## Which strike is coming, or -1.
func _coming() -> int:
	if state != "attack" or a.is_empty() or ap == null or ap.current_animation != String(a["clip"]):
		return -1
	var sl: Array = a.get("strikes", [])
	for i in sl.size():
		if not fired.has(String(sl[i]["on"])):
			return i
	return -1

## How fast the clip runs at `p` seconds into it: back quickly, held, and through; then the weight of it has to be carried.
func _rate(p: float) -> float:
	var sl: Array = a.get("strikes", [])
	var c := String(a["clip"])
	var base := maxf(0.2, speed_mul * float(a.get("speed", 1.0)))
	var from := 0.0
	for i in sl.size():
		var on := _event_time(c, String(sl[i]["on"]))
		var off := maxf(on + 0.02, _event_time(c, String(sl[i].get("off", sl[i]["on"]))))
		if p < on:
			var span := maxf(0.05, on - from)
			var u := (p - from) / span
			if u < 0.52:
				return 1.45
			if u < 0.78:      # held: this is where he is read
				var secs: float = (Feel.HELD + held if i == 0 else Feel.HELD_NEXT) * (0.86 if phase > 2 else 1.0)
				return clampf(span * 0.26 / secs / base, 0.08, 1.4)
			return 1.8
		if p < off:
			return 1.5
		from = off
	if not sl.is_empty() and p < from + 0.12:
		return 0.12 / Feel.CARRY / base
	return 1.1

## Real seconds until the next strike of this attack.
func lead() -> float:
	var i := _coming()
	if i < 0:
		return 9.0
	var on := _event_time(String(a["clip"]), String(a["strikes"][i]["on"]))
	var p := ap.current_animation_position
	var base := speed_mul * float(a.get("speed", 1.0))
	var s := 0.0
	while p < on and s < 4.0:
		p += _rate(p) * base / 60.0
		s += 1.0 / 60.0
	return s

func _cue(delta: float) -> void:
	var i := _coming()
	var want := 0.0
	if i >= 0:
		var l := lead()
		var s: Dictionary = a["strikes"][i]
		var red := bool(s.get("red", false))
		want = smoothstep(Feel.CUE, Feel.CUE * 0.55, l)
		if s.has("ring") and _to_kael().length() < float(s["ring"]) + 1.0 or s.has("zone") and _to_kael().length() < float(s["zone"][1]) + 1.6:
			g.get_meta("press").ask("boss", l, red)
		var sg := _segment(String(strikers[a["clip"]][i]["part"]) if strikers.has(a["clip"]) else "weapon")
		edge.set_shader_parameter("a", (sg[0] as Vector3).lerp(sg[1], 0.55))
		edge.set_shader_parameter("b", sg[1])
		edge.set_shader_parameter("hot", Feel.DODGE_COL if red else Feel.PARRY_COL)
		if want > 0.1 and cued != i:
			cued = i
			g.combat.sfx("tell_red" if red else "tell_gold", sg[1], -7.0)
		if red and floor_mark == null and not s.has("laid") and (s.has("zone") or s.has("ring")):
			mark_total = maxf(0.3, l)
			if s.has("ring"):
				floor_mark = Tell.make(g, float(s["ring"]) * 2.0, float(s["ring"]) * 2.0, Feel.DODGE_COL, true)
			else:
				floor_mark = Tell.make(g, float(s["zone"][2]) * 2.0, float(s["zone"][1]) - float(s["zone"][0]), Feel.DODGE_COL, false)
		if floor_mark != null and is_instance_valid(floor_mark):
			var f: float = 0.0 if s.has("ring") else (float(s.get("zone", [0, 0])[0]) + float(s.get("zone", [0, 0])[1])) * 0.5
			floor_mark.global_position = _feet() + face * f + Vector3.UP * 0.05
			floor_mark.rotation.y = atan2(-face.x, -face.z)
			floor_mark.warn(Feel.DODGE_COL, 1.0 - l / mark_total)
	elif floor_mark != null and (open < 0 or state != "attack"):
		_unmark()
	want = maxf(want, _own_cue())
	edge_k = lerpf(edge_k, want, 1.0 - exp(-delta * (14.0 if want > edge_k else 9.0)))
	edge.set_shader_parameter("amount", edge_k)
	var on := edge_k > 0.02
	for m in _skins():
		if on and (m.material_overlay == null or m.material_overlay.has_meta("wounds")):
			m.material_overlay = edge
		elif not on and m.material_overlay == edge:
			m.material_overlay = null

func _own_cue() -> float: return 0.0      # a boss's own states (a run, a leap): it sets a, b and hot itself
var _skin_list: Array = []
func _skins() -> Array:
	if _skin_list.is_empty():
		_skin_list = model.find_children("*", "MeshInstance3D", true, false)
	return _skin_list

func _unmark() -> void:
	if floor_mark != null and is_instance_valid(floor_mark):
		floor_mark.queue_free()
	floor_mark = null

## A blow is meant for him: as the weapon comes round to where he stands it drops, or lifts, to pass through him.
var aim_w := 0.0
func _aim_blow(delta: float) -> void:
	if state == "paired":
		aim_w = 0.0
		return
	var i := open if open >= 0 else _coming()
	var want := 0.0
	if state == "attack" and i >= 0 and strikers.has(a.get("clip", "")) and String(strikers[a["clip"]][i]["part"]) == "weapon" and not (a["strikes"][i] as Dictionary).has("ring") and (open >= 0 or lead() < 0.16):
		var x := skel.global_transform * skel.get_bone_global_pose(_hand)      # where the clip has it
		var h := x.origin
		var way := x * _tip - h
		var to: Vector3 = g.player.global_position + Vector3.UP * 0.15 - h
		var flat := Vector3(way.x, 0.0, way.z)
		var d := Vector2(to.x, to.z).length()
		if flat.length() > 0.5 and d > 0.4:
			var off := absf(flat.signed_angle_to(Vector3(to.x, 0.0, to.z), Vector3.UP))
			want = 1.0 - smoothstep(1.0, 2.0, off)
			pose.blade = (flat.normalized() * d + Vector3.UP * clampf(to.y, -d * 1.3, d * 0.8)).normalized()
	aim_w = move_toward(aim_w, want, delta * (11.0 if want > aim_w else 5.0))
	pose.blade_w = aim_w

## Has what is striking reached him? Nothing is hurt that is not touched.
func _reaches(i: int, last_chance: bool) -> bool:
	var part := String(strikers[a["clip"]][i]["part"]) if strikers.has(a["clip"]) else "weapon"
	var sg := _segment(part)
	var k: Vector3 = g.player.global_position
	var lo := k + Vector3.DOWN * 0.7
	var hi := k + Vector3.UP * 0.7
	var gap := 9.0
	for q in 4:
		var w := (q + 1) / 4.0
		var s0: Vector3 = (was_seg[0] as Vector3).lerp(sg[0], w) if was_seg.size() == 2 else sg[0]
		var s1: Vector3 = (was_seg[1] as Vector3).lerp(sg[1], w) if was_seg.size() == 2 else sg[1]
		gap = minf(gap, float(Body.seg(s0, s1, lo, hi)[2]) - Feel.KAEL_THICK - (0.12 if part == "weapon" else 0.2))
	was_seg = sg
	var id := String(a["id"]) + str(i)
	blow_gap[id] = minf(float(blow_gap.get(id, 9.0)), maxf(gap, 0.0))
	return gap < Feel.TOUCH or last_chance and gap < Feel.TOUCH_LATE

## What of it can be caught on a raised sword, and when: for each clip whose last blow is a great one, the moment its
## weapon (or, for a kick, its foot) is in front of it at the height of the blade. A lock is only ever held there.
## clip -> {"clip", "at", "bone", "off", "w", "foot"}
var meets := {}
var meet := {}
var bear := 0.0
static var _meets := {}
const SWORD_UP := 1.22         # metres off the ground, the middle of his raised blade
func feet_bones() -> Array: return []
func lock_part() -> Array: return [0.45, 0.6, 0.75]      # how far along the weapon the blades may meet
func _find_meet() -> void:
	var key: String = model.scene_file_path + model_path() + str(model_scale()) + str(ap != null and has_clip("MxIdle"))
	if _meets.has(key):
		meets = _meets[key]
		return
	if ap == null:
		return
	var was := ap.current_animation
	var front: Vector3 = (body_root.global_basis * Vector3.FORWARD).normalized()
	for x in attacks():
		var sl: Array = x.get("strikes", [])
		var c := String(x["clip"])
		if sl.is_empty() or not bool(sl.back().get("heavy", false)) or bool(sl.back().get("red", false)) or not has_clip(c):
			continue
		var on := _event_time(c, String(sl.back()["on"]))
		var foot := bool(x.get("foot", false))
		var bones: Array = feet_bones() if foot else [weapon_hand()]
		var best := 0.8
		skel.reset_bone_poses()
		ap.play(c, 0.0, 1.0)
		for i in 28:
			var u := on - 0.45 + 0.025 * i
			if u < 0.0:
				continue
			ap.seek(u, true)
			for bn in bones:
				var bi := skel.find_bone(bn)
				if bi < 0 or not foot and _tip.length() < 0.2:
					continue
				var at := skel.global_transform * skel.get_bone_global_pose(bi)
				for w in ([0.0] if foot else lock_part()):
					var p: Vector3 = at * (_tip * float(w)) - _feet()
					var fw: float = p.dot(front)
					var si: float = p.dot(front.cross(Vector3.UP))
					if fw < radius() + (0.1 if foot else 1.1) or fw > radius() + 3.9:
						continue
					var cost := absf(p.y - (1.2 if foot else SWORD_UP)) + 0.4 * absf(si)
					if cost < best:
						best = cost
						meets[c] = {"clip": c, "at": u, "bone": bi, "w": w, "foot": foot, "cost": cost}
	for c in meets:      # how much of the swing the push may play with: the weapon rises half a metre at most, or sinks a little
		var m: Dictionary = meets[c]
		skel.reset_bone_poses()
		ap.play(c, 0.0, 1.0)
		m["back"] = 0.0
		m["on"] = 0.0
		for q in [[-1.0, "back", 0.32], [1.0, "on", 0.3]]:
			for i in 16:
				ap.seek(maxf(0.0, float(m["at"]) + float(q[0]) * i * 0.012), true)
				var p: Vector3 = (skel.global_transform * skel.get_bone_global_pose(int(m["bone"]))) * (_tip * float(m["w"]))
				if i == 0:
					m["p"] = p
				elif p.distance_to(m["p"]) > float(q[2]):
					break
				m[q[1]] = i * 0.012
	if OS.get_cmdline_user_args().has("--meets"):
		print("MEETS hand %d tip %s radius %.2f front %s feet %s root %s -> %s" % [_hand, _tip, radius(), front, _feet(), body_root.global_position, meets])
	if was != "":
		ap.play(was, 0.0)
	_meets[key] = meets

func lock_point() -> Vector3:
	if meet.is_empty():
		return g.player.global_position + face * -0.7 + Vector3.UP * 0.6
	return skel.global_transform * skel.get_bone_global_pose(int(meet["bone"])) * (_tip * float(meet["w"]))
## He has thrown its weapon aside.
func pried(dir: Vector3) -> void: thrown(dir, 1.0)

func star_size() -> float: return 1.0
func trail_color() -> Color: return Color(0.95, 0.9, 0.8, 0.45)
func trail_on() -> bool:
	return state == "attack" and (open >= 0 or _near_strike(0.12))
## True within `secs` before the next blow of this attack.
func _near_strike(secs: float) -> bool:
	if ap == null or a.is_empty() or ap.current_animation != String(a["clip"]):
		return false
	for s in a.get("strikes", []):
		var at := _event_time(String(a["clip"]), String(s["on"]))
		if ap.current_animation_position < at and at - ap.current_animation_position < secs * speed_mul:
			return true
	return false

func _tick_body(delta: float) -> void:
	if feel:
		fb.tick(delta, state not in ["paired", "lock", "intro"])
		if state in ["chase", "attack", "recover", "flinch", "stagger", "roar", "stuck", "paw"] and not g.combat.paired.on:
			fb.apart(radius() + 0.2, HALF + 1.4 * model_scale(), -face)
		pose.planted = not walking and state in ["chase", "attack", "recover", "flinch", "stagger", "roar", "stuck", "paw", "lock"]
		_cue(delta)
		_aim_blow(delta)
	if rig is HitRig:
		if state != "lock":
			rig.strain = 0.0
		rig.aim = g.player.global_position + Vector3.UP * 0.6
		rig.look = lerpf(rig.look, 0.85 if state in ["chase", "recover"] or state == "attack" and open < 0 else 0.0, 1.0 - exp(-delta * 5.0))
	if trail != null:
		trail.active = trail_on()
		var at := skel.global_transform * _drawn(_hand)
		trail.push(at * (_tip * (0.62 if feel else 0.55)), at * _tip)
		trail.tick(delta)

func _drop_trail() -> void:
	if trail != null and is_instance_valid(trail):
		trail.queue_free()
	trail = null

func _install_events() -> void:
	if ap == null:
		return
	events_node = Events.new()
	events_node.name = "AnimEvents"
	model.add_child(events_node)
	events_node.fired.connect(_on_event)
	var path := ap.get_node(ap.root_node).get_path_to(events_node)
	for clip in events():
		if not ap.has_animation(clip):
			push_warning("boss clip missing: " + String(clip))
			continue
		var an := ap.get_animation(clip)
		if an.find_track(path, Animation.TYPE_METHOD) != -1:
			continue
		var ti := an.add_track(Animation.TYPE_METHOD)
		an.track_set_path(ti, path)
		for ev in events()[clip]:
			an.track_insert_key(ti, float(ev[0]), {"method": &"fire", "args": [String(ev[1])]})

func free_fx() -> void:
	_drop_trail()
	_unmark()
	if music != null and is_instance_valid(music):
		music.leave()
	music = null

func _pos() -> Vector3: return g.enemy.global_position
func _feet() -> Vector3: return g.enemy.global_position + Vector3.DOWN * HALF
func _to_kael() -> Vector3:
	var v: Vector3 = g.player.global_position - g.enemy.global_position
	return Vector3(v.x, 0.0, v.z)
func _hp() -> float: return clampf(float(g.enemy_health) / maxf(1.0, float(g.enemy_max_health)), 0.0, 1.0)
func has_clip(c: String) -> bool: return ap != null and ap.has_animation(c)
func _clip_len(c: String) -> float: return ap.get_animation(c).length if has_clip(c) else 1.0
func _event_time(clip: String, ev: String) -> float:
	for e in events().get(clip, []):
		if String(e[1]) == ev:
			return float(e[0])
	return -1.0
func _play(c: String, restart: bool = false, speed: float = 1.0, blend: float = 0.15) -> void:
	if not has_clip(c) or (not restart and ap.current_animation == c):
		return
	if ap.current_animation == c:
		ap.seek(0.0, true)
	ap.play(c, blend, speed)      # never stop first: a stopped player has nothing to blend from, and the body snaps
func _say(line: String) -> void: g.show_toast(line, Color("#ffd27a"), 4.0)

# --- Taking blows --------------------------------------------------------------------------------
func staggered() -> bool: return state == "stagger"
func on_strike(info: Dictionary) -> void:
	if state == "chase":
		cooldown -= 0.22      # it does not stand there and take it
	var heavy := String(info.get("str", "")) != "light" or float(info.get("dmg", 0.0)) >= 45.0
	var d: Vector3 = info.get("dir", -face)
	if state == "paired":
		return
	if rig is HitRig and not (feel and info.has("attack")):      # a blade has already been felt where it landed (struck_at)
		rig.kick(d, 2.3 if heavy else 1.0, float(info.get("side", 0.0)))
	if state in ["chase", "recover", "flinch"] and hurt_cd <= 0.0 and heavy:
		_flinch(d, false)
	elif state == "attack" and heavy and can_interrupt() and hurt_cd <= 0.0:
		_flinch(d, true)
		g._add_floater(_feet() + Vector3.UP * 2.4 * model_scale(), "INTERRUPTED", Color("#ffd27a"), 18)
	elif state == "chase" and hurt_cd <= 0.0 and has_clip(flinch_clip("light")):
		hurt_cd = 0.9
		_play(flinch_clip("light"), true, 1.6, 0.06)
		shaken = 0.28

## Which clip answers which blow: "light", "heavy" (it gives ground) or "cut" (its own attack is stopped).
func flinch_clip(_kind: String) -> String: return "Hurt" if _kind != "light" else ""
var shaken := 0.0
var flinch_len := 0.5
var flinch_v := Vector3.ZERO
## Early in a wind-up a heavy blow stops it. Never a red one: that has to be moved out of.
func can_interrupt() -> bool:
	if open >= 0 or not struck.is_empty() or a.is_empty() or bool(a.get("red", false)):
		return false
	var sl: Array = a.get("strikes", [])
	if sl.is_empty() or bool(sl[0].get("red", false)):
		return false
	return t * speed_mul * float(a.get("speed", 1.0)) < _event_time(String(a["clip"]), String(sl[0]["on"])) * 0.62

func _flinch(d: Vector3, cut: bool) -> void:
	hurt_cd = 4.0 if cut else 2.0
	if feel:
		hurt_cd = Feel.REEL_AGAIN + (1.0 if cut else 0.4)
	_stop_attack()
	state = "flinch"
	t = 0.0
	flinch_len = 0.85 if cut else 0.5
	flinch_v = Vector3(d.x, 0.0, d.z).normalized() * (4.5 if cut else 3.4) / maxf(1.0, heft())
	if feel and cut:      # its own swing comes apart: it goes back on its heels, and the weapon goes where it likes
		flinch_len = 1.25
		flinch_v *= 2.1
		fb.fling_v += 9.0
		g.combat.sfx(voice() + "_pain", fb.at("head"), 3.0)
	var c := flinch_clip("cut" if cut else "heavy")
	_play(c, true, clampf(_clip_len(c) / (flinch_len + 0.35), 0.9, 1.9), 0.06)
func on_afflict(what: String, secs: float) -> void:
	if what == "umbral":
		slow_t = maxf(slow_t, secs * 0.6)
func damage_scale() -> float: return 1.35 if state == "stagger" else 0.35 if state in ["intro", "roar"] else 1.0

func break_stance(secs: float) -> bool:
	if dead or state in ["intro", "roar"]:
		return false
	_stop_attack()
	state = "stagger"
	t = 0.0
	stagger_len = secs
	_play("Stagger", true, 1.0, 0.22 if feel else 0.1)
	if feel:
		g.combat.sfx(voice() + "_stagger", fb.at("head"), 4.0)
	return true

var fly := Vector3.ZERO
var fell_t := 0.0
func thrown(dir: Vector3, k: float) -> void:
	if dead or state == "paired" or fling() <= 0.0 or dir == Vector3.ZERO or state in ["intro", "roar"] or last_words():
		return
	_stop_attack()
	state = "thrown"
	t = 0.0
	fell_t = 0.0
	face = -dir
	fly = dir * sqrt(40.0 * fling() * k)      # slowed by 20 m/s each second
	g.enemy.velocity.y = 4.6 if drops() else 0.0
	g.combat.clash.stats["thrown"] += 1
	g.combat.duel.broken_t = 0.0
	if drops():
		_play("Death", true, 1.9, 0.08)
	else:
		_play("Stagger", true, 1.5, 0.08)

## How it is killed (finisher.gd). Empty: one blow.
func rites() -> Array: return []
func last_rite(p: Vector3, d: Vector3) -> void:
	if String(g.combat._legacy.material()) == "flesh" and g.combat.fx.gore != null and g.combat.fx.Gore.on():
		var gore = g.combat.fx.gore
		gore.spill(p, d, 3.0)
		gore.spill(p, -d, 2.4)
		var at := _feet() + d * 0.8
		g.get_tree().create_timer(1.6, false).timeout.connect(func(): if is_instance_valid(gore): gore.pool(at, 1.5 * maxf(1.0, radius())))

func breaks_ground() -> bool: return true

## True when it is already in its last scene.
func last_words() -> bool: return bool(get("doomed")) if get("doomed") != null else bool(get("yielding")) if get("yielding") != null else false

func _tick_thrown(delta: float) -> void:
	var on_floor: bool = g.enemy.is_on_floor()
	var before := fly
	fly = fly.move_toward(Vector3.ZERO, 20.0 * delta)
	var e: CharacterBody3D = g.enemy
	e.velocity = Vector3(fly.x, e.velocity.y - 24.0 * delta if t < 0.1 or not on_floor else -1.0, fly.z)
	e.move_and_slide()
	if fmod(t, 0.08) < delta and on_floor and fly.length() > 2.0:
		g.combat.fx.burst("dust", _feet(), -fly.normalized() + Vector3.UP * 0.4, 1.3)
	if before.length() > 5.0:
		for i in range(e.get_slide_collision_count()):
			var c := e.get_slide_collision(i)
			if absf(c.get_normal().y) < 0.4 and c.get_normal().dot(before.normalized()) < -0.6 and c.get_collider() != g.player:
				g.combat.clash._smash(c.get_position(), c.get_normal(), 1.4)      # and what stopped it hurts
				g._damage_enemy(20.0, "THROWN")
				g.combat.duel.add(20.0)
				fly = Vector3.ZERO
				break
	if not drops():
		if t > 1.15:
			_to_chase(0.25)
		return
	var n := _clip_len("Death")
	if fell_t == 0.0:
		if ap != null and ap.current_animation == "Death" and ap.current_animation_position > n * 0.86:
			ap.pause()
		if t > 1.35:
			fell_t = t
			ap.play("Death", 0.0, -1.7, true)
			ap.seek(n * 0.86, true)
	elif t - fell_t > n * 0.86 / 1.7 - 0.05:
		_to_chase(0.15)

## The game is about to free the hit target: the body stays behind and falls.
func leave_body() -> void:
	dead = true
	_stop_attack()
	var at := body_root.global_transform
	body_root.get_parent().remove_child(body_root)
	g.world_root.add_child(body_root)
	body_root.global_transform = at
	_drop_trail()
	if rig is HitRig:
		rig.look = 0.0
	_play(death_clip(), true, 1.0, 0.18)
	var tw: Tween = body_root.create_tween()
	tw.tween_interval(7.0)
	tw.tween_property(body_root, "position:y", body_root.position.y - 2.5, 3.0)
	tw.tween_callback(body_root.queue_free)
	g.combat.last_blow(at.origin)

func death_clip() -> String: return "Death"

# --- Attacks -------------------------------------------------------------------------------------
var probing := -9              # the clips are looked through in setup; what they call out arrives a little later
func _on_event(ev: String) -> void:
	if Engine.get_physics_frames() < probing:
		return
	if fired.has(ev) and state == "attack":
		return
	fired[ev] = true
	event_log.append([ev, "clip", state, snappedf(t, 0.001)])
	if state == "attack":
		var sl: Array = a.get("strikes", [])
		for i in range(sl.size()):
			if String(sl[i]["on"]) == ev:
				open = i
				on_event(ev)
				return
			if String(sl[i].get("off", "")) == ev and open == i:
				last_tick = true
				_check(i)
				last_tick = false
				open = -1
				was_seg = []
				return
	on_event(ev)

func start(at: Dictionary) -> void:
	a = at
	last = String(at["id"])
	cds[last] = float(at.get("cd", 0.0))
	state = "attack"
	t = 0.0
	bouts += 1
	held = 0.0
	hold_at = -1.0
	var first: Array = at.get("strikes", [])
	if not first.is_empty() and randf() < hold_chance():
		hold_at = _event_time(String(at["clip"]), String(first[0]["on"])) * 0.7
		held = randf_range(0.2, 0.45) if hold_at > 0.0 else 0.0
	open = -1
	struck = {}
	fired = {}
	cued = -1
	was_seg = []
	_unmark()
	_play(String(at["clip"]), true, float(at.get("speed", 1.0)) * speed_mul, 0.12)
	var red := false
	for s in at.get("strikes", []):
		red = red or bool(s.get("red", false))
	red = red or bool(at.get("red", false))
	if feel:
		g.combat.sfx(voice() + "_effort", fb.at("head"), 1.0 if red else -2.0, randf_range(0.92, 1.06))
		return
	g.combat.fx.star(_feet() + Vector3.UP * 3.0 * model_scale() + face * 0.7, Color(1.0, 0.25, 0.12) if red else Color(1.0, 0.82, 0.35), (2.2 if red else 1.5) * star_size(), 0.45, g.enemy)
	g.combat.sfx("parry" if not red else "slam", _pos(), -12.0, 1.5 if not red else 1.9)

func _stop_attack() -> void:
	a = {}
	open = -1

func _choose() -> Dictionary:
	var d := _to_kael().length()
	var fit: Array = []
	var sum := 0.0
	for x in attacks():
		if d < float(x["min"]) or d > float(x["max"]) or phase < int(x.get("phase", 1)) or float(cds.get(x["id"], 0.0)) > 0.0:
			continue
		var w := float(x.get("weight", 1.0)) * (0.3 if String(x["id"]) == last else 1.0)
		fit.append([x, w])
		sum += w
	var r := randf() * sum
	for f in fit:
		r -= f[1]
		if r <= 0.0:
			return f[0]
	return {}

## True when Kael stands inside a strike's zone, with nothing solid between.
func in_zone(s: Dictionary) -> bool:
	var rel := _to_kael()
	if absf(g.player.global_position.y - 0.9 - _feet().y) > 2.4:
		return false
	var ok := false
	if s.has("ring"):
		ok = rel.length() <= float(s["ring"]) + 0.35
		if s.has("jump") and g.player.global_position.y - 0.9 - _feet().y > 0.55:
			return false      # it runs along the ground
	else:
		var z: Array = s["zone"]
		var f := rel.dot(face)
		var r := absf(rel.dot(face.cross(Vector3.UP)))
		ok = f >= float(z[0]) - 0.3 and f <= float(z[1]) + 0.35 and r <= float(z[2]) + 0.35
	return ok and g.combat._los(_pos() + Vector3.UP * 0.4, g.player.global_position + Vector3.UP * 0.3, [g.player.get_rid(), g.enemy.get_rid()]).is_empty()

var last_tick := false
func _check(i: int) -> void:
	if struck.has(i) or g.player_dead:
		return
	var id := String(a["id"])
	var s: Dictionary = (a["strikes"] as Array)[i]
	if feel and not s.has("ring") and not in_zone({"zone": [minf(-1.0, float(s["zone"][0])), float(s["zone"][1]) + 0.6, float(s["zone"][2]) + 0.8]}):
		return
	if not feel and not in_zone(s) or feel and s.has("ring") and not in_zone(s):
		return
	if feel and not s.has("ring") and not _reaches(i, last_tick):
		return
	var dir := _to_kael().normalized()
	var res: String = g.boss_blow(float(s["dmg"]) * hit_scale, dir, {"heavy": bool(s.get("heavy", false)), "unblockable": bool(s.get("red", false)), "more": i < (a["strikes"] as Array).size() - 1 and not bool(s.get("heavy", false))})
	event_log.append([id + ":" + res, "strike", state, snappedf(t, 0.001)])
	if res != "none":
		struck[i] = true
	if res == "hit" and i < (a["strikes"] as Array).size() - 1 and not bool(s.get("heavy", false)):
		g.player_iframes = minf(g.player_iframes, 0.3)      # the next blow of the same swing does not wait for him
	if res == "hit" and bool(s.get("heavy", false)):
		if g.combat.clash.flight <= 0.0:
			g.push_vel += dir * 6.0
	if feel and res == "parried" and state == "attack" and (i == (a["strikes"] as Array).size() - 1 or Feel.parry_breaks()):
		_beaten_off()
		return
	if res in ["blocked", "parried"] and bool(s.get("heavy", false)) and state == "attack" and i == (a["strikes"] as Array).size() - 1 and _to_kael().length() < radius() + 3.2 and randf() < 0.6 and meets.has(String(a["clip"])) and g.combat.clash.can_lock(self):
		meet = meets[String(a["clip"])]
		_stop_attack()
		state = "lock"
		_play(String(meet["clip"]), true, 1.0, 0.12)
		t = 0.0
		g.combat.clash.lock(self)
		return
	if res == "parried" and bool(s.get("heavy", false)) and state == "attack":
		# Its own weight, turned aside: a stumble worth stepping into.
		_stop_attack()
		state = "recover"
		t = -0.9
		_play("Hurt", true, 0.6)

func _move(v: Vector3, delta: float) -> void:
	var e: CharacterBody3D = g.enemy
	e.velocity = Vector3(v.x, (e.velocity.y - 24.0 * delta) if not e.is_on_floor() else -1.0, v.z)
	e.move_and_slide()

func _turn(rate: float, delta: float) -> void:
	var want := _to_kael()
	if want.length() < 0.1:
		return
	var cur := atan2(-face.x, -face.z)
	var to := atan2(-want.x, -want.z)
	cur += clampf(wrapf(to - cur, -PI, PI), -rate * delta, rate * delta)
	face = Vector3(-sin(cur), 0.0, -cos(cur))

func update(delta: float) -> void:
	if dead:
		return
	slow_t = maxf(0.0, slow_t - delta)
	hurt_cd = maxf(0.0, hurt_cd - delta)
	if slow_t > 0.0:
		delta *= 0.72
	tempo = 1.0
	if not feel and state == "attack" and held > 0.0 and t * speed_mul * float(a.get("speed", 1.0)) >= hold_at:
		held -= delta
		tempo = 0.1
		delta *= tempo
	var paced: bool = feel and state == "attack" and not a.is_empty() and ap != null and ap.current_animation == String(a["clip"])
	if paced:
		tempo = _rate(ap.current_animation_position)
	if ap != null:
		ap.speed_scale = (0.72 if slow_t > 0.0 else 1.0) * tempo
	t += delta
	if paced:      # its clock is the clip's own
		t = ap.current_animation_position / (speed_mul * float(a.get("speed", 1.0)))
	for k in cds:
		cds[k] = float(cds[k]) - delta
	var th := phase_at()
	if phase <= th.size() and _hp() <= float(th[phase - 1]) and state not in ["stagger", "intro", "paired"]:
		phase += 1
		_stop_attack()
		state = "roar"
		t = 0.0
		_play("Roar", true)
		if feel:
			g.combat.sfx(voice() + "_roar", fb.at("head"), 5.0)
			if music != null:
				music.phase(phase)
		else:
			g.combat.fx.ring(_feet(), 6.0, Color(1.0, 0.45, 0.2, 0.8), 0.6)
		g.cam_shake = maxf(g.cam_shake, 0.8)
		on_phase(phase)
		if throws_kael():
			g.combat.clash.scene(self, model_path() + str(phase))
	if phase == 3 and state == "chase" and not changed():
		_stop_attack()
		state = "roar"
		t = 0.0
		_play("Roar", true)
	walking = false
	if not tick_state(delta):
		_tick(delta)
	body_root.rotation = Vector3(0.0, atan2(-face.x, -face.z), 0.0)
	_tick_body(delta)

func _tick(delta: float) -> void:
	match state:
		"intro", "roar":
			_turn(2.0, delta)
			_move(Vector3.ZERO, delta)
			if t > _clip_len("Roar") - 0.15:
				if state == "roar" and g.combat.clash.busy():
					_play("Idle")
					return
				_to_chase(0.5)
		"chase":
			_turn(3.2, delta)
			cooldown -= delta
			var d := _to_kael().length()
			shaken = maxf(0.0, shaken - delta)
			if shaken <= 0.0:
				_stride(d, delta)
			else:
				_move(Vector3.ZERO, delta)
			if cooldown <= 0.0 and not g.player_dead and face.dot(_to_kael().normalized()) > 0.8:
				var x := _choose()
				if not x.is_empty():
					start(x)
		"attack":
			var sl: Array = a.get("strikes", [])
			if open < 0:
				if struck.size() < maxi(1, sl.size()) and t * speed_mul < _clip_len(String(a["clip"])) * 0.7:
					_turn(float(a.get("turn", 1.6)), delta)
				if feel and _coming() >= 0:
					_move(face * _close_in(delta), delta)
				else:
					_move(face * float(a.get("step", 0.0)) * (1.0 if t < _clip_len(String(a["clip"])) * 0.65 and _to_kael().length() > radius() + 1.2 else 0.0), delta)
			else:
				_check(open)
				if state == "attack":
					_move(Vector3.ZERO, delta)
			if state == "attack" and t > _clip_len(String(a["clip"])) / (speed_mul * float(a.get("speed", 1.0))) + (0.05 if not feel else -0.03):
				# Watchdog: an event that never came is logged, never waited for.
				for s in sl:
					if not fired.has(String(s["on"])):
						event_log.append([String(s["on"]), "MISSED", state, t])
				var c := float(a.get("cool", 1.2))
				_stop_attack()
				_to_chase(c * (0.7 if phase > 1 else 1.0))
		"flinch":
			_move(flinch_v * maxf(0.0, 1.0 - t / 0.35), delta)
			if t > flinch_len:
				_to_chase(0.15)
		"recover":
			_move(Vector3.ZERO, delta)
			if t > 0.25:
				_to_chase(0.6)
		"thrown":
			_tick_thrown(delta)
		"lock":      # the blade held where it met his
			_turn(1.5, delta)
			_move(face * -g.combat.clash.drive, delta)
			if ap != null and not meet.is_empty():
				# Its arms answer the push: he forces the weapon back up the way it came, or it bears down on him.
				bear = lerpf(bear, clampf(g.combat.clash.push - 0.5, -0.5, 0.5), 1.0 - exp(-delta * 9.0))
				ap.speed_scale = 1.0
				ap.seek(maxf(0.0, float(meet["at"]) - bear * 2.0 * float(meet["back"] if bear > 0.0 else meet["on"]) + sin(t * 27.0) * 0.0025), true)
			if rig != null:
				rig.strain = 1.0
			if not g.combat.clash.on:
				_to_chase(0.4)
		"stagger":
			_move(Vector3.ZERO, delta)
			if t > stagger_len and g.combat.duel.exec_t < 0.0:
				_to_chase(0.5)
		_:
			_to_chase(0.5)

## How it covers the ground: {"walk": clip, "run": clip, "idle", "left", "right", "back"} and what speed (m/s) each was
## performed at, so that its feet keep the floor.
func gaits() -> Dictionary: return {"idle": ["Idle", 0.0], "walk": ["Walk", 0.0]}
func run_speed() -> float: return 0.0
func run_from() -> float: return 7.0
func near() -> float: return radius() + 1.5
func circles() -> bool: return false          # steps round him while it waits for its next attack
var circle := 1.0
var circle_t := 0.0
## It carries its blow to him: by the time it falls he is under the weapon, and not beyond it or inside it.
func _close_in(_delta: float) -> float:
	var i := _coming()
	if not strikers.has(a["clip"]) or (a["strikes"][i] as Dictionary).has("ring"):
		return 0.0
	var r: Dictionary = strikers[a["clip"]][i]
	var l := lead()
	if l > Feel.CLOSE_IN:
		return 0.0
	var d := _to_kael().length()
	var want := clampf(lerpf(float(r["near"]), float(r["far"]), 0.72), radius() + 0.65, 9.0)
	if d <= want:
		return 0.0
	return minf((d - want) / maxf(l, 0.08), Feel.CLOSE_FAST)

func _walk_clip(k: String, v: float) -> void:
	walking = k != "idle"
	var gt: Array = gaits().get(k, gaits()["walk"])
	var rate: float = v / float(gt[1]) if float(gt[1]) > 0.0 else 1.0
	if ap != null and ap.current_animation == String(gt[0]):
		ap.play(String(gt[0]), 0.25, clampf(rate, 0.6, 2.2))
	else:
		_play(String(gt[0]), false, clampf(rate, 0.6, 2.2), 0.25)

func _stride(d: float, delta: float) -> void:
	var v := walk_speed() * (1.25 if phase > 1 else 1.0)
	if d > near():
		if run_speed() > 0.0 and d > run_from():
			_walk_clip("run", run_speed())
			_move(face * run_speed(), delta)
		else:
			_walk_clip("walk", v)
			_move(face * v, delta)
	elif circles() and cooldown > 0.15:
		circle_t -= delta
		if circle_t <= 0.0:
			circle_t = randf_range(1.0, 2.2)
			circle = 1.0 if randf() < 0.5 else -1.0
		var r := face.cross(Vector3.UP)
		_walk_clip("right" if circle > 0.0 else "left", v * 0.8)
		_move(r * circle * v * 0.8 - face * (1.2 if d < near() - 1.0 else 0.0), delta)
	else:
		_walk_clip("idle", 0.0)
		_move(Vector3.ZERO, delta)

func _to_chase(cool: float) -> void:
	state = "chase"
	t = 0.0
	cooldown = cool
