extends RefCounted
## Vareth's common enemies and elite (canon roster, BOSS_BIBLE):
##  root_husk  - heavy, ruin-bound humanoid wrapped in root. Rigged model on the shared melee AI.
##  poacher    - displaced poacher with a hook and pack; ambushes (rises from cover), shared melee AI.
##  spore_moth - a flickering swarm. Custom AI: drifts, darts in, and bursts spores after a glowing
##               tell (area damage + a little corruption). Fragile.
##  briar_stag - elite. Circles, lowers its antlers (tell + ground line), charges along a straight line.
##               If the charge meets a trunk its antlers catch and it is stuck (double damage) for a
##               moment; if not, it skids round and recovers.
## The Monarch has its own controller (monarch_boss.gd).

const CharacterModel := preload("res://scripts/world/sanctuary/character_model.gd")
const ENEMY_HALF := 1.15

var g
var def: Dictionary
var kind := ""
var model: Node3D
var state := "idle"
var t := 0.0
var cooldown := 1.5
var dir := Vector3.FORWARD
var tele: Node3D
var moths: Array = []
var glow_mat: StandardMaterial3D
var charge_from := Vector3.ZERO
var ambush_done := false

static func handles(k: String) -> bool:
	return k in ["root_husk", "poacher", "spore_moth", "briar_stag"]

func setup(game, d: Dictionary, visual: Node3D) -> void:
	g = game
	def = d
	kind = String(d["kind"])
	match kind:
		"root_husk", "poacher":
			model = CharacterModel.spawn(visual, kind, Vector3(0.0, -ENEMY_HALF, 0.0), 1.0)
			g.enemy_model = model
			if kind == "poacher":
				state = "hidden"
				visual.visible = false
		"briar_stag":
			model = CharacterModel.spawn(visual, "briar_stag", Vector3(0.0, -ENEMY_HALF, 0.0), 1.15)
			tele = g.fx3d.make_telegraph(2.4, 16.0)
			tele.visible = false
		"spore_moth":
			_build_swarm(visual)
			tele = g.fx3d.make_telegraph(5.0, 5.0)
			tele.visible = false

func free_fx() -> void:
	if is_instance_valid(tele):
		tele.queue_free()

func _build_swarm(visual: Node3D) -> void:
	glow_mat = StandardMaterial3D.new()
	glow_mat.albedo_color = Color("#d8e8a0")
	glow_mat.emission_enabled = true
	glow_mat.emission = Color("#c8f080")
	glow_mat.emission_energy_multiplier = 1.2
	var wing := StandardMaterial3D.new()
	wing.albedo_color = Color("#3a3428")
	wing.cull_mode = BaseMaterial3D.CULL_DISABLED
	var modelled := preload("res://scripts/character/cast_look.gd").here("res://assets/characters/cast/moth_body.glb") and not "--old-cast" in OS.get_cmdline_user_args()
	for i in range(9):
		var m := Node3D.new()
		visual.add_child(m)
		if modelled:
			_moth(m)
			m.set_meta("phase", randf() * TAU)
			moths.append(m)
			continue
		var body := MeshInstance3D.new()
		var cm := CapsuleMesh.new()
		cm.radius = 0.06
		cm.height = 0.26
		body.mesh = cm
		body.material_override = glow_mat
		body.rotation_degrees.x = 90.0
		m.add_child(body)
		for side in [-1.0, 1.0]:
			var w := MeshInstance3D.new()
			var qm := QuadMesh.new()
			qm.size = Vector2(0.32, 0.22)
			w.mesh = qm
			w.material_override = wing
			w.position = Vector3(side * 0.17, 0.0, 0.0)
			w.rotation_degrees.x = -90.0
			w.set_meta("side", side)
			m.add_child(w)
		m.set_meta("phase", randf() * TAU)
		moths.append(m)
	var l := OmniLight3D.new()
	l.light_color = Color("#c8f080")
	l.light_energy = 0.8
	l.omni_range = 5.0
	l.position = Vector3(0, 0.4, 0)
	visual.add_child(l)

## A spore moth: furred body with a lit belly, and two eyed wings that hinge at the shoulder.
func _moth(m: Node3D) -> void:
	var b := (load(preload("res://scripts/character/cast_look.gd").newest("res://assets/characters/cast/moth_body.glb")) as PackedScene).instantiate() as Node3D
	b.scale = Vector3.ONE * randf_range(0.95, 1.35)
	m.add_child(b)
	# The belly light is the warning before a burst, so every body shares the one glow material.
	var bm := b.find_children("body*", "MeshInstance3D", true, false)[0] as MeshInstance3D
	if not glow_mat.has_meta("moth"):
		glow_mat = (bm.mesh.surface_get_material(0) as StandardMaterial3D).duplicate()
		glow_mat.emission_energy_multiplier = 1.2
		glow_mat.set_meta("moth", true)
	bm.material_override = glow_mat
	for side in [-1.0, 1.0]:
		var hinge := Node3D.new()
		hinge.position = Vector3(side * 0.02, 0.02, -0.03)
		hinge.scale = b.scale * 1.15
		hinge.set_meta("side", side)
		m.add_child(hinge)
		var w := (load(preload("res://scripts/character/cast_look.gd").newest("res://assets/characters/cast/moth_wing.glb")) as PackedScene).instantiate() as Node3D
		w.scale.x = side
		hinge.add_child(w)

## Returns true when this controller drove the enemy this frame (else the shared AI runs).
func update(delta: float) -> bool:
	if g.enemy_dead or not is_instance_valid(g.enemy):
		return false
	t += delta
	match kind:
		"poacher":
			if state == "hidden":
				g.enemy.velocity = Vector3.ZERO
				var d: float = (g.player.global_position - g.enemy.global_position).length()
				if d < 6.0 or t > 4.0:
					state = "up"
					g.enemy_visual.visible = true
					g.show_toast("A poacher rises out of the ferns, hook first.", Color("#ffb0a0"), 2.5)
					g.enemy_attack_cooldown = 0.2
				return true
			return false
		"root_husk":
			return false
		"spore_moth":
			_update_swarm(delta)
			return true
		"briar_stag":
			_update_stag(delta)
			return true
	return false

## Its stance gives way (scripts/combat/duel.gd). The husk and the poacher run on the shared melee AI.
func break_stance(secs: float) -> bool:
	match kind:
		"root_husk", "poacher":
			if state == "hidden":
				return false
			g.enemy_stun = maxf(g.enemy_stun, secs)
			CharacterModel.play(model, "Hurt", true, 0.08)
		"briar_stag":
			if state == "charge":
				return false
			if is_instance_valid(tele):
				tele.visible = false
			state = "stuck"
			t = 2.6 - secs
			CharacterModel.play(model, "Stuck")
	return true

## Damage multiplier for a hit (0 blocks it).
func damage_scale() -> float:
	if kind == "briar_stag":
		if state == "stuck":
			return 2.0
		if state == "charge":
			return 0.4
	if kind == "poacher" and state == "hidden":
		return 0.0
	return 1.0

# ---------------------------------------------------------------------------------- moths -------
func _update_swarm(delta: float) -> void:
	var e: CharacterBody3D = g.enemy
	var p: Vector3 = g.player.global_position
	var to := Vector3(p.x - e.global_position.x, 0.0, p.z - e.global_position.z)
	var d := to.length()
	# Flutter: each moth orbits the swarm centre with its own phase.
	for i in range(moths.size()):
		var m: Node3D = moths[i]
		var ph: float = m.get_meta("phase") + t * (2.0 + float(i % 3) * 0.6)
		m.position = Vector3(cos(ph) * 0.8, 0.6 + sin(ph * 1.7) * 0.35, sin(ph) * 0.8)
		m.rotation.y = -ph
		for w in m.get_children():
			if w.has_meta("side"):
				(w as Node3D).rotation.z = float(w.get_meta("side")) * sin(t * 30.0 + float(i)) * 0.9
	cooldown -= delta
	match state:
		"idle":
			var want := to.normalized() * (3.2 if d > 2.2 else -1.0) if d > 0.01 else Vector3.ZERO
			e.velocity = Vector3(want.x, -0.5, want.z)
			e.move_and_slide()
			glow_mat.emission_energy_multiplier = 1.2
			if d < 3.4 and cooldown <= 0.0:
				state = "tell"
				t = 0.0
				tele.global_position = Vector3(e.global_position.x, e.global_position.y - ENEMY_HALF + 0.03, e.global_position.z)
				tele.visible = true
		"tell":
			e.velocity = Vector3.ZERO
			glow_mat.emission_energy_multiplier = 1.2 + t * 6.0
			g.fx3d.set_telegraph(tele, true, clampf(t / 0.9, 0.0, 1.0))
			if t >= 0.9:
				state = "burst"
				t = 0.0
				tele.visible = false
				g._fx_spawn("slam", g._feet(e), g._feet(e))
				var dp: float = (p - e.global_position).length()
				if dp < 2.9:
					g.boss_blow(10.0, to.normalized(), {"unblockable": true, "heavy": false})
					GameState.add_corruption(1.0)
		"burst":
			glow_mat.emission_energy_multiplier = maxf(1.2, 6.0 - t * 8.0)
			if t > 0.8:
				state = "idle"
				cooldown = 2.2

# ---------------------------------------------------------------------------------- stag --------
func _update_stag(delta: float) -> void:
	var e: CharacterBody3D = g.enemy
	var p: Vector3 = g.player.global_position
	var to := Vector3(p.x - e.global_position.x, 0.0, p.z - e.global_position.z)
	var d := to.length()
	cooldown -= delta
	match state:
		"idle":
			# Circle at a wary distance, then lower the antlers.
			var tangent := Vector3(-to.z, 0.0, to.x).normalized()
			var radial := to.normalized() * (d - 9.0) * 0.4
			var v := tangent * 2.6 + radial
			e.velocity = Vector3(v.x, -0.5, v.z)
			e.move_and_slide()
			_face(to)
			CharacterModel.play(model, "Walk")
			if cooldown <= 0.0 and d < 18.0:
				state = "tell"
				t = 0.0
				dir = to.normalized()
				tele.visible = true
				CharacterModel.play(model, "Attack", true, 0.1)
				g.show_toast("The stag lowers its antlers.", Color("#ffd0a0"), 1.6)
		"tell":
			e.velocity = Vector3.ZERO
			if t < 0.5:
				dir = dir.slerp(to.normalized(), 1.0 - exp(-delta * 6.0)).normalized()
			_face(dir)
			_place_tele(e)
			g.fx3d.set_telegraph(tele, true, clampf(t / 1.0, 0.0, 1.0))
			if t >= 1.0:
				state = "charge"
				t = 0.0
				charge_from = e.global_position
				tele.visible = false
				CharacterModel.play(model, "Charge")
		"charge":
			e.velocity = Vector3(dir.x * 14.0, -0.5, dir.z * 14.0)
			e.move_and_slide()
			if Vector3(p.x - e.global_position.x, 0.0, p.z - e.global_position.z).length() < 1.6:
				g.boss_blow(22.0, dir, {"unblockable": true, "heavy": true})
			var hit_trunk := false
			for i in e.get_slide_collision_count():
				var c := e.get_slide_collision(i)
				var col := c.get_collider() as Node
				if col != null and String(col.name).begins_with("Trunks_") and absf(c.get_normal().y) < 0.5:
					hit_trunk = true
			if hit_trunk:
				state = "stuck"
				t = 0.0
				g.cam_shake = maxf(g.cam_shake, 0.6)
				g.play_rumble()
				CharacterModel.play(model, "Stuck")
				g.show_toast("Its antlers catch in the trunk!", Color("#fff0a0"), 2.0)
			elif t > 1.4 or e.global_position.distance_to(charge_from) > 18.0:
				state = "skid"
				t = 0.0
		"stuck":
			e.velocity = Vector3.ZERO
			if t > 2.6:
				state = "idle"
				cooldown = 1.6
		"skid":
			e.velocity = Vector3(dir.x * 14.0 * maxf(0.0, 1.0 - t * 2.0), -0.5, dir.z * 14.0 * maxf(0.0, 1.0 - t * 2.0))
			e.move_and_slide()
			if t > 0.6:
				state = "idle"
				cooldown = 2.4
				CharacterModel.play(model, "Idle")

func _face(d: Vector3) -> void:
	if d.length() > 0.01:
		g.enemy.look_at(g.enemy.global_position + Vector3(d.x, 0.0, d.z), Vector3.UP)

func _place_tele(e: Node3D) -> void:
	var foot: float = e.global_position.y - ENEMY_HALF + 0.03
	tele.global_position = Vector3(e.global_position.x, foot, e.global_position.z) + dir * 8.0
	tele.rotation = Vector3(0.0, atan2(-dir.x, -dir.z), 0.0)
