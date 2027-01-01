extends Node3D
## The Wrong Sanctuary: the first road of the game, put back together from memory by somebody who has had to do it a good many times.
## Most of it is right. (story/as_aera.gd walks the player through it; there is no other way in.)

var r
var k
var g
var a
const START := Vector3(-160, 50, 380)
## where he goes: x, z, seconds he stands there
const HIS := [[-159, 389, 2.0], [-162, 404, 0.0], [-158, 417, 6.5], [-155, 428, 0.0], [-157.5, 438, 5.0], [-162, 450, 0.0], [-160, 468, 0.0], [-158, 492, 0.0]]
const STONE := Vector2(-154.6, 438.4)
const FELL := [[-164, 456], [-154, 463], [-163, 471], [-155, 478], [-161, 485]]

func build() -> void:
	# the road, and what stands along it
	for i in 13:
		var z := 384.0 + i * 8.6
		var x := -160.0 + 3.0 * sin(z * 0.09)
		a.disc(self, r.on(x, z, 0.05), 2.1 + 0.4 * (i % 3), 0.16, a.m("floor"), 0.0, 9 + i % 4)
		get_child(get_child_count() - 1).queue_free()      # looked at, not stood on: its lip caught her feet
	for e in [[-168, 392, 20, 0.62], [-150, 398, 200, 0.62], [-169, 424, 60, 0.7]]:
		a.piece(self, "hooded", r.on(e[0], e[1]), e[2], {"s": e[3]})
	a.piece(self, "ruin_arch", r.on(-160.5, 410, -0.4), 4.0, {"s": 0.85, "solid": false})      # the road goes through it, and nobody should catch on it
	a.piece(self, "tower_d", r.on(-176, 402, -2.0), 30.0, {"s": 0.5})
	a.piece(self, "wall_b", r.on(-148.5, 420, -1.0), 96.0, {"s": 0.5})
	# mistakes
	a.piece(self, "tower_h", r.on(-146, 446, 26.0), 0.0, {"s": 0.55, "solid": false, "tilt": Vector3(180, 0, 0)})      # that way up?
	a.piece(self, "ruin_arch", r.on(-171, 440, 3.4), 80.0, {"s": 0.5, "solid": false})                                   # it was on something
	for i in 4:
		a.piece(self, "lamp", r.on(-151.0 + 0.9 * i, 432 + 0.4 * i), 40.0 * i, {"s": 0.62, "solid": false})                # there was one of these
	var d: Vector3 = r.on(-166.5, 461)      # a door, kept, with the kitchen it belonged to forgotten
	a.block(self, d + Vector3(-0.85, 0, 0), Vector3(0.3, 2.7, 0.3), "ae_board")
	a.block(self, d + Vector3(0.85, 0, 0), Vector3(0.3, 2.7, 0.3), "ae_board")
	a.block(self, d + Vector3(0, 2.6, 0), Vector3(2.0, 0.3, 0.3), "ae_board", 0.0, false)
	a.slab(self, d + Vector3(0, 2.55, 0), Vector3(1.4, 2.5, 0.08), "ae_lapis", 0.0, false)
	a.piece(self, "hooded", r.on(-153, 452), 180.0, {"s": 0.5, "solid": false})
	a.light(self, r.on(-160, 384, 5.0), Color("#a8c4f0"), 1.0, 16.0)
	stone(Vector3(STONE.x, 0, STONE.y))
	for i in 4:
		k.mist_sheet(self, r.on(-160 + 6 * (i % 2), 396 + i * 24, 1.6), Vector2(30, 22), 0.16, Color("#c0d0e4"))

## Their waystone, as she remembers it: smaller, and the light is the wrong side.
func stone(p: Vector3) -> void:
	var q: Vector3 = r.on(p.x, p.z)
	a.block(self, q, Vector3(1.0, 0.4, 1.0), "ae_ashlar_dark", 12.0)
	a.block(self, q + Vector3(0, 0.4, 0), Vector3(0.62, 1.9, 0.42), "ae_ashlar", 12.0)
	a.piece(self, "crystal_0", q + Vector3(0, 2.2, 0), 0.0, {"s": 0.16, "solid": false})
	a.light(self, q + Vector3(0, 2.6, 0.4), Color("#ffce8a"), 1.6, 8.0)

func refresh() -> void: pass
