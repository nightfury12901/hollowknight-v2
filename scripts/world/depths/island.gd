extends Node3D
## The Unreachable Island. Seven iron rings going up into the air, one for each power; and at the top, somebody mending a boot.
## (docs/story/CHAPTER_8_THE_ISLAND.md. The game never tells the player that they can go.)

const Bits := preload("res://scripts/world/depths/bits.gd")
const FOOT := Vector3(-136, 40.0, 150)
const TOP := Vector3(-136, 152.0, 150)
const STEPS := [[-129, 58, 143], [-143, 74, 146], [-138, 90, 159], [-128, 106, 153], [-134, 122, 141], [-146, 137, 150]]
const POWERS := [["ability.shadow_hand", "Reach"], ["ability.tether", "Pull"], ["ability.star_step", "Step"], ["ability.ember", "Burn"], ["ability.tide", "Rise"], ["ability.echo", "Remember"], ["ability.sever", "Cut"]]
var r
var k
var g
var a
var folk
var _wash: Array = []

func ready_now() -> bool: return GameState.has_flag("powers.back")

func build() -> void:
	var f: Vector3 = r.at(FOOT.x, FOOT.y, FOOT.z)
	a.disc(self, f + Vector3(0, 0.15, 0), 5.0, 0.4, a.m("ashlar"), 0.0, 24)
	a.block(self, f + Vector3(-3.0, 0, 2.4), Vector3(1.2, 1.4, 1.2), "ae_ashlar_dark", 30.0)
	a.chain(self, f + Vector3(-3.0, 1.3, 2.4), f + Vector3(0.6, 0.25, 3.0), 0.3, 0.7)      # snapped
	r.record(self, f + Vector3(2.8, 0.1, 2.6), "d_chain", "stone", 200.0)
	for i in STEPS.size():
		var p: Vector3 = r.at(STEPS[i][0], STEPS[i][1], STEPS[i][2])
		a.stack(self, p, 3.0, 9.0 + 2.0 * (i % 3), i + 20)
		k.collider(self, Vector3(4.6, 1.0, 4.6), p - Vector3(0, 0.5, 0))
		_ring(p + Vector3(0, 6.2, 0), i)
	_ring(f + Vector3(0, 7.4, 0), 6)
	for i in 7:
		var here: Vector3 = f if i == 0 else r.at(STEPS[i - 1][0], STEPS[i - 1][1], STEPS[i - 1][2])
		var next: Vector3 = r.at(STEPS[i][0], STEPS[i][1], STEPS[i][2]) if i < 6 else r.at(TOP.x + 6.0, TOP.y, TOP.z - 6.0)
		r.interact(self, here + Vector3(0, 0.6, 0), POWERS[i][1], ["the first ring", "the second ring", "the third ring", "the fourth ring", "the fifth ring", "the sixth ring", "the last ring"][i], func(gm):
			gm.play_chime(0.25 + 0.08 * i)
			if gm.combat != null: gm.combat.fx.flash(here + Vector3(0, 5.8, 0), Color("#e05a4a"), 5.0, 14.0)
			gm.play_motion([here.lerp(next, 0.35) + Vector3(0, 5.0, 0), next + Vector3(0, 3.0, 0), next + Vector3(0, 0.95, 0)], 2.4, func(): if i == 6: gm.save_now("")), {"id": "island:%d" % i, "radius": 2.6, "color": Color("#e88a7a"), "condition": func(): return ready_now()})
	top()

func _ring(p: Vector3, i: int) -> void:
	var t := TorusMesh.new()
	t.inner_radius = 1.05
	t.outer_radius = 1.25
	t.rings = 36
	t.ring_segments = 8
	Bits.put(self, t, p, a.m("metal_plain"), Vector3.ONE, Vector3(70 + 9 * i, 40 * i, 0)).visibility_range_end = 400.0

func top() -> void:
	var c: Vector3 = r.at(TOP.x, TOP.y, TOP.z)
	a.stack(self, c, 14.0, 34.0, 5)
	k.collider(self, Vector3(22, 1.0, 22), c - Vector3(0, 0.5, 0))
	k.collider(self, Vector3(16, 1.0, 27), c - Vector3(0, 0.5, 0))
	k.collider(self, Vector3(27, 1.0, 16), c - Vector3(0, 0.5, 0))
	var sky = preload("res://scripts/world/aetherion/aetherion_art.gd").new(r, k)
	sky.sod(self, c, 12.0, 220, [[c, 2.6]] if false else [])
	# the tent
	var t := c + Vector3(-5.6, 0, 4.0)
	for s in [-1.0, 1.0]:
		var q: MeshInstance3D = a.slab(self, t + Vector3(s * 0.85, 1.35, 0), Vector3(2.5, 0.05, 3.4), "ae_cloth", 0.0, false)
		q.rotation_degrees.z = -s * 52.0
		a.slab(self, t + Vector3(0, 2.35, s * 1.8), Vector3(0.09, 2.4, 0.09), "ae_board", 0.0, false)
	a.slab(self, t + Vector3(0.2, 0.18, 0), Vector3(0.9, 0.12, 2.0), "ae_rug", 0.0, false)
	# the pot
	var p := c + Vector3(-1.0, 0, 2.6)
	for i in 7:
		Bits.put(self, _stone(), p + Vector3(cos(TAU * i / 7), 0.05, sin(TAU * i / 7)) * 0.55, a.m("crag"), Vector3.ONE * 0.9)
	a.fire(self, p + Vector3(0, 0.05, 0), 0.5, 2.2)
	for i in 3:
		var an := TAU * i / 3.0
		var leg: MeshInstance3D = a.slab(self, p, Vector3(0.05, 0.05, 1.7), "ae_board", 0.0, false)
		leg.look_at_from_position(p + Vector3(cos(an) * 0.4, 0.7, sin(an) * 0.4), p + Vector3(0, 1.5, 0), Vector3.UP)
	var pot: MeshInstance3D = k.sphere(self, 0.26, p + Vector3(0, 0.72, 0), a.m("dark"))
	pot.scale.y = 0.8
	for e in [[0.9, 3.9], [-2.6, 3.4]]:
		k.cyl(self, 0.22, 0.26, 0.42, c + Vector3(e[0], 0.21, e[1]), a.m("board"), true, 10)
	# the washing
	for x in [2.5, 9.0]:
		a.slab(self, c + Vector3(x, 2.5, 5.6), Vector3(0.1, 2.5, 0.1), "ae_board")
	a.slab(self, c + Vector3(5.75, 2.42, 5.6), Vector3(6.5, 0.02, 0.02), "ae_dark", 0.0, false)
	for e in [[3.4, 0.7, 0.9, "#a89c84"], [4.7, 1.2, 1.7, "#7e1a1c"], [6.3, 0.6, 0.8, "#8a8478"], [7.5, 0.9, 1.0, "#a89c84"]]:
		var qd := PlaneMesh.new()
		qd.size = Vector2(e[1], e[2])
		qd.orientation = PlaneMesh.FACE_Z
		var m := Bits.plain(Color(e[3]), 0.95)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		var h: Node3D = a.holder(self, "Wash%d" % _wash.size(), c + Vector3(e[0], 2.4, 5.6))
		Bits.put(h, qd, Vector3(0, -float(e[2]) * 0.5, 0), m).visibility_range_end = 400.0
		_wash.append(h)
	a.light(self, c + Vector3(0, 9, 0), Color("#ffe8c8"), 5.0, 26.0, 300.0)
	r.interact(self, c + Vector3(6.0, 0.6, -6.0), "Go down", "the way you came", func(gm):
		gm.fade_transition(func(): gm._place_player(r.at(FOOT.x, FOOT.y + 1.0, FOOT.z), PI)), {"id": "island:down", "radius": 2.0})
	folk = preload("res://scripts/world/folk.gd").new()
	add_child(folk)
	folk.setup(r, g)
	folk.add("first_kael", [[c + Vector3(-2.6, 0.44, 3.3), "Sit", 250, 250, {"not": {"flag": "island.gone"}}]], {"id": "first_kael", "title": "The First Kael"})
	folk.refresh()

func _stone() -> Mesh:
	var s := SphereMesh.new()
	s.radius = 0.14
	s.height = 0.2
	s.radial_segments = 8
	s.rings = 4
	return s

func refresh() -> void:
	for w in _wash: w.visible = not GameState.has_flag("ending.hollow_crown")      # taken in
	if folk != null: folk.refresh()

func tick(d: float) -> void:
	folk.tick(d)
	var t := Time.get_ticks_msec() * 0.001
	for i in _wash.size():
		_wash[i].rotation.x = 0.16 + 0.14 * sin(t * 1.3 + i * 0.8) + 0.05 * sin(t * 3.1 + i)
