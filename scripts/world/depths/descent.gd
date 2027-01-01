extends Node3D
## The way down: the stair under the seal, the Nursery, and the broken ledge everything is seen from first.

var r
var k
var g
var a

const Snow := preload("res://scripts/world/depths/bits.gd")
const NURSERY := Vector3(34, 40.0, 44)

func build() -> void:
	stair()
	nursery()
	ledge()
	for e in [[8, 27, 0.0], [21, 38, 30.0], [41, 62, 0.0], [44, 76, 20.0], [47.6, 102.6, 40.0], [62.4, 114.6, 60.0], [69, 160.4, 0.0], [60, 167.4, 0.0], [-99.4, 262, 0.0], [-107.4, 280, 0.0], [-94, 293.6, 40.0], [82.4, 273, 0.0], [95, 291, 0.0]]:      # lamps down the road, so that nobody has to guess
		a.piece(self, "lamp", r.on(e[0], e[1]), e[2])
		a.light(self, r.on(e[0], e[1], 4.2), Color("#ffb468"), 1.8, 13.0, 120.0)

## The foot of the Order's stair: it goes up into the dark behind him, and the last thing on it is a door with their names on.
func stair() -> void:
	a.piece(self, "stairs_g", r.at(0, 46.0, 2.6), 180.0, {"solid": false, "vis": 300.0})
	k.collider(self, Vector3(14, 8, 1.0), r.at(0, 49, 1.2))
	a.piece(self, "portal", r.at(0, 51.0, -8.6), 0.0, {"s": Vector3(0.8, 0.9, 0.8), "solid": false, "vis": 300.0})
	for s in [-1.0, 1.0]:
		a.piece(self, "hooded", r.at(s * 6.4, 46.0, 9.0), s * 90.0, {"s": 0.9})
		a.piece(self, "hooded", r.at(s * 6.4, 46.0, 16.4), s * 90.0, {"s": 0.9})
		a.piece(self, "pillar", r.at(s * 8.6, 38.0, 12.6), 0.0, {"s": Vector3(0.7, 1.0, 0.7), "vis": 400.0})
		a.piece(self, "brazier", r.at(s * 4.9, 46.0, 18.4))
		a.light(self, r.at(s * 4.9, 48.2, 18.4), Color("#ffac5c"), 2.6, 13.0, 120.0)
	a.piece(self, "wall_c", r.at(-14, 40.0, -4), 90.0, {"s": 0.9, "vis": 300.0, "solid": false})
	a.piece(self, "wall_c", r.at(14, 40.0, -4), 270.0, {"s": 0.9, "vis": 300.0, "solid": false})
	r.waystone(self, r.at(-4.6, 46.0, 12.6), 270.0, "The Sealed Stair")
	r.record(self, r.at(4.4, 46.0, 12.2), "d_stair", "stone", 90.0)

## Where the Kaels were made. Snow, indoors. (docs/story/CHAPTER_7, Scene 2)
func nursery() -> void:
	var c: Vector3 = r.at(NURSERY.x, NURSERY.y, NURSERY.z)
	a.disc(self, c + Vector3(0, 0.12, 0), 10.4, 0.5, Snow.snow(), 0.0, 40)
	for i in 16:      # a round room; it is open where the road comes in and where it goes out
		var t := TAU * i / 16.0
		var d := Vector3(cos(t), 0, sin(t))
		if d.dot(Vector3(-0.93, 0, -0.36)) > 0.90 or d.dot(Vector3(0.18, 0, 0.98)) > 0.90:
			continue
		a.block(self, c + d * 10.7 - Vector3(0, 0.6, 0), Vector3(4.4, 5.6 - (1.3 if i % 3 == 0 else 0.0), 0.9), "ae_ashlar", 90.0 - rad_to_deg(t))
		if i % 2 == 0:
			a.piece(self, "column", c + d * 9.9, -rad_to_deg(t), {"s": Vector3(0.8, 0.72, 0.8)})
	for i in 11:      # eleven, in two rows, the way beds are
		var p := c + Vector3(-6.3 + 2.5 * (i % 6) + (1.2 if i > 5 else 0.0), 0.13, -2.6 if i < 6 else 1.9)
		Snow.hollow(self, p, 180.0 if i < 6 else 0.0, 0.0)
	Snow.hollow(self, c + Vector3(5.6, 0.13, 5.0), 28.0, 1.0)      # and one more
	a.piece(self, "lamp", c + Vector3(7.4, 0.1, 5.8), 0.0, {"s": 0.66})
	a.light(self, c + Vector3(7.0, 2.6, 5.4), Color("#ffbe7c"), 2.4, 10.0, 90.0)
	a.light(self, c + Vector3(-3, 6.5, -2), Color("#a8bce0"), 2.2, 15.0, 120.0)
	a.slab(self, c + Vector3(7.7, 0.2, 3.6), Vector3(0.95, 0.10, 2.0), "ae_rug", 12.0, false)      # somebody has slept here a great deal
	a.slab(self, c + Vector3(7.6, 0.32, 2.8), Vector3(0.6, 0.14, 0.4), "ae_cloth", 12.0, false)
	Snow.tray(self, c + Vector3(4.3, 0.14, 6.5))
	r.interact(self, c + Vector3(4.3, 0.6, 6.5), "Look at", "the tray", func(gm): gm.show_record("d_cups"); GameState.set_flag("depths.cups"), {"id": "depths:cups", "radius": 2.0, "color": Color("#ffd8a0")})
	Snow.marks(self, c + Vector3(0.0, 0.05, -10.05), 0.0)
	r.interact(self, c + Vector3(0.0, 1.0, -9.0), "Look at", "the marks on the wall", func(gm): gm.show_record("d_marks"), {"id": "depths:marks", "radius": 2.2, "color": Color("#ffd8a0")})
	r.record(self, c + Vector3(-8.0, 0.1, -5.0), "d_nursery", "stone", 60.0)
	a.light(self, c + Vector3(0, 3.0, -7.6), Color("#c8d0e8"), 1.4, 7.0, 90.0)

## Sheet VII, lower left: a broken podium of old landings, at the lip of the drop (one sculpted piece; what is walked on is plain and hidden).
const LEDGE := Vector3(19.5, 24.0, 101.0)
const SMALL := 0.75
func ledge() -> void:
	var c: Vector3 = r.at(LEDGE.x, LEDGE.y, LEDGE.z)
	a.piece(self, "ledge", c, 0.0, {"s": SMALL, "solid": false, "vis": 900.0})
	# x, z from its middle, half sizes, top
	for e in [[-0.2, 1.2, 9.2, 4.3, 0.36], [-0.5, 1.5, 6.8, 3.4, 0.76], [-0.5, 1.75, 4.0, 2.6, 1.33], [5.6, 3.3, 1.9, 2.0, 1.72], [5.7, 3.9, 1.4, 1.2, 2.12]]:
		k.collider(self, Vector3(e[2] * 2.0, float(e[4]) + 1.2, e[3] * 2.0) * SMALL, c + Vector3(e[0], (float(e[4]) - 1.2) * 0.5, e[1]) * SMALL)
	for e in [[-3.9, -0.4, 1.0], [3.2, -0.6, 0.9], [-8.4, 1.6, 1.0], [-6.9, -0.9, 0.9], [5.8, 3.9, 1.1]]:
		k.collider(self, Vector3(e[2], 3.2, e[2]) * SMALL, c + Vector3(e[0], 1.4, e[1]) * SMALL)
	_slope(c + Vector3(-0.25, 0.0, -4.4) * SMALL, c + Vector3(-0.25, 1.33, -0.85) * SMALL, 6.0 * SMALL)
	_slope(c + Vector3(-8.2, 0.0, 2.2) * SMALL, c + Vector3(-4.5, 1.33, 2.2) * SMALL, 3.4 * SMALL)
	for e in [[33, 104, 22.6, 0.30, 20], [38, 113, 21.0, 0.40, 200], [30, 112, 19.5, 0.30, 80], [12.2, 104, 20.6, 0.17, 140], [14, 112, 13, 0.4, 300], [58, 104, 16, 0.5, 60], [4, 84, 18, 0.4, 10], [26, 74, 23, 0.3, 250]]:
		a.crag(self, r.at(e[0], e[2], e[1]), e[4], Vector3.ONE * float(e[3]))
	far_spire(Vector3(40, 21, 117))
	a.piece(self, "rubble", r.at(38, 24.0, 92), 30.0)

## A turret's top standing in the rocks on the left.
func far_spire(p: Vector3) -> void:
	a.piece(self, "pillar", r.at(p.x, p.y - 5.0, p.z), 20.0, {"s": Vector3(0.8, 0.75, 0.8), "vis": 900.0})

## A slope nobody sees, under steps somebody does.
func _slope(p: Vector3, q: Vector3, w: float) -> void:
	var d := q - p
	var b: StaticBody3D = k.collider(self, Vector3(w, 0.6, d.length() + 0.3), Vector3.ZERO)
	b.transform = Transform3D(Basis.looking_at(d.normalized(), Vector3.UP), (p + q) * 0.5)
	b.position -= b.basis.y * 0.3

func refresh() -> void: pass
