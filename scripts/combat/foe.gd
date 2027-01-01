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
const ModelSwap := preload("res://scripts/combat/model_swap.gd")
const LOOPING := ["Idle", "Walk", "Run", "Stagger", "Block", "Cast", "Charge", "Hidden"]

const Moves := preload("res://scripts/combat/foe_moves.gd")
const Data := preload("res://scripts/combat/enemy_data.gd")
const TYPES := Data.TYPES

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
var umbral_t := 0.0
var exec_at := 0.75
var down_len := 1.3
var patrol: Array = []
var patrol_i := 0
var tip := 0.0                # how far the model has gone over onto its back (launched, down)
var _los_t := 0.0
var _los_ok := false
var dead_t := 0.0
var rng := RandomNumberGenerator.new()
var eye_mat: StandardMaterial3D
var tell_node: MeshInstance3D
var ambush := false
var hidden := false
var sid := 0
var damage_taken := 0.0
var flinches := 0             # light blows taken in a row; at the third it answers through them
var press_t := 0.0            # how long it keeps its turn while closing in
var press_cd := 0.0
var answer_t := 0.0           # cannot be flinched while it answers
var read_n := 0               # how many of its blows Kael has parried: it starts to hold them back
var hp_lag := 0.0             # the pale end of its health bar, draining after a blow
var back_t := 0.0             # giving ground after its own attack
var guard_cd := 0.0           # combat clock before which it will not raise its shield again
var _stuck_t := 0.0           # wants to move and does not: it goes round
var _stuck_at := Vector3.ZERO
var _detour_t := 0.0
var _detour := 1.0
var spin := 0.0               # the figure wrenched round by a side cut
var spin_v := 0.0
var jit := Vector3.ZERO       # the shudder of a blow, felt through the hit-stop
var jit_end := 0
var caught := false           # it has the motion-captured moves (foe_moves.gd)
var face_down := false        # which way it fell, and so how it gets up
var caught_look := false      # a Memory Shade that nobody is watching
var held := false              # the sea has left it standing: it does not move until the water is back (drowned_region.gd)
var over_back := false        # a killing blow that lifts it off its feet

func setup(game, director, id: String, pos: Vector3, yaw: float, opts: Dictionary = {}) -> void:
	g = game
	d = director
	type_id = id
	T = Moves.data(id, TYPES[id])
	rng.seed = hash(str(pos))
	max_hp = float(T["hp"]) * float(opts.get("hp_mul", 1.0))
	hp = max_hp
	poise = float(T["poise"])
	armor = float(T.get("armor", 0.0))
	leash = float(opts.get("leash", 30.0))
	ambush = bool(opts.get("ambush", false))
	for q in opts.get("patrol", []):
		patrol.append(pos + Vector3(q.x, 0.0, q.y))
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
	var path := ModelSwap.another(type_id, ModelSwap.path_for(type_id, MODEL_DIR + type_id + ".glb"), home)
	if ResourceLoader.exists(path):
		var packed := load(path) as PackedScene
		if packed != null:
			model = packed.instantiate() as Node3D
			model.name = "Model"
			visual.add_child(model)
			EnemyMaterials.apply(model)
			ModelSwap.fit(type_id, model)
			var found := model.find_children("*", "AnimationPlayer", true, false)
			if found.size() > 0:
				anim = found[0] as AnimationPlayer
				for clip_name in anim.get_animation_list():
					var a := anim.get_animation(clip_name)
					a.loop_mode = Animation.LOOP_LINEAR if String(clip_name) in LOOPING else Animation.LOOP_NONE
				caught = Moves.give(type_id, model, anim)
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

func mass() -> float:
	return float(T["mass"])

## The blow will be turned aside: a shield is up, or there is still plate in front.
func turns(dir: Vector3, strength: String) -> bool:
	return state == "block" and -dir.dot(face) > 0.3 or armor > 0.0 and strength != "heavy" and dir.dot(face) <= 0.35

func tainted() -> bool:
	return String(T["arch"]) == "corrupted"

func downed() -> bool:
	return state == "down"

## Umbral: slowed, and its poise breaks faster (shadow_arts.gd puts it on).
func afflict(what: String, t: float) -> void:
	if what == "umbral" and alive():
		umbral_t = maxf(umbral_t, t)

func begin_execution(from: Vector3, at: float = 0.75) -> void:
	executed = true
	exec_at = at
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
	if state == "block" and -dir.dot(face) > 0.3 and bool(info.get("break", false)):
		_stagger(1.6)
		g._show_message("GUARD TORN OPEN")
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
			elif String(T["brain"]) == "captain":
				_begin_attack(_attack_by_id("counter"))   # it answers at once
		return
	if umbral_t > 0.0:
		dmg *= 1.15
		pd *= 1.4
	if state in ["launched", "down"]:
		dmg *= 1.2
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
					g._show_message("THE " + String(T["name"]).to_upper() + "'S ARMOUR CRACKS")
					g.combat.fx.burst("stone", info["pos"], -dir + Vector3.UP, 2.5)
					g.combat.sfx("slam", info["pos"], 0.0, 1.3)
					if eye_mat != null:
						eye_mat.emission_energy_multiplier = 4.0
					if String(T["brain"]) == "crystal":
						_shed()
			dmg *= 0.5
	if state == "stagger":
		pd *= 0.3
	if state == "recover" or state == "vulnerable":
		pd *= 1.5
	hp -= dmg
	damage_taken += dmg
	last_hit_t = 0.0
	poise -= pd
	g._add_floater(body.global_position + Vector3.UP * (height() + 0.2), str(roundi(dmg)), Color("#ffe9a8") if dmg < 40.0 else Color("#ffc870"), 19 if dmg >= 40.0 else 15)
	if not g.floaters.is_empty():      # numbers may be switched off
		g.floaters[g.floaters.size() - 1]["life"] = 0.6
	# Knockback by mass; small foes are thrown, giants barely move.
	var mass := float(T["mass"])
	knock += dir * float(info.get("knock", 2.0)) / maxf(mass, 0.6)
	# Directional flinch on the visual (always, scaled by mass) so every hit reads.
	var local := visual.global_transform.basis.inverse() * dir
	flinch_v += Vector2(-local.z, local.x) * (15.0 if heavy else 8.5) / sqrt(mass) * (0.45 if turns(dir, String(info["str"])) else 1.0)
	spin_v += float(info.get("side", 0.0)) * (11.0 if heavy else 7.5) / sqrt(maxf(mass, 0.6))
	jit = dir * (0.09 if heavy else 0.05) / sqrt(maxf(mass, 0.6))
	jit_end = Time.get_ticks_msec() + (130 if heavy else 70)
	if hp <= 0.0 and String(T["brain"]) == "undone" and not has_meta("again") and not heavy and state not in ["executed", "stagger"]:
		# Finished with a small blow, it is not finished: it lies down and gets up once more.
		set_meta("again", true)
		hp = max_hp * 0.35
		_break_off("down")
		down_len = 2.2
		set_meta("rising", false)
		_fall_clip(dir)
		g.combat.fx.burst("spirit", body.global_position + Vector3.UP, Vector3.UP, 1.6)
		return
	if hp <= 0.0:
		over_back = (heavy or info.has("launch") or bool(info.get("down", false)) or state == "launched") and mass < 1.6 and not T.has("float") and state != "executed"
		if over_back:
			knock += dir * 6.0
			vy = 3.6
		_die()
		return
	if T.has("yields") and hp < max_hp * float(T["yields"]) and state not in ["executed", "withdraw", "launched", "down"]:
		_break_off("withdraw")      # he has done what he was paid for: he turns and goes
		st = 0.0
		return
	if state == "withdraw":
		return
	if state == "buff_cast" or state == "tell" and type_id == "blightcaller":
		_stagger(2.0)   # the Blightcaller is vulnerable when interrupted
		g._show_message("INTERRUPTED")
		return
	# The Grasp drags light foes to Kael.
	if info.has("pull") and mass < 1.6:
		var to: Vector3 = _flat((info["pull"] as Vector3) - body.global_position)
		knock = to.normalized() * sqrt(maxf(0.0, 2.0 * 26.0 * to.length()))
		_break_off("hurt")
		_flinch_clip(true, dir)
		return
	if state in ["launched", "down"]:
		if state == "launched":
			vy = maxf(vy, 2.6)   # struck while falling: held up a moment longer
		return
	# Off its feet: the small ones fly, the man-sized go down, giants stay up.
	if info.has("launch") and mass < 1.2 and state != "executed":
		vy = float(info["launch"]) / maxf(mass, 0.8)
		_break_off("launched")
		_fall_clip(dir)
		return
	if poise <= 0.0:
		_stagger(2.4 if mass >= 2.0 else 1.8)
		return
	if bool(info.get("down", false)) and mass < 1.2 and state != "executed" and not T.has("float"):
		vy = 3.4
		_break_off("launched")
		_fall_clip(dir)
		return
	# Hurt reaction: light foes flinch on every hit (interrupting a tell); medium on heavy hits or
	# in recovery; heavy foes keep going (hyper armour) until their poise breaks.
	var interrupt := false
	if mass < 0.9:
		interrupt = state != "active" or heavy
	elif mass < 2.0:
		# Man-sized: a light rocks it unless it has already begun its own blow; a heavy stops that too.
		interrupt = state != "active" if heavy else state not in ["tell", "active", "block"]
	if not heavy and interrupt and mass < 2.0 and state != "recover" and state != "vulnerable":
		# It will not stand there and be cut to pieces: the third light in a row it answers through.
		if answer_t > 0.0:
			interrupt = false
		else:
			flinches += 1
			if flinches >= 3:
				flinches = 0
				answer_t = 1.1
				interrupt = false
				_answer()
				return
	if interrupt and state not in ["stagger", "executed"]:
		state = "hurt"
		st = 0.0
		_set_tell(false)
		_flinch_clip(heavy, dir)
	elif state in ["dormant", "idle", "hidden"]:
		_alert()

## The Crystalbound's shell goes: everyone close is struck by the pieces, and what is left moves half as fast again.
func _shed() -> void:
	var c := body.global_position
	g.combat.fx.burst("frost", c + Vector3.UP * 1.5, Vector3.UP, 3.0)
	g.combat.fx.ring(c, 3.4, Color(0.6, 0.85, 1.0, 0.8), 0.4)
	T = T.duplicate(true)
	T["speed"] = 3.0
	T["run"] = 5.6
	T["turn"] = 5.0
	T["arch"] = "corrupted"
	if model != null:
		for mi in model.find_children("*", "MeshInstance3D", true, false):
			for si in range((mi as MeshInstance3D).mesh.get_surface_count()):
				var m = (mi as MeshInstance3D).mesh.surface_get_material(si)
				if m != null and ("ice" in String(m.resource_name) or "vio" in String(m.resource_name)):
					(mi as MeshInstance3D).set_surface_override_material(si, _gone_mat())

static var _gone: ShaderMaterial
static func _gone_mat() -> ShaderMaterial:
	if _gone == null:
		_gone = ShaderMaterial.new()
		_gone.shader = Shader.new()
		_gone.shader.code = "shader_type spatial; render_mode shadows_disabled; void fragment() { discard; }"
	return _gone

## Is he in the picture? The Memory Shades only hurry when he is not looking.
func _watched() -> bool:
	var cam: Camera3D = body.get_viewport().get_camera_3d()
	if cam == null:
		return true
	var to := body.global_position + Vector3.UP - cam.global_position
	return (-cam.global_transform.basis.z).dot(to.normalized()) > 0.66

## Leaves whatever it was doing (and gives its place in the attack back).
## The shudder of a hit: a few hundredths of a second of the whole figure shaking in place.
func jolt(dir: Vector3, k: float = 1.0) -> void:
	jit = dir * 0.07 * k / sqrt(maxf(float(T["mass"]), 0.6))
	jit_end = Time.get_ticks_msec() + int(70.0 + 50.0 * k)
	flinch_v += Vector2(-3.0, 0.0) * k / sqrt(maxf(float(T["mass"]), 0.6))

## Kael stepped through it as it struck: it hits nothing, and he is behind it.
func crossed() -> void:
	poise -= float(T["poise"]) * 0.45
	if poise <= 0.0:
		_stagger(2.0)
		return
	_break_off("vulnerable")
	set_meta("vuln_len", 1.3)
	_play("Stagger", true, 1.2)

func _break_off(to: String) -> void:
	state = to
	st = 0.0
	atk = {}
	_set_tell(false)
	if d != null:
		d.release_token(self)

## Pushed too far: whatever quick blow it has, now (a shimmer at the eyes says so).
func _answer() -> void:
	var best := {}
	for a in T["attacks"]:
		if a.has("hits") and not a.has("leap") and to_kael().length() <= float(a["max"]) + 0.6 and (best.is_empty() or float(a["tell"]) < float(best["tell"])):
			best = a
	if best.is_empty():
		return
	if not d.request_token(self):
		return
	g.combat.fx.star(body.global_position + Vector3.UP * height() * 0.88, Color(1.0, 1.0, 1.0, 0.8), 0.8, 0.2, body)
	_begin_attack(best)

func _stagger(t: float, exec_ok: bool = true) -> void:
	state = "stagger"
	st = 0.0
	set_meta("exec_ok", exec_ok)
	atk = {}
	_set_tell(false)
	d.release_token(self)
	g.combat.fx.star(body.global_position + Vector3.UP * height() * 0.8, Color(1.0, 0.9, 0.6, 0.9), 1.0, 0.3, body)
	set_meta("stagger_len", t)
	poise = float(T["poise"])
	if caught and not exec_ok:
		_fit("mx/Lean" if anim.has_animation("mx/Lean") else "mx/Gut", t)      # its blow turned aside: thrown open
	elif caught and rng.randf() < 0.6:
		_fit("mx/Reel", t)
	else:
		_play("Stagger", true)
	g.combat.sfx("hit_" + ("stone" if material() == "stone" else "metal" if material() == "metal" else "wood"), body.global_position + Vector3.UP, -2.0, 0.6)

func _die() -> void:
	state = "dead"
	st = 0.0
	hp = 0.0
	_set_tell(false)
	if over_back and caught and not T.has("float") and _can_fall():
		_fall_clip(knock.normalized())
		tell_node.visible = false
	elif over_back:
		_play("Hurt", true, 0.7)   # it does not fold: it is thrown
		tell_node.visible = false
	else:
		_death_clip()
	if d != null and d.last_of_them(self):
		g.combat.last_blow(body.global_position + Vector3.UP)
	body.collision_layer = 0
	body.collision_mask = 1 | 2
	g.combat.sfx("death", body.global_position + Vector3.UP, 0.0, 1.2 if float(T["mass"]) < 1.0 else 0.8)
	g.combat.fx.burst(material(), body.global_position + Vector3.UP, Vector3.UP, 1.4)
	if d != null:
		d.on_foe_died(self)

func _can_fall() -> bool:
	return caught and anim.has_animation("mx/Fly")

## Plays a clip so that it lasts `t` seconds.
func _fit(clip: String, t: float) -> void:
	_play(clip, true, clampf(anim.get_animation(clip).length / maxf(t, 0.1), 0.5, 2.2), 0.06)

## A blow it feels: folded over or rocked back, by where it was struck and how hard.
func _flinch_clip(heavy: bool, dir: Vector3) -> void:
	if not caught:
		_play("Hurt", true)
		return
	var behind := dir.dot(face) > 0.35
	var pick: Array = ["mx/Gut", "mx/Lean"] if heavy and not behind else ["mx/Bow", "mx/Gut"] if behind else ["mx/Back", "mx/Bow", "Hurt"]
	var c := String(pick[rng.randi() % pick.size()])
	_fit(c if anim.has_animation(c) else "mx/Gut" if anim.has_animation("mx/Gut") else "Hurt", 0.75 if heavy else 0.6)

## Taken off its feet: onto its back if struck from the front, onto its face if from behind.
func _fall_clip(dir: Vector3) -> void:
	if not _can_fall():
		_play("Hurt", true)
		return
	face_down = dir.dot(face) > 0.2
	if dir.length() > 0.1:
		face = _flat(dir).normalized() * (1.0 if face_down else -1.0)
	_play("mx/Trip" if face_down else "mx/Fly", true, 1.5 if face_down else 1.15, 0.05)

func _rise_len() -> float:
	return 1.0

func _rise_clip() -> void:
	_fit("mx/RiseFace" if face_down else "mx/Kip" if String(T["arch"]) == "ranged" else "mx/Rise", _rise_len())

func _death_clip() -> void:
	if not caught or T.has("float") or rng.randf() < 0.15:
		_play("Death", true)
		return
	var from := _flat(knock)
	var pick: Array = ["mx/DieFace", "mx/DieKnees"] if from.dot(face) > 0.2 or executed else ["mx/DieBack", "mx/DieFold", "mx/Drop", "mx/DieKnees"]
	var c := String(pick[rng.randi() % pick.size()])
	if not anim.has_animation(c):
		c = "mx/Die" if anim.has_animation("mx/Die") else "Death"
	_fit(c, 1.95)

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
	if a.has("at"):
		_play(clip, true, clampf(float(a["at"]) / maxf(first, 0.05), 0.3, 3.0), 0.08)
		return
	var speed := clampf((length * ModelSwap.strike(type_id, clip, STRIKE_FRAC)) / maxf(first, 0.05), 0.3, 3.0)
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

## Every distance here is measured flat, so a drop has to be asked about separately: a watch at the
## foot of a ravine does not fight the man on the bridge above it.
const LEVEL := 7.0
var _apart_t := 0.0

func on_level() -> bool:
	return absf(kael().y - body.global_position.y) < LEVEL

func update(delta: float) -> void:
	if not is_instance_valid(body):
		return
	st += delta * (1.3 if state == "recover" else 1.0)      # the wind-up is for reading; the way back is not
	last_hit_t += delta
	back_t = maxf(0.0, back_t - delta)
	if last_hit_t > 0.3 or hp_lag <= 0.0:
		hp_lag = maxf(hp, hp_lag - max_hp * 0.7 * delta) if hp_lag > 0.0 else hp
	phase_t = maxf(0.0, phase_t - delta)
	buff_t = maxf(0.0, buff_t - delta)
	umbral_t = maxf(0.0, umbral_t - delta)
	answer_t = maxf(0.0, answer_t - delta)
	if last_hit_t > 1.6:
		flinches = 0
	_los_t -= delta
	if umbral_t > 0.0 and fmod(umbral_t, 0.35) < delta:
		g.combat.fx.burst("void", body.global_position + Vector3.UP * height() * 0.5, Vector3.UP, 0.4)
	for k in cds.keys():
		cds[k] = maxf(0.0, float(cds[k]) - delta * (1.35 if buff_t > 0.0 else 1.0))
	# Poise recovers when left alone.
	if last_hit_t > 2.2 and state not in ["stagger", "executed"]:
		# Posture comes back when it is left alone; a badly hurt foe can hardly hold itself up.
		poise = minf(float(T["poise"]), poise + float(T["poise"]) * lerpf(0.05, 0.24, clampf(hp / max_hp, 0.0, 1.0)) * delta)
	# Tell glint fades.
	if is_instance_valid(tell_node):
		var tm := tell_node.material_override as StandardMaterial3D
		if tm.albedo_color.a > 0.0 and state != "tell":
			tm.albedo_color.a = maxf(0.0, tm.albedo_color.a - delta * 4.0)
	# Visual flinch spring.
	flinch_v += -flinch * 90.0 * delta
	flinch_v *= exp(-12.0 * delta)
	flinch += flinch_v * delta
	spin_v += -spin * 80.0 * delta
	spin_v *= exp(-11.0 * delta)
	spin += spin_v * delta
	if state == "dead":
		_update_dead(delta)
		return
	vel = Vector3.ZERO
	if anim != null and held != (anim.speed_scale == 0.0):
		anim.speed_scale = 0.0 if held else 1.0
	if held and state not in ["hurt", "stagger", "executed", "launched", "down"]:
		if state in ["tell", "active", "recover"]:
			state = "engage"
		st = 0.0
		d.release_token(self)
		_move(delta)
		return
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
			if st > exec_at and hp > 0.0 and not bool(get_meta("exec_dealt", false)):
				# Lethal on a worn-down foe; otherwise a heavy blow (about a third of its health).
				set_meta("exec_dealt", true)
				# A broken man-sized foe dies of it. The big ones and the captains lose a third or more.
				var exec_dmg := max_hp + 1.0 if float(T["mass"]) < 1.5 else max_hp * (0.35 if hp > max_hp * 0.45 else 0.55) + 10.0
				damage_taken += minf(hp, exec_dmg)
				hp -= exec_dmg
				g.combat.fx.burst(material(), body.global_position + Vector3.UP * 1.2, Vector3.UP, 2.4)
				g.combat.fx.flash(body.global_position + Vector3.UP * 1.2, Color("#ffd9a0"), 4.0, 6.0)
				g.combat.sfx(CombatAudio.hit_sound_for(material()), body.global_position + Vector3.UP, 4.0, 0.7)
				g.combat.hitstop(0.1)
				g._add_floater(body.global_position + Vector3.UP * (height() + 0.3), "EXECUTED" if hp <= 0.0 else str(roundi(exec_dmg)), Color("#ffd27a"), 22)
				if hp <= 0.0:
					_die()
					return
			if st > exec_at + 0.85 and hp > 0.0:
				# Survived: thrown down, it rises with its posture restored.
				state = "engage"
				st = 0.0
				executed = false
				set_meta("exec_dealt", false)
				poise = float(T["poise"])
				knock += -face * 4.0 / maxf(float(T["mass"]), 0.6)
		"block" when String(T["brain"]) == "ward":
			# The door-keeper: it comes on behind the shield, and strikes out from behind it.
			var gap := to_kael()
			_face_to(gap, delta)
			vel = _steer(gap.normalized()) * float(T["speed"]) * (0.8 if gap.length() > 2.6 else 0.0)
			if gap.length() > 9.0 or st > 0.8 and not _choose_attack(gap.length()).is_empty() and d.turn_ok(self) and d.request_token(self):
				state = "engage"
				st = 0.0
				guard_cd = g.combat.clock + 0.25
		"block":
			_face_to(to_kael(), delta)
			if st > 0.9:
				state = "engage"
				st = 0.0
				if to_kael().length() < 2.6 and cds.has("bash") and float(cds["bash"]) <= 0.0:
					_begin_attack(_attack_by_id("bash"))
		"withdraw":
			var off := -to_kael().normalized()
			_face_to(off, delta, 9.0)
			vel = _steer(off) * float(T["run"]) * 0.9
			_play("Run", false, 0.9)
			if st > 2.0:
				visual.scale = Vector3.ONE
				for mi in visual.find_children("*", "GeometryInstance3D", true, false):
					(mi as GeometryInstance3D).transparency = clampf((st - 2.0) / 0.8, 0.0, 1.0)
			if st > 2.8:
				state = "dead"
				dead_t = 4.1
				d.on_foe_died(self)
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
				atk = _attack_by_id("empower") if type_id == "blightcaller" else _attack_by_id("order")
		"return":
			_update_return(delta)
		"launched":
			if st > 0.15 and body.is_on_floor():
				state = "down"
				st = 0.0
				down_len = 1.0 + 0.5 * float(T["mass"]) + (0.1 if _can_fall() else 0.0)
				set_meta("rising", false)
				g.combat.fx.burst("dust", body.global_position, Vector3.UP, 1.3)
				g.combat.sfx("hit_stone", body.global_position, -6.0, 0.7)
		"down":
			if _can_fall() and st > down_len - _rise_len() and not bool(get_meta("rising", false)):
				set_meta("rising", true)
				_rise_clip()
			if st > down_len:
				state = "engage"
				st = 0.0
				cds_floor(0.5)
	_move(delta)
	_animate_visual(delta)

## Nothing may start before this many seconds (a foe getting up does not strike as it rises).
func cds_floor(t: float) -> void:
	for k in cds.keys():
		cds[k] = maxf(float(cds[k]), t)

func _update_dead(delta: float) -> void:
	dead_t += delta
	if over_back and dead_t < 2.2:
		_move(delta)
		var was := tip
		_animate_visual(delta)
		if was < 1.2 and tip >= 1.2:
			g.combat.fx.burst("dust", body.global_position, Vector3.UP, 1.4)
	if dead_t > 2.2 and is_instance_valid(visual):
		visual.position.y -= delta * 0.6   # settle into the ground, then go
	if dead_t > 4.0:
		free_all()

func _update_hidden() -> void:
	var dist := to_kael().length()
	if dist < float(get_meta("ambush_range", 7.0)) and on_level() and not g.player_dead:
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
	var dist := to_kael().length()
	# On watch: a slow round between a few points, a pause at each.
	if patrol.is_empty() or dist > 45.0:
		_play("Idle")
	else:
		var to := _flat((patrol[patrol_i] as Vector3) - body.global_position)
		if to.length() < 0.7 or st > 9.0:
			patrol_i = (patrol_i + 1) % patrol.size()
			st = -rng.randf_range(1.5, 3.5)
		elif st < 0.0:
			_play("Idle")
		else:
			_face_to(to, get_process_step(), 3.0)
			_play("Walk", false, 0.7)
			vel = _steer(to.normalized()) * float(T["speed"]) * 0.55
	if dist < float(T["aggro"]) and on_level() and not g.player_dead and _sees_kael_soon():
		_alert()
		d.alert_all(self)

func get_process_step() -> float:
	return g.get_physics_process_delta_time()

func _alert() -> void:
	if state not in ["dormant", "idle", "hidden"]:
		return
	state = "alert"
	st = 0.0
	set_meta("alert_len", 0.9 if float(T["mass"]) >= 2.0 else 0.45)
	if String(T["brain"]) == "acolyte" and GameState.corruption >= 50.0:
		# Half of him is already theirs. It lowers its blade, and that is the opening.
		set_meta("alert_len", 2.6)
		_play("Cast", true)
		g._add_floater(body.global_position + Vector3.UP * 2.6, "IT KNOWS YOU", Color("#d8b4ff"), 17)
		return
	g.combat.fx.star(body.global_position + Vector3.UP * height() * 0.88, Color(1.0, 1.0, 0.9, 0.7), 0.6, 0.25, body)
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

## The same, asked at most eight times a second (idle and ranged foes ask every frame).
func _sees_kael_soon() -> bool:
	if _los_t <= 0.0:
		_los_t = 0.12
		_los_ok = _sees_kael()
	return _los_ok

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
	_apart_t = 0.0 if on_level() else _apart_t + delta
	if _flat(body.global_position - home).length() > leash and dist > 8.0 or _apart_t > 2.5:
		_apart_t = 0.0
		state = "return"
		st = 0.0
		has_token = false
		d.release_token(self)
		return
	_face_to(dir, delta)
	match String(T["brain"]):
		"knight", "soldier":
			# A soldier: covers up when a swing comes at him and it is not his turn, then bashes out of it.
			if not has_token and dist < 3.6 and g.combat.clock > guard_cd and String(g.combat.atk) != "" and float(g.combat.atk_t) < float(g.combat.atk_def["act"][0]) and rng.randf() < delta * 5.0:
				guard_cd = g.combat.clock + 6.0
				state = "block"
				st = 0.0
				_play("Block", true)
				return
		"ward":
			if dist < 7.0 and not has_token and g.combat.clock > guard_cd:
				state = "block"
				st = 0.0
				_play("Block", true)
				return
		"unseen":
			# Watched, it hardly moves. The moment it is out of the picture it is beside him.
			var seen := _watched()
			caught_look = not seen
			if not seen and dist > 3.4:
				vel = _steer(dir) * float(T["run"])
				_play("Run", false, 1.3)
				return
			if seen and dist > 4.0:
				var far_ := _choose_attack(dist)
				if not far_.is_empty() and d.turn_ok(self) and d.shot_ok(self):
					_begin_attack(far_)
					return
				vel = _steer(dir) * float(T["speed"])
				_play("Walk", false, 0.7)
				return
		"mimic":
			var a_ := String(g.combat.atk)
			if a_ != "":
				var was := String(get_meta("saw", "as_light"))
				var now := "as_heavy" if a_.begins_with("h") or a_ == "rheavy" else "as_dash" if a_ in ["run", "dodge", "air", "thrust"] else "as_shadow" if a_ in ["void_slash", "burst", "grasp", "ember", "undertow"] or a_.begins_with("cast") else "as_light"
				if now != was:
					set_meta("saw", now)
			if dist < 3.2 and a_ != "" and float(g.combat.atk_t) < float(g.combat.atk_def["act"][0]) and rng.randf() < delta * 2.6 and g.combat.clock > guard_cd:
				guard_cd = g.combat.clock + 3.5
				state = "block"
				st = 0.0
				_play("Block", true)
				return
		"even":
			# They keep step: when one of them begins, everyone near enough begins with him.
			if dist < 3.4 and has_meta("in_step"):
				remove_meta("in_step")
				var with := _choose_attack(dist)
				if not with.is_empty():
					_begin_attack(with)
					return
		"acolyte":
			# Slips out of reach when pressed, then answers from the dark.
			if dist < 2.6 and float(cds["scythe"]) > 0.0 and rng.randf() < delta * 1.4:
				_begin_blink()
				return
		"captain":
			if dist < 3.4 and String(g.combat.atk) != "" and float(g.combat.atk_t) < float(g.combat.atk_def["act"][0]) and rng.randf() < delta * 5.0:
				state = "block"
				st = 0.0
				_play("Block", true)
				return
			if hp < max_hp * 0.5 and not has_meta("second_wind"):
				set_meta("second_wind", true)
				buff_t = 60.0
				state = "alert"
				st = 0.0
				set_meta("alert_len", 1.1)
				_play("Cast", true)
				g._show_message("THE CAPTAIN REMEMBERS ITS OATH")
				g.combat.fx.ring(body.global_position, 3.0, Color(1.0, 0.8, 0.4, 0.8), 0.5)
				return
		"stalker":
			# Slips aside of a blow it can see coming.
			if dist < 3.6 and String(g.combat.atk).begins_with("h") and float(g.combat.atk_t) < 0.12 and float(get_meta("slip_cd", 0.0)) < g.combat.clock and rng.randf() < 0.3:
				set_meta("slip_cd", g.combat.clock + 3.0)
				knock += Vector3(-dir.z, 0.0, dir.x) * (9.0 if rng.randf() < 0.5 else -9.0)
				g.combat.fx.burst("dust", body.global_position, Vector3.UP, 0.8)
		"archer", "caller":
			_engage_ranged(delta, dist, dir)
			return
		"wraith":
			if dist > 5.0 and dist < 12.0 and rng.randf() < delta * 0.6:
				_begin_blink()
				return
		"smiling":
			# Straight to him, slowly, arms out: no circling, no waiting for a turn.
			var hold := _choose_attack(dist)
			if not hold.is_empty():
				_begin_attack(hold)
				return
			vel = _steer(dir) * float(T["run"] if dist > 5.0 else T["speed"]) if dist > 1.3 else Vector3.ZERO
			_play("Walk" if dist > 1.3 else "Idle", false, 0.8)
			return
	var arch := String(T["arch"])
	if back_t > 0.0 and dist < 5.5:
		# The blow is thrown: it gives ground instead of standing in the answer.
		vel = _steer((-dir + Vector3(-dir.z, 0.0, dir.x) * strafe_dir * 0.7).normalized()) * float(T["speed"]) * (1.7 if arch == "agile" else 1.15)
		_play("Walk", false, -1.0)
		return
	var choice := _choose_attack(dist)
	if not choice.is_empty() and d.turn_ok(self) and (d.request_token(self) or String(choice.get("kind", "melee")) != "melee" and not choice.has("hits") and d.shot_ok(self)):
		_begin_attack(choice)
		return
	# Its turn: nobody else is pressing and something is ready, so it comes in for it.
	press_cd -= delta
	if has_token:
		press_t -= delta
		if press_t <= 0.0:
			d.release_token(self)
			press_cd = rng.randf_range(0.4, 0.9)
	elif press_cd <= 0.0 and dist < 14.0 and _melee_ready() and d.request_token(self):
		press_t = 4.0
	# Without a token (or nothing in range): hold a ring around Kael and circle him, the way a pack
	# waits its turn, instead of everyone walking into his blade at once.
	var pref := float(T["pref"]) + (0.0 if has_token else 2.2)
	var reach_now := minf(pref + 0.8, _melee_reach() * 0.9)
	var move := Vector3.ZERO
	if dist > (reach_now if has_token else pref + 0.8):
		move = dir
		_play("Run" if dist > pref + 5.0 or has_token and dist > reach_now + 1.5 else "Walk", false, 1.0)
	elif arch == "heavy":
		_play("Idle")      # the big ones neither circle nor give ground: they stand there and turn
	elif dist < pref - 0.8:
		move = -dir * 0.7
		_play("Walk", false, -0.8)
	else:
		# Its place in the ring (combat_director.slot): soldiers to either hand, the quick ones round behind.
		var gap: float = 0.0 if has_token else d.slot(self)
		if absf(gap) > 0.25:
			strafe_dir = signf(gap)
			move = Vector3(-dir.z, 0.0, dir.x) * strafe_dir
			_play("Walk", false, 1.1)
		else:
			strafe_t -= delta
			if strafe_t <= 0.0:
				strafe_t = rng.randf_range(1.2, 2.6)
				strafe_dir = 0.0 if strafe_dir != 0.0 and rng.randf() < 0.5 else 1.0 if rng.randf() < 0.5 else -1.0
			move = Vector3(-dir.z, 0.0, dir.x) * strafe_dir * 0.6
			_play("Walk" if strafe_dir != 0.0 else "Idle", false, 0.8)
	var speed := float(T["run"]) if dist > pref + 5.0 or has_token and dist > reach_now + 1.5 else float(T["speed"]) * (1.35 if has_token and move == dir else 1.3 if arch == "agile" else 1.0)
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
		if (not arrow.is_empty() and float(cds["arrow"]) <= 0.0 and _sees_kael_soon()) and d.shot_ok(self):
			_begin_attack(arrow)
			return
	var choice := _choose_attack(dist)
	if (not choice.is_empty() and _sees_kael_soon()) and (choice.has("hits") or String(choice.get("kind", "melee")) == "melee" or d.shot_ok(self)):
		_begin_attack(choice)
		return
	var move := Vector3.ZERO
	if dist > pref + 3.0 or not _sees_kael_soon():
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
	if to_kael().length() < float(T["aggro"]) * 0.6 and on_level():
		state = "engage"
		st = 0.0

func _melee_ready() -> bool:
	for a in T["attacks"]:
		if a.has("hits") and float(cds.get(String(a["id"]), 0.0)) <= 0.0:
			return true
	return false

func _melee_reach() -> float:
	var r := 0.0
	for a in T["attacks"]:
		if a.has("hits") and not a.has("leap") and float(cds.get(String(a["id"]), 0.0)) <= 0.0:
			r = maxf(r, float(a["max"]))
	return r if r > 0.0 else 99.0

func _choose_attack(dist: float) -> Dictionary:
	var total := 0.0
	var pool: Array = []
	for a in T["attacks"]:
		var id := String(a["id"])
		if float(cds.get(id, 0.0)) > 0.0 or id in ["empower", "order"] and not d.has_allies(self):
			continue
		if dist < float(a["min"]) or dist > float(a["max"]):
			continue
		if a.has("hits") and absf(rad_to_deg(face.angle_to(to_kael().normalized()))) > 35.0:
			continue
		pool.append(a)
		total += float(a["w"])
	if pool.is_empty():
		return {}
	if String(T["brain"]) == "mimic":      # it does what it has just been shown, if that will reach
		for a in pool:
			if String(a["id"]) == String(get_meta("saw", "as_light")):
				return a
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
	if String(T["brain"]) == "even" and has_token:
		for o in d.foes:
			if o != self and String(o.T["brain"]) == "even" and o.state == "engage":
				o.set_meta("in_step", true)
	hits_done.clear()
	d.last_blow_at = g.combat.clock
	state = "tell"
	st = 0.0
	cds[String(a["id"])] = float(a["cd"]) * rng.randf_range(0.85, 1.2)
	var red := bool(a.get("unblockable", false))
	if read_n >= 2 and a.has("hits") and String(T["arch"]) in ["basic", "elite", "corrupted"] and rng.randf() < 0.4:
		a = _held(a, rng.randf_range(0.16, 0.34))
		atk = a
	_set_tell(true, red)
	g.combat.sfx("tell_red" if red else "tell", body.global_position + Vector3.UP * height(), -4.0)
	aim_point = kael()
	var eye := body.global_position + Vector3.UP * height() * 0.88
	g.combat.fx.star(eye, Color(1.0, 0.3, 0.18) if red else Color(1.0, 0.82, 0.4), 1.7 if red else 1.0, 0.42 if red else 0.28, body)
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

## The same attack with its wind-up held a moment longer: it has learned when Kael raises his guard.
func _held(a: Dictionary, by: float) -> Dictionary:
	var b := a.duplicate(true)
	b["tell"] = float(a["tell"]) + by
	b["dur"] = float(a["dur"]) + by
	for h in b["hits"]:
		h[0] = float(h[0]) + by
		h[1] = float(h[1]) + by
	return b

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
				"fan":
					_fire_fan(a)
				"gust":
					_gust(a)
				"roots":
					_spawn_roots(a)
				"ring":
					_spawn_ring(a)
				"zone":
					_spawn_zone(a)
				"grasp":
					_shadow_grasp(a)
				"special":
					if String(a["id"]) == "charge":
						_begin_charge(a)
						return
	if state in ["tell", "active"]:
		_ask_press(a, rel)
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
					if a.has("shock"):
						var gp := body.global_position + face * (float(h[3]) * 0.6 if not a.has("leap") else 0.6)
						g.combat.fx.ring(gp, float(a["shock"]), Color(1.0, 0.7, 0.45, 0.7), 0.3)
						g.combat.fx.burst("dust", gp, Vector3.UP, 1.6)
						g.combat.fx.burst("stone", gp, Vector3.UP, 1.2)
						g.combat.fx.crack(gp, 1.9, Color("#ff7a30"))
						g.combat.sfx("slam", gp, -2.0)
						g.combat.cam_kick += Vector3.DOWN * 0.07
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
			press_cd = maxf(press_cd, 0.35)
			if String(T["arch"]) in ["basic", "elite", "agile", "corrupted"] and rng.randf() < (0.65 if d.has_allies(self) else 0.35):
				back_t = rng.randf_range(0.35, 0.6)
				strafe_dir = 1.0 if rng.randf() < 0.5 else -1.0
			# The stalker strikes and slips away to circle again.
			if type_id == "rootbound_stalker" and rng.randf() < 0.6:
				state = "retreat"
				st = 0.0

## The circle over Kael's shoulder (press_mark.gd): which key, and when.
func _ask_press(a: Dictionary, rel: Vector3) -> void:
	if not g.has_meta("press"):
		return
	var red := bool(a.get("unblockable", false))
	if a.has("hits"):
		for i in (a["hits"] as Array).size():
			var h: Array = a["hits"][i]
			if not hits_done.has(i) and st < float(h[1]):
				if rel.length() < float(h[3]) + float(a.get("lunge", 0.0)) * 0.5 + (4.0 if a.has("leap") else 1.2):
					g.get_meta("press").ask("foe%d" % get_instance_id(), float(h[0]) - st, red)
				return

func _try_melee_hit(a: Dictionary, h: Array) -> void:
	var rel := to_kael()
	var dist := rel.length()
	var rng_m := float(h[3])
	var arc := float(h[4])
	# A Shadow Step that carried Kael just clear of the blade still reads as a perfect dodge.
	if float(g.combat.since_dodge) < 0.35 and dist - 0.4 <= rng_m + 2.5 and dist - 0.4 > rng_m:
		if g.combat.receive_attack(body.global_position + Vector3.UP, 0.0, {"name": T["name"], "foe": self, "heavy": bool(a.get("heavy", false)), "unblockable": bool(a.get("unblockable", false))}) != "":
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
	var res: String = g.combat.receive_attack(body.global_position + Vector3.UP, dmg, {"unblockable": bool(a.get("unblockable", false)), "heavy": bool(a.get("heavy", false)), "name": T["name"], "foe": self, "more": hits_done.size() < (a["hits"] as Array).size()})
	if a.has("leap"):
		set_meta("leap_hit", res == "hit" or res == "blocked")
	if a.has("shock") and not hits_done.is_empty() and res != "hit":
		pass
	if res == "hit":
		stain(a)
		if a.has("holds"):
			g.combat.hold_on(self, float(a["holds"]))
	if res == "parried":
		_on_parried(hits_done.size() < (a["hits"] as Array).size())
	elif res == "hit":
		if a.has("knock"):
			g.push_vel += rel.normalized() * float(a["knock"])
		g._show_message(String(T["name"]).to_upper() + " STRIKES")

## What the corrupted leave in him: a little more corruption, a little less Umbra.
func stain(a: Dictionary) -> void:
	if a.has("taint"):
		g.combat.arts.taint(float(a["taint"]))
		g.combat.fx.burst("void", kael(), Vector3.UP, 0.8)
	if a.has("drink"):
		g.combat.arts.umbra = maxf(0.0, g.combat.arts.umbra - float(a["drink"]))
		hp = minf(max_hp, hp + 10.0)

## The acolyte's own Umbral Grasp: a line of shadow that drags Kael in unless he steps aside.
func _shadow_grasp(a: Dictionary) -> void:
	var from := body.global_position + Vector3.UP * 1.3
	var dirn := _flat(aim_point - body.global_position).normalized()
	var reach := float(a["max"])
	g.combat.arts._tendril(from, from + dirn * reach, null, from)
	g.combat.sfx("void", from, -2.0, 0.8)
	var rel := to_kael()
	var along := rel.dot(dirn)
	if along < 0.0 or along > reach or (rel - dirn * along).length() > 0.9 or not _sees_kael():
		return
	if g.combat.receive_attack(from, float(a["dmg"]), {"unblockable": true, "name": T["name"], "foe": self}) == "hit":
		stain(a)
		g.push_vel = -dirn * minf(18.0, sqrt(2.0 * 32.0 * maxf(0.0, along - 1.8)))
		cds["scythe"] = 0.0

func _on_parried(more: bool = false) -> void:
	read_n += 1
	var breaks: bool = g.combat.eased()
	if more and not breaks:
		# Its chain goes on; so does the ringing in its arms.
		poise -= float(T["poise"]) * 0.12
		flinch_v += Vector2(2.6, rng.randf_range(-3.0, 3.0))
		if poise <= 0.0:
			_stagger(2.0)
			g._show_message("POSTURE BROKEN")
		return
	# A parried strike throws the attacker open; light and medium foes are staggered, giants recoil.
	g.combat.fx.burst("metal", body.global_position + Vector3.UP * minf(1.6, height() * 0.6), face, 1.0)
	# A parry wears posture. One deflected chain is a little under half of it: the opening it gives
	# has to be used, or a second chain read as well, before the guard collapses.
	poise -= float(T["poise"]) * 0.32
	if poise <= 0.0:
		_stagger(1.8)
		g._show_message("POSTURE BROKEN")
	elif float(T["mass"]) < 2.0:
		_stagger(1.5 if breaks else 1.0, false)
	else:
		state = "vulnerable"
		st = 0.0
		set_meta("vuln_len", 1.7 if breaks else 1.2)
		_play("Hurt", true)
		poise -= float(T["poise"]) * 0.2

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

## Three at once, spread: stand still and only one of them is for you.
func _fire_fan(a: Dictionary) -> void:
	var origin := body.global_position + Vector3.UP * minf(1.7, height() * 0.75) + face * 0.6
	var to := kael() + Vector3.UP * 1.0 - origin
	for i in range(-1, 2):
		d.spawn_projectile(self, a, origin, origin + to.rotated(Vector3.UP, 0.19 * float(i)))
	g.combat.sfx("void", origin, -4.0, 1.3)

## The wind: it hardly hurts, and it moves you.
func _gust(a: Dictionary) -> void:
	var c := body.global_position
	var r := float(a["radius"])
	g.combat.fx.ring(c, r, Color(0.75, 0.92, 1.0, 0.7), 0.35)
	g.combat.fx.burst("frost", c + Vector3.UP, Vector3.UP, 2.0)
	g.combat.sfx("void", c, -2.0, 0.7)
	var to := to_kael()
	if to.length() < r and on_level():
		var res: String = g.combat.receive_attack(c + Vector3.UP, float(a["dmg"]), {"name": T["name"], "foe": self})
		if res == "hit" or res == "blocked":
			g.push_vel += to.normalized() * (12.0 if res == "hit" else 5.0)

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
		if rend.is_empty():
			return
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
		_stuck_t = 0.0
		_stuck_at = body.global_position
		return d.separation(self) * 0.6
	var origin := body.global_position + Vector3.UP * 0.7
	var dt := body.get_physics_process_delta_time()
	# Held against something the feelers do not see (a step, a comrade, a corner): go round for a while.
	_stuck_t += dt
	if _stuck_t > 0.7:
		if _flat(body.global_position - _stuck_at).length() < 0.22 and knock.length() < 0.5:
			_detour_t = 1.0
			_detour = -_detour
			set_meta("detours", int(get_meta("detours", 0)) + 1)
		_stuck_t = 0.0
		_stuck_at = body.global_position
	if _detour_t > 0.0:
		_detour_t -= dt
		want = want.rotated(Vector3.UP, _detour * 1.25)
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
	var v := (vel if umbral_t <= 0.0 else vel * 0.62) + knock
	if not floats and safe_at != Vector3.INF and knock.length_squared() > 1.0 and not bool(get_meta("leaping", false)) and _drop_ahead(v):
		knock = Vector3.ZERO      # thrown toward a drop: it catches itself at the edge
		v = Vector3.ZERO
	body.velocity = Vector3(v.x, vy, v.z)
	body.move_and_slide()
	_mind_the_drop()
	knock = knock.move_toward(Vector3.ZERO, 26.0 * delta)
	if bool(get_meta("leaping", false)) and body.is_on_floor() and st > float(atk.get("tell", 0.0)) + 0.15:
		set_meta("leaping", false)
		g.combat.fx.burst("dust", body.global_position, Vector3.UP, 1.0)

## True when there is no ground within 3.5 m below where this push would carry it next.
func _drop_ahead(v: Vector3) -> bool:
	var at := body.global_position + _flat(v).normalized() * 0.7
	var q := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.0, Vector3(at.x, safe_at.y - 3.5, at.z), body.collision_mask, [body.get_rid()])
	return body.get_world_3d().direct_space_state.intersect_ray(q).is_empty()

## A foe that has fallen somewhere Kael cannot follow comes back to the last good ground it stood on,
## or the fight could never end. Slopes and stairs are walked, so they never look like a fall.
var safe_at := Vector3.INF
func _mind_the_drop() -> void:
	var p := body.global_position
	if safe_at == Vector3.INF:
		if body.is_on_floor():
			safe_at = p
		return
	var fell := safe_at.y - p.y
	if fell > 8.0 or fell > 3.5 and body.is_on_floor():
		body.global_position = safe_at + Vector3.UP * 0.3
		vy = 0.0
		knock = Vector3.ZERO
		g.combat.fx.burst("dust", safe_at, Vector3.UP, 1.0)
	elif body.is_on_floor():
		safe_at = p

## The two giants lean so far into a blow that their old clips lifted both feet off the floor. The lower foot is
## held to the ground; only the picture moves, never the body that fights.
const HEAVY_FEET := ["oathbreaker_sentinel", "thornbound"]
var _soles: Array = []            # [bone, point on the sole in the bone's own space]
var _sole_skel: Skeleton3D
var _model_y := 0.0
func _plant(delta: float) -> void:
	if not is_instance_valid(model):
		return
	if _sole_skel == null:
		var f := model.find_children("*", "Skeleton3D", true, false)
		if f.is_empty():
			return
		_sole_skel = f[0]
		_model_y = model.position.y
		for b in _sole_skel.get_bone_count():
			if _sole_skel.get_bone_name(b).to_lower().begins_with("foot"):
				var rest := _sole_skel.get_bone_global_rest(b)
				for ahead in [-0.12, 0.34]:
					_soles.append([b, rest.affine_inverse() * Vector3(rest.origin.x, 0.0, rest.origin.z + ahead)])
	if _soles.is_empty():
		return
	var low := INF
	for q in _soles:
		low = minf(low, visual.to_local(_sole_skel.global_transform * (_sole_skel.get_bone_global_pose(q[0]) * (q[1] as Vector3))).y - (model.position.y - _model_y))
	var want := -clampf(low, -0.15, 1.2) if tip < 0.02 and not state in ["dead", "launched", "down"] else 0.0
	model.position.y = lerpf(model.position.y, _model_y + want, 1.0 - exp(-delta * 25.0))

func _animate_visual(_delta: float) -> void:
	if not is_instance_valid(visual):
		return
	visual.rotation.y = atan2(-face.x, -face.z) + clampf(spin, -0.8, 0.8)
	var over := 1.5 if state == "dead" and over_back else 1.35 if state == "launched" else 1.5 if state == "down" and st < down_len - 0.45 else 0.0
	if _can_fall():
		over = 0.0      # it falls by itself
	tip = lerpf(tip, over, 1.0 - exp(-_delta * (9.0 if over > 0.0 else 7.0)))
	visual.rotation.x = clampf(-flinch.x * 0.5, -0.5, 0.5) + tip
	visual.rotation.z = clampf(flinch.y * 0.5, -0.5, 0.5)
	if tip > 0.02:
		visual.position.y = 0.16 * clampf(tip, 0.0, 1.0) * minf(height() / 2.0, 1.3)
	elif not T.has("float"):
		# Lying on its face, its brow would dip into the ground.
		visual.position.y = move_toward(visual.position.y, 0.12 if caught and face_down and (state == "down" and st < down_len - 0.5 or state == "dead" and dead_t < 2.2) else 0.0, _delta * 0.6)
	if type_id in HEAVY_FEET and not (state in ["tell", "active", "recover"] and String(atk.get("clip", "")) == "mx/Leap"):
		_plant(_delta)
	if Time.get_ticks_msec() < jit_end:
		var s := 1.0 if (Time.get_ticks_msec() / 16) % 2 == 0 else -1.0
		visual.position.x = jit.x * s
		visual.position.z = jit.z * s
	elif visual.position.x != 0.0 or visual.position.z != 0.0:
		visual.position.x = 0.0
		visual.position.z = 0.0
	if T.has("float") and tip < 0.1:
		visual.position.y = float(T["float"]) + sin(Time.get_ticks_msec() * 0.002 + float(sid)) * 0.08
	if state in ["engage", "return"] and anim != null:
		var sp := _flat(body.velocity).length()
		if sp < 0.2 and anim.current_animation in ["Walk", "Run"]:
			_play("Idle")
