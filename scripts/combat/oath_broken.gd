extends "res://scripts/combat/boss_scene.gd"
## The Oath-Broken, in his Rest under the Archive. He swore seven vows; seven candles still burn for them.
## His fight is a sword duel in a small room, close and quick, and what makes it his is the echo:
## a vow broken is a thing done twice, so his own shade throws each blow again a beat later from where he stood.
##  I   The Sworn (to 62%): shield up. Cutting at a raised guard is answered at once; a heavy blow or a parry opens it.
##  II  The Forsworn (to 30%): he drops his guard for good, leaps, and the echo begins.
##  III The Unforgiven: the candles are out. He goes into the dark and comes back behind Kael; the echo is quicker.
## At the end he kneels and has to be released by hand.
## Every candle that goes out takes one vow with it.

const Lent := preload("res://scripts/combat/lent_moves.gd")
const HUE := Color(0.72, 0.42, 1.0)
const ROOM := Vector3(-38.5, -22.0, 5.0)
const HALF_ROOM := Vector2(9.0, 10.6)
const VOWS := ["To keep the door.", "To speak no name.", "To ask for nothing.", "To strike no brother.", "To carry the light.", "To stay until I am told.", "To be forgiven."]

var candles: Array = []        # {"root", "flame", "light"}
var lit := 7
var echo: Node3D
var echo_ap: AnimationPlayer
var echo_mat: ShaderMaterial
var echo_at := {}              # the blow still to be repeated: {"a", "pos", "face", "wait", "t", "done", "speed"}
var leap := 0.0
var guard_cd := 3.0
var gone := 0.0
var doomed := false
var ending := false
var chain: Array = []
var echoes := 0
var force_echo := false     # tests
var ripostes := 0
var hall: OmniLight3D
var graves: Array = []         # {"pos", "r", "left"}

func hazards() -> Array: return graves

static var _met := false       # the long entrance is for the first meeting only

func model_path() -> String: return preload("res://scripts/character/cast_look.gd").fourth("res://assets/characters/cast/oathbroken.glb")      # `--cast3`: the one before
func model_scale() -> float: return 1.0
func radius() -> float: return 0.62
func voice() -> String: return "oath"
func butt() -> float: return 0.12
func flesh() -> Array:
	return [["thigh.L", "shin.L", 0.13], ["thigh.R", "shin.R", 0.13], ["shin.L", "foot.L", 0.10], ["shin.R", "foot.R", 0.10], ["hips", "chest", 0.22], ["chest", "neck", 0.24], ["neck", "head", 0.15],
		["upper_arm.L", "forearm.L", 0.11], ["forearm.L", "hand.L", 0.09], ["upper_arm.R", "forearm.R", 0.11], ["forearm.R", "hand.R", 0.09]]
## The sword-and-shield school (local Mixamo set). Without it he fights with the moves he was first given.
var duelist := false
func weapon_hand() -> String: return "hand_r" if duelist else ""
func heft() -> float: return 1.15
func gaits() -> Dictionary:
	return {"idle": ["DxIdle", 0.0], "walk": ["DxWalk", 1.46], "back": ["DxBack", 1.1], "run": ["DxRun", 3.97], "left": ["DxS2", 1.06], "right": ["DxS1", 1.19]} if duelist else super.gaits()
func run_speed() -> float: return 4.6 if duelist else 0.0
func run_from() -> float: return 4.2
func near() -> float: return 2.7 if duelist else super.near()
func circles() -> bool: return duelist
func loops() -> Array: return ["DxIdle", "DxWalk", "DxBack", "DxRun", "DxS1", "DxS2", "DxWard", "Guard", "Step"]
func death_clip() -> String: return "DxDie" if duelist else "Death"
func flinch_clip(kind: String) -> String:
	return super.flinch_clip(kind) if not duelist else "DxHitB" if kind == "light" else "DxGut" if kind == "heavy" else "DxReel"
func walk_speed() -> float: return 2.0 if duelist and phase == 1 else 2.5 if phase == 1 else 3.1
func hold_chance() -> float: return ([0.18, 0.32, 0.42] if not duelist else [0.28, 0.4, 0.5])[phase - 1]
func phase_at() -> Array: return [0.62, 0.30]
func intro_clip() -> String: return "Rise"
func events() -> Dictionary:
	if duelist:
		return {      # source frame / 30, where the point of the blade is fastest
			"DxCut": [[0.52, "k_on"], [0.68, "k_off"]], "DxRise": [[0.72, "e_on"], [0.88, "e_off"]],
			"DxChain": [[0.58, "c1_on"], [0.76, "c1_off"], [1.15, "c2_on"], [1.32, "c2_off"], [2.32, "c3_on"], [2.52, "c3_off"]],
			"DxTurnKick": [[0.60, "b_on"], [0.78, "b_off"], [1.28, "p2_on"], [1.46, "p2_off"]],
			"DxStep": [[0.52, "p1_on"], [0.70, "p1_off"]], "DxLong": [[0.68, "cl_on"], [0.86, "cl_off"]],
			"DxKick": [[0.47, "f_on"], [0.62, "f_off"]], "DxLeap": [[1.08, "s_on"], [1.26, "s_off"]],
			"DxCast": [[1.70, "call"]], "Lunge": [[0.26, "l_on"], [0.44, "l_off"]]}
	return {      # measured: the moment the blade is fastest, a little either side
		"Cuts": [[0.50, "c1_on"], [0.66, "c1_off"], [1.00, "c2_on"], [1.14, "c2_off"], [1.53, "c3_on"], [1.68, "c3_off"]],
		"Cleave": [[0.79, "cl_on"], [0.93, "cl_off"]],
		"Pair": [[0.50, "p1_on"], [0.64, "p1_off"], [0.99, "p2_on"], [1.13, "p2_off"]],
		"Riposte": [[0.70, "r_on"], [0.84, "r_off"]],
		"Lunge": [[0.26, "l_on"], [0.44, "l_off"]],
		"Leap": [[0.97, "s_on"], [1.10, "s_off"]],
		"Bash": [[0.34, "b_on"], [0.56, "b_off"]],
		"Call": [[0.85, "call"]],
	}
func attacks() -> Array:
	if duelist:
		return [
			{"id": "cut", "clip": "DxCut", "min": 0.0, "max": 3.3, "weight": 1.2, "cool": 0.45, "speed": 1.2, "step": 1.4, "turn": 3.4,
				"strikes": [{"on": "k_on", "off": "k_off", "zone": [-0.3, 3.0, 1.6], "dmg": 15.0}]},
			{"id": "rise", "clip": "DxRise", "min": 0.0, "max": 3.3, "weight": 1.0, "cool": 0.5, "speed": 1.3, "step": 1.4, "turn": 3.2,
				"strikes": [{"on": "e_on", "off": "e_off", "zone": [-0.3, 3.1, 1.4], "dmg": 17.0}]},
			{"id": "step", "clip": "DxStep", "min": 2.4, "max": 5.2, "weight": 1.4, "cool": 0.5, "speed": 1.1, "step": 5.2, "turn": 3.4,
				"strikes": [{"on": "p1_on", "off": "p1_off", "zone": [-0.3, 3.0, 1.5], "dmg": 17.0}]},
			{"id": "long", "clip": "DxLong", "min": 0.0, "max": 4.2, "weight": 1.0, "cool": 0.8, "cd": 2.0, "step": 3.2, "turn": 2.8,
				"strikes": [{"on": "cl_on", "off": "cl_off", "zone": [-0.3, 3.2, 1.6], "dmg": 26.0, "heavy": true}]},
			{"id": "chain", "clip": "DxChain", "min": 0.0, "max": 3.6, "weight": 0.9, "cool": 1.0, "cd": 7.0, "speed": 1.22, "step": 1.6, "turn": 3.0,
				"strikes": [{"on": "c1_on", "off": "c1_off", "zone": [-0.3, 3.0, 1.7], "dmg": 13.0}, {"on": "c2_on", "off": "c2_off", "zone": [-0.3, 3.0, 1.7], "dmg": 13.0},
					{"on": "c3_on", "off": "c3_off", "zone": [-0.3, 3.1, 1.3], "dmg": 26.0, "heavy": true}]},
			{"id": "turn", "clip": "DxTurnKick", "min": 0.0, "max": 3.2, "weight": 0.8, "cool": 0.8, "cd": 6.0, "speed": 1.1, "step": 1.8, "turn": 2.8,
				"strikes": [{"on": "b_on", "off": "b_off", "zone": [-0.2, 2.0, 0.9], "dmg": 9.0, "part": "foot.R"}, {"on": "p2_on", "off": "p2_off", "zone": [-0.3, 3.1, 1.5], "dmg": 22.0, "heavy": true}]},
			{"id": "kick", "clip": "DxKick", "foot": true, "min": 0.0, "max": 2.4, "weight": 0.6, "cool": 0.25, "cd": 5.0, "speed": 1.15, "step": 1.8, "turn": 3.4,
				"strikes": [{"on": "f_on", "off": "f_off", "zone": [-0.2, 2.0, 0.8], "dmg": 10.0}]},
			{"id": "lunge", "clip": "Lunge", "min": 3.0, "max": 7.5, "weight": 1.0, "cool": 0.9, "cd": 6.0, "turn": 3.4, "speed": 0.42, "red": true,
				"strikes": [{"on": "l_on", "off": "l_off", "zone": [-0.2, 3.0, 0.8], "dmg": 28.0, "heavy": true, "red": true, "laid": true}]},
			{"id": "leap", "clip": "DxLeap", "min": 2.6, "max": 9.0, "weight": 1.2, "cool": 0.7, "cd": 6.0, "phase": 2, "turn": 2.0, "speed": 1.12,
				"strikes": [{"on": "s_on", "off": "s_off", "zone": [-0.6, 2.8, 1.7], "dmg": 30.0, "heavy": true, "red": true, "laid": true}]},
			{"id": "riposte", "clip": "DxRise", "min": 0.0, "max": 0.0, "weight": 0.0, "cool": 0.6, "step": 2.0, "turn": 4.0, "speed": 1.6,
				"strikes": [{"on": "e_on", "off": "e_off", "zone": [-0.3, 3.1, 1.6], "dmg": 20.0}]},
			{"id": "call", "clip": "DxCast", "min": 3.2, "max": 14.0, "weight": 0.8, "cool": 0.5, "cd": 11.0, "phase": 2, "turn": 2.0, "speed": 1.5, "strikes": []},
		]
	return [
		{"id": "cuts", "clip": "Cuts", "min": 0.0, "max": 3.6, "weight": 1.2, "cool": 1.0, "step": 1.7, "turn": 3.0,
			"strikes": [{"on": "c1_on", "off": "c1_off", "zone": [-0.3, 3.3, 1.8], "dmg": 15.0}, {"on": "c2_on", "off": "c2_off", "zone": [-0.3, 3.3, 1.8], "dmg": 15.0},
				{"on": "c3_on", "off": "c3_off", "zone": [-0.3, 3.5, 1.6], "dmg": 24.0, "heavy": true}]},
		{"id": "pair", "clip": "Pair", "min": 0.0, "max": 3.4, "weight": 1.0, "cool": 0.8, "step": 1.8, "turn": 3.0, "speed": 1.12,
			"strikes": [{"on": "p1_on", "off": "p1_off", "zone": [-0.3, 3.3, 1.8], "dmg": 15.0}, {"on": "p2_on", "off": "p2_off", "zone": [-0.3, 3.3, 1.8], "dmg": 18.0}]},
		{"id": "cleave", "clip": "Cleave", "min": 0.0, "max": 3.8, "weight": 0.9, "cool": 0.9, "step": 1.4, "turn": 2.6,
			"strikes": [{"on": "cl_on", "off": "cl_off", "zone": [-0.4, 3.6, 2.6], "dmg": 26.0, "heavy": true}]},
		{"id": "lunge", "clip": "Lunge", "min": 2.8, "max": 7.5, "weight": 1.4, "cool": 0.9, "cd": 4.0, "turn": 3.4, "speed": 0.42, "red": true,
			"strikes": [{"on": "l_on", "off": "l_off", "zone": [-0.2, 3.0, 0.8], "dmg": 28.0, "heavy": true, "red": true}]},
		{"id": "leap", "clip": "Leap", "min": 3.0, "max": 9.0, "weight": 1.3, "cool": 1.0, "cd": 5.0, "phase": 2, "turn": 2.0,
			"strikes": [{"on": "s_on", "off": "s_off", "zone": [-0.6, 2.8, 1.7], "dmg": 30.0, "heavy": true, "red": true}]},
		{"id": "riposte", "clip": "Riposte", "min": 0.0, "max": 0.0, "weight": 0.0, "cool": 0.8, "step": 2.0, "turn": 4.0, "speed": 1.5,
			"strikes": [{"on": "r_on", "off": "r_off", "zone": [-0.3, 3.5, 1.9], "dmg": 24.0, "heavy": true}]},
		{"id": "bash", "clip": "Bash", "min": 0.0, "max": 2.6, "weight": 0.7, "cool": 0.5, "cd": 5.0, "turn": 3.0, "step": 2.6, "speed": 0.75,
			"strikes": [{"on": "b_on", "off": "b_off", "zone": [-0.2, 2.5, 1.1], "dmg": 12.0}]},
		{"id": "call", "clip": "Call", "min": 3.5, "max": 14.0, "weight": 0.9, "cool": 0.6, "cd": 9.0, "phase": 2, "turn": 2.0, "strikes": []},
	]

const DX := ["DxIdle", "DxWalk", "DxBack", "DxRun", "DxS1", "DxS2", "DxCut", "DxRise", "DxChain", "DxTurnKick", "DxStep", "DxLong", "DxLeap", "DxKick", "DxCast", "DxHitB", "DxGut", "DxReel", "DxDie", "DxWard", "DxWardHit"]
const STANDS_FOR := {"cleave": "long", "bash": "kick", "pair": "cut", "cuts": "chain"}

func lend_moves() -> void:
	duelist = borrow("duelist.glb", DX)
	var miss: Array = Lent.lend(model, ap, Lent.CAPTAIN, {"Cuts": "Attack1", "Cleave": "Attack2", "Leap": "Leap", "Call": "Cast", "Guard": "Block", "Roar": "Special"})
	miss += Lent.lend(model, ap, Lent.KNIGHT, {"Pair": "Attack1", "Riposte": "Attack2"})
	miss += Lent.lend(model, ap, Lent.KAEL, {"Lunge": "Sword_Dash", "Bash": "Shield_Dash", "Kneel": "Fixing_Kneeling", "Rise": "Fixing_Kneeling", "Step": "Sword_Idle"})
	if not miss.is_empty():
		push_warning("oath-broken: moves missing " + str(miss))

func setup(game, visual: Node3D) -> bool:
	if not super.setup(game, visual) or ap == null:
		return false
	for c in ["Guard", "Step", "Walk", "Idle"]:
		if has_clip(c):
			ap.get_animation(c).loop_mode = Animation.LOOP_LINEAR
	if duelist:
		hit_scale *= 1.15      # a master: what he lands, he means
	_make_candles()
	_make_echo()
	g.combat.giant.g = g
	if feel:
		blen = (skel.global_transform * _drawn(_hand)).basis.get_scale().y * _tip.length() if _hand >= 0 else 1.0
		_cut_sword()
		state = "kneel" if duelist else "roar"
		t = 0.0
		face = Vector3(0, 0, 1)
		if duelist:
			_scrub("DxDie", 2.25, 0.0)
		return true
	state = "kneel"
	t = 0.0
	_play("Kneel", true, 1.0, 0.0)
	ap.seek(1.4, true)
	face = Vector3(0, 0, 1)
	var at := _feet_of_spawn()
	if not _met:
		_met = true
		g.combat.giant.shot(4.6, func(x: float): return at + Vector3(lerpf(2.6, 1.5, x), lerpf(0.7, 1.5, x), lerpf(4.4, 3.2, x)),
			func(x: float): return at + Vector3(0.0, lerpf(0.9, 1.75, smoothstep(0.35, 0.8, x)), 0.0), {"fov": 48.0, "in": 0.5, "out": 0.8})
		_say("Seven candles, for seven vows. He has kept none of them.")
	return true

func _feet_of_spawn() -> Vector3:
	var s: Vector3 = g.encounters[g.current_encounter]["spawn"]
	return s

func _make_candles() -> void:
	var wax := StandardMaterial3D.new()
	wax.albedo_color = Color("#d8c8a0")
	wax.roughness = 0.6
	for i in range(7):
		var an := PI * (0.12 + 0.76 * i / 6.0)      # an arc at the statue's feet, before his place of rest
		var p := ROOM + Vector3(cos(an) * 4.4, 0.02, -9.6 + sin(an) * 2.2)
		var root := Node3D.new()
		g.world_root.add_child(root)
		root.global_position = p
		var body := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = 0.05
		cy.bottom_radius = 0.07
		cy.height = 0.5 + 0.13 * ((i * 3) % 4)
		cy.radial_segments = 10
		body.mesh = cy
		body.material_override = wax
		body.position.y = cy.height * 0.5
		root.add_child(body)
		var fl := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.045
		sp.height = 0.2
		sp.radial_segments = 8
		sp.rings = 5
		fl.mesh = sp
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(2.4, 1.5, 0.6)
		fl.material_override = m
		fl.position.y = cy.height + 0.1
		fl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(fl)
		candles.append({"root": root, "flame": fl})
	hall = OmniLight3D.new()      # one lamp for the seven of them: it fails as they do
	hall.light_color = Color("#ffb060")
	hall.light_energy = 2.6
	hall.omni_range = 20.0
	hall.omni_attenuation = 0.7
	g.world_root.add_child(hall)
	hall.global_position = ROOM + Vector3(0.0, 4.6, -1.5)

func _make_echo() -> void:
	echo_mat = ShaderMaterial.new()
	echo_mat.shader = load("res://assets/shaders/ghost.gdshader")
	echo_mat.set_shader_parameter("core", Color(0.26, 0.10, 0.52))
	echo_mat.set_shader_parameter("rim", Color(0.5, 0.28, 0.72))
	echo_mat.set_shader_parameter("alpha", 0.0)
	echo = (load(ModelSwap.path_for("oathbroken", preload("res://scripts/character/cast_look.gd").newest("res://assets/characters/cast/oathbroken.glb"))) as PackedScene).instantiate() as Node3D
	g.world_root.add_child(echo)
	echo.visible = false
	for m in echo.find_children("*", "MeshInstance3D", true, false):
		(m as MeshInstance3D).material_override = echo_mat
		(m as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	echo_ap = echo.find_children("*", "AnimationPlayer", true, false)[0]
	Lent.lend(echo, echo_ap, Lent.CAPTAIN, {"Cuts": "Attack1", "Cleave": "Attack2", "Leap": "Leap"})
	Lent.lend(echo, echo_ap, Lent.KNIGHT, {"Pair": "Attack1", "Riposte": "Attack2"})
	Lent.lend(echo, echo_ap, Lent.KAEL, {"Lunge": "Sword_Dash"})
	if duelist:
		var ask := {}
		for c in ["DxCut", "DxRise", "DxChain", "DxTurnKick", "DxStep", "DxLong", "DxLeap", "DxKick"]:
			ask[c] = c
		Lent.lend(echo, echo_ap, "res://assets/characters/mixamo/duelist.glb", ask)
	taint = echo_mat.duplicate()
	taint.set_shader_parameter("alpha", 0.0)
	for m in model.find_children("*", "MeshInstance3D", true, false):
		if not feel:      # one light on him at a time: the edge that is about to strike (boss_base.gd)
			(m as MeshInstance3D).material_overlay = taint
		for s in (m as MeshInstance3D).get_surface_override_material_count():
			var mt := (m as MeshInstance3D).get_active_material(s) as BaseMaterial3D
			if duelist and mt != null and not mt.emission_enabled:      # the new body came with no light of its own; the warning needs one
				mt = mt.duplicate()
				mt.emission_enabled = true
				mt.emission = HUE
				mt.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
				var sword := String(m.name).to_lower().contains("weapon")
				mt.emission_texture = _cracks(26.0 if sword else 18.0)
				mt.emission_energy_multiplier = 9.0 if sword else 1.6
			if duelist and mt != null and mt.emission_enabled:
				mt = mt.duplicate()
				(m as MeshInstance3D).set_surface_override_material(s, mt)
				embers.append([mt, mt.emission_energy_multiplier])

## Fine broken lines, for his violet to show through.
static var _crack_tex := {}
static func _cracks(n: float) -> Texture2D:
	if _crack_tex.has(n):
		return _crack_tex[n]
	var f := FastNoiseLite.new()
	f.noise_type = FastNoiseLite.TYPE_CELLULAR
	f.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	f.cellular_jitter = 1.0
	f.frequency = n / 512.0
	f.domain_warp_enabled = true
	f.domain_warp_amplitude = 14.0
	f.domain_warp_frequency = 0.02
	f.seed = 7
	var im := f.get_image(1024, 1024, false, false, false)
	im.convert(Image.FORMAT_RGB8)
	var by := im.get_data()
	var often := PackedInt32Array()
	often.resize(256)
	for v in by:
		often[v] += 1
	var line := 1      # only the narrowest twentieth of it is a crack
	var sum := often[0]
	while line < 255 and sum + often[line] < by.size() / 20:
		sum += often[line]
		line += 1
	for i in by.size():
		by[i] = int(255.0 * clampf(1.0 - float(by[i]) / float(line), 0.0, 1.0))
	im = Image.create_from_data(1024, 1024, false, Image.FORMAT_RGB8, by)
	im.generate_mipmaps()
	_crack_tex[n] = ImageTexture.create_from_image(im)
	return _crack_tex[n]

## What is wrong with him shows on him: a violet light in the cracks, faint from the second phase, and full while he
## throws a blow that will come twice. Violet is only ever used for that. An honest blow leaves a line of steel.
var taint: ShaderMaterial
var corrupt := false
var embers: Array = []          # his own violet, banked until he needs it
var told := false
var glow := 0.0
func _tick_taint(delta: float) -> void:
	if taint == null:
		return
	var want: float = 0.0 if ending else 0.5 if state == "attack" and corrupt or state == "slip" else [0.0, 0.07, 0.15][phase - 1] * (0.7 + 0.3 * sin(Time.get_ticks_msec() * 0.006))
	glow = lerpf(glow, want, 1.0 - exp(-delta * 9.0))
	taint.set_shader_parameter("alpha", glow)
	for m in embers:
		(m[0] as BaseMaterial3D).emission_energy_multiplier = float(m[1]) * (0.18 + 0.10 * (phase - 1) + 2.6 * glow)
	if trail != null:
		trail.color = Color(HUE, 0.75) if corrupt else Color(0.95, 0.93, 0.88, 0.45)

func _worst() -> void:      # the overlay goes, so that the blood can be seen
	if taint != null:
		for m in model.find_children("*", "MeshInstance3D", true, false):
			if (m as MeshInstance3D).material_overlay == taint:
				(m as MeshInstance3D).material_overlay = null
		taint = null

# --- The echo ------------------------------------------------------------------------------------
func _tick_echo(delta: float) -> void:
	if echo_at.is_empty() or not is_instance_valid(echo):
		return
	var e := echo_at
	e["wait"] = float(e["wait"]) - delta
	if duelist and not echo.visible and float(e["wait"]) < float(e["warn"]):
		# It stands where he stood, sword already up, before it moves: where the blow will come from and which way.
		echo.visible = true
		echo.global_position = e["pos"]
		echo.rotation.y = atan2(-(e["face"] as Vector3).x, -(e["face"] as Vector3).z) + model.rotation.y
		echo_ap.play(String((e["a"] as Dictionary)["clip"]), 0.0, float(e["speed"]))
		echo_ap.seek(float(e["from"]), true)
		echo_ap.speed_scale = 0.0
		g.combat.sfx("parry", e["pos"], -14.0, 0.7)
	if float(e["wait"]) > 0.0:
		if echo.visible:
			echo_mat.set_shader_parameter("alpha", 0.45 * (1.0 - float(e["wait"]) / float(e["warn"])) + 0.1)
		return
	if duelist and echo_ap.speed_scale == 0.0:
		echo_ap.speed_scale = 1.0
		e["t"] = e["from"]
		if not feel:
			g.combat.fx.star((e["pos"] as Vector3) + Vector3.UP * 2.4, HUE, 1.5, 0.45)
	var at: Dictionary = e["a"]
	var sp: float = e["speed"]
	if not echo.visible:
		echo.visible = true
		echo.global_position = e["pos"]
		echo.rotation.y = atan2(-(e["face"] as Vector3).x, -(e["face"] as Vector3).z) + model.rotation.y
		echo_ap.play(String(at["clip"]), 0.0, sp)
		if not feel:
			g.combat.fx.star((e["pos"] as Vector3) + Vector3.UP * 2.4, HUE, 1.5, 0.45)
		g.combat.sfx("parry", e["pos"], -12.0, 0.8)
	e["t"] = float(e["t"]) + delta * sp
	var u: float = e["t"]
	var n: float = _clip_len(String(at["clip"]))
	echo_mat.set_shader_parameter("alpha", (0.75 if not feel else 0.5) * (1.0 if duelist else smoothstep(0.0, 0.18, u)) * (1.0 - smoothstep(n * 0.72, n * 0.95, u)))
	if String(at["id"]) in ["lunge", "leap"]:
		var going := smoothstep(0.24, 0.44, u) if at["id"] == "lunge" else smoothstep(_air()[0], _air()[1], u)
		echo.global_position = (e["pos"] as Vector3) + (e["face"] as Vector3) * float(e["reach"]) * going
	var sl: Array = at["strikes"]
	for i in range(sl.size()):
		var on := _event_time(String(at["clip"]), String(sl[i]["on"]))
		if u >= on and u <= on + 0.16 and not (e["done"] as Dictionary).has(i):
			var rel: Vector3 = g.player.global_position - echo.global_position
			rel.y = 0.0
			var f: Vector3 = e["face"]
			var z: Array = sl[i]["zone"]
			if rel.dot(f) >= float(z[0]) - 0.2 and rel.dot(f) <= float(z[1]) + 0.2 and absf(rel.dot(f.cross(Vector3.UP))) <= float(z[2]) + 0.1 and not g.player_dead:
				(e["done"] as Dictionary)[i] = true
				var res: String = g.boss_blow(float(sl[i]["dmg"]) * 0.6 * hit_scale, f, {"ranged": true, "unblockable": bool(sl[i].get("red", false))})
				event_log.append(["echo:" + res, "strike", state, t])
				if res == "parried":        # his own broken vow, turned back on him
					g.combat.duel.add(24.0)
	if u >= n * 0.95:
		echo.visible = false
		echo_at = {}

func _air() -> Array: return [0.5, 1.06] if duelist else [0.45, 0.97]

func start(at: Dictionary) -> void:
	corrupt = false
	super.start(at)
	var id := String(at["id"])
	var sp := speed_mul * float(at.get("speed", 1.0))
	leap = 0.0
	if id in ["leap", "lunge"]:
		leap = clampf(_to_kael().length() - 1.5, 0.0, 7.5)
		if feel:      # where it comes down, laid once: it does not follow him
			if id == "leap":
				lay(_in_room(_feet() + face * (leap + 1.4)), 3.2, 3.2, true, lead())
			else:
				lay(_in_room(_feet() + face * (leap + 2.6) * 0.5), 1.3, leap + 2.6, true, lead(), false, atan2(-face.x, -face.z))
		elif id == "leap":
			g.combat.fx.danger_disc(_in_room(_feet() + face * (leap + 1.4)), 1.8, _event_time(String(at["clip"]), "s_on") / sp + held, true)
	if id == "riposte":
		ripostes += 1
	if phase >= 2 and echo_at.is_empty() and id in ["cuts", "pair", "cleave", "lunge", "leap", "riposte", "cut", "rise", "step", "long"] and (force_echo or randf() < ((0.6 if phase == 2 else 0.9) if not duelist else 0.5 if phase == 2 else 0.7)):
		echoes += 1
		echo_at = {"a": at, "pos": _feet(), "face": face, "wait": (1.05 if phase == 2 else 0.75) + held, "warn": 0.6, "from": 0.0 if at["strikes"].is_empty() else maxf(0.0, _event_time(String(at["clip"]), String(at["strikes"][0]["on"])) - (0.42 if id != "leap" else 0.6) * sp), "t": 0.0, "done": {}, "speed": sp, "reach": leap}
		corrupt = true
		if duelist:
			if not feel:
				g.combat.fx.star(_feet() + Vector3.UP * 2.5, HUE, 2.0, 0.5, g.enemy)
			if not told:
				told = true
				_say("His sword burns violet. That blow will come twice.")
	if duelist:
		if not chained:      # a phrase of the sword: never the same length twice running
			chain = [] if randf() > [0.62, 0.78, 0.88][phase - 1] or id == "call" else ([["rise"], ["long"], ["kick", "cut"], ["cut", "rise"], ["rise", "long"]] if phase == 1
				else [["rise", "long"], ["cut", "rise", "long"], ["kick", "lunge"], ["cut", "turn"], ["step", "kick"]] if phase == 2
				else [["cut", "rise", "long"], ["kick", "cut", "lunge"], ["rise", "turn", "long"], ["step", "rise", "kick", "long"], ["long", "leap"]]).pick_random().duplicate()
		feint = duelist and echo_at.is_empty() and id in ["cut", "rise", "long", "step"] and feint_cd <= 0.0 and randf() < [0.16, 0.24, 0.32][phase - 1]
		return
	chain = [] if randf() > [0.35, 0.6, 0.8][phase - 1] or id == "call" else ([["cleave"], ["bash"]] if phase == 1 else [["cleave"], ["pair"], ["lunge"], ["cleave", "pair"]]).pick_random().duplicate()

func on_event(ev: String) -> void:
	match ev:
		"b_on", "f_on":
			g.combat.sfx("swing_heavy", _pos(), -6.0, 1.3)
		"k_on", "e_on", "c1_on", "c2_on", "p1_on", "p2_on", "r_on":
			g.combat.sfx("swing_heavy", _pos(), -4.0, 1.05)
		"c3_on", "cl_on", "l_on":
			g.combat.sfx("swing_heavy", _pos(), 0.0, 0.85)
			g.combat.fx.burst("dust", _feet() + face * 1.4, face, 0.8)
		"s_on":
			var p := _feet() + face * 1.4
			if feel:
				g.combat.clash.upheave(p, 0.7, 4, Color("#8d8478"), 12.0, 0.6)
				for i in 4:
					g.combat.fx.burst("dust", p, Vector3(sin(i * 1.57), 0.3, cos(i * 1.57)), 1.2)
			else:
				g.combat.fx.ring(p, 2.8, Color(HUE, 0.8), 0.35)
				g.combat.fx.crack(p, 1.8, HUE)
			g.combat.fx.burst("stone", p + Vector3.UP * 0.2, Vector3.UP, 1.4)
			g.combat.sfx("slam", p, 0.0, 0.9)
			g.cam_shake = maxf(g.cam_shake, 0.5)
		"call":        # the names of the ones he let through come up out of the floor under Kael, three times
			for i in range(3):
				g.get_tree().create_timer(0.55 * i, false).timeout.connect(_grave)

func _grave() -> void:
	if dead or g.player_dead or g.boss_ctl != self:
		return
	var p: Vector3 = g.player.global_position + Vector3(g.player.velocity.x, 0.0, g.player.velocity.z) * 0.35
	p = _in_room(Vector3(p.x, ROOM.y, p.z))
	if feel:
		lay(p, 3.0, 3.0, true, 0.75)
	else:
		g.combat.fx.danger_disc(p, 1.5, 0.75, true)
	var mark := {"pos": p, "r": 1.6, "left": 0.75}
	graves.append(mark)
	g.get_tree().create_timer(0.75, false).timeout.connect(func():
		graves.erase(mark)
		if dead or g.boss_ctl != self:
			return
		if feel:
			g.combat.fx.shroud(p, 1.0, 0.45, Color(HUE, 0.5), 1.3)
			g.combat.fx.burst("shade", p + Vector3.UP * 0.3, Vector3.UP, 1.6)
			g.combat.fx.burst("stone", p + Vector3.UP * 0.1, Vector3.UP, 0.9)
		else:
			g.combat.fx.shroud(p, 1.4, 0.7, HUE, 2.2)
			g.combat.fx.flash(p + Vector3.UP, HUE, 3.0, 5.0)
		g.combat.sfx("severance", p, -5.0, 0.9)
		var rel: Vector3 = g.player.global_position - p
		if Vector2(rel.x, rel.z).length() < 1.6 and rel.y < 2.2:
			event_log.append(["grave:" + String(g.boss_blow(16.0 * hit_scale, rel, {"ranged": true, "unblockable": true})), "strike", state, t]))

func _in_room(p: Vector3) -> Vector3:
	if feel:
		return Vector3(clampf(p.x, ROOM.x - 7.0, ROOM.x + 7.0), ROOM.y, clampf(p.z, ROOM.z - 6.9, ROOM.z + HALF_ROOM.y))
	return Vector3(clampf(p.x, ROOM.x - HALF_ROOM.x, ROOM.x + HALF_ROOM.x), ROOM.y, clampf(p.z, ROOM.z - HALF_ROOM.y, ROOM.z + HALF_ROOM.y))

# --- Vows and phases -------------------------------------------------------------------------------
func _tick_candles(delta := 0.016) -> void:
	if feel and ending:      # they come alight again for his end, and go out behind him
		_gutter(delta)
		if is_instance_valid(hall):
			hall.light_energy = lerpf(hall.light_energy, 0.7 + 0.36 * lit, 0.10)
			hall.light_color = Color("#8f93c8").lerp(Color("#ffb060"), lit / 7.0)
		return
	var left := clampi(ceili((_hp() - 0.28) / 0.72 * 7.0), 0, 7) if not ending else 0
	while lit > left:
		lit -= 1
		var c: Dictionary = candles[lit]
		if is_instance_valid(c["flame"]):
			(c["flame"] as Node3D).visible = false
			g.combat.fx.burst("dust", (c["flame"] as Node3D).global_position, Vector3.UP, 0.5)
		g.show_toast("\"%s\"" % VOWS[6 - lit], Color("#c9a8ff"), 2.4)
	if is_instance_valid(hall):
		hall.light_energy = lerpf(hall.light_energy, 2.0 + 0.2 * lit, 0.04) * (0.985 + 0.015 * sin(Time.get_ticks_msec() * 0.011))
		hall.light_color = Color("#a99be0").lerp(Color("#ffb060"), lit / 7.0)
	for i in range(lit):
		var f: Node3D = candles[i]["flame"]
		if is_instance_valid(f):
			f.scale = Vector3.ONE * (0.9 + 0.18 * sin(Time.get_ticks_msec() * 0.013 + i * 2.1))

func on_phase(n: int) -> void:
	chain.clear()
	var o := _feet()
	var f := face
	if n == 2:
		speed_mul = 1.1
		_say("He stops guarding himself. What he does now, he has done before.")
	else:
		speed_mul = 1.2
		_say("The candles are out. You can hear him, and not where he is.")
	g.combat.giant.shot(1.9, func(x: float): return _in_room(o + f * lerpf(2.4, 1.6, x) + f.cross(Vector3.UP) * lerpf(2.6, 2.2, x)) + Vector3.UP * 1.2,
		func(_x: float): return o + Vector3.UP * 1.75, {"fov": 50.0, "in": 0.35, "out": 0.6})

# --- Sword against sword ---------------------------------------------------------------------------
## Cuts thrown at him while he is waiting are met by his blade, twice at the most: then the swords lock, or he answers.
## Two swings that cross meet in the air. A heavy blow, a parry, or the moment after his own attack gets through.
var parry_left := 0
## What he has seen Kael do. Two cuts running and he has the measure of the third; two heavy blows running and he is
## not there for the next. Changing the tune is what gets through, and so is an honest parry.
var cuts := 0
var weights := 0
var seen_t := 0.0              # since Kael last landed anything: he forgets
var feint := false             # this swing is a lie: it stops half way and becomes another
var feint_cd := 5.0
var seen_atk := ""
var log_mind := {"read": 0, "stepped off": 0, "feints": 0, "drinks": 0, "misses": 0}
var had_draughts := -1
var warned := false

func _reads() -> bool:
	if state == "attack":      # hacking at him while he draws back is no safer: the time to hit him is after the blow
		if a.is_empty() or open >= 0 or not struck.is_empty() or bool(a.get("red", false)) or (a["strikes"] as Array).is_empty() or ap.current_animation_position > _event_time(String(a["clip"]), String(a["strikes"][0]["on"])):
			return false
	return cuts >= (2 if phase < 3 else 1) and _light() and bare_t <= 0.0 and state in ["chase", "flinch", "recover", "attack"] and (state != "recover" or t > 0.0) and not doomed and face.dot(_to_kael().normalized()) > 0.2

func _mind(delta: float) -> void:
	feint_cd -= delta
	seen_t += delta
	if seen_t > 1.9:
		cuts = 0
		weights = 0
	var c = g.combat
	# The swing that was a lie: the shoulders go, the blade does not. The true one follows from the other side.
	if feint and state == "attack" and not a.is_empty() and held <= 0.0:
		var on := _event_time(String(a["clip"]), String(a["strikes"][0]["on"]))
		if open < 0 and ap.current_animation_position > on * 0.62:
			feint = false
			feint_cd = [7.0, 5.0, 3.6][phase - 1]
			log_mind["feints"] += 1
			var was := String(a["id"])
			_stop_attack()
			chained = true
			_named((["rise", "kick"] if was != "rise" else ["cut", "kick"]).pick_random())
			chained = false
			feint = false
			return
	# He drinks: he is made to pay for it.
	var have: int = GameState.item_count("consumable.ember_draught")
	if have < had_draughts and state in ["chase", "recover"] and not doomed:
		log_mind["drinks"] += 1
		had_draughts = have
		_answer()
		return
	had_draughts = have
	# A new swing begins. A heavy one he has already met twice, he steps off; one thrown at the air, he walks through.
	var now_atk := String(c.atk)
	if now_atk != seen_atk:
		seen_atk = now_atk
		if now_atk == "" or now_atk.begins_with("exec") or state != "chase" or doomed or bare_t > 0.0:
			return
		var d := _to_kael().length()
		if String(c.atk_def.get("str", "")) == "heavy" and d < 4.2 and weights >= 2 and slip_cd <= 0.6:
			weights = 0
			log_mind["stepped off"] += 1
			_slip()
		elif d > 3.6 and d < 7.0 and cooldown > 0.1 and randf() < 0.55:
			log_mind["misses"] += 1
			_answer()

## Straight in, on whatever has just been left open.
func _answer() -> void:
	_named("lunge" if _to_kael().length() > 3.4 and float(cds.get("lunge", 0.0)) <= 0.0 else "step" if _to_kael().length() > 2.6 else "rise")

func _slip() -> void:
	slip_cd = 4.5
	var r := face.cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
	if absf(_in_room(_feet() + r * 2.0).distance_to(_feet()) - 2.0) > 0.7:
		r = -r
	state = "slip"
	t = 0.0
	slip_v = r * 9.5 - face * 2.0
	_play("DxS1" if r.dot(face.cross(Vector3.UP)) > 0.0 else "DxS2", true, 2.2, 0.06)

var crossed := 0               # for the record: swings that met in the air
var met := 0                   # and cuts he turned aside
var bare_t := 0.0              # his sword is out of the way
func star_size() -> float: return 0.5 if duelist else 1.0
func _light() -> bool: return String(g.combat.atk_def.get("str", "")) == "light"
func _parries() -> bool:
	if duelist and _reads():
		return true
	return duelist and state == "chase" and parry_left > 0 and not doomed and _light() and face.dot(_to_kael().normalized()) > 0.3
func _crosses() -> bool:
	if not duelist or state != "attack" or doomed or a.is_empty() or face.dot(_to_kael().normalized()) < 0.4:
		return false
	var sl: Array = a.get("strikes", [])
	var i := open if open >= 0 else struck.size()
	if i >= sl.size() or struck.has(i) or bool((sl[i] as Dictionary).get("red", false)) or String(a["id"]) == "kick":
		return false
	return open >= 0 or _near_strike(0.13)

func _ring_out(big: bool) -> void:
	var p: Vector3 = (_pos() + g.player.global_position) * 0.5 + Vector3.UP * 0.45
	var d := -face
	if feel:
		p = _meet_cut(big)
		if big:
			knocked(0.5)
	g.combat.fx.burst("metal", p, d.cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0) + Vector3.UP * 0.6, 1.7 if big else 0.9)
	if big and not feel:
		g.combat.fx.slash_flare(p, randf_range(20.0, 70.0), 1.1, Color(1.0, 0.86, 0.6))
	g.combat.sfx("parry", p, 2.0 if big else -1.0, randf_range(0.85, 1.05))
	g.combat.hitstop(0.09 if big else 0.05)
	g.cam_shake = maxf(g.cam_shake, 0.22 if big else 0.1)

func _bind() -> bool:      # hilt to hilt
	if (meets.is_empty() and not feel) or not g.combat.clash.can_lock(self, true):
		return false
	if feel:
		g.combat.clash.lock(self)
		return true
	meet = meets.values().pick_random()
	_stop_attack()
	chain.clear()
	state = "lock"
	t = 0.0
	_play(String(meet["clip"]), true, 1.0, 0.1)
	g.combat.clash.lock(self)
	return true

func pried(dir: Vector3) -> void:
	if not duelist:
		super.pried(dir)
		return
	_stop_attack()
	bare_t = 1.7
	state = "flinch"
	t = 0.0
	flinch_len = 1.6
	flinch_v = dir * 5.0
	hurt_cd = 1.7
	_play("DxReel", true, 1.0, 0.08)
	g.combat.fx.burst("flesh", _pos() + Vector3.UP * 0.5, dir, 2.2)

## Kael with his back to the wall: he is given a step of room, and the fight goes back to the middle of the floor.
func _stay_in() -> void:      # nothing may put him through a wall
	var p := _feet()
	var q := _in_room(p)
	if feel:      # nor into the altar: its foot is his wall
		q.z = maxf(q.z, ROOM.z - 6.9)
		q.x = clampf(q.x, ROOM.x - 7.0, ROOM.x + 7.0)
	if Vector2(p.x - q.x, p.z - q.z).length() > (1.4 if not feel else 0.02) or p.y < ROOM.y - 1.0 or p.y > ROOM.y + 9.0:
		g.enemy.global_position = q + Vector3.UP * (HALF + 0.05) if not feel or p.y < ROOM.y - 1.0 or p.y > ROOM.y + 9.0 else Vector3(q.x, g.enemy.global_position.y, q.z)
		g.enemy.velocity = Vector3.ZERO
		fly = Vector3.ZERO
var room_t := 0.0
var room_cd := 0.0
func _cornered() -> bool:
	var k: Vector3 = g.player.global_position - ROOM
	return absf(k.x) > HALF_ROOM.x - 1.2 or absf(k.z) > HALF_ROOM.y - 1.2
func _stride(d: float, delta: float) -> void:
	if duelist and room_t > 0.0 and d < 5.0:
		room_t -= delta
		cooldown = maxf(cooldown, 0.12)
		var to := (ROOM - _feet()) * Vector3(1, 0, 1)
		if to.length() > 0.5:
			_walk_clip("back", 2.4)
			_move(to.normalized() * 2.9, delta)
			return
		room_t = 0.0
	super._stride(d, delta)

func damage_scale() -> float:
	if state == "fetch":
		return 1.3
	if _parries():
		return 0.1
	if _crosses():
		return 0.25
	if bare_t > 0.0 and state == "flinch":
		return 1.35
	if state == "guard":
		return 0.15
	if state in ["kneel", "gone"]:
		return 0.0 if state == "gone" else 0.3
	return super.damage_scale()

func on_strike(info: Dictionary) -> void:
	var heavy := String(info.get("str", "")) == "heavy"
	if _parries():
		var knew := _reads()
		seen_t = 0.0
		cuts += 1
		met += 1
		if knew:      # he was waiting for that one
			cuts = 0
			log_mind["read"] += 1
			_ring_out(true)
			g.push_vel += face * 3.0
			g.combat._end_attack()      # his cut is thrown back: his hands are free to answer what follows
			g.combat.buffered = ""
			if not warned:
				warned = true
				_say("He has the measure of that cut. Change it.")
			if randf() < 0.45 and _bind():
				return
			_stop_attack()
			echo_at = {}
			echo.visible = false
			_named("riposte")
			return
		parry_left -= 1
		_ring_out(false)
		if parry_left <= 0:
			if randf() < 0.6 and _bind():
				return
			_named(["cut", "rise"].pick_random())
			return
		shaken = 0.32
		hurt_cd = maxf(hurt_cd, 0.3)
		_play("DxWardHit", true, 2.0, 0.05)
		return
	if _crosses():
		crossed += 1
		var last_one: bool = (open if open >= 0 else struck.size()) >= (a["strikes"] as Array).size() - 1
		struck[open if open >= 0 else struck.size()] = true
		_ring_out(true)
		g.combat.duel.add(14.0 if heavy else 9.0)
		g.player_iframes = maxf(g.player_iframes, 0.25)
		g.push_vel += _to_kael().normalized() * 3.2
		if last_one and randf() < 0.7 and _bind():
			return
		if last_one:
			_stop_attack()
			state = "flinch"
			t = 0.0
			flinch_len = 0.42
			flinch_v = -face * 3.6
			hurt_cd = 1.0
			_play("DxHitB", true, 1.7, 0.05)
		return
	if state == "guard":
		if heavy:       # it takes weight to move a shield
			g.combat.fx.burst("metal", _pos() + face * 0.6 + Vector3.UP * 0.5, -face, 1.6)
			g.combat.sfx("parry", _pos(), 0.0, 0.7)
			g.combat.duel.add(22.0)
			state = "recover"
			t = -0.8
			_play("DxReel" if duelist else "Hurt", true, 1.1 if duelist else 0.7)
		else:
			g.combat.sfx("parry", _pos(), -3.0, 0.9)
			_named("riposte")
		return
	if duelist and state != "stagger" and bare_t <= 0.0:
		seen_t = 0.0
		cuts = 0 if heavy else cuts + 1
		weights = weights + 1 if heavy else 0
	# From the second phase he is not always where the sword goes: a step aside, and an answer.
	if duelist and phase >= 2 and state == "chase" and slip_cd <= 0.0 and not doomed and randf() < 0.4:
		_slip()
		return
	super.on_strike(info)
var slip_v := Vector3.ZERO
var slip_cd := 0.0
var chained := false

## He asked to be let go: run through where he kneels, and held; then the sword drawn out.
func rites() -> Array:
	if not duelist:
		return []
	return [{"atk": "exec_b", "shot": "side", "at": 1.15, "next": 0.9}, {"atk": "exec", "shot": "over", "at": 1.3, "next": 1.4}]

func _named(id: String) -> void:
	if duelist:
		id = STANDS_FOR.get(id, id)
	for x in attacks():
		if x["id"] == id:
			start(x)
			return

func last_stand(message: String) -> bool:
	if ending and message == "FINISHING BLOW":
		return false
	doomed = true
	return true

func _kneel() -> void:
	ending = true
	_worst()
	doomed = true
	_stop_attack()
	chain.clear()
	echo_at = {}
	echo.visible = false
	model.visible = true
	state = "stagger"
	t = 0.0
	stagger_len = 12.0
	if feel and duelist:
		meet_t = 0.0
		_free_hands()
		steps.clear()
		_arm(true)
		kill_lit = 7
		lit_t = 0.4
		fb.slack()
		_play("DxDie", true, 1.8, 0.2)
		ap.seek(0.8, true)
	else:
		_play("Kneel", true, 1.6, 0.3)
	var duel = g.combat.duel
	duel.exec_t = -1.0
	duel.rest_t = 0.0
	duel.worn = duel.most()
	duel.broken_t = 12.0
	g.combat.slow_motion(0.4, 0.5)
	_say("He has put the sword down. Let him go.  [F]")

# --- Life ------------------------------------------------------------------------------------------
func update(delta: float) -> void:
	if dead:
		return
	if feel:
		_light_them(delta)
		meet_t -= delta
		if meet_t > 0.0:
			pose.grip("hand.R", meet_p - meet_d * 0.45, 1.0, 16.0)
		elif meet_t > -0.05 and not own_blade:
			pose.let_go("hand.R", 6.0)
			meet_t = -1.0
		if own_blade and state not in ["stagger", "paired", "kneel", "fetch"]:      # something else has begun: his hands are his own again
			_free_hands()
			if state != "roar":
				_arm(true)
	guard_cd -= delta
	bare_t -= delta
	_stay_in()
	room_cd -= delta
	if duelist:
		g.combat.clash.cd = minf(g.combat.clash.cd, 6.0)
		_mind(delta)
		if room_t <= 0.0 and room_cd <= 0.0 and state == "chase" and _cornered():
			room_t = 1.3
			room_cd = 4.5
	slip_cd -= delta
	_tick_echo(delta)
	_tick_candles(delta)
	_tick_taint(delta)
	if ending and state != "paired" and (state != "stagger" or t > 11.0):
		ending = false      # nobody came: he goes on kneeling, and it can still be ended
	if doomed and not ending and state in ["chase", "recover", "attack", "stagger", "guard", "flinch", "slip", "fetch"]:
		_kneel()
	super.update(delta)
	if ending and has_clip("Kneel") and ap.current_animation == "Kneel" and ap.current_animation_position > 2.6:
		ap.pause()
	model.position.y = -HALF
	if state == "attack" and String(a["id"]) in ["leap", "lunge"]:
		var u: float = ap.current_animation_position
		var from: float = _air()[0] if a["id"] == "leap" else 0.16
		var to: float = _air()[1] if a["id"] == "leap" else 0.40
		var k := (u - from) / (to - from)
		if k > 0.0 and k < 1.0:
			if a["id"] == "leap":
				model.position.y += sin(k * PI) * (0.35 if duelist else 1.5)
			_move(face * leap * speed_mul * float(a.get("speed", 1.0)) / (to - from) * (tempo if feel else 1.0), delta * tempo)

func _to_chase(cool: float) -> void:
	if not chain.is_empty() and not g.player_dead and _to_kael().length() < 4.6:
		var rest := chain
		chained = true
		var nxt: String = rest.pop_front()
		_named(nxt)
		chain = rest
		chained = false
		return
	if phase == 3 and randf() < 0.45 and not g.player_dead and not doomed:
		state = "gone"
		t = 0.0
		if feel:
			_smoke(_feet())
		else:
			g.combat.fx.shroud(_feet(), 1.2, 0.6, HUE, 1.8)
		g.combat.sfx("severance", _pos(), -8.0, 1.4)
		return
	parry_left = 0 if bare_t > 0.0 or randf() < 0.25 else 1 if randf() < 0.4 else 2
	super._to_chase(cool * (0.7 if duelist else 1.0))

func tick_state(delta: float) -> bool:
	match state:
		"paired":
			return true
		"fetch":
			return _fetch(delta)
		"stagger":
			if feel and duelist:
				_tick_open()
		"kneel":       # he was here first
			if feel and duelist:
				_enter(delta)
				return true
			_move(Vector3.ZERO, delta)
			if t > 1.3 and ap.current_animation == "Kneel" and ap.current_animation_position < 4.0:
				ap.seek(4.05, true)
				g.combat.sfx("roar", _pos(), -10.0, 1.3)
			if t > 3.0:
				state = "roar"
				t = 0.0
				_play("Roar", true)
			return true
		"chase":
			var d := _to_kael().length()
			if not duelist and phase == 1 and guard_cd <= 0.0 and d < 5.0 and cooldown > 0.0 and not g.player_dead:
				state = "guard"
				t = 0.0
				_play("DxWard" if duelist else "Guard", true, 1.0, 0.12)
				return true
		"slip":      # out of the way, and round
			_turn(5.0, delta)
			_move(slip_v * maxf(0.0, 1.0 - t / 0.34), delta)
			if t > 0.36:
				_to_chase(0.05)
				_named(["cut", "rise", "kick"].pick_random())
			return true
		"guard":
			_turn(3.4, delta)
			_move(face * (1.3 if _to_kael().length() > 2.3 else 0.0), delta)
			if t > 1.9 or g.player_dead:
				guard_cd = randf_range(4.0, 6.5)
				state = "chase"
				t = 0.0
				_named("bash" if _to_kael().length() < 2.6 else "cleave")
			return true
		"gone":
			model.visible = false
			_move(Vector3.ZERO, delta)
			if t > 0.55:
				var k: Vector3 = g.player.global_position
				var back: Vector3 = g.player.global_transform.basis.z * randf_range(0.6, 1.0) + g.player.global_transform.basis.x * randf_range(-1.0, 1.0)
				back.y = 0.0
				var p := _in_room(Vector3(k.x, ROOM.y, k.z) + back.normalized() * 2.6)
				if feel:      # it can be seen which way he went
					var a_ := _feet()
					for i in 7:
						var q := a_.lerp(p, i / 6.0)
						g.get_tree().create_timer(0.02 * i, false).timeout.connect(func(): g.combat.fx.burst("shade", q + Vector3.UP * 0.5, Vector3.UP * 0.4 + (p - a_).normalized(), 1.2))
				g.enemy.global_position = p + Vector3.UP * (HALF + 0.05)
				face = _to_kael().normalized() if _to_kael().length() > 0.2 else face
				model.visible = true
				if feel:
					_smoke(p)
				else:
					g.combat.fx.shroud(p, 1.2, 0.5, HUE, 1.8)
				state = "chase"
				_named(["cleave", "pair"].pick_random())
			return true
	return false

func _smoke(p: Vector3) -> void:
	g.combat.fx.shroud(p, 0.9, 0.35, Color(HUE, 0.35), 1.4)
	for i in 3:
		g.combat.fx.burst("shade", p + Vector3.UP * (0.4 + 0.5 * i), Vector3.UP, 1.4)

func leave_body() -> void:
	if feel and steps.has("falls"):
		_lie()
		return
	model.visible = true
	model.position.y = -HALF
	var o := _feet()
	var from := atan2(g.player.global_position.x - o.x, g.player.global_position.z - o.z)
	g.combat.giant.g = g
	g.combat.giant.shot(4.4, func(x: float):
			var an := from + 0.7 + 0.5 * x
			return _in_room(o + Vector3(sin(an), 0.0, cos(an)) * 3.6) + Vector3.UP * lerpf(1.0, 1.9, x),
		func(x: float): return o + Vector3.UP * lerpf(1.0, 0.5, x), {"fov": 50.0, "in": 0.4, "out": 0.9})
	super.leave_body()
	if duelist:      # from his knees
		_play("DxDie", true, 0.9, 0.25)
		ap.seek(1.5, true)
	# All seven come alight again: it is the only forgiveness the room has.
	var fx = g.combat.fx
	var tw: Tween = body_root.create_tween()
	tw.tween_interval(1.5)
	for c in candles:
		tw.tween_callback(func():
			if is_instance_valid(c["flame"]):
				(c["flame"] as Node3D).visible = true
				fx.flash((c["flame"] as Node3D).global_position, Color("#ffb060"), 1.5, 3.0))
		tw.tween_interval(0.16)

func free_fx() -> void:
	super.free_fx()
	if is_instance_valid(key):
		var kl := key
		kl.create_tween().tween_property(kl, "light_energy", 0.0, 2.0)
		kl.get_tree().create_timer(2.2, false).timeout.connect(func(): if is_instance_valid(kl): kl.queue_free())
		key = null
	if is_instance_valid(card):
		card.queue_free()
	if not dead:
		g.combat.finisher._loud()
		if is_instance_valid(loose):
			loose.queue_free()
	g.combat.giant.stop()
	if is_instance_valid(echo):
		echo.queue_free()
	if is_instance_valid(hall):
		var h := hall
		var tw: Tween = h.create_tween()
		if dead:
			tw.tween_property(h, "light_color", Color("#ffb060") if not feel else Color("#a9b0d8"), 1.5)
			tw.parallel().tween_property(h, "light_energy", 1.8 if not feel else 1.5, 2.5)      # they stay lit for him; or the hall comes back by what is left
		else:
			tw.tween_callback(h.queue_free)
	if not dead:
		for c in candles:
			if is_instance_valid(c["root"]):
				(c["root"] as Node).queue_free()
	candles = [] if not dead else candles

# ================================================================================================
# How it feels (feel.gd, boss_base.gd): the way in, blade on blade, the opening, the end
# ================================================================================================
var verdict := 0               # a lock: 0 undecided, 1 Kael's, -1 his
var verdict_t := 0.0
var lies := Vector3.ZERO       # where his sword stands in the floor when he has lost it
var kill_lit := 7
var lit_t := 0.0

func guards() -> bool: return _parries() or _crosses() or state == "guard"
func breaks_ground() -> bool: return not feel

func _put(p: Vector3) -> void:
	g.enemy.global_position = Vector3(p.x, ROOM.y + HALF + 0.03, p.z)

# --- The way in ------------------------------------------------------------------------------------
const IN := {"look": 1.5, "rise": 2.2, "pull": 3.2, "card": 2.5, "end": 4.7}
func _enter(_delta: float) -> void:
	var c = g.combat
	var at := _feet_of_spawn() + Vector3(0, 0, -1.0)
	g.motion_lock = true
	g.enemy.velocity = Vector3.ZERO
	face = Vector3.BACK
	if _once("start"):
		_put(at)
		c.finisher._quiet()
		_say("Seven candles, for seven vows. He has kept none of them.")
		g.player.rotation.y = 0.0
		g.camera_yaw = 0.0
		var o := _feet()
		c.giant.shot(IN["end"] + 0.6, func(_x: float) -> Vector3:
				var u := smoothstep(0.0, IN["rise"], t)
				var v := smoothstep(IN["rise"], IN["end"], t)
				return o + Vector3(lerpf(1.9, 0.9, u) + 0.5 * v, lerpf(0.55, 1.0, u) + 0.45 * v, lerpf(3.9, 2.35, u) + 0.75 * v),
			func(_x: float) -> Vector3: return o + Vector3(0.0, lerpf(0.95, 1.6, smoothstep(IN["rise"] - 0.1, IN["pull"], t)), 0.0),
			{"fov": 44.0, "in": 0.01, "out": 0.9})
	var skip: bool = t > 0.5 and (Input.is_key_pressed(KEY_ESCAPE) or Input.is_key_pressed(KEY_F) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	if skip:
		t = IN["end"]
	var up := smoothstep(IN["rise"], IN["pull"], t)
	if not steps.has("pull"):
		_scrub("DxDie", lerpf(2.25, 0.35, up), 0.0)
		_lean_on(Vector3(0.06, lerpf(0.80, 1.04, up), lerpf(0.42, 0.36, up)))
		pose.lean = Vector3(-10.0 * (1.0 - up), 0, 0)
	if t < IN["look"] and _once("bowed"):
		fb.turn("head", Vector3(-34, 0, 0), 30.0)
		c.sfx("oath_breath", fb.at("head"), -4.0)
	if t > IN["look"] and _once("look"):
		fb.turn("head", Vector3(14, 0, 0), 3.2)
		c.sfx("oath_effort", fb.at("head"), -4.0, 0.85)
	if t > IN["card"] and not skip and _once("card"):
		_card("THE OATH-BROKEN")
	if t > IN["pull"] and _once("pull"):      # out of the floor with it
		var p := _feet() + face * 0.75
		c.sfx("sword_draw", p, 3.0)
		c.fx.burst("stone", p + Vector3.UP * 0.05, Vector3.UP, 0.8)
		c.fx.burst("metal", p + Vector3.UP * 0.1, Vector3.UP, 0.6)
		pose.let_go("hand.L", 6.0)
		pose.grip("hand.R", _feet() + face.cross(Vector3.UP) * 0.62 + Vector3.UP * 1.32 + face * 0.25, 1.0, 9.0)
		pose.blade = (Vector3.UP * 0.75 + face.cross(Vector3.UP) * 0.6 - face * 0.1).normalized()
		fb.slack(5.0)
		_play("DxIdle", true, 1.0, 0.4)
	if t > IN["pull"] + 0.75 and _once("ready"):
		_free_hands()
	if t >= IN["end"]:
		if skip:
			c.giant.release()
			_put(at)
			_play("DxIdle", true, 1.0, 0.1)
		if is_instance_valid(card):
			var tw := card.create_tween()
			tw.tween_property(card, "modulate:a", 0.0, 0.5)
			tw.tween_callback(card.queue_free)
		_begun()

func _begun() -> void:
	g.motion_lock = false
	g.combat.finisher._loud()
	_free_hands()
	_to_chase(0.5)
	if music == null:
		music = preload("res://scripts/combat/boss_music.gd").make(g, "oath")
		music.phase(1)

# --- Blade on blade ----------------------------------------------------------------------------------
## The two swords cross between them and stay crossed: both men stand to that point, and the ground moves under both.
## clash.gd keeps the score; when it is settled one of them is thrown back on his heels.
var _lock_m := Vector3.ZERO
var _lock_x := 0.0
func settle(won: bool) -> void:
	verdict = 1 if won else -1
	verdict_t = g.combat.paired.t
	g.combat.paired.d["secs"] = verdict_t + (0.95 if won else 1.05)
	g.combat.giant._s["secs"] = g.combat.giant._st + (1.45 if won else 1.55)

func lock_move() -> Dictionary:
	_stop_attack()
	chain.clear()
	state = "paired"
	t = 0.0
	steps.clear()
	verdict = 0
	verdict_t = 99.0
	_lock_x = 0.0
	meet_t = 0.0
	own_blade = true
	var c = g.combat
	var kf: Vector3 = g.player.global_position + Vector3.DOWN * 0.9
	var o := _feet()
	var fw := _to_kael().normalized()
	var rt := fw.cross(Vector3.UP)
	const APART := 0.66
	_lock_m = _in_room((kf + o) * 0.5)
	_lock_m.y = ROOM.y
	var s: float = c.paired.open_side(_lock_m + Vector3.UP * 1.3, rt, 3.0, 1.0 if (g.camera.global_position - _lock_m).dot(rt) >= 0.0 else -1.0)
	var K = c.clash
	var gone_ := func(x: float) -> float: return maxf(0.0, x - verdict_t - 0.14) if verdict != 0 else 0.0
	var slide := func(x: float) -> float: return 1.0 - pow(1.0 - clampf(gone_.call(x) / 0.55, 0.0, 1.0), 2.6)
	var P := func(x: float) -> Vector3:
		var shake_ := Vector3(sin(x * 41.0), sin(x * 53.0 + 1.0), sin(x * 47.0)) * 0.008
		var heave_ := 0.0
		if verdict != 0:
			heave_ = 0.22 * _ease(verdict_t, verdict_t + 0.14, x) * float(verdict)
		return _lock_m + Vector3.UP * (1.54 + 0.02 * sin(x * 7.0)) - fw * ((float(K.push) - 0.5) * 0.26 + heave_) + shake_
	var kd := (rt * s * 0.34 + Vector3.UP * 0.78 - fw * 0.52).normalized()
	var bd := (-rt * s * 0.34 + Vector3.UP * 0.78 + fw * 0.52).normalized()
	return {"secs": 30.0, "hud": true, "in": 0.22, "out": 0.5,
		"feet": func(x: float) -> Transform3D:
			var dt := clampf(x - _lock_x, 0.0, 0.05)
			_lock_x = x
			if verdict == 0:
				var q := _in_room(_lock_m - fw * float(K.drive) * dt)
				_lock_m = Vector3(q.x, ROOM.y, q.z)
			var sl: float = slide.call(x)
			var w := _ease(0.0, 0.16, x)
			face = fw
			var bo := _lock_m - fw * (APART + 0.12 + (2.5 * sl if verdict > 0 else -0.25 * sl))
			var ko := _lock_m + fw * (APART + (2.6 * sl if verdict < 0 else -0.45 * sl))
			if verdict != 0:
				bo = _in_room(bo)
				ko = _in_room(ko)
			_put(o.lerp(bo, w))
			_lock_body(x, P, bd, sl)
			return Body.stand(kf.lerp(Vector3(ko.x, ROOM.y, ko.z), w), -fw, -fw),
		"body": func(x: float) -> Array:
			if verdict < 0 and x > verdict_t + 0.14:
				return ["pair_hurt", "react", "Hit_Knockback", (x - verdict_t - 0.14) * 1.1, 1.0]
			if verdict > 0 and x > verdict_t + 0.5:
				return ["pair_rest", "gesture", "Sword_Idle", x, 1.0]
			return ["pair_lock", "guard", "Sword_Idle", 0.3 + 0.02 * sin(x * 31.0), 1.0],
		"limbs": func(x: float) -> Dictionary:
			var k := _ease(0.02, 0.16, x) * (1.0 - _ease(verdict_t + 0.16, verdict_t + 0.34, x))
			if k <= 0.0:
				return {}
			var p: Vector3 = P.call(x)
			return {"hand_r": p - kd * 0.46, "blade": kd, "both": true, "w": k},
		"tilt": func(x: float) -> Quaternion:
			var brace := _ease(0.0, 0.2, x) * (1.0 - _ease(verdict_t + 0.14, verdict_t + 0.4, x))
			return Quaternion(Vector3.RIGHT, -0.09 * brace - 0.12 * brace * (float(K.push) - 0.5) - (0.16 * _ease(verdict_t, verdict_t + 0.12, x) * (1.0 - _ease(verdict_t + 0.2, verdict_t + 0.5, x)) if verdict > 0 else 0.0)),
		"beats": [],
		"eye": func(x: float) -> Vector3:
			var u := _ease(0.0, 2.6, x)
			var a_ := _ease(verdict_t + 0.1, verdict_t + 0.6, x)
			return _lock_m + rt * s * (lerpf(2.35, 1.7, u) + 1.1 * a_) + fw * lerpf(0.55, 0.30, u) + Vector3.UP * (lerpf(1.42, 1.52, u) - 0.12 * a_),
		"look": func(x: float) -> Vector3:
			return _lock_m + Vector3.UP * lerpf(1.42, 1.48, _ease(0.0, 1.5, x)) - Vector3.UP * 0.35 * _ease(verdict_t + 0.1, verdict_t + 0.6, x) - fw * float(verdict) * 0.7 * (slide.call(x) as float),
		"fov": func(x: float) -> float: return 50.0 - 8.0 * _ease(0.0, 2.4, x) + 10.0 * _ease(verdict_t, verdict_t + 0.4, x),
		"done": func():
			_free_hands()
			_arm(true)
			g.combat.clash.on = false
			if g.enemy_dead or state != "paired":
				return
			if verdict > 0:
				bare_t = 1.1      # his guard is wide, and he is still finding his feet
				state = "flinch"
				t = 0.0
				flinch_len = 1.0
				flinch_v = Vector3.ZERO
				hurt_cd = 1.1
				_play("DxReel", true, 1.0, 0.2)
				ap.seek(0.75, true)
			else:
				_to_chase(0.55)}

## His side of it.
func _lock_body(x: float, P: Callable, bd: Vector3, sl: float) -> void:
	var c = g.combat
	pose.planted = false
	if verdict == 0 or x < verdict_t + 0.14:
		_scrub("DxWard", 0.2 + 0.03 * sin(x * 23.0), 0.12)
		var p: Vector3 = P.call(x)
		pose.rate = 12.0
		pose.lean = Vector3(-4.0 + 12.0 * (float(c.clash.push) - 0.5) + 1.2 * sin(x * 19.0), 0, 0)
		pose.hips = Vector3(0, -0.07, 0)
		pose.grip("hand.R", p - bd * 0.48, 1.0, 12.0)
		pose.grip("hand.L", p - bd * 0.62, 1.0, 9.0)
		pose.blade = bd
		pose.blade_w = _ease(0.0, 0.14, x)
		if x > 0.16:      # the same sword, its flat turned to where it bears
			_arm(false)
			_sword_at(p - bd * 0.48, bd)
		return
	if _once("thrown"):      # one great heave, and somebody goes
		_arm(true)
		c.sfx("parry", P.call(x), 4.0, 0.8)
		c.fx.burst("metal", P.call(x), Vector3.UP * 0.7 + face * float(verdict) * -0.8, 2.2)
		c.weigh("parry", -face * float(verdict))
		pose.let_go("", 9.0)
		pose.lean = Vector3.ZERO
		pose.hips = Vector3.ZERO
		own_blade = false
		pose.blade_w = 0.0
		if verdict > 0:
			fb.fling_v += 10.0
			_play("DxReel", true, 1.15, 0.08)
			c.sfx("kael_effort", g.player.global_position, 3.0, 0.8)
			c.sfx("oath_pain", fb.at("head"), 3.0)
			g._damage_enemy(24.0, "SWORD HIT")
			c.duel.add(45.0)
		else:
			_play("DxCut", true, 1.6, 0.08)
			ap.seek(0.3, true)
			c.sfx("oath_effort", fb.at("head"), 4.0, 0.9)
			g.player_iframes = 0.0
			g.boss_blow(14.0 * hit_scale, face, {"heavy": true, "unblockable": true})
			c.clash.flight = 0.0
	if sl > 0.02 and sl < 0.94 and fmod(x, 0.06) < 0.017:      # heels ploughing the floor
		var who_: Vector3 = _feet() if verdict > 0 else g.player.global_position + Vector3.DOWN * 0.9
		var r := face.cross(Vector3.UP) * 0.16
		c.fx.burst("dust", who_ + r, face * float(verdict) + Vector3.UP * 0.3, 0.7)
		c.fx.burst("dust", who_ - r, face * float(verdict) + Vector3.UP * 0.3, 0.7)
	if _once("skid"):
		c.sfx("hit_stone", _feet(), -3.0, 1.3)

# --- He is open --------------------------------------------------------------------------------------
func break_stance(secs: float) -> bool:
	if doomed or state in ["gone", "kneel"]:
		return false
	if not super.break_stance(secs):
		return false
	if feel and duelist:
		meet_t = 0.0
		echo_at = {}
		echo.visible = false
		model.visible = true
		_play("DxDie", true, 1.4, 0.16)
	return true

## Doubled over the sword he is leaning on, and breathing.
func _tick_open() -> void:
	if ending:
		if ap.current_animation != "DxDie" or ap.current_animation_position > 2.2:
			_scrub("DxDie", 2.25 + 0.03 * sin(t * 2.2), 0.3)
		var w := _ease(0.5, 1.0, t)
		if w > 0.0:
			_lean_on(Vector3(0.26, 0.74, 0.40), false, w)
		fb.turn("head", Vector3(-26, 0, 0), 3.0)
		return
	if ap.current_animation == "DxDie" and ap.current_animation_position > 0.95:
		_scrub("DxDie", 0.97)
	var b := sin(t * 5.2)
	_lean_on(Vector3(0.16, 0.86 + 0.012 * b, 0.46), true, _ease(0.15, 0.5, t))
	pose.lean = Vector3(-15.0 + 2.5 * b, 0, 0)
	pose.hips = Vector3(0, -0.16 + 0.012 * b, 0.05)
	fb.turn("head", Vector3(-20 + 5 * b, 10 * sin(t * 1.7), 0), 5.0)
	if fmod(t, 1.2) < 0.02 and _once("b%d" % int(t / 1.2)):
		g.combat.sfx("oath_breath", fb.at("head"), -2.0)

func _enter_pair() -> void:
	_stop_attack()
	_free_hands()
	chain.clear()
	state = "paired"
	t = 0.0
	meet_t = 0.0
	own_blade = true
	steps.clear()
	if music != null:
		music.duck = 1.0

## He is leaning on his sword. Kael kicks it out from under him, meets him coming down with the pommel, opens him across
## the breastplate, and puts a boot in it. The sword is where he lands, and he has to pick it up.
func grab_move() -> Dictionary:
	_enter_pair()
	var c = g.combat
	var from: Vector3 = g.player.global_position + Vector3.DOWN * 0.9
	var o := _feet()
	var f0 := face
	var fw := _to_kael().normalized()
	var rt := fw.cross(Vector3.UP)
	var s: float = c.paired.open_side(o + fw * 0.6 + Vector3.UP * 1.4, rt, 3.4, 1.0 if (g.camera.global_position - o).dot(rt) >= 0.0 else -1.0)
	var land_ := _in_room(o - fw * 2.3)
	lies = _in_room(land_ - fw * 0.62 + rt * 0.42)
	var r := clampf((from.distance_to(o) - 1.3) / 5.5, 0.16, 0.5)
	var T := {"kick": r + 0.30, "knee": r + 0.72, "cut": r + 1.42, "boot": r + 2.12, "down": r + 2.72, "end": r + 3.0}
	var hilt0 := o + rt * 0.16 + Vector3.UP * 0.86 + fw * 0.46
	var foot0 := o + fw * 0.95 + rt * 0.10 + Vector3.UP * 0.32
	var gap := func(x: float) -> float: return Body.path([[0.0, Vector3(from.distance_to(o), 0, 0)], [r, Vector3(1.32, 0, 0)], [T["kick"], Vector3(1.28, 0, 0)], [T["knee"], Vector3(1.02, 0, 0)], [T["cut"] - 0.2, Vector3(1.22, 0, 0)], [T["cut"], Vector3(1.12, 0, 0)], [T["boot"] - 0.1, Vector3(0.94, 0, 0)], [T["boot"] + 0.08, Vector3(0.94, 0, 0)], [T["end"], Vector3(1.15, 0, 0)]], x).x
	return {"secs": T["end"], "in": 0.3, "out": 0.7,
		"feet": func(x: float) -> Transform3D:
			face = f0.slerp(fw, _ease(0.0, r, x)).normalized() if f0.dot(fw) > -0.95 else fw
			var u := clampf((x - T["boot"]) / (T["down"] - T["boot"]), 0.0, 1.0)
			_put(o.lerp(land_, 1.0 - pow(1.0 - u, 2.0)) + fw * 0.16 * _ease(T["kick"], T["knee"], x) * (1.0 - _ease(T["knee"], T["knee"] + 0.2, x)))
			_grab_body(x, T, fw, rt, hilt0)
			if x < r:
				return Body.stand(from.lerp(o + fw * 1.32, _ease(0.0, r, x)), -fw, -fw)
			return Body.stand(o + fw * (gap.call(x) as float), -fw, -fw),
		"body": func(x: float) -> Array:
			if x < r:
				return ["pair_run", "guard", "Sprint_Loop", fposmod(x, 0.66), 1.0]
			if x < T["kick"] + 0.14:
				return ["pair_kick", "guard", "Sword_Idle", 0.2, 1.0]
			if x < T["knee"] + 0.18:
				return ["pair_pom", "attack", "Punch_Cross", lerpf(1.0, 9.0, _ease(T["kick"] + 0.14, T["knee"] + 0.03, x)) / 30.0, 1.0]
			if x < T["cut"] + 0.30:
				return ["pair_cut", "attack", "Sword_Regular_A", (lerpf(1.0, 6.4, _ease(T["knee"] + 0.18, T["cut"] - 0.06, x)) + 3.4 * clampf((x - T["cut"] + 0.06) / 0.1, 0.0, 1.0) + 4.0 * _ease(T["cut"] + 0.05, T["cut"] + 0.3, x)) / 30.0, 1.0]
			if x < T["boot"] + 0.25:
				return ["pair_boot", "guard", "Sword_Idle", 0.5, 1.0]
			return ["pair_rest", "gesture", "Sword_Idle", fposmod(x, 1.6), 1.0],
		"limbs": func(x: float) -> Dictionary:
			if x > r and x < T["kick"] + 0.16:      # through the blade, low
				var k := _ease(r, T["kick"], x)
				var p := (o + fw * 1.5 - rt * 0.55 + Vector3.UP * 0.22).lerp(foot0 + rt * 0.35, pow(k, 1.6)) + Vector3.UP * 0.12 * sin(k * PI)
				return {"foot_r": p, "w": _ease(r, r + 0.1, x) * (1.0 - _ease(T["kick"] + 0.04, T["kick"] + 0.16, x))}
			if x > T["knee"] - 0.12 and x < T["knee"] + 0.2:
				var h: Vector3 = fb.at("head")
				return {"hand_r": h + fw * 0.17 + Vector3.DOWN * 0.04, "blade": (fw * 0.9 + Vector3.DOWN * 0.35 - rt * 0.3).normalized(), "w": _ease(T["knee"] - 0.12, T["knee"], x) * (1.0 - _ease(T["knee"] + 0.08, T["knee"] + 0.2, x))}
			if x > T["boot"] - 0.3 and x < T["boot"] + 0.26:      # knee up, and out through him
				var k2 := clampf((x - T["boot"] + 0.12) / 0.12, 0.0, 1.0)
				var ch: Vector3 = fb.at("chest")
				var up_ := o + fw * 0.72 - rt * 0.16 + Vector3.UP * 0.75
				var hit_ := Vector3(ch.x, minf(ch.y - 0.12, ROOM.y + 1.25), ch.z) + fw * 0.24
				var reach_: Vector3 = up_.lerp(hit_, k2)
				var hip := g.player.global_position as Vector3
				reach_ = hip + (reach_ - hip).limit_length(0.92)
				return {"foot_r": reach_, "w": _ease(T["boot"] - 0.3, T["boot"] - 0.14, x) * (1.0 - _ease(T["boot"] + 0.08, T["boot"] + 0.26, x))}
			return {},
		"tilt": func(x: float) -> Quaternion:
			return Quaternion(Vector3.RIGHT, 0.24 * _ease(r, T["kick"], x) * (1.0 - _ease(T["kick"], T["kick"] + 0.2, x)) - 0.12 * _ease(T["knee"] - 0.1, T["knee"], x) * (1.0 - _ease(T["knee"], T["knee"] + 0.25, x)) + 0.34 * _ease(T["boot"] - 0.2, T["boot"], x) * (1.0 - _ease(T["boot"] + 0.05, T["boot"] + 0.35, x))),
		"beats": [
			[r + 0.1, func(): c.sfx("swing_heavy", g.player.global_position, -2.0, 1.2)],
			[T["kick"], func():
				_arm(false)
				_sword_at(hilt0, (Vector3.DOWN * 0.86 + fw * 0.5).normalized())
				pose.let_go("", 9.0)
				c.weigh("light", -fw)
				c.sfx("hit_metal", foot0, 3.0)
				c.fx.burst("metal", foot0, rt + Vector3.UP * 0.3, 1.2)],
			[T["knee"], func():
				c.weigh("heavy", -fw)
				c.sfx("hit_metal_heavy", fb.at("head"), 3.0, 1.15)
				c.sfx("oath_pain", fb.at("head"), 3.0)
				c.fx.burst("metal", fb.at("head") + fw * 0.12, fw + Vector3.UP * 0.6, 1.0)
				c.fx.burst("flesh", fb.at("head") + fw * 0.1, -fw + Vector3.UP * 0.5, 0.7)],
			[T["cut"] - 0.12, func(): c.sfx("swing_heavy", g.player.global_position, 1.0)],
			[T["cut"], func():
				c.finisher.bare = true
				c.duel._finishing_blow()
				c.finisher.bare = false
				c.weigh("heavy", -fw)
				c.sfx("hit_metal_heavy", fb.at("chest"), 3.0, 0.9)
				c.sfx("flesh_tear", fb.at("chest"), 0.0, 1.2)
				c.fx.burst("flesh", fb.at("chest") + fw * 0.2, rt * 0.8 + Vector3.UP * 0.4, 1.6)
				c.fx.burst("plate", fb.at("chest") + fw * 0.2, rt + Vector3.UP * 0.4, 1.2)],
			[T["boot"], func():
				c.weigh("finisher", -fw)
				c.sfx("kael_effort", g.player.global_position, 3.0, 0.85)
				c.sfx("hit_flesh", fb.at("chest"), 4.0, 0.7)
				c.sfx("oath_pain", fb.at("head"), 4.0, 0.9)
				c.fx.burst("dust", fb.at("chest") + fw * 0.2, -fw, 0.8)],
			[T["down"], func():
				c.sfx("body_fall", _pos(), 1.0, 1.35)
				c.fx.burst("dust", _feet(), -fw + Vector3.UP * 0.4, 1.8)
				g.cam_shake = maxf(g.cam_shake, 0.3)]],
		"eye": func(x: float) -> Vector3:
			var u := _ease(T["boot"] - 0.1, T["down"], x)
			return o + rt * s * (2.75 + 0.5 * u) + fw * (0.75 + 0.35 * u) + Vector3.UP * lerpf(1.25, 1.4, u),
		"look": func(x: float) -> Vector3: return o + fw * lerpf(0.5, -0.75, _ease(T["boot"], T["down"], x)) + Vector3.UP * (1.18 - 0.22 * _ease(T["boot"], T["down"], x)),
		"fov": func(x: float) -> float: return 50.0 - 4.0 * _ease(T["kick"], T["knee"], x) + 8.0 * _ease(T["boot"], T["down"], x),
		"done": func():
			if music != null:
				music.duck = 0.0
			if g.enemy_dead or state != "paired":
				_arm(true)
				return
			_free_hands()
			c.duel.broken_t = 0.0
			state = "fetch"
			steps.clear()
			t = 0.0}

func _grab_body(x: float, T: Dictionary, fw: Vector3, rt: Vector3, hilt0: Vector3) -> void:
	pose.planted = false
	pose.rate = 14.0
	if x < T["kick"]:
		_scrub("DxDie", 0.97)
		_lean_on(Vector3(0.16, 0.86, 0.46), true)
		pose.lean = Vector3(-15, 0, 0)
		pose.hips = Vector3(0, -0.16, 0.05)
		return
	pose.blade_w = 0.0
	# The sword goes round in the air and stands up in the floor a way behind him.
	var fly_ := clampf((x - T["kick"]) / 0.85, 0.0, 1.0)
	var to := lies + Vector3.UP * blen * 0.72
	var way := rt * 0.9 + Vector3.UP * (3.4 * fly_ * (1.0 - fly_))
	var spin := (Vector3.DOWN * 0.86 + fw * 0.5).normalized().rotated(rt, fly_ * TAU * 1.0) if fly_ < 1.0 else Vector3.DOWN
	_sword_at(hilt0.lerp(to, fly_) + way * (4.0 * fly_ * (1.0 - fly_)) * 0.45, spin.lerp((Vector3.DOWN + rt * 0.16 - fw * 0.1).normalized(), _ease(0.86, 1.0, fly_)).normalized())
	if fly_ >= 1.0 and _once("stuck"):
		g.combat.sfx("hit_metal", lies, 0.0, 0.8)
		g.combat.fx.burst("stone", lies + Vector3.UP * 0.05, Vector3.UP, 0.7)
	if x < T["knee"]:      # nothing under his hands
		var k := _ease(T["kick"], T["knee"], x)
		_scrub("DxGut", 0.15 * k, 0.14)
		pose.lean = Vector3(-15 + 6 * k, 0, 0)
		pose.hips = Vector3(0, -0.16 - 0.04 * k, 0.0)
		fb.turn("head", Vector3(8, 0, 0), 8.0)
	elif x < T["cut"]:
		_scrub("DxReel", 0.10 + 0.07 * _ease(T["knee"], T["cut"], x), 0.06)
		if _once("up"):
			_scrub("DxReel", 0.10, 0.06)
			pose.lean = Vector3(3, 0, 0)
			pose.hips = Vector3.ZERO
			fb.turn("head", Vector3(30, 14, 0), 30.0)
			fb.fling_v += 6.0
	elif x < T["boot"]:
		if _once("open"):
			_play("DxHitB", true, 0.8, 0.14)
			ap.seek(0.18, true)
			fb.turn("head", Vector3(-10, -20, 0), 14.0)
			fb.turn("chest", Vector3(-6, 26, 0), 18.0)
			pose.lean = Vector3(-4, 0, 0)
	else:
		if _once("boot"):
			_play("DxGut", true, 0.8, 0.05)
			ap.seek(0.2, true)
			fb.turn("chest", Vector3(-20, 0, 0), 24.0)
			fb.turn("head", Vector3(-16, 0, 0), 24.0)
			pose.lean = Vector3(-10, 0, 0)
			pose.hips = Vector3(0, -0.10, 0)
		if x > T["boot"] + 0.26:
			_scrub("DxDie", lerpf(1.35, 2.25, _ease(T["boot"] + 0.22, T["down"], x)), 0.2)
			pose.lean = Vector3(-6, 0, 0)
			pose.hips = Vector3.ZERO
			if _once("on knees"):
				fb.turn("chest", Vector3(-8, 0, 0), 6.0)
		if x < T["down"] and fmod(x, 0.06) < 0.017:
			g.combat.fx.burst("dust", _feet() + rt * (0.16 if fmod(x, 0.12) < 0.06 else -0.16), fw + Vector3.UP * 0.3, 0.7)

## Up off his knees, and back to where his sword stands.
func _fetch(delta: float) -> bool:
	var to := (lies - _feet()) * Vector3(1, 0, 1)
	var r := face.cross(Vector3.UP)
	if t > 2.8 or armed():
		_arm(true)
		_free_hands()
		_to_chase(0.2)
		return true
	_move(Vector3.ZERO, delta)
	if t < 0.42:
		_scrub("DxDie", lerpf(2.25, 1.2, _ease(0.0, 0.42, t)), 0.1)
		return true
	if to.length() > 0.95 and not steps.has("grip"):
		_walk_clip("back", 2.2)
		_move(to.normalized() * 2.2, delta)
		return true
	if _once("grip"):
		steps["at"] = t
		_play("DxIdle", true, 1.0, 0.25)
	var u: float = t - float(steps["at"])
	var h := lies + Vector3.UP * blen * 0.72
	pose.grip("hand.R", h, 1.0, 7.0)
	fb.turn("chest", Vector3(-12, -28 if to.dot(r) > 0.0 else 20, 0), 8.0)
	if u > 0.30:
		g.combat.sfx("sword_draw", h, 1.0, 1.1)
		g.combat.fx.burst("stone", lies + Vector3.UP * 0.05, Vector3.UP, 0.5)
		_arm(true)
		_free_hands()
		_to_chase(0.25)
	return true

# --- The end -------------------------------------------------------------------------------------------
## He has put the sword down and waits. Kael sheathes his own and comes to him; and what broke him will not have it: the
## sword comes up. Kael catches his wrist. They go up onto their feet over it, face to face; Kael wrenches it out of his
## hand, turns it, and gives it back. A second time, to the hilt. On his knees Kael draws it out of him, he goes down on
## his face, and Kael stands the sword in the floor beside him. The seven candles go out one after another. One view.
func kill_move() -> Dictionary:
	_enter_pair()
	var c = g.combat
	ending = true
	var f0 := face
	var o := _feet()
	var from: Vector3 = g.player.global_position + Vector3.DOWN * 0.9
	var fw := _to_kael().normalized()
	var rt := fw.cross(Vector3.UP)
	var far := from.distance_to(o)
	var s: float = c.paired.open_side(o + fw * 0.5 + Vector3.UP * 1.4, rt, 3.6, 1.0)      # his sword hand is on the side it is seen from
	var back_ := (_in_room(o - fw * 1.0) - o).dot(-fw)
	var r := clampf((far - 1.15) / 2.2, 0.35, 1.1)
	var T := {"swing": r + 0.42, "catch": r + 0.66, "up": r + 1.15, "dis": r + 2.25, "back": r + 2.50, "rev": r + 2.86, "in": r + 3.06, "face": r + 3.7, "drive": r + 4.5, "push": r + 5.1, "knee": r + 5.45, "draw": r + 6.3, "out": r + 6.75, "fall": r + 6.9, "down": r + 7.75, "plant": r + 8.9, "gut": r + 9.5}
	T["end"] = T["gut"] + 7 * 0.30 + 1.4
	var O := func(x: float) -> Vector3: return o - fw * back_ * _ease(T["drive"] + 0.06, T["push"], x)
	var A := func(x: float, v: Vector3) -> Vector3: return (O.call(x) as Vector3) + rt * v.x + Vector3.UP * v.y + fw * v.z      # his own space: right, up, toward Kael
	var D := func(v: Vector3) -> Vector3: return (rt * v.x + Vector3.UP * v.y + fw * v.z).normalized()
	var kael := func(x: float) -> Vector3:
		var v := Body.path([[0.0, Vector3(0, 0, far)], [r, Vector3(0, 0, 1.18)], [T["swing"], Vector3(0, 0, 1.18)], [T["catch"], Vector3(0, 0, 1.14)], [T["up"], Vector3(0, 0, 1.12)], [T["dis"], Vector3(0, 0, 1.14)], [T["rev"], Vector3(0, 0, 1.40)],
			[T["in"], Vector3(0, 0, 1.0)], [T["face"], Vector3(0, 0, 0.90)], [T["drive"], Vector3(0, 0, 0.80)], [T["push"], Vector3(0, 0, 0.84)], [T["knee"], Vector3(0, 0, 0.92)], [T["draw"], Vector3(-s * 0.1, 0, 0.96)],
			[T["out"], Vector3(-s * 0.30, 0, 1.72)], [T["down"], Vector3(-s * 1.15, 0, 1.25)], [T["plant"], Vector3(-s * 1.12, 0, 1.0)], [T["end"], Vector3(-s * 1.12, 0, 1.0)]], x)
		return A.call(x, v)
	var shake_ := func(x: float) -> Vector3: return Vector3(sin(x * 43.0), sin(x * 51.0 + 1.0), sin(x * 37.0)) * 0.010 * _ease(T["catch"], T["catch"] + 0.1, x) * (1.0 - _ease(T["dis"] - 0.1, T["dis"], x))
	var fist := func(x: float) -> Vector3:      # his sword hand, while he has the sword
		var v := Body.path([[r + 0.05, Vector3(0.26, 0.74, 0.40)], [T["swing"], Vector3(0.62, 0.80, 0.02)], [T["catch"] - 0.1, Vector3(0.62, 1.15, 0.25)], [T["catch"], Vector3(0.26, 1.34, 0.62)], [T["up"], Vector3(0.22, 1.42, 0.60)],
			[T["dis"] - 0.35, Vector3(0.12, 1.54, 0.58)], [T["dis"], Vector3(-0.16, 1.05, 0.60)]], x)
		return A.call(x, v + (shake_.call(x) as Vector3))
	var edge_ := func(x: float) -> Vector3:
		return D.call(Body.path([[r + 0.05, Vector3(0.0, -0.8, 0.6)], [T["swing"], Vector3(0.8, -0.15, -0.55)], [T["catch"] - 0.1, Vector3(0.9, 0.3, 0.35)], [T["catch"], Vector3(0.22, 0.42, 0.88)], [T["dis"] - 0.35, Vector3(0.10, 0.50, 0.86)], [T["dis"], Vector3(-0.55, 0.62, 0.5)]], x))
	var wound := func() -> Vector3: return (fb.at("hips") as Vector3).lerp(fb.at("chest"), 0.42)
	var into: Vector3 = D.call(Vector3(0.12, 0.13, -1.0))
	var hilt := func(x: float) -> Vector3:      # the same sword in Kael's hand
		var w: Vector3 = wound.call()
		var out := Body.path([[T["rev"] - 0.1, Vector3(blen + 0.16, 0, 0)], [T["in"] - 0.10, Vector3(blen + 0.10, 0, 0)], [T["in"], Vector3(0.52, 0, 0)], [T["face"], Vector3(0.46, 0, 0)], [T["drive"] - 0.10, Vector3(0.52, 0, 0)], [T["drive"] + 0.03, Vector3(0.27, 0, 0)],
			[T["draw"], Vector3(0.30, 0, 0)], [T["out"], Vector3(blen + 0.05, 0, 0)]], x).x
		var from_: Vector3 = A.call(x, Body.path([[T["dis"], Vector3(-0.16, 1.05, 0.60)], [T["back"], Vector3(-0.42, 1.28, 1.02)], [T["rev"], Vector3(-0.28, 1.02, 1.5)]], x))
		var p := from_.lerp(w - into * out, _ease(T["back"], T["rev"], x))
		if x > T["out"] - 0.05:
			var stand_: Vector3 = A.call(x, Vector3(-s * 0.62, blen * 0.74, 1.35))
			var lift := stand_ + Vector3.UP * 0.42
			var q := lift.lerp(stand_, clampf((x - T["plant"] + 0.12) / 0.12, 0.0, 1.0))
			p = p.lerp(q, _ease(T["out"] - 0.05, T["plant"] - 0.35, x))
		return p
	var point := func(x: float) -> Vector3:
		var d: Vector3 = D.call(Body.path([[T["dis"], Vector3(-0.55, 0.62, 0.5)], [T["back"], Vector3(-0.72, 0.68, -0.1)], [T["rev"], Vector3(0.12, 0.13, -1.0)]], x))
		if x > T["out"]:
			d = d.slerp((Vector3.DOWN + rt * s * 0.06).normalized(), _ease(T["out"], T["plant"] - 0.4, x))
		return d
	var mid := o - fw * back_ + fw * 0.9
	var seven: Vector3 = Vector3.ZERO
	for q in candles:
		seven += (q["root"] as Node3D).global_position / 7.0
	var see := (seven - mid) * Vector3(1, 0, 1)
	see = see.normalized() if see.length() > 0.5 else Vector3.FORWARD
	# Where the last long look is taken from: over the two of them toward the candles, unless a wall or the hall's end
	# leaves no room to stand back there; then the nearest place that has it.
	var lie_ := mid + see * 0.5 + Vector3.UP * 0.8
	var last := -see
	var v1 := (rt * s * 2.9 + fw * 0.05).normalized()
	var top := -99.0
	var skip: Array[RID] = [g.player.get_rid(), g.enemy.get_rid()]
	skip.append_array(g.clear_view.rids)
	for i in range(-12, 13):
		var way_ := (-see).rotated(Vector3.UP, i * PI / 12.0)
		if absf(v1.signed_angle_to(way_, Vector3.UP)) > 2.1:
			continue
		var e1 := _in_room(mid + way_ * 4.0) + Vector3.UP
		var h1: Dictionary = g._get_direct_space_state().intersect_ray(PhysicsRayQueryParameters3D.create(lie_, e1, 1 | 2 | 8, skip))
		var room_: float = lie_.distance_to(e1 if h1.is_empty() else h1["position"])
		var drift := (e1 - mid) * Vector3(1, 0, 1)      # held in by the hall it may end up on another side of them
		if drift.length() < 1.5 or drift.normalized().dot(way_) < 0.6:
			continue
		var worth := minf(room_, 3.6) - 0.09 * absf(i)
		if worth > top:
			top = worth
			last = way_
	see = -last if top > -99.0 else see
	return {"secs": T["end"], "in": 0.5, "out": 1.6,
		"feet": func(x: float) -> Transform3D:
			face = f0.slerp(fw, _ease(0.0, r, x)).normalized() if f0.dot(fw) > -0.95 else fw
			_put(O.call(x))
			_kill_body(x, T, fist, edge_, hilt, point, fw, rt)
			var way := -fw
			if x > T["out"]:
				way = (-fw).slerp((rt * s + fw * 0.12).normalized(), _ease(T["out"], T["down"], x)).normalized()
			return Body.stand(kael.call(x), way, -fw),
		"body": func(x: float) -> Array:      # "ladder...": his own sword is at his hip
			if x < r:
				return ["ladder_w", "guard", "Walk_Loop", fposmod(x * 1.35, 1.0), 1.0]
			if x < T["catch"] - 0.12:
				return ["ladder", "guard", "Idle_Loop", 0.0, 1.0]
			if x < T["dis"]:
				return ["ladder_p", "react", "Walk_Loop", 0.02 + 0.015 * sin(x * 17.0), 1.0]
			if x < T["in"] - 0.10:
				return ["ladder_t", "guard", "Sword_Idle", 0.3, 1.0]
			if x < T["push"]:
				return ["ladder_s", "react", "Walk_Loop", 0.02, 1.0] if x < T["drive"] + 0.06 else ["ladder_v", "guard", "Walk_Loop", fposmod((x - T["drive"]) * 1.4, 1.0), 1.0]
			if x < T["out"]:
				return ["ladder_k", "guard", "Sword_Idle", 0.3, 1.0]
			if x < T["down"]:
				return ["ladder_o", "guard", "Walk_Loop", fposmod((x - T["out"]) * 0.9, 1.0), 1.0]
			return ["ladder_e", "gesture", "Idle_Loop", fposmod(x, 2.0), 1.0],
		"limbs": func(x: float) -> Dictionary:
			if x < T["catch"] - 0.16:
				return {}
			if x < T["dis"]:      # both hands on the wrist
				var f: Vector3 = fist.call(x)
				var el: Vector3 = fb.at("forearm.R")
				return {"hand_r": f.lerp(el, 0.10) - fw * -0.05 + Vector3.UP * 0.02, "hand_l": f.lerp(el, 0.42) + fw * 0.05, "w": _ease(T["catch"] - 0.16, T["catch"] - 0.01, x)}
			if x > T["plant"] + 0.75:
				return {}
			var h: Vector3 = hilt.call(x)
			var d: Vector3 = point.call(x)
			var out := {"hand_r": h, "blade": d, "w": 1.0 - _ease(T["plant"] + 0.25, T["plant"] + 0.75, x)}
			if x < T["in"] + 0.18:
				out["hand_l"] = h - d * 0.14 if x > T["back"] + 0.1 else (fb.at("forearm.R") as Vector3)
			elif x < T["out"]:      # by the back of the neck: he is held onto it, and then held up
				var n: Vector3 = fb.at("neck")
				out["hand_l"] = (h - d * 0.14).lerp(n + rt * 0.14 + fw * 0.06, _ease(T["in"] + 0.18, T["in"] + 0.45, x) * (1.0 - _ease(T["drive"] - 0.32, T["drive"] - 0.12, x)) + _ease(T["knee"] - 0.1, T["knee"] + 0.2, x) * (1.0 - _ease(T["out"] - 0.3, T["out"], x)))
			elif x > T["down"] - 0.2:
				out["hand_l"] = h - d * 0.13
			else:
				out["both"] = true
			return out,
		"tilt": func(x: float) -> Quaternion:
			var low := _ease(T["knee"] - 0.1, T["knee"] + 0.1, x) * (1.0 - _ease(T["out"] - 0.1, T["out"] + 0.3, x))
			return Quaternion(Vector3.RIGHT, -0.03 * _ease(T["catch"] - 0.1, T["catch"], x) * (1.0 - _ease(T["dis"], T["back"], x)) - 0.05 * _ease(T["in"] - 0.1, T["in"], x) * (1.0 - _ease(T["push"], T["knee"], x)) - 0.10 * _ease(T["drive"] - 0.1, T["drive"], x) * (1.0 - _ease(T["push"], T["knee"], x)) - 0.42 * low - 0.16 * _ease(T["plant"] - 0.3, T["plant"], x) * (1.0 - _ease(T["plant"] + 0.3, T["plant"] + 0.8, x))),
		"beats": [
			[r + 0.05, func(): c.sfx("oath_effort", fb.at("head"), 0.0, 0.8)],
			[T["catch"] - 0.16, func(): c.sfx("swing_heavy", fb.at("hand.R"), 2.0, 0.9)],
			[T["catch"], func():
				c.weigh("parry", fw)
				c.sfx("guard", fb.at("hand.R"), 4.0, 0.9)
				c.sfx("hit_flesh", fb.at("hand.R"), 1.0, 1.3)
				c.sfx("kael_effort", g.player.global_position, 2.0, 0.9)
				c.sfx("oath_roar", fb.at("head"), 2.0, 1.1)
				c.fx.burst("dust", (kael.call(t) as Vector3), fw + Vector3.UP * 0.3, 1.0)],
			[T["up"] + 0.3, func(): c.sfx("kael_effort", g.player.global_position, 1.0, 0.8)],
			[T["dis"], func():
				_arm(false)
				c.weigh("heavy", rt)
				c.sfx("hit_metal", fb.at("hand.R"), 3.0, 0.8)
				c.sfx("oath_pain", fb.at("head"), 4.0)
				c.fx.burst("metal", fb.at("hand.R"), Vector3.UP, 0.8)],
			[T["back"] + 0.1, func(): c.sfx("sword_draw", g.player.global_position, -3.0, 1.3)],
			[T["in"] - 0.1, func():
				c.sfx("kael_effort", g.player.global_position, 3.0, 0.85)
				c.sfx("swing_heavy", g.player.global_position, 1.0)],
			[T["in"], func(): _run_through(wound.call(), into, 1.0)],
			[T["face"], func(): c.sfx("oath_breath", fb.at("head"), 3.0, 0.8)],
			[T["drive"], func():
				_run_through(wound.call(), into, 1.7)
				c.sfx("kael_effort", g.player.global_position, 4.0, 0.75)],
			[T["knee"], func():
				c.weigh("heavy")
				c.sfx("body_fall", _pos(), 2.0, 1.4)
				c.fx.burst("dust", _feet() + fw * 0.2, Vector3.UP, 1.4)],
			[T["draw"] + 0.05, func():
				c.sfx("flesh_tear", wound.call(), 4.0)
				c.sfx("oath_death", fb.at("head"), 4.0)
				c.fx.burst("flesh", wound.call(), -into, 1.4)],
			[T["down"] - 0.18, func():
				c.weigh("finisher")
				c.sfx("body_fall", _pos(), 6.0)
				var p: Vector3 = A.call(T["down"], Vector3(0, 0.05, 0.8))
				for i in 5:
					var an := TAU * i / 5.0
					c.fx.burst("dust", p + Vector3(sin(an), 0.0, cos(an)) * 0.6, Vector3(sin(an), 0.5, cos(an)), 1.5)
				if c.fx.gore != null and c.fx.Gore.on():
					c.fx.gore.pool(p, 1.2)],
			[T["plant"], func():
				var p: Vector3 = A.call(t, Vector3(-s * 0.62, 0.05, 1.35))
				c.weigh("light")
				c.sfx("hit_stone", p, 3.0, 0.8)
				c.sfx("hit_metal", p, 1.0, 0.7)
				c.fx.burst("stone", p, Vector3.UP, 0.9)
				if music != null:
					music.leave()
					music = null],
			] + range(7).map(func(i: int) -> Array: return [T["gut"] + 0.30 * i, func():
				kill_lit = 6 - i
				lit_t = 0.0]),
		"eye": func(x: float) -> Vector3:
			var v := Body.path([[0.0, Vector3(2.9, 1.30, 1.5)], [T["catch"], Vector3(2.35, 1.40, 0.85)], [T["up"], Vector3(2.15, 1.45, 0.72)], [T["dis"], Vector3(2.0, 1.52, 0.70)], [T["rev"], Vector3(2.7, 1.42, 0.85)], [T["in"], Vector3(2.55, 1.42, 0.80)], [T["face"], Vector3(2.0, 1.58, 0.75)], [T["drive"], Vector3(2.0, 1.56, 0.72)],
				[T["push"], Vector3(2.3, 1.40, 0.55)], [T["knee"], Vector3(2.6, 1.15, 0.75)], [T["out"], Vector3(2.9, 1.05, 0.95)]], x)
			var e_: Vector3 = (O.call(x) as Vector3) + rt * s * v.x + Vector3.UP * v.y + fw * v.z
			var u := _ease(T["out"], T["plant"] + 0.5, x)
			if u > 0.0:      # round to where the candles stand behind him
				var v0 := (e_ - mid) * Vector3(1, 0, 1)
				var turn_ := v0.signed_angle_to(-see, Vector3.UP)
				var goal := v0.normalized().rotated(Vector3.UP, clampf(turn_, -2.1, 2.1) * u) * lerpf(v0.length(), 4.0, u)
				e_ = mid + goal + Vector3.UP * lerpf(e_.y - mid.y, 1.0, u)
			return _in_room(e_) + Vector3.UP * (e_.y - ROOM.y),
		"look": func(x: float) -> Vector3:
			var v := Body.path([[0.0, Vector3(0, 1.05, 0.5)], [T["catch"], Vector3(0, 1.30, 0.5)], [T["up"], Vector3(0, 1.45, 0.48)], [T["dis"], Vector3(0, 1.45, 0.48)], [T["in"], Vector3(0, 1.30, 0.5)], [T["face"], Vector3(0, 1.54, 0.46)], [T["drive"], Vector3(0, 1.52, 0.44)], [T["push"], Vector3(0, 1.30, 0.36)], [T["knee"], Vector3(0, 1.0, 0.45)], [T["out"], Vector3(0, 0.95, 0.5)]], x)
			var at_: Vector3 = (O.call(x) as Vector3) + rt * s * v.x + Vector3.UP * v.y + fw * v.z
			return at_.lerp(mid + see * 0.5 + Vector3.UP * 0.80, _ease(T["out"], T["plant"], x)),
		"fov": func(x: float) -> float: return 50.0 - 8.0 * _ease(T["catch"], T["dis"], x) + 6.0 * _ease(T["dis"], T["rev"], x) - 8.0 * _ease(T["in"], T["face"], x) + 14.0 * _ease(T["drive"], T["knee"], x),
		"done": func():
			_free_hands()
			if g.enemy_dead or not is_instance_valid(g.enemy):
				return
			g._damage_enemy(g.enemy_health + 100.0, "FINISHING BLOW")}

func _kill_body(x: float, T: Dictionary, fist: Callable, edge_: Callable, hilt: Callable, point: Callable, fw: Vector3, rt: Vector3) -> void:
	pose.planted = false
	pose.rate = 12.0
	if x < T["dis"]:
		var up := _ease(T["swing"], T["dis"] - 0.35, x)
		_scrub("DxDie", lerpf(2.25, 0.20, up), 0.2)
		pose.grip("hand.R", fist.call(x), 1.0, 9.0)
		pose.blade = edge_.call(x)
		pose.blade_w = 1.0
		pose.lean = Vector3(lerpf(0.0, -3.0, up), 0, 0)
		if x > T["swing"] and _once("alive"):
			fb.turn("head", Vector3(18, 0, 0), 12.0)
			fb.turn("chest", Vector3(0, 14, 0), 9.0)
		if x > T["up"]:
			fb.turn("head", Vector3(6 + 5 * sin(x * 9.0), 8 * sin(x * 5.0), 0), 9.0)
			pose.grip("hand.L", (g.player.global_position as Vector3) + Vector3.UP * 0.45 + rt * -0.26 - fw * 0.06, _ease(T["up"], T["up"] + 0.35, x), 6.0)      # and gets hold of him
		return
	_sword_at(hilt.call(x), point.call(x))
	pose.blade_w = 0.0
	if x < T["in"]:
		if _once("empty"):
			pose.let_go("", 7.0)
			_play("DxHitB", true, 0.9, 0.12)
			fb.turn("chest", Vector3(-4, 24, 0), 12.0)
			fb.turn("head", Vector3(0, -12, 0), 9.0)
	elif x < T["drive"] + 0.06:
		var bent := _ease(T["in"] - 0.02, T["in"] + 0.10, x) * (1.0 - 0.55 * _ease(T["in"] + 0.35, T["face"], x)) + 0.4 * _ease(T["drive"], T["drive"] + 0.06, x)
		_scrub("DxDie", 0.10 + 0.34 * bent + 0.75 * _ease(T["in"] + 0.35, T["face"] + 0.1, x), 0.08)
		if _once("in"):
			fb.turn("chest", Vector3(-6, 0, 0), 20.0)
			fb.turn("head", Vector3(10, 0, 0), 20.0)
		if x > T["in"] + 0.4 and _once("eye to eye"):
			fb.turn("chest", Vector3(4, 4, 0), 5.0)
			fb.turn("head", Vector3(20, 0, 0), 5.0)
		var w := _ease(T["in"] + 0.05, T["in"] + 0.35, x)
		pose.grip("hand.R", (hilt.call(x) as Vector3) + (point.call(x) as Vector3) * 0.10 + rt * 0.06, w, 9.0)      # on the blade
		pose.grip("hand.L", (g.player.global_position as Vector3) + Vector3.UP * 0.50 - rt * 0.24 - fw * 0.05, _ease(T["in"] + 0.25, T["face"], x), 5.0)
		pose.lean = Vector3(-3.0 - 7.0 * bent + 1.5 * sin(x * 11.0), 0, 0)
	elif x < T["push"]:
		if _once("back"):
			_play("DxBack", true, 2.3, 0.10)
			fb.turn("chest", Vector3(-12, 0, 0), 18.0)
			fb.turn("head", Vector3(16, 0, 0), 16.0)
		pose.grip("hand.R", (hilt.call(x) as Vector3) + (point.call(x) as Vector3) * 0.10 + rt * 0.06, 1.0, 9.0)
		if fmod(x, 0.08) < 0.017:
			g.combat.fx.burst("dust", _feet(), fw + Vector3.UP * 0.3, 0.6)
	elif x < T["fall"]:
		_scrub("DxDie", lerpf(1.10, 2.30, _ease(T["push"], T["knee"], x)), 0.14)
		pose.lean = Vector3.ZERO
		if _once("knees"):
			fb.turn("chest", Vector3(-4, 0, 0), 6.0)
			fb.turn("head", Vector3(16, 0, 0), 4.0)      # still looking up at him
			pose.let_go("hand.L", 4.0)
		if x > T["draw"] and _once("gone"):
			pose.let_go("", 4.0)
			fb.turn("head", Vector3(-24, 6, 0), 3.0)
	else:
		_scrub("DxDie", lerpf(2.45, 3.60, pow(clampf((x - T["fall"]) / (T["down"] - T["fall"]), 0.0, 1.0), 1.35)), 0.12)
		if _once("falls"):
			fb.slack(4.0)

func _run_through(p: Vector3, d: Vector3, k: float) -> void:
	var c = g.combat
	c.weigh("heavy" if k < 1.5 else "finisher", d)
	c.fx.burst("flesh", p, -d + Vector3.UP * 0.3, k)
	c.fx.burst("flesh", p + d * 0.25, d + Vector3.UP * 0.2, 1.2 * k)
	c.fx.burst("plate", p + d * 0.2, d, 0.8 * k)
	c.sfx("hit_metal_heavy", p, 2.0, 0.8)
	c.sfx("hit_flesh", p, 5.0, 0.75)
	c.sfx("flesh_tear", p, 1.0, 0.95)
	c.sfx("oath_stagger" if k < 1.5 else "oath_pain", fb.at("head"), 5.0, 1.0 if k < 1.5 else 0.8)
	if c.fx.Gore.on():
		if _wet_m == null:
			_wet_m = ShaderMaterial.new()
			_wet_m.shader = preload("res://assets/shaders/fx_bloodied.gdshader")
			_wet_m.set_shader_parameter("scale", 9.0)
			_wet_m.set_shader_parameter("dull", 0.5)
		_wet_m.set_shader_parameter("amount", 0.16 if k < 1.5 else 0.30)
		for m in _skins():
			m.material_overlay = _wet_m
		if loose != null:
			loose.material_overlay = _wet_m
var _wet_m: ShaderMaterial

## He lies where he fell; his sword stands there after him.
func _lie() -> void:
	dead = true
	_unmark()
	var at := body_root.global_transform
	body_root.get_parent().remove_child(body_root)
	g.world_root.add_child(body_root)
	body_root.global_transform = at
	_drop_trail()
	if rig is HitRig:
		rig.look = 0.0
		rig.aim = Vector3.INF
	if ap != null:
		ap.speed_scale = 0.0
	if music != null:
		music.leave()
		music = null
	pose.let_go()
	var root := body_root
	var fx = g.combat.fx
	var p: Vector3 = _in_room(at.origin) + face * 0.8
	var y0: float = root.position.y
	var tw: Tween = root.create_tween()
	tw.tween_interval(8.0)
	tw.tween_callback(func():
		for i in 4:
			fx.burst("dust", p + Vector3(sin(i * 1.6), 0.0, cos(i * 1.6)) * 0.5 + Vector3.UP * 0.1, Vector3.UP, 1.2))
	tw.tween_property(root, "position:y", y0 - 1.2, 2.4)
	tw.tween_callback(root.queue_free)
	if loose != null:
		loose.create_tween().tween_callback(loose.queue_free).set_delay(120.0)

func _key_wants() -> float: return (2.4 if lit > 0 or not ending else 0.9) if state in ["paired", "kneel"] else 1.5

func _gutter(delta: float) -> void:
	lit_t -= delta
	if lit_t > 0.0 or lit == kill_lit:
		return
	var up := lit < kill_lit
	lit_t = 0.13
	if not up:
		lit -= 1
	var fl = candles[lit]["flame"]
	if is_instance_valid(fl):
		var p: Vector3 = (fl as Node3D).global_position
		(fl as Node3D).visible = up
		if not up:
			g.combat.fx.burst("dust", p, Vector3.UP, 0.35)
			g.combat.sfx("candle_out", p, 2.0, 0.92 + 0.03 * lit)
	if up:
		lit += 1

