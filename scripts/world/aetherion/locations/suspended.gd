extends Node3D
## E. The Suspended District: five sheared pieces of the escarpment held over their own roots by chain,
## and puzzle 2 (Counterweight): the ballast cage that serves all of them.

var r
var k
var g
var a

const SOLVED := "puzzle.a_counterweight.solved"
## name -> [centre (top), radius, piece, scale]
const ISLES := {
	"dock": [Vector3(370, 84, 52), 11.7, "ae_island_a", 1.0],
	"houses": [Vector3(402, 92, 82), 12.6, "ae_island_a", 1.08],
	"archive": [Vector3(345, 98, 92), 10.8, "ae_island_b", 1.09],
	"nest": [Vector3(378, 108, 118), 10.8, "ae_island_b", 1.09],
	"garden": [Vector3(372, 72, 84), 6.9, "ae_island_c", 1.1],
}
## Where the island stands over the rock, and the peg its chains run to.
const PEGS := {"dock": Vector2(372, 60), "houses": Vector2(404, 88), "archive": Vector2(346, 98), "nest": Vector2(380, 126), "garden": Vector2(374, 92)}
const SHAFT := Vector3(374, 0, 71)
const LANDINGS := {6: ["garden", 72.0], 4: ["dock", 84.0], 3: ["houses", 92.0], 1: ["archive", 98.0]}

var cage: Node3D
var ballast: Array[Node3D] = []
var ropes: Array[Node3D] = []
var _busy := false

func build() -> void:
	r.add_zone("The Suspended District", Vector3(326, 44, 34), Vector3(424, 190, 140), "zone.aetherion.suspended")
	for id in ISLES:
		_isle(id)
	_ways()
	_cage()
	_dock()
	_garden()
	_houses()
	_archive()
	_nest()

func _isle(id: String) -> void:
	var e: Array = ISLES[id]
	var c: Vector3 = e[0]
	var rad: float = e[1]
	a.piece(self, e[2], c + Vector3(0, -0.1, 0), 40.0 * ISLES.keys().find(id), {"s": e[3], "solid": false})
	a.disc(self, c + Vector3(0, 0.06, 0), rad, 1.2, a.mat("ae_pave"))
	k.collider(self, Vector3(rad * 1.2, 9.0, rad * 1.2), c + Vector3(0, -5.6, 0))
	# One central tie-bar and four chains, each to a ringbolt you can see.
	var pg: Vector2 = PEGS[id]
	var gy: float = r.terrain.height_at(pg.x, pg.y)
	a.piece(self, "ae_anchor", Vector3(pg.x, gy - 0.4, pg.y), 20.0, {"s": 0.9})
	for i in range(4):
		var t := TAU * (i + 0.5) / 4.0 + 0.3
		var rim := c + Vector3(cos(t), 0, sin(t)) * (rad + 0.1) + Vector3(0, -0.6, 0)
		a.piece(self, "ae_anchor", rim + Vector3(0, 0.4, 0) - Vector3(cos(t), 0, sin(t)) * 1.0, 0.0, {"s": 0.32})
		a.chain(self, rim, Vector3(pg.x + cos(t) * 1.2, gy + 2.6, pg.y + sin(t) * 1.2), 1.4, 1.15)

## Rails round an island, open only where a way arrives (`gaps`: points the ways lead toward).
func _edge(id: String, gaps: Array, n := 14, broken := 0.25) -> void:
	var c: Vector3 = ISLES[id][0]
	var rad: float = float(ISLES[id][1]) - 0.35
	var half := 1.95 / rad
	var cuts: Array[float] = []
	for q: Vector3 in gaps:
		cuts.append(fposmod(atan2(q.z - c.z, q.x - c.x), TAU))
	cuts.sort()
	for i in range(cuts.size()):
		var from := cuts[i] + half
		var to := (cuts[i + 1] if i + 1 < cuts.size() else cuts[0] + TAU) - half
		var m := maxi(1, int(round((to - from) / TAU * n)))
		for q in range(m):
			var t0 := lerpf(from, to, float(q) / m)
			var t1 := lerpf(from, to, (q + 1.0) / m)
			a.rail(self, c + Vector3(cos(t0) * rad, 0.05, sin(t0) * rad), c + Vector3(cos(t1) * rad, 0.05, sin(t1) * rad), broken)

func _toward(id: String, q: Vector3, back := 0.6) -> Vector3:
	var c: Vector3 = ISLES[id][0]
	var d := Vector3(q.x - c.x, 0, q.z - c.z).normalized()
	return c + d * (float(ISLES[id][1]) - back) + Vector3(0, 0.06, 0)

func _ways() -> void:
	# From the plaza to the dock, over nothing at all.
	a.gangway(self, Vector3(370, 84.06, 31.4), Vector3(370, 84.06, 41.4), 4.2)
	for x in [366.9, 373.1]:
		a.piece(self, "ae_turret", Vector3(x, 83.8, 30.6), 0.0, {"s": 0.75})
		a.chain(self, Vector3(x, 89.4, 30.8), Vector3(x + (0.6 if x < 370.0 else -0.6), 85.2, 41.6), 0.8, 0.7)
	# gangways from the cage shaft
	a.gangway(self, Vector3(374, 84.06, 62.2), Vector3(374, 84.06, 68.7), 2.6)
	a.gangway(self, Vector3(374, 72.06, 73.3), Vector3(373.6, 72.06, 78.2), 2.6)
	for e in [[1.0, 92.06], [-1.0, 98.06]]:      # a landing outside the masts, railed on its free sides
		var m := Vector3(374 + 3.7 * e[0], e[1], 71)
		a.slab(self, m, Vector3(2.9, 0.4, 3.6))
		for s in [-1.0, 1.0]:
			var long := 2.9 if s < 0.0 else 1.0      # the gangway leaves on the south side
			var mid := m + Vector3(-e[0] * (1.45 - long * 0.5), 0, 1.7 * s)
			a.ramp(self, mid + Vector3(-long * 0.5, 1.5, 0), mid + Vector3(long * 0.5, 1.5, 0), 0.2, 1.6)
			a.slab(self, mid + Vector3(0, 1.05, 0), Vector3(long, 0.1, 0.1), "ae_metal_plain", 0.0, false)
	var h0 := Vector3(378.6, 92.06, 71.5)
	a.gangway(self, h0, _toward("houses", h0), 2.6)
	var a0 := Vector3(369.4, 98.06, 71.6)
	a.gangway(self, a0, _toward("archive", a0), 2.6)
	# the archive to the nest: a stair hung in the air
	var s0 := _toward("archive", ISLES["nest"][0], 0.9)
	var s1 := _toward("nest", ISLES["archive"][0], 0.9)
	a.flight(self, s0, s1, 3.6)
	for t in [0.3, 0.7]:
		var m := s0.lerp(s1, t) + Vector3(0, -1.0, 0)
		a.chain(self, m, Vector3(364, 40, 108), 0.6, 0.8)

func _cage() -> void:
	# Four guide masts from the garden to above the archive, tied across, standing on the mid pinnacle.
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var p := SHAFT + Vector3(2.55 * sx, 58.0, 2.55 * sz)
			a.block(self, p, Vector3(0.34, 48.0, 0.34), "ae_metal_plain")
	for y in [66.0, 78.6, 88.4, 95.4, 105.6]:
		for s in [-1.0, 1.0]:
			a.slab(self, SHAFT + Vector3(0, y, 2.55 * s), Vector3(5.2, 0.26, 0.26), "ae_metal_plain", 0.0, false)
			a.slab(self, SHAFT + Vector3(2.55 * s, y, 0), Vector3(0.26, 0.26, 5.2), "ae_metal_plain", 0.0, false)
	for t in range(4):
		var q := Vector3(cos(TAU * t / 4.0 + 0.78), 0, sin(TAU * t / 4.0 + 0.78))
		a.chain(self, SHAFT + q * 3.7 + Vector3(0, 60.0, 0), Vector3(373, 46, 78) + q * 5.0 + Vector3(0, -6.0, 0), 0.5, 0.9)
	a.piece(self, "ae_liftshed", SHAFT + Vector3(0, 103.8, 0), 0.0, {"solid": false})
	a.piece(self, "ae_sheave", SHAFT + Vector3(0, 107.6, 0), 0.0, {"solid": false})
	cage = Node3D.new()
	add_child(cage)
	a.piece(cage, "ae_cage", Vector3(0, 0.02, 0), 0.0, {"solid": false})
	k.collider(cage, Vector3(4.2, 0.25, 4.2), Vector3(0, -0.1, 0))
	a.light(cage, Vector3(0, 3.4, 0), Color("#ffd49a"), 1.2, 7.0)
	for i in range(3):
		var v := 1 << i
		var p := Vector3([-1.45, 1.45, -1.45][i], 0.02, [-1.4, -1.4, 1.4][i])
		var w: Node3D = a.piece(cage, "ae_weight", p, 0.0, {"s": 0.42 + 0.12 * i, "solid": false})
		ballast.append(w)
		for q in range(v):     # each weight carries its value in studs
			k.sphere(w, 0.09, Vector3((q % 2) * 0.3 - (0.15 if v > 1 else 0.0), 0.72 - (q / 2) * 0.3, -0.54), a.mat("ae_gold"))
		r.interact(cage, p + Vector3(0, 0, 0), "Drop or stow", ["the one-stud weight", "the two-stud weight", "the four-stud weight"][i], func(gm):
			GameState.set_flag("puzzle.a_counterweight.load", _load() ^ v)
			gm.play_chime(0.2 + 0.15 * i)
			gm.show_toast("Ballast aboard: %d." % _load())
			refresh(), {"id": "ballast:%d" % v, "radius": 1.5, "height": 1.3, "color": Color("#ffe2a0")})
	r.interact(cage, Vector3(1.4, 0, 1.4), "Loose the brake", "of the ballast cage", func(gm): _ride(gm), {"id": "ballast:ride", "radius": 1.6, "color": Color("#ffd27a")})
	# A hand winch at every landing hauls the cage to whoever is waiting.
	for key in LANDINGS:
		var y: float = LANDINGS[key][1]
		var p: Vector3 = {6: Vector3(371.0, y + 0.06, 79.6), 4: Vector3(370.8, y + 0.06, 60.9), 3: Vector3(391.8, y + 0.06, 80.4), 1: Vector3(355.4, y + 0.06, 86.4)}[key]
		a.piece(self, "ae_winch", p, 0.0, {"s": 0.6})
		r.interact(self, p, "Haul in", "the ballast cage", func(gm):
			GameState.set_flag("puzzle.a_counterweight.at", y)
			GameState.set_flag("puzzle.a_counterweight.load", key)
			gm.play_rumble()
			gm.show_toast("The cage comes to you, ballast and all.")
			refresh(), {"id": "ballast:call%d" % key, "radius": 2.0})

func _load() -> int:
	return int(GameState.get_flag("puzzle.a_counterweight.load", 4))

func _at() -> float:
	return float(GameState.get_flag("puzzle.a_counterweight.at", 84.0))

func _ride(gm) -> void:
	if _busy:
		return
	var n := _load()
	if not LANDINGS.has(n):
		gm.play_rumble()
		gm.show_toast("The cage strains, finds no landing at %d, and settles back." % n)
		return
	var y: float = LANDINGS[n][1]
	if absf(y - _at()) < 0.5:
		gm.show_toast("It is already balanced here.")
		return
	_busy = true
	cage.position = SHAFT + Vector3(0, _at() + 0.06, 0)
	GameState.set_flag("puzzle.a_counterweight.at", y)
	var pp: Vector3 = gm.player.global_position
	gm.player.global_position = Vector3(pp.x, _at() * 0.0 + cage.position.y + 0.95, pp.z)
	gm.play_rumble()
	gm.play_motion([Vector3(pp.x, y + 0.06 + 0.95, pp.z)], 1.5 + absf(y - cage.position.y) * 0.22, func():
		_busy = false
		if n == 1 and not GameState.has_flag(SOLVED):
			GameState.set_flag(SOLVED)
			gm.show_toast("Almost empty, the cage finds the highest landing.", Color("#ffe0a0"))
		refresh(), [cage])

func _dock() -> void:
	var c: Vector3 = ISLES["dock"][0]
	_edge("dock", [Vector3(370, 0, 30), Vector3(374, 0, 62.9)], 16)
	a.piece(self, "ae_house_s", c + Vector3(-6.4, 0.05, 0.6), 270.0, {"s": 0.8, "tilt": Vector3(0, 0, 2.5)})
	a.piece(self, "ae_crane", c + Vector3(8.2, 0.05, 4.0), 240.0)
	a.Interior.bunch(k, self, [["ik_crate", c + Vector3(6.4, 0.05, 6.4), 24.0, 1.1], ["ik_crate", c + Vector3(7.4, 0.05, 1.0), 70.0], ["ik_barrel", c + Vector3(5.0, 0.05, 7.4)]])
	a.lamp(self, c + Vector3(1.2, 0.05, 8.2), true, 1.4, 9.0)
	a.lamp(self, c + Vector3(3.4, 0.05, -8.6), false)
	# The rule of the cage, cut where the porters stood. Weather has had the last lines.
	k.inscription(self, c + Vector3(7.2, 1.7, -3.4), 90.0 + 160.0, "WHAT EACH LANDING BEARS\n\nTHE GARDEN  •••  •••\nTHE DOCK  ••  ••\nTHE HOUSES  one less than here\nTHE ARCHIVE  the least that is not nothing", Vector2(4.2, 2.2), 26, Color("#f0dcae"), a.mat("ae_metal_plain"))
	a.block(self, c + Vector3(7.35, 0, -3.35), Vector3(4.2, 0.6, 0.5), "ae_ashlar", 250.0)
	r.record(self, c + Vector3(4.4, 0.05, 0.4), "a_ballast_rule", "note", 200.0)
	a.shards(self, c + Vector3(-2.6, 0.0, -6.4), 0.8)

func _garden() -> void:
	var c: Vector3 = ISLES["garden"][0]
	_edge("garden", [Vector3(373.6, 0, 77.4)], 10, 0.4)
	a.sod(self, c + Vector3(0.6, 0.06, 1.6), 4.7, 900)
	a.sod(self, c + Vector3(3.4, 0.05, -2.2), 2.4, 260, [Vector3(0.2, 0.8, 1.1)])
	a.tree(self, c + Vector3(1.8, 0, 2.2), 1.25, 0)
	a.tree(self, c + Vector3(-3.0, 0, 0.6), 0.8, 2)
	for i in range(7):
		var t := TAU * i / 7.0
		a.ivy(self, c + Vector3(cos(t) * 7.0, 0.2, sin(t) * 7.0), rad_to_deg(-t) - 90.0, 1.2, "hc_ivy_curtain" if i % 2 == 0 else "hc_ivy_tress")
		a.heath(self, c + Vector3(cos(t + 0.4) * 4.9, 0.06, sin(t + 0.4) * 4.9), 1.25, i)
	a.disc(self, c + Vector3(-0.4, 0.5, -2.4), 1.4, 0.7, a.mat("ae_pave"), 1.15, 16)
	a.water(self, c + Vector3(-0.4, 0.36, -2.4), Vector2(2.4, 2.4), Vector2.ZERO, 0.1, true)
	a.piece(self, "ae_bench", c + Vector3(-3.6, 0.05, 3.4), 40.0)
	a.cache(self, c + Vector3(3.6, 0.05, -1.4), 60.0, "hanging_garden", {"consumable.ember_draught": 1, "quest.a_brass_lens": 1}, 70)
	r.record(self, c + Vector3(-2.2, 0.05, 4.2), "a_gardener", "note", 160.0)

func _houses() -> void:
	var c: Vector3 = ISLES["houses"][0]
	_edge("houses", [Vector3(378.6, 0, 71.5)], 18)
	a.piece(self, "ae_house_c", c + Vector3(4.6, -0.1, -6.2), 200.0, {"s": 0.82, "tilt": Vector3(3, 0, -2)})
	a.piece(self, "ae_house_r", c + Vector3(2.4, -0.1, 7.2), 10.0, {"s": 0.85, "tilt": Vector3(-2, 0, 3)})
	a.debris(self, c + Vector3(-2, 0, 5.0), 3.5, 7, 71, c.y + 0.05)
	a.sod(self, c + Vector3(-5.6, 0.06, 6.0), 3.0, 380)
	a.heath(self, c + Vector3(-4.0, 0.08, 7.4), 1.1, 1)
	a.tree(self, c + Vector3(-5.6, 0, 6.4), 0.9, 1)
	a.lamp(self, c + Vector3(-5.0, 0.05, -9.4), true, 1.4, 10.0)
	a.Interior.bunch(k, self, [["ik_table_med", c + Vector3(-2.4, 0.05, -1.6), 25.0], ["ik_chair", c + Vector3(-2.8, 0.05, -2.8), 25.0], ["ik_chair", c + Vector3(-1.8, 0.05, -0.4), 205.0]])
	r.record(self, c + Vector3(-1.0, 0.05, -2.6), "a_dropped_supper", "note", 20.0)
	a.shards(self, c + Vector3(9.0, 0, 1.4), 1.0)

func _archive() -> void:
	var c: Vector3 = ISLES["archive"][0]
	_edge("archive", [Vector3(369.4, 0, 71.6), ISLES["nest"][0]], 14)
	# A record tower cut in half; its lower room still shuts.
	var h := c + Vector3(-3.0, 0.05, 0.4)
	a.ring(self, h, 8, func(i): return "door" if i == 6 else ("window" if i % 2 == 0 else "blind"), 5.2, 5.0)
	a.disc(self, h + Vector3(0, 5.5, 0), 5.4, 0.5, a.mat("ae_ashlar"))
	a.piece(self, "ae_column_b", h + Vector3(3.4, 5.4, 2.2), 20.0, {"s": 0.5})
	a.debris(self, h + Vector3(0, 0, 0), 3.4, 5, 72, h.y + 5.45)
	a.light(self, h + Vector3(0, 3.6, 0), Color("#ffc890"), 1.4, 8.0)
	a.Interior.bunch(k, self, [["ik_cabinet", h + Vector3(-3.9, 0, 0), 270.0, 0.9], ["ik_cabinet", h + Vector3(-2.6, 0, -2.8), 225.0, 0.9], ["ik_rack", h + Vector3(-2.4, 0, 3.0), 315.0, 0.8]])
	r.record(self, h + Vector3(-1.6, 0, -0.6), "a_tether_survey", "lectern", 90.0)
	a.cache(self, h + Vector3(0.4, 0, 3.2), 0.0, "tether_archive", {"quest.a_brass_lens": 1}, 90)
	a.lamp(self, c + Vector3(6.6, 0.05, 3.6), true, 1.3, 9.0)

func _nest() -> void:
	var c: Vector3 = ISLES["nest"][0]
	_edge("nest", [ISLES["archive"][0]], 14, 0.15)
	for i in range(6):
		var t := TAU * i / 6.0 + 0.5
		a.piece(self, "ae_column" if i != 2 else "ae_column_b", c + Vector3(cos(t) * 7.4, 0.05, sin(t) * 7.4), i * 60.0, {"s": 0.75})
	a.disc(self, c + Vector3(0, 6.7, 0), 8.6, 0.6, a.mat("ae_ashlar"), 6.2, 36)
	a.disc(self, c + Vector3(0, 0.45, 0), 4.2, 0.6, a.star_floor(4.2, {"worn_amt": 0.5}))
	a.cache(self, c + Vector3(5.2, 0.05, 2.8), 60.0, "crows_nest", {"consumable.ember_draught": 2, "quest.a_brass_lens": 1}, 140, "the lookout's chest")
	r.record(self, c + Vector3(-3.0, 0.45, 1.8), "a_lookout", "note", 60.0)
	a.lamp(self, c + Vector3(-5.6, 0.05, 5.4), true, 1.4, 10.0)

func refresh() -> void:
	if cage == null:
		return
	if not _busy:
		var to := SHAFT + Vector3(0, _at() + 0.06, 0)
		if is_inside_tree() and cage.position.y > 1.0 and cage.position.distance_to(to) > 0.5:
			a.tween(cage, "position", to, 1.6)
		else:
			cage.position = to
	for i in range(3):
		ballast[i].scale = Vector3.ONE * (0.42 + 0.12 * i) * (1.0 if _load() & (1 << i) else 0.35)
