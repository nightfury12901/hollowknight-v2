extends Node3D
## Emberfall Valley: Hearth, a living town between two rivers of fire. It is the happiest place since Hearthward.
## The night it burns is hearth_fire.gd; afterwards the same streets stand as shells.

const Folk := preload("res://scripts/world/folk.gd")
var r
var k
var g
var a
var folk
var folk_after
var houses := {}           # id -> {"node", "shell", "door", "at"}
var night
var water: MeshInstance3D
var warm: Array = []

## x, z, yaw (the door looks that way), kind, the colour people call it by
const HOUSES := {"runa": [-54, 168, 270, "hovel_c", "the house with the red door"], "bexa": [-2, 203, 20, "hovel_b", "the smithy"], "mill": [-46, 149, 180, "hovel_a", "the miller's"],
	"weaver": [-24, 148, 180, "hovel_c", "the weaver's"], "well": [-64, 188, 270, "hovel_b", "the well-keeper's"], "inn": [-50, 209, 320, "hovel_a", "the inn"],
	"baker": [-27, 216, 0, "hovel_c", "the baker's"], "cards": [13, 163, 90, "hovel_b", "the card-player's"], "healer": [16, 190, 90, "hovel_c", "the healer's"]}

func door(id: String) -> Vector3:
	var h: Array = HOUSES[id]
	return r.on(h[0], h[1]) + Basis(Vector3.UP, deg_to_rad(h[2])) * Vector3(0, 0, -5.2)

func build() -> void:
	# the gate in the town wall; from here on it is called home
	a.piece(self, "gate", r.on(2, 140.5, -0.3), 0.0, {"s": 0.42})
	for e in [[-46, 141, -8, 140.5, 6], [12, 140.5, 26, 141, 2]]:
		a.bays(self, r.on(e[0], e[1], -1.0), r.on(e[2], e[3], -1.0), ["blind", "window", "blind", "blind", "window", "blind"].slice(0, e[4]), 6.0)
	for id in HOUSES:
		var h: Array = HOUSES[id]
		var p: Vector3 = r.on(h[0], h[1], 0.05)
		var whole: Node3D = a.holder(self, "House_" + id)
		a.piece(whole, h[3], p, h[2], {"vis": 420.0})
		var l: OmniLight3D = a.light(whole, door(id) + Vector3(0, 2.8, 0), Color("#ffb066"), 1.5, 8.5, 80.0)
		warm.append(l)
		var shell: Node3D = a.holder(self, "Shell_" + id)
		a.piece(shell, "shell_b" if h[3] == "hovel_b" else "shell_a", p, h[2], {"vis": 420.0})
		a.piece(shell, "beam", p + Vector3(1.0, 0.4, 0.6), h[2] + 40.0, {"solid": false})
		a.fire(shell, p + Vector3(-1.2, 0.2, 0.8), 0.45)
		houses[id] = {"node": whole, "shell": shell, "door": door(id), "at": p}
	# the square: a cistern that everybody leans on
	a.disc(self, r.on(-24, 182, 0.32), 11.5, 0.6, a.m("floor"))
	a.disc(self, r.on(-24, 182, 1.35), 3.6, 1.2, a.m("ashlar"), 2.9)
	water = a.water(self, r.on(-24, 182, 1.05), Vector2(5.8, 5.8), Vector2.ZERO, 0.1, true)
	a.piece(self, "guardian", r.on(-24, 182, 0.4), 0.0, {"s": 0.62, "solid": false})
	k.collider(self, Vector3(4.6, 4, 4.6), r.on(-24, 182, 2.0))
	for e in [[-35, 172], [-13, 172], [-35, 193], [-13, 193], [2, 148], [-40, 160], [6, 176], [-10, 220]]:
		a.piece(self, "lamp", r.on(e[0], e[1]))
	for e in [[-35, 172], [-13, 193], [2, 148], [6, 176]]:
		warm.append(a.light(self, r.on(e[0], e[1], 3.5), Color("#ffae62"), 1.7, 10.0))
	# market, stores, washing
	for e in [[-14, 165, 200], [-20, 163, 170], [-8, 170, 240]]:
		k.InteriorArt.prop(k, self, "ik_crate", r.on(e[0] + 2.4, e[1] + 0.6), e[2], 0.9, "sanctuary")
		var st: Node3D = a.holder(self, "", r.on(e[0], e[1]), e[2])
		a.slab(st, Vector3(0, 0.95, 0), Vector3(2.8, 0.12, 1.1), "ae_wood")
		for x in [-1.25, 1.25]:
			a.slab(st, Vector3(x, 2.5, 0.45), Vector3(0.1, 2.5, 0.1), "ae_wood", 0.0, false)
			a.slab(st, Vector3(x, 2.2, -0.45), Vector3(0.1, 2.2, 0.1), "ae_wood", 0.0, false)
		var aw: MeshInstance3D = a.slab(st, Vector3(0, 2.45, 0), Vector3(3.2, 0.05, 1.5), "ae_cloth", 0.0, false)
		aw.rotation_degrees.x = 16.0
		for i in 7:
			k.sphere(st, 0.09, Vector3(-1.1 + i * 0.36, 1.04, -0.15 + 0.2 * (i % 2)), k.flat(Color(["#a8602a", "#8a3a1c", "#b89a4a"][i % 3]), 0.8))
	for e in [[-31, 158, -14, 158], [-60, 176, -44, 180], [-3, 184, 10, 178]]:
		var p0: Vector3 = r.on(e[0], e[1], 4.4)
		var p1: Vector3 = r.on(e[2], e[3], 4.4)
		for i in 5:
			a.flag(self, p0.lerp(p1, (i + 0.5) / 5.0) - Vector3(0, 0.5, 0), 90.0 if absf(e[2] - e[0]) > 14 else 45.0, 0.5, 0.7)
		a.chain(self, p0, p1, 0.5, 0.12)
	# the smith's yard
	a.piece(self, "anvil", r.on(-10, 196), 60.0, {"s": 0.34})
	a.piece(self, "brazier", r.on(-6.5, 194), 0.0, {"s": 0.9})
	a.fire(self, r.on(-6.5, 194, 1.7), 0.55)
	a.piece(self, "hammer", r.on(-13, 201), 200.0, {"s": 0.45})
	r.interact(self, r.on(-55.5, 174.0, 0.2), "Listen at", "the boy's window", func(_gm): _window(), {"id": "hearth:window", "radius": 2.4, "color": Color("#ffd9a0"),
		"condition": func(): return GameState.has_flag("npc.runa.window") and not GameState.has_flag("hearth.night") and not GameState.has_flag("story.c4.window")})
	# the ways out
	a.causeway(self, r.at(24.5, 20.1, 180), r.at(65, 20.1, 180))
	r.waystone(self, r.on(-33, 187), 90.0, "Hearth")
	r.record(self, r.on(-8, 144.5), "s_gate_slate", "stone", 200.0)
	r.record(self, r.on(-56, 199), "s_inn_board", "note", 30.0)
	# where the town got away to, once
	_people()
	night = preload("res://scripts/world/ashen/hearth_fire.gd").new()
	night.name = "Night"
	add_child(night)
	night.setup(r, g, a, self)
	refresh()

func _people() -> void:
	folk = Folk.new()
	add_child(folk)
	folk.setup(r, g, func(x, z): return maxf(r.terrain.height_at(x, z), r.Z0 * 0.0 + (20.38 if Vector2(x + 24, z - r.Z0 - 182).length() < 11.4 else -99.0)))
	var no := {"not_flag": "hearth.night"}
	var at := func(x: float, z: float) -> Vector3: return r.at(x, 0, z)
	var ad := func(kind: String, stops: Array, o: Dictionary) -> void:
		o.merge(no)
		for s in stops:
			s[0] = at.call(s[0], s[1])
			s.remove_at(1)
		folk.add(kind, stops, o)
	ad.call("bexa", [[-9, 192.5, "Work", 14, 150], [-5, 197, "Idle", 4, 40]], {"id": "bexa", "title": "Bexa"})
	ad.call("ash_elder", [[8.6, 170, "Sit", 60, 100]], {"id": "cards", "title": "the old man with the cards"})
	ad.call("runa", [[-47, 171, "Sweep" if false else "Idle", 9, 260], [-43, 178, "Talk", 6, 200]], {"id": "runa", "title": "Runa"})
	ad.call("vh_wood", [[-21, 166.5, "Talk", 12, 20], [-17, 168, "Idle", 7, 0]], {"title": "a carter", "dye": Color(1.1, 0.8, 0.7), "says": ["Six weeks since the last marking. You can hear the kettles again.", "The Tyrant's road is good. I'll say that. It's what comes down it."]})
	ad.call("vh_weaver", [[-13, 167, "Work", 14, 190]], {"title": "a woman selling plums", "dye": Color(1.2, 0.85, 0.7), "says": ["Ash plums. Sour, then sweet. Like everybody here.", "He burned Cairn, and Cairn was sick. He burned Low Harrow, and my sister was only tired."]})
	ad.call("vh_sweep_b", [[-30, 190, "Sweep", 12, 70], [-38, 176, "Sweep", 10, 120]], {"title": "a woman sweeping ash", "dye": Color(0.95, 0.85, 0.85), "says": ["It comes back by noon. I know it does. I sweep it anyway.", "You hum, did you know that? No. It isn't you. Sorry."]})
	ad.call("vh_child", [[-28, 172, "Idle", 2, 0], [-18, 174, "Idle", 2, 90], [-16, 188, "Idle", 3, 200], [-31, 190, "Idle", 2, 300]], {"title": "a child", "speed": 2.6, "says": ["You can't catch me. The mountain can't either."]})
	ad.call("vh_child_b", [[-19, 173, "Idle", 2, 0], [-16, 187, "Idle", 2, 90], [-30, 191, "Idle", 3, 200], [-29, 173, "Idle", 2, 300]], {"title": "a child", "speed": 2.5, "says": ["Tam talks to somebody at night. He says it's nice."]})
	ad.call("vh_wood_b", [[-44, 201, "Talk", 9, 40], [-40, 204, "Idle", 6, 200]], {"title": "the innkeeper", "dye": Color(1.0, 0.8, 0.75), "says": ["There's a bed. There's always a bed. Nobody travels.", "Partly right is the worst thing a man can be. You can't even hate him properly."]})
	ad.call("vh_weaver_b", [[18, 182, "Work", 12, 90], [10, 184, "Idle", 6, 60]], {"title": "the healer", "dye": Color(0.85, 0.85, 1.0), "says": ["Four of them speak in their sleep now. It's always the same voice. I've stopped writing it down.", "They came with slates last spring. They were very polite."]})
	ad.call("vh_wood_c", [[-6, 150, "Idle", 14, 190], [4, 152, "Idle", 12, 170]], {"title": "the gate-watch", "dye": Color(0.9, 0.75, 0.7), "says": ["If the horn goes, you walk. You don't run. Running wakes the children.", "I've got a boy with the mark next to his name. I rub it out. Someone puts it back."]})

## He is asleep, and speaking, and it is not his voice.
func _window() -> void:
	if g.story == null:
		return
	g.combat.sfx("void", r.on(-55.5, 172, 1.0), -4.0, 0.5)
	g.story.talk("c4.window", [["", "The boy is asleep on his side with his mouth a little open. The words come out of it very gently."], ["TAM", "Nearly, Kael. Nearly."],
		["KAEL", "That was you."], ["VOICE", "That was a sick child who has heard you being talked about all day."]], 0.3)

func burned() -> bool:
	return GameState.has_flag("hearth.burned")

func refresh() -> void:
	var b := burned()
	for id in houses:
		a.gone(houses[id]["node"], b)
		a.gone(houses[id]["shell"], not b)
	for l in warm:
		if l.get_parent() == self:
			l.visible = not b
	folk.refresh()
	night.refresh()

func tick(delta: float) -> void:
	folk.tick(delta)
	night.tick(delta)
