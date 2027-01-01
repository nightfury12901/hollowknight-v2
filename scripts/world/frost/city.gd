extends Node3D
## The Forgotten City: three streets, one over the other, whose people are remembered better than they are known. Narrow stone fronts, tall
## shutters, a lamp still burning here and there. Up through it is the way to the palace, and the way is iced shut until the two great
## lights (the Spires, the Sanctum) are both lit.

const Memory := preload("res://scripts/world/far/memory.gd")
var r
var k
var g
var a
var ice: Node3D
var page
var folk
var seals: Array = []

func build() -> void:
	r.waystone(self, r.at(-9, 34, 268), 150.0, "The Forgotten City")
	# --- retaining walls, with the stairs through them
	for e in [[34.0, 302.4, [0, -40], 60, 0.62], [44.0, 340.4, [0, 40], 64, 0.62], [54.0, 378.2, [0], 60, 0.86]]:
		for i in 9:
			var x: float = -64.0 + i * 16.0
			var open := false
			for q in e[2]:
				open = open or absf(x - q) < 10.0
			if absf(x) > e[3] or open:
				continue
			a.piece(self, "wall_a", r.at(x, e[0], e[1]), 0.0, {"s": Vector3(1.0, e[4], 1.0), "solid": false, "vis": 600.0})
		for q in e[2]:
			for s in [-1.0, 1.0]:
				a.piece(self, "tower_f" if absf(q) > 1 else "tower_b", r.at(q + s * (7.0 if absf(q) > 1 else 9.0), e[0], e[1] + 0.6), 0.0, {"s": Vector3(0.55, 0.72, 0.55) if absf(q) > 1 else Vector3(0.74, 0.72, 0.74), "vis": 700.0})
	for e in [[0, 34, 287.4, 44, 305.4, 8.4], [-40, 34, 287.4, 44, 305.4, 8.4], [0, 44, 326.4, 54, 343.8, 8.4], [40, 44, 326.4, 54, 343.8, 8.4]]:
		a.flight(self, r.at(e[0], e[1], e[2]), r.at(e[0], e[3], e[4]), e[5], true)
		for i in 4:      # what it stands on
			var h: float = 10.0 * (0.18 + 0.2 * i)
			a.block(self, r.at(e[0], e[1] - 0.6, e[2] + 5.0 + 3.4 * i), Vector3(e[5] + 0.7, h + 0.1, 3.4), "ae_ashlar_dark")
	a.flight(self, r.at(0, 20.1, 233.5), r.at(0, 34, 264.5), 9.0)
	# --- houses. x, z, kind, yaw, height share
	for e in [[-54, 270, "house_b", 180], [-43, 269, "house_a", 180], [-33, 270, "house_c", 180], [-22, 269, "house_b", 180], [22, 270, "house_c", 180], [32, 269, "house_b", 180], [43, 270, "house_a", 180], [54, 269, "house_c", 180],
			[-54, 293, "house_c", 0], [-25, 293, "house_b", 0], [-14.5, 294, "house_a", 0], [15, 293, "house_c", 0], [25, 294, "house_b", 0], [36, 293, "house_a", 0], [47, 294, "house_b", 0], [56, 293, "house_c", 0]]:
		_house(e[2], e[0], 34.0, e[1], e[3])
	for e in [[-58, 310, "house_b", 180], [-22, 311, "house_c", 180], [-13, 310, "house_a", 180], [13, 311, "house_b", 180], [24, 310, "house_c", 180], [58, 311, "house_a", 180],
			[-58, 331, "house_a", 0], [-47, 332, "house_c", 0], [-36, 331, "house_b", 0], [-14, 332, "house_c", 0], [14, 331, "house_a", 0], [25, 332, "house_c", 0]]:
		_house(e[2], e[0], 44.0, e[1], e[3])
	for e in [[-54, 348, "house_c", 180], [-26, 349, "house_b", 180], [-15, 348, "house_a", 180], [16, 349, "house_c", 180], [27, 348, "house_b", 180], [54, 349, "house_a", 180],
			[-30, 370, "house_c", 0], [-19, 369, "house_b", 0], [19, 370, "house_a", 0], [30, 369, "house_c", 0], [42, 370, "house_b", 0], [54, 369, "house_a", 0]]:
		_house(e[2], e[0], 54.0, e[1], e[3])
	# --- the square in the middle of it
	var sq: Vector3 = r.at(0, 44, 316.6)
	a.disc(self, sq + Vector3(0, 0.22, 0), 8.0, 0.4, a.m("floor"))
	a.disc(self, sq + Vector3(0, 0.75, 0), 4.2, 0.6, a.m("ashlar_dark"))
	a.piece(self, "hooded", sq + Vector3(0, 0.7, 0), 0.0, {"s": 1.7, "vis": 500.0})
	for i in 4:
		var t := PI * 0.25 + i * PI * 0.5
		a.piece(self, "lamp", sq + Vector3(cos(t), 0, sin(t)) * 8.6)
		a.light(self, sq + Vector3(cos(t), 0.5, sin(t)) * 8.6 + Vector3(0, 3.6, 0), Color("#ffb668"), 1.5, 10.0, 90.0)
	for e in [[-8, 34, 283], [30, 34, 283], [-34, 34, 283], [-34, 44, 321], [34, 44, 321], [-10, 54, 360], [32, 54, 360], [10, 54, 360]]:
		a.piece(self, "lamp", r.at(e[0], e[1], e[2]))
		a.light(self, r.at(e[0], e[1] + 4.0, e[2]), Color("#ffb668"), 1.4, 11.0, 90.0)
	for e in [[-9.0, 47.4, 303.8, 0], [9.0, 47.4, 303.8, 0], [-9.0, 58.6, 341.6, 0], [9.0, 58.6, 341.6, 0]]:
		a.flag(self, r.at(e[0], e[1], e[2] - 4.2), 0.0, 1.8, 6.0)
	for e in [[-60, 34, 282, 80], [60, 34, 282, 100], [-63, 44, 321, 80], [63, 44, 321, 100], [-59, 54, 359, 80], [59, 54, 359, 100]]:      # the ends of the streets
		a.piece(self, "wall_b", r.at(e[0], e[1], e[2]), 90.0, {"s": Vector3(2.2, 0.7, 1.0), "vis": 500.0})
	for x in [-1.0, 1.0]:
		for i in 6:
			a.rail(self, r.at(x * (6.0 + i * 9.0), 34, 262.4), r.at(x * (15.0 + i * 9.0), 34, 262.4), 0.25)
	registry()
	letter_house()
	# --- shut
	ice = a.holder(self, "Ice", r.at(0, 54, 373.6))
	for i in 9:
		a.piece(ice, "crystal_%d" % [2, 0, 1][i % 3], Vector3(-6.4 + i * 1.6, -0.6, 0.4 * (i % 3)), i * 50.0, {"s": [0.95, 1.3, 1.4][i % 3], "solid": false, "vis": 400.0})
	var body: StaticBody3D = k.collider(ice, Vector3(15, 9, 2.4), Vector3(0, 4, 0))
	body.name = "Stop"
	for i in 2:
		var h: Node3D = a.holder(self, "Seal%d" % i, r.at(-9.4 + 18.8 * i, 54, 370.5))
		a.block(h, Vector3.ZERO, Vector3(1.3, 2.2, 1.3), "ae_metal_plain")
		var gem: Node3D = a.piece(h, "crystal_0", Vector3(0, 2.0, 0), 0.0, {"s": 0.4, "solid": false, "swap": {"ae_pane_ice": "fb_violet"} if i else {}})
		seals.append([gem, a.light(h, Vector3(0, 3.6, 0), Color("#58b8ff") if i == 0 else Color("#8a4dff"), 2.6, 9.0, 110.0)])
	r.interact(self, r.at(0, 54, 371.4), "Look at", "the ice", func(gm): gm.show_toast("It has grown across the stair from both sides and met. There are two hollows in it, one the shape of the Spires, one the shape of a mountain.", Color("#a8d8ff"), 6.0),
		{"id": "city:ice", "radius": 3.4, "color": Color("#8fd0ff"), "condition": func(): return not open_()})
	r.record(self, r.at(5.6, 54, 367.5), "f_gate", "stone", 0.0)
	r.record(self, r.at(8.6, 34, 270), "f_city", "stone", 330.0)
	r.record(self, r.at(-7.4, 44, 314.5), "f_square", "stone", 30.0)
	a.cache(self, r.at(-57.0, 34, 283), 90.0, "f_city_a", {"consumable.ember_draught": 1, "mat.rime_glass": 1}, 70, "a strongbox")
	a.cache(self, r.at(56.0, 54, 359), 270.0, "f_city_b", {"mat.memory_shard": 1}, 90, "a trunk packed for a journey")
	folk = preload("res://scripts/world/folk.gd").new()
	add_child(folk)
	folk.setup(r, g)
	folk.add("ae_scholar_b", [[r.at(-9.5, 44, 317), "Idle", 30, 60]], {"id": "nameless", "title": "a woman at a window" if false else "the woman on the step", "dye": Color(0.62, 0.76, 0.95)})
	folk.add("vh_wood_c", [[r.at(12, 34, 281), "Idle", 20, 250], [r.at(24, 34, 283), "Idle", 20, 90]], {"title": "a man with a key", "dye": Color(0.62, 0.76, 0.95), "says": ["It's this one. No. It's this one.", "I had a door. It was green. People said it was too green.", "If you find a green door, tell her I'm late."]})
	folk.add("vh_weaver_b", [[r.at(-30, 34, 285), "Idle", 25, 200], [r.at(-14, 34, 283), "Idle", 14, 20]], {"title": "a woman sweeping", "dye": Color(0.62, 0.76, 0.95), "says": ["Mind, it's wet.", "He'll be in for his supper. I've forgotten who.", "It keeps coming down. You'd think they'd have run out."]})
	folk.add("ae_keeper_b", [[r.at(30, 54, 361), "Idle", 30, 200]], {"title": "the lamplighter", "dye": Color(0.62, 0.76, 0.95), "says": ["Three lenses. Everybody forgets the third, that's how you lose a lens.", "It goes when you stop looking at it. Most things do.", "I light forty lamps. There's nine."]})
	refresh()

func _house(kind: String, x: float, y: float, z: float, yaw: float) -> void:
	var j := fposmod(sin(x * 12.7 + z * 3.1) * 43758.0, 1.0)
	a.piece(self, kind, r.at(x, y, z), yaw, {"s": Vector3(1.0, 0.86 + 0.34 * j, 1.0), "vis": 700.0, "swap": {"ae_pane_lit": "fb_glass"} if j < 0.35 else {}})

## The Hall of Names' poor relation: who lived where, until the clerk forgot how to write.
func registry() -> void:
	var c: Vector3 = r.at(48.5, 44.2, 322)
	a.room(self, c, Vector3(14.0, 6.0, 12.0), [{"side": "w", "center": 0.0, "width": 2.6, "height": 3.6}], "ae_ashlar", "ae_floor", true, 0.8)
	a.piece(self, "hall_b", c + Vector3(0, 6.2, 0), 90.0, {"s": Vector3(1.0, 0.62, 0.92), "solid": false, "vis": 700.0})
	for e in [[-5, -5.4, 0], [-1.6, -5.4, 0], [1.8, -5.4, 0], [5.2, -5.4, 0], [-5, 5.4, 180], [-1.6, 5.4, 180], [1.8, 5.4, 180]]:
		a.piece(self, "jars", c + Vector3(e[0], 0, e[1]), e[2], {"s": Vector3(1.0, 1.1, 1.0), "swap": {"ae_pane_ice": "ae_cloth"}})
	a.slab(self, c + Vector3(4.6, 0.95, 0), Vector3(1.4, 0.12, 4.0), "ae_board")
	a.block(self, c + Vector3(4.8, 0, 0), Vector3(0.9, 0.84, 3.6), "ae_board")
	a.light(self, c + Vector3(0, 4.2, 0), Color("#ffc07a"), 2.0, 13.0, 60.0)
	a.light(self, c + Vector3(4.2, 1.8, 0.8), Color("#ffb060"), 0.9, 5.0, 40.0)
	r.record(self, c + Vector3(3.2, 0, -1.2), "f_register", "lectern", 90.0)
	# the page that has been worn blank: what was on it, as somebody wrote it
	var p := c + Vector3(3.0, 0, 1.6)
	a.block(self, p, Vector3(1.0, 0.9, 1.5), "ae_board")
	page = Memory.put(self, r, "register", p + Vector3(0, 1.0, 0), {"mode": "keep", "reach": 4.5, "need": func(): return GameState.has_flag("npc.nameless.asked"),
		"on_change": func(on): if on and g.story != null and not g.motion_lock: g.show_toast("\"Middle Street, 2: Ylva Brandt, bells, and her daughter Sif.\"  And on another day, under it, only: \"Ylva Brandt.\"", Color("#cfe4f4"), 9.0)})
	a.slab(page.then, p + Vector3(0, 1.02, 0), Vector3(0.62, 0.10, 0.90), "ae_rug", 0.0, false)
	for i in 7:
		a.slab(page.then, p + Vector3(-0.02 * (i % 3), 1.045, -0.36 + 0.12 * i), Vector3([0.44, 0.38, 0.46, 0.30, 0.42, 0.0, 0.24][i] + 0.01, 0.012, 0.022), "ae_metal_plain", 0.0, false)
	page.ready_()

func letter_house() -> void:
	var c: Vector3 = r.at(-49, 54.2, 361)
	a.room(self, c, Vector3(9.0, 4.2, 9.0), [{"side": "e", "center": 0.0, "width": 2.0, "height": 2.9}], "ae_ashlar", "ae_floor", true, 0.7)
	a.piece(self, "house_b", c + Vector3(0, 4.6, 0), 90.0, {"s": Vector3(1.15, 0.8, 1.18), "solid": false, "vis": 700.0})
	a.block(self, c + Vector3(-4.1, 0, 0), Vector3(0.8, 2.2, 2.4), "ae_ashlar_dark")
	a.slab(self, c + Vector3(-1.0, 0.8, -2.4), Vector3(1.8, 0.1, 1.0), "ae_board")
	a.block(self, c + Vector3(-1.0, 0, -2.5), Vector3(1.4, 0.7, 0.6), "ae_board")
	a.block(self, c + Vector3(2.9, 0, 3.2), Vector3(2.2, 0.5, 1.4), "ae_board")
	a.slab(self, c + Vector3(2.9, 0.66, 3.2), Vector3(2.1, 0.18, 1.3), "ae_rug", 0.0, false)
	a.light(self, c + Vector3(0, 3.0, 0), Color("#a8c8e8"), 1.0, 8.0, 50.0)
	r.interact(self, c + Vector3(-1.0, 0, -1.2), "Put down", "the letter", func(gm): gm.start_dialogue("letter_end"), {"id": "letter:table", "radius": 2.4, "color": Color("#ffd89a"),
		"condition": func(): return GameState.item_count("quest.f_letter") > 0 and not GameState.has_flag("letter.done")})

func open_() -> bool: return GameState.has_flag("spires.lit") and GameState.has_flag("sanctum.lit")

func refresh() -> void:
	for i in 2:
		var on: bool = GameState.has_flag(["spires.lit", "sanctum.lit"][i])
		seals[i][0].visible = on
		seals[i][1].visible = on
	if open_():
		a.gone(ice, true)
	if folk != null: folk.refresh()

var _melt := 0.0
func tick(delta: float) -> void:
	folk.tick(delta)
	if ice.visible and open_() and g.player.global_position.distance_to(ice.global_position) < 40.0 and not g.motion_lock:
		_melt += delta
		for i in 2:
			seals[i][0].visible = true
			seals[i][1].visible = true
		if _melt > 0.6:
			ice.position.y -= delta * 3.4
			if _melt < 0.7: g.play_rumble()
		if _melt > 3.6:
			a.gone(ice, true)
