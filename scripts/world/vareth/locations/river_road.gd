extends Node3D
## 11. The River Road: the route west along the river toward the Drowned Kingdom (W4). Sealed in
## this build: a grown-over gate across the road, the water beyond still and dark. Listening at it
## is the region's honest "not yet".

var r
var k
var g
var v

const GATE := Vector3(-446.0, 0.0, 168.0)

func build() -> void:
	r.add_zone("The River Road", Vector3(-472, -20, 140), Vector3(-400, 40, 202), "zone.vareth.river_road")
	var gy: float = v.terrain.height_at(GATE.x, GATE.z)
	var p := Vector3(GATE.x, gy - 0.3, GATE.z)
	v.clear(Vector2(GATE.x, GATE.z), 8.0)
	v.arch(self, "door_frame", p, 90.0, 1.0, "mesh")
	k.box(self, Vector3(0.6, 6.0, 4.4), p + Vector3(0.0, 3.0, 0.0), v.m("timber_dark"))
	v.root(self, "wall", p + Vector3(1.2, 0.0, 0.0), 90.0, 1.2)
	v.root(self, "tangle", p + Vector3(1.0, 2.0, -1.4), 20.0, 1.0)
	# Walls run out from the gate to the valley sides so the road is the only way, and it is shut.
	for side in [-1.0, 1.0]:
		var wb: MeshInstance3D = k.box(self, Vector3(2.0, 10.0, 26.0), p + Vector3(0.0, 5.0, side * 18.0), v.m("civic"))
		v.wall_run(self, wb, p + Vector3(0.0, 0.0, side * 5.0), p + Vector3(0.0, 0.0, side * 31.0), 10.0, Vector3(1, 0, 0))
	r.record(self, p + Vector3(3.0, 0.3, 2.6), "v_river_road", "stone", 90.0, "Read")
	r.interact(self, p + Vector3(2.2, 0.0, 0.0), "Listen at", "the River Road gate", func(gm):
		gm.show_toast("Water, very slow, and something far off like a bell under it. The road west to the Drowned Kingdom is not open yet.", Color("#a8c8e0"), 6.0), {
		"id": "route:drowned", "radius": 2.6, "color": Color("#a8c8e0"), "condition": func(): return not _river_open()})
	r.interact(self, p + Vector3(2.2, 0.0, 0.0), "Take", "the River Road to the Drowned Kingdom", func(gm): gm.go_far("drowned"), {"id": "route:drowned_go", "radius": 2.8, "color": Color("#a8c8e0"), "condition": _river_open})
	k.light(self, p + Vector3(3.0, 3.0, 0.0), Color("#a8c8e0"), 0.6, 10.0)
	v.forest(Vector2(-470, 176), Vector2(-350, 200), 12.0, {"broadleaf_mid_a": 3, "broadleaf_young": 2})
	v.cover(Vector2(-440, 150), Vector2(-350, 196), 5.0, {"lichen_rock": 3, "lady_fern": 4})

## Sorn's letter has the word that opens it.
func _river_open() -> bool:
	return GameState.has_flag("boss.tyrant.defeated") and r.game.far_wanted("drowned")

func refresh() -> void:
	pass

func tick(_delta: float) -> void:
	pass
