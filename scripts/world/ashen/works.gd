extends Node3D
## The signs that somebody is at home: smoke from the houses of Hearth and High Step, and, as Kael lights them, the three great
## forges of the Black Anvil waking one by one: stacks, gears, sparks off the anvils, hot air over the fire.
## (The forges are cold and empty in the story; nobody is put to work there.) `--old-far-look` leaves all this out.

const FLUES := {"hovel_a": Vector3(2.5, 13.9, 1.5), "hovel_b": Vector3(2.5, 10.8, 1.5), "hovel_c": Vector3(2.5, 13.9, 1.5)}      # the houses' own chimneys
var r
var k
var g
var a
var hearths: Array = []          # {"n", "who"}
var forges := {}                  # 1..3 -> Node3D
var gears: Array = []            # {"n", "on", "v"}
var _t := 0.0

func build() -> void:
	if OS.get_cmdline_user_args().has("--old-far-look"):
		return
	var em: Node = r.location("Emberfall")
	var i := 0
	for id in em.HOUSES:
		var h: Array = em.HOUSES[id]
		_chimney(em.houses[id]["node"], r.on(h[0], h[1], 0.05), h[2], h[3], i, "")
		i += 1
	for e in [["hovel_c", 73, 240, 280], ["hovel_a", 97, 243, 70], ["hovel_b", 80, 252, 190]]:
		_chimney(self, r.on(e[1], e[2], 0.05), e[3], e[0], i, "step")
		i += 1
	var an: Node = r.location("Anvil")
	for e in [[1, 154.0, an.Y1, 280.0, 0.95, 140.0, 274.0], [2, 118.0, an.Y2, 302.0, 0.8, 124.0, 305.5]]:
		_forge(e[0], r.at(e[1], e[2], e[3]), e[4], r.at(e[5], e[2], e[6]))
	_forge(3, an.fire_no[3].get_parent().get_child(0).position if an.fire_no.has(3) else r.at(133, an.Y3, 346), 1.0, Vector3.ZERO)
	# wheels in the wall behind the first two shelves, driven off the same shaft
	for e in [[1, 163.0, an.Y1 + 8.4, 271.0, 1.5, 0.5], [1, 163.0, an.Y1 + 7.6, 285.6, 1.1, -0.68], [2, 163.0, an.Y2 + 7.8, 303.0, 1.4, 0.45], [2, 163.0, an.Y2 + 8.6, 309.6, 0.8, -0.8]]:
		var h: Node3D = a.holder(self, "", r.at(e[1], e[2], e[3]), 90.0)
		var spin: Node3D = a.holder(h)
		a.piece(spin, "gear", Vector3.ZERO, 0.0, {"solid": false, "s": e[4], "vis": 260.0})
		gears.append({"n": spin, "on": e[0], "v": e[5]})
	# the house's colours, on the faces between the shelves
	# the retaining walls between the shelves: built, not poured
	a.face(self, 102.0, 128.0, an.Y1 - 0.6, r.Z0 + 293.0, ["blind", "arch", "blind", "arch"], 6.5)
	a.face(self, 152.6, 163.0, an.Y1 - 0.6, r.Z0 + 293.0, ["blind", "blind"], 6.5)
	a.face(self, 102.0, 128.0, an.Y2 - 0.6, r.Z0 + 321.0, ["arch", "blind", "arch", "blind"], 6.5)
	for e in [[108.5, an.Y2, 292.0], [121.5, an.Y2, 292.0], [108.5, an.Y3, 320.0], [121.5, an.Y3, 320.0]]:
		a.flag(self, r.at(e[0], e[1] - 0.1, e[2]), 180.0, 1.5, 4.4)
	for e in [[107.0, an.Y1, 288.5], [118.0, an.Y1, 289.6], [126.0, an.Y2, 316.6]]:      # what the smiths left where it stood
		k.InteriorArt.prop(k, self, "ik_crate", r.at(e[0], e[1], e[2]), e[0] * 7.0, 1.1, "sanctuary")
		k.InteriorArt.prop(k, self, "ik_barrel", r.at(e[0] + 1.5, e[1], e[2] + 0.3), 0.0, 1.0, "sanctuary")
	refresh()

func _column(parent: Node, p: Vector3, tall: float, r0: float, r1: float, thin: float, sd: float, fire := 0.0) -> MeshInstance3D:
	var cm := CylinderMesh.new()
	cm.bottom_radius = r0
	cm.top_radius = r1
	cm.height = tall
	cm.radial_segments = 14
	cm.rings = 8
	cm.cap_top = false
	cm.cap_bottom = false
	var mi := MeshInstance3D.new()
	mi.mesh = cm
	mi.position = p + Vector3(tall * 0.10, tall * 0.5, 0)
	mi.rotation_degrees.z = -12.0
	mi.material_override = a._surf("plume", {"seed": sd, "thin": thin, "bend": 1.0, "dark": Color(0.13, 0.11, 0.105), "lit": Color(0.46, 0.37, 0.33), "fire": Color(1.0, 0.24, 0.05) * fire})
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	mi.visibility_range_end = 260.0
	parent.add_child(mi)
	return mi

## Sparks off the anvil while its forge burns: short bursts, as if the hammer had only just been put down.
func _sparks(h: Node3D, p: Vector3) -> void:
	var q := GPUParticles3D.new()
	q.amount = 26
	q.lifetime = 0.9
	q.explosiveness = 0.86
	q.visibility_aabb = AABB(Vector3(-3, -2, -3), Vector3(6, 6, 6))
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 62.0
	pm.initial_velocity_min = 1.4
	pm.initial_velocity_max = 4.2
	pm.gravity = Vector3(0, -7.0, 0)
	var gr := Gradient.new()
	gr.colors = PackedColorArray([Color(2.4, 1.5, 0.6, 1.0), Color(1.2, 0.18, 0.03, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	gt.use_hdr = true
	pm.color_ramp = gt
	q.process_material = pm
	var m := QuadMesh.new()
	m.size = Vector2(0.035, 0.035)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	sm.vertex_color_use_as_albedo = true
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.material = sm
	q.draw_pass_1 = m
	q.position = p
	q.visibility_range_end = 50.0
	h.add_child(q)

func _chimney(parent: Node, p: Vector3, yaw: float, kind: String, i: int, who: String) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(yaw))
	var s := _column(parent, p + b * (FLUES[kind] as Vector3), 13.0 + 3.0 * (i % 3), 0.40, 2.8, 0.75, i * 3.7)
	if who != "":
		hearths.append(s)

func _forge(n: int, p: Vector3, s: float, anvil: Vector3) -> void:
	var h: Node3D = a.holder(self, "Works%d" % n)
	_column(h, p + Vector3(0, 13.2 * s, 0), 34.0, 2.2 * s, 8.5, 0.80, n * 11.0, 0.8)
	var hot := MeshInstance3D.new()      # the air over the mouth of it
	var q := QuadMesh.new()
	q.size = Vector2(5.0, 6.5) * s
	hot.mesh = q
	hot.material_override = a._surf("hot_air", {})
	hot.position = p + Vector3(0, 4.4 * s, 0) + (Vector3(-5.6, 0, 0) if n == 1 else Vector3(0, 0, -5.6)) * s
	hot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hot.visibility_range_end = 45.0
	h.add_child(hot)
	if anvil != Vector3.ZERO:      # iron left in the fire: its sparks come out with the draught
		_sparks(h, hot.position + Vector3(0, -2.2 * s, 0))
	forges[n] = h

func refresh() -> void:
	for n in forges:
		(forges[n] as Node3D).visible = GameState.has_flag("forge.%d" % n)
	for s in hearths:      # after the third fire nobody on High Step keeps one
		(s as Node3D).visible = not GameState.has_flag("forge.3")

func tick(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 0.7
		refresh()
	for e in gears:
		if GameState.has_flag("forge.%d" % e["on"]) and (e["n"] as Node3D).global_position.distance_to(g.player.global_position) < 120.0:
			(e["n"] as Node3D).rotation.z += delta * float(e["v"])
