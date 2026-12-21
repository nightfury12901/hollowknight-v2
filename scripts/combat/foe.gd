extends RefCounted
## One enemy of the shared combat framework (scripts/combat/combat_director.gd owns the list).
## Shared: health, poise and stagger, awareness, steering with obstacle feelers and separation,
## attack selection with cooldowns and attack tokens, tell -> active -> recover timing synced to the
## model's clips, directional hit reactions scaled by mass, execution, death and rewards.
## Each type adds its own behaviour in _brain_*: the Hollowed Knight blocks and bashes, the
## Frostbound Archer keeps its distance, the Oathbreaker Sentinel wears armour that only heavy blows
## crack, the Pale Wraith phases and blinks, the Rootbound Stalker ambushes and leaps, the Blightmaw
## charges, the Thornbound raises roots, and the Blightcaller empowers its pack from range.

const CombatAudio := preload("res://scripts/combat/combat_audio.gd")
const EnemyMaterials := preload("res://scripts/combat/enemy_materials.gd")

const MODEL_DIR := "res://assets/characters/enemies/"
const LOOPING := ["Idle", "Walk", "Run", "Stagger", "Block", "Cast", "Charge", "Hidden"]

# hits: [[start s, end s, damage, range m, arc deg], ...] measured from the start of the attack.
# tell = anticipation length (the clip is retimed so its strike frame lands on the first hit).
# kind: "melee" | "proj" | "aoe" | "special". unblockable = red tell, must be dodged.
const TYPES := {
	"hollowed_knight": {"name": "Hollowed Knight", "region": "sanctuary", "hp": 200.0, "poise": 90.0, "speed": 2.0, "run": 4.4, "radius": 0.45, "height": 2.0,
		"mass": 1.0, "mat": "metal", "xp": 22, "pref": 2.3, "aggro": 15.0, "brain": "knight", "turn": 6.0, "eye": Color("#ffb070"),
		"attacks": [
			{"id": "combo", "clip": "Attack1", "tell": 0.6, "hits": [[0.6, 0.72, 13.0, 2.5, 90.0], [1.05, 1.17, 15.0, 2.6, 90.0]], "dur": 1.75, "w": 3.0, "cd": 1.6, "min": 0.0, "max": 2.8, "lunge": 2.4},
			{"id": "thrust", "clip": "Attack2", "tell": 0.75, "hits": [[0.75, 0.88, 18.0, 3.2, 40.0]], "dur": 1.5, "w": 2.0, "cd": 2.0, "min": 1.6, "max": 3.6, "lunge": 4.0},
			{"id": "bash", "clip": "Special", "tell": 0.55, "hits": [[0.55, 0.66, 12.0, 2.0, 70.0]], "dur": 1.2, "w": 1.0, "cd": 4.0, "min": 0.0, "max": 2.2, "lunge": 2.0, "heavy": true, "poise_hit": 0.0},
		]},
	"frostbound_archer": {"name": "Frostbound Archer", "region": "sanctuary", "hp": 80.0, "poise": 18.0, "speed": 2.6, "run": 5.2, "radius": 0.38, "height": 2.15,
		"mass": 0.6, "mat": "flesh", "xp": 18, "pref": 11.0, "aggro": 22.0, "brain": "archer", "turn": 8.0, "eye": Color("#a8e8ff"),
		"attacks": [
			{"id": "arrow", "clip": "Attack1", "tell": 0.85, "kind": "proj", "dmg": 11.0, "dur": 1.4, "w": 3.0, "cd": 1.8, "min": 4.0, "max": 20.0, "speed": 24.0},
			{"id": "charged", "clip": "Attack2", "tell": 1.5, "kind": "proj", "dmg": 22.0, "dur": 2.0, "w": 1.2, "cd": 6.0, "min": 6.0, "max": 22.0, "speed": 34.0, "unblockable": true, "pierce": true},
			{"id": "frost_trap", "clip": "Special", "tell": 0.7, "kind": "aoe", "dmg": 10.0, "dur": 1.2, "w": 1.0, "cd": 8.0, "min": 3.0, "max": 14.0, "radius": 2.2, "delay": 1.1, "at_target": true},
			{"id": "kick", "clip": "Attack3", "tell": 0.45, "hits": [[0.45, 0.55, 8.0, 1.9, 80.0]], "dur": 0.9, "w": 2.0, "cd": 2.5, "min": 0.0, "max": 2.0, "lunge": 1.0, "knock": 8.0},
		]},
	"oathbreaker_sentinel": {"name": "Oathbreaker Sentinel", "region": "sanctuary", "hp": 360.0, "poise": 140.0, "speed": 1.5, "run": 2.6, "radius": 1.05, "height": 4.2,
		"mass": 4.0, "mat": "stone", "xp": 60, "pref": 3.6, "aggro": 16.0, "brain": "golem", "turn": 2.2, "armor": 90.0, "eye": Color("#ffcf70"),
		"attacks": [
			{"id": "overhead", "clip": "Attack1", "tell": 1.25, "hits": [[1.25, 1.4, 34.0, 4.4, 34.0]], "dur": 2.6, "w": 2.0, "cd": 3.0, "min": 0.0, "max": 4.2, "lunge": 1.5, "unblockable": true, "heavy": true, "shock": 2.6},
			{"id": "sweep", "clip": "Attack2", "tell": 1.0, "hits": [[1.0, 1.25, 24.0, 4.6, 200.0]], "dur": 2.2, "w": 2.0, "cd": 3.0, "min": 0.0, "max": 4.2, "heavy": true},
			{"id": "slam", "clip": "Special", "tell": 1.35, "kind": "aoe", "dmg": 28.0, "dur": 2.6, "w": 1.4, "cd": 7.0, "min": 0.0, "max": 6.0, "radius": 4.6, "delay": 0.0, "unblockable": true},
		]},
	"pale_wraith": {"name": "Pale Wraith", "region": "sanctuary", "hp": 95.0, "poise": 30.0, "speed": 3.2, "run": 6.0, "radius": 0.4, "height": 2.4,
		"mass": 0.7, "mat": "spirit", "xp": 24, "pref": 3.0, "aggro": 16.0, "brain": "wraith", "turn": 9.0, "float": 0.35, "eye": Color("#d8f4ff"),
		"attacks": [
			{"id": "rend", "clip": "Attack1", "tell": 0.42, "hits": [[0.42, 0.52, 11.0, 2.6, 100.0], [0.72, 0.82, 11.0, 2.6, 100.0]], "dur": 1.3, "w": 3.0, "cd": 1.4, "min": 0.0, "max": 2.8, "lunge": 3.0},
			{"id": "wail", "clip": "Special", "tell": 1.0, "kind": "aoe", "dmg": 16.0, "dur": 2.6, "w": 1.0, "cd": 7.0, "min": 0.0, "max": 3.5, "radius": 3.6, "delay": 0.0, "unblockable": true, "vuln": 1.4},
			{"id": "lance", "clip": "Attack2", "tell": 0.7, "kind": "proj", "dmg": 12.0, "dur": 1.2, "w": 1.5, "cd": 3.5, "min": 4.0, "max": 14.0, "speed": 18.0},
		]},
	"rootbound_stalker": {"name": "Rootbound Stalker", "region": "vareth", "hp": 110.0, "poise": 22.0, "speed": 3.6, "run": 8.0, "radius": 0.5, "height": 1.3,
		"mass": 0.7, "mat": "wood", "xp": 18, "pref": 5.0, "aggro": 14.0, "brain": "stalker", "turn": 10.0, "eye": Color("#9cff7a"),
		"attacks": [
			{"id": "claws", "clip": "Attack1", "tell": 0.38, "hits": [[0.38, 0.46, 8.0, 2.2, 90.0], [0.6, 0.68, 8.0, 2.2, 90.0], [0.86, 0.96, 11.0, 2.4, 90.0]], "dur": 1.35, "w": 3.0, "cd": 1.8, "min": 0.0, "max": 2.4, "lunge": 2.2},
			{"id": "pounce", "clip": "Leap", "tell": 0.55, "hits": [[0.75, 0.95, 16.0, 2.0, 120.0]], "dur": 1.5, "w": 2.0, "cd": 3.5, "min": 3.5, "max": 9.0, "leap": true, "unblockable": true, "miss_recover": 1.3},
		]},
	"blightmaw": {"name": "Blightmaw", "region": "vareth", "hp": 260.0, "poise": 90.0, "speed": 2.4, "run": 5.0, "radius": 1.1, "height": 2.2,
		"mass": 3.0, "mat": "wood", "xp": 45, "pref": 4.0, "aggro": 18.0, "brain": "beast", "turn": 3.0, "eye": Color("#ffb040"),
		"attacks": [
			{"id": "bite", "clip": "Attack1", "tell": 0.55, "hits": [[0.55, 0.68, 18.0, 3.4, 60.0]], "dur": 1.3, "w": 3.0, "cd": 1.6, "min": 0.0, "max": 3.4, "lunge": 2.5},
			{"id": "charge", "clip": "Charge", "tell": 1.0, "kind": "special", "dmg": 24.0, "dur": 3.2, "w": 2.0, "cd": 6.0, "min": 5.0, "max": 16.0, "unblockable": true, "heavy": true},
			{"id": "tackle", "clip": "Attack2", "tell": 0.8, "hits": [[0.8, 0.98, 20.0, 3.2, 70.0]], "dur": 1.6, "w": 1.5, "cd": 3.0, "min": 1.5, "max": 4.0, "lunge": 5.0, "heavy": true},
			{"id": "stomp", "clip": "Special", "tell": 1.0, "kind": "aoe", "dmg": 18.0, "dur": 2.0, "w": 1.0, "cd": 6.0, "min": 0.0, "max": 3.0, "radius": 3.6, "delay": 0.0, "unblockable": true},
		]},
	"thornbound": {"name": "Thornbound", "region": "vareth", "hp": 320.0, "poise": 120.0, "speed": 1.6, "run": 2.6, "radius": 0.95, "height": 3.9,
		"mass": 3.5, "mat": "wood", "xp": 60, "pref": 4.5, "aggro": 17.0, "brain": "thornbound", "turn": 2.6, "eye": Color("#ffb84a"),
		"attacks": [
			{"id": "sweep", "clip": "Attack1", "tell": 0.95, "hits": [[0.95, 1.2, 22.0, 4.4, 180.0]], "dur": 2.1, "w": 2.5, "cd": 2.4, "min": 0.0, "max": 4.2, "heavy": true},
			{"id": "eruption", "clip": "Special", "tell": 1.0, "kind": "roots", "dmg": 20.0, "dur": 2.2, "w": 2.0, "cd": 5.0, "min": 3.0, "max": 14.0, "radius": 1.6, "delay": 0.9, "unblockable": true},
			{"id": "thorn_ring", "clip": "Attack2", "tell": 1.2, "kind": "ring", "dmg": 16.0, "dur": 2.2, "w": 1.2, "cd": 8.0, "min": 0.0, "max": 6.0, "radius": 1.4, "delay": 1.0, "unblockable": true},
		]},
	"blightcaller": {"name": "Blightcaller", "region": "vareth", "hp": 110.0, "poise": 28.0, "speed": 2.4, "run": 4.4, "radius": 0.42, "height": 2.3,
		"mass": 0.8, "mat": "wood", "xp": 30, "pref": 11.0, "aggro": 20.0, "brain": "caller", "turn": 6.0, "eye": Color("#8aff6a"),
		"attacks": [
			{"id": "orb", "clip": "Attack1", "tell": 0.8, "kind": "proj", "dmg": 12.0, "dur": 1.4, "w": 3.0, "cd": 2.0, "min": 3.0, "max": 20.0, "speed": 14.0, "homing": 1.6},
			{"id": "blight_zone", "clip": "Special", "tell": 1.0, "kind": "zone", "dmg": 5.0, "dur": 1.6, "w": 1.5, "cd": 9.0, "min": 3.0, "max": 16.0, "radius": 2.8, "delay": 0.8, "linger": 5.0, "at_target": true},
			{"id": "empower", "clip": "Cast", "tell": 1.6, "kind": "buff", "dur": 2.2, "w": 2.0, "cd": 12.0, "min": 0.0, "max": 30.0},
		]},
}

var g
var d                         # director
var type_id := ""
var T: Dictionary = {}
var body: CharacterBody3D
var visual: Node3D
var model: Node3D
var anim: AnimationPlayer
var hp := 100.0
var max_hp := 100.0
var poise := 50.0
var armor := 0.0
var state := "dormant"
var st := 0.0                 # time in state
var atk: Dictionary = {}
var hits_done: Array = []
var cds: Dictionary = {}
var home := Vector3.ZERO
var leash := 30.0
var face := Vector3.FORWARD
var vel := Vector3.ZERO
var vy := 0.0
var knock := Vector3.ZERO
var flinch := Vector2.ZERO    # visual lean (x forward/back, y side)
var flinch_v := Vector2.ZERO
var last_hit_t := 9.0
var has_token := false
var strafe_dir := 1.0
var strafe_t := 0.0
var buff_t := 0.0
var phase_t := 0.0
var aim_point := Vector3.ZERO
var charge_dir := Vector3.ZERO
var executed := false
var dead_t := 0.0
var rng := RandomNumberGenerator.new()
var eye_mat: StandardMaterial3D
var tell_node: MeshInstance3D
var ambush := false
var hidden := false
var sid := 0
var damage_taken := 0.0

func setup(game, director, id: String, pos: Vector3, yaw: float, opts: Dictionary = {}) -> void:
	g = game
	d = director
	type_id = id
	T = TYPES[id]
	rng.seed = hash(str(pos))
	max_hp = float(T["hp"]) * float(opts.get("hp_mul", 1.0))
	hp = max_hp
	poise = float(T["poise"])
	armor = float(T.get("armor", 0.0))
	leash = float(opts.get("leash", 30.0))
	ambush = bool(opts.get("ambush", false))
	body = CharacterBody3D.new()
	body.name = String(T["name"]).replace(" ", "")
	body.collision_layer = 4
	body.collision_mask = 1 | 2 | 4
	body.floor_snap_length = 0.6
	body.floor_max_angle = deg_to_rad(50.0)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = float(T["radius"])
	cap.height = maxf(float(T["height"]) * (0.8 if float(T["height"]) > 3.0 else 1.0), cap.radius * 2.0 + 0.1)
	cs.shape = cap
	cs.position = Vector3(0.0, cap.height * 0.5, 0.0)
	body.add_child(cs)
	visual = Node3D.new()
	visual.name = "Visual"
	body.add_child(visual)
	g.world_root.add_child(body)
	body.global_position = pos
	home = pos
	face = Vector3(-sin(yaw), 0.0, -cos(yaw))
	visual.rotation.y = yaw
	_build_model()
	if ambush:
		hidden = true
		state = "hidden"
		visual.visible = false
		body.collision_layer = 0
	for a in T["attacks"]:
		cds[String(a["id"])] = rng.randf_range(0.4, 1.6)

func _build_model() -> void:
	var path := MODEL_DIR + type_id + ".glb"
	if ResourceLoader.exists(path):
		var packed := load(path) as PackedScene
		if packed != null:
			model = packed.instantiate() as Node3D
			model.name = "Model"
			visual.add_child(model)
			EnemyMaterials.apply(model)
			var found := model.find_children("*", "AnimationPlayer", true, false)
			if found.size() > 0:
				anim = found[0] as AnimationPlayer
				for clip_name in anim.get_animation_list():
					var a := anim.get_animation(clip_name)
					a.loop_mode = Animation.LOOP_LINEAR if String(clip_name) in LOOPING else Animation.LOOP_NONE
			# Emissive eyes/cores get a dedicated material so they can flare on a tell.
			for mi in model.find_children("*", "MeshInstance3D", true, false):
				var m3 := mi as MeshInstance3D
				m3.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				for si in range(m3.mesh.get_surface_count()):
					var mat := m3.mesh.surface_get_material(si)
					if mat is StandardMaterial3D and (mat as StandardMaterial3D).emission_enabled and eye_mat == null:
						eye_mat = (mat as StandardMaterial3D).duplicate()
						m3.set_surface_override_material(si, eye_mat)
					elif mat is StandardMaterial3D and (mat as StandardMaterial3D).emission_enabled:
						m3.set_surface_override_material(si, eye_mat)
	if model == null:
		# Fallback figure (only when the GLB is missing): a capsule so the AI still runs.
		var mi := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = float(T["radius"])
		cm.height = float(T["height"])
		mi.mesh = cm
		mi.position.y = float(T["height"]) * 0.5
		visual.add_child(mi)
	# Tell glint: a small flare at head height (yellow = parry/guard, red = dodge).
	tell_node = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.9, 0.9)
	tell_node.mesh = q
	var tm := StandardMaterial3D.new()
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	tm.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	tm.no_depth_test = true
	tm.albedo_texture = _glint_texture()
	tm.albedo_color = Color(1, 0.8, 0.3, 0.0)
	tell_node.material_override = tm
	tell_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tell_node.position = Vector3(0.0, float(T["height"]) * 0.88, 0.0)
	visual.add_child(tell_node)
	_play("Idle")

static var _glint_tex: ImageTexture
static func _glint_texture() -> ImageTexture:
	if _glint_tex != null:
		return _glint_tex
	var img := Image.create(64, 64, false, Image.FORMAT_RGBA8)
	for y in range(64):
		for x in range(64):
			var u := (float(x) - 31.5) / 31.5
			var v := (float(y) - 31.5) / 31.5
			var r := sqrt(u * u + v * v)
			var star := maxf(0.0, 1.0 - absf(u) * 9.0) * maxf(0.0, 1.0 - absf(v)) + maxf(0.0, 1.0 - absf(v) * 9.0) * maxf(0.0, 1.0 - absf(u))
			var a := clampf(maxf(0.0, 1.0 - r * 2.2) + star * 0.9, 0.0, 1.0)
			img.set_pixel(x, y, Color(1, 1, 1, a))
	_glint_tex = ImageTexture.create_from_image(img)
	return _glint_tex

# ------------------------------------------------------------------------------------------------
# Interface used by Kael's combat (kael_combat.gd)
# ------------------------------------------------------------------------------------------------
func node() -> Node3D:
	return body

func alive() -> bool:
	return state != "dead" and not hidden and is_instance_valid(body)

func radius() -> float:
	return float(T["radius"])

func height() -> float:
	return float(T["height"])

func material() -> String:
	return String(T["mat"])

func staggered() -> bool:
	return state == "stagger"

## Only a broken posture (poise run out, a shattered guard) opens an execution; the brief recoil
## after a parry is an opening for the counter, not a free kill.
func executable() -> bool:
	return state == "stagger" and st > 0.15 and not executed and bool(get_meta("exec_ok", true))

func boss() -> bool:
	return false

func begin_execution(from: Vector3) -> void:
	executed = true
	state = "executed"
	st = 0.0
	var rel := Vector3(from.x - body.global_position.x, 0.0, from.z - body.global_position.z)
	if rel.length() > 0.05:
		face = rel.normalized()
	_play("Stagger")

## info: dmg, poise, dir (from Kael to this foe), str, msg, pos, knock
func hit(info: Dictionary) -> void:
	if state == "dead" or state == "executed" and float(info.get("dmg", 0.0)) <= 0.0:
		return
	var dir: Vector3 = info["dir"]
	# The new foes scale with Kael's techniques, not the legacy per-level damage percentage.
	var dmg := float(info["dmg"])
	var pd := float(info["poise"])
	var heavy := String(info["str"]) == "heavy"
	# Phasing wraiths let the blade through.
	if phase_t > 0.0:
		g._add_floater(body.global_position + Vector3.UP * 2.4, "PHASED", Color("#d8f4ff"), 15)
		return
	# Knight's shield: frontal blows are turned aside; a heavy one breaks the guard.
	if state == "block" and -dir.dot(face) > 0.3:
		g.combat.fx.burst("metal", info["pos"], -dir + Vector3.UP * 0.4, 1.0)
		g.combat.sfx("guard", info["pos"], 0.0, 0.8)
		if heavy:
			_stagger(1.4)
			g._show_message("SHIELD BROKEN")
		else:
			poise -= pd * 0.5
			g._add_floater(body.global_position + Vector3.UP * 2.3, "BLOCKED", Color("#c8c0b0"), 15)
			if poise <= 0.0:
				_stagger(1.6)
		return
	# Oathbreaker armour: frontal hits are dulled until heavy blows crack it; strikes from behind
	# reach the exposed core.
	if armor > 0.0:
		var behind := dir.dot(face) > 0.35
		if behind:
			dmg *= 1.6
			pd *= 1.6
		else:
			if heavy:
				armor -= pd
				if armor <= 0.0:
					g._show_message("THE SENTINEL'S ARMOUR CRACKS")
					g.combat.fx.burst("stone", info["pos"], -dir + Vector3.UP, 2.5)
					g.combat.sfx("slam", info["pos"], 0.0, 1.3)
					if eye_mat != null:
						eye_mat.emission_energy_multiplier = 4.0
			dmg *= 0.5
	if state == "stagger":
		pd *= 0.3
	if state == "recover" or state == "vulnerable":
		pd *= 1.5
	hp -= dmg
	damage_taken += dmg
	last_hit_t = 0.0
	poise -= pd
	g._add_floater(body.global_position + Vector3.UP * (height() + 0.2), str(roundi(dmg)), Color("#ffe9a8"), 22 if dmg >= 40.0 else 18)
	# Knockback by mass; small foes are thrown, giants barely move.
	var mass := float(T["mass"])
	knock += dir * float(info.get("knock", 2.0)) / maxf(mass, 0.6)
	# Directional flinch on the visual (always, scaled by mass) so every hit reads.
	var local := visual.global_transform.basis.inverse() * dir
	flinch_v += Vector2(-local.z, local.x) * (6.0 if heavy else 3.5) / sqrt(mass)
	if hp <= 0.0:
		_die()
		return
	if state == "buff_cast" or state == "tell" and type_id == "blightcaller":
		_stagger(2.0)   # the Blightcaller is vulnerable when interrupted
		g._show_message("INTERRUPTED")
		return
	if poise <= 0.0:
		_stagger(2.4 if mass >= 2.0 else 1.8)
		return
	# Hurt reaction: light foes flinch on every hit (interrupting a tell); medium on heavy hits or
	# in recovery; heavy foes keep going (hyper armour) until their poise breaks.
	var interrupt := false
	if mass < 0.9:
		interrupt = state != "active" or heavy
	elif mass < 2.0:
		interrupt = heavy and state != "active" or state == "recover"
	if interrupt and state not in ["stagger", "executed"]:
		state = "hurt"
		st = 0.0
		_set_tell(false)
		_play("Hurt", true)
	elif state in ["dormant", "idle", "hidden"]:
		_alert()

func _stagger(t: float, exec_ok: bool = true) -> void:
	state = "stagger"
	st = 0.0
	set_meta("exec_ok", exec_ok)
	atk = {}
	_set_tell(false)
	set_meta("stagger_len", t)
	poise = float(T["poise"])
	_play("Stagger", true)
	g.combat.sfx("hit_" + ("stone" if material() == "stone" else "metal" if material() == "metal" else "wood"), body.global_position + Vector3.UP, -2.0, 0.6)

func _die() -> void:
	state = "dead"
	st = 0.0
	hp = 0.0
	_set_tell(false)
	_play("Death", true)
	body.collision_layer = 0
	body.collision_mask = 1 | 2
	g.combat.sfx("death", body.global_position + Vector3.UP, 0.0, 1.2 if float(T["mass"]) < 1.0 else 0.8)
	g.combat.fx.burst(material(), body.global_position + Vector3.UP, Vector3.UP, 1.4)
	if d != null:
		d.on_foe_died(self)

func free_all() -> void:
	if is_instance_valid(body):
		body.queue_free()

# ------------------------------------------------------------------------------------------------
# Animation helpers
# ------------------------------------------------------------------------------------------------
func _play(clip: String, restart: bool = false, speed: float = 1.0, blend: float = 0.12) -> void:
	if anim == null:
		return
	if not anim.has_animation(clip):
		if clip == "Run" and anim.has_animation("Walk"):
			clip = "Walk"
			speed *= 1.6
		elif clip in ["Attack3", "Leap", "Charge", "Cast", "Block", "Roar"] and anim.has_animation("Attack1"):
			clip = "Attack1"
		elif anim.has_animation("Idle"):
			clip = "Idle"
		else:
			return
	if anim.current_animation == clip and anim.is_playing() and not restart:
		anim.speed_scale = speed
		return
	anim.play(clip, blend)
	anim.speed_scale = speed
	if restart:
		anim.seek(0.0, true)

## Plays an attack clip retimed so its authored strike frame (STRIKE_FRAC of the clip) lands on the
## attack's first hit: the animation drives when damage happens, not the other way round.
const STRIKE_FRAC := 0.4   # tools/blender/build_combat_roster.py authors every first strike at 40% of its clip
func _play_attack(a: Dictionary) -> void:
	var clip := String(a["clip"])
	if anim == null or not anim.has_animation(clip):
		_play(clip, true)
		return
	var length := anim.get_animation(clip).length
	var first := float(a["tell"])
	if a.has("hits"):
		first = float((a["hits"] as Array)[0][0])
	var speed := clampf((length * STRIKE_FRAC) / maxf(first, 0.05), 0.3, 3.0)
	_play(clip, true, speed, 0.08)

func _set_tell(on: bool, red: bool = false) -> void:
	if not is_instance_valid(tell_node):
		return
	var m := tell_node.material_override as StandardMaterial3D
	if on:
		m.albedo_color = Color(1.0, 0.25, 0.15, 1.0) if red else Color(1.0, 0.82, 0.35, 1.0)
		tell_node.scale = Vector3.ONE * (1.6 if red else 1.1)
		if eye_mat != null:
			eye_mat.emission_energy_multiplier = 6.0
	else:
		m.albedo_color.a = 0.0
		if eye_mat != null:
			eye_mat.emission_energy_multiplier = 4.0 if armor <= 0.0 and T.has("armor") else 2.0

# ------------------------------------------------------------------------------------------------
# Update
# ------------------------------------------------------------------------------------------------
func kael() -> Vector3:
	return g.player.global_position

func _flat(v: Vector3) -> Vector3:
	return Vector3(v.x, 0.0, v.z)

func to_kael() -> Vector3:
	return _flat(kael() - body.global_position)

func update(delta: float) -> void:
	if not is_instance_valid(body):
		return
	st += delta
	last_hit_t += delta
	phase_t = maxf(0.0, phase_t - delta)
	buff_t = maxf(0.0, buff_t - delta)
	for k in cds.keys():
		cds[k] = maxf(0.0, float(cds[k]) - delta * (1.35 if buff_t > 0.0 else 1.0))
	# Poise recovers when left alone.
	if last_hit_t > 2.0 and state != "stagger":
		poise = minf(float(T["poise"]), poise + float(T["poise"]) * 0.35 * delta)
	# Tell glint fades.
	if is_instance_valid(tell_node):
		var tm := tell_node.material_override as StandardMaterial3D
		if tm.albedo_color.a > 0.0 and state != "tell":
			tm.albedo_color.a = maxf(0.0, tm.albedo_color.a - delta * 4.0)
	# Visual flinch spring.
	flinch_v += -flinch * 90.0 * delta
	flinch_v *= exp(-12.0 * delta)
	flinch += flinch_v * delta
	if state == "dead":
		_update_dead(delta)
		return
	vel = Vector3.ZERO
	match state:
		"hidden":
			_update_hidden()
		"dormant":
			_update_dormant()
		"alert":
			_face_to(to_kael(), delta)
			if st > float(get_meta("alert_len", 0.7)):
				state = "engage"
				st = 0.0
		"engage":
			_update_engage(delta)
		"tell", "active", "recover":
			_update_attack(delta)
		"hurt":
			if st > (0.45 if float(T["mass"]) < 0.9 else 0.6):
				state = "engage"
				st = 0.0
		"stagger":
			if st > float(get_meta("stagger_len", 1.8)):
				state = "engage"
				st = 0.0
				executed = false
		"executed":
			if st > 0.75 and hp > 0.0 and not bool(get_meta("exec_dealt", false)):
				# Lethal on a worn-down foe; otherwise a heavy blow (about a third of its health).
				set_meta("exec_dealt", true)
				var exec_dmg := max_hp * 0.3 + 10.0
				damage_taken += minf(hp, exec_dmg)
				hp -= exec_dmg
				g.combat.fx.burst(material(), body.global_position + Vector3.UP * 1.2, Vector3.UP, 2.4)
				g.combat.fx.flash(body.global_position + Vector3.UP * 1.2, Color("#ffd9a0"), 4.0, 6.0)
				g.combat.sfx(CombatAudio.hit_sound_for(material()), body.global_position + Vector3.UP, 4.0, 0.7)
				g.combat.hitstop(0.14)
				g._add_floater(body.global_position + Vector3.UP * (height() + 0.3), "EXECUTED" if hp <= 0.0 else str(roundi(exec_dmg)), Color("#ffd27a"), 22)
				if hp <= 0.0:
					_die()
					return
			if st > 1.6 and hp > 0.0:
				# Survived: thrown down, it rises with its posture restored.
				state = "engage"
				st = 0.0
				executed = false
				set_meta("exec_dealt", false)
				poise = float(T["poise"])
				knock += -face * 4.0 / maxf(float(T["mass"]), 0.6)
		"block":
			_face_to(to_kael(), delta)
			if st > 0.9:
				state = "engage"
				st = 0.0
				if to_kael().length() < 2.6 and float(cds["bash"]) <= 0.0:
					_begin_attack(_attack_by_id("bash"))
		"retreat":
			_update_retreat(delta)
		"charging":
			_update_charge(delta)
		"blink":
			_update_blink(delta)
		"vulnerable":
			if st > float(get_meta("vuln_len", 1.4)):
				state = "engage"
				st = 0.0
		"buff_cast":
			_face_to(to_kael(), delta)
			if st > 1.6:
				d.empower_allies(self)
				state = "recover"
				st = 0.0
				atk = _attack_by_id("empower")
		"return":
			_update_return(delta)
	_move(delta)
	_animate_visual(delta)

func _update_dead(delta: float) -> void:
	dead_t += delta
	if dead_t > 2.2 and is_instance_valid(visual):
		visual.position.y -= delta * 0.6   # settle into the ground, then go
	if dead_t > 4.0:
		free_all()

func _update_hidden() -> void:
	var dist := to_kael().length()
	if dist < float(get_meta("ambush_range", 7.0)) and not g.player_dead:
		hidden = false
		visual.visible = true
		body.collision_layer = 4
		g.combat.fx.burst("wood", body.global_position + Vector3.UP * 0.4, Vector3.UP, 1.6)
		g.combat.fx.burst("dust", body.global_position, Vector3.UP, 1.2)
		g.combat.sfx("roar", body.global_position, -2.0, 1.4)
		state = "engage"
		st = 0.0
		d.alert_all(self)
		var pounce := _attack_by_id("pounce")
		if not pounce.is_empty():
			cds["pounce"] = 0.0
			_begin_attack(pounce)

func _update_dormant() -> void:
	_play("Idle")
	var dist := to_kael().length()
	if dist < float(T["aggro"]) and not g.player_dead and _sees_kael():
		_alert()
		d.alert_all(self)

func _alert() -> void:
	if state not in ["dormant", "idle", "hidden"]:
		return
	state = "alert"
	st = 0.0
	set_meta("alert_len", 0.9 if float(T["mass"]) >= 2.0 else 0.45)
	if float(T["mass"]) >= 2.0:
		_play("Roar", true)
		g.combat.sfx("roar", body.global_position + Vector3.UP * 2.0, 0.0, 0.8)

func wake() -> void:
	if state in ["dormant", "idle"]:
		_alert()

func _sees_kael() -> bool:
	var a := body.global_position + Vector3.UP * minf(1.6, height() * 0.8)
	var b := kael() + Vector3.UP * 1.2
	var hit: Dictionary = g.combat._los(a, b, [body.get_rid(), g.player.get_rid()])
	return hit.is_empty()

func _attack_by_id(id: String) -> Dictionary:
	for a in T["attacks"]:
		if String(a["id"]) == id:
			return a
	return {}

func _face_to(dir: Vector3, delta: float, rate: float = -1.0) -> void:
	if dir.length_squared() < 0.0001:
		return
	var r := float(T["turn"]) if rate < 0.0 else rate
	var cur := atan2(-face.x, -face.z)
	var want := atan2(-dir.x, -dir.z)
	var y := lerp_angle(cur, want, 1.0 - exp(-delta * r))
	face = Vector3(-sin(y), 0.0, -cos(y))

# ------------------------------------------------------------------------------------------------
# Engage: approach, keep the preferred distance, circle while waiting for an attack token
# ------------------------------------------------------------------------------------------------
func _update_engage(delta: float) -> void:
	if g.player_dead:
		_play("Idle")
		return
	var rel := to_kael()
	var dist := rel.length()
	var dir := rel.normalized() if dist > 0.05 else face
	if _flat(body.global_position - home).length() > leash and dist > 8.0:
		state = "return"
		st = 0.0
		has_token = false
		d.release_token(self)
		return
	_face_to(dir, delta)
	match String(T["brain"]):
		"archer", "caller":
			_engage_ranged(delta, dist, dir)
			return
		"wraith":
			if dist > 5.0 and dist < 12.0 and rng.randf() < delta * 0.6:
				_begin_blink()
				return
	var choice := _choose_attack(dist)
	if not choice.is_empty() and (d.request_token(self) or String(choice.get("kind", "melee")) != "melee" and not choice.has("hits")):
		_begin_attack(choice)
		return
	# Without a token (or nothing in range): hold a ring around Kael and circle him, the way a pack
	# waits its turn, instead of everyone walking into his blade at once.
	var pref := float(T["pref"]) + (0.0 if has_token else 2.2)
	var move := Vector3.ZERO
	if dist > pref + 0.8:
		move = dir
		_play("Run" if dist > pref + 5.0 else "Walk", false, 1.0)
	elif dist < pref - 0.8:
		move = -dir * 0.7
		_play("Walk", false, -0.8)
	else:
		strafe_t -= delta
		if strafe_t <= 0.0:
			strafe_t = rng.randf_range(1.2, 2.6)
			strafe_dir = -strafe_dir if rng.randf() < 0.6 else strafe_dir
		move = Vector3(-dir.z, 0.0, dir.x) * strafe_dir * 0.6
		_play("Walk", false, 0.8)
	var speed := float(T["run"]) if dist > pref + 5.0 else float(T["speed"])
	vel = _steer(move.normalized() if move.length() > 0.01 else Vector3.ZERO) * speed * (1.2 if buff_t > 0.0 else 1.0)

func _engage_ranged(delta: float, dist: float, dir: Vector3) -> void:
	var pref := float(T["pref"])
	set_meta("stand_t", maxf(0.0, float(get_meta("stand_t", 0.0)) - delta))
	if dist < 4.0:
		# Too close: kick, back off fast, or (cornered, a retreat that got nowhere) stand and loose
		# an arrow point-blank rather than run in circles.
		var kick := _attack_by_id("kick")
		if not kick.is_empty() and float(cds["kick"]) <= 0.0 and dist < 2.6:
			_begin_attack(kick)
			return
		if float(get_meta("stand_t", 0.0)) <= 0.0:
			state = "retreat"
			st = 0.0
			set_meta("retreat_from", body.global_position)
			_play("Run", true, 1.0)
			return
		var arrow := _attack_by_id("arrow")
		if not arrow.is_empty() and float(cds["arrow"]) <= 0.0 and _sees_kael():
			_begin_attack(arrow)
			return
	var choice := _choose_attack(dist)
	if not choice.is_empty() and _sees_kael():
		_begin_attack(choice)
		return
	var move := Vector3.ZERO
	if dist > pref + 3.0 or not _sees_kael():
		move = dir
	elif dist < pref - 2.0:
		move = -dir
	else:
		strafe_t -= delta
		if strafe_t <= 0.0:
			strafe_t = rng.randf_range(1.5, 3.0)
			strafe_dir = -strafe_dir
		move = Vector3(-dir.z, 0.0, dir.x) * strafe_dir
	_play("Walk" if move.length() > 0.1 else "Idle")
	vel = _steer(move.normalized() if move.length() > 0.01 else Vector3.ZERO) * float(T["speed"])

func _update_retreat(delta: float) -> void:
	var rel := to_kael()
	var away := -rel.normalized() if rel.length() > 0.05 else -face
	_face_to(rel, delta)
	vel = _steer(away) * float(T["run"])
	if st > 1.1 or rel.length() > 7.5:
		state = "engage"
		st = 0.0
		var from: Vector3 = get_meta("retreat_from", body.global_position)
		if _flat(body.global_position - from).length() < 2.5:
			set_meta("stand_t", 4.0)

func _update_return(delta: float) -> void:
	var rel := _flat(home - body.global_position)
	if rel.length() < 1.0:
		hp = max_hp
		poise = float(T["poise"])
		state = "dormant"
		st = 0.0
		return
	_face_to(rel, delta)
	_play("Walk")
	vel = _steer(rel.normalized()) * float(T["speed"]) * 1.4
	if to_kael().length() < float(T["aggro"]) * 0.6:
		state = "engage"
		st = 0.0

func _choose_attack(dist: float) -> Dictionary:
	var total := 0.0
	var pool: Array = []
	for a in T["attacks"]:
		var id := String(a["id"])
		if float(cds.get(id, 0.0)) > 0.0 or id == "empower" and not d.has_allies(self):
			continue
		if dist < float(a["min"]) or dist > float(a["max"]):
			continue
		if a.has("hits") and absf(rad_to_deg(face.angle_to(to_kael().normalized()))) > 35.0:
			continue
		pool.append(a)
		total += float(a["w"])
	if pool.is_empty():
		return {}
	var r := rng.randf() * total
	for a in pool:
		r -= float(a["w"])
		if r <= 0.0:
			return a
	return pool[pool.size() - 1]

# ------------------------------------------------------------------------------------------------
# Attacks
# ------------------------------------------------------------------------------------------------
func _begin_attack(a: Dictionary) -> void:
	atk = a
	hits_done.clear()
	state = "tell"
	st = 0.0
	cds[String(a["id"])] = float(a["cd"]) * rng.randf_range(0.85, 1.2)
	var red := bool(a.get("unblockable", false))
	_set_tell(true, red)
	g.combat.sfx("tell_red" if red else "tell", body.global_position + Vector3.UP * height(), -4.0)
	aim_point = kael()
	match String(a.get("kind", "melee")):
		"buff":
			state = "buff_cast"
			_play("Cast", true)
			g.combat.fx.burst("amber", body.global_position + Vector3.UP * 2.0, Vector3.UP, 1.0)
			return
		"special":
			if String(a["id"]) == "charge":
				_play("Roar", true)
	_play_attack(a)

func _update_attack(delta: float) -> void:
	var a := atk
	if a.is_empty():
		state = "engage"
		return
	var tell := float(a["tell"])
	var kind := String(a.get("kind", "melee"))
	var rel := to_kael()
	if state == "tell":
		# Track Kael during most of the anticipation, then commit (so a late dodge works).
		var committed := st > tell * 0.7
		if not committed:
			_face_to(rel, delta, float(T["turn"]) * 1.4)
			aim_point = kael()
		if a.has("leap") and st >= tell:
			_launch_leap()
		if st >= tell:
			state = "active"
			_set_tell(false)
			match kind:
				"proj":
					_fire_projectile(a)
				"aoe":
					_spawn_aoe(a)
				"roots":
					_spawn_roots(a)
				"ring":
					_spawn_ring(a)
				"zone":
					_spawn_zone(a)
				"special":
					if String(a["id"]) == "charge":
						_begin_charge(a)
						return
	if state == "active" or state == "tell":
		if a.has("hits"):
			# Lunge into the strike, stopping short of Kael.
			for i in range((a["hits"] as Array).size()):
				var h: Array = (a["hits"] as Array)[i]
				var t0 := float(h[0])
				var t1 := float(h[1])
				if st >= t0 - 0.12 and st < t1 and a.has("lunge") and not a.has("leap"):
					var gap := rel.length() - radius() - 0.9
					if gap > 0.0:
						vel = face * minf(float(a["lunge"]) * 2.6, gap / 0.12)
				if st >= t0 and st <= t1 + delta and not hits_done.has(i):
					hits_done.append(i)
					_try_melee_hit(a, h)
		var dur := float(a["dur"])
		var last_hit_end := tell
		if a.has("hits"):
			var hs: Array = a["hits"]
			last_hit_end = float(hs[hs.size() - 1][1])
		if st >= last_hit_end and state == "active":
			state = "recover"
	if state == "recover":
		var dur2 := float(a["dur"])
		if st >= dur2:
			if a.has("vuln"):
				state = "vulnerable"
				set_meta("vuln_len", float(a["vuln"]))
				st = 0.0
				_play("Stagger", true, 0.6)
				return
			# A failed lunge leaves the stalker sprawled for a moment.
			if a.has("miss_recover") and not bool(get_meta("leap_hit", false)):
				state = "vulnerable"
				set_meta("vuln_len", float(a["miss_recover"]))
				st = 0.0
				_play("Stagger", true)
				g._add_floater(body.global_position + Vector3.UP * 1.6, "OPENING", Color("#c8ffa0"), 15)
				return
			state = "engage"
			st = 0.0
			atk = {}
			d.release_token(self)
			# The stalker strikes and slips away to circle again.
			if type_id == "rootbound_stalker" and rng.randf() < 0.6:
				state = "retreat"
				st = 0.0

func _try_melee_hit(a: Dictionary, h: Array) -> void:
	var rel := to_kael()
	var dist := rel.length()
	var rng_m := float(h[3])
	var arc := float(h[4])
	# A Shadow Step that carried Kael just clear of the blade still reads as a perfect dodge.
	if float(g.combat.since_dodge) < 0.35 and dist - 0.4 <= rng_m + 2.5 and dist - 0.4 > rng_m:
		g.combat.receive_attack(body.global_position + Vector3.UP, 0.0, {"name": T["name"]})
		return
	if dist - 0.4 > rng_m:
		return
	if absf(kael().y - body.global_position.y) > 2.2 + height() * 0.3:
		return
	if dist > 0.05 and rad_to_deg(face.angle_to(rel.normalized())) > arc * 0.5:
		return
	if not _sees_kael():
		return
	var dmg := float(h[2]) * (1.3 if buff_t > 0.0 else 1.0)
	var res: String = g.combat.receive_attack(body.global_position + Vector3.UP, dmg, {"unblockable": bool(a.get("unblockable", false)), "heavy": bool(a.get("heavy", false)), "name": T["name"]})
	if a.has("leap"):
		set_meta("leap_hit", res == "hit" or res == "blocked")
	if res == "parried":
		_on_parried()
	elif res == "hit":
		if a.has("knock"):
			g.push_vel += rel.normalized() * float(a["knock"])
		g._show_message(String(T["name"]).to_upper() + " STRIKES")

func _on_parried() -> void:
	# A parried strike throws the attacker open; light and medium foes are staggered, giants recoil.
	g.combat.fx.burst("metal", body.global_position + Vector3.UP * minf(1.6, height() * 0.6), face, 1.0)
	# A parry breaks posture: enough of them and the guard collapses into an execution.
	poise -= float(T["poise"]) * 0.5
	if poise <= 0.0:
		_stagger(1.8)
		g._show_message("POSTURE BROKEN")
	elif float(T["mass"]) < 2.0:
		_stagger(1.0, false)
	else:
		state = "vulnerable"
		st = 0.0
		set_meta("vuln_len", 1.2)
		_play("Hurt", true)
		poise -= float(T["poise"]) * 0.35

func _launch_leap() -> void:
	if bool(get_meta("leaping", false)):
		return
	set_meta("leaping", true)
	set_meta("leap_hit", false)
	var rel := _flat(aim_point - body.global_position)
	var dist := clampf(rel.length() - 0.8, 0.0, 9.0)
	knock += rel.normalized() * dist * 2.4
	vy = 6.0
	g.combat.fx.burst("dust", body.global_position, Vector3.UP, 0.8)

func _fire_projectile(a: Dictionary) -> void:
	var origin := body.global_position + Vector3.UP * minf(1.6, height() * 0.75) + face * 0.6
	var target := kael() + Vector3.UP * 1.1
	# Lead Kael a little (the charged shot leads more).
	target += _flat(g.player.velocity) * (0.18 if not bool(a.get("pierce", false)) else 0.3)
	d.spawn_projectile(self, a, origin, target)
	g.combat.sfx("bow" if type_id == "frostbound_archer" else "void", origin, -4.0, 1.0)

func _spawn_aoe(a: Dictionary) -> void:
	var center := body.global_position if not bool(a.get("at_target", false)) else Vector3(aim_point.x, body.global_position.y, aim_point.z)
	if bool(a.get("at_target", false)) and g.hf != null:
		center.y = g.hf.height_at(center.x, center.z) if absf(g.hf.height_at(center.x, center.z) - kael().y) < 3.0 else kael().y - 0.9
	var delay := float(a.get("delay", 0.0))
	d.spawn_hazard(self, a, center, float(a["radius"]), delay, 0.0)

func _spawn_roots(a: Dictionary) -> void:
	# Three eruptions walking from the Thornbound toward where Kael stood.
	var from := body.global_position
	var to := Vector3(aim_point.x, from.y, aim_point.z)
	for i in range(3):
		var p := from.lerp(to, 0.45 + 0.3 * float(i))
		p += Vector3(rng.randf_range(-0.6, 0.6), 0.0, rng.randf_range(-0.6, 0.6))
		if g.hf != null and absf(g.hf.height_at(p.x, p.z) - from.y) < 3.0:
			p.y = g.hf.height_at(p.x, p.z)
		d.spawn_hazard(self, a, p, float(a["radius"]), float(a["delay"]) + 0.25 * float(i), 0.0)

func _spawn_ring(a: Dictionary) -> void:
	for i in range(6):
		var ang := TAU * float(i) / 6.0
		var p := body.global_position + Vector3(cos(ang), 0.0, sin(ang)) * 3.2
		d.spawn_hazard(self, a, p, float(a["radius"]), float(a["delay"]), 0.0)

func _spawn_zone(a: Dictionary) -> void:
	var p := Vector3(aim_point.x, kael().y - 0.9, aim_point.z)
	d.spawn_hazard(self, a, p, float(a["radius"]), float(a["delay"]), float(a.get("linger", 4.0)))

func _begin_charge(a: Dictionary) -> void:
	state = "charging"
	st = 0.0
	charge_dir = to_kael().normalized()
	set_meta("charge_hit", false)
	_play("Charge", true, 1.0)

func _update_charge(delta: float) -> void:
	vel = charge_dir * 12.5
	_face_to(charge_dir, delta, 20.0)
	if st > 0.05 and fmod(st, 0.18) < delta:
		g.combat.fx.burst("dust", body.global_position, Vector3.UP - charge_dir, 0.7)
	var rel := to_kael()
	if not bool(get_meta("charge_hit", false)) and rel.length() < radius() + 1.1 and absf(kael().y - body.global_position.y) < 2.0:
		set_meta("charge_hit", true)
		var res: String = g.combat.receive_attack(body.global_position + Vector3.UP, float(atk["dmg"]), {"unblockable": true, "heavy": true, "name": T["name"]})
		if res == "hit":
			g.push_vel += charge_dir * 11.0
	# Hitting a wall, tree or rock stops the charge hard: the beast is stunned (the opening).
	var ahead: Dictionary = g.combat._los(body.global_position + Vector3.UP * 0.8, body.global_position + Vector3.UP * 0.8 + charge_dir * (radius() + 0.9), [body.get_rid(), g.player.get_rid()])
	if not ahead.is_empty() or (st > 0.2 and body.is_on_wall()):
		g.combat.fx.burst("wood", body.global_position + Vector3.UP + charge_dir * radius(), -charge_dir, 2.0)
		g.combat.sfx("slam", body.global_position, 0.0, 0.9)
		g.combat.cam_kick += charge_dir * 0.08
		_stagger(2.6)
		g._add_floater(body.global_position + Vector3.UP * 2.6, "STUNNED", Color("#ffd27a"), 18)
		return
	if st > 1.7:
		# Ran past without a wall: skids and recovers.
		state = "recover"
		st = float(atk["dur"]) - 0.9
		_play("Idle")

func _begin_blink() -> void:
	state = "blink"
	st = 0.0
	phase_t = 0.5
	g.combat.fx.burst("spirit", body.global_position + Vector3.UP * 1.2, Vector3.UP, 1.4)
	g.combat.sfx("hit_spirit", body.global_position, -4.0, 1.4)
	visual.visible = false

func _update_blink(_delta: float) -> void:
	if st > 0.35 and not visual.visible:
		# Reappear beside or behind Kael.
		var side: Vector3 = Vector3(-g.player.global_transform.basis.z.z, 0.0, g.player.global_transform.basis.z.x) * (1.0 if rng.randf() < 0.5 else -1.0)
		var back: Vector3 = g.player.global_transform.basis.z
		var p := kael() + (side * 0.7 + Vector3(back.x, 0.0, back.z) * 0.7).normalized() * 3.0
		var wall: Dictionary = g.combat._los(kael() + Vector3.UP, p + Vector3.UP, [g.player.get_rid(), body.get_rid()])
		if not wall.is_empty():
			p = kael() + (p - kael()).normalized() * maxf(1.5, kael().distance_to(wall["position"]) - 0.8)
		p.y = kael().y - 0.9
		body.global_position = p
		visual.visible = true
		face = to_kael().normalized()
		g.combat.fx.burst("spirit", p + Vector3.UP * 1.2, Vector3.UP, 1.4)
	if st > 0.55:
		state = "engage"
		st = 0.0
		var rend := _attack_by_id("rend")
		if float(cds["rend"]) <= 0.0:
			cds["rend"] = 0.0
			_begin_attack(rend)

# ------------------------------------------------------------------------------------------------
# Movement
# ------------------------------------------------------------------------------------------------
## Steering: feelers ahead turn the wanted direction aside from walls and trunks; neighbours push
## apart so a group never stacks into one body.
func _steer(want: Vector3) -> Vector3:
	if want == Vector3.ZERO:
		return d.separation(self) * 0.6
	var origin := body.global_position + Vector3.UP * 0.7
	var out := want
	var probe := radius() + 1.6
	var hit: Dictionary = g.combat._los(origin, origin + want * probe, [body.get_rid(), g.player.get_rid()])
	if not hit.is_empty():
		var best := want
		for ang in [45.0, -45.0, 85.0, -85.0]:
			var cand := want.rotated(Vector3.UP, deg_to_rad(ang))
			var h2: Dictionary = g.combat._los(origin, origin + cand * probe, [body.get_rid(), g.player.get_rid()])
			if h2.is_empty():
				best = cand
				break
		out = best
	out += d.separation(self)
	return out.normalized() if out.length() > 0.01 else Vector3.ZERO

func _move(delta: float) -> void:
	if not is_instance_valid(body):
		return
	var floats := T.has("float")
	if body.is_on_floor() and vy <= 0.0:
		vy = -1.0
	else:
		vy -= 22.0 * delta
	if floats:
		vy = 0.0
		var gy := body.global_position.y
		if g.hf != null and absf(g.hf.height_at(body.global_position.x, body.global_position.z) - gy) < 3.0:
			gy = g.hf.height_at(body.global_position.x, body.global_position.z)
		vy = (gy - body.global_position.y) * 6.0
	var v := vel + knock
	body.velocity = Vector3(v.x, vy, v.z)
	body.move_and_slide()
	knock = knock.move_toward(Vector3.ZERO, 26.0 * delta)
	if bool(get_meta("leaping", false)) and body.is_on_floor() and st > float(atk.get("tell", 0.0)) + 0.15:
		set_meta("leaping", false)
		g.combat.fx.burst("dust", body.global_position, Vector3.UP, 1.0)

func _animate_visual(_delta: float) -> void:
	if not is_instance_valid(visual):
		return
	visual.rotation.y = atan2(-face.x, -face.z)
	visual.rotation.x = clampf(-flinch.x * 0.12, -0.45, 0.45)
	visual.rotation.z = clampf(flinch.y * 0.12, -0.45, 0.45)
	if T.has("float"):
		visual.position.y = float(T["float"]) + sin(Time.get_ticks_msec() * 0.002 + float(sid)) * 0.08
	if state in ["engage", "return"] and anim != null:
		var sp := _flat(body.velocity).length()
		if sp < 0.2 and anim.current_animation in ["Walk", "Run"]:
			_play("Idle")
