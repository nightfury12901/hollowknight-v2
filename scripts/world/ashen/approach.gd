extends Node3D
## Cinder Approach: the vent road, a farm that was burned on purpose, a line of wagons that did not get out, and the first sight
## of the citadel.

var r
var k
var g
var a

func build() -> void:
	# the vent it comes out of
	a.piece(self, "bay_arch", r.at(0, 34.0, 5), 0.0, {"s": Vector3(1.5, 1.2, 2.0)})
	a.block(self, r.at(0, 33.0, 2), Vector3(26, 14, 3), "ae_ashlar_dark")
	k.box(self, Vector3(6.0, 8.0, 0.4), r.at(0, 38.0, 3.9), a.m("obsidian"), true)
	r.interact(self, r.at(0, 34.0, 7.2), "Take", "the vent road to the Sanctuary", func(gm):
		gm.go_far("", Vector3(66.0, gm.region.kit.gy(66.0, 83.0) + 1.0, 83.0), 0.0), {"id": "route:sanctuary", "color": Color("#ffb08a")})
	r.waystone(self, r.at(-7.0, 34.1, 20), 270.0, "The Vent Road")
	# lamp-posts: the road is read by them
	for e in [[4, 24], [-16, 34], [-8, 52], [9, 62], [8, 76], [18, 84], [0, 100], [11, 112]]:
		a.piece(self, "lamp", r.on(e[0], e[1], -0.15), 0.0, {"tilt": Vector3(fmod(e[0] * 3.7, 5.0), 0, fmod(e[1] * 2.3, 7.0) - 3.0)})
	for e in [[4, 24], [-8, 52], [8, 76], [11, 112]]:
		a.light(self, r.on(e[0], e[1], 3.4), Color("#ffa860"), 1.6, 9.0, 60.0)
	# the old kings, to the neck in ash
	for e in [[-13, 26, -5.6, 160, 1.4], [15, 40, -7.4, 210, 1.5], [22, 70, -8.6, 120, 1.7], [-16, 90, -4.8, 150, 1.3], [21, 108, -3.0, 200, 1.2]]:
		a.piece(self, "guardian", r.on(e[0], e[1], e[2]), e[3], {"s": e[4], "tilt": Vector3(4, 0, fmod(e[0], 7.0)), "solid": true})
	# the farm
	a.piece(self, "shell_a", r.on(-36, 44, -0.1), 270.0)
	a.piece(self, "shell_b", r.on(-46, 58, -0.1), 340.0)
	a.piece(self, "beam", r.on(-30, 52, 0.3), 35.0, {"solid": false})
	a.piece(self, "beam", r.on(-38, 56, 0.25), 110.0, {"solid": false})
	a.piece(self, "cart", r.on(-27, 60, 0.0), 60.0, {"tilt": Vector3(0, 0, 16)})
	for e in [[-37, 43, 0.6], [-46, 59, 0.8], [-31, 52, 0.35]]:
		a.fire(self, r.on(e[0], e[1], 0.1), e[2])
	k.mist_sheet(self, r.on(-38, 50, 1.2), Vector2(26, 20), 0.10, Color("#6a5c58"))
	r.record(self, r.on(-28, 45, 0.0), "s_farm_slate", "stone", 60.0)
	r.interact(self, r.on(-45, 60.5, 0.2), "Take", "a name-slate from the ash", func(gm):
		GameState.set_flag("name.farm")
		r.give("quest.s_name", 1)
		Quests.evaluate(), {"id": "name:farm", "radius": 2.4, "color": Color("#ffcf8a"), "condition": func(): return not GameState.has_flag("name.farm")})
	# a watch ledge above it: the first optional climb
	a.block(self, r.on(-55, 41, 0.0), Vector3(5, 7.4, 5), "ae_ashlar_dark")
	r.ladder(self, r.on(-51.9, 41, 0.0), r.on(-52.6, 41, 7.4), Vector3(-1, 0, 0), "the watch post")
	a.piece(self, "brazier", r.on(-56, 42.4, 7.4), 0.0, {"s": 0.7})
	r.record(self, r.on(-55.5, 39.6, 7.4), "s_watch_order", "note", 0.0)
	# wagons
	for e in [[16, 66, 200, 0], [22, 74, 170, 12], [26, 86, 190, 0], [6, 88, 100, -75], [30, 66, 230, 0]]:
		a.piece(self, "cart", r.on(e[0], e[1], 0.0), e[2], {"tilt": Vector3(0, 0, e[3])})
	for e in [[18, 70], [23, 79], [9, 91], [27, 70], [4, 85]]:
		k.InteriorArt.prop(k, self, "ik_crate", r.on(e[0], e[1], 0.0), e[0] * 40.0, 1.0, "sanctuary")
	r.record(self, r.on(20, 90, 0.0), "s_wagon_toy", "note", 200.0)
	r.interact(self, r.on(29, 78, 0.0), "Look under", "the last wagon", func(gm):
		r.give("mat.ember_glass", 1)
		gm.show_toast("A child's bundle, tied in a good knot. Inside, folded in a sock: a bead of ember glass.", Color("#ffc890"), 5.0), {"id": "find:wagon", "one_shot": true, "consumed_flag": "find.s_wagon", "radius": 2.6})
	# the shrine to nobody, with today's flowers
	a.piece(self, "plinth", r.on(-17, 108, -0.1), 90.0, {"s": 0.7})
	a.piece(self, "brazier", r.on(-15, 114, 0.0), 0.0)
	a.light(self, r.on(-15, 114, 2.4), Color("#ff9a50"), 1.6, 9.0)
	r.record(self, r.on(-19, 112, 0.0), "s_decree", "stone", 90.0)
	r.waystone(self, r.on(19, 117, 0.0), 90.0, "The Outlook")
	# the outlook's broken rail
	a.rail(self, r.on(-22, 122.5, 0), r.on(0, 122.5, 0), 0.4)
	a.rail(self, r.on(13, 122.5, 0), r.on(27, 122.5, 0), 0.4)
