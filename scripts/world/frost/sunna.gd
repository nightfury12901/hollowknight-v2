extends Node3D
## Sunna's House: one warm room, one old woman, four hundred jars.

var r
var k
var g
var a
var folk
const C := Vector3(-58, 45.3, 92)

func build() -> void:
	r.waystone(self, r.on(-46, 98), 160.0, "Sunna's Door")
	var c: Vector3 = r.at(C.x, C.y, C.z)
	var gaps := [{"side": "e", "center": 0.6, "width": 1.9, "height": 2.7}]
	a.room(self, c, Vector3(9.6, 4.0, 7.6), gaps, "ae_in" if false else "ae_ashlar", "ae_floor", true, 0.7)
	# a roof with weather on it
	for s in [-1.0, 1.0]:
		var q: MeshInstance3D = a.slab(self, c + Vector3(0, 6.7, s * 2.45), Vector3(12.6, 0.45, 6.6), "ae_lapis", 0.0, false)
		q.rotation_degrees.x = s * 41.0
	for s in [-1.0, 1.0]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v in [Vector3(0, 0, -4.5), Vector3(0, 3.95, 0), Vector3(0, 0, 4.5)] if s < 0 else [Vector3(0, 0, 4.5), Vector3(0, 3.95, 0), Vector3(0, 0, -4.5)]:
			st.add_vertex(v)
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = a.m("ashlar")
		mi.position = c + Vector3(s * 5.5, 4.6, 0)
		add_child(mi)
	a.block(self, c + Vector3(-4.2, 4.6, -1.0), Vector3(1.3, 5.4, 1.3), "ae_ashlar_dark")
	for e in [[2.6, -4.6], [-2.4, -4.6], [2.6, 4.6], [-2.4, 4.6]]:      # windows, warm
		a.slab(self, c + Vector3(e[0], 2.7, e[1] * 0.985), Vector3(1.3, 1.4, 0.10), "ae_pane_lit", 0.0, false)
		for q in [-0.7, 0.7]:
			a.slab(self, c + Vector3(e[0] + q, 2.8, e[1] * 1.0), Vector3(0.16, 1.7, 0.3), "ae_board", 0.0, false)
		a.slab(self, c + Vector3(e[0], 1.3, e[1] * 1.01), Vector3(1.8, 0.16, 0.45), "ae_board", 0.0, false)
	a.light(self, c + Vector3(7.4, 2.8, 2.6), Color("#ffb060"), 1.8, 10.0, 90.0)
	a.piece(self, "lamp", c + Vector3(7.4, -0.6, 2.9), 0.0, {"s": 0.8})
	for i in 7:      # wood for the winter
		for j in 4 - i % 2:
			var lg: MeshInstance3D = k.cyl(self, 0.16, 0.17, 1.3, c + Vector3(1.0 + i * 0.36, 0.1 + j * 0.31, 4.95), a.m("board"), false, 9, Vector3(90, 0, 0))
			lg.visibility_range_end = 70.0
	# inside
	a.block(self, c + Vector3(-4.35, 0, -1.0), Vector3(0.9, 2.4, 2.6), "ae_ashlar_dark")
	a.block(self, c + Vector3(-3.75, 0, -1.0), Vector3(0.7, 0.35, 2.2), "ae_dark")
	a.fire(self, c + Vector3(-3.7, 0.4, -1.0), 0.75, 2.6)
	var pot: MeshInstance3D = k.sphere(self, 0.32, c + Vector3(-3.6, 1.15, -1.0), a.m("dark"))
	pot.scale.y = 0.8
	for e in [[-2.9, -3.5, 0], [0.4, -3.5, 0], [3.6, -3.5, 0], [-2.9, 3.5, 180], [0.4, 3.5, 180]]:
		a.piece(self, "jars", c + Vector3(e[0], 0, e[1]), e[2], {"s": Vector3(0.96, 0.86, 1.0)})
		a.light(self, c + Vector3(e[0], 2.4, e[1] * 0.72), Color("#8fd0ff"), 0.45, 3.4, 30.0)
	a.slab(self, c + Vector3(0.4, 0.82, 0.2), Vector3(2.2, 0.10, 1.1), "ae_board")
	for q in [[-0.55, -0.15], [1.35, -0.15], [-0.55, 0.6], [1.35, 0.6]]:
		a.slab(self, c + Vector3(q[0], 0.74, q[1]), Vector3(0.10, 0.74, 0.10), "ae_board", 0.0, false)
	for q in [[-1.3, 0.3], [2.1, 0.1], [0.4, 1.35]]:
		k.cyl(self, 0.24, 0.27, 0.48, c + Vector3(q[0], 0.24, q[1]), a.m("board"), true, 10)
	for i in 3:
		k.cyl(self, 0.13, 0.08, 0.07, c + Vector3([0.0, 0.9, -0.2][i], 0.86, [0.0, 0.4, 0.5][i]), a.m("board"), false, 12)
	a.block(self, c + Vector3(3.4, 0, 2.7), Vector3(2.4, 0.5, 1.3), "ae_board")
	a.slab(self, c + Vector3(3.4, 0.68, 2.7), Vector3(2.3, 0.2, 1.25), "ae_rug", 0.0, false)
	a.slab(self, c + Vector3(0.4, 0.03, 0.4), Vector3(4.4, 0.03, 3.0), "ae_rug", 0.0, false)
	k.candle(self, c + Vector3(0.9, 0.82, 0.0)) if k.has_method("candle") else null
	a.light(self, c + Vector3(0.6, 2.8, 0.2), Color("#ffbe7c"), 1.2, 7.0, 45.0)
	folk = preload("res://scripts/world/folk.gd").new()
	add_child(folk)
	folk.setup(r, g)
	folk.add("sunna", [[c + Vector3(-2.3, 0, -0.4), "Idle", 40, 250]], {"id": "sunna", "title": "Sunna"})
	r.record(self, c + Vector3(3.9, 0.0, -2.2), "f_jars", "lectern", 240.0)
	r.record(self, c + Vector3(7.2, -0.3, -2.2), "f_sunna_sign", "stone", 90.0)
	refresh()

func refresh() -> void:
	if folk != null: folk.refresh()

func tick(delta: float) -> void: folk.tick(delta)
