extends Node3D
## D. The Celestial Observatory: the domed rotunda over the city, the great orrery, its works below, and
## puzzle 1 (Celestial Alignment): three instruments turned to three horizons.

var r
var k
var g
var a

const C := Vector3(374, 110.3, -132)
const LOW := 98.0
const SOLVED := "puzzle.a_align.solved"
const BEAM := "observatory.a_beam"
## Dial: angle round the room (yaw), title, and the eighth-turn (x 45 degrees of camera yaw) it must face.
const DIALS := [
	{"at": 60.0, "title": "the First Glass", "text": "THE ROAD\nWE CAME BY", "want": 3, "start": 6},
	{"at": 0.0, "title": "the Second Glass", "text": "THE MOUNTAIN THAT\nGIVES THE WATER", "want": 2, "start": 0},
	{"at": 300.0, "title": "the Third Glass", "text": "THE SEAT\nNEVER FILLED", "want": 5, "start": 7},
]

var arms: Array[Node3D] = []
var beams: Array[Node3D] = []
var rings: Array[Node3D] = []
var gears: Array[Node3D] = []
var sky: ShaderMaterial
var floor_mat: ShaderMaterial
var core: Node3D
var great_beam: Node3D
var works_light: OmniLight3D
var _speed := 0.0

func build() -> void:
	r.add_zone("The Celestial Observatory", Vector3(334, 100, -178), Vector3(414, 220, -98), "zone.aetherion.observatory")
	r.add_zone("The Great Orrery", C + Vector3(-19, -0.6, -19), C + Vector3(19, 36, 19), "zone.aetherion.orrery")
	r.add_zone("The Orrery Works", Vector3(358, 96, -148), Vector3(398, 109.2, -116), "zone.aetherion.works")
	_shell()
	_orrery()
	_dials()
	_gallery()
	_works()
	_terrace()
	_crown()
	_study()

## The Crown of Glass: what stands over the dome and marks the Observatory from every part of the region.
const STAGE := 45.0
const BIGGER := 1.25
const STAR := 45.0 + 34.0 * BIGGER
var sky_rings: Array[Node3D] = []
var star_heart: Node3D

func _crown() -> void:
	for i in range(8):
		var yaw := 22.5 + 45.0 * i
		a.piece(self, "ae_sky_rib", C, yaw, {"solid": false})
		var d := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(23.8, 0, 0)
		k.collider(self, Vector3(4.0, 18.0, 3.4), C + d + Vector3(0, 8.0, 0), Vector3(0, yaw, 0))
	var sw := {"ae_gold": "ae_far_gold", "ae_glass": "ae_far_glass", "ae_lapis": "ae_far_glass"}
	var top := C + Vector3(0, STAGE, 0)
	a.piece(self, "ae_sky_stage", top, 0.0, {"solid": false, "s": BIGGER, "swap": sw})
	a.piece(self, "ae_sky_dome", top, 205.0, {"solid": false, "s": BIGGER, "swap": sw})
	var glass: Node3D = a.piece(self, "ae_great_glass", top + Vector3(0, 7.2, 0) * BIGGER, 205.0, {"solid": false, "s": BIGGER, "swap": sw})
	glass.rotation_degrees.z = 33.0
	# meridian (fixed), horizon and ecliptic (turn with the orrery)
	for e in [[1.2, Vector3(90, -61, 0)], [1.0, Vector3(14, 0, 9)], [0.80, Vector3(-24, 40, 0)]]:
		var ring := Node3D.new()
		ring.position = C + Vector3(0, STAR, 0)
		ring.rotation_degrees = e[1]
		ring.scale = Vector3.ONE * float(e[0]) * BIGGER
		add_child(ring)
		for i in range(24):
			a.piece(ring, "ae_sky_ring", Vector3.ZERO, 15.0 * i, {"solid": false, "shadow": false, "swap": {"ae_gold": "ae_far_gold", "ae_bronze": "ae_far_glass"}})
		sky_rings.append(ring)
	star_heart = a.piece(self, "ae_sky_star", C + Vector3(0, STAR, 0), 20.0, {"s": 1.4, "solid": false, "shadow": false, "swap": sw})
	a.beam(self, C + Vector3(0, STAR, 0), C + Vector3(0, STAR + 150.0, 0), 1.6, 0.4, Color("#cfe0ff"), 0.4)

func _shell() -> void:
	floor_mat = a.star_floor(19.4, {"gloss": 0.85, "rays": 24.0, "worn_amt": 0.35})
	a.disc(self, C, 19.7, 0.9, floor_mat, 8.0, 64)
	var low := func(i: int) -> String:
		if i in [0, 5, 10, 15]:
			return "arch"
		return "window" if i % 2 == 1 else "blind"
	a.ring(self, C, 20, low, 9.0, 0.0, {"ae_lime": "ae_lime"})
	a.ring(self, C + Vector3(0, 9.0, 0), 20, func(i): return "window", 8.4)
	a.piece(self, "ae_great_dome", C + Vector3(0, 17.4, 0), 0.0, {"solid": false, "swap": {"ae_lapis": "ae_far_glass", "ae_gold": "ae_far_gold"}})
	sky = a.sky_vault(self, C + Vector3(0, 17.2, 0), 18.9, 17.0, 0.0, 3.7)
	a.disc(self, C + Vector3(0, 17.5, 0), 20.6, 0.5, a.mat("ae_ashlar"), 18.4, 40)
	for i in range(20):      # engaged columns inside
		var d := Basis(Vector3.UP, TAU * (i + 0.5) / 20.0) * Vector3(0, 0, -17.9)
		a.piece(self, "ae_column", C + d, 0.0, {"s": Vector3(0.85, 1.12, 0.85), "swap": {"ae_lime": "ae_lime_in"}})
	for e in [[180.0, 21.6], [0.0, 21.6], [90.0, 21.6], [270.0, 21.6]]:     # porches
		var d := Basis(Vector3.UP, deg_to_rad(e[0])) * Vector3(0, 0, -1)
		a.ramp(self, C + d * 23.0 + Vector3(0, -0.3, 0), C + d * 19.0, 5.0)
		a.slab(self, C + d * 20.6 + Vector3(0, -0.02, 0), Vector3(5.6, 0.6, 3.2), "ae_pave", e[0], false)
	for i in range(6):       # navy banners between the windows
		var yaw := 36.0 + 60.0 * i + (12.0 if i in [1, 4] else 0.0)
		var d := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, 0, -17.2)
		a.banner(self, C + d + Vector3(0, 16.2, 0), yaw + 180.0, 2.0, 7.4)
	for i in range(5):
		var d := Basis(Vector3.UP, TAU * i / 5.0 + 0.3) * Vector3(0, 0, -14.4)
		a.light(self, C + d + Vector3(0, 6.0, 0), Color("#ffc88c"), 1.7, 13.0, 90.0)
	a.beam(self, C + Vector3(0, 9.0, 0), C + Vector3(0, 35.0, 0), 5.0, 3.4, Color("#ffe3b8"), 0.26)

func _orrery() -> void:
	var hub := C + Vector3(0, 9.4, 0)
	core = a.piece(self, "ae_core", hub, 0.0, {"solid": false})
	a.piece(self, "ae_column", Vector3(C.x, LOW + 0.2, C.z), 0.0, {"s": Vector3(2.15, 1.36, 2.15), "swap": {"ae_lime": "ae_dark"}, "solid": false})
	k.collider(self, Vector3(2.4, 11.0, 2.4), Vector3(C.x, LOW + 5.5, C.z))
	k.collider(self, Vector3(2.6, 9.0, 2.6), C + Vector3(0, 4.0, 0))
	for i in range(3):
		var p := Node3D.new()
		p.position = hub
		p.rotation_degrees = [Vector3(64, 0, 0), Vector3(40, 90, 0), Vector3(20, 40, 0)][i]
		add_child(p)
		a.piece(p, "ae_ring_%d" % i, Vector3.ZERO, 0.0, {"s": 1.22, "solid": false})
		rings.append(p)
	# rail round the well, open at the inspection stage
	for i in range(14):
		if i == 10 or i == 11:
			continue
		var t0 := TAU * i / 14.0
		var t1 := TAU * (i + 1) / 14.0
		a.rail(self, C + Vector3(cos(t0), 0, -sin(t0)) * 8.5, C + Vector3(cos(t1), 0, -sin(t1)) * 8.5, 0.0)
	a.light(self, hub + Vector3(0, 0, 3.4), Color("#9fc0ff"), 1.6, 14.0, 90.0)
	# the inspection stage: rides the well once the orrery turns
	var stage := Node3D.new()
	add_child(stage)
	a.disc(stage, Vector3.ZERO, 2.1, 0.3, a.star_floor(2.1, {"worn_amt": 0.2}), 0.0, 24)
	for i in range(8):
		if i in [1, 2]:
			continue
		var t := TAU * i / 8.0
		a.slab(stage, Vector3(cos(t) * 2.0, 1.1, sin(t) * 2.0), Vector3(0.1, 1.1, 0.1), "ae_metal_plain", 0.0, false)
	var top := C + Vector3(0, 0.02, 5.7)
	var bottom := Vector3(C.x, LOW + 0.3, C.z + 5.7)
	stage.position = top
	a.lift(self, stage, bottom, top, "observatory:stage", "the inspection stage", 4.2, {"exit_top": Vector3(0, 0, 3.6), "exit_bottom": Vector3(0, 0, 3.6),
		"condition": func() -> bool: return GameState.has_flag(SOLVED), "blocked": "The stage is pinned to the great rings. While they are still, so is it."})

func _dials() -> void:
	for i in range(3):
		var e: Dictionary = DIALS[i]
		var d := Basis(Vector3.UP, deg_to_rad(e["at"])) * Vector3(0, 0, -1)
		var p := C + d * 13.0
		a.piece(self, "ae_dial", p, 0.0)
		var arm: Node3D = a.piece(self, "ae_dial_arm", p + Vector3(0, 1.45, 0), 0.0, {"solid": false})
		arms.append(arm)
		beams.append(a.beam(self, p + Vector3(0, 2.6, 0), C + Vector3(0, 9.4, 0), 0.14, 0.3, Color("#cfe0ff"), 0.7))
		k.inscription(self, p + d * 1.9 + Vector3(0, 0.95, 0), float(e["at"]), String(e["text"]), Vector2(2.0, 0.95), 32, Color("#f0dcae"), a.mat("ae_metal_plain"))
		a.block(self, p + d * 2.15 + Vector3(0, 0, 0), Vector3(2.1, 0.55, 0.4), "ae_ashlar_dark", e["at"])
		r.interact(self, p - d * 1.5, "Turn", String(e["title"]), func(gm): _turn(i, gm), {"id": "align:%d" % i, "radius": 2.2, "color": Color("#a8c8ff"),
			"condition": func() -> bool: return not GameState.has_flag(SOLVED), "blocked": "It has found its horizon."})
	# compass let into the floor by the south door: the eight winds, so a bearing can be read off
	for i in range(8):
		var d := Basis(Vector3.UP, TAU * i / 8.0) * Vector3(0, 0, -1)
		var l: Label3D = k.sign_text(self, C + d * 10.2 + Vector3(0, 0.03, 0), 45.0 * i, ["N", "NW", "W", "SW", "S", "SE", "E", "NE"][i], 70, Color("#e8c27c"))
		l.rotation_degrees.x = -90.0
		l.outline_size = 0
		l.shaded = true
	r.record(self, C + Vector3(-3.4, 0, 15.6), "a_alignment_rule", "lectern", 20.0)

func _pos(i: int) -> int:
	return int(GameState.get_flag("puzzle.a_align.d%d" % i, DIALS[i]["start"]))

func _turn(i: int, gm) -> void:
	var v := (_pos(i) + 1) % 8
	GameState.set_flag("puzzle.a_align.d%d" % i, v)
	gm.play_chime(0.15 + 0.1 * i)
	var names := ["north", "north-west", "west", "south-west", "south", "south-east", "east", "north-east"]
	if v == int(DIALS[i]["want"]):
		gm.show_toast("The glass swings %s. Light runs along it to the hub." % names[v], Color("#cfe0ff"))
	else:
		gm.show_toast("The glass swings %s." % names[v])
	if range(3).all(func(q): return _pos(q) == int(DIALS[q]["want"])):
		GameState.set_flag(SOLVED)
		gm.play_rumble()
		gm.show_toast("Three horizons meet. The Great Orrery begins to turn.", Color("#ffe0a0"))
	refresh()

func _gallery() -> void:
	# The upper deck: a ring walk under the dome, by a spiral in the north-west pier.
	var y := 9.3
	a.disc(self, C + Vector3(0, y, 0), 18.2, 0.45, a.mat("ae_floor"), 15.0, 48)
	for i in range(24):
		if i in [2]:
			continue
		var t0 := TAU * i / 24.0
		var t1 := TAU * (i + 1) / 24.0
		a.rail(self, C + Vector3(cos(t0), 0, -sin(t0)) * 15.2 + Vector3(0, y, 0), C + Vector3(cos(t1), 0, -sin(t1)) * 15.2 + Vector3(0, y, 0), 0.0)
	var sc := C + Vector3(cos(TAU * 2.5 / 24.0), 0, -sin(TAU * 2.5 / 24.0)) * 13.0
	a.spiral(self, sc, 1.75, C.y + y, 1.5, -37.5 - 180.0)
	a.piece(self, "ae_scope", C + Vector3(-11.6, y, -11.6), 45.0, {"s": 0.8})
	a.piece(self, "ae_globe", C + Vector3(11.8, y, 11.8), 0.0, {"s": 0.8})
	a.Interior.bunch(k, self, [["ik_desk", C + Vector3(-12.0, y, 11.4), 45.0, 0.9], ["ik_cabinet", C + Vector3(16.6, y, 5.4), 285.0, 0.9]])
	# The intact chart: the Open Hand in gold wire, three stars bright. It answers the city's broken one.
	var h := Node3D.new()
	h.position = C + Vector3(-16.9, y + 2.0, 0)
	h.rotation_degrees.y = 90.0
	add_child(h)
	a.slab(h, Vector3(0, 1.4, 0), Vector3(3.0, 2.8, 0.12), "ae_ashlar_dark", 0.0, false)
	var sock: Array = load("res://scripts/world/aetherion/locations/orison.gd").STAR_SOCKETS
	for i in range(7):
		var q := Vector3(sock[i].x * 0.62, -sock[i].y * 0.62, 0.1)
		var big := i in [1, 2, 6]
		var s: MeshInstance3D = k.sphere(h, 0.13 if big else 0.05, q, a.mat("ae_live" if big else "ae_gold"))
		s.scale.z = 0.4
		var hub := Vector3(0.0, 0.25, 0.08)
		var wire := k.cyl(h, 0.012, 0.012, q.distance_to(hub), (q + hub) * 0.5, a.mat("ae_gold"), false, 6) as Node3D
		wire.basis = Basis(Quaternion(Vector3.UP, (q - hub).normalized()))
	r.record(self, C + Vector3(-15.9, y, 1.9), "a_intact_chart", "note", 90.0)
	var o := get_parent().get_node_or_null("Orison")
	if o != null:
		o._star_piece(C + Vector3(12.0, y + 0.85, -11.6), 3)
		a.piece(self, "ae_star_table", C + Vector3(12.0, y, -11.6), 0.0, {"s": 0.75})
	a.cache(self, C + Vector3(0.0, y, -16.4), 180.0, "upper_deck", {"consumable.ember_draught": 1}, 60)

## The working furniture of the watch: books, charts and instruments round the wall, clear of the dials, the
## doors and the stair.
func _study() -> void:
	var P = a.Props
	if not P.on():
		return
	var at := func(yaw: float, rad: float, y := 0.0) -> Vector3: return C + Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, 0, -rad) + Vector3(0, y, 0)
	for y in [112.0, 118.5, 203.0, 209.5, 330.0, 336.5]:
		P.shelf(k, self, at.call(y, 16.9), y + 180.0, int(y))
	P.wall(k, self, "cabinet", at.call(127.0, 16.8), 307.0, {"s": Vector3(1.12, 1.02, 0.7)})
	a.Interior.bunch(k, self, [["ik_desk", at.call(141.0, 15.3), 321.0, 1.0], ["ik_desk", at.call(222.0, 15.3), 42.0, 1.0], ["ik_chair", at.call(141.0, 14.1), 141.0], ["ik_chair", at.call(222.0, 14.1), 222.0]])
	P.desk(k, self, at.call(141.0, 15.3, 0.93), 321.0, 0)
	P.desk(k, self, at.call(222.0, 15.3, 0.93), 42.0, 1)
	P.put(k, self, "astrolabe", at.call(141.0, 15.3, 0.96), 156.0, {"s": 1.4})
	P.put(k, self, "globe", at.call(236.0, 14.9), 20.0, {"s": 1.25})
	P.put(k, self, "armillary", at.call(250.0, 14.9), 70.0, {"s": 1.5})
	P.put(k, self, "armillary", at.call(30.0, 14.9), 10.0, {"s": 1.7})
	for y in [104.0, 195.0, 257.0, 38.0]:
		P.put(k, self, "candleholders", at.call(y, 15.6), y, {"v": 2, "s": 2.0, "solid": true})
		P.light(k, self, at.call(y, 15.2, 2.0), 1.1, 8.0)
	# The upper deck: the older books, and a seat for the one who watched.
	for y in [70.0, 110.0, 155.0, 162.0, 200.0, 250.0]:
		P.shelf(k, self, at.call(y, 17.3, 9.3), y + 180.0, int(y) + 3)
	P.put(k, self, "armillary", at.call(25.0, 16.3, 9.3), 205.0, {"s": 1.8})
	P.put(k, self, "chest", at.call(177.0, 17.0, 9.3), 357.0)
	# The works.
	var c := Vector3(C.x, LOW + 0.25, C.z)
	for e in [["barrel", 4.0, 12.0, 0.0, 1.15], ["barrel", 5.0, 11.6, 40.0, 1.1], ["crate", -3.6, 12.2, 15.0, 1.3], ["bucket", -2.4, 11.9, 0.0, 1.0], ["chest", 11.6, 5.0, 250.0, 1.1]]:
		P.put(k, self, e[0], c + Vector3(e[1], 0, e[2]), e[3], {"s": e[4]})
	# Outside: junipers in the lee of the dome, and low growth at the foot of the wall.
	var t := Vector3(374, 110.02, -138)
	for e in [[-27.0, 14.0, 0.62], [28.0, 1.0, 0.7], [-22.0, -22.0, 0.55], [14.0, -29.0, 0.66]]:
		P.put(null, self, "juniper", t + Vector3(e[0], -0.2, e[1]), float(e[0]) * 9.0, {"s": e[2], "solid": false})
		k.collider(self, Vector3(1.0, 5.0, 1.0), t + Vector3(e[0], 2.4, e[1]))
	var rg := RandomNumberGenerator.new()
	rg.seed = 77
	for id in ["shrub_a", "empodium", "heliophila", "grass_b"]:
		var xf := []
		for i in range({"shrub_a": 14, "empodium": 60, "heliophila": 40, "grass_b": 160}[id]):
			var y := rg.randf() * 360.0
			if absf(fposmod(y + 45.0, 90.0) - 45.0) < 14.0:
				continue
			var p: Vector3 = at.call(y, 22.9 + rg.randf() * (0.9 if id == "shrub_a" else 1.5))
			xf.append(Transform3D(Basis(Vector3.UP, rg.randf() * TAU).scaled(Vector3.ONE * rg.randf_range(0.8, 1.4) * (0.8 if id == "shrub_a" else 1.4)), Vector3(p.x, 110.0, p.z)))
		P.scatter(self, id, xf, 90.0 if id == "shrub_a" else 45.0, id == "shrub_a")

func _works() -> void:
	var c := Vector3(C.x, LOW, C.z)
	a.disc(self, c + Vector3(0, 0.25, 0), 14.4, 0.8, a.mat("ae_floor_dark"))
	a.ring(self, c + Vector3(0, 0.25, 0), 14, func(i): return "arch" if i in [4, 10] else "blind", 11.3, 0.0, {"ae_lime": "ae_dark"})
	a.disc(self, c + Vector3(0, 11.4, 0), 14.6, 0.5, a.mat("ae_ashlar_dark"), 8.0, 40)
	works_light = a.light(self, c + Vector3(0, 6.0, 5.0), Color("#8fb0ff"), 2.4, 15.0, 90.0)
	for e in [[-7.0, 6.0], [8.0, -5.0], [-6.0, -8.0]]:
		a.light(self, c + Vector3(e[0], 4.0, e[1]), Color("#ffb878"), 1.4, 9.0)
	# The drive train: great wheels standing in the floor, weights hung from the vault.
	for e in [[Vector3(-7.4, 2.2, -3.4), 25.0, 3.0], [Vector3(6.6, 1.8, -6.4), -40.0, 2.4], [Vector3(-4.0, 1.4, -9.0), 75.0, 1.9]]:
		var p := Node3D.new()
		p.position = c + (e[0] as Vector3)
		p.rotation_degrees.y = e[1]
		add_child(p)
		var w: Node3D = a.piece(p, "ae_sheave", Vector3.ZERO, 0.0, {"s": float(e[2]) / 1.8, "solid": false})
		gears.append(w)
		k.collider(p, Vector3(0.8, 3.0, float(e[2]) * 1.5), Vector3(0, 0, 0))
	for e in [Vector3(9.4, 0, 2.2), Vector3(-9.6, 0, 3.0), Vector3(3.0, 0, -10.6)]:
		a.chain(self, c + e + Vector3(0, 11.0, 0), c + e + Vector3(0, 4.4, 0), 0.0, 0.8)
		a.piece(self, "ae_weight", c + e + Vector3(0, 2.6, 0), 20.0, {"s": Vector3(1.4, 1.5, 1.4)})
	a.piece(self, "ae_winch", c + Vector3(9.6, 0.25, 7.6), 230.0)
	a.Interior.bunch(k, self, [["ik_pipe", c + Vector3(-10.6, 0.25, 7.0), 45.0], ["ik_rack", c + Vector3(-11.0, 0.25, -6.6), 60.0], ["ik_table_med", c + Vector3(6.4, 0.25, 10.4), 30.0]])
	# The great glass: gathers what the orrery finds and throws it at the Crown.
	var gl := c + Vector3(10.2, 0.25, -2.6)
	a.piece(self, "ae_scope", gl + Vector3(0.6, 0, 0), 235.0, {"s": 1.5})
	a.lever(self, gl + Vector3(-2.6, 0, 1.4), 250.0, "Throw", "the great glass", func(gm):
		var on := not GameState.has_flag(BEAM)
		GameState.set_flag(BEAM, on)
		gm.play_rumble()
		gm.show_toast("Overhead, the dome looses its light toward the mountain." if on else "The light folds back into the glass.", Color("#cfe0ff"))
		refresh(), {"id": "observatory:glass", "color": Color("#cfe0ff")})
	k.inscription(self, gl + Vector3(-3.4, 2.4, -1.6), -110.0, "TO THE CROWN", Vector2(2.2, 0.6), 38, Color("#f0dcae"), a.mat("ae_metal_plain"))
	r.record(self, c + Vector3(4.6, 0.25, 9.0), "a_orrery_works", "note", 200.0)
	# The last watch slept here: two arches open on low cells.
	for e in [[1.0, "w"], [-1.0, "e"]]:
		var s: float = e[0]
		var cell := c + (Basis(Vector3.UP, TAU * (4.0 if s > 0.0 else 10.0) / 14.0) * Vector3(0, 0, -1)) * 17.6 + Vector3(0, 0.25, 0)
		_cell(cell, 360.0 * (4.0 if s > 0.0 else 10.0) / 14.0, s > 0.0)
	a.shards(self, c + Vector3(-9.4, 0.2, -1.0), 1.0, true, 30.0)
	a.shards(self, c + Vector3(-11.0, 0.2, 1.6), 0.9)

func _cell(p: Vector3, yaw: float, sleeping: bool) -> void:
	var h := Node3D.new()
	h.position = p
	h.rotation_degrees.y = yaw
	add_child(h)
	a.room(h, Vector3.ZERO, Vector3(6.6, 4.6, 6.0), [{"side": "s", "center": 0.0, "width": 4.2, "height": 4.4}], "ae_ashlar_dark", "ae_floor_dark", true, 0.8, "ae_room_cell")
	a.light(h, Vector3(0, 3.2, -0.6), Color("#ffbe80"), 1.2, 7.0)
	if sleeping:
		a.Interior.bunch(k, h, [["ik_sacks", Vector3(-2.2, 0, -1.8), 0.0], ["ik_sacks", Vector3(2.0, 0, -1.6), 80.0], ["ik_crate", Vector3(0.4, 0, -2.2), 10.0]])
		r.record(h, Vector3(-0.8, 0, -2.0), "a_last_watch", "note", 0.0)
	else:
		a.Interior.bunch(k, h, [["ik_cabinet", Vector3(-1.6, 0, -2.6), 180.0], ["ik_barrel", Vector3(2.4, 0, -2.2)]])
		a.cache(h, Vector3(1.0, 0, -2.2), 180.0, "orrery_cell", {"quest.a_brass_lens": 1}, 80)

func _terrace() -> void:
	var c := Vector3(374, 110.02, -138)
	for i in range(40):
		var t0 := TAU * i / 40.0
		var t1 := TAU * (i + 1) / 40.0
		var p0 := c + Vector3(cos(t0), 0, sin(t0)) * 34.6
		var p1 := c + Vector3(cos(t1), 0, sin(t1)) * 34.6
		var m := (p0 + p1) * 0.5
		if absf(m.x - 374.0) < 6.0 and m.z > c.z:
			continue     # the stair from the city
		if absf(r.terrain.height_at(m.x, m.z) - 110.0) < 1.4:
			a.rail(self, p0, p1, 0.12)
	for e in [["ae_quadrant", -24.0, -20.0, 60.0, 1.2], ["ae_globe", -26.0, 6.0, 0.0, 1.1], ["ae_star_table", 25.0, 8.0, 0.0, 1.0], ["ae_scope", -12.0, -31.0, 20.0, 1.0]]:
		var p := c + Vector3(e[1], 0, e[2])
		a.disc(self, p + Vector3(0, 0.25, 0), 2.6, 0.6, a.mat("ae_pave"), 0.0, 20)
		a.piece(self, e[0], p + Vector3(0, 0.25, 0), e[3], {"s": e[4]})
	for i in range(4):
		var t := TAU * (i + 0.5) / 4.0
		a.piece(self, "ae_tower", c + Vector3(cos(t) * 28.5, -0.6, sin(t) * 26.0 + 5.0), 22.0 * i, {"s": 0.62}) if i != 2 else a.piece(self, "ae_tower_b", c + Vector3(cos(t) * 28.5, -0.6, sin(t) * 26.0 + 5.0), 50.0, {"s": 0.62})
	for e in [[8.6, 32.6], [-8.6, 32.6], [16.0, 24.0], [-16.0, 24.0], [0.0, -31.0]]:
		a.lamp(self, c + Vector3(e[0], 0, e[1]), true, 1.4, 10.0)
	a.tree(self, c + Vector3(-19.0, -0.1, 20.0), 1.0, 0)
	a.tree(self, c + Vector3(20.0, -0.1, 19.0), 1.1, 1)
	a.piece(self, "ae_bench", c + Vector3(27.0, 0, -8.0), 270.0)
	r.record(self, c + Vector3(22.0, 0, -25.0), "a_crown_sighting", "note", 40.0)
	great_beam = a.beam(self, C + Vector3(0, STAR, 0), Vector3(499, 128, -10), 1.4, 0.7, Color("#cfe0ff"), 0.6)

func refresh() -> void:
	var ok := GameState.has_flag(SOLVED)
	for i in range(arms.size()):
		var yaw := deg_to_rad(45.0 * _pos(i))
		if is_inside_tree():
			var from := arms[i].rotation.y
			arms[i].create_tween().tween_property(arms[i], "rotation:y", from + wrapf(yaw - from, -PI, PI), 0.8).set_trans(Tween.TRANS_SINE)
		else:
			arms[i].rotation.y = yaw
		beams[i].visible = ok or _pos(i) == int(DIALS[i]["want"])
	sky.set_shader_parameter("awake", 1.0 if ok else 0.0)
	floor_mat.set_shader_parameter("live", 0.55 if ok else 0.0)
	a.paint(core, "ae_lens", "ae_live" if ok else "ae_lens")
	a.paint(star_heart, "ae_lens", "ae_live")
	great_beam.visible = GameState.has_flag(BEAM)

func tick(delta: float) -> void:
	_speed = move_toward(_speed, 1.0 if GameState.has_flag(SOLVED) else 0.0, delta * 0.25)
	if _speed <= 0.0:
		return
	for i in range(rings.size()):
		rings[i].rotate_y(delta * [0.16, -0.22, 0.31][i] * _speed)
		rings[i].rotate_object_local(Vector3.UP, delta * [0.2, 0.26, -0.34][i] * _speed)
	sky_rings[1].rotate_y(delta * 0.05 * _speed)
	sky_rings[2].rotate_y(delta * -0.08 * _speed)
	for i in range(gears.size()):
		gears[i].rotate_x(delta * [0.35, -0.44, 0.6][i] * _speed)
