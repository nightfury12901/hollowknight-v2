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
## At 18 % it is knocked to a kneel. Strike it (or press F) to climb its back for the finisher.

const RIGGED := "res://assets/megascans/characters/death_samurai_rigged.glb"
## The colossus sculpted for the game, on the same skeleton (tools/blender/people/bestiary.py). `--old-cast` keeps the scan.
const COLOSSUS := "res://assets/characters/cast/sentinel.glb"
const HEIGHT := 4.4                 # the colossus (was 2.35)
const FEET_Y := -1.15
const HIPS_K := HEIGHT / 2.35       # pose hip drops were authored for the 2.35 m figure
const ENEMY_HALF := 1.15   # sanctuary_game.ENEMY_HALF
const KAEL_HALF := 0.9     # sanctuary_game.KAEL_HALF

enum { INTRO, CHASE, WINDUP, STRIKE, RECOVER, STAGGER, KNEEL, AIR, BROKEN, FINISHER }
const BROKEN_AT := 0.18           # fraction of health where it is knocked to a kneel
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
var chains: Array = []                 # [{anchor: Vector3, bone: String, links: Array[Node3D]}]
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
## Difficulty scales with Kael: health with his damage multiplier, its blows with his health, so
## the first boss stays a boss however much Kael has levelled before reaching it.
const BASE_HEALTH := 900.0
var hit_scale := 1.0

func _hit(base_dmg: float) -> float:
	return base_dmg * hit_scale

# --- Attack table: wind-up, recover, zone (start, length, width), damage, shake, pose pair -------
const ATTACKS := {
	"overhead": {"windup": 1.15, "recover": 1.2, "start": -0.3, "len": 5.6, "wid": 2.4, "dmg": 26.0, "shake": 0.8, "w": "windup_over", "s": "strike_over"},
	"sweep":    {"windup": 0.9,  "recover": 0.9, "start": -0.8, "len": 4.0, "wid": 7.0, "dmg": 18.0, "shake": 0.45, "w": "windup_sweep", "s": "strike_sweep"},
	"slash":    {"windup": 0.5,  "recover": 0.24, "start": -0.5, "len": 3.8, "wid": 4.6, "dmg": 12.0, "shake": 0.3, "w": "windup_sweep", "s": "strike_sweep"},
	"stomp":    {"windup": 0.7,  "recover": 0.8, "start": -3.4, "len": 6.8, "wid": 6.8, "dmg": 16.0, "shake": 0.7, "w": "crouch", "s": "strike_over"},
	"leap":     {"windup": 0.9,  "recover": 1.3, "start": -3.4, "len": 6.8, "wid": 6.8, "dmg": 26.0, "shake": 1.0, "w": "crouch", "s": "strike_over"},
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
	var body := COLOSSUS if colossus else RIGGED
	if not ResourceLoader.exists(body):
		return false
	g = game
	model = (load(body) as PackedScene).instantiate() as Node3D
	model.name = "SentinelSamurai"
	var found := model.find_children("*", "Skeleton3D", true, false)
	if found.is_empty():
		model.free()
		return false
	skel = found[0] as Skeleton3D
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
	_free_chains()
	for hb in halo_blades:
		if hb.has("tele") and is_instance_valid(hb["tele"]):
			(hb["tele"] as Node).queue_free()
		if hb["state"] != "halo" and is_instance_valid(hb["node"]):
			(hb["node"] as Node).queue_free()
	halo_blades.clear()
	if is_instance_valid(g) and g.motion_lock and state == FINISHER:
		g.motion_lock = false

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
	var s := 1.0 / model.scale.x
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
## Four chains from iron rings in the floor to its wrists and its collar.
func _build_chains() -> void:
	_free_chains()
	var e: Node3D = g.enemy
	var feet: Vector3 = g._feet(e)
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color("#3a3c42")
	iron.metallic = 0.8
	iron.roughness = 0.55
	var link_mesh := TorusMesh.new()
	link_mesh.inner_radius = 0.07
	link_mesh.outer_radius = 0.13
	link_mesh.rings = 8
	link_mesh.ring_segments = 6
	var spec := [[Vector3(-3.0, 0, -1.4), "hand.L"], [Vector3(3.0, 0, -1.4), "hand.R"], [Vector3(-2.2, 0, 2.6), "spine"], [Vector3(2.2, 0, 2.6), "spine"]]
	for c in spec:
		var anchor: Vector3 = feet + e.global_transform.basis * (c[0] as Vector3)
		anchor.y = g.kit.gy(anchor.x, anchor.z) + 0.05 if g.kit != null else feet.y
		var ring := MeshInstance3D.new()
		var rm := TorusMesh.new()
		rm.inner_radius = 0.22
		rm.outer_radius = 0.34
		ring.mesh = rm
		ring.material_override = iron
		g.world_root.add_child(ring)
		ring.global_position = anchor
		var links: Array = []
		for k in range(14):
			var l := MeshInstance3D.new()
			l.mesh = link_mesh
			l.material_override = iron
			g.world_root.add_child(l)
			links.append(l)
		chains.append({"anchor": anchor, "bone": c[1], "links": links, "ring": ring})
	chained = true

func _bone_world(nm: String) -> Vector3:
	var i: int = bones.get(nm, -1)
	if i < 0:
		return (g.enemy as Node3D).global_position
	return skel.global_transform * skel.get_bone_global_pose(i).origin

func _update_chains(strain: float) -> void:
	if not chained:
		return
	for c in chains:
		var a: Vector3 = c["anchor"]
		var b := _bone_world(String(c["bone"]))
		var links: Array = c["links"]
		var n := links.size()
		var sag := lerpf(0.9, 0.05, strain)
		for k in range(n):
			var t := (float(k) + 0.5) / float(n)
			var p := a.lerp(b, t)
			p.y -= sin(t * PI) * sag
			if strain > 0.6:
				p += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.03 * strain
			var l: Node3D = links[k]
			var dir := (b - a).normalized()
			l.global_position = p
			var up := Vector3.UP if absf(dir.y) < 0.95 else Vector3.RIGHT
			l.global_basis = Basis.looking_at(dir, up) * Basis(Vector3.RIGHT, PI * 0.5 * float(k % 2)) * Basis(Vector3.RIGHT, PI * 0.5)

## The chains snap: links fly outward and fall, then vanish.
func _break_chains() -> void:
	if not chained:
		return
	chained = false
	var feet: Vector3 = g._feet(g.enemy)
	for c in chains:
		for l in c["links"]:
			var n: Node3D = l
			var out := (n.global_position - feet)
			out.y = 0.0
			out = out.normalized() * randf_range(2.0, 5.0) + Vector3(0, randf_range(1.5, 3.5), 0)
			var land := n.global_position + out
			land.y = (g.kit.gy(land.x, land.z) + 0.08) if g.kit != null else feet.y
			var tw := n.create_tween()
			tw.set_parallel(true)
			tw.tween_property(n, "global_position", land, randf_range(0.5, 0.9)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
			tw.tween_property(n, "rotation", Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6)), 0.9)
			tw.chain().tween_interval(6.0)
			tw.chain().tween_callback(n.queue_free)
	g.cam_shake = maxf(g.cam_shake, 0.9)
	g._fx_spawn("slam", feet, feet)
	if g.has_method("play_rumble"):
		g.play_rumble()

func _free_chains() -> void:
	for c in chains:
		for l in c["links"]:
			if is_instance_valid(l):
				(l as Node).queue_free()
		if is_instance_valid(c.get("ring")):
			(c["ring"] as Node).queue_free()
	chains.clear()
	chained = false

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
	gold.albedo_color = Color("#d8b060")
	gold.emission_enabled = true
	gold.emission = Color("#ffc65a")
	gold.emission_energy_multiplier = 0.55
	gold.metallic = 0.8
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.62 * s
	tm.outer_radius = 0.7 * s
	tm.rings = 24
	ring.mesh = tm
	ring.material_override = gold
	ring.rotation_degrees.x = 90.0
	ring.name = "Ring"
	halo.add_child(ring)
	for k in range(6):
		var a := TAU * float(k) / 6.0
		var b := _make_halo_blade()
		halo.add_child(b)
		b.scale = Vector3.ONE * s
		b.position = Vector3(cos(a) * 0.66, sin(a) * 0.66, 0.0) * s
		b.rotation = Vector3(0.0, 0.0, a - PI * 0.5)
		halo_blades.append({"node": b, "state": "halo", "t": 0.0})

func _make_halo_blade() -> Node3D:
	var b := Node3D.new()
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
	g._fx_spawn("slam", feet, feet)
	g.cam_shake = maxf(g.cam_shake, 1.0)
	_shockwave_statues(2)

func _orbit_pos(k: int) -> Vector3:
	var feet: Vector3 = g._feet(g.enemy)
	var a := orbit_a + TAU * float(k) / maxf(1.0, float(halo_blades.size()))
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
					g.fx3d.set_telegraph(hb["tele"], true, clampf(float(hb["t"]) / 0.95, 0.0, 1.0))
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
					hb["tele"] = g.fx3d.make_telegraph(0.9, 8.0)
				var tn: Node3D = hb["tele"]
				var flat: Vector3 = tgt - (hb["node"] as Node3D).global_position
				flat.y = 0.0
				var dirf := flat.normalized() if flat.length() > 0.1 else Vector3.FORWARD
				tn.global_position = tgt - dirf * 3.5 + Vector3(0, 0.02, 0)
				tn.rotation = Vector3(0.0, atan2(-dirf.x, -dirf.z), 0.0)
				tn.visible = true
				hb["dir"] = dirf
			volley_cd = 2.6 if halo_blades.size() > 3 else 3.4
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
	g._fx_spawn("slam", at, at)
	g.cam_shake = maxf(g.cam_shake, 0.25)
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
		g._fx_spawn("slam", at, at)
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

func _blend_to(pose: Dictionary, rate: float, delta: float) -> void:
	var k := 1.0 - exp(-rate * delta)
	for i in skel.get_bone_count():
		var nm := skel.get_bone_name(i)
		var want := _extra(pose, nm)
		var c: Quaternion = cur.get(nm, Quaternion.IDENTITY)
		cur[nm] = c.slerp(want, k)
	hips_off = lerpf(hips_off, float(pose.get("hips", 0.0)) * HIPS_K, k)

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

## Target pose with layered motion: a heavy, speed-matched stride (one step per ~2 m), the knee
## folding on the swinging leg, hips dipping twice per cycle, the free arm counter-swinging and
## the torso counter-twisting; each footfall shakes the ground a little. Breathing when still.
func _pose_for(name: String, moving: bool, delta: float, speed: float = 2.4) -> Dictionary:
	var pose: Dictionary = (POSES[name] as Dictionary).duplicate()
	if moving:
		walk_phase += delta * speed / 2.0 * PI
		var s := sin(walk_phase)
		var c := cos(walk_phase)
		pose["thigh.R"] = (pose.get("thigh.R", Vector3.ZERO) as Vector3) + Vector3(22.0 * s, 0, 0)
		pose["thigh.L"] = (pose.get("thigh.L", Vector3.ZERO) as Vector3) + Vector3(-22.0 * s, 0, 0)
		pose["shin.R"] = (pose.get("shin.R", Vector3.ZERO) as Vector3) + Vector3(-42.0 * maxf(0.0, c), 0, 0)
		pose["shin.L"] = (pose.get("shin.L", Vector3.ZERO) as Vector3) + Vector3(-42.0 * maxf(0.0, -c), 0, 0)
		pose["chest"] = (pose.get("chest", Vector3.ZERO) as Vector3) + Vector3(0, -7.0 * s, 0)
		pose["spine"] = (pose.get("spine", Vector3.ZERO) as Vector3) + Vector3(-3.0, 0, 2.5 * s)
		pose["upper_arm.L"] = (pose.get("upper_arm.L", Vector3.ZERO) as Vector3) + Vector3(0, -16.0 * s, 0)
		pose["hips"] = float(pose.get("hips", 0.0)) - 0.035 * absf(s)
		# Footfall: when a foot plants (|sin| crosses its low), a small shake near Kael.
		var foot := absf(s)
		if step_prev > 0.15 and foot <= 0.15 and is_instance_valid(g.player) and g.player.global_position.distance_to((g.enemy as Node3D).global_position) < 12.0:
			g.cam_shake = maxf(g.cam_shake, 0.12)
		step_prev = foot
	else:
		var b := sin(Time.get_ticks_msec() * 0.0018)
		pose["chest"] = (pose.get("chest", Vector3.ZERO) as Vector3) + Vector3(2.5 * b, 0, 0)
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
	finisher_ok = false
	broken_cd = 0.0
	volley_cd = 3.0
	var mult: float = maxf(1.0, float(g.damage_mult))
	g.enemy_max_health = BASE_HEALTH * mult
	g.enemy_health = g.enemy_max_health
	hit_scale = maxf(1.0, float(g.player_max_health) / 100.0) * 0.95
	eye_mat.emission_energy_multiplier = 0.0
	_set_pose_instant("kneel")
	_apply()
	_build_chains()
	_update_chains(0.0)
	cine_intro = false
	if g.has_method("cinematics_enabled") and g.cinematics_enabled() and g.cinematic != null and not g.cinematic.seen("sentinel_intro"):
		cine_intro = true
		var e: Node3D = g.enemy
		var f: Vector3 = (g.player.global_position - e.global_position)
		f.y = 0.0
		f = f.normalized() if f.length() > 0.1 else Vector3.BACK
		var side := f.cross(Vector3.UP)
		var c := e.global_position
		g.cinematic.play("sentinel_intro", [
			{"dur": 3.0, "from": [c + f * 7.5 + side * 3.5 + Vector3.UP * 0.4, c + Vector3.UP * 1.6], "to": [c + f * 5.0 + side * 1.6 + Vector3.UP * 0.2, c + Vector3.UP * 2.6],
				"who": "The Sentinel's Plinth", "text": "GATEWARDEN. HOLDS THE SIGIL OF THE INNER GATES. OBEYS THE LAST ORDER GIVEN."},
			{"dur": 1.6, "from": [c + f * 6.0 - side * 2.0 + Vector3.UP * 1.0, c + Vector3.UP * 3.0], "to": [c + f * 8.5 - side * 1.0 + Vector3.UP * 1.6, c + Vector3.UP * 3.4],
				"who": "THE SENTINEL", "text": "None pass. The watch is kept."},
			{"dur": 1.4, "from": [c + f * 8.5 - side * 1.0 + Vector3.UP * 1.6, c + Vector3.UP * 3.4], "to": [c + f * 12.0 + Vector3.UP * 3.0, c + Vector3.UP * 2.6],
				"who": "THE SENTINEL", "text": "Draw, or turn back."},
		], true, func(_skipped: bool):
			if state == INTRO:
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
	return tele_area if a in ["leap", "stomp"] else (tele_line if a == "overhead" else tele_wide)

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

func _choose(distance: float, behind: bool = false) -> String:
	if phase == 2 and distance > 5.5 and randf() < 0.75:
		return "leap"
	# Hugging its legs or standing behind it is punished: it stamps the ground around itself.
	if distance < 3.8 and (behind or randf() < 0.18):
		last_attacks.append("stomp")
		return "stomp"
	var pool: Array[String] = ["overhead", "sweep", "sweep"]
	pool.append("combo")
	if phase == 2:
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
			var spd := 2.4 if phase == 1 else 3.1
			if dist > 2.9 and dist < 18.0:
				e.velocity = Vector3(to_dir.x * spd, -0.5, to_dir.z * spd)
				e.move_and_slide()
				moving = true
			else:
				e.velocity = Vector3.ZERO
			if dist > 0.5:
				e.look_at(Vector3(g.player.global_position.x, e.global_position.y, g.player.global_position.z), Vector3.UP)
			if cooldown <= 0.0 and g.player_iframes <= 0.0:
				if dist <= 4.0 or (phase == 2 and dist > 6.5 and dist < 13.0 and randf() < 0.5):
					var facing := -e.global_transform.basis.z
					_start(_choose(dist, facing.dot(to_dir) < 0.25), to_dir)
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
					g.boss_blow(_hit(float(spec2["dmg"])) * (1.15 if phase == 2 else 1.0), strike_dir, {"heavy": attack != "slash", "unblockable": attack in ["stomp", "leap"], "more": attack == "slash" and combo_left > 0})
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
				cooldown = 0.55 if phase == 1 else 0.28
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
			if t > 0.9 and halo_blades.size() > 0 and halo_blades[0]["state"] == "halo":
				_tear_halo()
				_say("phase2", "THE SENTINEL:  \"...The order... stands.\"")
			if t > 1.6:
				eye_mat.emission_energy_multiplier = 7.0
				edge_mat.emission_energy_multiplier = 2.4
				state = CHASE
				t = 0.0
				cooldown = 0.4
				volley_cd = 1.2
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
			if t > 7.0 and state == BROKEN:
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
	_update_blades(delta, phase == 2 and state in [CHASE, RECOVER, STAGGER])
	_blend_to(_pose_for(pose_name, moving, delta, 2.4 if phase == 1 else 3.1), rate, delta)
	_apply()
	return true

# --- Finisher ---------------------------------------------------------------------------------
func _enter_broken() -> void:
	_hide_teles()
	combo_left = 0
	state = BROKEN
	t = 0.0
	f_prev = Input.is_key_pressed(KEY_F)
	var feet: Vector3 = g._feet(g.enemy)
	g._fx_spawn("slam", feet, feet)
	g.cam_shake = maxf(g.cam_shake, 0.8)
	g._add_floater((g.enemy as Node3D).global_position + Vector3.UP * 3.2, "BROUGHT TO ITS KNEES", Color("#ffd27a"), 24)
	g.show_toast("The Sentinel kneels. Strike it or press F to climb its back and end the watch.", Color("#ffd27a"), 6.0)

var fin_from := Vector3.ZERO
var fin_hit := false

func _start_finisher() -> void:
	if state == FINISHER:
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
	var perch := feet + back * 0.55 + Vector3.UP * (2.35 + KAEL_HALF)
	var k := clampf(t / 0.55, 0.0, 1.0)
	var pos := fin_from.lerp(perch, k)
	pos.y += sin(k * PI) * 1.6
	g.player.global_position = pos
	g.player.velocity = Vector3.ZERO
	g.player.look_at(g.player.global_position - back, Vector3.UP)
	if t > 0.75 and not fin_hit:
		fin_hit = true
		g._trigger_kael_action("slash", 0.5, 1.0)
		g._fx_spawn("slam", perch, perch)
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
	if invulnerable or state in [INTRO, AIR, KNEEL, BROKEN, FINISHER]:
		return false
	poise = 0.0
	_hide_teles()
	combo_left = 0
	state = STAGGER
	t = 1.5 - secs
	return true

func finishing() -> bool:
	return state in [BROKEN, FINISHER, KNEEL]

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
	if state == BROKEN:
		quiet_block = true
		_start_finisher()
		return false
	var mx: float = g.enemy_max_health
	var e_hp: float = g.enemy_health - amount
	if phase == 1 and e_hp <= mx * 0.5:
		phase = 2
		_hide_teles()
		combo_left = 0
		state = KNEEL
		t = 0.0
		return true
	if phase == 2 and e_hp <= mx * BROKEN_AT:
		g.enemy_health = maxf(mx * BROKEN_AT, minf(g.enemy_health, mx * BROKEN_AT))
		if broken_cd <= 0.0:
			quiet_block = true
			_enter_broken()
		return false
	poise += amount
	if poise >= (110.0 if phase == 1 else 140.0) and state in [CHASE, RECOVER, WINDUP] and attack != "leap":
		poise = 0.0
		_hide_teles()
		combo_left = 0
		state = STAGGER
		t = 0.0
		g._add_floater((g.enemy as Node3D).global_position + Vector3.UP * 3.4, "STAGGERED", Color("#ffd27a"), 22)
	return true
