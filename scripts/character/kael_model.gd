extends Node
## Kael's body in the game: the final model (assets/characters/kael_v5/kael_v5.glb), its clips and
## everything that is added on top of them. The controller and the combat layer stay in charge: this
## script only reads what they are doing and poses the skeleton, once per physics tick.
##   legs and body   idle, stance, walk, run, sprint blended by speed; hips turn for strafes and backpedals
##   actions         clips fitted to the game's own timing (MOVES): the strike frames always fall inside
##                   the attack's `act` window, however fast the attack is played
##   on top          sword carry, look-at, lean, feet on uneven ground, blinking and effort, cape cloth
##   the fragment    veins, eyes and blade answer to GameState.corruption (_rot)
##   the scabbard    Varynth hangs at his left hip; drawing and sheathing are real movements (_stow)
## `--kael4` and `--kael3` bring back the earlier versions of this body, `--old-kael` the model before it.

const V5 := "res://assets/characters/kael_v5/kael_v5.glb"
const SWORD5 := "res://assets/weapons/varynth_v5/varynth.glb"
const SWORD4 := "res://assets/weapons/varynth/varynth.glb"
const SCABBARD := "res://assets/weapons/varynth_v5/scabbard.glb"
const V4 := "res://assets/characters/kael_v4/kael_v4.glb"
const V3 := "res://assets/characters/kael_v3/kael_v3.glb"
const FPS := 30.0
const FADE := {"cut": 0.001, "slow": 0.7, "attack": 0.07, "chain": 0.05, "react": 0.04, "step": 0.06, "guard": 0.09, "air": 0.12, "loco": 0.2, "gesture": 0.18, "dead": 0.1}
## Attack -> [clip, first frame, strike begins, strike ends, last frame].
const MOVES := {
	"l1": ["Sword_Regular_A", 2.0, 6.2, 9.4, 13.0], "l2": ["Sword_Regular_B", 2.0, 6.4, 9.6, 16.0], "l3": ["Sword_Regular_C", 15.0, 18.2, 21.6, 33.0],
	"l4": ["Sword_Heavy_Combo", 69.0, 76.6, 79.6, 102.0], "h1": ["Sword_Attack", 4.0, 11.4, 14.6, 30.0], "h2": ["Sword_Heavy_Combo", 3.0, 11.6, 16.6, 25.0],
	"h3": ["Sword_Regular_A", 1.0, 6.2, 9.4, 13.0], "hc": ["Sword_Attack", 8.6, 11.4, 14.6, 30.0], "hf": ["Sword_Heavy_Combo", 10.0, 13.2, 15.8, 21.0], "hs": ["Sword_Heavy_Combo", 10.0, 13.2, 15.8, 21.0],
	"run": ["Sword_Dash", 4.0, 8.4, 11.4, 30.0], "dodge": ["Sword_Heavy_Combo", 47.0, 52.6, 57.2, 66.0], "riposte": ["Sword_Dash", 5.0, 8.4, 11.4, 34.0], "back": ["Sword_Regular_B", 3.0, 6.4, 9.6, 16.0],
	"thrust": ["Punch_Cross", 1.0, 4.4, 8.0, 27.0], "rheavy": ["Sword_Heavy_Combo", 68.0, 76.6, 79.6, 102.0], "air": ["Sword_Heavy_Combo", 74.5, 76.8, 79.4, 100.0], "ground": ["Sword_Heavy_Combo", 69.0, 76.6, 79.6, 102.0],
	"void_slash": ["Sword_Regular_B", 2.0, 6.4, 9.6, 16.0], "burst": ["Sword_Heavy_Combo", 71.0, 76.6, 79.6, 100.0], "grasp": ["Spell_Simple_Enter", 4.0, 11.0, 15.0, 16.0], "ember": ["Sword_Heavy_Combo", 71.0, 76.6, 79.6, 100.0], "undertow": ["Spell_Simple_Enter", 4.0, 11.0, 15.0, 16.0],
	"cast_throw": ["Sword_Regular_B", 2.0, 6.4, 9.6, 16.0], "cast_rend": ["Sword_Attack", 4.0, 11.4, 14.6, 30.0], "cast_call": ["Sword_Heavy_Combo", 71.0, 76.6, 79.6, 100.0], "cast_hand": ["Spell_Simple_Enter", 4.0, 11.0, 15.0, 16.0],
	"exec": ["Sword_Regular_C", 13.0, 18.2, 21.0, 40.0], "exec_big": ["Sword_Heavy_Combo", 52.0, 76.6, 79.6, 100.0], "exec_b": ["Sword_Dash", 3.0, 8.4, 11.4, 34.0]}
const LOCO := [["Walk_Loop", 1.05, 0.0], ["Jog_Fwd_Loop", 3.6, 0.0], ["Sprint_Loop", 9.2, 0.93]]   # clip, its ground speed, phase of the left foot
const SPINE := ["spine_01", "spine_02", "spine_03"]
const FINGERS := ["thumb", "index", "middle", "ring", "pinky"]

var g                              # the game (sanctuary_game.gd)
var root: Node3D
var sk: Skeleton3D
var clips: Dictionary = {}         # name -> [Animation, PackedInt32Array rotation tracks, pelvis position track, seconds]
var bone: Dictionary = {}
var nb := 0
var rest_q: Array[Quaternion] = []
var pelvis := -1
var pelvis_rest := Vector3.ZERO
var lower := PackedByteArray()     # 1 = hips and legs
var arm_r := PackedByteArray()
var arms := PackedByteArray()
var bears := false                 # a child in his arms
var bears_w := 0.0
var fing_r := PackedByteArray()
var cur: Array[Quaternion] = []
var cur_p := Vector3.ZERO
var from: Array[Quaternion] = []
var from_p := Vector3.ZERO
var tmp: Array[Quaternion] = []
var tmp2: Array[Quaternion] = []
var grip_pose: Array[Quaternion] = []
var fade_t := 9.0
var fade_d := 0.1
var key := ""
var phase := 0.0
var time := 0.0
var blast := Vector3.ZERO      # a wind that is over in a moment: wings, a roar
var speed := 0.0
var strafe := 0.0
var backing := false
var ready_w := 0.0                 # 0 at ease .. 1 fighting stance
var lean := Vector2.ZERO
var last_v := Vector3.ZERO
var last_yaw := 0.0
var last_pos := Vector3.ZERO
var look := Vector2.ZERO
var gesture := ""
var gesture_t := 0.0
var land_t := 9.0
var air_t := 0.0
var dead_t := 0.0
var dies := "Death01"
var faces: Array[MeshInstance3D] = []
var blink_t := 2.0
var effort := 0.0
var pain := 0.0
var aura: ShaderMaterial
var foot_w := 0.0
var foot_off := [0.0, 0.0]
var hip_sink := 0.0
var flinch_n := 0
var atk_n := 0
var atk_seen := 0.0
var slip_log: Array = []           # tests read how far planted feet slide

static func path() -> String:
	var a := OS.get_cmdline_user_args()
	return V3 if a.has("--kael3") else V4 if a.has("--kael4") or not ResourceLoader.exists(V5) else V5

static func sword_path() -> String:
	return SWORD5 if path() == V5 and ResourceLoader.exists(SWORD5) else SWORD4

static func wanted() -> bool:
	return ResourceLoader.exists(path()) and not OS.get_cmdline_user_args().has("--old-kael")

func build() -> Node3D:
	root = (load(path()) as PackedScene).instantiate() as Node3D
	return root

func setup(game) -> void:
	g = game
	sk = root.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	nb = sk.get_bone_count()
	for i in nb:
		var n := sk.get_bone_name(i)
		bone[n] = i
		rest_q.append(sk.get_bone_rest(i).basis.get_rotation_quaternion())
		lower.append(1 if n == "pelvis" or n.begins_with("thigh") or n.begins_with("calf") or n.begins_with("foot") or n.begins_with("ball") else 0)
		arms.append(1 if n.trim_suffix("_l").trim_suffix("_r") in ["clavicle", "upperarm", "lowerarm", "hand"] else 0)
		arm_r.append(1 if n in ["clavicle_r", "upperarm_r", "lowerarm_r", "hand_r"] else 0)
		var f := 0
		for x in FINGERS:
			if n.begins_with(x + "_") and n.ends_with("_r"):
				f = 1
		fing_r.append(f)
	pelvis = int(bone["pelvis"])
	pelvis_rest = sk.get_bone_rest(pelvis).origin
	for a in [cur, from, tmp, tmp2, grip_pose, wet, wet2, wet3]:
		a.assign(rest_q)
	var ap := root.find_children("*", "AnimationPlayer", true, false)[0] as AnimationPlayer
	for n in ap.get_animation_list():
		_learn(String(n).get_file(), ap.get_animation(n))
	_borrow(ap)
	ap.active = false
	cur_p = pelvis_rest
	_sample("Sword_Idle", 0.0, grip_pose)
	_materials()
	_cape_setup()
	_grip()
	_scabbard()
	cur_p = _sample("Idle_Loop", 0.0, cur)
	_apply(cur, cur_p)
	# Real materials need no fill light of their own; the blade's violet stays on the blade.
	if is_instance_valid(g.kael_light):
		g.kael_light.light_color = Color("#ffe2c0")
		g.kael_light.light_energy *= 0.7
	for l in (g.player as Node).find_children("*", "OmniLight3D", true, false):
		if l != g.kael_light:
			(l as OmniLight3D).light_energy *= 0.25
	print("KAEL_MODEL ready bones=", nb, " clips=", clips.size())

## The climbing, hanging and bracing he does on the dragon, from the local Mixamo set (never in the repo).
## Without the file, or with `--no-mixamo`, those scenes use his own clips instead (warden_unbound.gd _kx).
const WATER_MOVES := "res://assets/characters/mixamo/kael_water.glb"      # swimming, and somebody in his arms
const DRAGON_MOVES := "res://assets/characters/mixamo/kael_dragon.glb"
const STEP_MOVES := "res://assets/characters/mixamo/kael_steps.glb"       # sidesteps, giving ground, being struck, dying (`--old-steps` without)
func _borrow(ap: AnimationPlayer) -> void:
	var L := preload("res://scripts/combat/lent_moves.gd")
	if OS.get_cmdline_user_args().has("--no-mixamo") or path() != L.KAEL:
		return
	for file in [DRAGON_MOVES, WATER_MOVES, STEP_MOVES]:
		if not ResourceLoader.exists(file) or file == STEP_MOVES and OS.get_cmdline_user_args().has("--old-steps"):
			continue
		var ask := {}
		for n in L.names(file):
			if String(n).begins_with("Kx"):
				ask[String(n)] = String(n)
		var lib: AnimationLibrary = L.fitted(root, ap, file, ask)[0]
		for n in lib.get_animation_list():
			_learn(String(n), lib.get_animation(n))

## A scene has him (scripts/ui/cinematic.gd kael()): one clip, until act("").
var scene := ""
var scene_t := 0.0
var scene_v := 1.0
var scene_loop := true
var scene_n := 0
var scene_fade := "gesture"
var scene_fix := Callable()       # func(model): what a scene moves on top of the clip: a head turned, a finger
const Speech := preload("res://scripts/character/speech.gd")
var mask := {}                     # a face held for a scene: {"grief": 0.8, "blink": 1.0}
func act(clip: String, loop := true, speed_ := 1.0, from_ := 0.0, fade := "gesture") -> void:
	if clip != "" and not clips.has(clip):
		return
	scene = clip
	scene_loop = loop
	scene_v = speed_
	scene_n += 1
	scene_fade = fade
	scene_t = from_ * float(clips[clip][3]) if clip != "" else 0.0
	if clip == "":
		mask = {}
		scene_fix = Callable()

func has_move(n: String) -> bool: return clips.has(n)

func _learn(cn: String, an: Animation) -> void:
	var tr := PackedInt32Array()
	tr.resize(nb)
	tr.fill(-1)
	var pt := -1
	for t in an.get_track_count():
		var b := int(bone.get(String(an.track_get_path(t).get_concatenated_subnames()), -1))
		if b < 0:
			continue
		if an.track_get_type(t) == Animation.TYPE_ROTATION_3D:
			tr[b] = t
		elif an.track_get_type(t) == Animation.TYPE_POSITION_3D and b == pelvis:
			pt = t
	clips[cn] = [an, tr, pt, an.length]
	clips[cn + "_Loop"] = clips[cn]      # the importer takes "_Loop" off a clip's name

# ---------------------------------------------------------------------------------------------- materials
func _materials() -> void:
	aura = ShaderMaterial.new()
	aura.shader = load("res://assets/shaders/kael_rot.gdshader" if path() == V5 else "res://assets/shaders/kael_aura.gdshader")
	for n in root.find_children("*", "MeshInstance3D", true, false):
		if (n as MeshInstance3D).get_blend_shape_count() > 0:
			faces.append(n)
	dress(root, aura)
	if path() != V5:
		return
	aura.set_shader_parameter("rot", load("res://assets/characters/kael_v5/kael_outfit_rot.png"))
	aura.set_shader_parameter("flesh", 0.0)
	rot_skin = aura.duplicate() as ShaderMaterial
	rot_skin.set_shader_parameter("rot", load("res://assets/characters/kael_v5/kael_skin_rot.png"))
	rot_skin.set_shader_parameter("flesh", 1.0)
	for n in root.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for si in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(si) as BaseMaterial3D
			if m == null:
				continue
			if m.resource_name == "kael_skin":
				skin_mesh = mi
			elif m.resource_name == "kael_eyes":
				eyes = m
				m.emission_enabled = true
				m.emission_texture = load("res://assets/characters/kael_v5/kael_iris.png")
				m.emission = Color(0, 0, 0)
				m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
				m.emission = Color(0.50, 0.20, 1.0)
				m.emission_energy_multiplier = 0.0

# ---------------------------------------------------------------------------------------------- the fragment
var rot_skin: ShaderMaterial
var skin_mesh: MeshInstance3D
var eyes: BaseMaterial3D
var blade: Array = []              # Varynth's materials
var rot := 0.0                     # what his body shows now, 0..1; follows GameState.corruption slowly
var wake := 0.0                    # the fragment awake: Shadow Arts, or nearly lost to it

## Four stages: nothing to see, the hand, the arm and neck, the face and eyes.
func _rot(delta: float, au: Color) -> void:
	if rot_skin == null:
		return
	var c := clampf(GameState.corruption / 100.0, 0.0, 1.0)
	rot = move_toward(rot, c, delta * (0.12 if absf(rot - c) < 0.3 else 1.5))
	wake = move_toward(wake, clampf(au.a * 1.3, 0.0, 1.0), delta * (5.0 if au.a * 1.3 > wake else 1.2))
	var reach := lerpf(0.0, 0.42, smoothstep(0.08, 0.27, rot)) + lerpf(0.0, 0.38, smoothstep(0.30, 0.55, rot)) + lerpf(0.0, 0.42, smoothstep(0.58, 0.86, rot))
	var strength := smoothstep(0.08, 0.35, rot) * 0.75 + 0.25 * smoothstep(0.55, 0.9, rot)
	var ember := smoothstep(0.15, 0.95, rot) * 0.75 + wake * 0.6
	for m in [aura, rot_skin]:
		m.set_shader_parameter("reach", reach)
		m.set_shader_parameter("strength", strength)
		m.set_shader_parameter("ember", ember)
	var on := strength > 0.01
	if skin_mesh != null and (skin_mesh.material_overlay != null) != on:
		skin_mesh.material_overlay = rot_skin if on else null
	if eyes != null:
		eyes.emission_energy_multiplier = smoothstep(0.55, 0.95, rot) * 1.1 + wake * smoothstep(0.2, 0.5, rot) * 0.6
	var forged: Node = g.sword_grip.get_node_or_null("VarynthModel") if blade.is_empty() and is_instance_valid(g.sword_grip) else null
	if forged != null:
		for n in forged.find_children("*", "MeshInstance3D", true, false):
			var mi := n as MeshInstance3D
			var m := mi.get_active_material(0) as BaseMaterial3D
			if m != null and m.emission_enabled:
				m = m.duplicate() as BaseMaterial3D
				mi.set_surface_override_material(0, m)
				blade.append(m)
	for m in blade:      # cut letters, dark until something wakes them
		m.emission_energy_multiplier = smoothstep(0.25, 0.95, rot) * (0.9 + 0.2 * sin(time * 1.7)) + wake * 1.8

## Sets up his materials. The showcase calls it too, so both show the same man.
static func dress(body: Node3D, overlay: ShaderMaterial = null) -> void:
	for n in body.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		mi.extra_cull_margin = 1.2
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for s in mi.mesh.get_surface_count():
			var src := mi.mesh.surface_get_material(s) as BaseMaterial3D
			if src == null:
				continue
			var m := src.duplicate() as BaseMaterial3D
			match src.resource_name:
				"kael_outfit":
					m.cull_mode = BaseMaterial3D.CULL_DISABLED
					mi.material_overlay = overlay
					m.rim_enabled = true      # his outline holds against dark woods
					m.rim = 0.22
					m.rim_tint = 0.5
					m.albedo_color = Color(1.2, 1.2, 1.2)
				"kael_skin":
					var clean := "res://assets/characters/kael_v5/kael_v5_skin_color_b.png"
					if ResourceLoader.exists(clean):
						m.albedo_texture = load(clean)         # hairline and temples painted in under the hair
					m.normal_scale = 0.55                      # at full strength the pores read as sandpaper
					m.subsurf_scatter_enabled = true
					m.subsurf_scatter_strength = 0.16
					m.subsurf_scatter_skin_mode = true
					m.metallic_specular = 0.45
					m.albedo_color = Color(0.92, 0.93, 0.97)   # the golden light adds the warmth
				"kael_eyes":
					m.roughness = 0.05
					m.metallic_specular = 0.75
					m.albedo_color = Color(1.6, 1.6, 1.66)     # the whites were painted as dark as a shadow
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				"kael_hair", "kael_brows", "kael_lashes":
					m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
					m.alpha_scissor_threshold = 0.34 if src.resource_name == "kael_hair" else 0.3
					m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
					m.cull_mode = BaseMaterial3D.CULL_DISABLED
					m.metallic_specular = 0.12          # enough to read the strands, no grey sheen under the open sky
					m.roughness = 0.72
					m.albedo_color = Color(1.25, 1.25, 1.25) if src.resource_name == "kael_hair" else Color(2.3, 2.0, 1.8) if src.resource_name == "kael_brows" else Color(1.2, 1.16, 1.14)   # neutral: warm light turned a brown one rust red
					if src.resource_name == "kael_brows":     # single hairs over skin: cut out hard they made two black bars
						m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
						m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_OFF
						m.albedo_color = Color(2.0, 1.75, 1.6, 0.74)
					mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF    # the fringe only made soot on his face
					if src.resource_name == "kael_lashes":    # cut out hard they were black blots round his eyes
						m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
						m.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_OFF
						m.albedo_color = Color(0.8, 0.7, 0.65, 0.85)
					if src.resource_name == "kael_hair":
						var hs := ShaderMaterial.new()
						hs.shader = load("res://assets/shaders/kael_hair.gdshader")
						hs.set_shader_parameter("strands", src.albedo_texture)
						mi.set_surface_override_material(s, hs)
						continue
			# Pushed against a wall the camera may come this close: he dissolves instead of filling the view.
			m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
			m.distance_fade_min_distance = 0.3
			m.distance_fade_max_distance = 0.6
			mi.set_surface_override_material(s, m)

func head_at() -> Vector3:
	return sk.global_transform * (sk.get_bone_global_pose(int(bone["head"])) * Vector3(0, 0.09, 0.03))

## In a cutscene the lens may come right up to his face; in play he dissolves instead of filling the view.
static func close_up(body: Node3D, on: bool) -> void:
	for n in body.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(s)
			if m is BaseMaterial3D:
				m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_DISABLED if on else BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
			elif m is ShaderMaterial:
				m.set_shader_parameter("near_fade", 0.0 if on else 1.0)

## How much of him there is: 1 = all of him; less, and he is seen through, in specks (Chapter 7, the empty seat).
static func thin(body: Node3D, k: float) -> void:
	for n in body.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		for s in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(s)
			if m is BaseMaterial3D:      # the engine fades by distance; a very long fade is the same everywhere he is seen from
				m.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_DITHER
				m.distance_fade_min_distance = 0.3 if k >= 0.99 else -100.0 * k
				m.distance_fade_max_distance = 0.6 if k >= 0.99 else 100.0 * (1.0 - k)
			elif m is ShaderMaterial:
				m.set_shader_parameter("whole", k)

## Varynth's holder: blade out of the thumb side of the fist, edge toward the knuckles.
func _grip() -> void:
	var at := BoneAttachment3D.new()
	at.name = "VarynthHandAttachment"
	sk.add_child(at)
	at.bone_name = "grip_r"
	var grip := Node3D.new()
	grip.name = "VarynthGrip"
	at.add_child(grip)
	for c in g.sword_pivot.get_children():
		g.sword_pivot.remove_child(c)
		grip.add_child(c)
	var r := sk.get_bone_global_rest(int(bone["grip_r"]))
	var z := -r.basis.y.normalized()
	var k := sk.get_bone_global_rest(int(bone["middle_01_r"])).origin - sk.get_bone_global_rest(int(bone["hand_r"])).origin
	var x := (k - z * k.dot(z)).normalized()
	grip.basis = r.basis.orthonormalized().inverse() * Basis(x, z.cross(x), z)
	g.sword_hand_attachment = at
	g.sword_grip = grip

# ---------------------------------------------------------------------------------------------- the scabbard
const LOCKET := Vector3(0.232, 1.03, 0.085)      # its mouth, on the belt over his left hip (rest pose, +Z ahead, +X left)
const HANGS := Vector3(0.10, -0.70, -0.70)       # where its tip points
const TO_HAND := 0.108                           # from the mouth to the middle of the grip
var scab: Node3D
var scab_hang := Transform3D.IDENTITY
var sway := Vector2.ZERO
var sway_v := Vector2.ZERO
var ease_t := 0.0

func _scabbard() -> void:
	if path() != V5 or not ResourceLoader.exists(SCABBARD):
		return
	var at := BoneAttachment3D.new()
	at.name = "ScabbardAttachment"
	sk.add_child(at)
	at.bone_name = "pelvis"
	scab = (load(SCABBARD) as PackedScene).instantiate() as Node3D
	scab.name = "Scabbard"
	at.add_child(scab)
	var z := -HANGS.normalized()
	var out := (Vector3.RIGHT - z * z.x).normalized()
	var b := Basis(out.cross(z), out, z)      # edge up and down, flat against the leg
	if b.x.y > 0.0:                           # the rings are on -X: they go on top, toward the belt
		b = Basis(-b.x, -b.y, b.z)
	scab_hang = sk.get_bone_global_rest(pelvis).affine_inverse() * Transform3D(b, LOCKET + z * TO_HAND)
	scab.transform = scab_hang

## It swings a little behind his movement.
func _hang(delta: float) -> void:
	if scab == null:
		return
	var step := sin(phase * TAU) * clampf(speed / 6.0, 0.0, 1.0)
	var want := Vector2(clampf(speed * 0.022, 0.0, 0.20) + step * 0.05, step * 0.03)
	sway_v += ((want - sway) * 90.0 - sway_v * 9.0) * minf(delta, 0.03)
	sway += sway_v * minf(delta, 0.03)
	var hinge := Transform3D(Basis.IDENTITY, Vector3(0, 0, -TO_HAND))
	var turn := Transform3D(Basis(Vector3.UP, sway.y) * Basis(Vector3.RIGHT, 0.0), Vector3.ZERO)
	var lift := Basis((scab_hang.basis.inverse() * sk.get_bone_global_rest(pelvis).basis.inverse() * Vector3.RIGHT).normalized(), sway.x)
	turn.basis = lift * turn.basis
	scab.transform = scab_hang * hinge * turn * hinge.affine_inverse()

# ---------------------------------------------------------------------------------------------- poses
func _sample(n: String, t: float, out: Array[Quaternion]) -> Vector3:
	var c: Array = clips[n]
	var an: Animation = c[0]
	var tr: PackedInt32Array = c[1]
	t = clampf(t, 0.0, float(c[3]))
	for i in nb:
		out[i] = an.rotation_track_interpolate(tr[i], t) if tr[i] >= 0 else rest_q[i]
	return an.position_track_interpolate(int(c[2]), t) if int(c[2]) >= 0 else pelvis_rest

func _mix(a: Array[Quaternion], b: Array[Quaternion], w: float, mask: PackedByteArray = PackedByteArray()) -> void:
	if w <= 0.001:
		return
	var m := not mask.is_empty()
	for i in nb:
		if not m or mask[i] == 1:
			a[i] = a[i].slerp(b[i], w)

func _loop(n: String, ph: float) -> float:
	return fposmod(ph, 1.0) * float(clips[n][3])

func _apply(q: Array[Quaternion], p: Vector3) -> void:
	for i in nb:
		if not cape_bone[i]:
			sk.set_bone_pose_rotation(i, q[i])
	sk.set_bone_pose_position(pelvis, p)

## Which clip is asked for now: [key, fade, clip, time, whole body?].
func _action(delta: float) -> Array:
	var c = g.combat
	if scene != "":
		var len_ := float(clips[scene][3])
		scene_t += delta * scene_v
		return ["scene%d" % scene_n, scene_fade, scene, fposmod(scene_t, len_) if scene_loop else clampf(scene_t, 0.0, len_ - 0.01), 1.0]
	if bool(g.player_dead):
		if dead_t == 0.0:
			var fd: Vector3 = c.fig_dir if c != null else Vector3.BACK
			dies = "Death01" if not clips.has("KxDie") else "KxDieBack" if fd.z > 0.4 and randf() < 0.55 else "KxDie" if fd.z > -0.4 else "Death01"
		dead_t += delta
		return ["dead", "dead", dies, minf(dead_t * (1.35 if dies != "KxDie" else 1.6), float(clips[dies][3]) - 0.02), 1.0]
	dead_t = 0.0
	trip_age += delta
	if c != null and c.paired.on:
		var pb: Array = c.paired.body()
		if not pb.is_empty():
			effort = 1.0
			return pb
	if trip_age < 0.1 and trip in ["ladder", "climb"]:
		if trip == "ladder":
			return ["ladder", "guard", "Idle_Loop", 0.0, 1.0]
		return ["climb", "guard", "ClimbUp_1m", trip_k * float(clips["ClimbUp_1m"][3]), 1.0]
	if c != null and String(c.atk) != "" and MOVES.has(String(c.atk)):
		var m: Array = MOVES[c.atk]
		var d: Dictionary = c.atk_def
		var t := float(c.atk_t)
		var a0 := float(d["act"][0])
		var a1 := float(d["act"][1])
		var end := float(d["dur"])
		var f := 0.0
		if t < a0:
			f = lerpf(float(m[1]), float(m[2]), pow(t / maxf(a0, 0.01), 0.85))
		elif t < a1:
			f = lerpf(float(m[2]), float(m[3]), (t - a0) / maxf(a1 - a0, 0.01))
		else:
			var u := clampf((t - a1) / maxf(end - a1, 0.05), 0.0, 1.0)
			f = lerpf(float(m[3]), float(m[4]), lerpf(u, 1.0 - pow(1.0 - u, 1.7), 0.35))      # it flows out of the blow, it does not stop dead
		effort = maxf(effort, 1.0 if t < a1 + 0.05 and String(d["str"]) != "light" else 0.55 if t < a1 else 0.0)
		var free := clampf((t - a1) / maxf(end - a1, 0.05) * 1.6 - 0.6, 0.0, 1.0) * clampf(speed / 1.5, 0.0, 1.0)      # walking out of it
		if t < atk_seen - 0.05:
			atk_n += 1      # the same blow again: it starts from where the arm is now
		atk_seen = t
		return ["atk:%s:%d" % [c.atk, atk_n], "chain" if key.begins_with("atk") else "attack", m[0], f / FPS, 1.0 - free]
	if c != null and String(c.act_name) != "":
		var p := float(c.act_t)
		var dur := float(c.act_def["dur"])
		match String(c.act_name):
			"flinch":
				pain = maxf(pain, 0.7)
				return ["flinch%d" % flinch_n, "react", _takes(), p * 1.05 if not _takes().begins_with("Kx") else 0.04 + p * 1.25, 1.0]
			"reel":
				pain = maxf(pain, 1.0)
				if clips.has("KxGut") and absf(c.fig_dir.z) > 0.5 and c.fig_dir.z > 0.0:      # doubled over it
					return ["reel", "react", "KxGut", 0.03 + 0.95 * pow(p / dur, 0.8), 1.0]
				if clips.has("KxHitF") and c.fig_dir.z > -0.5:      # spun half round by it
					return ["reel", "react", "KxHitF", 0.05 + 1.05 * pow(p / dur, 0.85), 1.0]
				return ["reel", "react", "Idle_Shield_Break", (2.0 + 28.0 * p / dur) / FPS, 1.0]
			"down":
				pain = maxf(pain, 1.0)
				if p < 0.42:
					return ["down", "react", "Hit_Knockback", p / 0.42 * 25.0 / FPS, 1.0]
				return ["rise", "guard", "LayToIdle", (p - 0.42) / (dur - 0.42) * 46.0 / FPS, 1.0]
			"wall":      # spread against it, then his legs go
				pain = maxf(pain, 1.0)
				if p < 0.26:
					return ["wall", "react", "Hit_Knockback", (6.0 + 3.0 * p / 0.26) / FPS, 1.0]
				if p < 0.62:
					return ["wall", "react", "Hit_Knockback", lerpf(9.0, 25.0, smoothstep(0.26, 0.62, p)) / FPS, 1.0]
				return ["rise", "guard", "LayToIdle", maxf(0.0, p - 0.85) / (dur - 0.85) * 46.0 / FPS, 1.0]
			"fallen":
				pain = maxf(pain, 1.0)
				if p < 0.42:
					return ["fallen", "react", "Hit_Knockback", p / 0.42 * 25.0 / FPS, 1.0]
				return ["rise", "guard", "LayToIdle", maxf(0.0, p - 1.25) / (dur - 1.25) * 46.0 / FPS, 1.0]
			"held":      # hanging, and fighting it
				pain = maxf(pain, 1.0)
				return ["held", "react", "Hit_Knockback", (9.0 + 2.6 * sin(time * 11.0) + 1.2 * sin(time * 23.0)) / FPS, 1.0]
			"throat":    # upright, off the floor, kicking
				pain = maxf(pain, 1.0)
				return ["throat", "react", "Jump_Loop", fposmod(time * 0.55 + 0.05 * sin(time * 17.0), 1.0), 1.0]
			"lock":      # braced behind the blade, shaking with it
				effort = maxf(effort, 1.0)
				return ["lock", "guard", "Sword_Block", (9.0 + 0.9 * sin(time * 31.0) + 5.0 * (float(c.clash.push) - 0.5)) / FPS, 1.0]
			"flip":
				return ["flip", "step", "Jump_Loop", p, 1.0]
			"step_b":
				if c.travel.on:      # he drops into it, and comes up already on guard
					return ["shade", "step", "Jump_Land", (7.0 if c.travel.hidden() else 9.0 + 12.0 * (1.0 - float(c.travel.sunk))) / FPS, 1.0]
				if not c.travel.off():
					return ["shade", "step", "Jump_Land", 21.0 / FPS, 1.0]
				return ["step_b", "step", "Jump_Land", (5.0 + 16.0 * p / dur) / FPS, 1.0]
			"step_f", "step_l", "step_r":
				if int(c.step_chain) > 0:      # the second dodge goes over the shoulder
					return ["roll", "step", "Roll", lerpf(0.08, 0.72, p / dur) * float(clips["Roll"][3]), 1.0]
				return [String(c.act_name), "step", "Sprint_Loop", 9.0 * pow(p / dur, 0.8) / FPS, 1.0]
	if c != null and bool(c.charging):
		var whirl := String(c.charge_kind) == "hs"
		effort = maxf(effort, 0.7)
		return ["charge", "guard", "Sword_Heavy_Combo" if whirl else "Sword_Attack", ((9.5 if whirl else 8.6) + 0.25 * sin(time * 9.0)) / FPS, 1.0 - 0.9 * clampf(speed / 1.2, 0.0, 1.0)]
	if c != null and bool(c.guarding()):
		return ["guard", "guard", "Sword_Block", (9.0 + 0.6 * sin(time * 1.7)) / FPS, 1.0 - 0.95 * clampf(speed / 0.8, 0.0, 1.0)]
	if not g.player.is_on_floor() and float(g.airborne_t) > 0.09:
		air_t += delta
		land_t = 0.0 if float(g.airborne_t) > 0.42 else 9.0
		return ["air", "air", "Jump_Start", minf((6.0 + air_t * 34.0) / FPS, 1.3), 1.0]
	air_t = 0.0
	if land_t < 0.55 and speed < 2.0:
		land_t += delta
		return ["land", "step", "Jump_Land", (5.0 + land_t * 46.0) / FPS, 1.0]
	land_t = 9.0
	match String(g.kael_action):
		"cast":
			return ["cast", "guard", "Spell_Simple_Enter", (6.0 + 10.0 * minf(1.0, float(g.kael_action_t) / 0.16)) / FPS, 1.0 - clampf(speed / 1.2, 0.0, 1.0)]
		"hurt":
			pain = maxf(pain, 0.7)
			return ["hurt", "react", "Hit_Chest", float(g.kael_action_t), 1.0 - clampf(speed / 1.2, 0.0, 1.0)]
	if gesture != "":
		gesture_t += delta
		if gesture_t > float(clips[gesture][3]) or speed > 1.0:
			gesture = ""
		else:
			return ["gesture", "gesture", gesture, gesture_t, 1.0]
	return ["", "loco", "", 0.0, 0.0]

## What his hands do with the thing he uses.
func gesture_for(it) -> void:
	var v := String(it.verb)
	if v.begins_with("Open"):
		play_gesture("Chest_Open")
	elif v.begins_with("Take"):
		play_gesture("PickUp_Table")
	elif v.begins_with("Rest"):
		play_gesture("Fixing_Kneeling")
	elif not (v.begins_with("Read") or v.begins_with("Speak") or v.begins_with("Climb") or v.begins_with("Talk")):
		play_gesture("Interact")

# Ladders, ledges and lifts (sanctuary_game.gd play_motion): told where he is on the way.
var trip := ""                     # "ladder" | "climb" | "walk" | ""
var trip_k := 0.0
var trip_age := 9.0
var stow := 0.0                    # Varynth on his back
var grip_rest := Transform3D.IDENTITY

func travel(from_at: Vector3, to_at: Vector3, k: float, rise: float, carried: bool) -> void:
	var d := to_at - from_at
	var steep := absf(d.y) > Vector2(d.x, d.z).length() * 1.2
	trip = "" if carried else "ladder" if steep and rise > 2.4 else "climb" if rise > 0.5 and rise <= 2.4 else "walk"
	trip_k = k
	trip_age = 0.0

## Hand over hand: opposite hand and foot move together, half a rung pitch behind the other pair.
func _ladder() -> void:
	var y: float = (g.player as Node3D).global_position.y
	for s in 2:
		var side := "l" if s == 0 else "r"
		var x := 0.17 if s == 0 else -0.17
		for limb in 2:
			var ph := fposmod(y / 0.8 + (0.5 if (s + limb) % 2 == 0 else 0.0), 1.0)
			# Three quarters of the cycle the hold stays on its rung while he passes it, then it reaches up.
			var hang := ph / 0.72 if ph < 0.72 else 1.0 - smoothstep(0.0, 1.0, (ph - 0.72) / 0.28)
			var lift := 0.0 if ph < 0.72 else sin((ph - 0.72) / 0.28 * PI)
			if limb == 0:
				_ik("upperarm", "lowerarm", "hand", side, Vector3(x * 1.25, 1.78 - hang * 0.576, 0.44 - lift * 0.1), Vector3(x * 3.0, -1.0, -0.3))
			else:
				_ik("thigh", "calf", "foot", side, Vector3(x * 0.8, 0.62 - hang * 0.576 + 0.05, 0.2 - lift * 0.14), Vector3(x * 2.0, 0.0, 1.0))

## 0 in his hand .. 1 in the scabbard. At ease he puts it away by hand; a blow, a guard or a foe brings it out.
func _stow(delta: float) -> void:
	var grip: Node3D = g.sword_grip
	if grip_rest == Transform3D.IDENTITY:
		grip_rest = grip.transform
	var climbing := key.begins_with("ladder") or key == "climb"
	var c = g.combat
	var busy: bool = c != null and (String(c.atk) != "" or String(c.act_name) != "" or bool(c.charging) or bool(c.guarding()) or c.paired.on and not key.begins_with("ladder"))
	ease_t = 0.0 if busy or ready_w > 0.0 or bool(g.player_dead) or key == "cast" else ease_t + delta
	var talking: bool = g.dialogue_ui != null and bool(g.dialogue_ui.active)
	var want: bool = climbing or (bool(g.combat_locked) and not busy) or (scab != null and not busy and (ease_t > EASE or talking and ready_w <= 0.0))
	var quick := climbing or busy or scab == null or key not in ["", "gesture"]
	stow = move_toward(stow, 1.0 if want else 0.0, delta * ((9.0 if busy else 5.0) if quick else 1.15 if want else 1.7))
	_hang(delta)
	if stow <= 0.0:
		grip.transform = grip_rest
		return
	# The attachments follow the bones only later in the frame, so both are read from the skeleton itself.
	var hand := sk.global_transform * sk.get_bone_global_pose(int(bone["grip_r"])) * grip_rest
	if scab == null:      # the older bodies carry it on the back: hilt over the right shoulder
		var chest := sk.global_transform * sk.get_bone_global_pose(int(bone["spine_03"]))
		var up := (_bp("neck_01") - _bp("pelvis")).normalized()
		var left := (_bp("upperarm_l") - _bp("upperarm_r")).normalized()
		var behind := left.cross(up).normalized() * -1.0
		var z := (up * 0.86 - left * 0.5).normalized()
		var b := Basis(behind.cross(z).normalized(), behind, z).orthonormalized()
		grip.global_transform = hand.interpolate_with(Transform3D(b, _bp("neck_01") - left * 0.2 + up * 0.1 + behind * 0.2), smoothstep(0.0, 1.0, stow))
		return
	var slot := (sk.global_transform * sk.get_bone_global_pose(pelvis) * scab.transform).orthonormalized()
	if quick or stow >= 1.0:
		_hold(grip, hand.interpolate_with(slot, smoothstep(0.0, 1.0, stow)))
		return
	# By hand: across to the hip, the point finds the mouth, home, and the hand lets go.
	var out := 0.42 * (1.0 - smoothstep(0.42, 0.84, stow))
	var at := hand.interpolate_with(slot.translated_local(Vector3(0, 0, out)), smoothstep(0.0, 0.42, stow))
	var w := smoothstep(0.0, 0.12, stow) * (1.0 - smoothstep(0.86, 1.0, stow))
	var ih := int(bone["hand_r"])
	var hb := sk.get_bone_global_pose(ih)
	var rel := hb.affine_inverse() * (sk.global_transform.affine_inverse() * hand)      # the grip as the hand holds it
	var goal := (sk.global_transform.affine_inverse() * at) * rel.affine_inverse()
	_ik("upperarm", "lowerarm", "hand", "r", hb.origin.lerp(goal.origin, w), Vector3(-0.8, -0.6, -0.1))
	var par := sk.get_bone_global_pose(sk.get_bone_parent(ih)).basis.orthonormalized().get_rotation_quaternion()
	var hq := hb.basis.orthonormalized().get_rotation_quaternion().slerp(goal.basis.orthonormalized().get_rotation_quaternion(), w)
	sk.set_bone_pose_rotation(ih, (par.inverse() * hq).normalized())
	_hold(grip, at)

func _hold(grip: Node3D, at: Transform3D) -> void:
	grip.transform = (sk.global_transform * sk.get_bone_global_pose(int(bone["grip_r"]))).affine_inverse() * at

const EASE := 9.0      # seconds without danger before he puts it away

## A hand gesture at ease: Interact, Chest_Open, PickUp_Table, Fixing_Kneeling, Consume.
func play_gesture(n: String) -> void:
	if clips.has(n) and speed < 1.0:
		gesture = n
		gesture_t = 0.0
		key = "gesture!"

func pose(delta: float) -> void:
	if sk == null or delta <= 0.0:
		return
	time += delta
	var body := g.kael_body as Node3D
	# The clips carry their own weight and twist: only a real spin still turns the whole body.
	var c = g.combat
	var spin: bool = bool(g.atk_free) and String(g.kael_action) == "atk"
	body.rotation = Vector3(0.0, body.rotation.y if spin else lerp_angle(wrapf(body.rotation.y, -PI, PI), 0.0, 1.0 - exp(-delta * 24.0)), 0.0)
	body.scale = Vector3.ONE
	var sunk: float = float(c.travel.sunk) if c != null else 0.0      # going down into his shadow, or coming up out of one
	body.position.y = -2.15 * sunk
	body.visible = sunk < 0.99
	# Movement in the model's own frame (+Z ahead, +X to his left).
	var pl := g.player as CharacterBody3D
	var gv := pl.velocity
	if trip_age < 0.1 and trip == "walk":      # moved along by the game, not by his own velocity
		gv = ((pl.global_position - last_pos) / delta).limit_length(9.0)
	last_pos = pl.global_position
	var v: Vector3 = pl.global_basis.inverse() * Vector3(gv.x, 0.0, gv.z)
	v = Vector3(-v.x, 0.0, -v.z)
	var real := v.length()
	speed = lerpf(speed, real, 1.0 - exp(-delta * 14.0))
	var yaw := pl.global_rotation.y
	var turn := wrapf(yaw - last_yaw, -PI, PI) / delta
	last_yaw = yaw
	var acc := (v - last_v) / delta
	last_v = v
	lean = lean.lerp(Vector2(clampf(acc.z * 0.006, -0.16, 0.16), clampf(turn * minf(real, 6.0) * 0.007 + acc.x * 0.004, -0.2, 0.2)), 1.0 - exp(-delta * 7.0))
	_locomotion(delta, v, real, turn)
	var a := _action(delta)
	if String(a[0]) != key:
		if String(a[0]).begins_with("flinch"):
			flinch_n += 1
			a[0] = "flinch%d" % flinch_n
		key = a[0]
		from.assign(cur)
		from_p = cur_p
		fade_t = 0.0
		fade_d = float(FADE[a[1]])
	cur.assign(tmp)
	cur_p = loco_p
	if String(a[2]) != "":
		var p := _sample(a[2], float(a[3]), tmp2)
		var whole := float(a[4])
		for i in nb:
			cur[i] = tmp2[i] if lower[i] == 0 else cur[i].slerp(tmp2[i], whole)
		cur_p = cur_p.lerp(p, whole)
		if key == "step_l" or key == "step_r":
			_turn_hips(cur, 1.25 if key == "step_l" else -1.25)
	fade_t += delta
	if fade_t < fade_d:
		var w := 1.0 - smoothstep(0.0, 1.0, fade_t / fade_d)
		_mix(cur, from, w)
		cur_p = cur_p.lerp(from_p, w)
	for i in nb:      # the fist never opens on the hilt
		if fing_r[i] == 1 and (stow < 0.88 or key.begins_with("ladder")):
			cur[i] = grip_pose[i]
	bears_w = move_toward(bears_w, 1.0 if bears else 0.0, delta * 3.0)
	if bears_w > 0.0 and clips.has("KxCarry"):      # arms only: his legs go as they always do
		_sample("KxCarry", _loop("KxCarry", time / 10.0), tmp2)
		for i in nb:
			if arms[i] == 1:
				cur[i] = cur[i].slerp(tmp2[i], bears_w)
	_apply(cur, cur_p)
	_swim(delta, body)
	if scene != "":
		if scene_fix.is_valid():
			scene_fix.call(self)
	elif swim_w < 0.5:
		_on_top(delta, String(a[2]) == "" or key == "guard")
	var two: bool = c != null and c.paired.on      # a move shared with another body (paired.gd)
	if key == "ladder" and not two:
		_ladder()
	if two:      # first the hands, then what is at his hip
		c.paired.hold(self)
	_stow(delta)
	if not two and sunk <= 0.0:
		_feet(delta)
	_cape(delta)
	_face(delta)
	var au: Color = c.aura_now() if c != null else Color(0, 0, 0, 0)
	aura.set_shader_parameter("aura", Vector4(au.r, au.g, au.b, au.a))
	_rot(delta, au)

## In the water: laid out along the way he goes, a breaststroke with the legs following it; upright and treading when he stays.
var swim_w := 0.0
var _laid := 0.0
var swim_t := 0.0
var wet: Array[Quaternion] = []
var wet2: Array[Quaternion] = []
var wet3: Array[Quaternion] = []
func _swim(delta: float, body: Node3D) -> void:
	var on: bool = g.has_method("swimming") and g.swimming() and scene == ""
	swim_w = move_toward(swim_w, 1.0 if on else 0.0, delta * (5.0 if on else 7.0))
	if swim_w <= 0.0:
		return
	var w = g.far.water if g.far != null and g.far.has_method("swimming") else null
	var go := clampf(float(w.pace) / 3.0, 0.0, 1.0) if w != null else 0.0
	var ph := fposmod(float(w.stroke) / TAU, 1.0) if w != null else 0.0
	_laid = lerpf(_laid, go, 1.0 - exp(-delta * 4.0))
	var lie := lerpf(0.14, (1.18 if w != null and not w.under else 1.42) - (float(w.pitch) if w != null else 0.0), _laid)
	if clips.has("KxSwim") and clips.has("KxTread"):      # filmed swimming: treading when he stays, laid out when he goes
		swim_t += delta * lerpf(0.9, 1.0 + 0.45 * go, _laid)
		var p0 := _sample("KxTread", _loop("KxTread", swim_t / float(clips["KxTread"][3])), wet)
		var p1 := _sample("KxSwim", _loop("KxSwim", swim_t / float(clips["KxSwim"][3])), wet2)
		_mix(wet, wet2, _laid)
		wet3.assign(cur)
		_mix(wet3, wet, swim_w)
		_apply(wet3, cur_p.lerp(p0.lerp(p1, _laid) + Vector3.UP * lerpf(0.0, 0.42, _laid), swim_w))
		body.rotation.x = (float(w.pitch) if w != null else 0.0) * _laid * swim_w
		return
	body.rotation.x = -lie * swim_w + 0.05 * sin(ph * TAU) * _laid
	# the arms: reach out ahead together, sweep round and back, and come in under the chest
	var pull := smoothstep(0.30, 0.62, ph) - smoothstep(0.62, 0.98, ph)
	var ang := smoothstep(0.30, 0.66, ph) * (1.0 - smoothstep(0.92, 1.0, ph))
	for s in 2:
		var side := "l" if s == 0 else "r"
		var x := 1.0 if s == 0 else -1.0
		var sh := sk.get_bone_global_pose(int(bone["upperarm_" + side])).origin
		var out := Vector3(x * (0.05 + 0.50 * sin(ang * PI)), 0.52 * cos(ang * 2.1), 0.10 + 0.14 * sin(ang * PI) + 0.10 * pull)
		var tread := Vector3(x * (0.36 + 0.10 * sin(ph * TAU)), -0.22, 0.30 + 0.12 * cos(ph * TAU))
		var home := sk.get_bone_global_pose(int(bone["hand_" + side])).origin
		_ik("upperarm", "lowerarm", "hand", side, home.lerp(sh + tread.lerp(out, _laid), swim_w), Vector3(x, -0.5, -0.4))
		var hip := sk.get_bone_global_pose(int(bone["thigh_" + side])).origin
		var kick := smoothstep(0.40, 0.70, ph) - smoothstep(0.70, 0.86, ph)      # knees drawn up, then the whip of the legs
		var laid := Vector3(x * (0.07 + 0.20 * kick), -0.84 + 0.36 * kick, -0.10 - 0.20 * kick)
		var beat := sin(ph * TAU + (0.0 if s == 0 else PI))
		var tr := Vector3(x * 0.16, -0.72 + 0.08 * beat, 0.06 + 0.22 * beat)
		var foot := sk.get_bone_global_pose(int(bone["foot_" + side])).origin
		_ik("thigh", "calf", "foot", side, foot.lerp(hip + tr.lerp(laid, _laid), swim_w), Vector3(x * 0.35, 0.0, 1.0))
	# his face looks where he goes, not at the sea bed
	var nk := int(bone["neck_01"])
	_turn_global(nk, Quaternion(Vector3.RIGHT, -0.75 * _laid * swim_w))

var loco_p := Vector3.ZERO

func _locomotion(delta: float, v: Vector3, real: float, turn: float) -> void:
	var c = g.combat
	var tense: bool = c != null and (c.lock_target != null or bool(c.guard) or g.combat_dir != null and bool(g.combat_dir.fighting(12.0)))
	ready_w = move_toward(ready_w, 1.0 if tense else 0.0, delta * 3.0)
	var eff := maxf(speed, clampf((absf(turn) - 0.8) * 0.22, 0.0, 0.8))      # he steps round when he turns on the spot
	# Which way the feet go against the way he faces.
	if real > 0.4:
		var th := atan2(v.x, v.z)
		if backing:
			backing = absf(th) > 1.45
		else:
			backing = absf(th) > 1.9
		if backing:
			th = wrapf(th + PI, -PI, PI)
		strafe = lerp_angle(strafe, clampf(th, -1.5, 1.5), 1.0 - exp(-delta * 11.0))
	else:
		strafe = lerpf(strafe, 0.0, 1.0 - exp(-delta * 6.0))
	var i := 0
	while i < LOCO.size() - 2 and eff > float(LOCO[i + 1][1]):
		i += 1
	var a: Array = LOCO[i]
	var b: Array = LOCO[i + 1]
	var k := clampf((eff - float(a[1])) / (float(b[1]) - float(a[1])), 0.0, 1.0)
	var len_a := float(a[1]) * float(clips[a[0]][3])
	var len_b := float(b[1]) * float(clips[b[0]][3])
	phase += delta * maxf(eff, 0.55 if eff > 0.1 else 0.0) / lerpf(len_a, len_b, k) * (-1.0 if backing else 1.0)
	loco_p = _sample(a[0], _loop(a[0], phase + float(a[2])), tmp)
	if k > 0.001:
		var p := _sample(b[0], _loop(b[0], phase + float(b[2])), tmp2)
		_mix(tmp, tmp2, k)
		loco_p = loco_p.lerp(p, k)
	var still := 1.0 - smoothstep(0.05, 1.1, eff)
	if still > 0.001:
		var ip := _sample("Idle_Loop", _loop("Idle_Loop", time / 2.5), tmp2)
		if ready_w > 0.001:
			var sp := _sample("Sword_Idle", _loop("Sword_Idle", time / 1.9), tmp3)
			var w := smoothstep(0.0, 1.0, ready_w) * 0.8
			_mix(tmp2, tmp3, w)
			ip = ip.lerp(sp, w)
		_mix(tmp, tmp2, still)
		loco_p = loco_p.lerp(ip, still)
	var runs := smoothstep(2.4, 5.0, eff)
	if runs > 0.0 and not backing:      # the clips sink and spring too much for a man in mail: his hips ride steadier
		loco_p.y = lerpf(loco_p.y, 0.93 if path() == V5 else loco_p.y, 0.45 * runs)
	if absf(strafe) > 0.01:
		_turn_hips(tmp, strafe)
	if clips.has("KxSideC"):
		_sidestep(delta, eff, 1.0 - still)
	# The sword arm swings less than the empty one.
	if still < 0.999:
		_sample("Idle_Loop", _loop("Idle_Loop", time / 2.5), tmp2)
		_mix(tmp, tmp2, lerpf(0.55, 0.2, runs) * (1.0 - still) * (1.0 - stow), arm_r)

const SIDE := {"l": [["KxSideB", 1.03], ["KxSideC", 3.22]], "r": [["KxSideA", 1.16], ["KxSideD", 3.15]]}      # clip, the speed it was walked at
var side_w := 0.0
var back_w := 0.0
var side_ph := 0.0
var tmp4: Array[Quaternion] = []
## Circling somebody he keeps his eyes on: feet that cross and gather, not a run with the hips turned. And giving ground
## slowly is a walk of its own.
func _sidestep(delta: float, eff: float, moving: float) -> void:
	var watching: bool = g.combat != null and (g.combat.lock_target != null or bool(g.combat.guard))
	var a := absf(strafe)
	side_w = lerpf(side_w, smoothstep(0.75, 1.25, a) * (1.0 - smoothstep(5.6, 7.4, eff)) if watching and not backing else 0.0, 1.0 - exp(-delta * 10.0))
	back_w = lerpf(back_w, (1.0 - smoothstep(0.5, 1.0, a)) * (1.0 - smoothstep(2.0, 3.2, eff)) if watching and backing else 0.0, 1.0 - exp(-delta * 8.0))
	if tmp4.size() != nb:
		tmp4.resize(nb)
	if side_w > 0.01 and moving > 0.0:
		var two: Array = SIDE["l" if strafe > 0.0 else "r"]
		var k := smoothstep(1.4, 2.8, eff)
		var s0 := float(two[0][1]) * float(clips[two[0][0]][3])
		var s1 := float(two[1][1]) * float(clips[two[1][0]][3])
		side_ph += delta * eff / lerpf(s0, s1, k)
		var n: String = two[1][0] if k > 0.5 else two[0][0]
		var p := _sample(n, _loop(n, side_ph), tmp4)
		_mix(tmp, tmp4, side_w * moving)
		loco_p = loco_p.lerp(p, side_w * moving)
	if back_w > 0.01 and moving > 0.0:
		side_ph += delta * eff / (1.08 * float(clips["KxBackWalk"][3]))
		var p := _sample("KxBackWalk", _loop("KxBackWalk", side_ph), tmp4)
		_mix(tmp, tmp4, back_w * moving)
		loco_p = loco_p.lerp(p, back_w * moving)

## Where a blow came from decides how it takes him. `fig_dir` is the way it pushes him, in his own frame (front is -Z).
const TAKES := {"front": ["KxHitC", "Hit_Chest", "KxHitB"], "left": ["KxHitA", "Hit_Head"], "right": ["Hit_Head", "KxHitB"], "back": ["Hit_Chest", "KxHitA"]}
func _takes() -> String:
	var d: Vector3 = g.combat.fig_dir
	var side := "front" if d.z > 0.6 else "back" if d.z < -0.6 else "left" if d.x > 0.0 else "right"
	var l: Array = TAKES[side]
	var n: String = l[flinch_n % l.size()]
	return n if clips.has(n) else "Hit_Chest" if flinch_n % 2 == 0 else "Hit_Head"

## The guard takes a blow: the blade is driven back at him, the knees give, and he pushes it out again.
var ward := 0.0
var ward_v := 0.0
var ward_side := 0.0
func guard_hit(from_side: float, heavy: bool) -> void:
	ward_v += 13.0 if heavy else 7.5
	ward_side = clampf(from_side, -1.0, 1.0)

var tmp3: Array[Quaternion] = []

## Hips go with the feet, chest and head stay on the target.
func _turn_hips(q: Array[Quaternion], ang: float) -> void:
	q[pelvis] = _yaw_local(pelvis, ang * 0.85, q[pelvis], Quaternion.IDENTITY)
	for n in SPINE:
		var i := int(bone[n])
		q[i] = q[i] * Quaternion((_rest_basis(i).inverse() * Vector3.UP).normalized(), -ang * 0.27)

func _rest_basis(i: int) -> Basis:
	return sk.get_bone_global_rest(i).basis.orthonormalized()

func _yaw_local(i: int, ang: float, q: Quaternion, _x: Quaternion) -> Quaternion:
	var par := sk.get_bone_parent(i)
	var up := (_rest_basis(par).inverse() * Vector3.UP).normalized() if par >= 0 else Vector3.UP
	return Quaternion(up, ang) * q

func _turn_global(i: int, q: Quaternion) -> void:
	var par := sk.get_bone_parent(i)
	var pb := sk.get_bone_global_pose(par).basis.orthonormalized().get_rotation_quaternion()
	sk.set_bone_pose_rotation(i, (pb.inverse() * q * pb * sk.get_bone_pose_rotation(i)).normalized())

## At ease he stands like a man who has done this for years: back straight, arms down, weight on one leg.
var calm := 0.0
var talk := 0.0
var grief := 0.0
var stern := 0.0

func _posture(delta: float) -> void:
	var on: bool = key == "" and speed < 0.35 and g.player.is_on_floor()
	calm = move_toward(calm, (1.0 - 0.75 * ready_w) if on else 0.0, delta * 2.2)
	if calm <= 0.001 or path() != V5:
		return
	var w := smoothstep(0.0, 1.0, calm)
	var goal := [sk.get_bone_global_pose(int(bone["foot_l"])).origin, sk.get_bone_global_pose(int(bone["foot_r"])).origin]
	var shift := 0.034 * clampf(sin(time * 0.23) * 3.0, -1.0, 1.0)      # now one leg, now the other
	var par := sk.get_bone_global_pose(sk.get_bone_parent(pelvis)).basis.inverse()
	cur_p += par * Vector3(shift, -0.006, 0.0) * w
	sk.set_bone_pose_position(pelvis, cur_p)
	_turn_global(pelvis, Quaternion(Vector3.BACK, shift * 1.5 * w))
	_turn_global(int(bone["spine_01"]), Quaternion(Vector3.BACK, -shift * 2.4 * w) * Quaternion(Vector3.RIGHT, -0.05 * w))
	_turn_global(int(bone["spine_03"]), Quaternion(Vector3.RIGHT, -0.10 * w))
	_turn_global(int(bone["neck_01"]), Quaternion(Vector3.BACK, shift * 0.9 * w) * Quaternion(Vector3.RIGHT, 0.03 * w))
	for s in 2:
		_ik("thigh", "calf", "foot", "l" if s == 0 else "r", goal[s])
		var side := "l" if s == 0 else "r"
		var a := int(bone["upperarm_" + side])
		var b := int(bone["lowerarm_" + side])
		var d := (sk.get_bone_global_pose(b).origin - sk.get_bone_global_pose(a).origin).normalized()
		var lim := 0.27 if s == 0 else 0.25
		if absf(d.x) > lim:
			var t := Vector3(signf(d.x) * lim, d.y, clampf(d.z, -0.16, 0.10)).normalized()
			_turn_global(a, Quaternion.IDENTITY.slerp(Quaternion(d, t), w * 0.9))

func _on_top(delta: float, at_ease: bool) -> void:
	_posture(delta)
	if absf(ward) > 0.002 or absf(ward_v) > 0.01:
		ward_v += (-ward * 260.0 - ward_v * 21.0) * minf(delta, 0.03)
		ward = clampf(ward + ward_v * minf(delta, 0.03), -0.12, 0.42)
		_turn_global(int(bone["spine_01"]), Quaternion(Vector3.RIGHT, -ward * 0.75) * Quaternion(Vector3.UP, ward * 0.5 * ward_side))
		_turn_global(int(bone["spine_03"]), Quaternion(Vector3.RIGHT, -ward * 0.45))
		_turn_global(int(bone["upperarm_r"]), Quaternion(Vector3.RIGHT, -ward * 0.8))
		_turn_global(int(bone["head"]), Quaternion(Vector3.RIGHT, ward * 0.9))
	upright = move_toward(upright, clampf(speed / 4.0, 0.0, 1.0) if backing and speed > 0.4 else 0.0, delta * 5.0)
	if upright > 0.0 and at_ease:      # the run played backwards leans the wrong way: he gives ground standing tall
		_turn_global(int(bone["spine_01"]), Quaternion(Vector3.RIGHT, -0.34 * upright))
		_turn_global(int(bone["spine_03"]), Quaternion(Vector3.RIGHT, -0.14 * upright))
		_turn_global(int(bone["head"]), Quaternion(Vector3.RIGHT, 0.3 * upright))
	if at_ease and not backing and speed > 2.4:      # running he carries his chest up, head level, not folded at the waist
		var up := smoothstep(2.4, 5.0, speed) * lerpf(0.10, 0.2, smoothstep(6.0, 9.0, speed))
		_turn_global(int(bone["spine_01"]), Quaternion(Vector3.RIGHT, -up))
		_turn_global(int(bone["neck_01"]), Quaternion(Vector3.RIGHT, -up * 0.5))
	# Lean into starts, stops and turns.
	if absf(lean.x) + absf(lean.y) > 0.004:
		_turn_global(int(bone["spine_01"]), Quaternion(Vector3.RIGHT, lean.x) * Quaternion(Vector3.BACK, lean.y))
	# A blow folds him away from where it came from, on top of the clip.
	var c0 = g.combat
	if c0 != null and String(c0.act_name) in ["flinch", "reel"]:
		var u := float(c0.act_t) / float(c0.act_def["dur"])
		var bell := sin(PI * pow(clampf(u, 0.0, 1.0), 0.45)) * (0.3 if String(c0.act_name) == "flinch" else 0.38)
		var fd := Vector3(-c0.fig_dir.x, 0.0, -c0.fig_dir.z)
		_turn_global(int(bone["spine_01"]), Quaternion(Vector3.UP.cross(fd).normalized(), bell * 0.7))
		_turn_global(int(bone["spine_03"]), Quaternion(Vector3.UP.cross(fd).normalized(), bell * 0.6))
	# Blade low and ahead when he only carries it.
	if at_ease and key != "guard" and fade_t > 0.0 and stow <= 0.0:
		var gi := int(bone["grip_r"])
		var dir := sk.get_bone_global_pose(gi).basis.y.normalized()
		var want := Vector3(-0.22, -0.62, 0.75).normalized().slerp(Vector3(0.12, 0.22, 0.95).normalized(), ready_w * (1.0 - smoothstep(2.0, 5.0, speed)))
		var q := Quaternion(dir, want)
		var an := q.get_angle()
		if an > 0.02:
			var w := minf(1.0, 0.95 / an) * smoothstep(0.0, 1.0, clampf(fade_t / 0.25, 0.0, 1.0))
			_turn_global(int(bone["lowerarm_r"]), Quaternion.IDENTITY.slerp(q, w * 0.35))
			dir = sk.get_bone_global_pose(gi).basis.y.normalized()
			_turn_global(int(bone["hand_r"]), Quaternion.IDENTITY.slerp(Quaternion(dir, want), w * 0.8))
	# Eyes and head go to the foe he is locked on, or a little into the turn.
	var to := Vector2.ZERO
	var c = g.combat
	if at_ease and c != null and c.lock_target != null and c.lock_target.alive():
		var hp := sk.global_transform * sk.get_bone_global_pose(int(bone["head"])).origin
		var d: Vector3 = sk.global_basis.orthonormalized().inverse() * (c.lock_target.node().global_position + Vector3.UP * 1.2 - hp)
		to = Vector2(clampf(atan2(d.x, d.z), -1.0, 1.0), clampf(-atan2(d.y, Vector2(d.x, d.z).length()), -0.4, 0.4))
	elif at_ease and speed < 0.3:
		to = Vector2(0.28 * sin(time * 0.37) * maxf(0.0, sin(time * 0.21)), -0.06)      # he keeps an eye on the place
	look = look.lerp(to, 1.0 - exp(-delta * 6.0))
	if look.length() > 0.01:
		for n in ["neck_01", "head"]:
			_turn_global(int(bone[n]), Quaternion(Vector3.UP, look.x * 0.5) * Quaternion(Vector3.RIGHT, look.y * 0.5))

# ---------------------------------------------------------------------------------------------- feet
func _feet(delta: float) -> void:
	var pl := g.player as CharacterBody3D
	var on := pl.is_on_floor() and speed < 0.6 and key in ["", "guard", "charge", "cast", "gesture"]
	foot_w = move_toward(foot_w, 1.0 if on else 0.0, delta * 6.0)
	if foot_w <= 0.0:
		hip_sink = 0.0
		return
	var space := pl.get_world_3d().direct_space_state
	var gt := sk.global_transform
	var floor_y := gt.origin.y
	var sink := 0.0
	for s in 2:
		var f := gt * sk.get_bone_global_pose(int(bone["foot_l" if s == 0 else "foot_r"])).origin
		var q := PhysicsRayQueryParameters3D.create(Vector3(f.x, floor_y + 0.45, f.z), Vector3(f.x, floor_y - 0.4, f.z), pl.collision_mask, [pl.get_rid()])
		var h := space.intersect_ray(q)
		var o := clampf(float((h["position"] as Vector3).y) - floor_y, -0.3, 0.3) if not h.is_empty() else 0.0
		foot_off[s] = lerpf(foot_off[s], o, 1.0 - exp(-delta * 14.0))
		sink = minf(sink, foot_off[s])
	hip_sink = sink * foot_w
	if absf(foot_off[0]) + absf(foot_off[1]) < 0.01:
		return
	var goal := [Vector3.ZERO, Vector3.ZERO]
	for s in 2:
		goal[s] = sk.get_bone_global_pose(int(bone["foot_l" if s == 0 else "foot_r"])).origin + Vector3.UP * foot_off[s] * foot_w
	var par := sk.get_bone_global_pose(sk.get_bone_parent(pelvis)).basis.inverse()
	sk.set_bone_pose_position(pelvis, cur_p + par * Vector3.UP * hip_sink)
	for s in 2:
		_ik("thigh", "calf", "foot", "l" if s == 0 else "r", goal[s])

func _ik(a: String, b: String, c: String, side: String, goal: Vector3, hint: Vector3 = Vector3.ZERO) -> void:
	var ia := int(bone[a + "_" + side])
	var ib := int(bone[b + "_" + side])
	var ic := int(bone[c + "_" + side])
	var foot := sk.get_bone_global_pose(ic).basis.orthonormalized().get_rotation_quaternion()
	var pa := sk.get_bone_global_pose(ia).origin
	var pb := sk.get_bone_global_pose(ib).origin
	var pc := sk.get_bone_global_pose(ic).origin
	var l1 := pa.distance_to(pb)
	var l2 := pb.distance_to(pc)
	var d := clampf(pa.distance_to(goal), absf(l1 - l2) + 0.01, l1 + l2 - 0.002)
	var dir := (goal - pa).normalized()
	var pole := pb - pa if hint == Vector3.ZERO else hint
	pole = pole - dir * pole.dot(dir)
	pole = pole.normalized() if pole.length() > 0.005 else Vector3.BACK
	var x := (l1 * l1 - l2 * l2 + d * d) / (2.0 * d)
	var knee := pa + dir * x + pole * sqrt(maxf(l1 * l1 - x * x, 0.0))
	_turn_global(ia, Quaternion((pb - pa).normalized(), (knee - pa).normalized()))
	pb = sk.get_bone_global_pose(ib).origin
	pc = sk.get_bone_global_pose(ic).origin
	_turn_global(ib, Quaternion((pc - pb).normalized(), (goal - pb).normalized()))
	var par := sk.get_bone_global_pose(ib).basis.orthonormalized().get_rotation_quaternion()
	sk.set_bone_pose_rotation(ic, (par.inverse() * foot).normalized())

# ---------------------------------------------------------------------------------------------- face
func _face(delta: float) -> void:
	blink_t -= delta
	if blink_t < -0.16:
		blink_t = randf_range(1.6, 5.2)
	var bl := clampf(1.0 - absf(blink_t + 0.08) / 0.08, 0.0, 1.0) if blink_t < 0.0 else 0.0
	if bool(g.player_dead):
		bl = clampf((dead_t - 0.9) * 2.0, 0.0, 1.0)
	effort = move_toward(effort, 0.0, delta * 4.0)
	pain = move_toward(pain, 0.0, delta * 2.6)
	# In talk his mouth moves while his own line is being written; the rest is in the brow.
	var ui = g.dialogue_ui
	var on: bool = ui != null and bool(ui.active)
	Speech.tick(g)
	var mine := Speech.who == "kael"
	talk = Speech.open if mine else lerpf(talk, 0.0, 1.0 - exp(-delta * 18.0))
	var hard: bool = on and String(ui._name.text) in ["Vey"]
	grief = lerpf(grief, 0.55 if on and not hard else 0.22 * calm, 1.0 - exp(-delta * 2.5))
	stern = lerpf(stern, maxf(0.9 if hard else 0.0, maxf(ready_w * 0.75, smoothstep(0.5, 0.95, rot) * 0.6)), 1.0 - exp(-delta * 3.0))
	_eyes(delta)
	for m in faces:
		_shape(m, "talk", talk * 0.8)
		_shape(m, "grief", grief * (1.0 - bl) * (1.0 - pain))
		_shape(m, "stern", stern * (1.0 - bl) * (1.0 - maxf(effort, pain)))
		_shape(m, "blink", bl)
		_shape(m, "effort", maxf(effort, ready_w * 0.22) * (1.0 - bl))
		_shape(m, "pain", pain * 0.8)
		for n in mask:
			_shape(m, n, float(mask[n]) if n != "talk" or not mine else Speech.open * 0.75)

## His eyes go to whoever he is with, and are never quite still.
var gaze := Vector2.ZERO           # to his left, up
var _hop := Vector2.ZERO
var _hop_t := 0.0
var _with := Vector3.INF
func _eyes(delta: float) -> void:
	if eyes == null or "--old-faces" in OS.get_cmdline_user_args():
		return
	_hop_t -= delta
	if _hop_t <= 0.0:
		_hop_t = randf_range(0.6, 2.6)
		_hop = Vector2(randf_range(-1, 1), randf_range(-0.5, 0.7)) * 0.07
	var met: bool = g.dialogue_ui != null and bool(g.dialogue_ui.active) or g.cinematic != null and bool(g.cinematic.active)
	if not met:
		_with = Vector3.INF
	elif Speech.at != Vector3.INF:
		_with = Speech.at
	var want := _hop
	if _with != Vector3.INF:
		var i := int(bone["head"])
		var p := sk.global_transform * sk.get_bone_global_pose(i)
		var turn := (p.basis * sk.get_bone_global_rest(i).basis.inverse()).orthonormalized()
		var d := turn.inverse() * (_with - p.origin)
		var a := Vector2(atan2(d.x, d.z), atan2(d.y, Vector2(d.x, d.z).length()))
		if absf(a.x) < 1.3:
			want = a + _hop * 0.4
	want = Vector2(clampf(want.x, -0.28, 0.28), clampf(want.y, -0.16, 0.18))
	gaze = gaze.lerp(want, 1.0 - exp(-delta * 24.0))
	eyes.uv1_offset = Vector3(-gaze.x * 0.255, gaze.y * 0.255, 0)

func _shape(m: MeshInstance3D, n: String, w: float) -> void:
	var i := m.find_blend_shape_by_name(n)
	if i >= 0:
		m.set_blend_shape_value(i, w)

# ---------------------------------------------------------------------------------------------- cape
const COLS := ["l", "c", "r"]
var cape_bone := PackedByteArray()
var cape_id: Array = []            # [column][k] bone index
var cape_len: Array = []
var pts: Array = []                # [column] -> 6 world points
var old: Array = []
var cape_live := false
var chest_back := Vector3.ZERO
var upright := 0.0
var cape_at := Vector3.ZERO

func _cape_setup() -> void:
	tmp3.assign(rest_q)
	cape_bone.resize(nb)
	cape_bone.fill(0)
	chest_back = sk.get_bone_global_rest(int(bone["spine_03"])).basis.orthonormalized().inverse() * Vector3.FORWARD
	for c in COLS:
		var ids: Array = []
		var lens: Array = []
		for k in 5:
			var i := int(bone["cape_%s_%d" % [c, k + 1]])
			cape_bone[i] = 1
			ids.append(i)
		for k in 5:
			var a := sk.get_bone_global_rest(ids[k]).origin
			lens.append(sk.get_bone_global_rest(ids[k + 1]).origin.distance_to(a) if k < 4 else lens[3])
		cape_id.append(ids)
		cape_len.append(lens)
		pts.append(PackedVector3Array([Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]))
		old.append(PackedVector3Array(pts[-1]))

func _bp(n: String) -> Vector3:
	return sk.global_transform * sk.get_bone_global_pose(int(bone[n])).origin

func _cape(delta: float) -> void:
	delta = minf(delta, 0.034)
	var gt := sk.global_transform
	var chest := gt * sk.get_bone_global_pose(int(bone["spine_03"]))
	var rest := gt.basis.orthonormalized()
	var back := -rest.z
	# Hang line: straight down from the shoulders, a little off the back.
	for c in 3:
		var a := chest * sk.get_bone_rest(cape_id[c][0]).origin
		if not cape_live or (pts[c] as PackedVector3Array)[0].distance_to(a) > 2.5:
			pts[c][0] = a
			for k in 5:
				pts[c][k + 1] = pts[c][k] + (Vector3.DOWN + back * 0.12).normalized() * float(cape_len[c][k])
			old[c] = PackedVector3Array(pts[c])
	cape_live = true
	var gust := 0.7 + 0.5 * sin(time * 0.9) + 0.35 * sin(time * 2.3 + 1.0)
	blast *= exp(-delta * 3.2)
	var wind := Vector3(0.55, 0.05, 0.35) * gust + blast * (0.85 + 0.35 * sin(time * 19.0))
	# The back is a sheet the cloth lies on: it is only ever pushed off it, never up or round it.
	var hip := _bp("pelvis")
	var spine := (_bp("neck_01") - hip).normalized()
	var off := (chest.basis.orthonormalized() * chest_back)
	off = (off - spine * off.dot(spine)).normalized()
	var side := spine.cross(off)
	var caps := [[_bp("thigh_l"), _bp("calf_l"), 0.125], [_bp("thigh_r"), _bp("calf_r"), 0.125], [_bp("calf_l"), _bp("foot_l"), 0.095], [_bp("calf_r"), _bp("foot_r"), 0.095]]
	if scab != null:      # the cloth lies over the scabbard
		var sg := scab.global_transform
		caps.append([sg * Vector3(0, 0, -0.35), sg * Vector3(0, 0, -1.0), 0.075])
	var ground := gt.origin.y + 0.03 if (g.player as CharacterBody3D).is_on_floor() else -1e9
	# Walking backwards his body shields the cloth from the wind: it goes with him, not over his head.
	var carry := back * maxf(0.0, (gt.origin - cape_at).dot(back))
	cape_at = gt.origin
	var press := Vector3.ZERO
	if carry.length() < 1.0:
		press = back * minf(9.0, carry.length() / delta * 2.0)
		for c in 3:
			for k in range(1, 6):
				pts[c][k] += carry
				old[c][k] += carry
	var h := delta * 0.5
	# Position based cloth. Links pull both ends alike and a push out of the body adds no speed: that is
	# what keeps it from whipping itself up.
	for step in 2:
		for c in 3:
			var P: PackedVector3Array = pts[c]
			var O: PackedVector3Array = old[c]
			P[0] = chest * sk.get_bone_rest(cape_id[c][0]).origin
			for k in range(1, 6):
				var vel := ((P[k] - O[k]) * pow(0.09, h)).limit_length(11.0 * h)
				O[k] = P[k]
				P[k] += vel + (Vector3.DOWN * 9.8 + press + (wind + back * 0.6) * (0.5 + 0.25 * k) + rest.x * 0.5 * sin(time * 3.1 + k * 0.9 + c * 1.7)) * h * h
			pts[c] = P
			old[c] = O
		for it in 4:
			for c in 3:
				var P: PackedVector3Array = pts[c]
				var O: PackedVector3Array = old[c]
				var M: PackedVector3Array = pts[1]
				for k in range(1, 6):
					var d := P[k] - P[k - 1]
					var e := d.normalized() * (d.length() - float(cape_len[c][k - 1]))
					if k == 1:
						P[k] -= e
					else:
						P[k] -= e * 0.5
						P[k - 1] += e * 0.5
					if c != 1:      # the cloth between the columns neither tears nor folds up
						var w := P[k] - M[k]
						var r := 0.155 + 0.022 * k
						var want := clampf(w.length(), r * 0.75, r * 1.1)
						var x := w.normalized() * (w.length() - want)
						P[k] -= x * 0.6
						M[k] += x * 0.3
						var sg := 1.0 if c == 0 else -1.0      # left stays left of the middle, however fast he turned
						var lat := (P[k] - M[k]).dot(rest.x) * sg
						if lat < r * 0.55:
							var fix := rest.x * sg * (r * 0.55 - lat)
							P[k] += fix * 0.5
							O[k] += fix * 0.5
					var p0 := P[k]
					var o1 := P[k] - hip
					var up := o1.dot(spine)
					if up > -0.12:
						var bulge := lerpf(0.215, 0.19, clampf(up / 0.45, 0.0, 1.0)) * sqrt(maxf(0.0, 1.0 - pow(o1.dot(side) / 0.42, 4.0)))
						var dd := o1.dot(off)
						if dd < bulge:
							P[k] += off * (bulge - dd)
					for q in caps:
						var s: Vector3 = Geometry3D.get_closest_point_to_segment(P[k], q[0], q[1])
						var o := P[k] - s
						var r := float(q[2])
						if o.length() < r:      # out behind the leg, never round its front
							var b := o.dot(back)
							var rim := o - back * b
							P[k] += back * (sqrt(maxf(0.0, r * r - rim.length_squared())) - b)
					P[k].y = maxf(P[k].y, ground)
					O[k] += P[k] - p0
				pts[c] = P
				old[c] = O
				if c != 1:
					pts[1] = M
	var inv := gt.affine_inverse()
	for c in 3:
		for k in 5:
			var i := int(cape_id[c][k])
			var par := sk.get_bone_global_pose(sk.get_bone_parent(i)).basis.orthonormalized()
			var cf := par * Basis(rest_q[i])
			var want: Vector3 = (inv.basis * (pts[c][k + 1] - pts[c][k])).normalized()
			var q := Quaternion(cf.y.normalized(), want)
			sk.set_bone_pose_rotation(i, (par.inverse() * Basis(q) * cf).get_rotation_quaternion())
