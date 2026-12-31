extends Node3D
## The Last Beach: grey sand, what the tide has finished with, and Ione Marr. The road north is by ferry, and the ferry is Frostbound's.

const CharacterModel := preload("res://scripts/world/sanctuary/character_model.gd")
const Kept := preload("res://scripts/world/far/kept.gd")
var r
var k
var g
var a
var ione: Node3D

const SEAT := Vector2(4, 484)

func build() -> void:
	for e in [[-16, 480, 40, 0.8], [18, 478, 200, 1.0], [-24, 494, 120, 0.7], [26, 496, 10, 1.1]]:
		a.piece(self, "coral_%d" % (int(e[1]) % 3), r.on(e[0], e[1], -0.1), e[2], {"s": e[3], "swap": {"dk_coral_a": "dk_coral_bone", "dk_coral_b": "dk_coral_bone", "dk_coral_c": "dk_coral_bone"}})
	a.piece(self, "boat", r.on(-12, 490, 0.1), 60.0, {"tilt": Vector3(0, 0, 22)})
	a.piece(self, "column", r.on(14, 488, -0.4), 20.0, {"s": Vector3(0.8, 0.5, 0.8), "tilt": Vector3(74, 0, 12), "solid": false})
	for i in 9:      # lanterns, washed up
		k.sphere(self, 0.2, r.on(-10 + i * 3.1, 479 + 3.0 * sin(i * 2.3), 0.12), a.m("wood"))
	for i in 3:
		k.mist_sheet(self, r.on(-14 + i * 14, 494, 1.4), Vector2(30, 22), 0.13, Color("#b4c0c2"))
	a.slab(self, r.at(8, 13.0, 503), Vector3(3.6, 0.5, 13.0), "ae_wood", 4.0)
	a.piece(self, "bellframe", r.at(5.4, 12.4, 495.6), 200.0, {"s": 0.55})
	a.light(self, r.at(8, 15.4, 500), Color("#ffd8a4"), 1.2, 9.0)
	r.interact(self, r.at(7.6, 13.0, 499.0), "Ring for", "the north ferry", func(gm): _ferry(gm), {"id": "route:north_ferry", "radius": 3.0, "color": Color("#cfe4f4"),
		"condition": func(): return GameState.has_flag("ability.undertow"), "blocked": func(): return "Not while she is sitting there."})
	ione = a.holder(self, "Ione", r.on(SEAT.x, SEAT.y, 0.0), 150.0)
	var m := CharacterModel.spawn(ione, "ione", Vector3.ZERO, 1.0)
	if m != null:
		CharacterModel.play(m, "Sit")
		r.npc_models["ione6"] = m
	r.interact(ione, Vector3(0, 0, -1.2), "Sit down by", "Ione", func(gm): gm.start_dialogue("ione6"), {"id": "npc:ione6", "radius": 2.8, "color": Color("#ffcf8a"), "condition": func(): return ione.visible and not _told()})
	r.interact(self, r.on(SEAT.x - 1.4, SEAT.y - 5.0, 0.0), "Kneel at", "the edge of the water", func(gm): _undertow(gm), {"id": "beach:undertow", "radius": 2.8, "color": Color("#a8f0e4"),
		"condition": func(): return _told() and not GameState.has_flag("ability.undertow")})
	Kept.put(self, r, a, "undertow", r.on(-7, 484), "beach", [30.0, {"mat.sea_pearl": 2, "consumable.ember_draught": 1}, 90, "a chest off a boat"], r.on(-7, 474) + Vector3(0, 0.2, 0))
	refresh()

func _told() -> bool: return GameState.has_flag("ione.told") or GameState.has_flag("ione.spared")

## A moment can be pulled back. Three seconds of it.
func _undertow(gm) -> void:
	var then := func():
		GameState.set_flag("ability.undertow")
		Quests.evaluate()
		refresh()
		gm.show_title_card("UNDERTOW")
		gm.show_toast("Q + X   The last three seconds, drawn back out.", Color("#a8f0e4"), 7.0)
		gm.save_now("")
	if gm.story != null and gm.story.scene("undertow", then):
		return
	then.call()

func _ferry(gm) -> void:
	GameState.set_flag("chapter5.done")
	Quests.evaluate()
	gm.save_now("")
	if gm.story != null:
		gm.story.talk("c5.ferry", [["", "The bell is answered, a long way out, by another. The ice has the ferry until spring."], ["VOICE", "Frostbound. She was happy there, once. I was, I mean."], ["KAEL", "You said she."], ["VOICE", "Did I?"]], 0.6)
	gm.show_toast("The road north is not open yet. Frostbound is the next chapter.", Color("#cfe4f4"), 7.0)

func refresh() -> void:
	ione.visible = GameState.has_flag("boss.sovereign.defeated") and not GameState.has_flag("ability.undertow")

func tick(_delta: float) -> void: pass
