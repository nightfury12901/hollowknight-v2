extends Node3D
## The burning of Hearth. The soldiers come at dusk; the first blow is the player's. After that nine houses burn, each at its own pace,
## and there is time for about five. Nothing on the screen counts: who is missing is found out later, by who is not there.
##
## Ways to get people out: cut a fallen beam, hold a door, carry a child, shoulder a burning cart, open the cistern on the west street.

const CharacterModel := preload("res://scripts/world/sanctuary/character_model.gd")
const SAFE := Vector2(0, 236)            # the bridgehead, where Bexa is shouting
var r
var g
var a
var t                                     # the town (emberfall.gd)
var state := "none"                       # none, dusk, fire, boy, over
var clock := 0.0
var fires := {}                           # house id -> {"end", "k", "flames", "done", "cry"}
var runners: Array = []
var carrying := {}
var soldiers: Array = []
var props := {}
var smoke: Array = []
var glow: DirectionalLight3D
var boy: Node3D
var _cry_t := 4.0
var _hold := 0.0
var _burn := 0.0

## seconds until the roof comes in, who is inside, and what stands in the way
const CASES := {
	"weaver": [16.0, [], ""],
	"mill": [75.0, ["vh_wood", "vh_weaver_c"], "beam"],
	"cards": [105.0, ["ash_elder"], "beam"],
	"runa": [150.0, ["runa"], "door"],
	"well": [120.0, ["vh_sweep", "vh_sweep_b"], "street"],
	"inn": [165.0, ["vh_child_b"], "child"],
	"baker": [135.0, ["vh_weaver"], "door"],
	"healer": [95.0, ["vh_weaver_b", "vh_wood_c"], "cart"],
	"bexa": [190.0, [], ""],
}
const CRIES := {"mill": "“The beam's down! We can't lift it! Is somebody there?”", "cards": "“Never mind me. Do the others. ...Is there time for the others?”", "runa": "“Tam? TAM! I can't see him, I can't find him—”",
	"well": "“The street's alight! We can't get past the street!”", "inn": "“Mama said stay under the stairs. I'm staying. I'm staying.”", "baker": "“The door's hot. The door's so hot.”", "healer": "“There's a cart against the door. Push it. PUSH it!”"}

func setup(region, game, art, town) -> void:
	r = region
	g = game
	a = art
	t = town
	# what the evening needs: a bed, and later the things in the way
	r.interact(self, t.door("inn") + Vector3(0, 0.1, 0), "Sleep at", "the inn until the road is safe", func(_gm): evening(), {"id": "hearth:sleep", "radius": 2.8,
		"condition": func(): return state == "none" and not GameState.has_flag("hearth.night"),
		"blocked": func(): return "" if GameState.has_flag("npc.bexa.mended") else "It is still light, and somebody by the anvil is staring at your sword."})
	_soldiers_stand()

func _soldiers_stand() -> void: pass

func refresh() -> void:
	if GameState.has_flag("hearth.burned"):
		state = "over"
		_clear()
	elif GameState.has_flag("hearth.night") and state == "none":
		GameState.set_flag("hearth.night", false)     # it was left in the middle: the evening comes again
		t.folk.refresh()

func evening() -> void:
	g.motion_lock = true
	g.fade_transition(func():
		GameState.set_flag("hearth.night")
		state = "dusk"
		clock = 0.0
		t.folk.refresh()
		for p in t.folk.people:
			t.folk._gate(p)
		g._place_player(r.on(-37, 199, 1.0), deg_to_rad(250.0))
		_line()
		g.motion_lock = false, 1.4)

# ------------------------------------------------------------------ the line of soldiers
func _line() -> void:
	for e in [[-24, 169, 0.0], [-19, 170, -14.0], [-29, 170, 14.0], [-14, 172, -30.0]]:
		var f = g.combat_dir.spawn_single("ash_soldier", Vector2(e[0], e[1] + r.Z0), 180.0 + e[2], {"leash": 60.0})
		f.state = "dormant"
		f.T = f.T.duplicate()
		f.T["aggro"] = 0.0
		f.set_meta("hearth", true)
		soldiers.append(f)
	for e in [["vh_wood_b", -21, 160, 0.0], ["vh_weaver", -26, 158, 20.0], ["vh_child", -24.5, 157, 0.0]]:
		_body(e[0], r.on(e[1], e[2]), 0.0, "Idle")
	var s = g.story
	if s != null and s.has_method("talk"):
		s.talk("hearth_line", [["", "They have covered their faces. One of them is carrying a woman's bundle for her. Nobody is shouting."],
			["A SOLDIER", "Go back to bed, sir. It's only the marked houses."], ["A SOLDIER", "We'd like to do this quietly. It's kinder quiet."],
			["VOICE", "You could stand aside. People do."], ["KAEL", "No."]], 1.2)
	g.show_toast("The first blow is yours, or nobody's.", Color("#ffb08a"), 6.0)

func _body(kind: String, p: Vector3, yaw: float, clip: String) -> Node3D:
	var n: Node3D = a.holder(self, "", p, yaw)
	var m := CharacterModel.spawn(n, kind, Vector3.ZERO, 1.0)
	if m != null:
		CharacterModel.lend(m, ["FxTerror", "FxCry"], true)
		CharacterModel.play(m, clip)
	n.set_meta("model", m)
	runners.append({"node": n, "to": [], "clip": clip, "kind": kind})
	return n

# ------------------------------------------------------------------ fire
func ignite() -> void:
	if state == "fire":
		return
	state = "fire"
	clock = 0.0
	for f in soldiers:
		f.T["aggro"] = 30.0
		f.wake()
	for q in runners:
		_run(q, [Vector2(-10, 176), Vector2(-6, 210), Vector2(0, 219), SAFE])
	for id in CASES:
		var c: Array = CASES[id]
		fires[id] = {"end": float(c[0]), "k": 0.0, "flames": [], "done": (c[1] as Array).is_empty(), "way": c[2], "fell": false}
		var h: Dictionary = t.houses[id]
		var b := Basis(Vector3.UP, deg_to_rad(t.HOUSES[id][2]))
		for q in [Vector3(-2.6, 2.6, -4.3), Vector3(2.4, 3.6, -4.2), Vector3(0.4, 7.0, -1.0), Vector3(-3.6, 3.6, 1.6), Vector3(3.8, 4.4, 1.6), Vector3(-1.8, 5.8, -2.6), Vector3(1.9, 5.9, 0.8)]:
			var f: Node3D = a.fire(self, h["at"] + b * q, 0.05)
			fires[id]["flames"].append(f)
		var li: OmniLight3D = a.light(self, h["door"] + Vector3(0, 3.6, 0), Color("#ff7a2c"), 0.0, 15.0, 90.0)
		fires[id]["light"] = li
		_obstacle(id)
	glow = DirectionalLight3D.new()
	glow.rotation_degrees = Vector3(-60, 200, 0)
	glow.light_color = Color("#ff6a28")
	glow.light_energy = 0.0
	add_child(glow)
	r.looks["Emberfall Valley"] = {"ambient": Color("#5c5058"), "energy": 1.0, "fog": Color("#4a2c22"), "sun": Color("#ff9a62"), "sun_energy": 1.0, "density": 0.006}
	for e in [[-40, 176], [-10, 158], [4, 200], [-55, 200], [-24, 200]]:
		var m: MeshInstance3D = r.kit.mist_sheet(self, r.on(e[0], e[1], 5.0), Vector2(34, 26), 0.20, Color("#3a2622"))
		smoke.append(m)
	# Bexa, at the only way out that is not on fire
	var bx: Node3D = _body("bexa", r.on(-3, 233), 10.0, "Talk")
	bx.name = "BexaCalls"
	g.show_title_card("HEARTH", 2.0)
	g.play_rumble()
	if g.story != null:
		g.story.talk("hearth_fire", [["BEXA", "HERE! Over the bridge! This way, all of you, THIS WAY!"], ["VOICE", "Listen for them. Go to whoever you hear."]], 0.6)

func _obstacle(id: String) -> void:
	var d: Vector3 = t.houses[id]["door"]
	var yaw: float = t.HOUSES[id][2]
	var h: Node3D = a.holder(self, "Way_" + id, d, yaw)
	props[id] = h
	var use := {"id": "hearth:" + id, "radius": 3.2, "color": Color("#ffb070"), "condition": func(): return state == "fire" and fires.has(id) and not fires[id]["done"] and not fires[id]["fell"] and carrying.is_empty()}
	var who: String = t.HOUSES[id][4]
	match String(fires[id]["way"]):
		"beam":
			var bm: Node3D = a.piece(h, "beam", Vector3(0, 0.9, 0.5), 0.0, {"solid": false, "s": 0.95, "tilt": Vector3(0, 0, 24)})
			h.set_meta("part", bm)
			h.set_meta("cuts", 0)
			a.fire(h, Vector3(0.8, 1.2, 0.5), 0.35)
			r.interact(h, Vector3(0, 0.1, -0.9), "Cut through", "the beam at " + who, func(_gm): _cut(id), use)
		"door":
			var lin: Node3D = a.slab(h, Vector3(0, 2.7, 0.35), Vector3(2.2, 0.45, 0.4), "ae_char", 6.0, false)
			h.set_meta("part", lin)
			r.interact(h, Vector3(0, 0.1, -0.7), "Hold up", "the door of " + who, func(_gm): _lift(id), use)
		"child":
			r.interact(h, Vector3(0, 0.1, -0.7), "Lift", "the child under the stairs", func(_gm): _pick(id), use)
		"cart":
			var ct: Node3D = a.piece(h, "cart", Vector3(0, 0, -0.6), 90.0, {"solid": false})
			h.set_meta("part", ct)
			a.fire(ct, Vector3(0, 1.0, 0), 0.6)
			r.interact(h, Vector3(2.8, 0.1, -1.2), "Put a shoulder to", "the burning cart", func(_gm): _push(id), use)
		"street":
			var wall: Node3D = a.holder(self, "StreetFire")
			for z in [181.5, 184.0, 186.5, 189.0, 191.5, 194.0]:
				a.fire(wall, r.on(-52 + 0.6 * sin(z * 3.0), z), 1.5)
			a.light(wall, r.on(-52, 187, 1.6), Color("#ff7a2c"), 2.6, 14.0)
			props["street"] = wall
			var use2 := use.duplicate()
			use2["id"] = "hearth:cistern"
			var lv: Node3D = a.lever(self, r.on(-29.2, 178.4, 0.35), 120.0, "Open", "the cistern onto the west street", func(_gm): _flood(), use2)
			props["lever"] = lv
			r.interact(h, Vector3(0, 0.1, -0.7), "Bring out", "the people at " + who, func(_gm): _out(id), use)

func _cut(id: String) -> void:
	var h: Node3D = props[id]
	h.set_meta("cuts", int(h.get_meta("cuts")) + 1)
	g._trigger_kael_action("heavy", 0.7)
	g.combat.sfx("hit_wood", h.global_position, 0.0, 0.9)
	g.combat.fx.burst("wood", h.global_position + Vector3.UP * 1.2, Vector3.UP, 1.4)
	g.cam_shake = maxf(g.cam_shake, 0.25)
	if int(h.get_meta("cuts")) >= 3:
		var bm: Node3D = h.get_meta("part")
		create_tween().tween_property(bm, "position:y", 0.05, 0.25)
		_out(id)

func _lift(id: String) -> void:
	g.motion_lock = true
	g._place_player(props[id].to_global(Vector3(0, 0.95, -0.35)), deg_to_rad(t.HOUSES[id][2] + 180.0))
	if g.kael_model != null:
		g.kael_model.act("Push_Loop")
	_hold = 3.4
	_burn = 0.0
	_out(id, 0.8)
	get_tree().create_timer(3.4).timeout.connect(func():
		g.motion_lock = false
		if g.kael_model != null:
			g.kael_model.act("")
		var lin: Node3D = props[id].get_meta("part")
		create_tween().tween_property(lin, "position:y", 0.2, 0.3)
		g.play_rumble())

func _push(id: String) -> void:
	var ct: Node3D = props[id].get_meta("part")
	g.motion_lock = true
	if g.kael_model != null:
		g.kael_model.act("Push_Loop")
	var tw := create_tween()
	tw.tween_property(ct, "position:x", -4.6, 2.2).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func():
		g.motion_lock = false
		if g.kael_model != null:
			g.kael_model.act("")
		_out(id))

func _flood() -> void:
	if not is_instance_valid(props.get("street")):
		return
	g.play_rumble()
	fires["well"]["end"] = float(fires["well"]["end"]) + 35.0
	fires["runa"]["end"] = float(fires["runa"]["end"]) + 20.0
	create_tween().tween_property(t.water, "position:y", t.water.position.y - 0.8, 3.0)
	var st: MeshInstance3D = a.sheet(self, r.on(-44, 186, 0.06), Vector2(26, 9), "tide", {"shallow": Color("#7a6a60"), "clear": 0.4, "sky": Color("#8a6048"), "high": Color("#2e2624"), "cloud": Color("#54443c"), "deep": Color("#17110f")})
	st.scale = Vector3(0.05, 1, 1)
	create_tween().tween_property(st, "scale:x", 1.0, 2.2)
	get_tree().create_timer(2.0).timeout.connect(func():
		if is_instance_valid(props.get("street")):
			g.combat.sfx("silence", r.on(-52, 187), 0.0)
			props["street"].queue_free()
			props.erase("street"))

func _pick(id: String) -> void:
	fires[id]["done"] = true
	_carry("vh_child_b", id)
	if g.story != null:
		g.story.talk("hearth_child", [["A CHILD", "Is it morning?"], ["KAEL", "Nearly. Shut your eyes."]], 0.2, true)

func _carry(kind: String, id: String) -> void:
	var n: Node3D = a.holder(g.kael_visual, "Carried", Vector3(0.10, 0.84, -0.36), 78.0)      # across his arms
	n.rotation_degrees.z = 14.0
	var m := CharacterModel.spawn(n, kind, Vector3.ZERO, 0.92)
	if m != null:
		CharacterModel.play(m, "Sit")
	carrying = {"id": id, "node": n}
	if g.kael_model != null:
		g.kael_model.bears = true
	g.combat_locked = true
	g.show_toast("You cannot fight with your arms full. The bridge.", Color("#ffd2a0"), 4.0)

func _drop() -> void:
	var id: String = carrying["id"]
	(carrying["node"] as Node3D).queue_free()
	carrying = {}
	if g.kael_model != null:
		g.kael_model.bears = false
	g.combat_locked = false
	if id == "tam":
		_end()
		return
	GameState.set_flag("hearth.saved." + id)
	var b := _body("vh_child_b", r.on(3.0, 236), 200.0, "Idle")
	b.name = "Saved"

func _out(id: String, wait := 0.0) -> void:
	fires[id]["done"] = true
	GameState.set_flag("hearth.saved." + id)
	var kinds: Array = CASES[id][1]
	for i in kinds.size():
		get_tree().create_timer(wait + 0.7 * i + 0.1).timeout.connect(func():
			var n := _body(kinds[i], t.houses[id]["door"] + Vector3(0, 0, 0), t.HOUSES[id][2], "Walk")
			_run(runners[-1], ([Vector2(-44, 188)] if id == "well" else []) + [Vector2(-16, 194), Vector2(-6, 210), Vector2(0, 219), SAFE + Vector2(randf_range(-6, 6), randf_range(0, 7))]))

func _run(q: Dictionary, to: Array) -> void:
	q["to"] = to.duplicate()

# ------------------------------------------------------------------ every frame
func tick(delta: float) -> void:
	if state in ["none", "over"]:
		return
	var p: Vector3 = g.player.global_position
	clock += delta
	if state == "dusk":
		for f in soldiers:
			if is_instance_valid(f.body) and f.hp < f.max_hp or f.state in ["tell", "active", "chase", "engage"]:
				ignite()
				break
	for q in runners:
		_move(q, delta)
	if not carrying.is_empty() and g.kael_model != null and g.kael_model.bone.has("spine_03"):      # held to his chest, however he leans
		var km = g.kael_model
		var chest: Vector3 = km.sk.global_transform * km.sk.get_bone_global_pose(int(km.bone["spine_03"])).origin
		(carrying["node"] as Node3D).global_position = chest + (g.kael_visual as Node3D).global_basis.orthonormalized() * Vector3(0.10, -0.46, -0.36)
	if not carrying.is_empty() and Vector2(p.x - SAFE.x, p.z - r.Z0 - SAFE.y).length() < 9.0:
		_drop()
		return
	if state == "fire":
		_tick_fire(delta, p)
	if state == "boy" and is_instance_valid(boy) and carrying.is_empty():
		var to := Vector3(-34, 0, 178 + r.Z0) - boy.global_position
		to.y = 0.0
		if to.length() > 0.4:
			boy.global_position += to.normalized() * delta * 0.9
			boy.global_position.y = r.terrain.height_at(boy.global_position.x, boy.global_position.z)
			boy.rotation.y = atan2(-to.x, -to.z)

func _move(q: Dictionary, delta: float) -> void:
	var n: Node3D = q["node"]
	if not is_instance_valid(n) or (q["to"] as Array).is_empty():
		return
	var w: Vector2 = q["to"][0]
	var d := Vector2(w.x - n.global_position.x, w.y + r.Z0 - n.global_position.z)
	if d.length() < 0.6:
		(q["to"] as Array).pop_front()
		if (q["to"] as Array).is_empty():
			var how: String = ["FxTerror", "FxCry", "Idle"][absi(hash(n.get_instance_id())) % 3]
			CharacterModel.play(n.get_meta("model"), how if CharacterModel.has(n.get_meta("model"), how) else "Idle", false, 0.35)
		return
	d = d.normalized()
	n.global_position += Vector3(d.x, 0, d.y) * delta * 3.4
	n.global_position.y = _floor(n.global_position)
	n.rotation.y = lerp_angle(n.rotation.y, atan2(-d.x, -d.y), delta * 8.0)
	if CharacterModel.has(n.get_meta("model"), "Run"):
		CharacterModel.play(n.get_meta("model"), "Run", false, 0.2, 1.05)
	else:
		CharacterModel.play(n.get_meta("model"), "Walk", false, 0.15, 2.4)

## What is really underfoot: the paving and the ramp stand higher than the bare land.
func _floor(p: Vector3) -> float:
	var h: float = r.terrain.height_at(p.x, p.z)
	var q := PhysicsRayQueryParameters3D.create(Vector3(p.x, maxf(p.y, h) + 2.2, p.z), Vector3(p.x, h - 2.0, p.z), 1)
	q.exclude = [g.player.get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(q)
	return maxf(h, (hit["position"] as Vector3).y) if not hit.is_empty() and (hit["normal"] as Vector3).y > 0.5 else h

func _tick_fire(delta: float, p: Vector3) -> void:
	glow.light_energy = move_toward(glow.light_energy, 0.35, delta * 0.03)
	var standing := 0
	var waiting := 0
	var near_id := ""
	var near := 40.0
	for id in fires:
		var f: Dictionary = fires[id]
		if f["fell"]:
			continue
		standing += 1
		f["k"] = clampf(clock / float(f["end"]), 0.0, 1.0)
		var s := 0.4 + 2.9 * pow(float(f["k"]), 0.8)
		for i in (f["flames"] as Array).size():
			var fl: Node3D = f["flames"][i]
			var z := s * (0.72 + 0.09 * (i * 3 % 7)) * smoothstep(0.12 * i, 0.12 * i + 0.18, float(f["k"]) + 0.12)
			fl.scale = Vector3(z, z * 1.2, z).max(Vector3.ONE * 0.02)
		(f["light"] as OmniLight3D).light_energy = (1.0 + 3.4 * float(f["k"])) * randf_range(0.86, 1.0)
		var d: float = p.distance_to(t.houses[id]["door"])
		if not f["done"]:
			waiting += 1
			if d < near and CRIES.has(id):
				near = d
				near_id = id
		if clock > float(f["end"]):
			_fall(id)
	_cry_t -= delta
	if _cry_t <= 0.0 and near_id != "":
		_cry_t = 7.0
		g.show_toast(CRIES[near_id], Color("#ffc9a0"), 4.0)
		g.combat.sfx("wood", t.houses[near_id]["door"], -2.0)
	if is_instance_valid(props.get("street")) and absf(p.x + 52) < 1.2 and p.z - r.Z0 > 180 and p.z - r.Z0 < 195:
		g.hazard_damage(9.0, "THE STREET IS BURNING")
	if waiting == 0 or standing <= 1:
		_boy()

func _fall(id: String) -> void:
	var f: Dictionary = fires[id]
	f["fell"] = true
	var h: Dictionary = t.houses[id]
	g.play_rumble()
	g.cam_shake = maxf(g.cam_shake, clampf(18.0 / maxf(8.0, g.player.global_position.distance_to(h["at"])), 0.1, 0.7))
	g.combat.fx.burst("wood", h["at"] + Vector3.UP * 4.0, Vector3.UP, 3.0)
	var n: Node3D = h["node"]
	var tw := create_tween()
	tw.tween_property(n, "position:y", -7.0, 0.9).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(n, "rotation:z", 0.0, 0.9)
	tw.tween_callback(func():
		a.gone(n, true)
		n.position.y = 0.0
		a.gone(h["shell"], false))
	for i in (f["flames"] as Array).size():
		var fl: Node3D = f["flames"][i]
		fl.position.y = h["at"].y + 0.2
		fl.position += Vector3(sin(i * 7.3 + clock) * 1.9, 0, cos(i * 4.1 + clock) * 1.9)      # a heap that burns, not a row of candles
		var big := 0.7 + 0.9 * absf(sin(i * 2.7 + 0.6))
		fl.scale = Vector3(big * 1.15, big, big * 1.15)
	(f["light"] as OmniLight3D).light_energy = 1.6
	if props.has(id) and is_instance_valid(props[id]):
		props[id].queue_free()

# ------------------------------------------------------------------ the boy who walks through it
func _boy() -> void:
	state = "boy"
	for id in fires:
		if not fires[id]["fell"]:
			_fall(id)
	for f in soldiers:
		if is_instance_valid(f.body) and f.state != "dead":
			f.free_all()
	boy = _body("vh_child", t.houses["runa"]["at"] + Vector3(1.0, 0, 0), 270.0, "Walk")
	runners.pop_back()
	if g.story != null:
		g.story.talk("hearth_boy", [["RUNA", "TAM!"], ["", "He comes out through the wall of it, walking, with nothing burned. He is smiling."], ["TAM", "You came."]], 0.6)
	r.interact(boy, Vector3(0, 0.1, -0.7), "Pick up", "Tam", func(_gm):
		boy.visible = false
		_carry("vh_child", "tam"), {"id": "hearth:tam", "radius": 3.0, "color": Color("#ffe0b0"), "condition": func(): return state == "boy" and carrying.is_empty()})

func _end() -> void:
	state = "over"
	GameState.set_flag("hearth.saved.tam")
	GameState.set_flag("hearth.burned")
	var done := func():
		_clear()
		t.refresh()
		r.refresh_from_state()
		g.set_checkpoint(r.on(-2, 236, 1.0), PI, "The bridgehead")
		g.save_now("")
	if g.story != null and g.story.has_method("scene"):
		g.story.scene("sorn_asks", done)
	else:
		done.call()

func _clear() -> void:
	for c in get_children():
		if c is Interactable and (c as Interactable).interact_id == "hearth:sleep":
			continue
		c.queue_free()
	runners.clear()
	props.clear()
	fires.clear()
	soldiers.clear()
	r.looks["Emberfall Valley"] = {"ambient": Color("#5e5354"), "energy": 0.8, "fog": Color("#5a4a46"), "sun": Color("#ffab80"), "sun_energy": 1.6, "density": 0.008, "sat": 0.8}
