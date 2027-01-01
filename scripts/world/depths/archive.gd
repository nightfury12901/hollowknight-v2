extends Node3D
## The Veiled Archive. Seven of the hooded in a round, and an eighth place with nobody in it. The six who are right look at the empty place;
## the others have been turned away by somebody who could not bear to be looked at.

const Bits := preload("res://scripts/world/depths/bits.gd")
const C := Vector3(-59, 28.0, 314)
const START := [0, 2, 0, 1, 0, 3, 0]      # quarter turns out of true
var r
var k
var g
var a
var _st: Array[Node3D] = []
var _turns := START.duplicate()
var _door: Node3D
var _beam: OmniLight3D

func done() -> bool: return GameState.has_flag("archive.open")

func build() -> void:
	var c: Vector3 = r.at(C.x, C.y, C.z)
	r.waystone(self, r.on(-78, 300), 300.0, "The Veiled Archive")
	for i in 5:
		a.disc(self, c + Vector3(0, 0.12 + 0.14 * i, 0), 15.0 - i * 1.5, 0.3, a.m("floor" if i % 2 else "floor_dark"), 0.0, 48)
	var top := c + Vector3(0, 0.68, 0)
	for i in 7:
		var t := PI * 0.5 + TAU * (i + 1) / 8.0
		var p := c + Vector3(cos(t), 0, sin(t)) * 11.6 + Vector3(0, 0.26, 0)
		a.block(self, p - Vector3(0, 0.2, 0), Vector3(2.4, 0.9, 2.4), "ae_ashlar", -rad_to_deg(t))
		var h: Node3D = a.holder(self, "Seven%d" % i, p + Vector3(0, 0.7, 0))
		a.piece(h, "hooded", Vector3.ZERO, 0.0, {"s": 0.95, "solid": false, "book": true})
		k.collider(self, Vector3(1.6, 4.0, 1.6), p + Vector3(0, 2.4, 0))
		_st.append(h)
		var n := i
		r.interact(self, p.move_toward(top, 2.1) + Vector3(0, 0.4, 0), "Turn", "the stone figure", func(_gm): _turn(n), {"id": "archive:%d" % i, "radius": 1.9, "color": Color("#ffd27a"), "condition": func(): return not done()})
	# the empty place: a stool, child's height, and a candle that somebody still lights
	var e := c + Vector3(0, 0.26, 11.6)
	a.block(self, e - Vector3(0, 0.2, 0), Vector3(2.4, 0.9, 2.4), "ae_ashlar", 0.0)
	a.block(self, e + Vector3(0, 0.7, 0), Vector3(0.5, 0.45, 0.5), "ae_board")
	a.light(self, e + Vector3(0, 2.0, -0.6), Color("#ffce8a"), 2.2, 8.0, 100.0)
	# shelves, wall above wall, round the back
	for i in 9:
		var t := PI * (0.94 + 1.12 * i / 8.0)
		var d := Vector3(cos(t), 0, sin(t))
		if i in [2]: continue
		for q in 2:
			a.piece(self, "books", c + d * (19.0 + q * 0.6) + Vector3(0, q * 3.9, 0), 90.0 - rad_to_deg(t), {"s": Vector3(1.5, 1.1, 1.0), "solid": q == 0})
		if i % 2 == 0:
			a.piece(self, "column", c + d * 17.0, 0.0, {"s": Vector3(1.0, 1.45, 1.0)})
	for s in [[-9, 6], [9, 6], [-10, -7], [10, -7]]:
		a.piece(self, "lamp", c + Vector3(s[0], 0.4, s[1]))
		a.light(self, c + Vector3(s[0], 4.4, s[1]), Color("#ffb468"), 2.0, 13.0, 130.0)
	a.light(self, c + Vector3(0, 11, 0), Color("#8a98c0"), 2.6, 24.0, 200.0)
	r.record(self, c + Vector3(-4.6, 0.68, 1.6), "d_seven", "lectern", 220.0)
	r.record(self, c + Vector3(4.6, 0.68, 1.6), "d_crown", "lectern", 140.0)
	r.record(self, c + Vector3(-15.4, 0.1, -4.4), "d_watch", "lectern", 60.0)
	r.record(self, c + Vector3(15.4, 0.1, -4.4), "d_name", "lectern", 300.0)
	r.record(self, c + Vector3(0, 0.1, -16.2), "d_weather", "lectern", 0.0)
	a.cache(self, r.on(-45.5, 296), 120.0, "d_archive", {"mat.old_gold": 2, "mat.memory_shard": 2}, 160, "a reader's chest")
	_beam = a.light(self, top + Vector3(0, 6, 0), Color("#ffc070"), 0.0, 22.0, 200.0)
	# the door down to the Root
	var o: Vector3 = r.at(-38.5, 28.0, 322.8)
	for s in [-1.0, 1.0]:
		a.block(self, o + Vector3(0, -2.0, s * 4.6), Vector3(2.4, 11.0, 4.0), "ae_ashlar", 14.0)
	a.block(self, o + Vector3(0, 6.4, 0), Vector3(2.6, 2.0, 11.0), "ae_ashlar", 14.0)
	_door = a.holder(self, "Door", o, 14.0)
	a.piece(_door, "door", Vector3.ZERO, 90.0, {"solid": false})
	k.collider(_door, Vector3(0.8, 7.0, 6.0), Vector3(0, 3.0, 0))
	refresh()

func _yaw(i: int) -> float:      # so that it looks at the empty place
	var p := _st[i].position
	var e: Vector3 = r.at(C.x, 0, C.z + 11.6)
	return atan2(-(e.x - p.x), -(e.z - p.z)) + _turns[i] * PI * 0.5

func _turn(i: int) -> void:
	_turns[i] = (_turns[i] + 1) % 4
	a.tween(_st[i], "rotation:y", _st[i].rotation.y + PI * 0.5, 0.9)
	g.play_rumble()
	if _turns.all(func(x): return x == 0):
		GameState.set_flag("archive.open")
		g.show_toast("They are all looking at the place where nobody is. The door behind them is unlocked.", Color("#ffd8a0"), 5.0)
		a.tween(_door, "position:y", _door.position.y - 7.4, 3.0)
		_beam.light_energy = 3.4
		Quests.evaluate()
		g.save_now("")

func refresh() -> void:
	if done():
		_turns = [0, 0, 0, 0, 0, 0, 0]
		_door.position.y = 28.0 - 7.4
		_beam.light_energy = 3.4
	for i in 7:
		_st[i].rotation.y = _yaw(i)
