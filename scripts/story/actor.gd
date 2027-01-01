extends Node3D
## A body for a scene: anyone of the cast, with Kael's moves to borrow. It stands where it is put and does one thing at a
## time. The scene owns it and takes it away.

const CharacterModel := preload("res://scripts/world/sanctuary/character_model.gd")
const Lent := preload("res://scripts/combat/lent_moves.gd")
const SHADE := preload("res://assets/shaders/shade_king.gdshader")
const BORROWED := ["Idle_Loop", "Walk_Loop", "Jog_Fwd_Loop", "Fixing_Kneeling", "Interact", "Push_Loop", "Crouch_Idle_Loop", "Idle_FoldArms_Loop", "Idle_Talking_Loop", "PickUp_Table", "Sword_Idle", "Sword_Block", "Sword_Attack", "Death01", "Hit_Knockback", "LayToIdle", "Sprint_Loop", "Consume"]

## Aera has her own way of doing the ordinary things (tools/blender/people/aera_lead.py); nobody else has these clips.
const HERS := {"Idle": "AIdle", "Idle_Loop": "AIdle", "Talk": "ASpeak", "Idle_Talking_Loop": "ASpeak", "Walk": "AWalk", "Walk_Loop": "AWalk", "Jog_Fwd_Loop": "ARun", "Run": "ARun"}

var model: Node3D
var ap: AnimationPlayer
var sk: Skeleton3D
var clip := ""
var mats: Array[ShaderMaterial] = []     # when it is drawn as a shadow
var alpha := 1.0
var _alpha_to := 1.0
var _alpha_v := 2.0
var _walk: Array = []                    # [to, seconds left, turn with it]

## look "" = as the person is; "shade" = in ink, `rim` its edge.
func setup(kind: String, look := "", size := 1.0, rim := Color(0.86, 0.88, 0.92)) -> bool:
	if kind == "kael":      # his own body, for a memory of him
		model = (load(Lent.KAEL) as PackedScene).instantiate()
		model.name = "Model"
		add_child(model)
		model.rotation.y = PI
	else:
		model = CharacterModel.spawn(self, kind)
	if model == null:
		return false
	model.scale = Vector3.ONE * size
	var aps := model.find_children("*", "AnimationPlayer", true, false)
	ap = aps[0] if not aps.is_empty() else null
	var s := model.find_children("*", "Skeleton3D", true, false)
	if not s.is_empty():
		sk = s[0]
	if kind != "kael" and ap != null and sk != null and sk.find_bone("hand_r") >= 0:
		var ask := {}
		for n in BORROWED:
			ask[n + "~"] = n
			ask[n + "~~"] = n.trim_suffix("_Loop")
		Lent.lend(model, ap, Lent.KAEL, ask, true)
	elif kind == "kael" and ap != null:      # he has no way of sitting of his own
		Lent.lend(model, ap, CharacterModel.path_of("sefa"), {"Sit~": "Sit"})
	if ap != null:
		ap.process_mode = Node.PROCESS_MODE_ALWAYS
	for x in model.find_children("*", "GeometryInstance3D", true, false):
		(x as Node).add_to_group("fight_piece")
	if look == "shade":
		for l in model.find_children("Life", "", true, false): l.queue_free()
		ink(rim, size)
	return true

func ink(rim: Color, size := 1.0) -> void:
	for x in find_children("*", "GeometryInstance3D", true, false):
		var m := ShaderMaterial.new()
		m.shader = SHADE
		m.set_shader_parameter("tall", 1.85 * size)
		m.set_shader_parameter("rim", rim)
		m.set_shader_parameter("seed", randf() * 20.0)
		(x as GeometryInstance3D).material_override = m
		(x as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mats.append(m)
	alpha = 0.0
	_alpha_to = 1.0

func fade(to: float, secs := 0.8) -> void:
	if mats.is_empty():      # a person, not a shadow: they go out like a lamp
		if to > 0.5: visible = true
		var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		var from := alpha
		tw.tween_method(func(k: float):
			for x in _bodies(): x.transparency = 1.0 - lerpf(from, to, k), 0.0, 1.0, secs)
		tw.tween_callback(func(): visible = to > 0.02)
		alpha = to
	_alpha_to = to
	_alpha_v = 1.0 / maxf(0.02, secs)

func _bodies() -> Array: return find_children("*", "GeometryInstance3D", true, false)

func has(c: String) -> bool: return ap != null and _name(c) != ""
func _name(c: String) -> String:
	for n in [HERS.get(c, c), c, c + "~", c + "~~", c.trim_suffix("_Loop")]:
		if ap.has_animation(n):
			return n
	return ""

func play(c: String, blend := 0.3, speed := 1.0, loop := true, from := 0.0) -> void:
	if ap == null:
		return
	var n := _name(c)
	if n == "":
		return
	clip = c
	var a := ap.get_animation(n)
	a.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	ap.play(n, blend, speed)
	if from > 0.0:
		ap.seek(from * a.length, true)

## Holds one moment of a clip (0..1 of it).
func hold(c: String, at: float, blend := 0.0) -> void:
	play(c, blend, 0.0, false, at)

func at(p: Vector3, yaw: float) -> Node3D:
	global_position = p
	global_rotation = Vector3(0, yaw, 0)
	return self

func face(p: Vector3) -> void:
	var d := p - global_position
	if Vector2(d.x, d.z).length() > 0.05:
		global_rotation.y = atan2(-d.x, -d.z)

func turn(yaw: float, secs: float) -> void:
	var from := global_rotation.y
	var tw := create_tween().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_method(func(k: float): global_rotation.y = lerp_angle(from, yaw, k), 0.0, 1.0, secs).set_trans(Tween.TRANS_SINE)

func walk(to: Vector3, secs: float, gait := "Walk_Loop") -> void:
	face(to)
	play(gait, 0.25, clampf(global_position.distance_to(to) / secs / (1.25 if gait == "Walk_Loop" else 3.6), 0.4, 1.7))
	_walk = [to, secs]

## Down on both knees and no longer getting up: the last moment before a man falls, held.
func kneel() -> void:
	if ap != null and ap.has_animation("AKneel"):
		play("AKneel", 0.4, 1.0, false)
		return
	if CharacterModel.lend(model, ["FxKneel"]):      # on both knees, breathing
		play("FxKneel", 0.4)
		return
	if ap != null and not ap.has_animation("Knees") and ResourceLoader.exists("res://assets/characters/mixamo/people.glb"):
		Lent.lend(model, ap, "res://assets/characters/mixamo/people.glb", {"Knees": "MxDieKnees"})
	if ap != null and ap.has_animation("Knees"):
		hold("Knees", 0.52)
	else:
		hold("Fixing_Kneeling", 0.12)

## At work on the floor on one knee, for as long as it takes (the clip itself stands up again at its end).
var _work := -1.0
func work() -> void:
	hold("Fixing_Kneeling", 0.3)
	_work = 0.0

## Looks at the floor, `k` of the way (0 = looks up again). Over whatever it is doing.
var _bow := 0.0
var look := 0.0
var _bow_to := 0.0
func bow(k: float) -> void:
	_bow_to = k
	if sk != null and sk.get_node_or_null("Bend") == null and bone_id("head") >= 0:
		_bend_mod()

func _bend_mod() -> void:
	var m := preload("res://scripts/story/bend.gd").new()
	m.of = self
	sk.add_child(m)
	sk.move_child(m, 0)      # before the eyes are aimed (life.gd)

## Some of the cast have a second "head" and Godot called the bone head_2.
func bone_id(n: String) -> int:
	if sk == null:
		return -1
	var i := sk.find_bone(n)
	return i if i >= 0 else sk.find_bone(n + "_2")

## Where the eyes go: a place, a Node3D, or null for whoever is speaking (life.gd).
func watch(what: Variant) -> void:
	for l in (model.find_children("Life", "", true, false) if model != null else []):
		l.look_at_me = what

## What the face shows, for those who can: {"grief": 0.6, "smile": 0.2}; also cry, stern, wide. {} lets it go.
func feel(what: Dictionary, rate := 1.6) -> void:
	for l in (model.find_children("Life", "", true, false) if model != null else []):
		l.mood = what
		l.mood_rate = rate

var _tears: Node3D
func weep(k: float) -> void:
	if _tears == null and sk != null and k > 0.0:
		var hd: MeshInstance3D
		var ey: MeshInstance3D
		for x in model.find_children("*", "MeshInstance3D", true, false):
			var n := String(x.name).to_lower()
			if n.begins_with("eyes"): ey = x
			elif n.begins_with("head"): hd = x
		if hd != null and ey != null and bone_id("head") >= 0:
			_tears = preload("res://scripts/character/tears.gd").on(sk, hd, ey, bone_id("head"))
	if _tears != null:
		_tears.want = k

## Whose words these lips say, where the name under the picture is not the name of the model.
func voice(who: String) -> void:
	for l in (model.find_children("Life", "", true, false) if model != null else []):
		l.voice = who.to_lower()

func bone_at(n: String) -> Vector3:
	var i := bone_id(n)
	return sk.global_transform * sk.get_bone_global_pose(i).origin if i >= 0 else global_position + Vector3.UP * 1.5

func _process(delta: float) -> void:
	_bow = move_toward(_bow, _bow_to, delta * 0.9)
	if _work >= 0.0:
		if clip != "Fixing_Kneeling":
			_work = -1.0
		else:
			_work += delta
			ap.seek((0.40 + 0.10 * sin(_work * 4.4)) * ap.current_animation_length, true)
	if not _walk.is_empty():
		var left := float(_walk[1])
		if left <= delta:
			global_position = _walk[0]
			_walk = []
			play("Idle", 0.35)
			if clip == "":
				play("Idle_Loop", 0.35)
		else:
			global_position += ((_walk[0] as Vector3) - global_position) * (delta / left)
			_walk[1] = left - delta
	if not mats.is_empty():
		alpha = move_toward(alpha, _alpha_to, delta * _alpha_v)
		for m in mats:
			m.set_shader_parameter("alpha", alpha)
			m.set_shader_parameter("feet", global_position.y)
		visible = alpha > 0.0
