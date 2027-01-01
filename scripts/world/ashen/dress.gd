extends Node3D
## What lies about in Ashen Reach: broken rock, burnt trees, the smiths' gear, what people left, and the sparks over the fire.
## Nothing here is needed to play; everything here is placed off the ways that are walked.

const F := preload("res://scripts/world/far/found.gd")
var r
var k
var g
var a
var sparks: GPUParticles3D

func build() -> void:
	if not F.has("lavarock"):
		return
	_rock()
	_trees()
	_smiths()
	_left_behind()
	_citadel()
	_sparks()

func paved(x: float, z: float) -> float:
	return r.terrain.masks.get_pixel(clampi(int(x) + 200, 0, 400), clampi(int(z), 0, 520)).r

func slope(x: float, z: float) -> float:
	var h: float = r.on(x, z).y
	return maxf(absf(r.on(x + 1.0, z).y - h), absf(r.on(x, z + 1.0).y - h))

func _rock() -> void:
	var rg := RandomNumberGenerator.new()
	rg.seed = 41
	var cold := {}        # by tile of 80 m, so that what is behind him is not drawn
	var hot := {}
	var stones := 0
	for i in 9000:
		if stones > 1500:
			break
		var x := rg.randf_range(-165.0, 175.0)
		var z := rg.randf_range(4.0, 400.0)
		var y: float = r.on(x, z).y
		var key := Vector2i(int(floor(x / 70.0)), int(floor(z / 70.0)))
		if y > 0.6 and y < 5.0:      # at the edge of the fire: glowing in the cracks
			if not hot.has(key):
				hot[key] = []
			hot[key].append(F.put(Vector3(x, maxf(y, 1.8) - 0.4, z + r.Z0), rg.randf() * TAU, rg.randf_range(0.5, 1.9), rg.randf_range(-0.7, 0.7)))
			stones += 1
			continue
		if y < 5.0 or y > 56.0:
			continue
		var p := paved(x, z)
		var s := slope(x, z)
		if p > 0.25 or s > 1.1:
			continue
		# they gather: under the slopes, and in drifts of their own
		var near_ := maxf(slope(x + 5.0, z), maxf(slope(x - 5.0, z), maxf(slope(x, z + 5.0), slope(x, z - 5.0))))
		if near_ < 0.9 and rg.randf() > 0.22:
			continue
		if not cold.has(key):
			cold[key] = []
		var size := rg.randf_range(0.07, 0.24) if rg.randf() < 0.8 or near_ < 0.9 else rg.randf_range(0.3, 0.75)
		for j in 1 + rg.randi() % 4:
			var o := Vector2(rg.randfn(0.0, 0.7), rg.randfn(0.0, 0.7))
			cold[key].append(F.put(r.on(x + o.x, z + o.y, -size * 0.35), rg.randf() * TAU, size * rg.randf_range(0.4, 1.2), rg.randf_range(-1.4, 1.4)))
			stones += 1
	for key in cold:
		var m: MultiMeshInstance3D = F.scatter(self, "lavarock", "", cold[key], 130.0)
		m.material_override = a.m("crag")
	for key in hot:
		F.scatter(self, "lavarock", "", hot[key], 260.0, false)

func _trees() -> void:
	var path := "res://assets/megascans/sanctuary/dead_tree.glb"
	if not ResourceLoader.exists(path):
		return
	var char_ := StandardMaterial3D.new()
	char_.albedo_color = Color("#1b1716")
	char_.roughness = 0.95
	var root := (load(path) as PackedScene).instantiate()
	var mesh: Mesh = null
	for n in root.find_children("*", "MeshInstance3D", true, false):
		if mesh == null or (n as MeshInstance3D).mesh.get_aabb().size.length() > mesh.get_aabb().size.length():
			mesh = (n as MeshInstance3D).mesh
	root.free()
	var hgt := maxf(mesh.get_aabb().size.y, 0.1)
	for e in [[-24, 36, 7.0], [-52, 64, 8.0], [-60, 50, 6.0], [30, 52, 7.5], [-26, 92, 6.5], [34, 112, 8.0], [-30, 112, 7.0], [-68, 160, 7.0], [-68, 200, 8.5], [22, 206, 6.5], [-12, 142.5, 6.0], [-96, 208, 7.0], [-122, 206, 8.0], [70, 170, 7.0],
			[100, 176, 6.5], [72, 240, 7.0], [98, 246, 8.0], [-80, 288, 7.0], [-78, 318, 8.0], [-138, 268, 7.0]]:
		if r.on(e[0], e[1]).y < 5.0 or slope(e[0], e[1]) > 0.9:
			continue
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = char_
		mi.position = r.on(e[0], e[1], -0.25)
		mi.rotation_degrees = Vector3(fmod(e[0] * 3.1, 9.0), e[0] * 37.0, fmod(e[1] * 2.3, 9.0))
		mi.scale = Vector3.ONE * float(e[2]) / hgt
		mi.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		mi.visibility_range_end = 240.0
		mi.set_meta("no_grain", true)
		add_child(mi)
		k.collider(self, Vector3(0.7, 4, 0.7), r.on(e[0], e[1], 2.0))

## A wall-board of iron: tongs, pokers and hammers hung up, more of them leaning.
func rack(p: Vector3, yaw: float, n := 7) -> void:
	var h: Node3D = a.holder(self, "", p, yaw)
	a.slab(h, Vector3(0, 1.55, 0.06), Vector3(2.6, 0.12, 0.08), "ae_wood", 0.0, false)
	for s in [-1.2, 1.2]:
		a.slab(h, Vector3(s, 1.7, 0.1), Vector3(0.12, 1.7, 0.12), "ae_wood", 0.0, false)
	var names: Array = F.parts("tools").keys()
	for i in n:
		var id: String = names[[0, 3, 4, 5, 6, 7, 8, 9, 1, 2][i % 10]]
		F.scatter(h, "tools", id, [Transform3D(Basis(Vector3.BACK, 0.05 * sin(i * 3.0)).scaled(Vector3.ONE * 1.15), Vector3(-1.05 + 2.1 * i / maxf(n - 1, 1), 0.52, 0.0))], 40.0)
	F.prop(h, "hammer", Vector3(1.55, 0.0, -0.05), 90.0, {"s": 2.0, "tilt": Vector3(0, 0, 9), "vis": 50.0})

func _smiths() -> void:
	# Bexa's yard
	F.prop(self, "bellow", r.on(-3.0, 192.6), 200.0, {"box": Vector3(3.2, 2.0, 1.8)})
	F.prop(self, "grindstone", r.on(-14.5, 193.6), 70.0, {"tint": Color(0.42, 0.38, 0.35), "box": Vector3(1.5, 0.9, 0.7)})
	rack(r.on(-15.6, 197.5), 90.0)
	# the Black Anvil, terrace by terrace
	var anv: Node = r.location("Anvil")
	if anv != null:
		var y1: float = anv.Y1
		var y2: float = anv.Y2
		var y3: float = anv.Y3
		F.prop(self, "bellow", r.at(156.0, y1, 273.0), 270.0, {"s": 1.25, "box": Vector3(2.2, 2.0, 4.0)})
		F.prop(self, "grindstone", r.at(118.0, y1, 273.6), 20.0, {"tint": Color(0.42, 0.38, 0.35), "s": 1.2, "box": Vector3(1.8, 1.0, 0.8)})
		F.prop(self, "grindstone", r.at(114.6, y1, 276.8), 60.0, {"tint": Color(0.42, 0.38, 0.35), "s": 1.1, "box": Vector3(1.7, 1.0, 0.8)})
		rack(r.at(157.6, y1, 281.0), 270.0)
		rack(r.at(157.6, y1, 285.0), 270.0, 5)
		F.prop(self, "cart", r.at(116.0, y1, 286.0), 200.0, {"box": Vector3(3.2, 1.3, 1.9)})
		rack(r.at(106.4, y2, 303.0), 90.0)
		F.prop(self, "bellow", r.at(108.4, y3, 330.0), 90.0, {"s": 1.2, "box": Vector3(2.2, 2.0, 3.8)})
		rack(r.at(106.4, y3, 336.0), 90.0, 6)
		for e in [[121.0, y1, 270.2], [127.5, y2, 303.0], [143.5, y3, 333.0]]:
			F.prop(self, "hammer", r.at(e[0], e[1] + 0.03, e[2]), e[0] * 9.0, {"s": 2.2, "tilt": Vector3(90, 0, 0)})

func _left_behind() -> void:
	for e in [[-22, 56.5, 140, 0], [37, 78, 30, 0], [-8, 222, 80, 0], [12, 152, 20, 0], [-60, 196, 10, 0], [76, 176, 210, 0], [-104, 232, 330, 0]]:
		if slope(e[0], e[1]) < 0.7:
			F.prop(self, "cart", r.on(e[0], e[1]), e[2], {"box": Vector3(3.2, 1.3, 1.9)})
	# firewood, sacks, barrels and jars against the houses of Hearth
	var em: Node = r.location("Emberfall")
	if em != null:
		var i := 0
		for id in em.HOUSES:
			var h: Array = em.HOUSES[id]
			var b := Basis(Vector3.UP, deg_to_rad(h[2]))
			var c: Vector3 = r.on(h[0], h[1])
			for q in [[["ik_barrel", "ik_sacks", "ik_crate"][i % 3], -3.6, -5.3], [["ik_crate", "ik_barrel", "ik_sacks"][i % 3], -4.6, -5.0], [["ik_barrel", "ik_barrel", "ik_crate"][i % 3], 3.9, -5.2]]:
				if id == "runa" and q[1] > 0.0:      # on the night of the fire that is the way to her
					continue
				var p := c + b * Vector3(q[1], 0, q[2])
				p.y = r.terrain.height_at(p.x, p.z)
				k.InteriorArt.prop(k, self, q[0], p, i * 63.0 + q[1] * 20.0, 0.95, "sanctuary")
			for j in 14:      # logs, stacked by the wall
				var lp := c + b * Vector3(5.9, 0.15 + 0.2 * (j / 5), -1.4 + 0.24 * (j % 5) + 0.12 * ((j / 5) % 2))
				lp.y += r.terrain.height_at(lp.x, lp.z) - c.y
				var cy := CylinderMesh.new()
				cy.top_radius = 0.1
				cy.bottom_radius = 0.11
				cy.height = 1.0
				cy.radial_segments = 7
				var mi := MeshInstance3D.new()
				mi.mesh = cy
				mi.material_override = a.m("wood")
				mi.position = lp
				mi.basis = b * Basis(Vector3.BACK, PI * 0.5)
				mi.visibility_range_end = 60.0
				add_child(mi)
			i += 1

func _citadel() -> void:
	var y := 30.0
	for s in [-1.0, 1.0]:      # the court is a camp: stores, a smith's corner, spears nobody has picked up
		rack(r.at(s * 32.6, y, 364.0), 270.0 if s < 0 else 90.0)
		for i in 5:
			k.InteriorArt.prop(k, self, ["ik_crate", "ik_barrel", "ik_sacks", "ik_crate", "ik_barrel"][i], r.at(s * (30.5 - 1.3 * (i % 3)), y, 386.0 + 1.5 * (i / 2)), i * 47.0, 1.05, "sanctuary")
	F.prop(self, "grindstone", r.at(-29.0, y, 368.5), 90.0, {"tint": Color(0.42, 0.38, 0.35), "s": 1.1, "box": Vector3(0.8, 1.0, 1.7)})
	F.prop(self, "cart", r.at(27.0, y, 356.0), 110.0, {"box": Vector3(3.2, 1.3, 1.9)})
	# a chair for each of the two who used to sit with him
	for s in [-1.0, 1.0]:
		F.prop(self, "throne", r.at(s * 16.4, 36.0, 409.0), 90.0 if s < 0 else 270.0, {"s": 0.95, "box": Vector3(1.3, 2.4, 1.3)})

func _sparks() -> void:
	sparks = GPUParticles3D.new()
	sparks.amount = 90
	sparks.lifetime = 6.0
	sparks.preprocess = 5.0
	sparks.visibility_aabb = AABB(Vector3(-26, -12, -26), Vector3(52, 34, 52))
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(24, 7, 24)
	pm.direction = Vector3(0.3, 1.0, -0.2)
	pm.spread = 25.0
	pm.initial_velocity_min = 0.5
	pm.initial_velocity_max = 1.7
	pm.gravity = Vector3(0.1, 0.12, -0.08)
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 1.4
	pm.scale_min = 0.5
	pm.scale_max = 1.5
	var gr := Gradient.new()
	gr.offsets = PackedFloat32Array([0.0, 0.12, 0.6, 1.0])
	gr.colors = PackedColorArray([Color(1.0, 0.6, 0.2, 0.0), Color(1.0, 0.55, 0.18, 1.0), Color(1.0, 0.25, 0.05, 0.9), Color(0.4, 0.05, 0.02, 0.0)])
	var gt := GradientTexture1D.new()
	gt.gradient = gr
	pm.color_ramp = gt
	sparks.process_material = pm
	var q := QuadMesh.new()
	q.size = Vector2(0.034, 0.034)
	var qm := StandardMaterial3D.new()
	qm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	qm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	qm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA      # never a pane against the lens
	qm.distance_fade_min_distance = 0.7
	qm.distance_fade_max_distance = 2.2
	qm.vertex_color_use_as_albedo = true
	qm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	qm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	qm.albedo_color = Color(2.2, 1.7, 1.3)
	q.material = qm
	sparks.draw_pass_1 = q
	add_child(sparks)

func tick(_d: float) -> void:
	if sparks != null and g.camera != null:
		sparks.global_position = g.camera.global_position
		sparks.emitting = not GameState.has_flag("ability.ember_edge") or g.underground_mix > 0.5
