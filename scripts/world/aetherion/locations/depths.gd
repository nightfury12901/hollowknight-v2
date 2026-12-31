extends Node3D
## The Silverspine Head: the broken lift down to the Hollow Depths. Shut until the Warden's keystone.

var r
var k
var g
var a

const C := Vector3(484, 72.0, 62)

func build() -> void:
	r.add_zone("The Silverspine Head", Vector3(462, 56, 30), Vector3(506, 110, 84), "zone.aetherion.silverspine")
	a.flight(self, Vector3(479.4, 72.05, 53.6), Vector3(464.6, 78.05, 31.4), 4.2)
	a.disc(self, C + Vector3(0, 0.1, 0), 11.0, 0.6, a.mat("ae_pave"), 3.4)
	a.piece(self, "ae_headframe", C, 0.0, {"s": 1.05})
	# the shaft: faced stone going down into nothing
	for e in [[Vector3(0, -22, -3.5), Vector3(8, 22, 0.6)], [Vector3(0, -22, 3.5), Vector3(8, 22, 0.6)], [Vector3(-3.5, -22, 0), Vector3(0.6, 22, 8)], [Vector3(3.5, -22, 0), Vector3(0.6, 22, 8)]]:
		a.block(self, C + e[0], e[1], "ae_ashlar_dark")
	a.light(self, C + Vector3(0, -12.0, 0), Color("#4fb0a0"), 1.6, 12.0)
	# a grille you can look through and not fall through
	for i in range(8):
		var o := -2.9 + 0.83 * i
		a.slab(self, C + Vector3(o, 0.3, 0), Vector3(0.14, 0.18, 6.8), "ae_metal_plain", 0.0, false)
		a.slab(self, C + Vector3(0, 0.27, o), Vector3(6.8, 0.14, 0.12), "ae_metal_plain", 0.0, false)
	k.collider(self, Vector3(6.9, 0.4, 6.9), C + Vector3(0, 0.1, 0))
	for t in range(8):
		var d := Vector3(cos(TAU * t / 8.0), 0, sin(TAU * t / 8.0))
		a.ramp(self, C + d * 4.6 + Vector3(0, 0.1, 0), C + d * 3.3 + Vector3(0, 0.3, 0), 3.0, 0.2)
	# The cage came up without its floor.
	a.piece(self, "ae_cage", C + Vector3(-7.2, 0.35, 4.6), 30.0, {"tilt": Vector3(0, 0, 17), "solid": false})
	k.collider(self, Vector3(4.4, 4.0, 4.4), C + Vector3(-7.2, 2.0, 4.6), Vector3(0, 30, 17))
	a.chain(self, C + Vector3(-5.6, 5.4, 3.6), C + Vector3(0, 13.6, 0), 1.0, 0.9)
	a.piece(self, "ae_winch", C + Vector3(7.4, 0.1, -3.6), 120.0, {"s": 1.4})
	a.Interior.bunch(k, self, [["ik_crate", C + Vector3(6.6, 0.1, 5.4), 24.0, 1.1], ["ik_crate", C + Vector3(7.8, 0.1, 4.0), 60.0], ["ik_barrel", C + Vector3(5.2, 0.1, 6.8)], ["ik_rack", C + Vector3(8.6, 0.1, 0.6), 90.0]])
	a.lamp(self, C + Vector3(-9.8, 0.1, 1.2), true, 1.4, 10.0)
	a.lamp(self, C + Vector3(8.0, 0.1, 7.4), false)
	for i in range(18):
		var t0 := TAU * i / 18.0
		var t1 := TAU * (i + 1) / 18.0
		var p0 := C + Vector3(cos(t0), 0, sin(t0)) * 13.4
		var p1 := C + Vector3(cos(t1), 0, sin(t1)) * 13.4
		var m := (p0 + p1) * 0.5
		if Vector2(m.x - 479.4, m.z - 53.6).length() < 4.2 or absf(r.terrain.height_at(m.x, m.z) - 72.0) > 1.2:
			continue
		a.rail(self, p0, p1, 0.35)
	var post := C + Vector3(4.7, 0.1, -5.4)
	a.piece(self, "ae_dial", post, 0.0)
	r.interact(self, post + Vector3(-0.6, 0, -1.4), "Examine", "the Silverspine lift", func(gm):
		GameState.set_flag("route.hollow_depths.examined")
		gm.show_record("a_silverspine_head")
		if GameState.has_flag("item.wardens_keystone"):
			gm.show_toast("The keystone turns in the socket. Far down, something answers. But there is no floor to stand on yet.", Color("#7fd8c8"), 7.0), {"id": "route:a_depths", "color": Color("#7fd8c8"), "radius": 2.4})
	r.record(self, C + Vector3(-8.6, 0.1, -3.4), "a_miners_count", "note", 300.0)
	a.shards(self, C + Vector3(9.6, 0.0, -7.6), 0.9)
