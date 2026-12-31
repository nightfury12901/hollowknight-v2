extends Node3D
## The Hollow King as he is seen before anyone knows his name: a tall, tired man in a long coat, black as wet ink, with no
## face. He is the voice in Varynth. He wears no crown until Chapter 6: that would give him away.
##   strike_with()   on the great blows he strikes too, over Kael's shoulder
##   stand()         he is simply there: beside a grave, across a fire, at the end of a road; go() and he is not
## He never touches anything and nothing touches him.

const SHADE := preload("res://assets/shaders/shade_king.gdshader")
const CharacterModel := preload("res://scripts/world/sanctuary/character_model.gd")
const Lent := preload("res://scripts/combat/lent_moves.gd")
const BODY := "ae_scholar_c"
const TALL := 1.16
const CLIPS := ["Sword_Attack", "Sword_Regular_A", "Sword_Regular_B", "Sword_Regular_C", "Sword_Heavy_Combo", "Sword_Dash", "Idle_Loop", "Idle_FoldArms_Loop", "Idle_Talking_Loop", "Fixing_Kneeling", "Interact", "Crouch_Idle_Loop", "PickUp_Table", "Walk_Loop"]

var g
var body: Node3D
var ap: AnimationPlayer
var sk: Skeleton3D
var mats: Array[ShaderMaterial] = []
var blade: Node3D
var seen := 0.0
var goal := 0.0
var rate := 4.0
var mode := ""                   # "strike" | "stand" | ""
var t := 0.0
var strike_len := 0.0
var clip := ""
var loop := false
var clip_t := 0.0
var clip_v := 1.0
var move: Array = []             # the frames of the blow he shares: kael_model.gd MOVES
var at0 := Vector3.ZERO
var at1 := Vector3.ZERO

func setup(game) -> void:
	g = game
	name = "HollowKing"
	visible = false

## Built the first time he is wanted.
func _build() -> bool:
	if body != null:
		return true
	body = CharacterModel.spawn(self, BODY)
	if body == null:
		return false
	body.scale = Vector3.ONE * TALL
	ap = CharacterModel.player_of(body)
	sk = body.find_children("*", "Skeleton3D", true, false)[0]
	var ask := {}
	for n in CLIPS:
		ask[n] = n
		ask[n + "#"] = n.trim_suffix("_Loop")      # the importer takes "_Loop" off a clip's name
	Lent.lend(body, ap, Lent.KAEL, ask)
	ap.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	for x in body.find_children("*", "MeshInstance3D", true, false):
		var mi := x as MeshInstance3D
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.add_to_group("fight_piece")
		var m := _ink()
		mi.material_override = m
		if String(mi.name).begins_with("head"):
			m.set_meta("face", true)
		mi.visible = String(mi.name).trim_suffix("_2") not in ["beard", "brow", "eyes", "lash"]      # there is no face to see
	_sword()
	return true

## Only in what the Hall of Records remembers (and from Chapter 6 on).
func crowned() -> void:
	if _build() and not body.has_meta("crown"):
		body.set_meta("crown", true)
		_crown()
	if crown_n != null:
		crown_n.visible = true

func uncrowned() -> void:
	if crown_n != null:
		crown_n.visible = false

var crown_n: MeshInstance3D

func _ink() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = SHADE
	m.set_shader_parameter("tall", 2.25)
	m.set_shader_parameter("seed", 3.0)
	mats.append(m)
	return m

func _bone(names: Array) -> int:
	for n in names:
		var i := sk.find_bone(n)
		if i >= 0:
			return i
	return -1

## Seven points round an open ring; two are gone and one hangs.
func _crown() -> void:
	var i := _bone(["head", "Head"])
	if i < 0:
		return
	var hook := BoneAttachment3D.new()
	sk.add_child(hook)
	hook.bone_idx = i
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 7:
		var a := TAU * k / 7.0
		var tall_: float = [0.17, 0.10, 0.20, 0.0, 0.15, 0.07, 0.19][k]
		for q in 6:
			var b0 := a + (q / 6.0 - 0.5) * TAU / 7.0
			var b1 := a + ((q + 1) / 6.0 - 0.5) * TAU / 7.0
			if k == 3 and q > 1:
				continue
			var r := 0.125
			var y0 := 0.02 + tall_ * pow(maxf(0.0, 1.0 - absf(q / 6.0 - 0.5) * 2.6), 1.4)
			var y1 := 0.02 + tall_ * pow(maxf(0.0, 1.0 - absf((q + 1) / 6.0 - 0.5) * 2.6), 1.4)
			var p := [Vector3(cos(b0) * r, 0, sin(b0) * r), Vector3(cos(b1) * r, 0, sin(b1) * r), Vector3(cos(b1) * (r + y1 * 0.16), y1, sin(b1) * (r + y1 * 0.16)), Vector3(cos(b0) * (r + y0 * 0.16), y0, sin(b0) * (r + y0 * 0.16))]
			for w in [0, 1, 2, 0, 2, 3]:
				st.set_normal(Vector3(cos(b0), 0, sin(b0)))
				st.add_vertex(p[w])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _ink()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hook.add_child(mi)
	crown_n = mi
	# The head bone's own axes differ from body to body: the crown stands up in the model's space.
	var rest := sk.get_bone_global_rest(i)
	mi.transform = rest.affine_inverse() * Transform3D(Basis.IDENTITY, rest.origin + Vector3(0, 0.20, 0.01))

func _sword() -> void:
	var km = g.kael_model
	var i := _bone(["hand_r"])
	if km == null or i < 0 or not km.bone.has("grip_r"):
		return
	var hook := BoneAttachment3D.new()
	sk.add_child(hook)
	hook.bone_idx = i
	blade = Node3D.new()
	hook.add_child(blade)
	g.combat.ranged.sword(blade, _ink())
	var ks: Skeleton3D = km.sk
	var rest: Transform3D = km.grip_rest if km.grip_rest != Transform3D.IDENTITY else (g.sword_grip as Node3D).transform
	var hold := ks.get_bone_global_rest(int(km.bone["hand_r"])).affine_inverse() * ks.get_bone_global_rest(int(km.bone["grip_r"])) * rest.orthonormalized()
	blade.transform = hold * Transform3D(Basis.IDENTITY, Vector3(0, 0, -0.5))

func _clip(n: String) -> String:
	return n if ap.has_animation(n) else n + "#" if ap.has_animation(n + "#") else "Idle"

# --- striking -----------------------------------------------------------------------------------
## Close to, he is a hole in the light (`fighting` false); far off or in a fight his edges must read at a glance.
func edges(fighting: bool) -> void:
	for m in mats:
		var face: bool = m.has_meta("face")
		m.set_shader_parameter("rim_tight", 3.0 if fighting and not face else 7.0)
		m.set_shader_parameter("rim_power", 0.55 if fighting and not face else 0.05 if face else 0.30)

func strike_with(c, id: String, _col: Color) -> void:
	if mode == "stand" and visible or not _build():
		return
	var km := preload("res://scripts/character/kael_model.gd")
	if not km.MOVES.has(id):
		return
	move = km.MOVES[id]
	mode = "strike"
	edges(true)
	clip = _clip(String(move[0]))
	t = 0.0
	strike_len = float(c.atk_def["dur"]) + 0.10
	var f: Vector3 = c._fwd()
	var side := f.cross(Vector3.UP)
	var s := -1.0 if float(c.shoulder(1.0)) > 0.0 else 1.0
	# Out past Kael's shoulder, never between him and the lens; he turns in on what Kael is striking.
	at0 = c.feet() + f * 0.5 + side * s * 2.3
	at1 = c.feet() + f * 1.5 + side * s * 1.55
	var to: Vector3 = c.feet() + f * 2.8 - at1
	global_position = at0
	global_rotation = Vector3(0, atan2(-to.x, -to.z), 0)
	if blade != null:
		blade.visible = true
	seen = 0.0
	goal = 1.0
	rate = 16.0
	visible = true
	ap.play(clip, 0.0, 0.0)
	c.fx.burst("shade", at0 + Vector3.UP * 1.3, f, 0.7)

# --- being there --------------------------------------------------------------------------------
## `p`: where his feet are. `yaw`: which way he faces (radians). The clip runs round and round.
func stand(p: Vector3, yaw: float, what := "Idle_Loop", secs := 1.2, armed := false) -> void:
	if not _build():
		return
	mode = "stand"
	edges(true)
	clip = _clip(what)
	loop = true
	t = 0.0
	clip_t = 0.0
	clip_v = 1.0
	global_position = p
	at1 = Vector3.INF
	global_rotation = Vector3(0, yaw, 0)
	if blade != null:
		blade.visible = armed
	seen = 0.0 if not visible else seen
	goal = 1.0
	rate = 1.0 / maxf(secs, 0.05)
	visible = true
	ap.play(clip, 0.0 if seen < 0.1 else 0.35, 0.0)

func play(what: String, once := false, speed := 1.0) -> void:
	if body == null:
		return
	clip = _clip(what)
	loop = not once
	clip_t = 0.0
	clip_v = speed
	ap.play(clip, 0.0, 0.0)      # each seek starts a blend again: with one it never got out of the last pose

func go(secs := 1.0) -> void:
	goal = 0.0
	rate = 1.0 / maxf(secs, 0.05)

func here() -> bool: return visible and mode == "stand" and goal > 0.0
func head() -> Vector3: return global_position + Vector3.UP * 2.0

func _process(delta: float) -> void:
	if not visible:
		return
	t += delta
	seen = move_toward(seen, goal, delta * rate)
	if mode == "strike":
		var u := clampf(t / strike_len, 0.0, 1.0)
		# The same blow, a breath behind Kael's.
		var f0 := float(move[1])
		var f1 := float(move[3])
		var f := lerpf(f0, f1, pow(clampf(u / 0.30, 0.0, 1.0), 0.7)) if u < 0.30 else lerpf(f1, float(move[4]), clampf((u - 0.30) / 0.7, 0.0, 1.0))
		ap.seek(f / 30.0, true)
		global_position = at0.lerp(at1, smoothstep(0.0, 0.32, u))
		if u > 0.5:
			goal = 0.0
			rate = 4.5
	else:
		clip_t += delta * clip_v
		var l := ap.get_animation(clip).length
		ap.seek(fposmod(clip_t, l) if loop else minf(clip_t, l - 0.01), true)
	for m in mats:
		m.set_shader_parameter("alpha", seen)
		m.set_shader_parameter("feet", global_position.y)
	if seen <= 0.0 and goal <= 0.0:
		visible = false
		mode = ""
