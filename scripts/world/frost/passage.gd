extends Node3D
## The White Passage: the ferry's landing, the White Road with people standing in it, the ledge the palace is first seen from, and the
## gap where a bridge was. The first thing he ever asks a place to remember is that bridge.

const Memory := preload("res://scripts/world/far/memory.gd")
var r
var k
var g
var a
var bridge

func build() -> void:
	r.waystone(self, r.at(-9, 62, 14), 270.0, "The White Road")
	a.slab(self, r.at(5, 62.3, 5.5), Vector3(3.4, 0.4, 7.0), "ae_board", 0.0)
	a.piece(self, "boat", r.at(8.4, 62.1, 6.5), 8.0, {"tilt": Vector3(0, 0, -6)})
	a.piece(self, "lamp", r.at(2.6, 62.0, 8.6))
	a.light(self, r.at(2.6, 66, 8.6), Color("#ffc78a"), 1.4, 11.0)
	a.piece(self, "ruin_arch", r.on(0.6, 27, -1.2), 6.0, {"s": 1.5})
	for e in [[-10.5, 20, 70, 1.0], [8.5, 17, 285, 1.05]]:
		statue(r.on(e[0], e[1]), e[2], e[3])
	r.record(self, r.on(7.0, 12.5), "f_landing", "stone", 300.0)
	r.record(self, r.on(-27.5, 47), "f_ledge", "stone", 40.0)
	for e in [["tower_d", -36, 34, 20, 0.62], ["tower_h", 28, 40, 200, 0.7], ["tower_f", 30, 74, 90, 0.7], ["tower_d", -30, 68, 40, 0.5], ["tower_h", 18, 6, 10, 0.5]]:
		a.piece(self, e[0], r.on(e[1], e[2], -3.0), e[3], {"s": e[4], "tilt": Vector3(fmod(e[1], 5.0), 0, fmod(e[2], 7.0) - 3.0), "vis": 700.0})
	a.piece(self, "wall_b", r.on(16.5, 71, -1.0), 82.0, {"s": 0.5})
	# the ones who were on the road when the snow came
	r.frozen(self, "vh_weaver", r.on(-6.5, 30), 150.0, "Walk")
	r.frozen(self, "vh_child", r.on(-7.6, 30.8), 150.0, "Walk")
	r.frozen(self, "ae_keeper", r.on(-12.6, 38.5), 205.0, "Idle")
	r.frozen(self, "vh_wood", r.on(1.5, 58.5), 330.0, "Walk")
	r.frozen(self, "ae_scholar", r.on(9.0, 74), 20.0, "Talk")
	r.frozen(self, "vh_sweep", r.on(10.4, 75.3), 215.0, "Idle")
	r.frozen(self, "vh_wood_b", r.on(-2.0, 88), 345.0, "Walk")
	r.record(self, r.on(12.6, 77.2), "f_road", "note", 200.0)
	a.piece(self, "cart", r.on(13.0, 66.5, -0.1), 40.0, {"tilt": Vector3(0, 0, 7)})
	a.flag(self, r.at(-9.4, 70.6, 20.4), 70.0, 1.3, 4.2)
	# --- the gap
	for e in [[-14, 105, 160], [6.5, 105, 200]]:
		a.piece(self, "tower_e", r.at(e[0], 41.6, e[1]), e[2], {"s": 0.62})
	for z in [[107.5, 42.0, 0.0], [141.2, 36.0, 180.0]]:      # what is left of it at either end
		for i in 3:
			a.block(self, r.at(-7.0 + i * 3.0, z[1] - 7.0, z[0] + (1.0 + 0.8 * (i % 2)) * (1.0 if z[2] == 0.0 else -1.0)), Vector3(2.9, 6.9 - 0.4 * (i % 2), 3.2 + i % 2), "ae_ashlar")
	bridge = Memory.put(self, r, "bridge", r.at(-4, 42.6, 103.5), {"mode": "keep", "reach": 9.0, "on_change": func(on): if on and g.story != null and not g.motion_lock: g.play_rumble()})
	a.causeway(bridge.then, r.at(-4, 42.0, 107.0), r.at(-4, 36.0, 142.0), 7.0)
	for z in [[110, 41.4], [139, 36.4]]:
		for s in [-1.0, 1.0]:
			a.piece(bridge.then, "lamp", r.at(-4 + s * 2.7, z[1], z[0]))
			a.light(bridge.then, r.at(-4 + s * 2.7, z[1] + 4.0, z[0]), Color("#9fd8ff"), 1.0, 8.0)
	bridge.ready_()
	r.record(self, r.at(-9.6, 42.0, 102), "f_gap", "stone", 20.0)
	a.cache(self, r.on(16.5, 100, 0.0), 210.0, "f_head", {"consumable.ember_draught": 1, "mat.rime_glass": 1}, 70, "a ferryman's box")
	for i in 4:
		k.mist_sheet(self, r.at(-30 + i * 22, 26.0 + 3 * (i % 2), 124), Vector2(44, 26), 0.20, Color("#8fb0d0"))

func statue(p: Vector3, yaw: float, s := 1.0) -> void:
	a.block(self, p - Vector3(0, 0.6, 0), Vector3(3.0, 1.9, 3.0) * s, "ae_ashlar_dark", yaw)
	a.piece(self, "hooded", p + Vector3(0, 1.3 * s, 0), yaw, {"s": s})

func refresh() -> void: pass
