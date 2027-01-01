extends RefCounted
## The Corrupted Sentinel, the Oath-bound Colossus: the rigged Death Samurai scan
## (tools/blender/rig_samurai.py) at colossus scale, driven by a procedural pose layer, with a
## corrupted halberd, a halo of seven blades, and its own attack logic that replaces the shared
## one-attack Sentinel loop while this encounter runs.
##
## Intro: it kneels chained to the courtyard floor. It rises, the chains snap (a live in-engine
##   cinematic the first time; a short rise on retries).
## Phase 1: halberd overhead slam (long line) and wide sweep, heavy telegraphs. Hyper-armour:
##   only a poise break staggers it.
## At half health it tears the halo from its head; the blades orbit it and are hurled at Kael in
##   volleys (ranged phase). The arena's oath-statues block blades: each takes two, then topples;
##   the tear's shockwave fells two of them. Melee continues, faster, with the leaping slam.
## At a third of its health, the last order: the blades plant themselves in a ring round the court and are
##   called across it from every side, and it swings the chains it broke: a lash straight out (step aside),
##   and a reel right round at ankle height (jump it, or go through).
## At 18 % it is knocked to a kneel. Strike it (or press F) to climb its back for the finisher.

const RIGGED := "res://assets/megascans/characters/death_samurai_rigged.glb"
## The colossus sculpted for the game, on the same skeleton (tools/blender/people/bestiary.py). `--old-cast` keeps the scan.
const COLOSSUS := "res://assets/characters/cast/sentinel.glb"
const HEIGHT := 5.4                 # the colossus: Kael comes to its belt (was 4.4)
const FEET_Y := -1.15
const HIPS_K := HEIGHT / 2.35       # pose hip drops were authored for the 2.35 m figure
const ENEMY_HALF := 1.15   # sanctuary_game.ENEMY_HALF
const KAEL_HALF := 0.9     # sanctuary_game.KAEL_HALF

enum { INTRO, CHASE, WINDUP, STRIKE, RECOVER, STAGGER, KNEEL, AIR, BROKEN, FINISHER, RUSH, SPIN, HOLD, GUARD, FLINCH, BACK, PAIRED }
const LAST_AT := 0.42              # fraction of health where the last order begins
const RING_R := 9.5
const BROKEN_AT := 0.14           # fraction of health where it is knocked to a kneel
const ORBIT_R := 3.6
const ORBIT_H := 3.2              # above its feet
const VOLLEY_SPEED := 24.0
const VOLLEY_DMG := 12.0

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
# Chains, halo and orbiting blades.
var chains: Array = []                 # [{anchor: Vector3, bone: String, c: iron_chain.gd, ring: Node3D, whole: bool}]
var chained := false
var halo: Node3D
var halo_blades: Array = []            # {node, state: "halo"/"orbit"/"aim"/"fly"/"spent", t, from, to, tele}
var orbit_a := 0.0
var volley_cd := 3.0
var broken_t := 0.0
var broken_cd := 0.0
var finisher_ok := false
var step_prev := 0.0
var f_prev := false
var cine_intro := false
var slow_wake := 0.0            # seconds it takes to say no, the first time (story)
## Difficulty scales with Kael: health with his damage multiplier, its blows with his health, so
## the first boss stays a boss however much Kael has levelled before reaching it.
const BASE_HEALTH := 2900.0
var hit_scale := 1.0

func _hit(base_dmg: float) -> float:
	return base_dmg * hit_scale

# --- Attack table: wind-up, recover, zone (start, length, width), damage, shake, pose pair -------
const ATTACKS := {
	"overhead": {"windup": 0.82, "recover": 0.95, "start": -0.3, "len": 6.8, "wid": 2.4, "dmg": 26.0, "shake": 0.8, "w": "windup_over", "s": "strike_over"},
	"sweep":    {"windup": 0.66,  "recover": 0.6, "start": -0.8, "len": 5.2, "wid": 8.6, "dmg": 18.0, "shake": 0.45, "w": "windup_sweep", "s": "strike_sweep"},
	"slash":    {"windup": 0.42,  "recover": 0.12, "start": -0.5, "len": 5.0, "wid": 5.4, "dmg": 12.0, "shake": 0.3, "w": "windup_sweep", "s": "strike_sweep"},
	"stomp":    {"windup": 0.5,  "recover": 0.55, "start": -3.4, "len": 6.8, "wid": 6.8, "dmg": 16.0, "shake": 0.7, "w": "crouch", "s": "strike_over"},
	"lash":     {"windup": 0.62, "recover": 0.5, "start": 0.4, "len": 10.5, "wid": 1.7, "dmg": 20.0, "shake": 0.5, "w": "windup_sweep", "s": "strike_sweep"},
	"reel":     {"windup": 0.8, "recover": 0.8, "start": -7.2, "len": 14.4, "wid": 14.4, "dmg": 22.0, "shake": 0.6, "w": "windup_sweep", "s": "strike_sweep"},
	"back":     {"windup": 0.34, "recover": 0.12, "start": -0.5, "len": 5.0, "wid": 5.4, "dmg": 12.0, "shake": 0.3, "w": "strike_sweep", "s": "windup_sweep"},
	"thrust":   {"windup": 0.5,  "recover": 0.4, "start": 0.0, "len": 8.0, "wid": 1.7, "dmg": 20.0, "shake": 0.45, "w": "couch", "s": "lunge"},
	"kick":     {"windup": 0.32, "recover": 0.2, "start": 0.0, "len": 3.8, "wid": 2.4, "dmg": 10.0, "shake": 0.4, "w": "kick_back", "s": "kick"},
	"grab":     {"windup": 0.62, "recover": 0.7, "start": 0.2, "len": 4.4, "wid": 2.3, "dmg": 8.0, "shake": 0.3, "w": "reach_back", "s": "reach"},
	"counter":  {"windup": 0.34, "recover": 0.3, "start": -0.5, "len": 5.4, "wid": 5.0, "dmg": 16.0, "shake": 0.4, "w": "windup_sweep", "s": "strike_sweep"},
	"leap":     {"windup": 0.5,  "recover": 0.9, "start": -3.4, "len": 6.8, "wid": 6.8, "dmg": 26.0, "shake": 1.0, "w": "crouch", "s": "strike_over"},
}

# --- Poses: model-space extra rotations per bone (degrees, x/y/z), hips height offset ----------
# Skeleton space: up +Y, the figure faces -Z, its right is +X.
#   torso forward bend = -x; twist to its right = -y
#   right arm: raise = +z, swing forward = +y;  left arm: raise = -z, swing forward = -y
#   thigh forward = +x, knee bend = -x on the shin
const POSES := {
	"couch": {"hips": -0.2, "spine": Vector3(-10, -16, 0), "chest": Vector3(-6, -26, 0), "head": Vector3(10, 40, 0),
		"upper_arm.R": Vector3(0, 6, -24), "forearm.R": Vector3(0, 122, 16), "upper_arm.L": Vector3(0, -40, 10), "forearm.L": Vector3(0, -80, 0),
		"thigh.R": Vector3(-16, 0, 10), "shin.R": Vector3(-34, 0, 0), "thigh.L": Vector3(34, 0, -8), "shin.L": Vector3(-46, 0, 0)},
	"lunge": {"hips": -0.3, "spine": Vector3(-30, 12, 0), "chest": Vector3(-12, 24, 0), "head": Vector3(26, -30, 0),
		"upper_arm.R": Vector3(0, 72, 2), "forearm.R": Vector3(0, -20, 6), "upper_arm.L": Vector3(0, 30, 30), "forearm.L": Vector3(0, -30, 0),
		"thigh.R": Vector3(64, 0, 8), "shin.R": Vector3(-62, 0, 0), "thigh.L": Vector3(-34, 0, -8), "shin.L": Vector3(-14, 0, 0)},
	"kick_back": {"hips": -0.08, "spine": Vector3(6, 0, 0), "chest": Vector3(4, -14, 0), "head": Vector3(-4, 12, 0),
		"upper_arm.R": Vector3(0, 20, -20), "forearm.R": Vector3(0, 60, 18), "upper_arm.L": Vector3(0, -40, 10), "forearm.L": Vector3(0, -50, 0),
		"thigh.R": Vector3(74, 0, 6), "shin.R": Vector3(-104, 0, 0), "thigh.L": Vector3(-4, 0, -6), "shin.L": Vector3(-12, 0, 0)},
	"kick": {"hips": -0.06, "spine": Vector3(20, 0, 0), "chest": Vector3(10, 12, 0), "head": Vector3(-20, -8, 0),
		"upper_arm.R": Vector3(0, -20, 10), "forearm.R": Vector3(0, 60, 10), "upper_arm.L": Vector3(0, 10, -30), "forearm.L": Vector3(0, -40, 0),
		"thigh.R": Vector3(84, 0, 4), "shin.R": Vector3(-6, 0, 0), "thigh.L": Vector3(-14, 0, -6), "shin.L": Vector3(-10, 0, 0)},
	"reach_back": {"hips": -0.18, "spine": Vector3(-10, 24, 0), "chest": Vector3(-4, 34, 0), "head": Vector3(8, -48, 0),
		"upper_arm.R": Vector3(0, 10, -26), "forearm.R": Vector3(0, 60, 18), "upper_arm.L": Vector3(0, 20, -30), "forearm.L": Vector3(0, -50, 0),
		"thigh.R": Vector3(24, 0, 10), "shin.R": Vector3(-34, 0, 0), "thigh.L": Vector3(-16, 0, -10), "shin.L": Vector3(-22, 0, 0)},
	"reach": {"hips": -0.34, "spine": Vector3(-36, -16, 0), "chest": Vector3(-14, -30, 0), "head": Vector3(34, 36, 0),
		"upper_arm.R": Vector3(0, -30, -10), "forearm.R": Vector3(0, 60, 10), "upper_arm.L": Vector3(0, -58, 22), "forearm.L": Vector3(0, -4, 4),
		"thigh.R": Vector3(-20, 0, 10), "shin.R": Vector3(-24, 0, 0), "thigh.L": Vector3(58, 0, -8), "shin.L": Vector3(-58, 0, 0)},
	"hoist": {"hips": -0.04, "spine": Vector3(10, -8, 0), "chest": Vector3(8, -14, 0), "head": Vector3(-6, 18, 0),
		"upper_arm.R": Vector3(0, -10, -20), "forearm.R": Vector3(0, 40, 0), "upper_arm.L": Vector3(0, -66, -38), "forearm.L": Vector3(0, -12, -26),
		"thigh.R": Vector3(10, 0, 12), "shin.R": Vector3(-16, 0, 0), "thigh.L": Vector3(-8, 0, -12), "shin.L": Vector3(-10, 0, 0)},
	"rush": {"hips": -0.22, "spine": Vector3(-36, -14, 0), "chest": Vector3(-14, -30, 0), "head": Vector3(38, 34, 0),
		"upper_arm.R": Vector3(0, -34, -14), "forearm.R": Vector3(0, 40, 0), "upper_arm.L": Vector3(0, -70, 6), "forearm.L": Vector3(0, -70, 0),
		"thigh.R": Vector3(14, 0, 6), "shin.R": Vector3(-26, 0, 0), "thigh.L": Vector3(14, 0, -6), "shin.L": Vector3(-26, 0, 0)},
	"run": {"hips": -0.14, "spine": Vector3(-18, 0, 0), "chest": Vector3(-8, -10, 0), "head": Vector3(20, 10, 0),
		"upper_arm.R": Vector3(0, 0, -20), "forearm.R": Vector3(0, 52, 8), "upper_arm.L": Vector3(0, -30, 16), "forearm.L": Vector3(0, -60, 0),
		"thigh.R": Vector3(10, 0, 5), "shin.R": Vector3(-20, 0, 0), "thigh.L": Vector3(10, 0, -5), "shin.L": Vector3(-20, 0, 0)},
	"whirl": {"hips": -0.2, "spine": Vector3(-10, 6, 0), "chest": Vector3(-4, 10, 0), "head": Vector3(8, -10, 0),
		"upper_arm.R": Vector3(0, 30, -4), "forearm.R": Vector3(0, 12, 0), "upper_arm.L": Vector3(0, 20, -14), "forearm.L": Vector3(0, -10, 0),
		"thigh.R": Vector3(22, 0, 20), "shin.R": Vector3(-34, 0, 0), "thigh.L": Vector3(10, 0, -20), "shin.L": Vector3(-28, 0, 0)},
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
	"rise": {"hips": -0.36, "spine": Vector3(-14, 0, 0), "chest": Vector3(-4, 0, 0), "head": Vector3(10, 0, 0),
		"upper_arm.R": Vector3(0, 40, -20), "forearm.R": Vector3(0, 30, -30), "upper_arm.L": Vector3(0, -40, 20), "forearm.L": Vector3(0, -30, 30),
		"thigh.R": Vector3(70, 0, 10), "shin.R": Vector3(-80, 0, 0), "thigh.L": Vector3(10, 0, -8), "shin.L": Vector3(-60, 0, 0)},
	"strain": {"hips": -0.2, "spine": Vector3(16, 0, 0), "chest": Vector3(14, 0, 0), "head": Vector3(-26, 0, 0),
		"upper_arm.R": Vector3(0, -30, -60), "forearm.R": Vector3(0, -20, -10), "upper_arm.L": Vector3(0, 30, 60), "forearm.L": Vector3(0, 20, 10),
		"thigh.R": Vector3(30, 0, 14), "shin.R": Vector3(-40, 0, 0), "thigh.L": Vector3(-6, 0, -14), "shin.L": Vector3(-20, 0, 0)},
	"tear": {"hips": -0.1, "spine": Vector3(14, 0, 0), "chest": Vector3(10, 0, 0), "head": Vector3(-20, 0, 0),
		"upper_arm.R": Vector3(0, 10, 160), "forearm.R": Vector3(0, 0, 70), "upper_arm.L": Vector3(0, -10, -160), "forearm.L": Vector3(0, 0, -70),
		"thigh.R": Vector3(10, 0, 10), "shin.R": Vector3(-14, 0, 0), "thigh.L": Vector3(-10, 0, -10), "shin.L": Vector3(-10, 0, 0)},
	"command": {"hips": -0.06, "spine": Vector3(-6, 0, 0), "chest": Vector3(-4, 14, 0), "head": Vector3(6, -10, 0),
		"upper_arm.R": Vector3(0, 45, -22), "forearm.R": Vector3(0, 55, 18), "upper_arm.L": Vector3(0, -95, 40), "forearm.L": Vector3(0, -10, 0),
		"thigh.R": Vector3(10, 0, 9), "shin.R": Vector3(-16, 0, 0), "thigh.L": Vector3(-12, 0, -9), "shin.L": Vector3(-12, 0, 0)},
	"salute": {"hips": -0.02, "spine": Vector3(-2, 0, 0), "chest": Vector3(0, 0, 0), "head": Vector3(4, 0, 0),
		"upper_arm.R": Vector3(0, 70, 40), "forearm.R": Vector3(0, 60, 70), "upper_arm.L": Vector3(0, -20, -5), "forearm.L": Vector3(0, -10, 0),
		"thigh.R": Vector3(0, 0, 4), "shin.R": Vector3(0, 0, 0), "thigh.L": Vector3(0, 0, -4), "shin.L": Vector3(0, 0, 0)},
}
const SWORD_GUARD_DIR := Vector3(0.0, 0.42, -1.0)   # in "guard", the blade points forward and up

var colossus := false
const COLOSSUS_TOP := 1.90          # crown of the helm, below its spikes
func setup(game, visual: Node3D) -> bool:
	colossus = ResourceLoader.exists(COLOSSUS) and not "--old-cast" in OS.get_cmdline_user_args()
	var body: String = preload("res://scripts/character/cast_look.gd").newest(COLOSSUS) if colossus else RIGGED
	if not ResourceLoader.exists(body):
		return false
	g = game
	feel = not Feel.off()
	var split := body.trim_suffix(".glb") + "_parts.glb"      # the same body with its plates loose (tools/blender/people/sentinel_parts.py)
	if feel and ResourceLoader.exists(split):
		body = split
	model = (load(body) as PackedScene).instantiate() as Node3D
	for m in model.find_children("part_*", "MeshInstance3D", true, false):
		parts[String(m.name).trim_prefix("part_")] = m
	model.name = "SentinelSamurai"
	var found := model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		model.free()
		return false
	skel = found[0] as Skeleton3D
	fb.setup(g, skel, FLESH, "sentinel")
	var top := COLOSSUS_TOP if colossus else 0.0
	for m in model.find_children("*", "MeshInstance3D", true, false):
		if not colossus:
			top = maxf(top, (m as MeshInstance3D).get_aabb().end.y)
	model.scale = Vector3.ONE * (HEIGHT / maxf(top, 0.1))
	model.position = Vector3(0.0, FEET_Y, 0.0)
	visual.add_child(model)
	if colossus:
		preload("res://scripts/character/cast_look.gd").apply(model)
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
	_build_halo()
	# The blade keeps a fixed grip: its rest orientation is solved from the guard pose.
	var d_hand := _delta_of("hand.R", POSES["guard"])
	var want := Basis.looking_at(SWORD_GUARD_DIR.normalized(), Vector3.UP).get_rotation_quaternion()
	sword_rest = d_hand.inverse() * want
	_load_moves()
	tele_line = _mark(ATTACKS["overhead"]["wid"], ATTACKS["overhead"]["len"], "overhead")
	tele_wide = _mark(ATTACKS["sweep"]["wid"], ATTACKS["sweep"]["len"], "sweep")
	tele_area = _mark(ATTACKS["leap"]["wid"], ATTACKS["leap"]["len"], "leap", true)
	for tn in [tele_line, tele_wide, tele_area]:
		(tn as Node3D).visible = false
	return true

func free_fx() -> void:
	trail_off()
	if music != null and is_instance_valid(music):
		music.leave()
	music = null
	if is_instance_valid(strands):
		strands.queue_free()
	_free_lash()
	if is_instance_valid(lane):
		lane.queue_free()
	if g.combat != null and g.combat.giant != null:
		g.combat.giant.stop()
	for tn in [tele_line, tele_wide, tele_area]:
		if is_instance_valid(tn):
			(tn as Node3D).queue_free()
	_free_chains()
	for hb in halo_blades:
		if hb.has("tele") and is_instance_valid(hb["tele"]):
			(hb["tele"] as Node).queue_free()
		if hb["state"] != "halo" and is_instance_valid(hb["node"]):
			(hb["node"] as Node).queue_free()
	halo_blades.clear()
	if is_instance_valid(g) and g.motion_lock and state == FINISHER:
		g.motion_lock = false

# --- Its fencing: a great-sword school's own moves, played as they were performed --------------------
## scripts and data stay the same without the file (`--no-mixamo`): the drawn POSES above take over.
const MOVES := "res://assets/characters/mixamo/sentinel.glb"
## How the haft lies in the right fist, for a hand at rest (measured by tools/blender/people/mixamo.py).
const BLADE := Vector3(0.396, 0.153, -0.906)
const EDGE := Vector3(0.577, -0.817, 0.0)
var moves := {}                # name -> {"len", "rot": {bone: track}, "hips": track, "a": Animation}
var clip := ""
var clip_t := 0.0
var clip_v := 1.0
var clip_loop := false
var clip_lo := 0.0             # a loop may be a stretch of it
var clip_hi := 0.0
var warp: Array = []           # [from, to] while a wind-up is stretched over its time
var mix := 1.0
var mix_len := 0.15
var snap := {}
var snap_h := Vector3.ZERO
var hips_v := Vector3.ZERO
var grip := Quaternion.IDENTITY
var haft := Quaternion.IDENTITY
var trail = null

func _load_moves() -> void:
	haft = sword_rest
	if not colossus or OS.get_cmdline_user_args().has("--no-mixamo") or OS.get_cmdline_user_args().has("--cast1") or not ResourceLoader.exists(MOVES):
		return
	var b := BLADE.normalized()
	var x := (EDGE - b * EDGE.dot(b)).normalized()
	grip = Basis(x, (-b).cross(x), -b).get_rotation_quaternion()
	var n := (load(MOVES) as PackedScene).instantiate()
	var ap: AnimationPlayer = n.find_children("*", "AnimationPlayer", true, false)[0]
	for nm in ap.get_animation_list():
		var a := ap.get_animation(nm)
		var m := {"a": a, "len": a.length, "rot": {}, "hips": -1}
		for i in a.get_track_count():
			var bone := String(a.track_get_path(i).get_concatenated_subnames())
			if a.track_get_type(i) == Animation.TYPE_ROTATION_3D and bones.has(bone):
				m["rot"][bone] = i
			elif a.track_get_type(i) == Animation.TYPE_POSITION_3D and bone == "hips":
				m["hips"] = i
		moves[String(nm)] = m
	n.free()
	trail = preload("res://scripts/combat/impact_fx.gd").SwordTrail.new()
	trail.max_age = 0.2
	if feel:
		trail.ribbon = true
		trail.max_age = Feel.TRAIL_LIFE
	trail.color = Color(0.86, 0.80, 1.0, 0.5)
	g.world_root.add_child(trail)

## `from` in frames of the move (30 a second).
func _play(n: String, from := 0.0, v := 1.0, blend := 0.14, loop := false, hi := 0.0) -> void:
	if not moves.has(n):
		return
	snap = cur.duplicate()
	snap_h = hips_v
	mix = 0.0
	mix_len = blend
	clip = n
	clip_t = from / 30.0
	clip_v = v
	clip_loop = loop
	clip_lo = clip_t if hi > 0.0 else 0.0
	clip_hi = hi / 30.0 if hi > 0.0 else float(moves[n]["len"])
	warp = []

func _keep(n: String, v: float, blend := 0.24) -> void:
	if clip == n and clip_loop:
		clip_v = lerpf(clip_v, v, 0.1)
	else:
		_play(n, 0.0, v, blend, true)

func _clip_done(early := 0.2) -> bool:
	return clip == "" or clip_loop or clip_t >= clip_hi - early

## The body as the move has it now, in the pose layer's own terms, so either can blend into the other.
func _sample(delta: float) -> void:
	var m: Dictionary = moves[clip]
	if warp.is_empty():
		clip_t += delta * clip_v
		if clip_loop and clip_t > clip_hi:
			clip_t = clip_lo + fposmod(clip_t - clip_lo, maxf(0.05, clip_hi - clip_lo))
			if clip_hi < float(m["len"]) - 0.01:      # a stretch does not end as it began: roll into it
				snap = cur.duplicate()
				snap_h = hips_v
				mix = 0.0
				mix_len = 0.07
	clip_t = clampf(clip_t, 0.0, float(m["len"]))
	mix = minf(1.0, mix + delta / maxf(0.01, mix_len))
	var k := smoothstep(0.0, 1.0, mix)
	var a: Animation = m["a"]
	var gl := {}
	var d := {}
	for i in order:
		var nm := skel.get_bone_name(i)
		var p: int = parent_of[i]
		var local: Quaternion = a.rotation_track_interpolate(m["rot"][nm], clip_t) if m["rot"].has(nm) else skel.get_bone_rest(i).basis.get_rotation_quaternion()
		gl[i] = local if p < 0 else (gl[p] as Quaternion) * local
		d[i] = (gl[i] as Quaternion) * (rest_rot[i] as Quaternion).inverse()
		var ex: Quaternion = (d[i] as Quaternion) if p < 0 else (d[p] as Quaternion).inverse() * (d[i] as Quaternion)
		cur[nm] = ex.normalized() if k >= 1.0 or not snap.has(nm) else (snap[nm] as Quaternion).slerp(ex.normalized(), k)
	var h := Vector3.ZERO
	if int(m["hips"]) >= 0:
		h = a.position_track_interpolate(int(m["hips"]), clip_t) - (rest_pos[order[0]] as Vector3)
	hips_v = snap_h.lerp(h, k)

## Each blow: the move, where its wind-up starts and the frame the blade goes through him.
const BLOWS := {"slash": ["Cut", 2, 19], "back": ["Step", 9, 22], "overhead": ["Heavy", 0, 26], "sweep": ["Step", 0, 22], "stomp": ["Low", 0, 15], "thrust": ["Poke", 2, 16],
	"kick": ["Kick", 4, 16], "counter": ["Cut", 8, 19], "leap": ["Leap", 0, 20], "reel": ["Spin", 0, 30]}
func _blow_clip(a: String) -> void:
	if moves.is_empty():
		return
	var b: Array = BLOWS.get(a, [])
	if b.is_empty():
		clip = ""            # a chain thrown, a hand put out: the drawn poses
		return
	# Cuts that follow one another are one long movement, as they were performed.
	if a == "slash" and not seq.is_empty() and seq[0] == "back":
		b = ["Chain", 5, 23]
	elif a == "back" and clip == "Chain":
		b = ["Chain", 30, 51]
	elif a == "overhead" and clip == "Chain" and clip_t > 1.6:
		b = ["Chain", 58, 78]
	if clip == String(b[0]) and clip_t * 30.0 < float(b[2]) - 6.0 and clip_t > 0.3:
		warp = [clip_t, float(b[2]) / 30.0]
		return
	_play(String(b[0]), float(b[1]), 1.0, 0.13)
	warp = [clip_t, float(b[2]) / 30.0]

## What its body does, state by state. Blows and hurts were set going when they began.
func _drive(delta: float, moving: bool, gait: float) -> bool:
	if moves.is_empty():
		return false
	match state:
		PAIRED:
			pass
		INTRO when feel:
			if clip not in ["KneelIdle", "KneelOut", "Power"]:
				_play("KneelIdle", 0.0, 0.7, 0.01, true)
		INTRO:
			if chained and clip != "KneelIdle" and clip != "KneelOut":
				_play("KneelIdle", 0.0, 0.8, 0.01, true)
			elif chained and clip == "KneelIdle" and t > (2.1 if cine_intro else 0.75):
				_play("KneelOut", 0.0, 0.55 if cine_intro else 0.9, 0.3)
			elif not chained and clip != "Power":
				_play("Power", 6.0, 1.5, 0.25)
		CHASE:
			var busy := not _clip_done(0.25) and clip != "" and not clip_loop
			if moving:
				if not busy or clip_t > 0.3 and gait > 3.0:
					if absf(side_v) > 0.2:
						_keep("StrafeR" if side_v > 0.0 else "StrafeL", gait / 3.9)
					else:
						_keep("Run" if gait > 5.4 else "Walk", gait / (11.0 if gait > 5.4 else 3.2))
			elif not busy:
				_keep("Idle", 1.0, 0.3)
		WINDUP:
			if warp.size() == 2:
				var r := clampf(t / _wind(attack), 0.0, 1.0)
				clip_t = lerpf(warp[0], warp[1], _cock(r) if feel and not chained_blow else r if attack in ["slash", "back", "counter", "kick"] else 0.76 * r + 0.24 * pow(r, 5.0))      # the great ones hang before they fall
		AIR:
			if clip != "":
				warp = [0.0, 0.0]
				clip_t = lerpf(20.0, 33.0, clampf(t / 0.46, 0.0, 1.0)) / 30.0
		STRIKE, RECOVER:
			if not warp.is_empty():
				warp = []
				clip_v = 1.0
		RUSH:
			if step == 0:
				if clip != "GuardIn":
					_play("GuardIn", 0.0, 0.8, 0.2)
			else:
				_keep("Run", 1.35, 0.12)
		SPIN:
			if step == 0:
				if clip != "Spin":
					_play("Spin", 0.0, 0.42, 0.2)
			elif not clip_loop:
				_play("Spin", 6.0, 32.0 / 30.0 / TURN, 0.06, true, 38.0)
		HOLD:
			clip = ""
		STAGGER:
			var left := 1.5 - t
			if open_len >= 2.0:
				if clip not in ["Gut", "KneelIn", "KneelIdle", "KneelOut"]:
					_play("KneelIn", 0.0, 1.1, 0.12)
					if feel and open_len >= 3.0:
						_prop()
				elif clip == "KneelIn" and _clip_done(0.02):
					_play("KneelIdle", 0.0, 1.0, 0.1, true)
				elif clip == "KneelIdle" and left < 0.6:
					_unprop()
					_play("KneelOut", 0.0, 1.1, 0.15)
			elif clip != "Reel" and clip != "Gut":
				_play("Reel" if open_len > 1.2 else "Gut", 0.0, clampf(1.9 / open_len, 0.9, 1.7) if open_len > 1.2 else 1.3, 0.06)
		KNEEL:
			if clip != "Cast":
				_play("Cast", 40.0, 1.35, 0.2)
		BROKEN, FINISHER:
			if clip not in ["KneelIn", "KneelIdle"]:
				_play("KneelIn", 0.0, 1.0, 0.15)
			elif clip == "KneelIn" and _clip_done(0.02):
				_play("KneelIdle", 0.0, 0.7, 0.1, true)
		BACK:
			_keep("Back", 2.2, 0.1)
	if clip == "":
		return false
	_sample(delta)
	return true

const TURN := 0.46             # one turn of the whirl
var side_v := 0.0              # how it is stepping round him: + its right
var side_t := 0.0
var open_len := 1.5
var blocks := 0
var guard_cd := 2.0
var flinch_cd := 0.0
var rash := 0.0                # how recklessly he is cutting at it
var struck := "light"

func guarding() -> bool:
	return state == GUARD

func dist_k() -> float:
	return g.player.global_position.distance_to((g.enemy as Node3D).global_position)

func view_bias() -> float:
	if feel and attack == "leap" and state in [WINDUP, AIR, STRIKE]:
		return 2.6
	return 1.6 if state in [SPIN, RUSH, AIR] or state == WINDUP and attack in ["leap", "reel", "lash"] else -0.3 if state in [HOLD, BROKEN] else 0.0

## He is cutting at it and it has its hands free: it takes the cut on the haft.
func _wary(dist: float, to_dir: Vector3) -> bool:
	var c = g.combat
	if moves.is_empty() or guard_cd > 0.0 or dist > 5.2 or c.atk == "" or c.atk_t > 0.16 or c.duel.broken_t > 0.0 or (-(g.enemy as Node3D).global_basis.z).dot(to_dir) < 0.35:
		return false
	guard_cd = 0.5
	if randf() > 0.3 + rash * 0.16:
		return false
	_hide_teles()
	seq.clear()
	combo_left = 0
	state = GUARD
	t = 0.0
	blocks = 0
	_play("GuardIn", 5.0, 1.8, 0.07)
	return true

func _guard(delta: float, dist: float, to_dir: Vector3) -> void:
	var e: CharacterBody3D = g.enemy
	var f := (-e.global_basis.z).slerp(to_dir, 1.0 - exp(-delta * 3.0))      # it turns slower than he can step: there is a way round
	e.look_at(e.global_position + Vector3(f.x, 0.0, f.z), Vector3.UP)
	if clip == "GuardIn" and _clip_done(0.02) or clip == "GuardHit" and _clip_done(0.1):
		_play("Guard", 0.0, 1.0, 0.12, true)
	if t > 1.05:
		guard_cd = randf_range(3.0, 5.0)
		if dist < 6.0 and randf() < 0.6:
			_start("thrust" if dist > 3.6 else "counter", to_dir)
		else:
			state = CHASE
			t = 0.0
			cooldown = 0.2
			_play("GuardOut", 0.0, 1.4, 0.1)

## A cut meets the haft. Three are too many: the third is answered.
func _blocked() -> void:
	blocks += 1
	t = minf(t, 0.35)
	var k: Vector3 = g.player.global_position
	var e: Vector3 = (g.enemy as Node3D).global_position
	var away := ((k - e) * Vector3(1, 0, 1)).normalized()
	var where: Vector3 = weapon_at(g.combat._hilt(), g.combat._tip()) if feel else k.lerp(e, 0.55) + Vector3.UP * 0.7
	g.combat.fx.burst("metal", where, away, 1.0)
	if feel:
		g.combat.weigh("light")
		fb.fling_v += 3.0
	g.combat.sfx("parry", k, -4.0, randf_range(0.7, 0.8))
	g.push_vel += away * 4.5
	recoil(0.7)
	_play("GuardHit", 2.0, 1.5, 0.04)
	if blocks >= 2 and (blocks >= 3 or randf() < 0.55):
		guard_cd = randf_range(3.5, 5.5)
		_say("counter", "THE SENTINEL:  \"Reckless.\"")
		_start("counter", away)

func _flinch(dir: Vector3, heavy: bool) -> void:
	flinch_cd = (Feel.REEL_AGAIN if feel else 2.4) if heavy else 1.1
	if heavy:
		state = FLINCH
		t = 0.0
		seq.clear()
		combo_left = 0
		strike_dir = dir
	_play("HitA" if heavy else "HitB", 3.0, 1.7 if heavy else 2.0, 0.05)

func _depth(i: int) -> int:
	var d := 0
	var p: int = parent_of[i]
	while p >= 0:
		d += 1
		p = parent_of[p]
	return d

func _build_sword() -> void:
	# The oath-halberd: a long iron-bound haft, a crescent axe with a corrupted edge, a top spike
	# and a back hook. Authored in metres along -Z from the grip.
	sword = Node3D.new()
	sword.name = "OathHalberd"
	skel.add_child(sword)
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("#5c6474")
	steel.metallic = 0.85
	steel.roughness = 0.34
	edge_mat = StandardMaterial3D.new()
	edge_mat.albedo_color = Color("#2a1038")
	edge_mat.emission_enabled = true
	edge_mat.emission = Color("#b45cff")
	edge_mat.emission_energy_multiplier = 1.2
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color("#2a1e16")
	wood.roughness = 0.8
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("#8a6a2a")
	gold.metallic = 0.9
	gold.roughness = 0.4
	var s := 1.18 / model.scale.x
	var haft := CylinderMesh.new()
	haft.top_radius = 0.05 * s
	haft.bottom_radius = 0.055 * s
	haft.height = 4.0 * s
	haft.radial_segments = 8
	var hm := MeshInstance3D.new()
	hm.mesh = haft
	hm.material_override = wood
	hm.rotation_degrees.x = 90.0
	hm.position = Vector3(0, 0, -1.3) * s
	sword.add_child(hm)
	for zz in [0.55, -0.5, -1.6, -2.7]:
		var band := CylinderMesh.new()
		band.top_radius = 0.07 * s
		band.bottom_radius = 0.07 * s
		band.height = 0.09 * s
		var bmi := MeshInstance3D.new()
		bmi.mesh = band
		bmi.material_override = gold
		bmi.rotation_degrees.x = 90.0
		bmi.position = Vector3(0, 0, zz) * s
		sword.add_child(bmi)
	# Crescent axe (a fan of tapered plates), edge strip, spike, hook.
	for k in range(5):
		var a := deg_to_rad(-40.0 + k * 20.0)
		var off := Vector3(0.34 + 0.18 * cos(a), 0.0, -3.05 + 0.42 * sin(a))
		_box(Vector3(0.36, 0.035, 0.26) * s, off * s, steel, Vector3(0, -rad_to_deg(a) * 0.6, 0))
	_box(Vector3(0.05, 0.05, 0.95) * s, Vector3(0.62, 0, -3.05) * s, edge_mat)
	var spike := CylinderMesh.new()
	spike.top_radius = 0.0
	spike.bottom_radius = 0.07 * s
	spike.height = 0.8 * s
	spike.radial_segments = 4
	var smi := MeshInstance3D.new()
	smi.mesh = spike
	smi.material_override = steel
	smi.rotation_degrees.x = -90.0
	smi.position = Vector3(0, 0, -3.7) * s
	sword.add_child(smi)
	_box(Vector3(0.36, 0.04, 0.08) * s, Vector3(-0.22, 0, -2.95) * s, steel, Vector3(0, 30, 0))
	_try_scanned_axe(s)

## The Sylvaxe (Fab, by Wrotzal), used only once its file is in the project (licence checked
## before it is copied in). It replaces the procedural halberd at the same reach: the model's
## haft runs +Y, so it is turned to -Z and scaled so the head sits where the crescent was
## (-2.6..-3.3 m), keeping every attack range unchanged. The corrupted edge strip stays.
const SCANNED_AXE := "res://assets/weapons/sylvaxe/scene.gltf"
func _try_scanned_axe(s: float) -> void:
	if not ResourceLoader.exists(SCANNED_AXE):
		return
	var ps := load(SCANNED_AXE) as PackedScene
	if ps == null:
		return
	for c in sword.get_children():
		if (c as MeshInstance3D) != null and (c as MeshInstance3D).material_override != edge_mat:
			(c as Node3D).visible = false
	var axe := ps.instantiate() as Node3D
	axe.name = "Sylvaxe"
	var k := 2.65 * s
	# Columns: model X -> -Y, haft +Y -> -Z (away from the grip), blade +Z -> +X (crescent side).
	var b := Basis(Vector3(0, -1, 0), Vector3(0, 0, -1), Vector3(1, 0, 0)).scaled(Vector3.ONE * k)
	axe.transform = Transform3D(b, Vector3(0.0, 0.0, -0.97 * s))
	sword.add_child(axe)
	if colossus and not "--cast1" in OS.get_cmdline_user_args():      # cold iron and old bronze, not olive
		for x in axe.find_children("*", "MeshInstance3D", true, false):
			var mi := x as MeshInstance3D
			for i in mi.mesh.get_surface_count():
				var m := mi.get_active_material(i) as BaseMaterial3D
				if m != null:
					m = m.duplicate()
					m.albedo_color = m.albedo_color * Color(0.82, 0.70, 0.98)
					m.roughness = maxf(m.roughness, 0.55)
					mi.set_surface_override_material(i, m)

func _box(size: Vector3, pos: Vector3, mat: Material, rot: Vector3 = Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	sword.add_child(mi)

# --- Chains ------------------------------------------------------------------------------------
const IronChain := preload("res://scripts/combat/iron_chain.gd")
var stumps: Array = []        # what still hangs from it once they have broken: [{c, bone}]
var cuffs: Array = []
var links_t := 0.0            # when the next one tears
var tearing := false

func _floor(x: float, z: float) -> float:
	return g.kit.gy(x, z) if g.kit != null else (g._feet(g.enemy) as Vector3).y

## Four chains from staples in the floor to its wrists and its collar.
func _build_chains() -> void:
	_free_chains()
	var e: Node3D = g.enemy
	var feet: Vector3 = g._feet(e)
	var stone: Material = preload("res://scripts/world/sanctuary/courtyard_art.gd").mat("hc_plain_dark")
	var spec := [[Vector3(-3.3, 0, -1.5), "hand.L", 1.2], [Vector3(3.3, 0, -1.5), "hand.R", 1.2], [Vector3(-2.7, 0, 2.8), "spine", 1.35], [Vector3(2.7, 0, 2.8), "spine", 1.35]]
	for c in spec:
		var anchor: Vector3 = feet + e.global_transform.basis * (c[0] as Vector3)
		anchor.y = _floor(anchor.x, anchor.z)
		var ring: Node3D = IronChain.staple(1.05, stone)
		g.world_root.add_child(ring)
		ring.global_position = anchor
		ring.rotation.y = e.rotation.y + float(anchor.x) * 0.7
		var from := anchor + Vector3.UP * 0.42
		var to := _bone_world(String(c[1]))
		var n := maxi(6, int(ceil(from.distance_to(to) * 1.16 / (IronChain.PITCH * float(c[2])))))
		var ch = IronChain.make(g.world_root, n, float(c[2]), _floor)
		ch.pin_a = from
		ch.pin_b = to
		ch.lay(from, to)
		chains.append({"anchor": from, "bone": c[1], "c": ch, "ring": ring, "whole": true})
	for b in ["hand.L", "hand.R"]:
		var at := BoneAttachment3D.new()
		at.bone_idx = int(bones.get(b, -1))
		if at.bone_idx < 0:
			at.free()
			continue
		skel.add_child(at)
		var k: float = 1.0 / maxf(0.0001, skel.global_transform.basis.get_scale().x)
		var cuff: Node3D = IronChain.shackle(0.17 * k, 0.085 * k)
		cuff.position = Vector3.DOWN * 0.10 * k
		at.add_child(cuff)
		cuffs.append(at)
	chained = true

func _bone_world(nm: String) -> Vector3:
	var i: int = bones.get(nm, -1)
	if i < 0:
		return (g.enemy as Node3D).global_position
	return skel.global_transform * skel.get_bone_global_pose(i).origin

func _update_chains(strain: float) -> void:
	if not chained or tearing:
		return
	var d: float = g.get_physics_process_delta_time()
	for c in chains:
		var ch = c["c"]
		var b := _bone_world(String(c["bone"]))
		# He takes the slack out of them hand over hand, then leans on them until they shake.
		var a: Vector3 = c["anchor"]
		ch.pin_b = b
		ch.pay(a.distance_to(b))
		if strain > 0.55 and randf() < strain * 0.5:
			ch.kick((b - a).cross(Vector3.UP).normalized() * randf_range(-1.0, 1.0) * 1.6 * strain)
			if ch.tight > 0.6 and randf() < 0.2:
				g.combat.fx.burst("metal", a, Vector3.UP, 0.35)
	_step_chains(d)

func _step_chains(d: float) -> void:
	for c in chains:
		if is_instance_valid(c["c"]):
			(c["c"] as Node3D).step(d)

## They go one after another, each at its own weak link. What was on it stays on it; what was in the floor falls down.
func _break_chains() -> void:
	if not chained:
		return
	chained = false
	tearing = true
	links_t = 0.0
	var feet: Vector3 = g._feet(g.enemy)
	g.cam_shake = maxf(g.cam_shake, 0.5)
	if g.has_method("play_rumble"):
		g.play_rumble()
	g.combat.fx.burst("dust", feet, Vector3.UP, 1.6)

func _tear(c: Dictionary) -> void:
	c["whole"] = false
	var ch = c["c"]
	var n: int = ch.p.size()
	var up := {"hand.L": 6, "hand.R": 5}.get(String(c["bone"]), 4) as int
	var k := clampi(n - 1 - up, 2, n - 3)
	var at: Vector3 = ch.p[k]
	var out: Vector3 = (at - g._feet(g.enemy)) * Vector3(1, 0, 1)
	out = out.normalized()
	var rest = ch.snap(k)
	ch.kick(out * randf_range(3.0, 5.0) + Vector3.UP * randf_range(2.0, 4.0), 0.1)
	ch.life = 40.0
	rest.pin_a = null
	# its own half is turned round: joint 0 is where it is held
	rest.p.reverse()
	rest.q.reverse()
	rest.pin_a = _bone_world(String(c["bone"]))
	rest.pin_b = null
	rest.kick(-out * 2.0 + Vector3.UP * 5.0, 0.2)
	stumps.append({"c": rest, "bone": c["bone"]})
	g.combat.fx.burst("metal", at, Vector3.UP + out * 0.4, 2.0)
	g.combat.fx.burst("stone", c["anchor"], Vector3.UP, 0.7)
	g.combat.sfx("chain_snap", at, 0.0, randf_range(0.85, 1.15))
	g.cam_shake = maxf(g.cam_shake, 0.35)

func _chains_live(delta: float) -> void:
	if tearing:
		links_t -= delta
		if links_t <= 0.0:
			links_t = randf_range(0.09, 0.17)
			var left := chains.filter(func(c): return c["whole"])
			if left.is_empty():
				tearing = false
			else:
				_tear(left[0])
		for c in chains:
			if c["whole"]:
				c["c"].pin_b = _bone_world(String(c["bone"]))
	if not chained:
		_step_chains(delta)
	for s in stumps:
		if is_instance_valid(s["c"]) and (s["c"] as Node3D).visible:
			s["c"].pin_a = _bone_world(String(s["bone"]))
			s["c"].step(delta)

func _free_chains() -> void:
	for c in chains:
		for n in [c["c"], c["ring"]]:
			if is_instance_valid(n):
				(n as Node).queue_free()
	for s in stumps:
		if is_instance_valid(s["c"]):
			(s["c"] as Node).queue_free()
	for n in cuffs:
		if is_instance_valid(n):
			(n as Node).queue_free()
	chains.clear()
	stumps.clear()
	cuffs.clear()
	chained = false
	tearing = false

# --- Halo and blades -----------------------------------------------------------------------
func _build_halo() -> void:
	var hi: int = bones.get("head", -1)
	if hi < 0:
		return
	var att := BoneAttachment3D.new()
	att.bone_name = skel.get_bone_name(hi)
	skel.add_child(att)
	halo = Node3D.new()
	halo.name = "OathHalo"
	att.add_child(halo)
	var s := 1.0 / model.scale.x
	halo.position = Vector3(0, 0.34, -0.40) * s      # behind the helm: the head bone looks along +Z
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("#8a6a36")
	gold.emission_enabled = true
	gold.emission = Color("#ffc65a")
	gold.emission_energy_multiplier = 0.10      # old gilt, not a lamp
	gold.roughness = 0.42
	gold.metallic = 1.0
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.62 * s
	tm.outer_radius = 0.7 * s
	tm.rings = 56
	ring.mesh = tm
	ring.material_override = gold
	ring.rotation_degrees.x = 90.0
	ring.name = "Ring"
	halo.add_child(ring)
	var made := _modelled("oath_halo")
	if made != null:          # the broken ring off the great gate, its swords standing out of it like rays
		ring.mesh = null
		ring.rotation_degrees.x = 0.0
		made.scale = Vector3.ONE * s * 0.92
		ring.add_child(made)
	for k in range(6):
		var a := TAU * float(k) / 6.0
		if made != null:
			a = PI * 0.5 - lerpf(-1.75, 2.0, float(k) / 5.0)
		var b := _make_halo_blade()
		halo.add_child(b)
		b.scale = Vector3.ONE * s
		b.position = Vector3(cos(a) * 0.66, sin(a) * 0.66, 0.0) * s
		b.rotation = Vector3(0.0, 0.0, a - PI * 0.5 if made == null else a + PI * 0.5)
		halo_blades.append({"node": b, "state": "halo", "t": 0.0})

## A piece made for him in the creature overhaul, or null (missing, or `--cast1`).
func _modelled(n: String) -> Node3D:
	var p := "res://assets/characters/cast/%s.glb" % n
	var flags := OS.get_cmdline_user_args()
	if not colossus or "--cast1" in flags or "--old-cast" in flags or not ResourceLoader.exists(p):
		return null
	return (load(p) as PackedScene).instantiate() as Node3D

func _make_halo_blade() -> Node3D:
	var b := Node3D.new()
	var made := _modelled("oath_blade")
	if made != null:
		b.add_child(made)
		return b
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color("#9aa4b8")
	steel.metallic = 0.9
	steel.roughness = 0.25
	steel.emission_enabled = true
	steel.emission = Color("#ffd27a")
	steel.emission_energy_multiplier = 0.25
	var bl := MeshInstance3D.new()
	var bm := PrismMesh.new()
	bm.size = Vector3(0.12, 0.9, 0.03)
	bl.mesh = bm
	bl.material_override = steel
	bl.position = Vector3(0, -0.45, 0)
	bl.rotation_degrees.z = 180.0
	b.add_child(bl)
	var gd := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(0.3, 0.05, 0.06)
	gd.mesh = gm
	gd.material_override = steel
	b.add_child(gd)
	return b

## Phase 2: the halo is torn free; its blades leave the ring and take up an orbit.
func _tear_halo() -> void:
	if halo == null:
		return
	var ring := halo.get_node_or_null("Ring") as Node3D
	if ring != null:
		ring.visible = false
	for hb in halo_blades:
		var n: Node3D = hb["node"]
		var gp := n.global_transform
		n.get_parent().remove_child(n)
		g.world_root.add_child(n)
		n.global_transform = gp
		n.scale = Vector3.ONE * 1.6
		hb["state"] = "orbit"
		hb["t"] = 0.0
	var feet: Vector3 = g._feet(g.enemy)
	g.combat.fx.ring(feet, 6.0, Color(0.8, 0.6, 1.0, 0.7), 0.5)
	g.cam_shake = maxf(g.cam_shake, 1.0)
	_shockwave_statues(2)

func _orbit_pos(k: int) -> Vector3:
	var feet: Vector3 = g._feet(g.enemy)
	var a := orbit_a + TAU * float(k) / maxf(1.0, float(halo_blades.size()))
	if phase == 3:      # planted round the court, turning slowly
		var q := ring_c + Vector3(cos(a * 0.25 + k * 0.75 * TAU / 7.0) * RING_R, 0.0, sin(a * 0.25 + k * 0.75 * TAU / 7.0) * RING_R)
		q.y = (g.kit.gy(q.x, q.z) if g.kit != null else ring_c.y) + 1.5
		return q
	return feet + Vector3(cos(a) * ORBIT_R, ORBIT_H + 0.35 * sin(orbit_a * 2.0 + k), sin(a) * ORBIT_R)

func _update_blades(delta: float, may_volley: bool) -> void:
	if halo_blades.is_empty() or (halo_blades[0]["state"] == "halo"):
		return
	orbit_a += delta * 0.9
	volley_cd = maxf(0.0, volley_cd - delta)
	var p: Vector3 = g.player.global_position
	for k in range(halo_blades.size()):
		var hb: Dictionary = halo_blades[k]
		var n: Node3D = hb["node"]
		hb["t"] = float(hb["t"]) + delta
		match String(hb["state"]):
			"orbit":
				var want := _orbit_pos(k)
				n.global_position = n.global_position.lerp(want, 1.0 - exp(-delta * 5.0))
				n.global_basis = Basis.looking_at(Vector3.DOWN, Vector3.FORWARD).rotated(Vector3.UP, orbit_a * 3.0 + k)
			"aim":
				var to: Vector3 = hb["to"]
				var dir: Vector3 = (to - n.global_position).normalized()
				n.global_basis = n.global_basis.slerp(Basis.looking_at(dir, Vector3.UP) * Basis(Vector3.RIGHT, -PI * 0.5), 1.0 - exp(-delta * 10.0))
				if hb.has("tele") and is_instance_valid(hb["tele"]):
					_warn(hb["tele"], "volley", clampf(float(hb["t"]) / 0.95, 0.0, 1.0))
				if float(hb["t"]) >= 0.95:
					hb["state"] = "fly"
					hb["t"] = 0.0
					hb["from"] = n.global_position
					hb["to"] = _block_point(n.global_position, to, hb)
			"fly":
				var a: Vector3 = hb["from"]
				var b: Vector3 = hb["to"]
				var dur := maxf(0.12, a.distance_to(b) / VOLLEY_SPEED)
				var k2 := clampf(float(hb["t"]) / dur, 0.0, 1.0)
				n.global_position = a.lerp(b, k2)
				if k2 >= 1.0:
					_land_blade(hb)
			"spent":
				if float(hb["t"]) > 1.4:
					hb["state"] = "orbit"
					hb["t"] = 0.0
	if may_volley and volley_cd <= 0.0 and not g.player_dead:
		var free: Array = []
		for hb in halo_blades:
			if hb["state"] == "orbit":
				free.append(hb)
		if free.size() > 0:
			var count := mini(free.size(), 3 if p.distance_to((g.enemy as Node3D).global_position) > 7.0 else 2)
			for q in range(count):
				var hb: Dictionary = free[q]
				var lead: Vector3 = g.player.velocity * 0.35 * float(q)
				var tgt := Vector3(p.x, p.y - KAEL_HALF + 0.05, p.z) + Vector3(lead.x, 0, lead.z) + Vector3(randf_range(-0.6, 0.6), 0, randf_range(-0.6, 0.6)) * float(q)
				hb["state"] = "aim"
				hb["t"] = -0.18 * float(q)
				hb["to"] = tgt
				if not hb.has("tele") or not is_instance_valid(hb["tele"]):
					hb["tele"] = _mark(1.1, 8.0, "volley")
				var tn: Node3D = hb["tele"]
				var flat: Vector3 = tgt - (hb["node"] as Node3D).global_position
				flat.y = 0.0
				var dirf := flat.normalized() if flat.length() > 0.1 else Vector3.FORWARD
				tn.global_position = tgt - dirf * 3.5 + Vector3(0, 0.02, 0)
				tn.rotation = Vector3(0.0, atan2(-dirf.x, -dirf.z), 0.0)
				tn.visible = true
				hb["dir"] = dirf
			volley_cd = 4.2 if dist_k() > 6.0 else 6.5      # up close it is the halberd's fight
			_say("volley", "THE SENTINEL:  \"Seven swore. Seven still answer.\"")

## Where a hurled blade stops: the target, or the first oath-statue in its way.
func _block_point(a: Vector3, b: Vector3, hb: Dictionary) -> Vector3:
	hb.erase("hit_statue")
	var space: PhysicsDirectSpaceState3D = g.player.get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(a, b + (b - a).normalized() * 0.3)
	q.exclude = [g.player.get_rid(), (g.enemy as CollisionObject3D).get_rid()]
	var hit := space.intersect_ray(q)
	if hit.is_empty():
		return b
	var st := _statue_of(hit["collider"])
	if st != null:
		hb["hit_statue"] = st
		return hit["position"]
	return b

func _land_blade(hb: Dictionary) -> void:
	var n: Node3D = hb["node"]
	hb["state"] = "spent"
	hb["t"] = 0.0
	if hb.has("tele") and is_instance_valid(hb["tele"]):
		(hb["tele"] as Node3D).visible = false
	var at := n.global_position
	g.combat.fx.burst("stone", at, Vector3.UP, 1.0)
	g.combat.fx.burst("dust", at, Vector3.UP, 1.0)
	g.combat.sfx("hit_stone", at, -2.0, 0.8)
	g.cam_shake = maxf(g.cam_shake, 0.14)
	if hb.has("hit_statue"):
		_hit_statue(hb["hit_statue"])
		return
	# Damage along the last stretch of the throw (the telegraphed strip) and at the impact.
	var p: Vector3 = g.player.global_position
	var dir: Vector3 = hb.get("dir", Vector3.FORWARD)
	var rel := Vector3(p.x - at.x, 0.0, p.z - at.z)
	var along := rel.dot(dir)
	var side := absf(rel.dot(dir.cross(Vector3.UP)))
	if g.player_iframes <= 0.0 and ((along > -7.5 and along < 0.8 and side < 0.75) or rel.length() < 1.1):
		g.boss_blow(_hit(VOLLEY_DMG), dir, {"heavy": false, "ranged": true})

# --- Oath-statues (built by courtyard.gd, group "sentinel_arena_statue") ----------------------
func _statues() -> Array:
	return g.get_tree().get_nodes_in_group("sentinel_arena_statue")

func _statue_of(collider) -> Node3D:
	var n: Node = collider
	while n != null:
		if n.is_in_group("sentinel_arena_statue"):
			return n as Node3D
		n = n.get_parent()
	return null

func _hit_statue(st: Node3D) -> void:
	if not is_instance_valid(st) or st.get_meta("down", false):
		return
	var hp: int = int(st.get_meta("hp", 2)) - 1
	st.set_meta("hp", hp)
	if hp <= 0:
		_topple(st)
	else:
		var tw := st.create_tween()
		var base := st.rotation_degrees
		tw.tween_property(st, "rotation_degrees", base + Vector3(4.0, 0, 0), 0.08)
		tw.tween_property(st, "rotation_degrees", base, 0.25)

func _topple(st: Node3D) -> void:
	if st.get_meta("down", false):
		return
	st.set_meta("down", true)
	var tw := st.create_tween()
	tw.tween_property(st, "rotation_degrees:x", 84.0, 1.0).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		var at: Vector3 = st.global_position + st.global_basis.y * 2.0
		g.combat.fx.burst("stone", at, Vector3.UP, 2.4)
		g.cam_shake = maxf(g.cam_shake, 0.45))

func _shockwave_statues(count: int) -> void:
	var standing: Array = []
	for st in _statues():
		if not (st as Node3D).get_meta("down", false):
			standing.append(st)
	standing.sort_custom(func(a, b): return (a as Node3D).global_position.distance_to(g.player.global_position) > (b as Node3D).global_position.distance_to(g.player.global_position))
	for q in range(mini(count, standing.size())):
		_topple(standing[q])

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
		e.position = Vector3(side * 0.034, 0.128, 0.100) if colossus else Vector3(side * 0.045, 0.05, 0.12) * s   # in the slit of the helm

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
	hips_off = float(pose.get("hips", 0.0)) * HIPS_K
	hips_off_target = hips_off
	hips_v = Vector3(0.0, hips_off / model.scale.y, 0.0)

func _blend_to(pose: Dictionary, rate: float, delta: float) -> void:
	var k := 1.0 - exp(-rate * delta)
	for i in skel.get_bone_count():
		var nm := skel.get_bone_name(i)
		var want := _extra(pose, nm)
		var c: Quaternion = cur.get(nm, Quaternion.IDENTITY)
		cur[nm] = c.slerp(want, k)
	hips_off = lerpf(hips_v.y * model.scale.y, float(pose.get("hips", 0.0)) * HIPS_K, k)
	hips_v = hips_v.lerp(Vector3(0.0, float(pose.get("hips", 0.0)) * HIPS_K / model.scale.y, 0.0), k)

## Struck, its whole weight moves: a spring through the trunk, on top of whatever pose it is in.
const REC := {"spine": 0.5, "chest": 0.55, "head": -0.5}
var rec := Vector3.ZERO
var recv := Vector3.ZERO
func recoil(k: float) -> void:
	if not is_instance_valid(g.enemy):
		return
	var d: Vector3 = (g.enemy as Node3D).global_basis.orthonormalized().inverse() * (((g.enemy as Node3D).global_position - g.player.global_position) * Vector3(1, 0, 1)).normalized()
	recv += Vector3.UP.cross(d) * 4.4 * k + Vector3.UP * randf_range(-2.6, 2.6) * k

func _apply() -> void:
	var dt := minf(0.05, g.get_process_delta_time()) if is_instance_valid(g) else 0.016
	recv += (-rec * 95.0 - recv * 9.0) * dt
	rec = (rec + recv * dt).limit_length(0.55)
	if feel:
		_tick_feel(dt)
	var d := {}
	var gr := {}
	for i in order:
		var nm := skel.get_bone_name(i)
		var p: int = parent_of[i]
		var dp: Quaternion = d[p] if p >= 0 else Quaternion.IDENTITY
		d[i] = dp * (cur.get(nm, Quaternion.IDENTITY) as Quaternion)
		if REC.has(nm) and rec.length() > 0.004:
			d[i] = Quaternion(rec.normalized(), rec.length() * float(REC[nm])) * (d[i] as Quaternion)
		if feel:
			d[i] = fb.over(nm, d[i])
		gr[i] = (d[i] as Quaternion) * (rest_rot[i] as Quaternion)
		var local: Quaternion = gr[i] if p < 0 else (gr[p] as Quaternion).inverse() * (gr[i] as Quaternion)
		skel.set_bone_pose_rotation(i, local)
		if p < 0:
			skel.set_bone_pose_position(i, (rest_pos[i] as Vector3) + hips_v + Vector3.DOWN * 0.05 * maxf(0.0, fb.buck[0] + fb.buck[1]))
	if feel:
		_arms()
	var hand: int = bones.get("hand.R", -1)
	if hand >= 0 and is_instance_valid(sword):
		var hp := skel.get_bone_global_pose(hand)
		haft = haft.slerp(grip if clip != "" else sword_rest, 1.0 if clip != "" and mix >= 1.0 else 0.25)
		sword.transform = Transform3D(Basis((d[hand] as Quaternion) * haft), hp.origin)
		if plant_w > 0.0 and feel:
			if plant != null:
				last_plant = plant
			sword.global_transform = sword.global_transform.orthonormalized().interpolate_with((last_plant as Transform3D).orthonormalized(), smoothstep(0.0, 1.0, plant_w)).scaled_local(skel.global_basis.get_scale())
		if trail != null:
			var s := 1.18 / model.scale.x
			var at := skel.global_transform * sword.transform
			trail.active = state in [STRIKE, AIR] or state == RECOVER and t < 0.16 or state == SPIN and step == 1 or state == WINDUP and warp.size() == 2 and t > _wind(attack) - 0.1
			trail.push(at * (Vector3(0, 0, -1.9) * s), at * (Vector3(0, 0, -3.5) * s))
			trail.tick(dt)

## Target pose with layered motion: a heavy, speed-matched stride (one step per ~2 m), the knee
## folding on the swinging leg, hips dipping twice per cycle, the free arm counter-swinging and
## the torso counter-twisting; each footfall shakes the ground a little. Breathing when still.
func _pose_for(name: String, moving: bool, delta: float, speed: float = 2.4) -> Dictionary:
	var pose: Dictionary = (POSES[name] as Dictionary).duplicate()
	if moving:
		var hard := clampf((speed - 3.6) / 5.0, 0.0, 1.0)      # 0 a tread, 1 a run
		walk_phase += delta * speed / lerpf(2.2, 3.7, hard) * PI
		var s := sin(walk_phase)
		var c := cos(walk_phase)
		pose["thigh.R"] = (pose.get("thigh.R", Vector3.ZERO) as Vector3) + Vector3(lerpf(24.0, 44.0, hard) * s, 0, 0)
		pose["thigh.L"] = (pose.get("thigh.L", Vector3.ZERO) as Vector3) + Vector3(-lerpf(24.0, 44.0, hard) * s, 0, 0)
		pose["shin.R"] = (pose.get("shin.R", Vector3.ZERO) as Vector3) + Vector3(-lerpf(46.0, 88.0, hard) * maxf(0.0, c), 0, 0)
		pose["shin.L"] = (pose.get("shin.L", Vector3.ZERO) as Vector3) + Vector3(-lerpf(46.0, 88.0, hard) * maxf(0.0, -c), 0, 0)
		pose["chest"] = (pose.get("chest", Vector3.ZERO) as Vector3) + Vector3(0, -lerpf(7.0, 15.0, hard) * s, 0)
		pose["spine"] = (pose.get("spine", Vector3.ZERO) as Vector3) + Vector3(-3.0, 0, 2.5 * s)
		pose["upper_arm.L"] = (pose.get("upper_arm.L", Vector3.ZERO) as Vector3) + Vector3(0, -lerpf(16.0, 40.0, hard) * s, 0)
		pose["hips"] = float(pose.get("hips", 0.0)) - lerpf(0.035, 0.07, hard) * absf(s)
		# Footfall: when a foot plants (|sin| crosses its low), a small shake near Kael.
		var foot := absf(s)
		if step_prev > 0.15 and foot <= 0.15 and is_instance_valid(g.player) and g.player.global_position.distance_to((g.enemy as Node3D).global_position) < 12.0:
			g.cam_shake = maxf(g.cam_shake, lerpf(0.12, 0.26, hard))
			g.combat.sfx("giant_step", g._feet(g.enemy), lerpf(0.0, 4.0, hard), randf_range(0.9, 1.05))
			g.combat.fx.burst("dust", g._feet(g.enemy), Vector3.UP, lerpf(1.0, 1.8, hard))
		step_prev = foot
	else:
		var b := sin(Time.get_ticks_msec() * 0.0018)
		pose["chest"] = (pose.get("chest", Vector3.ZERO) as Vector3) + Vector3(2.5 * b, 0, 0)
	return pose

# --- Fight --------------------------------------------------------------------------------------
## The floor is cleared for the fight: gravestones, braziers and fallen carving inside the ring go to pieces as it wakes,
## so that a man who steps back meets nothing. The great statues, the plinth and the waystone stay. A reload brings them back.
const CLEAR_R := 16.5
var glinted := false
var swept := 0
func _clear_floor() -> void:
	var c: Vector3 = g.encounters["sentinel"]["center"]
	var small: Array = []
	for b in g.world_root.find_children("*", "StaticBody3D", true, false):
		var body := b as StaticBody3D
		if body.collision_layer == 0 or body.is_in_group("interactable") or _statue_of(body) != null:
			continue
		var at := body.global_position
		if Vector2(at.x - c.x, at.z - c.z).length() > CLEAR_R or absf(at.y - c.y) > 4.0:
			continue
		var shapes := body.find_children("*", "CollisionShape3D", true, false)
		if shapes.size() != 1:
			continue
		var sh: Shape3D = (shapes[0] as CollisionShape3D).shape
		var ours: bool = body.get_parent().name == "CourtyardArt" and sh is BoxShape3D and maxf((sh as BoxShape3D).size.x, (sh as BoxShape3D).size.z) < 1.8 and (sh as BoxShape3D).size.y < 1.8
		var stump: bool = body.get_parent() == g.world_root and sh is CylinderShape3D and (sh as CylinderShape3D).radius < 0.6 and (sh as CylinderShape3D).height < 2.2
		if ours or stump:
			small.append([body, at])
	for e in small:
		var body: StaticBody3D = e[0]
		var at: Vector3 = e[1]
		body.collision_layer = 0
		body.collision_mask = 0
		swept += 1
		for n in body.get_parent().get_children():
			if n is Node3D and n != body and not n is StaticBody3D and Vector2((n as Node3D).global_position.x - at.x, (n as Node3D).global_position.z - at.z).length() < 0.45 and absf((n as Node3D).global_position.y - at.y) < 3.0:
				(n as Node3D).visible = false
		for q in body.find_children("*", "MeshInstance3D", true, false):
			(q as Node3D).visible = false
		var up := at.y - 0.3
		g.combat.fx.burst("stone", Vector3(at.x, up, at.z), Vector3.UP, 1.5)
		g.combat.fx.burst("dust", Vector3(at.x, up, at.z), Vector3.UP, 1.6)

func begin() -> void:
	_clear_floor()
	state = INTRO
	t = 0.0
	phase = 1
	poise = 0.0
	cooldown = 1.0
	said.clear()
	seq.clear()
	recent.clear()
	grab_cd = 6.0
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--smove="):
			forced = a.trim_prefix("--smove=")
	invulnerable = false
	finisher_ok = false
	broken_cd = 0.0
	volley_cd = 3.0
	var mult: float = maxf(1.0, float(g.damage_mult))
	g.enemy_max_health = BASE_HEALTH * mult
	g.enemy_health = g.enemy_max_health
	hit_scale = maxf(1.0, float(g.player_max_health) / 100.0) * 0.95
	intro_done.clear()
	feel = Feel.on(g)
	fb.setup(g, skel, FLESH, "sentinel")
	eye_mat.emission_energy_multiplier = 0.0
	_set_pose_instant("kneel")
	clip = ""
	_apply()
	if feel:      # he is chained facing whoever comes: turned round afterwards he wound them about himself
		var to_k: Vector3 = (g.player.global_position - (g.enemy as Node3D).global_position) * Vector3(1, 0, 1)
		if to_k.length() > 0.3:
			(g.enemy as Node3D).rotation.y = atan2(-to_k.x, -to_k.z)
	_build_chains()
	_update_chains(0.0)
	cine_intro = false
	slow_wake = 0.0
	if g.has_method("cinematics_enabled") and g.cinematics_enabled() and g.cinematic != null and not g.cinematic.seen("sentinel_intro"):
		cine_intro = true
		var e: Node3D = g.enemy
		var f: Vector3 = (g.player.global_position - e.global_position)
		f.y = 0.0
		f = f.normalized() if f.length() > 0.1 else Vector3.BACK
		var side := f.cross(Vector3.UP)
		var c := e.global_position
		var told: Array = g.story.boss_scene("meet_sentinel", self) if g.get("story") != null else []
		slow_wake = 0.0 if told.is_empty() else 6.0
		g.cinematic.play("sentinel_intro", told if not told.is_empty() else [
			{"dur": 3.0, "from": [c + f * 7.5 + side * 3.5 + Vector3.UP * 0.4, c + Vector3.UP * 1.6], "to": [c + f * 5.0 + side * 1.6 + Vector3.UP * 0.2, c + Vector3.UP * 2.6],
				"who": "The Sentinel's Plinth", "text": "GATEWARDEN. HOLDS THE SIGIL OF THE INNER GATES. OBEYS THE LAST ORDER GIVEN."},
			{"dur": 1.6, "from": [c + f * 6.0 - side * 2.0 + Vector3.UP * 1.0, c + Vector3.UP * 3.0], "to": [c + f * 8.5 - side * 1.0 + Vector3.UP * 1.6, c + Vector3.UP * 3.4],
				"who": "THE SENTINEL", "text": "None pass. The watch is kept."},
			{"dur": 1.4, "from": [c + f * 8.5 - side * 1.0 + Vector3.UP * 1.6, c + Vector3.UP * 3.4], "to": [c + f * 12.0 + Vector3.UP * 3.0, c + Vector3.UP * 2.6],
				"who": "THE SENTINEL", "text": "Draw, or turn back."},
		], true, func(_skipped: bool):
			if state == INTRO and feel:
				_awake()
			elif state == INTRO:
				_break_chains()
				state = CHASE
				t = 0.0
				cooldown = 0.8)

func _say(key: String, text: String, colour: Color = Color("#d8b4ff")) -> void:
	if said.has(key):
		return
	said[key] = true
	g.show_toast(text, colour, 3.6)

func _tele_for(a: String) -> Node3D:
	if a == "reel" and not is_instance_valid(tele_reel):
		tele_reel = _mark(14.4, 14.4, "reel", true)
	if a == "lash" and not is_instance_valid(tele_lash):
		tele_lash = _mark(1.7, 10.5, "lash")
	if a in ["reel", "lash"]:
		return tele_reel if a == "reel" else tele_lash
	return tele_area if a in ["leap", "stomp"] else (tele_line if a == "overhead" else tele_wide)

# --- The broken chain (the last order) -------------------------------------------------------------
var tele_reel: Node3D
var tele_lash: Node3D
var ring_c := Vector3.ZERO
var lash = null               # the chain itself (iron_chain.gd)
var lash_dust := 0.0
var opening: Array = []        # the last order begins with these two
var lash_u := 9.0              # seconds since the chain was let go

func _build_lash() -> void:
	if lash != null:
		return
	for x in stumps:      # the length on its left wrist was only ever the end of this
		if x["bone"] == "hand.L" and is_instance_valid(x["c"]):
			(x["c"] as Node3D).visible = false
	lash = IronChain.make(g.world_root, 34, 1.32, _floor)
	var hand := _bone_world("hand.L")
	lash.pin_a = hand
	lash.guide = _lash_at
	lash.lay(hand, hand + (g.enemy as Node3D).global_transform.basis.z * 5.0 + Vector3.DOWN)

## Where the thrown chain is, `m` metres along it. It does not grow out of his hand: it unrolls. The part that has got there
## lies straight, the rest is still coming over the top of it, and the end cracks last.
func _lash_at(m: float, whole: float) -> Variant:
	var hand := _bone_world("hand.L")
	var y0: float = _floor(hand.x, hand.z)
	if attack == "reel":
		var u := m / whole
		var turn := TAU * clampf(lash_u / 0.42, 0.0, 1.0) - u * 0.85 * (1.0 - smoothstep(0.36, 0.6, lash_u))
		var d := strike_dir.rotated(Vector3.UP, turn)
		var o: Vector3 = g._feet(g.enemy)
		var r := minf(m, 7.6)
		var y := lerpf(hand.y, y0 + 0.55, smoothstep(0.0, 3.0, m)) + sin(m * 1.3 - lash_u * 22.0) * 0.10
		return Vector3(o.x, y, o.z) + d * r
	var front := whole * smoothstep(-0.05, 0.115, lash_u)
	var side := strike_dir.cross(Vector3.UP)
	var low := y0 + 0.5
	if m <= front:
		var w := sin(m * 1.5 - lash_u * 34.0) * 0.13 * (1.0 - smoothstep(0.1, 0.3, lash_u))
		return Vector3(hand.x, lerpf(hand.y, low, smoothstep(0.0, whole * 0.7, m)) + w, hand.z) + strike_dir * m + side * w * 0.5
	var back := 2.0 * front - m
	var loop := smoothstep(0.0, 1.4, m - front)
	return Vector3(hand.x, lerpf(low, hand.y + 1.3, loop), hand.z) + strike_dir * back + side * 0.35 * loop

## It hangs from the left hand and drags behind on the stone; thrown, it goes straight out or right round.
func _update_lash(delta: float) -> void:
	_chains_live(delta)
	if lash == null or not is_instance_valid(lash):
		return
	lash_u += delta
	lash.pin_a = _bone_world("hand.L")
	var throw := smoothstep(0.0, 0.03, lash_u) * (1.0 - smoothstep(0.3, 0.52, lash_u)) if lash_u < 0.52 else 0.0
	lash.guide_w = throw * 0.82
	# He has it round him: the end is where he is until the pull is over.
	var kael: Vector3 = (g.player as Node3D).global_position
	hook_t = maxf(0.0, hook_t - delta)
	lash.pin_b = kael + Vector3.UP * 0.15 if hook_t > 0.0 else null
	lash.step(delta)
	lash_dust -= delta
	if lash.speed > 3.0 and lash_dust <= 0.0:
		var end: Vector3 = lash.p[lash.p.size() - 1]
		if end.y < _floor(end.x, end.z) + 0.2:
			lash_dust = 0.07 if lash.speed > 9.0 else 0.16
			g.combat.fx.burst("metal" if lash.speed > 9.0 else "dust", end, Vector3.UP, 0.3 if lash.speed > 9.0 else 0.45)

var hook_t := 0.0

func _free_lash() -> void:
	if lash != null and is_instance_valid(lash):
		(lash as Node).queue_free()
	lash = null
	for tn in [tele_reel, tele_lash]:
		if is_instance_valid(tn):
			(tn as Node).queue_free()

## A staged look at it, from low in front.
func _look(secs: float, from: float, to: float) -> void:
	if g.combat == null or g.cinematic != null and g.cinematic.active:
		return
	var o: Vector3 = g._feet(g.enemy)
	var f: Vector3 = -(g.enemy as Node3D).global_transform.basis.z
	g.combat.giant.g = g
	g.combat.giant.shot(secs, func(x: float): return o + f * lerpf(from, to, x) + f.cross(Vector3.UP) * 2.4 + Vector3.UP * lerpf(0.5, 1.2, x),
		func(_x: float): return o + Vector3.UP * 3.3, {"fov": 62.0, "in": 0.35, "out": 0.6})

func _hide_teles() -> void:
	for tn in [tele_line, tele_wide, tele_area, tele_reel, tele_lash]:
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
	_warn(tn, a, ramp)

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

## What it strings together. Each one is aimed at him again as it comes.
const COMBOS := {
	"combo": ["slash", "back", "overhead"],
	"flurry": ["slash", "back", "slash", "thrust"],
	"drive": ["thrust", "slash", "back"],
	"crush": ["kick", "overhead"],
	"snatch": ["slash", "back", "grab"],
	"hunt": ["leap", "slash", "back", "thrust"],
}
var seq: Array = []
var forced := ""               # tests: --smove=rush
var recent: Array = []

func _choose(distance: float, behind: bool = false) -> String:
	if forced != "":
		return forced
	var opts := {}
	if distance > 5.6:
		opts = {"rush": 4.0, "leap": 3.0, "thrust": 3.0 if distance < 9.0 else 0.0, "drive": 2.4 if distance < 9.0 else 0.0, "hunt": 0.0 if phase == 1 else 3.0, "spin": 0.0 if phase == 1 else 2.0, "lash": 0.0 if phase < 3 else 4.5 if distance < 11.0 else 0.0}
	else:
		opts = {"overhead": 1.6, "sweep": 1.8, "combo": 3.0, "flurry": 3.0, "drive": 1.6, "crush": 2.4, "snatch": 2.2 if grab_cd <= 0.0 else 0.0, "grab": 1.4 if grab_cd <= 0.0 else 0.0, "stomp": 6.0 if behind else 0.8, "rush": 1.0,
			"spin": 0.0 if phase == 1 else 2.6, "leap": 0.0 if phase == 1 else 1.0, "reel": 0.0 if phase < 3 else 2.4, "lash": 0.0 if phase < 3 else 1.0}
	var total := 0.0
	for o in opts:
		if o in recent:
			opts[o] = float(opts[o]) * (0.05 if o == recent[-1] else 0.35)
		total += float(opts[o])
	var r := randf() * total
	var pick := "sweep"
	for o in opts:
		r -= float(opts[o])
		if r <= 0.0 and float(opts[o]) > 0.0:
			pick = o
			break
	recent.append(pick)
	if recent.size() > 3:
		recent.pop_front()
	return pick

func _choose_old(distance: float, behind: bool = false) -> String:
	if phase == 3:
		var w := randf()
		if distance > 4.4 and w < 0.7:
			return "lash" if distance < 10.0 and w < 0.45 else "leap"
		if distance <= 7.0 and w < 0.34 and (last_attacks.is_empty() or last_attacks[-1] != "reel"):
			last_attacks.append("reel")
			return "reel"
	if phase >= 2 and distance > 5.5 and randf() < 0.75:
		return "leap"
	# Hugging its legs or standing behind it is punished: it stamps the ground around itself.
	if distance < 3.8 and (behind or randf() < 0.18):
		last_attacks.append("stomp")
		return "stomp"
	var pool: Array[String] = ["overhead", "sweep", "sweep"]
	pool.append("combo")
	if phase >= 2:
		pool.append("combo")
		pool.append("overhead")
	var pick := pool[randi() % pool.size()]
	if last_attacks.size() >= 2 and last_attacks[-1] == pick and last_attacks[-2] == pick:
		pick = "sweep" if pick != "sweep" else "overhead"
	last_attacks.append(pick)
	if last_attacks.size() > 4:
		last_attacks.pop_front()
	return pick

func _speed() -> float:
	return 0.86 if phase == 2 else 0.8 if phase == 3 else 1.0

func _start(a: String, dir: Vector3) -> void:
	chained_blow = not seq.is_empty() or combo_left > 0 and state == RECOVER
	cocked = false
	glinted = false
	if COMBOS.has(a):
		chained_blow = false
		seq = (COMBOS[a] as Array).duplicate()
		a = seq.pop_front()
	combo_left = seq.size()
	_hide_teles()
	if feel and not chained_blow:
		_unprop()
		slack()
		g.combat.sfx("sentinel_effort", _bone_world("head"), 1.0)
	if a == "rush" or a == "spin":
		attack = a
		state = RUSH if a == "rush" else SPIN
		t = 0.0
		step = 0
		hit_done = false
		strike_dir = dir
		if a == "rush":
			g.combat.sfx("sentinel_roar" if feel else "monarch_roar", g._feet(g.enemy), 1.0, 1.1 if feel else 1.6)
			_say("rush", "IT DROPS ITS SHOULDER.")
		return
	attack = a
	state = WINDUP
	t = 0.0
	strike_dir = dir
	side_v = 0.0
	_blow_clip(a)
	if a == "leap":
		var pp: Vector3 = g.player.global_position
		leap_from = (g.enemy as Node3D).global_position
		leap_to = Vector3(pp.x, pp.y - KAEL_HALF + ENEMY_HALF, pp.z)
		strike_dir = Vector3(leap_to.x - leap_from.x, 0, leap_to.z - leap_from.z).normalized()
		if strike_dir.length() < 0.1:
			strike_dir = dir

var debug_pose := ""
var step := 0
var hit_done := false
var grab_cd := 6.0
var foe_yaw := 0.0
var lane: Node3D

## How each blow throws him: metres, lift, and how much of it is sideways.
# (Metres were 6 to 13: a man spent the fight walking back to it.)
const FLING := {"overhead": [4.0, 6.0, 0.0], "sweep": [6.0, 4.6, 1.3], "back": [3.4, 3.4, -1.0], "slash": [3.0, 2.8, 1.0], "thrust": [5.5, 3.8, 0.0], "kick": [5.0, 3.4, 0.0], "stomp": [4.6, 6.0, 0.0], "leap": [6.0, 6.0, 0.0], "reel": [5.5, 4.6, 1.0], "rush": [8.0, 5.4, 0.3], "spin": [6.0, 4.8, 1.2]}

func _strike(a: String, dmg: float, unblockable: bool, more := false) -> String:
	var res: String = g.boss_blow(_hit(dmg) * (1.12 if phase >= 2 else 1.0) * (FIRST if g.combat.eased() else 1.0), strike_dir, {"heavy": a not in ["slash", "back", "kick"], "unblockable": unblockable, "more": more})
	if feel and res == "parried" and state != BROKEN and (not more or Feel.parry_breaks()) and a not in ["leap", "stomp", "spin", "rush"]:
		_beaten_off()
	if res != "hit" or g.player_dead or not FLING.has(a):
		return res
	var f: Array = FLING[a]
	var away: Vector3 = (g.player.global_position - (g.enemy as Node3D).global_position) * Vector3(1, 0, 1)
	away = away.normalized() if away.length() > 0.3 else strike_dir
	if a not in ["slash", "back"] or not more:      # inside a string the light ones only rock him: the last sends him
		g.combat.clash.hurl(away + strike_dir.cross(Vector3.UP) * float(f[2]) * 0.6, float(f[0]), float(f[1]))
	if feel:
		g.combat.weigh("heavy", away)
		g.combat.sfx("hit_metal_heavy", g.player.global_position, 0.0, 0.9)
	else:
		g.combat.hitstop(0.08)
		g.combat.fx.slash_flare(g.player.global_position, randf() * 90.0, 2.2, Color(0.86, 0.72, 1.0))
	g.combat.fx.burst("dust", g.player.global_position, away, 1.6)
	return res

func _quake(p: Vector3, far: float) -> void:
	g.combat.clash.upheave(p + Vector3.UP * 0.1, far * 0.7, 8, Color("#8f8a82"), 14.0)
	if not feel:
		g.combat.fx.ring(p, far, Color(0.85, 0.7, 1.0, 0.8), 0.5)
	g.combat.fx.crack(p, 4.4, Color(0.7, 0.4, 1.0) if not feel else Color(0.9, 0.35, 0.12))
	for i in 6:
		var d := Vector3(sin(TAU * i / 6.0), 0.6, cos(TAU * i / 6.0))
		g.combat.fx.burst("dust", p + d, d, 2.2)
		g.combat.fx.burst("stone", p + d * 0.6, d + Vector3.UP * 0.7, 1.7)
	g.combat.sfx("slam", p, 3.0, 0.55)

## Shoulder down and through whatever is in the way, statues with it.
func _rush(delta: float, dist: float, to_dir: Vector3) -> void:
	var e: CharacterBody3D = g.enemy
	var feet: Vector3 = g._feet(e)
	if step == 0:
		if t < 0.4:
			strike_dir = strike_dir.slerp(to_dir, 1.0 - exp(-delta * 9.0)).normalized()
		e.look_at(e.global_position + strike_dir, Vector3.UP)
		if dist < 5.5:
			e.velocity = -strike_dir * 6.0 + Vector3.DOWN * 0.5
			e.move_and_slide()
		if not is_instance_valid(lane):
			lane = _mark(3.0, 14.0, "rush")
		lane.global_position = feet + strike_dir * 7.6 + Vector3.UP * 0.05
		lane.rotation = Vector3(0.0, atan2(-strike_dir.x, -strike_dir.z), 0.0)
		_warn(lane, "rush", clampf(t / 0.62, 0.0, 1.0))
		if t > 0.62 * _speed():
			step = 1
			t = 0.0
			lane.queue_free()
		return
	e.velocity = strike_dir * lerpf(7.0, 14.0, minf(1.0, t * 4.0)) + Vector3.DOWN * 0.5
	var was := e.global_position
	e.move_and_slide()
	if not hit_done and dist < 2.5 and to_dir.dot(strike_dir) > -0.3:
		hit_done = true
		_strike("rush", 22.0, true)
	for st in _statues():
		var n := st as Node3D
		if not n.get_meta("down", false) and Vector2(n.global_position.x - e.global_position.x, n.global_position.z - e.global_position.z).length() < 3.2:
			_topple(n)
			_quake(feet + strike_dir * 1.5, 6.0)
			recoil(-2.4)
			_open(2.4, "STONE AGAINST IRON")
			return
	var c: Vector3 = g.encounters["sentinel"]["center"]
	var off := Vector2(e.global_position.x - c.x, e.global_position.z - c.z)
	var stuck := t > 0.15 and was.distance_to(e.global_position) < 5.0 * delta
	if stuck and off.length() > 5.0:
		_quake(feet + strike_dir * 1.5, 6.0)
		_open(2.2, "IT HAS RUN ITSELF INTO THE STONE")
	elif t > 1.25 or off.length() > 16.0 and off.dot(Vector2(strike_dir.x, strike_dir.z)) > 0.0:
		g.combat.fx.burst("dust", feet, strike_dir, 2.4)
		state = CHASE
		t = 0.0
		cooldown = 0.15

## The halberd out at the end of its arm, and round, and it walks after him behind it.
func _spin(delta: float, dist: float, to_dir: Vector3) -> void:
	var e: CharacterBody3D = g.enemy
	if step == 0:
		strike_dir = to_dir
		e.look_at(e.global_position + strike_dir, Vector3.UP)
		foe_yaw = e.rotation.y
		var ft := e.global_position.y - ENEMY_HALF + 0.03
		tele_area.global_position = Vector3(e.global_position.x, ft, e.global_position.z) + to_dir * 1.6
		tele_area.rotation = Vector3.ZERO
		tele_area.scale = Vector3(1.35, 1.0, 1.35)
		_warn(tele_area, "spin", clampf(t / 0.6, 0.0, 1.0))
		if t > 0.6:
			_hide_teles()
			tele_area.scale = Vector3.ONE
			step = 1
			t = 0.0
			g.combat.sfx("swing_heavy", g._feet(e), 4.0, 0.6)
		return
	var turns := 3 if phase == 2 else 4
	var was := int(t / TURN)
	foe_yaw += delta * TAU / TURN
	if moves.is_empty():
		e.rotation.y = wrapf(foe_yaw, -PI, PI)      # with the move itself, the body turns inside it
	else:
		e.look_at(e.global_position + to_dir, Vector3.UP)
	if dist > 1.6:
		e.velocity = to_dir * (5.0 if phase == 2 else 5.8) + Vector3.DOWN * 0.5
		e.move_and_slide()
	if int((t + delta) / TURN) != was:
		hit_done = false
		g.combat.sfx("swing_heavy", g._feet(e), 4.0, randf_range(0.6, 0.72))
	if randf() < delta * 40.0:
		var tip := g._feet(e) + Vector3(sin(foe_yaw), 0.0, cos(foe_yaw)) * 4.0 as Vector3
		g.combat.fx.burst("dust", tip, Vector3.UP, 1.3)
	if not hit_done and dist < 4.7 and fposmod(t, TURN) > 0.22 and g.player.global_position.y - g._feet(e).y < 2.6:
		hit_done = true
		strike_dir = to_dir
		var res := _strike("spin", 13.0, false)
		if res == "parried" and state != BROKEN:      # caught on the turn: all that weight stops at once
			_open(2.6, "ITS OWN WEIGHT THROWS IT")
			return
	if t > TURN * turns:
		_open(1.3, "")

func _open(secs: float, say: String) -> void:
	_hide_teles()
	if is_instance_valid(lane):
		lane.queue_free()
	seq.clear()
	combo_left = 0
	state = STAGGER
	open_len = secs
	feel_log["opened"] += 1
	if feel:
		edge_mat.emission = Color("#b45cff")
		edge_mat.emission_energy_multiplier = 1.2
	clip = "" if clip in ["Reel", "Gut", "KneelIdle", "KneelOut"] else clip
	t = 1.5 - secs
	if say != "":
		g._add_floater((g.enemy as Node3D).global_position + Vector3.UP * 4.2, say, Color("#ffd27a"), 20)

# --- In its hand ------------------------------------------------------------------------------------
func holding() -> bool: return state == HOLD
func _pos() -> Vector3: return (g.enemy as Node3D).global_position

func _seize() -> void:
	_hide_teles()
	seq.clear()
	combo_left = 0
	grab_cd = 13.0
	state = HOLD
	t = 0.0
	g.combat.clash.seize(self, func() -> Vector3:
		var h := _bone_world("hand.L")
		return Vector3(h.x, maxf(h.y - 0.25, g._feet(g.enemy).y + 1.8), h.z) + strike_dir * 0.45)
	_say("hold", "IT HAS HIM BY THE THROAT. BREAK ITS GRIP!  [LMB]")
	var side := strike_dir.cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
	var f := strike_dir
	g.combat.giant.g = g
	g.combat.giant.shot(3.6, func(x: float): return g.player.global_position + side * lerpf(4.4, 3.4, x) + f * 1.6 + Vector3.DOWN * lerpf(0.9, 0.5, x),
		func(_x: float): return g.player.global_position.lerp(_pos() + Vector3.UP * 2.6, 0.4), {"fov": 58.0, "in": 0.3, "out": 0.5})

func let_go(won: bool) -> void:
	g.combat.giant.stop()
	var k: Vector3 = g.player.global_position
	var feet: Vector3 = g._feet(g.enemy)
	var at := feet + strike_dir * 3.2
	var y: float = (g.kit.gy(at.x, at.z) if g.kit != null else feet.y) + KAEL_HALF + 0.3
	g.player.global_position = Vector3(at.x, y + (1.0 if won else 0.0), at.z)
	g.player_iframes = 0.0
	if won:
		g.player_iframes = 0.8
		g.combat.clash.hurl(strike_dir, 3.0, 2.0)
		g.combat.fx.slash_flare(k, 30.0, 2.8, Color(1.0, 0.85, 0.6))
		g.combat.fx.burst("metal", k, strike_dir, 2.0)
		g.combat.sfx("parry", k, 3.0, 0.7)
		recoil(2.6)
		_open(2.3, "")
		g._damage_enemy(30.0, "BROKE FREE")
	else:
		attack = "overhead"
		state = RECOVER
		t = 0.0
		_quake(at, 6.5)
		g.cam_shake = maxf(g.cam_shake, 1.0)
		g.boss_blow(_hit(20.0), strike_dir, {"heavy": true, "unblockable": true})
		if not g.player_dead:
			g.combat.clash.hurl(strike_dir, 10.0, 6.0)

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
	cooldown = maxf(0.0, cooldown - delta * float(g.boss_level("pace")))
	poise = maxf(0.0, poise - delta * 6.0)
	grab_cd = maxf(0.0, grab_cd - delta)
	guard_cd = maxf(0.0, guard_cd - delta)
	flinch_cd = maxf(0.0, flinch_cd - delta)
	rash = maxf(0.0, rash - delta * 0.55)
	var gait := 2.4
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
		PAIRED:
			e.velocity = Vector3.ZERO
		INTRO when feel:
			_wake(e)
		INTRO:
			# Kneeling in chains -> straining up -> the chains snap -> it stands with the halberd.
			var t1 := 1.4 if cine_intro else 0.5
			var t2 := 3.0 if cine_intro else 1.3
			var t3 := 4.6 if cine_intro else 2.3
			e.velocity = Vector3.ZERO
			var strain := 0.0
			if t < t1:
				pose_name = "kneel"
				rate = 3.0
				strain = 0.3 * t / t1
				eye_mat.emission_energy_multiplier = lerpf(0.0, 3.0, t / t1)
			elif t < t2:
				pose_name = "rise" if t < (t1 + t2) * 0.5 else "strain"
				rate = 2.6
				strain = lerpf(0.3, 1.0, (t - t1) / (t2 - t1))
			else:
				if chained:
					_break_chains()
					eye_mat.emission_energy_multiplier = 3.0
				pose_name = "guard"
				rate = 2.4
			_update_chains(strain)
			if dist > 0.5:
				e.look_at(Vector3(g.player.global_position.x, e.global_position.y, g.player.global_position.z), Vector3.UP)
			if not cine_intro:
				if t > t2:
					_say("intro1", "THE SENTINEL:  \"None pass. The watch is kept.\"")
				if t > t2 + 0.7:
					_say("intro2", "THE SENTINEL:  \"Draw, or turn back.\"")
			if t > t3:
				state = CHASE
				t = 0.0
				cooldown = 0.6
		CHASE:
			side_v = 0.0
			if feel and fb.press_cd <= 0.0 and g.combat.floored() and dist < 12.0 and seq.is_empty():      # a man on the ground is not left there
				fb.press_cd = Feel.PRESS_AGAIN
				_start("overhead" if dist < 5.8 else "leap", to_dir)
			elif _wary(dist, to_dir):
				_guard(delta, dist, to_dir)
			var run := dist > 6.0
			var spd := (lerpf(7.2, 11.0, clampf((dist - 7.0) / 5.0, 0.0, 1.0)) if run else 3.9)      # the farther he is, the harder it comes * (1.0 if phase == 1 else 1.12)
			gait = spd
			if dist > 3.3 and dist < 26.0:
				if run:
					pose_name = "run"
				e.velocity = Vector3(to_dir.x * spd, -0.5, to_dir.z * spd)
				e.move_and_slide()
				moving = true
			elif not moves.is_empty() and dist < 6.0 and cooldown > 0.0 and state == CHASE and (_clip_done(0.25) or clip_loop) and not g.player_dead:
				# Between exchanges it walks round him with the blade up, and gives ground if he is under it.
				side_t -= delta
				if side_t <= 0.0:
					side_t = randf_range(1.2, 2.4)
					step = -1 if randf() < 0.5 else 1
				side_v = 2.5 * (1.0 if step >= 0 else -1.0)
				var rt := e.global_basis.x
				e.velocity = rt * side_v + to_dir * (-1.4 if dist < 2.6 else 0.0) + Vector3.DOWN * 0.5
				e.move_and_slide()
				moving = true
				gait = 2.5
			else:
				e.velocity = Vector3.ZERO
			if dist > 0.5 and state == CHASE:
				e.look_at(Vector3(g.player.global_position.x, e.global_position.y, g.player.global_position.z), Vector3.UP)
			if state != CHASE:
				pass
			elif not seq.is_empty() and cooldown <= 0.0:
				_start(seq.pop_front(), to_dir)
			elif not opening.is_empty() and cooldown <= 0.0 and dist < 9.5:
				_start(opening.pop_front(), to_dir)
			elif cooldown <= 0.0:
				if dist <= 5.4 or dist < 14.0 and randf() < delta * 2.6:
					var facing := -e.global_transform.basis.z
					_start(_choose(dist, facing.dot(to_dir) < 0.25), to_dir)
		GUARD:
			e.velocity = Vector3.ZERO
			_guard(delta, dist, to_dir)
		FLINCH:
			e.velocity = strike_dir * 5.0 * maxf(0.0, 1.0 - t * 3.4) + Vector3.DOWN * 0.5
			e.move_and_slide()
			if t > 0.62:
				state = CHASE
				t = 0.0
				cooldown = 0.25
		BACK:
			e.velocity = -to_dir * lerpf(8.5, 2.0, clampf(t / 0.42, 0.0, 1.0)) + Vector3.DOWN * 0.5
			e.move_and_slide()
			e.look_at(e.global_position + to_dir, Vector3.UP)
			if t > 0.42:
				state = CHASE
				t = 0.0
				cooldown = 0.0
				if randf() < 0.6:
					_start("thrust" if dist < 7.5 else "leap", to_dir)
		WINDUP:
			var spec: Dictionary = ATTACKS[attack]
			var wt: float = _wind(attack)
			var ramp := clampf(t / wt, 0.0, 1.0)
			e.velocity = Vector3.ZERO
			pose_name = String(spec["w"])
			rate = 5.0 if attack != "slash" else 9.0
			if attack in ["slash", "back", "thrust", "kick", "grab"]:
				rate = 12.0
			if attack == "leap" and ramp < 0.8:      # it is still measuring him
				var pk: Vector3 = g.player.global_position + (g.player.velocity * Vector3(1, 0, 1)) * 0.3
				leap_from = e.global_position
				leap_to = Vector3(pk.x, pk.y - KAEL_HALF + ENEMY_HALF, pk.z)
				if feel:      # down in front of him, axe first; never onto his head
					leap_to -= to_dir * 2.1
				if (g.kit != null):
					leap_to.y = g.kit.gy(leap_to.x, leap_to.z) + ENEMY_HALF
				strike_dir = to_dir
			if attack != "leap" and ramp < 0.7 and dist > 0.5:
				strike_dir = strike_dir.slerp(to_dir, 1.0 - exp(-delta * 10.0)).normalized()
			var reach: float = float(spec["start"]) + float(spec["len"]) * 0.62
			if attack not in ["leap", "stomp", "lash", "reel"] and ramp < 0.8 and dist > reach + 0.2:      # it steps into it
				var sp := minf((dist - reach) * 7.0, 11.0)
				e.velocity = strike_dir * sp + Vector3.DOWN * 0.5
				e.move_and_slide()
				moving = sp > 2.0
				gait = sp
			e.look_at(e.global_position + strike_dir, Vector3.UP)
			_place_tele(attack, ramp)
			g._enemy_glow(ramp)
			if feel:
				_cue(ramp)
			else:
				edge_mat.emission_energy_multiplier = lerpf(1.2, 5.0, ramp)
			if t >= wt:
				_hide_teles()
				if attack == "leap":
					state = AIR
				else:
					state = STRIKE
				t = 0.0
		AIR:
			var k := clampf(t / 0.46, 0.0, 1.0)
			pose_name = "air"
			rate = 10.0
			var pos := leap_from.lerp(leap_to, k)
			pos.y += sin(k * PI) * 3.2
			e.global_position = pos
			if feel:
				fb.apart(1.15, 2.6, strike_dir)
			if k >= 1.0:
				state = STRIKE
				t = 0.0
		STRIKE:
			var spec2: Dictionary = ATTACKS[attack]
			pose_name = String(spec2["s"])
			rate = 26.0
			if t < delta * 1.5:
				var slam: Vector3 = g._feet(e) + strike_dir * (float(spec2["start"]) + float(spec2["len"]) * 0.45) if attack != "leap" else g._feet(e)
				g.cam_shake = maxf(g.cam_shake, float(spec2["shake"]))
				hit_done = false
				if attack in ["overhead", "leap", "stomp"]:
					_quake(slam, 8.0 if attack == "leap" else 5.5)
				else:
					g.combat.sfx("axe_swing" if feel else "swing_heavy", _bone_world("hand.R") if feel else g._feet(e), 4.0, randf_range(0.92, 1.08) if feel else randf_range(0.62, 0.75))
					g.combat.fx.burst("dust", slam, strike_dir, 1.6)
				lash_u = 0.0 if attack in ["lash", "reel"] else lash_u
				if attack in ["lash", "reel"]:
					g.combat.sfx("swing_heavy", g._feet(e), 2.0, 0.7)
				if attack != "thrust" and _in_zone(attack) and not (attack == "reel" and (not g.player.is_on_floor() or Vector2(to_p.x, to_p.z).length() > 7.4)):
					var res := _strike(attack, float(spec2["dmg"]), attack in ["stomp", "leap", "reel", "grab", "lash"], combo_left > 0)
					if res == "hit" and not g.player_dead:
						if attack == "grab":
							_seize()
						elif attack == "lash":      # it has him by the chain: he is dragged in, and the halberd is already up
							hook_t = 0.55
							g.combat.clash.hurl(-strike_dir, maxf(1.0, dist - 3.4), 3.4)
							_say("hook", "THE CHAIN HAS HIM. ROLL OUT OF ITS PULL.")
							seq = ["overhead"]
							combo_left = 1
			if attack == "thrust" and state == STRIKE:      # behind the point comes the rest of it
				e.velocity = strike_dir * 13.0 + Vector3.DOWN * 0.5
				if dist > 2.4:
					e.move_and_slide()
				var ahead := to_p.dot(strike_dir)
				if not hit_done and ahead > -0.5 and ahead < 5.4 and absf(to_p.dot(strike_dir.cross(Vector3.UP))) < 1.2:
					hit_done = true
					_strike("thrust", float(spec2["dmg"]), false, combo_left > 0)
			if state == STRIKE and t >= (0.24 if attack == "thrust" else 0.13):
				state = RECOVER
				t = 0.0
		RECOVER:
			var spec3: Dictionary = ATTACKS[attack]
			pose_name = String(spec3["s"]) if t < 0.22 else "guard"
			rate = 5.0
			g._enemy_glow(1.0 - clampf(t / 0.4, 0.0, 1.0))
			edge_mat.emission = edge_mat.emission.lerp(Color("#b45cff"), 1.0 - exp(-delta * 6.0))
			edge_mat.emission_energy_multiplier = lerpf(edge_mat.emission_energy_multiplier, 1.2 if phase == 1 else 2.4, 1.0 - exp(-delta * 4.0))
			if not seq.is_empty() and t >= minf(0.2, float(spec3["recover"])) * _speed():
				_start(seq.pop_front(), to_dir)
			elif t >= float(spec3["recover"]) * _speed():
				state = CHASE
				t = 0.0
				cooldown = (randf_range(0.35, 0.8) if phase == 1 else randf_range(0.15, 0.45)) if not moves.is_empty() else 0.3 if phase == 1 else 0.12
				if not moves.is_empty() and dist < 3.4 and randf() < 0.28:
					state = BACK
		RUSH:
			pose_name = "rush"
			rate = 11.0
			_rush(delta, dist, to_dir)
			moving = state == RUSH and step == 1
			gait = 13.0
		SPIN:
			pose_name = "windup_sweep" if step == 0 else "whirl"
			rate = 11.0
			_spin(delta, dist, to_dir)
			moving = state == SPIN and step == 1
			gait = 4.0
		HOLD:
			pose_name = "hoist"
			rate = 8.0
			e.velocity = Vector3.ZERO
			e.look_at(e.global_position + strike_dir, Vector3.UP)
			if t > 5.0:
				state = CHASE
				t = 0.0
		STAGGER:
			pose_name = "stagger"
			rate = 12.0 if t < 0.2 else 3.0
			e.velocity = Vector3.ZERO
			if t >= 1.5:
				state = CHASE
				t = 0.0
				cooldown = 0.3
		KNEEL:
			# Half health: it tears the halo from its head; the blades take up an orbit.
			pose_name = "tear"
			rate = 5.0
			e.velocity = Vector3.ZERO
			invulnerable = t < 1.6
			if feel and _once("phase%d" % phase):
				g.combat.sfx("sentinel_roar", _bone_world("head"), 5.0, 0.95)
				if music != null:
					music.phase(phase)
			if phase == 3 and lash == null and t > 0.7:
				_build_lash()
				lash_u = 9.0
				var ft: Vector3 = g._feet(e)
				g.combat.fx.ring(ft, 6.0, Color(0.8, 0.6, 1.0, 0.7), 0.5)
				g.cam_shake = maxf(g.cam_shake, 0.9)
				g.play_rumble()
			if t > 0.9 and halo_blades.size() > 0 and halo_blades[0]["state"] == "halo":
				_tear_halo()
				_say("phase2", "THE SENTINEL:  \"...The order... stands.\"")
			if t > 1.6:
				eye_mat.emission_energy_multiplier = 7.0
				edge_mat.emission_energy_multiplier = 2.4
				state = CHASE
				t = 0.0
				cooldown = 0.4
				volley_cd = 1.2 if phase == 2 else 0.6
				opening = [] if phase == 2 else ["reel", "lash"]
				invulnerable = false
		BROKEN:
			# Knocked to a kneel. Strike it or press F near it to climb its back.
			pose_name = "kneel"
			rate = 5.0
			e.velocity = Vector3.ZERO
			var f_now := Input.is_key_pressed(KEY_F)
			if f_now and not f_prev and dist < 5.5:
				_start_finisher()
			f_prev = f_now
			if t > 0.35 and state == BROKEN and dist < 6.0 and g.combat.atk != "" and g.combat.atk_t < 0.1:      # any blow he starts here is the one
				_start_finisher()
			if t > 9.0 and state == BROKEN:
				state = CHASE
				t = 0.0
				broken_cd = 6.0
				cooldown = 0.6
				_say("rise_again", "THE SENTINEL rises again. Bring it to its knees once more.", Color("#ffd27a"))
		FINISHER:
			pose_name = "kneel"
			rate = 6.0
			e.velocity = Vector3.ZERO
			_update_finisher(delta)
	broken_cd = maxf(0.0, broken_cd - delta)
	_update_lash(delta)
	_update_blades(delta, phase >= 2 and state in [CHASE, RECOVER, STAGGER, RUSH])
	if fallen:
		return true
	if not _drive(delta, moving, gait):
		_blend_to(_pose_for(pose_name, moving, delta, gait), rate, delta)
	elif moving and state in [CHASE, RUSH]:
		_footfall(delta, gait)
	_apply()
	return true

var fallen := false
var foot_t := 0.0
func _footfall(delta: float, gait: float) -> void:
	foot_t += delta * clampf(gait / 3.2, 0.8, 2.4)
	if foot_t < 0.68:
		return
	foot_t = 0.0
	var hard := clampf((gait - 3.6) / 5.0, 0.0, 1.0)
	if g.player.global_position.distance_to((g.enemy as Node3D).global_position) < 12.0:
		g.cam_shake = maxf(g.cam_shake, lerpf(0.05, 0.18, hard))
		g.combat.sfx("iron_step" if feel else "giant_step", g._feet(g.enemy), lerpf(-2.0, 3.0, hard), randf_range(0.9, 1.05))
		g.combat.fx.burst("dust", g._feet(g.enemy), Vector3.UP, lerpf(0.7, 1.6, hard))

## Dead, it goes down as a man does and lies there a while; the watch is over.
func leave_body() -> void:
	if moves.is_empty() or not is_instance_valid(model):
		return
	model.reparent(g.world_root)
	for m in model.find_children("*", "GeometryInstance3D", true, false):      # his body is never thinned out of the picture
		m.add_to_group("fight_piece")
	if is_instance_valid(eye_mat):
		eye_mat.emission_energy_multiplier = 0.0
	state = FINISHER
	fallen = true
	if clip != "DieFace":
		_play("Die", 16.0, 0.85, 0.35)
	trail_off()
	var f := Fallen.new()
	f.b = self
	model.add_child(f)

func trail_off() -> void:
	if trail != null and is_instance_valid(trail):
		trail.queue_free()
	trail = null

class Fallen extends Node:
	var b
	var t := 0.0
	func _process(delta: float) -> void:
		t += delta
		b._sample(delta)
		b._apply()
		if t > 9.0:
			b.model.position.y -= delta * 0.5
		if t > 14.0:
			b.model.queue_free()

# --- Finisher ---------------------------------------------------------------------------------
func _enter_broken() -> void:
	_hide_teles()
	seq.clear()
	combo_left = 0
	state = BROKEN
	t = 0.0
	f_prev = Input.is_key_pressed(KEY_F)
	if feel:
		_prop()
		g.combat.weigh("stagger")
		g.combat.sfx("sentinel_stagger", _bone_world("head"), 4.0, 0.9)
		g.combat.sfx("slam", g._feet(g.enemy), 0.0, 1.1)
		g.combat.fx.burst("dust", g._feet(g.enemy), Vector3.UP, 2.0)
		return
	var feet: Vector3 = g._feet(g.enemy)
	g.combat.fx.ring(feet, 6.0, Color(0.8, 0.6, 1.0, 0.7), 0.5)
	g.cam_shake = maxf(g.cam_shake, 0.8)
	g._add_floater((g.enemy as Node3D).global_position + Vector3.UP * 3.2, "BROUGHT TO ITS KNEES", Color("#ffd27a"), 24)
	g.show_toast("The Sentinel kneels. Strike it or press F to climb its back and end the watch.", Color("#ffd27a"), 6.0)

var fin_from := Vector3.ZERO
var fin_hit := false

func _start_finisher() -> void:
	if state == FINISHER or state == PAIRED:
		return
	if feel:
		g.combat.paired.begin(kill_move(), "kills")
		return
	state = FINISHER
	t = 0.0
	fin_hit = false
	fin_from = g.player.global_position
	g.motion_lock = true
	g.player.velocity = Vector3.ZERO
	if g.cinematics_enabled() and g.cinematic != null:
		var e: Node3D = g.enemy
		var back: Vector3 = e.global_transform.basis.z
		var side := back.cross(Vector3.UP)
		var c := e.global_position
		g.cinematic.play("", [
			{"dur": 1.0, "from": [c + side * 7.0 + back * 2.0 + Vector3.UP * 1.0, c + Vector3.UP * 2.2], "to": [c + side * 5.0 + back * 3.0 + Vector3.UP * 3.0, c + Vector3.UP * 2.8], "text": ""},
			{"dur": 1.3, "from": [c - side * 3.0 - back * 4.0 + Vector3.UP * 2.0, c + Vector3.UP * 3.0], "to": [c - side * 2.0 - back * 5.0 + Vector3.UP * 1.2, c + Vector3.UP * 3.4],
				"who": "THE SENTINEL", "text": "The watch... is ended."},
		], true)

func _update_finisher(_delta: float) -> void:
	var e: Node3D = g.enemy
	var back: Vector3 = e.global_transform.basis.z
	var feet: Vector3 = g._feet(e)
	var perch := feet + back * 0.55 + Vector3.UP * (2.9 + KAEL_HALF)
	var k := clampf(t / 0.55, 0.0, 1.0)
	var pos := fin_from.lerp(perch, k)
	pos.y += sin(k * PI) * 1.6
	g.player.global_position = pos
	g.player.velocity = Vector3.ZERO
	g.player.look_at(g.player.global_position - back, Vector3.UP)
	if t > 0.75 and not fin_hit:
		fin_hit = true
		g._trigger_kael_action("slash", 0.5, 1.0)
		g.combat.fx.burst("void", perch, Vector3.UP, 2.4)
		g.cam_shake = maxf(g.cam_shake, 1.1)
	if t > 1.25:
		finisher_ok = true
		g.motion_lock = false
		var down := feet - back * 0.0 + e.global_transform.basis.x * 2.8 + Vector3.UP * (KAEL_HALF + 0.3)
		down.y = (g.kit.gy(down.x, down.z) + KAEL_HALF + 0.3) if g.kit != null else down.y
		g._place_player(down, g.player.rotation.y)
		g._add_floater(e.global_position + Vector3.UP * 3.4, "OATH RELEASED", Color("#ffd27a"), 28)
		g._damage_enemy(g.enemy_health + 100.0, "OATH RELEASED")

## Its stance gives way (scripts/combat/duel.gd): staggered for `secs`. Not while it leaps, kneels or
## is already waiting for the finisher.
func break_stance(secs: float) -> bool:
	if invulnerable or state in [INTRO, AIR, KNEEL, BROKEN, FINISHER, HOLD, PAIRED]:
		return false
	poise = 0.0
	_open(secs, "")
	if feel:
		var away: Vector3 = ((g.enemy as Node3D).global_position - g.player.global_position) * Vector3(1, 0, 1)
		g.combat.sfx("sentinel_stagger", _bone_world("head"), 4.0)
		g.combat.sfx("slam", g._feet(g.enemy), 0.0, 1.2)
		g.combat.fx.burst("dust", g._feet(g.enemy), Vector3.UP, 1.8)
		shed_next(away.normalized() + (g.enemy as Node3D).global_basis.x * 0.6)
	return true

func finishing() -> bool:
	return state in [BROKEN, FINISHER, KNEEL, PAIRED]

## Damage taken (before it is applied). Returns false to ignore the hit (invulnerable).
var quiet_block := false   # read by the game: a refused hit with no "UNMOVED" floater

func on_damage(amount: float) -> bool:
	quiet_block = false
	if state == FINISHER:
		quiet_block = true
		return finisher_ok
	if state == INTRO:
		if t < 0.6 or (g.cinematic != null and g.cinematic.active):
			return false
		_break_chains()
		state = CHASE
		t = 0.0
		return true
	if invulnerable:
		return false
	if state == PAIRED:      # what it costs him is counted now; what it changes, once the move is over
		g.enemy_health = maxf(g.enemy_health, g.enemy_max_health * (BROKEN_AT if phase >= 2 else 0.3) + amount * float(g.damage_mult))
		return true
	var was_struck := struck_now
	struck_now = false
	var kc = g.combat
	struck = String(kc.atk_def.get("str", "light")) if kc.atk != "" else "light"
	var big: bool = struck != "light" or amount >= 60.0
	rash = minf(4.0, rash + (0.6 if big else 1.0))
	if state == GUARD:
		var tk: Vector3 = ((g.player.global_position - (g.enemy as Node3D).global_position) * Vector3(1, 0, 1)).normalized()
		if (-(g.enemy as Node3D).global_basis.z).dot(tk) > 0.2:
			if not big:
				_blocked()
				quiet_block = true
				kc.duel.add(3.0)
				return false
			guard_cd = 6.0
			recoil(2.2)
			g.combat.sfx("parry", _pos(), 2.0, 0.5)
			_open(1.35, "GUARD BROKEN")
			if feel:
				_play("Reel", 4.0, 1.25, 0.05)
				g.combat.sfx("sentinel_pain", _bone_world("head"), 3.0)
				if not shed("guard_L", -tk - (g.enemy as Node3D).global_basis.x):
					shed_next(-tk)
	if not feel or not was_struck and amount > 0.0:
		recoil(clampf(amount / 20.0, 0.8, 2.4))
	if state == BROKEN:
		quiet_block = true
		_start_finisher()
		return false
	var mx: float = g.enemy_max_health
	var e_hp: float = g.enemy_health - amount
	if phase == 1 and e_hp <= mx * 0.66:
		phase = 2
		_look(1.9, 6.6, 5.2)
		_unprop()
		slack()
		g.combat.clash.scene(self, "sentinel2")
		_hide_teles()
		seq.clear()
		combo_left = 0
		state = KNEEL
		t = 0.0
		return true
	if state == HOLD:
		return true
	if phase == 2 and e_hp <= mx * LAST_AT:
		phase = 3
		g.enemy_health = maxf(g.enemy_health, mx * (BROKEN_AT + 0.14) + amount)      # no blow is big enough to skip the last order
		_hide_teles()
		seq.clear()
		combo_left = 0
		state = KNEEL
		t = 0.0
		ring_c = g._feet(g.enemy)
		_look(2.0, 7.0, 5.4)
		_unprop()
		slack()
		g.combat.clash.scene(self, "sentinel3")
		_say("phase3", "THE SENTINEL:  \"The last order. Hold... the court.\"")
		return true
	if phase >= 2 and e_hp <= mx * BROKEN_AT:
		g.enemy_health = maxf(mx * BROKEN_AT, minf(g.enemy_health, mx * BROKEN_AT))
		if broken_cd <= 0.0:
			quiet_block = true
			_enter_broken()
		return false
	poise += amount
	if big and state == WINDUP and flinch_cd <= 0.0 and attack not in ["leap", "stomp", "reel", "lash"] and t < _wind(attack) * 0.6 and not moves.is_empty():
		flinch_cd = 3.0
		_open(1.0, "INTERRUPTED")
		if feel:
			_play("Reel", 3.0, 1.6, 0.05)
			g.combat.sfx("sentinel_pain", _bone_world("head"), 3.0)
		return true
	if flinch_cd <= 0.0 and state in [CHASE, RECOVER] and not moves.is_empty() and (seq.is_empty() or big):
		_flinch(((g.enemy as Node3D).global_position - g.player.global_position).normalized() * Vector3(1, 0, 1), big)
	if poise >= (190.0 if phase == 1 else 240.0) and state in [CHASE, RECOVER, WINDUP] and attack != "leap":
		poise = 0.0
		_hide_teles()
		seq.clear()
		combo_left = 0
		_open(1.5, "")
		if feel:
			_play("Reel", 2.0, 1.3, 0.05)
			g.combat.sfx("sentinel_pain", _bone_world("head"), 4.0, 0.9)
			g.combat.weigh("stagger")
			return true
		g._add_floater((g.enemy as Node3D).global_position + Vector3.UP * 3.4, "STAGGERED", Color("#ffd27a"), 22)
	return true

# ================================================================================================
# How it feels (numbers in scripts/combat/feel.gd)
# ================================================================================================
const Feel := preload("res://scripts/combat/feel.gd")
const Tell := preload("res://scripts/combat/ground_tell.gd")
const IK := preload("res://scripts/combat/limb_ik.gd")
const Body := preload("res://scripts/combat/boss_body.gd")
const HAFT_BUTT := 0.83        # metres from the grip back to the butt, and on to the point
const HAFT_POINT := 4.75
var feel := false
var parts := {}                # name -> MeshInstance3D still on him
var reach_r := Vector3.INF     # a hand that has hold of something in the world
var reach_l := Vector3.INF
var rw := 0.0
var lw := 0.0
var plant = null               # Transform3D of the halberd when the hand does not carry it
var plant_w := 0.0
var plant_hold := 0.0          # metres along it from the grip that the right hand has
var struck_now := false
var chained_blow := false
var cocked := false
var music = null
var gripped := false
var intro_done := {}
var strands: MeshInstance3D
var strand_k := 0.0
var strand_to := Vector3.ZERO
var last_plant := Transform3D.IDENTITY
var fb := Body.new()           # what gives, what falls off, where he can be touched: shared with every boss
var feel_log: Dictionary:
	get: return fb.log

func _bi(n: String) -> int: return int(bones.get(n, -1))

func _seg(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> Array: return Body.seg(a, b, c, d)

## His body as the blade finds it: bones with the thickness of what is on them (metres).
const FLESH := [["thigh.L", "shin.L", 0.36], ["thigh.R", "shin.R", 0.36], ["shin.L", "foot.L", 0.30], ["shin.R", "foot.R", 0.30], ["hips", "chest", 0.62], ["chest", "neck", 0.66], ["neck", "head", 0.34],
	["upper_arm.L", "forearm.L", 0.28], ["forearm.L", "hand.L", 0.24], ["upper_arm.R", "forearm.R", 0.28], ["forearm.R", "hand.R", 0.24]]
func touch(hilt: Vector3, tip: Vector3) -> Dictionary: return fb.touch(hilt, tip)

## Struck there, that way: the part that was hit gives first, then the rest of him.
func struck_at(n: Dictionary, strength: String, side: float) -> void:
	struck_now = true
	recv += fb.struck(n, strength, side, g.enemy.global_basis)

## Where the haft and Kael's blade are nearest.
func weapon_at(hilt: Vector3, tip: Vector3) -> Vector3:
	if not is_instance_valid(sword):
		return hilt.lerp(tip, 0.55)
	var x := sword.global_transform
	var f := -x.basis.z.normalized()
	return Body.crossing(hilt, tip, x.origin - f * HAFT_BUTT, x.origin + f * HAFT_POINT)

## Turned aside in the middle of a string: the haft jumps, the string goes on.
func knocked(k: float) -> void:
	fb.fling_v += 9.0 * k
	recoil(1.2 * k)

## The last blow of it is turned: the halberd goes wide, his chest is open, he gives half a step.
func _beaten_off() -> void:
	feel_log["beaten"] += 1
	_open(Feel.parry_open() + (0.4 if Feel.parry_breaks() else 0.0), "")
	_play("Reel", 3.0, clampf(1.4 / open_len, 0.8, 1.75), 0.04)
	fb.fling_v += 11.0
	fb.shove = -strike_dir * 0.7
	fb.shove_t = 0.2
	g.combat.sfx("sentinel_pain", _bone_world("head"), 0.0, 1.1)
	g.combat.sfx("hit_metal_heavy", _bone_world("hand.R"), -2.0, 1.25)

func prompt_at() -> Vector3:
	return _bone_world("chest").lerp(g.camera.global_position, 0.12)

func asks_key() -> bool:
	return feel and state == BROKEN and t > 0.4 and dist_k() < 6.0

# --- What comes off him --------------------------------------------------------------------------
const SHED_NEXT := ["pauldron_R", "tasset_front", "guard_R", "tasset_back"]
func shed(n: String, dir: Vector3) -> bool:
	if not parts.has(n):
		return false
	var mi: MeshInstance3D = parts[n]
	parts.erase(n)
	fb.shed(mi, {"pauldron_R": "shoulder.R", "guard_L": "forearm.L", "guard_R": "forearm.R", "crown": "head"}.get(n, "hips"), dir, n == "cape")
	return true

func shed_next(dir: Vector3) -> void:
	for n in SHED_NEXT:
		if shed(n, dir):
			return

# --- The halberd out of his hand -------------------------------------------------------------------
## `butt` on the ground, the rest of it along `dir`.
func _haft_from(butt: Vector3, dir: Vector3) -> Transform3D:
	dir = dir.normalized()
	var side: Vector3 = (g.enemy as Node3D).global_basis.x
	var b := Basis.looking_at(dir, side.cross(dir) if absf(side.dot(dir)) < 0.95 else Vector3.UP)
	return Transform3D(b.scaled(skel.global_basis.get_scale()), butt + dir * HAFT_BUTT)

func _front() -> Vector3: return -(g.enemy as Node3D).global_basis.z.normalized()
func _loc(v: Vector3) -> Vector3:
	var e: Node3D = g.enemy
	return g._feet(e) + e.global_basis.orthonormalized() * v

const PROP := Vector3(0.95, 0.0, -1.45)      # where he props it when his knee goes down
func _prop() -> void:
	var butt := _loc(PROP)
	plant = _haft_from(butt, Vector3.UP + _front() * -0.10 - (g.enemy as Node3D).global_basis.x * 0.05)
	plant_hold = 1.25
	gripped = true

func _unprop() -> void:
	gripped = false
	plant = null

## Blade down in the stone, as it has stood since the order was given.
func _bury() -> void:
	var g0 := _loc(Vector3(1.15, 0.0, -1.35))
	var d := (Vector3.DOWN - _front() * 0.16 + (g.enemy as Node3D).global_basis.x * 0.10).normalized()
	var x := _haft_from(Vector3.ZERO, d)
	x.origin = g0 - d * (HAFT_POINT - 0.75)
	plant = x
	plant_w = 1.0
	plant_hold = 2.35
	gripped = true

func turn(bone: String, deg: Vector3, rate := 9.0) -> void: fb.turn(bone, deg, rate)

func slack(rate := 6.0) -> void: fb.slack(rate)



func _tick_feel(dt: float) -> void:
	if state not in [INTRO, PAIRED, FINISHER, AIR, HOLD]:
		fb.apart(1.15, 2.6, strike_dir)
	fb.tick(dt, state != PAIRED)
	plant_w = move_toward(plant_w, 1.0 if plant != null else 0.0, dt * (5.0 if plant != null else 6.0))
	rw = move_toward(rw, 1.0 if gripped and plant != null else 0.0, dt * 5.0)



func _arms() -> void:
	var inv := skel.global_transform.affine_inverse()
	if rw > 0.0 and plant != null:
		var x: Transform3D = plant
		var p := x.origin - x.basis.z.normalized() * plant_hold
		var h := skel.get_bone_global_pose(_bi("hand.R")).origin
		IK.reach(skel, _bi("upper_arm.R"), _bi("forearm.R"), _bi("hand.R"), h.lerp(inv * p, rw), Vector3(0.7, -1.0, 0.25))
	if lw > 0.0 and reach_l != Vector3.INF:
		var h2 := skel.get_bone_global_pose(_bi("hand.L")).origin
		IK.reach(skel, _bi("upper_arm.L"), _bi("forearm.L"), _bi("hand.L"), h2.lerp(inv * reach_l, lw), Vector3(-1.0, 0.2, 0.6))

# --- Warnings --------------------------------------------------------------------------------------
const RED := ["stomp", "leap", "reel", "lash", "grab", "rush"]
func _mark(w: float, l: float, a: String, round_ := false) -> Node3D:
	return Tell.make(g, w, l, Feel.DODGE_COL if a in RED else Feel.PARRY_COL, round_) if feel else g.fx3d.make_telegraph(w, l)

func _warn(n, a: String, ramp: float) -> void:
	if not is_instance_valid(n):
		return
	if n is MeshInstance3D and n.has_method("warn"):
		n.warn(Feel.DODGE_COL if a in RED else Feel.PARRY_COL, ramp)
	else:
		g.fx3d.set_telegraph(n, true, ramp)

## Seconds of wind-up. The first blow of a string takes its time; those that follow do not.
func _wind(a: String) -> float:
	var w := float(ATTACKS[a]["windup"]) * _speed()
	w = maxf(w, 0.52 if a in ["slash", "back", "kick", "counter"] else 0.66) if feel and not chained_blow else w
	return w * (LEARN if learning(a in RED) else 1.0)

## The first boss is where parrying and the Shadow Step are learned: until one of his gold blows has been parried he takes
## longer over them, and the same for the red ones until one has been left in time. Then he fights as he was built. Not on Hard.
const LEARN := 1.35
const FIRST := 0.75            # and what his blows cost is less than the later bosses' all through
var learned := {"at": [-1, -1]}
func learning(red: bool) -> bool:
	if not g.combat.eased():
		return false
	var s: Dictionary = g.combat.stats
	if int(learned["at"][0]) < 0:
		learned["at"] = [int(s["parries"]), int(s["perfect_dodges"])]
	return int(s["perfect_dodges" if red else "parries"]) <= int(learned["at"][1 if red else 0])

## Back, held, and through.
func _cock(r: float) -> float: return Body.cock(r)

func _cue(ramp: float) -> void:
	var red := attack in RED
	if ((g.player.global_position - g.enemy.global_position) * Vector3(1, 0, 1)).length() < 9.0:
		g.get_meta("press").ask("boss", (1.0 - ramp) * _wind(attack) + (0.46 if attack == "leap" else 0.0), red)
	edge_mat.emission = Color("#b45cff").lerp(Feel.DODGE_COL if red else Feel.PARRY_COL, smoothstep(0.1, 0.45, ramp))
	edge_mat.emission_energy_multiplier = lerpf(1.2, 6.5, smoothstep(0.15, 0.6, ramp))
	# The moment to answer: a glint runs off the blade a third of a second before it lands. Gold: guard. Red: step aside.
	if not glinted and (1.0 - ramp) * _wind(attack) + (0.46 if attack == "leap" else 0.0) < 0.34:
		glinted = true
		g.combat.fx.star(sword.global_position - sword.global_basis.z.normalized() * HAFT_POINT * 0.85, Feel.DODGE_COL if red else Feel.PARRY_COL, 1.5, 0.22)
	if ramp >= Feel.COCK[0] and not cocked:
		cocked = true
		g.combat.sfx("tell_red" if red else "tell_gold", sword.global_position, -7.0)

# --- How it wakes ----------------------------------------------------------------------------------
func _once(k: String) -> bool:
	if intro_done.has(k):
		return false
	intro_done[k] = true
	return true

const WAKE := {"look": 0.9, "grip": 1.35, "snap": 2.15, "rip": 2.6, "roar": 3.0, "end": 4.5}
func _wake(e: CharacterBody3D) -> void:
	e.velocity = Vector3.ZERO
	var c = g.combat
	var head := _bone_world("head")
	if _once("start"):
		var k: Vector3 = (g.player.global_position - e.global_position) * Vector3(1, 0, 1)
		e.rotation.y = atan2(-k.x, -k.z)
		if cine_intro:      # the first time his plinth is read before he stirs (the story's own shots, six seconds of them)
			t = -1.5 if slow_wake <= 0.0 else -slow_wake
		_bury()
		gripped = false
		if not cine_intro:
			var f := _front()
			var s := e.global_basis.x.normalized()
			var o: Vector3 = g._feet(e)
			c.giant.g = g
			# One view: low at his bowed helm, up with him as he stands, and back to Kael's shoulder.
			c.giant.shot(WAKE["end"] + 0.6, func(_x: float) -> Vector3:
					var u := smoothstep(0.2, 3.6, t)
					return o + f * lerpf(4.1, 7.2, u) - s * lerpf(1.9, 1.2, u) + Vector3.UP * lerpf(0.75, 1.15, u),
				func(_x: float) -> Vector3: return o + Vector3.UP * lerpf(1.7, 3.2, smoothstep(1.7, 3.0, t)) + s * 0.3,
				{"fov": 52.0, "in": 0.01, "out": 1.1})
		c.sfx("void", head, -6.0, 0.6)
	eye_mat.emission_energy_multiplier = lerpf(1.6 if slow_wake > 0.0 else 0.0, 4.0, smoothstep(0.5, 1.3, t))
	# It hears him first. It looks up, and shakes its head at him, once, slowly. Then it does as it was told.
	if slow_wake > 0.0 and t < 0.0:
		eye_mat.emission_energy_multiplier = 1.6 * smoothstep(-4.6, -3.6, t)
		if t > -4.4 and _once("hears"):
			turn("head", Vector3(20, 0, 0), 1.6)
			c.sfx("sentinel_effort", head, -8.0, 0.6)
		if t > -2.9 and _once("no1"): turn("head", Vector3(20, 24, 0), 2.6)
		if t > -2.0 and _once("no2"): turn("head", Vector3(20, -24, 0), 2.2)
		if t > -1.0 and _once("no3"): turn("head", Vector3(20, 0, 0), 2.6)
	if t > WAKE["look"] and _once("look"):
		turn("head", Vector3(16, 0, 0), 4.0)
		c.sfx("sentinel_effort", head, -2.0, 0.85)
	if t > WAKE["grip"] and _once("grip"):
		gripped = true
		c.sfx("guard", _bone_world("hand.R"), 0.0, 0.6)
	if t > WAKE["snap"] - 0.35 and _once("stone"):
		c.sfx("stone_rip", _loc(Vector3(1.1, 0, -1.4)), 4.0)
	_update_chains(smoothstep(0.9, 2.0, t))
	if t > WAKE["snap"] and _once("snap"):
		slack(4.0)
		_break_chains()
		c.sfx("chain_snap", head, 3.0)
		_play("KneelOut", 0.0, 0.62, 0.2)
	if t > WAKE["snap"] and plant != null:      # it comes up out of the stone with him
		var u := clampf((t - WAKE["snap"]) / (WAKE["rip"] - WAKE["snap"]), 0.0, 1.0)
		var x: Transform3D = plant
		x.origin += Vector3.UP * g.get_physics_process_delta_time() * (0.35 + 2.6 * u * u)
		x.origin += Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)) * 0.012
		plant = x
	if t > WAKE["rip"] and _once("rip"):
		var p := _loc(Vector3(1.15, 0.05, -1.35))
		c.clash.upheave(p + Vector3.UP * 0.1, 2.2, 6, Color("#8f8a82"), 10.0)
		c.fx.burst("stone", p, Vector3.UP, 2.0)
		c.fx.burst("dust", p, Vector3.UP, 2.0)
		g.cam_shake = maxf(g.cam_shake, 0.7)
		_unprop()
	if t > WAKE["roar"] and _once("roar"):
		_play("Power", 32.0, 1.15, 0.3)
		c.sfx("sentinel_roar", head, 5.0)
		if not cine_intro:
			_say("intro1", "THE SENTINEL:  \"None pass. The watch is kept.\"")
	if t > WAKE["roar"] + 0.9 and not cine_intro:
		_say("intro2", "THE SENTINEL:  \"Draw, or turn back.\"")
	var skip: bool = not cine_intro and t > 0.5 and (Input.is_key_pressed(KEY_ESCAPE) or Input.is_key_pressed(KEY_F) or Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT))
	if skip or t > WAKE["end"] and not (cine_intro and g.cinematic != null and g.cinematic.active):
		_awake()

func _awake() -> void:
	if skip_left():
		g.combat.giant.release()
	_break_chains()
	_unprop()
	slack()
	eye_mat.emission_energy_multiplier = 3.0
	state = CHASE
	t = 0.0
	cooldown = 0.5
	if music == null:
		music = preload("res://scripts/combat/boss_music.gd").make(g, "sentinel")
		music.phase(1)

func skip_left() -> bool: return t < WAKE["end"]

# --- Two bodies, one move ----------------------------------------------------------------------------
func _torso() -> Dictionary: return fb.torso()

## As he kneels he is turned from the way he stands: a frame that goes by his back (x his right, -z where his chest points).
func _chest_frame() -> Transform3D:
	var bk: Vector3 = _torso()["back"]
	bk = (bk * Vector3(1, 0, 1)).normalized()
	return Transform3D(Basis.looking_at(-bk, Vector3.UP), g._feet(g.enemy))

static func _ease(a: float, b: float, x: float) -> float: return smoothstep(a, b, x)

## Points along a line of [time, value], eased through each.
static func _path(k: Array, x: float) -> Vector3: return Body.path(k, x)

func _stand(p: Vector3, face: Vector3) -> Transform3D: return Body.stand(p, face, _front())

func _on_floor(p: Vector3) -> Vector3: return Body.on_floor(g, p)

func _enter_pair() -> void:
	_hide_teles()
	state = PAIRED
	t = 0.0
	if clip != "KneelIdle":
		_play("KneelIdle", 0.0, 1.0, 0.25, true)
	if plant == null:
		_prop()
	if music != null:
		music.duck = 1.0

## On his knee, the halberd propped before him: Kael takes the haft, hauls it back, and rams it into the helm.
func grab_move() -> Dictionary:
	_enter_pair()
	var c = g.combat
	var from: Vector3 = g.player.global_position + Vector3.DOWN * 0.9
	var butt := _loc(PROP)
	var mark := _on_floor(_loc(PROP + Vector3(0.05, 0.0, -0.68)))
	var run := clampf(from.distance_to(mark) / 8.5, 0.12, 0.6)
	var s: float = c.paired.open_side(_loc(Vector3(0, 1.8, -1.4)), (g.enemy as Node3D).global_basis.x.normalized(), 4.2, -1.0)
	var base: Vector3 = (plant as Transform3D).origin - butt
	var haft_dir := func(x: float) -> Vector3:
		var u := x - run
		var up := base.normalized()
		var back := (Vector3.UP + _front() * 0.42).normalized()
		var at := (_bone_world("head") + Vector3.UP * 0.18 + _front() * 0.16 - butt).normalized()
		var d := up.slerp(back, _ease(0.18, 0.62, u))
		d = d.slerp(at, clampf(pow(clampf((u - 0.72) / 0.18, 0.0, 1.0), 2.0), 0.0, 1.0))
		return d.slerp(up, _ease(0.98, 1.5, u))
	var hold := func(x: float, m: float) -> Vector3: return butt + (haft_dir.call(x) as Vector3) * m
	return {"secs": run + 1.85, "in": 0.35, "out": 0.7,
		"feet": func(x: float) -> Transform3D:
			var u := x - run
			plant = _haft_from(butt, haft_dir.call(x))
			if u < 0.0:
				var k := _ease(0.0, run, x)
				return _stand(_on_floor(from.lerp(mark, k)), mark - from if k < 0.6 else -_front())
			var p := mark + _front() * (0.22 * _ease(0.2, 0.62, u) - 0.34 * _ease(0.72, 0.9, u) + 1.0 * _ease(1.15, 1.6, u))
			return _stand(_on_floor(p), -_front()),
		"body": func(x: float) -> Array:
			var u := x - run
			if u < 0.0:
				return ["pair_run", "guard", "Sprint_Loop", fposmod(x, 0.66), 1.0]
			if u < 1.12:
				return ["ladder", "guard", "Push_Loop", 0.35 + 0.5 * _ease(0.7, 0.95, u), 1.0]
			return ["pair_off", "guard", "Sword_Idle", u, 1.0],
		"limbs": func(x: float) -> Dictionary:
			var u := x - run
			var w := _ease(0.0, 0.14, u) * (1.0 - _ease(1.02, 1.16, u))
			return {"hand_r": hold.call(x, 1.42), "hand_l": hold.call(x, 1.12), "w": w} if w > 0.0 else {},
		"tilt": func(x: float) -> Quaternion:
			var u := x - run
			return Quaternion(Vector3.RIGHT, 0.26 * _ease(0.15, 0.6, u) * (1.0 - _ease(0.7, 0.86, u)) - 0.34 * _ease(0.72, 0.9, u) * (1.0 - _ease(1.05, 1.4, u))),
		"beats": [
			[run + 0.04, func(): c.sfx("guard", hold.call(run, 1.3), 0.0, 0.8)],
			[run + 0.22, func():
				turn("chest", Vector3(-14, 6, 0), 5.0)
				turn("head", Vector3(10, 0, 0), 5.0)
				c.sfx("kael_effort", g.player.global_position, 0.0, 0.85)
				c.sfx("sentinel_effort", _bone_world("head"), 0.0, 0.9)],
			[run + 0.74, func(): c.sfx("axe_swing", butt, 2.0, 1.15)],
			[run + 0.90, _helm_blow],
			[run + 1.2, func():
				slack(3.5)
				c.sfx("sentinel_stagger", _bone_world("head"), 0.0)]],
		"eye": func(x: float) -> Vector3:
			var u := _ease(0.0, run + 1.0, x)
			return _loc(Vector3(s * lerpf(4.5, 3.5, u), lerpf(1.35, 1.75, u), lerpf(-4.1, -3.5, u))),
		"look": func(x: float) -> Vector3: return _loc(Vector3(0.35, lerpf(1.6, 2.05, _ease(run, run + 0.9, x)), -1.25)),
		"fov": func(x: float) -> float: return 50.0 - 6.0 * _ease(run + 0.6, run + 0.9, x),
		"done": func():
			_unprop()
			if music != null:
				music.duck = 0.0
			if g.enemy_dead or state != PAIRED:
				return
			c.duel.broken_t = 0.0
			_open(1.25, "")
			_play("Reel", 14.0, 1.1, 0.2)
			on_damage(0.0)}      # and if that was enough to change the fight, it changes now

func _helm_blow() -> void:
	var c = g.combat
	var h := _bone_world("head") + Vector3.UP * 0.12
	var f := _front()
	turn("head", Vector3(44, -14, 6), 40.0)
	turn("chest", Vector3(20, -6, 0), 22.0)
	turn("spine", Vector3(9, 0, 0), 20.0)
	c.fx.burst("metal", h, f + Vector3.UP * 0.6, 2.4)
	c.fx.burst("plate", h, f + Vector3.UP * 0.8, 2.4)
	c.fx.burst("dust", h, Vector3.UP, 0.8)
	c.sfx("hit_metal_heavy", h, 6.0, 0.78)
	c.sfx("slam", h, 0.0, 1.3)
	if not shed("crown", f + Vector3.UP):
		shed_next(f)
	c.finisher.bare = true
	c.duel._finishing_blow()
	c.finisher.bare = false

## Beaten to his knees. Kael runs in behind him, goes up his back hand over hand, drives the sword in between the
## shoulders, works it, and tears out what has kept him standing. He falls on his face. One view, start to end.
func kill_move() -> Dictionary:
	_enter_pair()
	var c = g.combat
	var e: Node3D = g.enemy
	var cf := _chest_frame()
	var fr := {"cf": cf}      # it follows him while he settles, and is fixed once Kael is off the ground
	var loc := func(v: Vector3) -> Vector3: return (fr["cf"] as Transform3D) * v
	var from: Vector3 = g.player.global_position + Vector3.DOWN * 0.9
	var rl: Vector3 = cf.affine_inverse() * from
	var s: float = c.paired.open_side(loc.call(Vector3(0, 2.0, 0.6)), cf.basis.x, 4.6, 1.0 if rl.x >= 0.0 else -1.0)
	var round_at: Vector3 = Vector3(Vector3((1.0 if rl.x >= 0.0 else -1.0) * 2.9, 0.0, 0.1 if rl.z < 0.6 else 1.6))
	var foot_at := Vector3(s * 0.30, 0.0, 1.65)
	var far: float = from.distance_to(cf * round_at) + round_at.distance_to(foot_at)
	var r := clampf(far / 9.0, 0.35, 0.85)
	var land_at := Vector3(s * 1.15, 0.0, 2.35)
	var T := {"up": r + 0.30, "top": r + 1.85, "in": r + 2.42, "twist": r + 3.30, "heave": r + 3.65, "out": r + 4.45, "off": r + 4.80, "down": r + 5.36, "end": r + 5.36 + Feel.HOLD_SHOT + 0.3}
	# Where he has got to on the back: 0 at the belt, 1 with his feet on it.
	var high := func(x: float) -> float:
		var u := clampf((x - T["up"]) / (T["top"] - T["up"]), 0.0, 1.0) * 3.0
		return (floorf(u) + smoothstep(0.15, 0.85, u - floorf(u))) / 3.0
	var on_back := func(x: float) -> Vector3:
		var b := _torso()
		return b["hips"] + b["up"] * lerpf(-1.45, 0.02, high.call(x)) + b["back"] * 1.0
	var wound := func() -> Vector3:
		var b := _torso()
		return b["neck"] - b["up"] * 0.30 + b["back"] * 0.55
	var into := func() -> Vector3:
		var b := _torso()
		return (-b["back"] * 0.90 - b["up"] * 0.42).normalized()
	var hilt_at := func(x: float) -> Vector3:
		var b := _torso()
		var w: Vector3 = wound.call()
		var d: Vector3 = into.call()
		var out: float = lerpf(0.4, 1.28, _ease(T["top"] - 0.1, T["in"] - 0.12, x)) if x < T["in"] - 0.10 else lerpf(1.28, 0.42, clampf((x - T["in"] + 0.10) / 0.10, 0.0, 1.0))
		out += 0.34 * _ease(T["heave"], T["out"] - 0.12, x) + 0.45 * _ease(T["out"] - 0.10, T["out"] + 0.12, x)
		var side := 0.0
		if x > T["twist"] - 0.25 and x < T["out"]:
			side = 0.20 * sin((x - T["twist"] + 0.25) * 7.5) * (1.0 - _ease(T["heave"], T["out"], x) * 0.7)
		var shake := 0.018 * _ease(T["heave"], T["heave"] + 0.3, x) * (1.0 if x < T["out"] else 0.0)
		return w - d * out + b["right"] * side + b["up"] * (0.32 * _ease(T["top"], T["in"] - 0.15, x) * (1.0 if x < T["in"] - 0.1 else 0.0) + shake * sin(x * 61.0))
	return {"secs": T["end"], "in": 0.6, "out": 1.6,
		"feet": func(x: float) -> Transform3D:
			_kill_body(x, T, hilt_at, wound, into)
			if x < T["up"]:
				fr["cf"] = (fr["cf"] as Transform3D).interpolate_with(_chest_frame(), 0.12)
			var round_: Vector3 = loc.call(round_at)
			var foot: Vector3 = _on_floor(loc.call(foot_at))
			var land: Vector3 = _on_floor(loc.call(land_at))
			var ahead: Vector3 = -(fr["cf"] as Transform3D).basis.z
			if x < r:
				var k := smoothstep(0.0, 1.0, x / r) * 0.5 + 0.5 * x / r
				var p := _round(from, round_, foot, k)
				var q := _round(from, round_, foot, k + 0.05)
				return _stand(_on_floor(p), q - p if k < 0.86 else ahead)
			if x < T["up"]:
				var k: float = (x - r) / (T["up"] - r)
				return _stand(foot.lerp(on_back.call(x), k) + Vector3.UP * sin(k * PI) * 0.35, ahead)
			if x < T["off"]:
				return _stand(on_back.call(x), -(_torso()["back"] as Vector3))
			var k2 := clampf((x - T["off"]) / 0.46, 0.0, 1.0)
			if not intro_done.has("leap_from"):
				intro_done["leap_from"] = g.player.global_position + Vector3.DOWN * 0.9
			return _stand((intro_done["leap_from"] as Vector3).lerp(land, k2) + Vector3.UP * sin(k2 * PI) * 0.7, ahead),
		"body": func(x: float) -> Array:
			if x < r:
				return ["pair_run", "guard", "Sprint_Loop", fposmod(x * 1.05, 0.66), 1.0]
			if x < T["up"]:
				return ["pair_leap", "step", "NinjaJump_Start", 0.30 + (x - r), 1.0]
			if x < T["top"] - 0.12:
				return ["ladder", "guard", "Idle_Loop", 0.0, 1.0]
			if x < T["in"] - 0.10:
				return ["pair_lift", "guard", "Sword_Attack", lerpf(4.0, 8.6, _ease(T["top"] - 0.12, T["in"] - 0.15, x)) / 30.0, 1.0]
			if x < T["out"]:
				return ["pair_lift", "guard", "Sword_Attack", (lerpf(8.6, 13.6, clampf((x - T["in"] + 0.10) / 0.12, 0.0, 1.0)) - 4.0 * _ease(T["heave"], T["out"], x)) / 30.0, 1.0]
			if x < T["off"]:
				return ["pair_tear", "attack", "Idle_Shield_Break", (4.0 + 20.0 * (x - T["out"])) / 30.0, 1.0]
			if x < T["off"] + 0.46:
				return ["pair_off", "step", "Jump_Loop", x, 1.0]
			if x < T["off"] + 1.0:
				return ["pair_land", "step", "Jump_Land", (5.0 + (x - T["off"] - 0.46) * 40.0) / 30.0, 1.0]
			return ["pair_rest", "gesture", "Sword_Idle", fposmod(x, 1.6), 0.6],
		"limbs": func(x: float) -> Dictionary: return _kill_limbs(x, T, high, hilt_at, wound),
		"tilt": func(x: float) -> Quaternion:
			var w := _ease(r, T["up"], x) * (1.0 - _ease(T["off"], T["off"] + 0.3, x))
			var up: Vector3 = _torso()["up"]
			var lean := atan2(up.dot(-(fr["cf"] as Transform3D).basis.z), up.y)
			return Quaternion(Vector3.RIGHT, -lean * w + 0.22 * _ease(T["heave"], T["out"], x) * (1.0 - _ease(T["out"] + 0.1, T["off"] + 0.2, x))),
		"beats": [
			[r, func(): c.sfx("kael_effort", g.player.global_position, 0.0)],
			[T["up"], func():
				c.sfx("hit_metal", g.player.global_position, -2.0, 0.8)
				shed("cape", (_torso()["back"] as Vector3) - (_torso()["right"] as Vector3) * s)      # the first thing his hand closes on comes away in it
				c.fx.burst("plate", on_back.call(T["up"]) + Vector3.UP, -_front(), 0.8)
				turn("chest", Vector3(12, 10 * s, 0), 8.0)
				c.sfx("sentinel_effort", _bone_world("head"), 1.0)],
			[r + 0.95, func():      # he tries to throw him
				turn("chest", Vector3(-10, -24 * s, 8 * s), 9.0)
				turn("spine", Vector3(-4, -12 * s, 6 * s), 9.0)
				g.cam_shake = maxf(g.cam_shake, 0.3)
				c.sfx("sentinel_pain", _bone_world("head"), 2.0, 0.85)],
			[r + 1.4, func():
				turn("chest", Vector3(4, 12 * s, 0), 7.0)
				turn("spine", Vector3.ZERO, 7.0)
				c.sfx("iron_step", g._feet(g.enemy), 1.0)],
			[T["in"] - 0.16, func():
				c.sfx("kael_effort", g.player.global_position, 3.0, 0.9)
				c.sfx("swing_heavy", g.player.global_position, 2.0)],
			[T["in"], func(): _drive_in(wound.call(), into.call())],
			[T["twist"], func(): _work_it(wound.call(), into.call(), s)],
			[T["heave"], func():
				c.sfx("void_tear", wound.call(), 4.0)
				c.sfx("kael_effort", g.player.global_position, 3.0, 0.72)
				turn("chest", Vector3(26, 0, 0), 2.6)
				turn("head", Vector3(34, 0, 0), 2.6)],
			[T["out"], func(): _tear_out(wound.call(), into.call())],
			[T["down"], _crash],
			[T["down"] + 0.22, func(): c.sfx("hit_metal_heavy", _loc(Vector3(1.6, 0, -2.6)), 2.0, 0.7)],
			[T["down"] + 0.5, func(): c.sfx("void_drain", _bone_world("chest"), -2.0)]],
		"eye": func(x: float) -> Vector3:
			var v := _path([[0.0, Vector3(4.8, 1.7, 4.0)], [r + 0.3, Vector3(3.2, 1.9, 4.9)], [T["top"], Vector3(1.9, 2.8, 4.6)], [T["twist"], Vector3(2.2, 3.2, 3.7)], [T["out"], Vector3(3.4, 2.8, 3.6)],
				[T["down"], Vector3(4.6, 1.3, 2.2)], [T["end"], Vector3(5.2, 1.5, 2.6)]], x)
			return loc.call(Vector3(v.x * s, v.y, v.z)),
		"look": func(x: float) -> Vector3:
			var v := _path([[0.0, Vector3(0, 1.5, 0.3)], [r + 0.3, Vector3(0, 1.55, 0.9)], [T["top"], Vector3(0, 2.4, 0.8)], [T["twist"], Vector3(0, 2.65, 0.7)], [T["out"], Vector3(0, 2.5, 0.6)],
				[T["down"], Vector3(0.2, 0.75, -0.5)], [T["end"], Vector3(0.2, 0.7, -0.3)]], x)
			return loc.call(Vector3(v.x * s, v.y, v.z)),
		"fov": func(x: float) -> float: return 50.0 - 7.0 * _ease(r + 0.3, T["twist"], x) + 5.0 * _ease(T["out"], T["down"], x),
		"home": func() -> Vector2: 
			var hv: Vector3 = (loc.call(Vector3(0.2 * s, 0.7, -0.3)) as Vector3) - (loc.call(Vector3(5.2 * s, 1.5, 2.6)) as Vector3)
			return Vector2(atan2(-hv.x, -hv.z), g.CAMERA_PITCH),
		"done": _after_kill}

## Through all three, evenly: round him, never through him.
func _round(a: Vector3, m: Vector3, b: Vector3, k: float) -> Vector3: return Body.round_(a, m, b, k)

func _kill_limbs(x: float, T: Dictionary, high: Callable, hilt_at: Callable, _wound: Callable) -> Dictionary:
	if x < T["up"] - 0.1 or x > T["off"] + 0.02:
		return {}
	var b := _torso()
	var w := _ease(T["up"] - 0.1, T["up"] + 0.05, x) * (1.0 - _ease(T["off"] - 0.08, T["off"], x))
	var surf: Vector3 = b["back"] * 0.62
	var out := {"w": w}
	# Three pulls: one hand and the other foot go up together, and hold while the next pair goes.
	var h: float = clampf((x - T["up"]) / (T["top"] - T["up"]), 0.0, 1.0) * 3.0
	var root := lerpf(-1.45, 0.02, float(high.call(x)))
	for q in 2:
		var sd := -1.0 if q == 0 else 1.0
		var n := "l" if q == 0 else "r"
		var held := 0.0
		var lift := 0.0
		# this pair moves on the odd or the even pull
		for k in 3:
			var mv := smoothstep(0.0, 0.7, h - float(k)) if k % 2 == q else 0.0
			held += mv * 0.72
			if k % 2 == q and h > float(k) and h < float(k) + 0.7:
				lift = sin((h - float(k)) / 0.7 * PI) * 0.16
		out["hand_" + n] = b["hips"] + b["up"] * minf(0.42 + held, root + 1.95) + surf + b["right"] * sd * 0.27 + b["back"] * lift
		out["foot_" + ("r" if q == 0 else "l")] = b["hips"] + b["up"] * clampf(-1.35 + held * 0.85, root - 0.05, root + 0.5) + surf * 0.9 - b["right"] * sd * 0.20 + b["back"] * lift * 0.7
	if x > T["top"] - 0.12:      # set: feet on the belt, the sword in both hands
		var k := _ease(T["top"] - 0.12, T["top"] + 0.12, x)
		out["foot_l"] = (out["foot_l"] as Vector3).lerp(b["hips"] + b["up"] * 0.12 + surf * 0.95 - b["right"] * 0.26, k)
		out["foot_r"] = (out["foot_r"] as Vector3).lerp(b["hips"] + b["up"] * 0.0 + surf * 0.95 + b["right"] * 0.26, k)
		out["hand_r"] = (out["hand_r"] as Vector3).lerp(hilt_at.call(x), k)
		out["blade"] = (( _wound.call() as Vector3) - (hilt_at.call(x) as Vector3)).normalized() if x < T["out"] + 0.05 else (b["up"] * 0.8 + b["back"] * 0.5).normalized()
		if x > T["in"] - 0.35 and x < T["out"] + 0.1:
			out.erase("hand_l")
			out["both"] = true
		elif x >= T["out"] + 0.1:
			out.erase("hand_l")
	return out

## What his body does all through it, and what is pulled out of him.
func _kill_body(x: float, T: Dictionary, hilt_at: Callable, wound: Callable, into: Callable) -> void:
	var c = g.combat
	# He reaches over his shoulder for the man on his back, twice.
	var grab := _ease(T["in"] + 0.25, T["in"] + 0.6, x) * (1.0 - _ease(T["twist"] - 0.05, T["twist"] + 0.12, x)) + _ease(T["heave"] + 0.05, T["heave"] + 0.35, x) * (1.0 - _ease(T["out"] - 0.1, T["out"] + 0.15, x))
	lw = grab
	reach_l = g.player.global_position + Vector3.UP * 0.45 - (_torso()["back"] as Vector3) * 0.35 - (_torso()["right"] as Vector3) * 0.25
	if x > T["in"] + 0.12 and x < T["out"]:
		turn("spine", Vector3(3.0 * sin(x * 9.0), 7.0 * sin(x * 6.1), 5.0 * sin(x * 7.3)), 10.0)
	strand_k = _ease(T["heave"], T["out"], x) if x < T["out"] else maxf(0.0, 1.0 - (x - T["out"]) / 0.28)
	if x > T["heave"]:
		var tip: Vector3 = (hilt_at.call(x) as Vector3) + (into.call() as Vector3) * 1.2 if x < T["off"] else strand_to
		_strands(wound.call(), tip, x < T["out"])
	if x > T["out"]:
		var dim := 1.0 - _ease(T["out"], T["down"] + 1.4, x)
		eye_mat.emission_energy_multiplier = 7.0 * maxf(0.0, 1.0 - (x - T["out"]) / 0.5)
		edge_mat.emission_energy_multiplier = 2.4 * dim
		_drain(dim)
	# The halberd stands till he goes, then goes with him.
	if x > T["out"] + 0.25 and plant != null:
		gripped = false
		var k := pow(clampf((x - T["out"] - 0.25) / (T["down"] + 0.2 - T["out"] - 0.25), 0.0, 1.0), 2.0)
		var butt := _loc(PROP)
		plant = _haft_from(butt + Vector3.UP * 0.07, Vector3.UP.slerp((_front() * 0.8 + (g.enemy as Node3D).global_basis.x * 0.62).normalized() + Vector3.UP * 0.03, k))
	if c.fx != null and x > T["heave"] and x < T["out"] and randf() < 0.22:
		c.fx.burst("void", wound.call(), -(into.call() as Vector3), 0.45)

func _drive_in(p: Vector3, d: Vector3) -> void:
	var c = g.combat
	c.weigh("heavy", d)
	turn("chest", Vector3(24, 0, 0), 30.0)
	turn("head", Vector3(36, 0, 0), 26.0)
	c.fx.burst("metal", p, -d + Vector3.UP * 0.5, 1.8)
	c.fx.burst("plate", p, -d + Vector3.UP * 0.6, 1.8)
	c.fx.burst("void", p, -d, 0.7)
	c.sfx("hit_metal_heavy", p, 5.0, 0.85)
	c.sfx("hit_flesh", p, 3.0, 0.7)
	c.sfx("sentinel_stagger", _bone_world("head"), 5.0)

func _work_it(p: Vector3, d: Vector3, s: float) -> void:
	var c = g.combat
	c.weigh("heavy", d)
	turn("chest", Vector3(14, 20 * s, -8 * s), 26.0)
	turn("head", Vector3(20, -26 * s, 0), 22.0)
	c.fx.burst("plate", p, -d + Vector3.UP * 0.4, 2.0)
	c.fx.burst("void", p, -d + Vector3.UP * 0.3, 0.9)
	c.sfx("plate_break", p, 4.0, 0.8)
	c.sfx("sentinel_pain", _bone_world("head"), 5.0, 0.8)
	shed_next((g.enemy as Node3D).global_basis.x * s)

func _tear_out(p: Vector3, d: Vector3) -> void:
	var c = g.combat
	c.weigh("finisher", -d)
	strand_to = g.combat._tip()
	c.fx.burst("void", p, -d + Vector3.UP * 0.4, 1.7)
	c.fx.burst("plate", p, -d + Vector3.UP * 0.7, 2.0)
	c.sfx("hit_metal_heavy", p, 4.0, 0.65)
	c.sfx("sentinel_death", _bone_world("head"), 6.0)
	slack(5.0)
	_play("DieFace", 27.0, 0.86, 0.34)
	for hb in halo_blades:      # what answered to him falls where it hangs
		if hb["state"] in ["orbit", "aim", "fly", "spent"] and is_instance_valid(hb["node"]):
			hb["state"] = "done"
			if hb.has("tele") and is_instance_valid(hb["tele"]):
				(hb["tele"] as Node3D).visible = false
			var n: Node3D = hb["node"]
			var y: float = (g.kit.gy(n.global_position.x, n.global_position.z) if g.kit != null else g._feet(g.enemy).y) + 0.06
			var tw := n.create_tween()
			tw.set_parallel(true)
			tw.tween_property(n, "global_position:y", y, randf_range(0.45, 0.8)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(n, "rotation:x", PI * 0.5, 0.7)

func _crash() -> void:
	var c = g.combat
	var p := _loc(Vector3(0, 0.1, -1.4))
	c.weigh("finisher")
	c.hitstop(0.05)
	c.clash.upheave(p, 2.6, 7, Color("#8f8a82"), 14.0)
	for i in 5:
		var a := TAU * i / 5.0
		c.fx.burst("dust", p + Vector3(sin(a), 0.0, cos(a)) * 1.1, Vector3(sin(a), 0.5, cos(a)), 2.0)
	c.fx.burst("stone", p, Vector3.UP, 1.6)
	c.sfx("body_fall", p, 7.0)
	if music != null:
		music.leave()
		music = null

## The violet goes out of him: the glow painted in his armour, and his blade.
var _lit: Array = []
func _drain(k: float) -> void:
	if _lit.is_empty():
		for m in model.find_children("*", "MeshInstance3D", true, false):
			var mi := m as MeshInstance3D
			for i in (mi.mesh.get_surface_count() if mi.mesh != null else 0):
				var mt := mi.get_active_material(i) as BaseMaterial3D
				if mt != null and mt.emission_enabled and mt != edge_mat and mt != eye_mat:
					var own := mt.duplicate() as BaseMaterial3D
					mi.set_surface_override_material(i, own)
					_lit.append([own, own.emission_energy_multiplier])
		_lit.append([null, 0.0])
	for l in _lit:
		if l[0] != null:
			(l[0] as BaseMaterial3D).emission_energy_multiplier = float(l[1]) * k

## Roots of it, strung between the wound and the point of the blade.
func _strands(a: Vector3, b: Vector3, taut: bool) -> void:
	if strands == null:
		strands = MeshInstance3D.new()
		strands.mesh = ImmediateMesh.new()
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		strands.material_override = m
		strands.top_level = true
		strands.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		g.world_root.add_child(strands)
		strands.global_transform = Transform3D.IDENTITY
	var im := strands.mesh as ImmediateMesh
	im.clear_surfaces()
	if strand_k <= 0.01:
		return
	if not taut:
		a = b.lerp(a, strand_k)
	var ax := (b - a)
	if ax.length() < 0.06:
		return
	var cam: Vector3 = g.camera.global_position
	var sidev := ax.cross(cam - a).normalized()
	var upv := sidev.cross(ax.normalized())
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 7:
		var ph := float(k) * 2.4
		var wide := 0.052 * (1.0 - 0.09 * k) * (0.5 + 0.5 * strand_k)
		var prev := []
		for i in 13:
			var u := i / 12.0
			var belly := sin(u * PI)
			var p := a + ax * u + (sidev * sin(ph + u * 5.0 + t * 9.0) + upv * cos(ph * 1.7 + u * 4.0 - t * 7.0)) * belly * (0.05 + 0.10 * (1.0 - strand_k * 0.5))
			var w2 := wide * lerpf(1.0, 0.22, belly * strand_k)
			var row := [p - sidev * w2, p + sidev * w2, Color(0.05, 0.01, 0.08).lerp(Color(0.62, 0.22, 1.0) * 1.5, 0.25 + 0.55 * absf(sin(ph + u * 6.0 + t * 12.0)))]
			if not prev.is_empty():
				for q in [[prev[0], prev[2]], [prev[1], prev[2]], [row[1], row[2]], [prev[0], prev[2]], [row[1], row[2]], [row[0], row[2]]]:
					im.surface_set_color(q[1])
					im.surface_add_vertex(q[0])
			prev = row
	im.surface_end()

func _after_kill() -> void:
	lw = 0.0
	if is_instance_valid(strands):
		strands.queue_free()
	strands = null
	if g.enemy_dead or not is_instance_valid(g.enemy):
		return
	state = FINISHER
	finisher_ok = true
	g._damage_enemy(g.enemy_health + 100.0, "OATH RELEASED")
