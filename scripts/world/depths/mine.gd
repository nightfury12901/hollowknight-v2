extends Node3D
## The Miners' Level. Forty went down and thirty-one came up; then "forty up", every day, in the same even hand. The way out is behind a tally
## that has been told the wrong number for three hundred years.

const Bits := preload("res://scripts/world/depths/bits.gd")
const NUMBERS := [40, 9, 31, 0]
var r
var k
var g
var a
var _n := 0
var _board: Label3D
var _gate: Node3D
var _huts := []

func open_() -> bool: return GameState.has_flag("mine.open")

func build() -> void:
	r.waystone(self, r.on(76, 122), 90.0, "Forty Up")
	r.record(self, r.on(80, 113), "d_forty", "stone", 200.0)
	# the head of the shaft, and the wheel over it
	var c: Vector3 = r.on(100, 112)
	a.disc(self, c + Vector3(0, 0.5, 0), 5.6, 1.0, a.m("ashlar_dark"), 3.0, 28)
	k.collider(self, Vector3(6.2, 1.2, 6.2), c + Vector3(0, 0.4, 0))
	for s in [-1.0, 1.0]:
		for q in [-1.0, 1.0]:
			_beam(c + Vector3(s * 4.2, 0, q * 3.4), c + Vector3(s * 0.7, 9.4, q * 0.6), 0.42)
	_beam(c + Vector3(-1.6, 9.2, 0), c + Vector3(1.6, 9.2, 0), 0.5)
	a.piece(self, "hoop", c + Vector3(0, 8.6, 0), 90.0, {"s": 0.42, "solid": false})
	a.chain(self, c + Vector3(0, 7.2, 1.2), c + Vector3(0, 0.6, 1.2), 0.0, 0.8)
	# galleries: props and lintels against the rock, lamps on every second one
	for e in [[88, 98, 0], [97, 96, 4], [107, 97, -6], [115, 104, -60], [118, 116, -88], [116, 129, -100], [110, 141, -140], [98, 144, 180], [87, 142, 170]]:
		_frame(r.on(e[0], e[1]), e[2])
	for e in [[86, 104, 1], [109, 104, 1], [113, 124, 1], [101, 136, 1], [86, 132, 1], [79, 141, 1]]:
		_lantern(r.on(e[0], e[1]))
	# where they slept: eight huts in two even rows. All the doors stand open by the same amount
	for i in 8:
		var p: Vector3 = r.on(84.0 + (i % 4) * 7.0, 121.0 + 8.0 * (i / 4))
		_hut(p, 0.0 if i > 3 else 180.0)
		if i % 2 == 0:
			a.light(self, p + Vector3(0, 1.8, 0), Color("#ffb468"), 1.6, 6.0, 70.0)
	for e in [[93, 104, 30], [111, 112, 200], [96, 139, 80]]:
		a.piece(self, "cart", r.on(e[0], e[1], -0.05), e[2])
	a.debris(self, r.on(108, 134), 6.0, 14, 4)
	# forty pairs of boots
	for i in 40:
		for s in [-0.09, 0.09]:
			Bits.put(self, _boot(), r.on(103.0 + (i % 10) * 0.62 + s, 118.4 + 0.75 * (i / 10), 0.09), Bits.plain(Color("#1c1613"), 0.7), Vector3(1, 1, 1))
	r.record(self, r.on(101.4, 119.4), "d_boots", "stone", 270.0)
	# --- the tally
	var t: Vector3 = r.on(83.4, 137.0)
	a.block(self, t, Vector3(3.4, 3.3, 0.6), "ae_ashlar", 210.0)
	var f := Basis(Vector3.UP, deg_to_rad(210.0))
	a.slab(self, t + Vector3(0, 2.9, 0) + f * Vector3(0, 0, -0.34), Vector3(2.7, 2.2, 0.08), "ae_board", 210.0, false)
	Bits.words(self, t + Vector3(0, 2.45, 0) + f * Vector3(0, 0, -0.40), 30.0, "DOWN   40", 54)
	_board = Bits.words(self, t + Vector3(0, 1.6, 0) + f * Vector3(0, 0, -0.40), 30.0, "", 54, Color("#e8c98a"))
	r.interact(self, t + f * Vector3(0, 0, -1.3), "Turn", "the tally", func(_gm): _turn(), {"id": "mine:tally", "radius": 2.3, "color": Color("#ffd27a"), "condition": func(): return not open_()})
	a.light(self, t + f * Vector3(0, 3.4, -1.8), Color("#ffb468"), 2.0, 8.0, 90.0)
	r.record(self, r.on(88.4, 139.6), "d_tally", "lectern", 200.0)
	# --- the way out
	var o: Vector3 = r.at(76.0, 13.4, 144.2)
	var yaw := -40.0
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	for s in [-1.0, 1.0]:
		a.block(self, o + b * Vector3(s * 4.4, -3.0, 0), Vector3(3.0, 10.0, 2.4), "ae_ashlar", yaw)
		a.block(self, o + b * Vector3(s * 9.0, -6.0, 0), Vector3(7.0, 10.6, 2.0), "ae_ashlar_dark", yaw)
	a.block(self, o + b * Vector3(0, 5.2, 0), Vector3(12.0, 2.0, 2.6), "ae_ashlar", yaw)
	_gate = a.holder(self, "Gate", o, yaw)
	for i in 9:
		a.slab(_gate, Vector3(-2.6 + i * 0.65, 5.2, 0), Vector3(0.13, 5.6, 0.13), "ae_metal_plain", 0.0, false)
	for i in 4:
		a.slab(_gate, Vector3(0, 1.0 + i * 1.25, 0), Vector3(5.8, 0.14, 0.18), "ae_metal_plain", 0.0, false)
	k.collider(_gate, Vector3(6.0, 6.0, 0.5), Vector3(0, 2.6, 0))
	a.cache(self, r.on(116, 98), 230.0, "d_mine", {"consumable.ember_draught": 2, "mat.deep_iron": 2}, 120, "a foreman's box")
	refresh()

func _boot() -> Mesh:
	var m := CapsuleMesh.new()
	m.radius = 0.055
	m.height = 0.26
	return m

func _beam(p: Vector3, q: Vector3, w: float) -> void:
	var m: MeshInstance3D = a.slab(self, p, Vector3(w, w, p.distance_to(q)), "ae_board", 0.0, false)
	m.look_at_from_position((p + q) * 0.5, q, Vector3.RIGHT if absf((q - p).normalized().y) > 0.98 else Vector3.UP)
	m.visibility_range_end = 220.0

func _frame(p: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	for s in [-1.0, 1.0]:
		a.block(self, p + b * Vector3(s * 2.0, 0, 0), Vector3(0.42, 3.6, 0.42), "ae_board", yaw)
	a.block(self, p + Vector3(0, 3.5, 0), Vector3(4.9, 0.5, 0.5), "ae_board", yaw, false)
	a.slab(self, p + b * Vector3(0, 3.4, -0.9), Vector3(3.5, 3.4, 0.3), "ae_dark", yaw, true)

func _lantern(p: Vector3) -> void:
	a.block(self, p, Vector3(0.2, 2.7, 0.2), "ae_board", 20.0)
	a.slab(self, p + Vector3(0.3, 2.7, 0), Vector3(0.9, 0.12, 0.12), "ae_board", 0.0, false)
	a.slab(self, p + Vector3(0.62, 2.5, 0), Vector3(0.24, 0.34, 0.24), "ae_pane_lit", 0.0, false)
	a.light(self, p + Vector3(0.62, 2.3, 0), Color("#ffb060"), 4.0, 15.0, 130.0)

func _hut(p: Vector3, yaw: float) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	for s in [-1.0, 1.0]:
		a.block(self, p + b * Vector3(s * 2.1, 0, 0), Vector3(0.3, 2.3, 4.0), "ae_ashlar_dark", yaw)
		var top: MeshInstance3D = a.slab(self, p + b * Vector3(s * 1.2, 3.25, 0), Vector3(2.9, 0.16, 4.7), "ae_board", yaw, false)
		top.rotation_degrees.z = -s * 32.0 * (1.0 if yaw == 0.0 else 1.0)
	a.block(self, p + b * Vector3(0, 0, 1.9), Vector3(4.4, 2.5, 0.3), "ae_ashlar_dark", yaw)
	a.block(self, p + b * Vector3(-1.4, 0, -1.9), Vector3(1.5, 2.3, 0.3), "ae_ashlar_dark", yaw)
	a.block(self, p + b * Vector3(1.4, 0, -1.9), Vector3(1.5, 2.3, 0.3), "ae_ashlar_dark", yaw)
	a.slab(self, p + b * Vector3(-0.9, 2.1, -2.35), Vector3(1.2, 2.1, 0.1), "ae_board", yaw + 58.0, false)
	a.slab(self, p + b * Vector3(0.9, 0.5, 0.6), Vector3(0.9, 0.42, 2.0), "ae_board", yaw)
	a.slab(self, p + b * Vector3(0.9, 0.58, 0.6), Vector3(0.86, 0.08, 1.95), "ae_cloth", yaw, false)

func _turn() -> void:
	_n = (_n + 1) % NUMBERS.size()
	_say()
	g.play_chime(0.2)
	if NUMBERS[_n] == 31:
		g.show_toast("Somewhere below, a great many people let go of a breath at the same time.", Color("#ffd8a0"), 5.0)
		g.play_rumble()
		GameState.set_flag("mine.open")
		if a.tween(_gate, "position:y", _gate.position.y - 6.2, 2.4) == null:
			refresh()
		Quests.evaluate()
		g.save_now("")
	else:
		g.show_toast(["Forty up. It has said so for a long time.", "Nine.", "", "None."][_n], Color("#c8bca8"), 3.0)

func _say() -> void: _board.text = "UP       %d" % (31 if open_() else NUMBERS[_n])

func refresh() -> void:
	_say()
	if open_():
		_gate.position.y = 13.4 - 6.2
