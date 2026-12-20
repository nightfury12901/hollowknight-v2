extends RefCounted
## The Corrupted Sentinel as a boss: the rigged Death Samurai scan (tools/blender/rig_samurai.py)
## driven by a procedural pose layer, a corrupted nodachi in its right hand, and its own attack
## logic that replaces the shared one-attack Sentinel loop while this encounter runs.
##
## Phase 1: overhead cleave (long line), wide sweep. Hyper-armour while attacking: only a poise
## break (enough damage in a short time) staggers it, which opens a real punish window.
## Phase 2 (below half health, after a kneel): faster wind-ups, a three-strike combo and a
## leaping slam on Kael's position when he keeps his distance.

const RIGGED := "res://assets/megascans/characters/death_samurai_rigged.glb"
const HEIGHT := 2.35
const FEET_Y := -1.15
const ENEMY_HALF := 1.15   # sanctuary_game.ENEMY_HALF
const KAEL_HALF := 0.9     # sanctuary_game.KAEL_HALF

enum { INTRO, CHASE, WINDUP, STRIKE, RECOVER, STAGGER, KNEEL, AIR }

var g                                  # the Sanctuary game
var model: Node3D
var skel: Skeleton3D
var sword: Node3D
var edge_mat: StandardMaterial3D
var eye_mat: StandardMaterial3D
var bones := {}                        # name -> index
var parent_of := {}                    # index -> parent index
var rest_rot := {}                     # index -> rest global rotation (Quaternion)
var rest_pos := {}                     # index -> rest local position
var cur := {}                          # bone name -> current model-space extra (Quaternion)
var hips_off := 0.0
var hips_off_target := 0.0
var sword_rest := Quaternion.IDENTITY  # sword orientation relative to the hand's delta
var order: Array[int] = []

var state := INTRO
var t := 0.0
var phase := 1
var attack := ""
var combo_left := 0
var cooldown := 1.2
var last_attacks: Array[String] = []
var strike_dir := Vector3.FORWARD
var leap_from := Vector3.ZERO
var leap_to := Vector3.ZERO
var poise := 0.0
var walk_phase := 0.0
var tele_line: Node3D
var tele_wide: Node3D
var tele_area: Node3D
var invulnerable := false
var said := {}

# --- Attack table: wind-up, recover, zone (start, length, width), damage, shake, pose pair -------
const ATTACKS := {
	"overhead": {"windup": 1.05, "recover": 1.15, "start": -0.3, "len": 4.4, "wid": 2.2, "dmg": 24.0, "shake": 0.65, "w": "windup_over", "s": "strike_over"},
	"sweep":    {"windup": 0.8,  "recover": 0.85, "start": -0.6, "len": 3.2, "wid": 5.2, "dmg": 17.0, "shake": 0.35, "w": "windup_sweep", "s": "strike_sweep"},
	"slash":    {"windup": 0.48, "recover": 0.22, "start": -0.4, "len": 3.2, "wid": 3.6, "dmg": 12.0, "shake": 0.25, "w": "windup_sweep", "s": "strike_sweep"},
	"leap":     {"windup": 0.85, "recover": 1.25, "start": -3.0, "len": 6.0, "wid": 6.0, "dmg": 26.0, "shake": 0.9, "w": "crouch", "s": "strike_over"},
}

# --- Poses: model-space extra rotations per bone (degrees, x/y/z), hips height offset ----------
# Skeleton space: up +Y, the figure faces -Z, its right is +X.
#   torso forward bend = -x; twist to its right = -y
#   right arm: raise = +z, swing forward = +y;  left arm: raise = -z, swing forward = -y
#   thigh forward = +x, knee bend = -x on the shin
const POSES := {
	"guard": {"hips": -0.06, "spine": Vector3(-8, 0, 0), "chest": Vector3(-6, -12, 0), "head": Vector3(8, 12, 0),
		"upper_arm.R": Vector3(0, 45, -22), "forearm.R": Vector3(0, 55, 18), "upper_arm.L": Vector3(0, -62, 22), "forearm.L": Vector3(0, -72, -12),
		"thigh.R": Vector3(10, 0, 9), "shin.R": Vector3(-16, 0, 0), "thigh.L": Vector3(-12, 0, -9), "shin.L": Vector3(-12, 0, 0)},
	"windup_over": {"hips": -0.1, "spine": Vector3(12, 0, 0), "chest": Vector3(12, 0, 0), "head": Vector3(-4, 0, 0),
		"upper_arm.R": Vector3(0, 30, 150), "forearm.R": Vector3(0, 0, 45), "upper_arm.L": Vector3(0, -30, -150), "forearm.L": Vector3(0, 0, -45),
		"thigh.R": Vector3(14, 0, 9), "shin.R": Vector3(-20, 0, 0), "thigh.L": Vector3(-18, 0, -9), "shin.L": Vector3(-14, 0, 0)},
	"strike_over": {"hips": -0.26, "spine": Vector3(-34, 0, 0), "chest": Vector3(-20, 0, 0), "head": Vector3(18, 0, 0),
		"upper_arm.R": Vector3(0, 82, -8), "forearm.R": Vector3(0, 12, -14), "upper_arm.L": Vector3(0, -82, 8), "forearm.L": Vector3(0, -12, 14),
		"thigh.R": Vector3(38, 0, 8), "shin.R": Vector3(-44, 0, 0), "thigh.L": Vector3(-26, 0, -8), "shin.L": Vector3(-10, 0, 0)},
	"windup_sweep": {"hips": -0.12, "spine": Vector3(-6, -28, 0), "chest": Vector3(0, -50, 0), "head": Vector3(6, 50, 0),
		"upper_arm.R": Vector3(0, -28, 12), "forearm.R": Vector3(0, 35, 0), "upper_arm.L": Vector3(0, -12, -6), "forearm.L": Vector3(0, -85, 0),
		"thigh.R": Vector3(10, 0, 14), "shin.R": Vector3(-22, 0, 0), "thigh.L": Vector3(-14, 0, -14), "shin.L": Vector3(-18, 0, 0)},
	"strike_sweep": {"hips": -0.16, "spine": Vector3(-14, 28, 0), "chest": Vector3(-6, 58, 0), "head": Vector3(6, -50, 0),
		"upper_arm.R": Vector3(0, 98, 4), "forearm.R": Vector3(0, 28, 0), "upper_arm.L": Vector3(0, -22, -22), "forearm.L": Vector3(0, -30, 0),
		"thigh.R": Vector3(26, 0, 12), "shin.R": Vector3(-32, 0, 0), "thigh.L": Vector3(-18, 0, -12), "shin.L": Vector3(-14, 0, 0)},
	"crouch": {"hips": -0.36, "spine": Vector3(-26, 0, 0), "chest": Vector3(-8, 0, 0), "head": Vector3(20, 0, 0),
		"upper_arm.R": Vector3(0, 20, 30), "forearm.R": Vector3(0, 40, 30), "upper_arm.L": Vector3(0, -20, -30), "forearm.L": Vector3(0, -40, -30),
		"thigh.R": Vector3(58, 0, 12), "shin.R": Vector3(-82, 0, 0), "thigh.L": Vector3(58, 0, -12), "shin.L": Vector3(-82, 0, 0)},
	"air": {"hips": 0.0, "spine": Vector3(10, 0, 0), "chest": Vector3(8, 0, 0), "head": Vector3(-6, 0, 0),
		"upper_arm.R": Vector3(0, 28, 152), "forearm.R": Vector3(0, 0, 40), "upper_arm.L": Vector3(0, -28, -152), "forearm.L": Vector3(0, 0, -40),
		"thigh.R": Vector3(44, 0, 10), "shin.R": Vector3(-64, 0, 0), "thigh.L": Vector3(30, 0, -10), "shin.L": Vector3(-70, 0, 0)},
	"stagger": {"hips": -0.05, "spine": Vector3(18, 0, 0), "chest": Vector3(16, 22, 0), "head": Vector3(-22, 0, 0),
		"upper_arm.R": Vector3(0, -10, -30), "forearm.R": Vector3(0, 22, 0), "upper_arm.L": Vector3(0, 10, 30), "forearm.L": Vector3(0, -22, 0),
		"thigh.R": Vector3(-8, 0, 8), "shin.R": Vector3(-10, 0, 0), "thigh.L": Vector3(14, 0, -8), "shin.L": Vector3(-24, 0, 0)},
	"kneel": {"hips": -0.56, "spine": Vector3(-30, 0, 0), "chest": Vector3(-10, 0, 0), "head": Vector3(26, 0, 0),
		"upper_arm.R": Vector3(0, 62, -32), "forearm.R": Vector3(0, 22, -40), "upper_arm.L": Vector3(0, -24, -8), "forearm.L": Vector3(0, -10, 0),
		"thigh.R": Vector3(86, 0, 8), "shin.R": Vector3(-92, 0, 0), "thigh.L": Vector3(2, 0, -6), "shin.L": Vector3(-96, 0, 0)},
	"salute": {"hips": -0.02, "spine": Vector3(-2, 0, 0), "chest": Vector3(0, 0, 0), "head": Vector3(4, 0, 0),
		"upper_arm.R": Vector3(0, 70, 40), "forearm.R": Vector3(0, 60, 70), "upper_arm.L": Vector3(0, -20, -5), "forearm.L": Vector3(0, -10, 0),
		"thigh.R": Vector3(0, 0, 4), "shin.R": Vector3(0, 0, 0), "thigh.L": Vector3(0, 0, -4), "shin.L": Vector3(0, 0, 0)},
}
const SWORD_GUARD_DIR := Vector3(0.0, 0.42, -1.0)   # in "guard", the blade points forward and up

func setup(game, visual: Node3D) -> bool:
	if not ResourceLoader.exists(RIGGED):
		return false
	g = game
	model = (load(RIGGED) as PackedScene).instantiate() as Node3D
	model.name = "SentinelSamurai"
	var found := model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		model.free()
		return false
	skel = found[0] as Skeleton3D
	var top := 0.0
	for m in model.find_children("*", "MeshInstance3D", true, false):
		top = maxf(top, (m as MeshInstance3D).get_aabb().end.y)
	model.scale = Vector3.ONE * (HEIGHT / maxf(top, 0.1))
	model.position = Vector3(0.0, FEET_Y, 0.0)
	visual.add_child(model)
	for i in skel.get_bone_count():
		var nm := skel.get_bone_name(i)
		bones[nm] = i
		parent_of[i] = skel.get_bone_parent(i)
		rest_rot[i] = skel.get_bone_global_rest(i).basis.get_rotation_quaternion()
		rest_pos[i] = skel.get_bone_rest(i).origin
	for i in skel.get_bone_count():
		order.append(i)
	order.sort_custom(func(a, b): return _depth(a) < _depth(b))
	_set_pose_instant("salute")
	_build_sword()
	_build_eyes(visual)
	# The blade keeps a fixed grip: its rest orientation is solved from the guard pose.
	var d_hand := _delta_of("hand.R", POSES["guard"])
	var want := Basis.looking_at(SWORD_GUARD_DIR.normalized(), Vector3.UP).get_rotation_quaternion()
	sword_rest = d_hand.inverse() * want
	tele_line = g.fx3d.make_telegraph(ATTACKS["overhead"]["wid"], ATTACKS["overhead"]["len"])
	tele_wide = g.fx3d.make_telegraph(ATTACKS["sweep"]["wid"], ATTACKS["sweep"]["len"])
	tele_area = g.fx3d.make_telegraph(ATTACKS["leap"]["wid"], ATTACKS["leap"]["len"])
	for tn in [tele_line, tele_wide, tele_area]:
		(tn as Node3D).visible = false
	return true

func free_fx() -> void:
	for tn in [tele_line, tele_wide, tele_area]:
		if is_instance_valid(tn):
			(tn as Node3D).queue_free()

func _depth(i: int) -> int:
	var d := 0
	var p: int = parent_of[i]
	while p >= 0:
		d += 1
		p = parent_of[p]
	return d

func _build_sword() -> void:
	sword = Node3D.new()
	sword.name = "CorruptedNodachi"
	skel.add_child(sword)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("#5c6474")
	steel.metallic = 0.85
	steel.roughness = 0.32
	edge_mat = StandardMaterial3D.new()
	edge_mat.albedo_color = Color("#2a1038")
	edge_mat.emission_enabled = true
	edge_mat.emission = Color("#b45cff")
	edge_mat.emission_energy_multiplier = 1.2
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color("#1a1418")
	dark.roughness = 0.8
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("#8a6a2a")
	gold.metallic = 0.9
	gold.roughness = 0.4
	var s := 1.0 / model.scale.x   # the sword lives in skeleton space: author it in metres
	_box(Vector3(0.075, 0.018, 1.55) * s, Vector3(0, 0, -0.95) * s, steel)
	_box(Vector3(0.02, 0.024, 1.5) * s, Vector3(0.04, 0, -0.93) * s, edge_mat)
	_box(Vector3(0.05, 0.05, 0.42) * s, Vector3(0, 0, 0.05) * s, dark)
	var guard := CylinderMesh.new()
	guard.top_radius = 0.075 * s
	guard.bottom_radius = 0.075 * s
	guard.height = 0.02 * s
	var gi := MeshInstance3D.new()
	gi.mesh = guard
	gi.material_override = gold
	gi.rotation_degrees.x = 90.0
	gi.position = Vector3(0, 0, -0.17) * s
	sword.add_child(gi)

func _box(size: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	sword.add_child(mi)

func _build_eyes(visual: Node3D) -> void:
	eye_mat = StandardMaterial3D.new()
	eye_mat.albedo_color = Color("#c050ff")
	eye_mat.emission_enabled = true
	eye_mat.emission = Color("#c050ff")
	eye_mat.emission_energy_multiplier = 3.0
	var hi: int = bones.get("head", -1)
	if hi < 0:
		return
	var att := BoneAttachment3D.new()
	att.bone_name = skel.get_bone_name(hi)
	skel.add_child(att)
	var s := 1.0 / model.scale.x
	for side in [-1.0, 1.0]:
		var e := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.022 * s
		sm.height = 0.044 * s
		e.mesh = sm
		e.material_override = eye_mat
		att.add_child(e)
		e.position = Vector3(side * 0.045, 0.05, -0.12) * s   # in head-bone space; refined visually

# --- Pose layer ---------------------------------------------------------------------------------
func _q(v: Vector3) -> Quaternion:
	var r := v * (PI / 180.0)
	return Quaternion(Vector3.UP, r.y) * Quaternion(Vector3.BACK, r.z) * Quaternion(Vector3.RIGHT, r.x)

func _extra(pose: Dictionary, nm: String) -> Quaternion:
	return _q(pose[nm]) if pose.has(nm) and pose[nm] is Vector3 else Quaternion.IDENTITY

## Cumulative model-space delta of a bone for a pose (parents first).
func _delta_of(nm: String, pose: Dictionary) -> Quaternion:
	var i: int = bones.get(nm, -1)
	if i < 0:
		return Quaternion.IDENTITY
	var chain: Array[int] = []
	while i >= 0:
		chain.push_front(i)
		i = parent_of[i]
	var d := Quaternion.IDENTITY
	for b in chain:
		d = d * _extra(pose, skel.get_bone_name(b))
	return d

func _set_pose_instant(name: String) -> void:
	var pose: Dictionary = POSES[name]
	for nm in bones:
		cur[nm] = _extra(pose, nm)
	hips_off = float(pose.get("hips", 0.0))
	hips_off_target = hips_off

func _blend_to(pose: Dictionary, rate: float, delta: float) -> void:
	var k := 1.0 - exp(-rate * delta)
	for i in skel.get_bone_count():
		var nm := skel.get_bone_name(i)
		var want := _extra(pose, nm)
		var c: Quaternion = cur.get(nm, Quaternion.IDENTITY)
		cur[nm] = c.slerp(want, k)
	hips_off = lerpf(hips_off, float(pose.get("hips", 0.0)), k)

func _apply() -> void:
	var d := {}
	var gr := {}
	for i in order:
		var nm := skel.get_bone_name(i)
		var p: int = parent_of[i]
		var dp: Quaternion = d[p] if p >= 0 else Quaternion.IDENTITY
		d[i] = dp * (cur.get(nm, Quaternion.IDENTITY) as Quaternion)
		gr[i] = (d[i] as Quaternion) * (rest_rot[i] as Quaternion)
		var local: Quaternion = gr[i] if p < 0 else (gr[p] as Quaternion).inverse() * (gr[i] as Quaternion)
		skel.set_bone_pose_rotation(i, local)
		if p < 0:
			skel.set_bone_pose_position(i, (rest_pos[i] as Vector3) + Vector3(0.0, hips_off / model.scale.y, 0.0))
	var hand: int = bones.get("hand.R", -1)
	if hand >= 0 and is_instance_valid(sword):
		var hp := skel.get_bone_global_pose(hand)
		sword.transform = Transform3D(Basis((d[hand] as Quaternion) * sword_rest), hp.origin)

## Target pose with layered motion (walk cycle, breathing).
func _pose_for(name: String, moving: bool, delta: float) -> Dictionary:
	var pose: Dictionary = (POSES[name] as Dictionary).duplicate()
	if moving:
		walk_phase += delta * 6.5
		var s := sin(walk_phase)
		pose["thigh.R"] = (pose.get("thigh.R", Vector3.ZERO) as Vector3) + Vector3(26.0 * s, 0, 0)
		pose["thigh.L"] = (pose.get("thigh.L", Vector3.ZERO) as Vector3) + Vector3(-26.0 * s, 0, 0)
		pose["shin.R"] = (pose.get("shin.R", Vector3.ZERO) as Vector3) + Vector3(-30.0 * maxf(0.0, -s), 0, 0)
		pose["shin.L"] = (pose.get("shin.L", Vector3.ZERO) as Vector3) + Vector3(-30.0 * maxf(0.0, s), 0, 0)
		pose["chest"] = (pose.get("chest", Vector3.ZERO) as Vector3) + Vector3(0, 6.0 * s, 0)
		pose["hips"] = float(pose.get("hips", 0.0)) - 0.03 * absf(cos(walk_phase))
	else:
		var b := sin(Time.get_ticks_msec() * 0.0022)
		pose["chest"] = (pose.get("chest", Vector3.ZERO) as Vector3) + Vector3(2.0 * b, 0, 0)
	return pose

# --- Fight --------------------------------------------------------------------------------------
func begin() -> void:
	state = INTRO
	t = 0.0
	phase = 1
	poise = 0.0
	cooldown = 1.0
	said.clear()
	invulnerable = false
	_set_pose_instant("salute")
	_apply()

func _say(key: String, text: String, colour: Color = Color("#d8b4ff")) -> void:
	if said.has(key):
		return
	said[key] = true
	g.show_toast(text, colour, 3.6)

func _tele_for(a: String) -> Node3D:
	return tele_area if a == "leap" else (tele_line if a == "overhead" else tele_wide)

func _hide_teles() -> void:
	for tn in [tele_line, tele_wide, tele_area]:
		if is_instance_valid(tn):
			(tn as Node3D).visible = false

func _place_tele(a: String, ramp: float) -> void:
	var tn := _tele_for(a)
	if not is_instance_valid(tn):
		return
	var spec: Dictionary = ATTACKS[a]
	var e: Node3D = g.enemy
	var base: Vector3 = leap_to if a == "leap" else e.global_position
	var foot := e.global_position.y - ENEMY_HALF + 0.02
	var centre := Vector3(base.x, foot if a != "leap" else leap_to.y + 0.02, base.z) + strike_dir * (float(spec["start"]) + float(spec["len"]) * 0.5)
	tn.global_position = centre
	tn.rotation = Vector3(0.0, atan2(-strike_dir.x, -strike_dir.z), 0.0)
	g.fx3d.set_telegraph(tn, true, ramp)

func _in_zone(a: String) -> bool:
	var spec: Dictionary = ATTACKS[a]
	var origin: Vector3 = leap_to if a == "leap" else (g.enemy as Node3D).global_position
	var p: Vector3 = g.player.global_position
	var rel := Vector3(p.x - origin.x, 0.0, p.z - origin.z)
	var right := strike_dir.cross(Vector3.UP)
	var fwd := rel.dot(strike_dir)
	var side := rel.dot(right)
	var m := 0.3
	return fwd >= float(spec["start"]) - m and fwd <= float(spec["start"]) + float(spec["len"]) + m and absf(side) <= float(spec["wid"]) * 0.5 + m

func _choose(distance: float) -> String:
	if phase == 2 and distance > 5.5 and randf() < 0.75:
		return "leap"
	var pool: Array[String] = ["overhead", "sweep"]
	if phase == 2:
		pool.append("combo")
		pool.append("combo")
	var pick := pool[randi() % pool.size()]
	if last_attacks.size() >= 2 and last_attacks[-1] == pick and last_attacks[-2] == pick:
		pick = "sweep" if pick != "sweep" else "overhead"
	last_attacks.append(pick)
	if last_attacks.size() > 4:
		last_attacks.pop_front()
	return pick

func _speed() -> float:
	return 0.8 if phase == 2 else 1.0

func _start(a: String, dir: Vector3) -> void:
	if a == "combo":
		combo_left = 2
		a = "slash"
	attack = a
	state = WINDUP
	t = 0.0
	strike_dir = dir
	if a == "leap":
		var pp: Vector3 = g.player.global_position
		leap_from = (g.enemy as Node3D).global_position
		leap_to = Vector3(pp.x, pp.y - KAEL_HALF + ENEMY_HALF, pp.z)
		strike_dir = Vector3(leap_to.x - leap_from.x, 0, leap_to.z - leap_from.z).normalized()
		if strike_dir.length() < 0.1:
			strike_dir = dir

var debug_pose := ""

## Called every frame instead of the shared Sentinel loop. Returns false if not running.
func update(delta: float) -> bool:
	if debug_pose != "" and POSES.has(debug_pose):
		_blend_to(POSES[debug_pose], 30.0, delta)
		_apply()
		return true
	var e: CharacterBody3D = g.enemy
	if e == null or not is_instance_valid(e) or g.enemy_dead:
		_hide_teles()
		return false
	t += delta
	cooldown = maxf(0.0, cooldown - delta)
	poise = maxf(0.0, poise - delta * 6.0)
	var to_p: Vector3 = g.player.global_position - e.global_position
	to_p.y = 0.0
	var dist := to_p.length()
	var to_dir := to_p.normalized() if dist > 0.01 else Vector3.FORWARD
	var pose_name := "guard"
	var rate := 7.0
	var moving := false
	if g.player_dead:
		state = CHASE
		_hide_teles()
		e.velocity = Vector3.ZERO
		_blend_to(_pose_for("salute", false, delta), 3.0, delta)
		_apply()
		return true
	if g.enemy_stun > 0.0 and state in [CHASE, RECOVER]:
		g.enemy_stun = 0.0   # hyper-armour: only a poise break staggers it (see on_damage)
	match state:
		INTRO:
			pose_name = "salute" if t < 2.6 else "guard"
			rate = 3.0
			if dist > 0.5:
				e.look_at(Vector3(g.player.global_position.x, e.global_position.y, g.player.global_position.z), Vector3.UP)
			if t > 0.6:
				_say("intro1", "THE SENTINEL:  \"None pass. The watch is kept.\"")
			if t > 2.4:
				_say("intro2", "THE SENTINEL:  \"Draw, or turn back.\"")
			if t > 3.8:
				state = CHASE
				t = 0.0
				cooldown = 0.6
		CHASE:
			var spd := 2.6 if phase == 1 else 3.3
			if dist > 2.4 and dist < 18.0:
				e.velocity = Vector3(to_dir.x * spd, -0.5, to_dir.z * spd)
				e.move_and_slide()
				moving = true
			else:
				e.velocity = Vector3.ZERO
			if dist > 0.5:
				e.look_at(Vector3(g.player.global_position.x, e.global_position.y, g.player.global_position.z), Vector3.UP)
			if cooldown <= 0.0 and g.player_iframes <= 0.0:
				if dist <= 3.3 or (phase == 2 and dist > 5.5 and dist < 13.0):
					_start(_choose(dist), to_dir)
		WINDUP:
			var spec: Dictionary = ATTACKS[attack]
			var wt: float = float(spec["windup"]) * _speed()
			var ramp := clampf(t / wt, 0.0, 1.0)
			e.velocity = Vector3.ZERO
			pose_name = String(spec["w"])
			rate = 5.0 if attack != "slash" else 9.0
			if attack != "leap" and ramp < 0.55 and dist > 0.5:
				strike_dir = strike_dir.slerp(to_dir, 1.0 - exp(-delta * 7.0)).normalized()
			e.look_at(e.global_position + strike_dir, Vector3.UP)
			_place_tele(attack, ramp)
			g._enemy_glow(ramp)
			edge_mat.emission_energy_multiplier = lerpf(1.2, 5.0, ramp)
			if t >= wt:
				_hide_teles()
				if attack == "leap":
					state = AIR
				else:
					state = STRIKE
				t = 0.0
		AIR:
			var k := clampf(t / 0.55, 0.0, 1.0)
			pose_name = "air"
			rate = 10.0
			var pos := leap_from.lerp(leap_to, k)
			pos.y += sin(k * PI) * 3.2
			e.global_position = pos
			if k >= 1.0:
				state = STRIKE
				t = 0.0
		STRIKE:
			var spec2: Dictionary = ATTACKS[attack]
			pose_name = String(spec2["s"])
			rate = 26.0
			if t < delta * 1.5:
				var slam: Vector3 = g._feet(e) + strike_dir * (float(spec2["start"]) + float(spec2["len"]) * 0.45) if attack != "leap" else g._feet(e)
				g._fx_spawn("slam", slam, slam)
				g.cam_shake = maxf(g.cam_shake, float(spec2["shake"]))
				if _in_zone(attack):
					g._damage_player(float(spec2["dmg"]) * (1.15 if phase == 2 else 1.0), strike_dir)
			if t >= 0.16:
				state = RECOVER
				t = 0.0
		RECOVER:
			var spec3: Dictionary = ATTACKS[attack]
			pose_name = String(spec3["s"]) if t < 0.35 else "guard"
			rate = 4.0
			g._enemy_glow(1.0 - clampf(t / 0.4, 0.0, 1.0))
			edge_mat.emission_energy_multiplier = lerpf(edge_mat.emission_energy_multiplier, 1.2 if phase == 1 else 2.4, 1.0 - exp(-delta * 4.0))
			if combo_left > 0 and t >= float(spec3["recover"]) * _speed():
				combo_left -= 1
				_start("overhead" if combo_left == 0 else "slash", to_dir)
			elif t >= float(spec3["recover"]) * _speed():
				state = CHASE
				t = 0.0
				cooldown = 0.9 if phase == 1 else 0.45
		STAGGER:
			pose_name = "stagger"
			rate = 12.0 if t < 0.2 else 3.0
			e.velocity = Vector3.ZERO
			if t >= 1.5:
				state = CHASE
				t = 0.0
				cooldown = 0.3
		KNEEL:
			pose_name = "kneel"
			rate = 4.0
			e.velocity = Vector3.ZERO
			invulnerable = t < 2.6
			if t > 0.8:
				_say("phase2", "THE SENTINEL:  \"...The order... stands.\"")
			if t > 2.6:
				eye_mat.emission_energy_multiplier = 7.0
				edge_mat.emission_energy_multiplier = 2.4
				g.cam_shake = maxf(g.cam_shake, 0.5)
				var burst: Vector3 = g._feet(e)
				g._fx_spawn("slam", burst, burst)
				state = CHASE
				t = 0.0
				cooldown = 0.2
				invulnerable = false
	_blend_to(_pose_for(pose_name, moving, delta), rate, delta)
	_apply()
	return true

## Damage taken (before it is applied). Returns false to ignore the hit (invulnerable).
func on_damage(amount: float) -> bool:
	if invulnerable or state == INTRO and t < 1.0:
		return false
	if state == INTRO:
		state = CHASE
		t = 0.0
	poise += amount
	var e_hp: float = g.enemy_health - amount
	if phase == 1 and e_hp <= g.enemy_max_health * 0.5:
		phase = 2
		_hide_teles()
		combo_left = 0
		state = KNEEL
		t = 0.0
		return true
	if poise >= (55.0 if phase == 1 else 75.0) and state in [CHASE, RECOVER, WINDUP] and attack != "leap":
		poise = 0.0
		_hide_teles()
		combo_left = 0
		state = STAGGER
		t = 0.0
		g._add_floater((g.enemy as Node3D).global_position + Vector3.UP * 2.2, "STAGGERED", Color("#ffd27a"), 22)
	return true
