extends Node3D
## The Edge: a frozen lake under an open sky. Wide, white, still. Nothing is built here on purpose.

var r
var k
var g
var a
const C := Vector3(150, 40, 424)

func build() -> void:
	r.waystone(self, r.at(132, 40, 412), 90.0, "The Edge")
	r.record(self, r.at(127.5, 40, 420), "f_edge", "stone", 70.0)
	for e in [[176, 440, 1.0], [168, 398, 1.2], [128, 446, 0.9]]:
		a.piece(self, "crystal_3", r.at(e[0], 39.8, e[1]), e[0], {"s": e[2]})
	for i in 4:
		k.mist_sheet(self, r.at(136 + i * 10, 41.4, 410 + 9 * (i % 3)), Vector2(34, 24), 0.10, Color("#bcd0e4"))

func refresh() -> void: pass
