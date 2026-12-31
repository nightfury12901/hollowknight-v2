extends "res://scripts/story/chapter.gd"
## Chapter 2: Vareth (docs/story/CHAPTER_2_VARETH.md).

const SCENES := ["bread", "canopy_woman", "wrist", "wall", "meet_monarch", "core_offer", "core_sever", "vareth_leaving"]
const HEARTH := Vector3(-320.0, 6.0, 10.0)
const GATE := Vector3(-291.0, 6.0, 1.0)
const SEAT := Vector3(-440.0, -24.0, -44.0)
const WATCH := Vector3(-297.0, 6.0, 16.0)
const RISE := Vector3(-446.0, -24.0, -17.0)

var _run := {}          # the chase: {"her", "way": [points], "u": metres along it, "len", "t"}
var _night := {}        # the watch: {"wave", "foes", "t"}
var _dark := 0.0
var _sefa

func meets() -> Array: return ["monarch"]

## Inside Hearthward's wall he has nothing to say. Nobody tells the player.
func hushes(p: Vector3) -> bool:
	return Vector2(p.x - HEARTH.x, p.z - HEARTH.z).length() < 34.0 and p.y < 40.0

func places() -> Array:
	return [
		{"id": "c2.falls", "at": Vector3(-160.0, 3.8, -7.6), "r": 9.0, "dy": 7.0, "wait": 1.6, "say": [[K, "Those swords. They're all pointing out."], [K, "They were keeping something out."], [V, "Everyone keeps something out."]]},
		{"id": "c2.met", "at": GATE, "r": 9.0, "dy": 7.0, "need": ["npc.nera.met"], "run": func(): s.scene("bread")},
		{"id": "c2.basin", "at": Vector3(-402.0, -24.0, -37.0), "r": 9.0, "dy": 9.0, "wait": 0.6, "say": [[K, "It's warm down here. Like something asleep."], [V, "Something that was asked to stay, and stayed. Be quick with it, if you can."]], "not": ["boss.monarch.defeated"]},
		{"id": "c2.leave", "at": GATE + Vector3(6, 0, 0), "r": 11.0, "dy": 8.0, "need": ["boss.monarch.choice_made", "story.c2.bread_done"], "run": func(): s.scene("vareth_leaving")},
	]

func glimpses() -> Array:
	return [
		{"id": "c2.g_falls", "at": Vector3(-182.0, 7.0, 4.0), "yaw": 100.0, "from": 34.0, "to": 12.0, "dy": 16.0, "clip": "Idle", "need": ["story.c2.falls"]},
		{"id": "c2.g_trees", "at": Vector3(-268.0, 6.0, 14.0), "yaw": 100.0, "from": 34.0, "to": 11.0, "dy": 9.0, "clip": "Idle", "need": ["story.c2.bread_done"], "say": [[K, "There's someone in the trees. He won't come in."], [V, "Perhaps nobody asked him."]]},
		{"id": "c2.g_heart", "at": Vector3(-409.0, -24.0, -40.0), "yaw": -90.0, "from": 20.0, "to": 7.0, "dy": 8.0, "clip": "Crouch_Idle_Loop", "not": ["boss.monarch.defeated"]},
	]

func flag(id: String) -> void:
	match id:
		"vareth.oath.read": s.after(0.5, _oath)
		"vareth.ama.freed":
			s.talk("c2.ama", [["AMA", "It didn't break, that root. Somebody cut it. Clean."], ["AMA", "A woman in a hood. Crying, I think. She said sorry to the tree."]], 1.5)
		"vareth.watch.lit":
			s.talk("c2.lamp", [[K, "Thirty years. And nobody came."], [V, "He lit it anyway. I always liked that about people."]], 2.0)
		"vareth.debt.resolved":
			s.talk("c2.seed", [[V, "He'll do it again, you know."], [K, "He has four children."], [V, "...Yes. That's why."]], 2.5)
		"boss.monarch.choice_made":
			if _tether != null: _tether.visible = true

var _tether: Node3D

func furnish() -> void:
	if g.vareth == null:
		return
	_cut_tree()
	g.region.record(s.props, _gy(GATE + Vector3(-6.5, 0, 6.0)), "v_king_loaves", "note", 150.0)
	# The watch, once Wren's map is home.
	s.interact(_gy(GATE + Vector3(-2.2, 0, -4.2)), "Stand the watch with", "Sefa, until morning", func(_gm): _begin_night(), {"id": "story:watch", "radius": 2.6, "color": Color("#ffcf8a"), "consumed_flag": "story.c2.watch",
		"condition": func() -> bool: return GameState.has_flag("npc.nera.map_delivered") and not s.did("c2.watch") and _night.is_empty(), "blocked": ""})
	# The old warden's ring, high in the basin wall.
	_tether = Node3D.new()
	s.props.add_child(_tether)
	_tether.visible = GameState.has_flag("boss.monarch.choice_made")
	var top: Vector3 = _rim()
	var hoop := TorusMesh.new()
	hoop.inner_radius = 0.20
	hoop.outer_radius = 0.27
	thing(_tether, hoop, Transform3D(Basis(Vector3.RIGHT, PI * 0.5), top + Vector3(1.6, 1.3, -1.2)), Color("#5d5a55"), 0.5, 0.8)
	s.interact(RISE + Vector3(3.2, 0.0, -1.4), "Reach for", "the iron ring", func(_gm): _reach(), {"id": "story:ring", "radius": 3.0, "color": Color("#b9a8d8"),
		"condition": func() -> bool: return GameState.has_flag("boss.monarch.choice_made"), "blocked": ""})

func _gy(p: Vector3) -> Vector3: return Vector3(p.x, g.vareth.terrain.height_at(p.x, p.z), p.z)
func _rim() -> Vector3: return _gy(Vector3(RISE.x + 0.6, 0, RISE.z + 17.0))

## One tree, freshly cut across the old path. One blow, and it is a blow he knows.
func _cut_tree() -> void:
	var at := _gy(Vector3(-206.0, 0, 9.0))
	var bark := StandardMaterial3D.new()
	var stump := CylinderMesh.new()
	stump.top_radius = 0.42
	stump.bottom_radius = 0.58
	stump.height = 1.2
	var wood := Color("#4b3a2b")
	thing(s.props, stump, Transform3D(Basis(Vector3.RIGHT, 0.04), at + Vector3.UP * 0.45), wood, 1.0)
	var face_ := CylinderMesh.new()
	face_.top_radius = 0.41
	face_.bottom_radius = 0.42
	face_.height = 0.03
	thing(s.props, face_, Transform3D(Basis(Vector3.BACK, 0.16), at + Vector3.UP * 1.06), Color("#d9b987"), 0.8)
	var log_ := CylinderMesh.new()
	log_.top_radius = 0.30
	log_.bottom_radius = 0.42
	log_.height = 6.4
	thing(s.props, log_, Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.BACK, PI * 0.5 - 0.04), at + Vector3(3.3, 0.36, -1.7)), wood, 1.0)
	s.interact(at + Vector3(-0.9, 0, 0.6), "Look at", "the cut", func(_gm):
		s.talk("c2.cut", [[K, "This was yesterday. The sap's still running."], [K, "One blow. High to low, off the left foot."], [K, "...That's how I'd do it."], [V, "Then somebody had a good teacher."]]), {"id": "story:cut", "radius": 2.2, "color": Color("#d9b987")})

## The shadow takes hold of the ring and pulls. This time it pulls him.
func _reach() -> void:
	if g.motion_lock:
		return
	g.motion_lock = true
	var from: Vector3 = g.player.global_position
	var to := _rim() + Vector3.UP * 0.95
	var ring := to + Vector3(1.0, 0.4, -1.2)
	g.combat.sfx("void", from, 2.0, 0.6)
	if g.kael_model != null:
		g.kael_model.play_gesture("Spell_Simple_Shoot" if g.kael_model.has_move("Spell_Simple_Shoot") else "Interact")
	var cord := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.022
	cy.bottom_radius = 0.05
	cy.height = 1.0
	cord.mesh = cy
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("#0c0a12")
	m.emission_enabled = true
	m.emission = Color("#6f52a8")
	m.emission_energy_multiplier = 0.5
	cord.material_override = m
	g.world_root.add_child(cord)
	var lay := func(a: Vector3, b: Vector3):
		var d := b - a
		if d.length() > 0.1:
			cord.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, d.normalized())) * Basis.from_scale(Vector3(1, d.length(), 1)), (a + b) * 0.5)
	var tw: Tween = g.create_tween()
	tw.tween_method(func(k: float): lay.call(from + Vector3.UP * 0.5, (from + Vector3.UP * 0.5).lerp(ring, k)), 0.0, 1.0, 0.28)
	tw.tween_callback(func():
		g.combat.sfx("chain_snap", ring, 0.0, 1.2)
		g.play_rumble())
	tw.tween_method(func(k: float):
		var p := from.lerp(to, k) + Vector3.UP * sin(k * PI) * 1.8 + Vector3(0, 0, -1.8) * sin(k * PI)
		p.y = maxf(p.y, lerpf(from.y, to.y + 0.6, minf(1.0, k * 1.35)))
		g.player.global_position = p
		g.player.velocity = Vector3.ZERO
		lay.call(p + Vector3.UP * 0.5, ring), 0.0, 1.0, 1.05).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_callback(func():
		cord.queue_free()
		g.player.global_position = to
		g.motion_lock = false
		g.combat.fx.burst("dust", to + Vector3.DOWN * 0.9, Vector3.UP, 1.2)
		s.talk("c2.reach", [[V, "There. Now nothing is out of your reach."], [K, "Nothing? There's an island up there."]], 0.8))

# ------------------------------------------------------------------------------------ the oath
func _oath() -> void:
	if s.did("c2.oath") or g.vareth == null:
		return
	var a: Vector3 = s.kael()
	var x := -350.0
	var who: Array = []
	var warden = []
	s.memory("c2.oath", {"secs": 25.0, "face": Vector3(x, a.y, a.z - 7.0), "actors": func() -> Array:
			var w = s.shade("vh_wood", s.floor_(Vector3(x, a.y, a.z - 4.2)), PI, "Fixing_Kneeling", 1.12, Color(0.95, 0.62, 0.36))
			if w != null:
				w.hold("Fixing_Kneeling", 0.4)
				w.bow(0.2)
				who.append(w)
				warden.append(w)
			var cast := ["vh_weaver", "tobin", "dov", "vh_sweep", "aune", "ketter"]
			for i in cast.size():
				var n = s.shade(cast[i], s.floor_(Vector3(x + 0.32 * (1 if i % 2 else -1), a.y, a.z - 5.3 - 1.05 * i)), PI, "Idle")
				if n != null:
					n.hold("Push_Loop", 0.1)
					who.append(n)
			return who.duplicate(),
		"lines": [[3.2, "A CITIZEN", "Only until we come back.", 3.2]],
		"cues": _going(who, a, x) + [
			[13.0, func(): _roots(warden)],
			[17.5, func():      # these two do not belong to it
				var y: float = s.floor_(Vector3(x, a.y, a.z - 4.2)).y
				for i in 2:
					var side := -0.75 + 1.5 * i
					var n = s.shade("vh_child_b" if i else "vh_child", Vector3(x + side, y, a.z - 8.5 - 1.4 * i), PI, "Walk", 1.0 if i else 1.12, Color(1.0, 0.78, 0.42) if i else Color(0.86, 0.88, 0.92))
					if n != null:
						g.story._mem["who"].append(n)
						n.walk(Vector3(x + side, y, a.z + 7.0), 5.6, "Walk")
						n.ap.speed_scale = 2.3]],      # their own legs, fast: Kael's sprint folds a child flat
		"done": func(): s.talk("", [[K, "Those children. They weren't..."], [V, "That last part isn't from here. Don't mind it."]], 0.8)})

func _going(who: Array, a: Vector3, x: float) -> Array:
	var out: Array = []
	for i in 6:
		out.append([6.6 + 0.95 * (5 - i), func():
			if i + 1 < who.size() and is_instance_valid(who[i + 1]):
				var n = who[i + 1]
				n.walk(s.floor_(Vector3(x + 0.2, a.y, n.global_position.z - 9.0)), 6.5)
				n.fade(0.0, 5.0)])
	return out

func _roots(warden: Array) -> void:
	if warden.is_empty() or not is_instance_valid(warden[0]):
		return
	var w = warden[0]
	for i in 9:      # low, thin and in no hurry: out of the floor, over his shins, to his hands
		var an := TAU * i / 9.0 + 0.2 * (i % 2)
		var root_ := Node3D.new()
		w.add_child(root_)
		var bark := Color("#1d1611")
		for q in 6:
			var u0 := q / 6.0
			var u1 := (q + 1) / 6.0
			var bend := func(u: float) -> Vector3:
				var r_ := lerpf(0.85, 0.20, u)
				return Vector3(sin(an + u * 0.8) * r_, 0.34 * sin(u * PI * 0.72) - 0.02, cos(an + u * 0.8) * r_ - 0.12 * u)
			var p0: Vector3 = bend.call(u0)
			var p1: Vector3 = bend.call(u1)
			var c_ := CylinderMesh.new()
			c_.bottom_radius = lerpf(0.034, 0.007, u0)
			c_.top_radius = lerpf(0.034, 0.007, u1)
			c_.height = p0.distance_to(p1) * 1.12
			var m := thing(root_, c_, Transform3D(Basis(Quaternion(Vector3.UP, (p1 - p0).normalized())), (p0 + p1) * 0.5), bark, 1.0)
			m.scale = Vector3.ONE * 0.001
			w.create_tween().tween_property(m, "scale", Vector3.ONE, 0.5).set_delay(0.25 * (i % 4) + 0.42 * q)

# ------------------------------------------------------------------------------------ the chase
func _canopy(): return g.vareth.location("Canopy") if g.vareth != null else null

func tick(p: Vector3) -> void:
	var cn = _canopy()
	if cn != null and _run.is_empty() and GameState.has_flag("puzzle.v_canopy.solved") and not s.did("c2.wrist") and s.quiet() and p.distance_to(cn._deck_pos(3)) < 6.8:
		if not s.scene("canopy_woman", _begin_run) and _run.is_empty():
			_begin_run()

## The way she runs: over the lit spans back down to the first deck, then out along the one that will not hold.
func _way() -> Array:
	var cn = _canopy()
	var out: Array = []
	var from: Vector3 = cn._deck_pos(3)
	for i in [2, 1, 0]:
		var to: Vector3 = cn._deck_pos(i)
		var e: Array = cn._span_ends(to, from, 3.7, 6.4 if i == 2 else 3.6)
		out.append_array([e[1], e[0]])
		var nxt: Vector3 = cn._deck_pos(i - 1) if i > 0 else Vector3(cn.FALSE_DECKS[0][0], 0, cn.FALSE_DECKS[0][1])
		out.append(_round(to, e[0], nxt, 2.9))
		from = to
	var fe := _bad_span()
	out.append(fe[0])
	return out

func _bad_span() -> Array:
	var cn = _canopy()
	return cn._span_ends(cn._deck_pos(0), Vector3(cn.FALSE_DECKS[0][0], cn.deck_y[0] + 0.6, cn.FALSE_DECKS[0][1]), 3.7, 3.3)

## Half way round the deck's trunk, on the outside of it.
func _round(c0: Vector3, a: Vector3, b: Vector3, r: float) -> Vector3:
	var m := ((a - c0).normalized() + ((b - c0) * Vector3(1, 0, 1)).normalized()) * Vector3(1, 0, 1)
	if m.length() < 0.2:
		m = (a - c0).cross(Vector3.UP)
	return c0 + m.normalized() * r

func _begin_run() -> void:
	if s.did("c2.wrist") or _canopy() == null:
		return
	var her = preload("res://scripts/story/aera.gd").new()
	g.world_root.add_child(her)
	if not her.wear():
		her.queue_free()
		return
	var way := _way()
	var l := 0.0
	for i in way.size() - 1:
		l += (way[i] as Vector3).distance_to(way[i + 1])
	_run = {"her": her, "way": way, "u": 5.0, "len": l, "t": 0.0, "v": 0.0, "look": 0.0, "said": false}
	her.at(way[0], 0.0)
	her.play("Sprint_Loop")
	s.talk("", [[V, "Kael. Her. Stop her."]], 0.0, true)

func _on_way(u: float) -> Array:
	var way: Array = _run["way"]
	for i in way.size() - 1:
		var a: Vector3 = way[i]
		var b: Vector3 = way[i + 1]
		var l := a.distance_to(b)
		if u <= l or i == way.size() - 2:
			return [a.lerp(b, clampf(u / maxf(l, 0.01), 0.0, 1.0)), (b - a).normalized()]
		u -= l
	return [way.back(), Vector3.FORWARD]

func frame(delta: float) -> void:
	_night_light(delta)
	if not _night.is_empty():
		_tick_night(delta)
	if _run.is_empty():
		return
	var her = _run["her"]
	if not is_instance_valid(her):
		_run = {}
		return
	if g.is_paused or s.c.active:
		return
	var p: Vector3 = s.kael()
	var d: float = p.distance_to(her.global_position)
	_run["t"] = float(_run["t"]) + delta
	var at_end: bool = float(_run["u"]) >= float(_run["len"]) - 0.2
	# She keeps ahead of him, and twice she stops to see whether he has fallen.
	var want := 0.0 if at_end else 6.6 if d < 9.0 else 4.6 if d < 13.0 else 0.0
	_run["v"] = move_toward(float(_run["v"]), want, delta * 14.0)
	_run["u"] = float(_run["u"]) + float(_run["v"]) * delta
	var w := _on_way(float(_run["u"]))
	her.global_position = (w[0] as Vector3) + Vector3.UP * 0.04
	if float(_run["v"]) > 0.4:
		var f: Vector3 = w[1]
		her.global_rotation.y = lerp_angle(her.global_rotation.y, atan2(-f.x, -f.z), 1.0 - exp(-delta * 10.0))
		if her.clip != "Sprint_Loop": her.play("Sprint_Loop", 0.2)
	else:
		if her.clip != "Idle": her.play("Idle", 0.25)
		her.global_rotation.y = lerp_angle(her.global_rotation.y, toward(her.global_position, p), 1.0 - exp(-delta * 5.0))
	if at_end and d < 5.0:
		her.queue_free()
		_run = {}
		s.scene("wrist")
	elif g.player_dead or d > 60.0 or p.y < (_canopy().deck_y[0] as float) - 5.0:      # he fell or went another way: she is there again when he comes back
		if s.quiet(): s.talk("", [[V, "She's gone. She'll be back up there. She always is."]], 1.0)
		her.queue_free()
		_run = {}

# ------------------------------------------------------------------------------------ the watch
func _begin_night() -> void:
	if not _night.is_empty():
		return
	_night = {"wave": 0, "t": 0.0, "foes": [], "gap": 3.0}
	g.motion_lock = true
	g.fade_transition(func() -> void:
		_dark = 1.0
		_night_light(0.0)
		var at := _gy(GATE + Vector3(3.6, 0, 0.8))
		g._place_player(at + Vector3.UP * 0.95, -PI * 0.5)
		g.motion_lock = false
		_sefa = preload("res://scripts/story/actor.gd").new()
		g.world_root.add_child(_sefa)
		if _sefa.setup("sefa"):
			_sefa.at(_gy(GATE + Vector3(6.4, 0, -2.6)), -PI * 0.5)
			_sefa.play("Sword_Block")
		_npc_sefa(false)
		g.subs.now("SEFA", "Here they come. Stay where my shield is.", 3.0), 0.9)

func _npc_sefa(on: bool) -> void:
	var h = g.vareth.location("Hearthward")
	if h != null and h.npcs.has("sefa"):
		(h.npcs["sefa"]["node"] as Node3D).visible = on

const WAVES := [[["rootbound_stalker", Vector2(-270.0, -5.0)], ["rootbound_stalker", Vector2(-269.0, 7.0)]], [["blightcaller", Vector2(-266.0, 2.0)], ["rootbound_stalker", Vector2(-271.0, 9.0)], ["thornbound", Vector2(-268.0, -4.0)]]]

func _tick_night(delta: float) -> void:
	if g.is_paused or s.c.active or not _night.has("foes"):
		return
	_night["t"] = float(_night["t"]) + delta
	if g.player_dead or s.kael().distance_to(GATE) > 60.0:      # it will come again another night
		_end_night()
		return
	if _night.has("over"):
		return
	var left := 0
	for f in _night["foes"]:
		if is_instance_valid(f.body) and f.state != "dead":
			left += 1
			if is_instance_valid(_sefa) and f.body.global_position.distance_to(_sefa.global_position) < 6.0:
				_sefa.face(f.body.global_position)
	if left > 0:
		return
	_night["gap"] = float(_night["gap"]) - delta
	if float(_night["gap"]) > 0.0:
		return
	var w := int(_night["wave"])
	if w >= WAVES.size():
		_night["over"] = true
		s.after(1.4, _after_watch)
		return
	_night["foes"] = []
	for e in WAVES[w]:
		var f = g.combat_dir.spawn_single(e[0], e[1], -90.0, {"leash": 46.0})
		if f != null:
			_night["foes"].append(f)
			f._alert()
	if w == 1:
		g.subs.now("SEFA", "Big one. Mine's the front, yours is the back.", 2.8)
	_night["wave"] = w + 1
	_night["gap"] = 2.2

func _after_watch() -> void:
	g.motion_lock = true
	g.fade_transition(func() -> void:
		g.motion_lock = false
		if is_instance_valid(_sefa): _sefa.queue_free()
		if not s.scene("wall", _ask):
			_ask(), 0.7)

func _ask() -> void:
	s.mark("c2.watch")
	g.start_dialogue("sefa_watch")

## Told by the talk itself, whatever he answered.
func morning() -> void:
	g.motion_lock = true
	g.fade_transition(func() -> void:
		g._place_player(_gy(GATE + Vector3(-3.4, 0, 1.4)) + Vector3.UP * 0.95, PI * 0.5)
		g.motion_lock = false
		_end_night()
		g.save_now(""), 1.2)

func _end_night() -> void:
	for f in _night.get("foes", []):
		if is_instance_valid(f.body) and f.state != "dead":
			f.free_all()
	_night = {}
	_dark = 0.0
	if is_instance_valid(_sefa): _sefa.queue_free()
	_npc_sefa(true)

var _night_k := 0.0
var _sky_was := -1.0
func _night_light(delta: float) -> void:
	_night_k = _dark if delta <= 0.0 else move_toward(_night_k, _dark, delta * 0.8)
	var env: Environment = g.world_env
	if env == null:
		return
	if _night_k <= 0.0:
		if _sky_was >= 0.0:
			env.background_energy_multiplier = _sky_was
			_sky_was = -1.0
		return
	if _sky_was < 0.0:
		_sky_was = env.background_energy_multiplier
	env.background_energy_multiplier = _sky_was * lerpf(1.0, 0.10, _night_k)
	env.ambient_light_energy *= lerpf(1.0, 0.42, _night_k)
	env.fog_light_energy = minf(env.fog_light_energy, lerpf(1.0, 0.12, _night_k))
	if g.moonlight != null:
		g.moonlight.light_energy *= lerpf(1.0, 0.16, _night_k)
		g.moonlight.light_color = g.moonlight.light_color.lerp(Color("#7f9fd8"), 0.8 * _night_k)

# ------------------------------------------------------------------------------------ scenes
func shots(id: String) -> Array:
	if g.vareth == null:
		return []
	match id:
		"bread": return _bread()
		"canopy_woman": return _canopy_woman()
		"wrist": return _wrist()
		"wall": return _wall()
		"meet_monarch": return _hill()
		"core_offer": return _settled(true)
		"core_sever": return _settled(false)
		"vareth_leaving": return _leaving()
	return []

func _loaf(parent: Node, half := false) -> MeshInstance3D:
	var b := SphereMesh.new()
	b.radius = 0.5
	b.height = 1.0
	var n := thing(parent, b, Transform3D(Basis.from_scale(Vector3(0.11 if half else 0.19, 0.085, 0.11))), Color("#a8743f"), 0.95)
	return n

## Her hands are full, so it is thrown to him, underarm, and he catches it. `at`: when it leaves her.
func _toss(n: Node3D, her, t: float, at: float) -> void:
	if not is_instance_valid(n) or not is_instance_valid(her):
		return
	var a: Vector3 = her.bone_at("hand_l") + ahead_of(her) * 0.10 + Vector3.UP * 0.12
	var b: Vector3 = bone("hand_l").origin + ahead_of(null) * 0.07
	var u := clampf((t - at) / 0.55, 0.0, 1.0)
	n.global_position = a.lerp(b, u) + Vector3.UP * sin(u * PI) * 0.34
	n.rotation = Vector3(u * 3.4, 0.5, 0)

func _in_hand(n: Node3D, who, hand := "hand_l") -> void:
	if not is_instance_valid(n):
		return
	var p: Vector3 = bone(hand).origin if who == null else who.bone_at(hand)
	var f: Vector3 = ahead_of(who)
	n.global_position = p + f * 0.06 + Vector3.DOWN * 0.02

func ahead_of(who) -> Vector3:
	return -(g.player as Node3D).global_basis.z if who == null else -(who as Node3D).global_basis.z

## She gives him bread and makes nothing of it. He holds it as if he has forgotten what it is for.
func _bread() -> Array:
	var k0: Vector3 = _gy(GATE + Vector3(-4.6, 0, -0.6))
	var d := Vector3(-1, 0, 0)
	var r := d.cross(Vector3.UP)
	var st := {"her": null, "mine": false}
	var loaf := Node3D.new()
	g.world_root.add_child(loaf)
	c.actors.append(loaf)
	_loaf(loaf)
	c.after.append(func():
		_npc_sefa(true)
		s.mark("c2.bread_done")
		g.player.global_position = k0 + Vector3.UP * 0.95)
	return [
		{"dur": 4.2, "fade": [0.5, 0.0], "fov": 38.0, "hand": 0.6, "blur": [9.0, 0.05],
			"start": func():
				_npc_sefa(false)
				c.put_kael(k0 - d * 3.0, atan2(-d.x, -d.z))
				c.kael("Walk_Loop", true, 0.8, 0.0, "cut")
				st["her"] = c.actor("sefa", s.floor_(k0 - d * 2.8 + r * 1.0), atan2(-d.x, -d.z), "Walk")
				if st["her"] != null: st["her"].walk(s.floor_(k0 + d * 0.5 + r * 0.95), 3.4),
			"tick": func(t: float, _k: float, dt: float):
				c.step_kael(s.floor_(k0 - d * 3.0 * (1.0 - minf(t / 3.4, 1.0))), dt)
				if t > 3.4 and g.kael_model.scene == "Walk_Loop": c.kael("Idle_Loop", true, 1.0, 0.0, "slow")
				_in_hand(loaf, st["her"], "hand_l"),
			"from": [k0 + d * 4.6 - r * 1.2 + Vector3.UP * 1.5, k0 - d * 1.0 + Vector3.UP * 1.3], "to": [k0 + d * 3.6 - r * 1.3 + Vector3.UP * 1.5, k0 + r * 0.4 + Vector3.UP * 1.35]},
		{"dur": 3.4, "fov": 30.0, "hand": 0.6, "blur": [2.6, 0.08],
			"start": func():
				g.player.rotation.y = atan2(-r.x, -r.z)
				if st["her"] != null:
					st["her"].at(s.floor_(k0 + r * 1.9), atan2(r.x, r.z))
					st["her"].play("Talk", 0.0, 0.8),
			"tick": func(t: float, _k: float, _d: float): _toss(loaf, st["her"], t, 1.3),
			"cues": [[1.25, func(): c.kael("Interact", false, 1.0)]],
			"from": [k0 + r * 0.9 + d * 2.8 + Vector3.UP * 1.35, k0 + r * 0.9 + Vector3.UP * 1.2], "to": [k0 + r * 0.9 + d * 2.6 + Vector3.UP * 1.35, k0 + r * 0.9 + Vector3.UP * 1.2]},
		{"dur": 4.4, "fov": 27.0, "hand": 0.6, "blur": [1.8, 0.10],
			"start": func(): c.kael("Idle_Loop", true),
			"lines": [[0.8, "SEFA", "You eat it.", 1.6], [2.8, K, "I know.", 1.4]],
			"tick": func(t: float, _k: float, _d: float):
				c.face({"grief": 0.35, "talk": 0.5 * smoothstep(2.8, 2.95, t) * (1.0 - smoothstep(3.3, 3.5, t))})
				_in_hand(loaf, null),
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.15, 1.0, k), 34.0, -0.08)},
		{"dur": 3.8, "fade": [0.0, 0.5], "fov": 27.0, "hand": 0.6, "blur": [2.0, 0.09],
			"start": func(): if st["her"] != null: st["her"].play("Talk", 0.4),
			"lines": [[0.5, "SEFA", "Didn't look like you knew.", 2.6]],
			"tick": func(_t: float, _k: float, _d: float): _in_hand(loaf, null),
			"look": func(_t: float, k: float) -> Array:
				var w: Vector3 = st["her"].bone_at("head") if is_instance_valid(st["her"]) else k0 + r + Vector3.UP * 1.6
				return [w - r * lerpf(1.25, 1.12, k) + d * 0.4 + Vector3.UP * 0.04, w + Vector3.UP * 0.03]},
	]

## At the far end of the span, her back to them.
func _canopy_woman() -> Array:
	var way := _way()
	var e: Vector3 = way[1]
	var dir := ((way[1] as Vector3) - (way[0] as Vector3)).normalized()
	var r := dir.cross(Vector3.UP)
	var st := {"her": null}
	return [
		{"dur": 3.4, "fov": 34.0, "hand": 0.8, "blur": [40.0, 0.03],
			"start": func():
				st["her"] = c.actor("aera", e, atan2(-dir.x, -dir.z), "Idle")
				g.player.rotation.y = atan2(-dir.x, -dir.z)
				c.kael("Idle_Loop"),
			"from": [(way[0] as Vector3) - dir * 1.0 + r * 0.8 + Vector3.UP * 1.7, e + Vector3.UP * 1.3], "to": [(way[0] as Vector3) + dir * 1.0 + r * 0.6 + Vector3.UP * 1.6, e + Vector3.UP * 1.35]},
		{"dur": 2.8, "fov": 26.0, "hand": 0.7, "blur": [3.0, 0.08],
			"lines": [[0.8, V, "Kael.", 1.2]],
			"cues": [[1.3, func(): if st["her"] != null: st["her"].turn(atan2(dir.x, dir.z) + 0.7, 0.6)]],
			"from": [e - dir * 2.5 - r * 0.5 + Vector3.UP * 1.6, e + Vector3.UP * 1.45], "to": [e - dir * 2.2 - r * 0.45 + Vector3.UP * 1.6, e + Vector3.UP * 1.45]},
	]

## The plank that was never going to hold him. A hand.
func _wrist() -> Array:
	var cn = _canopy()
	var fe := _bad_span()
	var a: Vector3 = fe[0]
	var dir := (((fe[1] as Vector3) - a) * Vector3(1, 0, 1)).normalized()
	var r := dir.cross(Vector3.UP)
	var deck: Vector3 = cn._deck_pos(0)
	var span: Node3D = cn.false_spans[0][0]
	var rest: Vector3 = cn.false_spans[0][1]
	var edge := a - dir * 0.35
	var safe: Vector3 = s.floor_(a - dir * 1.5, 1.2)
	var st := {"her": null, "fall": 0.0}
	c.after.append(func():
		if is_instance_valid(span):
			span.rotation = rest
			_cut_span()
		s.mark("c2.wrist")
		g._place_player(safe + Vector3.UP * 0.95, atan2(-dir.x, -dir.z)))
	var grip := func():      # his wrist is where her hand is
		var h = st["her"]
		if not is_instance_valid(h):
			return
		var want: Vector3 = h.bone_at("hand_r") + Vector3.DOWN * 0.07
		g.player.global_position += (want - bone("hand_r").origin)
	return [
		{"dur": 1.7, "fov": 50.0, "hand": 1.2,
			"start": func():
				c.put_kael(a - dir * 1.4, atan2(-dir.x, -dir.z))
				c.kael("Sprint_Loop", true, 1.0, 0.0, "cut"),
			"tick": func(t: float, _k: float, dt: float):
				if t < 0.75:
					g.player.global_position += dir * dt * 5.0
				else:
					if g.kael_model.scene != "Jump_Loop": c.kael("Jump_Loop" if g.kael_model.has_move("Jump_Loop") else "Hit_Knockback", true)
					st["fall"] = float(st["fall"]) + dt * 9.8
					g.player.global_position += (dir * 1.6 + Vector3.DOWN * float(st["fall"])) * dt
				if is_instance_valid(span): span.rotation.x = rest.x + 1.25 * smoothstep(0.55, 1.0, t),
			"cues": [[0.6, func(): c.sound("root_creak", a, 4.0, 1.3)], [0.7, func(): g.combat.fx.burst("dust", a + dir * 2.0, Vector3.DOWN, 2.0)]],
			"from": [a - dir * 3.4 + r * 1.9 + Vector3.UP * 2.0, a + dir * 2.0 + Vector3.UP * 0.4], "to": [a - dir * 2.8 + r * 1.7 + Vector3.UP * 2.1, a + dir * 2.4 + Vector3.DOWN * 1.2]},
		{"dur": 2.2, "fov": 26.0, "hand": 1.4, "blur": [1.6, 0.08],
			"start": func():
				st["her"] = c.actor("aera", edge, atan2(-dir.x, -dir.z), "Fixing_Kneeling")
				if st["her"] != null:
					st["her"].hold("PickUp_Table", 0.42)
					st["her"].bow(1.0)
				c.kael("Jump_Loop" if g.kael_model.has_move("Jump_Loop") else "Idle_Loop", true, 0.35, 0.0, "cut")
				g.kael_model.scene_fix = _hang
				g.player.rotation.y = atan2(dir.x, dir.z)
				grip.call()
				c.sound("grab", edge, 2.0, 1.0)
				g.cam_shake = 0.5,
			"tick": func(_t: float, _k: float, _d: float): grip.call(),
			"look": func(_t: float, k: float) -> Array:
				var w: Vector3 = bone("hand_r").origin
				return [w + r * lerpf(1.0, 0.9, k) + dir * 0.35 + Vector3.UP * 0.12, w]},
		# From under him: a hood against the light, and nothing in it. She holds on one second longer than she has to.
		{"dur": 4.2, "fov": 34.0, "hand": 0.9, "blur": [6.0, 0.05], "key": 0.0,
			"tick": func(_t: float, _k: float, _d: float): grip.call(),
			"cues": [[0.6, func(): c.sound("oath_breath", edge, -4.0, 1.4)], [2.4, func(): c.sound("oath_breath", edge, -4.0, 1.35)]],
			"look": func(_t: float, k: float) -> Array:
				var w: Vector3 = st["her"].bone_at("head") if is_instance_valid(st["her"]) else edge + Vector3.UP
				return [edge + dir * lerpf(1.5, 1.35, k) + r * 0.5 + Vector3.DOWN * 0.55, w]},
		{"dur": 3.0, "fov": 44.0, "hand": 0.7,
			"start": func():
				g.kael_model.scene_fix = Callable()
				c.put_kael(safe, atan2(-dir.x, -dir.z))
				c.kael("Fixing_Kneeling", true, 0.4, 0.0, "cut")
				if is_instance_valid(span): span.rotation = rest
				if st["her"] != null:
					st["her"].bow(0.0)
					st["her"].at(fe[1], atan2(dir.x, dir.z))
					st["her"].play("Sword_Attack", 0.0, 0.9, false),
			"tick": func(t: float, _k: float, _d: float):
				if is_instance_valid(span) and t > 0.9: span.rotation.x = rest.x + 1.5 * smoothstep(0.9, 1.5, t),
			"cues": [[0.8, func():
				c.sound("chain_snap", fe[1], 0.0, 1.4)
				g.combat.fx.burst("dust", fe[1], Vector3.UP, 1.4)], [1.7, func(): if st["her"] != null:
					st["her"].play("Idle", 0.3)]],
			"from": [safe - dir * 2.0 + r * 1.1 + Vector3.UP * 1.5, (fe[1] as Vector3) + Vector3.UP * 0.3], "to": [safe - dir * 1.7 + r * 1.0 + Vector3.UP * 1.45, (fe[1] as Vector3) + Vector3.UP * 0.3]},
		{"dur": 5.0, "fov": 27.0, "hand": 0.7, "blur": [1.9, 0.10],
			"start": func():
				if st["her"] != null: st["her"].visible = false
				if is_instance_valid(span): span.visible = false
				c.kael("Idle_Loop", true, 1.0, 0.0, "cut"),
			"lines": [[0.7, K, "She could have dropped me.", 2.0], [3.0, V, "She wants you to think so.", 1.9]],
			"tick": func(t: float, _k: float, _d: float): c.face({"grief": 0.4, "talk": 0.55 * smoothstep(0.7, 0.9, t) * (1.0 - smoothstep(1.9, 2.1, t))}),
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.3, 1.1, k), 26.0, -0.03)},
	]

## His right arm is straight up and carries all of him.
func _hang(m) -> void:
	var at_ := func(n: String) -> Vector3: return m.sk.get_bone_global_pose(int(m.bone[n])).origin
	for e in [["upperarm_r", "lowerarm_r"], ["lowerarm_r", "hand_r"]]:
		var v: Vector3 = (at_.call(e[1]) - at_.call(e[0])).normalized()
		m._turn_global(int(m.bone[e[0]]), Quaternion(v, Vector3(0.05, 1.0, 0.12).normalized()))
	m._turn_global(int(m.bone["neck_01"]), Quaternion(Vector3.RIGHT, -0.45))      # looking up at her

func _cut_span() -> void:
	var cn = _canopy()
	if cn == null or cn.false_spans.is_empty():
		return
	var span: Node3D = cn.false_spans[0][0]
	span.visible = false
	span.process_mode = Node.PROCESS_MODE_DISABLED
	for x in span.find_children("*", "CollisionShape3D", true, false):
		(x as CollisionShape3D).set_deferred("disabled", true)

## Afterwards they sit with their legs over the edge.
func _wall() -> Array:
	var top: Vector3 = _gy(WATCH) + Vector3.UP * 9.0
	var out := Vector3(1, 0, 0)
	var on := s.floor_(top, 0.5, 6.0) as Vector3
	var edge := on      # the last of the boards on the forest's side
	for i in 16:
		var q: Vector3 = s.floor_(on + out * 0.2 * i + Vector3.UP * 0.3, 0.3, 1.0)
		if absf(q.y - on.y) > 0.25:
			break
		edge = Vector3(q.x, on.y, q.z)
	var side := Vector3(0, 0, 1)
	var a := edge - out * 0.12 - side * 0.45      # Kael
	var b := edge - out * 0.12 + side * 0.45
	var st := {"her": null}
	_dark = 1.0
	_night_light(0.0)
	var km = g.kael_model
	var seat_y := -0.47
	c.after.append(func():
		km.scene_fix = Callable()
		g._place_player(on + Vector3.UP * 0.95, -PI * 0.5))
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("#ffb468")
	lamp.light_energy = 1.4
	lamp.omni_range = 6.0
	g.world_root.add_child(lamp)
	c.actors.append(lamp)
	lamp.global_position = on - out * 1.2 + Vector3.UP * 1.5
	return [
		{"dur": 5.0, "fade": [0.8, 0.0], "fov": 40.0, "hand": 0.4,
			"start": func():
				_npc_sefa(false)
				st["her"] = c.actor("sefa", b + Vector3.UP * seat_y, -PI * 0.5, "Sit")
				sit(km)
				c.put_kael(a + Vector3.UP * seat_y, -PI * 0.5)
				c.kael("Sit", true, 1.0, 0.0, "cut"),
			"from": [edge - out * 2.3 + side * 0.9 + Vector3.UP * 1.35, edge + out * 4.0 + Vector3.UP * 0.1], "to": [edge - out * 1.7 + side * 0.6 + Vector3.UP * 1.05, edge + out * 4.0 + Vector3.UP * 0.35]},
		{"dur": 5.6, "fov": 28.0, "hand": 0.5, "blur": [2.2, 0.08],
			"lines": [[0.8, "SEFA", "When you've got what you came for. Do you leave?", 3.8]],
			"look": func(_t: float, k: float) -> Array:
				var w: Vector3 = st["her"].bone_at("head") if is_instance_valid(st["her"]) else b + Vector3.UP
				return [w + out * lerpf(1.5, 1.35, k) - side * 0.75 + Vector3.UP * 0.02, w]},
		{"dur": 3.6, "fov": 28.0, "hand": 0.5, "blur": [1.9, 0.09],
			"tick": func(_t: float, _k: float, _d: float): c.face({"grief": 0.4}),
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.35, 1.2, k), -26.0, 0.0)},
	]

## Kael has no way of sitting of his own: he borrows Sefa's.
static func sit(km) -> void:
	if km.has_move("Sit"):
		return
	var aps: Array = km.root.find_children("*", "AnimationPlayer", true, false)
	if aps.is_empty():
		return
	var ap: AnimationPlayer = aps[0]
	preload("res://scripts/combat/lent_moves.gd").lend(km.root, ap, preload("res://scripts/world/sanctuary/character_model.gd").path_of("sefa"), {"Sit": "Sit"})
	if ap.has_animation("Sit"):
		km._learn("Sit", ap.get_animation("Sit"))

## What looks like a hill.
func _hill() -> Array:
	var k0: Vector3 = s.kael()
	var d := ((SEAT - k0) * Vector3(1, 0, 1)).normalized()
	var r := d.cross(Vector3.UP)
	var grove = g.monarch_grove()
	return [
		{"dur": 4.4, "fov": 42.0, "hand": 0.4,
			"start": func():
				g.player.rotation.y = atan2(-d.x, -d.z)
				c.kael("Idle_Loop", true, 0.8),
			"from": [k0 - d * 4.6 + r * 1.6 + Vector3.UP * 0.9, SEAT + Vector3.UP * 2.2], "to": [k0 - d * 3.4 + r * 1.2 + Vector3.UP * 1.1, SEAT + Vector3.UP * 2.6]},
		{"dur": 4.6, "fov": [30.0, 25.0], "hand": 0.4, "blur": [9.0, 0.05],
			"tick": func(t: float, _k: float, _d: float):      # the hill turns its head
				if is_instance_valid(grove.sleeper) and t > 1.0:
					grove.sleeper.rotation.y = lerp_angle(PI, atan2(-(k0 - SEAT).x, -(k0 - SEAT).z), smoothstep(1.0, 3.6, t) * 0.35)
				if grove.heart != null: grove.heart.light_energy = 2.2 * smoothstep(1.4, 3.2, t) * (0.75 + 0.25 * sin(t * 5.0)),
			"cues": [[0.9, func(): c.sound("root_creak", SEAT, 4.0, 0.5)], [1.4, func():
				for i in 6: g.combat.fx.burst("dust", SEAT + Vector3(randf_range(-1.4, 1.4), randf_range(2.0, 3.6), 1.2), Vector3.DOWN, 1.6)], [2.6, func(): c.sound("monarch_effort", SEAT, 0.0, 0.5)]],
			"from": [SEAT - d * 5.4 - r * 1.2 + Vector3.UP * 1.2, SEAT + Vector3.UP * 2.9], "to": [SEAT - d * 4.9 - r * 1.0 + Vector3.UP * 1.3, SEAT + Vector3.UP * 3.0]},
		{"dur": 2.6, "fov": 27.0, "hand": 0.8, "blur": [1.9, 0.10],
			"lines": [[0.5, K, "It's pleased to see us.", 1.8]],
			"tick": func(t: float, _k: float, _d: float): c.face({"grief": 0.5, "talk": 0.5 * smoothstep(0.5, 0.7, t) * (1.0 - smoothstep(1.7, 1.9, t))}),
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.25, 1.1, k), 24.0, -0.03)},
	]

## What he chose, and the same two words after it, a little too fast.
func _settled(gave: bool) -> Array:
	var o: Vector3 = body_at
	var k0: Vector3 = s.kael()
	var d := ((o - k0) * Vector3(1, 0, 1)).normalized()
	if d.length() < 0.5:
		d = Vector3.FORWARD
	var r := d.cross(Vector3.UP)
	return [
		{"dur": 6.4, "fov": 42.0, "hand": 0.4, "ink": {} if gave else {"drain": 0.7, "corner": 0.6, "keep": 1.0},
			"start": func():
				g.player.rotation.y = atan2(-d.x, -d.z)
				c.kael("Idle_Loop", true, 0.8),
			"cues": [] if gave else [[1.6, func(): c.sound("root_creak", o, 5.0, 0.4)]],
			"from": [o - d * 11.0 + r * 3.6 + Vector3.UP * 1.2, o + Vector3.UP * 2.3], "to": [o - d * 9.6 + r * 2.8 + Vector3.UP * (1.4 if gave else 3.0), o + Vector3.UP * 2.1]},
		{"dur": 3.4, "fov": 27.0, "hand": 0.7, "blur": [2.0, 0.09],
			"start": func(): c.kael("Idle_Loop"),
			"lines": [[0.35, V, "Well done.", 1.4]],
			"tick": func(t: float, _k: float, _d: float): c.face({"grief": 0.3 + 0.4 * smoothstep(1.2, 2.4, t)}),
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.3, 1.15, k), 26.0, -0.02)},
	]

var body_at := SEAT

## The last post. Half a loaf, and he eats it without being told.
func _leaving() -> Array:
	var k0: Vector3 = _gy(GATE + Vector3(5.0, 0, 0.6))
	var d := Vector3(1, 0, 0)
	var r := d.cross(Vector3.UP)
	var st := {"her": null, "hood": null, "mine": false}
	var loaf := Node3D.new()
	g.world_root.add_child(loaf)
	c.actors.append(loaf)
	_loaf(loaf, true)
	var post: Vector3 = _gy(k0 + r * 1.9)
	c.after.append(func():
		_npc_sefa(true)
		g._place_player(_gy(k0 + d * 9.0) + Vector3.UP * 0.95, atan2(-d.x, -d.z)))
	return [
		{"dur": 4.4, "fade": [0.5, 0.0], "fov": 36.0, "hand": 0.5, "blur": [8.0, 0.05],
			"start": func():
				_npc_sefa(false)
				c.put_kael(k0, atan2(-r.x, -r.z))
				c.kael("Idle_Loop", true, 1.0, 0.0, "cut")
				st["her"] = c.actor("sefa", post, atan2(r.x, r.z), "Idle"),
			"cues": [[1.4, func(): if st["her"] != null: st["her"].play("Talk", 0.4, 0.8)], [2.35, func(): c.kael("Interact", false, 1.0)]],
			"tick": func(t: float, _k: float, _d: float): _toss(loaf, st["her"], t, 2.4),
			"from": [k0 + r * 0.9 + d * 3.6 + Vector3.UP * 1.5, k0 + r * 0.9 + Vector3.UP * 1.25], "to": [k0 + r * 0.9 + d * 3.0 + Vector3.UP * 1.45, k0 + r * 0.9 + Vector3.UP * 1.25]},
		{"dur": 3.8, "fov": 28.0, "hand": 0.6, "blur": [1.9, 0.09],
			"start": func(): c.kael("Consume", false, 0.8),
			"tick": func(t: float, _k: float, _d: float):
				_in_hand(loaf, null)
				loaf.scale = Vector3.ONE * (1.0 if t < 1.6 else 0.72)
				c.face({"talk": 0.35 * (0.5 + 0.5 * sin(t * 9.0)) * smoothstep(1.6, 1.8, t)}),
			"look": func(_t: float, k: float) -> Array: return on_face(lerpf(1.35, 1.2, k), 34.0, -0.10)},
		{"dur": 2.6, "fov": 27.0, "hand": 0.5, "blur": [2.0, 0.09],
			"start": func(): loaf.visible = false,
			"cues": [[0.8, func(): if st["her"] != null: st["her"].bow(0.4)], [1.5, func(): if st["her"] != null: st["her"].bow(0.0)]],
			"look": func(_t: float, k: float) -> Array:
				var w: Vector3 = st["her"].bone_at("head") if is_instance_valid(st["her"]) else post + Vector3.UP * 1.6
				return [w - r * lerpf(1.25, 1.15, k) + d * 0.45 + Vector3.UP * 0.06, w]},
		# He goes up the road, small.
		{"dur": 5.4, "fov": 30.0, "hand": 0.4,
			"start": func():
				c.put_kael(_gy(k0 + d * 3.0), atan2(-d.x, -d.z))
				c.kael("Walk_Loop", true, 1.0, 0.0, "cut")
				if st["her"] != null:
					st["her"].at(post, atan2(-d.x, -d.z))
					st["her"].play("Idle", 0.0)
				st["hood"] = c.actor("aera", _gy(post - d * 3.0 - r * 0.2), atan2(-d.x, -d.z), "Idle")
				if st["hood"] != null: st["hood"].visible = false,
			"tick": func(t: float, _k: float, dt: float): c.step_kael(_gy(k0 + d * (3.0 + t * 1.5)), dt),
			"from": [post - d * 2.2 - r * 0.9 + Vector3.UP * 1.65, k0 + d * 9.0 + Vector3.UP * 1.0], "to": [post - d * 2.5 - r * 1.0 + Vector3.UP * 1.7, k0 + d * 12.0 + Vector3.UP * 1.1]},
		{"dur": 3.8, "fov": 32.0, "hand": 0.6, "blur": [9.0, 0.04],
			"start": func():
				g.player.visible = false
				if st["hood"] != null: st["hood"].visible = true,
			"cues": [[1.0, func(): if st["her"] != null: st["her"].turn(atan2(d.x, d.z), 0.8)]],
			"from": [post + d * 2.6 - r * 0.9 + Vector3.UP * 1.55, post - d * 1.0 + Vector3.UP * 1.4], "to": [post + d * 2.3 - r * 0.85 + Vector3.UP * 1.55, post - d * 1.2 + Vector3.UP * 1.4]},
		{"dur": 3.4, "fov": 27.0, "hand": 0.6, "blur": [1.9, 0.09],
			"lines": [[0.7, "SEFA", "What is he to you?", 2.0]],
			"start": func(): if st["her"] != null: st["her"].play("Talk", 0.3),
			"look": func(_t: float, k: float) -> Array:
				var w: Vector3 = st["her"].bone_at("head") if is_instance_valid(st["her"]) else post + Vector3.UP * 1.6
				return [w - d * lerpf(1.4, 1.3, k) - r * 0.4, w]},
		{"dur": 1.6, "dark": 1.0, "from": [k0 + Vector3.UP * 2.0, k0 + d + Vector3.UP * 2.0], "start": func(): g.player.visible = true},
	]
