extends Node3D
## The Tidebreaker Aqueduct. One stream, told three times where to go: it fills the east chamber and floats Kael up to the deck; the turning
## span carries it (and him) across to the west chamber, which floats him to the head; from there it is let go down the chute on to the wheel,
## and the wheel lifts the sea-gate of the palace. It needs a crank (the cathedral) and a pin (the gardens).

var r
var k
var g
var a
var rafts := {}                  # "e", "w": AnimatableBody3D
var doors := {}
var span: Node3D
var wheel: Node3D
var chute: MeshInstance3D
var over: MeshInstance3D
var gate: Node3D
var falls: Array = []
var _turn := 0.0
var _lift := 0.0
var _spin := 0.0

const Y := 13.0
const DECK := 20.6
const HEAD := 27.2
const E := Vector2(30, 270)
const W := Vector2(-30, 270)

func has(f: String) -> bool: return GameState.has_flag(f)

func build() -> void:
	r.waystone(self, r.at(-9, Y, 252), 160.0, "The Tidebreaker")
	r.tide_bell(self, r.at(9.5, Y, 253), 200.0, "yard")
	r.record(self, r.at(-14, Y, 262), "d_wheelwright", "stone", 120.0)
	# round the yard, too high to climb out of the sea
	for e in [[-46, 247, -4, 247, false], [4, 247, 46, 247, false], [-45.6, 247, -45.6, 296, false], [45.6, 247, 45.6, 268.6, true], [45.6, 275.4, 45.6, 296, true]]:
		a.bays(self, r.at(e[0], Y - 0.8, e[1]), r.at(e[2], Y - 0.8, e[3]), ["blind", "arch", "blind", "window"], 8.0, e[4])
	for s in [-1.0, 1.0]:
		a.block(self, r.at(s * 25.5, Y - 1.0, 296.6), Vector3(41.0, 9.0, 1.8), "ae_ashlar_dark")
		a.face(self, s * 12.0, s * 45.0, Y - 1.0, r.Z0 + 295.5, ["blind", "window", "blind", "window", "blind"], 9.4)
		a.piece(self, "tower", r.at(s * 46.0, Y - 2.0, 297), 0.0, {"s": 0.55, "vis": 900.0})
		a.block(self, r.at(s * 45.6, Y - 1.0, 257.8), Vector3(0.6, 6.0, 21.0), "ae_ashlar_dark")
		a.block(self, r.at(s * 45.6, Y - 1.0, 285.6), Vector3(0.6, 6.0, 20.0), "ae_ashlar_dark")
		a.block(self, r.at(s * 25.0, Y - 1.0, 247), Vector3(42.0, 6.0, 0.6), "ae_ashlar_dark")
	a.block(self, r.at(-45.6, Y - 1.0, 272), Vector3(0.6, 6.0, 8.0), "ae_ashlar_dark")
	# the great arches that carry the deck
	for i in 5:
		a.piece(self, "aq", r.at(-28 + i * 14.0, DECK - 9.2, 288), 0.0, {"solid": false, "vis": 700.0}) if i != 2 else null
	_deck()
	_chamber("e", E, DECK, 270.0)
	_chamber("w", W, HEAD, 90.0)
	_wheel()
	_gate()
	for e in [[18, 262], [-18, 262], [12, 281], [-14, 283]]:
		a.light(self, r.at(e[0], Y + 4.5, e[1]), Color("#ffd8a0") if e[0] > 0 else Color("#8fe0d4"), 1.2, 11.0, 80.0)
	for e in [[-20, 256, 40], [22, 280, 200], [16, 257, 120]]:
		a.piece(self, "coral_%d" % (int(e[1]) % 3), r.at(e[0], Y - 0.2, e[1]), e[2], {"s": 0.8, "solid": false})
	a.debris(self, r.at(-20, Y, 284), 9.0, 16, 12, Y)
	a.cache(self, r.at(-38, Y, 252), 40.0, "d_yard", {"mat.sea_pearl": 1, "consumable.ember_draught": 1}, 60, "the wheelwrights' chest")
	_stonework()
	_restore()

## The great plain faces of it, given the courses, corners and blind arches a builder would have given them.
func _stonework() -> void:
	if OS.get_cmdline_user_args().has("--old-far-look"):
		return
	for s in [-1.0, 1.0]:      # either side of the sea-gate
		a.face(self, s * 5.1, s * 12.0, Y - 1.0, r.Z0 + 295.5, ["blind", "arch"], 9.4)
	var p := Vector3(0, Y, 288)      # the pier the span turns on
	for x in [-1.62, 1.62]:
		for z in [-1.62, 1.62]:
			a.piece(self, "column", r.at(p.x + x, Y, p.z + z), 0.0, {"s": Vector3(0.42, 0.66, 0.42), "solid": false, "vis": 160.0})
	for e in [[0.35, 4.1, 0.7], [5.35, 3.9, 0.5]]:
		a.slab(self, r.at(p.x, Y + e[0], p.z), Vector3(e[1], e[2], e[1]), "ae_ashlar_dark", 0.0, false)

func _deck() -> void:
	# from the east chamber's mouth, along, the turning span, and on to the west chamber's
	a.slab(self, r.at(E.x, DECK, 281.6), Vector3(3.6, 0.8, 13.4), "ae_pave")
	a.slab(self, r.at(W.x, DECK, 281.6), Vector3(3.6, 0.8, 13.4), "ae_pave")
	for s in [-1.0, 1.0]:
		a.slab(self, r.at(s * 18.6, DECK, 288), Vector3(26.4, 0.8, 4.0), "ae_pave")
		a.rail(self, r.at(s * 6.0, DECK, 289.8), r.at(s * 31.0, DECK, 289.8), 0.1)
		a.rail(self, r.at(s * 6.0, DECK, 286.2), r.at(s * 27.6, DECK, 286.2), 0.1)
		a.rail(self, r.at(s * 31.7, DECK, 275.6), r.at(s * 31.7, DECK, 289.6), 0.1)
		a.rail(self, r.at(s * 28.3, DECK, 275.6), r.at(s * 28.3, DECK, 286.0), 0.1)
	a.block(self, r.at(0, Y, 288), Vector3(3.0, DECK - Y - 1.0, 3.0), "ae_ashlar_dark")
	span = a.holder(self, "Span", r.at(0, DECK, 288))
	var b := AnimatableBody3D.new()
	b.sync_to_physics = false
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(10.8, 0.8, 3.4)
	cs.shape = bx
	cs.position.y = -0.4
	b.add_child(cs)
	span.add_child(b)
	a.slab(span, Vector3.ZERO, Vector3(10.8, 0.8, 3.4), "ae_pave", 0.0, false)
	for s in [-1.0, 1.0]:
		a.slab(span, Vector3(0, 0.5, s * 1.6), Vector3(10.8, 0.5, 0.24), "ae_bronze", 0.0, false)
	over = a.sheet(span, Vector3(0, 0.08, 0), Vector2(10.6, 1.4), "tide", {"flow": Vector2(-2.0, 0)})
	a.lever(self, r.at(7.6, DECK, 287.0), 0.0, "Turn", "the span", func(_gm): _cross(), {"id": "aq:span", "radius": 2.8, "condition": func(): return has("aq.1") and not has("aq.2")})
	a.light(self, r.at(8.0, DECK + 3.0, 288), Color("#ffd8a0"), 1.2, 8.0)

func _chamber(id: String, c: Vector2, top: float, door_yaw: float) -> void:
	r.water.put(id, Rect2(c.x - 4, c.y - 4, 8, 8), Y + 0.02, Y, [], {"clear": 0.8})
	var h := top - Y + 2.4
	var side := signf(c.x)
	a.block(self, r.at(c.x + side * 4.7, Y, c.y), Vector3(1.4, h, 10.8), "ae_ashlar")
	a.block(self, r.at(c.x, Y, c.y - 4.7), Vector3(8.0, h, 1.4), "ae_ashlar")
	a.face(self, c.x - 5.4, c.x + 5.4, r.at(0, Y, 0).y - 0.2, r.Z0 + c.y - 5.5, ["blind", "blind"], h)
	a.bays(self, r.at(c.x + side * 5.5, Y - 0.2, c.y - 5.4), r.at(c.x + side * 5.5, Y - 0.2, c.y + 5.4), ["blind", "blind"], h, side < 0)
	# towards the middle of the yard: a door at the foot
	for s in [-1.0, 1.0]:
		a.block(self, r.at(c.x - side * 4.7, Y, c.y + s * 3.4), Vector3(1.4, h, 4.0), "ae_ashlar")
	var over_h := h - 3.6 if id == "e" else (HEAD - Y - 3.6)
	a.block(self, r.at(c.x - side * 4.7, Y + 3.6, c.y), Vector3(1.4, over_h, 2.8), "ae_ashlar")
	# towards the deck: an opening at its level
	for s in [-1.0, 1.0]:
		a.block(self, r.at(c.x + s * 3.4, Y, c.y + 4.7), Vector3(4.0, h, 1.4), "ae_ashlar")
	a.block(self, r.at(c.x, Y, c.y + 4.7), Vector3(2.8, DECK - Y, 1.4), "ae_ashlar")
	if id == "w":
		a.block(self, r.at(c.x, DECK + 3.4, c.y + 4.7), Vector3(2.8, HEAD - DECK - 1.0, 1.4), "ae_ashlar")
	var ra := AnimatableBody3D.new()
	ra.sync_to_physics = true
	ra.position = r.at(c.x, Y + 0.3, c.y)
	add_child(ra)
	var cs := CollisionShape3D.new()
	var bx := BoxShape3D.new()
	bx.size = Vector3(7.4, 0.4, 7.4)
	cs.shape = bx
	cs.position.y = -0.2
	ra.add_child(cs)
	a.slab(ra, Vector3.ZERO, Vector3(7.4, 0.4, 7.4), "ae_wood", 0.0, false)
	for s in [-1.0, 1.0]:
		a.slab(ra, Vector3(s * 3.4, 0.10, 0), Vector3(0.3, 0.5, 7.4), "ae_bronze", 0.0, false)
	var post: Node3D = a.holder(ra, "Post", Vector3(side * 1.6, 0, -1.8))
	a.slab(post, Vector3(0, 1.2, 0), Vector3(0.5, 1.2, 0.5), "ae_bronze", 0.0, false)
	var w := Node3D.new()
	w.position = Vector3(0, 1.45, -0.0)
	w.rotation_degrees.x = 70.0
	post.add_child(w)
	r.location("Gate")._wheel(w)
	a.light(post, Vector3(0, 2.4, 0), Color("#ffd8a0"), 1.1, 6.0)
	rafts[id] = ra
	if id == "e":
		r.interact(post, Vector3(0, 0, 1.0), "Fit the crank to", "the valve", func(_gm): _fill(w), {"id": "aq:valve", "radius": 2.6, "color": Color("#ffd89a"),
			"condition": func(): return (has("aq.1") or (has("nave.crank") and has("garden.pin"))) and r.water.level("e") < Y + 0.6 and not r.water.moving("e"),
			"blocked": func(): return "" if has("aq.1") or r.water.level("e") > Y + 0.6 else ("A square spindle with nothing on it, and a hole through it where a pin should go." if not has("nave.crank") and not has("garden.pin") else ("The crank fits. There is nothing to hold it on." if has("nave.crank") else "The pin fits. There is nothing to hold with it."))})
	else:
		r.interact(post, Vector3(0, 0, 1.0), "Turn", "the head valve", func(_gm): _head(w), {"id": "aq:head", "radius": 2.6, "color": Color("#ffd89a"),
			"condition": func(): return has("aq.2") and absf(r.water.level("w") - DECK) < 0.4 and not r.water.moving("w")})
	doors[id] = r.location("Cathedral")._grid(r.at(c.x - side * 4.7, Y, c.y), 2.7, 3.4)
	(doors[id] as Node3D).rotation_degrees.y = 90.0

func _fill(w: Node3D) -> void:
	if not has("aq.1"):
		GameState.set_flag("aq.1")
		g.show_toast("Crank, pin, and your whole weight. Far off in the hills a gate that has been shut for a hundred years changes its mind.", Color("#a8dcd8"), 6.0)
	create_tween().tween_property(w, "rotation:y", w.rotation.y + TAU * 2.0, 2.0)
	g.play_rumble()
	r.water.to("e", DECK - 0.1, 9.0)
	Quests.evaluate()

func _cross() -> void:
	GameState.set_flag("aq.2")
	g.play_rumble()
	r.water.to("w", DECK, 8.0)
	g.show_toast("The span swings round and the stream goes with it, over your boots and away west.", Color("#a8dcd8"), 4.5)
	Quests.evaluate()

func _head(w: Node3D) -> void:
	create_tween().tween_property(w, "rotation:y", w.rotation.y + TAU * 2.0, 2.0)
	g.play_rumble()
	r.water.to("w", HEAD, 8.0)

func _wheel() -> void:
	# the head: a platform against the west chamber, and the last gate
	a.slab(self, r.at(-20.4, HEAD, 270), Vector3(8.0, 0.8, 10.8), "ae_pave")
	for z in [266.0, 274.0]:
		a.block(self, r.at(-17.4, Y, z), Vector3(1.2, HEAD - Y - 0.8, 1.2), "ae_ashlar_dark")
	a.rail(self, r.at(-16.6, HEAD, 264.8), r.at(-16.6, HEAD, 272.0), 0.0)
	a.rail(self, r.at(-24.2, HEAD, 264.8), r.at(-16.6, HEAD, 264.8), 0.0)
	chute = a.channel(self, r.at(-18.0, HEAD - 0.1, 274.6), r.at(6.5, HEAD - 1.4, 291.0), 1.6, "tide")
	a.lever(self, r.at(-19.4, HEAD, 273.2), 180.0, "Let go", "the head of water", func(_gm): _run(), {"id": "aq:run", "radius": 2.6, "condition": func(): return has("aq.2") and not has("aqueduct.wheel")})
	a.light(self, r.at(-20.0, HEAD + 3.2, 271), Color("#ffd8a0"), 1.3, 9.0)
	wheel = a.holder(self, "Wheel", r.at(10.0, 20.8, 292.4))
	a.piece(wheel, "wheel", Vector3.ZERO, 0.0, {"solid": false, "vis": 700.0})
	a.block(self, r.at(10.0, Y, 295.0), Vector3(2.0, 9.4, 1.6), "ae_ashlar_dark")
	over.set_meta("x", 0)

func _run() -> void:
	GameState.set_flag("aqueduct.wheel")
	chute.visible = true
	g.play_rumble()
	Quests.evaluate()
	_fall()
	g.save_now("")
	g.show_toast("It goes down the chute with a sound like applause. The wheel thinks about it, and turns, and the sea-gate of the palace comes up streaming.", Color("#a8dcd8"), 7.0)
	r.water.to("w", Y + 0.02, 16.0)

func _fall() -> void:
	if not falls.is_empty():
		return
	falls.append(a.fall(self, r.at(7.0, HEAD - 1.4, 291.2), Y + 0.4, Vector3(1, 0, 0), 2.2))
	for s in [-1.0, 1.0]:      # and over the palace terrace, on both sides
		falls.append(a.fall(self, r.at(s * 20.6, 20.0, 330), 12.0, Vector3(s, 0, 0), 9.0))
		falls.append(a.fall(self, r.at(s * 26.0, 26.0, 344.0), 12.0, Vector3(0, 0, -1), 7.0))

func _gate() -> void:
	for s in [-1.0, 1.0]:
		a.piece(self, "turret", r.at(s * 5.6, Y + 6.0, 296.6), 0.0, {"s": 1.2})
	a.slab(self, r.at(0, Y + 9.4, 296.6), Vector3(10.0, 1.8, 2.0), "ae_ashlar_dark")
	gate = r.location("Cathedral")._grid(r.at(0, Y, 296.6), 10.0, 7.4)
	r.interact(self, r.at(0, Y, 294.4), "Try", "the sea-gate", func(gm): gm.show_toast("No keyhole and no handle. A chain as thick as your leg goes up from it to the axle of the wheel.", Color("#a8dcd8"), 5.0), {"id": "aq:gate", "radius": 3.0, "condition": func(): return not has("aqueduct.wheel")})

func _restore() -> void:
	var done := has("aqueduct.wheel")
	chute.visible = done
	_turn = 1.0 if has("aq.2") else 0.0
	_lift = 7.0 if done else 0.0
	if done:
		_fall()
	elif has("aq.2"):
		r.water.to("w", DECK, 0.05)

func inside(c: Vector2, p: Vector3) -> bool: return absf(p.x - c.x) < 5.4 and absf(p.z - r.Z0 - c.y) < 5.4

func tick(delta: float) -> void:
	var p: Vector3 = g.player.global_position
	_turn = move_toward(_turn, 1.0 if has("aq.2") else 0.0, delta * 0.35)
	span.rotation_degrees.y = 90.0 * (1.0 - smoothstep(0.0, 1.0, _turn))
	over.visible = has("aq.1")
	_lift = move_toward(_lift, 7.0 if has("aqueduct.wheel") else 0.0, delta * 1.1)
	gate.position.y = Y + _lift
	_spin = move_toward(_spin, 0.55 if has("aqueduct.wheel") else 0.0, delta * 0.12)
	wheel.rotation.z -= _spin * delta
	for id in rafts:
		var c: Vector2 = E if id == "e" else W
		var lv: float = r.water.level(id)
		(rafts[id] as Node3D).position.y = maxf(Y + 0.3, lv + 0.06)
		var open_: float = 3.3 if lv < Y + 0.7 and not (r.water.moving(id) and float(r.water.bodies[id]["to"]) > lv) else 0.0
		(doors[id] as Node3D).position.y = move_toward((doors[id] as Node3D).position.y, Y + open_, delta * 3.0)
	if Vector2(p.x, p.z - r.Z0 - 270.0).length() > 70.0:
		return
	# nobody is left on the wrong side of the water: a chamber he is outside of comes back to where he can use it
	if not r.water.moving("e") and r.water.level("e") > Y + 1.0 and p.y < Y + 4.0 and not inside(E, p):
		r.water.to("e", Y + 0.02, 5.0)
	if has("aq.2") and not has("aqueduct.wheel") and not r.water.moving("w"):
		if r.water.level("w") > DECK + 1.0 and p.y < DECK + 3.0 and not inside(W, p):
			r.water.to("w", DECK, 5.0)
