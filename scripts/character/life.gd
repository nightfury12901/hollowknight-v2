extends SkeletonModifier3D
## What makes a standing figure somebody: they blink, their eyes go to whoever matters and wander when nobody does, the
## head follows a little later and not as far, and the mouth keeps up with the words (speech.gd).
## character_model.gd gives one to everybody whose face can move. `--old-faces` leaves them as they were.

const Speech := preload("res://scripts/character/speech.gd")
const FAR := 26.0
const STILL := ["smiling_a", "smiling_b"]                      # they do not blink. That is what is wrong with them
const OWN := ["sorn", "sorn_bare", "frostbound_archer", "poacher", "poacher_v2"]      # their fights turn their heads
const UV := 0.255                 # of the eye's picture to one radian of eye
const EYE := deg_to_rad(17.0)

static var game                   # sanctuary_game.gd sets it
var kind := ""
var head_too := true
var portrait := false
var voice := ""                    # whose lines are theirs, when it is not the name of the model
var look_at_me: Variant = null    # a scene may say where: a Vector3 or a Node3D
var _lids: Array = []             # [mesh, index]
var _mouth: Array = []
var _eye: BaseMaterial3D
var _feel := {}                    # shape -> [[mesh, index]]: the lead has more of a face than the rest
var mood := {}                     # what is asked of it: {"grief": 0.6}
var mood_rate := 1.6
var _mood := {}
var _nb := -1
var _hb := -1
var _rest := Basis.IDENTITY
var _t := 0.0
var _blink := 1.0
var _again := false
var _shut := -1.0
var _said := -1.0
var _head := Vector2.ZERO         # yaw, pitch the head has turned
var _gaze := Vector2.ZERO
var _hop := Vector2.ZERO
var _hop_t := 0.0
var _mind := 0.0                  # seconds left of looking at him (above 0) or away
var _near := false
var _aim := Vector3.INF
var _head_w := 0.0
var seen := {"blinks": 0, "mouth": 0.0, "gaze": 0.0, "head": 0.0}      # tests read this

static func give(model: Node3D, kind_: String) -> void:
	if "--old-faces" in OS.get_cmdline_user_args():
		return
	var sk := model.find_children("*", "Skeleton3D", true, false)
	if sk.is_empty():
		return
	var n = load("res://scripts/character/life.gd").new()
	n.kind = kind_
	n.name = "Life"
	for x in model.find_children("*", "MeshInstance3D", true, false):
		var mi := x as MeshInstance3D
		if mi.mesh == null:
			continue
		var b := mi.find_blend_shape_by_name("blink")
		if b >= 0: n._lids.append([mi, b])
		b = mi.find_blend_shape_by_name("talk")
		if b >= 0: n._mouth.append([mi, b])
		for f in ["smile", "grief", "cry", "stern", "wide"]:
			b = mi.find_blend_shape_by_name(f)
			if b >= 0: n._feel[f] = n._feel.get(f, []) + [[mi, b]]
		if String(mi.name).trim_suffix("_2") == "eyes" and mi.get_active_material(0) is BaseMaterial3D:
			n._eye = mi.get_active_material(0).duplicate()
			mi.set_surface_override_material(0, n._eye)
	if n._lids.is_empty():
		n.free()
		return
	n.head_too = not kind_ in OWN and not kind_ in STILL
	n._t = randf() * 9.0
	n._blink = randf_range(0.4, 4.0)
	(sk[0] as Skeleton3D).add_child(n)

func _ready() -> void:
	var sk := get_skeleton()
	for e in ["head", "head_2", "Head"]:
		if _hb < 0: _hb = sk.find_bone(e)
	_nb = sk.find_bone("neck_01")
	if _hb >= 0: _rest = sk.get_bone_global_rest(_hb).basis.orthonormalized()

func _shape(list: Array, v: float) -> void:
	for e in list:
		if is_instance_valid(e[0]): (e[0] as MeshInstance3D).set_blend_shape_value(e[1], v)

func _process(delta: float) -> void:
	var sk := get_skeleton()
	if game == null or not is_instance_valid(game) or sk == null or not is_instance_valid(game.camera):
		return
	var here := sk.global_position
	_near = sk.is_visible_in_tree() and (portrait or here.distance_to(game.camera.global_position) < FAR)
	active = _near and _hb >= 0
	if not _near:
		return
	Speech.tick(game)
	_t += delta
	if not kind in STILL:
		_blink -= delta
		if _blink < -0.17:
			_again = not _again and randf() < 0.18
			_blink = 0.12 if _again else randf_range(1.8, 5.6)
			seen["blinks"] += 1
		var lid := clampf(1.0 - absf(_blink + 0.075) / 0.085, 0.0, 1.0) if _blink < 0.0 else 0.0
		lid = maxf(lid, clampf(-_gaze.y * 0.9, 0.0, 0.32))      # looking down brings the lids with it
		if absf(lid - _shut) > 0.01:
			_shut = lid
			_shape(_lids, lid)
	for f in _feel:
		var v := move_toward(float(_mood.get(f, 0.0)), float(mood.get(f, 0.0)), delta * mood_rate)
		if v != float(_mood.get(f, 0.0)):
			_mood[f] = v
			_shape(_feel[f], v)
	var mine := speaks()
	var m := Speech.open * 0.85 if mine else 0.0
	if absf(m - _said) > 0.01:
		_said = m
		seen["mouth"] = maxf(seen["mouth"], m)
		_shape(_mouth, m)
	_choose(delta, here, mine)
	_hop_t -= delta
	if _hop_t <= 0.0:      # eyes are never quite still
		_hop_t = randf_range(0.5, 2.4)
		_hop = Vector2(randf_range(-1, 1), randf_range(-0.6, 0.6)) * deg_to_rad(2.2 if _aim != Vector3.INF else 9.0)

func speaks() -> bool:
	if Speech.who == "":
		return false
	if portrait:
		return Speech.who != "kael"
	if voice != "":
		return Speech.who == voice
	if Speech.who == kind.trim_suffix("_bare") or Speech.who == "tam" and kind == "vh_child":
		return true
	return Speech.main and _spoken_to()

func _spoken_to() -> bool:
	var id := String(game.talking_npc)
	if id == "":
		return false
	var m = game.region_for(game.player.global_position).npc_here(id)
	return is_instance_valid(m) and (m as Node).is_ancestor_of(self)

func _kael() -> Vector3: return game.player.global_position + Vector3.UP * 0.78

func _choose(delta: float, here: Vector3, mine: bool) -> void:
	_aim = Vector3.INF
	_head_w = 0.0
	if kind in STILL or portrait:
		return
	var sk := get_skeleton()
	var eye := here + Vector3.UP * 1.6 if _hb < 0 else sk.global_transform * sk.get_bone_global_pose(_hb).origin
	if mine:
		Speech.at = eye
	if look_at_me != null:
		_aim = look_at_me.global_position if look_at_me is Node3D and is_instance_valid(look_at_me) else look_at_me if look_at_me is Vector3 else Vector3.INF
		_head_w = 0.8
	elif game.cinematic != null and game.cinematic.active:      # a scene has set the bodies: the eyes listen, the head hardly
		if Speech.who != "" and not mine and Speech.who != "kael" and Speech.at != Vector3.INF:
			_aim = Speech.at
		elif _kael().distance_to(eye) < 7.0:
			_aim = _kael()
		_head_w = 0.3
	elif _spoken_to():
		_aim = _kael()
		_head_w = 1.0
	else:
		var d := _kael().distance_to(eye)
		_mind = move_toward(_mind, 0.0, delta)
		if d > 5.0:
			_mind = 0.0
		elif _mind == 0.0:
			_mind = randf_range(2.6, 5.0) if randf() < 0.65 else 0.0001
			if _mind < 0.01: _hop_t = maxf(_hop_t, 0.6); _mind = -randf_range(1.5, 3.5)
		if _mind > 0.0:
			_aim = _kael()
			var c := String(sk.get_parent().name) if false else _clip()
			_head_w = 0.25 if c in ["Work", "Sweep", "Read", "Walk"] else 0.75

func _clip() -> String:
	var ap = get_meta("ap") if has_meta("ap") else null
	if ap == null:
		var up: Node = get_skeleton()
		while up != null and String(up.name) != "Model": up = up.get_parent()
		if up == null: return ""
		var f := up.find_children("*", "AnimationPlayer", true, false)
		if f.is_empty(): return ""
		ap = f[0]
		set_meta("ap", ap)
	return String(ap.current_animation)

static func _angles(d: Vector3) -> Vector2:      # to the side (+x) and up, for a face that looks along -z
	return Vector2(atan2(d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or _hb < 0:
		return
	var dt := get_process_delta_time()
	var inv := sk.global_transform.affine_inverse()
	var to := Vector2.ZERO
	var head := sk.get_bone_global_pose(_hb)
	if head_too:
		if _aim != Vector3.INF and _head_w > 0.0:
			to = _angles(inv * _aim - head.origin)
			if absf(to.x) > deg_to_rad(100.0): to = Vector2.ZERO      # behind them: they do not break their necks
			to = Vector2(clampf(to.x, -0.82, 0.82), clampf(to.y, -0.34, 0.34)) * _head_w
		if speaks():
			to += Vector2(sin(_t * 1.7) * 0.05, -0.05 * Speech.open + 0.03 * sin(_t * 2.6))
		_head = _head.lerp(to, 1.0 - exp(-dt * 3.4))
		seen["head"] = maxf(seen["head"], absf(_head.x))
		for e in [[_nb, 0.4], [_hb, 0.6]]:
			if e[0] < 0: continue
			var p := sk.get_bone_global_pose(e[0])
			p.basis = Basis(Vector3.UP, -_head.x * e[1]) * Basis(Vector3.RIGHT, _head.y * e[1]) * p.basis
			sk.set_bone_global_pose(e[0], p)
		head = sk.get_bone_global_pose(_hb)
	if _eye == null:
		return
	var turn := (head.basis.orthonormalized() * _rest.inverse()).inverse()
	var want := _hop
	if _aim != Vector3.INF:
		var a := _angles(turn * (inv * _aim - head.origin - Vector3.UP * 0.07))
		if absf(a.x) < deg_to_rad(75.0): want = a + _hop * 0.5
	want = Vector2(clampf(want.x, -EYE, EYE), clampf(want.y, -EYE * 0.7, EYE * 0.6))
	_gaze = _gaze.lerp(want, 1.0 - exp(-dt * 24.0))
	seen["gaze"] = maxf(seen["gaze"], _gaze.length())
	_eye.uv1_offset = Vector3(_gaze.x * UV, _gaze.y * UV, 0)
