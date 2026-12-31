extends Node3D
## The Silverspine Lift and the causeway over the ridge: the Sanctuary's physical road to Aetherion.
## The cage has stood without its counterweight; Vareth's foundry cast it, so it comes back from there.

const Art := preload("res://scripts/world/aetherion/aetherion_art.gd")
const FIXED := "route.aetherion_lift.counterweight"
const ITEM := "key.a_counterweight"
const X := 98.0
const Z := -4.0
const TOP := 52.0

var r
var k
var g
var a: Art
var cage: Node3D
var weight: Node3D
var gy := 0.0

func build() -> void:
	a = Art.new(r, k)
	gy = k.gy(X, Z)
	var lo := INF
	for dx in [-5, 0, 5]:
		for dz in [-5, 0, 5]:
			lo = minf(lo, k.gy(X + dx, Z + dz))
	var floor_y := gy + 0.25
	# --- the foot: a round stone landing reached from the frozen aqueduct
	a.disc(self, Vector3(X, floor_y, Z), 6.6, floor_y - lo + 1.2, Art.mat("ae_pave"))
	# The frozen aqueduct's deck (y 3.6, z -12) runs up to its foot; the steps leave from there.
	var foot := Vector3(85.4, 3.62, -12.0)
	var head := Vector3(91.6, floor_y, -4.8)
	a.flight(self, foot, head, 3.4)
	a.slab(self, Vector3(92.2, floor_y - 0.01, -4.2), Vector3(3.8, 0.6, 2.6), "ae_pave", -49.0)
	a.rail(self, Vector3(91.4, floor_y, -2.2), Vector3(91.8, floor_y, -0.2), 0.3)
	a.rail(self, Vector3(92.8, floor_y, 0.6), Vector3(96.6, floor_y, 2.6), 0.3)
	a.lamp(self, Vector3(X - 4.8, floor_y, Z - 4.7))      # against the pier: a gap between them once held Kael fast
	a.lamp(self, Vector3(X - 5.0, floor_y, Z + 3.4))
	# --- the shaft: four storeys of open arcade, a turret at each corner
	var h := TOP - floor_y
	var n := int(round(h / 11.0))
	for i in range(n):
		var y := floor_y + h * i / n
		for yaw in [0, 90, 180, 270]:
			if i == n - 1 and yaw == 270:
				continue     # the head opens east, onto the causeway
			var d := Basis(Vector3.UP, deg_to_rad(yaw)) * Vector3(0, 0, -3.6)
			a.piece(self, "ae_bay_arch", Vector3(X, y, Z) + d, yaw, {"s": Vector3(1.2, h / n / 9.0, 0.8), "solid": i == 0 or i == n - 1})
	for sx in [-1, 1]:
		for sz in [-1, 1]:
			var c := Vector3(X + 3.9 * sx, 0, Z + 3.9 * sz)
			for i in range(n):
				a.block(self, c + Vector3(0, floor_y + h * i / n - (1.5 if i == 0 else 0.0), 0), Vector3(1.5, h / n + (1.5 if i == 0 else 0.0), 1.5), "ae_ashlar", 0.0, false)
				a.slab(self, c + Vector3(0, floor_y + h * (i + 1) / n + 0.2, 0), Vector3(1.95, 0.5, 1.95), "ae_ashlar", 0.0, false)
			k.collider(self, Vector3(1.5, h, 1.5), c + Vector3(0, floor_y + h * 0.5, 0))
			a.piece(self, "ae_turret", c + Vector3(0, TOP + 0.3, 0), 0.0, {"s": 0.95})
	# --- the head: sheaves, chains, and the balance that was missing its weight
	for s in [-1.0, 1.0]:
		a.piece(self, "ae_sheave", Vector3(X + 0.9 * s, TOP + 7.5, Z), 90.0, {"solid": false})
	a.slab(self, Vector3(X, TOP + 6.2, Z - 3.6), Vector3(7.6, 0.8, 0.8), "ae_metal_plain", 0.0, false)
	a.slab(self, Vector3(X, TOP + 6.2, Z + 3.6), Vector3(7.6, 0.8, 0.8), "ae_metal_plain", 0.0, false)
	for s in [-1.0, 1.0]:
		a.slab(self, Vector3(X + 0.9 * s, TOP + 6.9, Z), Vector3(0.5, 0.7, 7.6), "ae_metal_plain", 0.0, false)
	weight = Node3D.new()
	add_child(weight)
	a.piece(weight, "ae_weight", Vector3.ZERO, 0.0, {"s": Vector3(1.6, 2.4, 1.6), "solid": false})
	cage = Node3D.new()
	add_child(cage)
	a.piece(cage, "ae_cage", Vector3(0, 0.02, 0), 90.0, {"solid": false})
	k.collider(cage, Vector3(4.2, 0.25, 4.2), Vector3(0, -0.1, 0))
	a.light(cage, Vector3(0, 3.6, 0), Color("#ffd49a"), 1.2, 8.0, 80.0)
	var low := Vector3(X, floor_y + 0.05, Z)
	var top := Vector3(X, TOP + 0.05, Z)
	cage.position = low
	a.lift(self, cage, low, top, "route:silverspine", "the Silverspine lift", 9.0, {"exit_top": Vector3(4.0, 0, 0), "exit_bottom": Vector3(-4.0, 0, 0),
		"condition": func() -> bool: return GameState.has_flag(FIXED), "blocked": "The cage will not climb. The cradle beside it hangs empty.",
		"done": func(gm, _up): GameState.set_flag("route.aetherion_lift.used")})
	# --- the cradle: read it, then bring what it lacks
	var cr := Vector3(X - 2.6, floor_y, Z - 4.9)
	a.piece(self, "ae_anchor", cr + Vector3(0, -0.4, -1.4), 0.0, {"s": 0.6})
	r.interact(self, cr + Vector3(-2.2, 0, 2.2), "Examine", "the counterweight cradle", func(gm):
		if GameState.has_flag(FIXED):
			gm.show_record("aetherion_lift")
		elif GameState.has_item(ITEM):
			GameState.remove_item(ITEM)
			GameState.set_flag(FIXED)
			gm.play_rumble()
			gm.show_toast("The Vareth weight drops home. Fifty metres up, a wheel turns.", Color("#ffe0a0"))
			refresh()
		else:
			gm.show_record("aetherion_lift")
			GameState.set_flag("route.aetherion_lift.examined"), {"id": "route:aetherion", "color": Color("#9fd0ff"), "radius": 2.8})
	k.inscription(self, Vector3(X - 6.0, floor_y + 1.4, Z - 5.2), -90.0, "THE SILVERSPINE LIFT", Vector2(2.6, 0.7), 35, Color("#f0dcae"), Art.mat("ae_metal_plain"))
	_causeway()
	refresh()

func _causeway() -> void:
	# Three arches over the ridge, from the lift head to the first shelf of the escarpment.
	a.slab(self, Vector3(X + 4.9, TOP + 0.02, Z), Vector3(3.6, 0.9, 6.4))
	for i in range(2):
		var x := X + 14.4 + 16.0 * i
		a.piece(self, "ae_bridge", Vector3(x, TOP, Z), 0.0, {"solid": false})
	k.collider(self, Vector3(32.4, 1.0, 6.4), Vector3(X + 22.4, TOP - 0.5, Z))
	for s in [-1.0, 1.0]:
		k.collider(self, Vector3(35.0, 2.6, 0.5), Vector3(X + 21.0, TOP + 1.0, Z + 3.1 * s))
	a.slab(self, Vector3(X + 40.6, TOP + 0.02, Z), Vector3(5.2, 2.6, 6.6))
	for i in range(3):
		var x := X + 6.4 + 16.0 * i
		var y0: float = minf(k.gy(minf(x, 128.0), Z), 48.0) - 2.0
		if TOP - 9.4 > y0:
			a.piece(self, "ae_pier", Vector3(x, y0, Z), 0.0, {"s": Vector3(0.62, (TOP - 1.0 - y0) / 12.0, 0.9), "solid": false})
	for x in [106.0, 122.0]:
		a.lamp(self, Vector3(x, TOP, Z - 2.3), true, 1.2, 9.0)
	a.banner(self, Vector3(X + 4.3, TOP + 8.0, Z - 4.1), 270.0, 1.5, 5.0)
	a.banner(self, Vector3(X + 4.3, TOP + 8.0, Z + 4.1), 270.0, 1.5, 5.0)

func refresh() -> void:
	var on := GameState.has_flag(FIXED)
	weight.visible = on
	weight.position = Vector3(X - 2.6, gy + 0.6, Z - 5.2)
