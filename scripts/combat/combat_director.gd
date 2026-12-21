extends Node
## Squad encounters for the shared enemy framework: spawning on approach, attack tokens (only a
## couple of foes press Kael at once; the rest circle), separation, enemy projectiles and ground
## hazards, pack buffs, rewards, persistence (cleared squads stay cleared through the save flags).
## The single-enemy encounters (bosses, the older Vareth foes) are untouched and run beside this.

const Foe := preload("res://scripts/combat/foe.gd")

## Each squad: where, when it wakes, who. Positions are x/z; y comes from the ground.
const SQUADS := {
	"s_approach_vanguard": {"region": "sanctuary", "name": "THE HOLLOWED VANGUARD", "center": Vector3(3.0, 0.0, -96.0), "trigger": 18.0, "leash": 30.0,
		"foes": [["hollowed_knight", Vector2(4.0, -90.0), 180.0, {}]]},
	"s_frozen_aqueduct": {"region": "sanctuary", "name": "THE OATHBREAKER'S WATCH", "center": Vector3(78.0, 0.0, -12.0), "trigger": 20.0, "leash": 34.0,
		"foes": [["oathbreaker_sentinel", Vector2(84.0, -10.0), 90.0, {}], ["hollowed_knight", Vector2(76.0, -16.0), 90.0, {}], ["hollowed_knight", Vector2(77.0, -6.0), 90.0, {}], ["frostbound_archer", Vector2(90.0, -18.0), 90.0, {}]]},
	"s_watchtower_wraiths": {"region": "sanctuary", "name": "THE PALE WATCH", "center": Vector3(-14.0, 0.0, -62.0), "trigger": 16.0, "leash": 28.0,
		"foes": [["pale_wraith", Vector2(-12.0, -60.0), 0.0, {}], ["pale_wraith", Vector2(-18.0, -64.0), 0.0, {}], ["frostbound_archer", Vector2(-20.0, -56.0), 0.0, {}]]},
	"v_canopy_pack": {"region": "vareth", "name": "THE BLIGHTED PACK", "center": Vector3(-245.0, 0.0, -95.0), "trigger": 20.0, "leash": 34.0,
		"foes": [["blightmaw", Vector2(-252.0, -100.0), 90.0, {}], ["blightcaller", Vector2(-258.0, -92.0), 90.0, {}], ["rootbound_stalker", Vector2(-240.0, -101.0), 90.0, {"ambush": true}], ["rootbound_stalker", Vector2(-241.0, -88.0), 90.0, {"ambush": true}]]},
	"v_aqueduct_thornbound": {"region": "vareth", "name": "THE THORNBOUND", "center": Vector3(-347.0, 0.0, 22.0), "trigger": 18.0, "leash": 30.0,
		"foes": [["thornbound", Vector2(-348.0, 16.0), 0.0, {}], ["rootbound_stalker", Vector2(-340.0, 24.0), 0.0, {"ambush": true}]]},
}
const SPAWN_RANGE := 55.0
const DESPAWN_RANGE := 80.0
const MAX_MELEE_TOKENS := 2

var g
var foes: Array = []
var active: Dictionary = {}      # squad id -> {"foes": [...], "engaged": bool}
var tokens: Array = []
var projectiles: Array[Dictionary] = []
var hazards: Array[Dictionary] = []
var _sid := 0
var _check_t := 0.0

func setup(game) -> void:
	g = game
	name = "CombatDirector"

func _flag(id: String) -> String:
	return "squad." + id + ".cleared"

func _ground(x: float, z: float, near_y: float) -> float:
	if g.hf != null:
		var h: float = g.hf.height_at(x, z)
		return h
	return near_y

# ------------------------------------------------------------------------------------------------
func tick(delta: float) -> void:
	if g.player == null or not is_instance_valid(g.player):
		return
	_check_t -= delta
	if _check_t <= 0.0:
		_check_t = 0.5
		_spawn_check()
	for f in foes:
		f.update(delta)
	for i in range(foes.size() - 1, -1, -1):
		if not is_instance_valid(foes[i].body):
			foes.remove_at(i)
	_update_projectiles(delta)
	_update_hazards(delta)

func _spawn_check() -> void:
	var p: Vector3 = g.player.global_position
	for id in SQUADS:
		var sq: Dictionary = SQUADS[id]
		var c: Vector3 = sq["center"]
		var dist := Vector2(p.x - c.x, p.z - c.z).length()
		if active.has(id):
			var a: Dictionary = active[id]
			var alive := 0
			for f in a["foes"]:
				if f.state != "dead":
					alive += 1
			if alive == 0:
				_clear_squad(id)
			elif dist > DESPAWN_RANGE:
				for f in a["foes"]:
					f.free_all()
				active.erase(id)
			continue
		if GameState.has_flag(_flag(id)) or OS.get_cmdline_user_args().has("--no-squads"):
			continue
		if String(sq["region"]) == "vareth" and g.vareth == null:
			continue
		if dist < SPAWN_RANGE and absf(p.y - _ground(c.x, c.z, p.y)) < 12.0:
			spawn_squad(id)

func spawn_squad(id: String) -> void:
	var sq: Dictionary = SQUADS[id]
	var list: Array = []
	for entry in sq["foes"]:
		var xz: Vector2 = entry[1]
		var y := _ground(xz.x, xz.y, g.player.global_position.y)
		var opts: Dictionary = (entry[3] as Dictionary).duplicate()
		opts["leash"] = float(sq["leash"])
		var f = Foe.new()
		_sid += 1
		f.sid = _sid
		f.setup(g, self, String(entry[0]), Vector3(xz.x, y + 0.05, xz.y), deg_to_rad(float(entry[2])), opts)
		f.set_meta("squad", id)
		foes.append(f)
		list.append(f)
	active[id] = {"foes": list, "engaged": false}

## One foe outside any squad (test arenas, scripted moments). Grounded at x/z.
func spawn_single(type_id: String, xz: Vector2, yaw_deg: float, opts: Dictionary = {}):
	var y := _ground(xz.x, xz.y, g.player.global_position.y)
	var f = Foe.new()
	_sid += 1
	f.sid = _sid
	f.setup(g, self, type_id, Vector3(xz.x, y + 0.05, xz.y), deg_to_rad(yaw_deg), opts)
	foes.append(f)
	return f

func _clear_squad(id: String) -> void:
	var sq: Dictionary = SQUADS[id]
	active.erase(id)
	GameState.set_flag(_flag(id))
	g.show_toast(String(sq["name"]) + " IS BROKEN", Color("#ffd27a"), 3.5)
	g._sync_stats_to_state()
	g.save_now("")

func on_foe_died(f) -> void:
	release_token(f)
	g.kills += 1
	g._gain_xp(int(f.T["xp"]))
	g._add_floater(f.body.global_position + Vector3.UP * (f.height() + 0.6), "+" + str(int(f.T["xp"])) + " XP", Color("#e3b84f"), 16)
	if g.combat != null and g.combat.lock_target == f:
		g.combat.lock_target = null

func alert_all(source) -> void:
	var sid = source.get_meta("squad", "")
	for f in foes:
		if f != source and f.get_meta("squad", "") == sid:
			f.wake()
	if active.has(sid) and not bool(active[sid]["engaged"]):
		active[sid]["engaged"] = true
		g.show_title_card(String(SQUADS[sid]["name"]))

# ------------------------------------------------------------------------------------------------
# Attack tokens: at most two foes may press Kael with melee at once (one if a heavy is among them).
# ------------------------------------------------------------------------------------------------
func request_token(f) -> bool:
	if tokens.has(f):
		f.has_token = true
		return true
	for i in range(tokens.size() - 1, -1, -1):
		var t = tokens[i]
		if not is_instance_valid(t.body) or t.state in ["dead", "return", "dormant"]:
			tokens.remove_at(i)
	var cap := MAX_MELEE_TOKENS
	for t in tokens:
		if float(t.T["mass"]) >= 2.0:
			cap = 1
	if float(f.T["mass"]) >= 2.0 and tokens.size() >= 1:
		return false
	if tokens.size() >= cap:
		return false
	tokens.append(f)
	f.has_token = true
	return true

func release_token(f) -> void:
	tokens.erase(f)
	f.has_token = false

func separation(f) -> Vector3:
	var push := Vector3.ZERO
	var p: Vector3 = f.body.global_position
	for o in foes:
		if o == f or o.state == "dead" or not is_instance_valid(o.body):
			continue
		var rel: Vector3 = p - o.body.global_position
		rel.y = 0.0
		var want: float = float(f.radius()) + float(o.radius()) + 0.8
		var dist := rel.length()
		if dist < want and dist > 0.01:
			push += rel / dist * (want - dist) / want * 1.6
	return push

func has_allies(f) -> bool:
	var sid = f.get_meta("squad", "")
	for o in foes:
		if o != f and o.state != "dead" and o.get_meta("squad", "") == sid:
			return true
	return false

func empower_allies(caster) -> void:
	var sid = caster.get_meta("squad", "")
	for o in foes:
		if o != caster and o.state != "dead" and o.get_meta("squad", "") == sid:
			o.buff_t = 9.0
			g.combat.fx.burst("amber", o.body.global_position + Vector3.UP * 1.2, Vector3.UP, 1.2)
			g.combat.fx.ring(o.body.global_position, 1.6, Color(1.0, 0.7, 0.3, 0.8), 0.5)
	g._show_message("THE BLIGHTCALLER EMPOWERS ITS PACK")

# ------------------------------------------------------------------------------------------------
# Projectiles (arrows, frost bolts, corruption orbs, spectral lances). Parry reflects them.
# ------------------------------------------------------------------------------------------------
func spawn_projectile(owner, a: Dictionary, origin: Vector3, target: Vector3) -> void:
	var dir := (target - origin).normalized()
	var mi := MeshInstance3D.new()
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var kind := String(owner.type_id)
	var col := Color("#bfefff")
	if kind == "blightcaller":
		col = Color("#9cff6a")
		var s := SphereMesh.new()
		s.radius = 0.22
		s.height = 0.44
		mi.mesh = s
	elif kind == "pale_wraith":
		col = Color("#e8f6ff")
		var b := BoxMesh.new()
		b.size = Vector3(0.08, 0.08, 1.4)
		mi.mesh = b
	else:
		if bool(a.get("pierce", false)):
			col = Color("#e0faff")
		var b2 := BoxMesh.new()
		b2.size = Vector3(0.05, 0.05, 1.0)
		mi.mesh = b2
	m.albedo_color = col
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.world_root.add_child(mi)
	mi.global_position = origin
	if dir.length() > 0.01:
		mi.look_at(origin + dir, Vector3.UP if absf(dir.y) < 0.95 else Vector3.FORWARD)
	var light := OmniLight3D.new()
	light.light_color = col
	light.light_energy = 0.8
	light.omni_range = 2.5
	mi.add_child(light)
	projectiles.append({"node": mi, "pos": origin, "dir": dir, "speed": float(a.get("speed", 20.0)), "life": 2.5, "dmg": float(a.get("dmg", 10.0)) * (1.3 if owner.buff_t > 0.0 else 1.0),
		"owner": owner, "unblockable": bool(a.get("unblockable", false)), "homing": float(a.get("homing", 0.0)), "reflected": false, "kind": kind,
		"mat": "spirit" if kind == "pale_wraith" else ("amber" if kind == "blightcaller" else "frost")})

func _update_projectiles(delta: float) -> void:
	for i in range(projectiles.size() - 1, -1, -1):
		var p: Dictionary = projectiles[i]
		var node: MeshInstance3D = p["node"]
		p["life"] = float(p["life"]) - delta
		var dir: Vector3 = p["dir"]
		if float(p["homing"]) > 0.0 and not bool(p["reflected"]):
			var want: Vector3 = (g.player.global_position + Vector3.UP * 1.1 - (p["pos"] as Vector3)).normalized()
			dir = dir.slerp(want, clampf(float(p["homing"]) * delta, 0.0, 1.0)).normalized()
			p["dir"] = dir
		var from: Vector3 = p["pos"]
		var to := from + dir * float(p["speed"]) * delta
		var done := float(p["life"]) <= 0.0
		var wall: Dictionary = g.combat._los(from, to, [g.player.get_rid()])
		if not wall.is_empty():
			g.combat.fx.burst(String(p["mat"]), wall["position"], wall["normal"], 0.7)
			done = true
		if not done and not bool(p["reflected"]):
			# Closest approach to Kael this step.
			var kc: Vector3 = g.player.global_position + Vector3.UP * 1.0
			var seg := to - from
			var k := clampf((kc - from).dot(seg) / maxf(seg.length_squared(), 0.0001), 0.0, 1.0)
			if (from + seg * k).distance_to(kc) < 0.75:
				var res: String = g.combat.receive_attack(from - dir * 2.0, float(p["dmg"]), {"unblockable": bool(p["unblockable"]), "ranged": true, "name": "projectile"})
				if res == "parried":
					# Sent back along its path at the one who loosed it.
					p["reflected"] = true
					var o = p["owner"]
					var back := -dir
					if o != null and is_instance_valid(o.body) and o.state != "dead":
						back = (o.body.global_position + Vector3.UP * 1.2 - to).normalized()
					p["dir"] = back
					p["speed"] = float(p["speed"]) * 1.3
					p["life"] = 1.5
					to = from
				elif res == "dodged":
					pass
				else:
					if res == "hit" and String(p["kind"]) == "frostbound_archer":
						g.combat.fx.burst("frost", kc, -dir, 1.0)
					done = true
		if not done and bool(p["reflected"]):
			for f in foes:
				if f.state == "dead" or not is_instance_valid(f.body):
					continue
				var fc: Vector3 = f.body.global_position + Vector3.UP * minf(1.2, f.height() * 0.5)
				if fc.distance_to(to) < float(f.radius()) + 0.6:
					f.hit({"dmg": float(p["dmg"]) * 2.0, "poise": 40.0, "dir": dir, "str": "heavy", "msg": "REFLECTED", "pos": to, "knock": 3.0})
					done = true
					break
		if done:
			if is_instance_valid(node):
				node.queue_free()
			projectiles.remove_at(i)
			continue
		p["pos"] = to
		if is_instance_valid(node):
			node.global_position = to
			if dir.length() > 0.01:
				node.look_at(to + dir, Vector3.UP if absf(dir.y) < 0.95 else Vector3.FORWARD)

# ------------------------------------------------------------------------------------------------
# Ground hazards: telegraphed discs that detonate (slams, root eruptions, frost traps) or linger
# (corruption zones). Red discs are unblockable: Kael must leave them.
# ------------------------------------------------------------------------------------------------
func spawn_hazard(owner, a: Dictionary, pos: Vector3, radius: float, delay: float, linger: float) -> void:
	var red := bool(a.get("unblockable", false)) or linger > 0.0
	var disc: Node3D = null
	if delay > 0.0:
		disc = g.combat.fx.danger_disc(pos, radius, delay, red)
	hazards.append({"pos": pos, "r": radius, "t": 0.0, "delay": delay, "linger": linger, "dmg": float(a.get("dmg", 10.0)) * (1.3 if owner.buff_t > 0.0 else 1.0),
		"owner": owner, "unblockable": bool(a.get("unblockable", false)), "fired": false, "kind": String(owner.type_id), "id": String(a["id"]), "tick": 0.0, "disc": disc})

func _update_hazards(delta: float) -> void:
	for i in range(hazards.size() - 1, -1, -1):
		var h: Dictionary = hazards[i]
		h["t"] = float(h["t"]) + delta
		var pos: Vector3 = h["pos"]
		var r := float(h["r"])
		if not bool(h["fired"]) and float(h["t"]) >= float(h["delay"]):
			h["fired"] = true
			var mat := "stone"
			match String(h["kind"]):
				"thornbound", "blightmaw", "rootbound_stalker":
					mat = "wood"
				"blightcaller":
					mat = "amber"
				"frostbound_archer":
					mat = "frost"
				"pale_wraith":
					mat = "spirit"
			g.combat.fx.ring(pos, r, Color(1.0, 0.55, 0.3, 0.8) if mat != "spirit" else Color(0.8, 0.95, 1.0, 0.8), 0.35)
			g.combat.fx.burst(mat, pos + Vector3.UP * 0.3, Vector3.UP, 1.6)
			g.combat.fx.burst("dust", pos, Vector3.UP, 1.0)
			g.combat.sfx("slam" if mat in ["stone", "wood"] else "hit_spirit", pos, -2.0, 1.0 if r > 2.5 else 1.3)
			if String(h["id"]) == "eruption":
				_spawn_root_spike(pos)
			if float(h["linger"]) <= 0.0:
				var kp: Vector3 = g.player.global_position
				if Vector2(kp.x - pos.x, kp.z - pos.z).length() < r + 0.3 and absf(kp.y - 0.9 - pos.y) < 2.0:
					var res: String = g.combat.receive_attack(pos, float(h["dmg"]), {"unblockable": bool(h["unblockable"]), "heavy": true, "name": "hazard"})
					if res == "hit":
						var away := Vector3(kp.x - pos.x, 0.0, kp.z - pos.z)
						g.push_vel += (away.normalized() if away.length() > 0.1 else Vector3.FORWARD) * 6.0
				if r > 3.0:
					g.combat.cam_kick += Vector3.DOWN * 0.08
		if bool(h["fired"]) and float(h["linger"]) > 0.0:
			# Corruption zone: a slow sting and a little corruption while Kael stands in it.
			h["tick"] = float(h["tick"]) - delta
			var kp2: Vector3 = g.player.global_position
			if float(h["tick"]) <= 0.0 and Vector2(kp2.x - pos.x, kp2.z - pos.z).length() < r:
				h["tick"] = 0.6
				g.hazard_damage(float(h["dmg"]), "The blight bites.", 0.6)
			if fmod(float(h["t"]), 0.4) < delta:
				g.combat.fx.burst("amber", pos + Vector3(randf_range(-r, r) * 0.6, 0.2, randf_range(-r, r) * 0.6), Vector3.UP, 0.5)
			if not is_instance_valid(h.get("zone")):
				h["zone"] = g.combat.fx.danger_disc(pos, r, float(h["linger"]), true)
		if float(h["t"]) >= float(h["delay"]) + maxf(float(h["linger"]), 0.05):
			hazards.remove_at(i)

func _spawn_root_spike(pos: Vector3) -> void:
	# A cluster of root spears bursts up, then sinks back (visual only; the hit is the disc).
	var root := Node3D.new()
	g.world_root.add_child(root)
	root.global_position = pos
	var bark := StandardMaterial3D.new()
	bark.albedo_color = Color("#3a2c1e")
	bark.roughness = 0.95
	for k in range(5):
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = randf_range(0.12, 0.22)
		c.height = randf_range(1.2, 2.2)
		c.radial_segments = 5
		var mi := MeshInstance3D.new()
		mi.mesh = c
		mi.material_override = bark
		mi.position = Vector3(randf_range(-0.6, 0.6), c.height * 0.4, randf_range(-0.6, 0.6))
		mi.rotation = Vector3(randf_range(-0.4, 0.4), 0.0, randf_range(-0.4, 0.4))
		root.add_child(mi)
	var tw := root.create_tween()
	root.scale = Vector3(1.0, 0.05, 1.0)
	tw.tween_property(root, "scale", Vector3.ONE, 0.08)
	tw.tween_interval(0.7)
	tw.tween_property(root, "scale", Vector3(1.0, 0.05, 1.0), 0.4)
	tw.tween_callback(root.queue_free)

func clear_all() -> void:
	for f in foes:
		f.free_all()
	foes.clear()
	active.clear()
	tokens.clear()
	for p in projectiles:
		if is_instance_valid(p["node"]):
			(p["node"] as Node).queue_free()
	projectiles.clear()
	hazards.clear()
