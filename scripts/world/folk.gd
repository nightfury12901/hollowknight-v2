extends Node3D
## Background life. Each person walks a round of stops, and at each stop does something for a while:
## a stop is [Vector3, clip, seconds, yaw]. People far from Kael stand still and cost nothing.

const CharacterModel := preload("res://scripts/world/sanctuary/character_model.gd")
const NEAR := 80.0

var r
var g
var ground: Callable                 # (x, z) -> y, or invalid when the stops carry their own height
var people: Array[Dictionary] = []

func setup(region, game, ground_: Callable = Callable()) -> void:
	r = region
	g = game
	ground = ground_

func _at(p: Vector3) -> Vector3:
	return Vector3(p.x, ground.call(p.x, p.z), p.z) if ground.is_valid() else p

## opts: speed, dye (Color), id + title (a conversation), says + title (things they mutter), flag / not_flag, scale
func add(kind: String, stops: Array, o := {}) -> Node3D:
	var n := Node3D.new()
	n.position = _at(stops[0][0])
	n.rotation_degrees.y = float(stops[0][3]) if stops[0].size() > 3 else 0.0
	add_child(n)
	var model := CharacterModel.spawn(n, kind, Vector3.ZERO, float(o.get("scale", 1.0)))
	if model == null:
		return n
	if o.has("dye"):
		for m in model.find_children("*", "GeometryInstance3D", true, false):
			var c: Color = o["dye"]
			(m as GeometryInstance3D).set_instance_shader_parameter("dye", Vector3(c.r, c.g, c.b))
	var ap := CharacterModel.player_of(model)
	if ap != null and ap.has_animation("Idle"):
		ap.seek(fmod(people.size() * 0.73, 2.0), true)
	var e := {"node": n, "model": model, "stops": stops, "i": 0, "t": float(stops[0][2]) * fmod(0.3 + people.size() * 0.37, 1.0), "o": o, "k": 0, "ap": ap}
	people.append(e)
	var opts := {"radius": 2.6, "height": 2.2 * float(o.get("scale", 1.0)), "color": Color("#ffcf8a")}
	opts["condition"] = func() -> bool: return n.visible
	if o.has("id"):
		r.npc_models[o["id"]] = model
		r.npc_all[o["id"]] = r.npc_all.get(o["id"], []) + [model]
		opts["id"] = "npc:" + String(o["id"])
		e["reach"] = 2.6
		e["it"] = r.interact(n, Vector3(0, 0, -1.1), "Talk to", o["title"], func(gm): gm.start_dialogue(o["id"]), opts)
	elif o.has("says"):
		opts["id"] = "folk:%s:%d" % [kind, people.size()]
		opts["radius"] = 2.2
		e["reach"] = 2.2
		e["it"] = r.interact(n, Vector3(0, 0, -0.9), "Listen to", o["title"], func(gm):
			var says: Array = o["says"]
			gm.show_toast("“%s”" % says[e["k"] % says.size()], Color("#e8d6b4"), 5.0)
			e["k"] += 1, opts)
	_gate(e)
	return n

func _gate(e: Dictionary) -> void:
	var o: Dictionary = e["o"]
	e["node"].visible = (not o.has("flag") or GameState.has_flag(o["flag"])) and (not o.has("not_flag") or not GameState.has_flag(o["not_flag"]))
	if e.has("it"):
		e["it"].radius = float(e["reach"]) if e["node"].visible else 0.0

func refresh() -> void:
	for e in people:
		_gate(e)

func tick(delta: float) -> void:
	if g == null or not is_instance_valid(g.player):
		return
	var kael: Vector3 = g.player.global_position
	for e in people:
		var n: Node3D = e["node"]
		var ap: AnimationPlayer = e["ap"]
		var d := n.global_position.distance_to(kael)
		if d > 60.0:                       # people come and go only when no one is looking
			_gate(e)
		var on := n.visible and d < NEAR
		if ap != null and ap.active != on:
			ap.active = on
		if not on:
			continue
		var o: Dictionary = e["o"]
		if o.has("id") and g.get("talking_npc") == o["id"]:
			_turn(n, atan2(n.global_position.x - kael.x, n.global_position.z - kael.z), delta * 4.0)
			continue
		var stops: Array = e["stops"]
		var s: Array = stops[e["i"]]
		var to := _at(s[0]) - n.position
		var flat := Vector2(to.x, to.z)
		if flat.length() > 0.12:
			var ahead := kael - n.global_position
			if d < 1.3 and Vector2(ahead.x, ahead.z).normalized().dot(flat.normalized()) > 0.3:
				CharacterModel.play(e["model"], "Idle")         # waits for Kael to get out of the way
				continue
			var step := minf(float(o.get("speed", 1.1)) * delta, flat.length())
			var dir := flat.normalized()
			n.position += Vector3(dir.x * step, 0, dir.y * step)
			n.position.y = _at(n.position).y if ground.is_valid() else move_toward(n.position.y, s[0].y, absf(to.y) * step / flat.length())
			_turn(n, atan2(-dir.x, -dir.y), delta * 6.0)
			CharacterModel.play(e["model"], "Walk", false, 0.2, float(o.get("speed", 1.1)) / 1.15)
			continue
		if s.size() > 3:
			_turn(n, deg_to_rad(float(s[3])), delta * 4.0)
		CharacterModel.play(e["model"], s[1], false, 0.35)
		e["t"] = float(e["t"]) - delta
		if stops.size() > 1 and float(e["t"]) <= 0.0:
			e["i"] = (int(e["i"]) + 1) % stops.size()
			e["t"] = float(stops[e["i"]][2])

func _turn(n: Node3D, yaw: float, k: float) -> void:
	n.rotation.y = lerp_angle(n.rotation.y, yaw, minf(k, 1.0))
