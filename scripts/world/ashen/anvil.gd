extends Node3D
## The Black Anvil: three forges on three shelves of one mountain, each lit with what the one below made.
##   The Weight     ore loaded on a scale lifts its own platform; the platform is the only way up.
##   The Flow       one stream of fire, three turning stones, and a door that only stays open while it is hot.
##   The Tempering  three bellows that die down by themselves, a hammer that does not care who is under it, and company.

const CharacterModel := preload("res://scripts/world/sanctuary/character_model.gd")
var r
var k
var g
var a

# --- one
var plat: Node3D              # the platform
var pan: Node3D
var stones: Array = []           # {"w", "node", "home", "it", "on"}
var carry := -1
var plat_y := 0.0
var braked := true
# --- two
var gate := {"a": false, "b": false, "c": false}
var turn := {}
var runs := {}                   # name -> [stream, from, to, half width, warm 0..1]
var hot_door: Node3D
var door_k := 0.0
var flow_t := 0.0
# --- three
var bellows: Array = []
var hammer: Node3D
var hammer_t := 0.0
var fight := false
var steam: Array = []
var fire_no := {}

const Y1 := 31.0
const Y2 := 37.0
const Y3 := 43.0

func lit(n: int) -> bool: return GameState.has_flag("forge.%d" % n)

func build() -> void:
	# the road's end: the gate of the forge
	a.piece(self, "gate", r.at(110, Y1, 265), 330.0, {"s": 0.40})
	for e in [[104, 268], [118, 266]]:
		a.piece(self, "brazier", r.at(e[0], Y1, e[1]))
		a.fire(self, r.at(e[0], Y1 + 1.9, e[1]), 0.9, 1.4)
	r.waystone(self, r.at(113, Y1, 271), 180.0, "The Black Anvil")
	r.record(self, r.at(106.5, Y1, 271.5), "s_anvil_rule", "stone", 150.0)
	# the hall's back wall climbs the mountain behind all three
	a.bays(self, r.at(164, Y1 - 1, 264), r.at(164, Y1 - 1, 292), ["blind", "arch", "blind", "blind", "arch"], 12.0)
	a.bays(self, r.at(164, Y2 - 1, 296), r.at(164, Y2 - 1, 320), ["arch", "blind", "blind", "arch"], 12.0)
	a.bays(self, r.at(104, Y3 - 1, 353), r.at(162, Y3 - 1, 353), ["blind", "arch", "blind", "arch", "blind", "arch", "blind", "arch", "blind"], 13.0, true)
	a.bays(self, r.at(165, Y3 - 1, 324), r.at(165, Y3 - 1, 352), ["blind", "arch", "blind", "arch"], 13.0)
	for y in [[Y1, 293.2, 102, 163, Y2], [Y2, 321.2, 102, 163, Y3]]:      # the faces between the shelves
		a.block(self, r.at((y[2] + y[3]) * 0.5, y[0] - 1.0, y[1] + 0.8), Vector3(y[3] - y[2], y[4] - y[0] + 0.95, 1.8), "ae_ashlar_dark")
	for e in [[101, 294.5, 138, 294.5, Y2], [147, 294.5, 163, 294.5, Y2], [101, 322.5, 118, 322.5, Y3], [127, 322.5, 163, 322.5, Y3], [100.5, 264, 100.5, 292, Y1], [100.5, 296, 100.5, 320, Y2], [100.5, 324, 100.5, 351, Y3]]:
		a.rail(self, r.at(e[0], e[4], e[1]), r.at(e[2], e[4], e[3]), 0.2)
	for e in [[108, Y1, 284], [160, Y1, 268], [124, Y1, 291], [104, Y2, 300], [160, Y2, 309], [140, Y2, 298], [108, Y3, 330], [160, Y3, 330], [122, Y3, 350], [148, Y3, 350]]:
		a.piece(self, "lamp", r.at(e[0], e[1], e[2]))
		a.light(self, r.at(e[0], e[1] + 3.6, e[2]), Color("#ffa05c"), 1.7, 13.0, 110.0)
	_weight()
	_flow()
	_temper()
	refresh()

func _fire_in(n: int, p: Vector3, yaw: float, s: float) -> void:
	var h: Node3D = a.holder(self, "Furnace%d" % n)
	a.piece(h, "furnace", p, yaw, {"s": s})
	var on: Node3D = a.holder(h, "Lit")
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	a.fire(on, p + b * Vector3(0, 1.0 * s, -4.4 * s), 1.7 * s)
	a.fire(on, p + b * Vector3(-0.9 * s, 0.9 * s, -4.3 * s), 1.2 * s)
	a.fire(on, p + b * Vector3(0.9 * s, 0.9 * s, -4.3 * s), 1.2 * s)
	a.light(on, p + b * Vector3(0, 2.6 * s, -6.5 * s), Color("#ff8038"), 4.2, 20.0, 160.0)
	fire_no[n] = on

# ================================================================== one: the Weight
func _weight() -> void:
	_fire_in(1, r.at(154, Y1, 280), 90.0, 0.95)
	a.piece(self, "anvil", r.at(140, Y1, 274), 25.0)
	a.piece(self, "crucible", r.at(150, Y1, 268), 180.0, {"s": 0.8})
	a.piece(self, "gantry", r.at(142.5, Y1, 289.0), 0.0, {"s": Vector3(0.92, 1.0, 1.0)})
	a.piece(self, "gear", r.at(135.4, Y1 + 9.2, 288.6), 90.0, {"solid": false, "s": 0.9})
	# the platform (x 142.5) and its pan (x 131)
	plat = a.holder(self, "Scale", r.at(142.5, Y1, 289.6))
	a.slab(plat, Vector3(0, 0.12, 0), Vector3(5.4, 0.5, 5.4), "ae_wood", 0.0, false)
	for e in [[-2.6, 0], [2.6, 0]]:
		a.slab(plat, Vector3(e[0], 0.34, e[1]), Vector3(0.3, 0.4, 5.6), "ae_dark", 0.0, false)
	for e in [[-2.4, -2.4], [2.4, -2.4], [-2.4, 2.4], [2.4, 2.4]]:
		a.slab(plat, Vector3(e[0], 5.4, e[1]), Vector3(0.12, 5.4, 0.12), "ae_dark", 0.0, false)
	var body := AnimatableBody3D.new()
	body.sync_to_physics = false
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(5.4, 0.5, 5.4)
	cs.shape = bx
	cs.position.y = -0.13
	body.add_child(cs)
	plat.add_child(body)
	pan = a.holder(self, "Pan", r.at(131, Y1 + 7.0, 289.6))
	a.disc(pan, Vector3(0, 0.0, 0), 2.1, 0.3, a.m("dark"))
	for i in 3:
		a.chain(pan, Vector3(cos(TAU * i / 3.0) * 1.9, 0, sin(TAU * i / 3.0) * 1.9), Vector3(0, 5.0, 0), 0.0, 0.16)
	a.piece(self, "gantry", r.at(131, Y1, 289.0), 0.0, {"s": Vector3(0.5, 0.98, 0.8)})
	# a half shelf in the wall at the height three stones' weight gives: the great stone lies there
	a.slab(self, r.at(148.4, Y1 + 3.0, 290.2), Vector3(6.0, 0.6, 4.6), "ae_floor")
	a.rail(self, r.at(145.8, Y1 + 3.0, 287.9), r.at(151.2, Y1 + 3.0, 287.9), 0.0)
	for e in [[1, 112.0, Y1, 286.0, 0.55], [2, 122.0, Y1, 272.0, 0.72], [3, 149.5, Y1 + 3.0, 290.4, 0.95]]:
		var h: Node3D = a.holder(self, "Ore%d" % e[0], r.at(e[1], e[2], e[3]))
		a.piece(h, ["ae_frag_a", "ae_frag_b", "ae_frag_c"][int(e[0]) - 1], Vector3.ZERO, e[1] * 9.0, {"s": 1.5 * e[4], "solid": false, "vis": 160.0})
		for i in 4:
			k.sphere(h, 0.10 * e[4], Vector3(cos(i * 1.7) * 0.42 * e[4], 0.42 * e[4] + 0.1 * (i % 2), sin(i * 1.7) * 0.4 * e[4]), a.m("ember"))
		a.light(h, Vector3(0, 0.9, 0), Color("#ff7a30"), 0.6, 3.0, 30.0)
		var i0 := stones.size()
		var it = r.interact(h, Vector3(0, 0, 0), "Lift", ["the lesser ore (one weight)", "the middle ore (two weights)", "the great ore (three weights)"][i0], func(_gm): _take(i0), {"id": "forge:ore%d" % e[0], "radius": 2.5, "color": Color("#ffb070"), "condition": func(): return carry < 0 and not lit(1)})
		stones.append({"w": int(e[0]), "node": h, "home": h.position, "it": it, "on": false})
	r.interact(self, r.at(131, Y1, 286.6), "Set down", "the ore on the scale", func(_gm): _load(), {"id": "forge:load", "radius": 3.0, "color": Color("#ffb070"), "condition": func(): return carry >= 0})
	r.interact(self, r.at(131, Y1, 286.6), "Empty", "the scale", func(_gm): _unload(), {"id": "forge:unload", "radius": 3.0, "color": Color("#ffb070"), "condition": func(): return carry < 0 and not lit(1) and weight() > 0})
	a.lever(plat, Vector3(2.0, 0.12, -1.9), 0.0, "Work", "the brake", func(_gm): _brake(), {"id": "forge:brake", "radius": 2.6})
	a.lever(self, r.at(138.4, Y1, 285.4), 0.0, "Call", "the platform down", func(_gm): _call(), {"id": "forge:call", "radius": 2.4, "condition": func(): return plat_y > 0.4})
	a.lever(self, r.at(146.4, Y2, 296.0), 180.0, "Call", "the platform up", func(_gm): _call_up(), {"id": "forge:callup", "radius": 2.4, "condition": func(): return lit(1) and plat_y < 5.0})
	# on top: the crucible that the scale has filled
	a.piece(self, "crucible", r.at(153, Y2, 299), 0.0, {"s": 0.9})
	a.lever(self, r.at(149.6, Y2, 297.4), 180.0, "Tip", "the ore into the first fire", func(_gm): _light1(), {"id": "forge:one", "radius": 2.6, "condition": func(): return not lit(1)})

func weight() -> int:
	var w := 0
	for s in stones:
		if s["on"]:
			w += int(s["w"])
	return w

func _take(i: int) -> void:
	carry = i
	var h: Node3D = stones[i]["node"]
	stones[i]["on"] = false
	h.reparent(g.kael_visual, false)
	h.transform = Transform3D(Basis.IDENTITY, Vector3(0, 0.30, 0.55))
	g.combat_locked = true
	if g.kael_model != null:
		g.kael_model.play_gesture("PickUp_Table")
	g.show_toast("Heavy as a grudge. The scale is under the chains.")

func _load() -> void:
	var s: Dictionary = stones[carry]
	var h: Node3D = s["node"]
	h.reparent(pan, false)
	h.transform = Transform3D(Basis.IDENTITY, Vector3(cos(carry * 2.1) * 0.8, 0.0, sin(carry * 2.1) * 0.8))
	s["on"] = true
	carry = -1
	g.combat_locked = false
	g.play_rumble()
	g.combat.sfx("hit_metal", pan.global_position, 0.0, 0.7)
	g.show_toast("The chain takes %s. The platform shivers against its brake." % ["one weight", "two weights", "three weights", "four weights", "five weights", "six weights"][weight() - 1])

func _unload() -> void:
	for s in stones:
		if s["on"]:
			s["on"] = false
			(s["node"] as Node3D).reparent(self, false)
			(s["node"] as Node3D).transform = Transform3D(Basis.IDENTITY, s["home"] if int(s["w"]) < 3 else r.at(126, Y1, 285.0))
	g.play_rumble()

func _brake() -> void:
	braked = false
	g.play_rumble()
	if weight() == 0:
		g.show_toast("Nothing on the other end of the chain. It does not move.")

func _call() -> void:
	braked = false
	set_meta("down", true)

func _call_up() -> void:
	braked = false
	set_meta("down", false)

func _tick_scale(delta: float) -> void:
	var want: float = float(weight()) if not lit(1) else 6.0
	if get_meta("down", false):
		want = 0.0
	if braked:
		want = plat_y
	var was := plat_y
	plat_y = move_toward(plat_y, clampf(want, 0.0, 6.0), delta * 1.5)
	if absf(plat_y - was) < 0.0001:
		if not braked:
			braked = true
			set_meta("down", false)
			g.play_rumble()
		return
	plat.position.y = Y1 + plat_y
	pan.position.y = Y1 + 7.0 - plat_y
	var p: Vector3 = g.player.global_position
	if absf(p.x - plat.global_position.x) < 2.7 and absf(p.z - plat.global_position.z) < 2.7 and absf(p.y - 0.9 - (Y1 + was + 0.12)) < 0.8 and g.player.is_on_floor():
		g.player.global_position.y = Y1 + plat_y + 0.12 + 0.96

func _light1() -> void:
	GameState.set_flag("forge.1")
	GameState.set_flag("forge.lit_one")
	_roar(1, "THE WEIGHT", r.at(148, Y1 + 2.0, 280))

func _roar(n: int, title: String, look: Vector3) -> void:
	refresh()
	g.play_rumble()
	g.cam_shake = maxf(g.cam_shake, 0.6)
	g.combat.sfx("roar", look, 2.0, 0.6)
	g.combat.fx.burst("wood", look, Vector3.UP, 3.0)
	g.show_title_card(title, 3.0)
	g.grant_xp(120, "forge")
	Quests.evaluate()
	g.save_now("")

# ================================================================== two: the Flow
## The stream comes down at S. Stone A sends it west (away into the lake) or east; stone B north (under the door) or on; stone C on to the furnace or over the edge.
const S := Vector2(133, 320)
const A := Vector2(133, 311)
const B := Vector2(147, 311)
const C := Vector2(147, 301)

func _run(id: String, p0: Vector2, p1: Vector2, w: float) -> void:
	var m: MeshInstance3D = a.channel(self, r.at(p0.x, Y2 + 0.02, p0.y), r.at(p1.x, Y2 + 0.02, p1.y), w)
	m.material_override = (m.material_override as ShaderMaterial).duplicate()
	m.visible = true
	runs[id] = [m, p0, p1, w * 0.5, 0.0]

func _flow() -> void:
	_fire_in(2, r.at(118, Y2, 302), 0.0, 0.8)
	a.piece(self, "anvil", r.at(124, Y2, 305.5), 100.0, {"s": 0.8})
	a.lavafall(self, r.at(133, Y3 + 1.0, 321.6), Y2 + 0.1, Vector3(0, 0, -1), 1.7)
	a.piece(self, "plinth", r.at(133, Y3, 324.4), 0.0, {"s": 0.5, "solid": false})
	_run("s", S, A, 1.6)
	_run("aw", A, Vector2(101, 311), 1.6)
	_run("ae", A, B, 1.6)
	_run("bn", B, Vector2(147, 319.6), 1.6)
	_run("bs", B, C, 1.6)
	_run("ce", C, Vector2(163, 301), 1.6)
	_run("cw", C, Vector2(121.5, 301), 1.6)
	for e in [["a", A], ["b", B], ["c", C]]:
		var h: Node3D = a.holder(self, "Turn_" + String(e[0]), r.at(e[1].x, Y2 + 0.05, e[1].y))
		a.disc(h, Vector3(0, 0.34, 0), 1.7, 0.7, a.m("ashlar_dark"), 0.0)
		a.slab(h, Vector3(0, 0.36, -0.55), Vector3(0.9, 0.04, 1.9), "ae_live", 0.0, false)
		a.piece(h, "gear", Vector3(0, 0.45, 0), 0.0, {"solid": false, "s": 0.32, "tilt": Vector3(90, 0, 0)})
		turn[e[0]] = h
	# A by the way in; B on the far side of the western run; C behind the door that is only open while it burns
	a.lever(self, r.at(136.6, Y2, 307.4), 90.0, "Turn", "the first stone", func(_gm): _turn("a"), {"id": "flow:a", "radius": 2.4, "condition": func(): return not lit(2)})
	a.block(self, r.at(108.5, Y2, 311), Vector3(0.7, 3.4, 0.7), "ae_dark")
	a.lever(self, r.at(112, Y2, 316.5), 0.0, "Turn", "the second stone, by the long chain", func(_gm): _turn("b"), {"id": "flow:b", "radius": 2.4, "condition": func(): return not lit(2)})
	a.chain(self, r.at(112, Y2 + 2.4, 317), r.at(147, Y2 + 3.4, 313.4), 1.4, 0.2)
	a.block(self, r.at(147, Y2, 313.4), Vector3(0.4, 3.4, 0.4), "ae_dark")
	# the chamber
	for e in [[156, 313.6, 13.0, 0.8], [163.2, 317.0, 0.8, 6.8]]:
		a.block(self, r.at(e[0] + (0.0 if e[2] > 2 else 0.0), Y2, e[1]), Vector3(e[2], 5.0, e[3]), "ae_ashlar_dark")
	a.block(self, r.at(149.4, Y2, 319.2), Vector3(0.8, 5.0, 2.0), "ae_ashlar_dark")
	a.block(self, r.at(149.4, Y2, 314.0), Vector3(0.8, 5.0, 1.2), "ae_ashlar_dark")
	a.block(self, r.at(149.4, Y2 + 3.6, 316.4), Vector3(0.8, 1.4, 3.7), "ae_ashlar_dark")
	a.slab(self, r.at(156.4, Y2 + 5.4, 317.0), Vector3(14.4, 0.4, 7.4), "ae_dark")
	hot_door = a.holder(self, "HotDoor", r.at(149.4, Y2, 316.4))
	for z in [-0.92, 0.92]:
		a.slab(hot_door, Vector3(0, 3.6, z), Vector3(0.34, 3.6, 1.82), "ae_bronze")
	a.light(self, r.at(156, Y2 + 3.6, 317), Color("#ff9a50"), 1.0, 8.0)
	a.lever(self, r.at(160.6, Y2, 317.0), 90.0, "Turn", "the third stone", func(_gm): _turn("c"), {"id": "flow:c", "radius": 2.6, "condition": func(): return not lit(2)})
	a.cache(self, r.at(154.0, Y2, 318.8), 0.0, "s_flow", {"mat.ember_glass": 1}, 60, "the founder's chest")
	r.record(self, r.at(127, Y2, 298.4), "s_flow_note", "stone", 0.0)
	# the way up: a stair whose gate is a slab of iron that the fire has to soften first
	a.flight(self, r.at(122.5, Y2, 316.2), r.at(122.5, Y3, 324.2), 7.4, true)
	var gate2: Node3D = a.holder(self, "StairGate", r.at(122.5, Y2, 315.4))
	a.slab(gate2, Vector3(0, 4.2, 0), Vector3(8.2, 4.4, 0.5), "ae_dark")
	for x in [-3.2, -1.6, 0.0, 1.6, 3.2]:
		a.slab(gate2, Vector3(x, 4.4, -0.32), Vector3(0.22, 4.4, 0.16), "ae_bronze", 0.0, false)

func _turn(id: String) -> void:
	gate[id] = not gate[id]
	g.play_rumble()
	var h: Node3D = turn[id]
	a.tween(h, "rotation_degrees:y", h.rotation_degrees.y + 90.0, 1.1)
	g.combat.sfx("stone_shift", h.global_position, 0.0, 0.8)

## Which runs have fire in them.
func flowing() -> Array:
	if lit(2):
		return ["s", "ae", "bs", "cw"]
	var on := ["s"]
	if not gate["a"]:
		return on + ["aw"]
	on.append("ae")
	if not gate["b"]:
		return on + ["bn"]
	on.append("bs")
	return on + (["cw"] if gate["c"] else ["ce"])

func _tick_flow(delta: float) -> void:
	var on := flowing()
	for id in runs:
		var q: Array = runs[id]
		q[4] = move_toward(float(q[4]), 1.0 if id in on else 0.0, delta / (1.4 if id in on else 3.0))
		(q[0].material_override as ShaderMaterial).set_shader_parameter("cool", 1.0 - float(q[4]))
	var open: bool = float(runs["bn"][4]) > 0.85 or lit(2)
	door_k = move_toward(door_k, 1.0 if open else 0.0, delta / (2.0 if open else 7.0))
	for i in hot_door.get_child_count():
		var c := hot_door.get_child(i) as Node3D
		if c is MeshInstance3D:
			c.position.y = 1.8 + 3.3 * smoothstep(0.0, 1.0, door_k)
	for b in hot_door.find_children("*", "StaticBody3D", true, false):
		(b as Node3D).position.y = 1.8 + 3.3 * smoothstep(0.0, 1.0, door_k)
	if not lit(2) and float(runs["cw"][4]) >= 1.0:
		flow_t += delta
		if flow_t > 1.2:
			GameState.set_flag("forge.2")
			_roar(2, "THE FLOW", r.at(118, Y2 + 3, 302))
	else:
		flow_t = 0.0

## Standing in what runs.
func hot(p: Vector3) -> bool:
	if absf(p.y - 0.9 - Y2) > 0.55 or p.x < 95.0:
		return false
	var q := Vector2(p.x, p.z - r.Z0)
	for t in turn.values():
		if Vector2(t.position.x, t.position.z - r.Z0).distance_to(q) < 1.75:
			return false
	for id in runs:
		var e: Array = runs[id]
		if float(e[4]) > 0.55 and Geometry2D.get_closest_point_to_segment(q, e[1], e[2]).distance_to(q) < float(e[3]) + 0.1:
			return true
	return false

# ================================================================== three: the Tempering
func _temper() -> void:
	_fire_in(3, r.at(134, Y3, 347), 0.0, 1.15)
	a.piece(self, "anvil", r.at(134, Y3, 335.5), 0.0, {"s": 1.0})
	a.disc(self, r.at(134, Y3 + 0.10, 335.5), 6.4, 0.3, a.m("floor_dark"))
	hammer = a.holder(self, "TripHammer", r.at(134, Y3 + 9.0, 335.5))
	a.piece(hammer, "hammer", Vector3(0, -2.0, 0), 0.0, {"solid": false, "s": 1.0})
	a.chain(hammer, Vector3(0, 5.0, 0), Vector3(0, 14, 0), 0.0, 0.5)
	for x in [-7.6, 7.6]:
		a.piece(self, "column", r.at(134 + x, Y3, 339.5), 0.0, {"s": Vector3(1, 1.7, 1)})
	a.slab(self, r.at(134, Y3 + 15.0, 339.5), Vector3(18, 1.4, 1.8), "ae_dark")
	for e in [[110, 340, 290.0], [158, 341, 70.0], [147, 327.5, 180.0]]:
		var h: Node3D = a.holder(self, "Bellows%d" % bellows.size(), r.at(e[0], Y3, e[1]), e[2])
		a.block(h, Vector3(0, 0, 0.9), Vector3(2.6, 1.1, 2.2), "ae_ashlar_dark")
		var bag: Node3D = a.holder(h, "Bag", Vector3(0, 1.15, 0.9))
		for i in 4:
			var q: MeshInstance3D = a.disc(bag, Vector3(0, 0.26 + 0.24 * i, 0), 1.05 - 0.08 * (i % 2), 0.2, a.m("cloth"), 0.0, 20)
			q.scale = Vector3(1, 1, 0.8)
		a.slab(bag, Vector3(0, 1.22, 0), Vector3(1.9, 0.16, 1.5), "ae_wood", 0.0, false)
		var br: Node3D = a.piece(h, "brazier", Vector3(2.4, 0, 0.8), 0.0, {"s": 0.8})
		var fl: Node3D = a.fire(h, Vector3(2.4, 1.6, 0.8), 0.9, 1.2)
		fl.visible = false
		var i0 := bellows.size()
		r.interact(h, Vector3(0, 0, -0.9), "Work", ["the west bellows", "the east bellows", "the south bellows"][i0], func(_gm): _pump(i0), {"id": "temper:%d" % i0, "radius": 2.6, "color": Color("#ffb070"), "condition": func(): return lit(2) and not lit(3) and float(bellows[i0]["t"]) <= 0.0})
		bellows.append({"node": h, "bag": bag, "fire": fl, "t": 0.0})
	for e in [[122, 332], [146, 338], [122, 344]]:      # the floor breathes
		var v: Node3D = a.holder(self, "Vent", r.at(e[0], Y3, e[1]))
		a.disc(v, Vector3(0, 0.08, 0), 1.5, 0.2, a.m("dark"), 0.9, 24)
		var j: MeshInstance3D = a.beam(v, Vector3(0, 0, 0), Vector3(0, 6, 0), 1.0, 1.7, Color("#ffd8c0"), 0.9)
		j.visible = false
		steam.append([v, j, e])
	r.record(self, r.at(128, Y3, 328), "s_temper_note", "stone", 20.0)
	a.piece(self, "anvil", r.at(130, Y3, 329), 0.0, {"s": Vector3(0.24, 0.35, 0.24)})
	r.interact(self, r.at(130, Y3 + 0.1, 330.6), "Lay Varynth on", "the finishing anvil", func(_gm): _lay(), {"id": "temper:lay", "radius": 3.0, "color": Color("#ffd2a0"), "condition": func(): return lit(3) and not GameState.has_flag("varynth.forged")})

const BURN := 38.0
func _pump(i: int) -> void:
	bellows[i]["t"] = BURN
	(bellows[i]["fire"] as Node3D).visible = true
	var tw := create_tween()
	for j in 3:
		tw.tween_property(bellows[i]["bag"], "scale:y", 0.35, 0.35)
		tw.tween_property(bellows[i]["bag"], "scale:y", 1.0, 0.35)
	if g.kael_model != null:
		g.kael_model.play_gesture("Interact")
	g.combat.sfx("root_creak", bellows[i]["node"].global_position, 0.0, 0.6)
	if not fight:
		fight = true
		g.show_toast("The fire will not hold by itself. All three, before the first dies. And something heard you.", Color("#ffc09a"), 6.0)
		_wave(["ash_soldier", "ash_bellows"])
	else:
		_wave(["slag_hound"] if bellows.filter(func(b): return float(b["t"]) > 0.0).size() < 3 else ["slag_hound", "ash_soldier"])

func _wave(kinds: Array) -> void:
	for i in kinds.size():
		g.combat_dir.spawn_single(kinds[i], Vector2(121 + 18 * i, 346 + r.Z0), 0.0, {"leash": 60.0, "aggro": 40.0})

func _tick_temper(delta: float) -> void:
	var n := 0
	for b in bellows:
		if float(b["t"]) > 0.0 and not lit(3):
			b["t"] = float(b["t"]) - delta
			n += 1
			var fl: Node3D = b["fire"]
			fl.scale = Vector3.ONE * clampf(0.35 + float(b["t"]) / BURN, 0.35, 1.2)
			if float(b["t"]) <= 0.0:
				fl.visible = false
				g.show_toast("One of the fires has gone out.")
	if n == 3 and not lit(3):
		GameState.set_flag("forge.3")
		for b in bellows:
			(b["fire"] as Node3D).visible = true
		_roar(3, "THE TEMPERING", r.at(134, Y3 + 4, 345))
	# the hammer keeps its own time once there is any fire at all
	if n > 0 or lit(3) and not GameState.has_flag("varynth.forged"):
		hammer_t += delta
		var ph := fposmod(hammer_t, 6.0)
		var y := 9.0
		if ph < 0.22:
			y = lerpf(9.0, 3.2, pow(ph / 0.22, 2.0))
		elif ph < 3.6:
			y = lerpf(3.2, 9.0, smoothstep(0.5, 3.6, ph))
		var was := hammer.position.y - Y3
		hammer.position.y = Y3 + y
		if was > 3.6 and y <= 3.6 and ph < 1.0:
			_strike()
	if fight and not lit(3):
		var on := fposmod(hammer_t, 5.0) < 1.6
		for v in steam:
			(v[1] as Node3D).visible = on
			var d := Vector2(g.player.global_position.x - v[0].position.x, g.player.global_position.z - v[0].position.z).length()
			if on and d < 1.5 and absf(g.player.global_position.y - Y3 - 0.9) < 1.5:
				g.hazard_damage(10.0, "THE FLOOR BREATHES")
	else:
		for v in steam:
			(v[1] as Node3D).visible = false

func _strike() -> void:
	var c: Vector3 = r.at(134, Y3 + 3.2, 335.5)
	g.combat.sfx("hit_metal", c, 4.0, 0.45)
	g.combat.sfx("slam", c, 2.0, 0.7)
	g.combat.fx.burst("metal", c, Vector3.UP, 3.5)
	var d: float = c.distance_to(g.player.global_position)
	g.cam_shake = maxf(g.cam_shake, clampf(6.0 / maxf(d, 4.0), 0.0, 0.6))
	for f in g.combat_dir.foes:
		if is_instance_valid(f.body) and f.state != "dead" and Vector2(f.body.global_position.x - c.x, f.body.global_position.z - c.z).length() < 4.6 and absf(f.body.global_position.y - Y3) < 3.0:
			f.hit({"dmg": 90.0, "poise": 100.0, "dir": Vector3(f.body.global_position.x - c.x, 0, f.body.global_position.z - c.z).normalized(), "str": "heavy", "msg": "THE GREAT HAMMER", "pos": f.body.global_position + Vector3.UP, "knock": 6.0})
	if Vector2(g.player.global_position.x - c.x, g.player.global_position.z - c.z).length() < 4.2 and absf(g.player.global_position.y - Y3 - 0.9) < 1.5 and not GameState.has_flag("forge.3"):
		g.hazard_damage(24.0, "UNDER THE HAMMER")

func _lay() -> void:
	var done := func():
		GameState.set_flag("varynth.forged")
		g.grant_xp(200, "forge")
		Quests.evaluate()
		g.save_now("")
	if g.story != null and g.story.scene("bexa_join", done):
		return
	if not GameState.has_flag("varynth.forged"):
		done.call()

# ================================================================== every frame
func refresh() -> void:
	for n in fire_no:
		(fire_no[n] as Node3D).visible = lit(n)
	if lit(1) and plat_y == 0.0 and not is_inside_tree():
		pass
	var sg := get_node_or_null("StairGate")
	if sg != null:
		if lit(2) and is_inside_tree() and sg.position.y > Y2 - 0.1:
			create_tween().tween_property(sg, "position:y", Y2 - 4.6, 3.0)
		elif lit(2):
			sg.position.y = Y2 - 4.6
	if lit(2):
		gate = {"a": true, "b": true, "c": true}
	if lit(3):
		for b in bellows:
			(b["fire"] as Node3D).visible = true

func tick(delta: float) -> void:
	var p: Vector3 = g.player.global_position
	if p.x < 60.0 or p.z < r.Z0 + 200.0:
		if carry >= 0:
			_give_back()
		return
	_tick_scale(delta)
	_tick_flow(delta)
	_tick_temper(delta)
	if carry >= 0 and g.player_dead:
		_give_back()

func _give_back() -> void:
	var s: Dictionary = stones[carry]
	(s["node"] as Node3D).reparent(self, false)
	(s["node"] as Node3D).transform = Transform3D(Basis.IDENTITY, s["home"])
	carry = -1
	g.combat_locked = false
